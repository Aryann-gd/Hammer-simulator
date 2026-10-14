extends StaticBody3D

## Wall node representing a breakable barrier
## Features an in-world 3D health bar, balanced economy tiers, particle debris, and sound.

signal wall_broken(wall_node: Node)
signal wall_damaged(wall_node: Node, dmg: int)

@export var tier: int = 0
@export var is_active: bool = true

@onready var mesh_instance: MeshInstance3D = $MeshInstance3D
@onready var collision_shape: CollisionShape3D = $CollisionShape3D
@onready var health_bar_root: Node3D = $HealthBarRoot
@onready var hp_fill_mesh: MeshInstance3D = $HealthBarRoot/HPFillMesh
@onready var hp_label: Label3D = $HealthBarRoot/HPLabel
@onready var break_particles: CPUParticles3D = $BreakParticles
@onready var break_sound: AudioStreamPlayer3D = get_node_or_null("BreakSound")

var max_hp: int = 15
var current_hp: int = 15
var coin_reward: int = 10
var strength_reward: int = 5
var tier_name: String = "Wood Wall"
var base_color: Color = Color(0.55, 0.35, 0.18)

var is_dead: bool = false
var original_scale: Vector3 = Vector3.ONE
const FULL_BAR_WIDTH: float = 6.0

var fill_material: StandardMaterial3D = null


func _ready() -> void:
	add_to_group("walls")
	original_scale = scale
	if hp_fill_mesh:
		fill_material = StandardMaterial3D.new()
		fill_material.roughness = 0.3
		fill_material.emission_enabled = true
		fill_material.emission_energy_multiplier = 0.3
		hp_fill_mesh.material_override = fill_material
	setup_tier(tier)


## Configure wall stats and appearance according to tier
func setup_tier(new_tier: int) -> void:
	tier = new_tier
	match tier:
		0:
			tier_name = "Wood Wall"
			max_hp = 15
			coin_reward = 10
			strength_reward = 5
			base_color = Color(0.55, 0.35, 0.18)
		1:
			tier_name = "Stone Wall"
			max_hp = 60
			coin_reward = 40
			strength_reward = 20
			base_color = Color(0.5, 0.5, 0.52)
		2:
			tier_name = "Iron Wall"
			max_hp = 250
			coin_reward = 150
			strength_reward = 80
			base_color = Color(0.78, 0.78, 0.85)
		3:
			tier_name = "Diamond Wall"
			max_hp = 1000
			coin_reward = 600
			strength_reward = 300
			base_color = Color(0.0, 0.85, 1.0)
		4:
			tier_name = "Gold Wall"
			max_hp = 4000
			coin_reward = 2500
			strength_reward = 1200
			base_color = Color(1.0, 0.82, 0.0)
		5:
			tier_name = "Obsidian Wall"
			max_hp = 15000
			coin_reward = 10000
			strength_reward = 5000
			base_color = Color(0.25, 0.1, 0.35)
		_:
			tier_name = "Tier %d Wall" % tier
			max_hp = 15000 * (tier - 4)
			coin_reward = 10000 * (tier - 4)
			strength_reward = 5000 * (tier - 4)
			base_color = Color(0.1, 0.1, 0.1)

	current_hp = max_hp
	is_dead = false
	visible = true
	scale = original_scale
	if collision_shape:
		collision_shape.disabled = false
	if health_bar_root:
		health_bar_root.visible = true

	_update_material()
	_update_health_bar()


func _update_material() -> void:
	if not mesh_instance:
		return
	var mat = StandardMaterial3D.new()
	mat.albedo_color = base_color
	if tier >= 2:
		mat.metallic = 0.75
		mat.roughness = 0.25
	if tier == 3 or tier == 4:
		mat.metallic = 0.9
		mat.roughness = 0.15
		mat.emission_enabled = true
		mat.emission = base_color * 0.2
	if tier == 5:
		mat.metallic = 0.5
		mat.roughness = 0.1
		mat.emission_enabled = true
		mat.emission = Color(0.4, 0.1, 0.6) * 0.4
	mesh_instance.material_override = mat


## Update the 3D in-world health bar visual fill and text
func _update_health_bar() -> void:
	var pct = clamp(float(current_hp) / float(max_hp), 0.0, 1.0)

	if hp_fill_mesh:
		hp_fill_mesh.scale.x = max(0.001, pct)
		# Anchor to left side of bar
		var half_w = FULL_BAR_WIDTH * 0.5
		hp_fill_mesh.position.x = -half_w * (1.0 - pct)

		# Color transition based on health
		var bar_color = Color(0.2, 0.85, 0.3) # Green
		if pct <= 0.25:
			bar_color = Color(0.9, 0.2, 0.2) # Red
		elif pct <= 0.5:
			bar_color = Color(1.0, 0.65, 0.1) # Orange

		if fill_material:
			fill_material.albedo_color = bar_color
			fill_material.emission = bar_color

	if hp_label:
		hp_label.text = "%s\n%d / %d HP" % [tier_name, current_hp, max_hp]


## Deals damage to the wall
func take_damage(dmg: int) -> void:
	if is_dead or not is_active:
		return

	current_hp = max(0, current_hp - dmg)
	_update_health_bar()
	wall_damaged.emit(self, dmg)

	# Spawn floating damage number
	_spawn_floating_text("-%d" % dmg, Color(1.0, 0.25, 0.25))

	# Hit impact bounce tween
	var tween = create_tween()
	tween.tween_property(self, "scale", original_scale * 0.94, 0.05).set_trans(Tween.TRANS_QUAD)
	tween.tween_property(self, "scale", original_scale, 0.1).set_trans(Tween.TRANS_BOUNCE)

	if current_hp <= 0:
		break_wall()


## Triggers wall destruction, rewards, and particles
func break_wall() -> void:
	if is_dead:
		return
	is_dead = true
	is_active = false
	if collision_shape:
		collision_shape.disabled = true
	if health_bar_root:
		health_bar_root.visible = false

	# Emit particle explosion
	if break_particles:
		break_particles.emitting = true

	# Play break sound effect
	if break_sound:
		break_sound.play()

	# Give rewards
	GlobalScript.add_strength(strength_reward)
	GlobalScript.add_coins(coin_reward)
	GlobalScript.add_win()

	# Spawn reward floating text
	_spawn_floating_text("+%d Coins!" % coin_reward, Color(1.0, 0.85, 0.1))

	# Shrink and disappear animation
	var tween = create_tween()
	tween.tween_property(self, "scale", Vector3(0.01, 0.01, 0.01), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tween.tween_callback(_on_break_complete)


func _on_break_complete() -> void:
	visible = false
	wall_broken.emit(self)


## Spawns 3D floating text above wall
func _spawn_floating_text(msg: String, col: Color) -> void:
	var float_scene = load("res://Scenes/floating_text.tscn")
	if float_scene:
		var float_node = float_scene.instantiate()
		get_parent().add_child(float_node)
		float_node.setup(msg, global_position + Vector3(0, 3.0, 0), col)


## Resets wall for respawn
func respawn() -> void:
	current_hp = max_hp
	is_dead = false
	is_active = true
	visible = true
	scale = original_scale
	if collision_shape:
		collision_shape.disabled = false
	if health_bar_root:
		health_bar_root.visible = true
	_update_health_bar()
