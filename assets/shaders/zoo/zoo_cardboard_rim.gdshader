shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_disabled;
// Shader Zoo 1: matte cardboard with a warm rim.
// Cost: low. No texture read on plain faces (one on a printed face), two
// value-noise reads for the fibres, one pow for the rim. No screen or depth
// texture, no discard: safe on the Compatibility renderer and on Potato.

#include "zoo_common.gdshaderinc"

uniform float roughness : hint_range(0.85, 0.95) = 0.9;
uniform float grain_amount : hint_range(0.0, 1.0) = 0.45;    // how strongly the fibres show
uniform float grain_scale : hint_range(4.0, 120.0) = 46.0;   // fibres a block (higher is finer)
uniform vec3 rim_color : source_color = vec3(1.0, 0.72, 0.3);
uniform float rim_power : hint_range(1.0, 8.0) = 3.0;        // higher hugs the outline
uniform float rim_strength : hint_range(0.0, 2.0) = 0.55;

void vertex() {
	ZOO_VERTEX
}

void fragment() {
	vec3 c = zoo_base(UV);
	// long thin fibres one way, a soft mottle under them
	vec2 p = zoo_face_plane() * grain_scale;
	float fibre = zoo_noise(p * vec2(1.0, 0.07));
	float mottle = zoo_noise(p * 0.11);
	c *= 1.0 + grain_amount * ((fibre - 0.5) * 0.28 + (mottle - 0.5) * 0.18);
	ALBEDO = c;
	ROUGHNESS = roughness;
	// the warm rim: only where the face turns away from the eye
	float graze = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), rim_power);
	EMISSION = rim_color * graze * rim_strength;
}
