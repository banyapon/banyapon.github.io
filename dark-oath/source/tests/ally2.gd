extends SceneTree
var failures: Array[String] = []
func _initialize() -> void:
	call_deferred("run")
func check(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)
		push_error(message)
func run() -> void:
	var session = root.get_node("Session")
	var backup: Variant = FileAccess.get_file_as_bytes(session.SAVE_PATH) if FileAccess.file_exists(session.SAVE_PATH) else null
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.skip_cutscene()
	game.set_process(false)
	game.stage = 2
	game.wave = 2
	game._prepare_war_camp()
	game.player.pos_x = game.camp_x
	game.player.depth = game.camp_depth
	game._tick_camp_approach()
	game.gold = 1000
	check(game.recruit_blue_soldier(2), "Recruit tier 2")
	check(game.gold == 840, "Tier 2 costs 160 gold")
	game.launch_wave3_war()
	var lancer: Node = null
	for f in game.fighters:
		f.set_process(false)
		if f.is_conscript and f.unit_level == 2:
			lancer = f
	check(lancer != null, "Purchased lancer deployed")
	if lancer != null:
		check(lancer.char_id == "ally2" and lancer.kind == "spear" and lancer.reach == 210.0, "Tier 2 uses female spear fighter")
		lancer.state = game.FighterScript.State.WALK
		for frame in 4:
			lancer._walk_cycle_t = frame
			lancer._animate(0)
			check(lancer._sprite.texture == lancer._frames["walk"][frame]["tex"], "Four ordered walk frames")
		game.save_checkpoint()
		session.pending_save = session.read_save()
		var restored = load("res://scenes/main.tscn").instantiate()
		root.add_child(restored)
		var found := false
		for f in restored.fighters:
			f.set_process(false)
			if f.char_id == "ally2":
				found = true
				check(f.is_conscript and f.unit_level == 2 and f.kind == "spear" and f.reach == 210.0 and f.max_hp == 148.0, "Save restores lancer identity, weapon and rank")
		check(found, "Lancer survives checkpoint validation")
		restored.queue_free()
		lancer.die(false)
		lancer._animate(3.0)
		check(not lancer.gibbed and lancer._sprite.texture == lancer._frames["death"][3]["tex"], "Death ends on full corpse")
	game.queue_free()
	await process_frame
	await process_frame
	await create_timer(0.25).timeout
	if backup == null:
		DirAccess.remove_absolute(session.SAVE_PATH)
	else:
		var file := FileAccess.open(session.SAVE_PATH, FileAccess.WRITE)
		file.store_buffer(backup)
		file.close()
	print("ALLY2: ", "PASS" if failures.is_empty() else failures)
	quit(0 if failures.is_empty() else 1)
