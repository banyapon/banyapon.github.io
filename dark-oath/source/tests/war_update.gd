extends SceneTree
var game: Node
var failures: Array[String] = []
var save_backup: Variant
var save_path: String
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
	root.size = Vector2i(1280, 720)
	var session = root.get_node("Session")
	save_path = session.SAVE_PATH
	save_backup = FileAccess.get_file_as_bytes(save_path) if FileAccess.file_exists(save_path) else null
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.skip_cutscene()
	game.set_process(false)
	game._update_bounds()
	game._sync_camera(Vector2.ZERO)
	for fighter in game.fighters:
		fighter.set_process(false)
	var kael = game.heroes[0]
	var companion = game._make_hero("hero2", 1, 600, 0.5, false)
	companion.set_process(false)
	kael.die(true)
	check(not kael.gibbed and kael.can_revive(), "Kael never shatters even on forced shatter")
	check(not game.in_cutscene, "Temporary lead change does not start succession")
	check(game.revive_hero(kael), "Kael can be revived")
	kael.die()
	game.carry_on_without_kael()
	check(game.in_cutscene and game._cut_id == "succession", "Explicit abandonment starts succession")
	check(not kael.can_revive() and not kael.gibbed, "Abandonment ends revival without shattering Kael")
	game.skip_cutscene()
	game._prepare_war_camp()
	game.player.pos_x = game.camp_x
	game.player.depth = game.camp_depth
	game._tick_camp_approach()
	game.gold = 5000
	check(game.recruited_army.size() == 5, "Five soldiers ready at camp")
	check(game.upgrade_army_soldier() and game.recruited_army[0] == 2, "Upgrade starting soldier")
	check(game.camp_recruit_budget() == 1350, "Early funding buys fifteen Levy")
	var funded_gold: int = game.gold
	game._claim_camp_funding()
	check(game.gold == funded_gold, "Cannot claim same camp round twice")
	for i in 25:
		check(game.recruit_blue_soldier(1), "Recruit within thirty cap from early game")
	var gold_at_cap: int = game.gold
	check(not game.recruit_blue_soldier(1) and game.gold == gold_at_cap, "No charge when full")
	game.stage = 4
	check(game.camp_recruit_budget() == 1800, "Middle funding buys twenty Levy")
	game.stage = 7
	check(game.camp_recruit_budget() == 2250, "Late funding buys twenty-five Levy")
	game.stage = 9
	check(game.camp_recruit_budget() == 2700, "Final funding buys thirty Levy")
	game._claim_camp_funding()
	check(game.gold == gold_at_cap + 2700, "New round supplies its recruitment budget")
	game.save_checkpoint()
	check(game.recruited_army.size() == 30, "Thirty actual soldiers")
	check(not game.recruit_blue_soldier(1), "Reject 31st soldier")
	check(session.read_save().get("recruited_army", []).size() == 30, "Camp purchases saved")
	await capture("camp")
	var camp_save: Dictionary = session.read_save()
	var restored = load("res://scenes/main.tscn").instantiate()
	session.pending_save = camp_save
	root.add_child(restored)
	check(restored.war_camp_open and restored.paused and restored.recruited_army.size() == 30, "Restore paused camp and purchased troops")
	check(restored.heroes[0].oath_abandoned, "Restore Kael decision")
	var saved_gold: int = restored.gold
	restored._claim_camp_funding()
	check(restored.gold == saved_gold and saved_gold == game.gold, "Reload cannot duplicate recruitment funds")
	restored.queue_free()
	await process_frame
	game.cam.make_current()

	game.launch_wave3_war()
	var troop_count := 0
	for fighter in game.fighters:
		fighter.set_process(false)
		if fighter.is_conscript and fighter.team == 0:
			troop_count += 1
	check(troop_count == 30, "Thirty soldiers actually deploy")
	game.stage = 3
	game._begin_stage3_dragon_boss()
	var dragon = game.bone_dragon
	check(dragon._fire_frames.size() == 25, "All 25 fire frames loaded with mask")
	dragon._spawn_fire_puff(dragon.heads[0])
	dragon._fire_puffs[0]["age"] = 0.35
	dragon._fire_puffs[0]["pos"] = Vector2(game.cam_x, 400)
	dragon._fire_puffs[0]["r"] = 65.0
	dragon.set_process(false)
	dragon.queue_redraw()
	await capture("fire")
	for head in dragon.heads:
		head.take_damage(10000, companion)
	check(game.stage == 3 and game.in_cutscene and game._cut_id == "dragon_victory", "Dragon victory precedes next stage")
	game.hud.finish_cutscene_typing()
	await capture("dragon_victory")
	game.skip_cutscene()
	check(game.stage == 4 and game._cut_id == "s4_intro", "Victory advances to stage 4")
	for id in ["skel1", "ally1", "boss5"]:
		var f = game.FighterScript.new()
		f.game = game
		f.char_id = id
		game.world.add_child(f)
		f.set_process(false)
		f.state = game.FighterScript.State.WALK
		for i in 4:
			f._walk_cycle_t = i
			f._animate(0)
			check(f._anim == "walk" and f._sprite.texture == f._frames["walk"][i]["tex"], id + " full alternating cycle")
		for frame in f._frames["walk"]:
			var bounds: Rect2i = frame["bounds"]
			check(absf(float(bounds.end.y) - 320.0) < 2.0, id + " planted walk feet")
		f.queue_free()
	game.queue_free()
	await process_frame
	await process_frame
	await create_timer(0.25).timeout
	if save_backup == null:
		DirAccess.remove_absolute(save_path)
	else:
		var file := FileAccess.open(save_path, FileAccess.WRITE)
		file.store_buffer(save_backup)
		file.close()
	print("WAR_UPDATE_TESTS: ", "PASS" if failures.is_empty() else failures)
	print("CAPTURE_DIR: ", ProjectSettings.globalize_path("user://"))
	quit(0 if failures.is_empty() else 1)
