extends Node2D
## Dark Oath  -  Gothic belt-scroller:
## Prologue Cutscene (Kael solo) -> Solo Duel (vs 2 Sentries) ->
## 10-Soldier Ambush & 3-Hero Reinforcement Cutscene -> Skill Mode & Stage 1: Road to Vardim -> Warlord Malrec.

const FighterScript = preload("res://scripts/fighter.gd")
const ArrowScript = preload("res://scripts/arrow.gd")
const GoldDropScript = preload("res://scripts/gold_drop.gd")
const SlashWaveScript = preload("res://scripts/slash_wave.gd")
const BoneDragonScript = preload("res://scripts/bone_dragon.gd")
const VillagerScript = preload("res://scripts/villager.gd")
const GiantScript = preload("res://scripts/giant.gd")
const FxScript = preload("res://scripts/fx.gd")
const HudScript = preload("res://scripts/hud.gd")
const SfxScript = preload("res://scripts/sfx.gd")
const ArenaShader = preload("res://shaders/arena.gdshader")

const SkyTileTex = preload("res://art/env/sky_gothic_tile.png")
const MoonTex = preload("res://art/env/gothic_moon.png")
const DirtTileTex = preload("res://art/env/ground_dirt_tile.png")
const TreeTex1 = preload("res://art/env/tree_1.png")
const TreeTex2 = preload("res://art/env/tree_2.png")
const TreeTex3 = preload("res://art/env/tree_3.png")
const HouseTimber = preload("res://art/env/house_timber.png")
const HouseThatch = preload("res://art/env/house_thatch.png")
const HouseStone = preload("res://art/env/house_stone.png")

const SETTINGS_PATH := "user://dark_oath_settings.cfg"
const WAVE_SIZES := [6, 7, 13]
const RELIC_COOLDOWN := 30.0
const MAX_BLUE_ARMY := 30
const BLUE_SOLDIER_TIERS := [
	{"level": 1, "name": "Vardim Levy", "cost": 90, "hp": 85, "atk": 11, "skill": "Basic"},
	{"level": 2, "name": "Silver Lancer", "cost": 160, "hp": 148, "atk": 17, "skill": "Spear Guard"},
	{"level": 3, "name": "Royal Oathguard", "cost": 260, "hp": 235, "atk": 25, "skill": "Elite"},
]
const STAGE_LEFT := 90.0
const STAGE1_END := 4600.0
const STAGE2_END := 8800.0
const STAGE3_END := 13000.0
const STAGE4_END := 17200.0
const STAGE5_END := 21400.0
const STAGE6_END := 25600.0
const STAGE7_END := 30000.0
const STAGE8_END := 34400.0
const VILLAGE_LEFT := 34800.0
const VILLAGE_RIGHT := 37100.0
const STAGE9_END := 39200.0
const STAGE10_END := 41800.0
const STAGE_RIGHT := STAGE10_END
const WAVE_TRIGGERS := [1550.0, 2550.0, 3450.0]
const BOSS_TRIGGER_X := 4020.0
const S2_WAVES := [8, 10, 12]
const S2_TRIGGERS := [5400.0, 6500.0, 7600.0]
const S2_BOSS_X := 8200.0
const S3_WAVES := [9, 11, 13]
const S3_TRIGGERS := [9500.0, 10600.0, 11700.0]
const S3_BOSS_X := 12350.0
const S5_WAVES := [10, 12]
const S5_TRIGGERS := [18200.0, 19600.0]
const S5_BOSS_X := 20600.0
const S6_WAVES := [12, 14]
const S6_TRIGGERS := [22200.0, 23600.0]
const S6_BOSS_X := 24800.0
const S7_WAVES := [14, 16]
const S7_TRIGGERS := [26600.0, 28200.0]
const S7_BOSS_X := 29200.0
const S8_WAVES := [16, 18]
const S8_TRIGGERS := [30800.0, 32400.0]
const S8_BOSS_X := 33600.0

var campaign: Node
var army_initialized := false
var camp_funding_claims: Array = []
var formation := "spread"
var heal_target: Node
var fighters: Array = []
var heroes: Array = []
var player: Node
var boss: Node
var bone_dragon: Node = null
var main_hero_index := 0
var _cut_return_flow := ""
var _names_db: Dictionary = {}
var ally_reserve_pool: Array = []
var fx: Node2D
var hud: Node
var sfx: Node
var world: Node2D
var fg_layer: Node2D
var bg: ColorRect
var bg_mat: ShaderMaterial
var cam: Camera2D
var embers: CPUParticles2D

var cam_x := 560.0
var _cut_cam_x := 560.0
var phase := "play"
var scripted_doom := false
var doom_camera := false
var paused := false
var war_camp_open := false
var camp_x := 0.0
var camp_depth := 0.60
var _camp_sprite: Sprite2D
var in_cutscene := false
var skill_mode_unlocked := false
var _companions_spawned := false
var _ambush_spawned := false

var gold := 60
var shield_cd := 0.0
var ranged_slash_cd := 0.0
var recruited_army: Array[int] = []

var flow := "intro_cutscene"
var _cut_id := ""
var _cut_step := 0
var _cut_wait := 0.0
var _cut_steps: Array[Dictionary] = []
var _portraits := {}

var stage := 1
var stage_limit := STAGE1_END
var wave := 0
var pending := 0
var spawn_timer := 0.85
var clear_timer := 0.0
var march_timer := 0.0
var end_timer := 0.0
var ending := ""
var restart_lock := 0.0
var boss_started := false
var _s2_pre_boss := false
var _s2_post_boss := false
var _s6_pre_boss := false
var _s6_post_boss := false
var _s7_pre_boss := false
var _s7_post_boss := false
var _s8_pre_boss := false
var _s8_post_boss := false
var _s9_post_boss := false
var village_quest := false
var act_one_complete := false
var villagers: Array = []
var giant: Node = null
var boss_warn = null
var _spawn_flip := false
var _last_spawn_depth := 0.5

var play_left := STAGE_LEFT
var play_right := STAGE_RIGHT
var play_top := 332.0
var play_bottom := 662.0

var hitstop := 0.0
var _hitstop_until := 0
var shake_mag := 0.0

# User-configurable settings (100% English UI, persisted in user://)
var hud_mode := "party"              # "party", "minimal", "hidden"
var fx_alpha_level := "high"         # "low", "normal", "high"
var fx_alpha_mul := 1.18
var range_indicator_mode := "player" # "player", "all", "off"
var shake_scale := 1.0               # 1.0, 0.5, 0.0
var sfx_vol := 0.80
var bgm_vol := 0.70
var touch_mode := "auto"             # "auto", "off", "on"
var difficulty := 1
var _autosave_timer := 0.0

var attack_queued := false
var special_queued := false
var switch_queued := false
var touch_attack_held := false

var act := 1
var act2_chapter := 0
var act2_complete := false
var act_two: RefCounted
var act3_chapter := 0
var act3_complete := false
var act_three: RefCounted
var act4_chapter := 0
var act4_complete := false
var act_four: RefCounted

var _inputs_ready := false


func _ready() -> void:
	process_priority = -20
	add_to_group("game")
	_register_inputs()
	campaign = preload("res://scripts/campaign.gd").new()
	campaign.game = self
	add_child(campaign)
	if not Input.joy_connection_changed.is_connected(_on_joy_changed):
		Input.joy_connection_changed.connect(_on_joy_changed)
	_load_settings()
	_load_names_db()
	_build_portraits()
	_build_background()
	world = Node2D.new()
	world.y_sort_enabled = true
	add_child(world)
	fg_layer = Node2D.new()
	fg_layer.z_index = 8
	add_child(fg_layer)
	_build_camera()
	_build_embers()
	fx = FxScript.new()
	fx.game = self
	add_child(fx)
	sfx = SfxScript.new()
	add_child(sfx)
	hud = HudScript.new()
	add_child(hud)
	_update_bounds()
	_build_forest()
	var checkpoint: Dictionary = Session.pending_save
	Session.pending_save = {}
	if checkpoint.has("actors"):
		var entering := bool(checkpoint.get("enter_act2", false))
		var entering3 := bool(checkpoint.get("enter_act3", false))
		var entering4 := bool(checkpoint.get("enter_act4", false))
		if entering4 or int(checkpoint.get("act", 1)) == 4:
			act = 4
			act_four = preload("res://scripts/act_four.gd").new()
			act_four.game = self
		elif entering3 or int(checkpoint.get("act", 1)) == 3:
			act = 3
			act_three = preload("res://scripts/act_three.gd").new()
			act_three.game = self
		elif entering or int(checkpoint.get("act", 1)) == 2:
			act = 2
			act_two = preload("res://scripts/act_two.gd").new()
			act_two.game = self
		if entering4:
			checkpoint["act"] = 4
		elif entering3:
			checkpoint["act"] = 3
		elif entering:
			checkpoint["act"] = 2
		_restore_checkpoint(checkpoint)
		if act == 4:
			act_four.setup(entering4)
		elif act == 3:
			act_three.setup(entering3)
		elif act == 2:
			act_two.setup(entering)
	else:
		_begin_intro_cutscene()
	_apply_settings()
	print("DARK_OATH_READY")
	call_deferred("_maybe_jump_stage2")


func _load_names_db() -> void:
	var f := FileAccess.open("res://data/names.json", FileAccess.READ)
	if f:
		var parsed = JSON.parse_string(f.get_as_text())
		f.close()
		if parsed is Dictionary:
			_names_db = parsed


func _pick_random_name(cid: String) -> Dictionary:
	var names: Array = _names_db.get("names", ["Aldric", "Corvus", "Ronan", "Soren", "Vaelen", "Garrick"])
	var titles_map: Dictionary = _names_db.get("titles", {})
	var titles: Array = titles_map.get(cid, ["Oathkeeper", "Sworn Vanguard", "Iron Sentinel"])
	var chosen_name := str(names[randi() % names.size()]) if not names.is_empty() else "Vanguard"
	var chosen_title := str(titles[randi() % titles.size()]) if not titles.is_empty() else "Oathkeeper"
	return {"name": chosen_name, "title": chosen_title}


func _build_portraits() -> void:
	for cid in ["hero1", "hero2", "hero3", "hero4", "ally1", "ally2", "skel1", "enemy1", "boss1", "enemy2", "boss2", "boss5", "enemy3", "boss3", "enemy4", "boss4", "enemy5", "boss6", "enemy6", "boss7"]:
		_portraits[cid] = FighterScript.make_half_portrait(cid)


func _process(delta: float) -> void:
	if phase == "epilogue":
		return
	if doom_camera:
		return
	if campaign.cinematic_active():
		return
	delta = minf(delta, 0.05)
	_update_bounds()
	_autosave_timer += delta
	if _autosave_timer >= 5.0:
		_autosave_timer = 0.0
		save_checkpoint()

	if Input.is_action_just_pressed("pause") and phase == "play" and flow != "ending" and flow != "done":
		toggle_pause()
		return

	if paused:
		if war_camp_open:
			if Input.is_action_just_pressed("attack"):
				recruit_blue_soldier(1)
			elif Input.is_action_just_pressed("revive"):
				recruit_blue_soldier(2)
			elif Input.is_action_just_pressed("special"):
				recruit_blue_soldier(3)
			elif Input.is_action_just_pressed("pause") or Input.is_action_just_pressed("cut_next"):
				launch_wave3_war()
		elif Input.is_action_just_pressed("restart"):
			paused = false
			restart()
		return

	if in_cutscene:
		_tick_cutscene_director(delta)
		var cut_target := clampf(_cut_cam_x, _cam_min_x(), _cam_max_x())
		cam_x = lerpf(cam_x, cut_target, 1.0 - exp(-delta * 5.2))
		var cut_shake := Vector2.ZERO
		if shake_mag > 0.0:
			cut_shake = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * shake_mag * shake_scale
			shake_mag = move_toward(shake_mag, 0.0, delta * 36.0)
		_sync_camera(cut_shake)
		if act == 4 and act_four:
			act_four.scroll()
		if act == 3 and act_three:
			act_three.scroll()
			act_three.tick_arrival(delta)
		return

	shield_cd = maxf(shield_cd - delta, 0.0)
	ranged_slash_cd = maxf(ranged_slash_cd - delta, 0.0)
	hitstop = 0.05 if Time.get_ticks_msec() < _hitstop_until else 0.0

	if phase == "play":
		for idx in 4:
			if Input.is_action_just_pressed("hero_%d" % (idx + 1)) and idx < heroes.size():
				var h = heroes[idx]
				if h and not h.dead and h != player:
					select_hero(h)
		if switch_queued or Input.is_action_just_pressed("switch_hero"):
			switch_queued = false
			switch_hero()
		if Input.is_action_just_pressed("switch_hero_prev"):
			switch_hero_prev()
		if Input.is_action_just_pressed("relic_shield"):
			trigger_shield_skill()
		if Input.is_action_just_pressed("relic_slash"):
			trigger_ranged_slash_skill()
		if Input.is_action_just_pressed("revive"):
			try_revive_nearest()
		if Input.is_action_just_pressed("quick_hp"):
			use_potion("hp", 0.25, 25)
		if Input.is_action_just_pressed("quick_mp"):
			use_potion("mp", 0.25, 25)
		# Number keys 1-9 mapped directly to items & skills
		if Input.is_action_just_pressed("item_1"):
			use_potion("hp", 0.25, 25)
		elif Input.is_action_just_pressed("item_2"):
			use_potion("hp", 0.50, 50)
		elif Input.is_action_just_pressed("item_3"):
			use_potion("hp", 0.75, 75)
		elif Input.is_action_just_pressed("item_4"):
			use_potion("mp", 0.25, 25)
		elif Input.is_action_just_pressed("item_5"):
			use_potion("mp", 0.50, 50)
		elif Input.is_action_just_pressed("item_6"):
			use_potion("mp", 0.75, 75)
		elif Input.is_action_just_pressed("item_7"):
			trigger_shield_skill()
		elif Input.is_action_just_pressed("item_8"):
			trigger_ranged_slash_skill()
		elif Input.is_action_just_pressed("item_9"):
			try_revive_nearest()

	if flow == "boss_dragon" and bone_dragon != null and is_instance_valid(bone_dragon) and not bone_dragon.dead:
		var view_w := get_viewport().get_visible_rect().size.x
		var arena_cx := clampf(float(bone_dragon.anchor_x) - view_w * 0.5 + 36.0, _cam_min_x(), _cam_max_x())
		cam_x = lerpf(cam_x, arena_cx, 1.0 - exp(-delta * 5.0))
	elif flow == "giant" and is_instance_valid(giant) and not giant.dead:
		cam_x = lerpf(cam_x, giant.arena_center, 1.0 - exp(-delta * 5.0))
	elif player and is_instance_valid(player) and not player.dead:
		var target_cx := clampf(float(player.pos_x) + float(player.facing) * 64.0, _cam_min_x(), _cam_max_x())
		cam_x = lerpf(cam_x, target_cx, 1.0 - exp(-delta * 6.2))

	var shake := Vector2.ZERO
	if shake_mag > 0.0:
		shake = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * shake_mag * shake_scale
		shake_mag = move_toward(shake_mag, 0.0, delta * 36.0)
	_sync_camera(shake)
	if act == 4 and act_four:
		act_four.scroll()
	if act == 3 and act_three:
		act_three.scroll()

	if phase != "play":
		restart_lock -= delta
		if restart_lock <= 0.0 and (Input.is_action_just_pressed("restart") or Input.is_action_just_pressed("attack") or attack_queued or special_queued):
			restart()
		return

	_keep_enemies_engaged(delta)

	if act == 4:
		if act_four:
			act_four.tick(delta)
		return
	if act == 3:
		if act_three:
			act_three.tick(delta)
		return
	if act == 2:
		if act_two:
			act_two.tick(delta)
		return

	match flow:
		"approach_camp":
			_tick_camp_approach()
		"village":
			_tick_village()
		"village_return":
			_tick_village_return()
		"prologue_duel":
			if enemy_count() == 0:
				flow = "prologue_aftermath"
				clear_timer = 0.65
		"prologue_aftermath":
			clear_timer -= delta
			if clear_timer <= 0.0:
				_begin_ambush_cutscene()
		"ambush_battle":
			if enemy_count() == 0:
				flow = "clearing"
				clear_timer = 1.0
				banner("AMBUSH BROKEN  -  ONWARD TO VARDIM")
		"spawning":
			var cap := 5
			if stage == 8 or stage == 7:
				cap = 8
			elif stage == 6 or stage == 3:
				cap = 7
			elif stage == 2:
				cap = 6
			cap = maxi(cap, campaign.allied_strength() + 3)
			if pending > 0 and enemy_count() < cap:
				spawn_timer -= delta
				if spawn_timer <= 0.0:
					var group_size: int = mini(pending, mini(cap - enemy_count(), randi_range(4, 5)))
					var drop_in := group_size >= 4 and randf() < 0.35
					for i in group_size:
						_spawn_soldier()
						if drop_in:
							var arriving = fighters.back()
							arriving.pos_x = clampf(cam_x + 180.0 + i*65.0, play_left+40, play_right-40)
							arriving.depth = 0.18 + i*0.14
							arriving.facing = -1.0 if arriving.pos_x > player.pos_x else 1.0
							arriving.arrival_height = 360.0 + i * 24.0
					pending -= group_size
					spawn_timer = 0.82
			if pending <= 0 and enemy_count() == 0:
				flow = "clearing"
				clear_timer = 0.9
		"clearing":
			clear_timer -= delta
			if clear_timer <= 0.0:
				if wave == 2 and _stage_wave_sizes().size() >= 3:
					_prepare_war_camp()
					return
				flow = "marching"
				march_timer = 6.5
				var wave_count := _stage_wave_sizes().size()
				if wave < wave_count:
					banner("STAGE %d - ADVANCE" % stage, true)
				elif stage == 8:
					banner("THE DIE-BEAST WAKES", true)
				elif stage == 7:
					banner("THE CHOIR-MAGE WAITS", true)
				elif stage == 6:
					banner("THE BELL-WARDEN WAITS", true)
				elif stage == 5:
					banner("THE CRIMSON VISOR APPROACHES", true)
				elif stage == 3:
					banner("THE BONE HYDRA AWAKENS", true)
				elif stage == 2:
					banner("THE OATHBREAKER WAITS", true)
				else:
					banner("APPROACH VARDIM'S ASH GATE", true)
		"marching":
			march_timer -= delta
			var px := float(player.pos_x) if (player and is_instance_valid(player)) else cam_x
			var triggers: Array = _stage_wave_triggers()
			var wave_count := _stage_wave_sizes().size()
			if stage == 4:
				if march_timer <= 0.0:
					_prepare_war_camp()
			elif wave < wave_count:
				var trigger_x: float = triggers[wave]
				if px >= trigger_x or march_timer <= 0.0:
					_begin_wave()
			else:
				var boss_x := _stage_boss_x()
				if px >= boss_x or march_timer <= 0.0:
					if stage == 8 and not _s8_pre_boss:
						_s8_pre_boss = true
						_begin_stage8_pre_boss()
					elif stage == 7 and not _s7_pre_boss:
						_s7_pre_boss = true
						_begin_stage7_pre_boss()
					elif stage == 6 and not _s6_pre_boss:
						_s6_pre_boss = true
						_begin_stage6_pre_boss()
					elif stage == 5:
						_begin_boss()
					elif stage == 3:
						_begin_stage3_dragon_boss()
					elif stage == 2 and not _s2_pre_boss:
						_s2_pre_boss = true
						_begin_stage2_pre_boss()
					elif stage == 1:
						_begin_boss()
		"boss", "boss_dragon", "ending":
			if flow == "ending":
				end_timer -= delta
				if end_timer <= 0.0:
					phase = ending
					hud.show_end(ending == "win")
					sfx.play("win" if ending == "win" else "lose")
					restart_lock = 0.55
					flow = "done"


