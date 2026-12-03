shader_type spatial;
render_mode blend_mix, cull_disabled, unshaded, depth_draw_opaque;

// See-through terrain (experimental papercraft): water is layers of blue
// paper cut into wave shapes and stacked, each layer throwing a thin shadow
// on the one under it, drifting slowly; where it meets the bank a strip of
// white paper foam with a cut wavy edge. Glass is cellophane.
// UV.x is ChunkMesher's paper code (19 water, 7 cellophane, 0 as given).

uniform sampler2DArray vox_now : filter_nearest;
uniform float opaque_lut[128];
uniform vec3 world_size = vec3(128.0, 64.0, 128.0);

varying vec3 world_pos;

float solid_in(ivec3 c) {
	if (c.y >= int(world_size.y)) return 0.0;
	if (c.x < 0 || c.z < 0 || c.y < 0 || c.x >= int(world_size.x) || c.z >= int(world_size.z)) return 1.0;
	int id = int(texelFetch(vox_now, ivec3(c.x, c.z, c.y), 0).r * 255.0 + 0.5);
	return opaque_lut[clamp(id, 0, 127)];
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash12(i), hash12(i + vec2(1.0, 0.0)), f.x), mix(hash12(i + vec2(0.0, 1.0)), hash12(i + vec2(1.0, 1.0)), f.x), f.y);
}

float line_mask(float d, float w) {
	float aa = fwidth(d) + 0.002;
	return 1.0 - smoothstep(w, w + aa, d);
}

