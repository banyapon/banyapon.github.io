extends Node
signal changed
const DEFAULT_URL := "https://banyapon.github.io/dark-oath/bundle/manifest.json"
const CACHE := "user://act2.pck"
const META := "user://act2_manifest.json"
const CACHE3 := "user://act3.pck"
const META3 := "user://act3_manifest.json"
const CACHE4 := "user://act4.pck"
const META4 := "user://act4_manifest.json"
var installed := false
var act3_installed := false
var act4_installed := false
var busy := false
var status := "Update Patch"
var content: Dictionary = {}
var act3_content: Dictionary = {}
var act4_content: Dictionary = {}
var version := ""
var act3_version := ""
var act4_version := ""
var act3_release_at := "2026-12-19T00:00:00Z"
var act4_release_at := "2027-01-02T00:00:00Z"
var _phase := ""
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
	if FileAccess.file_exists(META3):
		var meta3 = JSON.parse_string(FileAccess.get_file_as_string(META3))
		if meta3 is Dictionary:
			var cached3 := "user://" + str(meta3.get("cached_file", "act3.pck")).get_file()
			if _valid_file(cached3, meta3):
				_mount_act3(cached3, str(meta3.get("version", "")))
	if not act3_installed and FileAccess.file_exists("res://dlc/act3/campaign.json"):
		var local = JSON.parse_string(FileAccess.get_file_as_string("res://dlc/act3/campaign.json"))
		if _valid_act3(local):
			act3_content = local
			act3_installed = true
			act3_version = str(local.get("version", "editor"))
	if FileAccess.file_exists(META4):
		var meta4 = JSON.parse_string(FileAccess.get_file_as_string(META4))
		if meta4 is Dictionary:
			var cached4 := "user://" + str(meta4.get("cached_file", "act4.pck")).get_file()
			if _valid_file(cached4, meta4):
				_mount_act4(cached4, str(meta4.get("version", "")))
	if not act4_installed and FileAccess.file_exists("res://dlc/act4/campaign.json"):
		var local4 = JSON.parse_string(FileAccess.get_file_as_string("res://dlc/act4/campaign.json"))
		if _valid_act4(local4):
			act4_content = local4
			act4_installed = true
			act4_version = str(local4.get("version", "editor"))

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
	_phase = "act2_manifest"
	_downloading = false
	status = "Checking patch..."
	request.download_file = ""
	request.body_size_limit = 65536
	changed.emit()
	if request.request(url) != OK:
		_fail("Cannot connect - retry Update Patch")