# ---------------------------------------------------------------------------
# Cutscene Director: Prologue & 10-Soldier Ambush / Reinforcements
# ---------------------------------------------------------------------------

func _begin_intro_cutscene() -> void:
	flow = "intro_cutscene"
	_cut_id = "intro"
	in_cutscene = true
	skill_mode_unlocked = false
	_companions_spawned = false

	# Spawn ONLY Kael at the western mist, walking in to confront 2 Sentries
	var kael := _make_hero("hero1", 0, 145.0, 0.54, true)
	player = kael
	hud.bind_heroes()

	var s1 := _make_enemy(745.0, 0.45, -1.0, true)
	var s2 := _make_enemy(810.0, 0.65, -1.0, true)
	s1.hp = 44.0
	s1.max_hp = 44.0
	s2.hp = 44.0
	s2.max_hp = 44.0

	kael.walk_to(505.0, 0.54, 1.0, 0.92)
	cam_x = _cam_min_x()
	_cut_cam_x = 650.0

	_cut_steps = [
		{
			"chapter": "PROLOGUE  -  ASH ON THE ROAD TO VARDIM",
			"speaker": "",
			"text": "",
			"cid": "hero1",
			"color": Color(0.48, 0.82, 1.0),
			"flip": false,
			"auto_wait": 1.45,
		},
		{
			"chapter": "PROLOGUE  -  ASH ON THE ROAD TO VARDIM",
			"speaker": "ASHBLADE SENTRY  -  Malrec's Vanguard",
			"text": "Halt, wanderer! Beyond these dead woods lies the conquered citadel of Vardim. By Warlord Malrec's decree, any knight bearing the old crest dies on this road.",
			"cid": "enemy1",
			"color": Color(1.0, 0.42, 0.28),
			"flip": true,
		},
		{
			"chapter": "PROLOGUE  -  ASH ON THE ROAD TO VARDIM",
			"speaker": "KAEL  -  Oathblade of Vardim",
			"text": "Vardim did not fall to your master's valor. Its gates were sold by traitors in the dark while the Watch bled upon the outer wall.",
			"cid": "hero1",
			"color": Color(0.48, 0.82, 1.0),
			"flip": false,
		},
		{
			"chapter": "PROLOGUE  -  ASH ON THE ROAD TO VARDIM",
			"speaker": "ASHBLADE SENTRY  -  Malrec's Vanguard",
			"text": "Words will not mend burned banners, stray knight! One lone swordsman, come to reclaim a ruined city's honor? Take his head, brother!",
			"cid": "enemy1",
			"color": Color(1.0, 0.42, 0.28),
			"flip": true,
		},
		{
			"chapter": "PROLOGUE  -  ASH ON THE ROAD TO VARDIM",
			"speaker": "KAEL  -  Oathblade of Vardim",
			"text": "So long as a single blade remembers its vow, the honor of Vardim endures. Stand aside - or taste steel!",
			"cid": "hero1",
			"color": Color(0.48, 0.82, 1.0),
			"flip": false,
		},
	]
	_cut_step = -1
	_advance_to_next_cut_step()


func _begin_ambush_cutscene() -> void:
	flow = "ambush_cutscene"
	_cut_id = "ambush"
	in_cutscene = true
	_ambush_spawned = false

	var center_x := clampf(float(player.pos_x) if player else 680.0, 520.0, 1250.0)
	_cut_cam_x = center_x
	if player:
		player.walk_to(center_x, 0.52, 1.0, 0.95)

	_spawn_ambush_ten(center_x)
	sfx.play("boom")
	add_shake(6.0)

	_cut_steps = [
		{
			"chapter": "THE AMBUSH  -  TEN AGAINST ONE",
			"speaker": "",
			"text": "",
			"cid": "enemy1",
			"color": Color(1.0, 0.42, 0.28),
			"flip": true,
			"auto_wait": 1.25,
		},
		{
			"chapter": "THE AMBUSH  -  TEN AGAINST ONE",
			"speaker": "ASHBLADE CAPTAIN  -  Iron Legion",
			"text": "Sound the war-horn - close the ring! Ten blades against one knight! Carve the last pride of Vardim into the mud!",
			"cid": "enemy1",
			"color": Color(1.0, 0.42, 0.28),
			"flip": true,
		},
		{
			"chapter": "THE AMBUSH  -  TEN AGAINST ONE",
			"speaker": "KAEL  -  Oathblade of Vardim",
			"text": "Ten blades or a hundred... I will not yield a single step upon this road.",
			"cid": "hero1",
			"color": Color(0.48, 0.82, 1.0),
			"flip": false,
		},
		{
			"chapter": "THE OATH REUNITED  -  CHAMPIONS OF VARDIM",
			"speaker": "SERA  -  Silver Ashbow",
			"text": "Ten to one? Careless as ever, Kael! Keep your eyes forward - my bow still watches your back!",
			"cid": "hero3",
			"color": Color(0.42, 0.95, 0.88),
			"flip": false,
			"event": "spawn_allies",
		},
		{
			"chapter": "THE OATH REUNITED  -  CHAMPIONS OF VARDIM",
			"speaker": "BRYNN  -  Iron Warhammer",
			"text": "Ha! Did you truly think we would let you march on Vardim alone without my warhammer shattering their shields?!",
			"cid": "hero2",
			"color": Color(1.0, 0.64, 0.28),
			"flip": false,
			"event": "brynn_slam",
		},
		{
			"chapter": "THE OATH REUNITED  -  CHAMPIONS OF VARDIM",
			"speaker": "DORAN  -  Watch Spearman",
			"text": "Four sworn guardians remain beneath the pale moon. Tonight, we relight the beacons and reclaim the honor of Vardim!",
			"cid": "hero4",
			"color": Color(0.60, 1.0, 0.72),
			"flip": false,
		},
		{
			"chapter": "STAGE 1  -  RECLAIM THE HONOR OF VARDIM",
			"speaker": "KAEL  -  Oathblade of Vardim",
			"text": "Brynn, Sera, Doran... Our Oath burns whole once more! Unleash your Oath Skills - break this legion and march on Vardim!",
			"cid": "hero1",
			"color": Color(0.48, 0.82, 1.0),
			"flip": false,
			"event": "empower_oath",
		},
	]
	_cut_step = -1
	hud.apply_settings()
	_advance_to_next_cut_step()


func _spawn_ambush_ten(center_x: float) -> void:
	if _ambush_spawned:
		return
	_ambush_spawned = true
	# 6 soldiers rush in from East, 4 soldiers rush in from West = 10 ambush soldiers
	var east_slots := [
		Vector2(215.0, 0.26), Vector2(265.0, 0.46), Vector2(235.0, 0.68),
		Vector2(330.0, 0.36), Vector2(360.0, 0.58), Vector2(315.0, 0.82),
	]
	for i in east_slots.size():
		var slot: Vector2 = east_slots[i]
		var start_x := clampf(center_x + 560.0 + float(i) * 42.0, STAGE_LEFT + 40.0, STAGE_RIGHT - 30.0)
		var goal_x := clampf(center_x + slot.x, STAGE_LEFT + 60.0, STAGE_RIGHT - 40.0)
		var sol := _make_enemy(start_x, slot.y, -1.0, false)
		sol.walk_to(goal_x, slot.y, -1.0, 1.18)

	var west_slots := [
		Vector2(-215.0, 0.30), Vector2(-265.0, 0.54),
		Vector2(-225.0, 0.76), Vector2(-335.0, 0.44),
	]
	for i in west_slots.size():
		var slot: Vector2 = west_slots[i]
		var start_x := maxf(STAGE_LEFT - 40.0, center_x - 540.0 - float(i) * 44.0)
		var goal_x := maxf(STAGE_LEFT + 35.0, center_x + slot.x)
		var sol := _make_enemy(start_x, slot.y, 1.0, false)
		sol.walk_to(goal_x, slot.y, 1.0, 1.18)


func _spawn_reinforcement_heroes(instant := false) -> void:
	if _companions_spawned:
		return
	_companions_spawned = true
	var cx := float(player.pos_x) if player else 680.0
	var specs := [
		{"id": "hero2", "idx": 1, "start_dx": -420.0, "goal_dx": 86.0, "depth": 0.64, "face": 1.0},
		{"id": "hero3", "idx": 2, "start_dx": -480.0, "goal_dx": -145.0, "depth": 0.34, "face": -1.0},
		{"id": "hero4", "idx": 3, "start_dx": -450.0, "goal_dx": -68.0, "depth": 0.72, "face": -1.0},
	]
	for spec in specs:
		var goal_x := clampf(cx + float(spec["goal_dx"]), STAGE_LEFT + 45.0, STAGE_RIGHT - 45.0)
		var spawn_x := goal_x if instant else maxf(STAGE_LEFT - 30.0, cx + float(spec["start_dx"]))
		var h := _make_hero(str(spec["id"]), int(spec["idx"]), spawn_x, float(spec["depth"]), false)
		h.facing = float(spec["face"])
		if not instant:
			h.walk_to(goal_x, float(spec["depth"]), float(spec["face"]), 1.25)
	hud.bind_heroes()
	if not instant:
		sfx.play("special")
		fx.bow_release(Vector2(maxf(STAGE_LEFT + 30.0, cx - 220.0), depth_to_y(0.34)), 1.0, Color(0.42, 0.95, 0.88))


func _trigger_cutscene_event(ev: String) -> void:
	match ev:
		"spawn_allies":
			_spawn_reinforcement_heroes(false)
		"brynn_slam":
			if heroes.size() > 1:
				var brynn = heroes[1]
				fx.aura_burst(brynn.position, brynn.aura_color, 130.0)
				sfx.play("boom")
				add_shake(6.0)
		"empower_oath":
			_empower_all_heroes()


func _empower_all_heroes() -> void:
	skill_mode_unlocked = true
	for h in heroes:
		if h and not h.dead:
			h.meter = 100.0
			fx.aura_burst(h.position, h.aura_color, 115.0)
	sfx.play("recruit")
	flash(Color(0.65, 0.84, 1.0, 0.22))


func _tick_cutscene_director(delta: float) -> void:
	if _cut_wait > 0.0:
		_cut_wait -= delta
		if _cut_wait <= 0.0:
			_advance_to_next_cut_step()
		return
	if Input.is_action_just_pressed("restart"):
		skip_cutscene()
		return
	if Input.is_action_just_pressed("cut_next") or Input.is_action_just_pressed("attack") or Input.is_action_just_pressed("special") or attack_queued or special_queued:
		attack_queued = false
		special_queued = false
		advance_cutscene()


func advance_cutscene() -> void:
	if not in_cutscene or paused:
		return
	if _cut_wait > 0.0:
		return
	if hud.is_cutscene_typing():
		hud.finish_cutscene_typing()
		sfx.play("ui")
		return
	sfx.play("ui")
	_advance_to_next_cut_step()


func _advance_to_next_cut_step() -> void:
	_cut_step += 1
	if _cut_step >= _cut_steps.size():
		_finish_cutscene(false)
		return
	var step: Dictionary = campaign.resolve_dialogue(_cut_steps[_cut_step])
	if step.has("event"):
		_trigger_cutscene_event(str(step["event"]))
	_cut_wait = float(step.get("auto_wait", 0.0))
	var cid := str(step.get("cid", "hero1"))
	var port: Texture2D = _portraits.get(cid)
	var col: Color = step.get("color", Color(0.9, 0.8, 0.5))
	var flip := bool(step.get("flip", false))
	hud.show_cutscene_line(str(step["chapter"]), str(step["speaker"]), str(step["text"]), port, col, flip)


func skip_cutscene() -> void:
	if not in_cutscene:
		return
	sfx.play("ui")
	_finish_cutscene(true)


