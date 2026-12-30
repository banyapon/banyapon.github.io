extends Node2D
## Layered translucent Alpha VFX: weapon crescents, lance cones, ground shockwaves,
## sprite afterimages, additive hit bursts, and floating combat text.

const GAME_FONT = preload("res://fonts/Pretender.otf")
const BLOOD_SPLASH = preload("res://art/sprites/blood/bloog_splash.png")

var game: Node
var _ground: Node2D
var _glow: Node2D

var _ground_items: Array[Dictionary] = []
var _mix_items: Array[Dictionary] = []
var _glow_items: Array[Dictionary] = []


func _ready() -> void:
	z_index = 4
	_ground = Node2D.new()
	_ground.z_as_relative = false
	_ground.z_index = -1
	_ground.draw.connect(_draw_ground)
	add_child(_ground)

	_glow = Node2D.new()
	_glow.z_as_relative = false
	_glow.z_index = 5
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.material = mat
	_glow.draw.connect(_draw_glow)
	add_child(_glow)


func _alpha_mul() -> float:
	if game and "fx_alpha_mul" in game:
		return float(game.fx_alpha_mul)
	return 1.0


func slash(pos: Vector2, facing: float, color: Color, radius: float, life := 0.28, tilt := 0.0, wide := 1.0) -> void:
	var am := _alpha_mul()
	if am <= 0.05:
		return
	_mix_items.append({
		"k": "crescent", "p": pos, "f": facing, "c": color, "r": radius,
		"life": life, "max": life, "tilt": tilt, "wide": wide,
	})
	_glow_items.append({
		"k": "crescent_glow", "p": pos, "f": facing, "c": color, "r": radius,
		"life": life * 0.92, "max": life * 0.92, "tilt": tilt, "wide": wide,
	})


func thrust(pos: Vector2, facing: float, color: Color, length_px: float, life := 0.26) -> void:
	var am := _alpha_mul()
	if am <= 0.05:
		return
	_mix_items.append({
		"k": "lance", "p": pos, "f": facing, "c": color, "r": length_px,
		"life": life, "max": life,
	})
	_glow_items.append({
		"k": "lance_glow", "p": pos, "f": facing, "c": color, "r": length_px,
		"life": life * 0.95, "max": life * 0.95,
	})


func bow_release(pos: Vector2, facing: float, color: Color, life := 0.24) -> void:
	var am := _alpha_mul()
	if am <= 0.05:
		return
	_glow_items.append({
		"k": "bow_wind", "p": pos + Vector2(facing * 36.0, -82.0), "f": facing, "c": color,
		"life": life, "max": life,
	})


func ring(pos: Vector2, color: Color, radius: float, life := 0.42) -> void:
	var am := _alpha_mul()
	if am <= 0.05:
		return
	_ground_items.append({
		"k": "shockwave", "p": pos, "c": color, "r": radius,
		"life": life, "max": life,
	})
	_glow_items.append({
		"k": "ring_glow", "p": pos, "c": color, "r": radius,
		"life": life * 0.85, "max": life * 0.85,
	})


func afterimage(tex: Texture2D, pos: Vector2, offset: Vector2, scale_vec: Vector2, color: Color, alpha := 0.36, life := 0.24) -> void:
	if tex == null:
		return
	var am := _alpha_mul()
	if am <= 0.2:
		return
	_mix_items.append({
		"k": "ghost", "tex": tex, "p": pos, "off": offset, "sc": scale_vec,
		"c": color, "a0": alpha * clampf(am, 0.4, 1.35), "life": life, "max": life,
	})


func spark(pos: Vector2, color: Color, heavy := false) -> void:
	var am := _alpha_mul()
	if am <= 0.05:
		return
	var hit_pos := pos + Vector2(0, -72.0)
	var dur := 0.30 if heavy else 0.22
	_mix_items.append({
		"k": "burst", "p": hit_pos, "c": color, "heavy": heavy,
		"seed": randf() * TAU, "life": dur, "max": dur,
	})
	_glow_items.append({
		"k": "halo", "p": hit_pos, "c": color, "r": 58.0 if heavy else 38.0,
		"life": dur * 0.88, "max": dur * 0.88,
	})
	_ground_items.append({
		"k": "ripple", "p": pos, "c": color, "r": 54.0 if heavy else 36.0,
		"life": 0.26, "max": 0.26,
	})


