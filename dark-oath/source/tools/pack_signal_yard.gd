extends SceneTree
## Repack Act III without touching the reviewed sprite sheets.
func _initialize() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://dlc/act3/campaign.json"))
	var output := ProjectSettings.globalize_path("res://../bundle/act3-1.0.0.pck")
	var packer := PCKPacker.new()
	if packer.pck_start(output) != OK:
		push_error("pck_start failed")
		quit(1)
		return
	_add(packer, "res://dlc/act3")
	if packer.flush() != OK:
		push_error("flush failed")
		quit(1)
		return
	var file := FileAccess.open(output, FileAccess.READ)
	var manifest := {
		"schema": 1,
		"id": "dark-oath-act3",
		"version": str(data.get("version", "1.3.0")),
		"base_release": "act3-loader-1",
		"file": "act3-1.0.0.pck",
		"size": file.get_length(),
		"sha256": FileAccess.get_sha256(output),
		"release_at": "2026-12-19T00:00:00Z",
		"title": "The Bells of Blackwater - The Red Siege",
	}
	file.close()
	FileAccess.open(ProjectSettings.globalize_path("res://../bundle/act3-manifest.json"), FileAccess.WRITE).store_string(JSON.stringify(manifest, "\t"))
	print("ACT3_PACK_BUILT ", manifest["version"], " ", manifest["size"])
	quit()

func _add(packer: PCKPacker, folder: String) -> void:
	for name in DirAccess.get_files_at(folder):
		if name.ends_with(".png") or name.ends_with(".json"):
			if packer.add_file(folder + "/" + name, folder + "/" + name) != OK:
				push_error("add failed " + name)
	for name in DirAccess.get_directories_at(folder):
		_add(packer, folder + "/" + name)
