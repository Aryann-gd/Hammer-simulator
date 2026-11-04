extends Node3D

## BossWallEvent Controller
## Manages global periodic in-lobby Titan Boss Wall spawn event.
## Only ONE global Boss Wall exists for all players in multiplayer.
## - Server/Host drives the authoritative 5-minute countdown and 60-second active window.
## - Tracks damage contribution per connected player.
## - The player who dealt the MOST damage wins the Grand Prize (+2,500 Coins & +50 Strength).
## - Clean Roblox typography using Lilita One across all labels.

const RESPAWN_INTERVAL: float = 300.0 # 5 minutes
const ACTIVE_DURATION: float = 60.0   # 1 minute to break

enum EventState {
	COOLDOWN,
	ACTIVE
}

var current_state: int = EventState.COOLDOWN
var state_timer: float = RESPAWN_INTERVAL

const MAX_BOSS_HP: int = 5000
var current_boss_hp: int = 5000

# Damage tracker: peer_id -> { "name": String, "damage": int }
var damage_tracker: Dictionary = {}

@onready var status_label: Label3D = $StatusLabel
@onready var boss_body: StaticBody3D = $BossBody
@onready var boss_mesh: CSGBox3D = $BossBody/WallMesh
@onready var boss_col: CollisionShape3D = $BossBody/CollisionShape3D
@onready var hp_fill_mesh: MeshInstance3D = $BossBody/HealthBar/HPFillMesh
@onready var hp_label: Label3D = $BossBody/HealthBar/HPLabel
@onready var timer_label: Label3D = $BossBody/HealthBar/TimerLabel
@onready var break_particles: CPUParticles3D = $BossBody/BreakParticles


func _ready() -> void:
	# Add to walls group so weapon raycasts / slash swings detect it
	if boss_body:
		boss_body.add_to_group("walls")
		boss_body.set_meta("boss_event", self)

	_apply_roblox_fonts()
	_despawn_boss_silent()
	_update_status_display()

	if multiplayer.has_multiplayer_peer():
		multiplayer.peer_connected.connect(_on_peer_connected)


func _apply_roblox_fonts() -> void:
	var font = null
	if ResourceLoader.exists("res://assets/fonts/LilitaOne-Regular.ttf"):
		font = load("res://assets/fonts/LilitaOne-Regular.ttf")
	elif ResourceLoader.exists("res://assets/fonts/Baloo2-VariableFont_wght.ttf"):
		font = load("res://assets/fonts/Baloo2-VariableFont_wght.ttf")

	if font:
		if status_label:
			status_label.font = font
		if hp_label:
			hp_label.font = font
		if timer_label:
			timer_label.font = font


func _on_peer_connected(peer_id: int) -> void:
	# Authoritative server synchronizes current global boss state to newly joined clients
	if multiplayer.is_server():
		rpc_sync_boss_state.rpc_id(peer_id, current_state, state_timer, current_boss_hp)


func _process(delta: float) -> void:
	# Server or singleplayer drives the authoritative event timer
	var is_authority = true
	if multiplayer.has_multiplayer_peer() and not multiplayer.is_server():
		is_authority = false

	if is_authority:
		state_timer -= delta

		if current_state == EventState.COOLDOWN:
			if state_timer <= 0.0:
				_spawn_boss()
		elif current_state == EventState.ACTIVE:
			if state_timer <= 0.0:
				_timeout_boss()

	_update_displays()


func _update_displays() -> void:
	if current_state == EventState.COOLDOWN:
		if status_label:
			status_label.visible = true
			var mins = int(state_timer / 60.0)
			var secs = int(state_timer) % 60
			if state_timer <= 15.0:
				status_label.text = "TITAN BOSS WALL INCOMING IN %ds!\nPrepare your weapons!" % max(1, int(ceil(state_timer)))
				status_label.modulate = Color(1.0, 0.3, 0.1)
			else:
				status_label.text = "Next Titan Boss Wall in %02d:%02d\n(5-Minute Event)" % [mins, secs]
				status_label.modulate = Color(1.0, 0.85, 0.25)
	else:
		if status_label:
			status_label.visible = false
		if timer_label:
			timer_label.text = "%ds remaining!" % max(1, int(ceil(state_timer)))
			if state_timer <= 10.0:
				timer_label.modulate = Color(1.0, 0.2, 0.2)
			else:
				timer_label.modulate = Color(1.0, 0.9, 0.3)


