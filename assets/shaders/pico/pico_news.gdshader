shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_disabled;
// Papier-mache: torn strips of newspaper pasted on every which way, then
// washed with thin paint, so the columns of print still show.
#include "pico_common.gdshaderinc"

void vertex() {
	PICO_VERTEX
}

vec4 strips(vec2 p, vec3 c) {
	// the top strip here: its paper (rgb) and its own torn edge (a)
	vec3 paper = cream;
	float rim = 1.0;
	for (int i = 0; i < 4; i++) {
		float fi = float(i);
		float a = fi * 0.83 + 0.25;
		vec2 q = turned(p, a) + fi * 1.7;
		vec2 size = vec2(1.15, 0.36);
		vec2 id = floor(q / size + vec2(hash(vec2(floor(q.y / size.y), fi)), 0.0));
		vec2 f = q / size + vec2(hash(vec2(floor(q.y / size.y), fi)), 0.0) - id;
		if (hash(id + fi * 31.0) < 0.42 && i > 0) { continue; }
		float d = min(min(f.x, 1.0 - f.x) * size.x, min(f.y, 1.0 - f.y) * size.y) - noise(q * 16.0) * 0.022;
		if (d < 0.0) { continue; }
		// lines of print: words, spaces and the odd headline
		float big = step(0.80, hash(id + 5.0));
		float row = mix(0.046, 0.12, big);
		float ry = q.y / row;
		float word = step(0.30, hash(vec2(floor(q.x / (row * 1.15) + hash(vec2(floor(ry), 3.0))), floor(ry)) + id));
		float ink = word * step(0.28, fract(ry)) * step(fract(ry), 0.78) * step(0.05, d);
		paper = cream * (0.86 + 0.18 * hash(id + 2.0));
		paper *= 1.0 - ink * mix(0.60, 0.72, big) * seen(p, row);
		rim = d;
	}
	return vec4(paper, rim);
}

void fragment() {
	vec2 p = sheet();
	float e = edge();
	vec3 c = texture(tex, UV).rgb;
	vec4 s = strips(p, c);
	c = mix(s.rgb * mix(vec3(luma(c)), c, 1.15) * 1.18, s.rgb * mix(vec3(luma(c)), c, 0.8), 0.18) + c * 0.04;
	c = mix(c, s.rgb * 0.98, 0.10);
	c *= 0.62 + 0.38 * smoothstep(0.0, 0.028, s.a);
	PICO_OUT(c)
}
