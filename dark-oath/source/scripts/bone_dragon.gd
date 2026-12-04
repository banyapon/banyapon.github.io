extends Node2D
## Colossal 3-Headed Skeletal Dragon Boss anchored on the right edge of Stage 3.
## Each head is a targetable combatant with articulated bone-jointed neck, Fire Breath, and Telegraphed High-Speed Straight Lunge.

const SkullTex: Texture2D = preload("res://art/sprites/dragon3/dragon_skull_idle.png")

var game: Node
var anchor_x: float = 0.0
var heads: Array = []
var dead: bool = false
var _life_t: float = 0.0
var _attack_cd: float = 1.6
var _fire_puffs: Array = []
var _fire_layer: Node2D
var _fire_frames: Array[Texture2D] = []


class DragonHeadProxy extends Node2D:
	var game: Node
	var dragon: Node
	var head_index: int = 0
	var display_name: String = "Dragon Skull"
	var char_id: String = "dragon_head"
	var kind: String = "boss"
	var team: int = 1
	var is_boss: bool = true
	var is_player: bool = false
	var is_recruit: bool = false
	var is_conscript: bool = false
	var is_undead: bool = true
	var no_surrender: bool = true
	var hero_index: int = -1
	var pos_x: float = 0.0
	var depth: float = 0.5
	var facing: float = -1.0
	var hp: float = 340.0
	var max_hp: float = 340.0
	var dmg: float = 24.0
	var speed: float = 0.0
	var meter: float = 0.0
	var dead: bool = false
	var gibbed: bool = false
	var iframe: float = 0.0
	var flash: float = 0.0
	var base_scale: float = 0.85

	# Head animation & attack state
	var home_x: float = 0.0
	var home_depth: float = 0.5
	var socket_offset: Vector2 = Vector2.ZERO
	var phase: String = "idle"  # idle, warn_lunge, lunge_out, lunge_back, warn_fire, fire
	var phase_t: float = 0.0
	var phase_dur: float = 1.0
	var lunge_start_x: float = 0.0
	var lunge_target_x: float = 0.0
	var fire_tick: float = 0.0
	var hit_this: Array = []
	var sway_phase: float = 0.0
	var skull_angle: float = 0.0

	func get_target() -> Node:
		return null

	func stop_cutscene_walk(_snap := false) -> void:
		pass

	func can_revive() -> bool:
		return false

	func take_damage(amount: float, from: Node) -> void:
		if dead or iframe > 0.0:
			return
		hp = maxf(0.0, hp - amount)
		flash = 0.14
		iframe = 0.10
		game.fx.text(position + Vector2(-10, -48), str(int(round(amount))), Color(1.0, 0.88, 0.52))
		game.fx.spark(position, Color(1.0, 0.72, 0.36), true)
		if hp <= 0.0:
			dead = true
			gibbed = true
			phase = "dead"
			game.fx.shatter_body(SkullTex, position, Vector2.ZERO, Vector2(0.76, 0.76))
			game.fx.aura_burst(position, Color(1.0, 0.44, 0.18), 185.0)
			game.sfx.play("boom")
			game.add_shake(14.0)
			var rem: int = dragon.living_head_count()
			if rem > 0:
				game.banner("%s SHATTERED  -  %d HEADS REMAIN" % [display_name.to_upper(), rem])
			else:
				dragon.on_all_heads_destroyed()


