extends Node3D

## Manages the linear sequence of progression walls.
## Supports dynamic inspector wall dimensions (width, height, thickness),
## sequential wall unlocking, a Win Trophy zone after EVERY wall, and explicit reset triggers.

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

const WIN_ZONE_REWARDS = [
	{"wins": 1, "coins": 50},       # Zone 0 (After Wood Wall)
	{"wins": 2, "coins": 180},      # Zone 1 (After Stone Wall)
	{"wins": 4, "coins": 600},      # Zone 2 (After Iron Wall)
	{"wins": 8, "coins": 2000},     # Zone 3 (After Diamond Wall)
	{"wins": 15, "coins": 6000},    # Zone 4 (After Gold Wall)
	{"wins": 30, "coins": 20000}    # Zone 5 (After Obsidian Wall)
]

var walls: Array[Node] = []
var win_zones: Array[Node] = []
var active_wall_index: int = 0


func _ready() -> void:
	spawn_wall_sequence()


## Creates walls with escalating tiers and spawns a Win Trophy zone after EVERY wall
func spawn_wall_sequence() -> void:
	for w in walls:
		if is_instance_valid(w):
			w.queue_free()
	walls.clear()

	for wz in win_zones:
		if is_instance_valid(wz):
			wz.queue_free()
	win_zones.clear()

	for i in range(wall_count):
		# 1. Spawn Wall i
		var wall = wall_scene.instantiate()
		add_child(wall)
		wall.position = start_offset + Vector3(i * spacing, 0, 0)
		wall.setup_tier(i)
		if wall.has_method("set_wall_dimensions"):
			wall.set_wall_dimensions(wall_width, wall_height, wall_thickness)
		wall.is_active = (i == 0)
		wall.wall_broken.connect(_on_wall_broken)
		walls.append(wall)

		# 2. Spawn Win Zone Trophy after Wall i (placed halfway to the next wall)
		if win_zone_scene:
			var wz = win_zone_scene.instantiate()
			add_child(wz)
			var wz_pos = start_offset + Vector3((i + 0.5) * spacing, 0, 0)
			wz.position = wz_pos

			var reward_info = WIN_ZONE_REWARDS[min(i, WIN_ZONE_REWARDS.size() - 1)]
			if wz.has_method("setup"):
				wz.setup(i, reward_info["wins"], reward_info["coins"])
			win_zones.append(wz)

	active_wall_index = 0
	_update_active_wall()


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
			var player = get_tree().get_first_node_in_group("player")
			if not player:
				player = get_tree().root.find_child("character", true, false)
			if player:
				GlobalScript.request_floating_text("🎉 ALL WALLS BROKEN! Claim Final Win Zone! 🏆", player.global_position + Vector3(0, 2.8, 0), Color(1.0, 0.85, 0.1))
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


## Resets all walls for a new run (called upon collecting any Win Trophy or clicking Return to Lobby)
func respawn_all_walls() -> void:
	for i in range(walls.size()):
		var w = walls[i]
		if is_instance_valid(w):
			w.respawn()
			w.is_active = (i == 0)
	active_wall_index = 0
	_update_active_wall()
