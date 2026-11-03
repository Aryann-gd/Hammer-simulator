extends Node3D

## BossWallEvent Controller
## Manages periodic in-lobby Titan Boss Wall spawn event.
## Timer runs every 5 minutes (300s). When the timer ends, the Boss Wall spawns.
## Players have 60s to break it.
## If broken: players receive huge jackpot rewards and respawn countdown restarts.
## If 60s expires without breaking: boss wall disappears and countdown restarts.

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

	_despawn_boss_silent()
	_update_status_display()


func _process(delta: float) -> void:
	# Server/singleplayer drives the timer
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
			var mins = int(state_timer) / 60
			var secs = int(state_timer) % 60
			if state_timer <= 15.0:
				status_label.text = "⚠️ TITAN BOSS WALL INCOMING IN %ds! ⚠️\nPrepare your weapons!" % max(1, int(ceil(state_timer)))
				status_label.modulate = Color(1.0, 0.3, 0.1)
			else:
				status_label.text = "⏳ Next Titan Boss Wall in %02d:%02d\n(5-Minute Periodic Event)" % [mins, secs]
				status_label.modulate = Color(1.0, 0.85, 0.25)
	else:
		if status_label:
			status_label.visible = false
		if timer_label:
			timer_label.text = "⏱️ %ds remaining!" % max(1, int(ceil(state_timer)))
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

	if multiplayer.has_multiplayer_peer() and multiplayer.is_server():
		rpc_sync_boss_state.rpc(EventState.ACTIVE, state_timer, current_boss_hp)
	else:
		_apply_boss_active_visuals()

	var gs = get_node_or_null("/root/GlobalScript")
	if gs:
		gs.request_floating_text("💥 TITAN WORLD BOSS HAS SPAWNED! 60s TO BREAK! 💥", global_position + Vector3(0, 5, 0), Color(1.0, 0.25, 0.1))


func _timeout_boss() -> void:
	current_state = EventState.COOLDOWN
	state_timer = RESPAWN_INTERVAL

	if multiplayer.has_multiplayer_peer() and multiplayer.is_server():
		rpc_sync_boss_state.rpc(EventState.COOLDOWN, state_timer, 0)
	else:
		_apply_boss_cooldown_visuals()

	var gs = get_node_or_null("/root/GlobalScript")
	if gs:
		gs.request_floating_text("💨 Titan Boss Wall vanished into thin air!", global_position + Vector3(0, 3, 0), Color(0.8, 0.8, 0.9))


func _defeat_boss() -> void:
	current_state = EventState.COOLDOWN
	state_timer = RESPAWN_INTERVAL

	if multiplayer.has_multiplayer_peer() and multiplayer.is_server():
		rpc_boss_defeated.rpc()
	else:
		_apply_boss_defeat_visuals()

	# Give rewards to local player
	var gs = get_node_or_null("/root/GlobalScript")
	if gs:
		gs.add_coins(2500)
		gs.add_strength(1000)
		gs.request_floating_text("🎉 BOSS DESTROYED! +2,500 COINS & +1,000 STRENGTH! 🎉", global_position + Vector3(0, 4, 0), Color(0.2, 1.0, 0.4))


func take_damage(dmg: int, attacker_name: String = "") -> void:
	if current_state != EventState.ACTIVE or current_boss_hp <= 0:
		return

	if multiplayer.has_multiplayer_peer() and not multiplayer.is_server():
		rpc_request_damage.rpc_id(1, dmg, attacker_name)
		return

	_apply_damage_internal(dmg, attacker_name)


func _apply_damage_internal(dmg: int, attacker_name: String) -> void:
	current_boss_hp = max(0, current_boss_hp - dmg)
	_update_hp_bar()

	# Impact shake
	if boss_mesh:
		var tw = create_tween()
		tw.tween_property(boss_mesh, "scale", Vector3(1.04, 0.96, 1.04), 0.05).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(boss_mesh, "scale", Vector3.ONE, 0.1).set_trans(Tween.TRANS_BOUNCE)

	# Floating damage number
	var gs = get_node_or_null("/root/GlobalScript")
	if gs:
		gs.request_floating_text("-%d" % dmg, global_position + Vector3(0, 3.5, 0), Color(1.0, 0.9, 0.2))
		# Small hit reward
		gs.add_coins(max(1, dmg / 5))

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
func rpc_request_damage(dmg: int, attacker_name: String) -> void:
	if multiplayer.is_server():
		_apply_damage_internal(dmg, attacker_name)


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
func rpc_boss_defeated() -> void:
	current_state = EventState.COOLDOWN
	state_timer = RESPAWN_INTERVAL
	current_boss_hp = 0
	_apply_boss_defeat_visuals()
	var gs = get_node_or_null("/root/GlobalScript")
	if gs:
		gs.add_coins(2500)
		gs.add_strength(1000)
		gs.request_floating_text("🎉 BOSS DESTROYED! +2,500 COINS & +1,000 STRENGTH! 🎉", global_position + Vector3(0, 4, 0), Color(0.2, 1.0, 0.4))
