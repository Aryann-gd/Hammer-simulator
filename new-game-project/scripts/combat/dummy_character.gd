class_name DummyCharacter
extends CharacterBody3D

## Wandering Dummy NPC for testing combat knockback, hit recovery, and weight scaling.

const HittableScript = preload("res://scripts/combat/hittable.gd")

@export var walk_speed: float = 1.4
@export var wander_radius: float = 8.0
@export var weight_scale: float = 1.0

@onready var hittable = $Hittable
@onready var avatar: Node3D = $RobloxAvatar
@onready var anim_player: AnimationPlayer = $RobloxAvatar/AnimationPlayer

var wander_timer: float = 0.0
var wander_direction: Vector3 = Vector3.ZERO
var home_position: Vector3 = Vector3.ZERO


func _ready() -> void:
	add_to_group("enemies")
	add_to_group("hittable")
	home_position = global_position

	if hittable:
		hittable.weight = weight_scale
		hittable.target_body = self
		hittable.visual_pivot = avatar
		hittable.anim_player = anim_player

	_pick_new_wander_direction()


func _physics_process(delta: float) -> void:
	# Gravity
	if not is_on_floor():
		velocity += get_gravity() * delta

	# If currently launched or recovering, Hittable component handles velocity & stun
	if hittable and hittable.current_state in [HittableScript.State.LAUNCHED, HittableScript.State.RECOVERING]:
		move_and_slide()
		return

	# Normal wandering behavior
	wander_timer -= delta
	if wander_timer <= 0.0:
		_pick_new_wander_direction()

	if wander_direction != Vector3.ZERO:
		velocity.x = wander_direction.x * walk_speed
		velocity.z = wander_direction.z * walk_speed

		var target_yaw = atan2(wander_direction.x, wander_direction.z)
		rotation.y = lerp_angle(rotation.y, target_yaw, 5.0 * delta)

		if anim_player:
			_play_anim("walk")
	else:
		velocity.x = move_toward(velocity.x, 0.0, 5.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 5.0 * delta)
		if anim_player:
			_play_anim("idle")

	move_and_slide()


func _pick_new_wander_direction() -> void:
	wander_timer = randf_range(2.5, 5.0)

	# 25% chance to pause and idle
	if randf() < 0.25:
		wander_direction = Vector3.ZERO
		return

	# Random wander angle within tether to home_position
	var angle = randf_range(0, TAU)
	var dir = Vector3(cos(angle), 0, sin(angle)).normalized()

	# If too far from home, steer back
	if global_position.distance_to(home_position) > wander_radius:
		dir = (home_position - global_position).normalized()
		dir.y = 0.0

	wander_direction = dir


func _play_anim(anim_name: String) -> void:
	if not anim_player:
		return
	if anim_player.current_animation == anim_name or anim_player.current_animation.begins_with(anim_name):
		return
	if anim_player.has_animation(anim_name):
		anim_player.play(anim_name)
	elif anim_player.has_animation(anim_name + "_RobloxArmature"):
		anim_player.play(anim_name + "_RobloxArmature")
