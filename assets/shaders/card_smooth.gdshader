shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_disabled;

// Smooth craft material (Graphics: Medium and Low): the cheap counterpart of
// paper_card.gdshader for everything built from boxes and cylinders (the
// Menagerie's machines, sentries, tools, siege machines, gadgets, pickups).
// A smooth, flat colour lit by the sun and sky; light greys get a soft metal
// sheen. Same uniforms as paper_card, so PaperKit can swap the two live.

uniform vec4 tint : source_color = vec4(1.0);
uniform int kind = -1;
uniform float rim = 1.0;      // (unused here)
uniform float saturation = 1.12;     // the warm colour lift, as the terrain gets (docs/TECH_AUDIT.md quick win 1; keep at or below 1.22)
uniform float grain = 1.0;    // (unused here)

void fragment() {
	vec4 base = tint * COLOR;
	ALBEDO = mix(vec3(dot(base.rgb, vec3(0.299, 0.587, 0.114))), base.rgb, saturation);
	float hi = max(base.r, max(base.g, base.b));
	float lo = min(base.r, min(base.g, base.b));
	bool foil = kind == 2 || (kind < 0 && (hi - lo) / max(hi, 0.001) < 0.16 && hi > 0.42);
	ROUGHNESS = foil ? 0.45 : 0.95;
	METALLIC = foil ? 0.5 : 0.0;
#ifdef CLEAR
	ALPHA = base.a;
#endif
}