func _update_hp_bar() -> void:
	if hp_label:
		hp_label.text = "%d / %d HP" % [current_boss_hp, MAX_BOSS_HP]
	if hp_fill_mesh:
		var pct = clamp(float(current_boss_hp) / float(MAX_BOSS_HP), 0.0, 1.0)
		hp_fill_mesh.scale.x = max(0.001, pct)
		# Left-align fill
		hp_fill_mesh.position.x = -4.0 * (1.0 - pct)


func _spawn_boss() -> void:
	current_state = EventState.ACTIVE
	state_timer = ACTIVE_DURATION
	current_boss_hp = MAX_BOSS_HP
	damage_tracker.clear()

	if multiplayer.has_multiplayer_peer() and multiplayer.is_server():
		rpc_sync_boss_state.rpc(EventState.ACTIVE, state_timer, current_boss_hp)
	else:
		_apply_boss_active_visuals()

	var gs = get_node_or_null("/root/GlobalScript")
	if gs:
		gs.request_floating_text("TITAN WORLD BOSS HAS SPAWNED! 60s TO BREAK!", global_position + Vector3(0, 5, 0), Color(1.0, 0.25, 0.1))


func _timeout_boss() -> void:
	current_state = EventState.COOLDOWN
	state_timer = RESPAWN_INTERVAL
	damage_tracker.clear()

	if multiplayer.has_multiplayer_peer() and multiplayer.is_server():
		rpc_sync_boss_state.rpc(EventState.COOLDOWN, state_timer, 0)
	else:
		_apply_boss_cooldown_visuals()

	var gs = get_node_or_null("/root/GlobalScript")
	if gs:
		gs.request_floating_text("Titan Boss Wall vanished into thin air!", global_position + Vector3(0, 3, 0), Color(0.8, 0.8, 0.9))


func _defeat_boss() -> void:
	current_state = EventState.COOLDOWN
	state_timer = RESPAWN_INTERVAL

	# Determine top damage dealer
	var winner_peer_id: int = 1
	var winner_name: String = "Player"
	var max_damage: int = 0

	for pid in damage_tracker:
		var rec = damage_tracker[pid]
		if rec["damage"] > max_damage:
			max_damage = rec["damage"]
			winner_peer_id = pid
			winner_name = rec["name"]

	if multiplayer.has_multiplayer_peer() and multiplayer.is_server():
		rpc_boss_defeated.rpc(winner_peer_id, winner_name, max_damage)
	else:
		_award_boss_prize_and_announce(winner_peer_id, winner_name, max_damage)


func _award_boss_prize_and_announce(winner_peer_id: int, winner_name: String, max_damage: int) -> void:
	_apply_boss_defeat_visuals()

	var local_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 1
	var gs = get_node_or_null("/root/GlobalScript")

	if local_id == winner_peer_id or not multiplayer.has_multiplayer_peer():
		# WINNER: Award the Jackpot prize (+2,500 Coins & +50 Strength)
		var sm_w = get_node_or_null("/root/SoundManager")
		if sm_w: sm_w.play_sfx("collect", 0.05)
		if gs:
			gs.add_coins(2500)
			gs.add_strength(50) # Reduced to 50 Strength as requested
			var msg = "YOU WON THE JACKPOT! (Top Damage: %d)\n+2,500 Coins & +50 Strength!" % max_damage
			gs.request_floating_text(msg, global_position + Vector3(0, 4.5, 0), Color(0.2, 1.0, 0.4))
	else:
		# Runner-up players: inform who won the prize
		if gs:
			var msg = "%s won the Titan Boss! (Dealt %d Damage)" % [winner_name, max_damage]
			gs.request_floating_text(msg, global_position + Vector3(0, 4.0, 0), Color(1.0, 0.85, 0.2))

	damage_tracker.clear()


func take_damage(dmg: int, attacker_name: String = "", peer_id: int = 1) -> void:
	if current_state != EventState.ACTIVE or current_boss_hp <= 0:
		return

	if multiplayer.has_multiplayer_peer() and not multiplayer.is_server():
		rpc_request_damage.rpc_id(1, dmg, attacker_name, peer_id)
		return

	_apply_damage_internal(dmg, attacker_name, peer_id)


