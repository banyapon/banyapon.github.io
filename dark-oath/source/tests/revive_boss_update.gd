extends SceneTree
var errors: Array[String] = []
func _initialize() -> void:
	call_deferred("run")
func check(ok: bool, label: String) -> void:
	if not ok:
		errors.append(label)
		push_error(label)
func capture(name: String) -> void:
	if DisplayServer.get_name() != "headless":
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://update_%s.png" % name)
func run() -> void:
	root.size = Vector2i(1280,720)
	var session = root.get_node("Session")
	var backup: Variant = FileAccess.get_file_as_bytes(session.SAVE_PATH) if FileAccess.file_exists(session.SAVE_PATH) else null
	var menu = load("res://scenes/title.tscn").instantiate()
	root.add_child(menu)
	await process_frame
	await create_timer(0.2).timeout
	await capture("title")
	menu.queue_free()
	await process_frame
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.skip_cutscene()
	game._spawn_reinforcement_heroes(true)
	game.set_process(false)
	game.campaign.set_process(false)
	for f in game.fighters:
		f.set_process(false)
	game.in_cutscene = false
	game.paused = false
	game.phase = "play"
	var enemy = game.fighters.filter(func(f): return f.team == 1 and not f.is_boss)[0]
	enemy.become_recruit()
	check(game.hud._banner.text == "%s has defected to our side!" % enemy.display_name, "Defection announces the actual character name")
	for track in ["battle1", "battle2", "battle3", "boss"]:
		var stream = game.sfx._bgm_streams[track]
		check(absf(stream.loop_end / float(stream.mix_rate) - stream.get_length()) < 0.05, "Complete music loop: " + track)
	var hero = game.heroes[1]
	hero.die(false)
	check(hero.can_revive() and hero.revive_remaining == 120.0, "Fallen hero gets 02:00")
	game.campaign._tick_revive_timers(59.0)
	check(hero.revive_remaining == 61.0, "Countdown keeps seconds accurately")
	game.paused = true
	game.campaign._process(10.0)
	check(hero.revive_remaining == 61.0, "Pause freezes revive clock")
	game.paused = false
	game.in_cutscene = true
	game.campaign._process(10.0)
	check(hero.revive_remaining == 61.0, "Dialogue freezes revive clock")
	game.in_cutscene = false
	game.save_checkpoint()
	check(session.read_save()["actors"].any(func(a): return a.get("revive_remaining",0) == 61.0), "Countdown persisted")
	hero._animate(2.0)
	hero._sync(0.0)
	await capture("revive")
	check(hero.revive(), "Revival within deadline succeeds")
	hero.die(false)
	game.campaign._tick_revive_timers(120.0)
	check(not hero.can_revive() and hero.oath_abandoned, "Missed deadline closes revival")
	var kael = game.heroes[0]
	kael.die(false)
	game.campaign._tick_revive_timers(120.0)
	check(not kael.gibbed and game.fallen_kael() == kael, "Kael keeps explicit carry-on choice")
	kael.revive_remaining = 120.0
	kael.revive()
	game.flow = "village"
	game.campaign._update_music()
	check(game.sfx._current_bgm == "title", "Village uses quiet title theme")
	game.flow = "boss"
	game.campaign._update_music()
	check(game.sfx._current_bgm == "boss", "Boss uses boss theme")
	game.flow = "spawning"
	game.stage = 8
	game.campaign._update_music()
	check(game.sfx._current_bgm == "battle3", "Late campaign uses battle3")
	var giant = load("res://scripts/giant.gd").new()
	giant.game = game
	game.world.add_child(giant)
	giant.set_process(false)
	giant._begin_slam()
	check(giant._rays.size() == 3 and giant._t >= 1.0, "Giant telegraphs three lanes")
	var origin: Vector2 = giant._origin
	var end: Vector2 = giant._rays[1]
	var foot := origin.lerp(end,0.6)
	kael.pos_x = foot.x
	kael.depth = (foot.y - game.depth_to_y(0.0)) / (game.depth_to_y(1.0)-game.depth_to_y(0.0))
	kael.iframe = 0.0
	kael.shield_t = 0.0
	kael.hp = kael.max_hp
	giant._wave_progress = 1.0
	giant._damage_rays()
	var after: float = kael.hp
	check(after < kael.max_hp, "Slam damages a hero in a lane")
	kael.iframe = 0.0
	giant._damage_rays()
	check(kael.hp == after, "Each slam hits a hero at most once")
	kael.pos_x = game.cam_x - 120
	kael.depth = 0.6
	kael._sync(0.0)
	await capture("giant")
	giant.queue_free()
	var boss = game.FighterScript.new()
	boss.game = game
	boss.char_id = "boss7"
	boss.team = 1
	boss.is_boss = true
	boss.pos_x = game.cam_x + 200
	boss.depth = 0.6
	game.world.add_child(boss)
	boss.set_process(false)
	boss._sync(0.0)
	await capture("wyrmlance")
	game.queue_free()
	await process_frame
	await create_timer(0.3).timeout
	if backup == null:
		DirAccess.remove_absolute(session.SAVE_PATH)
	else:
		var f := FileAccess.open(session.SAVE_PATH, FileAccess.WRITE)
		f.store_buffer(backup)
		f.close()
	print("REVIVE_BOSS_UPDATE: ", "PASS" if errors.is_empty() else errors)
	quit(0 if errors.is_empty() else 1)
