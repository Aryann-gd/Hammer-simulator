extends Node

## SoundManager Autoload Singleton
## Manages continuous alternating background music (bgm1 <-> bgm2),
## an audio stream player pool for kinetic sound effects,
## and user settings persistence for BGM, SFX, and Mobile Controls.

signal settings_changed(setting_name: String, new_val)

const SETTINGS_FILE: String = "user://settings.cfg"

# Audio Player Nodes
var bgm_player: AudioStreamPlayer = null
var sfx_pool: Array[AudioStreamPlayer] = []
const SFX_POOL_SIZE: int = 8

# Persistent Settings
var bgm_enabled: bool = true:
	set(val):
		bgm_enabled = val
		_apply_bgm_state()
		save_settings()
		settings_changed.emit("bgm_enabled", val)

var sfx_enabled: bool = true:
	set(val):
		sfx_enabled = val
		save_settings()
		settings_changed.emit("sfx_enabled", val)

var mobile_controls_enabled: bool = false:
	set(val):
		mobile_controls_enabled = val
		save_settings()
		settings_changed.emit("mobile_controls_enabled", val)

# BGM Rotation
var bgm_playlist: Array[AudioStream] = []
var current_bgm_index: int = 0

# SFX AudioStream Library
var sfx_library: Dictionary = {}

# Default Pitch Variation Table for repetitive kinetic SFX (BGM is strictly unaffected)
const DEFAULT_PITCH_RANGES = {
	"hammer": 0.14,       # Generous pitch variation (0.86 - 1.14) for repetitive hammering
	"bat_swing": 0.12,    # Distinct air whoosh variation (0.88 - 1.12)
	"bat_hit": 0.14,      # Cartoon bonk variation (0.86 - 1.14)
	"boing": 0.12,        # Trampoline spring variation (0.88 - 1.12)
	"wall_crumble": 0.08, # Heavy rubble variation (0.92 - 1.08)
	"siren": 0.0,         # Pure alert siren tone (no pitch distortion)
	"collect": 0.03,      # Reward chime
	"levelup": 0.02,      # Level-up fanfare chord
	"ui_click": 0.04
}

# Active Mobile Touch Zones (used by camPivot to ignore camera drags over UI controls)
var active_mobile_zones: Array[Rect2] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

	# Default mobile controls to true if touchscreen is detected on device
	if DisplayServer.is_touchscreen_available():
		mobile_controls_enabled = true

	load_settings()

	_init_audio_nodes()
	_load_audio_streams()

	if bgm_enabled:
		# Short deferred call so tree is fully ready
		call_deferred("play_bgm")


func _init_audio_nodes() -> void:
	# Continuous Background Music Player
	bgm_player = AudioStreamPlayer.new()
	bgm_player.name = "BGMPlayer"
	bgm_player.bus = "Master"
	bgm_player.volume_db = -6.0
	bgm_player.finished.connect(_on_bgm_track_finished)
	add_child(bgm_player)

	# Sound Effects Player Pool
	for i in range(SFX_POOL_SIZE):
		var p = AudioStreamPlayer.new()
		p.name = "SFXPlayer_%d" % i
		p.bus = "Master"
		p.volume_db = -2.0
		add_child(p)
		sfx_pool.append(p)


func _load_audio_streams() -> void:
	# Load BGM 1 & BGM 2
	var bgm1_path = "res://assets/sounds/bgm1.wav"
	var bgm2_path = "res://assets/sounds/bgm2.mp3"

	if ResourceLoader.exists(bgm1_path):
		var stream1 = load(bgm1_path)
		if stream1:
			bgm_playlist.append(stream1)

	if ResourceLoader.exists(bgm2_path):
		var stream2 = load(bgm2_path)
		if stream2:
			bgm_playlist.append(stream2)

	# Load Sound Effects
	var sfx_paths = {
		"hammer": "res://assets/sounds/hammering_sound.wav",
		"bat_swing": "res://assets/sounds/bat_swing.wav",
		"bat_hit": "res://assets/sounds/bat_hit.wav",
		"boing": "res://assets/sounds/boing_sound.wav",
		"collect": "res://assets/sounds/collect.wav",
		"levelup": "res://assets/sounds/levelup.wav",
		"ui_click": "res://assets/sounds/ui_click.wav",
		"wall_crumble": "res://assets/sounds/wall_crumble.wav",
		"siren": "res://assets/sounds/siren.wav"
	}

	for sfx_key in sfx_paths:
		var file_path = sfx_paths[sfx_key]
		if ResourceLoader.exists(file_path):
			var res = load(file_path)
			if res:
				sfx_library[sfx_key] = res


