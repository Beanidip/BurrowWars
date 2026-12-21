extends Node
## Autoload: every Button in the game shows a coloured ring when the mouse is
## over it or it has the keyboard / controller focus. The colour says what
## pressing it does (UiKit.highlight_role): yellow switches something here,
## blue goes on into another screen, red goes back out. The theme's own
## Button "focus" box is empty, so this is the only ring.


func _ready() -> void:
	get_tree().node_added.connect(_on_node_added)


func _on_node_added(n: Node) -> void:
	if n is Button and not n.has_meta("_hl_hooked"):
		n.set_meta("_hl_hooked", true)
		var b := n as Button
		b.draw.connect(_draw_ring.bind(b))


static func ring_shown(b: Button) -> bool:
	## Hovered or focused, and can be pressed.
	if b.disabled or not b.is_visible_in_tree():
		return false
	return b.has_focus() or (b.is_hovered() and b.focus_mode != Control.FOCUS_NONE) or (b.is_hovered() and b.has_meta("highlight"))


static var _rings := {}


static func _draw_ring(b: Button) -> void:
	if not ring_shown(b):
		return
	var role := UiKit.highlight_role(b)
	if not _rings.has(role):
		_rings[role] = UiKit.focus_ring(UiKit.HL_COLORS[role])
	b.draw_style_box(_rings[role], Rect2(Vector2.ZERO, b.size))