void fragment() {
	int code = int(UV.x + 0.5);
	vec3 col = COLOR.rgb;
	float a = COLOR.a;
	// which way this face points: the surface (up) or a falling sheet (sideways)
	vec3 dn = normalize(cross(dFdx(world_pos), dFdy(world_pos)));
	bool falling = abs(dn.y) < 0.5;
	if (code == 19 && falling) {
		// a waterfall: a sheet of blue paper folded like a fan (vertical
		// pleats, alternately lit and shaded), sliding down, foam strokes on it
		float across = abs(dn.x) > 0.5 ? world_pos.z : world_pos.x;
		float pleat = fract(across * 4.0);
		float lit = pleat < 0.5 ? 1.0 : 0.78;
		col = mix(vec3(0.24, 0.52, 0.90), vec3(0.40, 0.68, 0.98), step(0.5, fract(world_pos.y * 1.5 + TIME * 1.2 + floor(across * 4.0) * 0.37))) * lit;
		col *= 1.0 - 0.25 * line_mask(min(pleat, abs(pleat - 0.5)), 0.03);                   // the creases
		float foam = line_mask(abs(fract(world_pos.y * 0.8 + TIME * 1.6 + hash12(vec2(floor(across * 4.0), 1.0))) - 0.5), 0.05);
		col = mix(col, vec3(0.97, 0.98, 1.0), foam * step(0.55, hash12(vec2(floor(across * 4.0), floor(world_pos.y * 0.8 + TIME * 1.6)))));
		a = 0.9;
	} else if (code == 19) {
		vec2 g = world_pos.xz;
		// three cut-paper wave layers, darkest at the bottom
		vec3 deep = vec3(0.13, 0.34, 0.72);
		vec3 mid = vec3(0.22, 0.50, 0.88);
		vec3 light = vec3(0.42, 0.70, 0.98);
		float w1 = g.y * 0.9 + 0.22 * sin(g.x * 1.6 + TIME * 0.5) + 0.1 * sin(g.x * 4.1 - TIME * 0.3);
		float w2 = g.y * 0.9 + 0.22 * sin(g.x * 1.6 + 2.1 - TIME * 0.4) + 0.1 * sin(g.x * 3.3 + TIME * 0.35) + 0.45;
		float b1 = fract(w1 + TIME * 0.05);
		float b2 = fract(w2 + TIME * 0.035);
		col = deep;
		float on1 = step(0.45, b1);
		col = mix(col, mid, on1);
		col *= 1.0 - 0.25 * (1.0 - on1) * (1.0 - smoothstep(0.0, 0.08, 0.45 - b1));   // shadow under the layer above
		float on2 = step(0.72, b2);
		col *= 1.0 - 0.22 * (1.0 - on2) * on1 * (1.0 - smoothstep(0.0, 0.07, 0.72 - b2));
		col = mix(col, light, on2);
		col *= 1.0 + 0.12 * line_mask(min(abs(b1 - 0.45), abs(b2 - 0.72)), 0.012);    // the cut edges catch the light
		// crinkled cellophane laid over the paper: little facets that glint
		vec2 cq = g * 2.3;
		vec2 ci = floor(cq);
		float glint = hash12(ci + floor(TIME * 0.6));
		vec2 cf = fract(cq) - 0.5;
		float facet = step(cf.x, cf.y) * 0.5 + step(-cf.x, cf.y) * 0.5;
		col *= 0.985 + 0.035 * facet;
		col = mix(col, vec3(0.92, 0.97, 1.0), 0.25 * step(0.95, glint) * facet);
		// drawn ripples: little white arcs, like an illustration's wave marks
		vec2 wq = g * vec2(0.9, 1.4) + vec2(TIME * 0.12, 0.0);
		vec2 wi = floor(wq);
		vec2 wf = fract(wq) - vec2(0.5, 0.55);
		float mark = step(0.62, hash12(wi + 7.0));
		float arc = abs(length(wf * vec2(1.0, 1.6)) - 0.22);
		col = mix(col, vec3(0.97, 0.98, 1.0), mark * line_mask(arc, 0.035) * step(0.0, wf.y));
		// white paper foam along the bank (only on the surface, facing up)
		ivec3 c = ivec3(floor(world_pos - vec3(0.0, 0.05, 0.0)));
		vec3 f = fract(world_pos);
		float near = 9.0;
		if (solid_in(c + ivec3(1, 0, 0)) > 0.5) near = min(near, 1.0 - f.x);
		if (solid_in(c + ivec3(-1, 0, 0)) > 0.5) near = min(near, f.x);
		if (solid_in(c + ivec3(0, 0, 1)) > 0.5) near = min(near, 1.0 - f.z);
		if (solid_in(c + ivec3(0, 0, -1)) > 0.5) near = min(near, f.z);
		float edge = 0.16 + 0.06 * sin((g.x + g.y) * 7.0 + TIME * 1.2);
		float foam = 1.0 - step(edge, near);
		col = mix(col, vec3(0.97, 0.97, 0.94), foam);
		col *= 1.0 - 0.3 * (1.0 - foam) * (1.0 - smoothstep(0.0, 0.06, near - edge)) * step(near, 2.0);
		a = mix(0.8, 0.96, foam);
	} else if (code == 7) {
		// plastic wrap (glass, team gates): clear film stretched over the block,
		// tinted by what it is; long crinkles where it was pulled taut, a
		// bright sheen along them, and milkier where it folds over an edge or
		// is seen at a glance (fresnel)
		vec3 fn = abs(dn.x) > 0.5 ? vec3(sign(dn.x), 0, 0) : (abs(dn.y) > 0.5 ? vec3(0, sign(dn.y), 0) : vec3(0, 0, sign(dn.z)));
		vec2 q = abs(fn.y) > 0.5 ? world_pos.xz : (abs(fn.x) > 0.5 ? world_pos.zy : world_pos.xy);
		vec3 V = normalize(CAMERA_POSITION_WORLD - world_pos);
		float fres = pow(1.0 - abs(dot(V, fn)), 3.0);
		vec2 lq = vec2(q.x * 0.8 + q.y * 1.9, q.y * 0.35 - q.x * 0.2);   // stretched diagonally
		float crinkle = vnoise(lq * 3.0) * 0.65 + vnoise(lq * 7.3 + 4.1) * 0.35;
		float crease = line_mask(abs(crinkle - 0.5), 0.025);
		float sheen = pow(max(0.0, 1.0 - abs(crinkle - 0.62) * 6.0), 4.0);
		vec2 f = fract(q);
		float rim = 1.0 - smoothstep(0.0, 0.06, min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y)));
		col = mix(col * 1.1, vec3(1.0), 0.55 * sheen + 0.3 * crease + 0.12 * rim);
		a = clamp(0.1 + 0.22 * fres + 0.42 * sheen + 0.22 * crease + 0.18 * rim, 0.0, 0.85);
	}
	ALBEDO = col;
	ALPHA = a;
}
