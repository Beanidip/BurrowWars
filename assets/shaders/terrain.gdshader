shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_disabled;

// Papercraft terrain (experimental branch). The world is a diorama built
// from craft supplies: the ground is stacked sheets of corrugated cardboard
// dressed in construction paper. Where the map is as it was made, you see the
// paper skin (kraft liner, green paper sheets, painted card); wherever a rat
// has dug, the cut exposes the cardboard's corrugated inside and torn liner.
//
// The block grid itself never shows as lines: ChunkMesher bakes what a face
// needs to know about its neighbours into the mesh (UV2, see _face_key): the
// corner shading at each corner (UV2.x), whether the face was dug open, and
// which blocks beside it in its own plane are open (UV2.y = dug + 2 x those
// four bits). Edge lines appear only on real convex corners, inside corners
// get soft ambient occlusion, and coplanar blocks read as one surface. No
// texture reads for any of it, and nothing to upload when blocks change.
//
// ChunkMesher tags each vertex: UV.x = paper material (PAPER_* below),
// UV.y = how much of the old per-block shading to add (0 none: the colour is
// already shaded, e.g. chiselled microvoxels; 1 block variation + darker
// deeper down; 2 block variation only, for glowing / team-coloured blocks).
// The vertex colour is the block's colour with a gentle per-side shade.
// Faces have no normals in the mesh: they are flat, so the shader takes the
// face direction from the screen-space slope of the position.

#define PLAIN 0
#define CARDBOARD 1
#define GRASS 2
#define STONE 3
#define FOIL 4
#define CARDSTOCK 5
#define STICKS 6
#define CELLOPHANE 7
#define LAVA 8
#define CHEESE 9
#define BEDROCK 10
#define FELT 11
#define BRICK 12
#define LEAVES 13
#define SHROOM_CAP 14
#define SHROOM_STEM 15
#define CRYSTAL 16
#define PAPER 17
#define TNT 18
#define WALL 20

uniform float grain_strength = 0.03;
uniform float outline_strength = 0.32;
uniform float ao_strength = 0.55;
uniform float bump_strength = 1.0;
uniform float bounce_strength = 0.34;           // warm light bounced off the table, cool fill from the sky
uniform vec3 bounce_color = vec3(0.95, 0.72, 0.50);
uniform vec3 sky_fill = vec3(0.62, 0.74, 0.98);
uniform float near_grid = 38.0;                // (Graphics setting) cut lines and box edges only this close
uniform float detail_scale = 1.0;               // (Graphics setting) 0 = no fluting / fibres / relief at all
uniform float saturation = 1.15;
uniform sampler2D scrap_tex : source_color, filter_linear_mipmap;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float hash13(vec3 p3) {
	p3 = fract(p3 * 0.1031);
	p3 += dot(p3, p3.zyx + 31.32);
	return fract((p3.x + p3.y) * p3.z);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash12(i);
	float b = hash12(i + vec2(1.0, 0.0));
	float c = hash12(i + vec2(0.0, 1.0));
	float d = hash12(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm(vec2 p) {
	return vnoise(p) * 0.6 + vnoise(p * 2.3 + 7.1) * 0.3 + vnoise(p * 5.1 + 3.7) * 0.1;
}

// distance from p to the segment a-b
float seg(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
	return length(pa - ba * h);
}

// a soft line mask: 1 on the line, 0 away from it
float line_mask(float d, float w, float aa) {
	// (aa: the pixel footprint, measured once at the top of fragment(): a
	// derivative here, inside the per-block branches, makes Direct3D's and
	// AMD's shader compilers flatten every branch, a 15-20 s compile)
	return 1.0 - smoothstep(w, w + aa, d);
}

// warm orange kraft cardboard
const vec3 KRAFT = vec3(1.62, 1.74, 1.66);   // dirt colour -> a tan kraft board

// a cut edge of corrugated card: flat liner sheets with the wavy fluted
// medium running between them, layers rows to a block
vec3 corrugated(vec3 col, vec2 g, float layers, float detail, float aa) {
	float row = floor(g.y * layers);
	float ly = fract(g.y * layers);
	float liner = line_mask(min(ly, 1.0 - ly), 0.09, aa);
	float wave = 0.5 + 0.36 * sin((g.x + 0.37 * row) * 6.2831 * 6.0);
	float medium = line_mask(abs(ly - wave), 0.05, aa);
	float hollow = 0.66 + 0.26 * smoothstep(0.0, 0.5, abs(ly - wave));   // the shadowy flutes either side
	col *= mix(0.93, hollow, detail);
	col = mix(col, col * 1.3, medium * detail);
	col = mix(col, col * 1.1, liner);
	return col;
}

// overlapping sheets of construction paper laid over the ground: which sheet
// a point is on (x), how far it is from the sheet's cut edge (y), and which
// side of that edge lies on top (z: 1 near the overlapping edge)
vec3 sheets(vec2 g, float size) {
	vec2 q = g / size;
	vec2 i = floor(q);
	float best = 9.0;
	float second = 9.0;
	float id = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 c = i + vec2(float(x), float(y));
			vec2 o = c + 0.2 + 0.6 * vec2(hash12(c), hash12(c + 17.3));
			float d = length(q - o);
			if (d < best) { second = best; best = d; id = hash12(c + 3.7); }
			else if (d < second) { second = d; }
		}
	}
	return vec3(id, (second - best) * size * 0.5, 0.0);
}

