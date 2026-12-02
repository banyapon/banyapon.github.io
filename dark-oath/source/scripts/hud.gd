extends CanvasLayer
## Portraits, bars, boss health, banners, win/lose, and touch controls.

var game: Node

var _cards: Array[Dictionary] = []
var _boss_root: Control
var _boss_fill: ColorRect
var _boss_label: Label
var _wave_label: Label
var _ally_label: Label
var _banner: Label
var _hint: Label
var _end_root: Control
var _end_title: Label
var _end_body: Label
var _flash: ColorRect
var _touch_root: Control
var _joy: Control
var _joy_vec := Vector2.ZERO
var _joy_touch := -1
var _joy_mouse := false
var _ult_button: Button
var _atk_button: Button
var _touch_on := false

func _ready() -> void:
	layer = 10
	game = get_parent()
	_build_flash()
	_build_top()
	_build_boss()
	_build_banner()
	_build_end()
	_build_touch()
	_touch_on = _detect_touch()
	_touch_root.visible = _touch_on
	_hint.visible = not _touch_on


func _process(_delta: float) -> void:
	if game == null:
		return
	_refresh_cards()
	_refresh_boss()
	_wave_label.text = game.wave_text()
	_ally_label.text = "Allies %d/3" % game.recruit_count()
	if _atk_button and _touch_on:
		game.touch_attack_held = _atk_button.button_pressed
	else:
		game.touch_attack_held = false
	if _ult_button:
		var ready := false
		if game.player and not game.player.dead:
			ready = game.player.meter >= 100.0
		_ult_button.modulate = Color(0.75, 0.9, 1.2) if ready else Color(0.75, 0.75, 0.8)
	if _banner.modulate.a > 0.0:
		_banner.modulate.a = move_toward(_banner.modulate.a, 0.0, _delta * 0.45)
	if _flash.color.a > 0.0:
		var c := _flash.color
		c.a = move_toward(c.a, 0.0, _delta * 1.4)
		_flash.color = c
	_joy.queue_redraw()


func show_banner(text: String) -> void:
	_banner.text = text
	_banner.modulate.a = 1.0


func show_end(won: bool) -> void:
	_end_root.visible = true
	if won:
		_end_title.text = "OATH KEPT"
		_end_body.text = "Warlord Malrec falls. The ash gate holds."
	else:
		_end_title.text = "OATH BROKEN"
		_end_body.text = "The company is slain. The gate is lost."


func flash(color: Color) -> void:
	_flash.color = color


func read_touch() -> Vector2:
	if not _touch_on:
		return Vector2.ZERO
	return _joy_vec


func _refresh_cards() -> void:
	for card in _cards:
		var hero = card["hero"]
		if hero == null:
			continue
		var ratio := 0.0 if hero.max_hp <= 0.0 else clampf(hero.hp / hero.max_hp, 0.0, 1.0)
		card["hp"].anchor_right = ratio
		card["sp"].anchor_right = clampf(hero.meter / 100.0, 0.0, 1.0)
		var active: bool = hero == game.player and not hero.dead
		card["panel"].add_theme_stylebox_override("panel", _panel_style(Color(0.93, 0.78, 0.38) if active else Color(1, 1, 1, 0.14)))
		card["name"].text = hero.display_name + ("  †" if hero.dead else "")
		if hero.dead:
			card["name"].modulate = Color(0.55, 0.55, 0.58)
		elif hero.meter >= 100.0:
			card["name"].modulate = Color(0.68, 0.88, 1.0)
		else:
			card["name"].modulate = Color(0.95, 0.93, 0.88)
		card["portrait"].modulate = Color(0.4, 0.4, 0.45) if hero.dead else Color.WHITE


func _refresh_boss() -> void:
	var boss = game.boss
	var show: bool = boss != null and game.boss_started
	_boss_root.visible = show
	if not show:
		return
	var ratio := 0.0 if boss.max_hp <= 0.0 else clampf(boss.hp / boss.max_hp, 0.0, 1.0)
	_boss_fill.anchor_right = ratio
	_boss_label.text = "WARLORD MALREC"