func _completed(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		if _phase.begins_with("act4"):
			_act4_absent()
			return
		if _phase.begins_with("act3"):
			_act3_absent()
			return
		_fail("Patch unavailable (%d) - retry" % code)
		return
	if _phase == "act4_manifest":
		_accept_act4_manifest(body)
		return
	if _phase == "act4_file":
		_accept_act4_file(body)
		return
	if _phase == "act3_manifest":
		_accept_act3_manifest(body)
		return
	if _phase == "act3_file":
		_accept_act3_file(body)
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
			_check_act3()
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
	_check_act3()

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

func _check_act3() -> void:
	_phase = "act3_manifest"
	_downloading = false
	busy = true
	status = "Checking Act III..."
	request.download_file = ""
	request.body_size_limit = 65536
	changed.emit()
	if request.request(_base_url.get_base_dir() + "/act3-manifest.json") != OK:
		_act3_absent()

func _accept_act3_manifest(body: PackedByteArray) -> void:
	var parsed = JSON.parse_string(body.get_string_from_utf8())
	if not _valid_act3_manifest(parsed):
		_act3_absent()
		return
	_manifest = parsed
	act3_release_at = str(parsed.get("release_at", act3_release_at))
	if not _is_released(act3_release_at):
		_check_act4()
		return
	if act3_installed and act3_version == str(parsed.get("version", "")):
		_check_act4()
		return
	_phase = "act3_file"
	_downloading = true
	request.download_file = "" if OS.has_feature("web") else CACHE3 + ".part"
	request.body_size_limit = int(parsed.get("size", 0))
	if request.request(_base_url.get_base_dir() + "/" + str(parsed.get("file", ""))) != OK:
		_act3_absent()

func _accept_act3_file(body: PackedByteArray) -> void:
	var temp := CACHE3 + ".part"
	if OS.has_feature("web"):
		var staged := FileAccess.open(temp, FileAccess.WRITE)
		if staged == null:
			_act3_absent()
			return
		staged.store_buffer(body)
		staged.close()
	if not _valid_file(temp, _manifest):
		status = "Act III verification failed - retry"
		busy = false
		_downloading = false
		changed.emit()
		return
	var cached_name := "act3-" + str(_manifest["sha256"]).substr(0, 16) + ".pck"
	var destination := "user://" + cached_name
	if FileAccess.file_exists(destination):
		DirAccess.remove_absolute(destination)
	if DirAccess.rename_absolute(temp, destination) != OK:
		_act3_absent()
		return
	if not act3_installed:
		if not _mount_act3(destination, str(_manifest.get("version", ""))):
			_act3_absent()
			return
	else:
		status = "Act III saved - restart game to activate"
	_manifest["cached_file"] = cached_name
	var file := FileAccess.open(META3, FileAccess.WRITE)
	if file == null:
		_act3_absent()
		return
	file.store_string(JSON.stringify(_manifest))
	file.close()
	_check_act4()

func _act3_absent() -> void:
	_check_act4()

func _valid_act3_manifest(parsed) -> bool:
	if not parsed is Dictionary or int(parsed.get("schema", 0)) != 1 or str(parsed.get("id", "")) != "dark-oath-act3":
		return false
	if str(parsed.get("base_release", "")) != "act3-loader-1":
		return false
	var name := str(parsed.get("file", ""))
	var size := int(parsed.get("size", 0))
	var digest := str(parsed.get("sha256", ""))
	return not name.contains("/") and not name.contains("\\") and name.ends_with(".pck") and size > 0 and size <= 150000000 and digest.length() == 64 and digest.is_valid_hex_number()

func _valid_act3(parsed) -> bool:
	return parsed is Dictionary and parsed.get("actors") is Dictionary and parsed.get("chapters") is Array and parsed["chapters"].size() >= 4

func _mount_act3(path: String, release: String) -> bool:
	if not ProjectSettings.load_resource_pack(path, false):
		return false
	var parsed = JSON.parse_string(FileAccess.get_file_as_string("res://dlc/act3/campaign.json"))
	if not _valid_act3(parsed):
		return false
	act3_content = parsed
	act3_version = release
	act3_installed = true
	status = "New map available - Continue"
	print("ACT3_INSTALLED ", act3_version)
	return true

func _check_act4() -> void:
	_phase = "act4_manifest"
	_downloading = false
	busy = true
	status = "Checking Act IV..."
	request.download_file = ""
	request.body_size_limit = 65536
	changed.emit()
	if request.request(_base_url.get_base_dir() + "/act4-manifest.json") != OK:
		_act4_absent()

func _accept_act4_manifest(body: PackedByteArray) -> void:
	var parsed = JSON.parse_string(body.get_string_from_utf8())
	if not _valid_act4_manifest(parsed):
		_act4_absent()
		return
	_manifest = parsed
	act4_release_at = str(parsed.get("release_at", act4_release_at))
	if not _is_released(act4_release_at):
		_act4_absent()
		return
	if act4_installed and act4_version == str(parsed.get("version", "")):
		busy = false
		_downloading = false
		status = "Patches up to date"
		changed.emit()
		return
	_phase = "act4_file"
	_downloading = true
	request.download_file = "" if OS.has_feature("web") else CACHE4 + ".part"
	request.body_size_limit = int(parsed.get("size", 0))
	if request.request(_base_url.get_base_dir() + "/" + str(parsed.get("file", ""))) != OK:
		_act4_absent()

func _accept_act4_file(body: PackedByteArray) -> void:
	var temp := CACHE4 + ".part"
	if OS.has_feature("web"):
		var staged := FileAccess.open(temp, FileAccess.WRITE)
		if staged == null:
			_act4_absent()
			return
		staged.store_buffer(body)
		staged.close()
	if not _valid_file(temp, _manifest):
		status = "Act IV verification failed - retry"
		busy = false
		_downloading = false
		changed.emit()
		return
	var cached_name := "act4-" + str(_manifest["sha256"]).substr(0, 16) + ".pck"
	var destination := "user://" + cached_name
	if FileAccess.file_exists(destination):
		DirAccess.remove_absolute(destination)
	if DirAccess.rename_absolute(temp, destination) != OK:
		_act4_absent()
		return
	if not act4_installed:
		if not _mount_act4(destination, str(_manifest.get("version", ""))):
			_act4_absent()
			return
	else:
		status = "Act IV saved - restart game to activate"
	_manifest["cached_file"] = cached_name
	var file := FileAccess.open(META4, FileAccess.WRITE)
	if file == null:
		_act4_absent()
		return
	file.store_string(JSON.stringify(_manifest))
	file.close()
	busy = false
	_downloading = false
	if status != "Act IV saved - restart game to activate":
		status = "New map available - Continue"
	changed.emit()

func _act4_absent() -> void:
	busy = false
	_downloading = false
	_phase = ""
	if act4_installed:
		status = "Act IV ready - Continue"
	elif act3_installed:
		status = "Act III ready - Continue"
	elif installed:
		status = "New map available - Continue"
	else:
		status = "Update Patch"
	changed.emit()

func _valid_act4_manifest(parsed) -> bool:
	if not parsed is Dictionary or int(parsed.get("schema", 0)) != 1 or str(parsed.get("id", "")) != "dark-oath-act4":
		return false
	if str(parsed.get("base_release", "")) != "act4-loader-1":
		return false
	var name := str(parsed.get("file", ""))
	var size := int(parsed.get("size", 0))
	var digest := str(parsed.get("sha256", ""))
	return not name.contains("/") and not name.contains("\\") and name.ends_with(".pck") and size > 0 and size <= 150000000 and digest.length() == 64 and digest.is_valid_hex_number()

func _valid_act4(parsed) -> bool:
	return parsed is Dictionary and parsed.get("actors") is Dictionary and parsed.get("chapters") is Array and parsed["chapters"].size() == 3

func _mount_act4(path: String, release: String) -> bool:
	if not ProjectSettings.load_resource_pack(path, false):
		return false
	var parsed = JSON.parse_string(FileAccess.get_file_as_string("res://dlc/act4/campaign.json"))
	if not _valid_act4(parsed):
		return false
	act4_content = parsed
	act4_version = release
	act4_installed = true
	status = "New map available - Continue"
	print("ACT4_INSTALLED ", act4_version)
	return true

func actor_definition(cid: String) -> Dictionary:
	var table: Dictionary = {}
	if act4_content.get("actors", {}).has(cid):
		table = act4_content["actors"]
	elif act3_content.get("actors", {}).has(cid):
		table = act3_content["actors"]
	else:
		table = content.get("actors", {})
	var def: Dictionary = table.get(cid, {}).duplicate()
	if not def.is_empty():
		def["aura"] = Color(str(def.get("aura", "80aa60")))
	return def

func texture(path: String) -> Texture2D:
	if not _textures.has(path):
		var bytes := FileAccess.get_file_as_bytes(path)
		if bytes.is_empty():
			return null
		var img := Image.new()
		if img.load_png_from_buffer(bytes) != OK:
			return null
		_textures[path] = ImageTexture.create_from_image(img)
	return _textures[path]

func _is_released(iso_utc: String) -> bool:
	if iso_utc.is_empty():
		return true
	var target_unix := Time.get_unix_time_from_datetime_string(iso_utc)
	if target_unix <= 0:
		return true
	return Time.get_unix_time_from_system() >= target_unix

func chapters_catalog() -> Array[Dictionary]:
	return [
		{
			"act": 1,
			"roman": "ACT I",
			"title": "Road to Vardim",
			"subtitle": "Base Game  -  Ashfen & The War",
			"installed": true,
			"released": true,
			"release_at": "",
			"version": "base",
		},
		{
			"act": 2,
			"roman": "ACT II",
			"title": str(content.get("title", "The Cursed Forest")).replace("The Bells of Blackwater - ", ""),
			"subtitle": "Patch PCK  -  3 Chapters",
			"installed": installed,
			"released": true,
			"release_at": "",
			"version": version,
		},
		{
			"act": 3,
			"roman": "ACT III",
			"title": str(act3_content.get("title", "The Red Siege")).replace("The Bells of Blackwater - ", ""),
			"subtitle": "Patch PCK  -  %d Chapters" % maxi(4, act3_content.get("chapters", []).size()),
			"installed": act3_installed,
			"released": _is_released(act3_release_at),
			"release_at": act3_release_at,
			"version": act3_version,
		},
		{
			"act": 4,
			"roman": "ACT IV",
			"title": str(act4_content.get("title", "The Reclamation")).replace("The Bells of Blackwater - ", ""),
			"subtitle": "Patch PCK  -  3 Chapters",
			"installed": act4_installed,
			"released": _is_released(act4_release_at),
			"release_at": act4_release_at,
			"version": act4_version,
		},
		{
			"act": 5,
			"roman": "ACT V",
			"title": "Coming Soon",
			"subtitle": "Future Patch Slot",
			"installed": false,
			"released": false,
			"release_at": "2027-01-16T00:00:00Z",
			"version": "",
		},
		{
			"act": 6,
			"roman": "ACT VI",
			"title": "Coming Soon",
			"subtitle": "Future Patch Slot",
			"installed": false,
			"released": false,
			"release_at": "2027-01-30T00:00:00Z",
			"version": "",
		},
	]

func installed_act_count() -> int:
	var n := 0
	for ch in chapters_catalog():
		if bool(ch["installed"]):
			n += 1
	return n
