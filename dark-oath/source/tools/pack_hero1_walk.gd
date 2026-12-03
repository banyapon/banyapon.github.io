extends "res://tools/pack_repaired_sprites.gd"
func _initialize() -> void:
	# Keep the fixed cell origin so stepping feet cannot shift the torso.
	var sheet := Image.load_from_file("res://art/sprites/sheets/hero1_walk.png")
	var cell_width := sheet.get_width() / 4
	var cells: Array[Image] = []
	var tallest := 1
	var baseline := 0
	for i in 4:
		var cell := sheet.get_region(Rect2i(i * cell_width, 0, cell_width, sheet.get_height()))
		var rect := bounds(cell)
		tallest = maxi(tallest, rect.size.y)
		baseline = maxi(baseline, rect.end.y)
		cells.append(cell)
	var factor := 300.0 / tallest
	for i in 4:
		var cell := cells[i]
		cell.resize(roundi(cell_width * factor), roundi(sheet.get_height() * factor), Image.INTERPOLATE_LANCZOS)
		var output := Image.create(280, 360, false, Image.FORMAT_RGBA8)
		output.blit_rect(cell, Rect2i(Vector2i.ZERO, cell.get_size()), Vector2i((280-cell.get_width())/2, 326-roundi(baseline*factor)))
		output.save_png("res://art/sprites/hero1/hero1_walk_%d.png" % (i+1))
	quit()
