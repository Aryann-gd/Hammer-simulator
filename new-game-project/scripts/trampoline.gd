extends Node3D

## Interactive Lobby Trampoline Controller
## Launches any character that steps onto the bouncy canvas high into the air.

@export var bounce_velocity: float = 15.0


func _ready() -> void:
	var area = get_node_or_null("BounceArea")
	if area and area is Area3D:
		area.body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node) -> void:
	if body is CharacterBody3D:
		# Launch character upward
		body.velocity.y = bounce_velocity
		var sm = get_node_or_null("/root/SoundManager")
		if sm: sm.play_sfx("boing", 0.08)
		var gs = get_node_or_null("/root/GlobalScript")
		if gs and gs.has_method("request_floating_text"):
			gs.request_floating_text("BOING!", global_position + Vector3(0, 2.0, 0), Color(1.0, 0.9, 0.2))

