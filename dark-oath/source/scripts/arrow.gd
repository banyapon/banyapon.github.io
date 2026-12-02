extends Node2D
## Arrow fired by the bow hero. Sorted at the shooter's depth; drawn at chest height.

var game: Node
var dir := 1.0
var speed := 720.0
var dmg := 12.0
var team := 0
var depth := 0.5
var life := 1.2
var shooter: Node = null
var _hit := false

func _process(delta: float) -> void:
	if game == null or game.phase != "play" or game.hitstop > 0.0:
		queue_redraw()
		return
	position.x += dir * speed * delta
	life -= delta
	if life <= 0.0 or position.x < game.play_left - 80.0 or position.x > game.play_right + 80.0:
		queue_free()
		return
	for fighter in game.fighters:
		if fighter.team == team or fighter.dead or fighter.iframe > 0.0:
			continue
		if absf(float(fighter.depth) - depth) > 0.13:
			continue
		if absf(float(fighter.pos_x) - position.x) < 34.0:
			_hit = true
			fighter.take_damage(dmg, shooter)
			if shooter and shooter.team == 0 and not shooter.is_recruit:
				shooter.meter = minf(float(shooter.meter) + 10.0, 100.0)
			game.note_hit(fighter, false)
			queue_free()
			return
	queue_redraw()


func _draw() -> void:
	var tip := Vector2(20.0 * dir, -82.0)
	var tail := Vector2(-18.0 * dir, -82.0)
	draw_line(tail, tip, Color(0.85, 0.9, 1.0, 0.95), 3.0)
	draw_line(tip, tip + Vector2(-9.0 * dir, -5.0), Color(0.65, 0.82, 1.0), 2.0)
	draw_line(tip, tip + Vector2(-9.0 * dir, 5.0), Color(0.65, 0.82, 1.0), 2.0)
	draw_circle(tip, 2.4, Color(0.8, 0.95, 1.0, 0.9))
