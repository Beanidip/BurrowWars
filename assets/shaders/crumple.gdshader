shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, blend_mix;
// Crumpled-paper damage overlay (CrumpleView): drawn over every damaged
// block, a little bigger than it. INSTANCE_CUSTOM.x is how close the block is
// to breaking (0..1), .y a random seed. The creases - pale ridges with a dark
// shadow beside them - grow in number and depth as the damage mounts, so a
// block's health reads at a glance: a few folds, then a crumpled ball.

varying vec3 lp;
varying float dmg;
varying float seed;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float crease(vec2 uv, float s, float k) {
	// a fold: distance to a jagged line through the face
	float a = hash12(vec2(s, k)) * 6.2831;
	vec2 d = vec2(cos(a), sin(a));
	vec2 o = vec2(hash12(vec2(k, s)) - 0.5, hash12(vec2(s + k, 1.7)) - 0.5) * 0.9;
	float t = dot(uv - o, d);
	float wob = sin((dot(uv - o, vec2(-d.y, d.x))) * 9.0 + s) * 0.05;
	return abs(t + wob);
}

void vertex() {
	lp = VERTEX;
	dmg = INSTANCE_CUSTOM.x;
	seed = INSTANCE_CUSTOM.y * 100.0;
}

void fragment() {
	// a face's 2d coordinates: whichever axis the normal points along
	vec3 n = abs(NORMAL);
	vec2 uv = (n.x > 0.5) ? lp.yz : ((n.y > 0.5) ? lp.xz : lp.xy);
	float folds = 1.0 + floor(dmg * 7.0);
	float ridge = 0.0;
	float shade = 0.0;
	for (int i = 0; i < 8; i++) {
		if (float(i) >= folds) break;
		float c = crease(uv, seed, float(i) * 3.1);
		ridge += smoothstep(0.03, 0.0, c);
		shade += smoothstep(0.1, 0.02, c) * (1.0 - smoothstep(0.03, 0.0, c));
	}
	ridge = clamp(ridge, 0.0, 1.0);
	shade = clamp(shade, 0.0, 1.0);
	float grain = hash12(floor(uv * 24.0) + seed) * 0.5;
	// a crumpled ball at the end: the whole face goes dull and shadowed
	float dull = dmg * dmg * 0.35 * (0.6 + 0.4 * grain);
	vec3 col = mix(vec3(0.12, 0.09, 0.06), vec3(0.98, 0.96, 0.9), ridge);
	float a = max(ridge * 0.7, shade * 0.45 * (0.5 + dmg)) + dull;
	ALBEDO = mix(vec3(0.12, 0.09, 0.06), col, ridge);
	ALPHA = clamp(a, 0.0, 0.85) * smoothstep(0.0, 0.08, dmg);
}
