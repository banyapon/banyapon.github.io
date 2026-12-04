extends "res://tools/pack_repaired_sprites.gd"
const LENGTHS := {"boss1":229,"hero1":288,"hero2":284,"hero3":292,"hero4":270,"ally1":274,"skel1":227,"enemy1":252,"enemy2":298,"boss3":304,"boss4":304,"enemy5":300,"enemy6":250,"boss6":280,"boss7":320}
func _initialize() -> void:
	for id in LENGTHS:
		var sheet := Image.load_from_file("res://art/sprites/sheets/%s_death_redraw.png" % id)
		var cuts := [0]
		for col in range(1,4):
			var expected := sheet.get_width()*col/4
			var best := expected
			var best_count := 100000
			for x in range(expected-60, expected+60):
				var count := 0
				for y in sheet.get_height():
					if sheet.get_pixel(x,y).a > 0.25:
						count += 1
				if count < best_count or (count == best_count and abs(x-expected)<abs(best-expected)):
					best = x
					best_count = count
			cuts.append(best)
		cuts.append(sheet.get_width())
		var bodies: Array[Image] = []
		for i in 4:
			var cell := sheet.get_region(Rect2i(cuts[i],0,cuts[i+1]-cuts[i],sheet.get_height()))
			bodies.append(cell.get_region(bounds(cell)))
		# Final head-to-feet span matches the living character's measured height.
		var factor: float = float(LENGTHS[id])/bodies[3].get_width()
		for i in 4:
			var body := bodies[i]
			body.resize(roundi(body.get_width()*factor),roundi(body.get_height()*factor),Image.INTERPOLATE_LANCZOS)
			var out := Image.create(420,360,false,Image.FORMAT_RGBA8)
			out.blit_rect(body,Rect2i(Vector2i.ZERO,body.get_size()),Vector2i((420-body.get_width())/2,326-body.get_height()))
			out.save_png("res://art/sprites/%s/%s_death_%d.png" % [id,id,i+1])
	quit()
