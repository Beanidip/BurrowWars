shader_type sky;

// A painted paper sky (experimental papercraft): a soft watercolour wash
// from blue overhead to warm cream at the horizon, paper grain over it, and
// a cut-paper sun with an inked rim.

uniform vec3 top_color = vec3(0.47, 0.70, 0.90);
uniform vec3 horizon_color = vec3(0.95, 0.90, 0.78);
uniform vec3 ground_color = vec3(0.86, 0.80, 0.68);
uniform vec3 sun_color = vec3(1.0, 0.86, 0.46);

float hash(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float noise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void sky() {
	float h = EYEDIR.y;
	vec3 col = h > 0.0 ? mix(horizon_color, top_color, pow(clamp(h * 1.6, 0.0, 1.0), 0.7)) : ground_color;
	// watercolour blotches and paper grain
	col *= 0.96 + 0.06 * noise(EYEDIR * 6.0) + 0.03 * noise(EYEDIR * 90.0);
	// the sun: a flat paper disc with an inked edge
	float d = distance(EYEDIR, LIGHT0_DIRECTION);
	if (LIGHT0_ENABLED) {
		col = mix(col, sun_color, 1.0 - smoothstep(0.075, 0.08, d));
		col = mix(col, vec3(0.55, 0.36, 0.18), (1.0 - smoothstep(0.004, 0.008, abs(d - 0.08))) * 0.8);
		col += sun_color * 0.08 * (1.0 - smoothstep(0.08, 0.3, d));
	}
	COLOR = col;
}
