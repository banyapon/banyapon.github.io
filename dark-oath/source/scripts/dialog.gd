extends CanvasLayer
## Data-driven dialog. Each scene is a JSON file in res://story/.

const PORTRAITS := {
	"kael": "res://art/sprites/hero1/hero1_idle_1.png",
	"brynn": "res://art/sprites/hero2/hero2_idle_1.png",
	"sera": "res://art/sprites/hero3/hero3_idle_1.png",
	"doran": "res://art/sprites/hero4/hero4_idle_1.png",
	"malrec": "res://art/sprites/boss1/boss1_idle_1.png",
	"soldier": "res://art/sprites/enemy1/enemy1_idle_1.png",
}
const CROPS := {
	"kael": Rect2(114, 20, 112, 150),
	"brynn": Rect2(82, 18, 112, 150),
	"sera": Rect2(92, 14, 114, 150),
	"doran": Rect2(84, 28, 108, 146),
	"malrec": Rect2(70, 8, 140, 160),
	"soldier": Rect2(78, 20, 120, 150),
}

var game: Node
var _lines: Array = []
var _index := 0
var _on_done: Callable
var _active := false

var _root: Control
var _portrait: TextureRect
var _name: Label
var _body: Label
var _hint: Label

func _ready() -> void:
	layer = 40
	visible = false
	_build()


func play(scene_id: String, on_done: Callable) -> void:
	var data = _load_scene(scene_id)
	_lines = data.get("lines", []) if data is Dictionary else []
	_index = 0
	_on_done = on_done
	_active = true
	visible = true
	_show_line()


func _load_scene(scene_id: String):
	var path := "res://story/%s.json" % scene_id
	var loaded = load(path)
	if loaded is JSON:
		return loaded.data
	return loaded


func _show_line() -> void:
	if _index >= _lines.size():
		_finish()
		return
	var line: Dictionary = _lines[_index]
	var speaker := str(line.get("speaker", "kael"))
	_name.text = str(line.get("name", speaker))
	_body.text = str(line.get("text", ""))
	var tex: Texture2D = load(PORTRAITS.get(speaker, PORTRAITS["kael"]))
	var atlas := AtlasTexture.new()
	atlas.atlas = tex
	atlas.region = CROPS.get(speaker, Rect2(80, 16, 120, 150))
	_portrait.texture = atlas
	_hint.text = "J, click, or tap  ·  %d / %d" % [_index + 1, _lines.size()]


func _advance() -> void:
	if not _active:
		return
	_index += 1
	_show_line()


func _skip() -> void:
	if not _active:
		return
	_finish()


func _finish() -> void:
	if not _active:
		return
	_active = false
	visible = false
	var done := _on_done
	_on_done = Callable()
	if done.is_valid():
		done.call()


func _build() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)

	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	panel.offset_left = 36
	panel.offset_right = -36
	panel.offset_top = -210
	panel.offset_bottom = -28
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.04, 0.035, 0.06, 0.92)
	style.border_color = Color(0.78, 0.66, 0.42, 0.9)
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	panel.add_theme_stylebox_override("panel", style)
	_root.add_child(panel)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	panel.add_child(row)

	_portrait = TextureRect.new()
	_portrait.custom_minimum_size = Vector2(96, 132)
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	row.add_child(_portrait)

	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 6)
	row.add_child(col)

	var head := HBoxContainer.new()
	col.add_child(head)
	_name = Label.new()
	_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name.add_theme_font_size_override("font_size", 22)
	_name.add_theme_color_override("font_color", Color(0.95, 0.84, 0.58))
	head.add_child(_name)
	var skip := Button.new()
	skip.text = "Skip"
	skip.focus_mode = Control.FOCUS_NONE
	skip.custom_minimum_size = Vector2(88, 34)
	skip.pressed.connect(_skip)
	head.add_child(skip)

	_body = Label.new()
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.custom_minimum_size = Vector2(0, 72)
	_body.add_theme_font_size_override("font_size", 18)
	_body.add_theme_color_override("font_color", Color(0.94, 0.92, 0.88))
	col.add_child(_body)

	_hint = Label.new()
	_hint.add_theme_font_size_override("font_size", 13)
	_hint.add_theme_color_override("font_color", Color(0.7, 0.72, 0.78))
	col.add_child(_hint)


func _input(event: InputEvent) -> void:
	if not _active:
		return
	var advance := false
	if event.is_action_pressed("attack") or event.is_action_pressed("ui_accept"):
		advance = true
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		advance = true
	elif event is InputEventScreenTouch and event.pressed:
		advance = true
	if advance:
		_advance()
		get_viewport().set_input_as_handled()
