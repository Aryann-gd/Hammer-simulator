extends CharacterBody3D

## Player Character Controller & Actions
## Handles WASD movement relative to camera, smooth rotation, hammer swing animations,
## slash stamina/cooldown logic, forward wall detection, dynamic hammer visuals, and audio.

@onready var walk_audio: AudioStreamPlayer3D = get_node_or_null("walk")
@onready var camera_node: Node3D = get_node_or_null("camera")

var animPlayer: AnimationPlayer = null
var swing_sound: AudioStreamPlayer3D = null

const SPEED: float = 4.5
@export var ROTATION_SPEED: float = 8.0

var on_treadmill: bool = false
var is_slashing: bool = false
var slash_cooldown_timer: float = 0.0

var hammer_socket: Node3D = null
var current_hammer_node: Node3D = null
var hammer_mesh: MeshInstance3D = null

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
		animPlayer.play("idle")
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
				socket.position = Vector3(0, 0, 0)
				bone_att.add_child(socket)
				hammer_socket = socket

	if not hammer_socket and has_node("Armature/Skeleton3D/mixamorig1_RightHand/handle"):
		hammer_mesh = get_node("Armature/Skeleton3D/mixamorig1_RightHand/handle")

	# Connect GlobalScript signals
	if Engine.has_singleton("GlobalScript") or get_node_or_null("/root/GlobalScript"):
		GlobalScript.hammer_changed.connect(_on_hammer_tier_changed)
		_on_hammer_tier_changed(GlobalScript.hammer_tier)

	_setup_character_face()



func _on_hammer_tier_changed(tier: int) -> void:
	# 1. New Modular Socket Architecture
	if hammer_socket:
		for child in hammer_socket.get_children():
			child.queue_free()

		var path = HAMMER_MODELS.get(tier, HAMMER_MODELS[0])
		if ResourceLoader.exists(path):
			var hammer_scene = load(path)
			if hammer_scene:
				var inst = hammer_scene.instantiate()
				hammer_socket.add_child(inst)
				current_hammer_node = inst
		return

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
	# Active training on rock: continuous hammer swings!
	if on_treadmill and velocity.length() <= 0.2:
		if not is_slashing:
			is_slashing = true
			if animPlayer:
				animPlayer.stop()
				animPlayer.play("slash")
			if swing_sound:
				swing_sound.play()
		_set_walking_sound(false)
		return

	if is_slashing:
		# Let slash animation play through
		return

	if velocity.length() > 0.2:
		if animPlayer and animPlayer.current_animation != "walk":
			animPlayer.play("walk")
		_set_walking_sound(true)
	else:
		if animPlayer and animPlayer.current_animation != "idle":
			animPlayer.play("idle")
		_set_walking_sound(false)


func _set_walking_sound(play_snd: bool) -> void:
	if walk_audio:
		if play_snd and not walk_audio.playing:
			walk_audio.play()
		elif not play_snd and walk_audio.playing:
			walk_audio.stop()


func _unhandled_input(event: InputEvent) -> void:
	# Slash input on Left Mouse Button or custom slash action
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		try_slash()
	elif InputMap.has_action("slash") and event.is_action_pressed("slash"):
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


## Attempt to perform a hammer swing slash
func try_slash() -> void:
	if slash_cooldown_timer > 0.0:
		return

	is_slashing = true
	slash_cooldown_timer = GlobalScript.slash_cooldown
	if animPlayer:
		animPlayer.stop()
		animPlayer.play("slash")

	# Play whoosh sound effect
	if swing_sound:
		swing_sound.play()

	# Hit detection
	perform_slash_impact()


## Find nearest active wall in front and apply damage
func perform_slash_impact() -> void:
	var target_wall = find_wall_in_front()
	if target_wall and target_wall.has_method("take_damage"):
		var dmg = GlobalScript.get_slash_damage()
		target_wall.take_damage(dmg)


## Finds the nearest active wall within reach in front of the player
func find_wall_in_front() -> Node:
	var forward = transform.basis.z.normalized()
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
	if anim_name == "slash":
		is_slashing = false
		# If still stationary on the training rock, loop the hammering strike!
		if on_treadmill and velocity.length() <= 0.2:
			is_slashing = true
			if animPlayer:
				animPlayer.stop()
				animPlayer.play("slash")
			if swing_sound:
				swing_sound.play()


# --- Training Rock & Treadmill Detection Signals ---
func start_training(rock: Node3D) -> void:
	on_treadmill = true
	current_training_rock = rock
	if not is_slashing:
		is_slashing = true
		if animPlayer:
			animPlayer.stop()
			animPlayer.play("slash")
		if swing_sound:
			swing_sound.play()


func stop_training(_rock: Node3D = null) -> void:
	on_treadmill = false
	current_training_rock = null
	is_slashing = false
	if animPlayer:
		animPlayer.play("idle")


func treadmill_enter(body: Node) -> void:
	if body == self:
		on_treadmill = true


func treadmill_exit(body: Node) -> void:
	if body == self:
		on_treadmill = false
		current_training_rock = null
		is_slashing = false
		if animPlayer:
			animPlayer.play("idle")


func _setup_character_face() -> void:
	var mesh_node: MeshInstance3D = find_child("RobloxMesh", true, false)
	if not mesh_node:
		mesh_node = find_child("MeshInstance3D", true, false)
	if mesh_node:
		# Primitive 1: Skin (Head & Hands) - match reference peach skin tone
		var skin_mat = StandardMaterial3D.new()
		skin_mat.albedo_color = Color(1.0, 0.82, 0.68)
		skin_mat.roughness = 0.5
		mesh_node.set_surface_override_material(1, skin_mat)

		# Primitive 2: Placeholder 3D face primitive - make transparent
		var transparent_mat = StandardMaterial3D.new()
		transparent_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		transparent_mat.albedo_color = Color(0, 0, 0, 0)
		mesh_node.set_surface_override_material(2, transparent_mat)

	# Attach Face Sprite3D to Head bone so it moves naturally with all animations
	var skel: Skeleton3D = find_child("Skeleton3D", true, false)
	if skel:
		var head_idx = skel.find_bone("Head")
		if head_idx != -1:
			var head_att = skel.find_child("HeadAttachment", true, false)
			if not head_att:
				head_att = BoneAttachment3D.new()
				head_att.name = "HeadAttachment"
				head_att.bone_name = skel.get_bone_name(head_idx)
				skel.add_child(head_att)

			var face_sprite = head_att.find_child("FaceSprite", true, false)
			if not face_sprite:
				face_sprite = Sprite3D.new()
				face_sprite.name = "FaceSprite"
				var face_tex: Texture2D = null
				var face_path = "res://assets/textures/roblox_face_smirk.png"
				if FileAccess.file_exists(face_path):
					var img = Image.load_from_file(face_path)
					if img:
						face_tex = ImageTexture.create_from_image(img)
				if not face_tex and ResourceLoader.exists(face_path):
					face_tex = load(face_path)
				if face_tex:
					face_sprite.texture = face_tex

				face_sprite.pixel_size = 0.00065
				face_sprite.position = Vector3(0, 0.02, 0.228)
				face_sprite.double_sided = false
				face_sprite.shaded = true
				face_sprite.alpha_cut = Sprite3D.ALPHA_CUT_DISCARD
				head_att.add_child(face_sprite)

