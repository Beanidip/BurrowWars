shader_type spatial;
render_mode blend_mix, cull_disabled, unshaded, depth_draw_opaque;

// Papercraft Lite see-through terrain: water is the baked wave-cut paper
// layer (tools/make_paper_lite.py), two copies drifting across each other;
// glass and team gates are clear film with a lighter rim seen edge-on.
// UV.x is ChunkMesher's paper code (19 water, 7 cellophane, 0 as given).

uniform sampler2DArray atlas : source_color, filter_linear_mipmap, repeat_enable;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	int code = int(UV.x + 0.5);
	vec3 col = COLOR.rgb;
	float a = COLOR.a;
	if (code == 19) {
		vec3 n = normalize(cross(dFdx(world_pos), dFdy(world_pos)));
		vec2 g = abs(n.y) > 0.5 ? world_pos.xz : vec2(world_pos.x + world_pos.z, -world_pos.y);
		vec4 w1 = texture(atlas, vec3(g * 0.4 + vec2(TIME * 0.02, TIME * 0.01), 22.0));
		vec4 w2 = texture(atlas, vec3(g * 0.27 - vec2(TIME * 0.015, -TIME * 0.02), 22.0));
		col = mix(w1.rgb, w2.rgb, 0.4);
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
