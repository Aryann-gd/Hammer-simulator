extends Node3D

## MainMenu Controller
## Manages singleplayer start with gamemode selection, multiplayer host/join, waiting lobby roster,
## dynamic gamemode switching, duplicate name rejection feedback, and character customization with live 3D preview.

@onready var orbit_pivot: Node3D = $BackgroundWorld/OrbitCameraPivot
@onready var preview_char: Node3D = $UI/MainContainer/HBox/LeftColumn/PreviewContainer/SubViewport/PreviewCharacter
@onready var preview_nametag: Label3D = $UI/MainContainer/HBox/LeftColumn/PreviewContainer/SubViewport/PreviewCharacter/PreviewNameTag

# Panels
@onready var right_column: Control = $UI/MainContainer/HBox/RightColumn
@onready var main_panel: Control = $UI/MainContainer/HBox/RightColumn/MainPanel
@onready var multiplayer_panel: Control = $UI/MainContainer/HBox/RightColumn/MultiplayerPanel
@onready var waiting_panel: Control = $UI/MainContainer/HBox/RightColumn/WaitingPanel

# Gamemode Panel (Created dynamically)
var gamemode_panel: NinePatchRect = null
var gamemode_selection_context: String = "singleplayer" # "singleplayer", "host", or "host_in_waiting"

# Settings Panel (Created dynamically)
var settings_panel: NinePatchRect = null
var bgm_toggle_btn: Button = null
var sfx_toggle_btn: Button = null
var mobile_toggle_btn: Button = null

# Help Panel (Created dynamically)
var help_panel: NinePatchRect = null

# Main Panel inputs
@onready var name_input: LineEdit = $UI/MainContainer/HBox/RightColumn/MainPanel/VBox/CustomizationCard/VBox/NameHBox/NameInput
@onready var color_picker_btn: ColorPickerButton = $UI/MainContainer/HBox/RightColumn/MainPanel/VBox/CustomizationCard/VBox/SkinHBox/ColorPickerButton
@onready var color_presets_grid: GridContainer = $UI/MainContainer/HBox/RightColumn/MainPanel/VBox/CustomizationCard/VBox/SkinHBox/PresetsGrid

# Multiplayer Panel inputs
@onready var host_port_input: LineEdit = $UI/MainContainer/HBox/RightColumn/MultiplayerPanel/VBox/HostCard/VBox/PortHBox/HostPortInput
@onready var join_ip_input: LineEdit = $UI/MainContainer/HBox/RightColumn/MultiplayerPanel/VBox/JoinCard/VBox/IPHBox/JoinIPInput
@onready var join_port_input: LineEdit = $UI/MainContainer/HBox/RightColumn/MultiplayerPanel/VBox/JoinCard/VBox/PortHBox/JoinPortInput
@onready var multi_error_label: Label = $UI/MainContainer/HBox/RightColumn/MultiplayerPanel/VBox/ErrorLabel

# Waiting Panel inputs
@onready var waiting_room_title: Label = $UI/MainContainer/HBox/RightColumn/WaitingPanel/VBox/HeaderHBox/Title
@onready var players_list_vbox: VBoxContainer = $UI/MainContainer/HBox/RightColumn/WaitingPanel/VBox/Scroll/PlayersListVBox
@onready var host_start_btn: TextureButton = $UI/MainContainer/HBox/RightColumn/WaitingPanel/VBox/BottomHBox/HostStartBtn
@onready var client_waiting_label: Label = $UI/MainContainer/HBox/RightColumn/WaitingPanel/VBox/BottomHBox/ClientWaitingLabel

# Waiting Panel Gamemode Indicator
var waiting_gamemode_label: Label = null
var waiting_change_mode_btn: Button = null

const PRESET_COLORS = [
	Color("#F5CD2F"), # Classic Roblox Yellow
	Color("#FFE4B5"), # Light / Pale
	Color("#F3B284"), # Peach / Tan
	Color("#C89D66"), # Warm Caramel
	Color("#7A4B29"), # Deep Brown
	Color("#38BDF8"), # Neon Cyan
	Color("#4ADE80"), # Slime Green
	Color("#C084FC")  # Vibrant Violet
]

var pulse_time: float = 0.0


func _ready() -> void:
	# NetworkManager signal hookups
	if Engine.has_singleton("NetworkManager") or get_node_or_null("/root/NetworkManager"):
		NetworkManager.lobby_updated.connect(_on_lobby_updated)
		NetworkManager.connection_failed.connect(_on_connection_failed)
		NetworkManager.player_rejected.connect(_on_player_rejected)
		NetworkManager.game_started.connect(_on_game_started)
		NetworkManager.gamemode_changed.connect(_on_gamemode_changed)

	# Setup initial name and skin
	var initial_name = NetworkManager.player_name if (Engine.has_singleton("NetworkManager") or get_node_or_null("/root/NetworkManager")) else "Robloxian"
	var initial_color = NetworkManager.player_skin_color if (Engine.has_singleton("NetworkManager") or get_node_or_null("/root/NetworkManager")) else Color("#F5CD2F")

	if name_input:
		name_input.text = initial_name
		name_input.text_changed.connect(_on_name_text_changed)

	if color_picker_btn:
		color_picker_btn.color = initial_color
		color_picker_btn.color_changed.connect(_on_custom_color_changed)

	_setup_skin_preset_buttons()
	_update_preview_character(initial_name, initial_color)

	_setup_gamemode_panel()
	_setup_settings_panel()
	_setup_help_panel()
	_setup_waiting_gamemode_indicator()

	_show_panel(main_panel)


