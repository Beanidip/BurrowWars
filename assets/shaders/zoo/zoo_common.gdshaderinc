// Shared by the Shader Zoo's materials (scenes/dev/shader_zoo.tscn): the
// meshes there carry a colour per vertex, a 0..1 UV on every face and, in
// UV2.x, 1 on the faces a picture is printed on (a rat card's front and back).

uniform vec4 tint : source_color = vec4(1.0);
uniform sampler2D print_tex : source_color, hint_default_transparent, filter_linear_mipmap;
uniform vec4 print_region = vec4(0.0, 0.0, 1.0, 1.0);   // the picture's cell on its sheet: offset, size

varying vec3 base_rgb;     // vertex colour x tint, worked out once a vertex (not a pixel)
varying vec3 obj_pos;
varying vec3 obj_normal;
varying float printed;

// (a varying may only be set in vertex() itself, so this is a macro, not a function)
#define ZOO_VERTEX base_rgb = COLOR.rgb * tint.rgb; obj_pos = VERTEX; obj_normal = NORMAL; printed = UV2.x;

vec3 zoo_base(vec2 uv) {
	// the card's own colour, with the picture printed over it where there is one
	vec3 c = base_rgb;
	if (printed > 0.5) {
		vec4 p = texture(print_tex, print_region.xy + vec2(uv.x, uv.y) * print_region.zw);
		c = mix(c, p.rgb, p.a);
	}
	return c;
}

float zoo_hash(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float zoo_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(zoo_hash(i), zoo_hash(i + vec2(1.0, 0.0)), f.x),
		mix(zoo_hash(i + vec2(0.0, 1.0)), zoo_hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

vec2 zoo_face_plane() {
	// the face's own plane in model space, so grain does not swim or stretch
	vec3 n = abs(obj_normal);
	if (n.y > n.x && n.y > n.z) {
		return obj_pos.xz;
	}
	return n.x > n.z ? obj_pos.zy : obj_pos.xy;
}
