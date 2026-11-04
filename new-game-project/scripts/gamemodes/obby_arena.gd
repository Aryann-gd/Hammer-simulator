extends Node3D

## Obby Parkour Arena Controller
## Manages 5 progressive obstacle course stages, checkpoint detection,
## laser hazards, launch trampolines, void fall recovery, and the Summit Golden Trophy.

const CHARACTER_SCENE = preload("res://Scenes/character.tscn")

@onready var players_container: Node3D = $PlayersContainer
@onready var player_spawner: MultiplayerSpawner = $PlayerSpawner

# Checkpoint coordinates (Updated for extended 5-stage course)
const CHECKPOINT_POSITIONS: Array[Vector3] = [
	Vector3(0.0, 0.85, 0.0),      # Stage 1: Spawn
	Vector3(0.0, 0.85, -62.0),    # Stage 2: Balance Pipes
	Vector3(0.0, 0.85, -112.0),   # Stage 3: Laser Lava Bars
	Vector3(0.0, 0.85, -144.0),   # Stage 4: Super Trampoline Launch
	Vector3(0.0, 10.85, -192.0)   # Stage 5: Golden Summit
]

var player_checkpoints: Dictionary = {} # player_node -> Vector3


func _ready() -> void:
	if Engine.has_singleton("NetworkManager") or get_node_or_null("/root/NetworkManager"):
		NetworkManager.current_gamemode = NetworkManager.GameMode.OBBY

	var hud_node = get_node_or_null("HUD")
	if hud_node:
		var tc = hud_node.get_node_or_null("SafeMargin/TopCenter")
		if tc:
			tc.visible = false

	# Hook checkpoint area triggers
	_hook_checkpoints()
	_hook_hazards()
	_hook_trampolines()
	_hook_summit_trophy()

	var is_mp: bool = false
	if Engine.has_singleton("NetworkManager") or get_node_or_null("/root/NetworkManager"):
		is_mp = NetworkManager.is_multiplayer

	if not is_mp:
		spawn_player(1, CHECKPOINT_POSITIONS[0])
		return

	if multiplayer.is_server():
		multiplayer.peer_connected.connect(_on_peer_connected)
		multiplayer.peer_disconnected.connect(_on_peer_disconnected)

		var spawn_idx: int = 0
		if Engine.has_singleton("NetworkManager") or get_node_or_null("/root/NetworkManager"):
			for pid in NetworkManager.players:
				var offset = Vector3(float(spawn_idx) * 1.5 - 2.0, 0, 0)
				spawn_player(pid, CHECKPOINT_POSITIONS[0] + offset)
				spawn_idx += 1
		else:
			spawn_player(1, CHECKPOINT_POSITIONS[0])


func _physics_process(_delta: float) -> void:
	# Void fall check for all players
	for player in get_tree().get_nodes_in_group("player"):
		if is_instance_valid(player) and player is CharacterBody3D:
			if player.global_position.y < -5.0:
				respawn_at_checkpoint(player)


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

	player_checkpoints[player] = spawn_pos


func _on_peer_connected(id: int) -> void:
	var idx = players_container.get_child_count()
	var offset = Vector3(float(idx) * 1.5 - 2.0, 0, 0)
	spawn_player(id, CHECKPOINT_POSITIONS[0] + offset)


func _on_peer_disconnected(id: int) -> void:
	if players_container and players_container.has_node(str(id)):
		var p_node = players_container.get_node(str(id))
		if is_instance_valid(p_node):
			player_checkpoints.erase(p_node)
			p_node.queue_free()


# ==========================================
# Checkpoints & Respawn
# ==========================================

func _hook_checkpoints() -> void:
	for cp in get_tree().get_nodes_in_group("checkpoints"):
		if cp is Area3D:
			var stage_idx: int = cp.get_meta("stage_index", 0)
			cp.body_entered.connect(func(body):
				if body.is_in_group("player") or body.name == "character":
					_on_checkpoint_entered(body, stage_idx, cp)
			)


