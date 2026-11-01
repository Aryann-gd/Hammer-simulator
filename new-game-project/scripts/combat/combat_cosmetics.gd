class_name CombatCosmetics
extends Node

## Cosmetic Feedback Handler for the Baseball Bat Combat System.
## Listens to combat signals and handles hit-stop, camera shake,
## starburst particle VFX, victim white flash, trail, audio, and dust puffs.
## Completely decoupled from gameplay logic.

@export var config: Resource = null
@export var combat_fighter: Node = null
@export var hittable: Node = null
@export var bat_trail_mesh: MeshInstance3D = null

var whoosh_player: AudioStreamPlayer3D = null
var bonk_player: AudioStreamPlayer3D = null

var is_hitstopped: bool = false


const BatConfigScript = preload("res://scripts/combat/bat_config.gd")

func _ready() -> void:
	if not config:
		var default_res = load("res://scripts/combat/BatConfig.tres")
		if default_res:
			config = default_res
		else:
			config = BatConfigScript.new()

	# Auto-detect components if not hooked in inspector
	if not combat_fighter and get_parent().has_node("CombatFighter"):
		combat_fighter = get_parent().get_node("CombatFighter")
	if not hittable and get_parent().has_node("Hittable"):
		hittable = get_parent().get_node("Hittable")

	# Setup audio players
	_setup_audio()

	# Connect signals
	if combat_fighter:
		combat_fighter.swing_started.connect(_on_swing_started)
		combat_fighter.swing_hit.connect(_on_swing_hit)
		combat_fighter.swing_missed.connect(_on_swing_missed)

	if hittable:
		hittable.landed.connect(_on_landed)


func _setup_audio() -> void:
	whoosh_player = AudioStreamPlayer3D.new()
	whoosh_player.name = "WhooshSound"
	var whoosh_stream = load("res://assets/sounds/swing.wav")
	if ResourceLoader.exists("res://assets/sounds/swing_whoosh.wav"):
		var custom_w = load("res://assets/sounds/swing_whoosh.wav")
		if custom_w:
			whoosh_stream = custom_w
	whoosh_player.stream = whoosh_stream
	whoosh_player.volume_db = 1.0
	add_child(whoosh_player)

	bonk_player = AudioStreamPlayer3D.new()
	bonk_player.name = "BonkSound"
	var bonk_stream = load("res://assets/sounds/hit.wav")
	if ResourceLoader.exists("res://assets/sounds/hit_bonk.wav"):
		var custom_b = load("res://assets/sounds/hit_bonk.wav")
		if custom_b:
			bonk_stream = custom_b
	bonk_player.stream = bonk_stream
	bonk_player.volume_db = 3.0
	add_child(bonk_player)


func _on_swing_started(_anim_name: String) -> void:
	# 1. Play whoosh sound with 0.9 - 1.1 pitch variation
	if whoosh_player and whoosh_player.stream:
		whoosh_player.pitch_scale = randf_range(0.9, 1.1)
		whoosh_player.play()

	# 2. Bat trail visual: enable bat trail during strike frames (0.15s - 0.35s)
	_activate_bat_trail(0.25)


func _on_swing_hit(target: Node, hit_position: Vector3) -> void:
	# 1. Hit-stop: 0.06s micro-freeze
	_trigger_hitstop(config.hitstop_duration)

	# 2. Play BONK sound with 0.9 - 1.1 pitch variation
	if bonk_player and bonk_player.stream:
		bonk_player.global_position = hit_position
		bonk_player.pitch_scale = randf_range(0.9, 1.1)
		bonk_player.play()

	# 3. Camera shake: 0.15s duration
	_trigger_camera_shake(config.camera_shake_duration, config.camera_shake_intensity)

	# 4. Star-burst VFX at contact point
	_spawn_starburst_vfx(hit_position)

	# 5. Target white flash for 0.1s
	_flash_target_white(target, config.hit_flash_duration)

	# 6. Floating "BONK!" text
	if config.show_floating_bonk_text:
		_show_bonk_text(hit_position)


func _on_swing_missed() -> void:
	pass


func _on_landed() -> void:
	# Dust puff on landing
	if hittable and hittable.target_body:
		_spawn_dust_puff(hittable.target_body.global_position)


## Hit-stop freeze
func _trigger_hitstop(duration: float) -> void:
	if is_hitstopped:
		return
	is_hitstopped = true
	var orig_speed = Engine.time_scale
	Engine.time_scale = 0.05
	await get_tree().create_timer(duration * 0.05, true, false, true).timeout
	Engine.time_scale = orig_speed
	is_hitstopped = false


