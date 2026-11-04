extends Node

## NetworkManager Autoload Singleton
## Manages multiplayer peer connection, host/join flows, player lobby rosters,
## skin/name customization persistence, duplicate name rejection, and scene transitions.

signal player_info_updated(name: String, color: Color)
signal lobby_updated(players: Dictionary)
signal connection_failed(reason: String)
signal player_rejected(reason: String)
signal game_started()
signal player_stats_updated(peer_id: int, strength: int, coins: int, rebirths: int)
signal player_left_announced(player_name: String)
signal host_left_game(message: String)
signal gamemode_changed(mode: int)

enum GameMode {
	WALL_BREAKER,
	KING_OF_THE_HILL,
	OBBY
}

const GAMEMODE_NAMES = {
	GameMode.WALL_BREAKER: "Wall Breaker (Classic)",
	GameMode.KING_OF_THE_HILL: "King of the Hill",
	GameMode.OBBY: "Parkour Obby"
}

const GAMEMODE_SCENES = {
	GameMode.WALL_BREAKER: "res://Scenes/lobby.tscn",
	GameMode.KING_OF_THE_HILL: "res://Scenes/koth_arena.tscn",
	GameMode.OBBY: "res://Scenes/obby_arena.tscn"
}

var current_gamemode: int = GameMode.WALL_BREAKER

var player_name: String = "Robloxian"
var player_skin_color: Color = Color(0.96, 0.80, 0.18, 1.0) # Classic Roblox yellow

var is_multiplayer: bool = false
var is_host: bool = false
var players: Dictionary = {} # peer_id (int) -> { "name": String, "color": Color, "is_host": bool, "strength": int, "coins": int, "rebirths": int }

const DEFAULT_PORT: int = 7777
var peer: ENetMultiplayerPeer = null


func _ready() -> void:
	# Generate a default unique name if not set
	randomize()
	if player_name == "Robloxian":
		player_name = "Robloxian_%03d" % (randi() % 900 + 100)

	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)


func set_local_player(p_name: String, p_color: Color) -> void:
	var trimmed = p_name.strip_edges()
	if not trimmed.is_empty():
		player_name = trimmed
	player_skin_color = p_color

	if is_multiplayer and is_host and players.has(1):
		players[1]["name"] = player_name
		players[1]["color"] = player_skin_color
		rpc_sync_players.rpc(players)
		lobby_updated.emit(players)

	player_info_updated.emit(player_name, player_skin_color)


func _get_local_stats() -> Dictionary:
	# Singleplayer save data is completely hidden from multiplayer modes
	if not is_multiplayer:
		return {"strength": 0, "coins": 0, "rebirths": 0}
	var gs = get_node_or_null("/root/GlobalScript")
	return {
		"strength": gs.strength if (gs and "strength" in gs) else 0,
		"coins": gs.coins if (gs and "coins" in gs) else 0,
		"rebirths": gs.rebirths if (gs and "rebirths" in gs) else 0
	}


func set_gamemode(mode: int) -> void:
	current_gamemode = mode
	gamemode_changed.emit(mode)
	if is_multiplayer and is_host:
		rpc_set_gamemode.rpc(mode)


@rpc("authority", "call_local", "reliable")
func rpc_set_gamemode(mode: int) -> void:
	current_gamemode = mode
	gamemode_changed.emit(mode)


func start_singleplayer(mode: int = GameMode.WALL_BREAKER) -> void:
	leave_lobby()
	is_multiplayer = false
	is_host = true
	current_gamemode = mode

	# Load persistent singleplayer progression data
	var gs = get_node_or_null("/root/GlobalScript")
	if gs and gs.has_method("load_singleplayer_data"):
		gs.load_singleplayer_data()

	var stats = {
		"strength": gs.strength if (gs and "strength" in gs) else 0,
		"coins": gs.coins if (gs and "coins" in gs) else 0,
		"rebirths": gs.rebirths if (gs and "rebirths" in gs) else 0
	}
	players = {
		1: {
			"name": player_name,
			"color": player_skin_color,
			"is_host": true,
			"strength": stats["strength"],
			"coins": stats["coins"],
			"rebirths": stats["rebirths"]
		}
	}
	var scene_path = GAMEMODE_SCENES.get(mode, "res://Scenes/lobby.tscn")
	get_tree().change_scene_to_file(scene_path)


