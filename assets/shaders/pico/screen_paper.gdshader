shader_type canvas_item;
// The whole picture printed on paper: fibres over everything, colours pulled
// into a few flat inks, a warm cast.

uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform float strength : hint_range(0.0, 1.0) = 1.0;

float hash(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec3 plain = texture(screen_tex, SCREEN_UV).rgb;
	vec2 p = SCREEN_UV / SCREEN_PIXEL_SIZE * (720.0 * SCREEN_PIXEL_SIZE.y);   // (the same grain at every resolution)
	float grain = noise(p * vec2(0.09, 0.62)) * 0.5 + noise(p * vec2(0.42, 0.42)) * 0.3 + hash(floor(p)) * 0.2;
	vec3 c = plain;
	float l = max(dot(c, vec3(0.299, 0.587, 0.114)), 0.001);
	float steps = 9.0;
	float q = (floor(l * steps + (grain - 0.5) * 0.35) + 0.5) / steps;   // (the bands break up along the grain)
	c *= mix(1.0, q / l, 0.4);
	c = mix(c, c * vec3(1.05, 1.0, 0.9) + vec3(0.02, 0.012, 0.0), 0.8);
	c *= 0.88 + 0.23 * grain;
	COLOR = vec4(mix(plain, clamp(c, 0.0, 1.0), strength), 1.0);
}