func _ready() -> void:
	z_index = 25
	_fire_layer = Node2D.new()
	var fire_mat := ShaderMaterial.new()
	fire_mat.shader = preload("res://shaders/fire_mask.gdshader")
	_fire_layer.material = fire_mat
	_fire_layer.draw.connect(_draw_fire)
	add_child(_fire_layer)
	for i in range(1, 26):
		_fire_frames.append(load("res://art/sprites/fire/fireB%04d.png" % i))
	var names := ["Upper Skull", "Center Skull", "Lower Skull"]
	var depths := [0.24, 0.52, 0.80]
	var sockets := [Vector2(65, -135), Vector2(45, -15), Vector2(65, 95)]
	var diff_mul := 0.85 if (game and int(game.difficulty) == 0) else (1.20 if (game and int(game.difficulty) == 2) else 1.0)

	# Lock the dragon torso firmly at the right edge of the Stage 3 arena (never runs away from player!)
	if game:
		anchor_x = clampf(anchor_x, game.STAGE_LEFT + 760.0, game.stage_limit - 36.0)

	for i in 3:
		var h := DragonHeadProxy.new()
		h.game = game
		h.dragon = self
		h.head_index = i
		h.display_name = names[i]
		h.home_depth = depths[i]
		h.depth = depths[i]
		h.socket_offset = sockets[i]
		h.sway_phase = float(i) * 2.1
		h.max_hp = roundf(280.0 * diff_mul)
		h.hp = h.max_hp
		h.dmg = 18.0 * diff_mul
		h.home_x = anchor_x - 295.0 - (30.0 if i == 1 else 0.0)
		h.pos_x = h.home_x
		h.position = Vector2(h.pos_x, game.depth_to_y(h.depth))
		game.world.add_child(h)
		game.fighters.append(h)
		heads.append(h)


func living_head_count() -> int:
	var c := 0
	for h in heads:
		if not h.dead:
			c += 1
	return c


func total_hp() -> float:
	var s := 0.0
	for h in heads:
		if not h.dead:
			s += h.hp
	return s


func total_max_hp() -> float:
	var s := 0.0
	for h in heads:
		s += h.max_hp
	return maxf(s, 1.0)


func on_all_heads_destroyed() -> void:
	if dead:
		return
	dead = true
	hide()
	set_process(false)
	_fire_puffs.clear()
	_fire_layer.queue_redraw()
	var center := Vector2(anchor_x, game.depth_to_y(0.52))
	game.fx.aura_burst(center, Color(1.0, 0.36, 0.16), 280.0)
	game.add_shake(20.0)
	game.sfx.play("boom")
	game.banner("THE THREE-HEADED WYRM COLLAPSES TO DUST!")
	game.on_boss_dead()


func _process(delta: float) -> void:
	if game == null or game.paused or game.in_cutscene:
		return
	_life_t += delta

	if not dead:
		_tick_coordinator(delta)
	for h in heads:
		_tick_head(h, delta)
	_tick_fire_puffs(delta)
	queue_redraw()


func _tick_coordinator(delta: float) -> void:
	_attack_cd -= delta
	if _attack_cd > 0.0:
		return
	var idle_heads: Array = []
	for h in heads:
		if not h.dead and h.phase == "idle":
			idle_heads.append(h)
	if idle_heads.is_empty():
		_attack_cd = 0.45
		return
	var chosen: DragonHeadProxy = idle_heads[randi() % idle_heads.size()]
	var do_lunge := randf() < 0.50
	if do_lunge:
		chosen.phase = "warn_lunge"
		chosen.phase_t = 0.0
		chosen.phase_dur = 0.96
		chosen.lunge_start_x = chosen.home_x
		chosen.lunge_target_x = maxf(game.STAGE_LEFT + 80.0, anchor_x - 860.0)
		chosen.hit_this = []
		game.sfx.play("boom")
	else:
		chosen.phase = "warn_fire"
		chosen.phase_t = 0.0
		chosen.phase_dur = 0.80
		chosen.fire_tick = 0.0
		game.sfx.play("boom")
	# Balanced cadence: intense yet readable, speeds up slightly as skulls are shattered
	var rem := living_head_count()
	_attack_cd = 1.90 if rem == 3 else (1.45 if rem == 2 else 1.10)


