extends Node2D
var game: Node
var pos_x := 0.0
var depth := 0.5
var age := 0.0
var collected := false
var sprite: Sprite2D
func _ready() -> void:
	sprite = Sprite2D.new()
	sprite.texture = preload("res://art/sprites/Items/icon_45.png")
	sprite.scale = Vector2.ONE * (28.0 / sprite.texture.get_height())
	add_child(sprite)
	position = Vector2(pos_x,game.depth_to_y(depth))
func _process(delta: float) -> void:
	if game.paused or game.in_cutscene:
		return
	age += delta
	if age > 45:
		queue_free()
		return
	sprite.position.y = -18.0-absf(sin(age*3))*4
	for h in game.heroes:
		if not is_instance_valid(h) or h.dead or h.hp >= h.max_hp:
			continue
		if absf(h.pos_x-pos_x) < 34 and absf(h.depth-depth) < 0.085:
			collect(h)
			return
func collect(hero: Node) -> bool:
	if collected or hero.dead or hero.hp >= hero.max_hp:
		return false
	collected = true
	hero.hp = minf(hero.max_hp,hero.hp+hero.max_hp*0.25)
	game.fx.text(position,"+25% HP",Color(0.5,1.0,0.6))
	game.sfx.play("potion")
	queue_free()
	return true
func _exit_tree() -> void:
	if is_instance_valid(game) and is_instance_valid(game.campaign):
		game.campaign.potions.erase(self)
