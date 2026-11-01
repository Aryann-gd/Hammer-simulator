extends CanvasLayer

## Google Stitch HUD Overlay Controller
## Faithfully transforms the game HUD to match Google Stitch design:
## - Top-Center: Gold Zone Pill ("Zone X: ...") + Red Wall HP Bar with hard shadow & tracking
## - Bottom-Left: Translucent rounded stat chips (Strength, Rebirths, Cash, Wins, Hammer)
## - Bottom-Right: Chunky tactile launcher buttons (Upgrades, Hammers, Rebirth, Return to Lobby)
## - Bottom-Center: Treadmill status & controls guide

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


func _ready() -> void:
	# Connect to GlobalScript signals
	GlobalScript.stats_updated.connect(refresh_all_stats)
	GlobalScript.strength_changed.connect(_on_strength_changed)
	GlobalScript.coins_changed.connect(_on_coins_changed)
	GlobalScript.wins_changed.connect(_on_wins_changed)
	GlobalScript.rebirths_changed.connect(_on_rebirths_changed)
	GlobalScript.hammer_changed.connect(_on_hammer_changed)
	GlobalScript.treadmill_status_changed.connect(_on_treadmill_status_changed)

	if upgrades_btn:
		upgrades_btn.pressed.connect(_on_upgrades_pressed)
	if hammers_btn:
		hammers_btn.pressed.connect(_on_hammers_pressed)
	if rebirth_btn:
		rebirth_btn.pressed.connect(_on_rebirth_pressed)
	if return_lobby_btn:
		return_lobby_btn.pressed.connect(_on_return_lobby_pressed)


	refresh_all_stats()
	_on_treadmill_status_changed(false, 0)
	_apply_fonts()

	# Connect to wall signals to update top HP bar dynamically
	_hook_wall_signals()


func _process(_delta: float) -> void:
	_update_nearest_wall_hp()


func _hook_wall_signals() -> void:
	for wall in get_tree().get_nodes_in_group("walls"):
		if is_instance_valid(wall) and wall.has_signal("wall_damaged"):
			if not wall.wall_damaged.is_connected(_on_wall_damaged):
				wall.wall_damaged.connect(_on_wall_damaged)


func _on_wall_damaged(wall_node: Node, _dmg: int) -> void:
	current_target_wall = wall_node
	_display_wall_info(wall_node)


func _update_nearest_wall_hp() -> void:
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


func _display_wall_info(wall: Node) -> void:
	if not is_instance_valid(wall):
		return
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
	_on_strength_changed(GlobalScript.strength)
	_on_coins_changed(GlobalScript.coins)
	_on_wins_changed(GlobalScript.wins)
	_on_rebirths_changed(GlobalScript.rebirths)
	_on_hammer_changed(GlobalScript.hammer_tier)
	_update_rebirth_badge()


func _on_strength_changed(val: int) -> void:
	if strength_label:
		strength_label.text = _format_number(val)
	_update_rebirth_badge()


func _on_coins_changed(val: int) -> void:
	if coins_label:
		coins_label.text = "$%s" % _format_number(val)


func _on_wins_changed(val: int) -> void:
	if wins_label:
		wins_label.text = str(val)


func _on_rebirths_changed(val: int) -> void:
	if rebirths_label:
		rebirths_label.text = str(val)
	_update_rebirth_badge()


func _on_hammer_changed(tier: int) -> void:
	var data = GlobalScript.HAMMER_DATA.get(tier, GlobalScript.HAMMER_DATA[0])
	if hammer_label:
		hammer_label.text = "%s (x%.0f)" % [data["name"], data["mult"]]
	if hammer_icon:
		hammer_icon.modulate = data["color"]


func _on_treadmill_status_changed(active: bool, rate: int) -> void:
	if treadmill_banner:
		treadmill_banner.visible = active
	if treadmill_label and active:
		var mult = GlobalScript.get_rebirth_multiplier()
		var gain = int(rate * mult)
		treadmill_label.text = "🏃 Treadmill Active: +%d Coins/s" % gain


func _update_rebirth_badge() -> void:
	var can_rb = GlobalScript.can_rebirth()
	if rebirth_badge:
		rebirth_badge.visible = can_rb
	if rebirth_btn:
		if can_rb:
			rebirth_btn.modulate = Color(1.0, 1.0, 1.0, 1.0)
		else:
			rebirth_btn.modulate = Color(0.85, 0.85, 0.85, 1.0)


func _on_upgrades_pressed() -> void:
	upgrades_toggle_requested.emit()


func _on_hammers_pressed() -> void:
	shop_toggle_requested.emit()


func _on_rebirth_pressed() -> void:
	rebirth_toggle_requested.emit()


func _on_return_lobby_pressed() -> void:
	var local_player = null
	for p in get_tree().get_nodes_in_group("player"):
		if not multiplayer.has_multiplayer_peer() or (p.has_method("is_multiplayer_authority") and p.is_multiplayer_authority()):
			local_player = p
			break
	if local_player and local_player is CharacterBody3D:
		local_player.global_position = Vector3(0, 0.85, 0)
		local_player.velocity = Vector3.ZERO
	GlobalScript.respawn_all_walls()


func _apply_fonts() -> void:
	var r_font = null
	if ResourceLoader.exists("res://assets/fonts/Baloo2-VariableFont_wght.ttf"):
		r_font = load("res://assets/fonts/Baloo2-VariableFont_wght.ttf")
	elif ResourceLoader.exists("res://assets/fonts/LilitaOne-Regular.ttf"):
		r_font = load("res://assets/fonts/LilitaOne-Regular.ttf")

	if r_font:
		for lbl in find_children("*", "Label", true, false):
			lbl.add_theme_font_override("font", r_font)


func _format_number(n: int) -> String:
	if n >= 1000000000:
		return "%.1fB" % (float(n) / 1000000000.0)
	elif n >= 1000000:
		return "%.1fM" % (float(n) / 1000000.0)
	elif n >= 1000:
		return "%.1fK" % (float(n) / 1000.0)
	return str(n)
