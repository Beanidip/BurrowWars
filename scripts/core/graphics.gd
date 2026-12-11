class_name Graphics
## The Graphics setting (Settings > Display). Applied live (GameSession
## listens for the setting).
##
##   high    "Papercraft": the full look worked out every pixel - corrugated
##           cardboard, paper grain, folded edges, corner shading
##           (terrain.gdshader, paper_card, paper_water).
##   lite    "Papercraft Lite": the same paper look baked into pictures
##           (tools/make_paper_lite.py -> one texture read a pixel) with the
##           corner shading baked into the mesh (terrain_lite / card_lite /
##           water_lite).
##   medium  "Smooth": smooth flat colours and plain lighting (terrain_smooth /
##           water_smooth / card_smooth).
##   photo   "Photo": physically lit, filmic (PhotoLook; Forward+ only, falls
##           back to "high" elsewhere): PBR terrain and props, bounce light,
##           reflections, volumetric air, depth of field. docs/PHOTOREALISM.md.
##   low     "Potato": the smooth look with no shadows, no eye lights, no
##           paper flowers and a shorter draw distance for machines.
## Only "high" sends the block grid to the GPU.
##
##            look     shadows                 shadow map   flowers   machines drawn to   eye lights
##   high     paper    2 splits, 48 blocks     2048         yes       70 blocks           12
##   lite     lite     1 split, 40 blocks      2048         yes       55 blocks           4
##   medium   smooth   1 split, 40 blocks      2048         yes       55 blocks           4
##   low      smooth   off                     -            no        40 blocks           0
## "tilt_taps": the loading screen's tilt-shift blur (9 / 5 / 5 / 0 taps; 0 = no blur).
## Potato also (docs/PERF_AUDIT.md section 7): "fx" 0.25 (a quarter of each
## burst's bits, no secondary debris), "trails" off (no confetti or star
## trails), "render_scale" 0.75 (3D only; the HUD stays sharp; the player's
## slider can only lower it), "far" 85 with depth fog closing in from 50, no
## paper backdrop, flat "blobs" under rats and machines instead of sun shadows,
## and "remesh_batch" 4 / "remesh_place" 2 chunks a frame.
## "terrain_far": how far terrain chunks draw (165 blocks; Potato 85). The
## camera's far plane ("far") stays 340 on the other levels so the paper
## backdrop rings (up to 178 from the middle) and the sea still reach the
## horizon; only the terrain stops at 165 (where the haze is already thick).

const PROFILES := {
	"photo": {"look": "photo", "shadows": 4, "shadow_dist": 110.0, "shadow_map": 4096, "detail": 1.0, "near_grid": 0.0, "props": false, "model_range": 90.0, "eye_lights": 12, "crystal_lights": 12, "tilt_taps": 9, "fx": 1.0, "trails": true, "render_scale": 1.0, "far": 340.0, "terrain_far": 200.0, "backdrop": false, "blobs": false, "remesh_batch": 12, "remesh_place": 12},
	"high": {"look": "paper", "shadows": 2, "shadow_dist": 48.0, "shadow_map": 2048, "detail": 1.0, "near_grid": 38.0, "props": true, "model_range": 70.0, "eye_lights": 8, "crystal_lights": 6, "tilt_taps": 9, "fx": 1.0, "trails": true, "render_scale": 1.0, "far": 340.0, "terrain_far": 165.0, "backdrop": true, "blobs": false, "remesh_batch": 12, "remesh_place": 12},
	"lite": {"look": "lite", "shadows": 1, "shadow_dist": 40.0, "shadow_map": 2048, "detail": 0.0, "near_grid": 0.0, "props": true, "model_range": 55.0, "eye_lights": 4, "crystal_lights": 4, "tilt_taps": 5, "fx": 1.0, "trails": true, "render_scale": 1.0, "far": 340.0, "terrain_far": 165.0, "backdrop": true, "blobs": false, "remesh_batch": 12, "remesh_place": 12},
	"medium": {"look": "smooth", "shadows": 1, "shadow_dist": 40.0, "shadow_map": 2048, "detail": 0.0, "near_grid": 0.0, "props": true, "model_range": 55.0, "eye_lights": 4, "crystal_lights": 4, "tilt_taps": 5, "fx": 1.0, "trails": true, "render_scale": 1.0, "far": 340.0, "terrain_far": 165.0, "backdrop": true, "blobs": false, "remesh_batch": 12, "remesh_place": 12},
	"low": {"look": "smooth", "shadows": 0, "shadow_dist": 0.0, "shadow_map": 1024, "detail": 0.0, "near_grid": 0.0, "props": false, "model_range": 40.0, "eye_lights": 0, "crystal_lights": 0, "tilt_taps": 0, "fx": 0.25, "trails": false, "render_scale": 0.75, "far": 85.0, "terrain_far": 85.0, "backdrop": false, "blobs": true, "remesh_batch": 4, "remesh_place": 2},
}


