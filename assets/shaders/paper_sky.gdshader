shader_type sky;

// A theatre backdrop (experimental papercraft): a painted canvas sky in broad
// brush strokes, from blue overhead to warm cream at the horizon, with rows of
// cut-out cardboard hills standing in front of it (each row a flat with its
// own shade, dropping a soft shadow on the row behind) and a cut-paper sun.
// Paper-cutout clouds hang in front of it on strings (PaperProps).

uniform vec3 top_color = vec3(0.20, 0.45, 0.86);
uniform vec3 horizon_color = vec3(0.62, 0.80, 0.96);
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

float hills(float az, float seed, float height, float bumps) {
	// the top edge of one row of cut-out hills, as an elevation over the horizon
	return height * (0.55 + 0.25 * sin(az * bumps + seed) + 0.15 * sin(az * bumps * 2.0 + seed * 1.7) + 0.05 * sin(az * bumps * 5.0 + seed * 3.1));
}

void sky() {
	float h = EYEDIR.y;
	float az = atan(EYEDIR.x, EYEDIR.z);
	vec3 col = mix(horizon_color, top_color, pow(clamp(h * 1.6, 0.0, 1.0), 0.7));
	// broad horizontal brush strokes and canvas grain
	float stroke = noise(vec3(az * 3.0, h * 40.0, 0.0)) * 0.6 + noise(vec3(az * 9.0, h * 90.0, 3.0)) * 0.4;
	col *= 0.95 + 0.08 * stroke;
	col *= 0.985 + 0.03 * noise(EYEDIR * 160.0);
	// the sun: a flat paper disc with a darker cut rim and a soft glow
	float d = distance(EYEDIR, LIGHT0_DIRECTION);
	if (LIGHT0_ENABLED) {
		col += sun_color * 0.1 * (1.0 - smoothstep(0.08, 0.35, d));
		col = mix(col, sun_color, 1.0 - smoothstep(0.075, 0.08, d));
		col = mix(col, sun_color * 0.72, (1.0 - smoothstep(0.004, 0.008, abs(d - 0.08))) * 0.8);
	}
	// three rows of cardboard hill flats, far (pale, hazy) to near (deeper)
	vec3 far_c = mix(horizon_color, vec3(0.55, 0.68, 0.72), 0.55);
	vec3 mid_c = vec3(0.50, 0.64, 0.50);
	vec3 near_c = vec3(0.42, 0.58, 0.36);
	float e1 = hills(az, 1.3, 0.16, 3.0);
	float e2 = hills(az, 4.1, 0.11, 5.0);
	float e3 = hills(az, 2.2, 0.065, 7.0);
	if (h < e1) col = far_c * (0.97 + 0.05 * noise(vec3(az * 20.0, h * 30.0, 1.0)));
	if (h < e2) col = mid_c * (0.97 + 0.05 * noise(vec3(az * 24.0, h * 30.0, 2.0)));
	else if (h < e2 + 0.012 && h < e1) col *= 0.85;                  // shadow of the middle flat on the far one
	// a row of cut-paper pine trees along the middle hills
	float ta = az * 40.0;
	float tx = fract(ta) - 0.5;
	float tk = hash(vec3(floor(ta), 1.0, 2.0));
	float th = e2 + (0.03 + 0.03 * tk) * (1.0 - 2.0 * abs(tx) / 0.42);
	if (tk > 0.35 && abs(tx) < 0.42 && h < th && h > e2 - 0.01) col = vec3(0.26, 0.47, 0.30) * (tx > 0.0 ? 0.85 : 1.0);
	if (h < e3) col = near_c * (0.97 + 0.05 * noise(vec3(az * 28.0, h * 30.0, 3.0)));
	else if (h < e3 + 0.012 && h < e2) col *= 0.85;
	if (h < 0.0) col = mix(near_c, ground_color, 0.5);
	COLOR = col;
}
