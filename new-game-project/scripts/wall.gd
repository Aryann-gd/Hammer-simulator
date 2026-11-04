@tool
extends StaticBody3D

## Wall node representing a breakable barrier
## Features an in-world 3D health bar at player eye-height, harder Roblox-style HP progression,
## customizable dimensions, particle debris, and satisfying sound effects.

signal wall_broken(wall_node: Node)
signal wall_damaged(wall_node: Node, dmg: int)

@export var tier: int = 0:
	set(val):
		var changed = (tier != val)
		tier = val
		if changed and is_node_ready():
			setup_tier(tier)

@export var is_active: bool = true

@onready var mesh_instance: MeshInstance3D = $MeshInstance3D
@onready var collision_shape: CollisionShape3D = $CollisionShape3D
@onready var health_bar_root: Node3D = $HealthBarRoot
@onready var hp_fill_mesh: MeshInstance3D = $HealthBarRoot/HPFillMesh
@onready var hp_label: Label3D = $HealthBarRoot/HPLabel
@onready var break_particles: CPUParticles3D = $BreakParticles

var max_hp: int = 250
var current_hp: int = 250
var coin_reward: int = 35
var strength_reward: int = 20
var tier_name: String = "Wood Wall"
var base_color: Color = Color(0.55, 0.35, 0.18)

var is_dead: bool = false
var original_scale: Vector3 = Vector3.ONE
const FULL_BAR_WIDTH: float = 4.0

var fill_material: StandardMaterial3D = null


func _ready() -> void:
	if not hp_fill_mesh:
		hp_fill_mesh = get_node_or_null("HealthBarRoot/HPFillMesh")
	if not hp_label:
		hp_label = get_node_or_null("HealthBarRoot/HPLabel")
	if not mesh_instance:
		mesh_instance = get_node_or_null("MeshInstance3D")
	if not collision_shape:
		collision_shape = get_node_or_null("CollisionShape3D")
	if not health_bar_root:
		health_bar_root = get_node_or_null("HealthBarRoot")

	if hp_label:
		hp_label.no_depth_test = false
		hp_label.visibility_range_end = 22.0
		hp_label.visibility_range_end_margin = 4.0
		hp_label.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		if "roblox_font" in GlobalScript and GlobalScript.roblox_font:
			hp_label.font = GlobalScript.roblox_font

	if hp_fill_mesh:
		fill_material = StandardMaterial3D.new()
		fill_material.roughness = 0.3
		fill_material.emission_enabled = true
		fill_material.emission_energy_multiplier = 0.4
		hp_fill_mesh.material_override = fill_material

	if Engine.is_editor_hint():
		setup_tier(tier)
		return

	add_to_group("walls")
	original_scale = scale
	setup_tier(tier)
	call_deferred("_init_progression")


func _init_progression() -> void:
	if not Engine.is_editor_hint() and is_inside_tree():
		update_all_walls_progression(get_tree())


## Allows WallManager to dynamically resize this wall
func set_wall_dimensions(w: float, h: float, t: float) -> void:
	if mesh_instance and mesh_instance.mesh is BoxMesh:
		var bm = mesh_instance.mesh.duplicate() as BoxMesh
		bm.size = Vector3(t, h, w)
		mesh_instance.mesh = bm
		mesh_instance.position = Vector3(0, h * 0.5, 0)

	if collision_shape and collision_shape.shape is BoxShape3D:
		var bs = collision_shape.shape.duplicate() as BoxShape3D
		bs.size = Vector3(t + 0.2, h, w + 0.2)
		collision_shape.shape = bs
		collision_shape.position = Vector3(0, h * 0.5, 0)

	if health_bar_root:
		# Display on the front face (-X direction, facing approaching player) at eye level (~1.8m)
		var eye_y = clamp(1.8, 0.6, h - 0.4)
		health_bar_root.position = Vector3(-t * 0.5 - 0.05, eye_y, 0)
		var bar_scale = clamp(w / 10.0, 0.4, 1.4)
		health_bar_root.scale = Vector3(bar_scale, 1.0, 1.0)

	if break_particles:
		break_particles.position = Vector3(0, h * 0.5, 0)
		break_particles.emission_box_extents = Vector3(t * 0.5, h * 0.45, w * 0.45)


