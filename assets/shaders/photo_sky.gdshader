shader_type sky;

// The Photo look's sky (docs/PHOTOREALISM.md). Four kinds of surroundings
// from one shader, so the same sky also lights the set (ambient + reflections):
//   room = 1   an out-of-focus room: warm walls, a dim ceiling, and a bright
//              window with blinds on the sun's side (The Office Desk, The
//              Bedroom and the other indoor arenas)
//   room = 0   open sky: zenith-to-horizon gradient, sun disc and glow, soft
//              clouds; "storm" adds a heavy overcast (Rat Metropolis' electric
//              twilight, Blade-Rat City's rain clouds lit from below)

uniform float room = 0.0;
uniform vec3 top_color : source_color = vec3(0.16, 0.34, 0.72);
uniform vec3 horizon_color : source_color = vec3(0.62, 0.74, 0.9);
uniform vec3 ground_color : source_color = vec3(0.2, 0.17, 0.14);
uniform vec3 cloud_color : source_color = vec3(1.0, 0.98, 0.95);
uniform float clouds = 0.35;
uniform float storm = 0.0;
uniform vec3 glow_color : source_color = vec3(1.0, 0.5, 0.2);   // a band of light along the horizon (city glow, dusk)
uniform float glow_amount = 0.0;
uniform float sun_size = 0.035;
uniform float energy = 1.0;
uniform float flash = 0.0;                                       // lightning: a pulse through the overcast

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float fbm(vec2 p) {
	float a = 0.5;
	float s = 0.0;
	for (int i = 0; i < 4; i++) {
		s += a * vnoise(p);
		p = p * 2.03 + 17.0;
		a *= 0.5;
	}
	return s;
}

void sky() {
	vec3 d = normalize(EYEDIR);
	vec3 sun = normalize(LIGHT0_DIRECTION);
	vec3 col;
	if (room > 0.5) {
		// walls: warm, brighter toward the window side; ceiling dim; the desk's far edge below
		float h = d.y;
		vec2 sd = normalize(sun.xz + vec2(0.0001));
		float toward = dot(normalize(d.xz + vec2(0.0001)), sd);
		vec3 wall = mix(horizon_color * 0.55, horizon_color, smoothstep(-1.0, 1.0, toward));
		col = mix(wall, top_color, smoothstep(0.25, 0.8, h));
		col = mix(col, ground_color, smoothstep(0.02, -0.25, h));
		// the window: a tall bright pane with slatted blinds, soft-edged (it's out of focus)
		float az = acos(clamp(toward, -1.0, 1.0));
		float pane = smoothstep(0.62, 0.5, az) * smoothstep(0.03, 0.1, h) * smoothstep(0.72, 0.6, h);
		float slat = 0.55 + 0.45 * smoothstep(0.25, 0.75, abs(fract(h * 22.0) - 0.5) * 2.0);
		float mullion = smoothstep(0.012, 0.03, abs(az - 0.02));
		vec3 day = LIGHT0_COLOR * LIGHT0_ENERGY * 1.1 + vec3(0.5, 0.6, 0.8);
		col = mix(col, day * slat * mullion, pane);
		// a second, dimmer window on the far wall
		float pane2 = smoothstep(0.5, 0.38, abs(az - 2.3)) * smoothstep(0.08, 0.14, h) * smoothstep(0.6, 0.5, h);
		col = mix(col, day * 0.35 * slat, pane2 * 0.8);
	} else {
		float h = max(d.y, 0.0);
		col = mix(horizon_color, top_color, pow(h, 0.55));
		col = mix(col, glow_color, glow_amount * pow(1.0 - h, 6.0));
		float sd = max(dot(d, sun), 0.0);
		col += LIGHT0_COLOR * LIGHT0_ENERGY * (0.35 * pow(sd, 24.0) + 0.12 * pow(sd, 4.0));
		if (LIGHT0_ENABLED) {
			col += LIGHT0_COLOR * LIGHT0_ENERGY * 14.0 * smoothstep(cos(sun_size), cos(sun_size * 0.85), sd) * (1.0 - storm);
		}
		if (d.y > -0.02) {
			vec2 p = d.xz / (d.y + 0.18) * 1.6 + TIME * vec2(0.004, 0.002);
			float c = fbm(p);
			float cover = mix(clouds, 0.92, storm);
			float m = smoothstep(1.0 - cover, 1.0 - cover + 0.32, c + 0.15);
			float lit = 0.55 + 0.45 * fbm(p * 2.3 + 5.0);
			vec3 cc = cloud_color * mix(lit, lit * 0.5, storm);
			cc += glow_color * glow_amount * 0.6 * pow(1.0 - h, 2.0);       // lit from below
			cc += vec3(0.75, 0.85, 1.0) * flash * (0.5 + c) * 3.0;           // lightning inside the cloud deck
			col = mix(col, cc, m * smoothstep(-0.02, 0.12, d.y));
		}
		col = mix(col, ground_color, smoothstep(0.0, -0.12, d.y));
	}
	COLOR = col * energy;
}
