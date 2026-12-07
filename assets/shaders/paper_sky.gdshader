shader_type sky;

// A theatre backdrop (experimental papercraft): a painted canvas sky in broad
// brush strokes, from blue overhead to warm cream at the horizon, with rows of
// cut-out cardboard hills standing in front of it (each row a flat with its
// own shade, dropping a soft shadow on the row behind) and a cut-paper sun.
// At night (the Mechanical Menagerie) the sun is swapped for a cut-paper
// moon made of cheese - a golden disc with punched holes - and a few paper
// stars come out. Paper-cutout clouds hang in front of it on strings (PaperProps).

uniform vec3 top_color = vec3(0.20, 0.45, 0.86);
uniform vec3 horizon_color = vec3(0.62, 0.80, 0.96);
uniform vec3 ground_color = vec3(0.86, 0.80, 0.68);
uniform vec3 sun_color = vec3(1.0, 0.86, 0.46);
uniform vec3 moon_color = vec3(1.0, 0.80, 0.25);   // golden cheese (warmer than the cheese blocks: the night wash cools it back)
uniform vec3 night_top = vec3(0.07, 0.11, 0.30);
uniform vec3 night_horizon = vec3(0.24, 0.30, 0.52);
uniform float night : hint_range(0.0, 1.0) = 0.0;  // 0 day (the sun) .. 1 night (the cheese moon)

const float DISC = 0.08;   // the sun's and moon's radius, in direction units

// the holes punched in the cheese moon: centre (in disc radii) and radius
const vec3 HOLES[6] = vec3[](
	vec3(-0.38, 0.30, 0.20), vec3(0.30, 0.46, 0.13), vec3(0.18, -0.30, 0.23),
	vec3(-0.30, -0.42, 0.11), vec3(0.62, -0.02, 0.09), vec3(-0.66, -0.06, 0.08));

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
	vec3 col = mix(mix(horizon_color, night_horizon, night), mix(top_color, night_top, night), pow(clamp(h * 1.6, 0.0, 1.0), 0.7));
	// broad horizontal brush strokes and canvas grain
	float stroke = noise(vec3(az * 3.0, h * 40.0, 0.0)) * 0.6 + noise(vec3(az * 9.0, h * 90.0, 3.0)) * 0.4;
	col *= 0.95 + 0.08 * stroke;
	col *= 0.985 + 0.03 * noise(EYEDIR * 160.0);
	// paper stars at night: small four-pointed cut-outs, sparse, high in the sky
	if (night > 0.0 && h > 0.12) {
		vec3 cell = floor(EYEDIR * 24.0);
		float pick = hash(cell + 7.1);
		if (pick > 0.9) {
			vec3 c = normalize((cell + 0.5 + (vec3(hash(cell + 1.3), hash(cell + 2.9), hash(cell + 4.7)) - 0.5) * 0.4) / 24.0);
			vec3 q = EYEDIR - c;
			vec3 t1 = normalize(cross(c, vec3(0.0, 1.0, 0.0)));
			vec3 t2 = cross(t1, c);
			vec2 sp = abs(vec2(dot(q, t1), dot(q, t2))) * 24.0 / (0.6 + 0.6 * hash(cell + 5.5));
			float star = 1.0 - smoothstep(0.004, 0.008, sp.x * sp.y + (sp.x + sp.y) * 0.012 - 0.0004);   // (a pinched four-point shape)
			star *= 1.0 - smoothstep(0.08, 0.1, max(sp.x, sp.y));
			star *= smoothstep(0.12, 0.3, h) * (0.6 + 0.4 * hash(cell + 9.4));
			col = mix(col, vec3(1.0, 0.95, 0.78), star * night);
		}
	}
	// the sun: a flat paper disc with a darker cut rim and a soft glow
	float d = distance(EYEDIR, LIGHT0_DIRECTION);
	if (LIGHT0_ENABLED) {
		vec3 day = col;
		day += sun_color * 0.1 * (1.0 - smoothstep(0.08, 0.35, d));
		day = mix(day, sun_color, 1.0 - smoothstep(0.075, DISC, d));
		day = mix(day, sun_color * 0.72, (1.0 - smoothstep(0.004, 0.008, abs(d - DISC))) * 0.8);
		// the moon: the same paper disc in cheese, with holes punched through
		// (each hole a darker cut, shaded under its top edge as a hole in thick
		// card is) and a pale glow round it
		vec3 nite = col;
		if (night > 0.0) {
			vec3 L = normalize(LIGHT0_DIRECTION);
			vec3 tx = normalize(cross(L, vec3(0.0, 1.0, 0.0)));
			vec3 ty = cross(tx, L);
			vec2 p = vec2(dot(EYEDIR - L, tx), dot(EYEDIR - L, ty)) / DISC;   // (on the disc: -1..1)
			nite += moon_color * 0.09 * (1.0 - smoothstep(0.08, 0.38, d));
			vec3 face = moon_color * (0.94 + 0.08 * noise(vec3(p * 9.0, 2.0)));   // (paper grain)
			face *= 1.0 - 0.10 * smoothstep(0.3, 1.0, length(p - vec2(-0.25, 0.3)));   // (a soft roll to the lower edge)
			for (int i = 0; i < 6; i++) {
				vec2 hc = HOLES[i].xy;
				float hr = HOLES[i].z;
				float in_hole = 1.0 - smoothstep(hr - 0.025, hr, length(p - hc));
				vec3 hole = moon_color * mix(0.58, 0.8, smoothstep(hr, -hr, (p - hc).y));   // (dark under the top edge, lighter below)
				face = mix(face, hole, in_hole);
			}
			nite = mix(nite, face, 1.0 - smoothstep(0.075, DISC, d));
			nite = mix(nite, moon_color * 0.66, (1.0 - smoothstep(0.004, 0.008, abs(d - DISC))) * 0.85);   // (the cut rim)
		}
		col = mix(day, nite, night);
	}
	// the faintest far range, painted on the backdrop (the near hills are real flats: PaperBackdrop)
	vec3 far_c = mix(horizon_color, vec3(0.55, 0.68, 0.72), 0.55);
	float e1 = hills(az, 1.3, 0.05, 3.0);   // a far hazy range behind the backdrop flats
	if (h < e1) col = far_c * (0.97 + 0.05 * noise(vec3(az * 20.0, h * 30.0, 1.0)));
	if (h < 0.0) col = mix(far_c, ground_color, 0.5);
	COLOR = col;
}
