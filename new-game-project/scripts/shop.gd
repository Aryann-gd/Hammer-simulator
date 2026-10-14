extends CanvasLayer

## Shop UI script managing hammer and stamina upgrades, purchase validation,
## dynamic item card rendering, and UI toggling.

@onready var modal_panel: Control = $ModalControl
@onready var tab_hammers_btn: Button = $ModalControl/Panel/Header/TabContainer/HammersTabBtn
@onready var tab_stamina_btn: Button = $ModalControl/Panel/Header/TabContainer/StaminaTabBtn
@onready var close_btn: Button = $ModalControl/Panel/Header/CloseBtn
@onready var items_vbox: VBoxContainer = $ModalControl/Panel/ScrollContainer/ItemsVBox
@onready var shop_coins_label: Label = $ModalControl/Panel/Header/ShopCoinsLabel

var current_tab: String = "hammers" # "hammers" or "stamina"


func _ready() -> void:
	visible = false
	if close_btn:
		close_btn.pressed.connect(close_shop)
	if tab_hammers_btn:
		tab_hammers_btn.pressed.connect(func(): _switch_tab("hammers"))
	if tab_stamina_btn:
		tab_stamina_btn.pressed.connect(func(): _switch_tab("stamina"))

	if Engine.has_singleton("GlobalScript") or get_node_or_null("/root/GlobalScript"):
		GlobalScript.coins_changed.connect(_on_coins_changed)
		GlobalScript.hammer_changed.connect(func(_tier): _refresh_items())
		GlobalScript.stamina_tier_changed.connect(func(_tier): _refresh_items())


func _input(event: InputEvent) -> void:
	if visible:
		if event.is_action_pressed("ui_cancel") or (event is InputEventKey and (event.keycode == KEY_ESCAPE or event.keycode == KEY_E or event.physical_keycode == KEY_E) and event.pressed and not event.echo):
			close_shop()
			get_viewport().set_input_as_handled()


func open_shop() -> void:
	visible = true
	_update_coins()
	_switch_tab(current_tab)


func close_shop() -> void:
	visible = false


func toggle_shop() -> void:
	if visible:
		close_shop()
	else:
		open_shop()


func _on_coins_changed(_val: int) -> void:
	if visible:
		_update_coins()
		_refresh_items()


func _update_coins() -> void:
	if shop_coins_label:
		shop_coins_label.text = "💰 %d Coins" % GlobalScript.coins


func _switch_tab(tab_name: String) -> void:
	current_tab = tab_name
	if tab_hammers_btn:
		tab_hammers_btn.disabled = (tab_name == "hammers")
	if tab_stamina_btn:
		tab_stamina_btn.disabled = (tab_name == "stamina")
	_refresh_items()


func _refresh_items() -> void:
	if not items_vbox:
		return

	# Clear previous items
	for child in items_vbox.get_children():
		child.queue_free()

	if current_tab == "hammers":
		_populate_hammers()
	else:
		_populate_stamina()


func _populate_hammers() -> void:
	var tiers = GlobalScript.HAMMER_DATA.keys()
	tiers.sort()

	for t in tiers:
		var data = GlobalScript.HAMMER_DATA[t]
		var card = _create_shop_card(
			data["name"],
			"Multiplier: x%.0f Damage" % data["mult"],
			data["cost"],
			data["color"],
			t <= GlobalScript.hammer_tier,
			t == GlobalScript.hammer_tier,
			func(): _buy_hammer(t)
		)
		items_vbox.add_child(card)


func _populate_stamina() -> void:
	var tiers = GlobalScript.STAMINA_DATA.keys()
	tiers.sort()

	for t in tiers:
		var data = GlobalScript.STAMINA_DATA[t]
		var card = _create_shop_card(
			data["name"],
			"Max Stamina: %.0f | Cooldown: %.2fs" % [data["max"], data["cooldown"]],
			data["cost"],
			Color(0.2, 0.8, 0.3),
			t <= GlobalScript.stamina_tier,
			t == GlobalScript.stamina_tier,
			func(): _buy_stamina(t)
		)
		items_vbox.add_child(card)


func _create_shop_card(item_name: String, desc: String, cost: int, color_badge: Color, is_owned: bool, is_equipped: bool, buy_action: Callable) -> Control:
	var panel = PanelContainer.new()
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.18, 0.2, 0.25, 0.9)
	style.set_corner_radius_all(8)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	panel.add_theme_stylebox_override("panel", style)

	var hbox = HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 14)
	panel.add_child(hbox)

	# Color indicator chip
	var chip = ColorRect.new()
	chip.custom_minimum_size = Vector2(28, 28)
	chip.color = color_badge
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hbox.add_child(chip)

	# Text info
	var vbox = VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_child(vbox)

	var title_lbl = Label.new()
	title_lbl.text = item_name
	title_lbl.add_theme_font_size_override("font_size", 17)
	title_lbl.add_theme_color_override("font_color", Color(1, 1, 1))
	vbox.add_child(title_lbl)

	var desc_lbl = Label.new()
	desc_lbl.text = desc
	desc_lbl.add_theme_font_size_override("font_size", 13)
	desc_lbl.add_theme_color_override("font_color", Color(0.8, 0.8, 0.85))
	vbox.add_child(desc_lbl)

	# Action Button
	var btn = Button.new()
	btn.custom_minimum_size = Vector2(130, 42)
	btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER

	if is_equipped:
		btn.text = "EQUIPPED"
		btn.disabled = true
	elif is_owned:
		btn.text = "OWNED"
		btn.disabled = true
	else:
		btn.text = "%d Coins" % cost
		var can_afford = GlobalScript.coins >= cost
		btn.disabled = not can_afford
		if can_afford:
			btn.modulate = Color(1.0, 0.9, 0.2)
		btn.pressed.connect(buy_action)

	hbox.add_child(btn)
	return panel


func _buy_hammer(tier: int) -> void:
	if GlobalScript.buy_hammer_upgrade(tier):
		_refresh_items()
		_update_coins()


func _buy_stamina(tier: int) -> void:
	if GlobalScript.buy_stamina_upgrade(tier):
		_refresh_items()
		_update_coins()
