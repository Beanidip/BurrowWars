// Shared by the Photo look's shaders (docs/PHOTOREALISM.md).
// tex_a: rgb = albedo multiplier / 2, a = height; tex_b: rg = normal, b = roughness, a = AO.
uniform sampler2DArray tex_a : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray tex_b : filter_linear_mipmap_anisotropic, repeat_enable;

#define L_PLASTER 0
#define L_CARDBOARD 1
#define L_SOIL 2
#define L_STONE 3
#define L_METAL 4
#define L_WOOD 5
#define L_CHEESE 6
#define L_FELT 7
#define L_BRICK 8
#define L_COBBLE 9
#define L_MAT 10
#define L_CRYSTAL 11
#define L_MOSS 12
#define L_CAP 13
#define L_OBSIDIAN 14
#define L_CONCRETE 15

vec3 to_linear(vec3 c) {
	return pow(max(c, vec3(0.0)), vec3(2.2));
}

float hash13(vec3 p3) {
	p3 = fract(p3 * 0.1031);
	p3 += dot(p3, p3.zyx + 31.32);
	return fract((p3.x + p3.y) * p3.z);
}

// A face's texture axes from its (axis-aligned-ish) normal: uv plus the world
// tangent and bitangent the normal map's x and y run along.
void face_axes(vec3 p, vec3 n, out vec2 uv, out vec3 t, out vec3 b) {
	vec3 an = abs(n);
	if (an.y >= an.x && an.y >= an.z) {
		uv = p.xz; t = vec3(1.0, 0.0, 0.0); b = vec3(0.0, 0.0, 1.0);
	} else if (an.x >= an.z) {
		uv = p.zy; t = vec3(0.0, 0.0, 1.0); b = vec3(0.0, 1.0, 0.0);
	} else {
		uv = p.xy; t = vec3(1.0, 0.0, 0.0); b = vec3(0.0, 1.0, 0.0);
	}
}
