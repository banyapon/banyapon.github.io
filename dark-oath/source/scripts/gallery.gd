extends Control
## Stage gallery. Locked stages stay dim. Unlocked stages start immediately.

const STAGES := [
	{"n": 1, "name": "ASH ROAD"},
	{"n": 2, "name": "DROWNED CLOISTER"},
	{"n": 3, "name": "ASHEN OSSUARY"},
	{"n": 4, "name": "VARDIM FRONTLINE"},
	{"n": 5, "name": "BLACK KEEP"},
	{"n": 6, "name": "BELLFOUNDRY"},
	{"n": 7, "name": "ECLIPSE SPIRE"},
	{"n": 8, "name": "THE MINT"},
	{"n": 9, "name": "ASHFEN"},
	{"n": 10, "name": "THE GOLDMASK"},
]

var _grid: GridContainer
var _cols := 0
var _rebuilding := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if not Session.progress_changed.is_connected(_rebuild):
		Session.progress_changed.connect(_rebuild)
	if not get_viewport().size_changed.is_connected(_on_resize):
		get_viewport().size_changed.connect(_on_resize)
	_rebuild()
	print("GALLERY_READY")


func _column_count() -> int:
	var win := DisplayServer.window_get_size()
	# The game viewport stays 1280 wide and stretches. A portrait window is a phone.
	if win.y > win.x or win.x < 1000:
		return 2
	return 5


func _on_resize() -> void:
	if _column_count() != _cols:
		_rebuild()


func _rebuild() -> void:
	if _rebuilding:
		return
	_rebuilding = true
	for child in get_children():
		remove_child(child)
		child.free()
	var bg := ColorRect.new()
	bg.color = Color("090909")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	var root := MarginContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("margin_left", 28)
	root.add_theme_constant_override("margin_right", 28)
	root.add_theme_constant_override("margin_top", 18)
	root.add_theme_constant_override("margin_bottom", 18)
	add_child(root)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	root.add_child(col)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 18)
	col.add_child(header)
	var title := Label.new()
	title.text = "STAGES"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color("dfd0ab"))
	header.add_child(title)
	header.add_child(_text_button("BACK", func(): Session.go(Session.TITLE)))

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.mouse_filter = Control.MOUSE_FILTER_STOP
	col.add_child(scroll)

	_grid = GridContainer.new()
	_cols = _column_count()
	_grid.columns = _cols
	_grid.add_theme_constant_override("h_separation", 14)
	_grid.add_theme_constant_override("v_separation", 14)
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_grid)

	for spec in STAGES:
		_grid.add_child(_card(int(spec["n"]), str(spec["name"])))
	_rebuilding = false


func _card(stage_num: int, stage_name: String) -> Button:
	var unlocked := Session.is_stage_unlocked(stage_num)
	var narrow := _column_count() == 2
	var btn := Button.new()
	btn.focus_mode = Control.FOCUS_ALL
	btn.custom_minimum_size = Vector2(0, 300) if narrow else Vector2(210, 176)
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.clip_contents = true
	for state in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
		var style := StyleBoxFlat.new()
		style.draw_center = false
		style.bg_color = Color(0, 0, 0, 0)
		style.border_color = Color("dfd0ab") if state == "focus" or state == "hover" else Color(0, 0, 0, 0)
		style.set_border_width_all(1 if state == "focus" or state == "hover" else 0)
		style.content_margin_left = 4
		style.content_margin_right = 4
		style.content_margin_top = 4
		style.content_margin_bottom = 4
		btn.add_theme_stylebox_override(state, style)
	var inner := VBoxContainer.new()
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	inner.offset_left = 6
	inner.offset_top = 6
	inner.offset_right = -6
	inner.offset_bottom = -6
	inner.add_theme_constant_override("separation", 6)
	btn.add_child(inner)

	var frame := Control.new()
	frame.custom_minimum_size = Vector2(0, 210 if narrow else 112)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inner.add_child(frame)

	var shot := TextureRect.new()
	shot.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shot.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	shot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var path := "res://art/gallery/stage_%02d.png" % stage_num
	if ResourceLoader.exists(path):
		shot.texture = load(path)
	frame.add_child(shot)
	if not unlocked:
		var dim := ColorRect.new()
		dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		dim.color = Color(0.02, 0.02, 0.03, 0.62)
		dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.add_child(dim)
		var lock := LockGlyph.new()
		lock.set_anchors_preset(Control.PRESET_CENTER)
		lock.offset_left = -14
		lock.offset_right = 14
		lock.offset_top = -16
		lock.offset_bottom = 16
		frame.add_child(lock)

	var caption := Label.new()
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.add_theme_font_size_override("font_size", 13)
	caption.add_theme_color_override("font_color", Color("dfd0ab") if unlocked else Color(0.62, 0.58, 0.5))
	caption.text = "%d    %s" % [stage_num, stage_name]
	inner.add_child(caption)

	if unlocked:
		btn.pressed.connect(func():
			Session.play_stage(stage_num)
		)
	else:
		btn.pressed.connect(func():
			Session.toast("STAGE %d IS LOCKED" % stage_num)
		)
	return btn


func _text_button(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(88, 34)
	button.add_theme_font_size_override("font_size", 16)
	button.add_theme_color_override("font_color", Color("dfd0ab"))
	for state in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
		var style := StyleBoxFlat.new()
		style.draw_center = false
		style.set_border_width_all(0)
		button.add_theme_stylebox_override(state, style)
	button.pressed.connect(action)
	return button


class LockGlyph extends Control:
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var ink := Color(0.93, 0.84, 0.62, 0.96)
		draw_arc(Vector2(14, 12), 7.0, PI, TAU, 12, ink, 2.0, true)
		draw_rect(Rect2(4, 12, 20, 16), ink, false, 2.0)
		draw_rect(Rect2(12, 17, 4, 6), ink, true)
