shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_disabled;
// Quilling: thin strips of paper rolled into coils and glued down side by
// side, seen end on.
#include "pico_common.gdshaderinc"

uniform float coil = 0.34;

void vertex() {
	PICO_VERTEX
}

void fragment() {
	vec2 p = sheet();
	float e = edge();
	vec3 c = texture(tex, UV).rgb;
	vec2 q = p / coil;
	q.x += 0.5 * mod(floor(q.y), 2.0);
	vec2 id = floor(q);
	vec2 f = (q - id - 0.5) * 2.0;
	float r = length(f);
	float turns = 3.0;
	float a = atan(f.y, f.x) / 6.2832 + hash(id);
	float wind = abs(fract(r * turns - a) - 0.5) * 2.0;
	float n = seen(p, coil * 0.2);
	vec3 strip = mix(c * 1.12, cream, 0.20) * (0.92 + 0.16 * hash(id + 3.0));
	vec3 hollow = c * 0.42;
	vec3 coiled = mix(strip, hollow, smoothstep(0.42, 0.66, wind) * n + 0.4 * (1.0 - n));
	coiled = mix(coiled, mix(c, cream, 0.50), smoothstep(0.84, 0.88, r));
	c = mix(coiled, c * 0.36, smoothstep(0.96, 1.0, r));
	PICO_OUT(c)
}
