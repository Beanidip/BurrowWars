shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_disabled;

// Papercraft terrain (experimental branch). The world is a diorama built
// from craft supplies: the ground is stacked sheets of corrugated cardboard
// dressed in construction paper. Where the map is as it was made, you see the
// paper skin (kraft liner, green paper sheets, painted card); wherever a rat
// has dug, the cut exposes the cardboard's corrugated inside and torn liner.
//
// The block grid itself never shows as lines: VoxelWorld hands the shader the
// grid as 3D textures (vox_now / vox_orig, raw block ids), so a face knows its
// neighbours. Edge lines appear only on real convex corners, inside corners
// get soft ambient occlusion, and coplanar blocks read as one surface.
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

uniform float grain_strength = 0.05;
uniform float outline_strength = 0.32;
uniform float ao_strength = 0.55;
const float NEAR_GRID = 70.0;
uniform float saturation = 1.22;
uniform sampler3D vox_now : filter_nearest;
uniform sampler3D vox_orig : filter_nearest;
uniform float opaque_lut[128];
uniform vec3 world_size = vec3(128.0, 64.0, 128.0);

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
float line_mask(float d, float w) {
	float aa = fwidth(d) + 0.002;
	return 1.0 - smoothstep(w, w + aa, d);
}

// warm orange kraft cardboard
const vec3 KRAFT = vec3(1.62, 1.74, 1.66);   // dirt colour -> a tan kraft board

// a cut edge of corrugated card: flat liner sheets with the wavy fluted
// medium running between them, layers rows to a block
vec3 corrugated(vec3 col, vec2 g, float layers, float detail) {
	float row = floor(g.y * layers);
	float ly = fract(g.y * layers);
	float liner = line_mask(min(ly, 1.0 - ly), 0.09);
	float wave = 0.5 + 0.36 * sin((g.x + 0.37 * row) * 6.2831 * 6.0);
	float medium = line_mask(abs(ly - wave), 0.05);
	float hollow = 0.66 + 0.26 * smoothstep(0.0, 0.5, abs(ly - wave));   // the shadowy flutes either side
	col *= mix(0.93, hollow, detail);
	col = mix(col, col * 1.3, medium * detail);
	col = mix(col, col * 1.1, liner);
	return col;
}

