extends SceneTree
func _initialize() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://dlc/act3/campaign.json"))
	for id in data["actors"]:
		DirAccess.make_dir_recursive_absolute("res://dlc/act3/sprites/" + id)
		pack(id, id, ["idle", "walk", "attack", "hurt", "death"], Vector2i(520, 360), 285.0)
	var output := ProjectSettings.globalize_path("res://../bundle/act3-1.0.0.pck")
	var packer := PCKPacker.new()
	assert(packer.pck_start(output) == OK)
	add_files(packer, "res://dlc/act3")
	assert(packer.flush() == OK)
	var file := FileAccess.open(output, FileAccess.READ)
	var manifest := {
		"schema": 1,
		"id": "dark-oath-act3",
		"version": "1.1.0",
		"base_release": "act3-loader-1",
		"file": "act3-1.0.0.pck",
		"size": file.get_length(),
		"sha256": FileAccess.get_sha256(output),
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
func bounds(img: Image) -> Rect2i:
	var lo := img.get_size()
	var hi := Vector2i.ZERO
	for y in img.get_height():
		for x in img.get_width():
			if img.get_pixel(x, y).a > 0.25:
				lo = lo.min(Vector2i(x, y))
				hi = hi.max(Vector2i(x + 1, y + 1))
	return Rect2i(lo, hi - lo)
func pack(sheet_name: String, id: String, anims: Array, canvas: Vector2i, height: float, file_prefix: String = "") -> void:
	var sheet := Image.load_from_file("res://art/sprites/sheets/act3/%s.png" % sheet_name)
	var bodies: Array[Image] = []
	var idle_height := 1.0
	var max_width := 1.0
	var max_height := 1.0
	for row in anims.size():
		var y0 := roundi(sheet.get_height() * row / float(anims.size()))
		var y1 := roundi(sheet.get_height() * (row + 1) / float(anims.size()))
		var cuts := [0]
		for col in range(1, 4):
			var expected := sheet.get_width() * col / 4.0
			var radius := sheet.get_width() / 24
			var best := expected
			var best_count := 1000000
			for x in range(expected - radius, expected + radius):
				var count := 0
				for y in range(y0, y1):
					if sheet.get_pixel(x, y).a > 0.25:
						count += 1
				if count < best_count or (count == best_count and abs(x - expected) < abs(best - expected)):
					best_count = count
					best = x
			cuts.append(best)
		cuts.append(sheet.get_width())
		for col in 4:
			var cell := sheet.get_region(Rect2i(cuts[col], y0, cuts[col + 1] - cuts[col], y1 - y0))
			var body := cell.get_region(bounds(cell))
			bodies.append(body)
			max_width = maxf(max_width, body.get_width())
			max_height = maxf(max_height, body.get_height())
			if row == 0:
				idle_height = maxf(idle_height, body.get_height())
	var factor := minf(height / idle_height, minf((canvas.x - 32.0) / max_width, 312.0 / max_height))
	for index in bodies.size():
		var body := bodies[index]
		body.resize(roundi(body.get_width() * factor), roundi(body.get_height() * factor), Image.INTERPOLATE_LANCZOS)
		var output := Image.create(canvas.x, canvas.y, false, Image.FORMAT_RGBA8)
		output.blit_rect(body, Rect2i(Vector2i.ZERO, body.get_size()), Vector2i((canvas.x - body.get_width()) / 2, 326 - body.get_height()))
		output.save_png("res://dlc/act3/sprites/%s/%s_%s_%d.png" % [id, id if file_prefix.is_empty() else file_prefix, anims[index / 4], index % 4 + 1])
