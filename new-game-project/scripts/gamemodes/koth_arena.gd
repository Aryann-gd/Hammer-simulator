extends Node3D

## King of the Hill Arena Controller
## Manages high-altitude sumo battle arena, central capture Hill zone,
## singleplayer AI bot matchmaking, and round scoring (first to 50 points).

const CHARACTER_SCENE = preload("res://Scenes/character.tscn")
const BOT_SCENE = preload("res://Scenes/koth_bot.tscn")

@onready var players_container: Node3D = $PlayersContainer
@onready var player_spawner: MultiplayerSpawner = $PlayerSpawner
@onready var bots_container: Node3D = $BotsContainer

@onready var hill_area: Area3D = $Hill/HillArea
@onready var hill_title_label: Label3D = $Hill/TitleLabel
@onready var hill_status_label: Label3D = $Hill/StatusLabel
@onready var hill_ring: CSGCylinder3D = $Hill/RingMesh

var hill_scores: Dictionary = {} # competitor_node -> int
var current_king: Node = null
var score_timer: float = 0.0

const TARGET_WIN_POINTS: int = 50

const SPAWN_POINTS: Array[Vector3] = [
	Vector3(0.0, 0.85, 12.5),
	Vector3(12.5, 0.85, 0.0),
	Vector3(0.0, 0.85, -12.5),
	Vector3(-12.5, 0.85, 0.0),
	Vector3(8.8, 0.85, 8.8),
	Vector3(-8.8, 0.85, 8.8),
	Vector3(8.8, 0.85, -8.8),
	Vector3(-8.8, 0.85, -8.8)
]

const BOT_CONFIGS = [
	{"name": "Bot Bacon", "color": Color("#38BDF8")},
	{"name": "Bot Noob", "color": Color("#4ADE80")},
	{"name": "Bot Guest", "color": Color("#F43F5E")}
]


func _ready() -> void:
	if Engine.has_singleton("NetworkManager") or get_node_or_null("/root/NetworkManager"):
		NetworkManager.current_gamemode = NetworkManager.GameMode.KING_OF_THE_HILL

	var hud_node = get_node_or_null("HUD")
	if hud_node:
		var tc = hud_node.get_node_or_null("SafeMargin/TopCenter")
		if tc:
			tc.visible = false

	var is_mp: bool = false
	if Engine.has_singleton("NetworkManager") or get_node_or_null("/root/NetworkManager"):
		is_mp = NetworkManager.is_multiplayer

	if not is_mp:
		# Singleplayer: spawn local player + 3 AI bots!
		spawn_player(1, SPAWN_POINTS[0])
		_spawn_singleplayer_bots()
		return

	# Multiplayer: Host spawns connected peers
	if multiplayer.is_server():
		multiplayer.peer_connected.connect(_on_peer_connected)
		multiplayer.peer_disconnected.connect(_on_peer_disconnected)

		var spawn_idx: int = 0
		if Engine.has_singleton("NetworkManager") or get_node_or_null("/root/NetworkManager"):
			for pid in NetworkManager.players:
				var pos = SPAWN_POINTS[spawn_idx % SPAWN_POINTS.size()]
				spawn_player(pid, pos)
				spawn_idx += 1
		else:
			spawn_player(1, SPAWN_POINTS[0])


func _process(delta: float) -> void:
	# Gentle rotating pulse for glowing hill ring
	if hill_ring:
		hill_ring.rotate_y(delta * 0.4)

	# 1-second scoring ticker for whoever occupies the hill
	score_timer += delta
	if score_timer >= 1.0:
		score_timer = 0.0
		_tick_hill_score()


