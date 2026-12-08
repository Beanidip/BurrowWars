extends Node
## Writes res://assets/ui/paper_office_theme.tres from UiKit.build_theme():
## the global paper & office-supply theme (project setting
## gui/theme/custom), so every control in the game - even one nobody styled
## by hand - is dark ink on paper.
##
##   godot --headless --path . res://tools/make_paper_theme.tscn
##
## Run it again after changing UiKit's theme; tests/test_runner.gd checks the
## saved file still matches the code.


func _ready() -> void:
	UiKit.clear_cache()
	var t := UiKit.build_theme()
	var err := ResourceSaver.save(t, UiKit.THEME_FILE)
	print("paper theme -> %s (%s)" % [UiKit.THEME_FILE, error_string(err)])
	get_tree().quit(0 if err == OK else 1)
