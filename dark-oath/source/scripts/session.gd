extends Node
## Persistent navigation and JSON checkpoint storage (localStorage on Web + user:// JSON fallback).
const SAVE_PATH := "user://dark_oath_save.json"
const LEGACY_SAVE_PATH := "user://dark_oath_checkpoint.dat"
const SETTINGS_PATH := "user://dark_oath_settings.cfg"
const LOCALSTORAGE_KEY := "dark_oath_save_v2"
const LOCALSTORAGE_PIXEL_KEY := "dark_oath_pixel_filter"
const SECRET_HIRES_CODE := "10011983"
const SECRET_STAGE_CODE := "highway to hell"
const TITLE := "res://scenes/title.tscn"
const GAME := "res://scenes/main.tscn"
const OPTIONS := "res://scenes/options.tscn"
const LOADING = preload("res://art/logo/loading.png")
const PIXEL_SHADER = preload("res://shaders/pixel_art.gdshader")
signal hires_unlocked_signal
var pending_save: Dictionary = {}
var busy := false
var pixel_filter_mode := 1 # Default: 1 = Fine Pixels, 2 = Retro Pixels, 0 = Hi-Res (Cheat 10011983)
var hires_unlocked := false
var highway_unlocked := false
var highway_jump := false
var _type_buffer := ""
var _filter_layer: CanvasLayer
var _filter_rect: ColorRect
var _filter_mat: ShaderMaterial
var _cheat_layer: CanvasLayer
var _cheat_panel: PanelContainer
var _cheat_input: LineEdit
var _cheat_status: Label
var _layer: CanvasLayer
var _screen: ColorRect
var _bar: ProgressBar
var _caption: Label
var _image: TextureRect


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_layer = CanvasLayer.new()
	_layer.layer = 100
	add_child(_layer)
	_screen = ColorRect.new()
	_screen.color = Color.BLACK
	_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_layer.add_child(_screen)
	_image = TextureRect.new()
	_image.texture = LOADING
	_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_screen.add_child(_image)
	_bar = ProgressBar.new()
	_bar.show_percentage = false
	_bar.add_theme_stylebox_override("background", _style(Color("191619")))
	_bar.add_theme_stylebox_override("fill", _style(Color("a83135")))
	_screen.add_child(_bar)
	_caption = Label.new()
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.add_theme_font_size_override("font_size", 22)
	_screen.add_child(_caption)
	_screen.resized.connect(_layout)
	_layout()
	_screen.hide()
	_build_pixel_filter()
	_build_cheat_overlay()
	_load_pixel_filter()


func _build_cheat_overlay() -> void:
	_cheat_layer = CanvasLayer.new()
	_cheat_layer.layer = 95
	add_child(_cheat_layer)

	_cheat_panel = PanelContainer.new()
	_cheat_panel.anchor_left = 0.5
	_cheat_panel.anchor_right = 0.5
	_cheat_panel.offset_left = -180
	_cheat_panel.offset_right = 180
	_cheat_panel.offset_top = 24
	_cheat_panel.offset_bottom = 114
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.05, 0.04, 0.08, 0.94)
	st.border_color = Color(0.92, 0.78, 0.42, 0.92)
	st.set_border_width_all(2)
	st.set_corner_radius_all(6)
	st.content_margin_left = 12
	st.content_margin_right = 12
	st.content_margin_top = 8
	st.content_margin_bottom = 8
	_cheat_panel.add_theme_stylebox_override("panel", st)
	_cheat_panel.visible = false
	_cheat_layer.add_child(_cheat_panel)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	_cheat_panel.add_child(col)

	var lbl := Label.new()
	lbl.text = "SECRET CODE  (ESC TO CLOSE)"
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 12)
	lbl.add_theme_color_override("font_color", Color(0.95, 0.84, 0.54))
	col.add_child(lbl)

	_cheat_input = LineEdit.new()
	_cheat_input.placeholder_text = "Enter code..."
	_cheat_input.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cheat_input.max_length = 32
	_cheat_input.text_changed.connect(_on_cheat_text_changed)
	_cheat_input.text_submitted.connect(_on_cheat_submitted)
	col.add_child(_cheat_input)

	_cheat_status = Label.new()
	_cheat_status.text = ""
	_cheat_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cheat_status.add_theme_font_size_override("font_size", 11)
	_cheat_status.add_theme_color_override("font_color", Color(0.55, 0.95, 0.72))
	col.add_child(_cheat_status)


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_P and event.ctrl_pressed and event.shift_pressed:
			_toggle_cheat_overlay()
			get_viewport().set_input_as_handled()
		elif _cheat_panel and _cheat_panel.visible and event.keycode == KEY_ESCAPE:
			_cheat_panel.visible = false
			get_viewport().set_input_as_handled()
		else:
			_remember_stage_key(event)


