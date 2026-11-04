extends CanvasLayer

## Upgrades Menu UI
## Matches Google Stitch Upgrades Modal:
## - Lime gradient header with up-arrow icon
## - Dedicated Strength upgrades (+1 and +3 Strength for coins)
## - Dynamic coin updates and tactile green purchase buttons

@onready var modal_control: Control = $ModalControl
@onready var close_btn: TextureButton = get_node_or_null("ModalControl/Panel/Header/CloseBtn")
@onready var coins_label: Label = get_node_or_null("ModalControl/Panel/Header/CoinsLabel")
@onready var current_stats_label: Label = get_node_or_null("ModalControl/Panel/Footer/CurrentStatsLabel")

@onready var buy_1_btn: TextureButton = get_node_or_null("ModalControl/Panel/Content/CardPlus1/Margin/HBox/BuyBtn1")
@onready var buy_1_label: Label = get_node_or_null("ModalControl/Panel/Content/CardPlus1/Margin/HBox/BuyBtn1/BtnLabel")

@onready var buy_3_btn: TextureButton = get_node_or_null("ModalControl/Panel/Content/CardPlus3/Margin/HBox/BuyBtn3")
@onready var buy_3_label: Label = get_node_or_null("ModalControl/Panel/Content/CardPlus3/Margin/HBox/BuyBtn3/BtnLabel")

@onready var buy_speed_btn: TextureButton = get_node_or_null("ModalControl/Panel/Content/CardSpeed/Margin/HBox/BuyBtnSpeed")
@onready var buy_speed_label: Label = get_node_or_null("ModalControl/Panel/Content/CardSpeed/Margin/HBox/BuyBtnSpeed/BtnLabel")

var btn_green_norm = preload("res://assets/ui/btn_green.png")
var btn_green_press = preload("res://assets/ui/btn_green_pressed.png")
var btn_disabled = preload("res://assets/ui/btn_disabled.png")

var ui_font: Font = null


func _ready() -> void:
	visible = false
	if close_btn:
		close_btn.pressed.connect(close_upgrades)
	if buy_1_btn:
		buy_1_btn.pressed.connect(_on_buy_plus_1)
	if buy_3_btn:
		buy_3_btn.pressed.connect(_on_buy_plus_3)
	if buy_speed_btn:
		buy_speed_btn.pressed.connect(_on_buy_speed)

	if ResourceLoader.exists("res://assets/fonts/LilitaOne-Regular.ttf"):
		ui_font = load("res://assets/fonts/LilitaOne-Regular.ttf")
	elif ResourceLoader.exists("res://assets/fonts/Baloo2-VariableFont_wght.ttf"):
		ui_font = load("res://assets/fonts/Baloo2-VariableFont_wght.ttf")

	if Engine.has_singleton("GlobalScript") or get_node_or_null("/root/GlobalScript"):
		GlobalScript.coins_changed.connect(func(_val): if visible: refresh_ui())
		GlobalScript.strength_changed.connect(func(_val): if visible: refresh_ui())
		GlobalScript.speed_changed.connect(func(_val): if visible: refresh_ui())

	_apply_font()


func _input(event: InputEvent) -> void:
	if visible:
		if event.is_action_pressed("ui_cancel") or (event is InputEventKey and (event.keycode == KEY_ESCAPE or event.keycode == KEY_E or event.physical_keycode == KEY_E) and event.pressed and not event.echo):
			close_upgrades()
			get_viewport().set_input_as_handled()


func open_upgrades() -> void:
	var sm = get_node_or_null("/root/SoundManager")
	if sm: sm.play_ui_click()
	visible = true
	refresh_ui()


func close_upgrades() -> void:
	var sm = get_node_or_null("/root/SoundManager")
	if sm: sm.play_ui_click()
	visible = false


func toggle_upgrades() -> void:
	if visible:
		close_upgrades()
	else:
		open_upgrades()


func refresh_ui() -> void:
	if coins_label:
		coins_label.text = "$%s" % _format_number(GlobalScript.coins)

	if current_stats_label:
		current_stats_label.text = "Strength: %s   |   Speed: %.1f" % [
			_format_number(GlobalScript.strength),
			GlobalScript.get_walk_speed()
		]

	# +1 Button
	var cost_1 = GlobalScript.get_strength_upgrade_cost(1)
	var can_afford_1 = GlobalScript.coins >= cost_1
	if buy_1_btn:
		buy_1_btn.disabled = not can_afford_1
		buy_1_btn.texture_normal = btn_green_norm if can_afford_1 else btn_disabled
		buy_1_btn.texture_pressed = btn_green_press if can_afford_1 else btn_disabled
	if buy_1_label:
		buy_1_label.text = "$ %s" % _format_number(cost_1)

	# +3 Button
	var cost_3 = GlobalScript.get_strength_upgrade_cost(3)
	var can_afford_3 = GlobalScript.coins >= cost_3
	if buy_3_btn:
		buy_3_btn.disabled = not can_afford_3
		buy_3_btn.texture_normal = btn_green_norm if can_afford_3 else btn_disabled
		buy_3_btn.texture_pressed = btn_green_press if can_afford_3 else btn_disabled
	if buy_3_label:
		buy_3_label.text = "$ %s" % _format_number(cost_3)

	# Speed Button
	var cost_spd = GlobalScript.get_speed_upgrade_cost()
	var can_afford_spd = GlobalScript.coins >= cost_spd
	if buy_speed_btn:
		buy_speed_btn.disabled = not can_afford_spd
		buy_speed_btn.texture_normal = btn_green_norm if can_afford_spd else btn_disabled
		buy_speed_btn.texture_pressed = btn_green_press if can_afford_spd else btn_disabled
	if buy_speed_label:
		buy_speed_label.text = "$ %s" % _format_number(cost_spd)


func _on_buy_plus_1() -> void:
	if GlobalScript.buy_strength_upgrade(1):
		refresh_ui()
		var player = get_tree().root.find_child("character", true, false)
		if player and is_instance_valid(player):
			GlobalScript.request_floating_text("+1 Strength!", player.global_position + Vector3(0, 2.2, 0), Color(0.3, 1.0, 0.3))


func _on_buy_plus_3() -> void:
	if GlobalScript.buy_strength_upgrade(3):
		refresh_ui()
		var player = get_tree().root.find_child("character", true, false)
		if player and is_instance_valid(player):
			GlobalScript.request_floating_text("+3 Strength!", player.global_position + Vector3(0, 2.2, 0), Color(1.0, 0.85, 0.2))


func _on_buy_speed() -> void:
	if GlobalScript.buy_speed_upgrade():
		refresh_ui()
		var player = get_tree().root.find_child("character", true, false)
		if player and is_instance_valid(player):
			GlobalScript.request_floating_text("+0.5 Speed!", player.global_position + Vector3(0, 2.2, 0), Color(0.2, 0.85, 1.0))


func _apply_font() -> void:
	if ui_font:
		for lbl in find_children("*", "Label", true, false):
			lbl.add_theme_font_override("font", ui_font)


func _format_number(n: int) -> String:
	if n >= 1000000000:
		return "%.1fB" % (float(n) / 1000000000.0)
	elif n >= 1000000:
		return "%.1fM" % (float(n) / 1000000.0)
	elif n >= 1000:
		return "%.1fK" % (float(n) / 1000.0)
	return str(n)
