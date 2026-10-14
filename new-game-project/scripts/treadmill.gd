extends Node3D

## Treadmill script managing passive strength gain, unlock thresholds based on Rebirths,
## belt UV animation, and visual indicator labels.

@export var multiplier_tier: int = 1
@export var rebirth_requirement: int = 0
@export var tier_color: Color = Color.WHITE

@onready var area: Area3D = $Area3D
@onready var label: Label3D = $StatusLabel
@onready var mesh_instance: MeshInstance3D = $pCylinder2_lambert1_0

var is_player_on: bool = false
var uv_offset: float = 0.0


func _ready() -> void:
	if area:
		area.body_entered.connect(_on_body_entered)
		area.body_exited.connect(_on_body_exited)

	if Engine.has_singleton("GlobalScript") or get_node_or_null("/root/GlobalScript"):
		GlobalScript.rebirths_changed.connect(_on_rebirths_changed)

	_update_visuals()


func _process(delta: float) -> void:
	# Belt moving animation
	if is_player_on and mesh_instance:
		uv_offset += delta * 1.5 * float(multiplier_tier)
		# Animate texture offset if material exists
		var mat = mesh_instance.get_surface_override_material(0)
		if mat is StandardMaterial3D:
			mat.uv1_offset.y = uv_offset


func is_unlocked() -> bool:
	return GlobalScript.rebirths >= rebirth_requirement


func _on_rebirths_changed(_new_rebirths: int) -> void:
	_update_visuals()


func _update_visuals() -> void:
	if not label:
		return
	if is_unlocked():
		label.text = "🏃 %dx Treadmill\n(+%d Str/s)" % [multiplier_tier, multiplier_tier]
		label.modulate = tier_color
	else:
		label.text = "🔒 Locked\n(Requires %d Rebirths)" % rebirth_requirement
		label.modulate = Color(1.0, 0.4, 0.4)

	# Tint mesh to match tier (gray for 1x, blue for 2x, gold for 3x)
	if mesh_instance and multiplier_tier > 1:
		var mat = mesh_instance.get_surface_override_material(0)
		if not mat:
			var base_mat = mesh_instance.get_active_material(0)
			if base_mat:
				mat = base_mat.duplicate()
				mesh_instance.set_surface_override_material(0, mat)
		if mat is StandardMaterial3D:
			mat.albedo_color = tier_color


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
				float_node.setup("Requires %d Rebirths!" % rebirth_requirement, global_position + Vector3(0, 1.5, 0), Color(1, 0.3, 0.3))


func _on_body_exited(body: Node) -> void:
	if body.is_in_group("player") or body.name == "character":
		is_player_on = false
		GlobalScript.set_treadmill(false, 0)
		if body.has_method("treadmill_exit"):
			body.treadmill_exit(body)