func _process(delta: float) -> void:
	# Continuous 3D orbit for scenic lobby background
	if orbit_pivot:
		orbit_pivot.rotate_y(delta * 0.06)

	# Gentle slow rotation for preview character
	if preview_char:
		preview_char.rotate_y(delta * 0.35)

	# Client waiting indicator pulse
	if client_waiting_label and client_waiting_label.visible:
		pulse_time += delta * 4.0
		client_waiting_label.modulate.a = 0.5 + 0.5 * sin(pulse_time)


func _setup_skin_preset_buttons() -> void:
	if not color_presets_grid:
		return

	for child in color_presets_grid.get_children():
		child.queue_free()

	for color in PRESET_COLORS:
		var btn = Button.new()
		btn.custom_minimum_size = Vector2(30, 30)
		btn.flat = false
		
		var sb = StyleBoxFlat.new()
		sb.bg_color = color
		sb.set_corner_radius_all(6)
		sb.set_border_width_all(2)
		sb.border_color = Color(1, 1, 1, 0.8)
		btn.add_theme_stylebox_override("normal", sb)
		
		var sb_hover = StyleBoxFlat.new()
		sb_hover.bg_color = color.lightened(0.15)
		sb_hover.set_corner_radius_all(6)
		sb_hover.set_border_width_all(3)
		sb_hover.border_color = Color(1, 1, 1, 1.0)
		btn.add_theme_stylebox_override("hover", sb_hover)

		btn.pressed.connect(func():
			_on_skin_color_selected(color)
		)
		color_presets_grid.add_child(btn)


func _on_name_text_changed(new_text: String) -> void:
	var trimmed = new_text.strip_edges()
	if trimmed.is_empty():
		trimmed = "Robloxian"
	if Engine.has_singleton("NetworkManager") or get_node_or_null("/root/NetworkManager"):
		NetworkManager.set_local_player(trimmed, NetworkManager.player_skin_color)
	_update_preview_character(trimmed, NetworkManager.player_skin_color if get_node_or_null("/root/NetworkManager") else Color("#F5CD2F"))


func _on_skin_color_selected(color: Color) -> void:
	if color_picker_btn:
		color_picker_btn.color = color
	if Engine.has_singleton("NetworkManager") or get_node_or_null("/root/NetworkManager"):
		NetworkManager.set_local_player(NetworkManager.player_name, color)
	_update_preview_character(NetworkManager.player_name if get_node_or_null("/root/NetworkManager") else "Robloxian", color)


func _on_custom_color_changed(color: Color) -> void:
	_on_skin_color_selected(color)


func _update_preview_character(p_name: String, p_color: Color) -> void:
	if preview_nametag:
		preview_nametag.text = p_name
		if Engine.has_singleton("GlobalScript") or get_node_or_null("/root/GlobalScript"):
			if GlobalScript.roblox_font:
				preview_nametag.font = GlobalScript.roblox_font

	if preview_char:
		var mesh_inst: MeshInstance3D = preview_char.find_child("RobloxMesh", true, false)
		if mesh_inst:
			var skin_mat = StandardMaterial3D.new()
			skin_mat.albedo_color = p_color
			skin_mat.roughness = 0.5
			mesh_inst.set_surface_override_material(1, skin_mat)

			var face_shader = load("res://assets/shaders/character_face_blend.gdshader")
			if face_shader:
				var face_mat = ShaderMaterial.new()
				face_mat.shader = face_shader
				face_mat.set_shader_parameter("skin_color", p_color)
				var face_tex = load("res://assets/textures/roblox_face_smirk.png")
				if face_tex:
					face_mat.set_shader_parameter("face_tex", face_tex)
				mesh_inst.set_surface_override_material(2, face_mat)

		var anim_player: AnimationPlayer = preview_char.find_child("AnimationPlayer", true, false)
		if anim_player:
			if anim_player.has_animation("idle") and not anim_player.is_playing():
				var anim = anim_player.get_animation("idle")
				anim.loop_mode = Animation.LOOP_LINEAR
				anim_player.play("idle")


func _show_panel(active_panel: Control) -> void:
	main_panel.visible = (active_panel == main_panel)
	multiplayer_panel.visible = (active_panel == multiplayer_panel)
	waiting_panel.visible = (active_panel == waiting_panel)
	if gamemode_panel:
		gamemode_panel.visible = (active_panel == gamemode_panel)
	if settings_panel:
		settings_panel.visible = (active_panel == settings_panel)
	if help_panel:
		help_panel.visible = (active_panel == help_panel)
	if multi_error_label:
		multi_error_label.visible = false


# ==========================================
# Gamemode Selection System
# ==========================================

