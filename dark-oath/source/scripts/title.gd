extends CanvasLayer
## Fallen Knight start screen. Full-size wordmark over the title painting.

const TitleTex = preload("res://art/ui/title_screen.png")
const LogoTex = preload("res://art/ui/logo_full.png")

var game: Node
var _root: Control

func _ready() -> void:
	layer = 45
	_build()


func show_screen() -> void:
	visible = true


func hide_screen() -> void:
	visible = false


func _build() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)

	var bg := TextureRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.texture = TitleTex
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(bg)

	var shade := ColorRect.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.02, 0.015, 0.04, 0.28)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(shade)

	var logo := TextureRect.new()
	logo.texture = LogoTex
	logo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	logo.set_anchors_preset(Control.PRESET_CENTER)
	var lw := float(LogoTex.get_width())
	var lh := float(LogoTex.get_height())
	logo.offset_left = -lw * 0.5
	logo.offset_right = lw * 0.5
	logo.offset_top = -lh * 0.5 - 20.0
	logo.offset_bottom = lh * 0.5 - 20.0
	_root.add_child(logo)

	var prompt := Label.new()
	prompt.text = "J, click, or tap to begin"
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	prompt.offset_top = -78
	prompt.offset_bottom = -28
	prompt.add_theme_font_size_override("font_size", 22)
	prompt.add_theme_color_override("font_color", Color(0.95, 0.9, 0.78))
	prompt.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	prompt.add_theme_constant_override("shadow_offset_x", 2)
	prompt.add_theme_constant_override("shadow_offset_y", 2)
	prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(prompt)


func _input(event: InputEvent) -> void:
	if not visible or game == null or game.phase != "title":
		return
	var go := false
	if event.is_action_pressed("attack") or event.is_action_pressed("ui_accept"):
		go = true
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		go = true
	elif event is InputEventScreenTouch and event.pressed:
		go = true
	if go:
		get_viewport().set_input_as_handled()
		game.begin_from_title()