## Start or resume background music playback
func play_bgm() -> void:
	if not bgm_enabled or bgm_playlist.is_empty() or not bgm_player:
		return
	if current_bgm_index >= bgm_playlist.size():
		current_bgm_index = 0

	bgm_player.stream = bgm_playlist[current_bgm_index]
	bgm_player.play()


## Stop background music playback
func stop_bgm() -> void:
	if bgm_player and bgm_player.playing:
		bgm_player.stop()


## Continuous loop: When BGM1 finishes, plays BGM2. When BGM2 finishes, plays BGM1.
func _on_bgm_track_finished() -> void:
	if not bgm_enabled or bgm_playlist.is_empty():
		return
	current_bgm_index = (current_bgm_index + 1) % bgm_playlist.size()
	play_bgm()


func _apply_bgm_state() -> void:
	if not bgm_player:
		return
	if bgm_enabled:
		if not bgm_player.playing:
			play_bgm()
	else:
		stop_bgm()


## Toggle BGM state and return new state
func toggle_bgm() -> bool:
	bgm_enabled = not bgm_enabled
	return bgm_enabled


## Toggle SFX state and return new state
func toggle_sfx() -> bool:
	sfx_enabled = not sfx_enabled
	return sfx_enabled


## Toggle Mobile Controls state and return new state
func toggle_mobile_controls() -> bool:
	mobile_controls_enabled = not mobile_controls_enabled
	return mobile_controls_enabled


## Play SFX with pitch variation to avoid repetitive fatigue (BGM is strictly unaffected)
func play_sfx(sound_name: String, pitch_range: float = -1.0, vol_offset_db: float = 0.0) -> void:
	if not sfx_enabled or not sfx_library.has(sound_name):
		return
	var stream = sfx_library[sound_name]
	if not stream:
		return

	# Determine pitch variance
	var p_range = pitch_range
	if p_range < 0.0:
		p_range = DEFAULT_PITCH_RANGES.get(sound_name, 0.08)

	# Locate idle player in pool
	var player: AudioStreamPlayer = null
	for p in sfx_pool:
		if not p.playing:
			player = p
			break
	if not player and not sfx_pool.is_empty():
		player = sfx_pool[0] # Reuse first player if all active

	if player:
		player.stream = stream
		player.volume_db = -2.0 + vol_offset_db
		if p_range > 0.0:
			player.pitch_scale = randf_range(1.0 - p_range, 1.0 + p_range)
		else:
			player.pitch_scale = 1.0
		player.play()


## Quick helper for UI button clicks
func play_ui_click() -> void:
	play_sfx("ui_click", 0.04, -2.0)


## Check if a touch position is inside an active mobile control zone (joystick or buttons)
func is_touch_in_control_zones(pos: Vector2) -> bool:
	if not mobile_controls_enabled:
		return false
	for zone in active_mobile_zones:
		if zone.has_point(pos):
			return true
	return false


## Register mobile control interactive zone
func register_mobile_zone(rect: Rect2) -> void:
	if not active_mobile_zones.has(rect):
		active_mobile_zones.append(rect)


## Clear registered mobile zones
func clear_mobile_zones() -> void:
	active_mobile_zones.clear()


## Save audio and control preferences to disk
func save_settings() -> void:
	var cfg = ConfigFile.new()
	cfg.set_value("audio", "bgm_enabled", bgm_enabled)
	cfg.set_value("audio", "sfx_enabled", sfx_enabled)
	cfg.set_value("controls", "mobile_controls_enabled", mobile_controls_enabled)
	var err = cfg.save(SETTINGS_FILE)
	if err != OK:
		push_warning("Failed to save settings: %d" % err)


## Load audio and control preferences from disk
func load_settings() -> void:
	var cfg = ConfigFile.new()
	var err = cfg.load(SETTINGS_FILE)
	if err == OK:
		bgm_enabled = cfg.get_value("audio", "bgm_enabled", true)
		sfx_enabled = cfg.get_value("audio", "sfx_enabled", true)
		mobile_controls_enabled = cfg.get_value("controls", "mobile_controls_enabled", mobile_controls_enabled)