func _setup_gamemode_panel() -> void:
	if not right_column:
		return

	gamemode_panel = NinePatchRect.new()
	gamemode_panel.name = "GamemodePanel"
	gamemode_panel.anchors_preset = Control.PRESET_FULL_RECT
	gamemode_panel.anchor_right = 1.0
	gamemode_panel.anchor_bottom = 1.0
	gamemode_panel.visible = false

	var modal_tex = load("res://assets/ui/modal_charcoal.png")
	if modal_tex:
		gamemode_panel.texture = modal_tex
		gamemode_panel.patch_margin_left = 16
		gamemode_panel.patch_margin_top = 16
		gamemode_panel.patch_margin_right = 16
		gamemode_panel.patch_margin_bottom = 16

	var vbox = VBoxContainer.new()
	vbox.anchors_preset = Control.PRESET_FULL_RECT
	vbox.anchor_right = 1.0
	vbox.anchor_bottom = 1.0
	vbox.offset_left = 20
	vbox.offset_top = 16
	vbox.offset_right = -20
	vbox.offset_bottom = -16
	vbox.add_theme_constant_override("separation", 10)

	# Header with Back button and Title
	var header_hbox = HBoxContainer.new()
	header_hbox.add_theme_constant_override("separation", 10)

	var back_btn = Button.new()
	back_btn.text = "◀ BACK"
	back_btn.custom_minimum_size = Vector2(90, 38)
	back_btn.focus_mode = Control.FOCUS_NONE
	back_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var b_box = StyleBoxFlat.new()
	b_box.bg_color = Color(0.85, 0.22, 0.22, 1.0)
	b_box.set_corner_radius_all(6)
	back_btn.add_theme_stylebox_override("normal", b_box)
	back_btn.pressed.connect(_on_gamemode_back_pressed)
	header_hbox.add_child(back_btn)

	var title_lbl = Label.new()
	title_lbl.text = "SELECT GAMEMODE"
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.2, 1.0))
	title_lbl.add_theme_font_size_override("font_size", 24)
	if Engine.has_singleton("GlobalScript") or get_node_or_null("/root/GlobalScript"):
		if GlobalScript.roblox_font:
			title_lbl.add_theme_font_override("font", GlobalScript.roblox_font)
			back_btn.add_theme_font_override("font", GlobalScript.roblox_font)
	header_hbox.add_child(title_lbl)
	vbox.add_child(header_hbox)

	var sep = HSeparator.new()
	vbox.add_child(sep)

	# Scroll container for mode cards
	var scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var cards_vbox = VBoxContainer.new()
	cards_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cards_vbox.add_theme_constant_override("separation", 10)

	var modes_data = [
		{
			"id": NetworkManager.GameMode.WALL_BREAKER,
			"title": "WALL BREAKER (CLASSIC)",
			"icon": "res://assets/ui/icon_hammer.png",
			"image": "res://assets/ui/gamemodes/mode_wall_breaker.png",
			"badge": "CLASSIC SIMULATOR",
			"badge_color": Color("#4ADE80")
		},
		{
			"id": NetworkManager.GameMode.KING_OF_THE_HILL,
			"title": "KING OF THE HILL",
			"icon": "res://assets/ui/icon_crown.png",
			"image": "res://assets/ui/gamemodes/mode_koth.png",
			"badge": "PVP SUMO (AI BOTS)",
			"badge_color": Color("#38BDF8")
		},
		{
			"id": NetworkManager.GameMode.OBBY,
			"title": "PARKOUR OBBY",
			"icon": "res://assets/ui/icon_runner.png",
			"image": "res://assets/ui/gamemodes/mode_obby.png",
			"badge": "OBSTACLE COURSE",
			"badge_color": Color("#C084FC")
		}
	]

	for m in modes_data:
		var card = _create_gamemode_card(m)
		cards_vbox.add_child(card)

	scroll.add_child(cards_vbox)
	vbox.add_child(scroll)

	gamemode_panel.add_child(vbox)
	right_column.add_child(gamemode_panel)


func _create_gamemode_card(data: Dictionary) -> PanelContainer:
	var pc = PanelContainer.new()
	var card_sb = StyleBoxFlat.new()
	card_sb.bg_color = Color(0.10, 0.13, 0.19, 0.95)
	card_sb.border_color = Color(0.28, 0.38, 0.52, 0.8)
	card_sb.set_border_width_all(2)
	card_sb.set_corner_radius_all(10)
	card_sb.content_margin_left = 12
	card_sb.content_margin_right = 12
	card_sb.content_margin_top = 10
	card_sb.content_margin_bottom = 10
	pc.add_theme_stylebox_override("panel", card_sb)

	var card_vbox = VBoxContainer.new()
	card_vbox.add_theme_constant_override("separation", 8)

	# 1. High-quality visual image banner
	if data.has("image") and ResourceLoader.exists(data["image"]):
		var img_rect = TextureRect.new()
		img_rect.texture = load(data["image"])
		img_rect.custom_minimum_size = Vector2(0, 150)
		img_rect.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		img_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		img_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		card_vbox.add_child(img_rect)

	# 2. Header row: Icon + Title + Badge
	var top_row = HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 8)

	if data.has("icon") and ResourceLoader.exists(data["icon"]):
		var icon_rect = TextureRect.new()
		icon_rect.texture = load(data["icon"])
		icon_rect.custom_minimum_size = Vector2(24, 24)
		icon_rect.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		top_row.add_child(icon_rect)

	var title_lbl = Label.new()
	title_lbl.text = data["title"]
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.add_theme_color_override("font_color", Color.WHITE)
	title_lbl.add_theme_font_size_override("font_size", 18)
	top_row.add_child(title_lbl)

	var badge_lbl = Label.new()
	badge_lbl.text = " [%s] " % data["badge"]
	badge_lbl.add_theme_color_override("font_color", data["badge_color"])
	badge_lbl.add_theme_font_size_override("font_size", 13)
	top_row.add_child(badge_lbl)
	card_vbox.add_child(top_row)

	# 3. Select & Play Button
	var select_btn = Button.new()
	select_btn.text = "SELECT & PLAY ▶"
	select_btn.custom_minimum_size = Vector2(0, 42)
	select_btn.focus_mode = Control.FOCUS_NONE
	select_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	select_btn.add_theme_font_size_override("font_size", 16)
	var btn_sb = StyleBoxFlat.new()
	btn_sb.bg_color = Color(0.18, 0.65, 0.32, 1.0)
	btn_sb.set_corner_radius_all(6)
	select_btn.add_theme_stylebox_override("normal", btn_sb)
	var btn_sb_h = StyleBoxFlat.new()
	btn_sb_h.bg_color = Color(0.24, 0.78, 0.40, 1.0)
	btn_sb_h.set_corner_radius_all(6)
	select_btn.add_theme_stylebox_override("hover", btn_sb_h)

	var mode_id = data["id"]
	select_btn.pressed.connect(func():
		_on_gamemode_card_selected(mode_id)
	)
	card_vbox.add_child(select_btn)

	if Engine.has_singleton("GlobalScript") or get_node_or_null("/root/GlobalScript"):
		if GlobalScript.roblox_font:
			title_lbl.add_theme_font_override("font", GlobalScript.roblox_font)
			badge_lbl.add_theme_font_override("font", GlobalScript.roblox_font)
			select_btn.add_theme_font_override("font", GlobalScript.roblox_font)

	pc.add_child(card_vbox)
	return pc


