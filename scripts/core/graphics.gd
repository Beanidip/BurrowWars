class_name Graphics
## The Graphics setting (Settings > Display): how much the papercraft look
## costs. High is the full look; Medium keeps it but with closer shadows and
## less fine relief; Low turns shadows off and the paper detail down for
## slower machines. Applied live (GameSession listens for the setting).
##
##            shadows                  terrain relief   corner shading   flowers   machines drawn to
##   high     2 splits, 70 blocks      full             to 70 blocks     yes       70 blocks
##   medium   1 split, 45 blocks       60%              to 40 blocks     yes       55 blocks
##   low      off                      none             to 22 blocks     no        40 blocks

const PROFILES := {
	"high": {"shadows": 2, "shadow_dist": 70.0, "detail": 1.0, "near_grid": 70.0, "props": true, "model_range": 70.0, "eye_lights": 12},
	"medium": {"shadows": 1, "shadow_dist": 45.0, "detail": 0.6, "near_grid": 40.0, "props": true, "model_range": 55.0, "eye_lights": 6},
	"low": {"shadows": 0, "shadow_dist": 0.0, "detail": 0.0, "near_grid": 22.0, "props": false, "model_range": 40.0, "eye_lights": 3},
}


static func profile() -> Dictionary:
	return PROFILES.get(String(Config.get_value("graphics")), PROFILES["high"])


static func apply_sun(sun: DirectionalLight3D) -> void:
	var p := profile()
	sun.shadow_enabled = int(p["shadows"]) > 0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if int(p["shadows"]) >= 2 else DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = float(p["shadow_dist"])


static func apply_terrain(mat: ShaderMaterial) -> void:
	var p := profile()
	mat.set_shader_parameter("detail_scale", float(p["detail"]))
	mat.set_shader_parameter("near_grid", float(p["near_grid"]))
