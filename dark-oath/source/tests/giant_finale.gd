extends SceneTree
var failures: Array[String] = []
func _initialize() -> void:
	call_deferred("run")
func check(ok: bool, label: String) -> void:
	if not ok:
		failures.append(label)
		push_error(label)
func capture(name: String) -> void:
	if DisplayServer.get_name() != "headless":
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://finale_%s.png" % name)
func run() -> void:
	root.size = Vector2i(1280,720)
	var session = root.get_node("Session")
	var backup: Variant = FileAccess.get_file_as_bytes(session.SAVE_PATH) if FileAccess.file_exists(session.SAVE_PATH) else null
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.skip_cutscene()
	game._spawn_reinforcement_heroes(true)
	game.in_cutscene = false
	game.set_process(false)
	for f in game.fighters.duplicate():
		f.set_process(false)
		if f.team == 1:
			game.fighters.erase(f)
			f.queue_free()
	game._enter_stage10()
	game._update_bounds()
	var giant = game.giant
	giant.set_process(false)
	var hero = game.player
	hero.pos_x = giant.pos_x - 90
	hero.depth = giant.depth
	hero.facing = 1.0
	hero._sync(1.0)
	check(game.combat_targets().has(giant), "Giant is a combat target")
	check(hero._pick_target() == giant, "Companion AI can target Giant")
	var world_x: float = giant.pos_x
	game.cam_x += 100
	giant._place()
	check(giant.pos_x == world_x, "Giant does not flee with camera")
	game.cam_x = giant.arena_center
	var before: float = giant.hp
	hero._hit_this.clear()
	hero._deal(140.0, 40.0, 0.2, "front")
	check(giant.hp < before, "Normal melee damages Giant")
	before = giant.hp
	hero._hit_this.clear()
	hero._deal(180.0, 60.0, 0.3, "around")
	check(giant.hp < before, "Area skill damages Giant")
	for path in ["res://scripts/arrow.gd", "res://scripts/slash_wave.gd"]:
		var missile = load(path).new()
		missile.game = game
		missile.shooter = hero
		missile.depth = giant.depth
		missile.position = Vector2(giant.pos_x-8,game.depth_to_y(giant.depth))
		game.world.add_child(missile)
		missile.set_process(false)
		before = giant.hp
		missile._process(0.001)
		check(giant.hp < before, "Projectile connects: " + path)
		if is_instance_valid(missile) and not missile.is_queued_for_deletion():
			missile.queue_free()
	giant._phase = "recover"
	before = giant.hp
	giant.take_damage(100.0,hero)
	check(is_equal_approx(before-giant.hp,135.0), "Recovery rewards counterattacks")
	check(giant.max_hp >= 1600 and giant.max_hp <= 4000, "Health scales within encounter bounds")
	giant._begin_slam()
	check(giant._rays.size() == 3 and giant._t >= 1.0, "Three lanes give reaction time")
	game.save_checkpoint()
	var saved: Dictionary = session.read_save()
	check(saved.get("flow","") == "giant" and saved.has("giant_state"), "Giant encounter can be saved")
	var restored = load("res://scenes/main.tscn").instantiate()
	session.pending_save = saved
	root.add_child(restored)
	restored.set_process(false)
	check(is_instance_valid(restored.giant) and is_equal_approx(restored.giant.hp,giant.hp), "Resume preserves Giant health")
	restored.queue_free()
	await process_frame
	game.cam.make_current()
	game._sync_camera(Vector2.ZERO)
	await capture("boss")
	giant.take_damage(giant.hp + 1000,hero)
	check(game.in_cutscene and game._cut_id == "s10_post", "Victory starts aftermath")
	game.skip_cutscene()
	check(game.flow == "village_return" and not game.in_cutscene and game.villagers.size() == 6, "Return allows talking to villagers")
	game.player.pos_x = game.villagers[0].pos_x
	game.attack_queued = true
	game._tick_village_return()
	check(game.in_cutscene and game._cut_id == "village_oath" and game._cut_steps.size() >= 10, "Talk starts Act II bridge")
	var line: Dictionary = game._cut_steps[1].duplicate()
	game.heroes[0].dead = true
	var dynamic: Dictionary = game.campaign.resolve_dialogue(line)
	check(dynamic["cid"] != "hero1" and dynamic["text"] == line["text"], "Survivor speaks the plot-critical line")
	game.heroes[0].dead = false
	await capture("village")
	game.skip_cutscene()
	check(game.phase == "epilogue" and game.act_one_complete, "Final dialogue starts fade ending")
	check(session.read_save().get("act_one_complete",false), "Completion saved")
	await create_timer(6.3).timeout
	await capture("continued")
	game.queue_free()
	await process_frame
	await create_timer(0.3).timeout
	if backup == null:
		DirAccess.remove_absolute(session.SAVE_PATH)
	else:
		var f := FileAccess.open(session.SAVE_PATH,FileAccess.WRITE)
		f.store_buffer(backup)
		f.close()
	print("GIANT_FINALE: ","PASS" if failures.is_empty() else failures)
	quit(0 if failures.is_empty() else 1)