func _build_flash() -> void:
	_flash = ColorRect.new()
	_flash.color = Color(1, 1, 1, 0)
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_flash)


func _build_top() -> void:
	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_TOP_WIDE)
	row.offset_left = 14
	row.offset_right = -14
	row.offset_top = 10
	row.offset_bottom = 108
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(row)
	for i in 4:
		row.add_child(_make_card(i))
	var side := VBoxContainer.new()
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.alignment = BoxContainer.ALIGNMENT_BEGIN
	side.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(side)
	_wave_label = Label.new()
	_wave_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_wave_label.add_theme_font_size_override("font_size", 22)
	_wave_label.add_theme_color_override("font_color", Color(0.95, 0.86, 0.62))
	_wave_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_wave_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	side.add_child(_wave_label)
	_ally_label = Label.new()
	_ally_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_ally_label.add_theme_font_size_override("font_size", 16)
	_ally_label.add_theme_color_override("font_color", Color(0.7, 0.84, 1.0))
	_ally_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	side.add_child(_ally_label)


func _make_card(index: int) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(196, 0)
	panel.add_theme_stylebox_override("panel", _panel_style(Color(1, 1, 1, 0.14)))
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(box)
	var portrait := TextureRect.new()
	portrait.custom_minimum_size = Vector2(52, 70)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	portrait.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(portrait)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(col)
	var name_label := Label.new()
	name_label.add_theme_font_size_override("font_size", 16)
	name_label.add_theme_color_override("font_color", Color(0.95, 0.93, 0.88))
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(name_label)
	var hp := _bar(Color(0.82, 0.18, 0.22), Color(0.28, 0.1, 0.12))
	col.add_child(hp["root"])
	var sp := _bar(Color(0.45, 0.75, 1.0), Color(0.16, 0.2, 0.32))
	col.add_child(sp["root"])
	_cards.append({
		"index": index,
		"panel": panel,
		"portrait": portrait,
		"name": name_label,
		"hp": hp["fill"],
		"sp": sp["fill"],
		"hero": null,
	})
	return panel


func bind_heroes() -> void:
	for card in _cards:
		var hero = game.heroes[card["index"]]
		card["hero"] = hero
		card["portrait"].texture = hero.portrait
		card["name"].text = hero.display_name


func _bar(fill_color: Color, back_color: Color) -> Dictionary:
	var root := ColorRect.new()
	root.color = back_color
	root.custom_minimum_size = Vector2(110, 9)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fill := ColorRect.new()
	fill.color = fill_color
	fill.anchor_right = 1.0
	fill.anchor_bottom = 1.0
	fill.offset_right = 0
	fill.offset_bottom = 0
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(fill)
	# Scale from the left edge so the bar drains toward the left.
	fill.pivot_offset = Vector2.ZERO
	return {"root": root, "fill": fill}


func _build_boss() -> void:
	_boss_root = PanelContainer.new()
	_boss_root.anchor_left = 0.22
	_boss_root.anchor_right = 0.78
	_boss_root.offset_top = 112
	_boss_root.offset_bottom = 162
	_boss_root.add_theme_stylebox_override("panel", _panel_style(Color(0.85, 0.2, 0.16)))
	_boss_root.visible = false
	_boss_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_boss_root)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_root.add_child(col)
	_boss_label = Label.new()
	_boss_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_label.add_theme_font_size_override("font_size", 16)
	_boss_label.add_theme_color_override("font_color", Color(1.0, 0.75, 0.65))
	_boss_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_boss_label)
	var bar := _bar(Color(0.85, 0.12, 0.1), Color(0.2, 0.05, 0.05))
	bar["root"].custom_minimum_size = Vector2(0, 16)
	col.add_child(bar["root"])
	_boss_fill = bar["fill"]


