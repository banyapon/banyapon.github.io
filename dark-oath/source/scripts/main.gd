extends Node2D
## Dark Oath — one-stage belt-scroller. Four heroes, enemy waves, then Malrec.

const FighterScript = preload("res://scripts/fighter.gd")
const ArrowScript = preload("res://scripts/arrow.gd")
const FxScript = preload("res://scripts/fx.gd")
const HudScript = preload("res://scripts/hud.gd")
const SfxScript = preload("res://scripts/sfx.gd")
const ArenaShader = preload("res://shaders/arena.gdshader")

const SETTINGS_PATH := "user://dark_oath_settings.cfg"
const WAVE_SIZES := [5, 7, 8]

var fighters: Array = []
var heroes: Array = []
var player: Node
var boss: Node
var fx: Node2D
var hud: Node
var sfx: Node
var world: Node2D
var bg: ColorRect
var embers: CPUParticles2D

var phase := "play"
var paused := false
var flow := "intro"
var wave := 0
var pending := 0
var spawn_timer := 1.35
var clear_timer := 0.0
var end_timer := 0.0
var ending := ""
var restart_lock := 0.0
var boss_started := false
var boss_warn = null
var _spawn_flip := false
var _last_spawn_depth := 0.5

var play_left := 80.0
var play_right := 1200.0
var play_top := 340.0
var play_bottom := 650.0

var hitstop := 0.0
var _hitstop_until := 0
var shake_mag := 0.0

# User-configurable settings (managed in ESC Pause menu & persisted)
var hud_mode := "minimal"          # "minimal", "hidden", "full"
var fx_alpha_level := "high"       # "low", "normal", "high"
var fx_alpha_mul := 1.18
var range_indicator_mode := "player" # "player", "all", "off"
var shake_scale := 1.0             # 1.0, 0.5, 0.0
var sfx_vol := 0.80
var bgm_vol := 0.70
var touch_mode := "auto"           # "auto", "off", "on"

var attack_queued := false
var special_queued := false
var switch_queued := false
var touch_attack_held := false

var _inputs_ready := false


func _ready() -> void:
	process_priority = -20
	add_to_group("game")
	_register_inputs()
	_load_settings()
	_build_background()
	world = Node2D.new()
	world.y_sort_enabled = true
	add_child(world)
	_build_embers()
	fx = FxScript.new()
	fx.game = self
	add_child(fx)
	sfx = SfxScript.new()
	add_child(sfx)
	hud = HudScript.new()
	add_child(hud)
	_apply_settings()
	_update_bounds()
	_spawn_company()
	hud.bind_heroes()
	banner("DARK OATH")
	print("DARK_OATH_READY")


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	_update_bounds()

	if Input.is_action_just_pressed("pause") and phase == "play" and flow != "ending" and flow != "done":
		toggle_pause()
		return

	if paused:
		if Input.is_action_just_pressed("restart"):
			paused = false
			restart()
		return

	hitstop = 0.05 if Time.get_ticks_msec() < _hitstop_until else 0.0
	var shake := Vector2.ZERO
	if shake_mag > 0.0:
		shake = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * shake_mag * shake_scale
		shake_mag = move_toward(shake_mag, 0.0, delta * 36.0)
	world.position = shake
	fx.position = shake
	var view := get_viewport().get_visible_rect()
	bg.position = view.position - Vector2(30, 30) + shake
	bg.size = view.size + Vector2(60, 60)

	if switch_queued or Input.is_action_just_pressed("switch_hero"):
		switch_queued = false
		if phase == "play":
			switch_hero()
	if phase != "play":
		restart_lock -= delta
		if restart_lock <= 0.0 and (Input.is_action_just_pressed("restart") or Input.is_action_just_pressed("attack") or attack_queued or special_queued):
			restart()
		return
	match flow:
		"intro":
			spawn_timer -= delta
			if spawn_timer <= 0.0:
				_begin_wave()
		"spawning":
			if pending > 0 and enemy_count() < 5:
				spawn_timer -= delta
				if spawn_timer <= 0.0:
					_spawn_soldier()
					pending -= 1
					spawn_timer = 0.85
			if pending <= 0 and enemy_count() == 0:
				flow = "clearing"
				clear_timer = 1.2
				if wave < WAVE_SIZES.size():
					banner("Wave clear")
		"clearing":
			clear_timer -= delta
			if clear_timer <= 0.0:
				if wave >= WAVE_SIZES.size():
					_begin_boss()
				else:
					_begin_wave()
		"boss", "ending":
			if flow == "ending":
				end_timer -= delta
				if end_timer <= 0.0:
					phase = ending
					hud.show_end(ending == "win")
					sfx.play("win" if ending == "win" else "lose")
					restart_lock = 0.55
					flow = "done"


