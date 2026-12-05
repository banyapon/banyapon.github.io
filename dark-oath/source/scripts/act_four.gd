extends RefCounted
## Act IV runner: The Reclamation. Content lives in the Act IV PCK (res://dlc/act4/).
var game: Node
var _scenery_nodes: Array[Node2D] = []
var _parallax: Array[Dictionary] = []
var _tint_entries: Array[Dictionary] = []
var witch: WitchNPC = null
var _slash_wave_cd := 3.2
var _witch_hunt_cd := 2.4
var _witch_warn_cd := 0.0
const WITCH_REVIVE_COST := 200

func setup(entering: bool) -> void:
	game.act = 4
	game.stage = 18 + game.act4_chapter
	game.stage_limit = 5000.0
	game.act_one_complete = true
	game.act2_complete = true
	game.act3_complete = true
	game.skill_mode_unlocked = true
	game.scripted_doom = false
	game.doom_camera = false
	if game.cam:
		game.cam.zoom = Vector2.ONE
	game.campaign.obstacles.clear()
	for npc in game.villagers:
		if is_instance_valid(npc):
			npc.queue_free()
	game.villagers.clear()
	for child in game.world.get_children():
		if child is Node2D and child.get_script() == null and child != game._camp_sprite:
			child.hide()
	for child in game.fg_layer.get_children():
		if child is Node2D:
			child.hide()
	game.fg_layer.show()
	_setup_parallax_scenery()
	_ensure_witch()
	_ensure_living_leader()
	apply_look()
	scroll()
	if entering:
		clean_enemies()
		place_party()
		_place_witch_near_party()
		game.wave = 0
		game.boss_started = false
		game.boss = null
		game.flow = "a4_ready"
		game.save_checkpoint()
		cutscene("intro")
	elif game.act4_complete:
		finish()
	elif game.flow == "a4_ready":
		_place_witch_near_party()
		cutscene("intro")
	elif game.flow == "a4_after":
		_place_witch_near_party()
		cutscene("outro")
	else:
		_place_witch_near_party()

func _ensure_living_leader() -> void:
	# Coming out of Act III's scripted doom, Selene pulls Kael back to consciousness.
	# Fallen companions remain fallen so the player can revive them with Gold at Selene's camp.
	if game.living_heroes().is_empty():
		var leader: Node = null
		for h in game.heroes:
			if is_instance_valid(h) and str(h.char_id) == "hero1":
				leader = h
				break
		if leader == null and not game.heroes.is_empty():
			leader = game.heroes[0]
		if leader != null and is_instance_valid(leader):
			_restore_hero_node(leader)
			game._set_player(leader)
			if game.hud:
				game.hud.bind_heroes()

func _restore_hero_node(hero: Node) -> void:
	hero.dead = false
	hero.pending_death = false
	hero.gibbed = false
	hero.oath_abandoned = false
	hero.revive_remaining = 0.0
	hero.hp = hero.max_hp
	hero.meter = maxf(float(hero.meter), 40.0)
	hero.state = 0
	hero.iframe = 1.0
	if hero._sprite:
		hero._sprite.visible = true
		hero._sprite.rotation = 0.0
		hero._sprite.position = Vector2.ZERO
		hero._sprite.modulate = Color.WHITE
	if is_instance_valid(game.player) and hero != game.player:
		hero.pos_x = clampf(float(game.player.pos_x) - 65.0, 120.0, float(game.stage_limit) - 120.0)
		hero.depth = clampf(float(game.player.depth) + randf_range(-0.1, 0.1), 0.18, 0.82)
	hero.facing = 1.0
	hero._sync(1.0)

func revive_cost() -> int:
	return int(PatchManager.act4_content.get("witch_revive_cost", WITCH_REVIVE_COST))

func fallen_heroes() -> Array:
	var list: Array = []
	for h in game.heroes:
		if is_instance_valid(h) and h.dead:
			list.append(h)
	return list

