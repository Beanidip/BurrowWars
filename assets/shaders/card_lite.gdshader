shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_disabled;

// Papercraft Lite craft material for everything built from boxes and
// cylinders (machines, sentries, tools, siege machines, gadgets, pickups):
// paper_card.gdshader's look from the baked atlas (tools/make_paper_lite.py)
// instead of maths per pixel - card fibres with a cut edge on box faces,
// crumpled foil on light greys, corrugated kraft, poster paint. Same
// parameters as paper_card, so PaperKit swaps the two live.
//   kind: -1 auto (foil for light greys, card otherwise), 0 card, 1 kraft, 2 foil, 3 paint

uniform vec4 tint : source_color = vec4(1.0);
uniform int kind = -1;
uniform float rim = 1.0;        // 1 on BoxMesh (UVs are a 3x2 grid of faces), 0 otherwise
uniform float saturation = 1.12;     // the warm colour lift, as the terrain gets (docs/TECH_AUDIT.md quick win 1; keep at or below 1.22)
uniform float grain = 1.0;
uniform sampler2DArray atlas : source_color, filter_linear_mipmap, repeat_enable;

void fragment() {
	vec4 base = tint * COLOR;
	float hi = max(base.r, max(base.g, base.b));
	float lo = min(base.r, min(base.g, base.b));
	int k = kind;
	if (k < 0) {
		k = ((hi - lo) / max(hi, 0.001) < 0.16 && hi > 0.42) ? 2 : 0;
	}
	// one face of a box is one tile (with its cut edge); anything else repeats the grain
	vec2 uv = rim > 0.5 ? fract(UV * vec2(3.0, 2.0)) : UV * 3.0 * grain;
	float layer = k == 2 ? 25.0 : (k == 1 ? 26.0 : (k == 3 ? 27.0 : (rim > 0.5 ? 24.0 : 0.0)));
	vec3 t = texture(atlas, vec3(uv, layer)).rgb * 2.0;
	vec3 c = base.rgb * t;
	ALBEDO = mix(vec3(dot(c, vec3(0.299, 0.587, 0.114))), c, saturation);
	ROUGHNESS = k == 2 ? 0.4 : 0.95;
	METALLIC = k == 2 ? 0.6 : 0.0;
#ifdef CLEAR
	ALPHA = base.a;
#endif
}
