extends CharacterBody3D

## Player Character Controller & Actions
## Handles WASD movement relative to camera, smooth rotation, hammer swing animations,
## slash stamina/cooldown logic, forward wall detection, dynamic hammer visuals, and audio.

@onready var camera_node: Node3D = get_node_or_null("camera")

var animPlayer: AnimationPlayer = null

var SPEED: float = 4.5
@export var ROTATION_SPEED: float = 8.0
@export var JUMP_VELOCITY: float = 6.8

var on_treadmill: bool = false
var is_slashing: bool = false
var slash_cooldown_timer: float = 0.0
var slash_duration_timer: float = 0.0
var respawn_checkpoint: Vector3 = Vector3.ZERO

const HittableScript = preload("res://scripts/combat/hittable.gd")
const CombatFighterScript = preload("res://scripts/combat/combat_fighter.gd")

var hammer_socket: Node3D = null
var current_hammer_node: Node3D = null
var hammer_mesh: MeshInstance3D = null

@onready var hittable = get_node_or_null("Hittable")
@onready var combat_fighter = get_node_or_null("CombatFighter")
var animTree: AnimationTree = null

var equipped_weapon: String = "bat": # "hammer" or "bat" (default to bat for combat)
	set(val):
		var changed = (equipped_weapon != val)
		equipped_weapon = val
		if changed and is_node_ready():
			_update_equipped_visual()
const BAT_MODEL_PATH = "res://assets/models/weapons/baseball_bat.glb"

var player_display_name: String = "Robloxian"
var player_skin_color: Color = Color(0.96, 0.80, 0.18, 1.0)
var name_tag: Label3D = null

const HAMMER_MODELS = {
	0: "res://assets/models/hammers/hammer_wood.glb",
	1: "res://assets/models/hammers/hammer_iron.glb",
	2: "res://assets/models/hammers/hammer_gold.glb",
	3: "res://assets/models/hammers/hammer_diamond.glb",
	4: "res://assets/models/hammers/hammer_ruby.glb",
	5: "res://assets/models/hammers/hammer_emerald.glb",
	6: "res://assets/models/hammers/hammer_obsidian.glb"
}


func _enter_tree() -> void:
	# Crucial: assign multiplayer authority recursively in _enter_tree
	# so MultiplayerSynchronizer and child camera have valid authority before replication starts
	var peer_id: int = 1
	var s_name := str(name)
	if s_name.is_valid_int():
		peer_id = s_name.to_int()
	set_multiplayer_authority(peer_id, true)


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
		for loop_anim in ["idle", "walk", "bat_hold", "hit_launched", "jump"]:
			if animPlayer.has_animation(loop_anim):
				var a = animPlayer.get_animation(loop_anim)
				a.loop_mode = Animation.LOOP_LINEAR

		setup_animation_tree()
		_play_anim("bat_hold" if equipped_weapon == "bat" else "idle")
		if not animPlayer.animation_finished.is_connected(_on_animation_finished):
			animPlayer.animation_finished.connect(_on_animation_finished)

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
	var gs = get_node_or_null("/root/GlobalScript")
	if gs:
		if gs.has_signal("hammer_changed"):
			gs.hammer_changed.connect(_on_hammer_tier_changed)
		if "hammer_tier" in gs:
			_on_hammer_tier_changed(gs.hammer_tier)
		if gs.has_method("get_walk_speed"):
			SPEED = gs.get_walk_speed()
		if gs.has_signal("speed_changed"):
			gs.speed_changed.connect(func(new_speed): SPEED = new_speed)

	# Authority configuration
	var peer_id: int = 1
	var s_name := str(name)
	if s_name.is_valid_int():
		peer_id = s_name.to_int()
	set_multiplayer_authority(peer_id, true)

	var is_local: bool = is_multiplayer_authority() if (multiplayer and multiplayer.has_multiplayer_peer()) else true

	# Camera & control isolation: activate only for local player
	if camera_node:
		if camera_node.has_method("set_active_camera"):
			camera_node.set_active_camera(is_local)
		else:
			var cam = camera_node.find_child("Camera3D", true, false)
			if cam:
				cam.current = is_local
			camera_node.set_process_input(is_local)
			camera_node.set_process(is_local)

	# Visual customization: Name and Skin Color
	if Engine.has_singleton("NetworkManager") or get_node_or_null("/root/NetworkManager"):
		var nm = get_node("/root/NetworkManager")
		if nm.players.has(peer_id):
			var data = nm.players[peer_id]
			set_player_info(data.get("name", "Robloxian"), data.get("color", Color("#F5CD2F")))
		else:
			set_player_info(nm.player_name, nm.player_skin_color)
	else:
		_setup_character_face()

	# If local player in multiplayer, broadcast visual settings to other peers after remote nodes spawn
	if is_local and multiplayer and multiplayer.has_multiplayer_peer() and multiplayer.get_peers().size() > 0:
		get_tree().create_timer(0.3).timeout.connect(func():
			if is_instance_valid(self) and is_inside_tree() and multiplayer and multiplayer.has_multiplayer_peer():
				rpc_sync_visuals.rpc(player_display_name, player_skin_color)
		)


