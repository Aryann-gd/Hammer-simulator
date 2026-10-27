extends Node3D

@onready var springarm: SpringArm3D = $springarm
@onready var camera = $springarm/Camera3D
@onready var character = $".."   # Reference to your CharacterBody3D

# Zoom limits
const MIN_ZOOM: float = 1.2
const MAX_ZOOM: float = 8.5
const ZOOM_STEP: float = 0.5
var target_zoom: float = 3.5

# Rotation limits
const MIN_TILT = deg_to_rad(-45)
const MAX_TILT = deg_to_rad(45)

# Sensitivity
@export var ROTATION_SPEED = 0.01

@onready var initial_rotation = springarm.rotation

var last_touch_pos: Vector2 = Vector2.ZERO
var rotating: bool = false

# Independent camera yaw.
# This only changes when the camera is rotated by mouse/touch.
var camera_yaw: float = 0.0


func _ready():
	springarm.rotation.z = clamp(springarm.rotation.z, 0.0, 0.0)
	camera_yaw = global_rotation.y
	target_zoom = springarm.spring_length


func _input(event):
	# Lock/unlock mouse (PC)
	if Input.is_action_just_pressed("lock") and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

	if Input.is_action_just_pressed("unlock") and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	# Smooth Zoom (Mouse Wheel: Up = Zoom In, Down = Zoom Out)
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			target_zoom = clamp(target_zoom + ZOOM_STEP, MIN_ZOOM, MAX_ZOOM)
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP:
			target_zoom = clamp(target_zoom - ZOOM_STEP, MIN_ZOOM, MAX_ZOOM)
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_O or event.keycode == KEY_BRACKETRIGHT:
			target_zoom = clamp(target_zoom + ZOOM_STEP, MIN_ZOOM, MAX_ZOOM)
		elif event.keycode == KEY_I or event.keycode == KEY_BRACKETLEFT:
			target_zoom = clamp(target_zoom - ZOOM_STEP, MIN_ZOOM, MAX_ZOOM)

	# Touch swipe start (Mobile rotation)
	if event is InputEventScreenTouch and event.pressed:
		last_touch_pos = event.position
		rotating = true
	elif event is InputEventScreenTouch and not event.pressed:
		rotating = false

	# Touch swipe motion (Mobile rotation)
	if event is InputEventScreenDrag and rotating:
		var touch_delta = event.position - last_touch_pos
		last_touch_pos = event.position

		# Horizontal swipe rotates only the camera yaw.
		camera_yaw -= touch_delta.x * ROTATION_SPEED
		_apply_camera_yaw()

		# Vertical swipe → tilt springarm (pitch)
		springarm.rotate_x(-touch_delta.y * ROTATION_SPEED)
		springarm.rotation.x = clamp(springarm.rotation.x, MIN_TILT, MAX_TILT)

	# Mouse motion rotation (PC only when captured)
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and event is InputEventMouseMotion:
		camera_yaw -= event.relative.x * ROTATION_SPEED
		_apply_camera_yaw()

		springarm.rotate_x(-event.relative.y * ROTATION_SPEED)
		springarm.rotation.x = clamp(springarm.rotation.x, MIN_TILT, MAX_TILT)

	if Input.is_action_just_pressed("camReset"):
		springarm.rotation = initial_rotation


func _process(delta):
	# Smoothly interpolate zoom
	springarm.spring_length = lerp(springarm.spring_length, target_zoom, clamp(10.0 * delta, 0.0, 1.0))

	# Keep the camera yaw independent from character rotation.
	# Character button rotation can rotate the CharacterBody3D
	# without forcing the camera to rotate.
	_apply_camera_yaw()


func _apply_camera_yaw() -> void:
	var gr := global_rotation
	gr.y = camera_yaw
	global_rotation = gr
