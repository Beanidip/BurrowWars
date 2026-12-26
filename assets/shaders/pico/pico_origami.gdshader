shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_disabled;
// Folded origami: the sheet creased into a grid of triangles, so every facet
// catches the light its own way, with a worn pale line on each fold.
#include "pico_common.gdshaderinc"

uniform float fold = 0.46;       // one triangle

void vertex() {
	PICO_VERTEX
}

void fragment() {
	vec2 p = sheet();
	float e = edge();
	vec3 c = texture(tex, UV).rgb;
	vec2 q = vec2(p.x - p.y * 0.577, p.y * 1.155) / fold + 0.2;
	vec2 id = floor(q);
	vec2 f = q - id;
	float up = step(1.0, f.x + f.y);
	float near = min(min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y)), abs(f.x + f.y - 1.0) * 0.8) * fold;
	float tilt = mix(-0.24, 0.24, up) + (hash(id + up * 17.0) - 0.5) * 0.42;
	c = c * (1.0 + tilt) + max(tilt, 0.0) * 0.12;
	c *= 1.0 - 0.16 * smoothstep(0.02, 0.10, near) * (1.0 - up);
	c = mix(cream, c, smoothstep(0.004, 0.013, near) * 0.62 + 0.38);
	c = mix(cream, c, smoothstep(0.018, 0.03, e));
	PICO_OUT(c)
}
