extends SceneTree
var failures: Array[String] = []
func _initialize() -> void:
	call_deferred("run")
func check(value: bool, message: String) -> void:
	if not value:
		failures.append(message)
		push_error(message)
func capture(name: String) -> void:
	if DisplayServer.get_name() != "headless":
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://act2_%s.png" % name)
func run() -> void:
	root.size = Vector2i(1280,720)
	var session = root.get_node("Session")
	var patch = root.get_node("PatchManager")
	var backup: Variant = FileAccess.get_file_as_bytes(session.SAVE_PATH) if FileAccess.file_exists(session.SAVE_PATH) else null
	var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://../bundle/manifest.json"))
	var pack := "res://../bundle/" + str(manifest["file"])
	check(patch._valid_file(pack,manifest),"Pack matches size and SHA256")
	var corrupt := manifest.duplicate()
	corrupt["sha256"] = "invalid"
	check(not patch._valid_file(pack,corrupt),"Corrupted pack rejected")
	check(patch._mount(ProjectSettings.globalize_path(pack),manifest["version"]),"Mount downloadable PCK")
	check(patch.content["actors"].size() == 7,"Four enemies and three bosses")
	var old = load("res://scenes/main.tscn").instantiate()
	root.add_child(old)
	await process_frame
	old.skip_cutscene()
	old._spawn_reinforcement_heroes(true)
	old.in_cutscene = false
	old.act_one_complete = true
	old.flow = "village_return"
	old.gold = 777
	old.save_checkpoint()
	var save: Dictionary = session.read_save()
	check(save.get("act_one_complete",false),"Act I completion is a valid checkpoint")
	FileAccess.open("res://../build/act1-complete-test.json",FileAccess.WRITE).store_string(JSON.stringify(save))
	var party: Array = save["actors"].filter(func(a): return a.hero_index >= 0)
	old.queue_free()
	await process_frame
	save["enter_act2"] = true
	session.pending_save = save
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	check(game.act == 2 and game.in_cutscene,"Act I save enters recap")
	check(game.gold == 777 and game.heroes.size() == party.size(),"Party and gold carry over")
	await capture("recap")
	game.skip_cutscene()
	for chapter in 3:
		check(game.act2_chapter == chapter,"Chapter advances in order")
		for wave in 3:
			if game.in_cutscene:
				game.skip_cutscene()
			check(game.wave == wave+1 and game.flow == "a2_wave","Wave begins")
			while game.pending > 0:
				game.act_two.tick(0.5)
			for f in game.fighters:
				f.set_process(false)
			await capture("wave_%d_%d" % [chapter,wave])
			for f in game.fighters.duplicate():
				if f.team == 1 and not f.dead:
					f.die(false)
			game.act_two.tick(0.1)
			if wave == 1:
				check(game.flow == "approach_camp" and not game.war_camp_open,"Camp requires contact")
				game.player.pos_x = game.camp_x
				game.player.depth = game.camp_depth
				game.act_two.tick(0.1)
				check(game.war_camp_open,"Touch camp opens army management")
				check(game.recruit_blue_soldier(2),"Camp recruits existing lancer")
				await capture("camp")
				game.launch_wave3_war()
		check(game.in_cutscene and game._cut_id == "act2_boss","Boss introduction")
		game.skip_cutscene()
		var boss = game.boss
		boss.set_process(false)
		check(boss.is_boss and boss.char_id == game.act_two.chapter()["boss_id"],"Correct new boss")
		game.save_checkpoint()
		var saved: Dictionary = session.read_save()
		check(saved.get("act",0) == 2 and saved["flow"] == "a2_boss","DLC actors serialize")
		if chapter == 0:
			session.pending_save = saved
			var resumed = load("res://scenes/main.tscn").instantiate()
			root.add_child(resumed)
			resumed.set_process(false)
			check(resumed.act == 2 and resumed.boss.char_id == boss.char_id and resumed.boss.hp == boss.hp,"Resume restores DLC boss and party")
			resumed.queue_free()
			await process_frame
			game.cam.make_current()
		boss._begin_telegraph(game.player)
		check(boss._boss_dur >= 0.7,"Boss gives readable warning")
		var hp: float = boss.hp
		boss.take_damage(50.0,game.player)
		check(boss.hp < hp,"Boss can be damaged")
		await capture("boss_%d" % chapter)
		boss.iframe = 0.0
		boss.die(false)
		check(game.in_cutscene and game._cut_id == "act2_outro","Boss victory continues story")
		game.skip_cutscene()
		if chapter < 2:
			game.skip_cutscene()
	check(game.act2_complete and game.phase == "epilogue","Act II completes all chapters")
	check(session.read_save().get("act2_complete",false),"Completion persists")
	await capture("ending")
	game.queue_free()
	await process_frame
	if backup != null:
		FileAccess.open(session.SAVE_PATH,FileAccess.WRITE).store_buffer(backup)
	else:
		DirAccess.remove_absolute(session.SAVE_PATH)
	print("ACT2_PATCH_TEST ", "PASS" if failures.is_empty() else failures)
	quit(0 if failures.is_empty() else 1)
