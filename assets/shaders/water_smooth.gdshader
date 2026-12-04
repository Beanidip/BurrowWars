shader_type spatial;
render_mode blend_mix, cull_disabled, unshaded, depth_draw_opaque;

// Smooth see-through terrain (Graphics: Medium and Low): the cheap counterpart
// of paper_water.gdshader. Water is a calm blue with one slow drifting band of
// lighter blue; glass and team gates (cellophane) are a clear tint with a
// lighter rim where you see them edge-on. No noise, no block-grid lookups.
// UV.x is ChunkMesher's paper code (19 water, 7 cellophane, 0 as given).

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	int code = int(UV.x + 0.5);
	vec3 col = COLOR.rgb;
	float a = COLOR.a;
	if (code == 19) {
		float band = 0.5 + 0.5 * sin(world_pos.x * 0.7 + world_pos.z * 0.5 + TIME * 0.8);
		col = mix(vec3(0.20, 0.46, 0.86), vec3(0.32, 0.60, 0.95), band);
		a = 0.82;
	} else if (code == 7) {
		vec3 V = normalize(CAMERA_POSITION_WORLD - world_pos);
		vec3 n = normalize(cross(dFdx(world_pos), dFdy(world_pos)));
		float fres = pow(1.0 - abs(dot(V, n)), 3.0);
		col = mix(col * 1.1, vec3(1.0), 0.2 + 0.3 * fres);
		a = clamp(0.25 + 0.4 * fres, 0.0, 0.8);
	}
	ALBEDO = col;
	ALPHA = a;
}