## Screen / Camera shake
func _trigger_camera_shake(duration: float, intensity: float) -> void:
	var cam = get_viewport().get_camera_3d()
	if not cam:
		return

	var orig_h_offset = cam.h_offset
	var orig_v_offset = cam.v_offset

	var elapsed = 0.0
	while elapsed < duration:
		var dt = get_process_delta_time()
		elapsed += dt
		var factor = 1.0 - (elapsed / duration)
		cam.h_offset = orig_h_offset + randf_range(-intensity, intensity) * factor
		cam.v_offset = orig_v_offset + randf_range(-intensity, intensity) * factor
		await get_tree().process_frame

	cam.h_offset = orig_h_offset
	cam.v_offset = orig_v_offset


## Starburst Particle at contact point
func _spawn_starburst_vfx(pos: Vector3) -> void:
	var burst = Node3D.new()
	burst.name = "StarburstVFX"
	get_tree().root.add_child(burst)
	burst.global_position = pos

	# Create comic starburst spikes using MeshInstance3D
	var mesh_inst = MeshInstance3D.new()
	var prism = PrismMesh.new()
	prism.size = Vector3(0.7, 0.7, 0.1)
	mesh_inst.mesh = prism

	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.95, 0.2, 1.0)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.8, 0.1, 1.0) * 1.5
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh_inst.material_override = mat

	burst.add_child(mesh_inst)

	# Quick expansion and fade out
	var tween = burst.create_tween()
	tween.tween_property(burst, "scale", Vector3(1.8, 1.8, 1.8), 0.12)
	tween.parallel().tween_property(mat, "albedo_color:a", 0.0, 0.12)
	tween.tween_callback(burst.queue_free)


## Flash target white for 0.1s
func _flash_target_white(target: Node, duration: float) -> void:
	var mesh = target.find_child("RobloxMesh", true, false)
	if not mesh:
		mesh = target.find_child("*Mesh*", true, false)
	if not mesh or not mesh is MeshInstance3D:
		return

	var white_mat = StandardMaterial3D.new()
	white_mat.albedo_color = Color(2.0, 2.0, 2.0, 1.0)
	white_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	var orig_mat = mesh.material_override
	mesh.material_override = white_mat

	await get_tree().create_timer(duration).timeout
	if is_instance_valid(mesh):
		mesh.material_override = orig_mat


## Floating "BONK!" comic text
func _show_bonk_text(pos: Vector3) -> void:
	var gs = get_node_or_null("/root/GlobalScript")
	if gs and gs.has_method("request_floating_text"):
		var bonk_pos = pos + Vector3(randf_range(-0.3, 0.3), 0.8, randf_range(-0.3, 0.3))
		gs.request_floating_text("💥 BONK! 🏏", bonk_pos, Color(1.0, 0.85, 0.1))


## Bat trail activation
func _activate_bat_trail(duration: float) -> void:
	if not bat_trail_mesh:
		# Auto-locate bat mesh in children or character
		var bat = get_parent().find_child("BaseballBat", true, false)
		if bat and bat is MeshInstance3D:
			bat_trail_mesh = bat

	if bat_trail_mesh:
		# Flash emission on bat edge during strike
		var mat = bat_trail_mesh.get_active_material(0)
		if mat and mat is StandardMaterial3D:
			var orig_emission = mat.emission_enabled
			mat.emission_enabled = true
			mat.emission = Color(0.8, 0.9, 1.0)
			await get_tree().create_timer(duration).timeout
			if is_instance_valid(mat):
				mat.emission_enabled = orig_emission


## Dust puff on landing
func _spawn_dust_puff(pos: Vector3) -> void:
	var puff = Node3D.new()
	puff.name = "LandingDustPuff"
	get_tree().root.add_child(puff)
	puff.global_position = pos + Vector3(0, 0.05, 0)

	var ring = MeshInstance3D.new()
	var torus = TorusMesh.new()
	torus.inner_radius = 0.4
	torus.outer_radius = 0.7
	ring.mesh = torus

	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(0.85, 0.85, 0.85, 0.7)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring.material_override = mat

	puff.add_child(ring)

	var tween = puff.create_tween()
	tween.tween_property(puff, "scale", Vector3(2.5, 0.5, 2.5), 0.25)
	tween.parallel().tween_property(mat, "albedo_color:a", 0.0, 0.25)
	tween.tween_callback(puff.queue_free)