func aura_burst(pos: Vector2, color: Color, radius := 130.0) -> void:
	ring(pos, color, radius, 0.46)
	_glow_items.append({
		"k": "pillar", "p": pos, "c": color, "r": radius * 0.55,
		"life": 0.40, "max": 0.40,
	})


func text(pos: Vector2, message: String, color: Color) -> void:
	_mix_items.append({
		"k": "text", "p": pos + Vector2(randf_range(-12, 12), -108),
		"t": message, "c": color, "life": 0.78, "max": 0.78,
	})


func blood_hit(pos: Vector2, direction: float, heavy := false) -> void:
	var count := 22 if heavy else 12
	for i in count:
		var velocity := Vector2(direction * randf_range(45.0, 230.0) + randf_range(-85.0, 85.0), randf_range(-230.0, -45.0))
		_mix_items.append({"k": "blood_drop", "p": pos, "v": velocity,
			"r": randf_range(1.4, 3.6), "life": 0.65, "max": 0.65})
	_mix_items.append({"k": "blood_splash", "p": pos, "f": direction,
		"r": 145.0 if heavy else 95.0, "life": 0.22, "max": 0.22})


func shatter_body(tex: Texture2D, pos: Vector2, offset: Vector2, scale_vec: Vector2, source_bounds: Rect2i = Rect2i()) -> void:
	# Actual pieces of this fighter's sprite disperse, then leave only the blood pool.
	var bounds := source_bounds if source_bounds.has_area() else tex.get_image().get_used_rect()
	var tile := Vector2(bounds.size) / Vector2(3, 4)
	for y in 4:
		for x in 3:
			var region := Rect2(Vector2(bounds.position) + Vector2(x, y) * tile, tile)
			var origin := pos + (offset - tex.get_size() * 0.5 + region.get_center()) * scale_vec
			_mix_items.append({"k": "gib", "tex": tex, "region": region, "p": origin,
				"sc": scale_vec, "v": Vector2(randf_range(-210, 210), randf_range(-250, -90)),
				"angle": 0.0, "spin": randf_range(-7, 7), "life": 0.85, "max": 0.85})


func _process(delta: float) -> void:
	if game and (game.hitstop > 0.0 or game.paused):
		queue_redraw()
		_ground.queue_redraw()
		_glow.queue_redraw()
		return
	# Bound overlapping effects during full-army clashes.
	if _mix_items.size() > 600:
		_mix_items.assign(_mix_items.slice(-600))
	if _glow_items.size() > 160:
		_glow_items.assign(_glow_items.slice(-160))
	if _ground_items.size() > 96:
		_ground_items.assign(_ground_items.slice(-96))
	_ground_items = _tick_list(_ground_items, delta, false)
	_mix_items = _tick_list(_mix_items, delta, true)
	_glow_items = _tick_list(_glow_items, delta, false)
	queue_redraw()
	_ground.queue_redraw()
	_glow.queue_redraw()


func _tick_list(list: Array[Dictionary], delta: float, move_text: bool) -> Array[Dictionary]:
	var kept: Array[Dictionary] = []
	for item in list:
		var rem := float(item["life"]) - delta
		item["life"] = rem
		if move_text and item["k"] == "text":
			item["p"] = Vector2(item["p"]) + Vector2(0, -40.0 * delta)
		if item["k"] in ["blood_drop", "gib"]:
			item["v"] = Vector2(item["v"]) + Vector2(0, 620.0 * delta)
			item["p"] = Vector2(item["p"]) + Vector2(item["v"]) * delta
			if item["k"] == "gib":
				item["angle"] = float(item["angle"]) + float(item["spin"]) * delta
		if rem > 0.0:
			kept.append(item)
	return kept


