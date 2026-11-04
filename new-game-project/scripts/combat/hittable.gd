class_name Hittable
extends Node

## Hittable Component for characters, dummies, and enemies.
## Handles receiving knockback, mid-air tumbling of the visual mesh pivot,
## steal/carry interruption, landing recovery, and stun timers.

signal got_hit(attacker: Node, impulse: Vector3)
signal launched(impulse: Vector3)
signal landed()
signal recovered()
signal state_changed(old_state: int, new_state: int)

enum State {
	IDLE,
	SWINGING,
	LAUNCHED,
	RECOVERING
}

@export var config: Resource = null
@export var target_body: CharacterBody3D = null
## The visual mesh pivot node to tumble while airborne (DO NOT tumble the collision shape!)
@export var visual_pivot: Node3D = null
@export var anim_player: AnimationPlayer = null

## Target weight scale (1.0 = normal, <1.0 = lighter, flies further; >1.0 = heavy)
@export var weight: float = 1.0

var current_state: State = State.IDLE
var launch_immunity_timer: float = 0.0
var stun_timer: float = 0.0
var total_air_time: float = 0.0

var tumble_axis: Vector3 = Vector3.RIGHT
var tumble_speed: float = 0.0
var original_pivot_rot: Vector3 = Vector3.ZERO


const BatConfigScript = preload("res://scripts/combat/bat_config.gd")

func _ready() -> void:
	if not config:
		var default_res = load("res://scripts/combat/BatConfig.tres")
		if default_res:
			config = default_res
		else:
			config = BatConfigScript.new()

	if not target_body and get_parent() is CharacterBody3D:
		target_body = get_parent() as CharacterBody3D

	if target_body and not visual_pivot:
		# Auto-locate visual pivot: look for RobloxAvatar or Mesh
		var avatar = target_body.get_node_or_null("RobloxAvatar")
		if avatar:
			visual_pivot = avatar
		else:
			for child in target_body.get_children():
				if child is Node3D and child.name != "characterCollision" and child.name != "camera":
					visual_pivot = child
					break

	if visual_pivot:
		original_pivot_rot = visual_pivot.rotation

	if target_body and not anim_player:
		anim_player = target_body.find_child("AnimationPlayer", true, false)


## Multiplayer-ready authority check.
## Returns true for offline single-player. In multiplayer, returns is_multiplayer_authority().
func has_authority() -> bool:
	if not multiplayer or not multiplayer.has_multiplayer_peer():
		return true
	if target_body and target_body.has_method("is_multiplayer_authority"):
		return target_body.is_multiplayer_authority()
	return true


## Multiplayer RPC: enables other players to apply knockback to this character authoritatively
@rpc("any_peer", "call_local", "reliable")
func rpc_receive_knockback(impulse: Vector3) -> void:
	if not has_authority():
		return
	apply_knockback(impulse, null)


## Authoritatively applies knockback launch impulse to the target.
func apply_knockback(impulse: Vector3, attacker: Node = null) -> void:
	if not has_authority():
		return

	# Prevent chain-launching if still immune
	if launch_immunity_timer > 0.0:
		return

	# 1. Interrupt carry / steal in progress and drop / return item
	_interrupt_steal_or_carry()

	# 2. Scale impulse inversely by target weight
	var safe_weight = max(0.25, weight)
	var final_impulse = impulse / safe_weight

	_change_state(State.LAUNCHED)
	total_air_time = 0.0

	# Random tumble direction & speed for cartoonish ragdoll spin
	var axes = [Vector3.RIGHT, Vector3.FORWARD, (Vector3.RIGHT + Vector3.UP).normalized(), (Vector3.FORWARD + Vector3.RIGHT).normalized()]
	tumble_axis = axes[randi() % axes.size()]
	tumble_speed = randf_range(12.0, 20.0)

	if target_body:
		target_body.velocity = final_impulse

	# Play launched animation
	_play_anim("hit_launched")

	var sm = get_node_or_null("/root/SoundManager")
	if sm: sm.play_sfx("bat_hit", 0.08)

	emit_signal("got_hit", attacker, final_impulse)
	emit_signal("launched", final_impulse)