func _setup_waiting_gamemode_indicator() -> void:
	var waiting_vbox = get_node_or_null("UI/MainContainer/HBox/RightColumn/WaitingPanel/VBox")
	if not waiting_vbox:
		return

	var mode_hbox = HBoxContainer.new()
	mode_hbox.add_theme_constant_override("separation", 10)

	waiting_gamemode_label = Label.new()
	var cur_mode = NetworkManager.current_gamemode if (Engine.has_singleton("NetworkManager") or get_node_or_null("/root/NetworkManager")) else 0
	var mode_name = NetworkManager.GAMEMODE_NAMES.get(cur_mode, "Wall Breaker (Classic)")
	waiting_gamemode_label.text = "GAMEMODE: %s" % mode_name
	waiting_gamemode_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	waiting_gamemode_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2, 1.0))
	waiting_gamemode_label.add_theme_font_size_override("font_size", 16)
	if Engine.has_singleton("GlobalScript") or get_node_or_null("/root/GlobalScript"):
		if GlobalScript.roblox_font:
			waiting_gamemode_label.add_theme_font_override("font", GlobalScript.roblox_font)
	mode_hbox.add_child(waiting_gamemode_label)

	waiting_change_mode_btn = Button.new()
	waiting_change_mode_btn.text = "Change Mode"
	waiting_change_mode_btn.custom_minimum_size = Vector2(110, 32)
	waiting_change_mode_btn.focus_mode = Control.FOCUS_NONE
	waiting_change_mode_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var c_box = StyleBoxFlat.new()
	c_box.bg_color = Color(0.25, 0.45, 0.75, 1.0)
	c_box.set_corner_radius_all(6)
	waiting_change_mode_btn.add_theme_stylebox_override("normal", c_box)
	waiting_change_mode_btn.pressed.connect(func():
		gamemode_selection_context = "host_in_waiting"
		_show_panel(gamemode_panel)
	)
	mode_hbox.add_child(waiting_change_mode_btn)

	# Insert mode_hbox right below HeaderHBox (index 1)
	waiting_vbox.add_child(mode_hbox)
	waiting_vbox.move_child(mode_hbox, 1)


func _on_gamemode_card_selected(mode: int) -> void:
	var sm = get_node_or_null("/root/SoundManager")
	if sm: sm.play_ui_click()
	var cur_name = name_input.text.strip_edges() if name_input else "Robloxian"
	if cur_name.is_empty():
		cur_name = "Robloxian"
	NetworkManager.set_local_player(cur_name, NetworkManager.player_skin_color)

	if gamemode_selection_context == "singleplayer":
		NetworkManager.start_singleplayer(mode)
	elif gamemode_selection_context == "host":
		NetworkManager.set_gamemode(mode)
		var port_str = host_port_input.text.strip_edges() if host_port_input else "7777"
		var port = int(port_str) if port_str.is_valid_int() else 7777
		var err = NetworkManager.create_host_room(port)
		if err == OK:
			_show_panel(waiting_panel)
			waiting_room_title.text = "LOBBY - HOST (PORT %d)" % port
			host_start_btn.visible = true
			client_waiting_label.visible = false
			if waiting_change_mode_btn:
				waiting_change_mode_btn.visible = true
			_update_waiting_gamemode_display(mode)
		else:
			_show_panel(multiplayer_panel)
			multi_error_label.text = "Failed to host room on port %d (Error %d)" % [port, err]
			multi_error_label.visible = true
	elif gamemode_selection_context == "host_in_waiting":
		NetworkManager.set_gamemode(mode)
		_show_panel(waiting_panel)
		_update_waiting_gamemode_display(mode)


func _on_gamemode_back_pressed() -> void:
	var sm = get_node_or_null("/root/SoundManager")
	if sm: sm.play_ui_click()
	if gamemode_selection_context == "singleplayer":
		_show_panel(main_panel)
	elif gamemode_selection_context == "host":
		_show_panel(multiplayer_panel)
	elif gamemode_selection_context == "host_in_waiting":
		_show_panel(waiting_panel)


func _update_waiting_gamemode_display(mode: int) -> void:
	if waiting_gamemode_label:
		var mode_name = NetworkManager.GAMEMODE_NAMES.get(mode, "Wall Breaker (Classic)")
		waiting_gamemode_label.text = "GAMEMODE: %s" % mode_name


func _on_gamemode_changed(mode: int) -> void:
	_update_waiting_gamemode_display(mode)


# ==========================================
# Settings Menu System
# ==========================================