func _draw_ground() -> void:
	var am := _alpha_mul()
	var warn = game.boss_warn if game else null
	if warn is Dictionary:
		_draw_warn(_ground, warn)
	for item in _ground_items:
		var t := clampf(float(item["life"]) / float(item["max"]), 0.0, 1.0)
		var grow := 1.0 - pow(t, 1.6)
		var c: Color = item["c"]
		match item["k"]:
			"shockwave":
				var rx := float(item["r"]) * (0.32 + 0.72 * grow)
				var ry := rx * 0.34
				var center := Vector2(item["p"]) + Vector2(0, 2)
				var fill := c
				fill.a = t * t * 0.24 * am
				_fill_ellipse(_ground, center, rx, ry, fill)
				var inner := c.lightened(0.3)
				inner.a = t * 0.16 * am
				_fill_ellipse(_ground, center, rx * 0.62, ry * 0.62, inner)
				var rim := c.lightened(0.25)
				rim.a = pow(t, 0.75) * 0.72 * am
				_stroke_ellipse(_ground, center, rx, ry, rim, 3.2)
			"ripple":
				var rx := float(item["r"]) * (0.35 + 0.75 * grow)
				var rim := c
				rim.a = t * 0.32 * am
				_stroke_ellipse(_ground, Vector2(item["p"]) + Vector2(0, 3), rx, rx * 0.32, rim, 2.0)


func _draw() -> void:
	var font := GAME_FONT
	var am := _alpha_mul()
	for item in _mix_items:
		var t := clampf(float(item["life"]) / float(item["max"]), 0.0, 1.0)
		match item["k"]:
			"blood_drop":
				var p: Vector2 = item["p"]
				var velocity: Vector2 = item["v"]
				var color := Color(0.62, 0.015, 0.025, minf(1.0, t * 4.0))
				draw_line(p, p - velocity.normalized() * 7.0, color, float(item["r"]))
				draw_circle(p, float(item["r"]) * 0.7, color)
			"blood_splash":
				var width := float(item["r"]) * (1.15 - 0.35 * t)
				draw_set_transform(item["p"], -0.25, Vector2(float(item["f"]), 1))
				draw_texture_rect(BLOOD_SPLASH, Rect2(-width * 0.5, -width * 0.4, width, width * 0.8), false, Color(0.80, 0.12, 0.12, t))
				draw_set_transform(Vector2.ZERO)
			"gib":
				var region: Rect2 = item["region"]
				draw_set_transform(item["p"], float(item["angle"]), item["sc"])
				draw_texture_rect_region(item["tex"], Rect2(-region.size * 0.5, region.size), region, Color(0.75, 0.32, 0.32, minf(1.0, t * 4.0)))
				draw_set_transform(Vector2.ZERO)
			"ghost":
				var tex: Texture2D = item["tex"]
				var pos: Vector2 = item["p"]
				var sc: Vector2 = item["sc"]
				var off: Vector2 = item["off"]
				var col: Color = item["c"]
				col.a = float(item["a0"]) * pow(t, 1.35)
				draw_set_transform(pos, 0.0, sc)
				draw_texture(tex, off - tex.get_size() * 0.5, col)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			"crescent":
				_draw_crescent_poly(self, item, t, am, false)
			"lance":
				_draw_lance_poly(self, item, t, am, false)
			"burst":
				_draw_burst(self, item, t, am)



func _draw_glow() -> void:
	var am := _alpha_mul()
	for item in _glow_items:
		var t := clampf(float(item["life"]) / float(item["max"]), 0.0, 1.0)
		var c: Color = item["c"]
		match item["k"]:
			"crescent_glow":
				_draw_crescent_poly(_glow, item, t, am, true)
			"lance_glow":
				_draw_lance_poly(_glow, item, t, am, true)
			"bow_wind":
				var p: Vector2 = item["p"]
				var f := float(item["f"])
				var grow := 1.0 - t
				var ring_c := c.lightened(0.25)
				ring_c.a = t * 0.52 * am
				_stroke_ellipse(_glow, p + Vector2(f * grow * 18.0, 0), 12.0 + grow * 14.0, 28.0 + grow * 22.0, ring_c, 2.6)
				var cone := PackedVector2Array([
					p + Vector2(-f * 10.0, 0),
					p + Vector2(f * (52.0 + grow * 45.0), -14.0 - grow * 8.0),
					p + Vector2(f * (52.0 + grow * 45.0), 14.0 + grow * 8.0),
				])
				var cone_c := c
				cone_c.a = t * t * 0.28 * am
				_glow.draw_colored_polygon(cone, cone_c)
			"ring_glow":
				var grow := 1.0 - pow(t, 1.5)
				var rx := float(item["r"]) * (0.34 + 0.70 * grow)
				var gc := c.lightened(0.2)
				gc.a = t * 0.42 * am
				_stroke_ellipse(_glow, Vector2(item["p"]) + Vector2(0, 2), rx, rx * 0.34, gc, 5.0)
			"halo":
				var p: Vector2 = item["p"]
				var r := float(item["r"]) * (0.55 + (1.0 - t) * 0.65)
				var outer := c
				outer.a = t * t * 0.26 * am
				_glow.draw_circle(p, r, outer)
				var core := c.lightened(0.45)
				core.a = t * 0.46 * am
				_glow.draw_circle(p, r * 0.42, core)
			"pillar":
				var p: Vector2 = item["p"]
				var w := float(item["r"]) * (0.55 + (1.0 - t) * 0.45)
				var h := 190.0 * (0.6 + (1.0 - t) * 0.4)
				var col := c.lightened(0.25)
				col.a = t * t * 0.32 * am
				var poly := PackedVector2Array([
					p + Vector2(-w, 4),
					p + Vector2(w, 4),
					p + Vector2(w * 0.55, -h),
					p + Vector2(-w * 0.55, -h),
				])
				_glow.draw_colored_polygon(poly, col)