func revive_hero_with_gold(hero_index: int) -> bool:
	var cost := revive_cost()
	if int(game.gold) < cost:
		return false
	for h in game.heroes:
		if is_instance_valid(h) and int(h.hero_index) == hero_index and h.dead:
			game.gold -= cost
			_restore_hero_node(h)
			if game.sfx:
				game.sfx.play("heal")
			if game.fx:
				game.fx.text(h.position + Vector2(0, -110), "REVIVED BY SELENE!", Color(0.96, 0.86, 0.45))
			game.banner("SELENE REVIVED %s FOR %dG!" % [str(h.display_name).to_upper(), cost])
			if game.hud:
				game.hud.bind_heroes()
			if game.campaign:
				game.campaign.refresh_party_controls()
			game.save_checkpoint()
			return true
	return false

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
	_parallax.clear()
	_tint_entries.clear()

	var sky_tex := _load_env_tex("res://dlc/act4/env/sky_reclaim_tile.png", false)
	var moon_tex := _load_env_tex("res://dlc/act4/env/reclaim_moon.png", false)
	var dirt_tex := _load_env_tex("res://dlc/act4/env/ground_reclaim_tile.png", true)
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

	var arch := _load_env_tex("res://dlc/act4/env/prop_arch.png", true)
	var tree := _load_env_tex("res://dlc/act4/env/prop_tree.png", true)
	var max_x: float = float(game.stage_limit) + 380.0
	var horizon_y: float = float(game.play_top) - 18.0

	if arch:
		var x := -120.0
		var idx := 0
		while x < max_x:
			var flip := -1.0 if idx % 2 == 1 else 1.0
			_spawn_prop(game.world, arch, Vector2(x, horizon_y + 18.0), 0.72, 0.56, Color(0.76, 0.70, 0.76, 0.96), -3, Vector2(0, -220), flip, true)
			x += 760.0
			idx += 1

	if tree:
		var rng := RandomNumberGenerator.new()
		rng.seed = 40491
		var x := 140.0
		while x < float(game.stage_limit) - 100.0:
			var sc := rng.randf_range(0.74, 0.92)
			var flip := -1.0 if rng.randf() < 0.5 else 1.0
			var y: float = float(game.depth_to_y(rng.randf_range(0.01, 0.09)))
			var shade := rng.randf_range(0.82, 0.96)
			_spawn_prop(game.world, tree, Vector2(x, y), sc, 1.0, Color(shade, shade * 0.94, shade * 0.96, 1.0), 0, Vector2(0, -214), flip, true)
			x += rng.randf_range(380.0, 560.0)

		x = 780.0
		while x < float(game.stage_limit) - 220.0:
			var sc := rng.randf_range(0.84, 0.98)
			var flip := -1.0 if rng.randf() < 0.5 else 1.0
			var y: float = float(game.play_bottom) + rng.randf_range(150.0, 185.0)
			_spawn_prop(game.fg_layer, tree, Vector2(x, y), sc, 1.08, Color(0.14, 0.10, 0.14, 0.44), 0, Vector2(0, -214), flip, false)
			x += rng.randf_range(840.0, 1140.0)

func _spawn_prop(parent: Node, tex: Texture2D, pos: Vector2, sc: float, factor: float, tint: Color, z_idx: int, offset: Vector2, flip: float = 1.0, cast_shadow: bool = false) -> void:
	var holder := Node2D.new()
	holder.position = pos
	holder.z_index = z_idx
	if cast_shadow:
		var sh := Polygon2D.new()
		var pts := PackedVector2Array()
		var rx := 68.0 * sc
		var ry := 16.0 * sc
		for i in 14:
			var a := TAU * float(i) / 14.0
			pts.append(Vector2(cos(a) * rx, 4.0 + sin(a) * ry))
		sh.polygon = pts
		sh.color = Color(0.02, 0.015, 0.03, 0.40)
		holder.add_child(sh)
	var spr := Sprite2D.new()
	spr.centered = true
	spr.texture = tex
	spr.offset = offset
	spr.scale = Vector2(flip * sc, sc)
	spr.modulate = tint
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	holder.add_child(spr)
	parent.add_child(holder)
	_scenery_nodes.append(holder)
	_parallax.append({"node": holder, "base": pos, "factor": factor})
	_tint_entries.append({"spr": spr, "base": tint})

