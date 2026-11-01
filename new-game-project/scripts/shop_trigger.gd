extends Node3D

## Physical Shop Trigger Area.
## Detects player proximity reliably via both distance and Area3D, shows 3D interaction prompt, and toggles the Shop UI.

@export var shop_ui_path: NodePath
@export var trigger_distance: float = 5.5

@onready var area: Area3D = get_node_or_null("Area3D")
@onready var prompt_label: Label3D = get_node_or_null("PromptLabel")

var player_in_range: bool = false
var shop_ui: CanvasLayer = null
var player_cached: Node3D = null


func _ready() -> void:
	if not shop_ui_path.is_empty():
		shop_ui = get_node_or_null(shop_ui_path)

	if area:
		area.body_entered.connect(_on_body_entered)
		area.body_exited.connect(_on_body_exited)

	if prompt_label:
		prompt_label.visible = false
		prompt_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		prompt_label.no_depth_test = false
		prompt_label.visibility_range_end = 18.0
		prompt_label.visibility_range_end_margin = 3.0
		prompt_label.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		if "roblox_font" in GlobalScript and GlobalScript.roblox_font:
			prompt_label.font = GlobalScript.roblox_font


func _process(_delta: float) -> void:
	# Continuous distance fallback: find the LOCAL player only
	if not player_cached or not is_instance_valid(player_cached):
		for p in get_tree().get_nodes_in_group("player"):
			if not multiplayer.has_multiplayer_peer() or (p.has_method("is_multiplayer_authority") and p.is_multiplayer_authority()):
				player_cached = p
				break

	if player_cached and is_instance_valid(player_cached):
		var d = global_position.distance_to(player_cached.global_position)
		if d <= trigger_distance:
			if not player_in_range:
				player_in_range = true
				if prompt_label:
					prompt_label.visible = true
		elif d > trigger_distance + 1.5:
			if player_in_range:
				player_in_range = false
				if prompt_label:
					prompt_label.visible = false
				if shop_ui and shop_ui.has_method("close_shop"):
					shop_ui.close_shop()


func _input(event: InputEvent) -> void:
	if event is InputEventKey and (event.keycode == KEY_E or event.physical_keycode == KEY_E) and event.pressed and not event.echo:
		if player_in_range:
			_toggle_shop()
			get_viewport().set_input_as_handled()
	elif InputMap.has_action("interact") and event.is_action_pressed("interact"):
		if player_in_range:
			_toggle_shop()
			get_viewport().set_input_as_handled()


func _toggle_shop() -> void:
	if not shop_ui or not is_instance_valid(shop_ui):
		shop_ui = get_tree().root.find_child("ShopUI", true, false)

	if shop_ui and shop_ui.has_method("toggle_shop"):
		shop_ui.toggle_shop()


func _on_body_entered(body: Node) -> void:
	if body.is_in_group("player") or body.name == "character":
		if body.has_method("is_multiplayer_authority"):
			if multiplayer.has_multiplayer_peer() and not body.is_multiplayer_authority():
				return
		player_in_range = true
		if prompt_label:
			prompt_label.visible = true


func _on_body_exited(body: Node) -> void:
	if body.is_in_group("player") or body.name == "character":
		if body.has_method("is_multiplayer_authority"):
			if multiplayer.has_multiplayer_peer() and not body.is_multiplayer_authority():
				return
		player_in_range = false
		if prompt_label:
			prompt_label.visible = false
		if shop_ui and shop_ui.has_method("close_shop"):
			shop_ui.close_shop()