func _draw_crescent_poly(canvas: CanvasItem, item: Dictionary, t: float, am: float, is_glow: bool) -> void:
	var c: Color = item["c"]
	var facing := float(item["f"])
	var radius := float(item["r"]) * (0.90 + (1.0 - t) * 0.14)
	var tilt := float(item.get("tilt", 0.0))
	var wide := float(item.get("wide", 1.0))
	var origin: Vector2 = Vector2(item["p"]) + Vector2(0, -76.0)
	var steps := 18
	var outer_pts := PackedVector2Array()
	var inner_pts := PackedVector2Array()
	var y_flat := 0.50 * wide
	var thickness := radius * (0.34 if is_glow else 0.24) * (0.55 + 0.45 * t)
	var a0 := -1.18 + tilt
	var a1 := 0.92 + tilt
	for i in steps + 1:
		var u := float(i) / float(steps)
		var ang := lerpf(a0, a1, u)
		var taper := sin(u * PI)
		var r_out := radius
		var r_in := maxf(8.0, radius - thickness * taper)
		var dir := Vector2(cos(ang) * facing, sin(ang) * y_flat)
		outer_pts.append(origin + dir * r_out)
		inner_pts.append(origin + dir * r_in)

	var poly := PackedVector2Array()
	poly.append_array(outer_pts)
	for i in range(inner_pts.size() - 1, -1, -1):
		poly.append(inner_pts[i])

	var body_col := c.lightened(0.22 if is_glow else 0.05)
	body_col.a = pow(t, 1.15) * (0.34 if is_glow else 0.38) * am
	if poly.size() >= 6:
		canvas.draw_colored_polygon(poly, body_col)

	var edge_col := c.lightened(0.48)
	edge_col.a = pow(t, 0.85) * (0.52 if is_glow else 0.78) * am
	canvas.draw_polyline(outer_pts, edge_col, 4.0 if is_glow else 2.4, true)


func _draw_lance_poly(canvas: CanvasItem, item: Dictionary, t: float, am: float, is_glow: bool) -> void:
	var c: Color = item["c"]
	var facing := float(item["f"])
	var length_px := float(item["r"]) * (0.86 + (1.0 - t) * 0.16)
	var origin := Vector2(item["p"]) + Vector2(facing * 18.0, -82.0)
	var tip := origin + Vector2(facing * length_px, -4.0)
	var half_w := (20.0 if is_glow else 12.0) * (0.45 + 0.55 * t)

	var sheath := PackedVector2Array([
		origin + Vector2(0, -half_w * 0.55),
		origin + Vector2(facing * length_px * 0.38, -half_w),
		tip,
		origin + Vector2(facing * length_px * 0.38, half_w),
		origin + Vector2(0, half_w * 0.55),
	])
	var fill := c.lightened(0.20 if is_glow else 0.0)
	fill.a = pow(t, 1.1) * (0.34 if is_glow else 0.42) * am
	canvas.draw_colored_polygon(sheath, fill)

	var core_col := c.lightened(0.52)
	core_col.a = pow(t, 0.8) * (0.62 if is_glow else 0.85) * am
	canvas.draw_line(origin, tip, core_col, 4.2 if is_glow else 2.4)

	for idx in 2:
		var dist := length_px * (0.34 + float(idx) * 0.30)
		var rc := c.lightened(0.32)
		rc.a = t * (0.36 if is_glow else 0.45) * am
		_stroke_ellipse(canvas, origin + Vector2(facing * dist, -2.0), 8.0 + (1.0 - t) * 8.0, 20.0 - float(idx) * 4.0, rc, 2.0)


