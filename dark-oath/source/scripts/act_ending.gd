extends CanvasLayer
var game: Node
var subtitle_text := "ACT II - THE BELLS OF BLACKWATER"
var ready_to_leave := false
var fade: ColorRect
var heading: Label

func _ready() -> void:
	layer = 30
	fade = ColorRect.new()
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fade.color = Color.BLACK
	fade.modulate.a = 0.0
	add_child(fade)
	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	column.offset_left = -350
	column.offset_right = 350
	column.offset_top = -80
	column.offset_bottom = 120
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 24)
	column.modulate.a = 0.0
	fade.add_child(column)
	heading = Label.new()
	heading.text = "To Be Continued..."
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 52)
	heading.add_theme_color_override("font_color", Color(0.94,0.87,0.7))
	column.add_child(heading)
	var subtitle := Label.new()
	subtitle.text = subtitle_text
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 22)
	subtitle.modulate = Color(0.6,0.64,0.7)
	column.add_child(subtitle)
	var button := Button.new()
	button.text = "RETURN TO TITLE"
	button.flat = true
	button.modulate.a = 0.0
	button.disabled = true
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.pressed.connect(func(): game.return_to_title())
	column.add_child(button)
	var tween := create_tween()
	tween.tween_property(fade,"modulate:a",1.0,2.0)
	tween.tween_interval(0.4)
	tween.tween_property(column,"modulate:a",1.0,1.2)
	tween.tween_interval(2.0)
	tween.tween_property(button,"modulate:a",0.75,0.6)
	tween.tween_callback(func():
		ready_to_leave = true
		button.disabled = false
		button.grab_focus()
	)

func _unhandled_input(event: InputEvent) -> void:
	if ready_to_leave and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		game.return_to_title()