func _finish_cutscene(skipped: bool) -> void:
	save_checkpoint.call_deferred()
	for f in fighters:
		if f and is_instance_valid(f) and f.has_method("stop_cutscene_walk"):
			f.stop_cutscene_walk(skipped)
	in_cutscene = false
	_cut_wait = 0.0
	attack_queued = false
	special_queued = false

	if act == 4 and _cut_id.begins_with("act4_"):
		act_four.finish_cutscene(_cut_id)
		return
	if act == 3 and _cut_id.begins_with("act3_"):
		act_three.finish_cutscene(_cut_id)
		return
	if act == 2 and _cut_id.begins_with("act2_"):
		act_two.finish_cutscene(_cut_id)
		return
	if _cut_id == "intro":
		flow = "prologue_duel"
		hud.apply_settings()
		banner("DEFEAT MALREC'S SENTRIES")
	elif _cut_id == "s2_pre":
		flow = "marching"
		march_timer = 0.4
		hud.apply_settings()
		_begin_boss()
	elif _cut_id == "s2_post":
		hud.apply_settings()
		_enter_stage3()
	elif _cut_id == "s6_pre":
		flow = "marching"
		march_timer = 0.4
		hud.apply_settings()
		_begin_boss()
	elif _cut_id == "s6_post":
		hud.apply_settings()
		_enter_stage7()
	elif _cut_id == "s7_pre":
		flow = "marching"
		march_timer = 0.4
		hud.apply_settings()
		_begin_boss()
	elif _cut_id == "s7_post":
		hud.apply_settings()
		_enter_stage8()
	elif _cut_id == "s8_pre":
		flow = "marching"
		march_timer = 0.4
		hud.apply_settings()
		_begin_boss()
	elif _cut_id == "s8_post":
		hud.apply_settings()
		_enter_stage9()
	elif _cut_id == "s9_pre":
		flow = "marching"
		march_timer = 0.2
		hud.apply_settings()
		_begin_boss()
	elif _cut_id == "s9_post":
		hud.apply_settings()
		_enter_stage10()
	elif _cut_id == "s10_post":
		hud.apply_settings()
		_warp_to_village()
	elif _cut_id == "village_oath":
		hud.apply_settings()
		_finish_act_one()
	elif _cut_id == "village_talk":
		flow = "village"
		stage_limit = VILLAGE_RIGHT + 120.0
		hud.apply_settings()
		if village_quest:
			banner("QUEST  -  THE EAST GATE  -  DRIVE VAEL OFF")
	elif _cut_id == "dragon_victory":
		_enter_stage4()
	elif _cut_id == "s4_intro":
		hud.apply_settings()
		_prepare_war_camp()
	elif _cut_id == "succession":
		flow = _cut_return_flow if not _cut_return_flow.is_empty() else "marching"
		hud.bind_heroes()
		hud.apply_settings()
		if player and is_instance_valid(player):
			banner("%s CARRIES THE OATH!" % str(player.display_name).to_upper())
	elif _cut_id == "ambush":
		_spawn_reinforcement_heroes(true)
		for f in fighters:
			if f and is_instance_valid(f) and f.has_method("stop_cutscene_walk"):
				f.stop_cutscene_walk(true)
		_empower_all_heroes()
		flow = "ambush_battle"
		hud.bind_heroes()
		hud.apply_settings()
		banner("STAGE 1 - VARDIM ROAD   -   PRESS [K] OATH SKILL!")


func _make_hero(cid: String, idx: int, x: float, d: float, as_player: bool) -> Node:
	var fighter = FighterScript.new()
	fighter.game = self
	fighter.char_id = cid
	fighter.team = 0
	fighter.hero_index = idx
	fighter.is_player = as_player
	fighter.pos_x = x
	fighter.depth = d
	fighter.facing = 1.0
	world.add_child(fighter)
	fighters.append(fighter)
	heroes.append(fighter)
	return fighter


func _make_enemy(x: float, d: float, face: float, prevent_surrender: bool, cid := "enemy1") -> Node:
	var fighter = FighterScript.new()
	fighter.game = self
	fighter.char_id = cid
	fighter.team = 1
	fighter.no_surrender = prevent_surrender
	fighter.pos_x = x
	fighter.depth = d
	fighter.facing = face
	world.add_child(fighter)
	fighters.append(fighter)
	return fighter


# ---------------------------------------------------------------------------
# Camera, Environment & Stage Flow
# ---------------------------------------------------------------------------

func _build_camera() -> void:
	cam = Camera2D.new()
	cam.enabled = true
	add_child(cam)


func _cam_min_x() -> float:
	var half_w := get_viewport().get_visible_rect().size.x * 0.5
	return STAGE_LEFT + maxf(half_w - 70.0, 200.0)


func _cam_max_x() -> float:
	var half_w := get_viewport().get_visible_rect().size.x * 0.5
	return stage_limit - maxf(half_w - 70.0, 200.0)


func _sync_camera(shake: Vector2) -> void:
	var view := get_viewport().get_visible_rect()
	var vsize := view.size
	var px_step := 0.0
	var render_cam_x := cam_x + shake.x
	var render_cam_y := vsize.y * 0.5 + shake.y
	if Session.pixel_filter_mode > 0 and vsize.x > 1.0:
		var grid_w := 540.0 if Session.pixel_filter_mode == 1 else 360.0
		px_step = vsize.x / grid_w
		# Snap camera scroll to whole virtual pixels so ground texels never drift in/out of phase
		render_cam_x = roundf(render_cam_x / px_step) * px_step
		render_cam_y = roundf(render_cam_y / px_step) * px_step
	if cam:
		cam.position = Vector2(render_cam_x, render_cam_y)
	if embers:
		embers.position = Vector2(render_cam_x, play_bottom + 28.0)
	bg.position = Vector2.ZERO
	bg.size = vsize
	if bg_mat:
		bg_mat.set_shader_parameter("cam_x", render_cam_x)
		bg_mat.set_shader_parameter("view_size", vsize)
		bg_mat.set_shader_parameter("stage_len", STAGE_RIGHT)
		bg_mat.set_shader_parameter("pixel_snap", px_step)


func _build_forest() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 40917
	var tree_defs := [
		{"tex": TreeTex1, "off": Vector2(0.5, -201.0)},
		{"tex": TreeTex2, "off": Vector2(13.0, -225.0)},
		{"tex": TreeTex3, "off": Vector2(2.5, -197.0)},
	]

	# Band 1: Gothic back-forest treeline along the horizon
	var x := -160.0
	while x < STAGE_RIGHT + 260.0:
		var def: Dictionary = tree_defs[rng.randi() % tree_defs.size()]
		var sc := rng.randf_range(0.52, 0.72)
		var flip := -1.0 if rng.randf() < 0.5 else 1.0
		var y := play_top - rng.randf_range(12.0, 36.0)
		var shade := rng.randf_range(0.46, 0.62)
		_spawn_tree(world, def, Vector2(x, y), sc, flip, Color(shade * 0.95, shade * 0.92, shade * 1.08, 0.95), -1, true)
		x += rng.randf_range(190.0, 320.0)

	# Band 2: roadside trees. Through Ashfen the trees give way to three house designs.
	x = 180.0
	var house_i := 0
	while x < STAGE_RIGHT - 120.0:
		if x >= VILLAGE_LEFT - 40.0 and x <= VILLAGE_RIGHT + 40.0:
			var houses := [HouseTimber, HouseThatch, HouseStone]
			_spawn_house(Vector2(x, depth_to_y(0.18)), houses[house_i % houses.size()])
			house_i += 1
			if house_i % 2 == 0:
				var yard: Dictionary = tree_defs[house_i % tree_defs.size()]
				_spawn_tree(world, yard, Vector2(x + 200.0, depth_to_y(0.04)), 0.66, 1.0, Color(0.72, 0.78, 0.66, 1.0), -1, true)
			x += 520.0
			continue
		var def: Dictionary = tree_defs[rng.randi() % tree_defs.size()]
		var sc := rng.randf_range(0.72, 0.92)
		var flip := -1.0 if rng.randf() < 0.5 else 1.0
		var d := rng.randf_range(0.01, 0.11)
		var y := depth_to_y(d)
		var shade := rng.randf_range(0.80, 0.95)
		_spawn_tree(world, def, Vector2(x, y), sc, flip, Color(shade, shade * 0.97, shade * 1.04, 1.0), 0, true)
		x += rng.randf_range(330.0, 520.0)

	# Band 3: Subtle bottom-edge foreground canopy silhouettes
	x = 920.0
	while x < STAGE_RIGHT - 260.0:
		var def: Dictionary = tree_defs[rng.randi() % tree_defs.size()]
		var sc := rng.randf_range(0.82, 0.98)
		var flip := -1.0 if rng.randf() < 0.5 else 1.0
		var y := play_bottom + rng.randf_range(155.0, 190.0)
		_spawn_tree(fg_layer, def, Vector2(x, y), sc, flip, Color(0.14, 0.12, 0.20, 0.42), 0, false)
		x += rng.randf_range(760.0, 1080.0)


func _spawn_house(pos: Vector2, tex: Texture2D) -> void:
	var holder := Node2D.new()
	holder.position = pos
	holder.z_index = 0
	campaign.add_obstacle(pos, Vector2(150.0, 32.0))
	var spr := Sprite2D.new()
	spr.texture = tex
	spr.centered = true
	spr.offset = Vector2(0, -tex.get_height() * 0.5)
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	holder.add_child(spr)
	world.add_child(holder)


func _spawn_tree(parent: Node, def: Dictionary, pos: Vector2, sc: float, flip: float, tint: Color, z_idx: int, cast_shadow: bool) -> void:
	var holder := Node2D.new()
	holder.position = pos
	holder.z_index = z_idx
	if parent == world and z_idx == 0:
		campaign.add_obstacle(pos, Vector2(28.0 * sc, 16.0 * sc))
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
	if pos.x > STAGE7_END:
		tint = Color(tint.r * 1.12, tint.g * 0.9, tint.b * 0.42, tint.a)
	elif pos.x > STAGE6_END:
		tint = Color(tint.r * 1.05, tint.g * 0.82, tint.b * 0.42, tint.a)
	elif pos.x > STAGE5_END:
		tint = Color(tint.r * 1.08, tint.g * 0.62, tint.b * 0.32, tint.a)
	elif pos.x > STAGE1_END:
		tint = Color(tint.r * 0.42, tint.g * 0.78, tint.b * 0.55, tint.a)
	spr.modulate = tint
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	holder.add_child(spr)
	parent.add_child(holder)


func _keep_enemies_engaged(delta: float) -> void:
	var half_w := get_viewport().get_visible_rect().size.x * 0.5
	for f in fighters:
		if f.dead or f.team != 1:
			continue
		var dist_cam := float(f.pos_x) - cam_x
		if absf(dist_cam) > half_w + 320.0:
			f.pos_x = move_toward(float(f.pos_x), cam_x + signf(dist_cam) * (half_w + 80.0), 260.0 * delta)


func progress_text() -> String:
	if act == 4:
		return "GOLD %dG - RECLAMATION %d/3" % [gold, act4_chapter + 1]
	if act == 3:
		var siege_total: int = PatchManager.act3_content.get("chapters", []).size()
		var shown: int = mini(act3_chapter + 1, maxi(siege_total, 1))
		return "GOLD %dG - RED SIEGE %d/%d" % [gold, shown, maxi(siege_total, 1)]
	if act == 2:
		return "GOLD %dG - BLACKWATER %d/3" % [gold,act2_chapter+1]
	var px := float(player.pos_x) if (player and is_instance_valid(player)) else cam_x
	var pct := int(round(clampf((px - STAGE_LEFT) / (STAGE_RIGHT - STAGE_LEFT), 0.0, 1.0) * 100.0))
	return "GOLD %dG   -   Vardim %d%%" % [gold, pct]


func toggle_pause() -> void:
	if war_camp_open:
		return
	set_paused_state(not paused)


func set_paused_state(next: bool) -> void:
	if phase != "play":
		paused = false
	else:
		paused = next
	attack_queued = false
	special_queued = false
	switch_queued = false
	touch_attack_held = false
	if embers:
		embers.speed_scale = 0.0 if paused else 1.0
	if sfx:
		sfx.play("ui")
	if hud:
		hud.set_pause_visible(paused)
	if paused:
		save_checkpoint()


func apply_and_save_settings() -> void:
	_apply_settings()
	_save_settings()


func _apply_settings() -> void:
	if hud_mode == "full":
		hud_mode = "party"
	match fx_alpha_level:
		"low":
			fx_alpha_mul = 0.55
		"normal":
			fx_alpha_mul = 0.95
		_:
			fx_alpha_mul = 1.22
	if sfx:
		sfx.set_sfx_volume(sfx_vol)
		sfx.set_bgm_volume(bgm_vol)
	if hud and hud.has_method("apply_settings"):
		hud.apply_settings()


func _load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) != OK:
		return
	var loaded_hud := str(cfg.get_value("ui", "hud_mode", hud_mode))
	hud_mode = "party" if loaded_hud == "full" else loaded_hud
	fx_alpha_level = str(cfg.get_value("fx", "fx_alpha_level", fx_alpha_level))
	range_indicator_mode = str(cfg.get_value("fx", "range_indicator_mode", range_indicator_mode))
	shake_scale = float(cfg.get_value("fx", "shake_scale", shake_scale))
	sfx_vol = float(cfg.get_value("audio", "sfx_vol", sfx_vol))
	bgm_vol = float(cfg.get_value("audio", "bgm_vol", bgm_vol))
	touch_mode = str(cfg.get_value("input", "touch_mode", touch_mode))
	difficulty = clampi(int(cfg.get_value("game", "difficulty", 1)), 0, 2)


func _save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("ui", "hud_mode", hud_mode)
	cfg.set_value("fx", "fx_alpha_level", fx_alpha_level)
	cfg.set_value("fx", "range_indicator_mode", range_indicator_mode)
	cfg.set_value("fx", "shake_scale", shake_scale)
	cfg.set_value("audio", "sfx_vol", sfx_vol)
	cfg.set_value("audio", "bgm_vol", bgm_vol)
	cfg.set_value("input", "touch_mode", touch_mode)
	cfg.set_value("game", "difficulty", difficulty)
	cfg.save(SETTINGS_PATH)


func _stage_wave_sizes() -> Array:
	if stage == 9:
		return [6]
	if stage == 8:
		return S8_WAVES
	if stage == 7:
		return S7_WAVES
	if stage == 6:
		return S6_WAVES
	if stage == 5:
		return S5_WAVES
	if stage == 3:
		return S3_WAVES
	if stage == 2:
		return S2_WAVES
	return WAVE_SIZES


func _stage_wave_triggers() -> Array:
	if stage == 9:
		return [37800.0]
	if stage == 8:
		return S8_TRIGGERS
	if stage == 7:
		return S7_TRIGGERS
	if stage == 6:
		return S6_TRIGGERS
	if stage == 5:
		return S5_TRIGGERS
	if stage == 3:
		return S3_TRIGGERS
	if stage == 2:
		return S2_TRIGGERS
	return WAVE_TRIGGERS


func _stage_boss_x() -> float:
	if stage == 9:
		return 38400.0
	if stage == 8:
		return S8_BOSS_X
	if stage == 7:
		return S7_BOSS_X
	if stage == 6:
		return S6_BOSS_X
	if stage == 5:
		return S5_BOSS_X
	if stage == 3:
		return S3_BOSS_X
	if stage == 2:
		return S2_BOSS_X
	return BOSS_TRIGGER_X


func _begin_wave(from_camp := false) -> void:
	if act == 4:
		act_four.begin_wave(from_camp)
		return
	if act == 3:
		act_three.begin_wave(from_camp)
		return
	if act == 2:
		act_two.begin_wave(from_camp)
		return
	if wave == 2 and not from_camp:
		_prepare_war_camp()
		return
	wave += 1
	var sizes: Array = _stage_wave_sizes()
	pending = campaign.enemy_strength(int(sizes[wave - 1]))
	flow = "spawning"
	spawn_timer = 0.30
	if stage == 9:
		banner("STAGE 9  -  ASHFEN LANE %d" % wave)
	elif stage == 8:
		banner("STAGE 8  -  MINT WARDENS %d" % wave)
	elif stage == 7:
		banner("STAGE 7  -  SPIRE CHOIR %d" % wave)
	elif stage == 6:
		banner("STAGE 6  -  FOUNDRY WATCH %d" % wave)
	elif stage == 5:
		banner("STAGE 5  -  BLACK KEEP VANGUARD %d" % wave)
	elif stage == 3:
		banner("STAGE 3  -  OSSUARY LEGION WAVE %d" % wave)
	elif stage == 2:
		banner("STAGE 2  -  CLOISTER WAVE %d" % wave)
	else:
		banner("STAGE 1  -  GARRISON WAVE %d" % wave)


func _prepare_war_camp() -> void:
	if flow == "approach_camp" or war_camp_open:
		return
	var px: float = float(player.pos_x) if is_instance_valid(player) else cam_x
	camp_x = minf(maxf(px + get_viewport_rect().size.x * 0.70, cam_x + get_viewport_rect().size.x * 0.5 + 320.0), stage_limit - 320.0)
	stage_limit = maxf(stage_limit, camp_x + 360.0)
	flow = "approach_camp"
	paused = false
	pending = 0
	_show_world_camp()
	banner("WAR CAMP AHEAD - WALK TO THE TENT ENTRANCE")
	save_checkpoint()


func _show_world_camp() -> void:
	if not is_instance_valid(_camp_sprite):
		_camp_sprite = Sprite2D.new()
		_camp_sprite.texture = preload("res://art/sprites/camp/war_camp.png")
		_camp_sprite.offset.y = -_camp_sprite.texture.get_height() * 0.5
		_camp_sprite.scale = Vector2.ONE * (600.0 / _camp_sprite.texture.get_width())
		world.add_child(_camp_sprite)
		_camp_sprite.hide()
	_camp_sprite.position = Vector2(camp_x, depth_to_y(camp_depth))
	if not _camp_sprite.visible:
		_camp_sprite.modulate.a = 0.0
		create_tween().tween_property(_camp_sprite,"modulate:a",1.0,0.8)
	_camp_sprite.visible = true


