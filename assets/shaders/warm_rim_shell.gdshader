shader_type spatial;
// Loose cheese (MatchView pickups): a slightly bigger, inside-out copy of the
// model drawn behind it in a warm glow, so the wedge has a thin warm rim
// round its outline and pops out of the cardboard around it. Used as the
// pickup material's next pass.
render_mode unshaded, cull_front, depth_draw_never, blend_mix, shadows_disabled;

uniform vec3 rim_color : source_color = vec3(1.0, 0.72, 0.3);
uniform float grow = 0.12;      // how far out the rim reaches (fraction of the model)
uniform float strength = 0.9;   // its opacity

void vertex() {
	VERTEX *= 1.0 + grow;
}

void fragment() {
	// a little brighter where the rim faces sideways to the view
	float side = 1.0 - abs(dot(NORMAL, VIEW));
	ALBEDO = rim_color;
	ALPHA = strength * (0.75 + 0.25 * side);
}
