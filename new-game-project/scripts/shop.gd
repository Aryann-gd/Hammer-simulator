extends CanvasLayer

## Hammers & Upgrades Shop UI
## Matches Google Stitch Hammers Modal (HUD Overlay 1):
## - Chunky charcoal modal with periwinkle header strip
## - Periwinkle tactile item cards with white hammer icon tiles
## - High-contrast green Equip / Buy buttons with hard offset shadows

@onready var modal_control: Control = $ModalControl
@onready var close_btn: TextureButton = get_node_or_null("ModalControl/Panel/Header/CloseBtn")
@onready var items_vbox: VBoxContainer = get_node_or_null("ModalControl/Panel/ScrollContainer/ItemsVBox")
@onready var shop_coins_label: Label = get_node_or_null("ModalControl/Panel/Header/ShopCoinsLabel")

const RARITIES = {
	0: "Common",
	1: "Common",
	2: "Rare",
	3: "Rare",
	4: "Epic",
	5: "Legendary",
	6: "Mythic"
}

var btn_green_norm = preload("res://assets/ui/btn_green.png")
var btn_green_press = preload("res://assets/ui/btn_green_pressed.png")
var btn_disabled = preload("res://assets/ui/btn_disabled.png")
var card_bg = preload("res://assets/ui/card_periwinkle.png")
var white_tile_tex = preload("res://assets/ui/white_tile.png")
var hammer_icon_tex = preload("res://assets/ui/icon_hammer.png")
var muscle_icon_tex = preload("res://assets/ui/icon_muscle.png")

var ui_font: Font = null


func _ready() -> void:
	visible = false
	if close_btn:
		close_btn.pressed.connect(close_shop)

	if ResourceLoader.exists("res://assets/fonts/LilitaOne-Regular.ttf"):
		ui_font = load("res://assets/fonts/LilitaOne-Regular.ttf")
	elif ResourceLoader.exists("res://assets/fonts/Baloo2-VariableFont_wght.ttf"):
		ui_font = load("res://assets/fonts/Baloo2-VariableFont_wght.ttf")

	if Engine.has_singleton("GlobalScript") or get_node_or_null("/root/GlobalScript"):
		GlobalScript.coins_changed.connect(_on_coins_changed)
		GlobalScript.hammer_changed.connect(func(_tier): _refresh_items())

	_apply_font()


func _input(event: InputEvent) -> void:
	if visible:
		if event.is_action_pressed("ui_cancel") or (event is InputEventKey and (event.keycode == KEY_ESCAPE or event.keycode == KEY_E or event.physical_keycode == KEY_E) and event.pressed and not event.echo):
			close_shop()
			get_viewport().set_input_as_handled()


func open_shop() -> void:
	var sm = get_node_or_null("/root/SoundManager")
	if sm: sm.play_ui_click()
	visible = true
	_update_coins()
	_refresh_items()


func close_shop() -> void:
	var sm = get_node_or_null("/root/SoundManager")
	if sm: sm.play_ui_click()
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
		shop_coins_label.text = "$%s" % _format_number(GlobalScript.coins)


func _refresh_items() -> void:
	if not items_vbox:
		return

	for child in items_vbox.get_children():
		child.queue_free()

	_populate_hammers()


func _populate_hammers() -> void:
	var tiers = GlobalScript.HAMMER_DATA.keys()
	tiers.sort()

	for t in tiers:
		var data = GlobalScript.HAMMER_DATA[t]
		var card = _create_shop_card(
			t,
			data["name"],
			RARITIES.get(t, "Common"),
			int(data["mult"]),
			data["cost"],
			data["color"],
			GlobalScript.is_hammer_owned(t),
			t == GlobalScript.hammer_tier
		)
		items_vbox.add_child(card)


