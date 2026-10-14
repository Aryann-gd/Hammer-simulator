extends Node3D

## Manages the linear sequence of progression walls starting between the two rocks.
## Supports dynamic inspector wall dimensions (width, height, thickness),
## sequential wall unlocking, Win Trophy zone integration, and explicit reset triggers.

signal all_walls_cleared

@export var wall_scene: PackedScene = preload("res://Scenes/wall.tscn")
@export var win_zone_scene: PackedScene = preload("res://Scenes/win_zone.tscn")

@export var wall_count: int = 6
@export var spacing: float = 7.5
@export var start_offset: Vector3 = Vector3(22.5, 0.0, 4.0)

@export_group("Wall Dimensions")
@export var wall_width: float = 10.0:
	set(val):
		wall_width = val
		_apply_wall_dimensions()

@export var wall_height: float = 5.0:
	set(val):
		wall_height = val
		_apply_wall_dimensions()

@export var wall_thickness: float = 1.2:
	set(val):
		wall_thickness = val
		_apply_wall_dimensions()

var walls: Array[Node] = []
var active_wall_index: int = 0
var win_zone_instance: Node3D = null


func _ready() -> void:
	spawn_wall_sequence()


## Creates the linear row of walls with escalating tiers and spawns the Win Zone trophy at the end
func spawn_wall_sequence() -> void:
	for w in walls:
		if is_instance_valid(w):
			w.queue_free()
	walls.clear()

	for i in range(wall_count):
		var wall = wall_scene.instantiate()
		add_child(wall)
		wall.position = start_offset + Vector3(i * spacing, 0, 0)
		wall.setup_tier(i)
		if wall.has_method("set_wall_dimensions"):
			wall.set_wall_dimensions(wall_width, wall_height, wall_thickness)
		wall.is_active = (i == 0)
		wall.wall_broken.connect(_on_wall_broken)
		walls.append(wall)

	active_wall_index = 0
	_update_active_wall()

	# Spawn or position the Win Zone at the end of the corridor
	if win_zone_scene:
		if not win_zone_instance or not is_instance_valid(win_zone_instance):
			win_zone_instance = win_zone_scene.instantiate()
			add_child(win_zone_instance)
		var win_x = start_offset.x + (wall_count * spacing)
		win_zone_instance.position = Vector3(win_x, start_offset.y, start_offset.z)


func _apply_wall_dimensions() -> void:
	for w in walls:
		if is_instance_valid(w) and w.has_method("set_wall_dimensions"):
			w.set_wall_dimensions(wall_width, wall_height, wall_thickness)


func _on_wall_broken(broken_wall: Node) -> void:
	var broken_idx = walls.find(broken_wall)
	if broken_idx == active_wall_index:
		active_wall_index += 1
		if active_wall_index >= walls.size():
			all_walls_cleared.emit()
			# Walls do NOT auto-reset here. The player proceeds to the Win Zone or clicks Return to Lobby!
			var player = get_tree().get_first_node_in_group("player")
			if not player:
				player = get_tree().root.find_child("character", true, false)
			if player:
				GlobalScript.request_floating_text("🎉 ALL WALLS BROKEN! Reach the Win Trophy! 🏆", player.global_position + Vector3(0, 2.8, 0), Color(1.0, 0.85, 0.1))
		else:
			_update_active_wall()


func _update_active_wall() -> void:
	for i in range(walls.size()):
		var w = walls[i]
		if is_instance_valid(w):
			w.is_active = (i == active_wall_index)


func get_active_wall() -> Node:
	if active_wall_index >= 0 and active_wall_index < walls.size():
		var w = walls[active_wall_index]
		if is_instance_valid(w):
			return w
	return null


## Resets all walls for a new run (called upon collecting Win Trophy or clicking Return to Lobby)
func respawn_all_walls() -> void:
	for i in range(walls.size()):
		var w = walls[i]
		if is_instance_valid(w):
			w.respawn()
			w.is_active = (i == 0)
	active_wall_index = 0
	_update_active_wall()