func _toggle_cheat_overlay() -> void:
	if _cheat_panel == null:
		return
	_cheat_panel.visible = not _cheat_panel.visible
	if _cheat_panel.visible:
		_cheat_input.text = ""
		_cheat_status.text = ""
		_cheat_input.grab_focus()


func _remember_stage_key(event: InputEventKey) -> void:
	if event.ctrl_pressed or event.alt_pressed or event.meta_pressed:
		return
	if get_viewport().gui_get_focus_owner() is LineEdit:
		return
	var ch := ""
	if event.keycode == KEY_SPACE or event.unicode == 32:
		ch = " "
	elif event.unicode >= 33 and event.unicode < 127:
		ch = char(event.unicode).to_lower()
	if ch.is_empty():
		return
	var trial := _type_buffer + ch
	if SECRET_STAGE_CODE.begins_with(trial):
		_type_buffer = trial
		get_viewport().set_input_as_handled()
		if _type_buffer == SECRET_STAGE_CODE:
			_type_buffer = ""
			unlock_signal_yard()
	elif SECRET_STAGE_CODE.begins_with(ch):
		_type_buffer = ch
		get_viewport().set_input_as_handled()
	else:
		_type_buffer = ""


func unlock_signal_yard() -> void:
	highway_unlocked = true
	print("CHEAT_UNLOCKED")
	if _cheat_status:
		_cheat_status.text = "ALL STAGES UNLOCKED"
		_cheat_status.add_theme_color_override("font_color", Color(0.52, 0.96, 0.72))
	if _cheat_panel:
		_cheat_panel.visible = true
	var cur := get_tree().current_scene
	if cur and cur.has_method("_open_seal_forge"):
		cur._open_seal_forge()
	elif cur and cur.has_method("_open_wall_watch"):
		cur._open_wall_watch()
	elif cur and cur.has_method("_open_sold_gate"):
		cur._open_sold_gate()
	elif cur and cur.has_method("_open_signal_yard"):
		cur._open_signal_yard()
	elif cur and cur.name == "Title":
		var save := _default_chapter_save(3)
		save["act3_chapter"] = 7
		save["stage"] = 21
		pending_save = save
		go(GAME)


func _on_cheat_text_changed(txt: String) -> void:
	if txt.strip_edges().to_lower() == SECRET_STAGE_CODE:
		unlock_signal_yard()
		return
	if txt.strip_edges() == SECRET_HIRES_CODE:
		_unlock_hires_cheat()


func _on_cheat_submitted(txt: String) -> void:
	if txt.strip_edges().to_lower() == SECRET_STAGE_CODE:
		unlock_signal_yard()
	elif txt.strip_edges() == SECRET_HIRES_CODE:
		_unlock_hires_cheat()
	else:
		_cheat_status.text = "INVALID CODE"
		_cheat_status.add_theme_color_override("font_color", Color(0.96, 0.42, 0.36))


func _unlock_hires_cheat() -> void:
	hires_unlocked = true
	set_pixel_filter(0, true)
	hires_unlocked_signal.emit()
	_cheat_status.text = "HI-RESOLUTION UNLOCKED!"
	_cheat_status.add_theme_color_override("font_color", Color(0.52, 0.96, 0.72))
	var cur := get_tree().current_scene
	if cur and cur.has_method("banner"):
		cur.banner("HI-RES MODE UNLOCKED  -  PIXEL FILTER DISABLED")
	await get_tree().create_timer(0.85).timeout
	if _cheat_panel:
		_cheat_panel.visible = false