// 1 if the cell holds an opaque cube (in the map now, or as it was made)
float solid_in(sampler3D t, ivec3 c) {
	if (c.y >= int(world_size.y)) return 0.0;
	if (c.x < 0 || c.z < 0 || c.y < 0 || c.x >= int(world_size.x) || c.z >= int(world_size.z)) return 1.0;
	int id = int(texelFetch(t, ivec3(c.x, c.z, c.y), 0).r * 255.0 + 0.5);
	return opaque_lut[clamp(id, 0, 127)];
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

// the top lip of a cliff face: the cardboard's edge seen side-on, a light
// zigzag of fluting between two liner strips, dark gaps behind
vec3 lip(vec3 col, vec2 g, vec2 p, float detail) {
	const float H = 0.16;
	float v = (p.y - (1.0 - H)) / H;                 // 0 at the lip's bottom, 1 at the top edge
	if (v < 0.0) return col;
	vec3 kraft = vec3(0.86, 0.68, 0.44);
	float tri = abs(fract(g.x * 7.0) - 0.5) * 2.0;
	float zig = 0.2 + 0.6 * tri;
	float medium = line_mask(abs(v - zig), 0.11);
	float liner = max(step(0.86, v), step(v, 0.12));
	vec3 c = mix(kraft * 0.42, kraft, max(medium, liner));
	c *= 1.0 - 0.25 * line_mask(abs(v - 0.12), 0.02) - 0.25 * line_mask(abs(v - 0.86), 0.02);
	c = mix(c, col, 1.0 - detail * 0.85);
	// a soft shadow the lip's overhang throws on the face just under it
	return v > 0.0 ? c : col;
}

// a face of corrugated card: as made, the smooth kraft liner (soft long
// wrinkles); cut open, the fluted inside - and round a cut, the torn liner
vec3 card_face(vec3 col, vec2 g, vec2 p, bool side, float dug, float corner_d, float layers, float detail) {
	if (dug < 0.5) {
		// the board's outer skin: mottled and speckled like real chipboard
		// (warmer and darker on the cliff sides, sun-bleached tan on top)
		if (side) col *= vec3(1.0, 0.84, 0.72);
		col *= 0.86 + 0.22 * fbm(g * 3.1) + 0.06 * fbm(vec2(g.x * 0.6, g.y * 9.0));
		float sp = hash12(floor(g * 38.0));
		col *= mix(1.0, sp > 0.94 ? 0.72 : (sp < 0.03 ? 1.18 : 1.0), detail);
		col *= 1.0 - 0.06 * line_mask(abs(fbm(g * 0.7) - 0.5), 0.02) * detail;   // a crease or two
		return col;
	}
	if (side) {
		col = corrugated(col, g, layers, detail);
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
	return col;
}

// now and then a block is patched with an X of masking tape
vec3 tape_patch(vec3 col, vec2 p, float bh, float detail) {
	if (bh < 0.965 || detail < 0.05) return col;
	float k = fract(bh * 37.0);
	vec2 c = vec2(0.35 + 0.3 * k, 0.4 + 0.25 * fract(bh * 91.0));
	float a = 0.6 + 0.4 * k;
	vec2 d1 = vec2(cos(a), sin(a)) * 0.26;
	vec2 d2 = vec2(cos(a + 1.7), sin(a + 1.7)) * 0.24;
	float t1 = seg(p, c - d1, c + d1);
	float t2 = seg(p, c - d2, c + d2);
	float t = min(t1, t2);
	float on = line_mask(t, 0.055);
	vec3 tape = vec3(0.93, 0.86, 0.66) * (0.96 + 0.06 * vnoise(p * 40.0));
	col = mix(col, tape, on * 0.9 * detail);
	col *= 1.0 - 0.18 * line_mask(abs(t - 0.055), 0.008);   // its edges
	return col;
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

	vec3 inside = world_pos - n * 0.002;
	vec3 cell = floor(inside);
	vec3 loc = inside - cell;                       // 0..1 inside the block
	// 2D coordinates on the face: u runs across, v runs up (sides) / along z (top)
	vec2 g = side ? vec2(abs(n.x) > 0.5 ? world_pos.z : world_pos.x, world_pos.y) : world_pos.xz;
	vec2 p = side ? vec2(abs(n.x) > 0.5 ? loc.z : loc.x, loc.y) : loc.xz;
	float bh = hash13(cell);                        // one random number per block

	// the neighbourhood, from the block grid
	ivec3 ci = ivec3(cell);
	ivec3 ai = ci + ivec3(n);                       // the open cell this face looks into
	ivec3 t1 = side ? (abs(n.x) > 0.5 ? ivec3(0, 0, 1) : ivec3(1, 0, 0)) : ivec3(1, 0, 0);
	ivec3 t2 = side ? ivec3(0, 1, 0) : ivec3(0, 0, 1);
	float dug = solid_in(vox_orig, ai);             // it was solid when the map was made: a cut face
	// (beyond NEAR_GRID the lookups are skipped: corners are too small to see there)
	float ao = 1.0;
	float corner_d = 9.0;
	float lip_open = 0.0;                           // the block above this side face is open: the lip shows
	if (length(to_cam) < NEAR_GRID) {
		// soft occlusion where this face meets other blocks (per corner, blended)
		float sl = solid_in(vox_now, ai - t1), sr = solid_in(vox_now, ai + t1);
		float sd = solid_in(vox_now, ai - t2), su = solid_in(vox_now, ai + t2);
		float cld = solid_in(vox_now, ai - t1 - t2), crd = solid_in(vox_now, ai + t1 - t2);
		float clu = solid_in(vox_now, ai - t1 + t2), cru = solid_in(vox_now, ai + t1 + t2);
		float o_ld = sl * sd > 0.5 ? 3.0 : sl + sd + cld;
		float o_rd = sr * sd > 0.5 ? 3.0 : sr + sd + crd;
		float o_lu = sl * su > 0.5 ? 3.0 : sl + su + clu;
		float o_ru = sr * su > 0.5 ? 3.0 : sr + su + cru;
		vec2 sp = smoothstep(0.0, 1.0, p);
		float occ = mix(mix(o_ld, o_rd, sp.x), mix(o_lu, o_ru, sp.x), sp.y) / 3.0;
		ao = 1.0 - ao_strength * occ * occ * (2.0 - occ);
		// convex corners: the face ends where the block beside it is open
		float el = 1.0 - solid_in(vox_now, ci - t1), er = 1.0 - solid_in(vox_now, ci + t1);
		float ed = 1.0 - solid_in(vox_now, ci - t2), eu = 1.0 - solid_in(vox_now, ci + t2);
		corner_d = min(min(mix(9.0, p.x, el), mix(9.0, 1.0 - p.x, er)), min(mix(9.0, p.y, ed), mix(9.0, 1.0 - p.y, eu)));
		lip_open = side ? eu : 0.0;
	}
	// fine detail (fluting, fibres) fades out with distance, so far terrain
	// stays calm instead of shimmering
	float detail = 1.0 - smoothstep(18.0, 55.0, length(to_cam));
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
		col = card_face(col, g, p, side, dug, corner_d, code == BEDROCK ? 2.0 : 3.0, detail);
		if (code == CARDBOARD && dug < 0.5) col = tape_patch(col, p, bh, detail);
		if (side && lip_open > 0.5 && code != BEDROCK) col = lip(col, g, p, detail);
		if (code == WALL) {
			col *= 1.0 - 0.35 * line_mask(length(p - vec2(0.15, 0.85)), 0.045);   // split-pin fasteners
			col *= 1.0 - 0.35 * line_mask(length(p - vec2(0.85, 0.15)), 0.045);
		}
		if (code == BEDROCK) outline = 0.4;
	} else if (code == GRASS) {
		col *= vec3(1.06, 0.94, 0.66);                 // mossy, warm felt green rather than neon
		vec3 green = col;
		if (side) {
			// a felt moss blanket over the top, dripping down the cardboard in
			// rounded runs of different lengths
			float u = g.x * 3.0;
			float fu = fract(u);
			float r = hash12(vec2(floor(u), cell.y * 3.1 + (abs(n.x) > 0.5 ? cell.x : cell.z) * 7.7));
			float run = r > 0.55 ? 0.08 + 0.3 * (r - 0.55) * 2.0 : 0.0;   // only some columns drip
			float round_ = sqrt(max(0.0, 1.0 - pow(2.0 * fu - 1.0, 2.0)));
			float cut = 0.95 - run * round_ + 0.02 * vnoise(g * 13.0);
			if (lip_open < 0.5) cut = 0.76 - (0.05 + 0.3 * r * r) * round_;   // under an overhang: the old drape
			vec3 dirt = card_face(vec3(0.47, 0.31, 0.20) * KRAFT * (dot(base, vec3(0.333)) / 0.423), g, p, true, dug, corner_d, 3.0, detail);
			if (dug > 0.5) cut = mix(0.86, cut, 0.4);     // a cut through grass leaves just a thin green skin
			if (flags == 1) dirt *= clamp(0.62 + 0.38 * cell.y / 28.0, 0.62, 1.0);
			if (lip_open > 0.5 && dug < 0.5) dirt = lip(dirt, g, p - vec2(0.0, 0.035), detail);   // the ledge's corrugated edge, just under the felt
			float on_grass = step(cut, p.y);
			vec3 felt = green * (0.92 + 0.12 * fbm(g * 6.0) + 0.06 * (hash12(floor(g * 96.0)) - 0.5) * detail);
			col = mix(dirt, felt, on_grass);
			col *= 1.0 - 0.3 * on_grass * line_mask(p.y - cut, 0.018);   // the felt's darker cut edge
			// the felt throws a little shadow on the card under it
			col *= 1.0 - 0.3 * (1.0 - on_grass) * (1.0 - smoothstep(0.0, 0.08, cut - p.y));
		} else {
			// big overlapping sheets of construction paper, each a slightly
			// different green, every cut edge throwing a thin shadow
			vec3 sh = sheets(g, 5.5);
			col *= 0.9 + 0.2 * sh.x;
			col *= 0.95 + 0.07 * fbm(g * 3.0);
			col *= 1.0 - 0.28 * (1.0 - smoothstep(0.0, 0.09, sh.y));
			col *= 1.0 + 0.1 * line_mask(abs(sh.y - 0.1), 0.012);
			col *= 0.92 + 0.16 * smoothstep(0.35, 0.75, fbm(g * 0.8 + 11.0));                 // sunny and mossy patches
			col *= 1.0 + 0.08 * (hash12(floor(g * 60.0)) - 0.5) * detail;                   // felt fuzz
		}
	} else if (code == STONE) {
		// grey painted card: dry-brush strokes and pencilled cracks; cut open,
		// it is grey board with the same fluted inside
		if (dug > 0.5) {
			col = card_face(col * 0.95, g, p, side, 1.0, corner_d, 2.0, detail);
		}
		col *= 0.9 + 0.16 * fbm(vec2(g.x * 3.0 + g.y * 5.0, g.y * 1.5));
		if (bh > 0.35) {
			vec2 a = vec2(0.1 + 0.3 * bh, 0.95);
			vec2 b = vec2(0.45 + 0.2 * fract(bh * 7.0), 0.5);
			vec2 c = vec2(0.85 - 0.2 * fract(bh * 13.0), 0.12);
			float crack = min(seg(p, a, b), seg(p, b, c));
			crack = min(crack, seg(p, b, b + vec2(0.25, 0.08)));
			col *= 1.0 - 0.45 * line_mask(crack, 0.012);
		}
	} else if (code == FOIL) {
		// crumpled foil: sharp facets that catch the light
		float k = vnoise(g * 5.0) * 0.6 + vnoise(g * 13.0) * 0.4;
		float facet = abs(fract(k * 4.0) - 0.5) * 2.0;
		col *= 0.72 + 0.55 * facet;
		col = mix(col, vec3(1.0), 0.18 * pow(facet, 6.0));
		// and now and then a bottle cap pressed into it
		if (bh > 0.55) {
			float r = length(p - vec2(0.5));
			col *= 1.0 - 0.3 * line_mask(abs(r - 0.28), 0.03);
			col *= 1.0 - 0.2 * step(r, 0.25) * step(0.5, fract(atan(p.y - 0.5, p.x - 0.5) * 3.18));
		}
	} else if (code == CARDSTOCK) {
		// dark folded cardstock: one crease across each face
		float diag = bh > 0.5 ? p.x - p.y : p.x + p.y - 1.0;
		col *= diag > 0.0 ? 1.25 : 0.85;
		col += vec3(0.08, 0.05, 0.12) * line_mask(abs(diag), 0.015);
	} else if (code == STICKS) {
		// painted craft sticks, side by side
		float across = side ? g.x : g.y + g.x * 0.0;
		float k = fract(across * 3.0);
		float idx = floor(across * 3.0);
		col *= 0.9 + 0.18 * hash12(vec2(idx, cell.y));
		col *= 1.0 - 0.45 * line_mask(min(k, 1.0 - k), 0.045);
		col *= 0.95 + 0.08 * sin((side ? g.y : g.x) * 40.0 + idx * 3.0);   // wood grain
		outline = 0.3;
	} else if (code == CELLOPHANE) {
		// glossy cellophane: bright streaks and a clear edge
		float streak = line_mask(abs(fract((g.x + g.y) * 1.2 + bh) - 0.5), 0.06);
		col = mix(col, vec3(1.0), 0.35 * streak);
		col *= 1.0 + 0.25 * (1.0 - smoothstep(0.0, 0.12, edge));
		outline = 0.08;
	} else if (code == LAVA) {
		// layered orange and red paper, its ripples drifting
		float w = sin(g.x * 2.1 + TIME * 1.2) + sin(g.y * 2.7 - TIME * 0.9) + sin((g.x + g.y) * 1.3 + TIME * 0.7);
		float band = fract(w * 0.35 + 0.5);
		vec3 c1 = vec3(1.0, 0.36, 0.06);
		vec3 c2 = vec3(1.0, 0.62, 0.12);
		vec3 c3 = vec3(0.86, 0.16, 0.08);
		col = band < 0.33 ? c3 : (band < 0.7 ? c1 : c2);
		col *= 1.0 - 0.25 * line_mask(min(abs(band - 0.33), abs(band - 0.7)), 0.03);
		emit = col * 0.85;
		outline = 0.0;
		grain = 0.03;
	} else if (code == CHEESE) {
		// a sculpted paper cheese: holes with drawn shadows
		col *= 1.05;
		for (int i = 0; i < 3; i++) {
			vec2 c = vec2(hash13(cell + float(i) * 3.1 + n), hash13(cell + float(i) * 5.7 - n)) * 0.6 + 0.2;
			float r = 0.08 + 0.08 * hash13(cell + float(i) * 9.3);
			float d = length(p - c);
			col *= d < r ? 0.72 + 0.2 * smoothstep(r * 0.2, r, length(p - c - vec2(0.03, -0.03))) : 1.0;
			col *= 1.0 - 0.4 * line_mask(abs(d - r), 0.008);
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
		col = mix(col, vec3(0.74, 0.56, 0.36), 0.75 * wear);
		grain = 0.04;
	} else if (code == BRICK) {
		// paper bricks, chalk mortar
		float row = floor(g.y * 4.0);
		float bx = g.x * 2.0 + (mod(row, 2.0) * 0.5);
		float mortar = min(line_mask(min(fract(g.y * 4.0), 1.0 - fract(g.y * 4.0)), 0.06),
				1.0);
		mortar = max(mortar, side ? line_mask(min(fract(bx), 1.0 - fract(bx)), 0.03) : 0.0);
		col *= 0.92 + 0.16 * hash12(vec2(floor(bx), row));
		col = mix(col, vec3(0.92, 0.88, 0.80), 0.75 * mortar);
	} else if (code == LEAVES) {
		// layered cardstock leaves: rows of scalloped strips, each row's
		// edge overlapping the one below and dropping a shadow on it
		vec2 q = g * vec2(2.5, 2.5);
		float row = floor(q.y);
		float fy = fract(q.y);
		float sx = q.x + 0.5 * mod(row, 2.0);
		float scal = 0.32 - 0.24 * sqrt(max(0.0, 1.0 - pow(2.0 * fract(sx) - 1.0, 2.0)));   // the strip's scalloped bottom edge
		bool own = fy >= scal;
		float piece = own ? row : row - 1.0;
		col *= 0.84 + 0.3 * hash12(vec2(floor(q.x * 0.5 + 0.5 * mod(piece, 2.0)), piece + cell.x * 0.13));
		if (own) {
			col *= 1.06 - 0.12 * (fy - scal);                             // the strip catches light at its curled edge
			col *= 1.0 - 0.35 * line_mask(fy - scal, 0.02);               // its cut rim
		} else {
			col *= 0.62 + 0.38 * smoothstep(0.0, 0.22, scal - fy);        // the shadow under the strip above
		}
		outline = 0.2;
	} else if (code == SHROOM_CAP) {
		// painted cap with white dots
		for (int i = 0; i < 2; i++) {
			vec2 c = vec2(hash13(cell + float(i) * 2.3 + n * 1.7), hash13(cell - float(i) * 4.1 + n)) * 0.6 + 0.2;
			float d = length(p - c);
			float r = 0.12 + 0.06 * hash13(cell * 1.3 + float(i));
			col = mix(col, vec3(0.98, 0.95, 0.88), step(d, r));
			col *= 1.0 - 0.35 * line_mask(abs(d - r), 0.008);
		}
	} else if (code == SHROOM_STEM) {
		// rolled paper: soft stripes
		col *= 0.95 + 0.07 * sin((side ? g.x : g.y) * 18.0);
	} else if (code == CRYSTAL) {
		// cut-paper crystal facets, glowing
		float facet = step(p.x, p.y) + step(1.0 - p.x, p.y) * 0.5;
		col *= 0.8 + 0.3 * facet;
		col *= 1.0 - 0.3 * line_mask(min(abs(p.x - p.y), abs(1.0 - p.x - p.y)), 0.012);
		emit = col * 0.6;
	} else if (code == TNT) {
		// red paper wrap with a cream label round the middle
		if (side) {
			float band = step(0.38, p.y) * step(p.y, 0.62);
			col = mix(col, vec3(0.95, 0.9, 0.78), band);
			col *= 1.0 - 0.4 * line_mask(min(abs(p.y - 0.38), abs(p.y - 0.62)), 0.012);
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
		col *= 1.0 + 0.1 * line_mask(abs(corner_d - 0.04), 0.025) * detail;
		col *= 1.0 - outline * line_mask(corner_d, 0.018);
	}
	col *= ao;
	col = mix(vec3(dot(col, vec3(0.299, 0.587, 0.114))), col, saturation);

	ALBEDO = col;
	EMISSION = emit;
	ROUGHNESS = 1.0;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
}

void light() {
	// soft, illustrated light: a gentle wrap round the sunny side; what the sun
	// doesn't reach is left to the cool ambient light (shadows, caves)
	float ndl = dot(NORMAL, LIGHT);
	float lit = smoothstep(-0.15, 0.7, ndl) * ATTENUATION;
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * lit;
}
