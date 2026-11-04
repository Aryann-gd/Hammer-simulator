extends CanvasLayer

## Google Stitch HUD Overlay Controller
## Faithfully transforms the game HUD to match Google Stitch design:
## - Top-Center: Gold Zone Pill ("Zone X: ...") + Red Wall HP Bar with hard shadow & tracking
## - Bottom-Left: Translucent rounded stat chips (Strength, Rebirths, Cash, Wins, Hammer)
## - Bottom-Right: Chunky tactile launcher buttons (Upgrades, Hammers, Rebirth, Return to Lobby)
## - Bottom-Center: Treadmill status & controls guide
## - Top-Left: Chunky tactile red Leave button
## - Top-Right: Dynamic sorted multiplayer leaderboard (Total Rebirths, Strength, Cash) with TAB toggle
## - Modals: Quit confirmation, Host left notification & auto-redirect, and Player left toast announcements.

@onready var top_center: Control = $SafeMargin/TopCenter
@onready var zone_banner_label: Label = $SafeMargin/TopCenter/ZoneBanner/ZoneLabel
@onready var wall_hp_bar: TextureProgressBar = $SafeMargin/TopCenter/WallHPBar
@onready var wall_hp_label: Label = $SafeMargin/TopCenter/WallHPBar/HPLabel

@onready var strength_label: Label = $SafeMargin/BottomHUD/LeftStats/StrengthChip/HBox/StrengthLabel
@onready var rebirths_label: Label = $SafeMargin/BottomHUD/LeftStats/RebirthChip/HBox/RebirthLabel
@onready var coins_label: Label = $SafeMargin/BottomHUD/LeftStats/CoinsChip/HBox/CoinsLabel
@onready var wins_label: Label = $SafeMargin/BottomHUD/LeftStats/WinsChip/HBox/WinsLabel
@onready var hammer_label: Label = $SafeMargin/BottomHUD/LeftStats/HammerChip/HBox/HammerLabel
@onready var hammer_icon: TextureRect = $SafeMargin/BottomHUD/LeftStats/HammerChip/HBox/HammerIcon

@onready var treadmill_banner: NinePatchRect = $SafeMargin/BottomHUD/BottomCenter/TreadmillBanner
@onready var treadmill_label: Label = $SafeMargin/BottomHUD/BottomCenter/TreadmillBanner/TreadmillLabel
@onready var instruction_label: Label = $SafeMargin/BottomHUD/BottomCenter/InstructionLabel

@onready var upgrades_btn: TextureButton = $SafeMargin/BottomHUD/RightLaunchers/UpgradesBtn
@onready var hammers_btn: TextureButton = $SafeMargin/BottomHUD/RightLaunchers/HammersBtn
@onready var rebirth_btn: TextureButton = $SafeMargin/BottomHUD/RightLaunchers/RebirthBtn
@onready var rebirth_badge: Control = $SafeMargin/BottomHUD/RightLaunchers/RebirthBtn/Badge
@onready var return_lobby_btn: TextureButton = $SafeMargin/BottomHUD/RightLaunchers/ReturnLobbyBtn

signal shop_toggle_requested
signal rebirth_toggle_requested
signal upgrades_toggle_requested

const ZONE_NAMES = {
	0: "Zone 1: Wood District",
	1: "Zone 2: Stone District",
	2: "Zone 3: Iron District",
	3: "Zone 4: Diamond District",
	4: "Zone 5: Gold District",
	5: "Zone 6: Obsidian District"
}

var current_target_wall: Node = null

# UI Elements for Leaderboard, Leave, Modals & Toast
var leave_game_btn: Button = null
var help_modal_btn: Button = null
var in_game_help_modal: Control = null
var leaderboard_panel: PanelContainer = null
var leaderboard_rows_vbox: VBoxContainer = null
var quit_confirm_modal: Control = null
var host_left_modal: Control = null
var host_left_countdown_label: Label = null
var host_left_timer: float = -1.0
var host_left_custom_msg: String = "The host has ended the match."
var _host_left_handled: bool = false
var toast_banner: PanelContainer = null
var toast_label: Label = null
var fps_label: Label = null
var fps_update_timer: float = 0.0
var toast_tween: Tween = null
var roblox_font: Font = null


func _ready() -> void:
	# Connect to GlobalScript signals
	var gs = get_node_or_null("/root/GlobalScript")
	if gs:
		gs.stats_updated.connect(refresh_all_stats)
		gs.strength_changed.connect(_on_strength_changed)
		gs.coins_changed.connect(_on_coins_changed)
		gs.wins_changed.connect(_on_wins_changed)
		gs.rebirths_changed.connect(_on_rebirths_changed)
		gs.hammer_changed.connect(_on_hammer_changed)
		gs.treadmill_status_changed.connect(_on_treadmill_status_changed)

	if upgrades_btn:
		upgrades_btn.focus_mode = Control.FOCUS_NONE
		upgrades_btn.pressed.connect(_on_upgrades_pressed)
	if hammers_btn:
		hammers_btn.focus_mode = Control.FOCUS_NONE
		hammers_btn.pressed.connect(_on_hammers_pressed)
	if rebirth_btn:
		rebirth_btn.focus_mode = Control.FOCUS_NONE
		rebirth_btn.pressed.connect(_on_rebirth_pressed)
	if return_lobby_btn:
		return_lobby_btn.focus_mode = Control.FOCUS_NONE
		# Disable and hide return lobby button in King of the Hill mode
		if _is_koth_gamemode():
			return_lobby_btn.visible = false
			return_lobby_btn.disabled = true
		else:
			return_lobby_btn.pressed.connect(_on_return_lobby_pressed)

	refresh_all_stats()
	_on_treadmill_status_changed(false, 0)
	_apply_fonts()

	# Hide Wall HP & Zone banner in Obby and King of the Hill modes
	if not _is_wall_breaker_mode() and top_center:
		top_center.visible = false

	# Connect to wall signals to update top HP bar dynamically
	_hook_wall_signals()

	# Dynamic Mobile Controls integration
	_setup_mobile_controls()

	# Build and integrate Leaderboard, Leave button, and Modals
	_setup_top_left_leave_button()
	_setup_leaderboard()
	_setup_modals_and_toast()
	_connect_network_signals()

	_sync_my_stats_to_network()
	refresh_leaderboard()


func _process(delta: float) -> void:
	if _is_wall_breaker_mode():
		_update_nearest_wall_hp()
	else:
		if top_center and top_center.visible:
			top_center.visible = false

	fps_update_timer += delta
	if fps_update_timer >= 0.15:
		fps_update_timer = 0.0
		_update_fps_counter()

	if host_left_timer > 0.0:
		host_left_timer -= delta
		_update_host_left_countdown()
		if host_left_timer <= 0.0:
			_return_to_main_menu()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_TAB:
			toggle_leaderboard()
			get_viewport().set_input_as_handled()


