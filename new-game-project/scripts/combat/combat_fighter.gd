class_name CombatFighter
extends Node

## Combat Fighter Component used by both Player and NPC enemies.
## Encapsulates baseball bat attack requests, cooldowns, input buffering,
## authoritative hit detection, and impulse resolution.

signal swing_started(anim_name: String)
signal swing_hit(target: Node, hit_position: Vector3)
signal swing_missed()

const BatConfigScript = preload("res://scripts/combat/bat_config.gd")
const HittableScript = preload("res://scripts/combat/hittable.gd")

@export var config: Resource = null
@export var character_body: CharacterBody3D = null
@export var anim_player: AnimationPlayer = null
@export var anim_tree: AnimationTree = null
@export var hittable: Node = null
@export var hitbox_area: Area3D = null

var swing_cooldown_timer: float = 0.0
var input_buffer_timer: float = 0.0
var impact_timer: float = 0.0

var is_swinging: bool = false
var alt_swing_toggle: bool = false
var hit_targets_this_swing: Array[Node] = []


func _ready() -> void:
	if not config:
		var default_res = load("res://scripts/combat/BatConfig.tres")
		if default_res:
			config = default_res
		else:
			config = BatConfigScript.new()

	if not character_body and get_parent() is CharacterBody3D:
		character_body = get_parent() as CharacterBody3D

	if not hittable and character_body:
		hittable = character_body.get_node_or_null("Hittable")

	if not anim_player and character_body:
		anim_player = character_body.find_child("AnimationPlayer", true, false)

	if not anim_tree and character_body:
		anim_tree = character_body.find_child("AnimationTree", true, false)


## Multiplayer-ready authority check.
## Offline it returns true. In multiplayer, returns is_multiplayer_authority().
func has_authority() -> bool:
	if not multiplayer.has_multiplayer_peer():
		return true
	if character_body and character_body.has_method("is_multiplayer_authority"):
		return character_body.is_multiplayer_authority()
	return true


func _physics_process(delta: float) -> void:
	# Cooldown timers
	if swing_cooldown_timer > 0.0:
		swing_cooldown_timer = max(0.0, swing_cooldown_timer - delta)

	# Input buffer window countdown
	if input_buffer_timer > 0.0:
		input_buffer_timer = max(0.0, input_buffer_timer - delta)
		_try_execute_buffered_swing()

	# Impact window timer (fires authoritative resolve_swing at frame 9 = 0.3s)
	if impact_timer > 0.0:
		impact_timer = max(0.0, impact_timer - delta)
		if impact_timer <= 0.0 and is_swinging:
			resolve_swing(character_body)


## Client / local request to initiate a swing.
## Buffers the input if during animation or triggers immediately when ready.
func request_swing() -> void:
	input_buffer_timer = config.input_buffer_window
	_try_execute_buffered_swing()


func _try_execute_buffered_swing() -> void:
	if not has_authority():
		return

	# Cannot swing if stunned, launched, or recovering
	if hittable and hittable.current_state in [HittableScript.State.LAUNCHED, HittableScript.State.RECOVERING]:
		return

	# Check cooldown
	if swing_cooldown_timer > 0.0:
		return

	if input_buffer_timer <= 0.0:
		return

	# Consume buffered input
	input_buffer_timer = 0.0
	swing_cooldown_timer = config.swing_cooldown
	is_swinging = true
	hit_targets_this_swing.clear()

	# Keep only one swing variant
	var anim_name = "bat_swing"

	_play_swing(anim_name)
	var sm = get_node_or_null("/root/SoundManager")
	if sm: sm.play_sfx("bat_swing", 0.08)
	emit_signal("swing_started", anim_name)

	# Impact window occurs at frame 9 of 30 fps (~0.30s)
	impact_timer = 0.30


## Authoritative resolution function.
## Handles range check, facing check, line of sight, and knockback calculation.
func resolve_swing(attacker: Node = character_body) -> void:
	if not has_authority():
		return

	var hit_count = 0
	var targets_to_evaluate: Array[Node] = []

	# 1. Collect targets from hitbox area if present
	if hitbox_area:
		for body in hitbox_area.get_overlapping_bodies():
			if body != character_body and body is Node3D and not targets_to_evaluate.has(body):
				targets_to_evaluate.append(body)

	# 2. Add any hittable characters / enemies in vicinity (safely resolving to Node3D)
	for node in get_tree().get_nodes_in_group("hittable"):
		if is_instance_valid(node):
			var b = node.target_body if ("target_body" in node and node.target_body) else (node if node is Node3D else null)
			if b and b != character_body and not targets_to_evaluate.has(b):
				targets_to_evaluate.append(b)

	for node in get_tree().get_nodes_in_group("player") + get_tree().get_nodes_in_group("enemies") + get_tree().get_nodes_in_group("koth_competitors"):
		if is_instance_valid(node) and node is Node3D and node != character_body and not targets_to_evaluate.has(node):
			targets_to_evaluate.append(node)

	# Attacker forward direction (basis.z is movement/facing direction)
	var forward: Vector3 = character_body.global_transform.basis.z.normalized()
	var cam_node = character_body.get_node_or_null("camera")
	var cam_fwd: Vector3 = forward
	if cam_node:
		var cam_yaw = cam_node.global_rotation.y
		cam_fwd = Vector3(sin(cam_yaw), 0, cos(cam_yaw)).normalized()

	for target in targets_to_evaluate:
		if not is_instance_valid(target) or target == character_body or not target is Node3D:
			continue

		# Prevent hitting the same target multiple times in one swing
		if hit_targets_this_swing.has(target):
			continue

		var to_target = (target as Node3D).global_position - character_body.global_position
		var dist_h = Vector2(to_target.x, to_target.z).length()

		# Hit range check
		if dist_h > config.hit_range:
			continue

		# Facing check: allow close melee hit (< 1.6m) or within forward arc
		var dir_h = Vector3(to_target.x, 0, to_target.z).normalized()
		if dir_h.length() > 0.01:
			var dot_char = forward.dot(dir_h)
			var dot_cam = cam_fwd.dot(dir_h)
			var dot_inv = (-character_body.global_transform.basis.z.normalized()).dot(dir_h)
			var best_dot = max(dot_char, max(dot_cam, dot_inv))
			if dist_h > 1.6 and best_dot < -0.2:
				continue

		# Line of sight check (ensure no solid wall is obstructing the swing)
		if not _has_line_of_sight(character_body.global_position + Vector3(0, 1.0, 0), (target as Node3D).global_position + Vector3(0, 1.0, 0), target):
			continue

		# Target is valid! Resolve hit
		_apply_hit_to_target(target, forward, dir_h, attacker)
		hit_targets_this_swing.append(target)
		hit_count += 1

	if hit_count == 0:
		emit_signal("swing_missed")

	is_swinging = false


