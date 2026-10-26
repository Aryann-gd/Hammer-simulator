extends "res://scripts/game_stats.gd"

## GlobalScript autoload singleton.
## Inherits from game_stats.gd and dynamically registers input actions and loads Roblox typography.

var roblox_font: FontFile = null


func _ready() -> void:
	super._ready()

	# Dynamically load authentic Roblox simulator font from binary data
	if FileAccess.file_exists("res://assets/fonts/LilitaOne-Regular.ttf"):
		var bytes = FileAccess.get_file_as_bytes("res://assets/fonts/LilitaOne-Regular.ttf")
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
