extends CanvasLayer
## Half-body Idle Portraits + Lined-up HP & Mana Party Row with strong Active-Hero Coherence,
## plus ESC Pause & Settings overlay.

var game: Node

# Main Party Row (4 half-body portraits with HP & Mana lined up)
var _party_row: HBoxContainer
var _cards: Array[Dictionary] = []
var _select_pulse := 0.0
var _last_player: Node = null

# Top-right subtle status + ESC button
var _corner_box: HBoxContainer
var _wave_label: Label
var _dist_label: Label
var _esc_btn: Button

# Boss bar, banner, end screen, flash
var _boss_root: Control
var _boss_fill: ColorRect
var _boss_label: Label
var _banner: Label
var _end_root: Control
var _end_title: Label
var _end_body: Label
var _flash: ColorRect

# ESC Pause & Settings menu
var _pause_root: ColorRect
var _pause_cards: Array[Dictionary] = []
var _pause_status_label: Label
var _btn_hud_mode: Button
var _btn_fx_alpha: Button
var _btn_range_mode: Button
var _btn_shake: Button
var _btn_touch: Button
var _slider_sfx: HSlider
var _lbl_sfx_val: Label
var _slider_bgm: HSlider
var _lbl_bgm_val: Label

# Touch controls
var _touch_root: Control
var _joy: Control
var _joy_vec := Vector2.ZERO
var _joy_touch := -1
var _joy_mouse := false
var _ult_button: Button
var _atk_button: Button
var _touch_on := false
var _syncing_ui := false


func _ready() -> void:
	layer = 10
	game = get_parent()
	_build_flash()
	_build_party_row()
	_build_corner()
	_build_boss()
	_build_banner()
	_build_touch()
	_build_pause_menu()
	_build_end()
	apply_settings()


func _process(delta: float) -> void:
	if game == null:
		return
	if game.player != _last_player:
		_last_player = game.player
		_select_pulse = 1.0
	else:
		_select_pulse = move_toward(_select_pulse, 0.0, delta * 2.4)

	if _party_row.visible:
		_refresh_cards(delta)
	_refresh_boss()
	_wave_label.text = game.wave_text()
	if "progress_text" in game or game.has_method("progress_text"):
		_dist_label.text = game.progress_text()

	if _pause_root.visible:
		_refresh_pause_party()

	if _atk_button and _touch_on and not game.paused:
		game.touch_attack_held = _atk_button.button_pressed
	else:
		game.touch_attack_held = false

	if _ult_button:
		var ready := false
		if game.player and not game.player.dead:
			ready = game.player.meter >= 100.0
		_ult_button.modulate = Color(0.75, 0.9, 1.2) if ready else Color(0.75, 0.75, 0.8)

	if _banner.modulate.a > 0.0 and not game.paused:
		_banner.modulate.a = move_toward(_banner.modulate.a, 0.0, delta * 0.48)
	if _flash.color.a > 0.0:
		var c := _flash.color
		c.a = move_toward(c.a, 0.0, delta * 1.4)
		_flash.color = c
	if _touch_on:
		_joy.queue_redraw()


func set_pause_visible(show: bool) -> void:
	_pause_root.visible = show
	if show:
		_joy_touch = -1
		_joy_mouse = false
		_joy_vec = Vector2.ZERO
		_refresh_pause_party()
		_refresh_settings_labels()
	apply_settings()


func apply_settings() -> void:
	if game == null:
		return
	var mode: String = game.hud_mode
	var in_play: bool = not _pause_root.visible and game.phase == "play"
	_party_row.visible = in_play and mode != "hidden"
	_wave_label.visible = in_play and mode != "hidden"
	_dist_label.visible = in_play and mode != "hidden"
	_esc_btn.visible = in_play
	_esc_btn.modulate.a = 0.30 if mode == "hidden" else 0.68

	match game.touch_mode:
		"on":
			_touch_on = true
		"off":
			_touch_on = false
		_:
			_touch_on = _detect_touch()
	_touch_root.visible = _touch_on and in_play
	_refresh_settings_labels()


func show_banner(text: String) -> void:
	_banner.text = text
	_banner.modulate.a = 1.0


func show_end(won: bool) -> void:
	_pause_root.visible = false
	_end_root.visible = true
	if won:
		_end_title.text = "THE GATE HOLDS"
		_end_body.text = "Malrec is fallen. The blue line still stands."
	else:
		_end_title.text = "THE LINE BREAKS"
		_end_body.text = "The company is slain. The ash road is lost."


