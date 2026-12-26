shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_disabled;
// Fuse beads: the picture laid out in little plastic beads, each with its hole.
#include "pico_common.gdshaderinc"

void vertex() {
	PICO_VERTEX
}

void fragment() {
	vec2 p = sheet();
	float e = edge();
	vec3 c = texture(tex, UV).rgb;
	vec2 q = UV * vec2(textureSize(tex, 0)) / 2.0;
	vec2 id = floor(q);
	vec2 f = q - id - 0.5;
	c = texelFetch(tex, ivec2(id * 2.0 + 1.0), 0).rgb;
	float r = length(f);
	float px = clamp(length(fwidth(q)), 0.02, 0.6);
	float n = smoothstep(1.0, 0.45, length(fwidth(q)));
	vec3 bead = c * (0.9 + 0.2 * hash(id));
	bead = mix(bead, vec3(1.0), smoothstep(0.10, 0.04, distance(f, vec2(-0.20, -0.24))) * 0.75);
	bead *= mix(0.68, 1.06, smoothstep(0.50, 0.30, r));
	bead = mix(c * 0.16, bead, smoothstep(0.15 - px * 0.3, 0.15 + px * 0.3, r));
	bead = mix(bead, c * 0.13, smoothstep(0.47 - px * 0.3, 0.47 + px * 0.3, r));
	c = mix(c * 0.72, bead, n);
	PICO_OUT(c)
}