func equip_weapon(weapon_type: String) -> void:
	equipped_weapon = weapon_type
	_update_equipped_visual()
	var weapon_name = "Baseball Bat" if weapon_type == "bat" else "Hammer"
	var gs = get_node_or_null("/root/GlobalScript")
	if gs and gs.has_method("request_floating_text"):
		gs.request_floating_text("Equipped: %s" % weapon_name, global_position + Vector3(0, 2.2, 0), Color(1.0, 0.9, 0.3))


func setup_animation_tree() -> void:
	if not animPlayer:
		return
	var old_tree = get_node_or_null("CombatAnimationTree")
	if old_tree:
		old_tree.queue_free()
	animTree = null

	if combat_fighter:
		combat_fighter.anim_player = animPlayer


func _update_equipped_visual() -> void:
	if hammer_socket:
		for child in hammer_socket.get_children():
			child.queue_free()

		var path = ""
		if equipped_weapon == "bat":
			path = BAT_MODEL_PATH
		else:
			var gs = get_node_or_null("/root/GlobalScript")
			var tier = gs.hammer_tier if (gs and "hammer_tier" in gs) else 0
			path = HAMMER_MODELS.get(tier, HAMMER_MODELS[0])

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
	var gs = get_node_or_null("/root/GlobalScript")
	var h_data = gs.HAMMER_DATA if (gs and "HAMMER_DATA" in gs) else {}
	var data = h_data.get(tier, {"color": Color(0.48, 0.3, 0.16)})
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
	var is_local: bool = is_multiplayer_authority() if multiplayer.has_multiplayer_peer() else true

	# Remote puppet: let replicated velocity and state drive position and animation
	if not is_local:
		move_and_slide()
		_update_animations()
		return

	# If launched or recovering, Hittable handles movement and user controls are locked
	if hittable and hittable.current_state in [HittableScript.State.LAUNCHED, HittableScript.State.RECOVERING]:
		move_and_slide()
		return

	# Cooldown timers
	if slash_cooldown_timer > 0.0:
		slash_cooldown_timer -= delta
	if slash_duration_timer > 0.0:
		slash_duration_timer -= delta
		if slash_duration_timer <= 0.0:
			is_slashing = false

	# Gravity
	if not is_on_floor():
		velocity += get_gravity() * delta

	# Jump handling
	if is_on_floor() and not is_slashing:
		if Input.is_action_just_pressed("ui_accept"):
			velocity.y = JUMP_VELOCITY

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

	# Attack while walking or standing (continuous holding and auto-attack support)
	var is_attack_held = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or (InputMap.has_action("slash") and Input.is_action_pressed("slash"))
	if is_attack_held and not _is_ui_modal_open():
		_trigger_attack()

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
			var sm_t = get_node_or_null("/root/SoundManager")
			if sm_t: sm_t.play_sfx("hammer")
		_set_walking_sound(false)
		return

	if hittable and hittable.current_state in [HittableScript.State.LAUNCHED, HittableScript.State.RECOVERING]:
		return

	if is_slashing:
		# Let slash animation play through
		return

	if combat_fighter and combat_fighter.is_swinging:
		return

	# Airborne / Jumping animation
	if not is_on_floor():
		_set_walking_sound(false)
		_play_anim("jump")
		return

	var base_loco = "bat_hold" if equipped_weapon == "bat" else "idle"
	if velocity.length() > 0.2:
		base_loco = "walk"
		_set_walking_sound(true)
	else:
		_set_walking_sound(false)

	_play_anim(base_loco)


