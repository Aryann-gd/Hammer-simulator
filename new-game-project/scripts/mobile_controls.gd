extends Control

## MobileControls Controller
## Provides on-screen virtual joystick and touch action buttons (Attack, Jump, Swap Weapon)
## for full mobile/tablet device support.
## Registered zones prevent inadvertent camera rotation while interacting with touch controls.

@onready var joystick_base: Control = $JoystickBase
@onready var joystick_knob: Control = $JoystickBase/Knob
@onready var attack_btn: TextureButton = $ActionButtons/AttackBtn
@onready var jump_btn: TextureButton = $ActionButtons/JumpBtn
@onready var swap_btn: TextureButton = $ActionButtons/SwapBtn
@onready var reset_cam_btn: TextureButton = $ActionButtons/ResetCamBtn

const JOYSTICK_MAX_RADIUS: float = 60.0
const JOYSTICK_DEADZONE: float = 0.15

var joystick_touch_index: int = -1
var joystick_center: Vector2 = Vector2.ZERO
var joystick_vector: Vector2 = Vector2.ZERO


func _ready() -> void:
	# Hide by default if mobile controls setting is disabled
	if Engine.has_singleton("SoundManager") or get_node_or_null("/root/SoundManager"):
		SoundManager.settings_changed.connect(_on_settings_changed)
		visible = SoundManager.mobile_controls_enabled
	else:
		visible = DisplayServer.is_touchscreen_available()

	_setup_buttons()
	call_deferred("_update_registered_zones")
	get_viewport().size_changed.connect(_on_viewport_size_changed)


func _on_settings_changed(setting_name: String, new_val) -> void:
	if setting_name == "mobile_controls_enabled":
		visible = bool(new_val)
		if not visible:
			_reset_joystick()
			_update_registered_zones()
		else:
			call_deferred("_update_registered_zones")


func _on_viewport_size_changed() -> void:
	call_deferred("_update_registered_zones")


func _setup_buttons() -> void:
	if attack_btn:
		attack_btn.button_down.connect(_on_attack_down)
		attack_btn.button_up.connect(_on_attack_up)
	if jump_btn:
		jump_btn.button_down.connect(_on_jump_down)
		jump_btn.button_up.connect(_on_jump_up)
	if swap_btn:
		swap_btn.pressed.connect(_on_swap_pressed)
	if reset_cam_btn:
		reset_cam_btn.pressed.connect(_on_reset_cam_pressed)


func _update_registered_zones() -> void:
	var sm = get_node_or_null("/root/SoundManager")
	if not sm:
		return
	sm.clear_mobile_zones()
	if not visible:
		return

	# Register joystick interactive area (left 45% of screen, bottom 60%)
	var vp_size = get_viewport_rect().size
	var joy_zone = Rect2(0, vp_size.y * 0.35, vp_size.x * 0.45, vp_size.y * 0.65)
	sm.register_mobile_zone(joy_zone)

	# Register action buttons zone
	if has_node("ActionButtons"):
		var ab = get_node("ActionButtons")
		if ab is Control:
			sm.register_mobile_zone(ab.get_global_rect())


func _input(event: InputEvent) -> void:
	if not visible or not is_inside_tree():
		return

	# Handle Touch on Joystick
	if event is InputEventScreenTouch:
		if event.pressed:
			var vp_size = get_viewport_rect().size
			# Allow touch initiation in bottom-left zone
			if joystick_touch_index == -1 and event.position.x < vp_size.x * 0.45 and event.position.y > vp_size.y * 0.35:
				joystick_touch_index = event.index
				if joystick_base:
					joystick_base.global_position = event.position - Vector2(JOYSTICK_MAX_RADIUS, JOYSTICK_MAX_RADIUS)
					joystick_center = event.position
				_process_joystick_input(event.position)
				get_viewport().set_input_as_handled()
		elif event.index == joystick_touch_index:
			_reset_joystick()
			get_viewport().set_input_as_handled()

	elif event is InputEventScreenDrag:
		if event.index == joystick_touch_index:
			_process_joystick_input(event.position)
			get_viewport().set_input_as_handled()


