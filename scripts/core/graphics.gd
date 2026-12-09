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
##   low     "Potato": the smooth look with no shadows, no eye lights, no
##           paper flowers and a shorter draw distance for machines.
## Only "high" sends the block grid to the GPU.
##
##            look     shadows                 shadow map   flowers   machines drawn to   eye lights
##   high     paper    2 splits, 70 blocks     4096         yes       70 blocks           12
##   lite     lite     1 split, 40 blocks      2048         yes       55 blocks           4
##   medium   smooth   1 split, 40 blocks      2048         yes       55 blocks           4
##   low      smooth   off                     -            no        40 blocks           0
## "tilt_taps": the loading screen's tilt-shift blur (9 / 5 / 5 / 0 taps; 0 = no blur).

const PROFILES := {
	"high": {"look": "paper", "shadows": 2, "shadow_dist": 70.0, "shadow_map": 4096, "detail": 1.0, "near_grid": 70.0, "props": true, "model_range": 70.0, "eye_lights": 12, "crystal_lights": 8, "tilt_taps": 9},
	"lite": {"look": "lite", "shadows": 1, "shadow_dist": 40.0, "shadow_map": 2048, "detail": 0.0, "near_grid": 0.0, "props": true, "model_range": 55.0, "eye_lights": 4, "crystal_lights": 4, "tilt_taps": 5},
	"medium": {"look": "smooth", "shadows": 1, "shadow_dist": 40.0, "shadow_map": 2048, "detail": 0.0, "near_grid": 0.0, "props": true, "model_range": 55.0, "eye_lights": 4, "crystal_lights": 4, "tilt_taps": 5},
	"low": {"look": "smooth", "shadows": 0, "shadow_dist": 0.0, "shadow_map": 1024, "detail": 0.0, "near_grid": 0.0, "props": false, "model_range": 40.0, "eye_lights": 0, "crystal_lights": 0, "tilt_taps": 0},
}


static func profile() -> Dictionary:
	return PROFILES.get(String(Config.get_value("graphics")), PROFILES["medium"])


static func look() -> String:
	return String(profile()["look"])


static func smooth() -> bool:
	## Any look but the full Papercraft (no block grid on the GPU).
	return look() != "paper"


static func apply_sun(sun: DirectionalLight3D) -> void:
	var p := profile()
	var on := int(p["shadows"]) > 0
	# Shadows off (Potato) still leaves the sun's shadows "on", but invisible
	# and only 2 blocks deep, so the shadow pass draws next to nothing: with
	# them really off, the Compatibility renderer lights distant terrain about
	# a third dimmer, and the Potato look came out murky.
	sun.shadow_enabled = true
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
