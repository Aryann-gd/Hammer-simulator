class_name ExitArea
extends Node3D

## Exit area that detects when the player crosses between the corridor and the lobby.
## When crossed, all broken walls reappear, all walls regain their full HP,
## and progression is cleanly reset to the initial wall.

@export var cooldown: float = 1.0

@onready var area: Area3D = get_node_or_null("Area3D")

var _cooldown_timer: float = 0.0


func _ready() -> void:
	if not area:
		area = find_child("Area3D", true, false) as Area3D

	if area:
		if not area.body_entered.is_connected(_on_body_entered):
			area.body_entered.connect(_on_body_entered)
		if not area.body_exited.is_connected(_on_body_exited):
			area.body_exited.connect(_on_body_exited)
	else:
		push_warning("[Exit Area] Area3D node not found under exit area!")


func _physics_process(delta: float) -> void:
	if _cooldown_timer > 0.0:
		_cooldown_timer = max(0.0, _cooldown_timer - delta)


func _on_body_entered(body: Node) -> void:
	if _is_player(body):
		_handle_player_crossed(body, "entered")


func _on_body_exited(body: Node) -> void:
	if _is_player(body):
		_handle_player_crossed(body, "exited")


func _is_player(body: Node) -> bool:
	if not is_instance_valid(body):
		return false
	if not (body.is_in_group("player") or body.name == "character"):
		return false
	# In multiplayer, only the local player crossing resets their local walls
	if body.has_method("is_multiplayer_authority"):
		if multiplayer.has_multiplayer_peer() and not body.is_multiplayer_authority():
			return false
	return true


func _handle_player_crossed(player_node: Node, transition_type: String) -> void:
	if _cooldown_timer > 0.0:
		return
	_cooldown_timer = cooldown

	var walls = get_tree().get_nodes_in_group("walls")
	var broken_count: int = 0
	var damaged_count: int = 0
	var total_count: int = 0

	for w in walls:
		if is_instance_valid(w):
			total_count += 1
			if "is_dead" in w and w.is_dead:
				broken_count += 1
			elif "current_hp" in w and "max_hp" in w and w.current_hp < w.max_hp:
				damaged_count += 1

	# Reset all walls (restores HP, reappears broken walls, resets collision and progression)
	GlobalScript.respawn_all_walls()

	if broken_count > 0 or damaged_count > 0:
		print("[Exit Area] Player crossed exit area (%s)! Restoring walls: %d broken walls respawned, %d damaged walls healed. All %d walls now at full HP." % [
			transition_type,
			broken_count,
			damaged_count,
			total_count
		])
	else:
		print("[Exit Area] Player crossed exit area (%s)! All %d walls are intact and at full HP." % [
			transition_type,
			total_count
		])

	# Show in-game notification text above player
	if is_instance_valid(player_node) and player_node is Node3D:
		if Engine.has_singleton("GlobalScript") or get_node_or_null("/root/GlobalScript"):
			GlobalScript.request_floating_text(
				"🔄 Walls Reset!",
				(player_node as Node3D).global_position + Vector3(0, 2.5, 0),
				Color(0.35, 0.85, 1.0)
			)