## Configure wall stats and appearance according to tier with authentic Roblox simulator scaling
func setup_tier(new_tier: int) -> void:
	if tier != new_tier:
		tier = new_tier
	match tier:
		0:
			tier_name = "Wood Wall"
			max_hp = 250
			coin_reward = 15
			strength_reward = 10
			base_color = Color(0.55, 0.35, 0.18)
		1:
			tier_name = "Stone Wall"
			max_hp = 1800
			coin_reward = 60
			strength_reward = 35
			base_color = Color(0.5, 0.5, 0.52)
		2:
			tier_name = "Iron Wall"
			max_hp = 12000
			coin_reward = 250
			strength_reward = 150
			base_color = Color(0.78, 0.78, 0.85)
		3:
			tier_name = "Diamond Wall"
			max_hp = 60000
			coin_reward = 1000
			strength_reward = 600
			base_color = Color(0.0, 0.85, 1.0)
		4:
			tier_name = "Gold Wall"
			max_hp = 300000
			coin_reward = 4000
			strength_reward = 2500
			base_color = Color(1.0, 0.82, 0.0)
		5:
			tier_name = "Obsidian Wall"
			max_hp = 1500000
			coin_reward = 15000
			strength_reward = 10000
			base_color = Color(0.25, 0.1, 0.35)
		_:
			tier_name = "Tier %d Wall" % tier
			max_hp = 1500000 * (tier - 4)
			coin_reward = 15000 * (tier - 4)
			strength_reward = 10000 * (tier - 4)
			base_color = Color(0.1, 0.1, 0.1)

	current_hp = max_hp
	is_dead = false
	visible = true
	if not Engine.is_editor_hint():
		scale = original_scale
	if collision_shape:
		collision_shape.disabled = false
	if health_bar_root:
		health_bar_root.visible = true

	_update_material()
	_update_health_bar()


func _update_material() -> void:
	if not mesh_instance:
		mesh_instance = get_node_or_null("MeshInstance3D")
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
	if not hp_label:
		hp_label = get_node_or_null("HealthBarRoot/HPLabel")
	if not hp_fill_mesh:
		hp_fill_mesh = get_node_or_null("HealthBarRoot/HPFillMesh")

	var pct = clamp(float(current_hp) / float(max(1, max_hp)), 0.0, 1.0)

	if hp_fill_mesh:
		hp_fill_mesh.scale.x = max(0.001, pct)
		# Anchor to left side of bar
		var half_w = FULL_BAR_WIDTH * 0.5
		hp_fill_mesh.position.x = -half_w * (1.0 - pct)

		# Color transition based on health
		var bar_color = Color(0.2, 0.85, 0.3) # Green
		if pct <= 0.25:
			bar_color = Color(0.95, 0.2, 0.2) # Red
		elif pct <= 0.5:
			bar_color = Color(1.0, 0.65, 0.1) # Orange

		if fill_material:
			fill_material.albedo_color = bar_color
			fill_material.emission = bar_color

	if hp_label:
		hp_label.text = "%s\n%s / %s HP" % [tier_name, _format_hp(current_hp), _format_hp(max_hp)]


func _format_hp(val: int) -> String:
	if val >= 1000000:
		return "%.1fM" % (float(val) / 1000000.0)
	elif val >= 1000:
		return "%.1fK" % (float(val) / 1000.0)
	return str(val)


