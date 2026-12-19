shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_disabled;
// Shader Zoo 2: corrugated cut edge.
// Every face's border shows the board's inside: two liner lines with the
// flutes waving between them, as if the piece was cut from a shipping box.
// The mask is the face's own 0..1 UV (no texture, no vertex painting).
// Cost: low. One sine and three smoothsteps a pixel.

#include "zoo_common.gdshaderinc"

uniform float roughness : hint_range(0.85, 0.95) = 0.92;
uniform float edge_width : hint_range(0.01, 0.25) = 0.09;    // the cut band, as a share of the face
uniform float flutes : hint_range(4.0, 60.0) = 22.0;         // waves along one edge
uniform float flute_depth : hint_range(0.0, 1.0) = 0.6;      // how dark the gaps between flutes are
uniform vec3 core_color : source_color = vec3(0.56, 0.4, 0.24);   // the board's inside
uniform float liner_light : hint_range(0.0, 1.0) = 0.35;     // the worn, lighter band next to the cut

void vertex() {
	ZOO_VERTEX
}

void fragment() {
	vec3 c = zoo_base(UV);
	vec2 e = min(UV, 1.0 - UV);
	float d = min(e.x, e.y);                       // 0 on the border
	float along = e.x < e.y ? UV.y : UV.x;         // which way the nearest edge runs
	float band = 1.0 - smoothstep(edge_width * 0.85, edge_width, d);
	float t = d / edge_width;                      // 0 outer liner .. 1 inner liner
	// the flute: a wave between the liners; dark where there is air
	float wave = 0.5 + 0.38 * sin(along * flutes * 6.28318);
	float flute = 1.0 - smoothstep(0.0, 0.16, abs(t - wave));
	float liner = max(1.0 - smoothstep(0.0, 0.1, t), 1.0 - smoothstep(0.0, 0.1, abs(t - 1.0)));
	vec3 cut = core_color * mix(1.0 - flute_depth, 1.0, max(flute, liner));
	// just inside the cut, the face is rubbed a little lighter
	float worn = (1.0 - smoothstep(edge_width, edge_width * 2.2, d)) * (1.0 - band);
	c = mix(c, c * 1.0 + vec3(0.12, 0.1, 0.07), worn * liner_light);
	ALBEDO = mix(c, cut, band);
	ROUGHNESS = roughness;
}
