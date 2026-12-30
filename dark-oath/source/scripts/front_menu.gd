extends Control
@export var options := false
const SETTINGS := "user://dark_oath_settings.cfg"
const LOGO = preload("res://art/logo/logo.png")
var _audio: Node
var _config := ConfigFile.new()
var _panel: VBoxContainer
var _resume: Button
var _patch_button: Button
var _patch_status: Label
var _story_overlay: ColorRect
var _story_grid: GridContainer
var _story_summary: Label

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_config.load(SETTINGS)
	_audio = preload("res://scripts/sfx.gd").new()
	_audio.initial_bgm = "title"
	add_child(_audio)
	_apply_audio()
	var background := ColorRect.new()
	background.color = Color("090909")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	var embers := ColorRect.new()
	embers.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	embers.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ember_mat := ShaderMaterial.new()
	ember_mat.shader = preload("res://shaders/title_embers.gdshader")
	embers.material = ember_mat
	add_child(embers)
	var logo := TextureRect.new()
	logo.texture = LOGO
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var logo_mat := ShaderMaterial.new()
	logo_mat.shader = preload("res://shaders/logo_pixel.gdshader")
	logo.material = logo_mat
	logo.anchor_left = 0.20
	logo.anchor_right = 0.80
	logo.anchor_top = 0.04
	logo.anchor_bottom = 0.56 if not options else 0.40
	add_child(logo)
	_panel = VBoxContainer.new()
	_panel.anchor_left = 0.32
	_panel.anchor_right = 0.68
	_panel.anchor_top = 0.56 if not options else 0.40
	_panel.anchor_bottom = 0.94
	_panel.add_theme_constant_override("separation", 12)
	add_child(_panel)
	if options:
		_build_options()
	else:
		_button("START GAME", Session.start_new).grab_focus()
		var resume := _button("CONTINUE", Session.continue_game)
		_resume = resume
		resume.disabled = not Session.has_save()
		resume.tooltip_text = "Resume the latest autosave" if not resume.disabled else "Start a game to create a checkpoint"
		_button("STORY (CONTINUE MODE)", _open_story_grid)
		_button("OPTIONS", func(): Session.go(Session.OPTIONS))
		var hint := Label.new()
		hint.text = "YOUR JOURNEY IS SAVED AUTOMATICALLY"
		hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hint.add_theme_font_size_override("font_size", 16)
		hint.modulate = Color("8c8170")
		_panel.add_child(hint)
		_build_patch_menu()

func _build_patch_menu() -> void:
	_patch_button = _button("UPDATE PATCH", func(): PatchManager.update_patch(str(ProjectSettings.get_setting("patch/manifest_url", PatchManager.DEFAULT_URL))))
	_panel.remove_child(_patch_button)
	add_child(_patch_button)
	_patch_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_patch_button.position = Vector2(size.x - 214, 20)
	_patch_button.size = Vector2(194, 42)
	_patch_status = Label.new()
	_patch_status.anchor_left = 1.0
	_patch_status.anchor_right = 1.0
	_patch_status.offset_left = -490
	_patch_status.offset_right = -20
	_patch_status.offset_top = 70
	_patch_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_patch_status.add_theme_font_size_override("font_size", 20)
	_patch_status.add_theme_color_override("font_color", Color("bce2b0"))
	add_child(_patch_status)
	PatchManager.changed.connect(_refresh_patch)
	_build_story_grid()
	_refresh_patch()

