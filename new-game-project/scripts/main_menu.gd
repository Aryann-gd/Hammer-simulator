extends Node3D

## MainMenu Controller
## Manages singleplayer start, multiplayer host/join, waiting lobby roster,
## duplicate name rejection feedback, and character customization with live 3D preview.

@onready var orbit_pivot: Node3D = $BackgroundWorld/OrbitCameraPivot
@onready var preview_char: Node3D = $UI/MainContainer/HBox/LeftColumn/PreviewContainer/SubViewport/PreviewCharacter
@onready var preview_nametag: Label3D = $UI/MainContainer/HBox/LeftColumn/PreviewContainer/SubViewport/PreviewCharacter/PreviewNameTag

# Panels
@onready var main_panel: Control = $UI/MainContainer/HBox/RightColumn/MainPanel
@onready var multiplayer_panel: Control = $UI/MainContainer/HBox/RightColumn/MultiplayerPanel
@onready var waiting_panel: Control = $UI/MainContainer/HBox/RightColumn/WaitingPanel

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
		
		# Style button with color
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
			# Surface 1: Skin on arms, hands, neck
			var skin_mat = StandardMaterial3D.new()
			skin_mat.albedo_color = p_color
			skin_mat.roughness = 0.5
			mesh_inst.set_surface_override_material(1, skin_mat)

			# Surface 2: Head face with transparent smirk overlay
			var face_shader = load("res://assets/shaders/character_face_blend.gdshader")
			if face_shader:
				var face_mat = ShaderMaterial.new()
				face_mat.shader = face_shader
				face_mat.set_shader_parameter("skin_color", p_color)
				var face_tex = load("res://assets/textures/roblox_face_smirk.png")
				if face_tex:
					face_mat.set_shader_parameter("face_tex", face_tex)
				mesh_inst.set_surface_override_material(2, face_mat)

		# Ensure idle animation is running on preview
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
	if multi_error_label:
		multi_error_label.visible = false


# ==========================================
# Button Handlers
# ==========================================

func _on_singleplayer_pressed() -> void:
	var cur_name = name_input.text.strip_edges() if name_input else "Robloxian"
	if cur_name.is_empty():
		cur_name = "Robloxian"
	NetworkManager.set_local_player(cur_name, NetworkManager.player_skin_color)
	NetworkManager.start_singleplayer()


func _on_multiplayer_pressed() -> void:
	_show_panel(multiplayer_panel)


func _on_multiplayer_back_pressed() -> void:
	_show_panel(main_panel)


func _on_host_create_pressed() -> void:
	var port_str = host_port_input.text.strip_edges() if host_port_input else "7777"
	var port = int(port_str) if port_str.is_valid_int() else 7777

	var err = NetworkManager.create_host_room(port)
	if err == OK:
		_show_panel(waiting_panel)
		waiting_room_title.text = "LOBBY - HOST (PORT %d)" % port
		host_start_btn.visible = true
		client_waiting_label.visible = false
	else:
		multi_error_label.text = "Failed to host room on port %d (Error %d)" % [port, err]
		multi_error_label.visible = true


func _on_join_connect_pressed() -> void:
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
	else:
		multi_error_label.text = "Failed to initiate connection (Error %d)" % err
		multi_error_label.modulate = Color(1, 0.3, 0.3)
		multi_error_label.visible = true


func _on_leave_waiting_pressed() -> void:
	NetworkManager.leave_lobby()
	_show_panel(multiplayer_panel)


func _on_host_start_game_pressed() -> void:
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

		# Color chip
		var chip = ColorRect.new()
		chip.custom_minimum_size = Vector2(24, 24)
		chip.color = p_color
		hbox.add_child(chip)

		# Name label
		var name_lbl = Label.new()
		name_lbl.text = p_name
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_lbl.add_theme_font_size_override("font_size", 20)
		if Engine.has_singleton("GlobalScript") or get_node_or_null("/root/GlobalScript"):
			if GlobalScript.roblox_font:
				name_lbl.add_theme_font_override("font", GlobalScript.roblox_font)
		hbox.add_child(name_lbl)

		# Host badge
		if is_p_host:
			var host_lbl = Label.new()
			host_lbl.text = "[HOST]"
			host_lbl.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2))
			host_lbl.add_theme_font_size_override("font_size", 18)
			if Engine.has_singleton("GlobalScript") or get_node_or_null("/root/GlobalScript"):
				if GlobalScript.roblox_font:
					host_lbl.add_theme_font_override("font", GlobalScript.roblox_font)
			hbox.add_child(host_lbl)

		# You badge
		if is_local:
			var you_lbl = Label.new()
			you_lbl.text = "(You)"
			you_lbl.add_theme_color_override("font_color", Color(0.4, 0.9, 1.0))
			you_lbl.add_theme_font_size_override("font_size", 16)
			hbox.add_child(you_lbl)

		players_list_vbox.add_child(row)

	# Update Start Button vs Waiting Label visibility depending on role
	if NetworkManager.is_host:
		host_start_btn.visible = true
		client_waiting_label.visible = false
	else:
		host_start_btn.visible = false
		client_waiting_label.visible = true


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
	# Handled automatically via scene change in NetworkManager
	pass
