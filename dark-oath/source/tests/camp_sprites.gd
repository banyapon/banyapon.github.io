extends SceneTree
var failures: Array[String] = []
var game: Node
func _initialize() -> void:
	call_deferred("run")
func check(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)
		push_error(message)
func capture(label: String) -> void:
	if DisplayServer.get_name() != "headless":
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://review_%s.png" % label)
func run() -> void:
	root.size = Vector2i(1280,720)
	var session = root.get_node("Session")
	var backup: Variant = FileAccess.get_file_as_bytes(session.SAVE_PATH) if FileAccess.file_exists(session.SAVE_PATH) else null
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.skip_cutscene()
	game.set_process(false)
	for f in game.fighters:
		f.set_process(false)
	game.stage = 2
	game.stage_limit = game.STAGE2_END
	game.player.pos_x = 6500
	game.player.depth = 0.60
	game.cam_x = 6800
	game._update_bounds()
	game._sync_camera(Vector2.ZERO)
	game.wave = 2
	game.flow = "clearing"
	game.clear_timer = 0
	game._process(0.033)
	check(game.flow == "approach_camp" and not game.paused and game.wave == 2, "Cleared Wave 2 leads to walkable camp")
	check(game._camp_sprite.visible, "Camp exists in world")
	game._open_wave3_war_camp()
	check(not game.war_camp_open, "Remote calls cannot buy troops")
	for i in 200:
		game._process(0.05)
	check(not game.war_camp_open and game.wave == 2, "Time alone never opens camp or starts Wave 3")
	game.save_checkpoint()
	var waiting_save: Dictionary = session.read_save()
	check(waiting_save.get("flow") == "approach_camp", "Waiting at camp can be saved")
	session.pending_save = waiting_save
	var restored = load("res://scenes/main.tscn").instantiate()
	root.add_child(restored)
	check(restored.flow == "approach_camp" and restored._camp_sprite.visible and not restored.paused, "Restore world camp without opening shop")
	restored.queue_free()
	await process_frame
	game.cam.make_current()
	game.player._sync(1)
	await capture("world_camp")
	game.player.pos_x = game.camp_x
	game.player.depth = 0.10
	game._tick_camp_approach()
	check(not game.war_camp_open, "Must reach entrance lane")
	game.player.depth = game.camp_depth
	game._tick_camp_approach()
	check(game.war_camp_open and game.paused and game.recruited_army.size() == 12, "Contact opens recruitment")
	var gold: int = game.gold
	game._tick_camp_approach()
	check(game.gold == gold, "Contact bonus awarded once")
	game.launch_wave3_war()
	check(game.wave == 3 and game.flow == "spawning" and game.pending == game.campaign.enemy_strength(), "Stage 2 camp launches correct Wave 3")
	check(not game._camp_sprite.visible, "Camp hidden during battle")
	for f in game.fighters:
		f.set_process(false)
		f.hide()
	var script = game.FighterScript
	for i in 4:
		var id: String = ["enemy3","enemy4","boss4","hero3"][i]
		var f = script.new()
		f.game = game
		f.char_id = id
		f.team = 1
		f.no_surrender = true
		f.pos_x = game.cam_x - 400 + i*240
		f.depth = 0.55
		game.world.add_child(f)
		f.set_process(false)
		f.state = script.State.WALK
		for frame in 4:
			f._walk_cycle_t = frame
			f._animate(0)
			f._sync(1)
			check(f._sprite.texture == f._frames["walk"][frame]["tex"], id+" forward four-frame walk")
		for anim in (["idle","walk","attack","hurt","death"] if id.begins_with("enemy") else ["walk"]):
			for frame in f._frames[anim]:
				var bounds: Rect2i = frame["bounds"]
				var size: Vector2 = frame["tex"].get_size()
				check(bounds.position.x > 0 and bounds.position.y > 0 and bounds.end.x < size.x and bounds.end.y < size.y, id+" safe crop "+anim)
		if id.begins_with("enemy"):
			var body = script.new()
			body.game = game
			body.char_id = id
			body.team = 1
			body.pos_x = f.pos_x
			body.depth = 0.85
			game.world.add_child(body)
			body.set_process(false)
			body.die(false)
			body._anim_t = 1.0
			body._animate(0)
			body._sync(1)
			var corpse: Rect2i = body._frames["death"][3]["bounds"]
			check(corpse.size.x > corpse.size.y*2 and corpse.size.x > 250, id+" complete horizontal corpse")
			check(is_equal_approx(body._cur_anim_scale, 1.0), id+" corpse keeps consistent body scale")
	await capture("repaired_sprites")
	var boss = script.new()
	boss.game = game
	boss.char_id = "boss3"
	boss.team = 1
	boss.is_boss = true
	boss.pos_x = game.player.pos_x + 500
	boss.depth = game.player.depth
	game.world.add_child(boss)
	boss.set_process(false)
	boss._boss_t = 2
	boss._move_mag = 1
	boss._process(0.033)
	check(is_equal_approx(boss.base_scale, float(script.STATS["hero1"]["scale"])), "Boss3 player scale")
	check(boss.speed > game.player.speed, "Boss3 fast movement")
	check(game.fx._mix_items.any(func(item): return item["k"] == "ghost"), "Boss3 movement afterimage")
	game.queue_free()
	await process_frame
	await process_frame
	await create_timer(0.25).timeout
	if backup == null:
		DirAccess.remove_absolute(session.SAVE_PATH)
	else:
		var file := FileAccess.open(session.SAVE_PATH,FileAccess.WRITE)
		file.store_buffer(backup)
		file.close()
	print("CAMP_SPRITES: ", "PASS" if failures.is_empty() else failures)
	quit(0 if failures.is_empty() else 1)