func scroll() -> void:
	var cam := float(game.cam_x)
	for layer in _parallax:
		var node: Node2D = layer["node"]
		if not is_instance_valid(node):
			continue
		var base: Vector2 = layer["base"]
		var factor := float(layer["factor"])
		node.position = Vector2(base.x + cam * (1.0 - factor), base.y)

func _ensure_witch() -> void:
	if witch != null and is_instance_valid(witch):
		return
	witch = WitchNPC.new()
	witch.game = game
	witch.load_frames()
	game.world.add_child(witch)
	if not witch.idle_frames.is_empty() and not game._portraits.has("witch_selene"):
		var tex: Texture2D = witch.idle_frames[0]
		var portrait := AtlasTexture.new()
		portrait.atlas = tex
		var sz := tex.get_size()
		portrait.region = Rect2(sz.x * 0.30, sz.y * 0.06, sz.x * 0.38, sz.y * 0.42)
		game._portraits["witch_selene"] = portrait

func _place_witch_near_party() -> void:
	_ensure_witch()
	var px: float = float(game.player.pos_x) if is_instance_valid(game.player) else 680.0
	witch.pos_x = clampf(px + 110.0, 140.0, float(game.stage_limit) - 140.0)
	witch.depth = 0.48
	witch.facing = -1.0
	witch.hp = witch.max_hp
	witch.dead = false
	witch.visible = true
	witch.sync_visual(0.0, "idle")

func chapter() -> Dictionary:
	return PatchManager.act4_content["chapters"][clampi(game.act4_chapter, 0, 2)]

func apply_look() -> void:
	var chap_tint := Color(str(chapter().get("tint", "ffffff")))
	if game.bg:
		game.bg.modulate = chap_tint
	var soft := Color.WHITE.lerp(chap_tint, 0.48)
	for entry in _tint_entries:
		var spr: Sprite2D = entry["spr"]
		if is_instance_valid(spr):
			var base: Color = entry["base"]
			spr.modulate = Color(base.r * soft.r, base.g * soft.g, base.b * soft.b, base.a)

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
		if is_instance_valid(f) and f.team == 0:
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
	game._cut_id = "act4_" + which
	game._cut_cam_x = game.cam_x
	game._cut_steps.clear()
	var lines: Array = chapter()[which]
	for item in lines:
		if item is Dictionary:
			game._cut_steps.append({
				"chapter": "ACT IV - " + str(chapter()["name"]),
				"speaker": str(item.get("speaker", "THE COMPANY")),
				"cid": str(item.get("cid", "hero1")),
				"party_line": str(item.get("cid", "")) != "witch_selene",
				"text": str(item.get("text", "")),
				"color": Color(str(item.get("color", "e6cf8a")))
			})
		else:
			game._cut_steps.append({
				"chapter": "ACT IV - " + str(chapter()["name"]),
				"speaker": "THE COMPANY",
				"cid": "hero1",
				"party_line": true,
				"text": str(item),
				"color": Color(0.86, 0.78, 0.56)
			})
	game._cut_step = -1
	game._advance_to_next_cut_step()

func finish_cutscene(which: String) -> void:
	if which == "act4_intro":
		begin_wave()
	elif which == "act4_boss":
		spawn_boss()
	elif which == "act4_outro":
		if game.act4_chapter == 2:
			finish()
		else:
			game.act4_chapter += 1
			game.stage = 18 + game.act4_chapter
			game.wave = 0
			game.boss_started = false
			clean_enemies()
			place_party()
			_place_witch_near_party()
			apply_look()
			scroll()
			game.flow = "a4_ready"
			game.save_checkpoint()
			cutscene("intro")

