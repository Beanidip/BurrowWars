shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_disabled;
// Crumpled paper: the sheet was balled up and smoothed out again. Little
// facets catch the light and the ink has cracked white along the creases.
#include "pico_common.gdshaderinc"

void vertex() {
	PICO_VERTEX
}

vec3 facet(vec2 p) {
	// the nearest crease cell: its tilt (xy) and how near the crease is (z)
	vec2 i = floor(p);
	vec2 f = fract(p);
	float d1 = 9.0, d2 = 9.0;
	vec2 id = i;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 o = vec2(float(x), float(y));
			vec2 r = o + vec2(hash(i + o), hash(i + o + 37.0)) - f;
			float d = dot(r, r);
			if (d < d1) { d2 = d1; d1 = d; id = i + o; } else if (d < d2) { d2 = d; }
		}
	}
	return vec3(hash(id + 5.0) - 0.5, hash(id + 11.0) - 0.5, sqrt(d2) - sqrt(d1));
}

void fragment() {
	vec2 p = sheet();
	vec3 c = texture(tex, UV).rgb;
	vec3 big = facet(p * 3.6);
	if (detail > 0.5) {
		vec3 small = facet(p * 8.5 + 3.0);
		c *= 1.0 + (big.x * 0.32 + small.x * 0.16);
		c = mix(c, cream, (1.0 - smoothstep(0.02, 0.07, big.z)) * 0.55 + (1.0 - smoothstep(0.02, 0.09, small.z)) * 0.18);
		NORMAL = normalize(NORMAL + vec3(big.xy * 0.45 + small.xy * 0.25, 0.0));
	} else {
		c *= 1.0 + big.x * 0.42;
	}
	c = mix(cream * 0.9, c, smoothstep(0.01, 0.03, edge()));
	PICO_OUT(c)
}
