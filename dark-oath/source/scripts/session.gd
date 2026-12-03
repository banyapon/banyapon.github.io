extends Node
## Persistent navigation and JSON checkpoint storage (localStorage on Web + user:// JSON fallback).
const SAVE_PATH := "user://dark_oath_save.json"
const LEGACY_SAVE_PATH := "user://dark_oath_checkpoint.dat"
const LOCALSTORAGE_KEY := "dark_oath_save_v2"
const TITLE := "res://scenes/title.tscn"
const GAME := "res://scenes/main.tscn"
const OPTIONS := "res://scenes/options.tscn"
const LOADING = preload("res://art/logo/loading.png")
var pending_save: Dictionary = {}
var busy := false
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
		"spawning", "clearing", "marching", "boss", "boss_dragon"
	]
	if not str(data.get("flow", "")) in valid_flows:
		return {}
	var valid_cids := [
		"hero1", "hero2", "hero3", "hero4",
		"enemy1", "enemy2", "ally1", "skel1",
		"boss1", "boss2"
	]
	var living_hero := false
	for actor in data["actors"]:
		if not actor is Dictionary or not str(actor.get("char_id", "")) in valid_cids:
			return {}
		for key in ["team", "hero_index", "pos_x", "depth", "facing", "hp", "max_hp", "dmg", "speed", "meter"]:
			if not (actor.get(key) is float or actor.get(key) is int):
				return {}
		if int(actor["hero_index"]) >= 0 and float(actor["hp"]) > 0.0 and not bool(actor.get("dead", false)):
			living_hero = true
	if not living_hero:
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
	if not pending_save.is_empty() and not bool(pending_save.get("fresh", false)):
		go(GAME)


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
