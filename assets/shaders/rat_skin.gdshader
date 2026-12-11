shader_type spatial;
render_mode cull_back, diffuse_burley;

// Photo level: a rat's bare skin (tail, ears, paws, nose). Soft, slightly
// waxy, light shows through thin parts (ears); the tail has its rings of
// scales and sways along its length (UV.y = 0 at the root .. 1 at the tip).

uniform vec3 skin_color : source_color = vec3(0.78, 0.5, 0.46);
uniform float rings = 0.0;      // tail: scale rings along UV.y
uniform float sway = 0.0;       // tail: how far the tip swings
uniform float through = 0.3;    // light through the part (ears)
uniform float phase = 0.0;

void vertex() {
	float t = UV.y;
	VERTEX.x += sin(TIME * 2.3 + phase + t * 4.0) * sway * t * t;
	VERTEX.y += sin(TIME * 1.7 + phase * 1.3 + t * 3.0) * sway * 0.35 * t * t;
}

void fragment() {
	float r = rings > 0.0 ? 0.5 + 0.5 * sin(UV.y * rings * 6.2832) : 1.0;
	ALBEDO = skin_color * mix(0.82, 1.0, r);
	ROUGHNESS = mix(0.62, 0.42, r);
	SPECULAR = 0.4;
	BACKLIGHT = skin_color * through;
	RIM = 0.2;
}