static func profile() -> Dictionary:
	var level := String(Config.get_value("graphics"))
	if level == "photo" and not PhotoLook.available():
		level = "high"   # (Photo needs Forward+; on the OpenGL fallback it plays as Papercraft)
	return PROFILES.get(level, PROFILES["medium"])


static func fx() -> float:
	## How many bits a burst, puff or confetti pop throws (1.0 = all of them).
	return float(profile().get("fx", 1.0))


static func fx_amount(n: int) -> int:
	return maxi(1, roundi(n * fx()))


static func render_scale() -> float:
	## The 3D resolution: the player's slider, but never above the level's cap
	## (Potato 0.75). The HUD is 2D and always full resolution.
	return clampf(minf(float(Config.get_value("render_scale")), float(profile().get("render_scale", 1.0))), 0.5, 1.0)


static func far() -> float:
	## The camera's far plane (Potato 85; the rest 340, past the backdrop rings).
	return float(profile().get("far", 340.0))


static func terrain_far() -> float:
	## How far terrain chunks draw (see "terrain_far" above).
	return float(profile().get("terrain_far", far()))


static func apply_fog(e: Environment) -> void:
	## Potato: plain depth fog that closes in from 50 to the 85-block far
	## plane (nothing pops at the edge); the rest: the soft haze.
	if look() == "photo":
		return   # (PhotoLook: volumetric air instead of the haze)
	if far() < 200.0:
		e.fog_mode = Environment.FOG_MODE_DEPTH
		e.fog_depth_begin = far() - 35.0
		e.fog_depth_end = far() - 1.0
		e.fog_depth_curve = 1.0
		e.fog_density = 1.0
		e.ambient_light_energy = POTATO_AMBIENT   # (no shadow pass: Compatibility lights the far terrain a little dimmer)
	else:
		e.fog_mode = Environment.FOG_MODE_EXPONENTIAL
		e.fog_density = 0.0055
		e.ambient_light_energy = AMBIENT


const AMBIENT := 0.46
const POTATO_AMBIENT := 0.56


static func trails() -> bool:
	## Confetti and star trails behind travelling cheese.
	return bool(profile().get("trails", true))


static func look() -> String:
	return String(profile()["look"])


static func smooth() -> bool:
	## Any look but the full Papercraft (no block grid on the GPU).
	return look() != "paper"


static func apply_sun(sun: DirectionalLight3D) -> void:
	var p := profile()
	if String(p["look"]) == "photo":
		return   # (PhotoLook.apply sets the sun for its mood)
	var on := int(p["shadows"]) > 0
	# Potato turns the sun's shadows really off. The Compatibility renderer
	# then lights distant terrain dimmer, so GameSession.apply_graphics lifts
	# the ambient light a little on Potato to keep the look bright.
	sun.shadow_enabled = on   # Potato: no shadow pass at all (the blob shadows stand in)
	sun.shadow_opacity = 0.86 if on else 0.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if int(p["shadows"]) >= 2 else DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = float(p["shadow_dist"]) if on else 2.0
	# no shadow acne: the terrain has real normals now, so the shadow lookup
	# can be pushed off each face (normal bias) instead of a big flat bias
	sun.shadow_bias = 0.08
	sun.shadow_normal_bias = 2.0
	RenderingServer.directional_shadow_atlas_set_size(int(p["shadow_map"]) if on else 256, true)


static func apply_terrain(mat: ShaderMaterial) -> void:
	var p := profile()
	mat.set_shader_parameter("detail_scale", float(p["detail"]))
	mat.set_shader_parameter("near_grid", float(p["near_grid"]))
