extends Node2D
## Short-lived slash arcs, shock rings, sparks, and floating combat text.

var game: Node
var _items: Array[Dictionary] = []

func slash(pos: Vector2, facing: float, color: Color, radius: float, life := 0.26) -> void:
	_items.append({
		"k": "slash", "p": pos, "f": facing, "c": color, "r": radius,
		"life": life, "max": life,
	})


func ring(pos: Vector2, color: Color, radius: float, life := 0.38) -> void:
	_items.append({
		"k": "ring", "p": pos, "c": color, "r": radius,
		"life": life, "max": life,
	})


func spark(pos: Vector2, color: Color) -> void:
	_items.append({
		"k": "spark", "p": pos + Vector2(0, -70), "c": color,
		"life": 0.22, "max": 0.22,
	})


func text(pos: Vector2, message: String, color: Color) -> void:
	_items.append({
		"k": "text", "p": pos + Vector2(randf_range(-10, 10), -100),
		"t": message, "c": color, "life": 0.75, "max": 0.75,
	})


func _process(delta: float) -> void:
	if game and game.hitstop > 0.0:
		queue_redraw()
		return
	var kept: Array[Dictionary] = []
	for item in _items:
		item["life"] = float(item["life"]) - delta
		if item["k"] == "text":
			item["p"] = item["p"] + Vector2(0, -42.0 * delta)
		if float(item["life"]) > 0.0:
			kept.append(item)
	_items = kept
	queue_redraw()


func _draw() -> void:
	var font := ThemeDB.fallback_font
	var warn = game.boss_warn if game else null
	if warn is Dictionary:
		_draw_warn(warn)
	for item in _items:
		var alpha := clampf(float(item["life"]) / float(item["max"]), 0.0, 1.0)
		match item["k"]:
			"slash":
				_draw_slash(item, alpha)
			"ring":
				_draw_ring(item, alpha)
			"spark":
				_draw_spark(item, alpha)
			"text":
				if font:
					var color: Color = item["c"]
					color.a = alpha
					var message: String = item["t"]
					draw_string(font, item["p"], message, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, color)


func _draw_slash(item: Dictionary, alpha: float) -> void:
	var color: Color = item["c"]
	color.a = alpha
	var facing := float(item["f"])
	var radius := float(item["r"])
	var points := PackedVector2Array()
	var steps := 16
	for i in steps + 1:
		var t := float(i) / float(steps)
		var angle := lerpf(-1.15, 0.85, t)
		var point := Vector2(cos(angle) * facing, sin(angle) * 0.48) * radius
		points.append(item["p"] + point + Vector2(0, -78))
	draw_polyline(points, color, 7.0, true)
	var core := color.lightened(0.45)
	core.a = alpha
	draw_polyline(points, core, 2.5, true)


func _draw_ring(item: Dictionary, alpha: float) -> void:
	var color: Color = item["c"]
	color.a = alpha * 0.85
	var grow := 1.0 - alpha
	var radius := float(item["r"]) * (0.45 + grow)
	_ellipse(item["p"] + Vector2(0, -4), radius, radius * 0.32, color, 4.0)


func _draw_spark(item: Dictionary, alpha: float) -> void:
	var color: Color = item["c"]
	color.a = alpha
	var origin: Vector2 = item["p"]
	for i in 6:
		var angle := TAU * float(i) / 6.0
		var arm := Vector2(cos(angle), sin(angle)) * (10.0 + (1.0 - alpha) * 16.0)
		draw_line(origin, origin + arm, color, 2.0)


func _draw_warn(warn: Dictionary) -> void:
	var y: float = game.depth_to_y(float(warn["depth"]))
	var origin := Vector2(float(warn["x"]), y)
	var pulse := 0.45 + 0.55 * absf(sin(Time.get_ticks_msec() / 70.0))
	var color := Color(1.0, 0.22, 0.12, 0.28 + 0.35 * pulse)
	var kind: String = warn["kind"]
	if kind == "charge":
		var facing := float(warn["facing"])
		var length := 380.0
		var rect_pos := origin + Vector2(min(facing, 0.0) * length, -22.0)
		draw_rect(Rect2(rect_pos, Vector2(length, 44.0)), color, true)
		draw_rect(Rect2(rect_pos, Vector2(length, 44.0)), Color(1, 0.45, 0.3, 0.8), false, 2.0)
	else:
		var facing := float(warn["facing"])
		var ahead := 90.0 if kind == "sweep" else 70.0
		var rx := 150.0 if kind == "sweep" else 110.0
		_ellipse(origin + Vector2(facing * ahead, 0), rx, 40.0, color, 3.0)


func _ellipse(center: Vector2, rx: float, ry: float, color: Color, width: float) -> void:
	var points := PackedVector2Array()
	var steps := 22
	for i in steps + 1:
		var angle := TAU * float(i) / float(steps)
		points.append(center + Vector2(cos(angle) * rx, sin(angle) * ry))
	draw_polyline(points, color, width, true)