func _at_camp_entrance() -> bool:
	return is_instance_valid(player) and not player.dead and absf(float(player.pos_x) - camp_x) <= 82.0 and absf(float(player.depth) - camp_depth) <= 0.14


func _tick_camp_approach() -> void:
	_show_world_camp()
	if _at_camp_entrance():
		_open_wave3_war_camp()


func _open_wave3_war_camp() -> void:
	if flow != "approach_camp" or not _at_camp_entrance() or war_camp_open:
		return
	if not army_initialized:
		army_initialized = true
		recruited_army.clear()
		for i in 5:
			recruited_army.append(1)
	else:
		recruited_army.clear()
		for f in fighters.duplicate():
			if is_instance_valid(f) and f.is_conscript and not f.dead:
				recruited_army.append(f.unit_level)
				fighters.erase(f)
				f.queue_free()
	_claim_camp_funding()
	war_camp_open = true
	paused = true
	flow = "war_camp"
	if embers:
		embers.speed_scale = 0.0
	sfx.play("recruit")
	if hud and hud.has_method("set_war_camp_visible"):
		hud.set_war_camp_visible(true)
	save_checkpoint()


func army_capacity() -> int:
	return MAX_BLUE_ARMY


func camp_recruit_budget() -> int:
	var recruits := 15 if stage <= 3 else (20 if stage <= 6 else (25 if stage <= 8 else 30))
	return recruits * int(BLUE_SOLDIER_TIERS[0]["cost"])


func _claim_camp_funding() -> void:
	var round_id := "%d:%d" % [stage, wave]
	if round_id in camp_funding_claims:
		return
	camp_funding_claims.append(round_id)
	gold += camp_recruit_budget()


func army_upgrade_index() -> int:
	for level in [1, 2]:
		var index := recruited_army.find(level)
		if index >= 0:
			return index
	return -1


func army_upgrade_cost() -> int:
	var index := army_upgrade_index()
	return (80 if recruited_army[index] == 1 else 120) if index >= 0 else 0


func upgrade_army_soldier() -> bool:
	var index := army_upgrade_index()
	if not war_camp_open or index < 0 or gold < army_upgrade_cost():
		return false
	gold -= army_upgrade_cost()
	recruited_army[index] += 1
	save_checkpoint()
	sfx.play("coin")
	return true


static func blue_soldier_char_id(level: int) -> String:
	return "ally2" if level == 2 else "ally1"


func recruit_blue_soldier(level: int) -> bool:
	if not war_camp_open:
		return false
	if recruited_army.size() >= army_capacity():
		return false
	var idx := clampi(level - 1, 0, BLUE_SOLDIER_TIERS.size() - 1)
	var tier: Dictionary = BLUE_SOLDIER_TIERS[idx]
	var cost := int(tier["cost"])
	if gold < cost:
		return false
	gold -= cost
	recruited_army.append(int(tier["level"]))
	save_checkpoint()
	sfx.play("coin")
	return true


func launch_wave3_war() -> void:
	if not war_camp_open:
		return
	war_camp_open = false
	paused = false
	if is_instance_valid(_camp_sprite):
		_camp_sprite.hide()
	if embers:
		embers.speed_scale = 1.0
	if hud and hud.has_method("set_war_camp_visible"):
		hud.set_war_camp_visible(false)


	var anchor_x := clampf(float(player.pos_x) if (player and is_instance_valid(player)) else cam_x, STAGE_LEFT + 600.0, stage_limit - 720.0)
	# Spread Blue Vardim Soldiers across 3 wide skirmish corridors (North, Center, South)
	var total_blue := recruited_army.size()
	for i in total_blue:
		var lv := recruited_army[i]
		var lane := i % 3
		var rank := i / 3
		var lane_d: float = float([0.20, 0.52, 0.82][lane]) + randf_range(-0.06, 0.06)
		var sx := clampf(anchor_x - 85.0 - float(rank) * 95.0 - float(lane) * 28.0 + randf_range(-22.0, 22.0), STAGE_LEFT + 30.0, stage_limit - 200.0)
		var d := clampf(lane_d, 0.10, 0.90)
		var ally := _make_enemy(sx, d, 1.0, true, blue_soldier_char_id(lv))
		ally.configure_blue_soldier(lv)
		fx.aura_burst(ally.position, Color(0.32, 0.78, 1.0), 75.0)

	recruited_army.clear() # Troops are now deployed actors, not a second reserve.
	if stage not in [1, 4]:
		_begin_wave(true)
		save_checkpoint()
		return
	wave = 3

	# Spread Red Ashblade Soldiers across matching wide skirmish corridors
	var enemy_total: int = campaign.enemy_strength(13) - (2 if stage == 4 else 1)
	for i in enemy_total:
		var lane := i % 3
		var rank := i / 3
		var lane_d: float = float([0.18, 0.50, 0.82][lane]) + randf_range(-0.07, 0.07)
		var ex := clampf(anchor_x + 230.0 + float(rank) * 110.0 + float(lane) * 32.0 + randf_range(-24.0, 24.0), STAGE_LEFT + 260.0, stage_limit - 40.0)
		var d := clampf(lane_d, 0.10, 0.90)
		_make_enemy(ex, d, -1.0, true, "enemy1")

	if stage == 4:
		_begin_stage4_twin_bosses(anchor_x)
	else:
		_begin_boss()
		banner("WAVE 3  -  THE BATTLE OF VARDIM  -  DEFEAT MALREC!")


func spawn_gold_drop(x: float, d: float, amount: int) -> void:
	var coin = GoldDropScript.new()
	coin.game = self
	coin.pos_x = x
	coin.depth = d
	coin.value = amount
	world.add_child(coin)


func collect_gold(amount: int, pos: Vector2) -> void:
	gold += amount
	sfx.play("coin")
	fx.text(pos, "+%dG" % amount, Color(1.0, 0.88, 0.34))


func use_potion(kind: String, pct: float, cost: int) -> bool:
	var recipient: Node = heal_target if is_instance_valid(heal_target) and not heal_target.dead else player
	if recipient == null or not is_instance_valid(recipient) or recipient.dead:
		return false
	if gold < cost:
		banner("Not enough Gold (%dG needed)" % cost)
		return false
	if kind == "hp":
		if recipient.hp >= recipient.max_hp - 0.5:
			banner("HP is already full")
			return false
		gold -= cost
		var gain: float = float(recipient.max_hp) * pct
		recipient.hp = minf(float(recipient.max_hp), float(recipient.hp) + gain)
		sfx.play("potion")
		fx.aura_burst(recipient.position, Color(0.95, 0.32, 0.36), 95.0)
		fx.text(recipient.position, "+%d%% HP" % int(round(pct * 100.0)), Color(1.0, 0.52, 0.52))
		return true
	else:
		if recipient.meter >= 99.5:
			banner("Mana is already full")
			return false
		gold -= cost
		recipient.meter = minf(100.0, recipient.meter + 100.0 * pct)
		sfx.play("potion")
		fx.aura_burst(recipient.position, Color(0.32, 0.72, 1.0), 95.0)
		fx.text(recipient.position, "+%d%% MP" % int(round(pct * 100.0)), Color(0.55, 0.88, 1.0))
		return true


func trigger_shield_skill() -> bool:
	if not skill_mode_unlocked or paused or in_cutscene or shield_cd > 0.0:
		return false
	if player == null or not is_instance_valid(player) or player.dead:
		return false
	shield_cd = RELIC_COOLDOWN
	player.shield_t = 8.0
	for h in heroes:
		if h and is_instance_valid(h) and not h.dead and h != player:
			h.shield_t = maxf(float(h.shield_t), 5.0)
	sfx.play("shield")
	fx.aura_burst(player.position, Color(0.45, 0.88, 1.0), 145.0)
	banner("AEGIS WARD  -  ALPHA SHIELD ACTIVE")
	return true


func trigger_ranged_slash_skill() -> bool:
	if not skill_mode_unlocked or paused or in_cutscene or ranged_slash_cd > 0.0:
		return false
	if player == null or not is_instance_valid(player) or player.dead:
		return false
	ranged_slash_cd = RELIC_COOLDOWN
	player.ranged_slash_t = 10.0
	spawn_slash_wave(player, float(player.dmg) * 1.45, Color(0.98, 0.44, 0.58))
	sfx.play("special")
	fx.aura_burst(player.position, Color(0.98, 0.44, 0.58), 130.0)
	banner("ASTRAL EDGE  -  RANGED SLASH ACTIVE")
	return true


func spawn_slash_wave(shooter: Node, dmg: float, col: Color) -> void:
	var wave_proj = SlashWaveScript.new()
	wave_proj.game = self
	wave_proj.shooter = shooter
	wave_proj.dir = shooter.facing
	wave_proj.dmg = dmg
	wave_proj.team = shooter.team
	wave_proj.depth = shooter.depth
	wave_proj.color = col
	wave_proj.position = Vector2(float(shooter.pos_x) + float(shooter.facing) * 44.0, depth_to_y(float(shooter.depth)))
	world.add_child(wave_proj)


func _begin_boss() -> void:
	flow = "boss"
	boss_started = true
	sfx.play_boss_bgm()
	if stage == 9:
		banner("VAEL  -  THE WYRMLANCE")
	elif stage == 8:
		banner("THE MINTWYRM  -  DIE-BEAST OF THE PRESS")
	elif stage == 7:
		banner("SOLUN  -  CHOIR-MAGE OF THE SPIRE")
	elif stage == 6:
		banner("YSOLD  -  BELL-WARDEN OF THE FOUNDRY")
	elif stage == 5:
		banner("LORD VEYRON  -  THE CRIMSON VISOR")
	elif stage == 2:
		banner("LORD HALVEN  -  OATHBREAKER OF THE CLOISTER")
	else:
		banner("WARLORD MALREC  -  USURPER OF VARDIM")
	sfx.play("boom")
	add_shake(8.0)
	var half_w := get_viewport().get_visible_rect().size.x * 0.5
	var spawn_x := clampf(cam_x + half_w - 70.0, STAGE_LEFT + 420.0, stage_limit - 60.0)
	if player and absf(spawn_x - float(player.pos_x)) < 220.0:
		spawn_x = clampf(float(player.pos_x) + 360.0, STAGE_LEFT + 320.0, stage_limit - 60.0)
	var fighter = FighterScript.new()
	fighter.game = self
	fighter.char_id = "boss7" if stage == 9 else ("boss6" if stage == 8 else ("boss4" if stage == 7 else ("boss3" if stage == 6 else ("boss5" if stage == 5 else ("boss2" if stage == 2 else "boss1")))))
	fighter.team = 1
	fighter.is_boss = true
	fighter.pos_x = spawn_x
	fighter.depth = 0.56
	fighter.facing = -1.0
	world.add_child(fighter)
	fighters.append(fighter)
	boss = fighter


func _begin_stage4_twin_bosses(anchor_x: float) -> void:
	flow = "boss"
	boss_started = true
	sfx.play_boss_bgm()
	sfx.play("boom")
	add_shake(11.0)
	var specs := [
		{"name": "Warlord Krag", "title": "Frontline Butcher", "dx": 420.0, "d": 0.32},
		{"name": "Warlord Varn", "title": "Iron Reaver", "dx": 520.0, "d": 0.74},
	]
	for spec in specs:
		var f = FighterScript.new()
		f.game = self
		f.char_id = "boss1"
		f.custom_name = str(spec["name"])
		f.custom_title = str(spec["title"])
		f.team = 1
		f.is_boss = true
		f.pos_x = clampf(anchor_x + float(spec["dx"]), STAGE_LEFT + 420.0, stage_limit - 60.0)
		f.depth = float(spec["d"])
		f.facing = -1.0
		world.add_child(f)
		fighters.append(f)
		boss = f
	banner("STAGE 4  -  FRONTLINE CLASH  -  DEFEAT BOTH WARLORDS!")


func _spawn_soldier() -> void:
	var half_w := get_viewport().get_visible_rect().size.x * 0.5
	var left_edge := cam_x - half_w - 28.0
	var right_edge := cam_x + half_w + 28.0
	_spawn_flip = not _spawn_flip
	var from_left := _spawn_flip if randf() < 0.65 else false
	if left_edge < STAGE_LEFT + 30.0:
		from_left = false
	elif right_edge > stage_limit - 30.0:
		from_left = true
	var sx := clampf(left_edge if from_left else right_edge, STAGE_LEFT + 18.0, stage_limit - 18.0)
	var d := randf_range(0.16, 0.88)
	if absf(d - _last_spawn_depth) < 0.22:
		d = fposmod(d + 0.38, 0.74) + 0.14
	_last_spawn_depth = d
	var cid := "enemy1"
	if stage == 6:
		cid = "enemy3"
	elif stage == 9:
		cid = "enemy6"
	elif stage == 8:
		cid = "enemy5"
	elif stage == 7:
		cid = "enemy4"
	elif stage == 3 or (stage == 5 and randf() < 0.45):
		cid = "skel1"
	elif stage == 2 or (stage == 5 and randf() < 0.5):
		cid = "enemy2"
	_make_enemy(sx, d, 1.0 if from_left else -1.0, cid == "skel1", cid)


func spawn_arrow(shooter: Node, dmg: float, depth_off: float, speed_mul: float, pierce_count := 0, spell := false, flame := false, ink := false, beacon := false) -> void:
	var arrow = ArrowScript.new()
	arrow.game = self
	arrow.shooter = shooter
	arrow.dir = shooter.facing
	arrow.dmg = dmg
	arrow.team = shooter.team
	arrow.pierce = pierce_count
	arrow.spell = spell
	arrow.flame = flame
	arrow.ink = ink
	arrow.beacon = beacon
	arrow.depth = clampf(shooter.depth + depth_off, 0.05, 0.95)
	arrow.speed = 820.0 * speed_mul
	arrow.position = Vector2(shooter.pos_x + shooter.facing * 46.0, depth_to_y(arrow.depth))
	world.add_child(arrow)


func depth_to_y(depth: float) -> float:
	return lerpf(play_top, play_bottom, depth)


func read_move() -> Vector2:
	if paused or in_cutscene:
		return Vector2.ZERO
	var stick := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var touch: Vector2 = hud.read_touch()
	if touch.length() > stick.length():
		return touch
	return stick


func consume_attack() -> bool:
	if paused or in_cutscene:
		attack_queued = false
		return false
	var pressed := attack_queued or Input.is_action_just_pressed("attack")
	attack_queued = false
	return pressed


func attack_held() -> bool:
	if paused or in_cutscene:
		return false
	return touch_attack_held or Input.is_action_pressed("attack") or attack_queued


func consume_special() -> bool:
	if paused or in_cutscene:
		special_queued = false
		return false
	var pressed := special_queued or Input.is_action_just_pressed("special")
	special_queued = false
	return pressed


func _on_joy_changed(device: int, connected: bool) -> void:
	if connected:
		banner("GAMEPAD CONNECTED  -  %s" % Input.get_joy_name(device).to_upper())
	else:
		banner("GAMEPAD DISCONNECTED")


func switch_hero() -> void:
	var living := living_heroes()
	if living.size() < 2:
		return
	var index := living.find(player)
	if index < 0:
		index = 0
	select_hero(living[(index + 1) % living.size()])


func switch_hero_prev() -> void:
	var living := living_heroes()
	if living.size() < 2:
		return
	var index := living.find(player)
	if index < 0:
		index = 0
	select_hero(living[(index - 1 + living.size()) % living.size()])


func select_hero(hero: Node) -> void:
	if hero == null or hero.dead:
		return
	_set_player(hero)
	banner(player.display_name + "   -   " + player.title)


func _set_player(hero: Node) -> void:
	if player and is_instance_valid(player):
		player.is_player = false
	player = hero
	hero.is_player = true


func living_heroes() -> Array:
	var living: Array = []
	for hero in heroes:
		if not hero.dead:
			living.append(hero)
	return living


func nearest_living_hero(from: Node) -> Node:
	var best: Node = null
	var best_d := 1.0e12
	for hero in heroes:
		if hero.dead:
			continue
		var dist := absf(hero.pos_x - from.pos_x) + absf(hero.depth - from.depth) * 240.0
		if dist < best_d:
			best_d = dist
			best = hero
	if best:
		return best
	for fighter in fighters:
		if fighter.team == 0 and not fighter.dead:
			return fighter
	return null


func enemy_count() -> int:
	var count := 0
	for fighter in fighters:
		if fighter.team == 1 and not fighter.dead and not fighter.is_boss:
			count += 1
	return count


func recruit_count() -> int:
	var count := 0
	for fighter in fighters:
		if fighter.is_recruit and not fighter.dead:
			count += 1
	return count