func flash(color: Color) -> void:
	_flash.color = color


func read_touch() -> Vector2:
	if not _touch_on or _pause_root.visible:
		return Vector2.ZERO
	return _joy_vec


func bind_heroes() -> void:
	for card in _cards:
		var hero = game.heroes[card["index"]]
		card["hero"] = hero
		card["portrait"].texture = hero.portrait
		card["name"].text = hero.display_name
		card["accent"].color = hero.aura_color
	for pcard in _pause_cards:
		var hero = game.heroes[pcard["index"]]
		pcard["hero"] = hero
		pcard["portrait"].texture = hero.portrait
		pcard["name"].text = hero.display_name + " · " + hero.title
		pcard["range"].text = hero.range_tag


func _refresh_cards(_delta: float) -> void:
	var compact: bool = game.hud_mode == "minimal"
	var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 180.0)
	for card in _cards:
		var hero = card["hero"]
		if hero == null:
			continue
		var active: bool = hero == game.player and not hero.dead
		var hp_ratio := 0.0 if hero.max_hp <= 0.0 else clampf(hero.hp / hero.max_hp, 0.0, 1.0)
		var mp_ratio := clampf(hero.meter / 100.0, 0.0, 1.0)

		card["hp"].anchor_right = hp_ratio
		card["mp"].anchor_right = mp_ratio
		card["hp_lbl"].text = "%d/%d" % [int(ceil(hero.hp)), int(round(hero.max_hp))]
		card["mp_lbl"].text = "MAX" if hero.meter >= 100.0 else ("%d%%" % int(round(hero.meter)))
		card["mp"].color = Color(0.56, 0.92, 1.0) if hero.meter >= 100.0 else Color(0.28, 0.62, 0.98)

		var aura: Color = hero.aura_color
		var panel: PanelContainer = card["panel"]
		var port_bg: ColorRect = card["portrait_bg"]
		var accent: ColorRect = card["accent"]
		var badge: Label = card["badge"]

		if hero.dead:
			panel.custom_minimum_size = Vector2(174 if compact else 188, 72)
			panel.modulate = Color(0.45, 0.44, 0.48, 0.72)
			panel.add_theme_stylebox_override("panel", _card_style(Color(0.35, 0.25, 0.28, 0.4), Color(0.03, 0.03, 0.04, 0.68), 1))
			port_bg.color = Color(0.06, 0.05, 0.07, 0.6)
			accent.visible = false
			badge.text = "†"
			badge.modulate = Color(0.7, 0.4, 0.4)
			card["portrait"].modulate = Color(0.35, 0.35, 0.4)
		elif active:
			# Strong visual coherence for the currently controlled hero
			var boost := _select_pulse * 0.25
			var border_col := aura.lerp(Color(1.0, 0.88, 0.52), 0.42 + 0.18 * pulse).lightened(boost)
			border_col.a = 0.98
			var bg_col := Color(0.07, 0.06, 0.10, 0.93).lerp(Color(aura.r * 0.22, aura.g * 0.22, aura.b * 0.26, 0.95), 0.45)
			panel.custom_minimum_size = Vector2(226 if not compact else 212, 88)
			panel.modulate = Color(1.05 + boost * 0.3, 1.05 + boost * 0.3, 1.05 + boost * 0.3, 1.0)
			panel.add_theme_stylebox_override("panel", _card_style(border_col, bg_col, 2))
			port_bg.color = Color(aura.r * 0.35, aura.g * 0.35, aura.b * 0.42, 0.52 + 0.14 * pulse)
			accent.visible = true
			accent.color = border_col
			badge.text = "◆ LEAD"
			badge.modulate = Color(1.0, 0.90, 0.55)
			card["name"].modulate = Color(1.0, 0.97, 0.90)
			card["portrait"].modulate = Color.WHITE
		else:
			# Subdued companion cards so the controlled hero pops immediately
			panel.custom_minimum_size = Vector2(176 if compact else 192, 76)
			panel.modulate = Color(0.74, 0.75, 0.80, 0.82 if not compact else 0.70)
			panel.add_theme_stylebox_override("panel", _card_style(Color(1.0, 1.0, 1.0, 0.14), Color(0.035, 0.032, 0.052, 0.72), 1))
			port_bg.color = Color(0.07, 0.065, 0.10, 0.55)
			accent.visible = false
			badge.text = "[%d]" % (int(card["index"]) + 1)
			badge.modulate = Color(0.68, 0.70, 0.76, 0.75)
			card["name"].modulate = Color(0.88, 0.87, 0.84)
			card["portrait"].modulate = Color(0.9, 0.9, 0.94)