func _build_story_grid() -> void:
	_story_overlay = ColorRect.new()
	_story_overlay.color = Color(0.03, 0.025, 0.045, 0.94)
	_story_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_story_overlay.visible = false
	add_child(_story_overlay)

	var frame := PanelContainer.new()
	frame.set_anchors_preset(Control.PRESET_CENTER)
	frame.offset_left = -480
	frame.offset_right = 480
	frame.offset_top = -270
	frame.offset_bottom = 270
	var box_st := StyleBoxFlat.new()
	box_st.bg_color = Color(0.06, 0.055, 0.085, 0.98)
	box_st.border_color = Color("b89a5a")
	box_st.set_border_width_all(2)
	box_st.set_corner_radius_all(8)
	box_st.content_margin_left = 22
	box_st.content_margin_right = 22
	box_st.content_margin_top = 18
	box_st.content_margin_bottom = 18
	frame.add_theme_stylebox_override("panel", box_st)
	_story_overlay.add_child(frame)

	var root_col := VBoxContainer.new()
	root_col.add_theme_constant_override("separation", 14)
	frame.add_child(root_col)

	var hdr := HBoxContainer.new()
	root_col.add_child(hdr)

	var title := Label.new()
	title.text = "STORY  -  CONTINUE MODE (CHAPTERS)"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", Color("e8d29c"))
	hdr.add_child(title)

	_story_summary = Label.new()
	_story_summary.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_story_summary.add_theme_font_size_override("font_size", 16)
	_story_summary.add_theme_color_override("font_color", Color("bce2b0"))
	hdr.add_child(_story_summary)

	_story_grid = GridContainer.new()
	_story_grid.columns = 3
	_story_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_story_grid.add_theme_constant_override("h_separation", 14)
	_story_grid.add_theme_constant_override("v_separation", 14)
	root_col.add_child(_story_grid)

	var foot := HBoxContainer.new()
	foot.alignment = BoxContainer.ALIGNMENT_CENTER
	foot.add_theme_constant_override("separation", 18)
	root_col.add_child(foot)

	var upd := Button.new()
	upd.text = "CHECK / UPDATE PATCHES"
	upd.custom_minimum_size = Vector2(260, 40)
	upd.add_theme_font_size_override("font_size", 17)
	upd.pressed.connect(func():
		_audio.play("ui")
		PatchManager.update_patch(str(ProjectSettings.get_setting("patch/manifest_url", PatchManager.DEFAULT_URL)))
	)
	foot.add_child(upd)

	var back := Button.new()
	back.text = "BACK TO TITLE"
	back.custom_minimum_size = Vector2(200, 40)
	back.add_theme_font_size_override("font_size", 17)
	back.pressed.connect(func():
		_audio.play("ui")
		_story_overlay.visible = false
	)
	foot.add_child(back)

func _open_story_grid() -> void:
	_refresh_story_grid()
	_story_overlay.visible = true

func _refresh_story_grid() -> void:
	if _story_grid == null:
		return
	for c in _story_grid.get_children():
		c.queue_free()
	var chapters: Array[Dictionary] = PatchManager.chapters_catalog()
	var ready_count := PatchManager.installed_act_count()
	_story_summary.text = "%d / %d ACTS INSTALLED" % [ready_count, chapters.size()]
	var save := Session.read_save()
	var cur_act := int(save.get("act", 1)) if not save.is_empty() else 1
	for ch in chapters:
		var act_num := int(ch["act"])
		var is_inst := bool(ch["installed"])
		var is_rel := bool(ch["released"])
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var cst := StyleBoxFlat.new()
		cst.bg_color = Color(0.10, 0.09, 0.14, 0.96) if is_inst else Color(0.06, 0.06, 0.08, 0.85)
		cst.border_color = Color("e2b963") if (is_inst and act_num == cur_act) else (Color("6896b8") if is_inst else Color("44424d"))
		cst.set_border_width_all(2)
		cst.set_corner_radius_all(6)
		cst.content_margin_left = 12
		cst.content_margin_right = 12
		cst.content_margin_top = 10
		cst.content_margin_bottom = 10
		card.add_theme_stylebox_override("panel", cst)
		_story_grid.add_child(card)

		var v := VBoxContainer.new()
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.add_theme_constant_override("separation", 6)
		card.add_child(v)

		var rom := Label.new()
		rom.text = str(ch["roman"])
		rom.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		rom.add_theme_font_size_override("font_size", 22)
		rom.add_theme_color_override("font_color", Color("f2d588") if is_inst else Color("777380"))
		v.add_child(rom)

		var ttl := Label.new()
		ttl.text = str(ch["title"])
		ttl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ttl.add_theme_font_size_override("font_size", 16)
		ttl.add_theme_color_override("font_color", Color("ece8dc") if is_inst else Color("6e6a74"))
		v.add_child(ttl)

		var sub := Label.new()
		sub.text = str(ch["subtitle"])
		sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sub.add_theme_font_size_override("font_size", 12)
		sub.add_theme_color_override("font_color", Color("9aa6b5") if is_inst else Color("585460"))
		v.add_child(sub)
		var shot_path := ""
		if act_num == 3 and ResourceLoader.exists("res://art/gallery/stage_21.png"):
			shot_path = "res://art/gallery/stage_21.png"
		elif act_num == 3 and ResourceLoader.exists("res://art/gallery/stage_20.png"):
			shot_path = "res://art/gallery/stage_20.png"
		elif act_num == 3 and ResourceLoader.exists("res://art/gallery/stage_19.png"):
			shot_path = "res://art/gallery/stage_19.png"
		elif act_num == 3 and ResourceLoader.exists("res://art/gallery/stage_18.png"):
			shot_path = "res://art/gallery/stage_18.png"
		if shot_path != "":
			var shot := TextureRect.new()
			shot.custom_minimum_size = Vector2(0, 78)
			shot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			shot.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			shot.texture = load(shot_path)
			v.add_child(shot)

		var act_btn := Button.new()
		act_btn.custom_minimum_size = Vector2(180, 34)
		act_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		act_btn.add_theme_font_size_override("font_size", 15)
		if is_inst:
			act_btn.text = "CONTINUE %s" % str(ch["roman"]) if (act_num == cur_act and not save.is_empty()) else "PLAY %s" % str(ch["roman"])
			act_btn.pressed.connect(func():
				_audio.play("ui")
				Session.continue_act(act_num)
			)
		elif is_rel:
			act_btn.text = "DOWNLOAD PATCH"
			act_btn.disabled = PatchManager.busy
			act_btn.pressed.connect(func():
				_audio.play("ui")
				PatchManager.update_patch(str(ProjectSettings.get_setting("patch/manifest_url", PatchManager.DEFAULT_URL)))
			)
		else:
			var rel_date := str(ch.get("release_at", "")).substr(0, 10)
			act_btn.text = ("RELEASES %s" % rel_date) if not rel_date.is_empty() else "LOCKED"
			act_btn.disabled = true
		v.add_child(act_btn)