func spawn_player(peer_id: int, spawn_pos: Vector3) -> void:
	if not players_container or players_container.has_node(str(peer_id)):
		return

	var player = CHARACTER_SCENE.instantiate()
	player.name = str(peer_id)
	player.position = spawn_pos
	if "respawn_checkpoint" in player:
		player.respawn_checkpoint = spawn_pos
	player.set_multiplayer_authority(peer_id, true)
	players_container.add_child(player, true)

	# Auto-equip Baseball Bat for King of the Hill!
	if "equipped_weapon" in player:
		player.equipped_weapon = "bat"


func _spawn_singleplayer_bots() -> void:
	if not bots_container:
		return

	var bot_spawn_indices = [2, 4, 6]
	for i in range(BOT_CONFIGS.size()):
		var b_cfg = BOT_CONFIGS[i]
		var bot = BOT_SCENE.instantiate()
		bot.bot_name = b_cfg["name"]
		bot.bot_color = b_cfg["color"]
		var spawn_pos = SPAWN_POINTS[bot_spawn_indices[i] % SPAWN_POINTS.size()]
		bot.position = spawn_pos
		bots_container.add_child(bot)


func _on_peer_connected(id: int) -> void:
	var idx = players_container.get_child_count()
	var spawn_pos = SPAWN_POINTS[idx % SPAWN_POINTS.size()]
	spawn_player(id, spawn_pos)


func _on_peer_disconnected(id: int) -> void:
	if players_container and players_container.has_node(str(id)):
		var p_node = players_container.get_node(str(id))
		if is_instance_valid(p_node):
			p_node.queue_free()


func _tick_hill_score() -> void:
	if not hill_area:
		return

	var bodies = hill_area.get_overlapping_bodies()
	var occupants: Array[Node] = []
	for b in bodies:
		if b.is_in_group("player") or b.is_in_group("koth_competitors") or b.name == "character":
			if is_instance_valid(b) and b is CharacterBody3D and b.global_position.y >= 2.0:
				occupants.append(b)

	if occupants.is_empty():
		current_king = null
		if hill_status_label:
			hill_status_label.text = "Hill is Contested / Empty"
			hill_status_label.modulate = Color(0.8, 0.8, 0.8)
		return

	# If exactly one occupant or uncontested
	var occupant = occupants[0]
	current_king = occupant

	if not hill_scores.has(occupant):
		hill_scores[occupant] = 0
	hill_scores[occupant] += 1
	var score = hill_scores[occupant]

	# Competitor name
	var comp_name = "Player"
	if "bot_name" in occupant:
		comp_name = occupant.bot_name
	elif Engine.has_singleton("NetworkManager") or get_node_or_null("/root/NetworkManager"):
		comp_name = NetworkManager.player_name

	if hill_status_label:
		hill_status_label.text = "%s is King! (%d / %d Points)" % [comp_name, score, TARGET_WIN_POINTS]
		hill_status_label.modulate = Color(1.0, 0.88, 0.15)

	# Award cash rewards if local player
	var gs = get_node_or_null("/root/GlobalScript")
	if occupant.is_in_group("player") and gs:
		gs.add_coins(20)
		gs.request_floating_text("+1 Point ($20)", occupant.global_position + Vector3(0, 2.8, 0), Color(1.0, 0.85, 0.1))

	# Check Round Win
	if score >= TARGET_WIN_POINTS:
		_on_round_won(occupant, comp_name)


func _on_round_won(winner: Node, comp_name: String) -> void:
	var sm = get_node_or_null("/root/SoundManager")
	if sm: sm.play_sfx("collect", 0.05)
	var gs = get_node_or_null("/root/GlobalScript")
	if gs:
		var win_banner = "%s WON KING OF THE HILL! (+3,000 Coins)" % comp_name
		gs.request_floating_text(win_banner, Vector3(0, 5, 0), Color(1.0, 0.85, 0.1))
		if winner.is_in_group("player"):
			gs.add_coins(3000)
			gs.add_win(1)

	# Reset round points
	hill_scores.clear()
	current_king = null
	if hill_status_label:
		hill_status_label.text = "Round Reset! Claim the Hill!"