func can_recruit() -> bool:
	return skill_mode_unlocked and recruit_count() < 3


func mark_recruit() -> void:
	# Record surrendered living enemies in reserve pool for future hero promotions
	for f in fighters:
		if is_instance_valid(f) and f.is_recruit and not f.dead and not f.is_undead:
			if ally_reserve_pool.size() < 12:
				ally_reserve_pool.append(str(f.char_id))
				break


func try_revive_nearest() -> bool:
	if player == null or not is_instance_valid(player) or player.dead:
		return false
	var best: Node = null
	var best_d := 190.0
	for h in heroes:
		if not is_instance_valid(h) or not h.can_revive():
			continue
		var dist := absf(float(h.pos_x) - float(player.pos_x)) + absf(float(h.depth) - float(player.depth)) * 220.0
		if dist < best_d:
			best_d = dist
			best = h
	if best:
		return revive_hero(best)
	# Also inform player if standing next to a shattered hero
	for h in heroes:
		if is_instance_valid(h) and h.dead and h.gibbed:
			var dist := absf(float(h.pos_x) - float(player.pos_x)) + absf(float(h.depth) - float(player.depth)) * 220.0
			if dist < 190.0:
				banner("%s WAS SHATTERED  -  CANNOT BE REVIVED" % str(h.display_name).to_upper())
				return false
	return false


func revive_hero(hero: Node) -> bool:
	if hero == null or not is_instance_valid(hero):
		return false
	if hero.gibbed:
		banner("%s WAS SHATTERED  -  CANNOT BE REVIVED" % str(hero.display_name).to_upper())
		return false
	if not hero.revive(0.65):
		return false
	banner("%s RETURNS TO THE FIGHT!" % str(hero.display_name).to_upper())
	save_checkpoint()
	return true


func _promote_ally_into_slot(slot_idx: int) -> Node:
	if slot_idx < 0:
		return null
	# Prefer a living Blue Vardim Soldier or Captured Enemy Ally currently on the field
	var candidate: Node = null
	for f in fighters:
		if is_instance_valid(f) and not f.dead and f.team == 0 and (f.is_conscript or f.is_recruit) and not f.is_undead:
			candidate = f
			ally_reserve_pool.erase(str(f.char_id))
			break
	if candidate == null and not ally_reserve_pool.is_empty():
		var cid := str(ally_reserve_pool.pop_back())
		var sx := float(player.pos_x) - 110.0 if (player and is_instance_valid(player)) else cam_x - 100.0
		candidate = _make_enemy(clampf(sx, STAGE_LEFT + 30.0, stage_limit - 30.0), 0.54, 1.0, true, cid)
		candidate.team = 0
	if candidate == null and not recruited_army.is_empty():
		var lv: int = int(recruited_army.pop_back())
		var sx := float(player.pos_x) - 110.0 if (player and is_instance_valid(player)) else cam_x - 100.0
		candidate = _make_enemy(clampf(sx, STAGE_LEFT + 30.0, stage_limit - 30.0), 0.54, 1.0, true, blue_soldier_char_id(lv))
		candidate.configure_blue_soldier(lv)
	if candidate == null:
		return null

	var picked := _pick_random_name(str(candidate.char_id))
	if candidate.is_promoted or candidate.char_id.begins_with("hero"):
		candidate.hero_index = slot_idx
		candidate.is_recruit = false
	else:
		candidate.promote_to_hero(slot_idx, str(picked["name"]), str(picked["title"]))
	if slot_idx < heroes.size():
		heroes[slot_idx].hero_index = -1
		heroes[slot_idx].is_player = false
		heroes[slot_idx] = candidate
	else:
		heroes.append(candidate)
	heroes.sort_custom(func(a, b): return a.hero_index < b.hero_index)
	if hud:
		hud.bind_heroes()
	banner("%s (%s) JOINS THE MAIN PARTY!" % [str(candidate.display_name).to_upper(), str(candidate.title).to_upper()])
	return candidate


func _begin_succession_cutscene(fallen_name: String, new_leader: Node) -> void:
	_cut_return_flow = flow
	flow = "succession_cutscene"
	_cut_id = "succession"
	in_cutscene = true
	_cut_cam_x = cam_x
	var lname := str(new_leader.display_name).to_upper()
	var ltitle := str(new_leader.title)
	var lcid := str(new_leader.char_id)
	var lcol: Color = new_leader.aura_color
	_cut_steps = [
		{
			"chapter": "THE OATH ENDURES  -  A NEW LEADER RISES",
			"speaker": "%s  -  %s" % [lname, ltitle],
			"text": "%s will not return to this battle. We must carry on, but the oath of Vardim does not die with one blade." % fallen_name,
			"cid": lcid,
			"color": lcol,
		},
		{
			"chapter": "THE OATH ENDURES  -  A NEW LEADER RISES",
			"speaker": "%s  -  %s" % [lname, ltitle],
			"text": "I will carry %s's will from here! Rally to me, brothers and sisters  -  we finish this march for Vardim!" % fallen_name,
			"cid": lcid,
			"color": lcol,
		},
	]
	_cut_step = -1
	_advance_to_next_cut_step()


func fallen_kael() -> Node:
	for hero in heroes:
		if is_instance_valid(hero) and hero.char_id == "hero1" and hero.dead and not hero.gibbed and not hero.oath_abandoned:
			return hero
	return null


func carry_on_without_kael() -> void:
	var kael := fallen_kael()
	if kael == null or in_cutscene or paused or living_heroes().is_empty():
		return
	kael.oath_abandoned = true
	var leader: Node = player if is_instance_valid(player) and not player.dead else living_heroes()[0]
	main_hero_index = int(leader.hero_index)
	_set_player(leader)
	_begin_succession_cutscene("Kael", leader)


func on_hero_dead(hero: Node) -> void:
	if scripted_doom:
		return
	var was_protagonist: bool = (hero.char_id == "hero1" or hero.hero_index == main_hero_index)
	var fallen_name := str(hero.display_name)
	var slot_idx: int = int(hero.hero_index)

	if hero.gibbed:
		banner("%s SHATTERED  -  PERMANENT LOSS" % fallen_name.to_upper())
		# Try promoting a recruited Blue Soldier or captured Ally into this party slot!
		var promoted := _promote_ally_into_slot(slot_idx)
		var living := living_heroes()
		if living.is_empty():
			_start_ending("lose")
			return
		if hero == player or was_protagonist:
			var next_lead: Node = living[0]
			main_hero_index = int(next_lead.hero_index)
			_set_player(next_lead)
			if was_protagonist:
				_begin_succession_cutscene(fallen_name, next_lead)
				return
			banner(player.display_name + " takes the lead")
		if promoted:
			save_checkpoint()
		return

	# Non-shattered corpse: can be revived!
	banner("%s HAS FALLEN  -  PRESS [E] NEAR CORPSE TO REVIVE" % fallen_name.to_upper())
	if living_heroes().is_empty():
		_start_ending("lose")
		return
	if hero == player:
		_set_player(living_heroes()[0])
		banner(player.display_name + " takes the lead")


func _enter_stage3() -> void:
	stage = 3
	stage_limit = STAGE3_END
	boss_started = false
	boss = null
	_clear_bone_dragon()
	wave = 0
	flow = "marching"
	march_timer = 3.2
	if bg_mat:
		bg_mat.set_shader_parameter("cloister", 1.0)
	sfx.play_stage_bgm(3)
	banner("STAGE 3  -  THE ASHEN OSSUARY (UNDEAD LEGION)")
	save_checkpoint()
	print("STAGE3_READY")


func _begin_stage3_dragon_boss() -> void:
	if bone_dragon != null and is_instance_valid(bone_dragon):
		return
	flow = "boss_dragon"
	boss_started = true
	boss = null
	sfx.play_boss_bgm()
	banner("THREE-HEADED BONE HYDRA  -  SHATTER ALL 3 SKULLS!")
	sfx.play("boom")
	add_shake(12.0)
	var view_w := get_viewport().get_visible_rect().size.x
	bone_dragon = BoneDragonScript.new()
	bone_dragon.game = self
	bone_dragon.anchor_x = cam_x + view_w * 0.5 - 32.0
	world.add_child(bone_dragon)
	save_checkpoint()


func _enter_stage4() -> void:
	stage = 4
	stage_limit = STAGE4_END
	boss_started = false
	boss = null
	_clear_bone_dragon()
	wave = 0
	if bg_mat:
		bg_mat.set_shader_parameter("cloister", 0.0)
	sfx.play_stage_bgm(4)
	_begin_stage4_cutscene()
	print("STAGE4_READY")


func _begin_stage4_cutscene() -> void:
	flow = "s4_intro"
	_cut_id = "s4_intro"
	in_cutscene = true
	_cut_cam_x = cam_x
	var lead_name := str(player.display_name).to_upper() if (player and is_instance_valid(player)) else "KAEL"
	var lead_title := str(player.title) if (player and is_instance_valid(player)) else "Oathblade"
	var lead_cid := str(player.char_id) if (player and is_instance_valid(player)) else "hero1"
	var lead_col: Color = player.aura_color if (player and is_instance_valid(player)) else Color(0.48, 0.82, 1.0)
	_cut_steps = [
		{
			"chapter": "STAGE 4  -  THE VARDIM FRONTLINE",
			"speaker": "%s  -  %s" % [lead_name, lead_title],
			"text": "Smoke on the ridge  -  we have reached the frontline! Two of Malrec's Warlord commanders are rallying their iron host right ahead of us.",
			"cid": lead_cid,
			"color": lead_col,
		},
		{
			"chapter": "STAGE 4  -  THE VARDIM FRONTLINE",
			"speaker": "WARLORD KRAG  -  Frontline Butcher",
			"text": "Sound the horns! Both warbands advance together! Crush Vardim's remnants before they breach the inner keep!",
			"cid": "boss1",
			"color": Color(1.0, 0.34, 0.22),
			"flip": true,
		},
		{
			"chapter": "STAGE 4  -  THE VARDIM FRONTLINE",
			"speaker": "%s  -  %s" % [lead_name, lead_title],
			"text": "We have no time to lose  -  muster our Blue Vardim legions now and break both Warlords on this field!",
			"cid": lead_cid,
			"color": lead_col,
		},
	]
	_cut_step = -1
	_advance_to_next_cut_step()


func _enter_stage5() -> void:
	stage = 5
	stage_limit = STAGE5_END
	boss_started = false
	boss = null
	_clear_bone_dragon()
	wave = 0
	flow = "marching"
	march_timer = 3.2
	if bg_mat:
		bg_mat.set_shader_parameter("cloister", 1.0)
	sfx.play_stage_bgm(5)
	banner("STAGE 5  -  THE BLACK KNIGHT'S KEEP")
	save_checkpoint()
	print("STAGE5_READY")


func _set_arena_look() -> void:
	if bg_mat == null:
		return
	bg_mat.set_shader_parameter("foundry", 1.0 if stage == 6 else 0.0)
	bg_mat.set_shader_parameter("spire", 1.0 if stage == 7 else 0.0)
	bg_mat.set_shader_parameter("mint", 1.0 if stage == 8 else 0.0)
	bg_mat.set_shader_parameter("village", 1.0 if stage == 9 else (0.45 if stage == 10 else 0.0))


func _enter_stage6() -> void:
	stage = 6
	stage_limit = STAGE6_END
	boss_started = false
	boss = null
	_clear_bone_dragon()
	wave = 0
	flow = "marching"
	march_timer = 3.2
	if bg_mat:
		bg_mat.set_shader_parameter("cloister", 0.0)
	_set_arena_look()
	sfx.play_stage_bgm(6)
	banner("STAGE 6  -  THE BELLFOUNDRY")
	save_checkpoint()
	print("STAGE6_READY")


func _begin_stage6_pre_boss() -> void:
	flow = "s6_pre_boss"
	_cut_id = "s6_pre"
	in_cutscene = true
	_cut_cam_x = cam_x
	_cut_steps = [
		{"chapter": "STAGE 6  -  THE BELLFOUNDRY", "speaker": "SERA  -  Ashbow", "text": "The foundry is still hot. These were Vardim's bells. Someone poured the city's voice into weapons.", "cid": "hero3", "color": Color(0.42, 0.95, 0.88)},
		{"chapter": "STAGE 6  -  THE BELLFOUNDRY", "speaker": "BRYNN  -  Warhammer", "text": "My hammer knows this floor. It was struck here to seal a gate, not to count corpses.", "cid": "hero2", "color": Color(1.0, 0.64, 0.28)},
		{"chapter": "STAGE 6  -  THE BELLFOUNDRY", "speaker": "KAEL  -  Oathblade", "text": "Then we are late to every promise we made on the road.", "cid": "hero1", "color": Color(0.48, 0.82, 1.0)},
		{"chapter": "STAGE 6  -  THE BELLFOUNDRY", "speaker": "YSOLD  -  Bell-Warden", "text": "The last bell is mine. You will not have the city's voice. I rang it against the red host until the fire took the rope.", "cid": "boss3", "color": Color(0.95, 0.55, 0.22), "flip": true},
		{"chapter": "STAGE 6  -  THE BELLFOUNDRY", "speaker": "DORAN  -  Spear", "text": "She is not Malrec's. Do not cut her as if she were.", "cid": "hero4", "color": Color(0.60, 1.0, 0.72)},
	]
	_cut_step = -1
	_advance_to_next_cut_step()


func _begin_stage6_post_boss() -> void:
	flow = "s6_post_boss"
	_cut_id = "s6_post"
	in_cutscene = true
	_cut_cam_x = cam_x
	_cut_steps = [
		{"chapter": "STAGE 6  -  AFTER THE FOUNDRY", "speaker": "BRYNN  -  Warhammer", "text": "The bell cracked when I set the seal down. It answered. The hammer remembers what it was for.", "cid": "hero2", "color": Color(1.0, 0.64, 0.28)},
		{"chapter": "STAGE 6  -  AFTER THE FOUNDRY", "speaker": "SERA  -  Ashbow", "text": "The wire on her bow is a signal cord. My brother wore one in the red host. He is still ahead of us.", "cid": "hero3", "color": Color(0.42, 0.95, 0.88)},
		{"chapter": "STAGE 6  -  AFTER THE FOUNDRY", "speaker": "KAEL  -  Oathblade", "text": "Then the keep was not the end. Veyron was a door.", "cid": "hero1", "color": Color(0.48, 0.82, 1.0)},
		{"chapter": "STAGE 6  -  AFTER THE FOUNDRY", "speaker": "DORAN  -  Spear", "text": "Up the spire. The light there is wrong, and someone is still keeping a book.", "cid": "hero4", "color": Color(0.60, 1.0, 0.72)},
	]
	_cut_step = -1
	_advance_to_next_cut_step()


func _enter_stage7() -> void:
	stage = 7
	stage_limit = STAGE7_END
	boss_started = false
	boss = null
	_clear_bone_dragon()
	wave = 0
	flow = "marching"
	march_timer = 3.2
	if bg_mat:
		bg_mat.set_shader_parameter("cloister", 0.0)
	_set_arena_look()
	sfx.play_stage_bgm(7)
	banner("STAGE 7  -  THE ECLIPSE SPIRE")
	save_checkpoint()
	print("STAGE7_READY")


func _enter_stage8() -> void:
	stage = 8
	stage_limit = STAGE8_END
	boss_started = false
	boss = null
	_clear_bone_dragon()
	wave = 0
	flow = "marching"
	march_timer = 3.2
	if bg_mat:
		bg_mat.set_shader_parameter("cloister", 0.0)
	_set_arena_look()
	sfx.play_stage_bgm(8)
	banner("STAGE 8  -  THE MINT UNDER THE KEEP")
	save_checkpoint()
	print("STAGE8_READY")


func _enter_stage9() -> void:
	stage = 9
	stage_limit = VILLAGE_RIGHT
	boss_started = false
	boss = null
	_clear_bone_dragon()
	giant = null
	wave = 0
	village_quest = false
	flow = "village"
	if bg_mat:
		bg_mat.set_shader_parameter("cloister", 0.0)
	_set_arena_look()
	sfx.play_stage_bgm(9)
	_spawn_villagers()
	if player:
		player.pos_x = VILLAGE_LEFT + 180.0
		cam_x = float(player.pos_x) + 80.0
	banner("ASHFEN  -  WALK THE LANE AND SPEAK WITH NESSA")
	save_checkpoint()
	print("STAGE9_READY")


