class_name KothBot
extends CharacterBody3D

## AI Bot Controller for King of the Hill
## Competes against players in singleplayer by navigating to the central Hill,
## engaging in melee combat with the Baseball Bat, and respawning when knocked off into the void.

const HittableScript = preload("res://scripts/combat/hittable.gd")

@export var bot_name: String = "Bot Rival"
@export var bot_color: Color = Color(0.2, 0.6, 1.0)
@export var speed: float = 3.6

@onready var hittable = get_node_or_null("Hittable")
@onready var avatar: Node3D = get_node_or_null("RobloxAvatar")
@onready var anim_player: AnimationPlayer = get_node_or_null("RobloxAvatar/AnimationPlayer")

var hill_target: Vector3 = Vector3(0, 0.85, 0)
var swing_cooldown: float = 0.0
var is_swinging: bool = false
var respawn_timer: float = 0.0
var is_dead_in_void: bool = false

var nametag: Label3D = null
var current_points: int = 0
var ai_scan_timer: float = 0.0
var cached_target: Node3D = null


func _ready() -> void:
	add_to_group("enemies")
	add_to_group("hittable")
	add_to_group("koth_competitors")

	if not hittable and has_node("Hittable"):
		hittable = get_node("Hittable")

	if hittable:
		hittable.target_body = self
		hittable.visual_pivot = avatar
		hittable.anim_player = anim_player

	_setup_visuals()


func _setup_visuals() -> void:
	# 3D NameTag billboard
	nametag = Label3D.new()
	nametag.text = bot_name
	nametag.position = Vector3(0, 2.2, 0)
	nametag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	nametag.font_size = 32
	nametag.outline_size = 8
	nametag.outline_modulate = Color(0, 0, 0, 1)
	nametag.modulate = Color(1.0, 0.9, 0.3)
	if ResourceLoader.exists("res://assets/fonts/LilitaOne-Regular.ttf"):
		nametag.font = load("res://assets/fonts/LilitaOne-Regular.ttf")
	add_child(nametag)

	# Tint skin material
	if avatar:
		var mesh_inst: MeshInstance3D = avatar.find_child("RobloxMesh", true, false)
		if mesh_inst:
			var mat = StandardMaterial3D.new()
			mat.albedo_color = bot_color
			mesh_inst.set_surface_override_material(1, mat)

	# Attach bat model to right hand
	_attach_bat_model()


func _attach_bat_model() -> void:
	if not avatar:
		return
	var skel: Skeleton3D = avatar.find_child("Skeleton3D", true, false)
	if not skel:
		return
	var bone_idx = skel.find_bone("RightHand")
	if bone_idx == -1:
		bone_idx = skel.find_bone("Hand.R")
	if bone_idx == -1:
		return

	var bone_att = BoneAttachment3D.new()
	bone_att.name = "BotBatSocket"
	bone_att.bone_idx = bone_idx
	skel.add_child(bone_att)

	var bat_scene = null
	if ResourceLoader.exists("res://assets/models/weapons/baseball_bat.glb"):
		bat_scene = load("res://assets/models/weapons/baseball_bat.glb")
	elif ResourceLoader.exists("res://assets/models/baseball_bat.glb"):
		bat_scene = load("res://assets/models/baseball_bat.glb")
	if bat_scene:
		var bat_node = bat_scene.instantiate()
		bat_node.scale = Vector3(0.9, 0.9, 0.9)
		bat_node.position = Vector3(0.05, -0.05, 0.12)
		bat_node.rotation_degrees = Vector3(0, 90, 85)
		bone_att.add_child(bat_node)


