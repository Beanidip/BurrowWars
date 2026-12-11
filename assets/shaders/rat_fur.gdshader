shader_type spatial;
render_mode cull_back, diffuse_lambert_wrap;   // light wraps round a coat: no hard terminator

// Photo level: a rat's fur as shells (docs/PHOTOREALISM.md). RatBody builds
// the coat as stacked copies of the skin (UV2.x = how far up the hair this
// copy sits, 0 skin .. 1 tips; UV2.y = how long the fur is there); each copy
// keeps only the strands that reach that high, so the stack reads as
// thousands of separate hairs that catch the light along their edges.

uniform vec3 fur_color : source_color = vec3(0.32, 0.22, 0.14);
uniform vec3 tip_color : source_color = vec3(0.62, 0.5, 0.36);
uniform vec3 belly_color : source_color = vec3(0.78, 0.7, 0.6);
uniform float fur_len = 0.04;
uniform float density = 190.0;
uniform vec3 lay = vec3(0.0, -0.3, 0.75);   // which way the coat lies (model space: back toward the tail, drooping)

varying vec3 base;
varying float h;
varying float belly;

float hash13(vec3 p3) {
	p3 = fract(p3 * 0.1031);
	p3 += dot(p3, p3.zyx + 31.32);
	return fract((p3.x + p3.y) * p3.z);
}

void vertex() {
	h = UV2.x;
	base = VERTEX;
	belly = smoothstep(-0.15, -0.75, NORMAL.y);
	vec3 dir = normalize(NORMAL + lay * (0.35 + 0.65 * h));
	VERTEX += dir * fur_len * UV2.y * h;
}

void fragment() {
	vec3 q = base * density;
	vec3 cell = floor(q);
	float rnd = hash13(cell);
	float tall = 0.45 + 0.55 * hash13(cell + 3.7);        // each hair its own length
	if (h > 0.001) {
		vec3 f = fract(q) - 0.5;
		float d = length(f) * 2.0;
		if (rnd < 0.12 || h > tall || d > 1.15 - 0.85 * (h / tall)) {
			discard;
		}
	}
	vec3 c = mix(fur_color, tip_color, smoothstep(0.3, 1.0, h));
	c = mix(c, belly_color, belly * 0.8);
	// clumps of guard hair a little lighter or darker than their neighbours,
	// and each hair its own shade: what makes a coat read as hairs
	float clump = hash13(floor(base * density * 0.14));
	c *= (0.8 + 0.4 * clump) * (0.75 + 0.5 * hash13(cell + 11.0));
	ALBEDO = c * mix(0.5, 1.0, h);                         // the roots sit in the coat's own shadow
	ROUGHNESS = 0.7;                                       // (the wrap of the light, too)
	SPECULAR = 0.4;
	RIM = 0.6 * h;                                         // the sheen along a coat's edge
	RIM_TINT = 0.5;
	BACKLIGHT = c * 0.4 * h;
}