func _refresh_boss() -> void:
	var boss = game.boss
	var show: bool = boss != null and game.boss_started and not _pause_root.visible and game.hud_mode != "hidden"
	_boss_root.visible = show
	if not show:
		return
	var ratio := 0.0 if boss.max_hp <= 0.0 else clampf(boss.hp / boss.max_hp, 0.0, 1.0)
	_boss_fill.anchor_right = ratio
	_boss_label.text = "WARLORD MALREC"


func _refresh_pause_party() -> void:
	_pause_status_label.text = "%s   ·   Allies %d / 3" % [game.wave_text(), game.recruit_count()]
	for pcard in _pause_cards:
		var hero = pcard["hero"]
		if hero == null:
			continue
		var ratio := 0.0 if hero.max_hp <= 0.0 else clampf(hero.hp / hero.max_hp, 0.0, 1.0)
		pcard["hp"].anchor_right = ratio
		pcard["sp"].anchor_right = clampf(hero.meter / 100.0, 0.0, 1.0)
		var active: bool = hero == game.player and not hero.dead
		var border: Color = Color(hero.aura_color).lerp(Color(0.96, 0.82, 0.42), 0.45) if active else Color(1, 1, 1, 0.16)
		pcard["panel"].add_theme_stylebox_override("panel", _panel_style(border, 0.90))
		var status_suffix := "  [FALLEN]" if hero.dead else ("  [ACTIVE]" if active else "")
		pcard["name"].text = hero.display_name + " · " + hero.title + status_suffix
		pcard["portrait"].modulate = Color(0.35, 0.35, 0.4) if hero.dead else Color.WHITE
		pcard["range"].modulate = hero.aura_color.lightened(0.25)


func _refresh_settings_labels() -> void:
	if game == null or _btn_hud_mode == null:
		return
	_syncing_ui = true
	var hud_names := {"party": "Party Row", "minimal": "Compact Row", "hidden": "Hidden (ESC)"}
	_btn_hud_mode.text = str(hud_names.get(game.hud_mode, "Party Row"))

	var fx_names := {"low": "Low", "normal": "Normal", "high": "High"}
	_btn_fx_alpha.text = str(fx_names.get(game.fx_alpha_level, "High"))

	var range_names := {"player": "Active Hero", "all": "All Heroes", "off": "Off"}
	_btn_range_mode.text = str(range_names.get(game.range_indicator_mode, "Active Hero"))

	if game.shake_scale <= 0.05:
		_btn_shake.text = "Off"
	elif game.shake_scale < 0.75:
		_btn_shake.text = "50%"
	else:
		_btn_shake.text = "100%"

	var touch_names := {"auto": "Auto", "off": "Off", "on": "On"}
	_btn_touch.text = str(touch_names.get(game.touch_mode, "Auto"))

	_slider_sfx.value = round(game.sfx_vol * 100.0)
	_lbl_sfx_val.text = "%d%%" % int(round(game.sfx_vol * 100.0))
	_slider_bgm.value = round(game.bgm_vol * 100.0)
	_lbl_bgm_val.text = "%d%%" % int(round(game.bgm_vol * 100.0))
	_syncing_ui = false


func _build_flash() -> void:
	_flash = ColorRect.new()
	_flash.color = Color(1, 1, 1, 0)
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_flash)


func _build_party_row() -> void:
	_party_row = HBoxContainer.new()
	_party_row.offset_left = 14
	_party_row.offset_top = 10
	_party_row.offset_right = 920
	_party_row.offset_bottom = 102
	_party_row.alignment = BoxContainer.ALIGNMENT_BEGIN
	_party_row.add_theme_constant_override("separation", 8)
	_party_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_party_row)
	for i in 4:
		_party_row.add_child(_make_party_card(i))


