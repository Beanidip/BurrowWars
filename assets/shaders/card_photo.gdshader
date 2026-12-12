shader_type spatial;
render_mode cull_back, diffuse_burley;

// Photo craft material (Graphics: Photo): the physically lit counterpart of
// paper_card.gdshader for everything built from boxes and cylinders (machines,
// sentries, tools, siege machines, gadgets, pickups). The same PBR layers as
// the terrain, mapped in the model's own space so the grain stays put as the
// part moves: kraft board with flutes, brushed metal, painted card.
// Same uniforms as paper_card, so PaperKit can swap the looks live.

#include "res://assets/shaders/photo_common.gdshaderinc"

uniform vec4 tint : source_color = vec4(1.0);
uniform int kind = -1;        // -1 auto, 0 card, 1 kraft, 2 foil, 3 paint
uniform float rim = 1.0;      // (unused here)
uniform float grain = 1.0;    // texture scale

varying vec3 local_pos;
varying vec3 local_n;

void vertex() {
	local_pos = VERTEX * vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	local_n = NORMAL;
}

void fragment() {
	vec4 base = vec4(tint.rgb * to_linear(COLOR.rgb), tint.a * COLOR.a);
	float hi = max(base.r, max(base.g, base.b));
	float lo = min(base.r, min(base.g, base.b));
	bool grey_metal = (hi - lo) / max(hi, 0.001) < 0.2 && hi > 0.14;
	bool brass = base.r > base.b * 1.9 && base.g > base.b * 1.35 && base.r > 0.3 && base.g > 0.2;
	bool foil = kind == 2 || (kind < 0 && (grey_metal || brass));
	int layer = foil ? L_METAL : (kind == 1 ? L_CARDBOARD : (kind == 3 ? L_CAP : L_PLASTER));
	if (kind < 0 && !foil && base.r > base.g && base.g > base.b && hi - lo < 0.45 && hi < 0.75 && hi > 0.08) {
		layer = L_CARDBOARD;   // tans and browns read as kraft board or balsa
	}
	bool cheesy = !foil && kind != 1 && base.r > 0.55 && base.g > 0.3 && base.g < base.r * 0.85 && base.b < 0.12;
	if (cheesy) {
		layer = L_CHEESE;      // cheese yellow: waxy and pitted, a little light gets through
	}
	vec2 uv; vec3 t; vec3 b;
	face_axes(local_pos, normalize(local_n), uv, t, b);
	float fine = layer == L_CARDBOARD ? 2.6 : 1.1;   // flutes are small against a rat
	vec3 at = vec3(uv * fine * max(grain, 0.25) + 0.13, float(layer));
	vec4 ta = texture(tex_a, at);
	vec4 tb = texture(tex_b, at);
	vec3 col = base.rgb * ta.rgb * 2.0;
	vec2 nm = (tb.rg * 2.0 - 1.0) * (foil ? 0.5 : (layer == L_CARDBOARD ? 0.45 : 0.8));
	// (model-space tangent frame -> view space)
	vec3 ln = normalize(local_n);
	vec3 mn = normalize(t * nm.x + b * nm.y + ln * sqrt(max(1.0 - dot(nm, nm), 0.05)));
	NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(mn, 0.0)).xyz);
	ALBEDO = col;
	ROUGHNESS = foil ? clamp(tb.b * 0.9, 0.12, 0.6) : (layer == L_CAP ? 0.38 : tb.b);
	METALLIC = foil ? 1.0 : 0.0;
	SPECULAR = foil ? 0.7 : 0.4;
	AO = tb.a;
	AO_LIGHT_AFFECT = 0.1;
	if (cheesy) {
		ROUGHNESS = 0.4;
		SPECULAR = 0.5;
		BACKLIGHT = col * 0.45;
		EMISSION = col * 0.05;
	}
#ifdef CLEAR
	ALPHA = base.a;
	ROUGHNESS = 0.08;
	METALLIC = 0.0;
#endif
}
