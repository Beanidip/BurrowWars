shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_opaque;

// Photo see-through terrain (Graphics: Photo): real water with moving
// ripples and a sky reflection; glass and team gates as clear glossy plastic.
// UV.x is ChunkMesher's paper code (19 water, 7 cellophane, 0 as given).

#include "res://assets/shaders/photo_common.gdshaderinc"

varying vec3 world_pos;
varying vec3 world_n;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_n = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

void fragment() {
	int code = int(UV.x + 0.5);
	vec3 col = to_linear(COLOR.rgb);
	float a = COLOR.a;
	vec3 n = normalize(world_n) * (FRONT_FACING ? 1.0 : -1.0);
	vec3 V = normalize(CAMERA_POSITION_WORLD - world_pos);
	float fres = pow(1.0 - clamp(abs(dot(V, n)), 0.0, 1.0), 4.0);
	vec2 uv; vec3 t; vec3 b;
	face_axes(world_pos, n, uv, t, b);
	vec2 nm = vec2(0.0);
	if (code == 19) {
		vec2 r1 = texture(tex_b, vec3(uv * 0.21 + TIME * vec2(0.021, 0.013), float(L_CAP))).rg * 2.0 - 1.0;
		vec2 r2 = texture(tex_b, vec3(uv * 0.47 - TIME * vec2(0.017, 0.026), float(L_SOIL))).rg * 2.0 - 1.0;
		nm = (r1 + r2 * 0.5) * 0.35;
		col = mix(vec3(0.015, 0.09, 0.12), vec3(0.03, 0.2, 0.26), 0.5 + 0.5 * r1.x);
		a = mix(0.72, 0.96, fres);
		ROUGHNESS = 0.04;
		SPECULAR = 0.6;
	} else if (code == 7) {
		col = col * 0.8;
		a = clamp(0.22 + 0.6 * fres, 0.0, 0.9);
		ROUGHNESS = 0.06;
		SPECULAR = 0.7;
	} else {
		ROUGHNESS = 0.3;
	}
	vec3 wn = normalize(t * nm.x + b * nm.y + n);
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
	ALBEDO = col;
	ALPHA = a;
}
