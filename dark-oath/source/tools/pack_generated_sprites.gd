extends SceneTree
func _initialize() -> void:
	pack("res://art/sprites/sheets/walk_cycles.png", ["skel1", "ally1"], ["walk", "walk"], Vector2i(280, 360), [265.0, 293.0])
	pack("res://art/sprites/sheets/crimson_visor.png", ["boss5", "boss5", "boss5", "boss5", "boss5"], ["idle", "walk", "attack", "hurt", "death"], Vector2i(420, 360), [290.0, 290.0, 290.0, 290.0, 290.0])
	quit()
func visible_bounds(img: Image) -> Rect2i:
	var lo := img.get_size()
	var hi := Vector2i.ZERO
	for y in img.get_height():
		for x in img.get_width():
			if img.get_pixel(x, y).a > 0.25:
				lo = lo.min(Vector2i(x, y))
				hi = hi.max(Vector2i(x + 1, y + 1))
	return Rect2i(lo, hi-lo)
func pack(path: String, ids: Array, anims: Array, canvas: Vector2i, heights: Array) -> void:
	var sheet := Image.load_from_file(path)
	var first_height := 1.0
	for row in ids.size():
		var bodies: Array[Image] = []
		var max_height := 1.0
		var max_width := 1.0
		for col in 4:
			var x0 := roundi(sheet.get_width() * col / 4.0)
			var x1 := roundi(sheet.get_width() * (col + 1) / 4.0)
			var y0 := roundi(sheet.get_height() * row / float(ids.size()))
			var y1 := roundi(sheet.get_height() * (row + 1) / float(ids.size()))
			var cell := sheet.get_region(Rect2i(x0, y0, x1-x0, y1-y0))
			var body := cell.get_region(visible_bounds(cell))
			bodies.append(body)
			max_height = maxf(max_height, body.get_height())
			max_width = maxf(max_width, body.get_width())
		if row == 0:
			first_height = max_height
		var reference_height := first_height if ids[row] == "boss5" else max_height
		var factor := minf(float(heights[row]) / reference_height, (canvas.x-20.0) / max_width)
		for col in 4:
			var body := bodies[col]
			body.resize(maxi(1, roundi(body.get_width()*factor)), maxi(1, roundi(body.get_height()*factor)), Image.INTERPOLATE_LANCZOS)
			var output := Image.create(canvas.x, canvas.y, false, Image.FORMAT_RGBA8)
			output.blit_rect(body, Rect2i(Vector2i.ZERO, body.get_size()), Vector2i((canvas.x-body.get_width())/2, 320-body.get_height()))
			output.save_png("res://art/sprites/%s/%s_%s_%d.png" % [ids[row], ids[row], anims[row], col+1])
