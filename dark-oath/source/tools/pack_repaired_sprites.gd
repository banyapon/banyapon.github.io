extends SceneTree
# Offline packing: find transparent gutters rather than slicing through weapons.
func _initialize() -> void:
	pack("enemy3_complete", "enemy3", ["idle", "walk", "attack", "hurt", "death"], Vector2i(420, 360), 304.0)
	pack("enemy4_complete", "enemy4", ["idle", "walk", "attack", "hurt", "death"], Vector2i(420, 360), 287.0)
	pack("boss4_walk", "boss4", ["walk"], Vector2i(280, 360), 304.0)
	pack("hero3_walk", "hero3", ["walk"], Vector2i(280, 360), 315.0)
	pack_spear_attacks()
	quit()
func bounds(img: Image) -> Rect2i:
	var lo := img.get_size()
	var hi := Vector2i.ZERO
	for y in img.get_height():
		for x in img.get_width():
			if img.get_pixel(x, y).a > 0.25:
				lo = lo.min(Vector2i(x, y))
				hi = hi.max(Vector2i(x + 1, y + 1))
	return Rect2i(lo, hi-lo)
func pack(sheet_name: String, id: String, anims: Array, canvas: Vector2i, height: float, file_prefix: String = "") -> void:
	var sheet := Image.load_from_file("res://art/sprites/sheets/%s.png" % sheet_name)
	var bodies: Array[Image] = []
	var idle_height := 1.0
	var max_width := 1.0
	var max_height := 1.0
	for row in anims.size():
		var y0 := roundi(sheet.get_height() * row / float(anims.size()))
		var y1 := roundi(sheet.get_height() * (row+1) / float(anims.size()))
		var cuts := [0]
		for col in range(1, 4):
			var expected := sheet.get_width() * col / 4
			var radius := sheet.get_width() / 24
			var best := expected
			var best_count := 1000000
			for x in range(expected-radius, expected+radius):
				var count := 0
				for y in range(y0, y1):
					if sheet.get_pixel(x,y).a > 0.25:
						count += 1
				if count < best_count or (count == best_count and abs(x-expected) < abs(best-expected)):
					best_count = count
					best = x
			cuts.append(best)
		cuts.append(sheet.get_width())
		for col in 4:
			var cell := sheet.get_region(Rect2i(cuts[col], y0, cuts[col+1]-cuts[col], y1-y0))
			var body := cell.get_region(bounds(cell))
			bodies.append(body)
			max_width = maxf(max_width, body.get_width())
			max_height = maxf(max_height, body.get_height())
			if row == 0:
				idle_height = maxf(idle_height, body.get_height())
	# One scale per character, including corpses. Wide canvases preserve spear tips.
	var factor := minf(height / idle_height, minf((canvas.x-32.0)/max_width, 312.0/max_height))
	for index in bodies.size():
		var body := bodies[index]
		body.resize(roundi(body.get_width()*factor), roundi(body.get_height()*factor), Image.INTERPOLATE_LANCZOS)
		var output := Image.create(canvas.x, canvas.y, false, Image.FORMAT_RGBA8)
		output.blit_rect(body, Rect2i(Vector2i.ZERO, body.get_size()), Vector2i((canvas.x-body.get_width())/2, 326-body.get_height()))
		output.save_png("res://art/sprites/%s/%s_%s_%d.png" % [id,id if file_prefix.is_empty() else file_prefix,anims[index/4],index%4+1])

func pack_spear_attacks() -> void:
	var sheet := Image.load_from_file("res://art/sprites/sheets/enemy4_attack_complete.png")
	var bodies: Array[Image] = []
	var widest := 1.0
	for i in 4:
		var cell := sheet.get_region(Rect2i((i%2)*sheet.get_width()/2, (i/2)*sheet.get_height()/2, sheet.get_width()/2, sheet.get_height()/2))
		var body := cell.get_region(bounds(cell))
		bodies.append(body)
		widest = maxf(widest, body.get_width())
	var factor := minf(287.0 / bodies[0].get_height(), 388.0 / widest)
	for i in 4:
		var body := bodies[i]
		body.resize(roundi(body.get_width()*factor), roundi(body.get_height()*factor), Image.INTERPOLATE_LANCZOS)
		var output := Image.create(420,360,false,Image.FORMAT_RGBA8)
		output.blit_rect(body, Rect2i(Vector2i.ZERO,body.get_size()), Vector2i((420-body.get_width())/2,326-body.get_height()))
		output.save_png("res://art/sprites/enemy4/enemy4_attack_%d.png" % (i+1))
