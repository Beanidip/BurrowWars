shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_disabled;
// Woven paper: strips of the picture laced over and under each other, like a
// paper basket.
#include "pico_common.gdshaderinc"

uniform float strip = 0.2;

void vertex() {
	PICO_VERTEX
}

void fragment() {
	vec2 p = sheet();
	float e = edge();
	vec3 c = texture(tex, UV).rgb;
	vec2 q = turned(p, 0.7854) / strip;
	vec2 id = floor(q);
	vec2 f = q - id - 0.5;
	float over = mod(id.x + id.y, 2.0);
	vec2 s = over > 0.5 ? f : f.yx;                 // x: across the strip on top, y: along it
	float which = over > 0.5 ? id.x : id.y + 40.0;
	float n = seen(p, strip * 0.4);
	vec3 paper = c * (0.88 + 0.22 * hash(vec2(which, 4.0)));
	paper = over > 0.5 ? paper : mix(paper, cream, 0.24);
	paper *= 1.0 - 0.45 * smoothstep(0.24, 0.5, abs(s.y));     // (it dips under the next one)
	paper = mix(paper, cream, (smoothstep(0.35, 0.37, abs(s.x)) - smoothstep(0.40, 0.42, abs(s.x))) * 0.75);
	paper = mix(paper, c * 0.22, smoothstep(0.42, 0.45, abs(s.x)));
	c = mix(c * 0.9, paper, n);
	c = mix(mix(c, cream, 0.75), c, smoothstep(0.03, 0.042, e));
	PICO_OUT(c)
}