func _process_joystick_input(touch_pos: Vector2) -> void:
	var offset = touch_pos - joystick_center
	var dist = offset.length()

	if dist > JOYSTICK_MAX_RADIUS:
		offset = offset.normalized() * JOYSTICK_MAX_RADIUS

	if joystick_knob:
		joystick_knob.position = offset + Vector2(JOYSTICK_MAX_RADIUS - 25, JOYSTICK_MAX_RADIUS - 25)

	var norm = offset / JOYSTICK_MAX_RADIUS
	joystick_vector = norm

	# Drive directional actions
	var abs_x = abs(norm.x)
	var abs_y = abs(norm.y)

	if norm.x > JOYSTICK_DEADZONE:
		Input.action_press("ui_right", (abs_x - JOYSTICK_DEADZONE) / (1.0 - JOYSTICK_DEADZONE))
		Input.action_release("ui_left")
	elif norm.x < -JOYSTICK_DEADZONE:
		Input.action_press("ui_left", (abs_x - JOYSTICK_DEADZONE) / (1.0 - JOYSTICK_DEADZONE))
		Input.action_release("ui_right")
	else:
		Input.action_release("ui_left")
		Input.action_release("ui_right")

	if norm.y > JOYSTICK_DEADZONE:
		Input.action_press("ui_down", (abs_y - JOYSTICK_DEADZONE) / (1.0 - JOYSTICK_DEADZONE))
		Input.action_release("ui_up")
	elif norm.y < -JOYSTICK_DEADZONE:
		Input.action_press("ui_up", (abs_y - JOYSTICK_DEADZONE) / (1.0 - JOYSTICK_DEADZONE))
		Input.action_release("ui_down")
	else:
		Input.action_release("ui_up")
		Input.action_release("ui_down")


func _reset_joystick() -> void:
	joystick_touch_index = -1
	joystick_vector = Vector2.ZERO
	if joystick_knob:
		joystick_knob.position = Vector2(JOYSTICK_MAX_RADIUS - 25, JOYSTICK_MAX_RADIUS - 25)

	# Reset joystick base position to default corner
	if joystick_base:
		var vp_size = get_viewport_rect().size
		joystick_base.position = Vector2(50, vp_size.y - 190)
		joystick_center = joystick_base.global_position + Vector2(JOYSTICK_MAX_RADIUS, JOYSTICK_MAX_RADIUS)

	Input.action_release("ui_left")
	Input.action_release("ui_right")
	Input.action_release("ui_up")
	Input.action_release("ui_down")


# --- Button Handlers ---

func _on_attack_down() -> void:
	if not InputMap.has_action("slash"):
		InputMap.add_action("slash")
	Input.action_press("slash")
	if attack_btn:
		var tw = create_tween()
		tw.tween_property(attack_btn, "scale", Vector2(0.92, 0.92), 0.05)


func _on_attack_up() -> void:
	Input.action_release("slash")
	if attack_btn:
		var tw = create_tween()
		tw.tween_property(attack_btn, "scale", Vector2(1.0, 1.0), 0.05)


func _on_jump_down() -> void:
	Input.action_press("ui_accept")
	if jump_btn:
		var tw = create_tween()
		tw.tween_property(jump_btn, "scale", Vector2(0.92, 0.92), 0.05)


func _on_jump_up() -> void:
	Input.action_release("ui_accept")
	if jump_btn:
		var tw = create_tween()
		tw.tween_property(jump_btn, "scale", Vector2(1.0, 1.0), 0.05)


func _on_swap_pressed() -> void:
	var sm = get_node_or_null("/root/SoundManager")
	if sm:
		sm.play_ui_click()

	# Find local character and toggle equipped weapon
	var local_char = null
	for node in get_tree().get_nodes_in_group("player"):
		if node.has_method("is_multiplayer_authority"):
			if not multiplayer.has_multiplayer_peer() or node.is_multiplayer_authority():
				local_char = node
				break
	if not local_char:
		local_char = get_tree().get_first_node_in_group("player")

	if local_char and local_char.has_method("equip_weapon"):
		var cur = local_char.equipped_weapon if "equipped_weapon" in local_char else "hammer"
		var next_wep = "bat" if cur == "hammer" else "hammer"
		local_char.equip_weapon(next_wep)


func _on_reset_cam_pressed() -> void:
	var sm = get_node_or_null("/root/SoundManager")
	if sm:
		sm.play_ui_click()

	if reset_cam_btn:
		var tw = create_tween()
		tw.tween_property(reset_cam_btn, "scale", Vector2(0.92, 0.92), 0.05)
		tw.tween_property(reset_cam_btn, "scale", Vector2(1.0, 1.0), 0.05)

	# Find local character and reset its camera
	var local_char = null
	for node in get_tree().get_nodes_in_group("player"):
		if node.has_method("is_multiplayer_authority"):
			if not multiplayer.has_multiplayer_peer() or node.is_multiplayer_authority():
				local_char = node
				break
	if not local_char:
		local_char = get_tree().get_first_node_in_group("player")

	if local_char and local_char.has_node("camPivot"):
		var cam = local_char.get_node("camPivot")
		if cam.has_method("reset_camera"):
			cam.reset_camera()
	elif InputMap.has_action("camReset"):
		Input.action_press("camReset")
		Input.action_release("camReset")


