extends "res://tools/pack_repaired_sprites.gd"
func _initialize() -> void:
	var sheet := Image.load_from_file("res://art/sprites/sheets/giant_crawl_redraw.png")
	var names := ["emerge", "crawl_2", "crawl_3", "crawl_4", "windup", "slam", "hurt", "death"]
	var bodies: Array[Image] = []
	var factor := 10.0
	for i in 8:
		var cell := sheet.get_region(Rect2i((i%4)*sheet.get_width()/4, (i/4)*sheet.get_height()/2, sheet.get_width()/4, sheet.get_height()/2))
		var body := cell.get_region(bounds(cell))
		bodies.append(body)
		factor = minf(factor, minf(608.0/body.get_width(), 310.0/body.get_height()))
	for i in 8:
		var body := bodies[i]
		body.resize(roundi(body.get_width()*factor), roundi(body.get_height()*factor), Image.INTERPOLATE_LANCZOS)
		var out := Image.create(640,360,false,Image.FORMAT_RGBA8)
		out.blit_rect(body,Rect2i(Vector2i.ZERO,body.get_size()),Vector2i((640-body.get_width())/2,326-body.get_height()))
		out.save_png("res://art/sprites/giant/morv_%s.png" % names[i])
	quit()