func _setup_settings_panel() -> void:
	if not right_column:
		return

	settings_panel = NinePatchRect.new()
	settings_panel.name = "SettingsPanel"
	settings_panel.anchors_preset = Control.PRESET_FULL_RECT
	settings_panel.anchor_right = 1.0
	settings_panel.anchor_bottom = 1.0
	settings_panel.visible = false

	var modal_tex = load("res://assets/ui/modal_charcoal.png")
	if modal_tex:
		settings_panel.texture = modal_tex
		settings_panel.patch_margin_left = 16
		settings_panel.patch_margin_top = 16
		settings_panel.patch_margin_right = 16
		settings_panel.patch_margin_bottom = 16

	var vbox = VBoxContainer.new()
	vbox.anchors_preset = Control.PRESET_FULL_RECT
	vbox.anchor_right = 1.0
	vbox.anchor_bottom = 1.0
	vbox.offset_left = 22
	vbox.offset_top = 18
	vbox.offset_right = -22
	vbox.offset_bottom = -18
	vbox.add_theme_constant_override("separation", 14)

	# Header with Back button and Title
	var header_hbox = HBoxContainer.new()
	header_hbox.add_theme_constant_override("separation", 12)

	var back_btn = Button.new()
	back_btn.text = "◀ BACK"
	back_btn.custom_minimum_size = Vector2(90, 38)
	back_btn.focus_mode = Control.FOCUS_NONE
	back_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var b_box = StyleBoxFlat.new()
	b_box.bg_color = Color(0.85, 0.22, 0.22, 1.0)
	b_box.set_corner_radius_all(6)
	back_btn.add_theme_stylebox_override("normal", b_box)
	var b_box_h = StyleBoxFlat.new()
	b_box_h.bg_color = Color(0.95, 0.3, 0.3, 1.0)
	b_box_h.set_corner_radius_all(6)
	back_btn.add_theme_stylebox_override("hover", b_box_h)
	back_btn.pressed.connect(_on_settings_back_pressed)
	header_hbox.add_child(back_btn)

	var title_lbl = Label.new()
	title_lbl.text = "GAME SETTINGS"
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.2, 1.0))
	title_lbl.add_theme_font_size_override("font_size", 24)
	if Engine.has_singleton("GlobalScript") or get_node_or_null("/root/GlobalScript"):
		if GlobalScript.roblox_font:
			title_lbl.add_theme_font_override("font", GlobalScript.roblox_font)
			back_btn.add_theme_font_override("font", GlobalScript.roblox_font)
	header_hbox.add_child(title_lbl)
	vbox.add_child(header_hbox)

	var sep = HSeparator.new()
	vbox.add_child(sep)

	# 1. Background Music (BGM) Row
	var sm = get_node_or_null("/root/SoundManager")
	var is_bgm_on = sm.bgm_enabled if sm else true
	var bgm_card = _create_setting_row(
		"BACKGROUND MUSIC (BGM)",
		"Play continuous loop of BGM 1 & BGM 2",
		is_bgm_on
	)
	bgm_toggle_btn = bgm_card.get_node("HBox/ToggleBtn")
	bgm_toggle_btn.pressed.connect(_on_bgm_toggle_pressed)
	vbox.add_child(bgm_card)

	# 2. Sound Effects (SFX) Row
	var is_sfx_on = sm.sfx_enabled if sm else true
	var sfx_card = _create_setting_row(
		"SOUND EFFECTS (SFX)",
		"Hammer strikes, bat bonks, coin pickups & level-ups",
		is_sfx_on
	)
	sfx_toggle_btn = sfx_card.get_node("HBox/ToggleBtn")
	sfx_toggle_btn.pressed.connect(_on_sfx_toggle_pressed)
	vbox.add_child(sfx_card)

	# 3. Mobile Touch Controls Row
	var is_mobile_on = sm.mobile_controls_enabled if sm else false
	var mobile_card = _create_setting_row(
		"MOBILE TOUCH CONTROLS",
		"On-screen virtual joystick and touch attack/jump buttons",
		is_mobile_on
	)
	mobile_toggle_btn = mobile_card.get_node("HBox/ToggleBtn")
	mobile_toggle_btn.pressed.connect(_on_mobile_toggle_pressed)
	vbox.add_child(mobile_card)

	# Spacer & Hint
	var spacer = Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(spacer)

	var hint_lbl = Label.new()
	hint_lbl.text = "All preferences are saved automatically on this device."
	hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_lbl.add_theme_color_override("font_color", Color(0.65, 0.72, 0.85, 0.8))
	hint_lbl.add_theme_font_size_override("font_size", 13)
	if Engine.has_singleton("GlobalScript") or get_node_or_null("/root/GlobalScript"):
		if GlobalScript.roblox_font:
			hint_lbl.add_theme_font_override("font", GlobalScript.roblox_font)
	vbox.add_child(hint_lbl)

	settings_panel.add_child(vbox)
	right_column.add_child(settings_panel)


func _create_setting_row(title_text: String, desc_text: String, is_on: bool) -> PanelContainer:
	var pc = PanelContainer.new()
	var pc_sb = StyleBoxFlat.new()
	pc_sb.bg_color = Color(0.12, 0.16, 0.22, 0.9)
	pc_sb.set_corner_radius_all(8)
	pc_sb.set_border_width_all(1)
	pc_sb.border_color = Color(0.3, 0.35, 0.45, 0.5)
	pc_sb.content_margin_left = 16
	pc_sb.content_margin_top = 12
	pc_sb.content_margin_right = 16
	pc_sb.content_margin_bottom = 12
	pc.add_theme_stylebox_override("panel", pc_sb)

	var hbox = HBoxContainer.new()
	hbox.name = "HBox"
	hbox.add_theme_constant_override("separation", 16)

	var text_vbox = VBoxContainer.new()
	text_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_vbox.add_theme_constant_override("separation", 4)

	var t_lbl = Label.new()
	t_lbl.text = title_text
	t_lbl.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 1.0))
	t_lbl.add_theme_font_size_override("font_size", 16)

	var d_lbl = Label.new()
	d_lbl.text = desc_text
	d_lbl.add_theme_color_override("font_color", Color(0.7, 0.75, 0.85, 0.8))
	d_lbl.add_theme_font_size_override("font_size", 12)

	if Engine.has_singleton("GlobalScript") or get_node_or_null("/root/GlobalScript"):
		if GlobalScript.roblox_font:
			t_lbl.add_theme_font_override("font", GlobalScript.roblox_font)
			d_lbl.add_theme_font_override("font", GlobalScript.roblox_font)

	text_vbox.add_child(t_lbl)
	text_vbox.add_child(d_lbl)
	hbox.add_child(text_vbox)

	var toggle_btn = Button.new()
	toggle_btn.name = "ToggleBtn"
	toggle_btn.custom_minimum_size = Vector2(90, 36)
	toggle_btn.focus_mode = Control.FOCUS_NONE
	toggle_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	toggle_btn.add_theme_font_size_override("font_size", 16)
	if Engine.has_singleton("GlobalScript") or get_node_or_null("/root/GlobalScript"):
		if GlobalScript.roblox_font:
			toggle_btn.add_theme_font_override("font", GlobalScript.roblox_font)

	_update_toggle_btn_visuals(toggle_btn, is_on)

	hbox.add_child(toggle_btn)
	pc.add_child(hbox)
	return pc