func _spawn_villagers() -> void:
	if not villagers.is_empty():
		return
	var specs := [
		{"who": "nessa", "name": "Nessa", "tool": "stick", "elder": true, "x": 35240.0, "depth": 0.40},
		{"who": "bram", "name": "Bram", "tool": "rake", "elder": false, "x": 35620.0, "depth": 0.46},
		{"who": "mera", "name": "Mera", "tool": "broom", "elder": false, "x": 35940.0, "depth": 0.42},
		{"who": "torv", "name": "Torv", "tool": "staff", "elder": false, "x": 36280.0, "depth": 0.48},
		{"who": "lira", "name": "Lira", "tool": "hoe", "elder": false, "x": 36620.0, "depth": 0.40},
		{"who": "edrick", "name": "Edrick", "tool": "pitchfork", "elder": false, "x": 36880.0, "depth": 0.46},
	]
	for spec in specs:
		var npc = VillagerScript.new()
		npc.game = self
		npc.who = str(spec["who"])
		npc.display_name = str(spec["name"])
		npc.tool_name = str(spec["tool"])
		npc.is_elder = bool(spec["elder"])
		npc.pos_x = float(spec["x"])
		npc.left_x = float(spec["x"]) - 140.0
		npc.right_x = float(spec["x"]) + 160.0
		npc.depth = float(spec["depth"])
		world.add_child(npc)
		villagers.append(npc)


func _nearest_villager() -> Node:
	var best: Node = null
	var best_d := 86.0
	if player == null:
		return null
	for npc in villagers:
		if npc == null or not is_instance_valid(npc) or npc.dead:
			continue
		var dist := absf(float(player.pos_x) - float(npc.pos_x))
		if dist < best_d:
			best_d = dist
			best = npc
	return best


func _tick_village() -> void:
	if not village_quest:
		for npc in villagers:
			if npc.is_elder and is_instance_valid(player) and absf(player.pos_x - npc.pos_x) < 150.0:
				_talk_to(npc)
				return
	if player and float(player.pos_x) > VILLAGE_RIGHT - 80.0 and village_quest:
		_begin_stage9_fight()
		return
	if consume_attack():
		var npc := _nearest_villager()
		if npc:
			_talk_to(npc)
		elif player:
			player.start_attack()


func _talk_to(npc: Node) -> void:
	flow = "village_talk"
	_cut_id = "village_talk"
	in_cutscene = true
	_cut_cam_x = cam_x
	if npc.is_elder and not village_quest:
		_cut_steps = [
			{"chapter": "ASHFEN", "speaker": "NESSA  -  Elder", "text": "You came from the keep with blood on your boots. A dragon-rider has been burning our lane. His name is Vael.", "cid": "villager_nessa", "color": Color(0.86, 0.72, 0.48)},
			{"chapter": "ASHFEN", "speaker": "KAEL  -  Oathblade", "text": "The mint is broken. We were walking east, toward the barracks and a brother still in red.", "cid": "hero1", "color": Color(0.48, 0.82, 1.0)},
			{"chapter": "ASHFEN", "speaker": "NESSA  -  Elder", "text": "Then take this as your road. Drive Vael off the east gate. We have rakes and sticks. He has a dragon.", "cid": "villager_nessa", "color": Color(0.86, 0.72, 0.48)},
			{"chapter": "ASHFEN", "speaker": "BRYNN  -  Warhammer", "text": "Rakes will not reach a wyrm. We will.", "cid": "hero2", "color": Color(1.0, 0.64, 0.28)},
		]
		village_quest = true
	elif npc.is_elder:
		_cut_steps = [
			{"chapter": "ASHFEN", "speaker": "NESSA  -  Elder", "text": "The east gate. Vael waits past the last house. We will stay outside, in front of the houses.", "cid": "villager_nessa", "color": Color(0.86, 0.72, 0.48)},
		]
	else:
		_cut_steps = [
			{"chapter": "ASHFEN", "speaker": "%s" % str(npc.display_name).to_upper(), "text": "I keep a %s because it is what I have. If he comes into the lane, I will still stand here." % str(npc.tool_name), "cid": "villager_" + npc.who, "color": Color(0.75, 0.7, 0.55)},
		]
	_cut_step = -1
	_advance_to_next_cut_step()


func _begin_stage9_fight() -> void:
	stage_limit = STAGE9_END
	flow = "s9_pre_boss"
	_cut_id = "s9_pre"
	in_cutscene = true
	_cut_cam_x = cam_x
	_cut_steps = [
		{"chapter": "STAGE 9  -  THE EAST GATE", "speaker": "SERA  -  Ashbow", "text": "That is not my brother. Vael rides something that still has all four legs.", "cid": "hero3", "color": Color(0.42, 0.95, 0.88)},
		{"chapter": "STAGE 9  -  THE EAST GATE", "speaker": "VAEL  -  Wyrmlance", "text": "Ashfen pays in roofs. Stand aside, or the wyrm takes the lane and the people in it.", "cid": "boss7", "color": Color(0.95, 0.45, 0.12), "flip": true},
		{"chapter": "STAGE 9  -  THE EAST GATE", "speaker": "DORAN  -  Spear", "text": "We do not stand aside. And we do not match a dragon with a spear point.", "cid": "hero4", "color": Color(0.60, 1.0, 0.72)},
		{"chapter": "STAGE 9  -  THE EAST GATE", "speaker": "KAEL  -  Oathblade", "text": "Nessa asked. The east gate holds.", "cid": "hero1", "color": Color(0.48, 0.82, 1.0)},
	]
	_cut_step = -1
	_advance_to_next_cut_step()
	_spawn_ash_hands()
	wave = 1


func _spawn_ash_hands() -> void:
	var base_x := float(player.pos_x) + 280.0 if player else VILLAGE_RIGHT + 200.0
	for i in 6:
		var ex := base_x + float(i % 3) * 70.0
		var d := 0.35 + float(i / 3) * 0.3
		_make_enemy(ex, d, -1.0, true, "enemy6")


func _begin_stage9_post_boss() -> void:
	flow = "s9_post_boss"
	_cut_id = "s9_post"
	in_cutscene = true
	_cut_cam_x = cam_x
	_cut_steps = [
		{"chapter": "STAGE 9  -  AFTER VAEL", "speaker": "BRYNN  -  Warhammer", "text": "The rider is down. The dragon is down. The lane is still standing.", "cid": "hero2", "color": Color(1.0, 0.64, 0.28)},
		{"chapter": "STAGE 9  -  AFTER VAEL", "speaker": "SERA  -  Ashbow", "text": "Listen. The ground is still moving. Something bigger was walking behind him.", "cid": "hero3", "color": Color(0.42, 0.95, 0.88)},
		{"chapter": "STAGE 9  -  AFTER VAEL", "speaker": "DORAN  -  Spear", "text": "From the east. It is not a man on a horse.", "cid": "hero4", "color": Color(0.60, 1.0, 0.72)},
	]
	_cut_step = -1
	_advance_to_next_cut_step()


func _enter_stage10() -> void:
	stage = 10
	stage_limit = STAGE10_END
	boss_started = true
	boss = null
	flow = "giant"
	if player:
		player.pos_x = minf(float(player.pos_x), STAGE9_END - 200.0)
		cam_x = float(player.pos_x) + 120.0
	_set_arena_look()
	sfx.play_boss_bgm()
	giant = GiantScript.new()
	giant.game = self
	world.add_child(giant)
	boss = giant
	banner("MORV  -  THE GOLDMASK")
	save_checkpoint()
	print("STAGE10_READY")


func on_giant_dead() -> void:
	flow = "s10_post"
	_cut_id = "s10_post"
	in_cutscene = true
	_cut_cam_x = cam_x
	_cut_steps = [
		{"chapter": "STAGE 10  -  AFTER MORV", "speaker": "SERA  -  Ashbow", "text": "Pity him.", "cid": "hero3", "color": Color(0.42, 0.95, 0.88)},
		{"chapter": "STAGE 10  -  AFTER MORV", "speaker": "BRYNN  -  Warhammer", "text": "Pity him. But no mercy.", "cid": "hero2", "color": Color(1.0, 0.64, 0.28)},
		{"chapter": "STAGE 10  -  AFTER MORV", "speaker": "KAEL  -  Oathblade", "text": "What will we face tomorrow?", "cid": "hero1", "color": Color(0.48, 0.82, 1.0)},
		{"chapter": "STAGE 10  -  AFTER MORV", "speaker": "DORAN  -  Spear", "text": "We will not learn it out here. The village is behind us. We go back.", "cid": "hero4", "color": Color(0.60, 1.0, 0.72)},
	]
	_cut_step = -1
	_advance_to_next_cut_step()


func _warp_to_village() -> void:
	stage = 9
	stage_limit = VILLAGE_RIGHT
	flow = "village_return"
	in_cutscene = false
	boss = null
	if is_instance_valid(giant):
		giant.queue_free()
	giant = null
	_spawn_villagers()
	for npc in villagers:
		npc.visible = true
		npc.set_process(true)
		npc._draw_frame(0.0)
	cam_x = 35200.0
	for hero in heroes:
		if is_instance_valid(hero) and not hero.dead:
			hero.pos_x = 35020.0 + float(hero.hero_index) * 38.0
			hero.depth = 0.54 + float(hero.hero_index) * 0.04
			hero.stop_cutscene_walk()
			hero._sync(1.0)
	if is_instance_valid(player):
		player.pos_x = 35020.0
	_update_bounds()
	_set_arena_look()
	_sync_camera(Vector2.ZERO)
	banner("ASHFEN - SPEAK WITH NESSA [E / Y] OR ATTACK NEAR HER")
	save_checkpoint()
	print("VILLAGE_RETURN")


func _tick_village_return() -> void:
	var npc := _nearest_villager()
	if npc and (Input.is_action_just_pressed("revive") or consume_attack()):
		_begin_village_epilogue()


func _begin_village_epilogue() -> void:
	banner("")
	flow = "village_epilogue"
	_cut_id = "village_oath"
	in_cutscene = true
	_cut_cam_x = cam_x
	_cut_steps = [
		{"chapter":"ASHFEN - THE NIGHT AFTER", "speaker":"NESSA - ELDER", "cid":"villager_nessa", "text":"You brought our people home. Sit by the fire. For one night, let the road carry its own dead.", "color":Color(0.86,0.72,0.48)},
		{"chapter":"ASHFEN - THE NIGHT AFTER", "speaker":"THE COMPANY", "cid":"hero1", "party_line":true, "text":"Morv will not return. But that gold mask was a seal, not a crown. Who put it on him?", "color":Color(0.48,0.82,1.0)},
		{"chapter":"ASHFEN - THE BROKEN CROSS", "speaker":"BRAM", "cid":"villager_bram", "text":"His cross split when it struck the road. I found this inside: a strip of silver, marked with seven bells. One has gone dark.", "color":Color(0.82,0.72,0.5)},
		{"chapter":"ASHFEN - THE BROKEN CROSS", "speaker":"EDRICK", "cid":"villager_edrick", "text":"The bells of Saint Orra. My father guarded that monastery, beyond Blackwater. They sealed something beneath it before Vardim had a king.", "color":Color(0.82,0.72,0.5)},
		{"chapter":"ASHFEN - THE MISSING CARAVAN", "speaker":"MERA", "cid":"villager_mera", "text":"Three nights ago, a northern caravan stopped here. No merchants. No goods. Only locked wagons, and children calling through the boards.", "color":Color(0.7,0.78,0.62)},
		{"chapter":"ASHFEN - THE MISSING CARAVAN", "speaker":"TORV", "cid":"villager_torv", "text":"Their riders wore no king's colors. A black sun was stitched over every heart. They took the old road to Blackwater.", "color":Color(0.7,0.78,0.62)},
		{"chapter":"ASHFEN - THE SECOND BELL", "speaker":"LIRA", "cid":"villager_lira", "text":"And when the giant fell, the dry well began to ring. Listen. It is ringing again.", "color":Color(0.7,0.78,0.62)},
		{"chapter":"ASHFEN - THE SECOND BELL", "speaker":"THE COMPANY", "cid":"hero3", "party_line":true, "text":"We thought we were breaking an army. We may have broken the first lock. Those children cannot wait for us to understand the rest.", "color":Color(0.42,0.95,0.88)},
		{"chapter":"ASHFEN - AN OATH KEPT", "speaker":"NESSA - ELDER", "cid":"villager_nessa", "text":"Then take our lanterns. We will mend the gate and keep watch. You gave us tonight. Bring those children their tomorrow.", "color":Color(0.86,0.72,0.48)},
		{"chapter":"ASHFEN - AN OATH KEPT", "speaker":"THE COMPANY", "cid":"hero2", "party_line":true, "text":"We leave at first light. Count the living, tend the wounded, and keep a place at the fire for everyone we bring back.", "color":Color(1.0,0.64,0.28)},
		{"chapter":"ACT II - THE BELLS OF BLACKWATER", "speaker":"THE COMPANY", "cid":"hero4", "party_line":true, "text":"Six bells remain. This time, we find out who is ringing them.", "color":Color(0.60,1.0,0.72)},
	]
	_cut_step = -1
	_advance_to_next_cut_step()


func _finish_act_one() -> void:
	if phase == "epilogue":
		return
	in_cutscene = false
	act_one_complete = true
	flow = "village_return"
	save_checkpoint()
	phase = "epilogue"
	flow = "done"
	attack_queued = false
	special_queued = false
	var end_card := preload("res://scripts/act_ending.gd").new()
	end_card.game = self
	add_child(end_card)


func _begin_stage8_pre_boss() -> void:
	flow = "s8_pre_boss"
	_cut_id = "s8_pre"
	in_cutscene = true
	_cut_cam_x = cam_x
	_cut_steps = [
		{"chapter": "STAGE 8  -  THE MINT UNDER THE KEEP", "speaker": "KAEL  -  Oathblade", "text": "The road goes under the keep. Solun named the mint, and the dies are still striking.", "cid": "hero1", "color": Color(0.48, 0.82, 1.0)},
		{"chapter": "STAGE 8  -  THE MINT UNDER THE KEEP", "speaker": "SERA  -  Ashbow", "text": "Four blank pages, and a purse that still pays the blue host. I will not let that coin stay unnamed.", "cid": "hero3", "color": Color(0.42, 0.95, 0.88)},
		{"chapter": "STAGE 8  -  THE MINT UNDER THE KEEP", "speaker": "BRYNN  -  Warhammer", "text": "Then we break the press. Not the soldiers who took the pay.", "cid": "hero2", "color": Color(1.0, 0.64, 0.28)},
		{"chapter": "STAGE 8  -  THE MINT UNDER THE KEEP", "speaker": "HASK  -  Coin-Warden", "text": "Calde is gone. She fed the press until the press ate her and kept her hunger.", "cid": "enemy5", "color": Color(0.95, 0.72, 0.28), "flip": true},
		{"chapter": "STAGE 8  -  THE MINT UNDER THE KEEP", "speaker": "DORAN  -  Spear", "text": "It is not a man. Do not meet it with a matched blade.", "cid": "hero4", "color": Color(0.60, 1.0, 0.72)},
	]
	_cut_step = -1
	_advance_to_next_cut_step()


func _begin_stage8_post_boss() -> void:
	flow = "s8_post_boss"
	_cut_id = "s8_post"
	in_cutscene = true
	_cut_cam_x = cam_x
	_cut_steps = [
		{"chapter": "STAGE 8  -  AFTER THE MINT", "speaker": "BRYNN  -  Warhammer", "text": "The dies are cracked. It died still hungry.", "cid": "hero2", "color": Color(1.0, 0.64, 0.28)},
		{"chapter": "STAGE 8  -  AFTER THE MINT", "speaker": "SERA  -  Ashbow", "text": "The pages are still blank. The army upstairs is still holding Malrec's gold.", "cid": "hero3", "color": Color(0.42, 0.95, 0.88)},
		{"chapter": "STAGE 8  -  AFTER THE MINT", "speaker": "KAEL  -  Oathblade", "text": "We do not pay them again. If I cannot rise, you carry the oath.", "cid": "hero1", "color": Color(0.48, 0.82, 1.0)},
		{"chapter": "STAGE 8  -  AFTER THE MINT", "speaker": "DORAN  -  Spear", "text": "The east lane is burning. Ashfen stands between us and the barracks, and your brother is still wearing red.", "cid": "hero4", "color": Color(0.60, 1.0, 0.72)},
	]
	_cut_step = -1
	_advance_to_next_cut_step()