func _hook_wall_signals() -> void:
	if not _is_wall_breaker_mode():
		return
	for wall in get_tree().get_nodes_in_group("walls"):
		if is_instance_valid(wall) and wall.has_signal("wall_damaged"):
			if not wall.wall_damaged.is_connected(_on_wall_damaged):
				wall.wall_damaged.connect(_on_wall_damaged)


func _on_wall_damaged(wall_node: Node, _dmg: int) -> void:
	if not _is_wall_breaker_mode():
		return
	current_target_wall = wall_node
	_display_wall_info(wall_node)


func _update_nearest_wall_hp() -> void:
	if not _is_wall_breaker_mode():
		if top_center and top_center.visible:
			top_center.visible = false
		return

	if current_target_wall and is_instance_valid(current_target_wall):
		if "is_dead" in current_target_wall and current_target_wall.is_dead:
			current_target_wall = null
		else:
			_display_wall_info(current_target_wall)
			return

	# Fallback to current active wall
	for wall in get_tree().get_nodes_in_group("walls"):
		if is_instance_valid(wall) and wall.visible:
			var dead: bool = ("is_dead" in wall and wall.is_dead)
			var active: bool = ("is_active" in wall and wall.is_active)
			if not dead and active:
				_display_wall_info(wall)
				return

	# Fallback to nearest alive wall
	var player = get_tree().root.find_child("character", true, false)
	if not player:
		if top_center and top_center.visible:
			top_center.visible = false
		return

	var best_dist: float = 99999.0
	var nearest_wall: Node = null
	for wall in get_tree().get_nodes_in_group("walls"):
		if not is_instance_valid(wall) or not wall.visible:
			continue
		if "is_dead" in wall and wall.is_dead:
			continue
		var d = player.global_position.distance_to(wall.global_position)
		if d < best_dist:
			best_dist = d
			nearest_wall = wall

	if nearest_wall:
		_display_wall_info(nearest_wall)
	else:
		if top_center and top_center.visible:
			top_center.visible = false


func _display_wall_info(wall: Node) -> void:
	if not _is_wall_breaker_mode():
		if top_center and top_center.visible:
			top_center.visible = false
		return
	if not is_instance_valid(wall):
		return
	if top_center and not top_center.visible:
		top_center.visible = true
	var tier = wall.get("tier") if "tier" in wall else 0
	var z_name = ZONE_NAMES.get(tier, "Zone %d: Wall Barrier" % (tier + 1))
	if zone_banner_label:
		zone_banner_label.text = z_name

	var curr_hp = wall.get("current_hp") if "current_hp" in wall else 100
	var max_hp = wall.get("max_hp") if "max_hp" in wall else 100

	if wall_hp_bar:
		wall_hp_bar.max_value = float(max_hp)
		wall_hp_bar.value = float(curr_hp)

	if wall_hp_label:
		wall_hp_label.text = "%s / %s HP" % [_format_number(curr_hp), _format_number(max_hp)]


func refresh_all_stats() -> void:
	var gs = get_node_or_null("/root/GlobalScript")
	if not gs:
		return
	_on_strength_changed(gs.strength)
	_on_coins_changed(gs.coins)
	_on_wins_changed(gs.wins)
	_on_rebirths_changed(gs.rebirths)
	_on_hammer_changed(gs.hammer_tier)
	_update_rebirth_badge()


func _on_strength_changed(val: int) -> void:
	if strength_label:
		strength_label.text = _format_number(val)
	_update_rebirth_badge()
	_sync_my_stats_to_network()
	refresh_leaderboard()


func _on_coins_changed(val: int) -> void:
	if coins_label:
		coins_label.text = "$%s" % _format_number(val)
	_sync_my_stats_to_network()
	refresh_leaderboard()


func _on_wins_changed(val: int) -> void:
	if wins_label:
		wins_label.text = str(val)


func _on_rebirths_changed(val: int) -> void:
	if rebirths_label:
		rebirths_label.text = str(val)
	_update_rebirth_badge()
	_sync_my_stats_to_network()
	refresh_leaderboard()


func _on_hammer_changed(tier: int) -> void:
	var gs = get_node_or_null("/root/GlobalScript")
	if not gs:
		return
	var data = gs.HAMMER_DATA.get(tier, gs.HAMMER_DATA[0])
	if hammer_label:
		hammer_label.text = "%s (x%.0f)" % [data["name"], data["mult"]]
	if hammer_icon:
		hammer_icon.modulate = data["color"]


func _on_treadmill_status_changed(active: bool, rate: int) -> void:
	if treadmill_banner:
		treadmill_banner.visible = active
	if treadmill_label and active:
		var gs = get_node_or_null("/root/GlobalScript")
		var mult = gs.get_rebirth_multiplier() if gs else 1.0
		var gain = int(rate * mult)
		treadmill_label.text = "Treadmill Active: +%d Coins/s" % gain


func _update_rebirth_badge() -> void:
	var gs = get_node_or_null("/root/GlobalScript")
	var can_rb = gs.can_rebirth() if gs else false
	if rebirth_badge:
		rebirth_badge.visible = can_rb
	if rebirth_btn:
		if can_rb:
			rebirth_btn.modulate = Color(1.0, 1.0, 1.0, 1.0)
		else:
			rebirth_btn.modulate = Color(0.85, 0.85, 0.85, 1.0)


var mobile_controls_instance: Control = null

func _setup_mobile_controls() -> void:
	if ResourceLoader.exists("res://Scenes/mobile_controls.tscn"):
		var scene = load("res://Scenes/mobile_controls.tscn")
		if scene:
			mobile_controls_instance = scene.instantiate()
			add_child(mobile_controls_instance)


func _on_upgrades_pressed() -> void:
	var sm = get_node_or_null("/root/SoundManager")
	if sm: sm.play_ui_click()
	upgrades_toggle_requested.emit()


func _on_hammers_pressed() -> void:
	var sm = get_node_or_null("/root/SoundManager")
	if sm: sm.play_ui_click()
	shop_toggle_requested.emit()


func _on_rebirth_pressed() -> void:
	var sm = get_node_or_null("/root/SoundManager")
	if sm: sm.play_ui_click()
	rebirth_toggle_requested.emit()


func _is_koth_gamemode() -> bool:
	if Engine.has_singleton("NetworkManager") or get_node_or_null("/root/NetworkManager"):
		if NetworkManager.current_gamemode == NetworkManager.GameMode.KING_OF_THE_HILL:
			return true
	var cur_scene = get_tree().current_scene
	if cur_scene and (cur_scene.name == "KothArena" or cur_scene.name.to_lower().contains("koth")):
		return true
	if owner and (owner.name == "KothArena" or owner.name.to_lower().contains("koth")):
		return true
	if get_parent() and (get_parent().name == "KothArena" or get_parent().name.to_lower().contains("koth")):
		return true
	if is_inside_tree() and get_tree().root.find_child("KothArena", true, false) != null:
		return true
	return false


