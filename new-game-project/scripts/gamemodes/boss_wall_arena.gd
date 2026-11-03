extends Node3D

## World Boss Wall Arena Controller
## Manages dynamic player spawning, multiplayer synchronization,
## the giant World Boss Wall with synchronized HP, hit reactions, rewards, and respawn cycle.

const CHARACTER_SCENE = preload("res://Scenes/character.tscn")

@onready var players_container: Node3D = $PlayersContainer
@onready var player_spawner: MultiplayerSpawner = $PlayerSpawner

# Boss Wall References
@onready var boss_wall_mesh: CSGBox3D = $BossWall/WallMesh
@onready var boss_col: CollisionShape3D = $BossWall/CollisionShape3D
@onready var boss_hp_bar_fill: MeshInstance3D = $BossWall/HealthBar/HPFillMesh
@onready var boss_hp_label: Label3D = $BossWall/HealthBar/HPLabel
@onready var boss_title_label: Label3D = $BossWall/HealthBar/TitleLabel
@onready var boss_particles: CPUParticles3D = $BossWall/BreakParticles
@onready var respawn_label: Label3D = $BossWall/RespawnLabel

const MAX_BOSS_HP: int = 5000
var current_boss_hp: int = 5000
var is_boss_alive: bool = true
var respawn_countdown: float = -1.0

const SPAWN_POINTS: Array[Vector3] = [
	Vector3(0.0, 0.85, 14.0),
	Vector3(-4.0, 0.85, 14.0),
	Vector3(4.0, 0.85, 14.0),
	Vector3(-8.0, 0.85, 14.0),
	Vector3(8.0, 0.85, 14.0),
	Vector3(-12.0, 0.85, 14.0),
	Vector3(12.0, 0.85, 14.0),
	Vector3(0.0, 0.85, 18.0)
]


func _ready() -> void:
	_update_boss_hp_display()
	if respawn_label:
		respawn_label.visible = false

	# Setup multiplayer / singleplayer spawning
	var is_mp: bool = false
	if Engine.has_singleton("NetworkManager") or get_node_or_null("/root/NetworkManager"):
		is_mp = NetworkManager.is_multiplayer

	if not is_mp:
		spawn_player(1, SPAWN_POINTS[0])
		return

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
	if not is_boss_alive and respawn_countdown > 0.0:
		respawn_countdown -= delta
		if respawn_label:
			respawn_label.text = "⏳ Next Titan Boss Wall spawning in %d..." % max(1, int(ceil(respawn_countdown)))
		if respawn_countdown <= 0.0:
			respawn_boss_wall()


func spawn_player(peer_id: int, spawn_pos: Vector3) -> void:
	if not players_container or players_container.has_node(str(peer_id)):
		return

	var player = CHARACTER_SCENE.instantiate()
	player.name = str(peer_id)
	player.position = spawn_pos
	player.set_multiplayer_authority(peer_id, true)
	players_container.add_child(player, true)


func _on_peer_connected(id: int) -> void:
	var idx = players_container.get_child_count()
	var spawn_pos = SPAWN_POINTS[idx % SPAWN_POINTS.size()]
	spawn_player(id, spawn_pos)
	# Sync boss health to new peer
	if multiplayer.is_server():
		rpc_sync_boss_hp.rpc_id(id, current_boss_hp, is_boss_alive)


func _on_peer_disconnected(id: int) -> void:
	if players_container and players_container.has_node(str(id)):
		var p_node = players_container.get_node(str(id))
		if is_instance_valid(p_node):
			p_node.queue_free()


# ==========================================
# Boss Wall Combat & Damage
# ==========================================

func take_boss_damage(dmg: int, attacker_name: String = "") -> void:
	if not is_boss_alive:
		return

	current_boss_hp = max(0, current_boss_hp - dmg)
	_update_boss_hp_display()

	# Impact shake
	if boss_wall_mesh:
		var tween = create_tween()
		tween.tween_property(boss_wall_mesh, "scale", Vector3(1.04, 0.96, 1.04), 0.05).set_trans(Tween.TRANS_QUAD)
		tween.tween_property(boss_wall_mesh, "scale", Vector3.ONE, 0.1).set_trans(Tween.TRANS_BOUNCE)

	# Floating damage number
	var gs = get_node_or_null("/root/GlobalScript")
	if gs:
		var txt_pos = $BossWall.global_position + Vector3(randf_range(-2, 2), randf_range(2, 4), 1.5)
		gs.request_floating_text("-%d" % dmg, txt_pos, Color(1.0, 0.3, 0.3))

	# Sync HP across peers if multiplayer
	if multiplayer.has_multiplayer_peer():
		if multiplayer.is_server():
			rpc_sync_boss_hp.rpc(current_boss_hp, is_boss_alive)
		else:
			rpc_report_boss_damage.rpc_id(1, dmg, attacker_name)

	if current_boss_hp <= 0:
		defeat_boss_wall()


@rpc("any_peer", "call_local", "reliable")
func rpc_report_boss_damage(dmg: int, attacker_name: String) -> void:
	if multiplayer.is_server():
		take_boss_damage(dmg, attacker_name)


@rpc("authority", "call_local", "reliable")
func rpc_sync_boss_hp(hp: int, alive: bool) -> void:
	current_boss_hp = hp
	is_boss_alive = alive
	_update_boss_hp_display()


func _update_boss_hp_display() -> void:
	if boss_hp_label:
		boss_hp_label.text = "%d / %d HP" % [current_boss_hp, MAX_BOSS_HP]

	if boss_hp_bar_fill:
		var ratio = clampf(float(current_boss_hp) / float(MAX_BOSS_HP), 0.0, 1.0)
		boss_hp_bar_fill.scale.x = max(0.001, ratio)


func defeat_boss_wall() -> void:
	if not is_boss_alive:
		return
	is_boss_alive = false

	if boss_wall_mesh:
		boss_wall_mesh.visible = false
	if boss_col:
		boss_col.disabled = true
	if boss_particles:
		boss_particles.emitting = true

	# Massive celebratory rewards
	var gs = get_node_or_null("/root/GlobalScript")
	if gs:
		gs.add_coins(2500)
		gs.add_strength(1000)
		var win_txt = "🎉 TITAN BOSS DEFEATED! +2,500 Coins & +1,000 Strength! 🎉"
		gs.request_floating_text(win_txt, $BossWall.global_position + Vector3(0, 4, 0), Color(1.0, 0.88, 0.1))

	# Start 10-second respawn timer
	respawn_countdown = 10.0
	if respawn_label:
		respawn_label.visible = true


func respawn_boss_wall() -> void:
	is_boss_alive = true
	current_boss_hp = MAX_BOSS_HP
	respawn_countdown = -1.0

	if boss_wall_mesh:
		boss_wall_mesh.visible = true
	if boss_col:
		boss_col.disabled = false
	if respawn_label:
		respawn_label.visible = false

	_update_boss_hp_display()

	var gs = get_node_or_null("/root/GlobalScript")
	if gs:
		gs.request_floating_text("👹 TITAN WORLD BOSS HAS RISEN! 👹", $BossWall.global_position + Vector3(0, 4, 0), Color(1.0, 0.4, 0.1))

