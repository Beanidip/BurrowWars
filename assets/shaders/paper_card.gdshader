shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_schlick_ggx;

// Craft-table material for everything built from boxes and cylinders rather
// than terrain blocks: the Menagerie's clockwork animals, sentries, the
// colony's tools, the siege machines, traps and gadgets, pickups.
// (PaperKit makes these materials; see docs/papercraft/STYLE_GUIDE.md.)
//
// Lit by the scene's sun and ambient like the terrain, with flat faces (so
// round things fold into facets like scored card), and one of four craft
// materials:
//   0 card    construction paper / painted card: fibres and the odd fleck
//   1 kraft   corrugated cardboard: faint flutes under tan liner
//   2 foil    kitchen foil over card: crumpled facets, a metal sheen
//   3 paint   poster paint on card: dry-brush strokes
//  -1 auto    foil for light greys (steel, tin), card for everything else
// Box meshes get a cut edge: a thin darker rim and a worn, lighter band.

uniform vec4 tint : source_color = vec4(1.0);
uniform int kind = -1;
uniform float rim = 1.0;          // 1 on BoxMesh (its UVs are a 3x2 grid of faces), 0 otherwise
uniform float saturation = 1.12;     // the warm colour lift, as the terrain gets (docs/TECH_AUDIT.md quick win 1; keep at or below 1.22)
uniform float grain = 1.0;        // fibre size: higher is finer (small models)

varying vec3 lp;

void vertex() {
	lp = VERTEX;
}

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float hash13(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash12(i), hash12(i + vec2(1.0, 0.0)), f.x),
		mix(hash12(i + vec2(0.0, 1.0)), hash12(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	// flat, camera-facing normal: every face a flat piece of card
	vec3 n = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	if (dot(n, -VERTEX) < 0.0) n = -n;
	// the face's direction in the model, to lay the grain on it
	vec3 mn = normalize(cross(dFdx(lp), dFdy(lp)));
	vec3 an = abs(mn);
	vec2 p = an.x > an.y && an.x > an.z ? lp.zy : (an.y > an.z ? lp.xz : lp.xy);
	p *= grain;

	vec4 base = tint * COLOR;
	vec3 col = base.rgb;
	float hi = max(col.r, max(col.g, col.b));
	float lo = min(col.r, min(col.g, col.b));
	float sat = (hi - lo) / max(hi, 0.001);
	int k = kind;
	if (k < 0) {
		k = (sat < 0.16 && hi > 0.42) ? 2 : 0;
	}
	// each face its own sheet: a slightly different tone
	col *= 0.95 + 0.08 * hash13(floor(an * 3.0 + 0.5));
	float rough = 0.95;
	float metal = 0.0;
	float spec = 0.12;

	if (k == 2) {
		// crumpled foil: broken facets catching the light
		float c1 = vnoise(p * 11.0);
		float c2 = vnoise(p * 27.0 + 7.0);
		float crumple = c1 * 0.65 + c2 * 0.35;
		vec3 wob = vec3(vnoise(p * 9.0 + 3.0), vnoise(p * 9.0 + 11.0), 0.5) - 0.5;
		n = normalize(n + wob * 0.55);
		col *= 0.82 + 0.36 * crumple;
		metal = 0.7;
		rough = 0.28 + 0.3 * c2;
		spec = 0.6;
	} else {
		// paper fibres (long, thin) and the odd lighter fleck
		float fib = vnoise(p * vec2(46.0, 7.0)) * 0.55 + vnoise(p * 21.0) * 0.45;
		float fleck = step(0.94, hash12(floor(p * 60.0)));
		col *= 0.92 + 0.12 * fib;
		col = mix(col, col * 1.18 + 0.04, fleck * 0.35);
		if (k == 1) {
			// corrugated: the flutes show faintly through the liner
			float fl = 0.5 + 0.5 * sin(p.x * 37.7);
			col *= 0.95 + 0.07 * fl;
		} else if (k == 3) {
			// dry-brush poster paint: streaks along the face
			float br = vnoise(vec2(p.x * 3.0, p.y * 38.0));
			col *= 0.9 + 0.16 * br;
			rough = 0.85;
		}
	}

	if (rim > 0.5) {
		// a cut card edge: thin dark line, then a worn lighter band just inside
		vec2 f = fract(UV * vec2(3.0, 2.0));
		float e = min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y));
		float band = smoothstep(0.035, 0.07, e) * (1.0 - smoothstep(0.08, 0.15, e));
		col = mix(col, col * 1.14 + 0.03, band * 0.6);
		col *= mix(0.6, 1.0, smoothstep(0.0, 0.035, e));
	}

	NORMAL = n;
	ALBEDO = mix(vec3(dot(col, vec3(0.299, 0.587, 0.114))), col, saturation);
	ROUGHNESS = rough;
	METALLIC = metal;
	SPECULAR = spec;
#ifdef CLEAR
	ALPHA = base.a;
#endif
}
