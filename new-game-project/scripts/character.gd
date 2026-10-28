extends CharacterBody3D

## Player Character Controller & Actions
## Handles WASD movement relative to camera, smooth rotation, hammer swing animations,
## slash stamina/cooldown logic, forward wall detection, dynamic hammer visuals, and audio.

@onready var walk_audio: AudioStreamPlayer3D = get_node_or_null("walk")
@onready var camera_node: Node3D = get_node_or_null("camera")

var animPlayer: AnimationPlayer = null
var swing_sound: AudioStreamPlayer3D = null

var SPEED: float = 4.5
@export var ROTATION_SPEED: float = 8.0

var on_treadmill: bool = false
var is_slashing: bool = false
var slash_cooldown_timer: float = 0.0

const HittableScript = preload("res://scripts/combat/hittable.gd")
const CombatFighterScript = preload("res://scripts/combat/combat_fighter.gd")

var hammer_socket: Node3D = null
var current_hammer_node: Node3D = null
var hammer_mesh: MeshInstance3D = null

@onready var hittable = get_node_or_null("Hittable")
@onready var combat_fighter = get_node_or_null("CombatFighter")
var animTree: AnimationTree = null

var equipped_weapon: String = "bat" # "hammer" or "bat" (default to bat for combat)
const BAT_MODEL_PATH = "res://assets/models/weapons/baseball_bat.glb"

const HAMMER_MODELS = {
	0: "res://assets/models/hammers/hammer_wood.glb",
	1: "res://assets/models/hammers/hammer_iron.glb",
	2: "res://assets/models/hammers/hammer_gold.glb",
	3: "res://assets/models/hammers/hammer_diamond.glb",
	4: "res://assets/models/hammers/hammer_ruby.glb",
	5: "res://assets/models/hammers/hammer_emerald.glb",
	6: "res://assets/models/hammers/hammer_obsidian.glb"
}


func _ready() -> void:
	add_to_group("player")

	# Find AnimationPlayer dynamically (works with both root and nested subscene)
	if has_node("AnimationPlayer"):
		animPlayer = get_node("AnimationPlayer")
	else:
		animPlayer = find_child("AnimationPlayer", true, false)

	if animPlayer:
		for base_name in ["idle", "walk", "slash", "bat_slash", "bat_hold", "bat_swing", "bat_swing_alt", "hit_launched", "get_up"]:
			if not animPlayer.has_animation(base_name):
				for anim_name in animPlayer.get_animation_list():
					if anim_name.begins_with(base_name):
						var anim = animPlayer.get_animation(anim_name)
						var lib = animPlayer.get_animation_library("")
						if lib:
							lib.add_animation(base_name, anim)
						break

		# Setup linear loop modes for continuous animations
		for loop_anim in ["idle", "walk", "bat_hold", "hit_launched"]:
			if animPlayer.has_animation(loop_anim):
				var a = animPlayer.get_animation(loop_anim)
				a.loop_mode = Animation.LOOP_LINEAR

		setup_animation_tree()
		_play_anim("bat_hold" if equipped_weapon == "bat" else "idle")
		if not animPlayer.animation_finished.is_connected(_on_animation_finished):
			animPlayer.animation_finished.connect(_on_animation_finished)

	# Setup swing sound player
	swing_sound = AudioStreamPlayer3D.new()
	var swing_stream = load("res://assets/sounds/swing.wav")
	if swing_stream:
		swing_sound.stream = swing_stream
		swing_sound.volume_db = 1.0
		add_child(swing_sound)

	# Locate HammerSocket (New modular system) or auto-create under Skeleton3D
	hammer_socket = find_child("HammerSocket", true, false)
	if not hammer_socket:
		var skel: Skeleton3D = find_child("Skeleton3D", true, false)
		if skel:
			var bone_idx = skel.find_bone("RightHand")
			if bone_idx == -1:
				bone_idx = skel.find_bone("RightArm")
			if bone_idx != -1:
				var bone_att = BoneAttachment3D.new()
				bone_att.name = "RightHandAttachment"
				bone_att.bone_name = skel.get_bone_name(bone_idx)
				skel.add_child(bone_att)

				var socket = Marker3D.new()
				socket.name = "HammerSocket"
				socket.position = Vector3(0, -0.02, 0.02)
				socket.rotation_degrees = Vector3(0, 180, 0)
				bone_att.add_child(socket)
				hammer_socket = socket

	if not hammer_socket and has_node("Armature/Skeleton3D/mixamorig1_RightHand/handle"):
		hammer_mesh = get_node("Armature/Skeleton3D/mixamorig1_RightHand/handle")

	# Connect GlobalScript signals
	if Engine.has_singleton("GlobalScript") or get_node_or_null("/root/GlobalScript"):
		GlobalScript.hammer_changed.connect(_on_hammer_tier_changed)
		_on_hammer_tier_changed(GlobalScript.hammer_tier)
		SPEED = GlobalScript.get_walk_speed()
		GlobalScript.speed_changed.connect(func(new_speed): SPEED = new_speed)

	_setup_character_face()


