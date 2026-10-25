@tool
extends Node3D

## Training Rock script managing passive strength training, rebirth unlock requirements,
## instance color variations, and visual status labels.

@export var multiplier_tier: int = 1:
	set(val):
		multiplier_tier = val
		if is_node_ready():
			_update_visuals()

@export var rebirth_requirement: int = 0:
	set(val):
		rebirth_requirement = val
		if is_node_ready():
			_update_visuals()

@export var rock_color: Color = Color(0.75, 0.75, 0.78, 1.0):
	set(val):
		rock_color = val
		if is_node_ready():
			_apply_rock_color()

@onready var area: Area3D = get_node_or_null("Area3D")
@onready var label: Label3D = get_node_or_null("StatusLabel")
@onready var model_root: Node3D = get_node_or_null("TrainingRockModel")

var is_player_on: bool = false
var dynamic_material: StandardMaterial3D = null


func _ready() -> void:
	if not Engine.is_editor_hint():
		if area:
			area.body_entered.connect(_on_body_entered)
			area.body_exited.connect(_on_body_exited)

		if Engine.has_singleton("GlobalScript") or get_node_or_null("/root/GlobalScript"):
			GlobalScript.rebirths_changed.connect(_on_rebirths_changed)

	_apply_rock_color()
	_update_visuals()


func is_unlocked() -> bool:
	if Engine.is_editor_hint() or not is_inside_tree():
		return true
	if Engine.has_singleton("GlobalScript") or get_node_or_null("/root/GlobalScript"):
		return GlobalScript.rebirths >= rebirth_requirement
	return true


func _on_rebirths_changed(_new_rebirths: int) -> void:
	_update_visuals()


func _apply_rock_color() -> void:
	var mesh_node: MeshInstance3D = null
	if model_root:
		mesh_node = model_root.find_child("training_rock", true, false)
	if not mesh_node:
		mesh_node = find_child("training_rock", true, false)
	if not mesh_node:
		return

	# Create or update unique local material instance for this specific rock
	if not dynamic_material:
		var base_mat = preload("res://assets/materials/m_training_rock.tres")
		if base_mat:
			dynamic_material = base_mat.duplicate()
		else:
			dynamic_material = StandardMaterial3D.new()

	dynamic_material.albedo_color = rock_color
	# If gold tier, add slight golden metallic/sheen
	if rock_color.r > 0.8 and rock_color.g > 0.7 and rock_color.b < 0.3:
		dynamic_material.metallic = 0.4
		dynamic_material.roughness = 0.4
		dynamic_material.emission_enabled = true
		dynamic_material.emission = Color(0.9, 0.7, 0.1) * 0.25
	# If cyan/sapphire tier, add slight crystal emission
	elif rock_color.b > 0.8 and rock_color.r < 0.4:
		dynamic_material.metallic = 0.2
		dynamic_material.roughness = 0.35
		dynamic_material.emission_enabled = true
		dynamic_material.emission = Color(0.1, 0.6, 1.0) * 0.25
	else:
		dynamic_material.metallic = 0.0
		dynamic_material.roughness = 0.8
		dynamic_material.emission_enabled = false

	mesh_node.set_surface_override_material(0, dynamic_material)


func _update_visuals() -> void:
	if not label:
		label = get_node_or_null("StatusLabel")
	if not label:
		return

	if is_unlocked():
		var tier_name = "Training Rock"
		if multiplier_tier >= 50:
			tier_name = "Golden Magma Rock"
		elif multiplier_tier >= 15:
			tier_name = "Sapphire Crystal Rock"
		elif multiplier_tier >= 3:
			tier_name = "Granite Training Rock"

		label.text = "🪨 %s\n(+%d Str/s)" % [tier_name, multiplier_tier]
		label.modulate = rock_color
	else:
		label.text = "🔒 Locked\n(Requires %d Rebirths)" % rebirth_requirement
		label.modulate = Color(1.0, 0.4, 0.4)


func _on_body_entered(body: Node) -> void:
	if body.is_in_group("player") or body.name == "character":
		if is_unlocked():
			is_player_on = true
			GlobalScript.set_treadmill(true, multiplier_tier)
			if body.has_method("treadmill_enter"):
				body.treadmill_enter(body)
		else:
			# Locked feedback
			var float_scene = load("res://Scenes/floating_text.tscn")
			if float_scene:
				var float_node = float_scene.instantiate()
				get_parent().add_child(float_node)
				float_node.setup("Requires %d Rebirths!" % rebirth_requirement, global_position + Vector3(0, 2.0, 0), Color(1, 0.3, 0.3))


func _on_body_exited(body: Node) -> void:
	if body.is_in_group("player") or body.name == "character":
		is_player_on = false
		GlobalScript.set_treadmill(false, 0)
		if body.has_method("treadmill_exit"):
			body.treadmill_exit(body)
