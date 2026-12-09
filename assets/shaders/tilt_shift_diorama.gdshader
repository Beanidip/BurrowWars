shader_type canvas_item;
// The loading screen's miniature look (LoadingScreen): the screen behind it
// seen as a tabletop diorama - a sharp horizontal band of focus across the
// middle, a smooth blur ramp to the top and bottom edges, a little colour pop
// (more saturation, warm contrast) and a soft warm vignette.
//
// `taps` follows the Graphics level (Graphics.PROFILES "tilt_taps"): 9 on
// Papercraft, 5 on Smooth and Papercraft Lite, 0 on Potato (no blur: just the
// colour pop and the vignette). `strength` fades the whole effect (0 = the
// plain picture), so the loading screen can hand over to the game smoothly.

uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform int taps = 9;
uniform float strength : hint_range(0.0, 1.0) = 1.0;
uniform float focus_y = 0.5;          // the middle of the sharp band (0 top .. 1 bottom)
uniform float focus_half = 0.175;     // half its height: the band is 35% of the screen
uniform float ramp = 0.3;             // how far the blur takes to reach full strength
uniform float blur_px = 7.0;          // the widest blur, in pixels (at 720 lines; it scales)
uniform float saturation = 1.13;
uniform float contrast = 1.07;
uniform vec3 warmth = vec3(1.045, 1.0, 0.93);
uniform float vignette = 0.42;

void fragment() {
	vec2 uv = SCREEN_UV;
	float away = abs(uv.y - focus_y);
	float b = smoothstep(focus_half, focus_half + ramp, away);
	// the blur grows with the screen so it looks the same at any size
	vec2 px = SCREEN_PIXEL_SIZE * blur_px * b * (1.0 / (SCREEN_PIXEL_SIZE.y * 720.0));
	vec3 c = texture(screen_tex, uv).rgb;
	if (taps >= 9 && b > 0.001) {
		// two rings round the middle, the outer one turned 45 degrees
		vec3 s = c * 0.2;
		s += texture(screen_tex, uv + px * vec2(0.5, 0.0)).rgb * 0.1;
		s += texture(screen_tex, uv + px * vec2(-0.5, 0.0)).rgb * 0.1;
		s += texture(screen_tex, uv + px * vec2(0.0, 0.5)).rgb * 0.1;
		s += texture(screen_tex, uv + px * vec2(0.0, -0.5)).rgb * 0.1;
		s += texture(screen_tex, uv + px * vec2(0.707, 0.707)).rgb * 0.1;
		s += texture(screen_tex, uv + px * vec2(-0.707, 0.707)).rgb * 0.1;
		s += texture(screen_tex, uv + px * vec2(0.707, -0.707)).rgb * 0.1;
		s += texture(screen_tex, uv + px * vec2(-0.707, -0.707)).rgb * 0.1;
		c = s;
	} else if (taps >= 5 && b > 0.001) {
		vec3 s = c * 0.2;
		s += texture(screen_tex, uv + px * vec2(0.6, 0.6)).rgb * 0.2;
		s += texture(screen_tex, uv + px * vec2(-0.6, 0.6)).rgb * 0.2;
		s += texture(screen_tex, uv + px * vec2(0.6, -0.6)).rgb * 0.2;
		s += texture(screen_tex, uv + px * vec2(-0.6, -0.6)).rgb * 0.2;
		c = s;
	}
	vec3 plain = texture(screen_tex, uv).rgb;
	// the miniature pop: richer colour, a warm contrast
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(vec3(l), c, saturation);
	c = (c - 0.5) * contrast + 0.5;
	c *= warmth;
	// a soft warm vignette (wider than tall, like a photo of a model)
	vec2 d = (uv - 0.5) * vec2(1.0, 1.25);
	float v = smoothstep(0.32, 0.85, length(d));
	c = mix(c, c * vec3(0.55, 0.42, 0.3), v * vignette);
	COLOR = vec4(mix(plain, clamp(c, 0.0, 1.0), strength), 1.0);
}