func _build_banner() -> void:
	_banner = Label.new()
	_banner.anchor_left = 0.5
	_banner.anchor_right = 0.5
	_banner.anchor_top = 0.28
	_banner.offset_left = -420
	_banner.offset_right = 420
	_banner.offset_top = 0
	_banner.offset_bottom = 80
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_banner.add_theme_font_size_override("font_size", 40)
	_banner.add_theme_color_override("font_color", Color(0.96, 0.88, 0.7))
	_banner.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	_banner.add_theme_constant_override("shadow_offset_x", 2)
	_banner.add_theme_constant_override("shadow_offset_y", 2)
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_banner)
	_hint = Label.new()
	_hint.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_hint.offset_top = -58
	_hint.offset_bottom = -12
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint.text = "WASD / Arrows move    ·    J attack    ·    K special    ·    Q or Tab switch hero\nGamepad: stick, A attack, B special, LB switch"
	_hint.add_theme_font_size_override("font_size", 15)
	_hint.add_theme_color_override("font_color", Color(0.9, 0.88, 0.82, 0.78))
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hint)


func _build_end() -> void:
	_end_root = PanelContainer.new()
	_end_root.set_anchors_preset(Control.PRESET_CENTER)
	_end_root.offset_left = -280
	_end_root.offset_right = 280
	_end_root.offset_top = -130
	_end_root.offset_bottom = 130
	_end_root.visible = false
	_end_root.add_theme_stylebox_override("panel", _panel_style(Color(0.93, 0.78, 0.42)))
	add_child(_end_root)
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 8)
	_end_root.add_child(col)
	_end_title = Label.new()
	_end_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_title.add_theme_font_size_override("font_size", 36)
	_end_title.add_theme_color_override("font_color", Color(0.97, 0.9, 0.72))
	col.add_child(_end_title)
	_end_body = Label.new()
	_end_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_end_body.add_theme_font_size_override("font_size", 16)
	_end_body.add_theme_color_override("font_color", Color(0.9, 0.88, 0.84))
	col.add_child(_end_body)
	var button := Button.new()
	button.text = "Fight again"
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(180, 42)
	button.pressed.connect(func(): game.restart())
	col.add_child(button)
	var note := Label.new()
	note.text = "Attack or R also restarts"
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.add_theme_font_size_override("font_size", 13)
	note.add_theme_color_override("font_color", Color(0.75, 0.75, 0.7))
	col.add_child(note)


func _build_touch() -> void:
	_touch_root = Control.new()
	_touch_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_touch_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_touch_root)
	_joy = Control.new()
	_joy.anchor_left = 0.0
	_joy.anchor_top = 1.0
	_joy.anchor_right = 0.0
	_joy.anchor_bottom = 1.0
	_joy.offset_left = 28
	_joy.offset_top = -268
	_joy.offset_right = 248
	_joy.offset_bottom = -48
	_joy.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_joy.draw.connect(_draw_joy)
	_touch_root.add_child(_joy)
	var column := VBoxContainer.new()
	column.anchor_left = 1.0
	column.anchor_top = 1.0
	column.anchor_right = 1.0
	column.anchor_bottom = 1.0
	column.offset_left = -168
	column.offset_top = -430
	column.offset_right = -24
	column.offset_bottom = -36
	column.add_theme_constant_override("separation", 14)
	column.alignment = BoxContainer.ALIGNMENT_END
	_touch_root.add_child(column)
	var swap := _round_button("SWAP", 96, Color(0.16, 0.16, 0.22, 0.72), Color(0.8, 0.8, 0.88))
	swap.button_down.connect(func(): game.switch_queued = true)
	column.add_child(swap)
	_ult_button = _round_button("ULT", 110, Color(0.12, 0.18, 0.28, 0.78), Color(0.55, 0.78, 1.0))
	_ult_button.button_down.connect(func(): game.special_queued = true)
	column.add_child(_ult_button)
	_atk_button = _round_button("ATK", 128, Color(0.28, 0.1, 0.12, 0.8), Color(1.0, 0.55, 0.45))
	_atk_button.button_down.connect(func(): game.attack_queued = true)
	column.add_child(_atk_button)


