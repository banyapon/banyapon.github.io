extends SceneTree
## Keep authored source art; export at the dimensions expected by the parallax scene.
func _initialize() -> void:
	for name in ["prop_arch", "prop_tree", "sky_reclaim_tile", "ground_reclaim_tile", "reclaim_moon"]:
		var img := Image.load_from_file("res://art/environment/act4/%s.png" % name)
		assert(img != null, name)
		img.convert(Image.FORMAT_RGBA8)
		if name in ["prop_arch", "prop_tree"]:
			var size := Vector2i(296, 488) if name == "prop_arch" else Vector2i(348, 478)
			var body := img.get_region(img.get_used_rect())
			var factor := minf((size.x - 16.0) / body.get_width(), (size.y - 16.0) / body.get_height())
			body.resize(roundi(body.get_width() * factor), roundi(body.get_height() * factor), Image.INTERPOLATE_LANCZOS)
			img = Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
			img.blit_rect(body, Rect2i(Vector2i.ZERO, body.get_size()), Vector2i((size.x - body.get_width()) / 2, size.y - 8 - body.get_height()))
		elif name == "reclaim_moon":
			img.resize(240, 240, Image.INTERPOLATE_LANCZOS)
		elif name == "sky_reclaim_tile":
			img.resize(1280, 420, Image.INTERPOLATE_LANCZOS)
			match_seam(img, true, 64)
		else:
			img.resize(512, 512, Image.INTERPOLATE_LANCZOS)
			match_seam(img, true, 32)
			match_seam(img, false, 32)
		assert(img.save_png("res://dlc/act4/env/%s.png" % name) == OK)
		print("ENV_PACKED ", name, " ", img.get_size())
	quit()

func match_seam(img: Image, horizontal: bool, band: int) -> void:
	# Feather to a shared boundary without mirroring the entire architecture/road.
	var span := img.get_width() if horizontal else img.get_height()
	var along := img.get_height() if horizontal else img.get_width()
	for n in along:
		var first := img.get_pixel(0, n) if horizontal else img.get_pixel(n, 0)
		var last := img.get_pixel(span - 1, n) if horizontal else img.get_pixel(n, span - 1)
		var middle := first.lerp(last, 0.5)
		for k in band:
			var weight := pow(1.0 - float(k) / band, 2.0)
			var p := Vector2i(k, n) if horizontal else Vector2i(n, k)
			var q := Vector2i(span - 1 - k, n) if horizontal else Vector2i(n, span - 1 - k)
			img.set_pixelv(p, img.get_pixelv(p).lerp(middle, weight))
			img.set_pixelv(q, img.get_pixelv(q).lerp(middle, weight))