func _make_party_card(index: int) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(196, 80)
	panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	panel.add_theme_stylebox_override("panel", _card_style(Color(1, 1, 1, 0.16), Color(0.04, 0.035, 0.06, 0.78), 1))
	panel.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			if game and index < game.heroes.size():
				var h = game.heroes[index]
				if h and not h.dead:
					game.select_hero(h)
					game.sfx.play("ui")
	)

	var outer_v := VBoxContainer.new()
	outer_v.add_theme_constant_override("separation", 4)
	outer_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(outer_v)

	# Top coherent glow strip (visible on active controlled hero)
	var accent := ColorRect.new()
	accent.custom_minimum_size = Vector2(0, 3)
	accent.color = Color(0.95, 0.82, 0.42)
	accent.mouse_filter = Control.MOUSE_FILTER_IGNORE
	outer_v.add_child(accent)

	var box := HBoxContainer.new()
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 8)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	outer_v.add_child(box)

	# Half-body portrait frame cropped from idle_1
	var port_wrap := Control.new()
	port_wrap.custom_minimum_size = Vector2(60, 68)
	port_wrap.clip_contents = true
	port_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(port_wrap)

	var port_bg := ColorRect.new()
	port_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	port_bg.color = Color(0.08, 0.07, 0.12, 0.6)
	port_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	port_wrap.add_child(port_bg)

	var portrait := TextureRect.new()
	portrait.set_anchors_preset(Control.PRESET_FULL_RECT)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	portrait.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	port_wrap.add_child(portrait)

	# Right column: Name + Active Coherence Badge, then HP & Mana stacked cleanly
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 5)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(col)

	var head_row := HBoxContainer.new()
	head_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(head_row)

	var name_label := Label.new()
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.add_theme_font_size_override("font_size", 15)
	name_label.add_theme_color_override("font_color", Color(0.96, 0.94, 0.88))
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head_row.add_child(name_label)

	var badge := Label.new()
	badge.add_theme_font_size_override("font_size", 11)
	badge.add_theme_color_override("font_color", Color(0.98, 0.86, 0.48))
	badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head_row.add_child(badge)

	var hp := _labeled_bar("HP", Color(0.86, 0.19, 0.24), Color(0.24, 0.08, 0.10), 11.0)
	col.add_child(hp["row"])

	var mp := _labeled_bar("MP", Color(0.28, 0.62, 0.98), Color(0.12, 0.16, 0.28), 10.0)
	col.add_child(mp["row"])

	_cards.append({
		"index": index,
		"panel": panel,
		"accent": accent,
		"portrait_bg": port_bg,
		"portrait": portrait,
		"name": name_label,
		"badge": badge,
		"hp": hp["fill"],
		"hp_lbl": hp["val"],
		"mp": mp["fill"],
		"mp_lbl": mp["val"],
		"hero": null,
	})
	return panel


func _labeled_bar(tag: String, fill_color: Color, back_color: Color, height: float) -> Dictionary:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var tag_lbl := Label.new()
	tag_lbl.text = tag
	tag_lbl.custom_minimum_size = Vector2(20, 0)
	tag_lbl.add_theme_font_size_override("font_size", 10)
	tag_lbl.add_theme_color_override("font_color", Color(0.82, 0.82, 0.86, 0.88))
	tag_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(tag_lbl)

	var root := ColorRect.new()
	root.color = back_color
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	root.custom_minimum_size = Vector2(64, height)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(root)

	var fill := ColorRect.new()
	fill.color = fill_color
	fill.anchor_right = 1.0
	fill.anchor_bottom = 1.0
	fill.offset_right = 0
	fill.offset_bottom = 0
	fill.pivot_offset = Vector2.ZERO
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(fill)

	var val_lbl := Label.new()
	val_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	val_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	val_lbl.offset_right = -3
	val_lbl.add_theme_font_size_override("font_size", 9)
	val_lbl.add_theme_color_override("font_color", Color(1.0, 0.98, 0.95, 0.92))
	val_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	val_lbl.add_theme_constant_override("shadow_offset_x", 1)
	val_lbl.add_theme_constant_override("shadow_offset_y", 1)
	val_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(val_lbl)

	return {"row": row, "root": root, "fill": fill, "val": val_lbl}