// a band of cardboard edge seen side-on: a light zigzag of fluting between
// two liner strips, dark hollow gaps behind. `along` runs along the edge,
// v goes 0..1 across the band. Also returns its height for the bump.
vec3 flute_band(vec3 col, float along, float v, float detail, inout float height) {
	if (v < 0.0 || v > 1.0) return col;
	vec3 kraft = vec3(0.86, 0.68, 0.44);
	float tri = abs(fract(along * 7.0) - 0.5) * 2.0;
	float zig = 0.2 + 0.6 * tri;
	float medium = 1.0 - smoothstep(0.07, 0.13, abs(v - zig));
	float liner = max(smoothstep(0.82, 0.88, v), 1.0 - smoothstep(0.1, 0.16, v));
	float solid_part = max(medium, liner);
	vec3 c = mix(kraft * 0.38, kraft, solid_part);
	height += (solid_part - 1.0) * 0.03 * detail;
	return mix(col, c, detail * 0.9);
}

// the top lip of a cliff face: the cardboard's edge, side-on
vec3 lip(vec3 col, vec2 g, vec2 p, float detail, inout float height) {
	const float H = 0.16;
	return flute_band(col, g.x, (p.y - (1.0 - H)) / H, detail, height);
}

// a cliff of stacked card boxes: a fine seam where boxes meet side by side,
// the lip along the top when it's open above, and the fluted edge showing
// at a vertical corner
vec3 box_edges(vec3 col, vec2 g, vec2 p, float open_up, float open_l, float open_r, float detail, inout float height) {
	float seam = (1.0 - smoothstep(0.0, 0.02, min(p.x, 1.0 - p.x))) * (1.0 - max(open_l, open_r) * 0.0);
	float seam_y = 1.0 - smoothstep(0.0, 0.02, min(p.y, 1.0 - p.y));
	float s = max(seam * (1.0 - step(0.5, p.x) * open_r - (1.0 - step(0.5, p.x)) * open_l), seam_y * (1.0 - open_up));
	col *= 1.0 - 0.16 * s * detail;
	height -= 0.008 * s;
	if (open_up > 0.5) col = lip(col, g, p, detail, height);
	const float W = 0.07;
	if (open_l > 0.5) col = flute_band(col, g.y, 1.0 - p.x / W, detail, height);
	if (open_r > 0.5) col = flute_band(col, g.y, 1.0 - (1.0 - p.x) / W, detail, height);
	return col;
}

// the height of a cut corrugated face: liners and the fluted medium stand
// proud (1), the hollows between them sink in (0)
float corr_h(vec2 g, float layers) {
	float row = floor(g.y * layers);
	float ly = fract(g.y * layers);
	float wave = 0.5 + 0.36 * sin((g.x + 0.37 * row) * 6.2831 * 6.0);
	float liner = 1.0 - smoothstep(0.06, 0.12, min(ly, 1.0 - ly));
	float medium = 1.0 - smoothstep(0.04, 0.09, abs(ly - wave));
	return max(liner, medium);
}

