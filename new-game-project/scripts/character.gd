extends CharacterBody3D

## Player Character Controller & Actions
## Handles WASD movement relative to camera, smooth rotation, hammer swing animations,
## slash stamina/cooldown logic, forward wall detection, dynamic hammer visuals, and audio.

@onready var animPlayer: AnimationPlayer = $AnimationPlayer
@onready var armature: Node3D = $Armature
@onready var walk_audio: AudioStreamPlayer3D = $walk
@onready var camera_node: Node3D = $camera

var swing_sound: AudioStreamPlayer3D = null

const SPEED: float = 4.5
@export var ROTATION_SPEED: float = 8.0

var on_treadmill: bool = false
var is_slashing: bool = false
var slash_cooldown_timer: float = 0.0

var hammer_mesh: MeshInstance3D = null


func _ready() -> void:
	add_to_group("player")

	if animPlayer:
		animPlayer.play("idle")
		animPlayer.animation_finished.connect(_on_animation_finished)

	# Setup swing sound player
	swing_sound = AudioStreamPlayer3D.new()
	var swing_stream = load("res://assets/sounds/swing.wav")
	if swing_stream:
		swing_sound.stream = swing_stream
		swing_sound.volume_db = 1.0
		add_child(swing_sound)

	# Locate hammer mesh
	if has_node("Armature/Skeleton3D/mixamorig1_RightHand/handle"):
		hammer_mesh = get_node("Armature/Skeleton3D/mixamorig1_RightHand/handle")

	# Connect GlobalScript signals
	if Engine.has_singleton("GlobalScript") or get_node_or_null("/root/GlobalScript"):
		GlobalScript.hammer_changed.connect(_on_hammer_tier_changed)
		_on_hammer_tier_changed(GlobalScript.hammer_tier)


func _on_hammer_tier_changed(tier: int) -> void:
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


func _physics_process(delta: float) -> void:
	# Cooldown timers
	if slash_cooldown_timer > 0.0:
		slash_cooldown_timer -= delta

	# Gravity (jump removed as requested)
	if not is_on_floor():
		velocity += get_gravity() * delta

	# Movement (always allow movement so player can walk off treadmill at any time)
	var move_dir: Vector3 = _get_camera_relative_direction()
	if move_dir.length() > 0.05:
		velocity.x = move_dir.x * SPEED
		velocity.z = move_dir.z * SPEED

		# Smooth rotation towards movement direction
		var target_yaw = atan2(move_dir.x, move_dir.z)
		rotation.y = lerp_angle(rotation.y, target_yaw, ROTATION_SPEED * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, SPEED * 2.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, SPEED * 2.0 * delta)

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
	if is_slashing:
		# Let slash animation play through
		return

	if on_treadmill and velocity.length() <= 0.2:
		if animPlayer.current_animation != "walk":
			animPlayer.play("walk")
		_set_walking_sound(true)
	elif velocity.length() > 0.2:
		if animPlayer.current_animation != "walk":
			animPlayer.play("walk")
		_set_walking_sound(true)
	else:
		if animPlayer.current_animation != "idle":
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
	if not GlobalScript.consume_stamina(1.0):
		return

	is_slashing = true
	slash_cooldown_timer = GlobalScript.slash_cooldown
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


# --- Area Detection Signals (Treadmill, Proximity) ---
func treadmill_enter(body: Node) -> void:
	if body == self:
		on_treadmill = true
		GlobalScript.set_treadmill(true, 1)


func treadmill_exit(body: Node) -> void:
	if body == self:
		on_treadmill = false
		GlobalScript.set_treadmill(false, 0)