func _build_pixel_filter() -> void:
	_filter_layer = CanvasLayer.new()
	# Layer 5 sits above the game world (layer 0) and background (layer -10),
	# but strictly BELOW HUD & Cutscene Dialog (layer 10) so UI stays 100% crisp!
	_filter_layer.layer = 5
	add_child(_filter_layer)
	_filter_rect = ColorRect.new()
	_filter_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_filter_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_filter_mat = ShaderMaterial.new()
	_filter_mat.shader = PIXEL_SHADER
	_filter_mat.set_shader_parameter("mode", 0)
	_filter_rect.material = _filter_mat
	_filter_rect.visible = false
	_filter_layer.add_child(_filter_rect)


func _process(_delta: float) -> void:
	if _filter_rect:
		var cur := get_tree().current_scene
		var in_game := cur != null and cur.is_in_group("game")
		_filter_rect.visible = pixel_filter_mode > 0 and in_game


func _load_pixel_filter() -> void:
	var m := 1 # Default: Fine Pixels
	var found := false
	if OS.has_feature("web"):
		var raw = JavaScriptBridge.eval("(function(){try{return window.localStorage.getItem('%s')||'';}catch(e){return '';}})()" % LOCALSTORAGE_PIXEL_KEY, true)
		var s := str(raw)
		if s.is_valid_int():
			m = int(s)
			found = true
	if not found:
		var cfg := ConfigFile.new()
		if cfg.load(SETTINGS_PATH) == OK and cfg.has_section_key("video", "pixel_filter"):
			m = int(cfg.get_value("video", "pixel_filter", 1))
	if m == 0:
		hires_unlocked = true
	set_pixel_filter(m, false)


func set_pixel_filter(mode: int, persist: bool = true) -> void:
	pixel_filter_mode = clampi(mode, 0, 2)
	if _filter_mat:
		_filter_mat.set_shader_parameter("mode", pixel_filter_mode)
	if _filter_rect:
		var cur := get_tree().current_scene
		_filter_rect.visible = pixel_filter_mode > 0 and cur != null and cur.is_in_group("game")
	if persist:
		if OS.has_feature("web"):
			JavaScriptBridge.eval("(function(){try{window.localStorage.setItem('%s','%d');}catch(e){}})()" % [LOCALSTORAGE_PIXEL_KEY, pixel_filter_mode], true)
		var cfg := ConfigFile.new()
		cfg.load(SETTINGS_PATH)
		cfg.set_value("video", "pixel_filter", pixel_filter_mode)
		cfg.save(SETTINGS_PATH)


func rumble(weak: float = 0.25, strong: float = 0.35, duration: float = 0.12) -> void:
	var pads := Input.get_connected_joypads()
	if pads.is_empty():
		return
	Input.start_joy_vibration(pads[0], clampf(weak, 0.0, 1.0), clampf(strong, 0.0, 1.0), clampf(duration, 0.04, 0.45))


func _style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(3)
	return style


func _layout() -> void:
	var size := get_viewport().get_visible_rect().size
	var image_size := Vector2(size.x * 0.55, size.x * 0.55 * 0.5625)
	_image.size = image_size
	_image.position = (size - image_size) * 0.5
	_bar.position = Vector2(size.x * 0.275, minf(size.y * 0.88, _image.position.y + image_size.y + 28.0))
	_bar.size = Vector2(size.x * 0.45, 8)
	_caption.position = _bar.position + Vector2(0, 18)
	_caption.size = Vector2(_bar.size.x, 32)


func _read_raw_json() -> String:
	if OS.has_feature("web"):
		var raw = JavaScriptBridge.eval("(function(){try{return window.localStorage.getItem('%s')||'';}catch(e){return '';}})()" % LOCALSTORAGE_KEY, true)
		var s := str(raw)
		if not s.is_empty():
			return s
	if FileAccess.file_exists(SAVE_PATH):
		var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
		if file:
			var txt := file.get_as_text()
			file.close()
			return txt
	return ""


