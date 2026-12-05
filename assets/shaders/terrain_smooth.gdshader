shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_disabled;

// Smooth terrain (Graphics: Medium and Low): the cheap counterpart of
// terrain.gdshader, for modest graphics chips. Smooth, flat colours straight
// from the mesh (each block's colour, shaded per side by ChunkMesher), a
// gentle tint per block so merged faces still read as blocks, a little darker
// deeper down, and plain sun-and-sky lighting. No textures, no noise, no
// block-grid lookups, no relief: a handful of instructions a pixel.
// Lava, glow crystals and cheese still glow.
//
// Same vertex data as terrain.gdshader: UV.x = paper material code, UV.y =
// shading flags (0 as given, 1 tint + darker deeper down, 2 tint only), and
// the mesh carries real normals.

#define CARDBOARD 1
#define GRASS 2
#define LAVA 8
#define CHEESE 9
#define CRYSTAL 16

uniform float block_tint = 0.07;              // per-block brightness variation
uniform float fill = 0.07;                    // soft fill light: warm from below, cool from the sky
uniform vec3 bounce_color = vec3(0.95, 0.72, 0.50);
uniform vec3 sky_fill = vec3(0.62, 0.74, 0.98);
uniform float saturation = 1.22;

const vec3 KRAFT = vec3(1.62, 1.74, 1.66);   // the dirt colour -> a tan kraft board (as on High)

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

void fragment() {
	int code = int(UV.x + 0.5);
	int flags = int(UV.y + 0.5);
	vec3 col = COLOR.rgb;
	vec3 cell = floor(world_pos - world_n * 0.01);
	bool side = abs(world_n.y) < 0.5;
	if (flags > 0) {
		col *= 1.0 - block_tint + 2.0 * block_tint * hash13(cell);
		if (flags == 1) {
			col *= clamp(0.78 + 0.22 * cell.y / 28.0, 0.78, 1.0);   // a little darker deeper down
		}
	}
	vec3 emit = vec3(0.0);
	if (code == CARDBOARD) {
		col *= KRAFT;
	} else if (code == GRASS) {
		col *= vec3(1.06, 0.94, 0.66);   // mossy felt green
		if (side && fract(world_pos.y) < 0.8 && flags != 0) {
			// the side of a grass block: a green lip over the earth
			col = vec3(0.47, 0.31, 0.20) * KRAFT * clamp(0.78 + 0.22 * cell.y / 28.0, 0.78, 1.0);
		}
	} else if (code == LAVA) {
		float w = 0.5 + 0.5 * sin(world_pos.x * 1.3 + world_pos.z * 0.9 + TIME * 1.4);
		col = mix(vec3(0.85, 0.16, 0.06), vec3(1.0, 0.5, 0.08), w);
		emit = col * 0.85;
	} else if (code == CRYSTAL) {
		emit = col * (0.8 + 0.18 * sin(TIME * 2.2 + world_pos.x * 0.8 + world_pos.z * 0.6 + world_pos.y * 0.5));   // (a slow shimmer)
	} else if (code == CHEESE) {
		col *= 1.05;
		emit = col * 0.18;
	}
	col *= UV2.x > 0.0 ? UV2.x : 1.0;   // the corner shading baked into the mesh (ChunkMesher._face_key)
	col = mix(vec3(dot(col, vec3(0.299, 0.587, 0.114))), col, saturation);
	emit += col * mix(bounce_color, sky_fill, normalize(world_n).y * 0.5 + 0.5) * fill;
	ALBEDO = col;
	EMISSION = emit;
	ROUGHNESS = 1.0;
}
