extends SceneTree
var errors: Array[String] = []
func _initialize() -> void:
	call_deferred("run")
func check(ok: bool, label: String) -> void:
	if not ok:
		errors.append(label)
		push_error(label)
func capture(label: String) -> void:
	if DisplayServer.get_name() != "headless":
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://campaign_%s.png" % label)
func run() -> void:
	root.size = Vector2i(1280,720)
	var session = root.get_node("Session")
	var backup: Variant = FileAccess.get_file_as_bytes(session.SAVE_PATH) if FileAccess.file_exists(session.SAVE_PATH) else null
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.skip_cutscene()
	game._spawn_reinforcement_heroes(true)
	game.set_process(false)
	for f in game.fighters:
		f.set_process(false)
	check(InputMap.action_get_events("pause").any(func(e): return e is InputEventJoypadButton and e.button_index == JOY_BUTTON_START), "Start mapped to pause")
	check(InputMap.action_get_events("switch_hero_prev").any(func(e): return e is InputEventJoypadButton and e.button_index == JOY_BUTTON_LEFT_SHOULDER), "L shoulder cycles backward")
	check(InputMap.action_get_events("switch_hero").any(func(e): return e is InputEventJoypadButton and e.button_index == JOY_BUTTON_RIGHT_SHOULDER), "R shoulder cycles forward")
	var trigger := InputEventJoypadMotion.new()
	trigger.axis = JOY_AXIS_TRIGGER_RIGHT
	trigger.axis_value = 1.0
	game.campaign._unhandled_input(trigger)
	check(game.heal_target == game.heroes[1], "R2 selects next healing recipient")
	var mouse := InputEventMouseButton.new()
	mouse.pressed = true
	mouse.button_index = MOUSE_BUTTON_LEFT
	game.campaign._unhandled_input(mouse)
	check(game.attack_queued, "Left mouse queues attack")
	game.attack_queued = false
	mouse.button_index = MOUSE_BUTTON_RIGHT
	var lead = game.player
	game.campaign._unhandled_input(mouse)
	check(game.player != lead, "Right mouse switches hero")
	game._set_player(lead)
	game._enter_stage9()
	game.player.pos_x = game.villagers[0].pos_x
	game._tick_village()
	check(game.in_cutscene and game.village_quest and game._cut_id == "village_talk", "Walking near elder starts quest")
	game.skip_cutscene()
	game.save_checkpoint()
	game.cam_x = game.player.pos_x + 200
	game._sync_camera(Vector2.ZERO)
	for i in game.heroes.size():
		game.heroes[i].pos_x = game.player.pos_x + i*95
		game.heroes[i]._sync(1)
	await capture("village")
	var data: Dictionary = session.read_save()
	check(data.get("village_quest",false) and data.get("flow") == "village", "Village quest survives save validation")
	session.pending_save = data
	var restored = load("res://scenes/main.tscn").instantiate()
	root.add_child(restored)
	check(restored.village_quest and restored.villagers.size() == 6, "Restore village and all NPCs")
	restored.queue_free()
	await process_frame
	game.player.pos_x = game.VILLAGE_RIGHT - 50
	game._tick_village()
	check(game._cut_id == "s9_pre" and game.in_cutscene, "East gate starts next story")
	game.skip_cutscene()
	game.in_cutscene = false
	game.flow = "marching"
	var first = game.heroes[0]
	first.dead = true
	var line: Dictionary = game.campaign.resolve_dialogue({"cid":"hero1","speaker":"KAEL","chapter":"TEST","text":"My memory"})
	check(line.cid != "hero1" and not line.speaker.contains("KAEL"), "Fallen hero never speaks")
	first.dead = false
	first.hp = first.max_hp*0.3
	var potion = game.campaign.spawn_potion(first.pos_x,first.depth)
	check(potion.collect(first), "Hero can collect potion")
	check(is_equal_approx(first.hp,first.max_hp*0.55), "Pickup heals exactly 25 percent")
	check(not potion.collect(first), "Pickup cannot heal twice")
	game.heal_target = game.heroes[1]
	game.heroes[1].hp = game.heroes[1].max_hp*0.1
	game.gold = 100
	check(game.use_potion("hp",0.25,25), "Selected party member can heal")
	check(is_equal_approx(game.heroes[1].hp,game.heroes[1].max_hp*0.35) and game.gold == 75, "Heal selection respects target and price")
	game.stage = 2
	game.wave = 2
	game.stage_limit = game.STAGE2_END
	game.player.pos_x = 7000
	game.cam_x = 7000
	game._prepare_war_camp()
	var camp_x: float = game.camp_x
	game.cam_x += 80
	game._tick_camp_approach()
	check(game.camp_x == camp_x and not game.war_camp_open, "Camp stays fixed in world until reached")
	game.player.pos_x = game.camp_x
	game.player.depth = game.camp_depth
	game._tick_camp_approach()
	check(game.recruited_army.size() == 12, "First muster supplies twelve soldiers")
	await capture("camp")
	var expected: int = game.campaign.enemy_strength()
	check(expected >= 16 and expected <= 20, "Enemy army matches party plus troops")
	game.campaign._slot_choice.select(0)
	game.campaign.reorder_party()
	check(game.heroes[1] == first and first.hero_index == 1, "Party slots can reorder")
	game.campaign.refresh_party_controls()
	game.campaign._reserve_choice.select(game.campaign._reserves.size()-1)
	game.campaign.swap_reserve()
	check(game.heroes.size() == 4 and game.heroes[0].is_promoted and game.recruited_army.size() == 11, "Army soldier swaps into four-slot party")
	game.launch_wave3_war()
	check(game.pending >= game.campaign.allied_strength(), "Next wave matches deployed army")
	var actor = game.heroes[0]
	actor.pos_x = 6000
	actor.depth = 0.5
	game.campaign.add_obstacle(Vector2(6000,game.depth_to_y(0.5)),Vector2(30,20))
	game.campaign.resolve_obstacles(actor)
	check(not game.campaign.obstacles.back().has_point(Vector2(actor.pos_x,game.depth_to_y(actor.depth))), "Solid scenery prevents base overlap")
	var enemy = game._make_enemy(6200,0.5,-1,true,"enemy5")
	enemy.set_process(false)
	enemy._sync(1)
	check(enemy._sprite.scale.x > 0, "Left-facing source art normalized for enemy5")
	enemy.arrival_height = 300
	var hp: float = enemy.hp
	enemy.take_damage(10,actor)
	check(enemy.hp == hp, "Airborne arrivals do not take ground hits")
	enemy.arrival_height = 0
	enemy.die(false)
	enemy._animate(3)
	enemy._sync(1)
	check(enemy._cur_anim_scale <= 1.08, "Corpse never inflates to nearly double size")
	game._begin_stage3_dragon_boss()
	var dragon = game.bone_dragon
	dragon.on_all_heads_destroyed()
	check(not dragon.visible and not dragon.is_processing(), "Dead dragon hidden and stopped")
	game._clear_bone_dragon()
	check(game.bone_dragon == null, "Dragon nodes removed at transition")
	game.in_cutscene = false
	game.phase = "play"
	actor.die(true)
	check(actor.pending_death and not actor.dead and game.campaign.cinematic_active(), "Permanent death pauses before shatter")
	game.campaign._death_end = Time.get_ticks_msec()+400
	game.campaign._process(0.016)
	check(actor.dead and actor.gibbed, "Slow motion commits permanent death")
	game.campaign._death_end = Time.get_ticks_msec()-1
	game.campaign._process(0.016)
	check(is_equal_approx(Engine.time_scale,1.0), "Time scale restored after cinematic")
	check(game.fighters.filter(func(f): return f.hero_index >= 0).size() <= 4, "Permanent succession preserves four party slots")
	game.queue_free()
	await process_frame
	await process_frame
	await create_timer(0.25).timeout
	if backup == null:
		DirAccess.remove_absolute(session.SAVE_PATH)
	else:
		var file := FileAccess.open(session.SAVE_PATH,FileAccess.WRITE)
		file.store_buffer(backup)
		file.close()
	print("CAMPAIGN_UPDATE: ", "PASS" if errors.is_empty() else errors)
	quit(0 if errors.is_empty() else 1)