func _write_raw_json(text: String) -> void:
	if OS.has_feature("web"):
		var escaped := text.replace("\\", "\\\\").replace("'", "\\'").replace("\n", "\\n").replace("\r", "")
		JavaScriptBridge.eval("(function(){try{window.localStorage.setItem('%s','%s');}catch(e){}})()" % [LOCALSTORAGE_KEY, escaped], true)
	var file := FileAccess.open(SAVE_PATH + ".tmp", FileAccess.WRITE)
	if file != null:
		file.store_string(text)
		file.close()
		DirAccess.rename_absolute(SAVE_PATH + ".tmp", SAVE_PATH)


func read_save() -> Dictionary:
	var raw := _read_raw_json()
	if raw.is_empty():
		return {}
	var parsed = JSON.parse_string(raw)
	if not parsed is Dictionary:
		return {}
	var data: Dictionary = parsed
	if int(data.get("version", 0)) < 2:
		return {}
	if bool(data.get("fresh", false)):
		return data
	if not data.get("actors") is Array or data["actors"].is_empty():
		return {}
	var valid_flows := [
		"prologue_duel", "prologue_aftermath", "ambush_battle",
		"spawning", "clearing", "marching", "boss", "boss_dragon", "war_camp", "approach_camp", "village", "giant", "village_return", "a2_ready", "a2_wave", "a2_boss", "a2_after", "a2_complete",
		"a3_ready", "a3_wave", "a3_boss", "a3_after", "a3_ashfen", "a3_malrec", "a3_doom", "a3_complete",
		"a4_ready", "a4_wave", "a4_boss", "a4_after", "a4_complete"
	]
	if not str(data.get("flow", "")) in valid_flows:
		return {}
	if data.has("recruited_army"):
		if not data["recruited_army"] is Array or data["recruited_army"].size() > 30:
			return {}
		for level in data["recruited_army"]:
			if not (level is float or level is int) or float(level) != float(int(level)) or int(level) < 1 or int(level) > 3:
				return {}
	var valid_cids := [
		"hero1", "hero2", "hero3", "hero4",
		"enemy1", "enemy2", "ally1", "ally2", "skel1",
		"boss1", "boss2", "boss5", "enemy3", "enemy4", "boss3", "boss4",
		"enemy5", "boss6", "enemy6", "boss7"
	]
	valid_cids.append_array(["thorn_raider", "spore_acolyte", "root_stalker", "briar_archer", "elder_golem", "wendigo", "verdant_knight"])
	valid_cids.append_array(["gray_sword", "barb_hammer", "barb_axe", "naga_spear", "minotaur", "stone_saint", "werewolf", "makkar"])
	valid_cids.append_array(["colossus_fiend", "twinblade_rival", "horned_general"])
	var living_hero := false
	for actor in data["actors"]:
		if not actor is Dictionary or not str(actor.get("char_id", "")) in valid_cids:
			return {}
		for key in ["team", "hero_index", "pos_x", "depth", "facing", "hp", "max_hp", "dmg", "speed", "meter"]:
			if not (actor.get(key) is float or actor.get(key) is int):
				return {}
		if int(actor["hero_index"]) >= 0 and float(actor["hp"]) > 0.0 and not bool(actor.get("dead", false)):
			living_hero = true
	if not living_hero and str(data.get("flow", "")) != "a3_complete":
		return {}
	return data


func has_save() -> bool:
	var data := read_save()
	return not data.is_empty() and not bool(data.get("fresh", false))


func write_save(data: Dictionary) -> void:
	data["version"] = 2
	var json_str := JSON.stringify(data)
	_write_raw_json(json_str)


func reset_save() -> void:
	pending_save = {}
	if OS.has_feature("web"):
		JavaScriptBridge.eval("(function(){try{window.localStorage.removeItem('%s');}catch(e){}})()" % LOCALSTORAGE_KEY, true)
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(SAVE_PATH)
	if FileAccess.file_exists(SAVE_PATH + ".tmp"):
		DirAccess.remove_absolute(SAVE_PATH + ".tmp")
	if FileAccess.file_exists(LEGACY_SAVE_PATH):
		DirAccess.remove_absolute(LEGACY_SAVE_PATH)


