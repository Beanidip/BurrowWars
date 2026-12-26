shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_disabled;
// All four together: Beani's picture on construction paper (look 2), glued to
// corrugated board (3), torn back along the edges with a white furry rim so
// the board's wavy inside shows (4). The pale cut-out edge (5) is the outline.
// From the edge inward: flutes, then the tear, then the print.
#include "pico_common.gdshaderinc"

uniform float band = 0.06;       // how wide the strip of flutes is
uniform float wear = 1.0;        // the strip and the tear together: less on a model with thin parts (the shield)
uniform float trim = 1.0;        // the same, for a whole look (look 14 tears less, so the picture shows more)
uniform float ragged = 1.0;      // how unevenly it tore (0: a straight pale line)
uniform float ribs = 0.07;       // how much the flutes press through the print
uniform float saturation = 1.12;

void vertex() {
	PICO_VERTEX
}

void fragment() {
	vec2 p = sheet();
	float w = max(wear * trim, 0.42);
	float e = edge() / w;
	// 2: the print on its paper
	vec3 c = texture(tex, UV).rgb;
	c *= 0.95 + 0.08 * hash(floor(face.xy * 3.0 + face.z * 7.0 + 0.5));
	if (detail > 0.5) {
		c = fibres(c, p);
	}
	c *= 1.0 + ribs * sin(p.x * 80.0);
	c = mix(vec3(luma(c)), c, saturation);
	// 3: the board under it, two liners with the flute waving between them
	vec2 g = vec2(dFdx(e), dFdy(e));
	vec3 way = normalize(dFdx(at) * g.x + dFdy(at) * g.y + 1e-6);
	float along = dot(at, cross(face, way));
	float t = e / band;
	float wave = 1.0 - smoothstep(0.12, 0.28, abs(t - 0.5 - 0.3 * sin(along * 72.0 / w)));
	float liner = max(1.0 - smoothstep(0.08, 0.2, t), smoothstep(0.84, 0.96, t));
	vec3 board = mix(kraft * 0.34, kraft * 1.15, max(wave, liner));
	// 4: the tear, never past the flutes' inner liner
	float rag = (noise(p * 13.0) * 0.05 + noise(p * 45.0) * 0.022) * ragged;
	float tear = e - band - rag;
	vec3 white = cream * (0.9 + 0.12 * noise(p * 80.0));
	c = mix(white, c, smoothstep(0.014, 0.022, tear));
	c = mix(board, c, smoothstep(-0.003, 0.003, tear));
	PICO_OUT(c)
}