func _on_checkpoint_entered(player: Node, stage_idx: int, cp_node: Node3D) -> void:
	var target_cp = CHECKPOINT_POSITIONS[clamp(stage_idx, 0, CHECKPOINT_POSITIONS.size() - 1)]
	player_checkpoints[player] = target_cp
	if "respawn_checkpoint" in player:
		player.respawn_checkpoint = target_cp

	# Turn pad green
	var pad_mesh = cp_node.get_node_or_null("PadMesh")
	if pad_mesh and pad_mesh is CSGBox3D:
		var mat = StandardMaterial3D.new()
		mat.albedo_color = Color("#00E676")
		mat.emission_enabled = true
		mat.emission = Color("#00E676")
		mat.emission_energy_multiplier = 0.6
		pad_mesh.material_override = mat

	var gs = get_node_or_null("/root/GlobalScript")
	if gs:
		gs.request_floating_text("Checkpoint %d Reached!" % (stage_idx + 1), cp_node.global_position + Vector3(0, 2, 0), Color("#00E676"))


func respawn_at_checkpoint(player: CharacterBody3D) -> void:
	var cp_pos = player_checkpoints.get(player, CHECKPOINT_POSITIONS[0])
	if "respawn_checkpoint" in player and player.respawn_checkpoint != Vector3.ZERO:
		cp_pos = player.respawn_checkpoint

	if player.has_node("Hittable"):
		var h = player.get_node("Hittable")
		if h and h.has_method("respawn_player"):
			player.global_position = cp_pos
			player.velocity = Vector3.ZERO
			h.respawn_player("Obby Hazard/Void")
			return

	player.global_position = cp_pos
	player.velocity = Vector3.ZERO


# ==========================================
# Hazards (Lava / Laser Bars)
# ==========================================

func _hook_hazards() -> void:
	for hazard in get_tree().get_nodes_in_group("hazards"):
		if hazard is Area3D:
			hazard.body_entered.connect(func(body):
				if body.is_in_group("player") or body.name == "character":
					respawn_at_checkpoint(body)
			)


# ==========================================
# Trampoline / Bounce Pads
# ==========================================

func _hook_trampolines() -> void:
	for tramp in get_tree().get_nodes_in_group("trampolines"):
		if tramp is Area3D:
			tramp.body_entered.connect(func(body):
				if body is CharacterBody3D:
					# High arc super-launch forward across canyon to Stage 5
					body.velocity = Vector3(0, 19.5, -28.0)
					var gs = get_node_or_null("/root/GlobalScript")
					if gs:
						gs.request_floating_text("BOING!", tramp.global_position + Vector3(0, 1.5, 0), Color(1.0, 0.9, 0.2))
			)


# ==========================================
# Summit Golden Trophy
# ==========================================

func _hook_summit_trophy() -> void:
	var trophy_area = get_node_or_null("Summit/TrophyArea")
	if trophy_area and trophy_area is Area3D:
		trophy_area.body_entered.connect(func(body):
			if body.is_in_group("player") or body.name == "character":
				_on_summit_claimed(body)
		)


func _on_summit_claimed(player: Node) -> void:
	var sm = get_node_or_null("/root/SoundManager")
	if sm: sm.play_sfx("collect", 0.05)
	var gs = get_node_or_null("/root/GlobalScript")
	if gs:
		gs.add_coins(5000)
		gs.add_win(1)
		gs.request_floating_text("OBBY COMPLETED! +5,000 Coins & +1 Win!", Vector3(0, 11, -130), Color(1.0, 0.88, 0.15))

	# Return player to Stage 1 spawn after 1.5 seconds
	get_tree().create_timer(1.5).timeout.connect(func():
		if is_instance_valid(player) and player is CharacterBody3D:
			player_checkpoints[player] = CHECKPOINT_POSITIONS[0]
			player.global_position = CHECKPOINT_POSITIONS[0]
			player.velocity = Vector3.ZERO
	)

