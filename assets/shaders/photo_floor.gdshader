shader_type spatial;
render_mode cull_back;

// The surface the set stands on in the Photo look (in place of the paper
// sea): a wooden desk, a concrete yard, wet asphalt, or open water.

#include "res://assets/shaders/photo_common.gdshaderinc"

uniform vec3 color : source_color = vec3(0.35, 0.22, 0.12);
uniform int layer = 5;
uniform float scale = 0.035;
uniform float rough_mul = 1.0;
uniform float wet = 0.0;
uniform float water = 0.0;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 uv = world_pos.xz * scale;
	vec3 col = color;
	float rough;
	vec2 nm;
	if (water > 0.5) {
		vec2 r1 = texture(tex_b, vec3(uv * 2.0 + TIME * vec2(0.011, 0.007), float(L_CAP))).rg * 2.0 - 1.0;
		vec2 r2 = texture(tex_b, vec3(uv * 5.0 - TIME * vec2(0.009, 0.014), float(L_SOIL))).rg * 2.0 - 1.0;
		nm = (r1 + r2 * 0.5) * 0.3;
		rough = 0.05;
	} else {
		vec4 ta = texture(tex_a, vec3(uv, float(layer)));
		vec4 tb = texture(tex_b, vec3(uv, float(layer)));
		float macro = texture(tex_a, vec3(uv * 0.17 + 0.4, float(L_SOIL))).a;
		col *= ta.rgb * 2.0 * (0.8 + 0.4 * macro);
		nm = tb.rg * 2.0 - 1.0;
		float pool = smoothstep(0.55, 0.4, ta.a * 0.5 + macro * 0.6) * wet;
		rough = mix(tb.b * rough_mul * mix(1.0, 0.6, wet), 0.04, pool);
		col *= mix(1.0, 0.6, wet);
		nm *= 1.0 - pool;
		AO = tb.a;
	}
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(nm.x, 1.0, nm.y)), 0.0)).xyz);
	ALBEDO = col;
	ROUGHNESS = clamp(rough, 0.03, 1.0);
	SPECULAR = 0.5;
}
