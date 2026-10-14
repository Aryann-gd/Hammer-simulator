extends Node3D

## Win Zone Trophy Area
## Placed at the end of the wall corridor.
## When the player touches the zone, it awards a Win (+1 Win and +5,000 Coins),
## plays celebratory sounds/particles, teleports the player back to the lobby,
## and triggers a complete wall respawn.

@export var win_coins_reward: int = 5000
@export var lobby_teleport_pos: Vector3 = Vector3(0.0, 0.85, 0.0)

@onready var area: Area3D = $Area3D
@onready var trophy_model: Node3D = $TrophyModel
@onready var win_sound: AudioStreamPlayer3D = $WinSound
@onready var particles: CPUParticles3D = $CPUParticles3D

var is_collecting: bool = false


func _ready() -> void:
	if area:
		area.body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	# Gentle slow rotation & floating animation
	if trophy_model:
		trophy_model.rotate_y(1.5 * delta)
		trophy_model.position.y = 1.0 + sin(Time.get_ticks_msec() * 0.003) * 0.15


func _on_body_entered(body: Node) -> void:
	if is_collecting:
		return

	if body.is_in_group("player") or body.name == "character":
		is_collecting = true
		_collect_win(body)


func _collect_win(player: Node) -> void:
	# Play win fanfare audio
	if win_sound:
		win_sound.play()

	# Award stats
	GlobalScript.add_win()
	GlobalScript.add_coins(win_coins_reward)

	# Floating celebratory announcement
	GlobalScript.request_floating_text(
		"🏆 +1 WIN! (+%d Coins!) 🏆" % win_coins_reward,
		global_position + Vector3(0, 3.5, 0),
		Color(1.0, 0.88, 0.1)
	)

	# Particle burst
	if particles:
		particles.emitting = true

	# Short pause so player feels the victory chime, then teleport & reset walls
	await get_tree().create_timer(0.45).timeout

	if is_instance_valid(player) and player is CharacterBody3D:
		player.global_position = lobby_teleport_pos
		player.velocity = Vector3.ZERO

	# Reset all walls now that player completed the corridor
	var wall_mgr = get_tree().root.find_child("WallManager", true, false)
	if wall_mgr and wall_mgr.has_method("respawn_all_walls"):
		wall_mgr.respawn_all_walls()

	await get_tree().create_timer(1.5).timeout
	is_collecting = false
