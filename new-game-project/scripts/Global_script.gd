extends "res://scripts/game_stats.gd"

## GlobalScript autoload singleton.
## Inherits from game_stats.gd and dynamically registers input actions.

func _ready() -> void:
	super._ready()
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
