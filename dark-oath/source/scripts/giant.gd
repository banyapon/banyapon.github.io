extends Node2D
## Morv crawls on his elbows and sends three telegraphed fractures across the arena.
const POSES := {
	"crawl1": preload("res://art/sprites/giant/morv_emerge.png"),
	"crawl2": preload("res://art/sprites/giant/morv_crawl_2.png"),
	"crawl3": preload("res://art/sprites/giant/morv_crawl_3.png"),
	"crawl4": preload("res://art/sprites/giant/morv_crawl_4.png"),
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
var team := 1
var kind := "hammer"
var depth := 0.65
var pos_x: float:
	get:
		return position.x
var _sprite: Sprite2D
var _phase := "crawl"
var _t := 2.0
var _life := 0.0
var _hit_ids := {}
var _wave_hits := {}
var _rays: Array[Vector2] = []
var _origin := Vector2.ZERO
var _wave_progress := 0.0
var _crawl_x := 0.0
var _crawl_target := 0.0

func _ready() -> void:
	_sprite = Sprite2D.new()
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.material = ShaderMaterial.new()
	_sprite.material.shader = preload("res://shaders/portrait_pixel.gdshader")
	_sprite.texture = POSES["crawl1"]
	add_child(_sprite)
	z_index = 1
	_place()

func _place() -> void:
	var view: Vector2 = game.get_viewport().get_visible_rect().size
	position = Vector2(game.cam_x + view.x * 0.5 - 250.0 + _crawl_x, game.depth_to_y(0.65))
	_sprite.position = Vector2(0, -146)

func _process(delta: float) -> void:
	if game == null or game.paused or game.in_cutscene:
		return
	_place()
	if dead:
		return
	_life += delta
	_t -= delta
	_sprite.material.set_shader_parameter("mode", Session.pixel_filter_mode)
	_poke_from_heroes()
	if dead:
		return
	if _phase == "crawl":
		_crawl_x = move_toward(_crawl_x, _crawl_target, 24.0 * delta)
		_sprite.texture = POSES["crawl%d" % (int(_life * 6.0) % 4 + 1)]
	elif _phase == "wave":
		_wave_progress = clampf(1.0 - _t / 0.8, 0.0, 1.0)
		_damage_rays()
	queue_redraw()
	if _t > 0.0:
		return
	match _phase:
		"crawl":
			_begin_slam()
		"warn":
			_sprite.texture = POSES["slam"]
			_phase = "wave"
			_t = 0.8
			_wave_progress = 0.0
			_wave_hits.clear()
			game.add_shake(12.0)
			game.sfx.play("boom")
		"wave":
			_wave_progress = 1.0
			_damage_rays()
			_phase = "recover"
			_t = 0.9
		_:
			_rays.clear()
			_phase = "crawl"
			_t = randf_range(2.0, 3.0)
			_crawl_target = randf_range(-90.0, 35.0)

func _begin_slam() -> void:
	_phase = "warn"
	_t = 1.25
	_sprite.texture = POSES["windup"]
	_origin = position + Vector2(-150.0, 0)
	_rays.clear()
	var left: float = game.cam_x - game.get_viewport().get_visible_rect().size.x * 0.5 - 80.0
	for lane in 3:
		var depth := clampf(0.12 + lane * 0.36 + randf_range(-0.07, 0.07), 0.05, 0.95)
		_rays.append(Vector2(left, game.depth_to_y(depth)))
	game.sfx.play("special")
	queue_redraw()

func _damage_rays() -> void:
	for actor in game.fighters:
		if not is_instance_valid(actor) or actor.team != 0 or actor.dead or actor.arrival_height > 0.0:
			continue
		var id: int = actor.get_instance_id()
		if _wave_hits.has(id):
			continue
		var foot := Vector2(actor.pos_x, game.depth_to_y(actor.depth))
		for endpoint in _rays:
			var tip := _origin.lerp(endpoint, _wave_progress)
			if Geometry2D.get_closest_point_to_segment(foot, _origin, tip).distance_to(foot) <= 23.0:
				_wave_hits[id] = true
				actor.take_damage(48.0, self)
				break

func _poke_from_heroes() -> void:
	for hero in game.fighters:
		if not is_instance_valid(hero) or hero.team != 0 or hero.dead:
			continue
		var id: int = hero.get_instance_id()
		if int(hero.state) != 2:
			_hit_ids.erase(id)
			continue
		if _hit_ids.has(id):
			continue
		if absf(float(hero.pos_x) - (position.x - 120.0)) < maxf(150.0, hero.reach) and absf(hero.depth - 0.65) < 0.3 and float(hero._attack_t) > 0.22:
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
	_sprite.texture = POSES["death"]
	_rays.clear()
	game.boss_warn = null
	queue_redraw()
	game.add_shake(16.0)
	game.sfx.play("boom")
	game.on_giant_dead()

func _draw() -> void:
	if dead:
		return
	for endpoint in _rays:
		var start := _origin - position
		var end := endpoint - position
		if _phase == "warn":
			var pulse := 0.35 + 0.15 * sin(_life * 15.0)
			draw_line(start, end, Color(1.0, 0.55, 0.08, pulse), 46.0)
			draw_dashed_line(start, end, Color(1.0, 0.85, 0.3, 0.9), 3.0, 12.0)
		elif _phase == "wave":
			var tip := start.lerp(end, _wave_progress)
			draw_line(start, tip, Color(1.0, 0.18, 0.03, 0.35), 46.0)
			draw_line(start, tip, Color(1.0, 0.7, 0.16, 0.95), 9.0)
			draw_line(start, tip, Color(1.0, 0.95, 0.7), 3.0)