func equip_weapon(weapon_type: String) -> void:
	equipped_weapon = weapon_type
	_update_equipped_visual()
	var weapon_name = "Baseball Bat 🏏" if weapon_type == "bat" else "Hammer 🔨"
	if Engine.has_singleton("GlobalScript") or get_node_or_null("/root/GlobalScript"):
		GlobalScript.request_floating_text("Equipped: %s" % weapon_name, global_position + Vector3(0, 2.2, 0), Color(1.0, 0.9, 0.3))


func setup_animation_tree() -> void:
	if not animPlayer:
		return
	animTree = get_node_or_null("CombatAnimationTree")
	if not animTree:
		animTree = AnimationTree.new()
		animTree.name = "CombatAnimationTree"
		add_child(animTree)
		animTree.anim_player = animTree.get_path_to(animPlayer)

		var blend_tree = AnimationNodeBlendTree.new()

		var base_anim = AnimationNodeAnimation.new()
		base_anim.animation = "bat_hold"
		blend_tree.add_node("BaseLocomotion", base_anim)

		var swing_anim = AnimationNodeAnimation.new()
		swing_anim.animation = "bat_swing"
		swing_anim.play_mode = AnimationNodeAnimation.PLAY_MODE_FORWARD
		blend_tree.add_node("SwingAnim", swing_anim)

		var oneshot = AnimationNodeOneShot.new()
		oneshot.filter_enabled = true
		oneshot.fadein_time = 0.04
		oneshot.fadeout_time = 0.08

		# Filter upper body bones so lower body can move while swinging
		for b in ["Torso", "RightArm", "RightHand", "LeftArm", "Head"]:
			oneshot.set_filter_path("RobloxArmature/Skeleton3D:" + b, true)
			oneshot.set_filter_path("Skeleton3D:" + b, true)

		blend_tree.add_node("OneShot", oneshot)
		blend_tree.connect_node("OneShot", 0, "BaseLocomotion")
		blend_tree.connect_node("OneShot", 1, "SwingAnim")
		blend_tree.connect_node("output", 0, "OneShot")

		animTree.tree_root = blend_tree
		animTree.active = true

	if combat_fighter:
		combat_fighter.anim_tree = animTree


func _update_equipped_visual() -> void:
	if hammer_socket:
		for child in hammer_socket.get_children():
			child.queue_free()

		var path = ""
		if equipped_weapon == "bat":
			path = BAT_MODEL_PATH
		else:
			path = HAMMER_MODELS.get(GlobalScript.hammer_tier, HAMMER_MODELS[0])

		if ResourceLoader.exists(path):
			var weapon_scene = load(path)
			if weapon_scene:
				var inst = weapon_scene.instantiate()
				if equipped_weapon == "bat":
					inst.position = Vector3(0, 0, -0.05)
					inst.rotation_degrees = Vector3(65, 0, 5)
				else:
					# For hammers: position and rotation identical to the baseball bat, scaled up for hefty feel
					inst.position = Vector3(0, 0, -0.05)
					inst.rotation_degrees = Vector3(65, 0, 5)
					inst.scale = Vector3(1.75, 1.75, 1.75)
				hammer_socket.add_child(inst)
				current_hammer_node = inst
		return


