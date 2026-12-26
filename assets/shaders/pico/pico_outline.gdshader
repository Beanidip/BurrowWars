shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
// A paper edge left round the cut-out: the model again, a little bigger and
// inside out, drawn behind it (the rats have the same pale edge drawn on).

uniform vec3 color : source_color = vec3(0.97, 0.93, 0.84);
uniform float width = 0.034;      // tenths of a block at the size the paw holds
uniform float jag = 0.2;         // how unevenly the scissors went

varying vec3 at;

void vertex() {
	at = CUSTOM2.xyz;
	// (VERTEX and CUSTOM2 are the same place in two sizes: their ratio is this copy's scale)
	float size = length(VERTEX) / max(length(CUSTOM2.xyz), 0.001);
	float cut = 1.0 + jag * sin(dot(at, vec3(23.0, 31.0, 17.0)));
	VERTEX += CUSTOM3.xyz * width * cut * size;
}

void fragment() {
	ALBEDO = color;
}