func _draw_joy() -> void:
	var center := _joy.size * 0.5
	var radius := minf(_joy.size.x, _joy.size.y) * 0.46
	_joy.draw_circle(center, radius, Color(1, 1, 1, 0.06))
	_joy.draw_arc(center, radius, 0, TAU, 40, Color(0.8, 0.86, 1.0, 0.55), 3.0, true)
	var knob := center + _joy_vec * radius * 0.52
	_joy.draw_circle(knob, radius * 0.36, Color(0.9, 0.93, 1.0, 0.42))
	_joy.draw_arc(knob, radius * 0.36, 0, TAU, 24, Color(1, 1, 1, 0.8), 2.0, true)


func _round_button(text: String, diameter: float, fill: Color, border: Color) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(diameter, diameter)
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(3)
	style.set_corner_radius_all(int(diameter * 0.5))
	var pressed := style.duplicate()
	pressed.bg_color = fill.lightened(0.18)
	button.add_theme_stylebox_override("normal", style)
	button.add_theme_stylebox_override("hover", pressed)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("focus", style)
	button.add_theme_font_size_override("font_size", 18)
	button.add_theme_color_override("font_color", Color(0.96, 0.95, 0.92))
	button.add_theme_color_override("font_pressed_color", Color(1, 0.95, 0.8))
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	return button


func _panel_style(border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.04, 0.035, 0.06, 0.78)
	style.border_color = border
	style.set_border_width_all(2)
	style.set_corner_radius_all(7)
	style.content_margin_left = 8
	style.content_margin_right = 8
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	return style


func _detect_touch() -> bool:
	# Godot reports a touchscreen on most desktop browsers, so the web build
	# trusts the browser's pointer and touch-point signals instead.
	if OS.has_feature("web"):
		var value = JavaScriptBridge.eval(
			"(function(){try{var touch=(navigator.maxTouchPoints||0)>0;var coarse=!!(window.matchMedia&&(window.matchMedia('(pointer: coarse)').matches||window.matchMedia('(hover: none)').matches));var phone=window.innerHeight>0&&window.innerHeight<=520&&window.innerWidth>window.innerHeight;if(touch&&(coarse||phone))return 1;return 0;}catch(e){return 0;}})()",
			true
		)
		if value == null:
			return false
		return int(value) == 1
	return DisplayServer.is_touchscreen_available()


func _input(event: InputEvent) -> void:
	if not _touch_on:
		return
	var rect := _joy.get_global_rect().grow(24.0)
	if event is InputEventScreenTouch:
		if event.pressed and _joy_touch < 0 and rect.has_point(event.position):
			_joy_touch = event.index
			_update_joy(event.position, rect)
		elif not event.pressed and event.index == _joy_touch:
			_joy_touch = -1
			_joy_vec = Vector2.ZERO
	elif event is InputEventScreenDrag and event.index == _joy_touch:
		_update_joy(event.position, rect)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and _joy_touch < 0:
		if event.pressed and rect.has_point(event.position):
			_joy_mouse = true
			_update_joy(event.position, rect)
		elif not event.pressed:
			_joy_mouse = false
			_joy_vec = Vector2.ZERO
	elif event is InputEventMouseMotion and _joy_mouse:
		_update_joy(event.position, rect)


func _update_joy(pos: Vector2, rect: Rect2) -> void:
	var center := rect.get_center()
	var delta := pos - center
	var max_r := rect.size.x * 0.36
	if delta.length() > max_r:
		delta = delta.normalized() * max_r
	_joy_vec = Vector2.ZERO if max_r <= 1.0 else delta / max_r