func _build_corner() -> void:
	var col := VBoxContainer.new()
	col.anchor_left = 1.0
	col.anchor_right = 1.0
	col.offset_left = -250
	col.offset_right = -14
	col.offset_top = 12
	col.offset_bottom = 68
	col.add_theme_constant_override("separation", 3)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(col)

	_corner_box = HBoxContainer.new()
	_corner_box.alignment = BoxContainer.ALIGNMENT_END
	_corner_box.add_theme_constant_override("separation", 10)
	_corner_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_corner_box)

	_wave_label = Label.new()
	_wave_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_wave_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_wave_label.add_theme_font_size_override("font_size", 16)
	_wave_label.add_theme_color_override("font_color", Color(0.95, 0.86, 0.62, 0.88))
	_wave_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_corner_box.add_child(_wave_label)

	_esc_btn = _small_button("ESC · Pause", 96)
	_esc_btn.pressed.connect(func(): game.toggle_pause())
	_corner_box.add_child(_esc_btn)

	_dist_label = Label.new()
	_dist_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_dist_label.add_theme_font_size_override("font_size", 16)
	_dist_label.add_theme_color_override("font_color", Color(0.9, 0.92, 0.96, 0.94))
	_dist_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_dist_label)


func _bar(fill_color: Color, back_color: Color, height := 9.0) -> Dictionary:
	var root := ColorRect.new()
	root.color = back_color
	root.custom_minimum_size = Vector2(96, height)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fill := ColorRect.new()
	fill.color = fill_color
	fill.anchor_right = 1.0
	fill.anchor_bottom = 1.0
	fill.offset_right = 0
	fill.offset_bottom = 0
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(fill)
	fill.pivot_offset = Vector2.ZERO
	return {"root": root, "fill": fill}


func _build_boss() -> void:
	_boss_root = PanelContainer.new()
	_boss_root.anchor_left = 0.26
	_boss_root.anchor_right = 0.74
	_boss_root.offset_top = 104
	_boss_root.offset_bottom = 146
	_boss_root.add_theme_stylebox_override("panel", _panel_style(Color(0.85, 0.2, 0.16, 0.78), 0.78))
	_boss_root.visible = false
	_boss_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_boss_root)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 3)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_root.add_child(col)
	_boss_label = Label.new()
	_boss_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_label.add_theme_font_size_override("font_size", 14)
	_boss_label.add_theme_color_override("font_color", Color(1.0, 0.78, 0.68))
	_boss_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_boss_label)
	var bar := _bar(Color(0.86, 0.14, 0.12), Color(0.2, 0.05, 0.05), 11.0)
	bar["root"].custom_minimum_size = Vector2(0, 11)
	col.add_child(bar["root"])
	_boss_fill = bar["fill"]


func _build_banner() -> void:
	_banner = Label.new()
	_banner.anchor_left = 0.5
	_banner.anchor_right = 0.5
	_banner.anchor_top = 0.24
	_banner.offset_left = -420
	_banner.offset_right = 420
	_banner.offset_top = 0
	_banner.offset_bottom = 68
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_banner.add_theme_font_size_override("font_size", 34)
	_banner.add_theme_color_override("font_color", Color(0.96, 0.88, 0.7))
	_banner.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	_banner.add_theme_constant_override("shadow_offset_x", 2)
	_banner.add_theme_constant_override("shadow_offset_y", 2)
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_banner)