func start_new() -> void:
	if busy:
		return
	pending_save = {}
	write_save({"version": 2, "fresh": true})
	go(GAME)


func continue_game() -> void:
	if busy:
		return
	pending_save = read_save()
	if int(pending_save.get("act", 1)) == 4 and not PatchManager.act4_installed:
		PatchManager.status = "Install Act IV with Update Patch to continue"
		PatchManager.changed.emit()
		return
	if int(pending_save.get("act", 1)) == 3 and not PatchManager.act3_installed:
		PatchManager.status = "Install Act III with Update Patch to continue"
		PatchManager.changed.emit()
		return
	if int(pending_save.get("act", 1)) == 2 and not PatchManager.installed:
		PatchManager.status = "Install Act II with Update Patch to continue"
		PatchManager.changed.emit()
		return
	if bool(pending_save.get("act3_complete", false)) and int(pending_save.get("act", 1)) == 3 and str(pending_save.get("flow", "")) == "a3_complete":
		if PatchManager.act4_installed:
			pending_save["enter_act4"] = true
	if bool(pending_save.get("act2_complete", false)) and int(pending_save.get("act", 1)) == 2 and str(pending_save.get("flow", "")) == "a2_complete":
		if not PatchManager.act3_installed:
			PatchManager.status = "Install Act III with Update Patch to continue"
			PatchManager.changed.emit()
			return
		pending_save["enter_act3"] = true
	if bool(pending_save.get("act_one_complete", false)) and int(pending_save.get("act", 1)) == 1 and PatchManager.installed:
		pending_save["enter_act2"] = true
	if not pending_save.is_empty() and not bool(pending_save.get("fresh", false)):
		go(GAME)


func continue_act(target_act: int) -> void:
	if busy:
		return
	if target_act == 2 and not PatchManager.installed:
		PatchManager.status = "Install Act II with Update Patch first"
		PatchManager.changed.emit()
		return
	if target_act == 3 and not PatchManager.act3_installed:
		PatchManager.status = "Install Act III with Update Patch first"
		PatchManager.changed.emit()
		return
	if target_act == 4 and not PatchManager.act4_installed:
		PatchManager.status = "Install Act IV with Update Patch first"
		PatchManager.changed.emit()
		return
	if target_act > 4:
		return
	var save := read_save()
	if target_act == 1:
		if not save.is_empty() and not bool(save.get("fresh", false)) and int(save.get("act", 1)) == 1:
			pending_save = save
			go(GAME)
		else:
			start_new()
		return
	if save.is_empty() or bool(save.get("fresh", false)):
		save = _default_chapter_save(target_act)
	elif int(save.get("act", 1)) != target_act:
		save = save.duplicate(true)
		save["act_one_complete"] = true
		save["skill_mode_unlocked"] = true
		if target_act >= 3:
			save["act2_complete"] = true
		if target_act >= 4:
			save["act3_complete"] = true
		save["enter_act%d" % target_act] = true
		save["act%d_chapter" % target_act] = 0
	pending_save = save
	go(GAME)