func _begin_stage7_pre_boss() -> void:
	flow = "s7_pre_boss"
	_cut_id = "s7_pre"
	in_cutscene = true
	_cut_cam_x = cam_x
	_cut_steps = [
		{"chapter": "STAGE 7  -  THE ECLIPSE SPIRE", "speaker": "SOLUN  -  Choir-Mage", "text": "You spent Malrec's gold to buy a blue army. Every coin was struck with his face. They are sworn to the mint, not to you.", "cid": "boss4", "color": Color(0.95, 0.78, 0.34), "flip": true},
		{"chapter": "STAGE 7  -  THE ECLIPSE SPIRE", "speaker": "KAEL  -  Oathblade", "text": "Then I will spend no more of it on blood.", "cid": "hero1", "color": Color(0.48, 0.82, 1.0)},
		{"chapter": "STAGE 7  -  THE ECLIPSE SPIRE", "speaker": "DORAN  -  Spear", "text": "I will not match your staff. A spear that answers every blade becomes the blade.", "cid": "hero4", "color": Color(0.60, 1.0, 0.72)},
		{"chapter": "STAGE 7  -  THE ECLIPSE SPIRE", "speaker": "SERA  -  Ashbow", "text": "Your book already has our names. Say them, and be done.", "cid": "hero3", "color": Color(0.42, 0.95, 0.88)},
		{"chapter": "STAGE 7  -  THE ECLIPSE SPIRE", "speaker": "BRYNN  -  Warhammer", "text": "Say them. Then we close the book.", "cid": "hero2", "color": Color(1.0, 0.64, 0.28)},
	]
	_cut_step = -1
	_advance_to_next_cut_step()


func _begin_stage7_post_boss() -> void:
	flow = "s7_post_boss"
	_cut_id = "s7_post"
	in_cutscene = true
	_cut_cam_x = cam_x
	_cut_steps = [
		{"chapter": "STAGE 7  -  AFTER THE SPIRE", "speaker": "SERA  -  Ashbow", "text": "Four blank pages. One for each of us. He crossed the city out and left us the space.", "cid": "hero3", "color": Color(0.42, 0.95, 0.88)},
		{"chapter": "STAGE 7  -  AFTER THE SPIRE", "speaker": "KAEL  -  Oathblade", "text": "Halven said I abandoned the oath. He was not entirely wrong. I left the wall.", "cid": "hero1", "color": Color(0.48, 0.82, 1.0)},
		{"chapter": "STAGE 7  -  AFTER THE SPIRE", "speaker": "DORAN  -  Spear", "text": "I saw the gate sold. I held the wall because I was told to hold the wall.", "cid": "hero4", "color": Color(0.60, 1.0, 0.72)},
		{"chapter": "STAGE 7  -  AFTER THE SPIRE", "speaker": "BRYNN  -  Warhammer", "text": "Then the oath is not a city. It is the four of us refusing to repeat that night.", "cid": "hero2", "color": Color(1.0, 0.64, 0.28)},
		{"chapter": "STAGE 7  -  AFTER THE SPIRE", "speaker": "KAEL  -  Oathblade", "text": "The road goes on. The oath is not finished.", "cid": "hero1", "color": Color(0.48, 0.82, 1.0)},
	]
	_cut_step = -1
	_advance_to_next_cut_step()


func living_boss_count() -> int:
	var c := 0
	for f in fighters:
		if is_instance_valid(f) and f.is_boss and not f.dead:
			c += 1
	return c


func _enter_stage2() -> void:
	stage = 2
	stage_limit = STAGE2_END
	boss_started = false
	boss = null
	wave = 0
	flow = "marching"
	march_timer = 3.2
	if bg_mat:
		bg_mat.set_shader_parameter("cloister", 1.0)
	sfx.play_stage_bgm(2)
	banner("STAGE 2 - THE DROWNED CLOISTER")
	print("STAGE2_READY")


func _begin_stage2_pre_boss() -> void:
	flow = "s2_pre_boss"
	_cut_id = "s2_pre"
	in_cutscene = true
	_cut_cam_x = cam_x
	_cut_steps = [
		{"chapter": "STAGE 2  -  THE DROWNED CLOISTER", "speaker": "SERA  -  Ashbow", "text": "The water does not reflect the moon. Something older than Malrec is awake under the abbey.", "cid": "hero3", "color": Color(0.42, 0.95, 0.88)},
		{"chapter": "STAGE 2  -  THE DROWNED CLOISTER", "speaker": "KAEL  -  Oathblade", "text": "Veyra's witches kept this place, they did not serve the warlord. Halven broke his oath here.", "cid": "hero1", "color": Color(0.48, 0.82, 1.0)},
		{"chapter": "STAGE 2  -  THE DROWNED CLOISTER", "speaker": "BRYNN  -  Warhammer", "text": "Then we break him. I am tired of gates that only open onto another grave.", "cid": "hero2", "color": Color(1.0, 0.64, 0.28)},
		{"chapter": "STAGE 2  -  THE DROWNED CLOISTER", "speaker": "DORAN  -  Spear", "text": "He still carries a knight's sword. Do not meet that edge with your own.", "cid": "hero4", "color": Color(0.60, 1.0, 0.72)},
		{"chapter": "STAGE 2  -  THE DROWNED CLOISTER", "speaker": "HALVEN  -  Oathbreaker", "text": "I kept the oath you abandoned, Kael. The drowned will have their tithe.", "cid": "boss2", "color": Color(0.72, 0.45, 1.0)},
	]
	_cut_step = -1
	_advance_to_next_cut_step()


func _begin_stage2_post_boss() -> void:
	flow = "s2_post_boss"
	_cut_id = "s2_post"
	in_cutscene = true
	_cut_cam_x = cam_x
	_cut_steps = [
		{"chapter": "STAGE 2  -  AFTER THE CLOISTER", "speaker": "KAEL  -  Oathblade", "text": "The sword is down. Halven does not rise.", "cid": "hero1", "color": Color(0.48, 0.82, 1.0)},
		{"chapter": "STAGE 2  -  AFTER THE CLOISTER", "speaker": "SERA  -  Ashbow", "text": "The cloister is quiet. For the first time tonight, the water is only water.", "cid": "hero3", "color": Color(0.42, 0.95, 0.88)},
		{"chapter": "STAGE 2  -  AFTER THE CLOISTER", "speaker": "BRYNN  -  Warhammer", "text": "Two tyrants in one night. I want a road that actually ends.", "cid": "hero2", "color": Color(1.0, 0.64, 0.28)},
		{"chapter": "STAGE 2  -  AFTER THE CLOISTER", "speaker": "DORAN  -  Spear", "text": "It ends here. The gate of Vardim, and the abbey behind it.", "cid": "hero4", "color": Color(0.60, 1.0, 0.72)},
		{"chapter": "STAGE 2  -  AFTER THE CLOISTER", "speaker": "KAEL  -  Oathblade", "text": "Then we hold both. Fallen knights still stand.", "cid": "hero1", "color": Color(0.48, 0.82, 1.0)},
	]
	_cut_step = -1
	_advance_to_next_cut_step()


func _open_act3_chapter(chapter_name: String, ready_print: String) -> void:
	in_cutscene = false
	if hud:
		hud.show_cutscene_line("", "", "", null, Color.WHITE)
	_spawn_reinforcement_heroes(true)
	skill_mode_unlocked = true
	act = 3
	act2_complete = true
	act_one_complete = true
	if act_three == null:
		act_three = preload("res://scripts/act_three.gd").new()
		act_three.game = self
	# Resolve by name. The web build may hold a short chapter list, so a fixed
	# index would land on the wrong fight once a later chapter is appended.
	act3_chapter = act_three.chapter_index(chapter_name)
	act_three.setup(true)
	print(ready_print)


func _open_seal_forge() -> void:
	_open_act3_chapter("THE SEAL-FORGE", "STAGE21_READY")


func _open_wall_watch() -> void:
	_open_act3_chapter("THE WALL OF THE WATCH", "STAGE20_READY")


func _open_sold_gate() -> void:
	_open_act3_chapter("THE SOLD GATE", "STAGE19_READY")


func _open_signal_yard() -> void:
	_open_act3_chapter("THE SIGNAL YARD", "STAGE18_READY")


func _maybe_jump_stage2() -> void:
	var which := ""
	if OS.has_feature("web"):
		var hashed = JavaScriptBridge.eval("(location.hash||'')", true)
		which = str(hashed)
	elif OS.get_environment("FK_STAGE") in ["2", "3", "boss3", "4", "boss4", "5", "boss5", "6", "boss6", "7", "boss7", "8", "boss8", "9", "boss9", "10", "boss10", "18", "19", "20", "21"]:
		var ev := OS.get_environment("FK_STAGE")
		which = "#" + ev if ev.begins_with("boss") else ("#stage" + ev)
	if which == "#stage21" or which == "#forge":
		_open_seal_forge()
		return
	if which == "#stage20" or which == "#wall":
		_open_wall_watch()
		return
	if which == "#stage19" or which == "#gate":
		_open_sold_gate()
		return
	if which == "#stage18" or which == "#signal":
		_open_signal_yard()
		return
	if not which in ["#stage2", "#boss2", "#stage3", "#boss3", "#stage4", "#boss4", "#stage5", "#boss5", "#stage6", "#boss6", "#stage7", "#boss7", "#stage8", "#boss8", "#stage9", "#boss9", "#stage10", "#boss10"]:
		return
	in_cutscene = false
	if hud:
		hud.show_cutscene_line("", "", "", null, Color.WHITE)
	_spawn_reinforcement_heroes(true)
	skill_mode_unlocked = true
	if which == "#stage10" or which == "#boss10":
		if player:
			player.pos_x = 38600.0
			cam_x = float(player.pos_x) + 80.0
		_spawn_reinforcement_heroes(true)
		skill_mode_unlocked = true
		_enter_stage10()
	elif which == "#boss9":
		if player:
			player.pos_x = 37400.0
			cam_x = float(player.pos_x) + 80.0
		stage = 9
		stage_limit = STAGE9_END
		_spawn_villagers()
		_begin_stage9_fight()
		in_cutscene = false
		if hud:
			hud.show_cutscene_line("", "", "", null, Color.WHITE)
		_begin_boss()
		print("STAGE9_READY")
	elif which == "#stage9":
		_spawn_reinforcement_heroes(true)
		skill_mode_unlocked = true
		_enter_stage9()
	elif which == "#stage8" or which == "#boss8":
		if player:
			player.pos_x = 30200.0 if which == "#stage8" else 33200.0
			cam_x = float(player.pos_x) + 100.0
		_enter_stage8()
		if which == "#boss8":
			_s8_pre_boss = true
			_begin_boss()
		else:
			_begin_wave()
	elif which == "#stage7" or which == "#boss7":
		if player:
			player.pos_x = 25850.0 if which == "#stage7" else 28800.0
			cam_x = float(player.pos_x) + 100.0
		_enter_stage7()
		if which == "#boss7":
			_s7_pre_boss = true
			_begin_boss()
		else:
			_begin_wave()
	elif which == "#stage6" or which == "#boss6":
		if player:
			player.pos_x = 21650.0 if which == "#stage6" else 24400.0
			cam_x = float(player.pos_x) + 100.0
		_enter_stage6()
		if which == "#boss6":
			_s6_pre_boss = true
			_begin_boss()
		else:
			_begin_wave()
	elif which == "#stage5" or which == "#boss5":
		if player:
			player.pos_x = 17800.0 if which == "#stage5" else 20200.0
			cam_x = float(player.pos_x) + 100.0
		_enter_stage5()
		if which == "#boss5":
			_begin_boss()
		else:
			_begin_wave()
	elif which == "#stage4" or which == "#boss4":
		if player:
			player.pos_x = 14200.0
			cam_x = float(player.pos_x) + 100.0
		_enter_stage4()
		if which == "#boss4":
			in_cutscene = false
			if hud:
				hud.show_cutscene_line("", "", "", null, Color.WHITE)
			_prepare_war_camp()
	elif which == "#stage3" or which == "#boss3":
		if player:
			player.pos_x = 9200.0 if which == "#stage3" else 12100.0
			cam_x = float(player.pos_x) + 100.0
		_enter_stage3()
		if which == "#boss3":
			_begin_stage3_dragon_boss()
		else:
			_begin_wave()
	else:
		if player:
			player.pos_x = 5000.0
			cam_x = 5100.0
		_enter_stage2()
		_begin_wave()
		if which == "#boss2":
			_s2_pre_boss = true
			_begin_boss()
	if hud:
		hud.apply_settings()


func _begin_dragon_victory() -> void:
	if _cut_id == "dragon_victory" and in_cutscene:
		return
	flow = "dragon_victory"
	_cut_id = "dragon_victory"
	in_cutscene = true
	_cut_cam_x = cam_x
	_cut_steps = [
		{"chapter": "VICTORY - THE THREE-HEADED WYRM", "speaker": "THE COMPANY", "text": "All three skulls are broken. The bone dragon is defeated, and its fire finally fades.", "cid": str(player.char_id), "color": Color(1.0, 0.82, 0.40)},
		{"chapter": "VICTORY - THE ROAD OPENS", "speaker": str(player.display_name), "text": "We have prevailed. Gather the wounded and rally the company. The next battlefield awaits!", "cid": str(player.char_id), "color": player.aura_color},
	]
	_cut_step = -1
	_advance_to_next_cut_step()


func on_boss_dead() -> void:
	if act == 4:
		act_four.boss_dead()
		return
	if act == 3:
		act_three.boss_dead()
		return
	if act == 2:
		act_two.boss_dead()
		return
	boss_warn = null
	if stage == 4 and living_boss_count() > 0:
		banner("ONE WARLORD FALLS  -  FINISH THE SECOND!")
		return
	if stage == 1:
		_enter_stage2()
		return
	if stage == 2:
		if not _s2_post_boss:
			_s2_post_boss = true
			_begin_stage2_post_boss()
			return
		_enter_stage3()
		return
	if stage == 3:
		_begin_dragon_victory()
		return
	if stage == 4:
		_enter_stage5()
		return
	if stage == 5:
		_enter_stage6()
		return
	if stage == 6:
		if not _s6_post_boss:
			_s6_post_boss = true
			_begin_stage6_post_boss()
			return
		_enter_stage7()
		return
	if stage == 7:
		if not _s7_post_boss:
			_s7_post_boss = true
			_begin_stage7_post_boss()
			return
		_enter_stage8()
		return
	if stage == 8:
		if not _s8_post_boss:
			_s8_post_boss = true
			_begin_stage8_post_boss()
			return
		_enter_stage9()
		return
	if stage == 9:
		if not _s9_post_boss:
			_s9_post_boss = true
			_begin_stage9_post_boss()
			return
		_enter_stage10()
		return
	banner("THE CRIMSON VISOR FALLS  -  VARDIM IS FREE!")
	_start_ending("win")


func _start_ending(kind: String) -> void:
	if flow == "ending" or flow == "done" or phase != "play":
		return
	if paused:
		set_paused_state(false)
	ending = kind
	flow = "ending"
	end_timer = 1.35 if kind == "win" else 0.85
	if kind == "lose":
		banner("The company falls")


func note_hit(target: Node, from_melee: bool) -> void:
	sfx.play("hit")
	var tint := Color(1.0, 0.92, 0.72) if from_melee else Color(0.58, 0.96, 0.92)
	fx.spark(target.position, tint, from_melee and target.is_boss)
	add_shake(2.4 if from_melee else 1.4)
	add_hitstop(42 if from_melee else 24)
	if from_melee:
		Session.rumble(0.22, 0.30 if target.is_boss else 0.14, 0.08)


func add_hitstop(ms: int) -> void:
	_hitstop_until = maxi(_hitstop_until, Time.get_ticks_msec() + ms)


func add_shake(amount: float) -> void:
	shake_mag = maxf(shake_mag, amount)
	if amount >= 6.0:
		Session.rumble(0.35, minf(amount / 16.0, 0.85), 0.18)


func banner(text: String, direction := false) -> void:
	if hud:
		hud.show_banner(text, direction)


func flash(color: Color) -> void:
	if hud:
		hud.flash(color)