func create_host_room(port: int = DEFAULT_PORT) -> Error:
	leave_lobby()

	# Save any singleplayer progress before entering multiplayer, then reset match stats
	var gs = get_node_or_null("/root/GlobalScript")
	if gs and gs.has_method("save_singleplayer_data"):
		gs.save_singleplayer_data()
	if gs and gs.has_method("reset_multiplayer_match_stats"):
		gs.reset_multiplayer_match_stats()

	peer = ENetMultiplayerPeer.new()
	var err = peer.create_server(port, 8)
	if err != OK:
		if gs and gs.has_method("load_singleplayer_data"):
			gs.load_singleplayer_data()
		return err

	multiplayer.multiplayer_peer = peer
	is_multiplayer = true
	is_host = true
	var stats = _get_local_stats()
	players = {
		1: {
			"name": player_name,
			"color": player_skin_color,
			"is_host": true,
			"strength": stats["strength"],
			"coins": stats["coins"],
			"rebirths": stats["rebirths"]
		}
	}
	lobby_updated.emit(players)
	return OK


func join_room(ip: String = "127.0.0.1", port: int = DEFAULT_PORT) -> Error:
	leave_lobby()

	# Save singleplayer progress and reset match stats for clean multiplayer match
	var gs = get_node_or_null("/root/GlobalScript")
	if gs and gs.has_method("save_singleplayer_data"):
		gs.save_singleplayer_data()
	if gs and gs.has_method("reset_multiplayer_match_stats"):
		gs.reset_multiplayer_match_stats()

	var target_ip = ip.strip_edges()
	if target_ip.is_empty():
		target_ip = "127.0.0.1"

	peer = ENetMultiplayerPeer.new()
	var err = peer.create_client(target_ip, port)
	if err != OK:
		if gs and gs.has_method("load_singleplayer_data"):
			gs.load_singleplayer_data()
		return err

	multiplayer.multiplayer_peer = peer
	is_multiplayer = true
	is_host = false
	return OK


func leave_lobby() -> void:
	var was_mp = is_multiplayer
	if multiplayer.multiplayer_peer:
		multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = null
	peer = null
	players.clear()
	is_multiplayer = false

	# Restore singleplayer save data when leaving multiplayer
	if was_mp:
		var gs = get_node_or_null("/root/GlobalScript")
		if gs and gs.has_method("load_singleplayer_data"):
			gs.load_singleplayer_data()
	is_multiplayer = false
	is_host = false


func start_game_as_host() -> void:
	if not is_host:
		return
	rpc_start_game.rpc(current_gamemode)


# ==========================================
# Stats Sync & Quit Systems
# ==========================================

func update_my_stats(p_strength: int, p_coins: int, p_rebirths: int) -> void:
	var my_id = multiplayer.get_unique_id() if (multiplayer and multiplayer.has_multiplayer_peer()) else 1
	if not players.has(my_id):
		players[my_id] = {
			"name": player_name,
			"color": player_skin_color,
			"is_host": is_host,
			"strength": p_strength,
			"coins": p_coins,
			"rebirths": p_rebirths
		}
	else:
		players[my_id]["strength"] = p_strength
		players[my_id]["coins"] = p_coins
		players[my_id]["rebirths"] = p_rebirths

	player_stats_updated.emit(my_id, p_strength, p_coins, p_rebirths)

	if is_multiplayer and multiplayer and multiplayer.has_multiplayer_peer():
		rpc_sync_player_stats.rpc(my_id, p_strength, p_coins, p_rebirths)


@rpc("any_peer", "unreliable_ordered")
func rpc_sync_player_stats(peer_id: int, p_strength: int, p_coins: int, p_rebirths: int) -> void:
	if not players.has(peer_id):
		players[peer_id] = {
			"name": "Player_%d" % peer_id,
			"color": Color.WHITE,
			"is_host": (peer_id == 1),
			"strength": p_strength,
			"coins": p_coins,
			"rebirths": p_rebirths
		}
	else:
		players[peer_id]["strength"] = p_strength
		players[peer_id]["coins"] = p_coins
		players[peer_id]["rebirths"] = p_rebirths
	player_stats_updated.emit(peer_id, p_strength, p_coins, p_rebirths)

	# If server received stats from a client, relay to all other clients!
	if multiplayer.is_server():
		for id in multiplayer.get_peers():
			if id != peer_id:
				rpc_sync_player_stats.rpc_id(id, peer_id, p_strength, p_coins, p_rebirths)


