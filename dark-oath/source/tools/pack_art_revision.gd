extends SceneTree
## Reproducible packing of reviewed transparent sheets; never key pale armor by color.
const IDS3 = ["gray_sword", "naga_spear", "barb_axe", "barb_hammer", "makkar", "minotaur", "stone_saint", "werewolf"]
const IDS4 = ["colossus_fiend", "horned_general", "twinblade_rival", "witch_selene"]

func _initialize() -> void:
	for act in [3, 4]:
		for id in IDS3 if act == 3 else IDS4:
			var path := "res://art/sprites/sheets/act%d/%s.png" % [act, id]
			if not FileAccess.file_exists(path):
				continue
			pack_sheet(path, act, id)
	quit()

func gutter(img: Image, vertical: bool, expected: int, radius: int, start: int, finish: int) -> int:
	var best := expected
	var best_score := INF
	for pos in range(maxi(1, expected - radius), mini((img.get_width() if vertical else img.get_height()) - 1, expected + radius)):
		var count := 0.0
		for along in range(start, finish):
			var a := img.get_pixel(pos, along).a if vertical else img.get_pixel(along, pos).a
			if a > 0.15:
				count += a
		var score := count * 1000.0 + absf(pos - expected)
		if score < best_score:
			best_score = score
			best = pos
	return best

func clean_cell(img: Image) -> Image:
	# Discard tiny disconnected alpha dust, retaining detached weapons of meaningful area.
	var w := img.get_width()
	var h := img.get_height()
	var seen := PackedByteArray()
	seen.resize(w * h)
	for y in h:
		for x in w:
			if img.get_pixel(x, y).a < 0.08:
				img.set_pixel(x, y, Color.TRANSPARENT)
				seen[y * w + x] = 1
	for y in h:
		for x in w:
			var first := y * w + x
			if seen[first]:
				continue
			var points := PackedInt32Array([first])
			seen[first] = 1
			var cursor := 0
			while cursor < points.size():
				var p := points[cursor]
				cursor += 1
				var px := p % w
				var py := p / w
				for dy in range(-1, 2):
					for dx in range(-1, 2):
						var nx := px + dx
						var ny := py + dy
						if nx < 0 or nx >= w or ny < 0 or ny >= h:
							continue
						var n := ny * w + nx
						if not seen[n]:
							seen[n] = 1
							points.append(n)
			if points.size() < maxi(12, roundi(w * h * 0.0008)):
				for p in points:
					img.set_pixel(p % w, p / w, Color.TRANSPARENT)
	return img

func pack_sheet(path: String, act: int, id: String) -> void:
	var sheet := Image.load_from_file(path)
	assert(sheet != null, path)
	sheet.convert(Image.FORMAT_RGBA8)
	var anims := ["idle", "walk", "attack", "hurt", "death"]
	if id == "witch_selene":
		anims = ["idle", "walk", "hurt"]
	var rows := [0]
	for row in range(1, anims.size()):
		rows.append(gutter(sheet, false, roundi(sheet.get_height() * row / float(anims.size())), sheet.get_height() / (anims.size() * 6), 0, sheet.get_width()))
	rows.append(sheet.get_height())
	var bodies: Array[Image] = []
	var idle_height := 1.0
	var widest := 1.0
	var tallest := 1.0
	for row in anims.size():
		var cols := [0]
		for col in range(1, 4):
			cols.append(gutter(sheet, true, roundi(sheet.get_width() * col / 4.0), sheet.get_width() / 20, rows[row], rows[row + 1]))
		cols.append(sheet.get_width())
		for col in 4:
			var cell := clean_cell(sheet.get_region(Rect2i(cols[col], rows[row], cols[col + 1] - cols[col], rows[row + 1] - rows[row])))
			var rect := cell.get_used_rect()
			assert(rect.has_area(), "%s %s %d empty" % [id, anims[row], col])
			var body := cell.get_region(rect)
			bodies.append(body)
			widest = maxf(widest, body.get_width())
			tallest = maxf(tallest, body.get_height())
			if row == 0:
				idle_height = maxf(idle_height, body.get_height())
	var attack_path := path.get_basename() + "_attack.png"
	if FileAccess.file_exists(attack_path):
		var attack_sheet := Image.load_from_file(attack_path)
		var mid_y := gutter(attack_sheet, false, attack_sheet.get_height() / 2, attack_sheet.get_height() / 8, 0, attack_sheet.get_width())
		var attack_rows := [0, mid_y, attack_sheet.get_height()]
		var attacks: Array[Image] = []
		for row in 2:
			var mid_x := gutter(attack_sheet, true, attack_sheet.get_width() / 2, attack_sheet.get_width() / 8, attack_rows[row], attack_rows[row + 1])
			var attack_cols := [0, mid_x, attack_sheet.get_width()]
			for col in 2:
				var cell := clean_cell(attack_sheet.get_region(Rect2i(attack_cols[col], attack_rows[row], attack_cols[col + 1] - attack_cols[col], attack_rows[row + 1] - attack_rows[row])))
				attacks.append(cell.get_region(cell.get_used_rect()))
		# Recovery guard provides the same standing reference as the idle row.
		var relative_scale := idle_height / attacks[3].get_height()
		for i in 4:
			var body := attacks[i]
			body.resize(roundi(body.get_width() * relative_scale), roundi(body.get_height() * relative_scale), Image.INTERPOLATE_LANCZOS)
			bodies[8 + i] = body
		widest = 1.0
		tallest = 1.0
		for body in bodies:
			widest = maxf(widest, body.get_width())
			tallest = maxf(tallest, body.get_height())
	var factor := minf(285.0 / idle_height, minf(488.0 / widest, 310.0 / tallest))
	var folder := "res://dlc/act%d/sprites/%s" % [act, id]
	DirAccess.make_dir_recursive_absolute(folder)
	for index in bodies.size():
		var body := bodies[index]
		body.resize(maxi(1, roundi(body.get_width() * factor)), maxi(1, roundi(body.get_height() * factor)), Image.INTERPOLATE_LANCZOS)
		var output := Image.create(520, 360, false, Image.FORMAT_RGBA8)
		output.blit_rect(body, Rect2i(Vector2i.ZERO, body.get_size()), Vector2i((520 - body.get_width()) / 2, 326 - body.get_height()))
		assert(output.save_png("%s/%s_%s_%d.png" % [folder, id, anims[index / 4], index % 4 + 1]) == OK)
	print("ART_PACKED ", id, " frames=", bodies.size(), " scale=", factor)
