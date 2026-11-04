extends CanvasLayer

## Rebirth Modal UI
## Matches Google Stitch Rebirth 12 HUD Overlay 2 mockup:
## - Chunky charcoal modal with magenta header and rebirth token icon
## - Before/After comparison pills for Strength & Cash multipliers
## - Rebirth requirement progress bar and tactile green Rebirth button

@onready var modal_control: Control = $ModalControl
@onready var title_label: Label = $ModalControl/Panel/Header/HBox/TitleLabel
@onready var close_btn: TextureButton = $ModalControl/Panel/Header/CloseBtn

@onready var before_str_label: Label = $ModalControl/Panel/Content/Grid/StrRow/StrBeforePill/StrBeforeLabel
@onready var after_str_label: Label = $ModalControl/Panel/Content/Grid/StrRow/StrAfterPill/StrAfterLabel

@onready var before_cash_label: Label = $ModalControl/Panel/Content/Grid/CashRow/CashBeforePill/CashBeforeLabel
@onready var after_cash_label: Label = $ModalControl/Panel/Content/Grid/CashRow/CashAfterPill/CashAfterLabel

@onready var progress_bar: TextureProgressBar = $ModalControl/Panel/Content/ProgressBar
@onready var progress_label: Label = $ModalControl/Panel/Content/ProgressBar/ProgressLabel

@onready var rebirth_btn: TextureButton = $ModalControl/Panel/Content/Actions/RebirthBtn
@onready var rebirth_btn_label: Label = $ModalControl/Panel/Content/Actions/RebirthBtn/BtnLabel


func _ready() -> void:
	visible = false
	if close_btn:
		close_btn.pressed.connect(close_rebirth)
	if rebirth_btn:
		rebirth_btn.pressed.connect(_on_rebirth_btn_pressed)

	if Engine.has_singleton("GlobalScript") or get_node_or_null("/root/GlobalScript"):
		GlobalScript.strength_changed.connect(func(_val): if visible: refresh_ui())
		GlobalScript.rebirths_changed.connect(func(_val): if visible: refresh_ui())

	_apply_font()


func _input(event: InputEvent) -> void:
	if visible:
		if event.is_action_pressed("ui_cancel") or (event is InputEventKey and event.keycode == KEY_ESCAPE and event.pressed and not event.echo):
			close_rebirth()
			get_viewport().set_input_as_handled()


func open_rebirth() -> void:
	var sm = get_node_or_null("/root/SoundManager")
	if sm: sm.play_ui_click()
	visible = true
	refresh_ui()


func close_rebirth() -> void:
	var sm = get_node_or_null("/root/SoundManager")
	if sm: sm.play_ui_click()
	visible = false


func toggle_rebirth() -> void:
	if visible:
		close_rebirth()
	else:
		open_rebirth()


func refresh_ui() -> void:
	var next_num = GlobalScript.rebirths + 1
	if title_label:
		title_label.text = "Rebirth %d" % next_num

	var curr_mult = GlobalScript.get_rebirth_multiplier()
	var next_mult = curr_mult + 0.25

	if before_str_label:
		before_str_label.text = "%.2fx Strength" % curr_mult
	if after_str_label:
		after_str_label.text = "%.2fx Strength" % next_mult

	if before_cash_label:
		before_cash_label.text = "%.2fx Cash" % curr_mult
	if after_cash_label:
		after_cash_label.text = "%.2fx Cash" % next_mult

	var cost = GlobalScript.get_next_rebirth_cost()
	var curr_str = GlobalScript.strength

	if progress_bar:
		progress_bar.max_value = float(cost)
		progress_bar.value = float(clamp(curr_str, 0, cost))

	if progress_label:
		progress_label.text = "Strength: %s / %s" % [_format_number(curr_str), _format_number(cost)]

	var can_rb = GlobalScript.can_rebirth()
	if rebirth_btn:
		rebirth_btn.disabled = not can_rb
		if can_rb:
			rebirth_btn.modulate = Color(1.0, 1.0, 1.0, 1.0)
		else:
			rebirth_btn.modulate = Color(0.65, 0.65, 0.65, 1.0)


func _on_rebirth_btn_pressed() -> void:
	if GlobalScript.perform_rebirth():
		refresh_ui()
		# Teleport player to lobby
		var player = get_tree().root.find_child("character", true, false)
		if player:
			player.global_position = Vector3(0, 0.85, 0)
			player.velocity = Vector3.ZERO
		GlobalScript.respawn_all_walls()


func _apply_font() -> void:
	var r_font = null
	if ResourceLoader.exists("res://assets/fonts/LilitaOne-Regular.ttf"):
		r_font = load("res://assets/fonts/LilitaOne-Regular.ttf")
	elif ResourceLoader.exists("res://assets/fonts/Baloo2-VariableFont_wght.ttf"):
		r_font = load("res://assets/fonts/Baloo2-VariableFont_wght.ttf")

	if r_font:
		for lbl in find_children("*", "Label", true, false):
			lbl.add_theme_font_override("font", r_font)


func _format_number(n: int) -> String:
	if n >= 1000000:
		return "%.1fM" % (float(n) / 1000000.0)
	elif n >= 1000:
		return "%.1fK" % (float(n) / 1000.0)
	return str(n)
