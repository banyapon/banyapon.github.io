extends Node
signal changed
const DEFAULT_URL := "https://banyapon.github.io/dark-oath/bundle/manifest.json"
const CACHE := "user://act2.pck"
const META := "user://act2_manifest.json"
var installed := false
var busy := false
var status := "Update Patch"
var content: Dictionary = {}
var version := ""
var request: HTTPRequest
var _manifest: Dictionary = {}
var _base_url := DEFAULT_URL
var _downloading := false
var _textures: Dictionary = {}

func _ready() -> void:
	request = HTTPRequest.new()
	request.timeout = 180.0
	request.download_chunk_size = 1048576
	add_child(request)
	request.request_completed.connect(_completed)
	if FileAccess.file_exists(META):
		var meta = JSON.parse_string(FileAccess.get_file_as_string(META))
		if meta is Dictionary:
			var cached := "user://" + str(meta.get("cached_file", "act2.pck")).get_file()
			if _valid_file(cached, meta):
				_mount(cached, str(meta.get("version", "")))

func _process(_delta: float) -> void:
	if busy and _downloading:
		var total := int(_manifest.get("size", 0))
		status = "Downloading %d%%" % int(100.0 * request.get_downloaded_bytes() / maxf(total, 1))
		changed.emit()

func update_patch(url: String = DEFAULT_URL) -> void:
	if busy:
		return
	busy = true
	_base_url = url
	_downloading = false
	status = "Checking patch..."
	request.download_file = ""
	request.body_size_limit = 65536
	changed.emit()
	if request.request(url) != OK:
		_fail("Cannot connect - retry Update Patch")

func _completed(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		_fail("Patch unavailable (%d) - retry" % code)
		return
	if not _downloading:
		var parsed = JSON.parse_string(body.get_string_from_utf8())
		if not parsed is Dictionary or int(parsed.get("schema", 0)) != 1 or str(parsed.get("id", "")) != "dark-oath-act2":
			_fail("Invalid patch manifest")
			return
		if str(parsed.get("base_release", "")) != "act2-loader-1":
			_fail("This patch requires a newer base game")
			return
		_manifest = parsed
		var name := str(_manifest.get("file", ""))
		var size := int(_manifest.get("size", 0))
		if name.contains("/") or name.contains("\\") or not name.ends_with(".pck") or size <= 0 or size > 150000000 or str(_manifest.get("sha256", "")).length() != 64 or not str(_manifest.get("sha256", "")).is_valid_hex_number():
			_fail("Invalid patch details")
			return
		if installed and version == str(_manifest.get("version", "")):
			busy = false
			status = "Patch up to date"
			changed.emit()
			return
		_downloading = true
		# Web stages the completed byte buffer explicitly; native builds stream to disk.
		request.download_file = "" if OS.has_feature("web") else CACHE + ".part"
		request.body_size_limit = size
		if request.request(_base_url.get_base_dir() + "/" + name) != OK:
			_fail("Download could not start")
		return
	var temp := CACHE + ".part"
	if OS.has_feature("web"):
		var staged := FileAccess.open(temp, FileAccess.WRITE)
		if staged == null:
			_fail("Cannot create patch cache")
			return
		staged.store_buffer(body)
		staged.close()
	if not _valid_file(temp, _manifest):
		_fail("Patch verification failed - retry")
		return
	# Content-addressed cache permits installing another release without changing
	# resources that the current game has already mounted. Activate it on restart.
	var cached_name := "act2-" + str(_manifest["sha256"]).substr(0,16) + ".pck"
	var destination := "user://" + cached_name
	if FileAccess.file_exists(destination):
		DirAccess.remove_absolute(destination)
	if DirAccess.rename_absolute(temp, destination) != OK:
		_fail("Cannot save patch")
		return
	if not installed:
		if not _mount(destination, str(_manifest.get("version", ""))):
			_fail("Cannot install patch")
			return
	else:
		status = "New patch saved - restart game to activate"
	_manifest["cached_file"] = cached_name
	var file := FileAccess.open(META, FileAccess.WRITE)
	if file == null:
		_fail("Cannot save patch index - check storage")
		return
	file.store_string(JSON.stringify(_manifest))
	file.close()
	if OS.has_feature("web"):
		JavaScriptBridge.eval("if(typeof FS !== 'undefined'){FS.syncfs(false,function(e){if(e)console.error(e);});}")
	busy = false
	_downloading = false
	changed.emit()

func _valid_file(path: String, meta: Dictionary) -> bool:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return false
	var size := f.get_length()
	f.close()
	var actual := FileAccess.get_sha256(path)
	var valid := size == int(meta.get("size", -1)) and actual == str(meta.get("sha256", ""))
	if not valid:
		print("PATCH_VERIFY actual=",size,"/",actual," expected=",meta.get("size"),"/",meta.get("sha256"))
	return valid

func _mount(path: String, release: String) -> bool:
	if not ProjectSettings.load_resource_pack(path, false):
		return false
	var parsed = JSON.parse_string(FileAccess.get_file_as_string("res://dlc/act2/campaign.json"))
	if not parsed is Dictionary or not parsed.get("actors") is Dictionary or not parsed.get("chapters") is Array or parsed["chapters"].size() != 3:
		return false
	content = parsed
	version = release
	installed = true
	status = "New map available - Continue"
	print("PATCH_INSTALLED ", version)
	return true

func _fail(message: String) -> void:
	busy = false
	_downloading = false
	status = message
	push_warning("PATCH_FAILED: " + message)
	if FileAccess.file_exists(CACHE + ".part"):
		DirAccess.remove_absolute(CACHE + ".part")
	changed.emit()

func actor_definition(cid: String) -> Dictionary:
	var def: Dictionary = content.get("actors", {}).get(cid, {}).duplicate()
	if not def.is_empty():
		def["aura"] = Color(str(def.get("aura", "80aa60")))
	return def

func texture(path: String) -> Texture2D:
	if not _textures.has(path):
		var img := Image.new()
		if img.load_png_from_buffer(FileAccess.get_file_as_bytes(path)) != OK:
			return null
		_textures[path] = ImageTexture.create_from_image(img)
	return _textures[path]