func _set_walking_sound(_play_snd: bool) -> void:
	pass


func _play_anim(anim_name: String, backwards: bool = false, custom_blend: float = 0.15) -> void:
	if not animPlayer:
		return
	var target_name = anim_name
	if not animPlayer.has_animation(target_name):
		if animPlayer.has_animation(anim_name + "_RobloxArmature"):
			target_name = anim_name + "_RobloxArmature"
		elif animPlayer.has_animation(anim_name + "_Armature"):
			target_name = anim_name + "_Armature"

	if animPlayer.has_animation(target_name):
		if animPlayer.current_animation != target_name or not animPlayer.is_playing():
			if backwards:
				animPlayer.play_backwards(target_name)
			else:
				animPlayer.play(target_name, custom_blend)


func _unhandled_input(event: InputEvent) -> void:
	if multiplayer.has_multiplayer_peer() and not is_multiplayer_authority():
		return
	# Jump input on Spacebar
	if event is InputEventKey and event.pressed and not event.echo and (event.keycode == KEY_SPACE or event.physical_keycode == KEY_SPACE):
		if is_on_floor() and not is_slashing:
			velocity.y = JUMP_VELOCITY

	# Weapon Switching: 1 for Hammer, 2 or B for Baseball Bat
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_1:
			equip_weapon("hammer")
		elif event.keycode == KEY_2 or event.keycode == KEY_B:
			equip_weapon("bat")

	# Slash / Bat swing input on Left Mouse Button or custom slash action
	if (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed) or (InputMap.has_action("slash") and event.is_action_pressed("slash")):
		if not _is_ui_modal_open():
			_trigger_attack()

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


func _is_ui_modal_open() -> bool:
	var shop = get_tree().root.find_child("ShopUI", true, false)
	if shop and shop.visible: return true
	var upg = get_tree().root.find_child("UpgradesUI", true, false)
	if upg and upg.visible: return true
	var reb = get_tree().root.find_child("RebirthUI", true, false)
	if reb and reb.visible: return true
	return false


func _trigger_attack() -> void:
	if slash_cooldown_timer > 0.0:
		return
	if equipped_weapon == "bat" and combat_fighter:
		combat_fighter.request_swing()
		slash_cooldown_timer = 0.35
		perform_slash_impact()
	else:
		try_slash()


## Attempt to perform an attack swing with current weapon
func try_slash() -> void:
	if slash_cooldown_timer > 0.0:
		return

	is_slashing = true
	slash_duration_timer = 0.32
	var gs = get_node_or_null("/root/GlobalScript")
	var cd = gs.slash_cooldown if (gs and "slash_cooldown" in gs) else 0.35
	slash_cooldown_timer = 0.3 if equipped_weapon == "bat" else cd
	var anim_to_play = "bat_swing"
	
	if animPlayer:
		animPlayer.stop()
		_play_anim(anim_to_play, false, 0.05)

	var sm = get_node_or_null("/root/SoundManager")
	if sm:
		if equipped_weapon == "hammer":
			sm.play_sfx("hammer")
		else:
			sm.play_sfx("bat_swing")

	# Steal a Brainrot duel momentum: forward step/lunge on swing
	# Only boost lunge when stationary or moving slowly
	if velocity.length() < SPEED * 0.5:
		var lunge_forward = transform.basis.z.normalized()
		if camera_node:
			var cam_yaw = camera_node.global_rotation.y
			lunge_forward = Vector3(sin(cam_yaw), 0, cos(cam_yaw)).normalized()
		velocity += lunge_forward * (3.6 if equipped_weapon == "bat" else 1.2)

	# Hit detection & impact
	perform_slash_impact()


