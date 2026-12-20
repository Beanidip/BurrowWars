shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_disabled;

// Papercraft Lite terrain: the paper look read from baked pictures instead of
// worked out every pixel (terrain.gdshader). One texture read a pixel from
// the paper atlas (tools/make_paper_lite.py: kraft, felt with scalloped
// edges, the corrugated inside of a dug face, painted stone, craft sticks...),
// laid on each face by world position so it tiles block by block; the corner
// shading and "this face was dug open" come baked into the mesh (UV2, see
// ChunkMesher._face_key). Plain sun-and-sky light, as in the Smooth look.
//
// Atlas layers are multipliers over the block's colour (RGB x2) with a mask
// for a second colour in A (stored as 1 - mask), except lava, water and scrap
// (absolute colours).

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
#define TNT 18
#define WALL 20

uniform sampler2DArray atlas : source_color, filter_linear_mipmap, repeat_enable;
uniform float block_tint = 0.05;
uniform float fill = 0.1;
uniform vec3 bounce_color = vec3(0.95, 0.72, 0.50);
uniform vec3 sky_fill = vec3(0.62, 0.74, 0.98);
uniform float saturation = 1.15;
uniform float ink = 0.55;                     // the inked cut edge: how dark (0: none)
uniform float ink_width = 0.03;               // its width near the camera (blocks)

const vec3 KRAFT = vec3(1.62, 1.74, 1.66);
const vec3 EARTH = vec3(0.47, 0.31, 0.20) * vec3(1.62, 1.74, 1.66);

varying vec3 world_pos;
varying vec3 world_n;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_n = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