func _draw_burst(canvas: CanvasItem, item: Dictionary, t: float, am: float) -> void:
	if t < 0.04:
		return
	var c: Color = item["c"]
	var origin: Vector2 = item["p"]
	var heavy := bool(item.get("heavy", false))
	var base_ang := float(item.get("seed", 0.0))
	var count := 8 if heavy else 6
	var grow := 1.0 - t
	# Local coordinates avoid precision loss in distant campaign stages.
	canvas.draw_set_transform(origin)
	for i in count:
		var angle := base_ang + TAU * float(i) / float(count)
		var d0 := 6.0 + grow * 14.0
		var d1 := (26.0 if heavy else 18.0) + grow * (28.0 if heavy else 18.0)
		var dir := Vector2(cos(angle), sin(angle) * 0.78)
		var perp := Vector2(-dir.y, dir.x) * (3.2 if heavy else 2.2) * t
		var shard := PackedVector2Array([
			dir * d0,
			dir * ((d0 + d1) * 0.5) + perp,
			dir * d1,
			dir * ((d0 + d1) * 0.5) - perp,
		])
		var sc := c.lightened(0.35)
		sc.a = pow(t, 0.9) * 0.78 * am
		canvas.draw_colored_polygon(shard, sc)

	canvas.draw_set_transform(Vector2.ZERO)

