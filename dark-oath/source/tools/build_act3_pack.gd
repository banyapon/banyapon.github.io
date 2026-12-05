extends "res://tools/pack_art_revision.gd"
func _initialize() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://dlc/act3/campaign.json"))
	for id in data["actors"]:
		DirAccess.make_dir_recursive_absolute("res://dlc/act3/sprites/" + id)
		pack_sheet("res://art/sprites/sheets/act3/%s.png" % id, 3, id)
	var output := ProjectSettings.globalize_path("res://../bundle/act3-1.0.0.pck")
	var packer := PCKPacker.new()
	assert(packer.pck_start(output) == OK)
	add_files(packer, "res://dlc/act3")
	assert(packer.flush() == OK)
	var file := FileAccess.open(output, FileAccess.READ)
	var manifest := {
		"schema": 1,
		"id": "dark-oath-act3",
		"version": data["version"],
		"base_release": "act3-loader-1",
		"file": "act3-1.0.0.pck",
		"size": file.get_length(),
		"sha256": FileAccess.get_sha256(output),
		"release_at": "2026-12-19T00:00:00Z",
		"title": "The Bells of Blackwater - The Red Siege"
	}
	file.close()
	FileAccess.open("res://../bundle/act3-manifest.json", FileAccess.WRITE).store_string(JSON.stringify(manifest, "\t"))
	print("ACT3_PACK_BUILT ", manifest)
	quit()
func add_files(packer: PCKPacker, folder: String) -> void:
	for name in DirAccess.get_files_at(folder):
		if name.ends_with(".png") or name.ends_with(".json"):
			assert(packer.add_file(folder + "/" + name, folder + "/" + name) == OK)
	for name in DirAccess.get_directories_at(folder):
		add_files(packer, folder + "/" + name)
