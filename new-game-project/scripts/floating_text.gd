extends Label3D

## Floating text for damage numbers, coins, and strength gains
## Uses Godot 4 Label3D with billboard mode and smooth tween animation

func setup(text_to_show: String, start_pos: Vector3, text_color: Color = Color.WHITE) -> void:
	text = text_to_show
	global_position = start_pos + Vector3(randf_range(-0.3, 0.3), randf_range(0.2, 0.5), randf_range(-0.3, 0.3))
	modulate = text_color
	billboard = BaseMaterial3D.BILLBOARD_ENABLED
	no_depth_test = false
	visibility_range_end = 22.0
	visibility_range_end_margin = 4.0
	visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	if "roblox_font" in GlobalScript and GlobalScript.roblox_font:
		font = GlobalScript.roblox_font
	font_size = 48
	outline_size = 12
	outline_modulate = Color(0, 0, 0, 0.9)
	scale = Vector3(0.5, 0.5, 0.5)

	# Tween pop and float up
	var tween = create_tween().set_parallel(true)
	tween.tween_property(self, "position:y", position.y + 1.6, 0.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "scale", Vector3(1.2, 1.2, 1.2), 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.chain().tween_property(self, "scale", Vector3(0.8, 0.8, 0.8), 0.65)
	tween.parallel().tween_property(self, "modulate:a", 0.0, 0.65).set_delay(0.2)
	tween.chain().tween_callback(queue_free)