func _is_obby_gamemode() -> bool:
	if Engine.has_singleton("NetworkManager") or get_node_or_null("/root/NetworkManager"):
		if NetworkManager.current_gamemode == NetworkManager.GameMode.OBBY:
			return true
	var cur_scene = get_tree().current_scene
	if cur_scene and (cur_scene.name == "ObbyArena" or cur_scene.name.to_lower().contains("obby")):
		return true
	if owner and (owner.name == "ObbyArena" or owner.name.to_lower().contains("obby")):
		return true
	if get_parent() and (get_parent().name == "ObbyArena" or get_parent().name.to_lower().contains("obby")):
		return true
	if is_inside_tree() and get_tree().root.find_child("ObbyArena", true, false) != null:
		return true
	return false


func _is_wall_breaker_mode() -> bool:
	if _is_koth_gamemode() or _is_obby_gamemode():
		return false
	if Engine.has_singleton("NetworkManager") or get_node_or_null("/root/NetworkManager"):
		if NetworkManager.current_gamemode != NetworkManager.GameMode.WALL_BREAKER:
			return false
	var cur_scene = get_tree().current_scene
	if cur_scene:
		var sc_name = cur_scene.name.to_lower()
		if sc_name.contains("koth") or sc_name.contains("obby"):
			return false
	return true


func _on_return_lobby_pressed() -> void:
	# Disabled in King of the Hill mode
	if _is_koth_gamemode():
		return

	var sm = get_node_or_null("/root/SoundManager")
	if sm: sm.play_ui_click()

	# Explicitly release UI focus so pressing Space/ui_accept to jump doesn't re-trigger this button
	if return_lobby_btn:
		return_lobby_btn.release_focus()
	var vp = get_viewport()
	if vp:
		vp.gui_release_focus()

	var local_player = null
	for p in get_tree().get_nodes_in_group("player"):
		if not multiplayer.has_multiplayer_peer() or (p.has_method("is_multiplayer_authority") and p.is_multiplayer_authority()):
			local_player = p
			break
	if local_player and local_player is CharacterBody3D:
		local_player.global_position = Vector3(0, 0.85, 0)
		local_player.velocity = Vector3.ZERO
	var gs = get_node_or_null("/root/GlobalScript")
	if gs:
		gs.respawn_all_walls()


func _load_roblox_font() -> Font:
	if not roblox_font:
		var gs = get_node_or_null("/root/GlobalScript")
		if gs and gs.has_method("get_font"):
			roblox_font = gs.get_font()
		if not roblox_font and ResourceLoader.exists("res://assets/fonts/LilitaOne-Regular.ttf"):
			roblox_font = load("res://assets/fonts/LilitaOne-Regular.ttf")
	return roblox_font


func _apply_fonts() -> void:
	var r_font = _load_roblox_font()
	if r_font:
		for lbl in find_children("*", "Label", true, false):
			lbl.add_theme_font_override("font", r_font)
		for btn in find_children("*", "Button", true, false):
			btn.add_theme_font_override("font", r_font)


func _format_number(n: int) -> String:
	return GlobalScript.format_number(n)


func _make_flat_box(bg: Color, border: Color = Color.TRANSPARENT, radius: int = 6, b_top: int = 0, b_bottom: int = 0, b_left: int = 0, b_right: int = 0, m_left: int = 6, m_right: int = 6, m_top: int = 4, m_bottom: int = 4) -> StyleBoxFlat:
	var sb = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.corner_radius_top_left = radius
	sb.corner_radius_top_right = radius
	sb.corner_radius_bottom_left = radius
	sb.corner_radius_bottom_right = radius
	sb.border_width_top = b_top
	sb.border_width_bottom = b_bottom
	sb.border_width_left = b_left
	sb.border_width_right = b_right
	sb.content_margin_left = m_left
	sb.content_margin_right = m_right
	sb.content_margin_top = m_top
	sb.content_margin_bottom = m_bottom
	return sb


# ==========================================
# Leave Button Setup (Top-Left)
# ==========================================

func _setup_top_left_leave_button() -> void:
	var safe_margin = get_node_or_null("SafeMargin")
	if not safe_margin:
		return

	var top_left = HBoxContainer.new()
	top_left.name = "TopLeft"
	top_left.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	top_left.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	top_left.mouse_filter = Control.MOUSE_FILTER_IGNORE

	leave_game_btn = Button.new()
	leave_game_btn.name = "LeaveGameBtn"
	leave_game_btn.text = " LEAVE"
	if ResourceLoader.exists("res://assets/ui/icon_door.png"):
		leave_game_btn.icon = load("res://assets/ui/icon_door.png")
		leave_game_btn.expand_icon = true
	leave_game_btn.custom_minimum_size = Vector2(96, 36)
	leave_game_btn.focus_mode = Control.FOCUS_NONE
	leave_game_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	var font = _load_roblox_font()
	if font:
		leave_game_btn.add_theme_font_override("font", font)
	leave_game_btn.add_theme_font_size_override("font_size", 14)
	leave_game_btn.add_theme_color_override("font_color", Color.WHITE)
	leave_game_btn.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	leave_game_btn.add_theme_constant_override("shadow_offset_y", 1)

	var norm_box = _make_flat_box(Color(0.85, 0.22, 0.22, 0.95), Color(0.55, 0.12, 0.12, 1.0), 8, 1, 4, 1, 1, 12, 12, 6, 6)
	var hover_box = _make_flat_box(Color(0.95, 0.28, 0.28, 1.0), Color(0.65, 0.15, 0.15, 1.0), 8, 1, 4, 1, 1, 12, 12, 6, 6)
	var press_box = _make_flat_box(Color(0.70, 0.16, 0.16, 1.0), Color(0.45, 0.08, 0.08, 1.0), 8, 3, 1, 1, 1, 12, 12, 8, 4)

	leave_game_btn.add_theme_stylebox_override("normal", norm_box)
	leave_game_btn.add_theme_stylebox_override("hover", hover_box)
	leave_game_btn.add_theme_stylebox_override("pressed", press_box)
	leave_game_btn.add_theme_stylebox_override("focus", norm_box)

	leave_game_btn.pressed.connect(_on_leave_btn_pressed)
	top_left.add_child(leave_game_btn)

	# In-game Help Button
	help_modal_btn = Button.new()
	help_modal_btn.name = "HelpModalBtn"
	help_modal_btn.text = "❓ HELP"
	help_modal_btn.custom_minimum_size = Vector2(86, 36)
	help_modal_btn.focus_mode = Control.FOCUS_NONE
	help_modal_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if font:
		help_modal_btn.add_theme_font_override("font", font)
	help_modal_btn.add_theme_font_size_override("font_size", 13)
	help_modal_btn.add_theme_color_override("font_color", Color.WHITE)
	help_modal_btn.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	help_modal_btn.add_theme_constant_override("shadow_offset_y", 1)

	var h_norm_box = _make_flat_box(Color(0.18, 0.40, 0.75, 0.95), Color(0.10, 0.25, 0.50, 1.0), 8, 1, 4, 1, 1, 10, 10, 6, 6)
	var h_hover_box = _make_flat_box(Color(0.24, 0.50, 0.90, 1.0), Color(0.15, 0.32, 0.60, 1.0), 8, 1, 4, 1, 1, 10, 10, 6, 6)
	var h_press_box = _make_flat_box(Color(0.14, 0.30, 0.60, 1.0), Color(0.08, 0.18, 0.38, 1.0), 8, 3, 1, 1, 1, 10, 10, 8, 4)

	help_modal_btn.add_theme_stylebox_override("normal", h_norm_box)
	help_modal_btn.add_theme_stylebox_override("hover", h_hover_box)
	help_modal_btn.add_theme_stylebox_override("pressed", h_press_box)
	help_modal_btn.add_theme_stylebox_override("focus", h_norm_box)

	help_modal_btn.pressed.connect(_on_hud_help_pressed)
	top_left.add_child(help_modal_btn)

	# Temporary FPS / Frame Counter Pill for diagnostics
	_setup_fps_counter(top_left)

	safe_margin.add_child(top_left)


