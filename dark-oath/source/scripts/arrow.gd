extends Node2D
## Long-range arrow fired by Sera (Ashbow) with translucent Alpha wake trail.

var game: Node
var dir := 1.0
var speed := 820.0
var dmg := 13.5
var team := 0
var depth := 0.5
var life := 1.45
var max_life := 1.45
var pierce := 0
var shooter: Node = null
var _hit_ids: Array = []
var _trail_len := 0.0
var spell := false
var flame := false
var ink := false
var beacon := false


func _process(delta: float) -> void:
	if game == null or game.phase != "play" or game.paused or game.hitstop > 0.0:
		queue_redraw()
		return
	var step := dir * speed * delta
	position.x += step
	_trail_len = minf(_trail_len + absf(step), 118.0)
	life -= delta
	var cam_far := ("cam_x" in game) and absf(position.x - float(game.cam_x)) > 820.0
	if life <= 0.0 or cam_far or position.x < game.play_left - 90.0 or position.x > game.play_right + 90.0:
		queue_free()
		return
	for fighter in game.combat_targets():
		if fighter.team == team or fighter.dead or fighter.iframe > 0.0:
			continue
		if fighter in _hit_ids:
			continue
		var is_dragon: bool = str(fighter.char_id) in ["dragon_head", "giant"]
		if absf(float(fighter.depth) - depth) > (0.24 if is_dragon else 0.13):
			continue
		if absf(float(fighter.pos_x) - position.x) < (96.0 if is_dragon else 38.0):
			_hit_ids.append(fighter)
			fighter.take_damage(dmg, shooter)
			if shooter and is_instance_valid(shooter) and shooter.team == 0 and not shooter.is_recruit:
				shooter.meter = minf(float(shooter.meter) + 10.0, 100.0)
			game.note_hit(fighter, false)
			if pierce <= 0:
				queue_free()
				return
			pierce -= 1
			dmg *= 0.82
	queue_redraw()


func _draw() -> void:
	var am := float(game.fx_alpha_mul) if (game and "fx_alpha_mul" in game) else 1.0
	var fade := clampf(life / 0.22, 0.0, 1.0)
	var y := -82.0
	var tip := Vector2(22.0 * dir, y)
	var tail := Vector2(-18.0 * dir, y)
	var wake_end := Vector2(-(_trail_len + 18.0) * dir, y)

	if ink:
		var page := PackedVector2Array([
			Vector2(-16.0 * dir, y - 16.0),
			Vector2(18.0 * dir, y - 18.0),
			Vector2(20.0 * dir, y + 14.0),
			Vector2(-14.0 * dir, y + 12.0),
		])
		draw_colored_polygon(page, Color(0.94, 0.82, 0.52, 0.94 * fade * am))
		draw_line(Vector2(-8.0 * dir, y - 6.0), Vector2(12.0 * dir, y - 7.0), Color(0.32, 0.18, 0.1, 0.85 * fade * am), 1.4)
		draw_line(Vector2(-8.0 * dir, y), Vector2(10.0 * dir, y + 1.0), Color(0.32, 0.18, 0.1, 0.75 * fade * am), 1.4)
		draw_line(Vector2(-8.0 * dir, y + 6.0), Vector2(8.0 * dir, y + 7.0), Color(0.32, 0.18, 0.1, 0.65 * fade * am), 1.4)
		return

	if beacon:
		var bolt_tip := Vector2(36.0 * dir, y)
		var bolt_tail := Vector2(-16.0 * dir, y)
		draw_colored_polygon(PackedVector2Array([
			bolt_tail + Vector2(0, -5),
			bolt_tip + Vector2(0, -11),
			bolt_tip,
			bolt_tip + Vector2(0, 11),
			bolt_tail + Vector2(0, 5),
		]), Color(0.42, 0.68, 1.0, 0.72 * fade * am))
		draw_circle(bolt_tip, 7.0, Color(0.82, 0.92, 1.0, 0.9 * fade * am))
		return

	if flame:
		var fire_tip := Vector2(48.0 * dir, y)
		var fire_tail := Vector2(-6.0 * dir, y)
		draw_colored_polygon(PackedVector2Array([
			fire_tail + Vector2(0, -7),
			fire_tip + Vector2(0, -18),
			fire_tip,
			fire_tip + Vector2(0, 18),
			fire_tail + Vector2(0, 7),
		]), Color(1.0, 0.42, 0.06, 0.62 * fade * am))
		draw_circle(fire_tip, 9.0, Color(1.0, 0.82, 0.28, 0.85 * fade * am))
		return

	# Soft translucent alpha ribbon wake
	if _trail_len > 6.0 and am > 0.05:
		var outer := PackedVector2Array([
			tip + Vector2(0, -2.0),
			tail + Vector2(0, -8.5),
			wake_end,
			tail + Vector2(0, 8.5),
			tip + Vector2(0, 2.0),
		])
		var wake := Color(0.62, 0.28, 1.0, 0.28 * fade * am) if spell else Color(0.38, 0.90, 0.86, 0.22 * fade * am)
		draw_colored_polygon(outer, wake)
		var inner := PackedVector2Array([
			tip,
			tail + Vector2(0, -3.5),
			Vector2(-(_trail_len * 0.68 + 18.0) * dir, y),
			tail + Vector2(0, 3.5),
		])
		draw_colored_polygon(inner, Color(0.72, 0.98, 0.96, 0.42 * fade * am))
		draw_circle(tip, 9.0, Color(0.45, 0.95, 0.90, 0.24 * fade * am))

	var shaft := Color(0.78, 0.55, 1.0, 0.95 * fade) if spell else Color(0.88, 0.98, 1.0, 0.95 * fade)
	draw_line(tail, tip, shaft, 3.0)
	draw_line(tip, tip + Vector2(-10.0 * dir, -5.5), Color(0.58, 0.95, 0.92, 0.9 * fade), 2.2)
	draw_line(tip, tip + Vector2(-10.0 * dir, 5.5), Color(0.58, 0.95, 0.92, 0.9 * fade), 2.2)
	draw_circle(tip, 3.0, Color(0.86, 1.0, 0.98, 0.95 * fade))