func _build_pause_menu() -> void:
	_pause_root = ColorRect.new()
	_pause_root.color = Color(0.015, 0.012, 0.028, 0.80)
	_pause_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_root.visible = false
	add_child(_pause_root)

	var dialog := PanelContainer.new()
	dialog.set_anchors_preset(Control.PRESET_CENTER)
	dialog.offset_left = -430
	dialog.offset_right = 430
	dialog.offset_top = -255
	dialog.offset_bottom = 255
	dialog.add_theme_stylebox_override("panel", _dialog_style(Color(0.92, 0.78, 0.42)))
	_pause_root.add_child(dialog)

	var main_col := VBoxContainer.new()
	main_col.add_theme_constant_override("separation", 12)
	dialog.add_child(main_col)

	var header := HBoxContainer.new()
	main_col.add_child(header)
	var title_lbl := Label.new()
	title_lbl.text = "PAUSED  ·  FALLEN KNIGHT"
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.add_theme_font_size_override("font_size", 24)
	title_lbl.add_theme_color_override("font_color", Color(0.97, 0.90, 0.72))
	header.add_child(title_lbl)

	_pause_status_label = Label.new()
	_pause_status_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_pause_status_label.add_theme_font_size_override("font_size", 15)
	_pause_status_label.add_theme_color_override("font_color", Color(0.75, 0.86, 1.0))
	header.add_child(_pause_status_label)

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 18)
	main_col.add_child(body)

	var left_col := VBoxContainer.new()
	left_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_col.add_theme_constant_override("separation", 7)
	body.add_child(left_col)

	var party_hdr := Label.new()
	party_hdr.text = "COMPANY & ATTACK RANGES  (Click or press 1–4)"
	party_hdr.add_theme_font_size_override("font_size", 13)
	party_hdr.add_theme_color_override("font_color", Color(0.86, 0.78, 0.58))
	left_col.add_child(party_hdr)

	for i in 4:
		left_col.add_child(_make_pause_hero_card(i))

	var ctrl_panel := PanelContainer.new()
	ctrl_panel.add_theme_stylebox_override("panel", _panel_style(Color(1, 1, 1, 0.12), 0.55))
	left_col.add_child(ctrl_panel)
	var ctrl_lbl := Label.new()
	ctrl_lbl.text = "Controls:  WASD / Arrows Move  ·  J Attack  ·  K Mana Special  ·  1–4 / Q / Tab Switch\nGamepad:  Left Stick  ·  A / X Attack  ·  B / Y Special  ·  LB / RB Switch"
	ctrl_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ctrl_lbl.add_theme_font_size_override("font_size", 12)
	ctrl_lbl.add_theme_color_override("font_color", Color(0.82, 0.82, 0.80))
	ctrl_panel.add_child(ctrl_lbl)

	var right_col := VBoxContainer.new()
	right_col.custom_minimum_size = Vector2(360, 0)
	right_col.add_theme_constant_override("separation", 9)
	body.add_child(right_col)

	var set_hdr := Label.new()
	set_hdr.text = "SETTINGS  (ตั้งค่า)"
	set_hdr.add_theme_font_size_override("font_size", 13)
	set_hdr.add_theme_color_override("font_color", Color(0.86, 0.78, 0.58))
	right_col.add_child(set_hdr)

	_btn_hud_mode = _add_setting_toggle(right_col, "HUD บนหน้าจอ", func():
		var order := ["party", "minimal", "hidden"]
		var idx := (order.find(game.hud_mode) + 1) % order.size()
		game.hud_mode = order[idx]
		game.apply_and_save_settings()
		game.sfx.play("ui")
	)

	_btn_fx_alpha = _add_setting_toggle(right_col, "Effect Alpha การต่อสู้", func():
		var order := ["high", "normal", "low"]
		var idx := (order.find(game.fx_alpha_level) + 1) % order.size()
		game.fx_alpha_level = order[idx]
		game.apply_and_save_settings()
		game.sfx.play("ui")
	)

	_btn_range_mode = _add_setting_toggle(right_col, "แสดงเส้นระยะโจมตี", func():
		var order := ["player", "all", "off"]
		var idx := (order.find(game.range_indicator_mode) + 1) % order.size()
		game.range_indicator_mode = order[idx]
		game.apply_and_save_settings()
		game.sfx.play("ui")
	)

	_btn_shake = _add_setting_toggle(right_col, "สั่นหน้าจอ (Shake)", func():
		if game.shake_scale >= 0.9:
			game.shake_scale = 0.5
		elif game.shake_scale >= 0.25:
			game.shake_scale = 0.0
		else:
			game.shake_scale = 1.0
		game.apply_and_save_settings()
		game.sfx.play("ui")
	)

	_btn_touch = _add_setting_toggle(right_col, "ปุ่มสัมผัส (Touch UI)", func():
		var order := ["auto", "off", "on"]
		var idx := (order.find(game.touch_mode) + 1) % order.size()
		game.touch_mode = order[idx]
		game.apply_and_save_settings()
		game.sfx.play("ui")
	)

	var sfx_row := _add_setting_slider(right_col, "ระดับเสียงเอฟเฟกต์ (SFX)", func(v: float):
		if _syncing_ui:
			return
		game.sfx_vol = clampf(v / 100.0, 0.0, 1.0)
		game.apply_and_save_settings()
	)
	_slider_sfx = sfx_row["slider"]
	_lbl_sfx_val = sfx_row["val"]

	var bgm_row := _add_setting_slider(right_col, "เสียงบรรยากาศ (BGM)", func(v: float):
		if _syncing_ui:
			return
		game.bgm_vol = clampf(v / 100.0, 0.0, 1.0)
		game.apply_and_save_settings()
	)
	_slider_bgm = bgm_row["slider"]
	_lbl_bgm_val = bgm_row["val"]

	var footer := HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_END
	footer.add_theme_constant_override("separation", 12)
	main_col.add_child(footer)

	var restart_btn := _action_button("Restart Stage (R)", Color(0.20, 0.10, 0.12, 0.92), Color(0.85, 0.42, 0.36))
	restart_btn.pressed.connect(func(): game.restart())
	footer.add_child(restart_btn)

	var resume_btn := _action_button("Resume Game (ESC)", Color(0.16, 0.14, 0.08, 0.95), Color(0.95, 0.80, 0.42))
	resume_btn.pressed.connect(func(): game.set_paused_state(false))
	footer.add_child(resume_btn)