func begin_wave(from_camp := false) -> void:
	if game.wave == 2 and not from_camp:
		game._prepare_war_camp()
		_place_witch_at_camp()
		return
	game.wave += 1
	if witch and is_instance_valid(witch):
		witch.hp = witch.max_hp
		witch.dead = false
	game.pending = game.campaign.enemy_strength(9 + game.act4_chapter * 2)
	game.spawn_timer = 0.35
	game.flow = "a4_wave"
	if game.act4_chapter == 0 and game.wave == 1:
		game.banner("ACT IV - PROTECT SELENE FROM THE ASHBLADE AMBUSH!")
	else:
		game.banner("ACT IV - %s - WAVE %d/3  (PROTECT SELENE)" % [chapter()["name"], game.wave])
	game.save_checkpoint()

func _place_witch_at_camp() -> void:
	_ensure_witch()
	witch.pos_x = clampf(float(game.camp_x) - 96.0, 120.0, float(game.stage_limit) - 120.0)
	witch.depth = clampf(float(game.camp_depth) + 0.04, 0.25, 0.75)
	witch.facing = -1.0
	witch.hp = witch.max_hp
	witch.dead = false
	witch.sync_visual(0.0, "idle")

func tick(delta: float) -> void:
	scroll()
	_witch_warn_cd = maxf(0.0, _witch_warn_cd - delta)
	if witch and is_instance_valid(witch):
		if game.flow == "approach_camp" or game.flow == "war_camp":
			_place_witch_at_camp()
		elif game.flow in ["a4_wave", "a4_boss"]:
			witch.tick_escort(delta)
	match game.flow:
		"approach_camp":
			game._tick_camp_approach()
		"a4_wave":
			game.spawn_timer -= delta
			if game.pending > 0 and game.spawn_timer <= 0.0:
				var enemies: Array = chapter()["enemies"]
				var cid: String = "enemy1" if (game.act4_chapter == 0 and game.wave == 1 and game.pending > 3) else str(enemies[randi() % enemies.size()])
				var side := -1.0 if randf() < 0.2 else 1.0
				var x := clampf(float(game.cam_x) + side * 590.0, 40.0, float(game.stage_limit) - 40.0)
				game._make_enemy(x, randf_range(0.18, 0.85), -side, true, cid)
				game.pending -= 1
				game.spawn_timer = 0.38
			_tick_enemy_pressure_on_witch(delta)
			if game.pending == 0 and game.enemy_count() == 0:
				if game.wave == 3:
					cutscene("boss")
				else:
					begin_wave()
		"a4_boss":
			_tick_boss_mechanics(delta)

func _tick_enemy_pressure_on_witch(delta: float) -> void:
	if witch == null or not is_instance_valid(witch) or witch.dead:
		return
	_witch_hunt_cd -= delta
	if _witch_hunt_cd > 0.0:
		return
	for f in game.fighters:
		if not is_instance_valid(f) or f.dead or f.team != 1:
			continue
		if absf(float(f.pos_x) - witch.pos_x) < 95.0 and absf(float(f.depth) - witch.depth) < 0.16:
			_damage_witch(float(f.dmg) * 0.65, str(f.display_name))
			_witch_hunt_cd = 1.65
			return

