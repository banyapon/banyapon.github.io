extends Node2D
## Villagers patrol the open lane in front of houses and scenery.

var game: Node
var who := "nessa"
var display_name := "Nessa"
var tool_name := "stick"
var is_elder := false
var left_x := 0.0
var right_x := 0.0
var pos_x := 0.0
var depth := 0.42
var kind := "villager"
var facing := 1.0
var dir := 1.0
var hp := 28.0
var dead := false
var _frames := {}
var _anim := "walk"
var _t := 0.0
var _sprite: Sprite2D
var _hurt := 0.0
var _poke_cd := 0.0


func _ready() -> void:
	z_as_relative = false
	z_index = 9 # Above the scenery foreground (8), below screen-space UI.
	depth = clampf(depth, 0.38, 0.52)
	for anim in ["idle", "walk"]:
		var frames: Array = []
		for n in range(1, 5):
			frames.append(load("res://art/sprites/villager_%s/%s_%s_%d.png" % [who, who, anim, n]))
		_frames[anim] = frames
	_sprite = Sprite2D.new()
	_sprite.centered = true
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(_sprite)
	_t = randf() * 4.0


func _process(delta: float) -> void:
	if dead or game == null:
		return
	if game.in_cutscene or game.paused:
		_anim = "idle"
		_draw_frame(delta)
		return
	if str(game.flow) != "village" and str(game.flow) != "village_return":
		_anim = "idle"
		_draw_frame(delta)
		return
	_poke_cd = maxf(0.0, _poke_cd - delta)
	_maybe_scuffle()
	pos_x += dir * 36.0 * delta
	if pos_x > right_x:
		pos_x = right_x
		dir = -1.0
		facing = -1.0
	elif pos_x < left_x:
		pos_x = left_x
		dir = 1.0
		facing = 1.0
	_anim = "walk"
	_draw_frame(delta)


func _draw_frame(delta: float) -> void:
	_t += delta
	var frames: Array = _frames[_anim]
	var index := int(_t * 6.0) % frames.size()
	var tex: Texture2D = frames[index]
	_sprite.texture = tex
	var foot_y := 326.0
	_sprite.offset = Vector2(0, tex.get_height() * 0.5 - foot_y)
	_sprite.scale = Vector2(facing * 0.42, 0.42)
	position = Vector2(pos_x, game.depth_to_y(depth))
	if _hurt > 0.0:
		_hurt -= delta
		_sprite.modulate = Color(1.4, 0.7, 0.7)
	else:
		_sprite.modulate = Color.WHITE


func take_poke(amount: float) -> void:
	if dead:
		return
	hp = maxf(1.0, hp - amount)
	_hurt = 0.25


func slay() -> void:
	if dead:
		return
	dead = true
	hp = 0.0
	_hurt = 0.0
	if _sprite:
		_sprite.rotation = deg_to_rad(78.0) * (1.0 if facing >= 0.0 else -1.0)
		_sprite.modulate = Color(0.55, 0.32, 0.32)
		_sprite.position = Vector2(8.0 * facing, 22.0)
	if game and game.fx:
		game.fx.blood_hit(position + Vector2(0, -20), -facing, true)


func _maybe_scuffle() -> void:
	if _poke_cd > 0.0 or game == null:
		return
	for hero in game.heroes:
		if hero == null or not is_instance_valid(hero) or hero.dead:
			continue
		if int(hero.state) != 2:
			continue
		if absf(float(hero.pos_x) - pos_x) > 52.0 or absf(float(hero.depth) - depth) > 0.18:
			continue
		if float(hero._attack_t) < 0.16:
			continue
		take_poke(2.0)
		hero.take_damage(2.0, self)
		_poke_cd = 0.9
		return