func _make_pause_hero_card(index: int) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _panel_style(Color(1, 1, 1, 0.16), 0.88))
	panel.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			if index < game.heroes.size():
				var h = game.heroes[index]
				if h and not h.dead:
					game.select_hero(h)
					game.sfx.play("ui")
					_refresh_pause_party()
	)

	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(box)

	var portrait := TextureRect.new()
	portrait.custom_minimum_size = Vector2(46, 52)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	portrait.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(portrait)

	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 4)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(col)

	var top_line := HBoxContainer.new()
	top_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(top_line)

	var name_lbl := Label.new()
	name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_lbl.add_theme_font_size_override("font_size", 14)
	name_lbl.add_theme_color_override("font_color", Color(0.96, 0.94, 0.88))
	name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_line.add_child(name_lbl)

	var range_lbl := Label.new()
	range_lbl.add_theme_font_size_override("font_size", 12)
	range_lbl.add_theme_color_override("font_color", Color(0.75, 0.9, 1.0))
	range_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_line.add_child(range_lbl)

	var hp := _bar(Color(0.84, 0.20, 0.24), Color(0.26, 0.09, 0.11), 7.0)
	col.add_child(hp["root"])
	var sp := _bar(Color(0.28, 0.62, 0.98), Color(0.15, 0.19, 0.30), 5.0)
	col.add_child(sp["root"])

	_pause_cards.append({
		"index": index,
		"panel": panel,
		"portrait": portrait,
		"name": name_lbl,
		"range": range_lbl,
		"hp": hp["fill"],
		"sp": sp["fill"],
		"hero": null,
	})
	return panel


func _add_setting_toggle(parent: VBoxContainer, label_text: String, on_click: Callable) -> Button:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	parent.add_child(row)

	var lbl := Label.new()
	lbl.text = label_text
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 14)
	lbl.add_theme_color_override("font_color", Color(0.92, 0.90, 0.86))
	row.add_child(lbl)

	var btn := _small_button("", 136)
	btn.pressed.connect(on_click)
	row.add_child(btn)
	return btn


func _add_setting_slider(parent: VBoxContainer, label_text: String, on_change: Callable) -> Dictionary:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	parent.add_child(col)

	var head := HBoxContainer.new()
	col.add_child(head)

	var lbl := Label.new()
	lbl.text = label_text
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.add_theme_font_size_override("font_size", 13)
	lbl.add_theme_color_override("font_color", Color(0.90, 0.88, 0.84))
	head.add_child(lbl)

	var val_lbl := Label.new()
	val_lbl.add_theme_font_size_override("font_size", 13)
	val_lbl.add_theme_color_override("font_color", Color(0.95, 0.84, 0.56))
	head.add_child(val_lbl)

	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 100.0
	slider.step = 5.0
	slider.focus_mode = Control.FOCUS_NONE
	slider.value_changed.connect(on_change)
	col.add_child(slider)
	return {"slider": slider, "val": val_lbl}


func _build_end() -> void:
	_end_root = PanelContainer.new()
	_end_root.set_anchors_preset(Control.PRESET_CENTER)
	_end_root.offset_left = -280
	_end_root.offset_right = 280
	_end_root.offset_top = -130
	_end_root.offset_bottom = 130
	_end_root.visible = false
	_end_root.add_theme_stylebox_override("panel", _dialog_style(Color(0.93, 0.78, 0.42)))
	add_child(_end_root)
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 10)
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
	var button := _action_button("Fight Again", Color(0.16, 0.14, 0.08, 0.95), Color(0.95, 0.80, 0.42))
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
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
	var swap := _round_button("SWAP", 92, Color(0.16, 0.16, 0.22, 0.68), Color(0.8, 0.8, 0.88))
	swap.button_down.connect(func(): game.switch_queued = true)
	column.add_child(swap)
	_ult_button = _round_button("ULT", 106, Color(0.12, 0.18, 0.28, 0.72), Color(0.55, 0.78, 1.0))
	_ult_button.button_down.connect(func(): game.special_queued = true)
	column.add_child(_ult_button)
	_atk_button = _round_button("ATK", 124, Color(0.28, 0.1, 0.12, 0.76), Color(1.0, 0.55, 0.45))
	_atk_button.button_down.connect(func(): game.attack_queued = true)
	column.add_child(_atk_button)


