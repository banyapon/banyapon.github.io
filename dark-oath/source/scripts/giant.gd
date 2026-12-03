extends Node2D
## Morv the Goldmask. He stays on the right edge and crawls in by a random amount.

const POSES := {
	"emerge": preload("res://art/sprites/giant/morv_emerge.png"),
	"windup": preload("res://art/sprites/giant/morv_windup.png"),
	"slam": preload("res://art/sprites/giant/morv_slam.png"),
	"death": preload("res://art/sprites/giant/morv_death.png"),
}

var game: Node
var display_name := "Morv"
var title := "Goldmask"
var max_hp := 3400.0
var hp := 3400.0
var dead := false
var is_boss := true
var emerge := 0.55
var stretch := 0.15
var _phase := "emerge"
var _t := 0.6
var _pose := "emerge"
var _warn_kind := "slam"
var _warn_dur := 0.5
var _hit_ids := {}
var _sprite: Sprite2D
var _blood := 0.0


func _ready() -> void:
	_sprite = Sprite2D.new()
	_sprite.centered = false
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_sprite.texture = POSES["emerge"]
	add_child(_sprite)
	z_index = 20


func _process(delta: float) -> void:
	if game == null:
		return
	_place()
	if dead:
		_blood = minf(_blood + delta * 0.35, 1.0)
		queue_redraw()
		return
	if game.in_cutscene or game.paused:
		return
	_t -= delta
	_poke_from_heroes()
	if _phase == "telegraph" and not dead:
		var prog := 1.0 - clampf(_t / maxf(_warn_dur, 0.05), 0.0, 1.0)
		prog = maxf(prog, 0.08)
		game.boss_warn = {
			"x": position.x + 180.0, "depth": 0.62, "facing": -1.0,
			"kind": _warn_kind, "prog": prog,
		}
	elif game.boss_warn != null:
		game.boss_warn = null
	if _t > 0.0:
		return
	if _phase == "emerge":
		# Chest (0) through the waist (1). A new depth every time he crawls in.
		emerge = randf_range(0.0, 1.0)
		stretch = randf_range(0.08, 0.34)
		_pose = "emerge"
		_phase = "telegraph"
		_warn_kind = "slam" if randf() < 0.5 else "sweep"
		_t = randf_range(0.42, 0.58)
		_warn_dur = _t
		game.sfx.play("boom")
	elif _phase == "telegraph":
		# He turns his body before the cross comes down. The windup is the tell.
		_pose = "windup"
		_phase = _warn_kind
		_t = 0.46
	elif _phase == "slam":
		_pose = "slam"
		stretch = randf_range(0.42, 0.72)
		_smash(220.0 + emerge * 70.0, 1.2)
		_phase = "recover"
		_t = 0.48
	elif _phase == "sweep":
		_pose = "slam"
		stretch = randf_range(0.72, 1.0)
		_smash(300.0 + stretch * 80.0, 0.9)
		_phase = "recover"
		_t = 0.36
	else:
		_pose = "emerge"
		_phase = "emerge"
		stretch = lerpf(stretch, 0.12, 1.0)
		_t = randf_range(0.28, 0.48)
	_sprite.texture = POSES[_pose]


func _slice() -> Vector2:
	# Texture Y of the chest line and the waist line. The head stays above both.
	match _pose:
		"windup":
			return Vector2(470, 575)
		"slam":
			return Vector2(500, 610)
		_:
			return Vector2(500, 600)


func _place() -> void:
	var view: Vector2 = game.get_viewport().get_visible_rect().size
	var right: float = game.cam_x + view.x * 0.5
	var body_right := 548.0
	if dead:
		# The whole slumped body stays inside the screen, still against the right edge.
		_sprite.region_enabled = false
		position = Vector2(right - body_right - 32.0, game.depth_to_y(0.62))
		_sprite.position = Vector2(0, -660.0)
		return
	var lines := _slice()
	var cut := lerpf(lines.x, lines.y, clampf(emerge, 0.0, 1.0))
	# Part of him always remains past the right edge. Sweeps pull more of the cross into view.
	var hug := lerpf(160.0, 28.0, clampf(stretch, 0.0, 1.0))
	_sprite.region_enabled = true
	_sprite.region_rect = Rect2(0, 0, _sprite.texture.get_width(), cut)
	position = Vector2(right - body_right + hug, game.depth_to_y(0.62))
	_sprite.position = Vector2(0, -cut)


func _smash(reach: float, power: float) -> void:
	game.add_shake(10.0)
	game.sfx.play("boom")
	for hero in game.heroes:
		if hero == null or not is_instance_valid(hero) or hero.dead:
			continue
		if float(hero.pos_x) > position.x - reach and absf(float(hero.depth) - 0.62) < 0.45:
			hero.take_damage(52.0 * power, self)


func _poke_from_heroes() -> void:
	for hero in game.heroes:
		if hero == null or not is_instance_valid(hero) or hero.dead:
			continue
		var attacking := int(hero.state) == 2
		var id: int = hero.get_instance_id()
		if not attacking:
			_hit_ids.erase(id)
			continue
		if _hit_ids.has(id):
			continue
		if float(hero.pos_x) > position.x - 80.0 and float(hero._attack_t) > 0.22:
			_hit_ids[id] = true
			hp -= float(hero.dmg)
			game.note_hit(self, true)
			if hp <= 0.0:
				_die()
				return


func _die() -> void:
	if dead:
		return
	dead = true
	_pose = "death"
	_sprite.texture = POSES["death"]
	_blood = 0.15
	game.add_shake(16.0)
	game.sfx.play("boom")
	game.on_giant_dead()


func _draw() -> void:
	if _blood <= 0.0 or _sprite.texture == null:
		return
	# Eye holes of the gold mask on morv_death.png. Blood runs down from both.
	var mask := _sprite.position + Vector2(168, 528)
	var drip := 16.0 + _blood * 78.0
	draw_circle(mask, 6.0, Color(0.55, 0.02, 0.03, 0.92))
	draw_circle(mask + Vector2(22, 14), 5.0, Color(0.5, 0.02, 0.03, 0.9))
	draw_line(mask, mask + Vector2(-4, drip), Color(0.62, 0.03, 0.04, 0.9), 4.0)
	draw_line(mask + Vector2(22, 14), mask + Vector2(16, drip * 0.86), Color(0.55, 0.02, 0.03, 0.88), 3.5)
