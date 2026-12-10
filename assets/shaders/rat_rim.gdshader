shader_type spatial;
// Paper rat cut-outs (RatSprite): a flat, unshaded, upright card, plus a
// slight warm rim light along the edge of the cut-out so a rat pops out of
// busy cardboard behind it. The rim is strongest on the upper edge (a warm
// light from above and behind) and fainter round the rest of the outline.
//
// One sheet per class and view is shared by every rat: this shader cuts out
// the frame, lays the rat's hat on its head and swaps the magenta team colour
// for the team's hue, so nothing is baked per team, hat or Paper Stock.
// The card is CELL wide and CELL + ROOM tall (room above the head for a hat):
// the Sprite3D is given the sheet with a region of that size at the corner,
// so UV * the sheet's size is the pixel on the card.
render_mode unshaded, cull_disabled, depth_draw_opaque;

uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_disable;       // the class's sheet (RatSprite.sheet_path)
uniform sampler2D hat_tex : source_color, filter_linear_mipmap, repeat_disable;   // the hat, edged in its Paper Stock
uniform vec2 frame_px = vec2(0.0);       // the frame's cell in the sheet (its top-left, in pixels)
uniform vec4 hat_rect = vec4(0.0);       // where the hat sits on the card (x, y, width, height); width 0: no hat
uniform float cell = 144.0;              // RatSprite.CELL
uniform float room = 32.0;               // Hats.ROOM
uniform float team_hue = -1.0;           // the magenta becomes this hue (below 0: left as drawn)
uniform vec3 rim_color : source_color = vec3(1.0, 0.78, 0.45);
uniform float strength = 0.55;           // 0: no rim
uniform float width = 3.0;               // card pixels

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

vec4 card_at(vec2 lp, vec2 sheet) {
	// The card at pixel lp: the rat's frame (below the hat room), the hat over it.
	vec4 c = vec4(0.0);
	vec2 sp = lp - vec2(0.0, room);
	if (sp.x >= 0.0 && sp.y >= 0.0 && sp.x <= cell && sp.y <= cell) {
		c = texture(tex, (frame_px + clamp(sp, vec2(0.5), vec2(cell - 0.5))) / sheet);   // (never into the next frame)
	}
	if (hat_rect.z > 0.0) {
		vec2 hp = (lp - hat_rect.xy) / hat_rect.zw;
		if (hp.x >= 0.0 && hp.y >= 0.0 && hp.x <= 1.0 && hp.y <= 1.0) {
			vec4 h = texture(hat_tex, hp);
			float a = h.a + c.a * (1.0 - h.a);           // (Image.blend_rect: the hat laid over the rat)
			c.rgb = a > 0.0 ? (h.rgb * h.a + c.rgb * c.a * (1.0 - h.a)) / a : vec3(0.0);
			c.a = a;
		}
	}
	return c;
}

vec3 rgb2hsv(vec3 c) {
	vec4 K = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, K.wz), vec4(c.gb, K.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + 1e-10)), d / (q.x + 1e-10), q.x);
}

vec3 hsv2rgb(vec3 c) {
	vec3 p = abs(fract(c.xxx + vec3(1.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0);
	return c.z * mix(vec3(1.0), clamp(p - 1.0, 0.0, 1.0), c.y);
}

vec3 dye(vec3 c) {
	// Magenta (more red and more blue than green, hue 0.76-0.90, not grey,
	// not black) is team colour: the team's hue, same saturation and shade
	// (as RatSprite._dye does for the menus' pictures).
	if (team_hue < 0.0 || c.g >= c.r || c.g >= c.b) return c;
	vec3 h = rgb2hsv(c);
	if (h.x < 0.76 || h.x > 0.90 || h.y < 0.2 || h.z < 0.08) return c;
	return hsv2rgb(vec3(team_hue, h.y, h.z));
}

void fragment() {
	vec2 sheet = vec2(textureSize(tex, 0));
	vec2 lp = UV * sheet;
	vec4 c = card_at(lp, sheet) * COLOR;
	c.rgb = dye(c.rgb);
	// how much of the cut-out's edge is next to this pixel: above it (the
	// main light) and all round (a fainter halo)
	float rim = 0.0;
	if (strength > 0.0) {
	float up = 1.0 - min(card_at(lp + vec2(0.0, -width), sheet).a, min(card_at(lp + vec2(-width, -width) * 0.8, sheet).a, card_at(lp + vec2(width, -width) * 0.8, sheet).a));
	float round_ = 1.0 - min(min(card_at(lp + vec2(width, 0.0), sheet).a, card_at(lp + vec2(-width, 0.0), sheet).a), card_at(lp + vec2(0.0, width), sheet).a);
	rim = clamp(up + 0.45 * round_, 0.0, 1.0) * strength;
	}
	ALBEDO = mix(c.rgb, max(c.rgb, rim_color), rim) + rim_color * rim * 0.18;
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
