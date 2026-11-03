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
	pass


func _on_swing_started(_anim_name: String) -> void:
	# Avoid runtime material emission toggles on click to prevent shader recompilation stutters
	pass


func _on_swing_hit(_target: Node, hit_position: Vector3) -> void:
	# 1. Hit-stop: Freezing feature removed per user request for smooth 60fps combat
	# (Engine.time_scale is no longer altered)

	# 2. Camera shake: subtle 0.12s responsive impact feel
	if config and config.camera_shake_duration > 0.0:
		_trigger_camera_shake(min(0.12, config.camera_shake_duration), config.camera_shake_intensity)

	# 3. Star-burst VFX at contact point (auto-freed)
	_spawn_starburst_vfx(hit_position)

	# 4. Floating "BONK!" comic text
	if config and config.show_floating_bonk_text:
		_show_bonk_text(hit_position)


func _on_swing_missed() -> void:
	pass


func _on_landed() -> void:
	# Dust puff on landing (auto-freed)
	if hittable and hittable.target_body:
		_spawn_dust_puff(hittable.target_body.global_position)


## Hit-stop freeze - removed per user request to eliminate micro-freezes and frame drops
func _trigger_hitstop(_duration: float) -> void:
	pass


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
	prism.size = Vector3(0.6, 0.6, 0.08)
	mesh_inst.mesh = prism

	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.92, 0.2, 0.95)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh_inst.material_override = mat

	burst.add_child(mesh_inst)

	# Quick expansion and fade out with automatic cleanup
	var tween = burst.create_tween()
	tween.tween_property(burst, "scale", Vector3(1.6, 1.6, 1.6), 0.1)
	tween.parallel().tween_property(mat, "albedo_color:a", 0.0, 0.1)
	tween.tween_callback(burst.queue_free)


## Target white flash disabled to prevent GPU shader compilation pipeline stalls on hit
func _flash_target_white(_target: Node, _duration: float) -> void:
	pass


## Floating "BONK!" comic text
func _show_bonk_text(pos: Vector3) -> void:
	var gs = get_node_or_null("/root/GlobalScript")
	if gs and gs.has_method("request_floating_text"):
		var bonk_pos = pos + Vector3(randf_range(-0.3, 0.3), 0.8, randf_range(-0.3, 0.3))
		gs.request_floating_text("💥 BONK! 🏏", bonk_pos, Color(1.0, 0.85, 0.1))


## Bat trail activation disabled to prevent GPU shader compilation on swing start
func _activate_bat_trail(_duration: float) -> void:
	pass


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
	mat.albedo_color = Color(0.85, 0.85, 0.85, 0.6)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring.material_override = mat

	puff.add_child(ring)

	var tween = puff.create_tween()
	tween.tween_property(puff, "scale", Vector3(2.5, 0.5, 2.5), 0.25)
	tween.parallel().tween_property(mat, "albedo_color:a", 0.0, 0.25)
	tween.tween_callback(puff.queue_free)
