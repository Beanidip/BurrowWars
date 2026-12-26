shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_disabled;
// Wax crayon: scribbled in on white paper, thick where the crayon went twice,
// with a heavy darker line round every side.
#include "pico_common.gdshaderinc"

void vertex() {
	PICO_VERTEX
}

void fragment() {
	vec2 p = sheet();
	float e = edge();
	vec3 c = texture(tex, UV).rgb;
	float turn = 0.72 + 0.25 * hash(face.xy * 7.0 + face.z);
	vec2 q = turned(p, turn);
	q.x += sin(q.y * 5.0) * 0.03;
	float stroke = 0.5 + 0.5 * sin((q.x + noise(q * vec2(4.0, 1.6)) * 0.12) * 62.0);
	float tooth = noise(p * 46.0) * 0.6 + noise(p * 90.0) * 0.4;      // the paper's grain
	float wax = smoothstep(0.30, 0.62, stroke * 0.55 + tooth * 0.42 + noise(q * vec2(3.0, 1.0) + 7.0) * 0.32);
	vec3 paper = cream * 1.02;
	vec3 deep = mix(vec3(luma(c)), c, 1.2);
	float twice = smoothstep(0.62, 0.95, stroke * 0.6 + noise(q * 5.0) * 0.6);
	c = mix(paper, deep * (1.0 - 0.2 * twice), wax * 0.94 + 0.02);
	float w = 0.052 + (noise(at.xy * 7.0 + at.z * 5.0) - 0.5) * 0.045;
	float line = (1.0 - smoothstep(w, w + 0.018, e)) * smoothstep(0.18, 0.4, tooth + 0.12);
	c = mix(c, deep * 0.34, line);
	PICO_OUT(c)
}