func _tick_head(h: DragonHeadProxy, delta: float) -> void:
	if h.iframe > 0.0:
		h.iframe = maxf(0.0, h.iframe - delta)
	if h.flash > 0.0:
		h.flash = maxf(0.0, h.flash - delta)
	if h.dead:
		return

	h.home_x = anchor_x - 295.0 - (30.0 if h.head_index == 1 else 0.0)
	h.phase_t += delta

	match h.phase:
		"idle":
			var sway_x := sin(_life_t * 2.0 + h.sway_phase) * 24.0
			var sway_d := cos(_life_t * 1.5 + h.sway_phase) * 0.032
			h.pos_x = lerpf(h.pos_x, h.home_x + sway_x, clampf(delta * 5.0, 0.0, 1.0))
			h.depth = clampf(lerpf(h.depth, h.home_depth + sway_d, clampf(delta * 5.0, 0.0, 1.0)), 0.12, 0.90)
			h.skull_angle = sin(_life_t * 2.0 + h.sway_phase) * 0.08
		"warn_lunge":
			# Coil backward and rattle before rocketing straight across
			var p := clampf(h.phase_t / h.phase_dur, 0.0, 1.0)
			var rattle := sin(_life_t * 46.0) * 6.0 * p
			h.pos_x = lerpf(h.home_x, h.home_x + 65.0, p) + rattle
			h.depth = lerpf(h.depth, h.home_depth, clampf(delta * 8.0, 0.0, 1.0))
			h.skull_angle = lerpf(0.0, 0.14, p)
			if h.phase_t >= h.phase_dur:
				h.phase = "lunge_out"
				h.phase_t = 0.0
				h.phase_dur = 0.44
				h.hit_this = []
				game.sfx.play("special")
				game.add_shake(7.0)
		"lunge_out":
			var p := clampf(h.phase_t / h.phase_dur, 0.0, 1.0)
			var ease_p := 1.0 - pow(1.0 - p, 2.2)
			h.pos_x = lerpf(h.home_x + 60.0, h.lunge_target_x, ease_p)
			h.skull_angle = -0.06
			_hit_heroes_at(h, 88.0, 0.13, h.dmg * 1.15)
			if h.phase_t >= h.phase_dur:
				# Punish window: jaw slams into the ash for 0.85s so melee heroes can strike it!
				h.phase = "lunge_stun"
				h.phase_t = 0.0
				h.phase_dur = 0.85
				game.add_shake(5.0)
		"lunge_stun":
			h.pos_x = h.lunge_target_x + sin(_life_t * 22.0) * 3.0
			h.skull_angle = -0.14
			if h.phase_t >= h.phase_dur:
				h.phase = "lunge_back"
				h.phase_t = 0.0
				h.phase_dur = 0.56
		"lunge_back":
			var p := clampf(h.phase_t / h.phase_dur, 0.0, 1.0)
			h.pos_x = lerpf(h.lunge_target_x, h.home_x, p * p)
			h.skull_angle = 0.08 * (1.0 - p)
			if h.phase_t >= h.phase_dur:
				h.phase = "idle"
				h.phase_t = 0.0
		"warn_fire":
			var p := clampf(h.phase_t / h.phase_dur, 0.0, 1.0)
			h.pos_x = lerpf(h.pos_x, h.home_x + 28.0, clampf(delta * 6.0, 0.0, 1.0))
			h.skull_angle = lerpf(0.0, 0.24, p)
			if h.phase_t >= h.phase_dur:
				h.phase = "fire"
				h.phase_t = 0.0
				h.phase_dur = 1.45
				h.fire_tick = 0.0
				game.sfx.play("special")
		"fire":
			var p := clampf(h.phase_t / h.phase_dur, 0.0, 1.0)
			h.pos_x = h.home_x - 24.0 + sin(_life_t * 20.0) * 6.0
			h.skull_angle = -0.10 + sin(p * PI * 2.0) * 0.10
			h.fire_tick -= delta
			if h.fire_tick <= 0.0:
				h.fire_tick = 0.055
				_spawn_fire_puff(h)
			if h.phase_t >= h.phase_dur:
				h.phase = "idle"
				h.phase_t = 0.0

	h.position = Vector2(h.pos_x, game.depth_to_y(h.depth))