func toggle_pause() -> void:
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


func apply_and_save_settings() -> void:
	_apply_settings()
	_save_settings()


func _apply_settings() -> void:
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
	hud_mode = str(cfg.get_value("ui", "hud_mode", hud_mode))
	fx_alpha_level = str(cfg.get_value("fx", "fx_alpha_level", fx_alpha_level))
	range_indicator_mode = str(cfg.get_value("fx", "range_indicator_mode", range_indicator_mode))
	shake_scale = float(cfg.get_value("fx", "shake_scale", shake_scale))
	sfx_vol = float(cfg.get_value("audio", "sfx_vol", sfx_vol))
	bgm_vol = float(cfg.get_value("audio", "bgm_vol", bgm_vol))
	touch_mode = str(cfg.get_value("input", "touch_mode", touch_mode))


func _save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("ui", "hud_mode", hud_mode)
	cfg.set_value("fx", "fx_alpha_level", fx_alpha_level)
	cfg.set_value("fx", "range_indicator_mode", range_indicator_mode)
	cfg.set_value("fx", "shake_scale", shake_scale)
	cfg.set_value("audio", "sfx_vol", sfx_vol)
	cfg.set_value("audio", "bgm_vol", bgm_vol)
	cfg.set_value("input", "touch_mode", touch_mode)
	cfg.save(SETTINGS_PATH)


func _begin_wave() -> void:
	wave += 1
	pending = WAVE_SIZES[wave - 1]
	flow = "spawning"
	spawn_timer = 0.35
	banner("WAVE %d" % wave)


func _begin_boss() -> void:
	flow = "boss"
	boss_started = true
	banner("WARLORD MALREC")
	sfx.play("boom")
	add_shake(8.0)
	var fighter = FighterScript.new()
	fighter.game = self
	fighter.char_id = "boss1"
	fighter.team = 1
	fighter.is_boss = true
	fighter.pos_x = play_right - 36.0
	fighter.depth = 0.56
	fighter.facing = -1.0
	world.add_child(fighter)
	fighters.append(fighter)
	boss = fighter


func _spawn_company() -> void:
	# Tactical spread matching each hero's range: Vanguard front, Sword mid, Spear mid-back, Bow rear
	var specs := [
		{"id": "hero1", "dx": 18.0, "depth": 0.46, "player": true},
		{"id": "hero2", "dx": 112.0, "depth": 0.62, "player": false},
		{"id": "hero3", "dx": -190.0, "depth": 0.32, "player": false},
		{"id": "hero4", "dx": -82.0, "depth": 0.72, "player": false},
	]
	var center := (play_left + play_right) * 0.40
	for i in specs.size():
		var spec: Dictionary = specs[i]
		var fighter = FighterScript.new()
		fighter.game = self
		fighter.char_id = spec["id"]
		fighter.team = 0
		fighter.hero_index = i
		fighter.is_player = spec["player"]
		fighter.pos_x = center + float(spec["dx"])
		fighter.depth = float(spec["depth"])
		fighter.facing = 1.0
		world.add_child(fighter)
		fighters.append(fighter)
		heroes.append(fighter)
		if spec["player"]:
			player = fighter


func _spawn_soldier() -> void:
	var fighter = FighterScript.new()
	fighter.game = self
	fighter.char_id = "enemy1"
	fighter.team = 1
	_spawn_flip = not _spawn_flip
	var from_left := _spawn_flip if randf() < 0.78 else (randf() < 0.5)
	fighter.pos_x = play_left + 18.0 if from_left else play_right - 18.0
	var d := randf_range(0.14, 0.88)
	if absf(d - _last_spawn_depth) < 0.22:
		d = fposmod(d + 0.38, 0.76) + 0.12
	_last_spawn_depth = d
	fighter.depth = d
	fighter.facing = 1.0 if from_left else -1.0
	world.add_child(fighter)
	fighters.append(fighter)


func spawn_arrow(shooter: Node, dmg: float, depth_off: float, speed_mul: float, pierce_count := 0) -> void:
	var arrow = ArrowScript.new()
	arrow.game = self
	arrow.shooter = shooter
	arrow.dir = shooter.facing
	arrow.dmg = dmg
	arrow.team = shooter.team
	arrow.pierce = pierce_count
	arrow.depth = clampf(shooter.depth + depth_off, 0.05, 0.95)
	arrow.speed = 820.0 * speed_mul
	arrow.position = Vector2(shooter.pos_x + shooter.facing * 46.0, depth_to_y(arrow.depth))
	world.add_child(arrow)


