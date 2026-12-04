extends SceneTree
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var session = root.get_node("Session")
	var backup: Variant = FileAccess.get_file_as_bytes(session.SAVE_PATH) if FileAccess.file_exists(session.SAVE_PATH) else null
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.skip_cutscene()
	game.set_process(false)
	game._spawn_reinforcement_heroes(true)
	for i in 30:
		var ally = game._make_enemy(700+i%6*60,0.1+(i%5)*0.16,1,true,"ally1")
		ally.configure_blue_soldier(1)
	for i in 35:
		game._make_enemy(1100+i%7*60,0.1+(i%5)*0.16,-1,true,"enemy1")
	for f in game.fighters:
		f.set_process(false)
	var started := Time.get_ticks_usec()
	for iteration in 30:
		game.campaign._crowd_frame = -1
		for f in game.fighters:
			f._target = f._pick_target()
	var milliseconds := float(Time.get_ticks_usec()-started)/1000.0/30.0
	print("ARMY_TARGETING: ",game.fighters.size()," actors, ",snappedf(milliseconds,0.01)," ms per full target-selection pass")
	game.queue_free()
	await process_frame
	await create_timer(0.25).timeout
	if backup == null:
		DirAccess.remove_absolute(session.SAVE_PATH)
	else:
		var file := FileAccess.open(session.SAVE_PATH,FileAccess.WRITE)
		file.store_buffer(backup)
		file.close()
	quit()
