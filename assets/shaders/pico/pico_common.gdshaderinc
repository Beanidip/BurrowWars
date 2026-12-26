// Shared by the looks for Beani's picoCAD models (PicoLooks). The mesh
// (PicoModels.mesh) carries, on every corner of every face:
//   UV              the picoCAD picture
//   CUSTOM0/1       how far that corner is from each of the face's own edges
//                   (up to 8), so the nearest edge is exact anywhere on it
//   CUSTOM2.xyz     the place on the model, the same for every size of it
//   CUSTOM3.xyz     which way to push an outline
// Lengths are in tenths of a block at the size the paw holds.

uniform sampler2D tex : source_color, filter_nearest, repeat_disable;
uniform bool unlit = false;         // the same brightness in the dark (cheese on a rat's head)
uniform float detail = 1.0;         // 0 on the plain Graphics levels: no grain worked out per pixel

varying vec3 at;
varying flat vec3 face;
varying vec4 e0;
varying vec4 e1;

#define PICO_VERTEX at = CUSTOM2.xyz; face = NORMAL; e0 = CUSTOM0; e1 = CUSTOM1;
#define PICO_OUT(c) ROUGHNESS = 0.95; if (unlit) { ALBEDO = vec3(0.0); EMISSION = (c); } else { ALBEDO = (c); }

// (as source_color: Windows works in linear colour and the rest don't, so a
// plain number in the code would come out paler there)
uniform vec3 kraft : source_color = vec3(0.70, 0.50, 0.31);
uniform vec3 cream : source_color = vec3(0.97, 0.94, 0.86);

float edge() {
	vec4 m = min(e0, e1);
	return min(min(m.x, m.y), min(m.z, m.w));
}

vec2 sheet() {
	// flat coordinates on the face, so grain never swims or stretches
	vec3 t = normalize(cross(abs(face.y) > 0.9 ? vec3(0.0, 0.0, 1.0) : vec3(0.0, 1.0, 0.0), face));
	return vec2(dot(at, t), dot(at, cross(face, t)));
}

float hash(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float luma(vec3 c) {
	return dot(c, vec3(0.299, 0.587, 0.114));
}

vec3 fibres(vec3 c, vec2 p) {
	// construction paper: long thin fibres, a mottle and the odd pale fleck
	float f = noise(p * vec2(60.0, 9.0)) * 0.55 + noise(p * 22.0) * 0.45;
	float fleck = step(0.95, hash(floor(p * 55.0)));
	c *= 0.86 + 0.26 * f;
	return mix(c, c * 1.18 + 0.05, fleck * 0.45);
}

float seen(vec2 p, float size) {
	// 1 while a pattern this big is a few pixels wide, 0 once it would only flicker
	return smoothstep(1.4, 3.2, size / max(length(fwidth(p)), 0.00001));
}

float along(float e) {
	// how far along the nearest edge (e: edge(), in any scale)
	vec2 g = vec2(dFdx(e), dFdy(e));
	return dot(at, cross(face, normalize(dFdx(at) * g.x + dFdy(at) * g.y + 1e-6)));
}

vec2 turned(vec2 p, float a) {
	return vec2(p.x * cos(a) - p.y * sin(a), p.x * sin(a) + p.y * cos(a));
}
