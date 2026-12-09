shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, depth_test_default, blend_mix, shadows_disabled, fog_disabled;
// Crumpled-paper damage overlay (CrumpleView): a see-through sheet of
// crumpled paper laid over every damaged block, a hair bigger than the block
// (or than a carved block's remaining shape). INSTANCE_CUSTOM.x is how close
// the block is to breaking (0..1), .y a random seed.
//
// The paper is a field of flat facets (a Voronoi pattern): each facet tilted
// its own way and lit from one fixed direction, with a sharp crease where two
// facets meet - which is what crumpled paper looks like. As the damage mounts
// there are more, smaller, steeper facets and the sheet gets less see-through,
// so a block goes from lightly creased to a crumpled ball just before it
// breaks. Nothing animates: no flicker, no shimmer.
//
// Each face gets its 2d coordinates from the MODEL-space normal (passed from
// the vertex stage), so the pattern is pinned to the block and never swims
// with the camera; every face has its own seed, so no two faces repeat.

varying vec3 lp;
varying vec3 onorm;
varying float dmg;
varying float seed;

const float GROW = 1.016;

vec2 hash22(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.xx + p3.yz) * p3.zy);
}

// nearest and second-nearest facet centres: x = F1, y = F2, zw = the nearest cell's id
vec4 facets(vec2 p) {
	vec2 ip = floor(p);
	vec2 fp = fract(p);
	float f1 = 8.0;
	float f2 = 8.0;
	vec2 id = vec2(0.0);
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 g = vec2(float(i), float(j));
			vec2 o = hash22(ip + g) * 0.85 + 0.075;
			float d = length(g + o - fp);
			if (d < f1) {
				f2 = f1;
				f1 = d;
				id = ip + g;
			} else if (d < f2) {
				f2 = d;
			}
		}
	}
	return vec4(f1, f2, id);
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
	vec2 off = vec2(seed + face * 13.7, seed * 0.37 + face * 7.1);
	// more, smaller facets the worse the damage
	float density = mix(2.2, 5.5, dmg);
	vec4 f = facets(uv * density + off);
	vec2 h = hash22(f.zw + face);
	float tilt = mix(0.35, 1.0, dmg);
	vec3 fn = normalize(vec3((h - 0.5) * 2.0 * tilt, 1.0));
	vec3 L = normalize(vec3(-0.45, 0.55, 0.7));
	float lit = clamp(dot(fn, L), 0.0, 1.0);
	// a second, finer crumple on top once it's badly hurt
	float fine = 0.0;
	if (dmg > 0.45) {
		vec4 f2 = facets(uv * density * 2.3 + off.yx + 3.1);
		vec2 h2 = hash22(f2.zw + face * 3.0);
		fine = (h2.x - 0.5) * 0.35 * smoothstep(0.45, 0.9, dmg);
		lit += fine;
		float crease2 = 1.0 - smoothstep(0.0, 0.035, f2.y - f2.x);
		lit -= crease2 * 0.18 * smoothstep(0.45, 0.9, dmg);
	}
	// the crease where two facets meet: a thin dark fold with a pale ridge beside it
	float edge = f.y - f.x;
	float fold = 1.0 - smoothstep(0.0, mix(0.035, 0.05, dmg), edge);
	float ridge = (1.0 - smoothstep(0.03, 0.08, edge)) - fold;
	vec3 paper = vec3(0.97, 0.94, 0.87);
	vec3 shadow = vec3(0.42, 0.37, 0.31);
	vec3 col = mix(shadow, paper, clamp(0.35 + 0.75 * lit, 0.0, 1.0));
	col = mix(col, shadow * 0.7, fold * 0.85);
	col = mix(col, vec3(1.0, 0.99, 0.95), clamp(ridge, 0.0, 1.0) * 0.5);
	ALBEDO = col;
	// see-through: barely there on a first knock, most of the way opaque on a last one
	float a = mix(0.16, 0.62, dmg) + fold * mix(0.25, 0.3, dmg) + (1.0 - lit) * 0.12;
	ALPHA = clamp(a, 0.0, 0.85) * smoothstep(0.0, 0.05, dmg);
}