func _tick_boss_mechanics(delta: float) -> void:
	if game.boss == null or not is_instance_valid(game.boss) or game.boss.dead:
		return
	var b: Node = game.boss
	# Boss hunts Selene whenever the player isn't directly body-blocking it.
	if witch != null and is_instance_valid(witch) and not witch.dead:
		_witch_hunt_cd -= delta
		var dx_w := witch.pos_x - float(b.pos_x)
		var dd_w := witch.depth - float(b.depth)
		var dist_player := absf(float(game.player.pos_x) - float(b.pos_x)) if is_instance_valid(game.player) else 999.0
		if dist_player > 165.0 and absf(dx_w) > 85.0:
			var chase_speed := float(b.speed) * 0.42
			b.pos_x = clampf(float(b.pos_x) + signf(dx_w) * chase_speed * delta, 60.0, float(game.stage_limit) - 60.0)
			b.depth = clampf(float(b.depth) + signf(dd_w) * 0.14 * delta, 0.14, 0.86)
		if _witch_hunt_cd <= 0.0 and absf(dx_w) < float(b.reach) * 0.72 and absf(dd_w) < 0.22:
			_damage_witch(float(b.dmg) * 0.75, str(b.display_name))
			_witch_hunt_cd = 2.4
	# General Drazk (Boss 3) unleashes a wide 3-lane crimson Slash Wave!
	if str(b.char_id) == "horned_general":
		_slash_wave_cd -= delta
		if _slash_wave_cd <= 0.0:
			_fire_general_slash_wave(b)
			_slash_wave_cd = 4.2

func _fire_general_slash_wave(b: Node) -> void:
	var dir: float = float(b.facing)
	if is_instance_valid(game.player):
		dir = 1.0 if float(game.player.pos_x) >= float(b.pos_x) else -1.0
	b.facing = dir
	if game.sfx:
		game.sfx.play("special")
	game.add_shake(6.5)
	game.banner("GENERAL DRAZK - WIDE CRIMSON SLASH WAVE!")
	var base_depth: float = float(b.depth)
	for offset_d in [-0.17, 0.0, 0.17]:
		var lane_d := clampf(base_depth + float(offset_d), 0.12, 0.88)
		var proj = game.SlashWaveScript.new()
		proj.game = game
		proj.shooter = b
		proj.dir = dir
		proj.speed = 540.0
		proj.dmg = float(b.dmg) * 0.68
		proj.team = 1
		proj.depth = lane_d
		proj.life = 1.15
		proj.max_life = 1.15
		proj.color = Color(0.95, 0.14, 0.20)
		proj.position = Vector2(float(b.pos_x) + dir * 75.0, float(game.depth_to_y(lane_d)))
		game.world.add_child(proj)

func _damage_witch(amount: float, attacker_name: String) -> void:
	if witch == null or not is_instance_valid(witch) or witch.dead:
		return
	witch.take_damage(amount)
	if _witch_warn_cd <= 0.0:
		game.banner("PROTECT SELENE! %s IS ATTACKING THE WITCH!" % attacker_name.to_upper())
		_witch_warn_cd = 2.8
	if witch.dead:
		game.banner("SELENE HAS FALLEN - MISSION FAILED")
		game.phase = "defeat"
		game.ending = "defeat"
		game.restart_lock = 0.8
		if game.hud and game.hud.has_method("show_ending"):
			game.hud.show_ending(false)

func spawn_boss() -> void:
	game.flow = "a4_boss"
	game.boss_started = true
	_slash_wave_cd = 2.8
	_witch_hunt_cd = 2.0
	var cid: String = chapter()["boss_id"]
	var b = game._make_enemy(clampf(float(game.cam_x) + 430.0, 400.0, float(game.stage_limit) - 80.0), 0.54, -1.0, true, cid)
	b.is_boss = true
	var strength: int = game.fighters.filter(func(f): return is_instance_valid(f) and f.team == 0 and not f.dead).size()
	b.max_hp *= (1.0 + minf(strength, 34) * 0.045) * [0.85, 1.0, 1.15][game.difficulty]
	b.hp = b.max_hp
	b.dmg *= [0.8, 1.0, 1.15][game.difficulty]
	game.boss = b
	game.banner(str(b.display_name).to_upper() + " - PROTECT SELENE!")
	game.save_checkpoint()