func _draw_joy() -> void:
	var center := _joy.size * 0.5
	var radius := minf(_joy.size.x, _joy.size.y) * 0.46
	_joy.draw_circle(center, radius, Color(1, 1, 1, 0.06))
	_joy.draw_arc(center, radius, 0, TAU, 40, Color(0.8, 0.86, 1.0, 0.5), 2.5, true)
	var knob := center + _joy_vec * radius * 0.52
	_joy.draw_circle(knob, radius * 0.36, Color(0.9, 0.93, 1.0, 0.38))
	_joy.draw_arc(knob, radius * 0.36, 0, TAU, 24, Color(1, 1, 1, 0.75), 2.0, true)


func _small_button(text: String, min_w: float) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.focus_mode = Control.FOCUS_NONE
	btn.custom_minimum_size = Vector2(min_w, 30)
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.08, 0.075, 0.12, 0.82)
	st.border_color = Color(0.75, 0.68, 0.48, 0.55)
	st.set_border_width_all(1)
	st.set_corner_radius_all(6)
	st.content_margin_left = 10
	st.content_margin_right = 10
	var hv := st.duplicate()
	hv.bg_color = Color(0.16, 0.15, 0.22, 0.92)
	hv.border_color = Color(0.95, 0.82, 0.46, 0.9)
	btn.add_theme_stylebox_override("normal", st)
	btn.add_theme_stylebox_override("hover", hv)
	btn.add_theme_stylebox_override("pressed", hv)
	btn.add_theme_stylebox_override("focus", st)
	btn.add_theme_font_size_override("font_size", 13)
	btn.add_theme_color_override("font_color", Color(0.95, 0.92, 0.84))
	return btn


func _action_button(text: String, fill: Color, border: Color) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.focus_mode = Control.FOCUS_NONE
	btn.custom_minimum_size = Vector2(188, 38)
	var st := StyleBoxFlat.new()
	st.bg_color = fill
	st.border_color = border
	st.set_border_width_all(2)
	st.set_corner_radius_all(7)
	st.content_margin_left = 14
	st.content_margin_right = 14
	var hv := st.duplicate()
	hv.bg_color = fill.lightened(0.14)
	btn.add_theme_stylebox_override("normal", st)
	btn.add_theme_stylebox_override("hover", hv)
	btn.add_theme_stylebox_override("pressed", hv)
	btn.add_theme_stylebox_override("focus", st)
	btn.add_theme_font_size_override("font_size", 15)
	btn.add_theme_color_override("font_color", Color(0.97, 0.94, 0.88))
	return btn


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
	button.add_theme_font_size_override("font_size", 17)
	button.add_theme_color_override("font_color", Color(0.96, 0.95, 0.92))
	button.add_theme_color_override("font_pressed_color", Color(1, 0.95, 0.8))
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	return button


func _card_style(border: Color, bg: Color, bw: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(bw)
	style.set_corner_radius_all(8)
	style.content_margin_left = 7
	style.content_margin_right = 8
	style.content_margin_top = 5
	style.content_margin_bottom = 6
	return style


func _panel_style(border: Color, alpha := 0.78) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.04, 0.035, 0.06, alpha)
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(7)
	style.content_margin_left = 8
	style.content_margin_right = 8
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	return style


func _dialog_style(border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.042, 0.075, 0.95)
	style.border_color = border
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	style.content_margin_left = 20
	style.content_margin_right = 20
	style.content_margin_top = 16
	style.content_margin_bottom = 16
	return style


func _detect_touch() -> bool:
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
	if not _touch_on or _pause_root.visible:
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
	var d := pos - center
	var max_r := rect.size.x * 0.36
	if d.length() > max_r:
		d = d.normalized() * max_r
	_joy_vec = Vector2.ZERO if max_r <= 1.0 else d / max_r
