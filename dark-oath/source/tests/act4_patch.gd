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
		root.get_texture().get_image().save_png("user://act4_%s.png" % name)
func run() -> void:
	root.size = Vector2i(1280, 720)
	var session = root.get_node("Session")
	var patch = root.get_node("PatchManager")
	var backup: Variant = FileAccess.get_file_as_bytes(session.SAVE_PATH) if FileAccess.file_exists(session.SAVE_PATH) else null
	var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://../bundle/act4-manifest.json"))
	var pack := "res://../bundle/" + str(manifest["file"])
	check(patch._valid_file(pack, manifest), "Act IV pack matches size and SHA256")
	check(patch._mount_act4(ProjectSettings.globalize_path(pack), manifest["version"]), "Mount Act IV PCK")
	check(patch.act4_content["actors"].size() == 3, "Three Act IV bosses defined")

	# Build a simulated Act III completed save with one fallen hero to test Selene's Gold revival!
	var old = load("res://scenes/main.tscn").instantiate()
	root.add_child(old)
	await process_frame
	old.skip_cutscene()
	old._spawn_reinforcement_heroes(true)
	old.in_cutscene = false
	old.act_one_complete = true
	old.act2_complete = true
	old.act3_complete = true
	old.act = 3
	old.flow = "a3_complete"
	old.gold = 950
	if old.heroes.size() >= 2:
		old.heroes[1].die(false)
	old.save_checkpoint()
	var save: Dictionary = session.read_save()
	old.queue_free()
	await process_frame

	save["enter_act4"] = true
	session.pending_save = save
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	check(game.act == 4 and game.in_cutscene, "Act III save enters Act IV intro with Selene")
	check(game.skill_mode_unlocked, "Act IV keeps K Oath Skill and 7/8 relics unlocked")
	check(game.act_four.witch != null and is_instance_valid(game.act_four.witch), "Blonde Witch Selene NPC spawned")
	check(game.act_four.witch.walk_frames.size() == 4, "Selene has 4 walk frames")
	await capture("intro_witch")
	game.skip_cutscene()

	for chapter in 3:
		check(game.act4_chapter == chapter, "Act IV chapter advances in order")
		for wave in 3:
			if game.in_cutscene:
				game.skip_cutscene()
			check(game.wave == wave + 1 and game.flow == "a4_wave", "Wave begins")
			while game.pending > 0:
				game.act_four.tick(0.5)
			# Let Selene flee/walk a few ticks
			for _k in 6:
				game.act_four.tick(0.1)
			for f in game.fighters:
				f.set_process(false)
			await capture("wave_%d_%d" % [chapter, wave])
			for f in game.fighters.duplicate():
				if f.team == 1 and not f.dead:
					f.die(false)
			game.act_four.tick(0.1)
			if wave == 1:
				check(game.flow == "approach_camp" and not game.war_camp_open, "Checkpoint camp requires contact")
				game.player.pos_x = game.camp_x
				game.player.depth = game.camp_depth
				game.act_four.tick(0.1)
				check(game.war_camp_open, "Touch checkpoint camp opens Witch War Camp")
				if chapter == 0:
					await capture("camp_witch_revive")
					var fallen_before: int = game.act_four.fallen_heroes().size()
					check(fallen_before >= 1, "Fallen hero available for Selene Gold revival")
					var gold_before: int = game.gold
					var fh_idx: int = int(game.act_four.fallen_heroes()[0].hero_index)
					check(game.act_four.revive_hero_with_gold(fh_idx), "Selene revives fallen hero with Gold")
					check(game.gold == gold_before - game.act_four.revive_cost(), "Gold deducted for revival")
					check(game.act_four.fallen_heroes().size() == fallen_before - 1, "Revived hero restored to living")
				game.launch_wave3_war()
		check(game.in_cutscene and game._cut_id == "act4_boss", "Boss intro cutscene triggers")
		game.skip_cutscene()
		var boss = game.boss
		boss.set_process(false)
		check(boss.is_boss and boss.char_id == game.act_four.chapter()["boss_id"], "Correct Act IV boss spawned")
		if chapter == 2:
			# Trigger General Drazk's wide crimson Slash Wave!
			game.act_four._slash_wave_cd = 0.0
			game.act_four.tick(0.05)
		await capture("boss_%d" % chapter)
		boss.iframe = 0.0
		boss.die(false)
		check(game.in_cutscene and game._cut_id == "act4_outro", "Boss victory triggers outro with Selene")
		if chapter == 2:
			await capture("ending_recruit_talk")
		game.skip_cutscene()
		if chapter < 2:
			game.skip_cutscene()
	check(game.act4_complete and game.phase == "epilogue", "Act IV completes all 3 chapters and conscription talk")
	game.queue_free()
	await process_frame
	if backup != null:
		FileAccess.open(session.SAVE_PATH, FileAccess.WRITE).store_buffer(backup)
	else:
		DirAccess.remove_absolute(session.SAVE_PATH)
	print("ACT4_PATCH_TEST ", "PASS" if failures.is_empty() else failures)
	quit(0 if failures.is_empty() else 1)