func _spawn_fire_puff(h: DragonHeadProxy) -> void:
	var mouth := Vector2(h.pos_x - 74.0, game.depth_to_y(h.depth) - 18.0)
	_fire_puffs.append({
		"pos": mouth,
		"vel": Vector2(-randf_range(540.0, 700.0), randf_range(-52.0, 52.0)),
		"depth": h.depth + randf_range(-0.04, 0.04),
		"age": 0.0,
		"life": randf_range(0.72, 1.05),
		"r": randf_range(16.0, 26.0),
		"dmg": h.dmg * 0.42,
		"hit": [],
		"source": h,
	})


func _tick_fire_puffs(delta: float) -> void:
	for i in range(_fire_puffs.size() - 1, -1, -1):
		var p: Dictionary = _fire_puffs[i]
		p["age"] = float(p["age"]) + delta
		if float(p["age"]) >= float(p["life"]):
			_fire_puffs.remove_at(i)
			continue
		var pos: Vector2 = p["pos"] + Vector2(p["vel"]) * delta
		p["pos"] = pos
		p["r"] = float(p["r"]) + delta * 30.0
		# Check damage against player/allies
		for other in game.fighters:
			if other.team != 0 or other.dead or other.iframe > 0.0:
				continue
			if other in p["hit"]:
				continue
			if absf(float(other.pos_x) - pos.x) < float(p["r"]) + 28.0 and absf(float(other.depth) - float(p["depth"])) < 0.13:
				p["hit"].append(other)
				other.take_damage(float(p["dmg"]), p["source"])


func _hit_heroes_at(h: DragonHeadProxy, radius_x: float, slop_d: float, amount: float) -> void:
	for other in game.fighters:
		if other.team != 0 or other.dead or other.iframe > 0.0:
			continue
		if other in h.hit_this:
			continue
		if absf(float(other.pos_x) - h.pos_x) < radius_x and absf(float(other.depth) - h.depth) < slop_d:
			h.hit_this.append(other)
			other.take_damage(amount, h)
			game.note_hit(other, true)


func _draw() -> void:
	if game == null:
		return
	var torso_center := Vector2(anchor_x + 48.0, game.depth_to_y(0.52) - 40.0)

	# 1. Draw Lunge Warning Lanes FIRST (underneath necks & skulls)
	for h in heads:
		if not h.dead and h.phase == "warn_lunge":
			var p: float = clampf(float(h.phase_t) / float(h.phase_dur), 0.0, 1.0)
			var pulse := 0.5 + 0.5 * sin(_life_t * 28.0)
			var ly: float = float(game.depth_to_y(float(h.home_depth)))
			var x0: float = float(h.lunge_target_x) - 30.0
			var x1: float = float(h.home_x) + 30.0
			var band := Rect2(x0, ly - 32.0, x1 - x0, 64.0)
			draw_rect(band, Color(0.95, 0.12, 0.10, 0.16 + 0.18 * pulse), true)
			draw_line(Vector2(x0, ly - 32.0), Vector2(x1, ly - 32.0), Color(1.0, 0.30, 0.22, 0.85), 2.5)
			draw_line(Vector2(x0, ly + 32.0), Vector2(x1, ly + 32.0), Color(1.0, 0.30, 0.22, 0.85), 2.5)
			# Charging progress fill
			var charge_w: float = (x1 - x0) * p
			draw_rect(Rect2(x1 - charge_w, ly - 6.0, charge_w, 12.0), Color(1.0, 0.48, 0.18, 0.72), true)
			var font := ThemeDB.fallback_font
			if font:
				draw_string(font, Vector2((x0 + x1) * 0.5 - 70.0, ly + 5.0), "! LUNGE INCOMING !", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1.0, 0.92, 0.74, 0.96))

	# 2. Draw Colossal Right-Edge Skeletal Ribcage & Spine
	if not dead:
		_draw_skeletal_torso(torso_center)

	# 3. Draw Articulated Bone-Jointed Necks & Skulls
	for h in heads:
		var socket: Vector2 = torso_center + Vector2(h.socket_offset)
		if h.dead:
			# Collapsed broken stump of 3 neck vertebrae
			_draw_broken_neck(socket, h.head_index)
			continue
		var head_pos := Vector2(float(h.pos_x), float(game.depth_to_y(float(h.depth))) - 46.0)
		_draw_articulated_neck(socket, head_pos + Vector2(54.0, 8.0), h)
		_draw_skull(head_pos, h)

	_fire_layer.queue_redraw()