func _on_hammer_tier_changed(tier: int) -> void:
	_update_equipped_visual()

	# 2. Legacy fallback for old character model
	if not hammer_mesh:
		return
	var data = GlobalScript.HAMMER_DATA.get(tier, GlobalScript.HAMMER_DATA[0])
	var mat = StandardMaterial3D.new()
	mat.albedo_color = data["color"]
	if tier >= 1:
		mat.metallic = 0.8
		mat.roughness = 0.2
	if tier >= 3:
		mat.metallic = 0.95
		mat.roughness = 0.1
		mat.emission_enabled = true
		mat.emission = data["color"] * 0.35
	hammer_mesh.set_surface_override_material(1, mat)


var current_training_rock: Node3D = null


func _physics_process(delta: float) -> void:
	# If launched or recovering, Hittable handles movement and user controls are locked
	if hittable and hittable.current_state in [HittableScript.State.LAUNCHED, HittableScript.State.RECOVERING]:
		move_and_slide()
		return

	# Cooldown timers
	if slash_cooldown_timer > 0.0:
		slash_cooldown_timer -= delta

	# Gravity
	if not is_on_floor():
		velocity += get_gravity() * delta

	# Movement
	var move_dir: Vector3 = _get_camera_relative_direction()
	if move_dir.length() > 0.05:
		# If player walks while training on rock, interrupt hammering to move immediately
		if is_slashing and on_treadmill:
			is_slashing = false

		velocity.x = move_dir.x * SPEED
		velocity.z = move_dir.z * SPEED

		# Smooth rotation towards movement direction
		var target_yaw = atan2(move_dir.x, move_dir.z)
		rotation.y = lerp_angle(rotation.y, target_yaw, ROTATION_SPEED * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, SPEED * 2.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, SPEED * 2.0 * delta)

		# While training on rock and stationary, face the rock smoothly
		if on_treadmill and is_instance_valid(current_training_rock):
			var to_rock = current_training_rock.global_position - global_position
			to_rock.y = 0.0
			if to_rock.length() > 0.1:
				var rock_yaw = atan2(to_rock.x, to_rock.z)
				rotation.y = lerp_angle(rotation.y, rock_yaw, ROTATION_SPEED * delta)

	move_and_slide()

	# Animation selection
	_update_animations()


func _get_camera_relative_direction() -> Vector3:
	var raw = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")

	# Support WASD explicitly
	if raw == Vector2.ZERO:
		var x = 0.0
		var y = 0.0
		if Input.is_key_pressed(KEY_A): x -= 1.0
		if Input.is_key_pressed(KEY_D): x += 1.0
		if Input.is_key_pressed(KEY_W): y -= 1.0
		if Input.is_key_pressed(KEY_S): y += 1.0
		raw = Vector2(x, y).normalized()

	if raw == Vector2.ZERO:
		return Vector3.ZERO

	# Get camera yaw
	var cam_forward: Vector3 = Vector3.FORWARD
	var cam_right: Vector3 = Vector3.RIGHT
	if camera_node:
		var cam_yaw = camera_node.global_rotation.y
		cam_forward = Vector3(sin(cam_yaw), 0, cos(cam_yaw)).normalized()
		cam_right = Vector3(cos(cam_yaw), 0, -sin(cam_yaw)).normalized()

	# raw.y < 0 is forward (-Z in input vector)
	var dir = (-cam_forward * raw.y + cam_right * raw.x).normalized()
	return dir


func _update_animations() -> void:
	# Active training on rock: continuous hammer/bat swings!
	if on_treadmill and velocity.length() <= 0.2:
		if not is_slashing:
			is_slashing = true
			var anim_to_play = "bat_swing"
			_play_anim(anim_to_play, false)
			if swing_sound:
				swing_sound.play()
		_set_walking_sound(false)
		return

	if hittable and hittable.current_state in [HittableScript.State.LAUNCHED, HittableScript.State.RECOVERING]:
		return

	if is_slashing:
		# Let slash animation play through
		return

	if combat_fighter and combat_fighter.is_swinging and not animTree:
		return

	var base_loco = "idle"
	if velocity.length() > 0.2:
		base_loco = "walk"
		_set_walking_sound(true)
	else:
		base_loco = "bat_hold"
		_set_walking_sound(false)

	if animTree and animTree.active:
		var bt = animTree.tree_root as AnimationNodeBlendTree
		if bt:
			var base_node = bt.get_node("BaseLocomotion") as AnimationNodeAnimation
			if base_node and base_node.animation != base_loco:
				base_node.animation = base_loco
	else:
		_play_anim(base_loco)


