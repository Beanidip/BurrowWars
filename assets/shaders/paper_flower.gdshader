shader_type spatial;
// Felt flowers and paper grass tufts (PaperProps._scatter): a MultiMesh of
// upright paper cards, turned to the camera about the vertical like a
// Y-billboard Sprite3D, alpha cut (no blending, no sorting).
//
// They are not stiff: the top of each card sways in a light breeze, and a
// rat walking through bends it aside, the way a paper cut-out on a wire
// stem would. The breeze moves "on twos" (step_fps, Config.VFX_STEP_FPS,
// docs/STYLE_GUIDE.md 4b) so it reads as stop-motion; the bend follows the
// rats smoothly. Vertex work only, a few instructions per vertex, and every
// card keeps its own phase from where it stands (no per-instance data).
render_mode cull_disabled, depth_draw_opaque, specular_disabled;

uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_disable;
uniform float sway = 0.07;               // breeze: how far the top moves (card heights; 0: still)
uniform float step_fps = 12.0;           // the breeze's step rate (0: smooth)
uniform float push_radius = 0.9;         // a rat this near (blocks, flat) bends the card
uniform float push = 0.45;               // how far the top bends away from a rat at its feet (card heights)
uniform vec4 pushers[8];                 // rats near the camera: xyz feet, w 1 (in use) or 0

void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;
	vec3 sc = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	vec3 right = normalize(cross(vec3(0.0, 1.0, 0.0), INV_VIEW_MATRIX[2].xyz));
	vec3 fwd = normalize(cross(INV_VIEW_MATRIX[0].xyz, vec3(0.0, 1.0, 0.0)));
	// how far up the card this vertex is (the quad stands on its foot: 0 to 1)
	float h = clamp(VERTEX.y, 0.0, 1.0);
	float bend = h * h;
	// the breeze, stepped
	float t = step_fps > 0.0 ? floor(TIME * step_fps + 0.0001) / step_fps : TIME;
	float ph = origin.x * 0.73 + origin.z * 0.41;
	vec3 off = vec3(sin(t * 1.6 + ph) + 0.35 * sin(t * 3.7 + ph * 2.1), 0.0, 0.5 * cos(t * 1.1 + ph)) * sway * bend * sc.y;
	// rats brush it aside
	for (int i = 0; i < 8; i++) {
		vec4 p = pushers[i];
		vec2 d = origin.xz - p.xz;
		float dist = length(d);
		float near = p.w * (1.0 - smoothstep(push_radius * 0.35, push_radius, dist)) * (1.0 - step(1.6, abs(origin.y - p.y)));
		off.xz += (dist > 0.001 ? d / dist : vec2(0.0, 1.0)) * near * push * bend * sc.y;
		off.y -= near * push * 0.35 * bend * sc.y;   // (bent over, the top dips)
	}
	// into the card's own axes (right, up, toward the camera), unscaled
	VERTEX += vec3(dot(off, right) / sc.x, off.y / sc.y, dot(off, fwd) / sc.z);
	// Billboard about the vertical axis (BILLBOARD_FIXED_Y), keeping the instance's scale.
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(right, 0.0), vec4(0.0, 1.0, 0.0, 0.0), vec4(fwd, 0.0), MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(
		vec4(sc.x, 0.0, 0.0, 0.0),
		vec4(0.0, sc.y, 0.0, 0.0),
		vec4(0.0, 0.0, sc.z, 0.0),
		vec4(0.0, 0.0, 0.0, 1.0));
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
}

void fragment() {
	vec4 c = texture(tex, UV);
	ALBEDO = c.rgb;
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ROUGHNESS = 1.0;
}