func _draw_fire() -> void:
	for puff in _fire_puffs:
		var progress := clampf(float(puff["age"]) / float(puff["life"]), 0.0, 0.999)
		var frame := mini(int(progress * 25.0), 24)
		var radius: float = puff["r"] * 2.2
		_fire_layer.draw_texture_rect(_fire_frames[frame], Rect2(Vector2(puff["pos"]) - Vector2.ONE * radius, Vector2.ONE * radius * 2.0), false, Color(1, 1, 1, 1.0 - progress))


func _draw_skeletal_torso(c: Vector2) -> void:
	var bone_hi := Color(0.76, 0.72, 0.64, 0.98)
	var bone_mid := Color(0.48, 0.44, 0.39, 0.98)
	var ink := Color(0.06, 0.05, 0.06, 1.0)
	var breathe := sin(_life_t * 1.8) * 5.0

	# Glowing necrotic ember core inside the colossal ribcage
	var core_pulse := 0.5 + 0.5 * sin(_life_t * 3.4)
	draw_circle(c + Vector2(18, breathe), 110.0, Color(0.85, 0.22, 0.06, 0.16 + 0.10 * core_pulse))
	draw_circle(c + Vector2(24, breathe), 64.0, Color(1.0, 0.52, 0.14, 0.24 + 0.12 * core_pulse))

	# Massive vertical spine column along right edge
	for i in 9:
		var sy := c.y - 190.0 + float(i) * 46.0 + breathe * 0.4
		var rect := Rect2(c.x + 28.0, sy, 48.0, 34.0)
		draw_rect(rect, bone_mid, true)
		draw_rect(rect, ink, false, 3.0)

	# 6 sweeping curved gothic ribs arcing left into the battlefield
	for i in 6:
		var t := float(i) / 5.0
		var ry := c.y - 150.0 + t * 290.0 + breathe
		var arch := 120.0 - absf(t - 0.5) * 70.0
		var pts := PackedVector2Array()
		for s in 9:
			var f := float(s) / 8.0
			var ang := lerpf(-0.4, 2.2, f)
			var px := c.x + 40.0 - sin(ang) * arch
			var py := ry + cos(ang) * 28.0 - 16.0
			pts.append(Vector2(px, py))
		draw_polyline(pts, ink, 22.0, true)
		draw_polyline(pts, bone_mid, 16.0, true)
		draw_polyline(pts, bone_hi, 8.0, true)

	# Sternum / collar crest
	var crest := PackedVector2Array([
		c + Vector2(-46, -125 + breathe),
		c + Vector2(36, -155 + breathe),
		c + Vector2(56, 130 + breathe),
		c + Vector2(-40, 110 + breathe),
	])
	draw_colored_polygon(crest, Color(0.24, 0.21, 0.19, 0.92))
	draw_polyline(crest, ink, 3.5, true)


func _draw_broken_neck(socket: Vector2, idx: int) -> void:
	for s in 3:
		var p := socket + Vector2(-24.0 * float(s + 1), 16.0 * float(s) + float(idx) * 4.0)
		draw_circle(p, 14.0, Color(0.06, 0.05, 0.06, 1.0))
		draw_circle(p, 11.0, Color(0.45, 0.42, 0.37, 0.9))


