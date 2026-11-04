extends "res://scripts/game_stats.gd"

## GlobalScript autoload singleton.
## Inherits from game_stats.gd and dynamically registers input actions and loads Roblox typography.

var roblox_font: FontFile = null


func _ready() -> void:
	super._ready()

	# Dynamically load authentic Roblox Lilita One font from binary data
	var font_path = "res://assets/fonts/LilitaOne-Regular.ttf"
	if not FileAccess.file_exists(font_path):
		font_path = "res://assets/fonts/Baloo2-VariableFont_wght.ttf"
	if FileAccess.file_exists(font_path):
		var bytes = FileAccess.get_file_as_bytes(font_path)
		if bytes and bytes.size() > 0:
			roblox_font = FontFile.new()
			roblox_font.data = bytes

	if not InputMap.has_action("slash"):
		InputMap.add_action("slash")
		var ev = InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		InputMap.action_add_event("slash", ev)

	if not InputMap.has_action("interact"):
		InputMap.add_action("interact")
		var ev_k = InputEventKey.new()
		ev_k.keycode = KEY_E
		InputMap.action_add_event("interact", ev_k)


func get_font() -> Font:
	if roblox_font:
		return roblox_font
	if ResourceLoader.exists("res://assets/fonts/LilitaOne-Regular.ttf"):
		roblox_font = load("res://assets/fonts/LilitaOne-Regular.ttf")
	return roblox_font
