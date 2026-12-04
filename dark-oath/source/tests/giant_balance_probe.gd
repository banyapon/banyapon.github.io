extends SceneTree
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	seed(1234)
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
	game.difficulty = 1
	game._enter_stage10()
	game._update_bounds()
	var giant = game.giant
	giant.set_process(false)
	for i in game.heroes.size():
		var h = game.heroes[i]
		h.is_player = false
		h.pos_x = giant.pos_x - 160.0 - i * 60.0
		h.depth = 0.25 + i * 0.15
	var steps := 0
	for step in 10800:
		steps = step
		if giant.dead or game.living_heroes().is_empty():
			break
		if game.in_cutscene:
			game.skip_cutscene()
		game.hitstop = 0.0
		for hero in game.heroes:
			hero.is_player = false
			hero._process(1.0/60.0)
		giant._process(1.0/60.0)
		await process_frame
	print("GIANT_BALANCE: seconds=",steps/60.0," giant_hp=",giant.hp,"/",giant.max_hp," survivors=",game.living_heroes().size())
	for h in game.heroes:
		print(h.display_name," hp=",h.hp," x=",h.pos_x," state=",h.state," player=",h.is_player)
	print("FLOW ", game.flow, " phase=",game.phase," cut=",game.in_cutscene," giant_x=",giant.pos_x," giant_phase=",giant._phase)
	game.paused = true
	game.fx._mix_items.clear()
	game.fx._glow_items.clear()
	game.fx._ground_items.clear()
	await create_timer(1.0).timeout
	game.queue_free()
	await process_frame
	await create_timer(1.0).timeout
	if backup == null:
		DirAccess.remove_absolute(session.SAVE_PATH)
	else:
		var file := FileAccess.open(session.SAVE_PATH,FileAccess.WRITE)
		file.store_buffer(backup)
		file.close()
	quit()