func quit_to_main_menu() -> void:
	if not is_multiplayer:
		leave_lobby()
		get_tree().change_scene_to_file("res://Scenes/main_menu.tscn")
		return

	if is_host:
		# Host leaving ends the match for all connected peers
		rpc_host_left_match.rpc()
		get_tree().create_timer(0.12).timeout.connect(func():
			leave_lobby()
			get_tree().change_scene_to_file("res://Scenes/main_menu.tscn")
		)
	else:
		# Client leaving announces to other peers and returns to main menu
		rpc_announce_player_left.rpc(player_name)
		get_tree().create_timer(0.12).timeout.connect(func():
			leave_lobby()
			get_tree().change_scene_to_file("res://Scenes/main_menu.tscn")
		)


@rpc("authority", "call_local", "reliable")
func rpc_host_left_match() -> void:
	if not is_host:
		host_left_game.emit("The host has left the game.")


@rpc("any_peer", "call_local", "reliable")
func rpc_announce_player_left(p_name: String) -> void:
	var sender_id = multiplayer.get_remote_sender_id()
	if sender_id > 0 and players.has(sender_id):
		players.erase(sender_id)
		lobby_updated.emit(players)
	player_left_announced.emit(p_name)

	if multiplayer.is_server():
		for id in multiplayer.get_peers():
			if id != sender_id:
				rpc_client_left_relay.rpc_id(id, p_name)
		rpc_sync_players.rpc(players)


@rpc("authority", "reliable")
func rpc_client_left_relay(p_name: String) -> void:
	player_left_announced.emit(p_name)


# ==========================================
# RPCs
# ==========================================

@rpc("any_peer", "reliable")
func rpc_register_player(p_name: String, p_color: Color, p_strength: int = 0, p_coins: int = 0, p_rebirths: int = 0) -> void:
	if not multiplayer.is_server():
		return

	var sender_id = multiplayer.get_remote_sender_id()
	var clean_name = p_name.strip_edges()
	if clean_name.is_empty():
		clean_name = "Player_%d" % sender_id

	# Duplicate name check (case-insensitive)
	var lower_name = clean_name.to_lower()
	for pid in players:
		if players[pid]["name"].strip_edges().to_lower() == lower_name:
			# Reject player with duplicate name
			rpc_player_rejected.rpc_id(sender_id, "Name '%s' is already in use by another player! Please choose a different name." % clean_name)
			get_tree().create_timer(1.0).timeout.connect(func():
				if peer and multiplayer.get_peers().has(sender_id):
					peer.disconnect_peer(sender_id)
			)
			return

	# Unique name accepted with stats
	players[sender_id] = {
		"name": clean_name,
		"color": p_color,
		"is_host": false,
		"strength": p_strength,
		"coins": p_coins,
		"rebirths": p_rebirths
	}

	rpc_sync_players.rpc(players)
	lobby_updated.emit(players)


@rpc("authority", "reliable")
func rpc_player_rejected(reason: String) -> void:
	player_rejected.emit(reason)
	leave_lobby()


@rpc("authority", "reliable")
func rpc_sync_players(synced_players: Dictionary) -> void:
	players = synced_players
	lobby_updated.emit(players)


@rpc("authority", "call_local", "reliable")
func rpc_start_game(mode: int = -1) -> void:
	if mode >= 0:
		current_gamemode = mode
	game_started.emit()
	var scene_path = GAMEMODE_SCENES.get(current_gamemode, "res://Scenes/lobby.tscn")
	get_tree().change_scene_to_file(scene_path)


# ==========================================
# Network Signal Handlers
# ==========================================

func _on_peer_connected(id: int) -> void:
	if multiplayer.is_server():
		rpc_set_gamemode.rpc_id(id, current_gamemode)


func _on_peer_disconnected(id: int) -> void:
	if players.has(id):
		var p_name = players[id].get("name", "Player_%d" % id)
		players.erase(id)
		player_left_announced.emit(p_name)
		if multiplayer.is_server():
			for peer_id in multiplayer.get_peers():
				if peer_id != id:
					rpc_client_left_relay.rpc_id(peer_id, p_name)
			rpc_sync_players.rpc(players)
		lobby_updated.emit(players)


func _on_connected_to_server() -> void:
	var stats = _get_local_stats()
	rpc_register_player.rpc_id(1, player_name, player_skin_color, stats["strength"], stats["coins"], stats["rebirths"])


func _on_connection_failed() -> void:
	connection_failed.emit("Failed to connect to host. Check IP and Port.")
	leave_lobby()


func _on_server_disconnected() -> void:
	host_left_game.emit("The host has left the game.")
	leave_lobby()

