extends Node3D

## Manages the linear sequence of progression walls starting between the two rocks.
## Coordinates progression, respawn loops, and automatic reset when returning to the lobby.

signal all_walls_cleared

@export var wall_scene: PackedScene = preload("res://Scenes/wall.tscn")
@export var wall_count: int = 6
@export var spacing: float = 7.5
@export var start_offset: Vector3 = Vector3(22.5, 0.0, 4.0)
@export var respawn_delay: float = 2.0

var walls: Array[Node] = []
var active_wall_index: int = 0
var is_respawning: bool = false

var player_node: Node3D = null
var player_was_in_mining: bool = false
const MINING_ENTRANCE_X: float = 20.0
const LOBBY_EXIT_X: float = 17.5


func _ready() -> void:
	spawn_wall_sequence()


func _process(_delta: float) -> void:
	# Track player position to auto-reset walls on exit
	if not player_node:
		player_node = get_tree().root.find_child("character", true, false)

	if player_node:
		var px = player_node.global_position.x
		if px >= MINING_ENTRANCE_X:
			player_was_in_mining = true
		elif player_was_in_mining and px < LOBBY_EXIT_X:
			player_was_in_mining = false
			if active_wall_index > 0 or _has_broken_walls():
				respawn_all_walls()
				GlobalScript.request_floating_text("Exited Mining Area - Walls Reset!", player_node.global_position + Vector3(0, 2, 0), Color(0.4, 0.9, 1))


func _has_broken_walls() -> bool:
	for w in walls:
		if is_instance_valid(w) and ("is_dead" in w and w.is_dead):
			return true
	return false


## Creates the linear row of walls with escalating tiers starting between the two rocks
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
		wall.is_active = (i == 0)
		wall.wall_broken.connect(_on_wall_broken)
		walls.append(wall)

	active_wall_index = 0
	_update_active_wall()


func _on_wall_broken(broken_wall: Node) -> void:
	var broken_idx = walls.find(broken_wall)
	if broken_idx == active_wall_index:
		active_wall_index += 1
		if active_wall_index >= walls.size():
			_trigger_all_cleared()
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


func _trigger_all_cleared() -> void:
	if is_respawning:
		return
	is_respawning = true
	all_walls_cleared.emit()

	if player_node:
		GlobalScript.request_floating_text("🎉 ALL WALLS CLEARED! Respawning...", player_node.global_position + Vector3(0, 2.5, 0), Color(1, 0.85, 0.1))

	# Respawn after delay
	await get_tree().create_timer(respawn_delay).timeout
	respawn_all_walls()
	is_respawning = false


## Resets all walls for a new run
func respawn_all_walls() -> void:
	for i in range(walls.size()):
		var w = walls[i]
		if is_instance_valid(w):
			w.respawn()
			w.is_active = (i == 0)
	active_wall_index = 0
	_update_active_wall()
