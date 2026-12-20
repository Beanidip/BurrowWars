shader_type spatial;
// Paper motes (PaperMotes): a few dozen tiny flecks of paper, kraft and
// cardboard fibre drifting and tumbling in the air around the camera, like
// the dust that hangs over a craft table in a sunbeam. Lit like the world,
// so they catch the sun as they turn and stay dark in a tunnel.
//
// One MultiMesh, one draw call, no CPU work a frame: each instance's origin
// is only its seed (0-1 on each axis); the shader drifts it, wraps it in a
// box that follows the camera, shrinks it to nothing near the box's edges and
// right in front of the lens (no pop-in, nothing big in your face), and
// tumbles it. Moves "on twos" (step_fps, docs/STYLE_GUIDE.md 4b); brightness
// never steps. Solid quads: no blending, no sorting, no texture.
render_mode cull_disabled, specular_disabled;

uniform float box = 15.0;                 // the box round the camera (blocks)
uniform float size = 0.12;               // a fleck's size (blocks)
uniform float step_fps = 12.0;            // the stepped clock (0: smooth)
uniform vec3 drift = vec3(0.32, -0.1, 0.2);   // the slow breeze (blocks a second)
uniform float lift = 0.3;                 // the box sits this much of its size above the camera (less of it underground)

varying vec3 tint;

mat3 tumble(float a, float b) {
	mat3 rz = mat3(vec3(cos(a), sin(a), 0.0), vec3(-sin(a), cos(a), 0.0), vec3(0.0, 0.0, 1.0));
	mat3 rx = mat3(vec3(1.0, 0.0, 0.0), vec3(0.0, cos(b), sin(b)), vec3(0.0, -sin(b), cos(b)));
	return rx * rz;
}

void vertex() {
	vec3 seed = MODEL_MATRIX[3].xyz;
	float t = step_fps > 0.0 ? floor(TIME * step_fps + 0.0001) / step_fps : TIME;
	vec3 cam = INV_VIEW_MATRIX[3].xyz + vec3(0.0, box * lift, 0.0);
	vec3 wob = vec3(sin(t * 0.9 + seed.x * 40.0), 0.6 * sin(t * 0.7 + seed.y * 31.0), cos(t * 0.8 + seed.z * 27.0)) * 0.6;
	vec3 base = seed * box + drift * t * (0.6 + 0.8 * seed.y) + wob;
	vec3 rel = mod(base - cam, vec3(box)) - vec3(box * 0.5);
	float edge = 1.0 - smoothstep(0.3, 0.48, max(max(abs(rel.x), abs(rel.y)), abs(rel.z)) / box);
	float lens = smoothstep(0.9, 2.2, length(rel + vec3(0.0, box * lift, 0.0)));   // (from the lens itself)
	float s = size * edge * lens * (0.6 + 0.8 * fract(seed.x * 13.7));
	mat3 r = tumble(t * (1.4 + 2.0 * seed.z) + seed.x * 20.0, t * (1.0 + 1.6 * seed.x) + seed.y * 20.0);
	VERTEX = cam + rel + r * (VERTEX * vec3(1.0, 0.55, 1.0)) * s;
	NORMAL = r * vec3(0.0, 0.0, 1.0);
	MODELVIEW_MATRIX = VIEW_MATRIX;
	MODELVIEW_NORMAL_MATRIX = mat3(VIEW_MATRIX);
	tint = COLOR.rgb;
}

void fragment() {
	ALBEDO = tint;
	ROUGHNESS = 1.0;
}