func wave_text() -> String:
	if act == 4:
		return "ACT IV - CH.%d - WAVE %d/3" % [act4_chapter + 1, wave]
	if act == 3:
		return "ACT III - CH.%d - WAVE %d/3" % [act3_chapter + 1, wave]
	if act == 2:
		return "ACT II - CH.%d - WAVE %d/3" % [act2_chapter + 1, wave]
	if flow == "approach_camp":
		return "WAR CAMP - WALK TO THE ENTRANCE"
	if boss_started and stage == 10:
		return "EDGE - MORV"
	if boss_started and stage == 9:
		return "GATE - VAEL"
	if boss_started and stage == 8:
		return "MINT - MINTWYRM"
	if boss_started and stage == 7:
		return "SPIRE - SOLUN"
	if boss_started and stage == 6:
		return "FOUNDRY - YSOLD"
	if boss_started and stage == 5:
		return "KEEP - CRIMSON VISOR"
	if boss_started and stage == 4:
		return "FRONTLINE - TWIN WARLORDS (%d/2)" % living_boss_count()
	if boss_started and stage == 3:
		var rem: int = bone_dragon.living_head_count() if (bone_dragon and is_instance_valid(bone_dragon)) else 0
		return "OSSUARY - BONE HYDRA (%d/3)" % rem
	if boss_started and stage == 2:
		return "CLOISTER - HALVEN"
	if boss_started:
		return "VARDIM GATE - BOSS"
	if stage == 10:
		return "STAGE 10 - THE GOLDMASK"
	if stage == 9:
		if flow == "village" or flow == "village_return":
			return "ASHFEN - VILLAGE" if not village_quest else "ASHFEN - QUEST"
		return "STAGE 9 - EAST GATE"
	if stage == 8:
		if wave <= 0:
			return "STAGE 8 - THE MINT"
		return "Stage 8 - Wave %d/%d" % [wave, S8_WAVES.size()]
	if stage == 7:
		if wave <= 0:
			return "STAGE 7 - ECLIPSE SPIRE"
		return "Stage 7 - Wave %d/%d" % [wave, S7_WAVES.size()]
	if stage == 6:
		if wave <= 0:
			return "STAGE 6 - BELLFOUNDRY"
		return "Stage 6 - Wave %d/%d" % [wave, S6_WAVES.size()]
	if stage == 5:
		if wave <= 0:
			return "STAGE 5 - BLACK KEEP"
		return "Stage 5 - Wave %d/%d" % [wave, S5_WAVES.size()]
	if stage == 4:
		return "STAGE 4 - VARDIM FRONTLINE"
	if stage == 3:
		if wave <= 0:
			return "STAGE 3 - ASHEN OSSUARY"
		return "Stage 3 - Wave %d/%d" % [wave, S3_WAVES.size()]
	if stage == 2:
		if wave <= 0:
			return "STAGE 2 - DROWNED CLOISTER"
		return "Stage 2 - Wave %d/%d" % [wave, S2_WAVES.size()]
	if flow == "prologue_duel" or flow == "prologue_aftermath":
		return "PROLOGUE"
	if flow == "ambush_battle":
		return "STAGE 1 - AMBUSH (%d)" % enemy_count()
	if wave <= 0:
		return "STAGE 1 - VARDIM ROAD"
	return "Stage 1 - Wave %d/%d" % [wave, WAVE_SIZES.size()]


func restart() -> void:
	paused = false
	in_cutscene = false
	Session.start_new()


func return_to_title() -> void:
	save_checkpoint()
	Session.go(Session.TITLE)


func save_checkpoint() -> void:
	var closing_act3 := flow == "a3_complete"
	if not closing_act3 and (in_cutscene or phase != "play" or flow in ["ending", "done"] or living_heroes().is_empty()):
		return
	var data := {"version": 2, "actors": [], "ally_reserve_pool": ally_reserve_pool.duplicate(), "recruited_army": recruited_army.duplicate()}
	for key in [
		"stage", "stage_limit", "flow", "wave", "pending", "spawn_timer",
		"clear_timer", "march_timer", "boss_started", "cam_x", "gold", "camp_x", "camp_depth",
		"main_hero_index", "skill_mode_unlocked", "_companions_spawned", "_ambush_spawned",
		"_s6_pre_boss", "_s6_post_boss", "_s7_pre_boss", "_s7_post_boss",
		"_s8_pre_boss", "_s8_post_boss", "village_quest", "army_initialized", "formation", "camp_funding_claims", "act_one_complete", "act", "act2_chapter", "act2_complete", "act3_chapter", "act3_complete", "act4_chapter", "act4_complete"
	]:
		data[key] = get(key)
	for fighter in fighters:
		if not is_instance_valid(fighter) or str(fighter.char_id) == "dragon_head":
			continue
		var actor := {}
		for key in [
			"char_id", "team", "is_player", "is_boss", "is_recruit", "is_conscript",
			"is_promoted", "hero_index", "custom_name", "custom_title", "unit_level",
			"pos_x", "depth", "facing", "hp", "max_hp", "dmg", "speed", "meter",
			"dead", "no_surrender", "gibbed", "oath_abandoned", "revive_remaining"
		]:
			actor[key] = fighter.get(key)
		data["actors"].append(actor)
	if is_instance_valid(giant) and not giant.dead:
		data["giant_state"] = {"hp":giant.hp, "max_hp":giant.max_hp, "anchor_x":giant.anchor_x, "arena_center":giant.arena_center, "heal_threshold":giant._heal_threshold}
	Session.write_save(data)


func _restore_checkpoint(data: Dictionary) -> void:
	for key in [
		"stage", "stage_limit", "flow", "wave", "pending", "spawn_timer",
		"clear_timer", "march_timer", "boss_started", "cam_x", "gold", "camp_x", "camp_depth",
		"main_hero_index", "skill_mode_unlocked", "_companions_spawned", "_ambush_spawned",
		"_s6_pre_boss", "_s6_post_boss", "_s7_pre_boss", "_s7_post_boss",
		"_s8_pre_boss", "_s8_post_boss", "village_quest", "army_initialized", "formation", "camp_funding_claims", "act_one_complete", "act", "act2_chapter", "act2_complete", "act3_chapter", "act3_complete", "act4_chapter", "act4_complete"
	]:
		if data.has(key):
			set(key, data[key])
	if data.get("recruited_army") is Array:
		recruited_army.assign(data["recruited_army"])
	if data.has("ally_reserve_pool") and data["ally_reserve_pool"] is Array:
		ally_reserve_pool = data["ally_reserve_pool"].duplicate()
	if bg_mat:
		if stage == 6 or stage == 7 or stage == 8:
			bg_mat.set_shader_parameter("cloister", 0.0)
		elif stage >= 2:
			bg_mat.set_shader_parameter("cloister", 1.0)
		_set_arena_look()
	in_cutscene = false
	for actor in data["actors"]:
		var fighter = FighterScript.new()
		fighter.game = self
		for key in [
			"char_id", "team", "is_player", "is_boss", "is_recruit", "is_conscript",
			"is_promoted", "hero_index", "custom_name", "custom_title", "unit_level",
			"pos_x", "depth", "facing", "no_surrender"
		]:
			if actor.has(key):
				fighter.set(key, actor[key])
		world.add_child(fighter)
		if fighter.is_conscript:
			fighter.configure_blue_soldier(fighter.unit_level)
		for key in ["hp", "max_hp", "dmg", "speed", "meter", "dead", "gibbed", "oath_abandoned", "revive_remaining"]:
			if actor.has(key):
				fighter.set(key, actor[key])
		if fighter.is_promoted:
			fighter.combo_max = 3 if fighter.kind != "bow" and fighter.kind != "magic" else 1
			fighter.base_scale = maxf(fighter.base_scale, 0.50)
		fighters.append(fighter)
		if fighter.hero_index >= 0:
			heroes.append(fighter)
		if fighter.is_player and not fighter.dead:
			player = fighter
		if fighter.is_boss:
			boss = fighter
		if fighter.dead:
			fighter.state = FighterScript.State.DEAD
			fighter._sprite.visible = not fighter.gibbed
			fighter._blood_pool.visible = true
			fighter._set_anim("death")
			fighter._anim_t = 1.0
			fighter._animate(0.0)
			fighter._sync(1.0)
	if stage == 9:
		_spawn_villagers()
	if flow == "boss_dragon" and stage == 3:
		_begin_stage3_dragon_boss()
	if player == null and not living_heroes().is_empty():
		_set_player(living_heroes()[0])
	heroes.sort_custom(func(a, b): return a.hero_index < b.hero_index)
	hud.bind_heroes()
	hud.apply_settings()
	_sync_camera(Vector2.ZERO)
	if flow in ["approach_camp", "war_camp"]:
		_show_world_camp()
	if not data.has("army_initialized"):
		army_initialized = not recruited_army.is_empty() or fighters.any(func(f): return f.is_conscript)
	if flow == "war_camp":
		_claim_camp_funding()
		war_camp_open = true
		paused = true
		hud.set_war_camp_visible(true)
		save_checkpoint()
	if flow == "giant":
		giant = GiantScript.new()
		giant.game = self
		world.add_child(giant)
		boss = giant
		var state: Dictionary = data.get("giant_state", {})
		for key in ["hp", "max_hp", "anchor_x", "arena_center"]:
			if state.has(key):
				giant.set(key,float(state[key]))
		giant._heal_threshold = float(state.get("heal_threshold", maxf(0.0, floorf(giant.hp / giant.max_hp * 4.0) * 0.25)))
		giant._place()
	if act_one_complete and act == 1:
		_finish_act_one.call_deferred()
	banner("CHECKPOINT RESTORED")


func _update_bounds() -> void:
	var view := get_viewport().get_visible_rect()
	play_left = STAGE_LEFT
	play_right = stage_limit
	if flow == "giant" and is_instance_valid(giant):
		play_left = giant.arena_center - view.size.x * 0.5 + 35.0
		play_right = giant.arena_center + view.size.x * 0.5 - 35.0
	play_top = view.size.y * 0.45
	play_bottom = view.size.y * 0.92


func _build_background() -> void:
	var layer := CanvasLayer.new()
	layer.layer = -10
	add_child(layer)
	bg = ColorRect.new()
	bg.color = Color(0.02, 0.015, 0.03)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg_mat = ShaderMaterial.new()
	bg_mat.shader = ArenaShader
	bg_mat.set_shader_parameter("sky_tex", SkyTileTex)
	bg_mat.set_shader_parameter("moon_tex", MoonTex)
	bg_mat.set_shader_parameter("dirt_tex", DirtTileTex)
	bg.material = bg_mat
	layer.add_child(bg)


func _build_embers() -> void:
	embers = CPUParticles2D.new()
	embers.amount = 30
	embers.lifetime = 4.5
	embers.preprocess = 2.0
	embers.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	embers.emission_rect_extents = Vector2(720, 24)
	embers.position = Vector2(640, 690)
	embers.direction = Vector2(-0.15, -1)
	embers.spread = 22.0
	embers.gravity = Vector2(-2, -6)
	embers.initial_velocity_min = 10.0
	embers.initial_velocity_max = 30.0
	embers.scale_amount_min = 1.4
	embers.scale_amount_max = 2.8
	embers.color = Color(0.95, 0.42, 0.22, 0.55)
	embers.z_index = 6
	world.add_child(embers)


func _register_inputs() -> void:
	if InputMap.has_action("move_left"):
		if not InputMap.has_action("cut_next"):
			_add_action("cut_next")
			_add_key("cut_next", KEY_SPACE)
			_add_key("cut_next", KEY_ENTER)
			_add_key("cut_next", KEY_KP_ENTER)
		if not InputMap.has_action("relic_shield"):
			_add_action("relic_shield")
			_add_action("relic_slash")
			_add_key("relic_shield", KEY_Z)
			_add_key("relic_slash", KEY_X)
		if not InputMap.has_action("revive"):
			_add_action("revive")
			_add_key("revive", KEY_E)
			_add_button("revive", JOY_BUTTON_Y)
		if not InputMap.has_action("switch_hero_prev"):
			_add_action("switch_hero_prev")
			_add_button("switch_hero_prev", JOY_BUTTON_LEFT_SHOULDER)
			_add_action("quick_hp")
			_add_action("quick_mp")
			_add_button("quick_hp", JOY_BUTTON_LEFT_STICK)
			_add_button("quick_mp", JOY_BUTTON_RIGHT_STICK)
			_add_axis("relic_shield", JOY_AXIS_TRIGGER_LEFT, 1.0)
			_add_axis("relic_slash", JOY_AXIS_TRIGGER_RIGHT, 1.0)
			_add_button("cut_next", JOY_BUTTON_A)
		if not InputMap.has_action("item_1"):
			var num_keys := [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9]
			for i in 9:
				var act := "item_%d" % (i + 1)
				_add_action(act)
				_add_key(act, num_keys[i])
			for i in 4:
				var hact := "hero_%d" % (i + 1)
				if InputMap.has_action(hact):
					InputMap.action_erase_events(hact)
				_add_key(hact, [KEY_F1, KEY_F2, KEY_F3, KEY_F4][i])
		_inputs_ready = true
		return
	_add_action("move_left")
	_add_action("move_right")
	_add_action("move_up")
	_add_action("move_down")
	_add_action("attack")
	_add_action("special")
	_add_action("switch_hero")
	_add_action("switch_hero_prev")
	_add_action("restart")
	_add_action("pause")
	_add_action("cut_next")
	_add_action("relic_shield")
	_add_action("relic_slash")
	_add_action("revive")
	_add_action("quick_hp")
	_add_action("quick_mp")
	_add_action("hero_1")
	_add_action("hero_2")
	_add_action("hero_3")
	_add_action("hero_4")
	var num_keys2 := [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9]
	for i in 9:
		var act := "item_%d" % (i + 1)
		_add_action(act)
		_add_key(act, num_keys2[i])
	_add_key("move_left", KEY_A)
	_add_key("move_left", KEY_LEFT)
	_add_key("move_right", KEY_D)
	_add_key("move_right", KEY_RIGHT)
	_add_key("move_up", KEY_W)
	_add_key("move_up", KEY_UP)
	_add_key("move_down", KEY_S)
	_add_key("move_down", KEY_DOWN)
	_add_key("attack", KEY_J)
	_add_key("special", KEY_K)
	_add_key("switch_hero", KEY_Q)
	_add_key("switch_hero", KEY_TAB)
	_add_key("restart", KEY_R)
	_add_key("pause", KEY_ESCAPE)
	_add_key("pause", KEY_P)
	_add_key("cut_next", KEY_SPACE)
	_add_key("cut_next", KEY_ENTER)
	_add_key("cut_next", KEY_KP_ENTER)
	_add_key("relic_shield", KEY_Z)
	_add_key("relic_slash", KEY_X)
	_add_key("revive", KEY_E)
	_add_key("hero_1", KEY_F1)
	_add_key("hero_2", KEY_F2)
	_add_key("hero_3", KEY_F3)
	_add_key("hero_4", KEY_F4)
	_add_axis("move_left", JOY_AXIS_LEFT_X, -1.0)
	_add_axis("move_right", JOY_AXIS_LEFT_X, 1.0)
	_add_axis("move_up", JOY_AXIS_LEFT_Y, -1.0)
	_add_axis("move_down", JOY_AXIS_LEFT_Y, 1.0)
	_add_button("move_left", JOY_BUTTON_DPAD_LEFT)
	_add_button("move_right", JOY_BUTTON_DPAD_RIGHT)
	_add_button("move_up", JOY_BUTTON_DPAD_UP)
	_add_button("move_down", JOY_BUTTON_DPAD_DOWN)
	_add_button("attack", JOY_BUTTON_A)
	_add_button("attack", JOY_BUTTON_X)
	_add_button("cut_next", JOY_BUTTON_A)
	_add_button("special", JOY_BUTTON_B)
	_add_button("revive", JOY_BUTTON_Y)
	_add_button("switch_hero_prev", JOY_BUTTON_LEFT_SHOULDER)
	_add_button("switch_hero", JOY_BUTTON_RIGHT_SHOULDER)
	_add_axis("relic_shield", JOY_AXIS_TRIGGER_LEFT, 1.0)
	_add_axis("relic_slash", JOY_AXIS_TRIGGER_RIGHT, 1.0)
	_add_button("quick_hp", JOY_BUTTON_LEFT_STICK)
	_add_button("quick_mp", JOY_BUTTON_RIGHT_STICK)
	_add_button("pause", JOY_BUTTON_START)
	_add_button("restart", JOY_BUTTON_BACK)
	_inputs_ready = true


func _add_action(action: String) -> void:
	InputMap.add_action(action, 0.25)


func _add_key(action: String, code: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	InputMap.action_add_event(action, event)


func _add_axis(action: String, axis: JoyAxis, value: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = value
	InputMap.action_add_event(action, event)


func _add_button(action: String, button: JoyButton) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	InputMap.action_add_event(action, event)

func _clear_bone_dragon() -> void:
	if is_instance_valid(bone_dragon):
		for head in bone_dragon.heads:
			fighters.erase(head)
			if is_instance_valid(head):
				head.queue_free()
		bone_dragon.queue_free()
	bone_dragon = null


func combat_targets() -> Array:
	if is_instance_valid(giant) and not giant.dead and flow == "giant":
		return fighters + [giant]
	return fighters
