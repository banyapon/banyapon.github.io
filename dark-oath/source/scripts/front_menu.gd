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
	_refresh_patch()

func _refresh_patch() -> void:
	_patch_button.disabled = PatchManager.busy
	_patch_button.text = "DOWNLOADING PATCH" if PatchManager.busy else "UPDATE PATCH"
	_patch_status.text = PatchManager.status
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