func _setup_fps_counter(parent_container: HBoxContainer) -> void:
	var fps_panel = PanelContainer.new()
	fps_panel.name = "FPSCounterPanel"
	var sb = StyleBoxFlat.new()
	sb.bg_color = Color(0.10, 0.13, 0.18, 0.88)
	sb.border_color = Color(0.24, 0.32, 0.44, 0.85)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	fps_panel.add_theme_stylebox_override("panel", sb)

	fps_label = Label.new()
	fps_label.name = "FPSLabel"
	fps_label.text = "FPS: -- (0.0 ms)"
	var font = _load_roblox_font()
	if font:
		fps_label.add_theme_font_override("font", font)
	fps_label.add_theme_font_size_override("font_size", 13)
	fps_label.add_theme_color_override("font_color", Color("#4ADE80")) # Green
	fps_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	fps_label.add_theme_constant_override("shadow_offset_y", 1)

	fps_panel.add_child(fps_label)
	parent_container.add_child(fps_panel)


func _update_fps_counter() -> void:
	if not fps_label:
		return
	var fps = Engine.get_frames_per_second()
	var msec = 1000.0 / max(1.0, float(fps))
	fps_label.text = "FPS: %d (%.1f ms)" % [fps, msec]
	if fps >= 55:
		fps_label.add_theme_color_override("font_color", Color("#4ADE80")) # Green
	elif fps >= 30:
		fps_label.add_theme_color_override("font_color", Color("#FACC15")) # Yellow
	else:
		fps_label.add_theme_color_override("font_color", Color("#EF4444")) # Red


# ==========================================
# Leaderboard Setup (Top-Right)
# ==========================================

func _setup_leaderboard() -> void:
	var safe_margin = get_node_or_null("SafeMargin")
	if not safe_margin:
		return

	leaderboard_panel = PanelContainer.new()
	leaderboard_panel.name = "LeaderboardPanel"
	leaderboard_panel.size_flags_horizontal = Control.SIZE_SHRINK_END
	leaderboard_panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	leaderboard_panel.custom_minimum_size = Vector2(340, 0)
	leaderboard_panel.focus_mode = Control.FOCUS_NONE

	var panel_box = _make_flat_box(Color(0.08, 0.10, 0.14, 0.88), Color(0.24, 0.32, 0.44, 0.85), 10, 2, 3, 2, 2, 12, 12, 8, 10)
	leaderboard_panel.add_theme_stylebox_override("panel", panel_box)

	var main_vbox = VBoxContainer.new()
	main_vbox.add_theme_constant_override("separation", 4)

	# Header bar with [TAB] hint
	var header_bar = HBoxContainer.new()
	header_bar.add_theme_constant_override("separation", 6)

	if ResourceLoader.exists("res://assets/ui/icon_trophy.png"):
		var tr_icon = TextureRect.new()
		tr_icon.texture = load("res://assets/ui/icon_trophy.png")
		tr_icon.custom_minimum_size = Vector2(18, 18)
		tr_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		header_bar.add_child(tr_icon)

	var title_lbl = Label.new()
	title_lbl.text = "LEADERBOARD"
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.add_theme_color_override("font_color", Color(1.0, 0.84, 0.25, 1.0))
	title_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	title_lbl.add_theme_constant_override("shadow_offset_y", 1)
	title_lbl.add_theme_font_size_override("font_size", 14)
	if _load_roblox_font():
		title_lbl.add_theme_font_override("font", _load_roblox_font())
	header_bar.add_child(title_lbl)

	var tab_hint_btn = Button.new()
	tab_hint_btn.text = "[TAB]"
	tab_hint_btn.flat = true
	tab_hint_btn.focus_mode = Control.FOCUS_NONE
	tab_hint_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	tab_hint_btn.add_theme_color_override("font_color", Color(0.65, 0.75, 0.88, 0.8))
	tab_hint_btn.add_theme_font_size_override("font_size", 11)
	tab_hint_btn.pressed.connect(toggle_leaderboard)
	header_bar.add_child(tab_hint_btn)

	main_vbox.add_child(header_bar)

	# Column titles
	var col_header = HBoxContainer.new()
	col_header.add_theme_constant_override("separation", 6)

	var col_player = Label.new()
	col_player.text = "PLAYER"
	col_player.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col_player.add_theme_color_override("font_color", Color(0.60, 0.68, 0.78, 1.0))
	col_player.add_theme_font_size_override("font_size", 11)
	col_header.add_child(col_player)

	var col_reb = Label.new()
	col_reb.text = "REBIRTH"
	col_reb.custom_minimum_size = Vector2(55, 0)
	col_reb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col_reb.add_theme_color_override("font_color", Color(0.60, 0.68, 0.78, 1.0))
	col_reb.add_theme_font_size_override("font_size", 11)
	col_header.add_child(col_reb)

	var col_str = Label.new()
	col_str.text = "STRENGTH"
	col_str.custom_minimum_size = Vector2(65, 0)
	col_str.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	col_str.add_theme_color_override("font_color", Color(0.60, 0.68, 0.78, 1.0))
	col_str.add_theme_font_size_override("font_size", 11)
	col_header.add_child(col_str)

	var col_cash = Label.new()
	col_cash.text = "CASH"
	col_cash.custom_minimum_size = Vector2(65, 0)
	col_cash.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	col_cash.add_theme_color_override("font_color", Color(0.60, 0.68, 0.78, 1.0))
	col_cash.add_theme_font_size_override("font_size", 11)
	col_header.add_child(col_cash)

	main_vbox.add_child(col_header)

	# Divider line
	var sep = HSeparator.new()
	var sep_box = StyleBoxLine.new()
	sep_box.color = Color(0.25, 0.35, 0.48, 0.6)
	sep_box.thickness = 1
	sep.add_theme_stylebox_override("separator", sep_box)
	main_vbox.add_child(sep)

	# Dynamic rows container
	leaderboard_rows_vbox = VBoxContainer.new()
	leaderboard_rows_vbox.add_theme_constant_override("separation", 3)
	main_vbox.add_child(leaderboard_rows_vbox)

	leaderboard_panel.add_child(main_vbox)
	safe_margin.add_child(leaderboard_panel)


