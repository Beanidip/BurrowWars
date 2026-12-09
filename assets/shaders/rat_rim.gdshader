shader_type spatial;
// Paper rat cut-outs (RatSprite): the same flat, unshaded, upright card the
// Sprite3D draws by itself, plus a slight warm rim light along the edge of the
// cut-out so a rat pops out of busy cardboard behind it. The rim is strongest
// on the upper edge (a warm light from above and behind) and fainter round the
// rest of the outline.
render_mode unshaded, cull_disabled, depth_draw_opaque;

uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform vec3 rim_color : source_color = vec3(1.0, 0.78, 0.45);
uniform float strength = 0.55;   // 0: no rim
uniform float width = 3.0;       // texels

void vertex() {
	// Billboard about the vertical axis (BILLBOARD_FIXED_Y), keeping the
	// node's scale (the card flip, squash and stretch).
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		vec4(normalize(cross(vec3(0.0, 1.0, 0.0), INV_VIEW_MATRIX[2].xyz)), 0.0),
		vec4(0.0, 1.0, 0.0, 0.0),
		vec4(normalize(cross(INV_VIEW_MATRIX[0].xyz, vec3(0.0, 1.0, 0.0))), 0.0),
		MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(
		vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0),
		vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0),
		vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0),
		vec4(0.0, 0.0, 0.0, 1.0));
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
}

float a_at(vec2 uv) {
	return texture(tex, uv).a;
}

void fragment() {
	vec4 c = texture(tex, UV) * COLOR;
	vec2 px = width / vec2(textureSize(tex, 0));
	// how much of the cut-out's edge is next to this pixel: above it (the
	// main light) and all round (a fainter halo)
	float up = 1.0 - min(a_at(UV + vec2(0.0, -px.y)), min(a_at(UV + vec2(-px.x, -px.y) * 0.8), a_at(UV + vec2(px.x, -px.y) * 0.8)));
	float round_ = 1.0 - min(min(a_at(UV + vec2(px.x, 0.0)), a_at(UV + vec2(-px.x, 0.0))), a_at(UV + vec2(0.0, px.y)));
	float rim = clamp(up + 0.45 * round_, 0.0, 1.0) * strength;
	ALBEDO = mix(c.rgb, max(c.rgb, rim_color), rim) + rim_color * rim * 0.18;
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