func _refresh_patch() -> void:
	_patch_button.disabled = PatchManager.busy
	_patch_button.text = "DOWNLOADING PATCH" if PatchManager.busy else "UPDATE PATCH"
	_patch_status.text = PatchManager.status
	_refresh_story_grid()
	var save := Session.read_save()
	if PatchManager.act4_installed and bool(save.get("act3_complete", false)) and int(save.get("act", 1)) == 3:
		_resume.text = "CONTINUE - NEW MAP: THE RECLAMATION"
	elif int(save.get("act", 1)) == 4 and PatchManager.act4_installed:
		_resume.text = "CONTINUE - ACT IV"
	elif bool(save.get("act3_complete", false)) and int(save.get("act", 1)) == 3 and not PatchManager.act4_installed and not PatchManager.busy:
		_resume.text = "CONTINUE - ACT III COMPLETE"
		_patch_status.text = "Install Act IV with Update Patch"
	elif PatchManager.act3_installed and bool(save.get("act2_complete", false)) and int(save.get("act", 1)) == 2:
		_resume.text = "CONTINUE - NEW MAP: THE RED SIEGE"
	elif int(save.get("act", 1)) == 3 and PatchManager.act3_installed:
		_resume.text = "CONTINUE - ACT III"
	elif bool(save.get("act2_complete", false)) and int(save.get("act", 1)) == 2 and not PatchManager.act3_installed and not PatchManager.busy:
		_resume.text = "CONTINUE - ACT II COMPLETE"
		_patch_status.text = "Install Act III with Update Patch"
	elif PatchManager.installed:
		if bool(save.get("act_one_complete", false)) and int(save.get("act", 1)) == 1:
			_resume.text = "CONTINUE - NEW MAP: CURSED FOREST"
		elif int(save.get("act", 1)) == 2:
			_resume.text = "CONTINUE - ACT II"
		else:
			_patch_status.text = "New map installed - complete Act I to continue"