func _default_chapter_save(target_act: int) -> Dictionary:
	var party := [
		{"char_id": "hero1", "team": 0, "is_player": true, "is_boss": false, "is_recruit": false, "is_conscript": false, "is_promoted": false, "hero_index": 0, "custom_name": "Kael", "custom_title": "Oathblade", "unit_level": 1, "pos_x": 680.0, "depth": 0.45, "facing": 1.0, "hp": 155.0, "max_hp": 155.0, "dmg": 22.0, "speed": 220.0, "meter": 40.0, "dead": false, "no_surrender": false, "gibbed": false, "oath_abandoned": false, "revive_remaining": 0.0},
		{"char_id": "hero2", "team": 0, "is_player": false, "is_boss": false, "is_recruit": false, "is_conscript": false, "is_promoted": false, "hero_index": 1, "custom_name": "Brynn", "custom_title": "Ironbreaker", "unit_level": 1, "pos_x": 630.0, "depth": 0.38, "facing": 1.0, "hp": 205.0, "max_hp": 205.0, "dmg": 26.0, "speed": 185.0, "meter": 20.0, "dead": false, "no_surrender": false, "gibbed": false, "oath_abandoned": false, "revive_remaining": 0.0},
		{"char_id": "hero3", "team": 0, "is_player": false, "is_boss": false, "is_recruit": false, "is_conscript": false, "is_promoted": false, "hero_index": 2, "custom_name": "Sera", "custom_title": "Duskbow", "unit_level": 1, "pos_x": 580.0, "depth": 0.54, "facing": 1.0, "hp": 122.0, "max_hp": 122.0, "dmg": 19.0, "speed": 215.0, "meter": 20.0, "dead": false, "no_surrender": false, "gibbed": false, "oath_abandoned": false, "revive_remaining": 0.0},
		{"char_id": "hero4", "team": 0, "is_player": false, "is_boss": false, "is_recruit": false, "is_conscript": false, "is_promoted": false, "hero_index": 3, "custom_name": "Doran", "custom_title": "Vardim Lance", "unit_level": 1, "pos_x": 540.0, "depth": 0.62, "facing": 1.0, "hp": 145.0, "max_hp": 145.0, "dmg": 21.0, "speed": 200.0, "meter": 20.0, "dead": false, "no_surrender": false, "gibbed": false, "oath_abandoned": false, "revive_remaining": 0.0},
	]
	return {
		"version": 2,
		"actors": party,
		"recruited_army": [1, 1, 1, 1, 1],
		"ally_reserve_pool": [],
		"gold": 450,
		"skill_mode_unlocked": true,
		"act_one_complete": true,
		"act2_complete": target_act >= 3,
		"act3_complete": target_act >= 4,
		"act": target_act,
		"flow": "a%d_ready" % target_act,
		"enter_act%d" % target_act: true,
		"stage": 11 if target_act == 2 else (14 if target_act == 3 else 18),
		"stage_limit": 4800.0,
		"cam_x": 720.0,
		"main_hero_index": 0,
	}


func go(path: String) -> void:
	if busy:
		return
	busy = true
	_screen.show()
	_layout()
	_bar.value = 0
	_caption.text = "LOADING  0%"
	var old := get_tree().current_scene
	if old:
		old.process_mode = Node.PROCESS_MODE_DISABLED
	await get_tree().process_frame
	await get_tree().process_frame
	var err := ResourceLoader.load_threaded_request(path)
	if err != OK:
		_load_failed(old)
		return
	while true:
		var progress: Array = []
		var status := ResourceLoader.load_threaded_get_status(path, progress)
		_bar.value = 85.0 * float(progress[0]) if not progress.is_empty() else 0.0
		_caption.text = "LOADING  %d%%" % int(_bar.value)
		if status == ResourceLoader.THREAD_LOAD_LOADED:
			break
		if status == ResourceLoader.THREAD_LOAD_FAILED or status == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			_load_failed(old)
			return
		await get_tree().process_frame
	var packed := ResourceLoader.load_threaded_get(path) as PackedScene
	_bar.value = 90
	_caption.text = "PREPARING  90%"
	await get_tree().process_frame
	var next := packed.instantiate()
	if old:
		get_tree().root.remove_child(old)
		old.queue_free()
	get_tree().root.add_child(next)
	get_tree().current_scene = next
	_bar.value = 100
	_caption.text = "READY  100%"
	await get_tree().process_frame
	await get_tree().create_timer(0.16).timeout
	_screen.hide()
	busy = false


func _load_failed(old: Node) -> void:
	if is_instance_valid(old):
		old.process_mode = Node.PROCESS_MODE_INHERIT
	_caption.text = "LOAD FAILED - RETURNING"
	await get_tree().create_timer(1.0).timeout
	_screen.hide()
	busy = false