func _physics_process(delta: float) -> void:
	# Decrement immunity timer
	if launch_immunity_timer > 0.0:
		launch_immunity_timer = max(0.0, launch_immunity_timer - delta)

	if not has_authority() or not target_body:
		return

	# Void fall protection: if below map level, respawn immediately
	if target_body.global_position.y < -6.0:
		respawn_player("Fell out of map!")
		return

	match current_state:
		State.LAUNCHED:
			total_air_time += delta
			# Tumble visual mesh pivot only
			if visual_pivot:
				visual_pivot.rotate_object_local(tumble_axis, tumble_speed * delta)

			# Apply downward gravity while launched
			if not target_body.is_on_floor():
				var grav_mult = config.gravity_multiplier if config else 1.2
				target_body.velocity += target_body.get_gravity() * grav_mult * delta

			# If in air without touching land for more than 2.5 seconds, respawn safely!
			if total_air_time >= 2.5:
				respawn_player("Airborne too long!")
				return

			# Check landing: must have spent at least 0.15s airborne and hit the floor
			if total_air_time > 0.15 and target_body.is_on_floor() and target_body.velocity.y <= 0.5:
				_handle_landing()

		State.RECOVERING:
			# Decelerate residual sliding
			target_body.velocity.x = move_toward(target_body.velocity.x, 0.0, 15.0 * delta)
			target_body.velocity.z = move_toward(target_body.velocity.z, 0.0, 15.0 * delta)

			if stun_timer > 0.0:
				stun_timer = max(0.0, stun_timer - delta)
				if stun_timer <= 0.0:
					_complete_recovery()


## Respawns player safely at lobby spawn point if thrown out of bounds or airborne too long
func respawn_player(_reason: String = "") -> void:
	if not target_body:
		return

	# Reset visual pivot orientation
	if visual_pivot:
		visual_pivot.rotation = original_pivot_rot

	# Determine safe lobby spawn point (respecting checkpoint if set)
	var safe_pos = Vector3(0.0, 0.85, 0.0)
	if "respawn_checkpoint" in target_body and target_body.respawn_checkpoint != Vector3.ZERO:
		safe_pos = target_body.respawn_checkpoint
	elif target_body.name.is_valid_int():
		var pid = target_body.name.to_int()
		var spawn_idx = (pid - 1) % 8
		var spawn_offsets = [
			Vector3(0.0, 0.85, 0.0),
			Vector3(-3.0, 0.85, 0.0),
			Vector3(3.0, 0.85, 0.0),
			Vector3(0.0, 0.85, 3.0),
			Vector3(-3.0, 0.85, 3.0),
			Vector3(3.0, 0.85, 3.0),
			Vector3(-4.5, 0.85, 1.5),
			Vector3(4.5, 0.85, 1.5)
		]
		safe_pos = spawn_offsets[posmod(spawn_idx, spawn_offsets.size())]

	target_body.global_position = safe_pos
	target_body.velocity = Vector3.ZERO
	total_air_time = 0.0
	stun_timer = 0.0
	launch_immunity_timer = 1.0

	_change_state(State.IDLE)
	_play_anim("idle")

	var gs = get_node_or_null("/root/GlobalScript")
	if gs and gs.has_method("request_floating_text"):
		gs.request_floating_text("Respawned!", safe_pos + Vector3(0, 2.2, 0), Color(0.4, 0.9, 1.0))

	emit_signal("recovered")


func _handle_landing() -> void:
	# Reset visual pivot orientation smoothly
	if visual_pivot:
		visual_pivot.rotation = original_pivot_rot

	_change_state(State.RECOVERING)

	# Stun time: control locked until landing + post-landing stun duration (capped)
	stun_timer = clamp(config.stun_time_post_land, 0.1, config.stun_time_max)
	launch_immunity_timer = config.launch_immunity_time

	# Play get_up recovery animation
	_play_anim("get_up")

	emit_signal("landed")


func _complete_recovery() -> void:
	_change_state(State.IDLE)
	_play_anim("idle")
	emit_signal("recovered")


func _interrupt_steal_or_carry() -> void:
	# Hook into existing steal/carry system:
	# If target is carrying an object or being carried, drop or return it immediately.
	if target_body:
		if target_body.has_method("drop_carried_item"):
			target_body.drop_carried_item()
		if target_body.has_method("interrupt_carry"):
			target_body.interrupt_carry()
		if target_body.has_method("cancel_steal"):
			target_body.cancel_steal()

	# TODO: [STEAL/CARRY SYSTEM INTERRUPT] When dedicated brainrot steal/carry system
	# is implemented, invoke target_body.drop_brainrot() or emit GlobalScript.item_dropped here.


func _change_state(new_state: State) -> void:
	if current_state != new_state:
		var old = current_state
		current_state = new_state
		emit_signal("state_changed", old, new_state)


func _play_anim(anim_name: String) -> void:
	if not anim_player:
		return
	if anim_player.has_animation(anim_name):
		anim_player.play(anim_name)
	elif anim_player.has_animation(anim_name + "_RobloxArmature"):
		anim_player.play(anim_name + "_RobloxArmature")
	elif anim_player.has_animation(anim_name + "_Armature"):
		anim_player.play(anim_name + "_Armature")