func _create_shop_card(tier: int, item_name: String, rarity: String, mult: int, cost: int, color_badge: Color, is_owned: bool, is_equipped: bool) -> Control:
	# Card NinePatch container
	var card = NinePatchRect.new()
	card.custom_minimum_size = Vector2(0, 80)
	card.texture = card_bg
	card.patch_margin_left = 12
	card.patch_margin_top = 12
	card.patch_margin_right = 12
	card.patch_margin_bottom = 16

	var margin = MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 10)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_bottom", 12)
	card.add_child(margin)

	var hbox = HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 12)
	margin.add_child(hbox)

	# 1. White tile with hammer icon
	var tile = NinePatchRect.new()
	tile.custom_minimum_size = Vector2(56, 56)
	tile.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tile.texture = white_tile_tex
	tile.patch_margin_left = 8
	tile.patch_margin_top = 8
	tile.patch_margin_right = 8
	tile.patch_margin_bottom = 8
	hbox.add_child(tile)

	var icon = TextureRect.new()
	icon.set_anchors_preset(Control.PRESET_FULL_RECT)
	icon.texture = hammer_icon_tex
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.modulate = color_badge
	tile.add_child(icon)

	# 2. Text info column
	var vbox = VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	vbox.add_theme_constant_override("separation", 2)
	hbox.add_child(vbox)

	var name_lbl = Label.new()
	name_lbl.text = item_name
	name_lbl.add_theme_font_size_override("font_size", 17)
	name_lbl.add_theme_color_override("font_color", Color(1, 1, 1))
	name_lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	name_lbl.add_theme_constant_override("outline_size", 5)
	if ui_font:
		name_lbl.add_theme_font_override("font", ui_font)
	vbox.add_child(name_lbl)

	var sub_hbox = HBoxContainer.new()
	sub_hbox.add_theme_constant_override("separation", 8)
	vbox.add_child(sub_hbox)

	var rarity_lbl = Label.new()
	rarity_lbl.text = rarity
	rarity_lbl.add_theme_font_size_override("font_size", 12)
	rarity_lbl.add_theme_color_override("font_color", Color(0.9, 0.95, 1.0))
	rarity_lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	rarity_lbl.add_theme_constant_override("outline_size", 4)
	if ui_font:
		rarity_lbl.add_theme_font_override("font", ui_font)
	sub_hbox.add_child(rarity_lbl)

	var boost_box = HBoxContainer.new()
	boost_box.add_theme_constant_override("separation", 3)
	sub_hbox.add_child(boost_box)

	var muscle_icon = TextureRect.new()
	muscle_icon.custom_minimum_size = Vector2(16, 16)
	muscle_icon.texture = muscle_icon_tex
	muscle_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	muscle_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	boost_box.add_child(muscle_icon)

	var boost_lbl = Label.new()
	boost_lbl.text = "+%dx" % mult
	boost_lbl.add_theme_font_size_override("font_size", 14)
	boost_lbl.add_theme_color_override("font_color", Color(1, 1, 1))
	boost_lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	boost_lbl.add_theme_constant_override("outline_size", 4)
	if ui_font:
		boost_lbl.add_theme_font_override("font", ui_font)
	boost_box.add_child(boost_lbl)

	# 3. Action button (Equipped / Equip / Buy)
	var btn = TextureButton.new()
	btn.custom_minimum_size = Vector2(104, 48)
	btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	btn.ignore_texture_size = true
	btn.stretch_mode = TextureButton.STRETCH_SCALE

	var btn_lbl = Label.new()
	btn_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	btn_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	btn_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	btn_lbl.add_theme_color_override("font_color", Color(1, 1, 1))
	btn_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	btn_lbl.add_theme_constant_override("shadow_offset_y", 2)
	btn_lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	btn_lbl.add_theme_constant_override("outline_size", 5)
	btn_lbl.add_theme_font_size_override("font_size", 16)
	if ui_font:
		btn_lbl.add_theme_font_override("font", ui_font)
	btn.add_child(btn_lbl)

	if is_equipped:
		btn.texture_normal = btn_disabled
		btn.disabled = true
		btn_lbl.text = "Equipped"
	elif is_owned:
		btn.texture_normal = btn_green_norm
		btn.texture_pressed = btn_green_press
		btn_lbl.text = "Equip"
		btn.pressed.connect(func():
			var sm = get_node_or_null("/root/SoundManager")
			if sm: sm.play_ui_click()
			GlobalScript.equip_hammer(tier)
			_refresh_items()
		)
	else:
		var can_afford = GlobalScript.coins >= cost
		if can_afford:
			btn.texture_normal = btn_green_norm
			btn.texture_pressed = btn_green_press
			btn.disabled = false
		else:
			btn.texture_normal = btn_disabled
			btn.disabled = true
		btn_lbl.text = "$ %s" % _format_number(cost)
		btn.pressed.connect(func(): _buy_hammer(tier))

	hbox.add_child(btn)
	return card


func _buy_hammer(tier: int) -> void:
	if GlobalScript.buy_hammer_upgrade(tier):
		_refresh_items()
		_update_coins()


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
