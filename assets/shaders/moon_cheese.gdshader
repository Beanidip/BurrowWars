shader_type spatial;
render_mode cull_back, diffuse_burley;

// Photo level: the Celestial Moon Cheese. Waxy, pitted cheese that is piping
// hot inside: the light comes out through the holes and glows through the
// thin rind, so it reads as lit from within (and it really lights the set).

#include "res://assets/shaders/photo_common.gdshaderinc"

uniform vec3 rind : source_color = vec3(1.0, 0.72, 0.2);
uniform vec3 core : source_color = vec3(1.0, 0.5, 0.08);
uniform float heat = 2.0;
// the sculpted models (PhotoModels) mark their craters and holes in the vertex
// colour's red: 1 = use it, 0 = a plain ball with only the texture's pits
uniform float sculpted = 0.0;
uniform float pit_dark = 0.35;   // how dark an unlit pit is (the wedge's holes are only shaded)

varying vec3 lp;
varying vec3 ln;
varying float pit;

void vertex() {
	lp = VERTEX;
	ln = NORMAL;
	pit = COLOR.r * sculpted;
}

void fragment() {
	// three projections blended by the normal (a ball has no flat faces)
	vec3 w = pow(abs(normalize(ln)), vec3(4.0));
	w /= w.x + w.y + w.z;
	float s = 1.1;
	vec4 a = texture(tex_a, vec3(lp.zy * s, float(L_CHEESE))) * w.x + texture(tex_a, vec3(lp.xz * s, float(L_CHEESE))) * w.y + texture(tex_a, vec3(lp.xy * s, float(L_CHEESE))) * w.z;
	vec4 b = texture(tex_b, vec3(lp.zy * s, float(L_CHEESE))) * w.x + texture(tex_b, vec3(lp.xz * s, float(L_CHEESE))) * w.y + texture(tex_b, vec3(lp.xy * s, float(L_CHEESE))) * w.z;
	float hole = smoothstep(0.62, 0.25, a.a);
	hole = max(hole * (1.0 - 0.7 * sculpted), smoothstep(0.15, 0.85, pit));   // (sculpted craters lead; the texture only pocks the rind)
	float pulse = 0.9 + 0.1 * sin(TIME * 1.3);
	ALBEDO = rind * a.rgb * 1.5 * mix(1.0, pit_dark, hole);   // (pits are dark where they are not glowing)
	ROUGHNESS = mix(0.38, 0.6, hole);
	SPECULAR = 0.5;
	AO = b.a;
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	// the rind only smoulders; the craters are where the heat shows, so the
	// ball keeps its shape and its pitted skin instead of blooming to a blob
	EMISSION = core * heat * pulse * (0.03 + 0.55 * hole * hole + 0.08 * fres);
	BACKLIGHT = rind * 0.3;
	RIM = 0.25;
}