func toggle_leaderboard() -> void:
	if leaderboard_panel:
		leaderboard_panel.visible = not leaderboard_panel.visible


func refresh_leaderboard() -> void:
	if not leaderboard_rows_vbox:
		return

	# Clear previous rows
	for child in leaderboard_rows_vbox.get_children():
		child.queue_free()

	var nm = get_node_or_null("/root/NetworkManager")
	var player_list: Array = []
	var my_peer_id = multiplayer.get_unique_id() if (multiplayer and multiplayer.has_multiplayer_peer()) else 1

	if nm and nm.players.size() > 0:
		for pid in nm.players:
			var pdata = nm.players[pid]
			player_list.append({
				"peer_id": pid,
				"name": pdata.get("name", "Player_%d" % pid),
				"color": pdata.get("color", Color.WHITE),
				"is_host": pdata.get("is_host", (pid == 1)),
				"strength": pdata.get("strength", 0),
				"coins": pdata.get("coins", 0),
				"rebirths": pdata.get("rebirths", 0)
			})
	else:
		# Offline singleplayer fallback
		var gs = get_node_or_null("/root/GlobalScript")
		var p_name = nm.player_name if nm else "Player"
		var p_color = nm.player_skin_color if nm else Color(0.96, 0.80, 0.18, 1.0)
		player_list.append({
			"peer_id": 1,
			"name": p_name,
			"color": p_color,
			"is_host": true,
			"strength": gs.strength if gs else 0,
			"coins": gs.coins if gs else 0,
			"rebirths": gs.rebirths if gs else 0
		})

	# Sort descending: Rebirths -> Strength -> Coins -> Name
	player_list.sort_custom(func(a, b):
		if a["rebirths"] != b["rebirths"]:
			return a["rebirths"] > b["rebirths"]
		if a["strength"] != b["strength"]:
			return a["strength"] > b["strength"]
		if a["coins"] != b["coins"]:
			return a["coins"] > b["coins"]
		return a["name"] < b["name"]
	)

	var font = _load_roblox_font()

	# Populate rows
	for i in range(player_list.size()):
		var pinfo = player_list[i]
		var is_local = (pinfo["peer_id"] == my_peer_id)

		var row_panel = PanelContainer.new()
		var row_bg = Color(0.20, 0.32, 0.48, 0.5) if is_local else (Color(0.14, 0.18, 0.24, 0.4) if (i % 2 == 0) else Color(0.10, 0.12, 0.18, 0.25))
		var row_border = Color(0.95, 0.80, 0.20, 0.85) if is_local else Color.TRANSPARENT
		var r_box = _make_flat_box(row_bg, row_border, 6, 1 if is_local else 0, 1 if is_local else 0, 1 if is_local else 0, 1 if is_local else 0, 6, 6, 3, 3)
		row_panel.add_theme_stylebox_override("panel", r_box)

		var row = HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)

		# Avatar color swatch
		var swatch = ColorRect.new()
		swatch.custom_minimum_size = Vector2(10, 10)
		swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		swatch.color = pinfo["color"]
		row.add_child(swatch)

		# Crown icon for host
		if pinfo["is_host"] and ResourceLoader.exists("res://assets/ui/icon_crown.png"):
			var cr_icon = TextureRect.new()
			cr_icon.texture = load("res://assets/ui/icon_crown.png")
			cr_icon.custom_minimum_size = Vector2(14, 14)
			cr_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			cr_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			cr_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			row.add_child(cr_icon)

		# Name label
		var name_lbl = Label.new()
		var disp_name = pinfo["name"]
		if pinfo["is_host"] and not ResourceLoader.exists("res://assets/ui/icon_crown.png"):
			disp_name = "[HOST] " + disp_name
		if is_local:
			disp_name += " (You)"
		name_lbl.text = disp_name
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_lbl.clip_text = true
		name_lbl.add_theme_color_override("font_color", Color(1.0, 0.94, 0.50, 1.0) if is_local else Color.WHITE)
		name_lbl.add_theme_font_size_override("font_size", 12)
		if font:
			name_lbl.add_theme_font_override("font", font)
		row.add_child(name_lbl)

		# Rebirth label
		var reb_lbl = Label.new()
		reb_lbl.text = str(pinfo["rebirths"])
		reb_lbl.custom_minimum_size = Vector2(55, 0)
		reb_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		reb_lbl.add_theme_color_override("font_color", Color(0.85, 0.88, 0.95, 1.0))
		reb_lbl.add_theme_font_size_override("font_size", 12)
		if font:
			reb_lbl.add_theme_font_override("font", font)
		row.add_child(reb_lbl)

		# Strength label
		var str_lbl = Label.new()
		str_lbl.text = _format_number(pinfo["strength"])
		str_lbl.custom_minimum_size = Vector2(65, 0)
		str_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		str_lbl.add_theme_color_override("font_color", Color(1.0, 0.84, 0.25, 1.0))
		str_lbl.add_theme_font_size_override("font_size", 12)
		if font:
			str_lbl.add_theme_font_override("font", font)
		row.add_child(str_lbl)

		# Cash label
		var cash_lbl = Label.new()
		cash_lbl.text = "$%s" % _format_number(pinfo["coins"])
		cash_lbl.custom_minimum_size = Vector2(65, 0)
		cash_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		cash_lbl.add_theme_color_override("font_color", Color(0.45, 0.98, 0.40, 1.0))
		cash_lbl.add_theme_font_size_override("font_size", 12)
		if font:
			cash_lbl.add_theme_font_override("font", font)
		row.add_child(cash_lbl)

		row_panel.add_child(row)
		leaderboard_rows_vbox.add_child(row_panel)


# ==========================================
# Modals & Toast Setup
# ==========================================

