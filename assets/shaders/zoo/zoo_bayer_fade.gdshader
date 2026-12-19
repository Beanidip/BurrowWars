shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_disabled, depth_draw_opaque;
// Shader Zoo 3: Bayer 4x4 dither fade.
// Fades a thing out near the camera (or by hand, with `opacity`) by dropping
// pixels in a 4x4 pattern. It stays in the opaque pass: no blending, no
// sorting, no overdraw, and it still writes depth. The cut is an alpha
// scissor (ALPHA_SCISSOR_THRESHOLD), never a bare `discard`, which the
// Compatibility renderer's opaque pass does not want.
// Cost: low. One table read and one compare a pixel.

#include "zoo_common.gdshaderinc"

uniform float roughness : hint_range(0.85, 0.95) = 0.9;
uniform float opacity : hint_range(0.0, 1.0) = 1.0;          // fade by hand
uniform float fade_near : hint_range(0.0, 10.0) = 1.2;       // gone this close to the camera (blocks)...
uniform float fade_far : hint_range(0.1, 20.0) = 3.5;        // ...whole from here on
uniform float dither_scale : hint_range(1.0, 4.0) = 1.0;     // screen pixels a dot (raise it on a low 3D scale)

const float BAYER[16] = float[16](
	0.0, 8.0, 2.0, 10.0,
	12.0, 4.0, 14.0, 6.0,
	3.0, 11.0, 1.0, 9.0,
	15.0, 7.0, 13.0, 5.0);

void vertex() {
	ZOO_VERTEX
}

void fragment() {
	ALBEDO = zoo_base(UV);
	ROUGHNESS = roughness;
	float by_distance = smoothstep(fade_near, max(fade_far, fade_near + 0.01), length(VERTEX));
	float keep = min(opacity, by_distance);
	ivec2 cell = ivec2(mod(floor(FRAGCOORD.xy / dither_scale), 4.0));
	float threshold = (BAYER[cell.y * 4 + cell.x] + 0.5) / 16.0;
	ALPHA = keep > threshold ? 1.0 : 0.0;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