func _physics_process(delta: float) -> void:
	# Void fall check
	if global_position.y < -6.0:
		if not is_dead_in_void:
			is_dead_in_void = true
			respawn_timer = 1.2
		respawn_timer -= delta
		if respawn_timer <= 0.0:
			respawn_on_arena()
		return

	# Gravity
	if not is_on_floor():
		velocity += get_gravity() * delta

	# If hit launched / tumbling, let physics and Hittable handle motion
	if hittable and hittable.current_state in [HittableScript.State.LAUNCHED, HittableScript.State.RECOVERING]:
		move_and_slide()
		return

	# Swing cooldown ticker
	if swing_cooldown > 0.0:
		swing_cooldown -= delta

	# AI Movement towards Hill
	var to_hill = (hill_target - global_position)
	to_hill.y = 0.0
	var dist_to_hill = to_hill.length()

	# Throttled opponent scan (10Hz instead of 60Hz) to save CPU/physics overhead
	ai_scan_timer += delta
	if ai_scan_timer >= 0.1 or not is_instance_valid(cached_target):
		ai_scan_timer = 0.0
		cached_target = _find_nearest_opponent()

	var nearby_opponent = cached_target

	if nearby_opponent:
		var to_opp = (nearby_opponent.global_position - global_position)
		to_opp.y = 0.0
		var opp_dist = to_opp.length()

		# Look at opponent
		if to_opp.length_squared() > 0.01:
			var target_rot = atan2(to_opp.x, to_opp.z)
			rotation.y = lerp_angle(rotation.y, target_rot, delta * 10.0)

		if opp_dist <= 2.2 and swing_cooldown <= 0.0:
			_bot_swing_bat(nearby_opponent)
		elif opp_dist > 1.8:
			# Close in on opponent
			velocity.x = to_opp.normalized().x * speed
			velocity.z = to_opp.normalized().z * speed
			_play_walk()
		else:
			velocity.x = 0
			velocity.z = 0
			_play_idle()
	elif dist_to_hill > 1.5:
		# Move towards hill center
		var dir = to_hill.normalized()
		velocity.x = dir.x * speed
		velocity.z = dir.z * speed
		var target_rot = atan2(dir.x, dir.z)
		rotation.y = lerp_angle(rotation.y, target_rot, delta * 8.0)
		_play_walk()
	else:
		# Standing in hill
		velocity.x = 0
		velocity.z = 0
		_play_idle()

	move_and_slide()


func _find_nearest_opponent() -> Node3D:
	var best_target: Node3D = null
	var best_dist: float = 3.8

	# Check players
	for p in get_tree().get_nodes_in_group("player"):
		if is_instance_valid(p) and p != self and p is Node3D:
			var d = global_position.distance_to(p.global_position)
			if d < best_dist:
				best_dist = d
				best_target = p

	# Also check rival bots
	for b in get_tree().get_nodes_in_group("koth_competitors"):
		if is_instance_valid(b) and b != self and b is Node3D:
			var d = global_position.distance_to(b.global_position)
			if d < best_dist:
				best_dist = d
				best_target = b

	return best_target


func _bot_swing_bat(target: Node3D) -> void:
	swing_cooldown = randf_range(1.1, 1.8)
	if anim_player and anim_player.has_animation("bat_swing"):
		anim_player.play("bat_swing")

	# Forward lunge on swing
	var forward = -transform.basis.z.normalized()
	velocity += forward * 2.5

	# Apply bonk knockback to victim
	get_tree().create_timer(0.18).timeout.connect(func():
		if not is_instance_valid(target):
			return
		if global_position.distance_to(target.global_position) > 2.5:
			return

		var launch_dir = (target.global_position - global_position).normalized()
		launch_dir.y = 0.85
		var impulse = launch_dir.normalized() * 11.5

		# If target has Hittable component
		var target_hittable = target.get_node_or_null("Hittable")
		if target_hittable and target_hittable.has_method("apply_knockback"):
			target_hittable.apply_knockback(impulse, self)
		elif target is CharacterBody3D:
			target.velocity += impulse
	)


func _play_walk() -> void:
	if anim_player and anim_player.has_animation("walk"):
		if anim_player.current_animation != "walk" and anim_player.current_animation != "bat_swing":
			anim_player.play("walk")


func _play_idle() -> void:
	if anim_player and anim_player.has_animation("bat_hold"):
		if anim_player.current_animation != "bat_hold" and anim_player.current_animation != "bat_swing":
			anim_player.play("bat_hold")


func respawn_on_arena() -> void:
	is_dead_in_void = false
	var angle = randf() * TAU
	var radius = randf_range(10.0, 13.0)
	global_position = Vector3(cos(angle) * radius, 1.2, sin(angle) * radius)
	velocity = Vector3.ZERO
	if hittable:
		hittable.current_state = HittableScript.State.IDLE
		hittable.airborne_time = 0.0
	if avatar:
		avatar.rotation = Vector3.ZERO
