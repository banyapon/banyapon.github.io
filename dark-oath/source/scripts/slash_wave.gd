extends Node2D
## Piercing long-range Alpha Blade Wave launched by the Ranged Slash Relic Skill (icon_17).

var game: Node
var shooter: Node = null
var dir := 1.0
var speed := 690.0
var dmg := 24.0
var team := 0
var depth := 0.5
var life := 0.92
var max_life := 0.92
var color := Color(0.95, 0.42, 0.55)
var _hit_ids: Array = []


func _process(delta: float) -> void:
	if game == null or game.phase != "play" or game.paused or game.hitstop > 0.0:
		queue_redraw()
		return
	position.x += dir * speed * delta
	life -= delta
	var cam_far := ("cam_x" in game) and absf(position.x - float(game.cam_x)) > 840.0
	if life <= 0.0 or cam_far or position.x < game.play_left - 90.0 or position.x > game.play_right + 90.0:
		queue_free()
		return

	for fighter in game.combat_targets():
		if fighter.team == team or fighter.dead or fighter.iframe > 0.0:
			continue
		if fighter in _hit_ids:
			continue
		var is_dragon: bool = str(fighter.char_id) in ["dragon_head", "giant"]
		if absf(float(fighter.depth) - depth) > (0.26 if is_dragon else 0.19):
			continue
		if absf(float(fighter.pos_x) - position.x) < (108.0 if is_dragon else 52.0):
			_hit_ids.append(fighter)
			fighter.take_damage(dmg, shooter)
			if shooter and is_instance_valid(shooter) and shooter.team == 0 and not shooter.is_recruit and not shooter.is_conscript:
				shooter.meter = minf(float(shooter.meter) + 7.0, 100.0)
			game.note_hit(fighter, false)
	queue_redraw()


func _draw() -> void:
	var am := float(game.fx_alpha_mul) if (game and "fx_alpha_mul" in game) else 1.0
	var t := clampf(life / maxf(max_life, 0.01), 0.0, 1.0)
	var fade := minf(1.0, t * 2.4)
	var origin := Vector2(0, -76.0)
	var steps := 16
	var outer := PackedVector2Array()
	var inner := PackedVector2Array()
	var r := 68.0
	var thick := 28.0
	for i in steps + 1:
		var u := float(i) / float(steps)
		var ang := lerpf(-1.18, 1.18, u)
		var taper := sin(u * PI)
		var dvec := Vector2(cos(ang) * dir * 0.72, sin(ang) * 0.85)
		outer.append(origin + dvec * r)
		inner.append(origin + dvec * maxf(10.0, r - thick * taper))

	var poly := PackedVector2Array()
	poly.append_array(outer)
	for i in range(inner.size() - 1, -1, -1):
		poly.append(inner[i])

	var glow_col := color
	glow_col.a = 0.24 * fade * am
	draw_colored_polygon(poly, glow_col)

	var body_col := color.lightened(0.28)
	body_col.a = 0.56 * fade * am
	draw_colored_polygon(poly, body_col)

	var edge_col := color.lightened(0.62)
	edge_col.a = 0.92 * fade * am
	draw_polyline(outer, edge_col, 3.6, true)

	# Trailing alpha speed ribbons
	for k in 3:
		var y_off := -18.0 + float(k) * 18.0
		var lc := color.lightened(0.3)
		lc.a = 0.36 * fade * am
		draw_line(origin + Vector2(-dir * 12.0, y_off), origin + Vector2(-dir * 72.0, y_off), lc, 2.2)
