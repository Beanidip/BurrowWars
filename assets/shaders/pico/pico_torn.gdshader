shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_disabled;
// Paper wrap over cardboard: the picture is a printed sheet glued on, torn
// along the edges. A white furry tear, then the brown board under it.
#include "pico_common.gdshaderinc"

void vertex() {
	PICO_VERTEX
}

void fragment() {
	vec2 p = sheet();
	float e = edge();
	vec3 c = texture(tex, UV).rgb;
	float rag = noise(p * 14.0) * 0.075 + noise(p * 47.0) * 0.028;
	float tear = e - rag + 0.012;                     // below 0: torn away
	if (detail > 0.5) {
		c = fibres(c, p);
	}
	vec3 board = kraft * (0.85 + 0.2 * sin(p.x * 95.0) * 0.5 + 0.15 * noise(p * 40.0));
	board *= smoothstep(-0.05, 0.0, -tear) * 0.4 + 0.6;   // (the sheet's thin shadow on the board)
	vec3 white = cream * (0.9 + 0.15 * noise(p * 80.0));
	c = mix(white, c, smoothstep(0.018, 0.026, tear));
	c = mix(board, c, smoothstep(-0.003, 0.003, tear));
	PICO_OUT(c)
}
