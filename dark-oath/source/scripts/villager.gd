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
	z_as_relative = true
	z_index = -1 # Behind playable characters and enemies in world.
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
	if str(game.flow) != "village" and str(game.flow) != "village_return" and str(game.flow) != "giant" and int(game.stage) < 9:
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
	if is_elder:
		hp = maxf(1.0, hp - amount)
		_hurt = 0.25
		return
	hp = maxf(0.0, hp - amount)
	_hurt = 0.25
	if hp <= 0.0:
		shatter_kill()


func shatter_kill() -> void:
	if dead or is_elder:
		return
	dead = true
	hp = 0.0
	_hurt = 0.0
	if _sprite:
		if game and game.fx and _sprite.texture:
			game.fx.shatter_body(_sprite.texture, position + _sprite.position, _sprite.offset, _sprite.scale)
		_sprite.visible = false
	if game and game.fx:
		game.fx.blood_hit(position + Vector2(0, -45.0), -facing, true)
	if game and game.sfx:
		game.sfx.play("boom")
	if game and game.has_method("add_shake"):
		game.add_shake(4.5)


func slay() -> void:
	if dead:
		return
	if not is_elder and int(game.act) == 1:
		shatter_kill()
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
	for fighter in game.fighters:
		if fighter == null or not is_instance_valid(fighter) or fighter.dead:
			continue
		if int(fighter.state) != 2:
			continue
		if absf(float(fighter.pos_x) - pos_x) > 64.0 or absf(float(fighter.depth) - depth) > 0.20:
			continue
		if float(fighter._attack_t) < 0.14:
			continue
		var dmg := 16.0 if int(fighter.team) == 1 else 10.0
		take_poke(dmg)
		if int(fighter.team) == 0 and not dead:
			fighter.take_damage(2.0, self)
		_poke_cd = 0.65
		return
