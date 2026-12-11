shader_type spatial;
render_mode cull_back;

// Photo terrain (Graphics: Photo, Forward+ only; docs/PHOTOREALISM.md).
// Physically lit: every block face reads a tileable PBR layer (albedo detail,
// normal, roughness, AO) picked by its paper material code, so cardboard has
// flutes and fibres, stone has cracks and moss, metal is brushed and shiny,
// cheese is waxy and pitted. Rain ("wet") pools in the low spots of floors
// and turns them into mirrors for the screen-space reflections.
//
// Same vertex data as the other terrain shaders: COLOR = the block's colour,
// UV.x = paper material code, UV.y = shading flags (0 as given, 1 tint +
// darker deeper down, 2 tint only), UV2.x = baked corner shading.

#include "res://assets/shaders/photo_common.gdshaderinc"

uniform int layer_of[32];                 // paper material code -> texture layer (PhotoLook sets it per arena)
uniform float wet = 0.0;                  // 0 dry .. 1 rain-soaked with puddles
uniform float tile = 0.5;                 // tiles per block
uniform float bump = 1.5;
uniform float wear = 1.0;                 // scuffs and handling marks
uniform float glow = 1.0;                 // crystal, lava and cheese emission
uniform int paint_top_layer = -1;         // city moods: painted floors are painted paving, not plaster
uniform vec3 lamp_tint : source_color = vec3(1.0);   // what colour glow blocks burn (street lamps at dusk)
uniform float street_glow = 0.0;          // night city: how strongly puddles carry the signs' colours
uniform float paint_warm = 0.0;           // 1 = only warm paint glows (lit awnings and lanterns at dusk)
uniform float lamp_mix = 0.0;             // 0 = the crystal's own colour .. 1 = lamp_tint
uniform float paint_glow = 0.0;           // neon arenas: bright painted blocks are lit signs
uniform float block_tint = 0.06;
uniform vec3 grade : source_color = vec3(1.0);

const float METAL_OF[16] = float[](0.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0);
// how many times finer than `tile` each layer repeats, and how deep its relief
// is: corrugated flutes and wood grain are small against a rat (a block is
// about a rat long), so they must not read as wicker or planks a block wide
const float FINE_OF[16] = float[](1.0, 3.0, 1.0, 1.5, 1.5, 2.0, 1.0, 2.0, 1.0, 1.5, 1.0, 1.0, 1.0, 1.0, 1.6, 1.0);
const float BUMP_OF[16] = float[](0.7, 0.45, 1.0, 1.0, 0.5, 0.5, 0.8, 0.8, 1.0, 1.0, 0.6, 0.8, 1.0, 0.6, 0.7, 0.8);
const float SPEC_OF[16] = float[](0.4, 0.35, 0.3, 0.45, 0.6, 0.45, 0.55, 0.15, 0.4, 0.5, 0.5, 0.9, 0.2, 0.5, 0.9, 0.4);

varying vec3 world_pos;
varying vec3 world_n;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_n = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

vec3 belt_ink(vec3 col, vec3 wp, int code, bool is_top) {
	if (!is_top) return col;
	vec2 d = code == 21 ? vec2(1.0, 0.0) : (code == 22 ? vec2(-1.0, 0.0) : (code == 23 ? vec2(0.0, 1.0) : vec2(0.0, -1.0)));
	vec2 pp = vec2(-d.y, d.x);
	float across = fract(dot(wp.xz, pp)) - 0.5;
	float v = fract(2.0 * (dot(wp.xz, d) - TIME * 3.0) + abs(across) * 1.6);
	float m = (1.0 - smoothstep(0.24, 0.3, v)) * smoothstep(0.0, 0.04, v) * (1.0 - smoothstep(0.26, 0.31, abs(across)));
	return mix(col, vec3(0.02, 0.015, 0.01), m * 0.85);
}