func _update_toggle_btn_visuals(btn: Button, is_on: bool) -> void:
	btn.text = "ON" if is_on else "OFF"
	var sb = StyleBoxFlat.new()
	sb.set_corner_radius_all(6)
	sb.set_border_width_all(2)
	if is_on:
		sb.bg_color = Color(0.18, 0.65, 0.32, 1.0)
		sb.border_color = Color(0.4, 0.9, 0.5, 1.0)
		btn.add_theme_color_override("font_color", Color.WHITE)
	else:
		sb.bg_color = Color(0.65, 0.2, 0.2, 1.0)
		sb.border_color = Color(0.9, 0.4, 0.4, 1.0)
		btn.add_theme_color_override("font_color", Color(0.9, 0.9, 0.9, 0.8))
	btn.add_theme_stylebox_override("normal", sb)

	var sb_h = sb.duplicate()
	sb_h.bg_color = sb.bg_color.lightened(0.15)
	btn.add_theme_stylebox_override("hover", sb_h)
	btn.add_theme_stylebox_override("pressed", sb)


func _on_settings_pressed() -> void:
	var sm = get_node_or_null("/root/SoundManager")
	if sm:
		sm.play_ui_click()
		if bgm_toggle_btn:
			_update_toggle_btn_visuals(bgm_toggle_btn, sm.bgm_enabled)
		if sfx_toggle_btn:
			_update_toggle_btn_visuals(sfx_toggle_btn, sm.sfx_enabled)
		if mobile_toggle_btn:
			_update_toggle_btn_visuals(mobile_toggle_btn, sm.mobile_controls_enabled)
	_show_panel(settings_panel)


func _on_settings_back_pressed() -> void:
	var sm = get_node_or_null("/root/SoundManager")
	if sm:
		sm.play_ui_click()
	_show_panel(main_panel)


func _on_help_pressed() -> void:
	var sm = get_node_or_null("/root/SoundManager")
	if sm:
		sm.play_ui_click()
	_show_panel(help_panel)


func _on_help_back_pressed() -> void:
	var sm = get_node_or_null("/root/SoundManager")
	if sm:
		sm.play_ui_click()
	_show_panel(main_panel)


# ==========================================
# Help / Controls System
# ==========================================

