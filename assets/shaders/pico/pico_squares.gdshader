shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_disabled;
// Paper squares: every pixel Beani drew is its own little square of card,
// cut out and glued down with a gap round it.
#include "pico_common.gdshaderinc"

void vertex() {
	PICO_VERTEX
}

void fragment() {
	vec2 p = sheet();
	float e = edge();
	vec3 c = texture(tex, UV).rgb;
	vec2 q = UV * vec2(textureSize(tex, 0));
	vec2 id = floor(q);
	vec2 f = q - id - 0.5;
	f = turned(f, (hash(id) - 0.5) * 0.22) + (vec2(hash(id + 3.0), hash(id + 8.0)) - 0.5) * 0.07;
	c = texelFetch(tex, ivec2(id), 0).rgb;
	float d = max(abs(f.x), abs(f.y));
	float px = clamp(length(fwidth(q)), 0.02, 0.5);
	float n = smoothstep(0.7, 0.3, length(fwidth(q)));
	vec3 tile = c * (0.84 + 0.30 * hash(id + 21.0));
	tile = mix(tile, cream, 0.42 * smoothstep(0.33, 0.35 + px * 0.5, max(-f.x, -f.y)));       // two pale cut sides
	tile *= 1.0 - 0.34 * smoothstep(0.32, 0.36 + px * 0.5, max(f.x, f.y));                   // two in shade
	vec3 under = mix(kraft * 0.42, c * 0.35, 0.35);
	c = mix(c * 0.95, mix(tile, under, smoothstep(0.42 - px * 0.4, 0.43 + px * 0.4, d)), n);
	PICO_OUT(c)
}
