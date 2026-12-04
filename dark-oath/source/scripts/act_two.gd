extends RefCounted
var game: Node
var _scenery_nodes: Array[Node2D] = []
var _tree_tint_entries: Array[Dictionary] = []

func setup(entering: bool) -> void:
	game.act = 2
	game.stage = 11 + game.act2_chapter
	game.stage_limit = 4800.0
	game.act_one_complete = true
	game.skill_mode_unlocked = true
	game.campaign.obstacles.clear()
	for npc in game.villagers:
		if is_instance_valid(npc):
			npc.queue_free()
	game.villagers.clear()
	# The new map replaces Act I scenery with Act II parallax forest while keeping combat and party intact.
	for child in game.world.get_children():
		if child is Node2D and child.get_script() == null and child != game._camp_sprite:
			child.hide()
	for child in game.fg_layer.get_children():
		if child is Node2D:
			child.hide()
	game.fg_layer.show()
	_setup_parallax_scenery()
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

func _load_env_tex(path: String, with_mipmaps: bool = false) -> Texture2D:
	if not FileAccess.file_exists(path):
		return null
	var img := Image.new()
	if img.load_png_from_buffer(FileAccess.get_file_as_bytes(path)) != OK:
		return null
	if with_mipmaps:
		img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

func _setup_parallax_scenery() -> void:
	for n in _scenery_nodes:
		if is_instance_valid(n):
			n.queue_free()
	_scenery_nodes.clear()
	_tree_tint_entries.clear()

	var sky_tex := _load_env_tex("res://dlc/act2/env/sky_cursed_tile.png", false)
	var moon_tex := _load_env_tex("res://dlc/act2/env/cursed_moon.png", false)
	var dirt_tex := _load_env_tex("res://dlc/act2/env/ground_cursed_tile.png", true)
	if game.bg_mat:
		if sky_tex:
			game.bg_mat.set_shader_parameter("sky_tex", sky_tex)
		if moon_tex:
			game.bg_mat.set_shader_parameter("moon_tex", moon_tex)
		if dirt_tex:
			game.bg_mat.set_shader_parameter("dirt_tex", dirt_tex)
		game.bg_mat.set_shader_parameter("cloister", 0.0)
		game.bg_mat.set_shader_parameter("foundry", 0.0)
		game.bg_mat.set_shader_parameter("spire", 0.0)
		game.bg_mat.set_shader_parameter("mint", 0.0)
		game.bg_mat.set_shader_parameter("village", 0.0)

	var t1 := _load_env_tex("res://dlc/act2/env/tree_1.png", true)
	var t2 := _load_env_tex("res://dlc/act2/env/tree_2.png", true)
	var t3 := _load_env_tex("res://dlc/act2/env/tree_3.png", true)
	var tree_defs: Array[Dictionary] = []
	if t1:
		tree_defs.append({"tex": t1, "off": Vector2(0.0, -210.0)})
	if t2:
		tree_defs.append({"tex": t2, "off": Vector2(6.0, -230.0)})
	if t3:
		tree_defs.append({"tex": t3, "off": Vector2(0.0, -214.0)})
	if tree_defs.is_empty():
		return

	var rng := RandomNumberGenerator.new()
	rng.seed = 92741
	var max_x: float = float(game.stage_limit) + 260.0

	# Band 1: Far cursed-forest treeline along the horizon (matches Act I parallax band 1)
	var x := -160.0
	while x < max_x:
		var def: Dictionary = tree_defs[rng.randi() % tree_defs.size()]
		var sc := rng.randf_range(0.52, 0.72)
		var flip := -1.0 if rng.randf() < 0.5 else 1.0
		var y: float = float(game.play_top) - rng.randf_range(12.0, 36.0)
		var shade := rng.randf_range(0.46, 0.62)
		_spawn_cursed_tree(game.world, def, Vector2(x, y), sc, flip, Color(shade * 0.90, shade * 1.02, shade * 0.96, 0.95), -1, true)
		x += rng.randf_range(190.0, 320.0)

	# Band 2: Roadside cursed trees (y-sorted with characters, matches Act I band 2)
	x = 180.0
	while x < float(game.stage_limit) - 120.0:
		var def: Dictionary = tree_defs[rng.randi() % tree_defs.size()]
		var sc := rng.randf_range(0.72, 0.92)
		var flip := -1.0 if rng.randf() < 0.5 else 1.0
		var d := rng.randf_range(0.01, 0.11)
		var y: float = float(game.depth_to_y(d))
		var shade := rng.randf_range(0.80, 0.95)
		_spawn_cursed_tree(game.world, def, Vector2(x, y), sc, flip, Color(shade * 0.95, shade * 1.02, shade * 0.97, 1.0), 0, true)
		x += rng.randf_range(330.0, 520.0)

	# Band 3: Subtle bottom-edge foreground canopy silhouettes (matches Act I band 3)
	x = 840.0
	while x < float(game.stage_limit) - 220.0:
		var def: Dictionary = tree_defs[rng.randi() % tree_defs.size()]
		var sc := rng.randf_range(0.82, 0.98)
		var flip := -1.0 if rng.randf() < 0.5 else 1.0
		var y: float = float(game.play_bottom) + rng.randf_range(155.0, 190.0)
		_spawn_cursed_tree(game.fg_layer, def, Vector2(x, y), sc, flip, Color(0.10, 0.15, 0.14, 0.44), 0, false)
		x += rng.randf_range(760.0, 1080.0)

func _spawn_cursed_tree(parent: Node, def: Dictionary, pos: Vector2, sc: float, flip: float, base_tint: Color, z_idx: int, cast_shadow: bool) -> void:
	var holder := Node2D.new()
	holder.position = pos
	holder.z_index = z_idx
	if cast_shadow:
		var sh := Polygon2D.new()
		var pts := PackedVector2Array()
		var rx := 64.0 * sc
		var ry := 16.0 * sc
		for i in 14:
			var a := TAU * float(i) / 14.0
			pts.append(Vector2(cos(a) * rx, 4.0 + sin(a) * ry))
		sh.polygon = pts
		sh.color = Color(0.02, 0.015, 0.03, 0.42)
		holder.add_child(sh)
	var spr := Sprite2D.new()
	spr.centered = true
	spr.texture = def["tex"]
	spr.offset = def["off"]
	spr.scale = Vector2(flip * sc, sc)
	spr.modulate = base_tint
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	holder.add_child(spr)
	parent.add_child(holder)
	_scenery_nodes.append(holder)
	_tree_tint_entries.append({"spr": spr, "base": base_tint})

func chapter() -> Dictionary:
	return PatchManager.content["chapters"][clampi(game.act2_chapter, 0, 2)]

func apply_look() -> void:
	var chap_tint := Color(str(chapter().get("tint", "ffffff")))
	if game.bg:
		game.bg.modulate = chap_tint
	var soft_tint := Color.WHITE.lerp(chap_tint, 0.55)
	for entry in _tree_tint_entries:
		var spr: Sprite2D = entry["spr"]
		if is_instance_valid(spr):
			var b: Color = entry["base"]
			spr.modulate = Color(b.r * soft_tint.r, b.g * soft_tint.g, b.b * soft_tint.b, b.a)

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