// a face of corrugated card: as made, the smooth kraft liner (soft long
// wrinkles); cut open, the fluted inside - and round a cut, the torn liner
vec3 card_face(vec3 col, vec2 g, vec2 p, bool side, float dug, float corner_d, float layers, float detail, float bh, inout float height, float aa) {
	if (dug < 0.5) {
		// the board's outer skin: kraft liner with soft fibres and the odd
		// crease (warmer on the cliff sides, sun-bleached on top); each box a
		// touch different in tone, as no two pieces of card match
		if (side) col *= vec3(0.94, 0.84, 0.76);
		col *= 0.93 + 0.12 * bh;
		col *= 0.93 + 0.1 * fbm(g * 2.2);
		float fib = fbm(vec2(g.x * 3.0 + g.y * 9.0, g.y * 40.0));
		height += (fib - 0.5) * 0.008;
		col *= 0.97 + 0.06 * fib;                   // fibrous, not smooth plastic
		float crease = line_mask(abs(fbm(g * 0.6 + bh * 7.0) - 0.5), 0.015, aa);
		height -= crease * 0.003;
		return col;
	}
	if (side) {
		col = corrugated(col, g, layers, detail, aa);
		height += (corr_h(g, layers) - 1.0) * 0.05 * detail;
	} else {
		// looking down on the flutes where the liner has been peeled away
		float r = 0.5 + 0.5 * sin(g.x * 6.2831 * 6.0);
		col *= mix(0.95, 0.84 + 0.2 * r, detail);
		float keep = smoothstep(0.55, 0.6, fbm(g * 1.7));                 // patches of liner still stuck on
		col = mix(col, col * 1.04, keep);
	}
	// the torn paper skin round a cut edge: lighter, fibrous, ragged
	float rag = 0.07 + 0.04 * vnoise(g * 23.0);
	float torn = 1.0 - smoothstep(rag - 0.012, rag, corner_d);
	col = mix(col, col * 1.16 + vec3(0.04, 0.03, 0.02), torn * detail);
	height += torn * 0.012;
	return col;
}

// now and then a block is patched with an X of masking tape
vec3 tape_patch(vec3 col, vec2 p, float bh, float detail, inout float tape_h, float aa) {
	if (bh < 0.965 || detail < 0.05) return col;
	float k = fract(bh * 37.0);
	vec2 c = vec2(0.35 + 0.3 * k, 0.4 + 0.25 * fract(bh * 91.0));
	float a = 0.6 + 0.4 * k;
	vec2 d1 = vec2(cos(a), sin(a)) * 0.26;
	vec2 d2 = vec2(cos(a + 1.7), sin(a + 1.7)) * 0.24;
	float t1 = seg(p, c - d1, c + d1);
	float t2 = seg(p, c - d2, c + d2);
	float t = min(t1, t2);
	float on = line_mask(t, 0.055, aa);
	vec3 tape = vec3(0.93, 0.86, 0.66) * (0.96 + 0.06 * vnoise(p * 40.0));
	tape_h += on * 0.012;
	col = mix(col, tape, on * 0.9 * detail);
	col *= 1.0 - 0.18 * line_mask(abs(t - 0.055), 0.008, aa);   // its edges
	return col;
}

// Conveyor belts (ChunkMesher.PAPER_BELT + way: 21 +X, 22 -X, 23 +Z, 24 -Z):
// dark ink chevrons, pointing the way it runs, scroll along the belt at the
// belt's speed (Config.CONVEYOR_SPEED, 3 blocks a second).
vec3 belt_ink(vec3 col, vec3 wp, int code, bool is_top) {
	if (!is_top) return col;
	vec2 d = code == 21 ? vec2(1.0, 0.0) : (code == 22 ? vec2(-1.0, 0.0) : (code == 23 ? vec2(0.0, 1.0) : vec2(0.0, -1.0)));
	vec2 pp = vec2(-d.y, d.x);
	float across = fract(dot(wp.xz, pp)) - 0.5;
	float v = fract(2.0 * (dot(wp.xz, d) - TIME * 3.0) + abs(across) * 1.6);
	float m = (1.0 - smoothstep(0.24, 0.3, v)) * smoothstep(0.0, 0.04, v) * (1.0 - smoothstep(0.26, 0.31, abs(across)));
	return mix(col, vec3(0.14, 0.11, 0.08), m * 0.85);
}

