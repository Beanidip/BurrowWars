shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_disabled;
// Printed on a cardboard box: the ink sits on brown kraft, the flutes show
// through as faint ribs, and every cut edge shows the wavy inside.
#include "pico_common.gdshaderinc"

uniform float band = 0.06;      // how wide the cut edge is

void vertex() {
	PICO_VERTEX
}

void fragment() {
	vec2 p = sheet();
	float e = edge();
	vec3 ink = texture(tex, UV).rgb;
	// ink soaks into brown board: whites go tan, colours go earthy
	vec3 board = kraft;
	vec3 c = mix(ink * mix(vec3(1.0), board, 0.45), board, 0.1) * 1.25;
	float rib = 0.5 + 0.5 * sin(p.x * 80.0);
	c *= 0.86 + 0.2 * rib;
	if (detail > 0.5) {
		c = fibres(c, p);
		c = mix(c, board, smoothstep(0.7, 0.86, noise(p * 13.0)) * 0.55);     // (where the print missed)
	}
	// the cut edge: two liners with the flute waving between them
	vec2 g = vec2(dFdx(e), dFdy(e));
	vec3 way = normalize(dFdx(at) * g.x + dFdy(at) * g.y + 1e-6);
	float along = dot(at, cross(face, way));
	float t = e / band;
	float wave = 1.0 - smoothstep(0.1, 0.26, abs(t - 0.5 - 0.32 * sin(along * 88.0)));
	float liner = max(1.0 - smoothstep(0.1, 0.2, t), 1.0 - smoothstep(0.1, 0.2, abs(t - 1.0)));
	vec3 cut = mix(kraft * 0.3, kraft * 1.25, max(wave, liner));
	c = mix(cut, c, smoothstep(1.0, 1.12, t));
	PICO_OUT(c)
}