## Attack target players or walls in front
func perform_slash_impact() -> void:
	var gs = get_node_or_null("/root/GlobalScript")
	# 1. Player attack check (specifically prioritized when swinging baseball bat in duels)
	var target_player = find_player_in_front()
	if target_player:
		var base_dmg = gs.get_slash_damage() if (gs and gs.has_method("get_slash_damage")) else 25
		var dmg = max(25, base_dmg)
		var hit_pos = target_player.global_position + Vector3(0, 1.2, 0)
		var txt = "CRACK! -%d HP" % dmg if equipped_weapon == "bat" else "SMASH! -%d HP" % dmg
		if gs and gs.has_method("request_floating_text"):
			gs.request_floating_text(txt, hit_pos, Color(1.0, 0.25, 0.25))
		if target_player.has_method("take_damage"):
			target_player.take_damage(dmg)
			var sm_hit = get_node_or_null("/root/SoundManager")
			if sm_hit: sm_hit.play_sfx("bat_hit", 0.08)
		# Remove knockback when using hammer
		if equipped_weapon != "hammer" and target_player is CharacterBody3D:
			var knockback = (target_player.global_position - global_position).normalized() * 9.5
			knockback.y = 3.2
			target_player.velocity += knockback

	# 2. Wall break check
	var target_wall = find_wall_in_front()
	if target_wall:
		var dmg = gs.get_slash_damage() if (gs and gs.has_method("get_slash_damage")) else 25
		var my_name = player_display_name
		var my_id = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 1
		if target_wall.has_meta("boss_event"):
			var boss = target_wall.get_meta("boss_event")
			if boss and boss.has_method("take_damage"):
				boss.take_damage(dmg, my_name, my_id)
		elif target_wall.has_method("take_damage"):
			target_wall.take_damage(dmg)


## Finds other players/targets within reach in front of this player
func find_player_in_front() -> Node:
	var forward = transform.basis.z.normalized()
	var cam_fwd = forward
	if camera_node:
		var cam_yaw = camera_node.global_rotation.y
		cam_fwd = Vector3(sin(cam_yaw), 0, cos(cam_yaw)).normalized()

	var best_target: Node = null
	var min_distance: float = 3.8

	# Check player group, enemies, and koth competitors
	var all_targets = get_tree().get_nodes_in_group("player") + get_tree().get_nodes_in_group("enemies") + get_tree().get_nodes_in_group("koth_competitors")
	for node in all_targets:
		if not is_instance_valid(node) or node == self or not node.is_inside_tree():
			continue
		var to_target = node.global_position - global_position
		to_target.y = 0.0
		var dist = to_target.length()
		if dist <= min_distance:
			var dir_to_target = to_target.normalized()
			var dot_char = forward.dot(dir_to_target)
			var dot_cam = cam_fwd.dot(dir_to_target)
			var best_dot = max(dot_char, dot_cam)
			# Hit if close or facing generally towards target
			if dist < 1.4 or best_dot > -0.2:
				min_distance = dist
				best_target = node

	return best_target


## Finds the nearest active wall within reach in front of the player
func find_wall_in_front() -> Node:
	var forward = transform.basis.z.normalized()
	var cam_fwd = forward
	if camera_node:
		var cam_yaw = camera_node.global_rotation.y
		cam_fwd = Vector3(sin(cam_yaw), 0, cos(cam_yaw)).normalized()
	var best_wall: Node = null
	var min_distance: float = 4.8

	for wall in get_tree().get_nodes_in_group("walls"):
		if not is_instance_valid(wall) or not wall.visible:
			continue
		if "is_dead" in wall and wall.is_dead:
			continue
		if "is_active" in wall and not wall.is_active:
			continue

		var target_pos = wall.global_position
		var col = wall.get_node_or_null("CollisionShape3D")
		if col and col.shape is BoxShape3D:
			var half_size = (col.shape as BoxShape3D).size * 0.5
			var local_p = col.global_transform.affine_inverse() * global_position
			var clamped_local = Vector3(
				clamp(local_p.x, -half_size.x, half_size.x),
				clamp(local_p.y, -half_size.y, half_size.y),
				clamp(local_p.z, -half_size.z, half_size.z)
			)
			target_pos = col.global_transform * clamped_local

		var to_wall = target_pos - global_position
		to_wall.y = 0.0
		var dist = to_wall.length()
		if dist <= min_distance:
			if dist < 1.2:
				min_distance = dist
				best_wall = wall
			else:
				var dir_to_wall = to_wall.normalized()
				var dot_char = forward.dot(dir_to_wall)
				var dot_cam = cam_fwd.dot(dir_to_wall)
				var best_dot = max(dot_char, dot_cam)
				if best_dot > -0.2:
					min_distance = dist
					best_wall = wall

	return best_wall


