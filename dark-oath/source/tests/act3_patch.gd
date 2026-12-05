extends SceneTree
var failures: Array[String] = []
func _initialize() -> void:
	call_deferred("run")
func check(value: bool, message: String) -> void:
	if not value:
		failures.append(message)
		push_error(message)
func run() -> void:
	root.size = Vector2i(1280, 720)
	var session = root.get_node("Session")
	var patch = root.get_node("PatchManager")
	var backup: Variant = FileAccess.get_file_as_bytes(session.SAVE_PATH) if FileAccess.file_exists(session.SAVE_PATH) else null
	var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://../bundle/act3-manifest.json"))
	var pack := "res://../bundle/" + str(manifest["file"])
	check(patch._valid_file(pack, manifest), "Act III pack matches size and SHA256")
	check(patch._mount_act3(ProjectSettings.globalize_path(pack), manifest["version"]), "Mount Act III PCK")
	check(patch.act3_content["actors"].size() == 8, "Four soldiers and four bosses")
	var old = load("res://scenes/main.tscn").instantiate()
	root.add_child(old)
	await process_frame
	old.skip_cutscene()
	old._spawn_reinforcement_heroes(true)
	old.in_cutscene = false
	old.set_process(false)
	old.act_one_complete = true
	old.act2_complete = true
	old.flow = "a2_complete"
	old.act = 2
	old.gold = 640
	old.save_checkpoint()
	var save: Dictionary = session.read_save()
	var party: Array = save["actors"].filter(func(a): return a.hero_index >= 0)
	old.queue_free()
	await process_frame
	save["enter_act3"] = true
	save["act2_complete"] = true
	save["flow"] = "a2_complete"
	session.pending_save = save
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	check(game.act == 3 and game.in_cutscene, "Act II completion enters the siege")
	check(game.gold == 640 and game.heroes.size() == party.size(), "Party and gold carry over")
	var script = load("res://scripts/fighter.gd")
	for id in ["gray_sword", "barb_hammer", "barb_axe", "naga_spear"]:
		var fighter = script.new()
		fighter.char_id = id
		fighter.game = game
		fighter.team = 1
		game.world.add_child(fighter)
		fighter.state = script.State.WALK
		fighter._move_mag = 1.0
		fighter._walk_cycle_t = 0.001
		var seen: Array = []
		for step in 4:
			fighter._animate(0.0 if step == 0 else 1.0 / 9.6)
			fighter._sync(1.0)
			seen.append(fighter._sprite.texture)
			if fighter._anim != "walk":
				failures.append(id + " did not walk")
		for a in 4:
			for b in range(a + 1, 4):
				if seen[a] == seen[b]:
					failures.append(id + " repeated a walk frame")
		fighter.queue_free()
	game.skip_cutscene()
	for chapter in 4:
		check(game.act3_chapter == chapter, "Chapter advances in order")
		for wave in 3:
			if game.in_cutscene:
				game.skip_cutscene()
			check(game.wave == wave + 1 and game.flow == "a3_wave", "Wave begins")
			while game.pending > 0:
				game.act_three.tick(0.5)
			var kinds := {}
			for f in game.fighters:
				if f.team == 1:
					kinds[f.char_id] = true
					f.set_process(false)
			check(not kinds.is_empty(), "Wave spawns a mixed host")
			for f in game.fighters.duplicate():
				if f.team == 1 and not f.dead:
					f.die(false)
			game.act_three.tick(0.1)
			if wave == 1:
				check(game.flow == "approach_camp", "Camp requires contact")
				game.player.pos_x = game.camp_x
				game.player.depth = game.camp_depth
				game.act_three.tick(0.1)
				check(game.war_camp_open, "Touch camp opens army management")
				game.launch_wave3_war()
		check(game.in_cutscene and game._cut_id == "act3_boss", "Boss introduction")
		game.skip_cutscene()
		var boss = game.boss
		boss.set_process(false)
		check(boss.is_boss and boss.char_id == game.act_three.chapter()["boss_id"], "Correct siege boss")
		boss._begin_telegraph(game.player)
		check(boss._boss_dur >= 0.7, "Boss gives a readable warning")
		var hp: float = boss.hp
		boss.take_damage(50.0, game.player)
		check(boss.hp < hp, "Boss can be damaged")
		boss.iframe = 0.0
		boss.die(false)
		check(game.in_cutscene and game._cut_id == "act3_outro", "Boss victory continues the siege")
		game.skip_cutscene()
		if chapter < 3:
			game.skip_cutscene()
	check(game.in_cutscene and game._cut_id == "act3_ashfen", "The company returns to Ashfen")
	check(game.flow == "a3_ashfen" and game.villagers.size() == 6, "All six villagers are in the lane")
	var spoke := {}
	for step in game._cut_steps:
		spoke[str(step.get("cid", ""))] = true
	for who in ["nessa", "bram", "mera", "torv", "lira", "edrick"]:
		check(bool(spoke.get("villager_" + who, false)), who + " speaks before the king arrives")
	game.skip_cutscene()
	check(game.in_cutscene and game._cut_id == "act3_malrec", "Malrec walks into Ashfen")
	check(game.act_three.red_king != null, "Malrec is on the road")
	game.skip_cutscene()
	check(game.phase == "play" and not game.act3_complete, "Kael's fall does not end the game")
	var kael = null
	var shattered := 0
	var still_up := 0
	for hero in game.heroes:
		if str(hero.char_id) == "hero1":
			kael = hero
		elif hero.dead and hero.gibbed and not hero._sprite.visible:
			shattered += 1
		elif not hero.dead:
			still_up += 1
	check(kael != null and kael.dead and not kael.gibbed and kael._sprite.visible, "Kael falls and his body remains")
	check(shattered == game.heroes.size() - 1 and still_up == 0, "The other heroes shatter")
	var villagers_dead := 0
	for npc in game.villagers:
		if npc.dead:
			villagers_dead += 1
	check(villagers_dead == 6, "Malrec kills every villager")
	check(game.scripted_doom and game.doom_camera, "The loss is scripted")
	check(game.cam.zoom.x > 1.05, "The camera starts toward Kael")
	check(not game.hud._succession_btn.visible, "No succession after the scripted loss")
	var hostile := 0
	for fighter in game.fighters:
		if fighter.team == 1 and not fighter.dead:
			hostile += 1
	check(hostile == 0 and game.act_three.red_king.attacking, "Malrec cannot be fought")
	var fade = game.act_three.doom_fade
	fade._process(0.6)
	check(game.cam.zoom.x > 1.2 and game.phase == "play", "The camera moves in while Kael is down")
	fade._process(0.9)
	check(game.phase == "play" and fade.veil.color.a > 0.05, "The shadow fades in before the card")
	fade._process(0.9)
	check(game.phase == "epilogue" and game.act3_complete, "The fade ends on To Be Continued")
	check(game.cam.zoom.x > 2.0, "The camera finishes on Kael")
	var card := false
	for child in game.get_children():
		if child.get_script() == load("res://scripts/act_ending.gd"):
			card = true
			check(str(child.heading.text) == "To Be Continued...", "The card keeps the continuation heading")
	check(card, "To Be Continued card is shown")
	check(session.read_save().get("act3_complete", false), "Completion persists")
	check(game.act_three._parallax.size() >= 8, "Castle, towers, walls and banners are placed")
	game.queue_free()
	await process_frame
	if backup != null:
		FileAccess.open(session.SAVE_PATH, FileAccess.WRITE).store_buffer(backup)
	else:
		DirAccess.remove_absolute(session.SAVE_PATH)
	print("ACT3_PATCH_TEST ", "PASS" if failures.is_empty() else failures)
	quit(0 if failures.is_empty() else 1)
