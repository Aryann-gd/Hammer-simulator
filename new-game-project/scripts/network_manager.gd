extends Node

## NetworkManager Autoload Singleton
## Manages multiplayer peer connection, host/join flows, player lobby rosters,
## skin/name customization persistence, duplicate name rejection, and scene transitions.

signal player_info_updated(name: String, color: Color)
signal lobby_updated(players: Dictionary)
signal connection_failed(reason: String)
signal player_rejected(reason: String)
signal game_started()

var player_name: String = "Robloxian"
var player_skin_color: Color = Color(0.96, 0.80, 0.18, 1.0) # Classic Roblox yellow

var is_multiplayer: bool = false
var is_host: bool = false
var players: Dictionary = {} # peer_id (int) -> { "name": String, "color": Color, "is_host": bool }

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


func start_singleplayer() -> void:
	leave_lobby()
	is_multiplayer = false
	is_host = true
	players = {
		1: {
			"name": player_name,
			"color": player_skin_color,
			"is_host": true
		}
	}
	get_tree().change_scene_to_file("res://Scenes/lobby.tscn")


func create_host_room(port: int = DEFAULT_PORT) -> Error:
	leave_lobby()
	peer = ENetMultiplayerPeer.new()
	var err = peer.create_server(port, 8)
	if err != OK:
		return err

	multiplayer.multiplayer_peer = peer
	is_multiplayer = true
	is_host = true
	players = {
		1: {
			"name": player_name,
			"color": player_skin_color,
			"is_host": true
		}
	}
	lobby_updated.emit(players)
	return OK


func join_room(ip: String = "127.0.0.1", port: int = DEFAULT_PORT) -> Error:
	leave_lobby()
	var target_ip = ip.strip_edges()
	if target_ip.is_empty():
		target_ip = "127.0.0.1"

	peer = ENetMultiplayerPeer.new()
	var err = peer.create_client(target_ip, port)
	if err != OK:
		return err

	multiplayer.multiplayer_peer = peer
	is_multiplayer = true
	is_host = false
	return OK


func leave_lobby() -> void:
	if multiplayer.multiplayer_peer:
		multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = null
	peer = null
	players.clear()
	is_multiplayer = false
	is_host = false


func start_game_as_host() -> void:
	if not is_host:
		return
	rpc_start_game.rpc()


# ==========================================
# RPCs
# ==========================================

@rpc("any_peer", "reliable")
func rpc_register_player(p_name: String, p_color: Color) -> void:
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

	# Unique name accepted
	players[sender_id] = {
		"name": clean_name,
		"color": p_color,
		"is_host": false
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
func rpc_start_game() -> void:
	game_started.emit()
	get_tree().change_scene_to_file("res://Scenes/lobby.tscn")


# ==========================================
# Network Signal Handlers
# ==========================================

func _on_peer_connected(_id: int) -> void:
	# Host waits for incoming rpc_register_player
	pass


func _on_peer_disconnected(id: int) -> void:
	if multiplayer.is_server():
		if players.has(id):
			players.erase(id)
			rpc_sync_players.rpc(players)
			lobby_updated.emit(players)


func _on_connected_to_server() -> void:
	rpc_register_player.rpc_id(1, player_name, player_skin_color)


func _on_connection_failed() -> void:
	connection_failed.emit("Failed to connect to host. Check IP and Port.")
	leave_lobby()


func _on_server_disconnected() -> void:
	connection_failed.emit("Host closed the room.")
	leave_lobby()

