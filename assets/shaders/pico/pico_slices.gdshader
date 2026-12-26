shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_disabled;
// Stacked cardboard: the model built up from sheets of corrugated board, cut
// out and glued flat on each other, then painted. Every side shows the ends.
#include "pico_common.gdshaderinc"

uniform float thick = 0.135;      // one sheet of board

void vertex() {
	PICO_VERTEX
}

void fragment() {
	vec2 p = sheet();
	float e = edge();
	vec3 c = texture(tex, UV).rgb;
	float k = at.y / thick + 0.35;
	float id = floor(k);
	float y = k - id;
	float n = seen(p, thick * 0.5);
	// two flat liners and the flute waving between them, the hollows in shadow
	float wave = abs(y - 0.55 - 0.26 * sin(p.x * 46.0 + hash(vec2(id, 3.0)) * 40.0));
	float solid = max(1.0 - smoothstep(0.10, 0.2, wave), smoothstep(0.80, 0.88, y) + 1.0 - smoothstep(0.2, 0.28, y));
	vec3 paint = c * (0.86 + 0.26 * hash(vec2(id, 9.0)));
	vec3 ends = mix(paint * 0.36, mix(paint, kraft * 1.2, 0.16), clamp(solid, 0.0, 1.0));
	ends = mix(ends, kraft * 1.25, smoothstep(0.86, 0.92, y) * 0.75);
	ends *= smoothstep(0.0, 0.1, y) * 0.65 + 0.35;
	vec3 top = mix(c * (0.94 + 0.08 * sin(p.x * 34.0)), kraft * 1.2, 1.0 - smoothstep(0.02, 0.035, e));
	c = abs(face.y) > 0.75 ? top : mix(paint * 0.8, ends, n);
	PICO_OUT(c)
}