func depth_to_y(depth: float) -> float:
	return lerpf(play_top, play_bottom, depth)


func read_move() -> Vector2:
	if paused:
		return Vector2.ZERO
	var stick := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var touch: Vector2 = hud.read_touch()
	if touch.length() > stick.length():
		return touch
	return stick


func consume_attack() -> bool:
	if paused:
		attack_queued = false
		return false
	var pressed := attack_queued or Input.is_action_just_pressed("attack")
	attack_queued = false
	return pressed


func attack_held() -> bool:
	if paused:
		return false
	return touch_attack_held or Input.is_action_pressed("attack") or attack_queued


func consume_special() -> bool:
	if paused:
		special_queued = false
		return false
	var pressed := special_queued or Input.is_action_just_pressed("special")
	special_queued = false
	return pressed


func switch_hero() -> void:
	var living := living_heroes()
	if living.size() < 2:
		banner("No one else stands")
		return
	var index := living.find(player)
	if index < 0:
		index = 0
	select_hero(living[(index + 1) % living.size()])


func select_hero(hero: Node) -> void:
	if hero == null or hero.dead:
		return
	_set_player(hero)
	banner(player.display_name + "   ·   " + player.title)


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
	return recruit_count() < 3


func mark_recruit() -> void:
	pass


func on_hero_dead(hero: Node) -> void:
	banner(hero.display_name + " has fallen")
	if living_heroes().is_empty():
		_start_ending("lose")
		return
	if hero == player:
		_set_player(living_heroes()[0])
		banner(player.display_name + " takes the lead")


func on_boss_dead() -> void:
	boss_warn = null
	banner("THE WARLORD FALLS")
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


func add_hitstop(ms: int) -> void:
	_hitstop_until = maxi(_hitstop_until, Time.get_ticks_msec() + ms)


func add_shake(amount: float) -> void:
	shake_mag = maxf(shake_mag, amount)


func banner(text: String) -> void:
	if hud:
		hud.show_banner(text)


func flash(color: Color) -> void:
	if hud:
		hud.flash(color)


func wave_text() -> String:
	if boss_started:
		return "BOSS"
	if wave <= 0:
		return "DARK OATH"
	return "Wave %d / %d" % [wave, WAVE_SIZES.size()]


func restart() -> void:
	paused = false
	get_tree().reload_current_scene()


func _update_bounds() -> void:
	var view := get_viewport().get_visible_rect()
	play_left = view.position.x + 70.0
	play_right = view.position.x + view.size.x - 70.0
	play_top = view.position.y + view.size.y * 0.46
	play_bottom = view.position.y + view.size.y * 0.92


func _build_background() -> void:
	var layer := CanvasLayer.new()
	layer.layer = -10
	add_child(layer)
	bg = ColorRect.new()
	bg.color = Color(0.02, 0.015, 0.03)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var material := ShaderMaterial.new()
	material.shader = ArenaShader
	bg.material = material
	layer.add_child(bg)


func _build_embers() -> void:
	embers = CPUParticles2D.new()
	embers.amount = 28
	embers.lifetime = 4.2
	embers.preprocess = 2.0
	embers.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	embers.emission_rect_extents = Vector2(640, 20)
	embers.position = Vector2(640, 690)
	embers.direction = Vector2(0, -1)
	embers.spread = 18.0
	embers.gravity = Vector2(0, -6)
	embers.initial_velocity_min = 10.0
	embers.initial_velocity_max = 32.0
	embers.scale_amount_min = 1.4
	embers.scale_amount_max = 3.0
	embers.color = Color(1.0, 0.42, 0.18, 0.65)
	embers.z_index = -2
	world.add_child(embers)


func _register_inputs() -> void:
	if InputMap.has_action("move_left"):
		if not InputMap.has_action("pause"):
			_add_action("pause")
			_add_key("pause", KEY_ESCAPE)
			_add_key("pause", KEY_P)
			_add_button("pause", JOY_BUTTON_START)
		_inputs_ready = true
		return
	_add_action("move_left")
	_add_action("move_right")
	_add_action("move_up")
	_add_action("move_down")
	_add_action("attack")
	_add_action("special")
	_add_action("switch_hero")
	_add_action("restart")
	_add_action("pause")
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
	_add_button("special", JOY_BUTTON_B)
	_add_button("special", JOY_BUTTON_Y)
	_add_button("switch_hero", JOY_BUTTON_LEFT_SHOULDER)
	_add_button("switch_hero", JOY_BUTTON_RIGHT_SHOULDER)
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
