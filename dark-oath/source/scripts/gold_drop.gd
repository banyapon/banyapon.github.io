extends Node2D
## Collectible Gold Coin dropped by defeated enemies on the dirt road.

var game: Node
var pos_x := 0.0
var depth := 0.5
var value := 20
var _vel_x := 0.0
var _vel_z := 130.0
var _height := 22.0
var _life := 24.0
var _t := 0.0


func _ready() -> void:
	_vel_x = randf_range(-75.0, 75.0)
	_vel_z = randf_range(115.0, 165.0)
	_sync_pos()


func _process(delta: float) -> void:
	if game == null or game.paused:
		return
	delta = minf(delta, 0.033)
	_t += delta
	_life -= delta
	if _life <= 0.0:
		queue_free()
		return

	# Bounce onto the dirt road
	if _height > 0.0 or _vel_z > 0.0:
		_vel_z -= 520.0 * delta
		_height += _vel_z * delta
		pos_x += _vel_x * delta
		if _height <= 0.0:
			_height = 0.0
			if absf(_vel_z) > 65.0:
				_vel_z = -_vel_z * 0.38
				_vel_x *= 0.55
			else:
				_vel_z = 0.0
				_vel_x = 0.0
		pos_x = clampf(pos_x, game.play_left + 12.0, game.play_right - 12.0)

	# Magnetize toward nearby controlled hero (or any living hero)
	var collector: Node = null
	var best_d := 145.0
	for h in game.heroes:
		if h == null or h.dead:
			continue
		var dx := float(h.pos_x) - pos_x
		var dy := (float(h.depth) - depth) * 240.0
		var d := sqrt(dx * dx + dy * dy)
		if d < best_d:
			best_d = d
			collector = h

	if collector:
		if best_d < 38.0:
			game.collect_gold(value, position)
			queue_free()
			return
		var pull := 1.0 - exp(-delta * 10.5)
		pos_x = lerpf(pos_x, float(collector.pos_x), pull)
		depth = lerpf(depth, float(collector.depth), pull)

	_sync_pos()
	queue_redraw()


func _sync_pos() -> void:
	position = Vector2(pos_x, game.depth_to_y(depth))


func _draw() -> void:
	var blink := 1.0 if _life > 3.5 else (0.35 + 0.65 * absf(sin(_t * 14.0)))
	var bob := sin(_t * 5.2) * 2.4
	var cy := -12.0 - _height + bob
	var spin := 0.58 + 0.42 * absf(cos(_t * 4.4))

	# Ground shadow
	var sh_pts := PackedVector2Array()
	for i in 12:
		var a := TAU * float(i) / 12.0
		sh_pts.append(Vector2(cos(a) * 10.0, 2.0 + sin(a) * 3.5))
	draw_colored_polygon(sh_pts, Color(0, 0, 0, 0.38 * blink))

	# Soft golden alpha aura
	draw_circle(Vector2(0, cy), 14.0, Color(1.0, 0.84, 0.25, 0.22 * blink))

	# Spinning gold coin ellipse
	var coin_pts := PackedVector2Array()
	var rx := 8.5 * spin
	var ry := 8.5
	for i in 14:
		var a := TAU * float(i) / 14.0
		coin_pts.append(Vector2(cos(a) * rx, cy + sin(a) * ry))
	draw_colored_polygon(coin_pts, Color(0.98, 0.78, 0.20, 0.96 * blink))
	coin_pts.append(coin_pts[0])
	draw_polyline(coin_pts, Color(1.0, 0.95, 0.68, 0.98 * blink), 1.6, true)
	draw_circle(Vector2(-rx * 0.22, cy - 2.2), 2.0, Color(1.0, 0.98, 0.85, 0.85 * blink))
