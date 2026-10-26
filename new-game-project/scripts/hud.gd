extends CanvasLayer

## Manages the player HUD display: real-time stats, stamina bar, hammer tier badges,
## rebirth button, shop toggle, and Return to Lobby button.

@onready var strength_label: Label = $StatsContainer/StrengthCard/StrengthLabel
@onready var coins_label: Label = $StatsContainer/CoinsCard/CoinsLabel
@onready var wins_label: Label = $StatsContainer/WinsCard/WinsLabel
@onready var rebirths_label: Label = $StatsContainer/RebirthsCard/RebirthsLabel
@onready var stamina_bar: ProgressBar = $StatsContainer/StaminaCard/VBox/StaminaBar
@onready var stamina_label: Label = $StatsContainer/StaminaCard/VBox/StaminaLabel
@onready var hammer_label: Label = $StatsContainer/HammerCard/HBox/HammerLabel
@onready var hammer_color_rect: ColorRect = $StatsContainer/HammerCard/HBox/HammerColorRect

@onready var treadmill_banner: PanelContainer = $BottomCenter/TreadmillBanner
@onready var treadmill_label: Label = $BottomCenter/TreadmillBanner/TreadmillLabel
@onready var instruction_label: Label = $BottomCenter/InstructionLabel

@onready var rebirth_btn: Button = $RightContainer/RebirthButton
@onready var shop_btn: Button = $RightContainer/ShopButton
@onready var return_lobby_btn: Button = $RightContainer/ReturnLobbyButton

signal shop_toggle_requested


func _ready() -> void:
	# Connect to GlobalScript signals
	GlobalScript.stats_updated.connect(refresh_all_stats)
	GlobalScript.strength_changed.connect(_on_strength_changed)
	GlobalScript.coins_changed.connect(_on_coins_changed)
	GlobalScript.wins_changed.connect(_on_wins_changed)
	GlobalScript.rebirths_changed.connect(_on_rebirths_changed)
	GlobalScript.hammer_changed.connect(_on_hammer_changed)
	GlobalScript.treadmill_status_changed.connect(_on_treadmill_status_changed)

	# Stamina removed
	if has_node("StatsContainer/StaminaCard"):
		get_node("StatsContainer/StaminaCard").visible = false

	if rebirth_btn:
		rebirth_btn.pressed.connect(_on_rebirth_button_pressed)
	if shop_btn:
		shop_btn.pressed.connect(_on_shop_button_pressed)
	if return_lobby_btn:
		return_lobby_btn.pressed.connect(_on_return_lobby_pressed)

	refresh_all_stats()
	_on_treadmill_status_changed(false, 0)

	# Apply authentic Roblox font to all HUD labels and buttons
	var r_font = GlobalScript.roblox_font if "roblox_font" in GlobalScript and GlobalScript.roblox_font else null
	if not r_font and ResourceLoader.exists("res://assets/fonts/LilitaOne-Regular.ttf"):
		r_font = load("res://assets/fonts/LilitaOne-Regular.ttf")
	if r_font:
		for lbl in find_children("*", "Label", true, false):
			lbl.add_theme_font_override("font", r_font)
		for btn in find_children("*", "Button", true, false):
			btn.add_theme_font_override("font", r_font)


func refresh_all_stats() -> void:
	_on_strength_changed(GlobalScript.strength)
	_on_coins_changed(GlobalScript.coins)
	_on_wins_changed(GlobalScript.wins)
	_on_rebirths_changed(GlobalScript.rebirths)
	_on_hammer_changed(GlobalScript.hammer_tier)
	_update_rebirth_button()


func _on_strength_changed(val: int) -> void:
	if strength_label:
		strength_label.text = "⚡ Strength: %s" % _format_number(val)
	_update_rebirth_button()


func _on_coins_changed(val: int) -> void:
	if coins_label:
		coins_label.text = "💰 Coins: %s" % _format_number(val)


func _on_wins_changed(val: int) -> void:
	if wins_label:
		wins_label.text = "🏆 Wins: %d" % val


func _on_rebirths_changed(val: int) -> void:
	if rebirths_label:
		var mult = GlobalScript.get_rebirth_multiplier()
		rebirths_label.text = "⭐ Rebirths: %d (x%.2f)" % [val, mult]
	_update_rebirth_button()


func _on_stamina_changed(curr: float, max_val: float) -> void:
	if stamina_bar:
		stamina_bar.max_value = max_val
		stamina_bar.value = curr
	if stamina_label:
		stamina_label.text = "🔋 Stamina: %d / %d" % [int(curr), int(max_val)]


func _on_hammer_changed(tier: int) -> void:
	var data = GlobalScript.HAMMER_DATA.get(tier, GlobalScript.HAMMER_DATA[0])
	if hammer_label:
		hammer_label.text = "🔨 %s (x%.0f)" % [data["name"], data["mult"]]
	if hammer_color_rect:
		hammer_color_rect.color = data["color"]


func _on_treadmill_status_changed(active: bool, rate: int) -> void:
	if treadmill_banner:
		treadmill_banner.visible = active
	if treadmill_label and active:
		var mult = GlobalScript.get_rebirth_multiplier()
		var gain = int(rate * mult)
		treadmill_label.text = "🏃 Treadmill Active: +%d Strength/s" % gain


func _update_rebirth_button() -> void:
	if not rebirth_btn:
		return
	var cost = GlobalScript.get_next_rebirth_cost()
	var can_rb = GlobalScript.can_rebirth()
	rebirth_btn.text = "⭐ Rebirth\n(%s Str)" % _format_number(cost)
	if can_rb:
		rebirth_btn.modulate = Color(1.0, 0.9, 0.2)
		rebirth_btn.disabled = false
	else:
		rebirth_btn.modulate = Color(0.7, 0.7, 0.7)
		rebirth_btn.disabled = true


func _on_rebirth_button_pressed() -> void:
	if GlobalScript.perform_rebirth():
		_update_rebirth_button()


func _on_shop_button_pressed() -> void:
	shop_toggle_requested.emit()


func _on_return_lobby_pressed() -> void:
	# Teleport player to lobby
	var player = get_tree().root.find_child("character", true, false)
	if player:
		player.global_position = Vector3(0, 0.85, 0)
		player.velocity = Vector3.ZERO

	# Regenerate all walls
	GlobalScript.respawn_all_walls()


func _format_number(n: int) -> String:
	if n >= 1000000:
		return "%.1fM" % (float(n) / 1000000.0)
	elif n >= 1000:
		return "%.1fK" % (float(n) / 1000.0)
	return str(n)