func _setup_modals_and_toast() -> void:
	var font = _load_roblox_font()

	# 1. Quit Confirmation Modal
	quit_confirm_modal = Control.new()
	quit_confirm_modal.name = "QuitConfirmModal"
	quit_confirm_modal.anchors_preset = Control.PRESET_FULL_RECT
	quit_confirm_modal.anchor_right = 1.0
	quit_confirm_modal.anchor_bottom = 1.0
	quit_confirm_modal.visible = false
	quit_confirm_modal.mouse_filter = Control.MOUSE_FILTER_STOP

	var q_backdrop = ColorRect.new()
	q_backdrop.anchors_preset = Control.PRESET_FULL_RECT
	q_backdrop.anchor_right = 1.0
	q_backdrop.anchor_bottom = 1.0
	q_backdrop.color = Color(0, 0, 0, 0.65)
	quit_confirm_modal.add_child(q_backdrop)

	var q_panel = PanelContainer.new()
	q_panel.custom_minimum_size = Vector2(420, 220)
	q_panel.anchors_preset = Control.PRESET_CENTER
	q_panel.anchor_left = 0.5
	q_panel.anchor_top = 0.5
	q_panel.anchor_right = 0.5
	q_panel.anchor_bottom = 0.5
	q_panel.offset_left = -210
	q_panel.offset_top = -110
	q_panel.offset_right = 210
	q_panel.offset_bottom = 110
	var q_panel_box = _make_flat_box(Color(0.10, 0.12, 0.16, 0.98), Color(0.35, 0.45, 0.60, 0.9), 12, 3, 4, 3, 3, 20, 20, 18, 18)
	q_panel.add_theme_stylebox_override("panel", q_panel_box)

	var q_vbox = VBoxContainer.new()
	q_vbox.add_theme_constant_override("separation", 14)
	q_vbox.alignment = BoxContainer.ALIGNMENT_CENTER

	var q_title = Label.new()
	q_title.text = "LEAVE GAME?"
	q_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	q_title.add_theme_color_override("font_color", Color(1.0, 0.35, 0.35, 1.0))
	q_title.add_theme_font_size_override("font_size", 22)
	q_title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	q_title.add_theme_constant_override("shadow_offset_y", 2)
	if font:
		q_title.add_theme_font_override("font", font)
	q_vbox.add_child(q_title)

	var q_desc = Label.new()
	q_desc.text = "Are you sure you want to leave?\nYour coins, strength and upgrades are saved!"
	q_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	q_desc.add_theme_color_override("font_color", Color(0.85, 0.88, 0.92, 1.0))
	q_desc.add_theme_font_size_override("font_size", 14)
	if font:
		q_desc.add_theme_font_override("font", font)
	q_vbox.add_child(q_desc)

	var q_btn_hbox = HBoxContainer.new()
	q_btn_hbox.add_theme_constant_override("separation", 16)
	q_btn_hbox.alignment = BoxContainer.ALIGNMENT_CENTER

	var cancel_btn = Button.new()
	cancel_btn.text = "CANCEL"
	cancel_btn.custom_minimum_size = Vector2(140, 42)
	cancel_btn.focus_mode = Control.FOCUS_NONE
	cancel_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if font:
		cancel_btn.add_theme_font_override("font", font)
	cancel_btn.add_theme_font_size_override("font_size", 15)
	var c_box = _make_flat_box(Color(0.24, 0.28, 0.36, 1.0), Color(0.16, 0.19, 0.25, 1.0), 8, 1, 4, 1, 1, 12, 12, 6, 6)
	var c_h_box = _make_flat_box(Color(0.30, 0.35, 0.45, 1.0), Color(0.20, 0.24, 0.32, 1.0), 8, 1, 4, 1, 1, 12, 12, 6, 6)
	cancel_btn.add_theme_stylebox_override("normal", c_box)
	cancel_btn.add_theme_stylebox_override("hover", c_h_box)
	cancel_btn.add_theme_stylebox_override("pressed", c_box)
	cancel_btn.pressed.connect(func(): quit_confirm_modal.visible = false)
	q_btn_hbox.add_child(cancel_btn)

	var confirm_btn = Button.new()
	confirm_btn.text = "LEAVE GAME"
	confirm_btn.custom_minimum_size = Vector2(150, 42)
	confirm_btn.focus_mode = Control.FOCUS_NONE
	confirm_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if font:
		confirm_btn.add_theme_font_override("font", font)
	confirm_btn.add_theme_font_size_override("font_size", 15)
	var l_box = _make_flat_box(Color(0.85, 0.22, 0.22, 1.0), Color(0.55, 0.12, 0.12, 1.0), 8, 1, 4, 1, 1, 12, 12, 6, 6)
	var l_h_box = _make_flat_box(Color(0.95, 0.28, 0.28, 1.0), Color(0.65, 0.15, 0.15, 1.0), 8, 1, 4, 1, 1, 12, 12, 6, 6)
	confirm_btn.add_theme_stylebox_override("normal", l_box)
	confirm_btn.add_theme_stylebox_override("hover", l_h_box)
	confirm_btn.add_theme_stylebox_override("pressed", l_box)
	confirm_btn.pressed.connect(_on_confirm_leave)
	q_btn_hbox.add_child(confirm_btn)

	q_vbox.add_child(q_btn_hbox)
	q_panel.add_child(q_vbox)
	quit_confirm_modal.add_child(q_panel)
	add_child(quit_confirm_modal)

	# 2. Host Left Alert Modal
	host_left_modal = Control.new()
	host_left_modal.name = "HostLeftModal"
	host_left_modal.anchors_preset = Control.PRESET_FULL_RECT
	host_left_modal.anchor_right = 1.0
	host_left_modal.anchor_bottom = 1.0
	host_left_modal.visible = false
	host_left_modal.mouse_filter = Control.MOUSE_FILTER_STOP

	var h_backdrop = ColorRect.new()
	h_backdrop.anchors_preset = Control.PRESET_FULL_RECT
	h_backdrop.anchor_right = 1.0
	h_backdrop.anchor_bottom = 1.0
	h_backdrop.color = Color(0, 0, 0, 0.78)
	host_left_modal.add_child(h_backdrop)

	var h_panel = PanelContainer.new()
	h_panel.custom_minimum_size = Vector2(460, 240)
	h_panel.anchors_preset = Control.PRESET_CENTER
	h_panel.anchor_left = 0.5
	h_panel.anchor_top = 0.5
	h_panel.anchor_right = 0.5
	h_panel.anchor_bottom = 0.5
	h_panel.offset_left = -230
	h_panel.offset_top = -120
	h_panel.offset_right = 230
	h_panel.offset_bottom = 120
	var h_panel_box = _make_flat_box(Color(0.12, 0.14, 0.18, 0.98), Color(1.0, 0.75, 0.15, 0.9), 12, 3, 4, 3, 3, 24, 24, 20, 20)
	h_panel.add_theme_stylebox_override("panel", h_panel_box)

	var h_vbox = VBoxContainer.new()
	h_vbox.add_theme_constant_override("separation", 16)
	h_vbox.alignment = BoxContainer.ALIGNMENT_CENTER

	var h_title = Label.new()
	h_title.text = "HOST LEFT THE GAME"
	h_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h_title.add_theme_color_override("font_color", Color(1.0, 0.80, 0.20, 1.0))
	h_title.add_theme_font_size_override("font_size", 22)
	h_title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	h_title.add_theme_constant_override("shadow_offset_y", 2)
	if font:
		h_title.add_theme_font_override("font", font)
	h_vbox.add_child(h_title)

	host_left_countdown_label = Label.new()
	host_left_countdown_label.text = "The host has ended the match.\nReturning to Main Menu in 3 seconds..."
	host_left_countdown_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	host_left_countdown_label.add_theme_color_override("font_color", Color(0.90, 0.92, 0.96, 1.0))
	host_left_countdown_label.add_theme_font_size_override("font_size", 15)
	if font:
		host_left_countdown_label.add_theme_font_override("font", font)
	h_vbox.add_child(host_left_countdown_label)

	var return_now_btn = Button.new()
	return_now_btn.text = "RETURN TO MENU NOW"
	return_now_btn.custom_minimum_size = Vector2(240, 44)
	return_now_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return_now_btn.focus_mode = Control.FOCUS_NONE
	return_now_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if font:
		return_now_btn.add_theme_font_override("font", font)
	return_now_btn.add_theme_font_size_override("font_size", 15)
	var r_box = _make_flat_box(Color(0.20, 0.65, 0.35, 1.0), Color(0.12, 0.42, 0.22, 1.0), 8, 1, 4, 1, 1, 16, 16, 8, 8)
	var r_h_box = _make_flat_box(Color(0.25, 0.75, 0.40, 1.0), Color(0.15, 0.50, 0.26, 1.0), 8, 1, 4, 1, 1, 16, 16, 8, 8)
	return_now_btn.add_theme_stylebox_override("normal", r_box)
	return_now_btn.add_theme_stylebox_override("hover", r_h_box)
	return_now_btn.add_theme_stylebox_override("pressed", r_box)
	return_now_btn.pressed.connect(_return_to_main_menu)
	h_vbox.add_child(return_now_btn)

	h_panel.add_child(h_vbox)
	host_left_modal.add_child(h_panel)
	add_child(host_left_modal)

	# 3. Toast / Announcement Banner
	toast_banner = PanelContainer.new()
	toast_banner.name = "ToastBanner"
	toast_banner.anchors_preset = Control.PRESET_TOP_WIDE
	toast_banner.anchor_left = 0.5
	toast_banner.anchor_top = 0.0
	toast_banner.anchor_right = 0.5
	toast_banner.anchor_bottom = 0.0
	toast_banner.offset_left = -220
	toast_banner.offset_top = 75
	toast_banner.offset_right = 220
	toast_banner.offset_bottom = 120
	toast_banner.modulate = Color(1, 1, 1, 0)
	toast_banner.visible = false
	toast_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var toast_box = _make_flat_box(Color(0.10, 0.13, 0.18, 0.94), Color(0.35, 0.65, 0.95, 0.9), 20, 2, 2, 2, 2, 20, 20, 8, 8)
	toast_banner.add_theme_stylebox_override("panel", toast_box)

	toast_label = Label.new()
	toast_label.text = "Player has left the game"
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	toast_label.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 1.0))
	toast_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	toast_label.add_theme_constant_override("shadow_offset_y", 1)
	toast_label.add_theme_font_size_override("font_size", 14)
	if font:
		toast_label.add_theme_font_override("font", font)
	toast_banner.add_child(toast_label)
	add_child(toast_banner)

	# 4. In-Game Help & Controls Modal
	in_game_help_modal = Control.new()
	in_game_help_modal.name = "InGameHelpModal"
	in_game_help_modal.anchors_preset = Control.PRESET_FULL_RECT
	in_game_help_modal.anchor_right = 1.0
	in_game_help_modal.anchor_bottom = 1.0
	in_game_help_modal.visible = false
	in_game_help_modal.mouse_filter = Control.MOUSE_FILTER_STOP

	var help_backdrop = ColorRect.new()
	help_backdrop.anchors_preset = Control.PRESET_FULL_RECT
	help_backdrop.anchor_right = 1.0
	help_backdrop.anchor_bottom = 1.0
	help_backdrop.color = Color(0, 0, 0, 0.72)
	in_game_help_modal.add_child(help_backdrop)

	var help_panel = PanelContainer.new()
	help_panel.custom_minimum_size = Vector2(560, 480)
	help_panel.anchors_preset = Control.PRESET_CENTER
	help_panel.anchor_left = 0.5
	help_panel.anchor_top = 0.5
	help_panel.anchor_right = 0.5
	help_panel.anchor_bottom = 0.5
	help_panel.offset_left = -280
	help_panel.offset_top = -240
	help_panel.offset_right = 280
	help_panel.offset_bottom = 240
	var hp_box = _make_flat_box(Color(0.10, 0.12, 0.16, 0.98), Color(0.35, 0.55, 0.85, 0.9), 12, 3, 4, 3, 3, 20, 20, 16, 16)
	help_panel.add_theme_stylebox_override("panel", hp_box)

	var hp_vbox = VBoxContainer.new()
	hp_vbox.add_theme_constant_override("separation", 10)

	var hp_title = Label.new()
	hp_title.text = "HOW TO PLAY & CONTROLS"
	hp_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hp_title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.25, 1.0))
	hp_title.add_theme_font_size_override("font_size", 20)
	hp_title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	hp_title.add_theme_constant_override("shadow_offset_y", 2)
	if font:
		hp_title.add_theme_font_override("font", font)
	hp_vbox.add_child(hp_title)

	var hp_scroll = ScrollContainer.new()
	hp_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hp_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED

	var hp_content = VBoxContainer.new()
	hp_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hp_content.add_theme_constant_override("separation", 10)

	hp_content.add_child(_create_help_card(
		"🎮 GAME MODES & OBJECTIVES",
		"• WALL BREAKER: Strike progressive district walls (Wood ➔ Obsidian) to earn Coins & Strength. Buy upgrades and new hammers at the shop booth. Rebirth resets strength for permanent multiplier boosts (+25% per rebirth)!\n• KING OF THE HILL: Sumo duel at high altitude! Knock out opponents with your baseball bat, conquer the central crown hill, and hold it to reach 50 points to win!\n• PARKOUR OBBY: Jump across platform hurdles and treacherous gaps to reach the finish line for huge trophy rewards!",
		Color(0.2, 0.85, 0.4)
	))

	hp_content.add_child(_create_help_card(
		"⌨️ PC KEYBOARD & MOUSE CONTROLS",
		"• W / A / S / D or Arrow Keys : Move Character\n• Spacebar : Jump\n• Left Mouse Button : Hammer Strike / Bat Swing\n• Q Key : Quick-Swap Weapon (Hammer ⇄ Bat)\n• Right Mouse Button (Hold & Drag) : Rotate Camera View\n• Mouse Scroll Wheel : Zoom In / Out\n• Shift Key : Toggle Shift-Lock (Camera Lock)\n• R Key : Reset Camera View behind character\n• Tab Key : Toggle Multiplayer Match Leaderboard\n• Esc Key : Pause / Free Mouse Cursor",
		Color(0.4, 0.7, 1.0)
	))

	hp_content.add_child(_create_help_card(
		"📱 MOBILE & TOUCH CONTROLS",
		"• Virtual Joystick (Bottom-Left) : Touch & drag to move character\n• SLAM 👊 (Bottom-Right) : Attack walls & enemies with equipped weapon\n• JUMP ⬆ (Right) : Jump over walls and gaps\n• SWAP 🔄 (Right) : Switch between Hammer and Baseball Bat\n• RESET 🎥 (Right) : Instantly align camera view behind character\n• Touch & Drag Anywhere : Swipe the screen to rotate and pitch camera\n• Enable Mobile Controls in Settings to play on touchscreen devices!",
		Color(1.0, 0.6, 0.2)
	))

	hp_content.add_child(_create_help_card(
		"💾 SAVE DATA & MULTIPLAYER",
		"• Singleplayer progression (Strength, Coins, Wins, Rebirths, Hammers) is saved automatically to your device.\n• Multiplayer matches start on a clean, fair playing field — singleplayer data is hidden from multiplayer matches to keep competition balanced!",
		Color(0.85, 0.45, 1.0)
	))

	hp_scroll.add_child(hp_content)
	hp_vbox.add_child(hp_scroll)

	var close_btn = Button.new()
	close_btn.text = "CLOSE"
	close_btn.custom_minimum_size = Vector2(160, 38)
	close_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close_btn.focus_mode = Control.FOCUS_NONE
	close_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if font:
		close_btn.add_theme_font_override("font", font)
	close_btn.add_theme_font_size_override("font_size", 14)
	var cl_box = _make_flat_box(Color(0.20, 0.55, 0.85, 1.0), Color(0.12, 0.35, 0.60, 1.0), 8, 1, 4, 1, 1, 16, 16, 6, 6)
	var cl_h_box = _make_flat_box(Color(0.25, 0.65, 0.95, 1.0), Color(0.15, 0.42, 0.70, 1.0), 8, 1, 4, 1, 1, 16, 16, 6, 6)
	close_btn.add_theme_stylebox_override("normal", cl_box)
	close_btn.add_theme_stylebox_override("hover", cl_h_box)
	close_btn.add_theme_stylebox_override("pressed", cl_box)
	close_btn.pressed.connect(func():
		var sm = get_node_or_null("/root/SoundManager")
		if sm: sm.play_ui_click()
		in_game_help_modal.visible = false
	)
	hp_vbox.add_child(close_btn)

	help_panel.add_child(hp_vbox)
	in_game_help_modal.add_child(help_panel)
	add_child(in_game_help_modal)


