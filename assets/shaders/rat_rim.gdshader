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
// Origami (RatSprite's fold copy, a subdivided card): the printer folds the
// card like a sheet of paper. UV is then the card itself (0-1, top left),
// the see-through part fills in as a printed sheet (`as_sheet`), and three
// creases fold it: the top half down over the bottom, the left half over
// the right, the bottom quarter up (`fold_a`, radians, 0 flat, PI folded).
uniform bool card_uv = false;
uniform bool flip = false;               // (the card's flip_h)
uniform float as_sheet = 0.0;              // 0: just the rat, 1: a whole sheet of paper
uniform vec3 fold_a = vec3(0.0);
uniform vec4 fold_lines = vec4(0.0);     // y of crease 1, x of crease 2, y of crease 3, half the card's width (card units)
uniform vec3 paper_color : source_color = vec3(0.97, 0.94, 0.86);
// Paper-puppet breathing (docs/TECH_AUDIT.md item 7): the card swells a
// touch taller and narrower and back, slowly, about its bottom edge, each
// rat on its own phase. Smooth, not stepped (rats stay smooth). 0: still
// (Reduced motion). Never on the origami fold.
uniform float breathe = 0.0;             // how much (a fraction of the card's height)
uniform float foot_y = 0.0;              // the card's bottom edge, in its own space
// Leaning into a run (RatSprite.lean_for): the card's top shears toward the
// way the rat is running across the screen, and wobbles back upright on a
// spring when it stops, like a paper puppet on a stick. Card units per unit
// of height (+: toward screen right). 0 with Reduced motion.
uniform float lean = 0.0;

vec3 origami(vec3 p) {
	float e = 0.006;   // (paper thickness: every layer sits just in front of the one it folds onto)
	if (p.y > fold_lines.x) {          // 1: the top half folds down, toward the camera
		float d = p.y - fold_lines.x;
		p.y = fold_lines.x + d * cos(fold_a.x);
		p.z = d * sin(fold_a.x) + e * smoothstep(0.0, PI, fold_a.x);
	}
	if (p.x < fold_lines.y) {          // 2: the left half folds over the right
		float dx = p.x - fold_lines.y;
		float z = p.z;
		p.x = fold_lines.y + dx * cos(fold_a.y) + z * sin(fold_a.y);
		p.z = -dx * sin(fold_a.y) + z * cos(fold_a.y) + 3.0 * e * smoothstep(0.0, PI, fold_a.y);
	}
	p.x -= fold_lines.w * 0.5 * smoothstep(0.0, PI, fold_a.y);   // (the half-width packet slides back to the middle)
	if (p.y < fold_lines.z) {          // 3: the bottom folds up over the rest
		float dy = p.y - fold_lines.z;
		float z = p.z;
		p.y = fold_lines.z + dy * cos(fold_a.z) + z * sin(fold_a.z);
		p.z = -dy * sin(fold_a.z) + z * cos(fold_a.z) + 7.0 * e * smoothstep(0.0, PI, fold_a.z);
	}
	return p;
}

void vertex() {
	if (card_uv) {
		VERTEX = origami(VERTEX);
	} else if (breathe > 0.0) {
		float b = breathe * sin(TIME * 2.6 + MODEL_MATRIX[3].x * 1.7 + MODEL_MATRIX[3].z * 1.3);
		VERTEX.y = foot_y + (VERTEX.y - foot_y) * (1.0 + b);
		VERTEX.x *= 1.0 - 0.6 * b;
	}
	if (!card_uv) {
		VERTEX.x += lean * max(VERTEX.y - foot_y, 0.0);
	}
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
	if (card_uv) {
		lp = vec2(flip ? 1.0 - UV.x : UV.x, UV.y) * vec2(cell, cell + room);
	}
	vec4 c = card_at(lp, sheet) * COLOR;
	c.rgb = dye(c.rgb);
	if (card_uv) {
		// a printed sheet: the rat on paper, a pencilled edge, faint creases;
		// its back is plain paper
		vec2 k = min(UV, 1.0 - UV);
		float edge = 1.0 - smoothstep(0.0, 0.025, min(k.x, k.y * (cell + room) / cell));
		float crease = (1.0 - smoothstep(0.0, 0.012, abs(UV.y - 0.5))) * step(0.01, fold_a.x)
				+ (1.0 - smoothstep(0.0, 0.012, abs(UV.x - 0.5))) * step(0.01, fold_a.y)
				+ (1.0 - smoothstep(0.0, 0.012, abs(UV.y - 0.75))) * step(0.01, fold_a.z);
		vec3 paper = paper_color * (1.0 - 0.25 * edge - 0.12 * min(crease, 1.0));
		vec3 front = mix(paper, c.rgb, c.a);
		ALBEDO = FRONT_FACING ? front : paper * 0.93;
		ALPHA = max(c.a, as_sheet);
	} else {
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
	}
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