func _draw_warn(canvas: CanvasItem, warn: Dictionary) -> void:
	var y: float = game.depth_to_y(float(warn["depth"]))
	var origin := Vector2(float(warn["x"]), y)
	var prog := clampf(float(warn.get("prog", 0.5)), 0.0, 1.0)
	var pulse := 0.5 + 0.5 * absf(sin(Time.get_ticks_msec() / 65.0))
	var fill_col := Color(1.0, 0.18, 0.10, 0.14 + 0.16 * pulse)
	var rim_col := Color(1.0, 0.42, 0.24, 0.48 + 0.35 * pulse)
	var kind: String = warn["kind"]
	var facing := float(warn["facing"])
	if kind == "charge":
		var length := 400.0
		var rect_pos := origin + Vector2(minf(facing, 0.0) * length, -26.0)
		canvas.draw_rect(Rect2(rect_pos, Vector2(length, 52.0)), fill_col, true)
		var sweep_w := length * prog
		var sweep_x := origin.x if facing > 0.0 else origin.x - sweep_w
		canvas.draw_rect(Rect2(Vector2(sweep_x, origin.y - 26.0), Vector2(sweep_w, 52.0)), Color(1.0, 0.25, 0.12, 0.24), true)
		canvas.draw_rect(Rect2(rect_pos, Vector2(length, 52.0)), rim_col, false, 2.2)
	elif kind == "pages" or kind == "seal":
		var lanes: Array = warn.get("lanes", [])
		var ink := Color(0.96, 0.78, 0.34, 0.55 + 0.4 * pulse)
		for spread in lanes:
			var lane_y: float = game.depth_to_y(clampf(float(warn["depth"]) + float(spread), 0.05, 0.95))
			var reach := facing * (130.0 + 260.0 * prog)
			canvas.draw_line(Vector2(origin.x, lane_y), Vector2(origin.x + reach, lane_y), ink, 2.8)
		if kind == "seal":
			var seal_rx := lerpf(48.0, 200.0, prog)
			var seal_at := origin + Vector2(facing * 70.0, 0.0)
			_fill_ellipse(canvas, seal_at, seal_rx, seal_rx * 0.32, Color(0.95, 0.72, 0.28, 0.16 + 0.12 * pulse))
			_stroke_ellipse(canvas, seal_at, seal_rx, seal_rx * 0.32, ink, 3.2)
	elif kind == "sparks":
		var heat := Color(1.0, 0.92, 0.62, 0.55 + 0.4 * pulse)
		var spark_lanes: Array = warn.get("lanes", [])
		for spread in spark_lanes:
			var lane_y: float = game.depth_to_y(clampf(float(warn["depth"]) + float(spread), 0.05, 0.95))
			var reach := facing * (140.0 + 250.0 * prog)
			canvas.draw_line(Vector2(origin.x, lane_y), Vector2(origin.x + reach, lane_y), heat, 2.8)
	elif kind == "stamp":
		var stamp_rx := lerpf(42.0, 190.0, prog)
		var stamp_at := origin + Vector2(facing * 54.0, 0.0)
		_fill_ellipse(canvas, stamp_at, stamp_rx, stamp_rx * 0.32, Color(1.0, 0.86, 0.48, 0.16 + 0.12 * pulse))
		_stroke_ellipse(canvas, stamp_at, stamp_rx, stamp_rx * 0.32, Color(1.0, 0.94, 0.7, 0.72), 3.0)
	elif kind == "beacon":
		# Cold lanes, drawn before the volley so the wall fight stays readable.
		var cold := Color(0.55, 0.78, 1.0, 0.55 + 0.4 * pulse)
		var lanes: Array = warn.get("lanes", [])
		for spread in lanes:
			var lane_y: float = game.depth_to_y(clampf(float(warn["depth"]) + float(spread), 0.05, 0.95))
			var reach := facing * (140.0 + 250.0 * prog)
			canvas.draw_line(Vector2(origin.x, lane_y), Vector2(origin.x + reach, lane_y), cold, 2.8)
	elif kind == "hold":
		var hold_rx := lerpf(42.0, 188.0, prog)
		var hold_at := origin + Vector2(facing * 54.0, 0.0)
		_fill_ellipse(canvas, hold_at, hold_rx, hold_rx * 0.32, Color(0.42, 0.62, 0.95, 0.16 + 0.12 * pulse))
		_stroke_ellipse(canvas, hold_at, hold_rx, hold_rx * 0.32, Color(0.62, 0.80, 1.0, 0.7), 3.0)
	elif kind == "horn":
		# Five depth lanes, matching the horn volley, so the fan is readable before it fires.
		for spread in [-0.22, -0.12, -0.02, 0.08, 0.18]:
			var lane_y: float = game.depth_to_y(clampf(float(warn["depth"]) + spread, 0.05, 0.95))
			var reach := facing * (150.0 + 240.0 * prog)
			canvas.draw_line(Vector2(origin.x, lane_y), Vector2(origin.x + reach, lane_y), rim_col, 2.6)
	elif kind == "leap":
		var rx := lerpf(36.0, 168.0, prog)
		var center := origin + Vector2(facing * 90.0, 0.0)
		_fill_ellipse(canvas, center, rx, rx * 0.34, fill_col)
		_stroke_ellipse(canvas, center, rx, rx * 0.34, rim_col, 3.0)
	else:
		var ahead := 96.0 if kind == "sweep" else 74.0
		var rx := 162.0 if kind == "sweep" else 120.0
		var ry := 44.0
		var center := origin + Vector2(facing * ahead, 0)
		_fill_ellipse(canvas, center, rx, ry, fill_col)
		_fill_ellipse(canvas, center, rx * prog, ry * prog, Color(1.0, 0.26, 0.12, 0.22))
		_stroke_ellipse(canvas, center, rx, ry, rim_col, 2.6)


func _fill_ellipse(canvas: CanvasItem, center: Vector2, rx: float, ry: float, color: Color) -> void:
	var points := PackedVector2Array()
	var steps := 20
	for i in steps:
		var angle := TAU * float(i) / float(steps)
		points.append(center + Vector2(cos(angle) * rx, sin(angle) * ry))
	canvas.draw_colored_polygon(points, color)


func _stroke_ellipse(canvas: CanvasItem, center: Vector2, rx: float, ry: float, color: Color, width: float) -> void:
	var points := PackedVector2Array()
	var steps := 24
	for i in steps + 1:
		var angle := TAU * float(i) / float(steps)
		points.append(center + Vector2(cos(angle) * rx, sin(angle) * ry))
	canvas.draw_polyline(points, color, width, true)
