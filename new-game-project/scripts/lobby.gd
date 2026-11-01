extends Node3D

## Lobby Controller
## Manages dynamic player spawning for singleplayer and local multiplayer,
## assigning distinct spawn positions, authority, and spawner replication.

const CHARACTER_SCENE = preload("res://Scenes/character.tscn")

@onready var players_container: Node3D = $PlayersContainer
@onready var player_spawner: MultiplayerSpawner = $PlayerSpawner

const SPAWN_POINTS: Array[Vector3] = [
	Vector3(0.0, 0.85, 0.0),
	Vector3(-3.0, 0.85, 0.0),
	Vector3(3.0, 0.85, 0.0),
	Vector3(0.0, 0.85, 3.0),
	Vector3(-3.0, 0.85, 3.0),
	Vector3(3.0, 0.85, 3.0),
	Vector3(-4.5, 0.85, 1.5),
	Vector3(4.5, 0.85, 1.5)
]


func _ready() -> void:
	if not players_container:
		players_container = get_node_or_null("PlayersContainer")
	if not player_spawner:
		player_spawner = get_node_or_null("PlayerSpawner")

	var is_mp: bool = false
	if Engine.has_singleton("NetworkManager") or get_node_or_null("/root/NetworkManager"):
		is_mp = NetworkManager.is_multiplayer

	# Offline / Singleplayer mode: spawn local player directly
	if not is_mp:
		spawn_player(1, SPAWN_POINTS[0])
		return

	# Multiplayer mode: Host spawns players for all connected peers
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


func spawn_player(peer_id: int, spawn_pos: Vector3) -> void:
	if not players_container:
		return
	if players_container.has_node(str(peer_id)):
		return

	var player = CHARACTER_SCENE.instantiate()
	player.name = str(peer_id)
	player.position = spawn_pos
	# Set authority to this peer recursively before adding to tree
	player.set_multiplayer_authority(peer_id, true)
	# true forces readable node name matching str(peer_id) across all peers
	players_container.add_child(player, true)


func _on_peer_connected(id: int) -> void:
	var idx = players_container.get_child_count()
	var spawn_pos = SPAWN_POINTS[idx % SPAWN_POINTS.size()]
	spawn_player(id, spawn_pos)


func _on_peer_disconnected(id: int) -> void:
	if players_container and players_container.has_node(str(id)):
		var p_node = players_container.get_node(str(id))
		if is_instance_valid(p_node):
			p_node.queue_free()
