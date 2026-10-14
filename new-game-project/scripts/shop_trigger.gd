extends Node3D

## Physical Shop Trigger Area.
## Detects player proximity, shows 3D interaction prompt, and opens the Shop UI.

@export var shop_ui_path: NodePath

@onready var area: Area3D = $Area3D
@onready var prompt_label: Label3D = $PromptLabel

var player_in_range: bool = false
var shop_ui: CanvasLayer = null


func _ready() -> void:
	if not shop_ui_path.is_empty():
		shop_ui = get_node_or_null(shop_ui_path)

	if area:
		area.body_entered.connect(_on_body_entered)
		area.body_exited.connect(_on_body_exited)

	if prompt_label:
		prompt_label.visible = false


func _input(event: InputEvent) -> void:
	if player_in_range:
		if (event is InputEventKey and event.keycode == KEY_E and event.pressed) or (InputMap.has_action("interact") and event.is_action_pressed("interact")):
			_open_shop()


func _open_shop() -> void:
	if not shop_ui:
		shop_ui = get_tree().root.find_child("ShopUI", true, false)

	if shop_ui and shop_ui.has_method("toggle_shop"):
		shop_ui.toggle_shop()


func _on_body_entered(body: Node) -> void:
	if body.is_in_group("player") or body.name == "character":
		player_in_range = true
		if prompt_label:
			prompt_label.visible = true


func _on_body_exited(body: Node) -> void:
	if body.is_in_group("player") or body.name == "character":
		player_in_range = false
		if prompt_label:
			prompt_label.visible = false
		# Close shop if player walks away
		if shop_ui and shop_ui.has_method("close_shop"):
			shop_ui.close_shop()