func _setup_help_panel() -> void:
	if not right_column:
		return

	help_panel = NinePatchRect.new()
	help_panel.name = "HelpPanel"
	help_panel.anchors_preset = Control.PRESET_FULL_RECT
	help_panel.anchor_right = 1.0
	help_panel.anchor_bottom = 1.0
	help_panel.visible = false

	var modal_tex = load("res://assets/ui/modal_charcoal.png")
	if modal_tex:
		help_panel.texture = modal_tex
		help_panel.patch_margin_left = 16
		help_panel.patch_margin_top = 16
		help_panel.patch_margin_right = 16
		help_panel.patch_margin_bottom = 16

	var vbox = VBoxContainer.new()
	vbox.anchors_preset = Control.PRESET_FULL_RECT
	vbox.anchor_right = 1.0
	vbox.anchor_bottom = 1.0
	vbox.offset_left = 20
	vbox.offset_top = 16
	vbox.offset_right = -20
	vbox.offset_bottom = -16
	vbox.add_theme_constant_override("separation", 10)

	# Header with Back button and Title
	var header_hbox = HBoxContainer.new()
	header_hbox.add_theme_constant_override("separation", 12)

	var back_btn = Button.new()
	back_btn.text = "◀ BACK"
	back_btn.custom_minimum_size = Vector2(90, 36)
	back_btn.focus_mode = Control.FOCUS_NONE
	back_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var b_box = StyleBoxFlat.new()
	b_box.bg_color = Color(0.85, 0.22, 0.22, 1.0)
	b_box.set_corner_radius_all(6)
	back_btn.add_theme_stylebox_override("normal", b_box)
	var b_box_h = StyleBoxFlat.new()
	b_box_h.bg_color = Color(0.95, 0.3, 0.3, 1.0)
	b_box_h.set_corner_radius_all(6)
	back_btn.add_theme_stylebox_override("hover", b_box_h)
	back_btn.pressed.connect(_on_help_back_pressed)
	header_hbox.add_child(back_btn)

	var title_lbl = Label.new()
	title_lbl.text = "HOW TO PLAY & CONTROLS"
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.2, 1.0))
	title_lbl.add_theme_font_size_override("font_size", 22)
	if Engine.has_singleton("GlobalScript") or get_node_or_null("/root/GlobalScript"):
		if GlobalScript.roblox_font:
			title_lbl.add_theme_font_override("font", GlobalScript.roblox_font)
			back_btn.add_theme_font_override("font", GlobalScript.roblox_font)
	header_hbox.add_child(title_lbl)
	vbox.add_child(header_hbox)

	var sep = HSeparator.new()
	vbox.add_child(sep)

	# Scrollable container for instructions
	var scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED

	var content_vbox = VBoxContainer.new()
	content_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_vbox.add_theme_constant_override("separation", 12)

	# Card 1: Game Modes & Progression
	content_vbox.add_child(_create_help_card(
		"🎮 GAME MODES & OBJECTIVES",
		"• WALL BREAKER (CLASSIC): Strike progressive district walls (Wood ➔ Obsidian) to earn Coins & Strength. Buy upgrades and new hammers at the shop booth. Rebirth resets strength for permanent multiplier boosts (+25% per rebirth)!\n• KING OF THE HILL: Sumo duel at high altitude! Knock out opponents with your baseball bat, conquer the central crown hill, and hold it to reach 50 points to win!\n• PARKOUR OBBY: Jump across platform hurdles and treacherous gaps to reach the finish line for huge trophy rewards!",
		Color(0.2, 0.85, 0.4)
	))

	# Card 2: PC Controls
	content_vbox.add_child(_create_help_card(
		"⌨️ PC KEYBOARD & MOUSE CONTROLS",
		"• W / A / S / D or Arrow Keys : Move Character\n• Spacebar : Jump\n• Left Mouse Button : Hammer Strike / Bat Swing\n• Q Key : Quick-Swap Weapon (Hammer ⇄ Bat)\n• Right Mouse Button (Hold & Drag) : Rotate Camera View\n• Mouse Scroll Wheel : Zoom In / Out\n• Shift Key : Toggle Shift-Lock (Camera Lock)\n• R Key : Reset Camera View behind character\n• Tab Key : Toggle Multiplayer Match Leaderboard\n• Esc Key : Pause / Free Mouse Cursor",
		Color(0.4, 0.7, 1.0)
	))

	# Card 3: Mobile Touch Controls
	content_vbox.add_child(_create_help_card(
		"📱 MOBILE & TOUCH CONTROLS",
		"• Virtual Joystick (Bottom-Left) : Touch & drag to move character\n• SLAM 👊 (Bottom-Right) : Attack walls & enemies with equipped weapon\n• JUMP ⬆ (Right) : Jump over walls and gaps\n• SWAP 🔄 (Right) : Switch between Hammer and Baseball Bat\n• RESET 🎥 (Right) : Instantly align camera view behind character\n• Touch & Drag Anywhere : Swipe the screen to rotate and pitch camera\n• Enable Mobile Controls in Settings to play on touchscreen devices!",
		Color(1.0, 0.6, 0.2)
	))

	# Card 4: Singleplayer vs Multiplayer Save Data
	content_vbox.add_child(_create_help_card(
		"💾 SAVE DATA & MULTIPLAYER",
		"• Singleplayer progression (Strength, Coins, Wins, Rebirths, Hammers) is saved automatically to your device.\n• Multiplayer matches start on a clean, fair playing field — singleplayer data is hidden from multiplayer matches to keep competition balanced!",
		Color(0.85, 0.45, 1.0)
	))

	scroll.add_child(content_vbox)
	vbox.add_child(scroll)

	help_panel.add_child(vbox)
	right_column.add_child(help_panel)


func _create_help_card(title_text: String, body_text: String, accent_color: Color) -> PanelContainer:
	var pc = PanelContainer.new()
	var pc_sb = StyleBoxFlat.new()
	pc_sb.bg_color = Color(0.12, 0.16, 0.22, 0.92)
	pc_sb.set_corner_radius_all(8)
	pc_sb.set_border_width_all(1)
	pc_sb.border_color = accent_color * 0.7
	pc_sb.content_margin_left = 14
	pc_sb.content_margin_top = 10
	pc_sb.content_margin_right = 14
	pc_sb.content_margin_bottom = 10
	pc.add_theme_stylebox_override("panel", pc_sb)

	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)

	var t_lbl = Label.new()
	t_lbl.text = title_text
	t_lbl.add_theme_color_override("font_color", accent_color)
	t_lbl.add_theme_font_size_override("font_size", 16)

	var b_lbl = Label.new()
	b_lbl.text = body_text
	b_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b_lbl.add_theme_color_override("font_color", Color(0.9, 0.94, 1.0, 0.9))
	b_lbl.add_theme_font_size_override("font_size", 13)

	if Engine.has_singleton("GlobalScript") or get_node_or_null("/root/GlobalScript"):
		if GlobalScript.roblox_font:
			t_lbl.add_theme_font_override("font", GlobalScript.roblox_font)

	v.add_child(t_lbl)
	v.add_child(b_lbl)
	pc.add_child(v)
	return pc


func _on_bgm_toggle_pressed() -> void:
	var sm = get_node_or_null("/root/SoundManager")
	if sm:
		var new_state = sm.toggle_bgm()
		sm.play_ui_click()
		if bgm_toggle_btn:
			_update_toggle_btn_visuals(bgm_toggle_btn, new_state)


func _on_sfx_toggle_pressed() -> void:
	var sm = get_node_or_null("/root/SoundManager")
	if sm:
		var new_state = sm.toggle_sfx()
		sm.play_ui_click()
		if sfx_toggle_btn:
			_update_toggle_btn_visuals(sfx_toggle_btn, new_state)


func _on_mobile_toggle_pressed() -> void:
	var sm = get_node_or_null("/root/SoundManager")
	if sm:
		var new_state = sm.toggle_mobile_controls()
		sm.play_ui_click()
		if mobile_toggle_btn:
			_update_toggle_btn_visuals(mobile_toggle_btn, new_state)


# ==========================================
# Button Handlers
# ==========================================

