shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// Photo level: a lighter's flame. A teardrop (UV.y = 0 at the wick, 1 at the
// tip) that glows from its middle: a blue foot, an orange skin, a pale yellow
// heart. Only its shape moves, slowly; its brightness is steady (no flicker).

uniform float lit : hint_range(0.0, 1.0) = 1.0;
varying float h;

void vertex() {
	h = UV.y;
	float bend = h * h;
	VERTEX.x += (sin(TIME * 4.3 + h * 3.0) * 0.0019 + sin(TIME * 6.3 + 1.0) * 0.0007) * bend;
	VERTEX.z += cos(TIME * 3.4 + h * 2.0) * 0.0014 * bend;
	VERTEX.y *= 1.0 + sin(TIME * 3.9) * 0.035 * h;
}

void fragment() {
	float face = clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0);
	float core = pow(face, 1.8);
	vec3 col = mix(vec3(1.0, 0.36, 0.04), vec3(1.0, 0.78, 0.3), core);
	col = mix(col, vec3(1.0, 0.95, 0.8), smoothstep(0.5, 1.0, core) * (1.0 - smoothstep(0.5, 0.95, h)));
	float foot = 1.0 - smoothstep(0.02, 0.26, h);
	col = mix(col, vec3(0.08, 0.22, 1.0), foot * 0.9);
	float a = core * mix(1.0, 0.4, foot) * (1.0 - 0.55 * smoothstep(0.75, 1.0, h));
	ALBEDO = col * (1.0 + core * 1.2) * a * lit;
}