func _set_walking_sound(play_snd: bool) -> void:
	if walk_audio:
		if play_snd and not walk_audio.playing:
			walk_audio.play()
		elif not play_snd and walk_audio.playing:
			walk_audio.stop()


func _play_anim(anim_name: String, backwards: bool = false) -> void:
	if not animPlayer:
		return
	var target_name = anim_name
	if not animPlayer.has_animation(target_name):
		if animPlayer.has_animation(anim_name + "_RobloxArmature"):
			target_name = anim_name + "_RobloxArmature"
		elif animPlayer.has_animation(anim_name + "_Armature"):
			target_name = anim_name + "_Armature"

	if animPlayer.has_animation(target_name):
		if backwards:
			animPlayer.play_backwards(target_name)
		else:
			animPlayer.play(target_name)


func _unhandled_input(event: InputEvent) -> void:
	# Weapon Switching: 1 for Hammer, 2 or B for Baseball Bat
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_1:
			equip_weapon("hammer")
		elif event.keycode == KEY_2 or event.keycode == KEY_B:
			equip_weapon("bat")

	# Slash / Bat swing input on Left Mouse Button or custom slash action
	if (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed) or (InputMap.has_action("slash") and event.is_action_pressed("slash")):
		if equipped_weapon == "bat" and combat_fighter:
			combat_fighter.request_swing()
		else:
			try_slash()

	# E key shop toggle fallback
	if event is InputEventKey and (event.keycode == KEY_E or event.physical_keycode == KEY_E) and event.pressed and not event.echo:
		var shop_ui = get_tree().root.find_child("ShopUI", true, false)
		if shop_ui:
			var shop_trigger = get_tree().root.find_child("ShopTrigger", true, false)
			var near_shop = false
			if shop_trigger:
				near_shop = global_position.distance_to(shop_trigger.global_position) < 7.0
			if shop_ui.visible or near_shop:
				shop_ui.toggle_shop()