func _on_singleplayer_pressed() -> void:
	var sm = get_node_or_null("/root/SoundManager")
	if sm: sm.play_ui_click()
	gamemode_selection_context = "singleplayer"
	_show_panel(gamemode_panel)


func _on_multiplayer_pressed() -> void:
	var sm = get_node_or_null("/root/SoundManager")
	if sm: sm.play_ui_click()
	_show_panel(multiplayer_panel)


func _on_multiplayer_back_pressed() -> void:
	var sm = get_node_or_null("/root/SoundManager")
	if sm: sm.play_ui_click()
	_show_panel(main_panel)


func _on_host_create_pressed() -> void:
	var sm = get_node_or_null("/root/SoundManager")
	if sm: sm.play_ui_click()
	# Prompts host to choose gamemode before hosting room
	gamemode_selection_context = "host"
	_show_panel(gamemode_panel)


func _on_join_connect_pressed() -> void:
	var sm = get_node_or_null("/root/SoundManager")
	if sm: sm.play_ui_click()
	var ip = join_ip_input.text.strip_edges() if join_ip_input else "127.0.0.1"
	if ip.is_empty():
		ip = "127.0.0.1"
	var port_str = join_port_input.text.strip_edges() if join_port_input else "7777"
	var port = int(port_str) if port_str.is_valid_int() else 7777

	multi_error_label.text = "Connecting to %s:%d..." % [ip, port]
	multi_error_label.modulate = Color(1, 0.9, 0.3)
	multi_error_label.visible = true

	var err = NetworkManager.join_room(ip, port)
	if err == OK:
		_show_panel(waiting_panel)
		waiting_room_title.text = "CONNECTED TO %s:%d" % [ip, port]
		host_start_btn.visible = false
		client_waiting_label.visible = true
		if waiting_change_mode_btn:
			waiting_change_mode_btn.visible = false
	else:
		multi_error_label.text = "Failed to initiate connection (Error %d)" % err
		multi_error_label.modulate = Color(1, 0.3, 0.3)
		multi_error_label.visible = true


func _on_leave_waiting_pressed() -> void:
	var sm = get_node_or_null("/root/SoundManager")
	if sm: sm.play_ui_click()
	NetworkManager.leave_lobby()
	_show_panel(multiplayer_panel)


func _on_host_start_game_pressed() -> void:
	var sm = get_node_or_null("/root/SoundManager")
	if sm: sm.play_ui_click()
	if NetworkManager.is_host:
		NetworkManager.start_game_as_host()


# ==========================================
# Network Callbacks
# ==========================================

func _on_lobby_updated(players: Dictionary) -> void:
	if not players_list_vbox:
		return

	for child in players_list_vbox.get_children():
		child.queue_free()

	for pid in players:
		var p_data = players[pid]
		var p_name: String = p_data.get("name", "Player")
		var p_color: Color = p_data.get("color", Color.WHITE)
		var is_p_host: bool = p_data.get("is_host", false)
		var is_local: bool = (pid == (multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 1))

		var row = PanelContainer.new()
		var row_sb = StyleBoxFlat.new()
		row_sb.bg_color = Color(0.12, 0.15, 0.22, 0.9)
		row_sb.set_corner_radius_all(8)
		row_sb.content_margin_left = 12
		row_sb.content_margin_right = 12
		row_sb.content_margin_top = 8
		row_sb.content_margin_bottom = 8
		row.add_theme_stylebox_override("panel", row_sb)

		var hbox = HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 10)
		row.add_child(hbox)

		var chip = ColorRect.new()
		chip.custom_minimum_size = Vector2(24, 24)
		chip.color = p_color
		hbox.add_child(chip)

		var name_lbl = Label.new()
		name_lbl.text = p_name
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_lbl.add_theme_font_size_override("font_size", 20)
		if Engine.has_singleton("GlobalScript") or get_node_or_null("/root/GlobalScript"):
			if GlobalScript.roblox_font:
				name_lbl.add_theme_font_override("font", GlobalScript.roblox_font)
		hbox.add_child(name_lbl)

		if is_p_host:
			var host_lbl = Label.new()
			host_lbl.text = "[HOST]"
			host_lbl.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2))
			host_lbl.add_theme_font_size_override("font_size", 18)
			if Engine.has_singleton("GlobalScript") or get_node_or_null("/root/GlobalScript"):
				if GlobalScript.roblox_font:
					host_lbl.add_theme_font_override("font", GlobalScript.roblox_font)
			hbox.add_child(host_lbl)

		if is_local:
			var you_lbl = Label.new()
			you_lbl.text = "(You)"
			you_lbl.add_theme_color_override("font_color", Color(0.4, 0.9, 1.0))
			you_lbl.add_theme_font_size_override("font_size", 16)
			hbox.add_child(you_lbl)

		players_list_vbox.add_child(row)

	if NetworkManager.is_host:
		host_start_btn.visible = true
		client_waiting_label.visible = false
		if waiting_change_mode_btn:
			waiting_change_mode_btn.visible = true
	else:
		host_start_btn.visible = false
		client_waiting_label.visible = true
		if waiting_change_mode_btn:
			waiting_change_mode_btn.visible = false


func _on_player_rejected(reason: String) -> void:
	_show_panel(multiplayer_panel)
	if multi_error_label:
		multi_error_label.text = reason
		multi_error_label.modulate = Color(1, 0.25, 0.25)
		multi_error_label.visible = true


func _on_connection_failed(reason: String) -> void:
	_show_panel(multiplayer_panel)
	if multi_error_label:
		multi_error_label.text = reason
		multi_error_label.modulate = Color(1, 0.25, 0.25)
		multi_error_label.visible = true


func _on_game_started() -> void:
	pass