func boss_dead() -> void:
	game.flow = "a4_after"
	game.boss_warn = null
	game.gold += 260 + game.act4_chapter * 80
	if witch and is_instance_valid(witch):
		witch.hp = witch.max_hp
		witch.dead = false
		if is_instance_valid(game.player):
			witch.pos_x = clampf(float(game.player.pos_x) + 120.0, 140.0, float(game.stage_limit) - 140.0)
			witch.depth = clampf(float(game.player.depth), 0.25, 0.75)
			witch.facing = -1.0
			witch.sync_visual(0.0, "idle")
	game.save_checkpoint()
	cutscene("outro")

func finish() -> void:
	if str(game.phase) == "epilogue":
		return
	game.act4_complete = true
	game.flow = "a4_complete"
	game.phase = "epilogue"
	game.in_cutscene = false
	game.save_checkpoint()
	var ending := preload("res://scripts/act_ending.gd").new()
	ending.game = game
	ending.subtitle_text = "THE RECLAMATION - COMPLETE"
	game.add_child(ending)


class WitchNPC extends Node2D:
	var game: Node
	var pos_x := 760.0
	var depth := 0.48
	var facing := -1.0
	var hp := 260.0
	var max_hp := 260.0
	var dead := false
	var idle_frames: Array[Texture2D] = []
	var walk_frames: Array[Texture2D] = []
	var hurt_frames: Array[Texture2D] = []
	var _spr: Sprite2D
	var _shadow: Polygon2D
	var _t := 0.0
	var _hurt_t := 0.0
	var _anim := "idle"

	func _ready() -> void:
		z_index = 1
		_shadow = Polygon2D.new()
		var pts := PackedVector2Array()
		for i in 14:
			var a := TAU * float(i) / 14.0
			pts.append(Vector2(cos(a) * 34.0, 4.0 + sin(a) * 10.0))
		_shadow.polygon = pts
		_shadow.color = Color(0.02, 0.015, 0.03, 0.44)
		add_child(_shadow)
		_spr = Sprite2D.new()
		_spr.centered = true
		_spr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		add_child(_spr)

	func load_frames() -> void:
		idle_frames.clear()
		walk_frames.clear()
		hurt_frames.clear()
		for n in range(1, 5):
			var t_i := _load("res://dlc/act4/sprites/witch_selene/witch_selene_idle_%d.png" % n)
			if t_i:
				idle_frames.append(t_i)
			var t_w := _load("res://dlc/act4/sprites/witch_selene/witch_selene_walk_%d.png" % n)
			if t_w:
				walk_frames.append(t_w)
			var t_h := _load("res://dlc/act4/sprites/witch_selene/witch_selene_hurt_%d.png" % n)
			if t_h:
				hurt_frames.append(t_h)

	func _load(path: String) -> Texture2D:
		if not FileAccess.file_exists(path):
			return null
		var img := Image.new()
		if img.load_png_from_buffer(FileAccess.get_file_as_bytes(path)) != OK:
			return null
		return ImageTexture.create_from_image(img)

	func tick_escort(delta: float) -> void:
		if dead or game == null:
			return
		var threat: Node = null
		var best_dist := 340.0
		for f in game.fighters:
			if not is_instance_valid(f) or f.dead or f.team != 1:
				continue
			var d := Vector2(float(f.pos_x) - pos_x, (float(f.depth) - depth) * 260.0).length()
			if d < best_dist:
				best_dist = d
				threat = f
		var vx := 0.0
		var vd := 0.0
		var min_x: float = maxf(120.0, float(game.cam_x) - 460.0)
		var max_x: float = minf(float(game.stage_limit) - 120.0, float(game.cam_x) + 460.0)
		if threat != null:
			# Flee away from nearest monster/boss!
			var away_x := pos_x - float(threat.pos_x)
			if absf(away_x) < 12.0:
				away_x = -1.0 if pos_x > float(game.cam_x) else 1.0
			vx = signf(away_x) * 145.0
			if pos_x <= min_x + 28.0 and vx < 0.0:
				vx = 135.0
			elif pos_x >= max_x - 28.0 and vx > 0.0:
				vx = -135.0
			var away_d := depth - float(threat.depth)
			if absf(away_d) < 0.08:
				away_d = -1.0 if depth > 0.5 else 1.0
			vd = signf(away_d) * 0.38
		elif is_instance_valid(game.player):
			# Follow safely behind the player when no enemy is close.
			var target_x := clampf(float(game.player.pos_x) - 130.0, min_x, max_x)
			var dx := target_x - pos_x
			if absf(dx) > 42.0:
				vx = signf(dx) * 115.0
			var dd := 0.45 - depth
			if absf(dd) > 0.08:
				vd = signf(dd) * 0.22
		if absf(vx) > 4.0 or absf(vd) > 0.02:
			pos_x = clampf(pos_x + vx * delta, min_x, max_x)
			depth = clampf(depth + vd * delta, 0.18, 0.82)
			if absf(vx) > 4.0:
				facing = 1.0 if vx > 0.0 else -1.0
			sync_visual(delta, "walk")
		else:
			sync_visual(delta, "idle")

	func take_damage(amount: float) -> void:
		if dead:
			return
		hp = maxf(0.0, hp - amount)
		_hurt_t = 0.42
		if game and game.fx:
			game.fx.text(position + Vector2(0, -120), "-%d" % roundi(amount), Color(1.0, 0.45, 0.45))
		if hp <= 0.0:
			dead = true
			if _spr:
				_spr.rotation = deg_to_rad(82.0) * facing
				_spr.modulate = Color(0.55, 0.42, 0.42)
		queue_redraw()

	func sync_visual(delta: float, anim: String) -> void:
		_t += delta
		_anim = anim
		if _hurt_t > 0.0:
			_hurt_t = maxf(0.0, _hurt_t - delta)
		var seq: Array[Texture2D] = idle_frames
		if _hurt_t > 0.0 and not hurt_frames.is_empty():
			seq = hurt_frames
		elif anim == "walk" and not walk_frames.is_empty():
			seq = walk_frames
		if _spr and not seq.is_empty():
			var fps := 7.5 if anim == "walk" else 4.0
			var tex := seq[int(_t * fps) % seq.size()]
			_spr.texture = tex
			var foot_y := 326.0
			_spr.offset = Vector2(0, tex.get_height() * 0.5 - foot_y)
			var bob := -absf(sin(_t * 9.0)) * 3.0 if anim == "walk" else 0.0
			_spr.position = Vector2(0, bob)
			_spr.scale = Vector2(facing * 0.48, 0.48)
			_spr.modulate = Color(1.45, 0.65, 0.65) if _hurt_t > 0.0 else Color.WHITE
		if game:
			position = Vector2(pos_x, float(game.depth_to_y(depth)))
		queue_redraw()

	func _draw() -> void:
		if dead or game == null or game.in_cutscene or game.paused:
			return
		if not (str(game.flow) in ["a4_wave", "a4_boss", "approach_camp"]):
			return
		var ratio := clampf(hp / maxf(max_hp, 1.0), 0.0, 1.0)
		var bar_w := 76.0
		var bar_pos := Vector2(-bar_w * 0.5, -162.0)
		draw_rect(Rect2(bar_pos - Vector2(2, 2), Vector2(bar_w + 4, 10)), Color(0.04, 0.03, 0.06, 0.85))
		draw_rect(Rect2(bar_pos, Vector2(bar_w * ratio, 6)), Color(0.95, 0.82, 0.36) if ratio > 0.35 else Color(0.95, 0.25, 0.25))
		var font := ThemeDB.fallback_font
		var label := "SELENE"
		var tw := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		draw_string_outline(font, Vector2(-tw * 0.5, -168.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 2, Color(0, 0, 0, 0.9))
		draw_string(font, Vector2(-tw * 0.5, -168.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.98, 0.90, 0.58))
