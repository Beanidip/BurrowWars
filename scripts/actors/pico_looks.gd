class_name PicoLooks
## Papercraft looks to try on Beani's picoCAD models, and on the whole
## screen. Look 0 is the plain one the game uses. The rest are for comparing:
## F8 flips through them (LookPicker) only in a build made with the
## "pico_looks" feature or started with `-- --looks`; never in a normal game.
##
## Each look: its name, its shader (assets/shaders/pico), an outline colour
## (or none), a screen effect (or none) and how much board shows ("trim"). "under":
## what is drawn behind it, each its own shader and settings. To drop one, delete its line and
## its shader file.

const DIR := "res://assets/shaders/pico/%s.gdshader"
const LIST := [
	{"name": "As they are now", "shader": "pico_plain"},
	{"name": "Construction paper", "shader": "pico_card"},
	{"name": "Cardboard box", "shader": "pico_box"},
	{"name": "Torn paper wrap", "shader": "pico_torn"},
	{"name": "Cut-out, like the rats", "shader": "pico_cutout", "outline": Color(0.97, 0.93, 0.84)},
	{"name": "Comic print", "shader": "pico_print"},
	{"name": "Crumpled paper", "shader": "pico_crumpled"},
	{"name": "Poster paint", "shader": "pico_paint"},
	{"name": "Whole screen: printed on paper", "shader": "pico_plain", "screen": "screen_paper"},
	{"name": "Whole screen: pen lines", "shader": "pico_plain", "screen": "screen_pen"},
	{"name": "Whole screen: tabletop miniature", "shader": "pico_plain", "screen": "tilt_shift"},
	{"name": "Paper cut-out (2 and 5 together)", "shader": "pico_card", "outline": Color(0.97, 0.93, 0.84)},
	{"name": "All four: 2, 3, 4 and 5 together", "shader": "pico_mix", "outline": Color(0.97, 0.93, 0.84)},
	{"name": "All four, less board", "shader": "pico_mix", "outline": Color(0.97, 0.93, 0.84), "trim": 0.6},
	{"name": "Stacked cardboard", "shader": "pico_slices"},
	{"name": "Folded origami", "shader": "pico_origami"},
	{"name": "Newspaper papier-mache", "shader": "pico_news"},
	{"name": "Felt and stitches", "shader": "pico_felt"},
	{"name": "Wax crayon", "shader": "pico_crayon"},
	{"name": "Striped tape edges", "shader": "pico_tape"},
	{"name": "Stained glass tissue", "shader": "pico_tissue"},
	{"name": "Pencil sketch", "shader": "pico_pencil"},
	{"name": "Paper squares", "shader": "pico_squares"},
	{"name": "Woven paper", "shader": "pico_weave"},
	{"name": "Cardboard backing", "shader": "pico_backing", "under": [{"shader": "pico_rim", "color": Color(0.74, 0.53, 0.33), "width": 0.088, "kind": 3}]},
	{"name": "Ripped from a box", "shader": "pico_ripped", "under": [{"shader": "pico_rim", "color": Color(0.97, 0.93, 0.84), "width": 0.05, "kind": 2}, {"shader": "pico_rim", "color": Color(0.70, 0.49, 0.30), "width": 0.1, "kind": 2}]},
	{"name": "Panels on a box", "shader": "pico_panels", "under": [{"shader": "pico_core"}]},
	{"name": "Taped to a box", "shader": "pico_parcel"},
	{"name": "Spray paint on cardboard", "shader": "pico_spray", "under": [{"shader": "pico_rim", "color": Color(0.80, 0.61, 0.41), "width": 0.07}, {"shader": "pico_rim", "color": Color(0.30, 0.20, 0.12), "width": 0.088}]},
	{"name": "Pinata fringe", "shader": "pico_pinata"},
	{"name": "Stacked paper frames", "shader": "pico_frames"},
	{"name": "Accordion folds", "shader": "pico_pleats"},
	{"name": "Quilled paper coils", "shader": "pico_quilled"},
	{"name": "Postage stamp", "shader": "pico_stamp", "under": [{"shader": "pico_rim", "color": Color(0.97, 0.93, 0.84), "width": 0.075, "kind": 1}]},
	{"name": "Paper lantern", "shader": "pico_lantern"},
	{"name": "Parcel and string", "shader": "pico_string"},
	{"name": "Blueprint", "shader": "pico_blueprint"},
	{"name": "Lino print", "shader": "pico_lino"},
	{"name": "Scratch art", "shader": "pico_scratch"},
	{"name": "Misprint", "shader": "pico_misprint", "under": [{"shader": "pico_rim", "color": Color(0.05, 0.72, 0.86), "width": 0.012, "slip": Vector2(-0.085, 0.035)}, {"shader": "pico_rim", "color": Color(0.96, 0.22, 0.36), "width": 0.012, "slip": Vector2(0.085, -0.035)}]},
	{"name": "Shiny sticker", "shader": "pico_holo", "under": [{"shader": "pico_rim", "color": Color(1.0, 1.0, 1.0), "width": 0.062}, {"shader": "pico_rim", "color": Color(0.16, 0.15, 0.22), "width": 0.078}]},
	{"name": "Gold foil edges", "shader": "pico_gold"},
	{"name": "Fuse beads", "shader": "pico_beads"},
	{"name": "Knitted wool", "shader": "pico_knit"},
]

static var current := 0


static func enabled() -> bool:
	return OS.has_feature("pico_looks") or (OS.get_cmdline_user_args() + OS.get_cmdline_args()).has("--looks")


static func look() -> Dictionary:
	return LIST[current]


static func pick(i: int) -> void:
	## Every model in the game changes at once, wherever it is.
	current = posmod(i, LIST.size())
	PicoModels.dress_all()
	MatchView.dress_wedges()
