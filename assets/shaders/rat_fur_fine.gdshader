shader_type spatial;
render_mode cull_back, diffuse_lambert_wrap;   // light wraps round a coat: no hard terminator

// Photo level: the fine, combed fur of the player's own forearm, seen from a
// hand's breadth away (docs/PHOTOREALISM.md 5b). Shells like rat_fur.gdshader
// (UV2.x = how far up the hair this copy sits, UV2.y = how long the fur is
// there), but the hairs come from a strand map wrapped round the arm
// (tools/make_photo_fur_tex.py: R how high each hair reaches, G its shade,
// B clumps), so each one is a thin strand lying down the arm, filtered
// instead of a hard-edged cell. The coat thins to loose strands at the wrist,
// over the fur in the hand's own photograph.

uniform sampler2D strands : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 fur_color : source_color = vec3(0.46, 0.38, 0.32);
uniform vec3 tip_color : source_color = vec3(0.83, 0.74, 0.67);
uniform float fur_len = 0.013;
uniform float lift = 0.5;                       // how far the coat stands off the skin (0 flat .. 1 bristling)
uniform vec3 lay = vec3(0.0, -0.1, -0.95);      // which way it lies (model space: down the arm, toward the hand)
uniform vec3 arm_a = vec3(0.0, 0.0, 0.1);       // the arm's middle line: at the wrist ..
uniform vec3 arm_b = vec3(0.0, -0.07, 0.5);     // .. and at the elbow
uniform float around = 6.0;                     // how many times the map wraps round the arm (a whole number)
uniform float along = 20.0;                     // and repeats per unit down it
uniform float wrist_fade = 0.045;               // the coat thins out over this length at the wrist

varying vec3 base;
varying float h;
varying float len_k;

void vertex() {
	h = UV2.x;
	len_k = UV2.y;
	base = VERTEX;
	vec3 dir = normalize(NORMAL * lift * (1.2 - 0.6 * h) + normalize(lay) * (0.35 + 0.65 * h));
	VERTEX += dir * fur_len * UV2.y * h;
}

void fragment() {
	vec3 ax = normalize(arm_b - arm_a);
	vec3 rel = base - arm_a;
	float t = dot(rel, ax);
	vec3 r = rel - ax * t;
	vec3 up = normalize(vec3(0.0, 1.0, 0.0) - ax * ax.y);
	vec3 side = cross(ax, up);
	// round the arm: the angle jumps once (underneath, or on top); take the
	// screen-space slopes from whichever copy has no jump in this pixel
	float a0 = atan(dot(r, side), dot(r, up)) / TAU;      // -0.5 .. 0.5, jumps underneath
	float a1 = fract(a0);                                 // 0 .. 1, jumps on top
	vec2 uv0 = vec2(a0 * around, t * along);
	vec2 uv1 = vec2(a1 * around, t * along);
	bool first = fwidth(a0) <= fwidth(a1);
	vec2 dx = first ? dFdx(uv0) : dFdx(uv1);
	vec2 dy = first ? dFdy(uv0) : dFdy(uv1);
	vec3 s = textureGrad(strands, uv0, dx, dy).rgb;
	float thin = smoothstep(-0.3 * wrist_fade, wrist_fade, t);   // 0 at the wrist .. 1 the full coat
	// toward the wrist only the longest hairs are left, and they lie lower:
	// loose strands over the hand's own fur, not a cuff
	if (s.r < (1.0 - thin) * 0.9 || (h > 0.001 && h > s.r * mix(0.5, 1.0, thin))) {
		discard;
	}
	vec3 c = mix(fur_color, tip_color, max(smoothstep(0.12, 0.85, h), (1.0 - thin) * 0.6));
	c *= (0.72 + 0.42 * s.g) * (0.86 + 0.28 * s.b);
	ALBEDO = c * mix(mix(0.6, 0.85, 1.0 - thin), 1.0, h);    // the roots sit in the coat's own shadow (less where it is thin)
	ROUGHNESS = 0.62;
	SPECULAR = 0.35;
	RIM = 0.5 * h;                                        // the sheen along a coat's edge
	RIM_TINT = 0.5;
	BACKLIGHT = c * 0.35 * h;
}
