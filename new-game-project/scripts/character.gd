extends CharacterBody3D

@onready var animPlayer = $AnimationPlayer
@onready var armature = $Armature
@onready var walk = $walk

const SPEED = 3.0
const JUMP_VELOCITY = 4.5

@export var ROTATION_SPEED = 3.0   # Smooth rotation speed
var on_treadmill = false
var in_area := false   # Track whether the character is inside the Area3D


func _ready():
	animPlayer.play("idle")


func _physics_process(delta):
	# --- Animation Logic ---
	if on_treadmill:
		animPlayer.play("walk")
	elif in_area:
		animPlayer.play("slash")
	elif Input.is_action_pressed("ui_up") or Input.is_action_pressed("ui_down"):
		animPlayer.play("walk")
	else:
		animPlayer.play("idle")

	# --- Movement & Physics ---
	if not is_on_floor():
		velocity += get_gravity() * delta

	if Input.is_action_just_pressed("ui_accept") and is_on_floor():
		velocity.y = JUMP_VELOCITY

	var input_dir = -Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	var direction = (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()

	if direction:
		velocity.x = direction.x * SPEED
		velocity.z = direction.z * SPEED
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED)
		velocity.z = move_toward(velocity.z, 0, SPEED)

	move_and_slide()

	# --- Character-only button rotation ---
	# ui_left/ui_right rotate the CharacterBody3D only.
	# The camera pivot no longer copies this rotation automatically.
	if Input.is_action_pressed("ui_left"):
		rotation.y += deg_to_rad(90) * ROTATION_SPEED * delta
	elif Input.is_action_pressed("ui_right"):
		rotation.y -= deg_to_rad(90) * ROTATION_SPEED * delta


func _input(event):
	if Input.is_action_pressed("ui_up") or Input.is_action_pressed("ui_down") or on_treadmill == true:
		if walk.playing == false:
			walk.play()
	else:
		if walk.playing == true:
			walk.stop()


# --- Area Signals ---
func _on_area_3d_body_entered(body):
	if body == self:
		in_area = true


func _on_area_3d_body_exited(body):
	if body == self:
		in_area = false


func treadmill_enter(body):
	if body == self:
		on_treadmill = true
	



func treadmill_exit(body):
	if body == self:
		on_treadmill = false
