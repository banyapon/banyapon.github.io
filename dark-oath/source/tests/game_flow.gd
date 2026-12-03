extends SceneTree
## Run with: godot --path . --script res://tests/game_flow.gd
## Preserves the real checkpoint and settings, including when an assertion fails.
var failures: Array[String] = []
var backups := {}
var session: Node

func _initialize() -> void:
	call_deferred("run")

func check(value: bool, message: String) -> void:
	if not value:
		failures.append(message)
		push_error(message)

func screenshot(name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("user://test_%s.png" % name)

func run() -> void:
	session = root.get_node("Session")
	for path in [session.SAVE_PATH, "user://dark_oath_settings.cfg"]:
		backups[path] = FileAccess.get_file_as_bytes(path) if FileAccess.file_exists(path) else null
	var title = load("res://scenes/title.tscn").instantiate()
	root.add_child(title)
	current_scene = title
	await process_frame
	check(title._panel.get_child(0).text == "START GAME", "Title has Start Game")
	await screenshot("title")
	await session.go(session.OPTIONS)
	var options = current_scene
	check(options.options, "Options route")
	var sfx_slider: HSlider = options._panel.get_child(1).get_child(1)
	sfx_slider.value = 37
	var config := ConfigFile.new()
	config.load("user://dark_oath_settings.cfg")
	check(is_equal_approx(float(config.get_value("audio", "sfx_vol")), 0.37), "SFX setting persisted")
	var choice: OptionButton = options._panel.get_child(3).get_child(1)
	choice.selected = 2
	choice.item_selected.emit(2)
	await screenshot("options")
	session.start_new()
	await process_frame
	check(session._screen.visible, "Loader displayed")
	check(is_equal_approx(session._image.size.x, root.get_visible_rect().size.x * 0.55), "Loading image is 55 percent of viewport width")
	await screenshot("loading")
	while session.busy:
		await process_frame
	var game = current_scene
	check(game.in_cutscene, "New game starts at prologue")
	check(game.difficulty == 2, "Difficulty applied to gameplay")
	game.skip_cutscene()
	game.set_process(false)
	for fighter in game.fighters:
		fighter.set_process(false)
	var kael = game.heroes[0]
	kael.hp = 97.0
	kael.pos_x = 540.0
	game.save_checkpoint()
	check(session.has_save(), "Continue checkpoint exists")
	var saved: Dictionary = session.read_save()
	check(saved.get("flow") == "prologue_duel", "Checkpoint retains flow")
	await session.go(session.TITLE)
	check(not current_scene._panel.get_child(1).disabled, "Continue enabled with checkpoint")
	session.continue_game()
	while session.busy:
		await process_frame
	game = current_scene
	game.set_process(false)
	for fighter in game.fighters:
		fighter.set_process(false)
	check(game.flow == "prologue_duel" and not game.in_cutscene, "Continue restores combat phase")
	check(is_equal_approx(game.heroes[0].hp, 97.0), "Continue restores health")
	check(absf(game.heroes[0].pos_x - 540.0) < 5.0, "Continue restores position")
	game.set_paused_state(true)
	await screenshot("pause")
	game.set_paused_state(false)
	# Every character uses the same hit path and both death variants work.
	game.hud.hide()
	var fighter_script = load("res://scripts/fighter.gd")
	var ids := ["hero1", "hero2", "hero3", "hero4", "enemy1", "boss1"]
	for existing in game.fighters:
		existing.hide()
	for i in ids.size():
		var fighter = fighter_script.new()
		fighter.game = game
		fighter.char_id = ids[i]
		fighter.team = 1
		fighter.no_surrender = true
		fighter.pos_x = game.cam_x - 480 + i * 190
		fighter.depth = 0.70
		game.world.add_child(fighter)
		fighter.set_process(false)
		var before: int = game.fx._mix_items.size()
		var health_before: float = fighter.hp
		fighter.take_damage(1.0, game.heroes[0])
		check(is_equal_approx(health_before - fighter.hp, 0.85), "Hard difficulty reduces damage to enemies")
		check(game.fx._mix_items.size() >= before + 13, "Blood on hit: " + ids[i])
		fighter.die(false)
		fighter._anim_t = 1.0
		fighter._animate(0.0)
		fighter._sync(1.0)
		check(fighter._blood_pool.visible and fighter._sprite.visible, "Corpse and pool: " + ids[i])
		var expected: Vector2 = fighter_script.CORPSE_BODY_LENGTHS[ids[i]]
		check(is_equal_approx(fighter._cur_anim_scale, expected.x / expected.y), "Measured corpse scale: " + ids[i])
		fighter.queue_redraw()
	await screenshot("corpses")
	var victim = fighter_script.new()
	victim.game = game
	victim.char_id = "enemy1"
	victim.team = 1
	victim.pos_x = game.cam_x
	victim.depth = 0.35
	game.world.add_child(victim)
	victim.die(true)
	victim._sync(1.0)
	check(victim.gibbed and not victim._sprite.visible and victim._blood_pool.visible, "Shattered body leaves blood instead of duplicate corpse")
	check(game.fx._mix_items.any(func(item): return item["k"] == "gib"), "Body fragments emitted")
	await screenshot("gibs")
	await session.go(session.TITLE)
	# Invalid saves disable Continue instead of crashing scene restoration.
	session.write_save({"version": 999})
	check(not session.has_save(), "Invalid save rejected")
	for path in backups:
		if backups[path] == null:
			if FileAccess.file_exists(path):
				DirAccess.remove_absolute(path)
		else:
			var file := FileAccess.open(path, FileAccess.WRITE)
			file.store_buffer(backups[path])
			file.close()
	print("FLOW_TESTS: ", "PASS" if failures.is_empty() else failures)
	print("TEST_CAPTURE_DIR: ", ProjectSettings.globalize_path("user://"))
	quit(0 if failures.is_empty() else 1)