func _apply_damage_internal(dmg: int, attacker_name: String, peer_id: int) -> void:
	current_boss_hp = max(0, current_boss_hp - dmg)
	_update_hp_bar()

	var sm_dmg = get_node_or_null("/root/SoundManager")
	if sm_dmg: sm_dmg.play_sfx("hammer", 0.08)

	# Track player damage contribution
	var effective_name = attacker_name if attacker_name != "" else "Player %d" % peer_id
	if not damage_tracker.has(peer_id):
		damage_tracker[peer_id] = { "name": effective_name, "damage": 0 }
	damage_tracker[peer_id]["damage"] += dmg
	damage_tracker[peer_id]["name"] = effective_name

	# Impact shake
	if boss_mesh:
		var tw = create_tween()
		tw.tween_property(boss_mesh, "scale", Vector3(1.04, 0.96, 1.04), 0.05).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(boss_mesh, "scale", Vector3.ONE, 0.1).set_trans(Tween.TRANS_BOUNCE)

	# Floating damage number
	var gs = get_node_or_null("/root/GlobalScript")
	if gs:
		gs.request_floating_text("-%d" % dmg, global_position + Vector3(0, 3.5, 0), Color(1.0, 0.9, 0.2))
		# Small per-hit reward for participation
		gs.add_coins(max(1, int(float(dmg) / 5.0)))

	if multiplayer.has_multiplayer_peer() and multiplayer.is_server():
		rpc_sync_boss_hp.rpc(current_boss_hp)

	if current_boss_hp <= 0:
		_defeat_boss()


# ==========================================
# Visual Toggling
# ==========================================

func _apply_boss_active_visuals() -> void:
	if boss_body:
		boss_body.visible = true
		if "is_active" in boss_body:
			boss_body.is_active = true
		if "is_dead" in boss_body:
			boss_body.is_dead = false
	if boss_col:
		boss_col.disabled = false
	_update_hp_bar()

	# Play 2-second alert siren to alarm players
	var sm = get_node_or_null("/root/SoundManager")
	if sm: sm.play_sfx("siren", 0.0, 2.0)


func _apply_boss_cooldown_visuals() -> void:
	if boss_body:
		boss_body.visible = false
		if "is_active" in boss_body:
			boss_body.is_active = false
		if "is_dead" in boss_body:
			boss_body.is_dead = true
	if boss_col:
		boss_col.disabled = true


func _apply_boss_defeat_visuals() -> void:
	var sm = get_node_or_null("/root/SoundManager")
	if sm: sm.play_sfx("wall_crumble")
	if break_particles:
		break_particles.restart()
		break_particles.emitting = true
	_apply_boss_cooldown_visuals()


func _despawn_boss_silent() -> void:
	if boss_body:
		boss_body.visible = false
		if "is_active" in boss_body:
			boss_body.is_active = false
		if "is_dead" in boss_body:
			boss_body.is_dead = true
	if boss_col:
		boss_col.disabled = true


func _update_status_display() -> void:
	_update_displays()
	_update_hp_bar()


# ==========================================
# Multiplayer RPCs
# ==========================================

@rpc("any_peer", "call_local", "reliable")
func rpc_request_damage(dmg: int, attacker_name: String, peer_id: int) -> void:
	if multiplayer.is_server():
		_apply_damage_internal(dmg, attacker_name, peer_id)


@rpc("authority", "call_local", "reliable")
func rpc_sync_boss_state(p_state: int, p_timer: float, p_hp: int) -> void:
	current_state = p_state
	state_timer = p_timer
	current_boss_hp = p_hp
	if current_state == EventState.ACTIVE:
		_apply_boss_active_visuals()
	else:
		_apply_boss_cooldown_visuals()


@rpc("authority", "call_local", "reliable")
func rpc_sync_boss_hp(p_hp: int) -> void:
	current_boss_hp = p_hp
	_update_hp_bar()
	if boss_mesh:
		var tw = create_tween()
		tw.tween_property(boss_mesh, "scale", Vector3(1.04, 0.96, 1.04), 0.05).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(boss_mesh, "scale", Vector3.ONE, 0.1).set_trans(Tween.TRANS_BOUNCE)


@rpc("authority", "call_local", "reliable")
func rpc_boss_defeated(winner_peer_id: int, winner_name: String, max_damage: int) -> void:
	current_state = EventState.COOLDOWN
	state_timer = RESPAWN_INTERVAL
	current_boss_hp = 0
	_award_boss_prize_and_announce(winner_peer_id, winner_name, max_damage)