func _apply_hit_to_target(target: Node, forward: Vector3, dir_h: Vector3, attacker: Node) -> void:
	var hit_pos = (target as Node3D).global_position + Vector3(0, 1.1, 0)

	# Check if attacker is using hammer: remove knockback on using hammer
	if character_body and "equipped_weapon" in character_body and character_body.equipped_weapon == "hammer":
		emit_signal("swing_hit", target, hit_pos)
		return

	# Calculate knockback impulse:
	# Horizontal direction: from attacker to target, flattened
	var launch_dir_h = dir_h if dir_h.length() > 0.01 else forward

	# Upward angle: 35° to 45° with +/- 5° random spread
	var base_angle_deg = randf_range(config.launch_angle_min_deg, config.launch_angle_max_deg)
	var spread = randf_range(-config.launch_angle_spread_deg, config.launch_angle_spread_deg)
	var final_angle_rad = deg_to_rad(clamp(base_angle_deg + spread, 20.0, 75.0))

	# Attacker run speed (read real run speed)
	var run_speed = 4.5
	if "SPEED" in character_body:
		run_speed = character_body.SPEED
	elif character_body.has_method("get_walk_speed"):
		run_speed = character_body.get_walk_speed()

	# Clamp launch speed base to prevent high-level speed upgrades from launching victims out of orbit
	var clamped_run_speed = clamp(run_speed, 4.0, 7.0)
	var speed_h = config.launch_speed_horizontal_multiplier * clamped_run_speed
	var speed_v = config.launch_speed_vertical_multiplier * clamped_run_speed

	# High arc velocity vector scaled with trigonometric launch angle
	var impulse = Vector3(
		launch_dir_h.x * cos(final_angle_rad) * speed_h,
		sin(final_angle_rad) * speed_v,
		launch_dir_h.z * cos(final_angle_rad) * speed_h
	)

	# Locate target's Hittable component
	var target_hittable = null
	if target.has_node("Hittable"):
		target_hittable = target.get_node("Hittable")
	elif target is HittableScript:
		target_hittable = target
	elif target.has_method("apply_knockback"):
		target.apply_knockback(impulse, attacker)

	if target_hittable:
		var is_mp = (Engine.has_singleton("NetworkManager") or get_node_or_null("/root/NetworkManager")) and NetworkManager.is_multiplayer
		if is_mp and target_hittable.has_method("rpc_receive_knockback"):
			target_hittable.rpc_receive_knockback.rpc(impulse)
		else:
			target_hittable.apply_knockback(impulse, attacker)

	emit_signal("swing_hit", target, hit_pos)


func _has_line_of_sight(from_pos: Vector3, to_pos: Vector3, target: Node) -> bool:
	var space_state = character_body.get_world_3d().direct_space_state
	var query = PhysicsRayQueryParameters3D.create(from_pos, to_pos)
	query.exclude = [character_body.get_rid()]
	var result = space_state.intersect_ray(query)
	if result.is_empty():
		return true
	var collider = result.get("collider")
	return collider == target or collider == character_body


func _play_swing(anim_name: String) -> void:
	if anim_tree and anim_tree.tree_root is AnimationNodeBlendTree:
		var bt = anim_tree.tree_root as AnimationNodeBlendTree
		var swing_node = bt.get_node("SwingAnim") as AnimationNodeAnimation
		if swing_node:
			swing_node.animation = anim_name
			swing_node.play_mode = AnimationNodeAnimation.PLAY_MODE_FORWARD
		anim_tree.set("parameters/OneShot/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
	elif anim_player:
		var target_name = anim_name
		if not anim_player.has_animation(target_name):
			if anim_player.has_animation(anim_name + "_RobloxArmature"):
				target_name = anim_name + "_RobloxArmature"
		if anim_player.has_animation(target_name):
			anim_player.play(target_name)