func _create_help_card(title_text: String, body_text: String, accent_color: Color) -> PanelContainer:
	var pc = PanelContainer.new()
	var pc_sb = _make_flat_box(Color(0.12, 0.16, 0.22, 0.95), accent_color * 0.7, 8, 1, 1, 1, 1, 14, 14, 10, 10)
	pc.add_theme_stylebox_override("panel", pc_sb)

	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)

	var t_lbl = Label.new()
	t_lbl.text = title_text
	t_lbl.add_theme_color_override("font_color", accent_color)
	t_lbl.add_theme_font_size_override("font_size", 14)
	var font = _load_roblox_font()
	if font:
		t_lbl.add_theme_font_override("font", font)
	v.add_child(t_lbl)

	var b_lbl = Label.new()
	b_lbl.text = body_text
	b_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b_lbl.add_theme_color_override("font_color", Color(0.88, 0.92, 0.96, 1.0))
	b_lbl.add_theme_font_size_override("font_size", 12)
	b_lbl.add_theme_constant_override("line_spacing", 3)
	if font:
		b_lbl.add_theme_font_override("font", font)
	v.add_child(b_lbl)

	pc.add_child(v)
	return pc


func _on_hud_help_pressed() -> void:
	var sm = get_node_or_null("/root/SoundManager")
	if sm:
		sm.play_ui_click()
	if in_game_help_modal:
		in_game_help_modal.visible = not in_game_help_modal.visible


