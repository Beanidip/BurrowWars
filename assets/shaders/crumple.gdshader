shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, depth_test_default, blend_mix, shadows_disabled, fog_disabled;
// Crumpled-paper damage overlay (CrumpleView): every damaged block wears a
// skin of crumpled-paper creases, a hair bigger than the block (or than a
// carved block's remaining shape). INSTANCE_CUSTOM.x is how close the block
// is to breaking (0..1), .y a random 0..1 seed.
//
// The creases come from four hand-drawn crumpled-paper sheets, lightest
// first, packed into one texture's R, G, B and A (tools/make_crumple_sheets.py
// -> assets/fx/crumple_sheets.png; each channel is crease darkness). The
// damage picks the sheet, blending smoothly from one to the next, so a block
// goes from a few faint folds to crumpled all over just before it breaks.
// Only the creases are drawn: a dark fold colour whose opacity is the crease
// darkness, so the flat paper between the folds is fully see-through and the
// block keeps its own colour there. (Plain alpha blending on purpose: a
// multiply blend darkens the whole block on the Vulkan renderers, whose colour
// buffer does not store white as 1.) Nothing animates.
//
// Each face gets its 2d coordinates from the MODEL-space normal (passed from
// the vertex stage), so the pattern is pinned to the block and never swims
// with the camera; every face turns, flips and shifts the sheet by its own
// seed, so no two faces repeat.

uniform sampler2D sheets : hint_default_black, filter_linear_mipmap, repeat_disable;
uniform float fade_far = 45.0;   // blocks: the creases fade out by this distance (fog hides the block anyway)

varying vec3 lp;
varying vec3 onorm;
varying flat float dmg;    // (flat: per block, never interpolated)
varying flat float seed;   // (flat: an interpolated seed wobbles in its last bits and fract() jumps -> streaks)

const float GROW = 1.0;   // (the skin lies right on the block's faces; see vertex())
const float FLOOR = 0.12; // crease darkness below this is treated as clean paper (fully transparent)
const float PULL = 0.998; // the skin is drawn this share of the way to the camera: in front of its own face, never z-fighting it

void vertex() {
	lp = VERTEX / GROW;       // -0.5 .. 0.5 on every face, whatever the instance's scale
	onorm = NORMAL;           // (model space here; in fragment() NORMAL is view space)
	dmg = INSTANCE_CUSTOM.x;
	seed = fract(INSTANCE_CUSTOM.y) * 97.0;   // (kept small: big inputs break the hash into streaks)
	// lying on the face itself: nudged toward the camera along the view ray, so it
	// covers the same pixels as the face beneath and only wins the depth test
	vec4 vp = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vp.xyz *= PULL;
	POSITION = PROJECTION_MATRIX * vp;
}

void fragment() {
	vec3 n = abs(onorm);
	vec2 uv;
	float face;
	if (n.x > 0.5) {
		uv = lp.zy;
		face = onorm.x > 0.0 ? 1.0 : 2.0;
	} else if (n.y > 0.5) {
		uv = lp.xz;
		face = onorm.y > 0.0 ? 3.0 : 4.0;
	} else {
		uv = lp.xy;
		face = onorm.z > 0.0 ? 5.0 : 6.0;
	}
	uv += 0.5;
	float s = fract(seed * 0.37 + face * 0.137);
	// this face's own view of the sheet: a quarter turn or three, maybe mirrored, a little shifted
	float turns = floor(s * 4.0);
	vec2 c = uv - 0.5;
	if (turns >= 1.0) { c = vec2(-c.y, c.x); }
	if (turns >= 2.0) { c = -c; }
	if (fract(s * 7.3) > 0.5) { c.x = -c.x; }
	vec2 shift = vec2(fract(s * 13.7), fract(s * 29.1)) * 0.2;
	vec2 suv = (c + 0.5) * 0.8 + shift;
	vec4 st = texture(sheets, suv);
	// which sheet: 0 = a first knock .. 3 = about to break, blended between
	float t = clamp(dmg, 0.0, 1.0) * 3.0;
	vec4 w = clamp(1.0 - abs(vec4(t) - vec4(0.0, 1.0, 2.0, 3.0)), 0.0, 1.0);
	// the sheets' faint all-over paper grain is dropped: only real folds show
	float crease = clamp((dot(st, w) - FLOOR) / (1.0 - FLOOR), 0.0, 1.0);
	float strength = mix(0.6, 0.95, dmg) * smoothstep(0.0, 0.05, dmg)
		* (1.0 - smoothstep(fade_far * 0.6, fade_far, length(VERTEX)));
	// (a pencil shadow in a fold: dark, never opaque black)
	ALBEDO = vec3(0.05, 0.045, 0.035);
	float a = crease * strength * 0.78;
	if (!OUTPUT_IS_SRGB) {
		// the Vulkan renderers blend in linear light, where the same opacity
		// darkens far less: this gives the folds the same depth on every renderer
		a = 1.0 - pow(1.0 - a, 2.2);
	}
	ALPHA = a;
}
