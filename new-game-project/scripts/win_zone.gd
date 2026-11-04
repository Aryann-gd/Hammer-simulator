@tool
extends Node3D

## Win Zone Trophy Area
## Placed after each wall in the corridor.
## When the player touches the zone, it awards Wins and Coins scaled to that wall tier,
## plays celebratory sounds/particles, teleports the player back to the lobby,
## and triggers a complete wall respawn.

@export var tier_index: int = 0:
	set(val):
		tier_index = val
		_update_label()

@export var wins_reward: int = 1:
	set(val):
		wins_reward = val
		_update_label()

@export var win_coins_reward: int = 50:
	set(val):
		win_coins_reward = val
		_update_label()

@export var lobby_teleport_pos: Vector3 = Vector3(0.0, 0.85, 0.0)

@onready var area: Area3D = get_node_or_null("Area3D")
@onready var trophy_model: Node3D = get_node_or_null("TrophyModel")
@onready var label: Label3D = get_node_or_null("Label3D")
@onready var particles: CPUParticles3D = get_node_or_null("CPUParticles3D")

var is_collecting: bool = false


func _ready() -> void:
	if label:
		label.no_depth_test = false
		label.visibility_range_end = 24.0
		label.visibility_range_end_margin = 4.0
		label.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		if "roblox_font" in GlobalScript and GlobalScript.roblox_font:
			label.font = GlobalScript.roblox_font

	_update_label()
	if Engine.is_editor_hint():
		return
	if area:
		area.body_entered.connect(_on_body_entered)


func setup(p_tier: int, p_wins: int, p_coins: int) -> void:
	tier_index = p_tier
	wins_reward = p_wins
	win_coins_reward = p_coins
	_update_label()


func _update_label() -> void:
	if not label:
		label = get_node_or_null("Label3D")
	if label:
		if "roblox_font" in GlobalScript and GlobalScript.roblox_font:
			label.font = GlobalScript.roblox_font
		elif ResourceLoader.exists("res://assets/fonts/LilitaOne-Regular.ttf"):
			label.font = load("res://assets/fonts/LilitaOne-Regular.ttf")
		label.text = "WIN ZONE #%d\n+%d Win%s & +%s Coins\nStep to Claim & Return" % [
			tier_index + 1,
			wins_reward,
			"s" if wins_reward > 1 else "",
			_format_number(win_coins_reward)
		]


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	# Gentle slow rotation & floating animation
	if trophy_model:
		trophy_model.rotate_y(1.5 * delta)
		trophy_model.position.y = 1.0 + sin(Time.get_ticks_msec() * 0.003) * 0.15


func _on_body_entered(body: Node) -> void:
	if is_collecting:
		return

	if body.is_in_group("player") or body.name == "character":
		# In multiplayer, only the local player's character triggers local win rewards and resets
		if body.has_method("is_multiplayer_authority"):
			if multiplayer.has_multiplayer_peer() and not body.is_multiplayer_authority():
				return
		is_collecting = true
		_collect_win(body)


func _collect_win(player: Node) -> void:
	# Award stats
	GlobalScript.add_win(wins_reward)
	GlobalScript.add_coins(win_coins_reward)

	var sm = get_node_or_null("/root/SoundManager")
	if sm: sm.play_sfx("collect", 0.05)

	# Floating celebratory announcement
	var win_txt = "+%d WIN%s! (+%s Coins)" % [
		wins_reward,
		"S" if wins_reward > 1 else "",
		_format_number(win_coins_reward)
	]
	GlobalScript.request_floating_text(
		win_txt,
		global_position + Vector3(0, 3.5, 0),
		Color(1.0, 0.88, 0.1)
	)

	# Particle effects disabled from trophies per user request

	# Short pause so player feels the victory chime, then teleport & reset walls
	await get_tree().create_timer(0.45).timeout

	if is_instance_valid(player) and player is CharacterBody3D:
		player.global_position = lobby_teleport_pos
		player.velocity = Vector3.ZERO

	# Reset all walls
	GlobalScript.respawn_all_walls()

	await get_tree().create_timer(1.5).timeout
	is_collecting = false


func _format_number(n: int) -> String:
	if n >= 1000000:
		return "%.1fM" % (float(n) / 1000000.0)
	elif n >= 1000:
		return "%.1fK" % (float(n) / 1000.0)
	return str(n)
