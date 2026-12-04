extends RefCounted
var game: Node
var terrain: TextureRect

func setup(entering: bool) -> void:
	game.act = 2
	game.stage = 11 + game.act2_chapter
	game.stage_limit = 4800.0
	game.act_one_complete = true
	game.fg_layer.hide()
	game.campaign.obstacles.clear()
	for npc in game.villagers:
		if is_instance_valid(npc):
			npc.queue_free()
	game.villagers.clear()
	# The new map replaces Act I scenery, but keeps the same combat world and party.
	for child in game.world.get_children():
		if child is Node2D and child.get_script() == null and child != game._camp_sprite:
			child.hide()
	terrain = TextureRect.new()
	terrain.texture = PatchManager.texture("res://dlc/act2/forest.png")
	terrain.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	terrain.stretch_mode = TextureRect.STRETCH_SCALE
	terrain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	game.bg.add_child(terrain)
	terrain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	apply_look()
	if entering:
		clean_enemies()
		place_party()
		game.wave = 0
		game.boss_started = false
		game.boss = null
		game.flow = "a2_ready"
		game.save_checkpoint()
		cutscene("intro")
	elif game.act2_complete:
		finish()
	elif game.flow == "a2_ready":
		cutscene("intro")
	elif game.flow == "a2_after":
		cutscene("outro")

func chapter() -> Dictionary:
	return PatchManager.content["chapters"][clampi(game.act2_chapter, 0, 2)]

func apply_look() -> void:
	terrain.modulate = Color(str(chapter().get("tint", "ffffff")))

func clean_enemies() -> void:
	for f in game.fighters.duplicate():
		if is_instance_valid(f) and f.team != 0:
			game.fighters.erase(f)
			f.queue_free()
	game.boss = null
	game.boss_warn = null

func place_party() -> void:
	var i := 0
	for f in game.fighters:
		if f.team == 0:
			f.pos_x = 680.0 - (i % 7) * 50.0
			f.depth = 0.35 + (i % 4) * 0.12
			f.facing = 1.0
			i += 1
	game.cam_x = 720.0
	game._update_bounds()
	game._sync_camera(Vector2.ZERO)

func cutscene(which: String) -> void:
	game.banner("")
	game.in_cutscene = true
	game._cut_id = "act2_" + which
	game._cut_cam_x = game.cam_x
	game._cut_steps.clear()
	var lines: Array = chapter()[which]
	for i in lines.size():
		game._cut_steps.append({"chapter": "ACT II - " + str(chapter()["name"]), "speaker":"THE COMPANY", "cid":"hero%d" % (i % 4 + 1), "party_line":true, "text":str(lines[i]), "color":Color(0.6,0.86,0.7)})
	game._cut_step = -1
	game._advance_to_next_cut_step()

func finish_cutscene(which: String) -> void:
	if which == "act2_intro":
		begin_wave()
	elif which == "act2_boss":
		spawn_boss()
	elif which == "act2_outro":
		if game.act2_chapter == 2:
			finish()
		else:
			game.act2_chapter += 1
			game.stage = 11 + game.act2_chapter
			game.wave = 0
			game.boss_started = false
			clean_enemies()
			place_party()
			apply_look()
			game.flow = "a2_ready"
			game.save_checkpoint()
			cutscene("intro")

func begin_wave(from_camp := false) -> void:
	if game.wave == 2 and not from_camp:
		game._prepare_war_camp()
		return
	game.wave += 1
	game.pending = game.campaign.enemy_strength(8 + game.act2_chapter * 2)
	game.spawn_timer = 0.4
	game.flow = "a2_wave"
	game.banner("ACT II - %s - WAVE %d/3" % [chapter()["name"], game.wave])
	game.save_checkpoint()

func tick(delta: float) -> void:
	match game.flow:
		"approach_camp": game._tick_camp_approach()
		"a2_wave":
			game.spawn_timer -= delta
			if game.pending > 0 and game.spawn_timer <= 0.0:
				var enemies: Array = chapter()["enemies"]
				var cid: String = str(enemies[randi() % enemies.size()])
				var side := -1.0 if randf() < 0.2 else 1.0
				var x := clampf(game.cam_x + side * 590.0, 40.0, game.stage_limit - 40.0)
				game._make_enemy(x, randf_range(0.18,0.85), -side, true, cid)
				game.pending -= 1
				game.spawn_timer = 0.38
			if game.pending == 0 and game.enemy_count() == 0:
				if game.wave == 3:
					cutscene("boss")
				else:
					begin_wave()

func spawn_boss() -> void:
	game.flow = "a2_boss"
	game.boss_started = true
	var cid: String = chapter()["boss_id"]
	var b = game._make_enemy(clampf(game.cam_x + 430.0, 400.0, game.stage_limit - 80.0), 0.54, -1.0, true, cid)
	b.is_boss = true
	var strength: int = game.fighters.filter(func(f): return is_instance_valid(f) and f.team == 0 and not f.dead).size()
	b.max_hp *= (1.0 + minf(strength, 34) * 0.045) * [0.85,1.0,1.15][game.difficulty]
	b.hp = b.max_hp
	b.dmg *= [0.8,1.0,1.15][game.difficulty]
	game.boss = b
	game.banner(str(b.display_name).to_upper() + " - WATCH THE ATTACK WARNING")
	game.save_checkpoint()

func boss_dead() -> void:
	game.flow = "a2_after"
	game.boss_warn = null
	game.gold += 180 + game.act2_chapter * 60
	game.save_checkpoint()
	cutscene("outro")

func finish() -> void:
	game.act2_complete = true
	game.flow = "a2_complete"
	game.in_cutscene = false
	game.save_checkpoint()
	game.phase = "epilogue"
	var ending := preload("res://scripts/act_ending.gd").new()
	ending.game = game
	ending.subtitle_text = "THE CURSED FOREST - COMPLETE"
	game.add_child(ending)