void fragment() {
	int code = int(UV.x + 0.5);
	int flags = int(UV.y + 0.5);
	vec3 base = COLOR.rgb;

	// which way this face points, snapped to the block axes
	vec3 dn = normalize(cross(dFdx(world_pos), dFdy(world_pos)));
	vec3 to_cam = CAMERA_POSITION_WORLD - world_pos;
	if (dot(dn, to_cam) < 0.0) dn = -dn;
	vec3 ad = abs(dn);
	vec3 n = ad.x > ad.y && ad.x > ad.z ? vec3(sign(dn.x), 0.0, 0.0) : (ad.y > ad.z ? vec3(0.0, sign(dn.y), 0.0) : vec3(0.0, 0.0, sign(dn.z)));
	bool side = abs(n.y) < 0.5;
	bool top = n.y > 0.5;
	if (code >= 21 && code <= 24) {
		base = belt_ink(base, world_pos, code, top);
		code = 0;
	}

	vec3 inside = world_pos - n * 0.002;
	vec3 cell = floor(inside);
	vec3 loc = inside - cell;                       // 0..1 inside the block
	// 2D coordinates on the face: u runs across, v runs up (sides) / along z (top)
	vec2 g = side ? vec2(abs(n.x) > 0.5 ? world_pos.z : world_pos.x, world_pos.y) : world_pos.xz;
	vec2 p = side ? vec2(abs(n.x) > 0.5 ? loc.z : loc.x, loc.y) : loc.xz;
	float bh = hash13(cell);                        // one random number per block
	float aa = 0.002 + 0.75 * length(fwidth(g));    // the pixel's footprint, for line_mask

	// the neighbourhood, baked into the mesh (ChunkMesher._face_key)
	vec3 t1 = side ? (abs(n.x) > 0.5 ? vec3(0.0, 0.0, 1.0) : vec3(1.0, 0.0, 0.0)) : vec3(1.0, 0.0, 0.0);
	vec3 t2 = side ? vec3(0.0, 1.0, 0.0) : vec3(0.0, 0.0, 1.0);
	int nbits = int(UV2.y + 0.5);
	float dug = float(nbits & 1);                      // it was solid when the map was made: a cut face
	// soft occlusion where this face meets other blocks: the mesh's corner
	// shading (1 where a face has none: carvings, boxes, liquids)
	float ao = UV2.x > 0.0 ? mix(1.0, UV2.x, ao_strength / 0.55) : 1.0;
	// (beyond NEAR_GRID the cut lines are left off: too small to see there)
	float corner_d = 9.0;
	float lip_open = 0.0;                           // the block above this side face is open: the lip shows
	float open_l = 0.0, open_r = 0.0;               // side faces: the blocks left / right are open (a vertical corner)
	if (length(to_cam) < near_grid) {
		// convex corners: the face ends where the block beside it is open
		float el = float((nbits >> 1) & 1), er = float((nbits >> 2) & 1);
		float ed = float((nbits >> 3) & 1), eu = float((nbits >> 4) & 1);
		corner_d = min(min(mix(9.0, p.x, el), mix(9.0, 1.0 - p.x, er)), min(mix(9.0, p.y, ed), mix(9.0, 1.0 - p.y, eu)));
		lip_open = side ? eu : 0.0;
		open_l = side ? el : 0.0;
		open_r = side ? er : 0.0;
	}
	// fine detail (fluting, fibres) fades out with distance, so far terrain
	// stays calm instead of shimmering
	float detail = (1.0 - smoothstep(14.0, 38.0, length(to_cam))) * detail_scale;
	float height = 0.0;                             // paper relief, in world units: shaded by the bump step
	vec3 facet_n = vec3(0.0);                       // a folded facet's own normal (leaves), if set
	// a cut face: the corrugation's hollows sink into the board (one parallax
	// offset step from a single height sample, not a ray march)
	float pom_depth = 0.0;
	if (dug > 0.5 && side && detail > 0.2 && flags != 0 && (code == CARDBOARD || code == GRASS || code == STONE)) {
		float layers = code == STONE ? 2.0 : 3.0;
		vec3 V = normalize(to_cam);
		vec3 vt = vec3(dot(V, t1), dot(V, t2), dot(V, n));
		float depth = 1.0 - corr_h(g, layers);
		vec2 off = -vt.xy / max(vt.z, 0.3) * 0.07 * depth * detail;
		g += off;
		p += off;
		pom_depth = depth * detail;
	}
	vec3 col = base;
	if (flags > 0) {
		// slow colour drift across the ground (never per block, so no checkerboard)
		col *= 0.93 + 0.14 * vnoise(world_pos.xz * 0.09 + world_pos.y * 0.05);
		if (flags == 1) {
			col *= clamp(0.78 + 0.22 * cell.y / 28.0, 0.78, 1.0);   // a little darker deeper down
		}
	}
	float edge = min(min(p.x, 1.0 - p.x), min(p.y, 1.0 - p.y));
	float outline = outline_strength;
	float grain = grain_strength;
	vec3 emit = vec3(0.0);

	if (code == CARDBOARD || code == BEDROCK || code == WALL) {
		if (code == CARDBOARD) col *= KRAFT;
		col = card_face(col, g, p, side, dug, corner_d, code == BEDROCK ? 2.0 : 3.0, detail, bh, height, aa);
		if (code == CARDBOARD && dug < 0.5) col = tape_patch(col, p, bh, detail, height, aa);
		if (side && dug < 0.5 && code != BEDROCK) col = box_edges(col, g, p, lip_open, open_l, open_r, detail, height);
		if (code == WALL) {
			col *= 1.0 - 0.35 * line_mask(length(p - vec2(0.15, 0.85)), 0.045, aa);   // split-pin fasteners
			col *= 1.0 - 0.35 * line_mask(length(p - vec2(0.85, 0.15)), 0.045, aa);
		}
		if (code == BEDROCK) outline = 0.4;
	} else if (code == GRASS) {
		col *= vec3(1.06, 0.94, 0.66);                 // mossy, warm felt green rather than neon
		vec3 green = col;
		if (side) {
			// a felt blanket laid over the ledge, its edge cut into round
			// scallops that hang over the side, thick enough to throw a shadow
			float fu = fract(g.x * 3.0);
			float sc = sqrt(max(0.0, 1.0 - pow(2.0 * fu - 1.0, 2.0)));
			float cut = (lip_open > 0.5 ? 0.80 : 0.84) - 0.12 * sc;
			if (dug > 0.5) cut = 0.9 - 0.05 * sc;     // a cut through grass leaves just a thin green skin
			vec3 dirt = card_face(vec3(0.47, 0.31, 0.20) * KRAFT * (dot(base, vec3(0.333)) / 0.423), g, p, true, dug, corner_d, 3.0, detail, bh, height, aa);
			if (flags == 1) dirt *= clamp(0.62 + 0.38 * cell.y / 28.0, 0.62, 1.0);
			if (dug < 0.5) dirt = box_edges(dirt, g, p, 0.0, open_l, open_r, detail, height);
			float on_felt = smoothstep(cut - 0.004, cut + 0.004, p.y);
			vec3 felt = green * (0.96 + 0.05 * fbm(g * 4.0) + 0.03 * (hash12(floor(g * 70.0)) - 0.5) * detail);
			felt *= 0.86 + 0.14 * smoothstep(0.0, 0.05, p.y - cut);            // the felt's edge rolls under, darker
			col = mix(dirt, felt, on_felt);
			// the felt's thickness: a soft shadow on the card just below it
			col *= 1.0 - 0.38 * (1.0 - on_felt) * (1.0 - smoothstep(0.0, 0.07, cut - p.y));
			height += 0.03 * smoothstep(cut - 0.005, cut + 0.035, p.y);
		} else {
			// felt laid in squares: each block's piece a shade apart, so the
			// grid reads without any lines, plus sunny and mossy patches
			float chk = mod(cell.x + cell.z, 2.0);
			col *= 0.965 + 0.07 * chk;
			col *= 0.94 + 0.1 * smoothstep(0.35, 0.75, fbm(g * 0.6 + 11.0));
			col *= 1.0 + 0.04 * (hash12(floor(g * 60.0)) - 0.5) * detail;            // felt fuzz
			height += 0.004 * fbm(g * 9.0);
			// the felt pieces meet in a soft seam
			float seam = 1.0 - smoothstep(0.0, 0.03, edge);
			height -= seam * 0.006;
		}
	} else if (code == STONE) {
		// grey painted card: dry-brush strokes and pencilled cracks; cut open,
		// it is grey board with the same fluted inside
		if (dug > 0.5) {
			col = card_face(col * 0.95, g, p, side, 1.0, corner_d, 2.0, detail, bh, height, aa);
		}
		col *= 0.9 + 0.16 * fbm(vec2(g.x * 3.0 + g.y * 5.0, g.y * 1.5));
		if (bh > 0.35) {
			vec2 a = vec2(0.1 + 0.3 * bh, 0.95);
			vec2 b = vec2(0.45 + 0.2 * fract(bh * 7.0), 0.5);
			vec2 c = vec2(0.85 - 0.2 * fract(bh * 13.0), 0.12);
			float crack = min(seg(p, a, b), seg(p, b, c));
			crack = min(crack, seg(p, b, b + vec2(0.25, 0.08)));
			col *= 1.0 - 0.45 * line_mask(crack, 0.012, aa);
			height -= 0.012 * line_mask(crack, 0.02, aa);
		}
	} else if (code == FOIL) {
		// scrap: the original scrap picture remade as cut paper and foil pieces
		// (tools/paper_props.py -> scrap_paper.png): nuts, bolts, gears, a
		// clamp on a dark kraft box floor. The pieces stand proud, the grey
		// metal ones are foil and glint as the view moves
		vec2 sq = vec2(p.x, 1.0 - p.y);
		vec3 tx = texture(scrap_tex, sq).rgb;
		float lum = dot(tx, vec3(0.299, 0.587, 0.114));
		float piece = smoothstep(0.24, 0.3, lum);
		col = tx * 1.08;
		height += piece * 0.02 + lum * 0.006;
		float grey = 1.0 - smoothstep(0.05, 0.16, max(max(tx.r, tx.g), tx.b) - min(min(tx.r, tx.g), tx.b));
		vec3 V = normalize(to_cam);
		float glint = pow(max(0.0, sin(dot(V, vec3(7.0, 5.0, 3.0)) + dot(g, vec2(9.0, 6.0)))), 8.0);
		col = mix(col, vec3(1.0), grey * piece * glint * 0.45 * detail);
		grain = 0.02;
		outline = 0.35;
	} else if (code == CARDSTOCK) {
		// dark folded cardstock: one crease across each face
		float diag = bh > 0.5 ? p.x - p.y : p.x + p.y - 1.0;
		col *= diag > 0.0 ? 1.25 : 0.85;
		col += vec3(0.08, 0.05, 0.12) * line_mask(abs(diag), 0.015, aa);
	} else if (code == STICKS) {
		// painted craft sticks, side by side
		float across = side ? g.x : g.y + g.x * 0.0;
		float k = fract(across * 3.0);
		float idx = floor(across * 3.0);
		col *= 0.9 + 0.18 * hash12(vec2(idx, cell.y));
		col *= 1.0 - 0.45 * line_mask(min(k, 1.0 - k), 0.045, aa);
		col *= 0.95 + 0.08 * sin((side ? g.y : g.x) * 40.0 + idx * 3.0);   // wood grain
		outline = 0.3;
	} else if (code == CELLOPHANE) {
		// glossy cellophane: bright streaks and a clear edge
		float streak = line_mask(abs(fract((g.x + g.y) * 1.2 + bh) - 0.5), 0.06, aa);
		col = mix(col, vec3(1.0), 0.35 * streak);
		col *= 1.0 + 0.25 * (1.0 - smoothstep(0.0, 0.12, edge));
		outline = 0.08;
	} else if (code == LAVA) {
		// lava like the water: stacked layers of wave-cut paper - deep red,
		// orange, gold - drifting over each other, each throwing a thin shadow;
		// scattered with glitter that twinkles and confetti that tumbles past
		vec2 lg = side ? vec2(g.x, g.y * 0.5) : g;
		float w1 = lg.y * 0.9 + 0.22 * sin(lg.x * 1.6 + TIME * 0.6) + 0.1 * sin(lg.x * 4.1 - TIME * 0.4);
		float w2 = lg.y * 0.9 + 0.22 * sin(lg.x * 1.6 + 2.1 - TIME * 0.5) + 0.1 * sin(lg.x * 3.3 + TIME * 0.45) + 0.45;
		float b1 = fract(w1 + TIME * 0.07);
		float b2 = fract(w2 + TIME * 0.05);
		float on1 = step(0.45, b1);
		float on2 = step(0.72, b2);
		col = mix(vec3(0.80, 0.12, 0.06), vec3(1.0, 0.40, 0.06), on1);
		col *= 1.0 - 0.25 * (1.0 - on1) * (1.0 - smoothstep(0.0, 0.08, 0.45 - b1));
		col *= 1.0 - 0.2 * (1.0 - on2) * on1 * (1.0 - smoothstep(0.0, 0.07, 0.72 - b2));
		col = mix(col, vec3(1.0, 0.72, 0.16), on2);
		// glitter: tiny flecks that wink on and off (under 0.8 Hz)
		vec2 gc = floor(g * 28.0);
		float gk = hash12(gc);
		float tw = 0.5 + 0.5 * sin(TIME * (2.0 + 3.0 * gk) + gk * 40.0);
		float fleck = step(0.86, gk) * step(0.75, tw);
		col = mix(col, mix(vec3(1.0, 0.92, 0.55), vec3(1.0), step(0.95, gk)), fleck);
		// confetti: little paper rectangles in party colours, drifting and turning
		vec2 cq = g * 3.0 + vec2(TIME * 0.25, TIME * 0.12);
		vec2 cc = floor(cq);
		float ck = hash12(cc + 3.3);
		vec2 cf = fract(cq) - vec2(0.3 + 0.4 * hash12(cc + 9.1), 0.3 + 0.4 * hash12(cc + 1.7));
		float ang = ck * 6.28 + TIME * (ck - 0.5) * 2.0;
		vec2 rf = vec2(cos(ang) * cf.x - sin(ang) * cf.y, sin(ang) * cf.x + cos(ang) * cf.y);
		float conf = step(0.55, ck) * step(abs(rf.x), 0.11) * step(abs(rf.y), 0.05);
		vec3 cp = ck < 0.66 ? vec3(1.0, 0.45, 0.7) : (ck < 0.77 ? vec3(1.0, 0.9, 0.3) : (ck < 0.88 ? vec3(0.45, 0.85, 1.0) : vec3(1.0, 1.0, 0.95)));
		col = mix(col, cp, conf);
		height += conf * 0.006;
		emit = col * 0.85;
		outline = 0.0;
		grain = 0.02;
	} else if (code == CHEESE) {
		// a sculpted paper cheese: holes with drawn shadows
		col *= 1.05;
		for (int i = 0; i < 3; i++) {
			vec2 c = vec2(hash13(cell + float(i) * 3.1 + n), hash13(cell + float(i) * 5.7 - n)) * 0.6 + 0.2;
			float r = 0.08 + 0.08 * hash13(cell + float(i) * 9.3);
			float d = length(p - c);
			col *= d < r ? 0.72 + 0.2 * smoothstep(r * 0.2, r, length(p - c - vec2(0.03, -0.03))) : 1.0;
			col *= 1.0 - 0.4 * line_mask(abs(d - r), 0.008, aa);
		}
		emit = col * 0.18;
		outline = 0.3;
	} else if (code == FELT) {
		// team-painted cardboard: poster paint in brush strokes, the flutes
		// faintly showing through, worn back to kraft on the corners
		col = mix(vec3(dot(col, vec3(0.299, 0.587, 0.114))), col, 0.72) * 1.05;   // matte poster paint, not neon
		float stroke = fbm(vec2(g.x * 1.2 + g.y * 0.3, g.y * 14.0));
		col *= 0.9 + 0.16 * stroke;
		col *= 0.97 + 0.03 * sin(g.x * 6.2831 * 6.0) * detail;
		float wear = smoothstep(0.08, 0.0, corner_d + 0.05 * (vnoise(g * 9.0) - 0.5));
		height += 0.004 * stroke;
		col = mix(col, vec3(0.74, 0.56, 0.36), 0.75 * wear);
		grain = 0.04;
	} else if (code == BRICK) {
		// paper bricks, chalk mortar
		float row = floor(g.y * 4.0);
		float bx = g.x * 2.0 + (mod(row, 2.0) * 0.5);
		float mortar = min(line_mask(min(fract(g.y * 4.0), 1.0 - fract(g.y * 4.0)), 0.06, aa),
				1.0);
		mortar = max(mortar, side ? line_mask(min(fract(bx), 1.0 - fract(bx)), 0.03, aa) : 0.0);
		col *= 0.92 + 0.16 * hash12(vec2(floor(bx), row));
		col = mix(col, vec3(0.92, 0.88, 0.80), 0.75 * mortar);
		height -= 0.015 * mortar;
	} else if (code == LEAVES) {
		// folded cardstock crowns: each block face is a shallow four-sided
		// pyramid, every facet catching the light differently, creased along
		// the folds; blocks are picked from a small palette of leaf greens
		vec2 d = p - 0.5;
		bool across = abs(d.x) > abs(d.y);
		vec3 tdir = across ? vec3(t1) * sign(d.x) : vec3(t2) * sign(d.y);
		facet_n = normalize(n + tdir * (0.32 + 0.2 * bh));
		vec3 pal = bh < 0.34 ? vec3(0.38, 0.60, 0.26) : (bh < 0.67 ? vec3(0.56, 0.66, 0.24) : vec3(0.24, 0.50, 0.32));
		col = mix(col, pal * (dot(base, vec3(0.333)) / 0.32), 0.75);
		col *= 1.0 - 0.28 * line_mask(abs(abs(d.x) - abs(d.y)), 0.01, aa) * detail;   // the folds
		outline = 0.3;
	} else if (code == SHROOM_CAP) {
		// painted cap with white dots
		for (int i = 0; i < 2; i++) {
			vec2 c = vec2(hash13(cell + float(i) * 2.3 + n * 1.7), hash13(cell - float(i) * 4.1 + n)) * 0.6 + 0.2;
			float d = length(p - c);
			float r = 0.12 + 0.06 * hash13(cell * 1.3 + float(i));
			col = mix(col, vec3(0.98, 0.95, 0.88), step(d, r));
			col *= 1.0 - 0.35 * line_mask(abs(d - r), 0.008, aa);
		}
	} else if (code == SHROOM_STEM) {
		// rolled paper: soft stripes
		col *= 0.95 + 0.07 * sin((side ? g.x : g.y) * 18.0);
	} else if (code == CRYSTAL) {
		// cut-paper crystal facets, glowing
		float facet = step(p.x, p.y) + step(1.0 - p.x, p.y) * 0.5;
		col *= 0.8 + 0.3 * facet;
		col *= 1.0 - 0.3 * line_mask(min(abs(p.x - p.y), abs(1.0 - p.x - p.y)), 0.012, aa);
		emit = col * (0.8 + 0.18 * sin(TIME * 2.2 + world_pos.x * 0.8 + world_pos.z * 0.6 + world_pos.y * 0.5));   // (a slow shimmer)
	} else if (code == TNT) {
		// red paper wrap with a cream label round the middle
		if (side) {
			float band = step(0.38, p.y) * step(p.y, 0.62);
			col = mix(col, vec3(0.95, 0.9, 0.78), band);
			col *= 1.0 - 0.4 * line_mask(min(abs(p.y - 0.38), abs(p.y - 0.62)), 0.012, aa);
		}
	} else if (code == PAPER) {
		// construction paper: fibres and nothing else
		col *= 0.95 + 0.08 * fbm(g * 10.0);
	}

	// every surface is paper: a fine grain
	grain *= detail;
	col *= 1.0 - grain + 2.0 * grain * vnoise(world_pos.xz * 31.0 + world_pos.y * 17.0);
	// real corners only: a crisp cut line with a lighter worn band inside it
	if (code != PLAIN && flags != 0) {
		col *= 1.0 + 0.1 * line_mask(abs(corner_d - 0.04), 0.025, aa) * detail;
		col *= 1.0 - outline * line_mask(corner_d, 0.018, aa);
	}
	col *= ao;
	col *= 1.0 - 0.4 * pom_depth;                   // deep in the flutes it is dark
	col = mix(vec3(dot(col, vec3(0.299, 0.587, 0.114))), col, saturation);
	// bump: the paper's relief shades it (surface-gradient bump mapping, no tangents needed)
	vec3 nb = n;
	// (derivatives outside the branch, for the same reason as line_mask's aa)
	vec3 dpdx = dFdx(world_pos);
	vec3 dpdy = dFdy(world_pos);
	float dhx = dFdx(height);
	float dhy = dFdy(height);
	if (detail > 0.01 && flags != 0) {
		vec3 r1 = cross(dpdy, n);
		vec3 r2 = cross(n, dpdx);
		float det = dot(dpdx, r1);
		vec3 grad = sign(det) * (dhx * r1 + dhy * r2);
		nb = normalize(abs(det) * n - grad * bump_strength * detail);
	}
	if (facet_n != vec3(0.0)) nb = facet_n;
	// the light bounced off a warm table from below and the cool sky above
	emit += col * mix(bounce_color, sky_fill, nb.y * 0.5 + 0.5) * bounce_strength * ao;

	ALBEDO = col;
	EMISSION = emit;
	ROUGHNESS = 1.0;
	NORMAL = normalize((VIEW_MATRIX * vec4(nb, 0.0)).xyz);
}

void light() {
	// soft, illustrated light: a gentle wrap round the sunny side; what the sun
	// doesn't reach is left to the cool ambient light (shadows, caves)
	float ndl = dot(NORMAL, LIGHT);
	float lit = smoothstep(-0.15, 0.7, ndl) * ATTENUATION;
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * lit;
}