## Attempt to perform an attack swing with current weapon
func try_slash() -> void:
	if slash_cooldown_timer > 0.0:
		return

	is_slashing = true
	slash_cooldown_timer = 0.3 if equipped_weapon == "bat" else GlobalScript.slash_cooldown
	var anim_to_play = "bat_swing"
	
	if animTree and animTree.active:
		var bt = animTree.tree_root as AnimationNodeBlendTree
		if bt:
			var swing_node = bt.get_node("SwingAnim") as AnimationNodeAnimation
			if swing_node:
				swing_node.animation = anim_to_play
				swing_node.play_mode = AnimationNodeAnimation.PLAY_MODE_FORWARD
		animTree.set("parameters/OneShot/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
	elif animPlayer:
		animPlayer.stop()
		_play_anim(anim_to_play, false)

	# Dynamic pitch variation for snappy swing sound
	if swing_sound:
		swing_sound.pitch_scale = randf_range(1.08, 1.25) if equipped_weapon == "bat" else randf_range(0.9, 1.05)
		swing_sound.play()

	# Steal a Brainrot duel momentum: forward step/lunge on swing
	var lunge_forward = -transform.basis.z.normalized()
	if camera_node:
		var cam_yaw = camera_node.global_rotation.y
		lunge_forward = Vector3(sin(cam_yaw), 0, cos(cam_yaw)).normalized()
	velocity += lunge_forward * (3.6 if equipped_weapon == "bat" else 1.2)

	# Hit detection & impact
	perform_slash_impact()


## Attack target players or walls in front
func perform_slash_impact() -> void:
	# 1. Player attack check (specifically prioritized when swinging baseball bat in duels)
	var target_player = find_player_in_front()
	if target_player:
		var dmg = max(25, GlobalScript.get_slash_damage())
		var hit_pos = target_player.global_position + Vector3(0, 1.2, 0)
		var txt = "CRACK! 🏏 -%d HP" % dmg if equipped_weapon == "bat" else "SMASH! 🔨 -%d HP" % dmg
		if Engine.has_singleton("GlobalScript") or get_node_or_null("/root/GlobalScript"):
			GlobalScript.request_floating_text(txt, hit_pos, Color(1.0, 0.25, 0.25))
		if target_player.has_method("take_damage"):
			target_player.take_damage(dmg)
		# Remove knockback when using hammer
		if equipped_weapon != "hammer" and target_player is CharacterBody3D:
			var knockback = (target_player.global_position - global_position).normalized() * 9.5
			knockback.y = 3.2
			target_player.velocity += knockback

	# 2. Wall break check
	var target_wall = find_wall_in_front()
	if target_wall and target_wall.has_method("take_damage"):
		var dmg = GlobalScript.get_slash_damage()
		target_wall.take_damage(dmg)


## Finds other players/targets within reach in front of this player
func find_player_in_front() -> Node:
	var forward = -transform.basis.z.normalized()
	if camera_node:
		var cam_yaw = camera_node.global_rotation.y
		forward = -Vector3(sin(cam_yaw), 0, cos(cam_yaw)).normalized()

	var best_target: Node = null
	var min_distance: float = 3.6

	# Check player group and any dummy/combat targets
	for node in get_tree().get_nodes_in_group("player") + get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(node) or node == self or not node.is_inside_tree():
			continue
		var to_target = node.global_position - global_position
		to_target.y = 0.0
		var dist = to_target.length()
		if dist <= min_distance:
			if dist < 0.3 or forward.dot(to_target.normalized()) > 0.1:
				min_distance = dist
				best_target = node

	return best_target


## Finds the nearest active wall within reach in front of the player
func find_wall_in_front() -> Node:
	var forward = transform.basis.z.normalized()
	if camera_node:
		var cam_yaw = camera_node.global_rotation.y
		forward = Vector3(sin(cam_yaw), 0, cos(cam_yaw)).normalized()
	var best_wall: Node = null
	var min_distance: float = 4.2

	for wall in get_tree().get_nodes_in_group("walls"):
		if not is_instance_valid(wall) or not wall.visible:
			continue
		if "is_dead" in wall and wall.is_dead:
			continue
		if "is_active" in wall and not wall.is_active:
			continue

		var to_wall = wall.global_position - global_position
		to_wall.y = 0.0
		var dist = to_wall.length()
		if dist <= min_distance:
			var dir_to_wall = to_wall.normalized()
			if forward.dot(dir_to_wall) > 0.15:
				min_distance = dist
				best_wall = wall

	return best_wall


func _on_animation_finished(anim_name: StringName) -> void:
	if "swing" in str(anim_name) or "slash" in str(anim_name):
		is_slashing = false
		# If still stationary on the training rock, loop the hammering strike in reverse!
		if on_treadmill and velocity.length() <= 0.2:
			is_slashing = true
			var anim_to_play = "bat_swing"
			_play_anim(anim_to_play, true)
			if swing_sound:
				swing_sound.play()


# --- Training Rock & Treadmill Detection Signals ---
func start_training(rock: Node3D) -> void:
	on_treadmill = true
	current_training_rock = rock
	if not is_slashing:
		is_slashing = true
		var anim_to_play = "bat_swing"
		_play_anim(anim_to_play, true)
		if swing_sound:
			swing_sound.play()


func stop_training(_rock: Node3D = null) -> void:
	on_treadmill = false
	current_training_rock = null
	is_slashing = false
	if animPlayer:
		_play_anim("idle")


func treadmill_enter(body: Node) -> void:
	if body == self:
		on_treadmill = true


func treadmill_exit(body: Node) -> void:
	if body == self:
		on_treadmill = false
		current_training_rock = null
		is_slashing = false
		if animPlayer:
			_play_anim("idle")


func _setup_character_face() -> void:
	# The smirk face texture, skin tone, and materials are now implemented
	# directly on roblox_character.glb via Blender without any runtime scripts needed.
	pass