float hash13(vec3 p3) {
	p3 = fract(p3 * 0.1031);
	p3 += dot(p3, p3.zyx + 31.32);
	return fract((p3.x + p3.y) * p3.z);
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

// The inked cut edge (docs/TECH_AUDIT.md item 5): a thin warm-dark line
// where a block's face meets open air beside it (the open-beside bits baked
// into UV2.y, ChunkMesher._face_key), the way a papercraft model's cut
// edges read against what is behind them. Never between two flush blocks,
// so merged faces don't turn into a grid. At least about a pixel wide, so
// far hills keep their outline; a little fainter far off.
float ink_edge(vec3 wp, vec3 n, float nb, float dist) {
	int bits = int(nb + 0.5);
	bool side = abs(n.y) < 0.5;
	vec3 loc = wp - floor(wp - n * 0.01);
	vec2 p = side ? vec2(abs(n.x) > 0.5 ? loc.z : loc.x, loc.y) : loc.xz;
	vec2 fw = fwidth(p);
	float el = float((bits >> 1) & 1), er = float((bits >> 2) & 1);
	float ed = float((bits >> 3) & 1), eu = float((bits >> 4) & 1);
	float dx = min(mix(9.0, p.x, el), mix(9.0, 1.0 - p.x, er));
	float dy = min(mix(9.0, p.y, ed), mix(9.0, 1.0 - p.y, eu));
	float wx = max(ink_width, fw.x * 1.1);
	float wy = max(ink_width, fw.y * 1.1);
	float m = max(1.0 - smoothstep(wx, wx + fw.x, dx), 1.0 - smoothstep(wy, wy + fw.y, dy));
	return m * ink * mix(1.0, 0.6, smoothstep(30.0, 120.0, dist));
}

void fragment() {
	int code = int(UV.x + 0.5);
	int flags = int(UV.y + 0.5);
	float ao = UV2.x > 0.0 ? UV2.x : 1.0;
	bool dug = mod(UV2.y, 2.0) > 0.5;   // (UV2.y = dug + 2 x the open-beside bits, ChunkMesher._face_key)
	vec3 n = world_n;
	bool side = abs(n.y) < 0.5;
	bool top = n.y > 0.5;
	// the face's own coordinates in blocks: across, and up (sides) / along z (tops)
	vec2 g = side ? vec2(abs(n.x) > 0.5 ? world_pos.z : world_pos.x, -world_pos.y) : world_pos.xz;
	vec3 cell = floor(world_pos - n * 0.01);
	vec3 col = COLOR.rgb;
	float edge = ink_edge(world_pos, n, UV2.y, length(world_pos - CAMERA_POSITION_WORLD));   // (before any branch: fwidth)
	if (code >= 21 && code <= 24) {
		col = belt_ink(col, world_pos, code, top);
		code = 0;
	}
	vec3 emit = vec3(0.0);

	float layer = 0.0;           // paper
	vec3 second = col;           // what the atlas mask (A) blends towards
	bool absolute = false;
	if (code == CARDBOARD) {
		col *= KRAFT;
		layer = dug ? 3.0 : (side ? 2.0 : 1.0);
	} else if (code == GRASS) {
		col *= vec3(1.06, 0.94, 0.66);
		second = EARTH;
		if (side) {
			layer = 5.0;
		} else if (top) {
			layer = 4.0;
		} else {
			col = EARTH;
			layer = 1.0;
		}
	} else if (code == STONE) {
		layer = dug ? 3.0 : (side ? 7.0 : 6.0);
	} else if (code == FOIL) {
		layer = 23.0;
		absolute = true;
	} else if (code == CARDSTOCK) {
		layer = 20.0;
	} else if (code == STICKS) {
		layer = 8.0;
	} else if (code == CELLOPHANE) {
		layer = 9.0;
	} else if (code == LAVA) {
		layer = 21.0;
		absolute = true;
		g = g * 0.5 + vec2(TIME * 0.03, TIME * 0.012);   // the paper layers drift
	} else if (code == CHEESE) {
		layer = 10.0;
	} else if (code == BEDROCK) {
		layer = 18.0;
	} else if (code == FELT) {
		layer = 11.0;
		second = vec3(0.76, 0.54, 0.33);               // worn back to kraft on the corners
	} else if (code == BRICK) {
		layer = 12.0;
		second = vec3(0.92, 0.9, 0.85);                // chalk mortar
	} else if (code == LEAVES) {
		layer = 13.0;
	} else if (code == SHROOM_CAP) {
		layer = 14.0;
		second = vec3(0.97, 0.95, 0.9);                // white dots
	} else if (code == SHROOM_STEM) {
		layer = 15.0;
	} else if (code == CRYSTAL) {
		layer = 16.0;
	} else if (code == TNT) {
		layer = side ? 17.0 : 0.0;
		second = vec3(0.95, 0.9, 0.78);                // the cream label
	} else if (code == WALL) {
		layer = 19.0;
	}

	vec4 t = texture(atlas, vec3(g, layer));
	if (absolute) {
		col = t.rgb * (code == FOIL ? COLOR.rgb / max(max(COLOR.r, COLOR.g), max(COLOR.b, 0.001)) : vec3(1.0));
	} else {
		col = mix(col, second, 1.0 - t.a) * t.rgb * 2.0;   // (A holds 1 - the mask)
	}
	if (flags > 0 && code != LAVA) {
		col *= 1.0 - block_tint + 2.0 * block_tint * hash13(cell);
		if (flags == 1) {
			col *= clamp(0.78 + 0.22 * cell.y / 28.0, 0.78, 1.0);   // a little darker deeper down
		}
	}
	col *= ao;
	if (code != LAVA && code != CRYSTAL) {
		col = mix(col, col * 0.32 + vec3(0.02, 0.015, 0.01), edge);
	}
	if (code == LAVA) {
		emit = col * 0.85;
	} else if (code == CRYSTAL) {
		emit = col * (0.8 + 0.18 * sin(TIME * 2.2 + world_pos.x * 0.8 + world_pos.z * 0.6 + world_pos.y * 0.5));   // (a slow shimmer)
	} else if (code == CHEESE) {
		emit = col * 0.18;
	}
	col = mix(vec3(dot(col, vec3(0.299, 0.587, 0.114))), col, saturation);
	emit += col * mix(bounce_color, sky_fill, normalize(n).y * 0.5 + 0.5) * fill;
	ALBEDO = col;
	EMISSION = emit;
	ROUGHNESS = 1.0;
}