func _button(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size.y = 34
	button.add_theme_font_size_override("font_size", 18)
	button.add_theme_color_override("font_color", Color("dfd0ab"))
	for state in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
		var style := StyleBoxFlat.new()
		style.draw_center = false
		style.bg_color = Color(0.78, 0.16, 0.16, 0.0)
		style.border_color = Color("c62828")
		style.set_border_width_all(1 if state in ["hover", "hover_pressed"] else 0)
		style.content_margin_top = 4
		style.content_margin_bottom = 4
		button.add_theme_stylebox_override(state, style)
	button.pressed.connect(func():
		_audio.play("ui")
		action.call()
	)
	_panel.add_child(button)
	return button

func _build_options() -> void:
	var title := Label.new()
	title.text = "OPTIONS"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 32)
	_panel.add_child(title)
	_slider("SFX", "sfx_vol", 0.8)
	_slider("BGM", "bgm_vol", 0.7)
	var row := HBoxContainer.new()
	_panel.add_child(row)
	var label := Label.new()
	label.text = "DIFFICULTY"
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_font_size_override("font_size", 24)
	row.add_child(label)
	var choice := OptionButton.new()
	choice.custom_minimum_size = Vector2(180, 44)
	choice.add_theme_font_size_override("font_size", 24)
	for item in ["EASY", "NORMAL", "HARD"]:
		choice.add_item(item)
	choice.selected = clampi(int(_config.get_value("game", "difficulty", 1)), 0, 2)
	choice.item_selected.connect(func(index: int):
		_config.set_value("game", "difficulty", index)
		_config.save(SETTINGS)
		_audio.play("ui")
	)
	row.add_child(choice)

	var pf_row := HBoxContainer.new()
	_panel.add_child(pf_row)
	var pf_label := Label.new()
	pf_label.text = "PIXEL ART FILTER"
	pf_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pf_label.add_theme_font_size_override("font_size", 24)
	pf_row.add_child(pf_label)
	var pf_choice := OptionButton.new()
	pf_choice.custom_minimum_size = Vector2(210, 44)
	pf_choice.add_theme_font_size_override("font_size", 22)
	var rebuild_pf := func():
		pf_choice.clear()
		pf_choice.add_item("FINE PIXELS")
		pf_choice.add_item("RETRO PIXELS")
		if Session.hires_unlocked:
			pf_choice.add_item("HI-RES (NO FILTER)")
		if Session.pixel_filter_mode == 0 and Session.hires_unlocked:
			pf_choice.selected = 2
		elif Session.pixel_filter_mode == 2:
			pf_choice.selected = 1
		else:
			pf_choice.selected = 0
	rebuild_pf.call()
	pf_choice.item_selected.connect(func(index: int):
		var mode := 0 if index == 2 else (2 if index == 1 else 1)
		Session.set_pixel_filter(mode, true)
		_audio.play("ui")
	)
	if not Session.hires_unlocked_signal.is_connected(rebuild_pf):
		Session.hires_unlocked_signal.connect(rebuild_pf)
	pf_row.add_child(pf_choice)

	var pad_hint := Label.new()
	var pads := Input.get_connected_joypads()
	var pad_state := "CONNECTED (%s)" % Input.get_joy_name(pads[0]) if not pads.is_empty() else "READY (CONNECT CONTROLLER)"
	pad_hint.text = "GAMEPAD: %s  -  A/X ATK - B SKILL - Y REVIVE - LB/RB HERO - LT/RT HEAL TARGET ? L3 HEAL ? START PAUSE" % pad_state
	pad_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pad_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pad_hint.add_theme_font_size_override("font_size", 13)
	pad_hint.modulate = Color(0.74, 0.84, 0.94, 0.85)
	_panel.add_child(pad_hint)

	var reset_status := Label.new()
	reset_status.text = ""
	reset_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	reset_status.add_theme_font_size_override("font_size", 16)
	reset_status.modulate = Color(0.95, 0.56, 0.44)
	_button("RESET SAVE DATA", func():
		Session.reset_save()
		reset_status.text = "SAVE DATA CLEARED  -  READY FOR A NEW OATH"
	)
	_panel.add_child(reset_status)
	_button("BACK", func(): Session.go(Session.TITLE))
	choice.grab_focus()

func _slider(label_text: String, key: String, default: float) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	_panel.add_child(row)
	var label := Label.new()
	label.text = label_text
	label.custom_minimum_size.x = 60
	label.add_theme_font_size_override("font_size", 24)
	row.add_child(label)
	var slider := HSlider.new()
	slider.min_value = 0
	slider.max_value = 100
	slider.step = 1
	slider.value = float(_config.get_value("audio", key, default)) * 100.0
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.custom_minimum_size.y = 44
	row.add_child(slider)
	var value := Label.new()
	value.text = "%d%%" % int(slider.value)
	value.custom_minimum_size.x = 50
	value.add_theme_font_size_override("font_size", 22)
	row.add_child(value)
	slider.value_changed.connect(func(level: float):
		value.text = "%d%%" % int(level)
		_config.set_value("audio", key, level / 100.0)
		_config.save(SETTINGS)
		_apply_audio()
		if key == "sfx_vol":
			_audio.play("ui")
	)

func _apply_audio() -> void:
	_audio.set_sfx_volume(float(_config.get_value("audio", "sfx_vol", 0.8)))
	_audio.set_bgm_volume(float(_config.get_value("audio", "bgm_vol", 0.7)))

func _unhandled_input(event: InputEvent) -> void:
	if options and event.is_action_pressed("ui_cancel"):
		Session.go(Session.TITLE)
	elif not options and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		get_tree().quit()