func show_toast(msg: String) -> void:
	if not toast_banner or not toast_label:
		return
	toast_label.text = msg
	toast_banner.visible = true

	if toast_tween and toast_tween.is_valid():
		toast_tween.kill()

	toast_banner.modulate = Color(1, 1, 1, 0)
	toast_tween = create_tween()
	toast_tween.tween_property(toast_banner, "modulate:a", 1.0, 0.25)
	toast_tween.tween_interval(3.2)
	toast_tween.tween_property(toast_banner, "modulate:a", 0.0, 0.45)
	toast_tween.tween_callback(func(): if toast_banner: toast_banner.visible = false)


func show_host_left_modal(msg: String) -> void:
	if not msg.strip_edges().is_empty():
		host_left_custom_msg = msg.strip_edges()
	if quit_confirm_modal:
		quit_confirm_modal.visible = false
	if host_left_modal:
		host_left_modal.visible = true
	host_left_timer = 3.0
	_update_host_left_countdown()


func _update_host_left_countdown() -> void:
	if host_left_countdown_label:
		var sec = max(1, int(ceil(host_left_timer)))
		host_left_countdown_label.text = "%s\nReturning to Main Menu in %d..." % [host_left_custom_msg, sec]


func _on_leave_btn_pressed() -> void:
	if quit_confirm_modal:
		quit_confirm_modal.visible = true


func _on_confirm_leave() -> void:
	if quit_confirm_modal:
		quit_confirm_modal.visible = false
	var nm = get_node_or_null("/root/NetworkManager")
	if nm:
		nm.quit_to_main_menu()
	else:
		get_tree().change_scene_to_file("res://Scenes/main_menu.tscn")


func _return_to_main_menu() -> void:
	host_left_timer = -1.0
	var nm = get_node_or_null("/root/NetworkManager")
	if nm:
		nm.leave_lobby()
	get_tree().change_scene_to_file("res://Scenes/main_menu.tscn")


func _connect_network_signals() -> void:
	var nm = get_node_or_null("/root/NetworkManager")
	if not nm:
		return

	if not nm.player_stats_updated.is_connected(_on_player_stats_updated):
		nm.player_stats_updated.connect(_on_player_stats_updated)
	if not nm.lobby_updated.is_connected(_on_lobby_updated):
		nm.lobby_updated.connect(_on_lobby_updated)
	if not nm.player_left_announced.is_connected(_on_player_left_announced):
		nm.player_left_announced.connect(_on_player_left_announced)
	if not nm.host_left_game.is_connected(_on_host_left_game):
		nm.host_left_game.connect(_on_host_left_game)


func _on_player_stats_updated(_peer_id: int, _strength: int, _coins: int, _rebirths: int) -> void:
	refresh_leaderboard()


func _on_lobby_updated(_players: Dictionary) -> void:
	refresh_leaderboard()


func _on_player_left_announced(p_name: String) -> void:
	show_toast("%s has left the game" % p_name)
	refresh_leaderboard()


func _on_host_left_game(msg: String) -> void:
	if _host_left_handled:
		return
	_host_left_handled = true
	show_host_left_modal(msg)


func _sync_my_stats_to_network() -> void:
	var nm = get_node_or_null("/root/NetworkManager")
	var gs = get_node_or_null("/root/GlobalScript")
	if nm and gs:
		nm.update_my_stats(gs.strength, gs.coins, gs.rebirths)