## Deals damage to the wall
func take_damage(dmg: int) -> void:
	if is_dead or not is_active:
		return

	current_hp = max(0, current_hp - dmg)
	_update_health_bar()
	wall_damaged.emit(self, dmg)

	var sm = get_node_or_null("/root/SoundManager")
	if sm: sm.play_sfx("hammer", 0.08)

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

	# Emit high-energy brick debris particle burst
	_spawn_break_particles()

	# Give rewards (Coins only). Player strength is only upgraded via money purchases in the Upgrades menu.
	GlobalScript.add_coins(coin_reward)

	var sm_b = get_node_or_null("/root/SoundManager")
	if sm_b: sm_b.play_sfx("collect", 0.05)

	# Spawn reward floating text
	_spawn_floating_text("+%d Coins!" % coin_reward, Color(1.0, 0.85, 0.1))

	# Advance sequential progression: unlock the next wall immediately
	var next_w = _find_next_wall()
	if next_w:
		next_w.is_active = true
	else:
		# All walls broken! Celebratory notification
		var player = get_tree().get_first_node_in_group("player")
		if not player:
			player = get_tree().root.find_child("character", true, false)
		if player:
			GlobalScript.request_floating_text("ALL WALLS BROKEN! Claim Final Win Zone!", player.global_position + Vector3(0, 2.8, 0), Color(1.0, 0.85, 0.1))

	# Shrink visual mesh smoothly without shrinking the particle debris
	if mesh_instance:
		var tween = create_tween()
		if tween:
			tween.tween_property(mesh_instance, "scale", Vector3(0.01, 0.01, 0.01), 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
			tween.tween_callback(func():
				if mesh_instance:
					mesh_instance.visible = false
				visible = false
				wall_broken.emit(self)
			)
		else:
			visible = false
			wall_broken.emit(self)
	else:
		visible = false
		wall_broken.emit(self)


func _spawn_break_particles() -> void:
	var w: float = 10.0
	var h: float = 4.0
	var t: float = 1.0
	if mesh_instance and mesh_instance.mesh is BoxMesh:
		var bsize = mesh_instance.mesh.size
		t = bsize.x
		h = bsize.y
		w = bsize.z

	var particles = CPUParticles3D.new()
	particles.name = "WallBreakDebris"
	particles.top_level = true
	get_parent().add_child(particles)
	particles.global_position = global_position + Vector3(0, h * 0.5, 0)

	particles.emitting = false
	particles.amount = 32
	particles.lifetime = 0.95
	particles.one_shot = true
	particles.explosiveness = 0.98
	particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	particles.emission_box_extents = Vector3(t * 0.45, h * 0.45, w * 0.45)
	particles.direction = Vector3(0, 1, 0)
	particles.spread = 75.0
	particles.initial_velocity_min = 6.0
	particles.initial_velocity_max = 14.0
	particles.gravity = Vector3(0, -18.0, 0)
	particles.angular_velocity_min = -360.0
	particles.angular_velocity_max = 360.0

	# 3D Box chunk mesh
	var box = BoxMesh.new()
	box.size = Vector3(0.35, 0.25, 0.35)
	particles.mesh = box

	# Tint debris material to match tier color
	var mat = StandardMaterial3D.new()
	mat.albedo_color = base_color
	if tier >= 2:
		mat.metallic = 0.75
		mat.roughness = 0.25
	if tier == 3: # Diamond
		mat.emission_enabled = true
		mat.emission = Color(0.1, 0.85, 1.0)
		mat.emission_energy_multiplier = 0.5
	elif tier == 5: # Obsidian
		mat.emission_enabled = true
		mat.emission = Color(0.6, 0.2, 0.8)
		mat.emission_energy_multiplier = 0.6

	particles.material_override = mat
	particles.emitting = true

	# Auto-free after burst finishes
	get_tree().create_timer(1.2).timeout.connect(func():
		if is_instance_valid(particles):
			particles.queue_free()
	)


## Returns all valid progression walls in the scene, sorted in corridor sequence (by tier, then scene tree order)
static func get_all_progression_walls(tree: SceneTree) -> Array[Node]:
	var list: Array[Node] = []
	if not tree:
		return list
	for node in tree.get_nodes_in_group("walls"):
		if is_instance_valid(node) and node is StaticBody3D:
			list.append(node)
	list.sort_custom(func(a: Node, b: Node) -> bool:
		var a_tier: int = a.tier if "tier" in a else 0
		var b_tier: int = b.tier if "tier" in b else 0
		if a_tier != b_tier:
			return a_tier < b_tier
		# If in the same parent (e.g. $Walls), respect scene tree order
		if a.get_parent() == b.get_parent():
			return a.get_index() < b.get_index()
		# Fallback to corridor progression distance from lobby origin
		return abs(a.global_position.x) < abs(b.global_position.x)
	)
	return list


## Enforces that ONLY the first alive (unbroken) wall in corridor sequence is active.
## All other walls are set inactive until preceding walls are broken.
static func update_all_walls_progression(tree: SceneTree) -> Node:
	var walls = get_all_progression_walls(tree)
	var active_wall: Node = null
	for w in walls:
		if not is_instance_valid(w):
			continue
		var dead: bool = ("is_dead" in w and w.is_dead) or not w.visible
		if not dead and active_wall == null:
			w.is_active = true
			active_wall = w
		else:
			w.is_active = false
	return active_wall


## Finds the next alive wall following this wall in the progression sequence
func _find_next_wall() -> Node:
	var walls = get_all_progression_walls(get_tree())
	var my_idx = walls.find(self)
	if my_idx != -1:
		for i in range(my_idx + 1, walls.size()):
			var candidate = walls[i]
			if is_instance_valid(candidate) and ("is_dead" not in candidate or not candidate.is_dead) and candidate.visible:
				return candidate
	return null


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
	visible = true
	scale = original_scale
	if mesh_instance:
		mesh_instance.visible = true
		mesh_instance.scale = Vector3.ONE
	if collision_shape:
		collision_shape.disabled = false
	if health_bar_root:
		health_bar_root.visible = true
	_update_health_bar()