void fragment() {
	int code = int(UV.x + 0.5);
	int flags = int(UV.y + 0.5);
	vec3 n = normalize(world_n);
	vec3 col = to_linear(COLOR.rgb);
	vec3 cell = floor(world_pos - n * 0.01);
	bool top = n.y > 0.5;
	bool side = abs(n.y) < 0.5;
	bool belt = code >= 21 && code <= 24;
	int layer = layer_of[clamp(belt ? 1 : code, 0, 31)];
	if (code == 17 && top && paint_top_layer >= 0) {
		layer = paint_top_layer;
		col = mix(col, vec3(dot(col, vec3(0.3, 0.5, 0.2))), 0.35) * 0.7;   // road paint: worn, a little faded
	}
	if (code == 2 && side && fract(world_pos.y) < 0.8 && flags != 0) {
		// the side of a grass block: turf over the earth
		layer = layer_of[1];
		col = to_linear(vec3(0.47, 0.31, 0.20) * vec3(1.62, 1.74, 1.66) * 0.62);
	}
	if (flags > 0) {
		col *= 1.0 - block_tint + 2.0 * block_tint * hash13(cell);
	}

	vec2 uv; vec3 t; vec3 b;
	face_axes(world_pos, n, uv, t, b);
	if (layer == L_CARDBOARD && side) {
		uv = uv.yx;   // flutes run across a box's side, as on a real carton
		vec3 sw = t; t = b; b = sw;
	}
	vec3 at = vec3(uv * tile * FINE_OF[layer], float(layer));
	vec4 ta = texture(tex_a, at);
	vec4 tb = texture(tex_b, at);
	// wear at two larger scales, so a surface is never one flat colour or one
	// flat sheen from any distance: soft blotches, scuffs and handling marks
	float macro = texture(tex_a, vec3(uv * 0.061 + 0.37, float(L_SOIL))).a;
	vec4 mid_a = texture(tex_a, vec3(uv * 0.137 + 0.71, float(L_CONCRETE)));
	vec4 mid_b = texture(tex_b, vec3(uv * 0.137 + 0.71, float(L_CAP)));
	float scuff = texture(tex_a, vec3(uv * 0.31 + 0.19, float(L_MAT))).a;
	col *= ta.rgb * 2.0;
	col *= (0.8 + 0.4 * macro) * (0.9 + 0.2 * mid_a.a);
	col = mix(col, col * 1.25 + 0.02, (1.0 - scuff) * 0.5 * wear);
	if (belt) {
		col = belt_ink(col, world_pos, code, top);
	}
	if (layer == L_MAT && top && col.g > col.r * 1.4) {
		// a self-healing cutting mat: the printed measuring grid (fine lines
		// every quarter block, a heavier one on each block), fading with
		// distance before it can shimmer
		vec2 g4 = abs(fract(world_pos.xz * 4.0 + 0.5) - 0.5) / (fwidth(world_pos.xz * 4.0) + 1e-5);
		vec2 g1 = abs(fract(world_pos.xz + 0.5) - 0.5) / (fwidth(world_pos.xz) + 1e-5);
		float far = length(fwidth(world_pos.xz));
		float fine = (1.0 - clamp(min(g4.x, g4.y) - 0.2, 0.0, 1.0)) * (1.0 - smoothstep(0.02, 0.07, far));
		float bold = (1.0 - clamp(min(g1.x, g1.y) - 0.7, 0.0, 1.0)) * (1.0 - smoothstep(0.08, 0.3, far));
		col = mix(col, col * 1.5 + vec3(0.05, 0.09, 0.08), max(fine * 0.35, bold * 0.6));
	}

	float rough = clamp(tb.b + (mid_a.a - 0.5) * 0.3 + (1.0 - scuff) * 0.25 * wear, 0.04, 1.0);
	float metal = METAL_OF[layer];
	float spec = SPEC_OF[layer];
	vec2 nm = (tb.rg * 2.0 - 1.0) * bump * BUMP_OF[layer] + (mid_b.rg * 2.0 - 1.0) * 0.4 * bump;   // fine grain + broad dents
	float ao = tb.a;
	vec3 emit = vec3(0.0);

	if (code == 8) {            // lava: a crust over the glow
		float w = 0.5 + 0.5 * sin(world_pos.x * 1.3 + world_pos.z * 0.9 + TIME * 1.4);
		float crust = smoothstep(0.35, 0.6, ta.a + 0.25 * w);
		col = mix(vec3(0.02, 0.012, 0.01), vec3(0.9, 0.2, 0.03), crust);
		emit = mix(vec3(0.0), mix(vec3(2.6, 0.5, 0.06), vec3(4.0, 1.5, 0.2), w), crust) * glow;
		rough = mix(0.9, 0.35, crust);
	} else if (code == 16) {    // glow crystal: light from inside, glassy faces
		float pulse = 0.85 + 0.15 * sin(TIME * 2.2 + world_pos.x * 0.8 + world_pos.z * 0.6 + world_pos.y * 0.5);
		float lum = max(col.r, max(col.g, col.b));
		col = mix(col, lamp_tint * lum, lamp_mix);
		// keep the glow saturated so bloom reads as colour, not a white block
		vec3 hue = pow(col / max(lum, 0.05), vec3(1.8)) * lum;
		emit = hue * (1.0 + 1.4 * ta.a) * pulse * min(glow, 1.5);
		col *= 0.5;
	} else if (code == 9) {     // cheese: waxy, a little light gets through
		emit = col * 0.06 * glow;
	} else if (code == 17 && paint_glow > 0.0 && !top) {   // painted signs, windows and trim on walls: neon behind glass
		float hi = max(col.r, max(col.g, col.b));
		float lo = min(col.r, min(col.g, col.b));
		float neon = smoothstep(0.45, 0.8, (hi - lo) / max(hi, 0.001)) * smoothstep(0.12, 0.4, hi);
		neon *= mix(1.0, smoothstep(0.0, 0.25, col.r - max(col.g * 0.8, col.b)), paint_warm);
		// (the tube's colour pushed toward pure so bloom stays coloured instead of going white)
		emit = pow(col / max(hi, 0.05), vec3(1.7)) * paint_glow * 0.75 * neon * (0.93 + 0.07 * sin(TIME * 2.5 + cell.x + cell.y * 3.0));
		col *= 1.0 - 0.6 * neon;
		rough = mix(rough, 0.15, neon);
	} else if (code == 7) {     // cellophane / ice: clear and slick
		rough = 0.08;
		nm *= 0.4;
	}

	// rain: everything damp, puddles in the low spots of floors
	if (wet > 0.0) {
		float damp = wet * (1.0 - metal);
		float pool = 0.0;
		if (top) {
			float lay = texture(tex_a, vec3(world_pos.xz * 0.11, float(L_STONE))).a;
			pool = smoothstep(0.5 + 0.16 * wet, 0.4 + 0.06 * wet, ta.a * 0.25 + lay * 0.9) * wet;   // broad sheets of water (about a third of a soaked street), not just the gaps between the stones
		}
		col *= mix(1.0, 0.62, damp * 0.8);
		rough = mix(rough * mix(1.0, 0.55, damp), 0.04, pool);
		spec = mix(spec, 0.6, damp);
		nm *= 1.0 - pool;
		if (pool > 0.01 && street_glow > 0.0) {
			// standing water at a low angle carries the colours of the signs
			// above it (screen-space reflections only find what is on screen)
			vec3 vw = normalize(CAMERA_POSITION_WORLD - world_pos);
			float graze = pow(1.0 - clamp(vw.y, 0.0, 1.0), 3.0);
			float which = texture(tex_a, vec3(world_pos.xz * 0.043 + 0.2, float(L_SOIL))).a;
			vec3 sign_col = mix(vec3(1.0, 0.12, 0.55), vec3(0.08, 0.75, 1.0), smoothstep(0.42, 0.58, which));
			float streak = 0.6 + 0.4 * texture(tex_a, vec3(world_pos.xz * vec2(0.9, 0.12), float(L_METAL))).a;
			emit += sign_col * street_glow * pool * graze * streak;
		}
		if (pool > 0.01) {      // rain rings on the puddles
			vec2 q = world_pos.xz * 1.7;
			vec2 g = floor(q);
			float ph = fract(TIME * 0.9 + hash13(vec3(g, 3.0)));
			vec2 d = fract(q) - 0.5 - 0.3 * (vec2(hash13(vec3(g, 5.0)), hash13(vec3(g, 9.0))) - 0.5);
			float r = length(d);
			float ring = sin((r - ph * 0.5) * 40.0) * smoothstep(0.08, 0.0, abs(r - ph * 0.5)) * (1.0 - ph);
			nm += normalize(d + 0.0001) * ring * 0.5 * pool;
		}
	}

	float corner = UV2.x > 0.0 ? UV2.x : 1.0;   // the corner shading baked into the mesh
	if (flags == 1) {
		col *= clamp(0.8 + 0.2 * cell.y / 28.0, 0.8, 1.0);
	}
	col *= mix(1.0, corner, 0.55);
	vec3 wn = normalize(t * nm.x + b * nm.y + n * sqrt(max(1.0 - dot(nm, nm), 0.05)));
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
	ALBEDO = col * grade;
	ROUGHNESS = clamp(rough, 0.03, 1.0);
	METALLIC = metal;
	SPECULAR = spec;
	AO = ao * corner;
	AO_LIGHT_AFFECT = 0.35;
	EMISSION = emit;
	if (code == 9 || code == 16) {
		BACKLIGHT = col * 0.5;
	}
}
