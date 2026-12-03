extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var menu = load("res://scenes/title.tscn").instantiate()
	root.add_child(menu)
	var button: Button = menu._panel.get_child(0)
	for state in ["normal", "pressed", "focus", "disabled"]:
		var style: StyleBoxFlat = button.get_theme_stylebox(state)
		assert(not style.draw_center and style.border_width_top == 0)
	assert(button.get_theme_stylebox("hover").border_color == Color("c62828"))
	menu.queue_free()
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	for existing in game.fighters:
		existing.set_process(false)
	var script = load("res://scripts/fighter.gd")
	for id in script.ANIMS:
		for shatter in [false, true]:
			var fighter = script.new()
			fighter.game = game
			fighter.char_id = id
			fighter.team = 1
			fighter.no_surrender = true
			game.world.add_child(fighter)
			fighter.set_process(false)
			var before: int = game.fx._mix_items.size()
			fighter.take_damage(1, game.heroes[0])
			assert(game.fx._mix_items.size() >= before + 13, id + " hit blood")
			fighter.die(shatter)
			fighter._anim_t = 1.0
			fighter._animate(0)
			fighter._sync(1)
			assert(fighter._blood_pool.visible)
			assert(fighter._sprite.visible == not shatter)
			var lengths: Vector2 = script.CORPSE_BODY_LENGTHS[id]
			assert(is_equal_approx(fighter._cur_anim_scale, lengths.x / lengths.y))
			var bounds: Rect2i = fighter._frames["death"][3]["bounds"]
			var bottom: float = fighter._sprite.offset.y - fighter._sprite.texture.get_height() * 0.5 + bounds.end.y
			assert(is_zero_approx(bottom), id + " grounded corpse")
			fighter.queue_free()
	assert(game.fx._mix_items.any(func(item): return item["k"] == "gib"))
	print("COMBAT_VISUALS: PASS (%d characters, both death variants, hit blood, title styles)" % script.ANIMS.size())
	quit()