func _on_animation_finished(anim_name: StringName) -> void:
	if "swing" in str(anim_name) or "slash" in str(anim_name):
		is_slashing = false
		slash_duration_timer = 0.0
		# If still stationary on the training rock, loop the hammering strike
		if on_treadmill and velocity.length() <= 0.2:
			is_slashing = true
			var anim_to_play = "bat_swing"
			_play_anim(anim_to_play, false)
			var sm_loop = get_node_or_null("/root/SoundManager")
			if sm_loop: sm_loop.play_sfx("hammer")


# --- Training Rock & Treadmill Detection Signals ---
func start_training(rock: Node3D) -> void:
	on_treadmill = true
	current_training_rock = rock
	if not is_slashing:
		is_slashing = true
		var anim_to_play = "bat_swing"
		_play_anim(anim_to_play, false)
		var sm_st = get_node_or_null("/root/SoundManager")
		if sm_st: sm_st.play_sfx("hammer")


func stop_training(_rock: Node3D = null) -> void:
	on_treadmill = false
	current_training_rock = null
	is_slashing = false
	if animPlayer:
		_play_anim("bat_hold" if equipped_weapon == "bat" else "idle")


func treadmill_enter(body: Node) -> void:
	if body == self:
		on_treadmill = true


func treadmill_exit(body: Node) -> void:
	if body == self:
		on_treadmill = false
		current_training_rock = null
		is_slashing = false
		if animPlayer:
			_play_anim("bat_hold" if equipped_weapon == "bat" else "idle")


@rpc("any_peer", "call_local", "reliable")
func rpc_sync_visuals(p_name: String, p_color: Color) -> void:
	set_player_info(p_name, p_color)


func set_player_info(p_name: String, p_color: Color) -> void:
	player_display_name = p_name
	player_skin_color = p_color
	_update_name_tag()
	_apply_skin_color(p_color)


func _update_name_tag() -> void:
	if not name_tag:
		name_tag = Label3D.new()
		name_tag.name = "NameTag"
		name_tag.position = Vector3(0, 2.15, 0)
		name_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		name_tag.no_depth_test = false
		name_tag.font_size = 32
		name_tag.outline_size = 8
		name_tag.modulate = Color(1, 1, 1, 1)
		name_tag.outline_modulate = Color(0, 0, 0, 1)
		var gs = get_node_or_null("/root/GlobalScript")
		if gs and "roblox_font" in gs and gs.roblox_font:
			name_tag.font = gs.roblox_font
		add_child(name_tag)
	name_tag.text = player_display_name


func _apply_skin_color(color: Color) -> void:
	var mesh_inst: MeshInstance3D = find_child("RobloxMesh", true, false)
	if not mesh_inst:
		return

	# Surface 1: Skin on arms, hands, neck
	var skin_mat = StandardMaterial3D.new()
	skin_mat.albedo_color = color
	skin_mat.roughness = 0.5
	mesh_inst.set_surface_override_material(1, skin_mat)

	# Surface 2: Head face with smirk texture overlay
	var face_shader = load("res://assets/shaders/character_face_blend.gdshader")
	if face_shader:
		var face_mat = ShaderMaterial.new()
		face_mat.shader = face_shader
		face_mat.set_shader_parameter("skin_color", color)
		var face_tex = load("res://assets/textures/roblox_face_smirk.png")
		if face_tex:
			face_mat.set_shader_parameter("face_tex", face_tex)
		mesh_inst.set_surface_override_material(2, face_mat)


func _setup_character_face() -> void:
	_apply_skin_color(player_skin_color)