func _draw_articulated_neck(socket: Vector2, neck_end: Vector2, h: DragonHeadProxy) -> void:
	var bone_hi := Color(0.78, 0.74, 0.66, 1.0)
	var bone_mid := Color(0.50, 0.46, 0.40, 1.0)
	var ink := Color(0.06, 0.05, 0.06, 1.0)
	var mid := (socket + neck_end) * 0.5
	var arch_y := -48.0 if h.phase == "warn_fire" else (-22.0 if h.phase == "idle" else 4.0)
	var ctrl := mid + Vector2(0.0, arch_y + sin(_life_t * 3.0 + h.sway_phase) * 14.0)

	var segments := 10
	for s in segments:
		var t := float(s) / float(segments - 1)
		var inv := 1.0 - t
		var pt := inv * inv * socket + 2.0 * inv * t * ctrl + t * t * neck_end
		var t2 := minf(1.0, t + 0.08)
		var inv2 := 1.0 - t2
		var pt2 := inv2 * inv2 * socket + 2.0 * inv2 * t2 * ctrl + t2 * t2 * neck_end
		var dir := (pt2 - pt).normalized()
		var perp := Vector2(-dir.y, dir.x)
		var r := lerpf(24.0, 16.0, t)

		# Dorsal bone spike sticking out of each vertebra
		var spike := PackedVector2Array([
			pt + perp * (r * 0.55) - dir * 6.0,
			pt + perp * (r * 1.65) + dir * 3.0,
			pt + perp * (r * 0.55) + dir * 7.0,
		])
		draw_colored_polygon(spike, bone_mid)
		draw_polyline(spike, ink, 2.2, true)

		# Jointed vertebra body
		draw_circle(pt, r + 3.0, ink)
		draw_circle(pt, r, bone_mid)
		draw_circle(pt + perp * (r * 0.25), r * 0.52, bone_hi)
		# Joint socket ring
		draw_arc(pt, r * 0.72, 0.0, TAU, 12, Color(0.18, 0.16, 0.14, 0.72), 2.0)


func _draw_skull(pos: Vector2, h: DragonHeadProxy) -> void:
	var sc := 0.76
	var sz := SkullTex.get_size() * sc
	var tint := Color(1.7, 1.35, 1.35, 1.0) if h.flash > 0.0 else Color.WHITE
	if h.phase == "warn_fire" or h.phase == "fire":
		tint = tint.lerp(Color(1.35, 0.85, 0.55, 1.0), 0.35)
		# Blazing fire glow inside maw
		draw_circle(pos + Vector2(-56.0, 14.0), 34.0 + sin(_life_t * 24.0) * 6.0, Color(1.0, 0.44, 0.10, 0.52))
		draw_circle(pos + Vector2(-62.0, 14.0), 18.0, Color(1.0, 0.90, 0.42, 0.80))
	elif h.phase == "warn_lunge":
		tint = tint.lerp(Color(1.45, 0.55, 0.45, 1.0), 0.42)

	draw_set_transform(pos, h.skull_angle, Vector2.ONE)
	draw_texture_rect(SkullTex, Rect2(-sz * 0.5, sz), false, tint)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Per-head HP bar above each skull so players can focus one head at a time
	var bw := 88.0
	var bx := pos.x - bw * 0.5
	var by := pos.y - sz.y * 0.52 - 14.0
	var ratio := clampf(h.hp / maxf(h.max_hp, 1.0), 0.0, 1.0)
	draw_rect(Rect2(bx - 2, by - 2, bw + 4, 11), Color(0.05, 0.04, 0.06, 0.88), true)
	draw_rect(Rect2(bx, by, bw, 7), Color(0.24, 0.06, 0.06, 0.95), true)
	draw_rect(Rect2(bx, by, bw * ratio, 7), Color(0.95, 0.28, 0.16, 0.98), true)
	var font := ThemeDB.fallback_font
	if font:
		draw_string(font, Vector2(bx, by - 4), h.display_name.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.96, 0.84, 0.62, 0.94))
