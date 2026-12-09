shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, depth_test_default, blend_mix, shadows_disabled, fog_disabled;
// Crumpled-paper damage overlay (CrumpleView): a see-through sheet of soft
// white crumpled paper laid over every damaged block, a hair bigger than the
// block (or than a carved block's remaining shape). INSTANCE_CUSTOM.x is how
// close the block is to breaking (0..1), .y a random 0..1 seed.
//
// The look follows a photo of crumpled white paper: long, mostly diagonal
// flat facets meeting at crisp creases, with a soft waviness across them,
// lit softly so the sheet stays bright white with pale grey shadows and no
// dark outlines. Each facet's tilt gives a normal, lit from one fixed
// direction. As the damage mounts the facets get smaller and steeper, a
// finer crumple appears inside them, and the sheet gets less see-through,
// so a block goes from
// a faint white wrinkle to wrapped in crumpled paper just before it breaks.
// Nothing animates: no flicker, no shimmer.
//
// Each face gets its 2d coordinates from the MODEL-space normal (passed from
// the vertex stage), so the pattern is pinned to the block and never swims
// with the camera; every face has its own seed, so no two faces repeat.

varying vec3 lp;
varying vec3 onorm;
varying flat float dmg;    // (flat: per block, never interpolated)
varying flat float seed;   // (flat: an interpolated seed wobbles in its last bits and fract() jumps -> streaks)

const float GROW = 1.016;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash12(i);
	float b = hash12(i + vec2(1.0, 0.0));
	float c = hash12(i + vec2(0.0, 1.0));
	float d = hash12(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

vec2 hash22(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.xx + p3.yz) * p3.zy);
}

// Crumpled paper is flat facets meeting at crisp straight creases. A Voronoi
// pattern on a squashed, turned grid gives long diagonal facets; each facet
// gets its own tilt. Returns that tilt (the slope of the facet the point is
// on); `tilt` scales how steep the facets are.
vec2 facet_slope(vec2 uv, float density, float ang, float tilt, float s) {
	mat2 rot = mat2(vec2(cos(ang), sin(ang)), vec2(-sin(ang), cos(ang)));
	vec2 p = rot * uv * density;
	p.x *= 0.5;                                   // facets twice as long as they are wide
	p += vec2(s, s * 0.73);
	vec2 ip = floor(p);
	vec2 fp = fract(p);
	float best = 8.0;
	vec2 id = vec2(0.0);
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 g = vec2(float(i), float(j));
			vec2 o = hash22(ip + g) * 0.8 + 0.1;
			float d = length(g + o - fp);
			if (d < best) {
				best = d;
				id = ip + g;
			}
		}
	}
	vec2 h = hash22(id + 0.37) - 0.5;
	return h * 2.0 * tilt;
}

void vertex() {
	lp = VERTEX / GROW;       // -0.5 .. 0.5 on every face, whatever the instance's scale
	onorm = NORMAL;           // (model space here; in fragment() NORMAL is view space)
	dmg = INSTANCE_CUSTOM.x;
	seed = fract(INSTANCE_CUSTOM.y) * 97.0;   // (kept small: big inputs break the hash into streaks)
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
	float s = fract(seed * 0.37 + face * 0.137) * 8.0;   // (small: keeps the hash exact on every GPU)
	float ang = 0.785 + (fract(s * 0.31) - 0.5) * 0.9;   // mostly diagonal folds, turned a little per face
	float tilt = mix(0.3, 0.7, dmg);
	vec2 g = facet_slope(uv, mix(2.2, 3.6, dmg), ang, tilt, s);
	g += facet_slope(uv, mix(4.5, 7.5, dmg), ang + 0.5, tilt * 0.45, s + 2.3) * smoothstep(0.2, 0.6, dmg);   // a finer crumple inside, once it's battered
	// a soft waviness across the facets, so they aren't perfectly flat
	g += vec2(vnoise(uv * 2.5 + s) - 0.5, vnoise(uv * 2.5 + s + 3.7) - 0.5) * 0.35;
	vec3 fn = normalize(vec3(-g, 1.0));
	vec3 L = normalize(vec3(-0.5, 0.6, 0.62));
	float lit = clamp(dot(fn, L) * 0.7 + 0.4, 0.0, 1.0);   // (wrapped: soft, mostly bright)
	// bright white paper, soft cool-grey shadows (no dark ink)
	vec3 shadow = vec3(0.76, 0.77, 0.80);
	vec3 paper = vec3(1.0, 0.995, 0.985);
	vec3 col = mix(shadow, paper, smoothstep(0.35, 0.9, lit));
	ALBEDO = col;
	// see-through: a faint veil on a first knock, mostly paper on a last one
	float a = mix(0.28, 0.68, dmg) + (1.0 - lit) * mix(0.05, 0.12, dmg);
	ALPHA = clamp(a, 0.0, 0.82) * smoothstep(0.0, 0.05, dmg);
}
