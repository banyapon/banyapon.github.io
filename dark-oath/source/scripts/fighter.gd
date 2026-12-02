extends Node2D
## One combatant: hero, companion, recruited soldier, enemy, or the boss.
## Feet are the origin. Sprite frames are offset so the foot anchor stays planted.

const Anchors = preload("res://scripts/anchors.gd")

const ANIMS := {
	"hero1": ["idle", "walk", "attack", "hurt", "death", "special"],
	"hero2": ["idle", "walk", "attack", "hurt", "death", "special"],
	"hero3": ["idle", "walk", "attack", "hurt", "death", "special"],
	"hero4": ["idle", "walk", "attack", "hurt", "death", "special"],
	"enemy1": ["idle", "walk", "attack", "hurt", "death"],
	"boss1": ["idle", "attack", "hurt", "death"],
}

const STATS := {
	"hero1": {"name": "Kael", "title": "Oathblade", "hp": 150.0, "dmg": 15.0, "speed": 250.0, "reach": 124.0, "scale": 0.50, "kind": "sword", "combo": 3},
	"hero2": {"name": "Brynn", "title": "Warhammer", "hp": 190.0, "dmg": 26.0, "speed": 200.0, "reach": 136.0, "scale": 0.52, "kind": "hammer", "combo": 2},
	"hero3": {"name": "Sera", "title": "Ashbow", "hp": 120.0, "dmg": 13.0, "speed": 235.0, "reach": 64.0, "scale": 0.50, "kind": "bow", "combo": 1},
	"hero4": {"name": "Doran", "title": "Spear", "hp": 140.0, "dmg": 17.0, "speed": 230.0, "reach": 168.0, "scale": 0.50, "kind": "spear", "combo": 3},
	"enemy1": {"name": "Ashblade", "title": "Soldier", "hp": 58.0, "dmg": 9.0, "speed": 155.0, "reach": 112.0, "scale": 0.47, "kind": "axe", "combo": 1},
	"boss1": {"name": "Malrec", "title": "Warlord", "hp": 860.0, "dmg": 28.0, "speed": 125.0, "reach": 220.0, "scale": 0.68, "kind": "boss", "combo": 1},
}

enum State { IDLE, WALK, ATTACK, SPECIAL, HURT, DEAD }

var game: Node
var char_id := "hero1"
var team := 0
var is_player := false
var is_boss := false
var is_recruit := false
var hero_index := -1
var pos_x := 400.0
var depth := 0.5
var facing := 1.0

var display_name := "Kael"
var title := ""
var max_hp := 100.0
var hp := 100.0
var dmg := 10.0
var speed := 200.0
var reach := 100.0
var base_scale := 0.5
var kind := "sword"
var combo_max := 1
var meter := 0.0
var dead := false
var portrait: Texture2D

var state: int = State.IDLE
var iframe := 0.0
var attack_cd := 0.0
var flash := 0.0
var life_t := 0.0
var walk_phase := 0.0
var knock_v := 0.0

var _attack_t := 0.0
var _attack_dur := 0.5
var _hit_done := false
var _lunge_prev := 0.0
var combo_step := 0
var _combo_queued := false

var _special_t := 0.0
var _special_dur := 0.72
var _special_hits := 0

var _hurt_t := 0.0
var _anim := "idle"
var _anim_t := 0.0
var _sprite: Sprite2D
var _frames := {}
var _ready_done := false

var _boss_phase := "approach"
var _boss_t := 0.0
var _boss_kind := "slam"
var _boss_pattern := 0
var _target: Node = null
var _think := 0.0

static var _library := {}


func _ready() -> void:
	var stats: Dictionary = STATS[char_id]
	display_name = stats["name"]
	title = stats["title"]
	max_hp = float(stats["hp"])
	hp = max_hp
	dmg = float(stats["dmg"])
	speed = float(stats["speed"])
	reach = float(stats["reach"])
	base_scale = float(stats["scale"])
	kind = stats["kind"]
	combo_max = int(stats["combo"])
	if char_id == "enemy1":
		max_hp *= randf_range(0.9, 1.15)
		hp = max_hp
		speed *= randf_range(0.92, 1.1)
		attack_cd = randf_range(0.1, 0.7)
	_ensure_library()
	_frames = _library[char_id]
	_sprite = Sprite2D.new()
	_sprite.centered = true
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(_sprite)
	var idle_frames: Array = _frames["idle"]
	var atlas := AtlasTexture.new()
	atlas.atlas = idle_frames[0]["tex"]
	atlas.region = Rect2(58, 6, 164, 236)
	portrait = atlas
	_ready_done = true
	_sync()


func _process(delta: float) -> void:
	if not _ready_done or game == null:
		return
	delta = minf(delta, 0.033)
	if game.hitstop > 0.0 or game.phase != "play":
		_animate(delta if game.phase != "play" else 0.0)
		_sync()
		queue_redraw()
		return
	life_t += delta
	iframe = maxf(iframe - delta, 0.0)
	attack_cd = maxf(attack_cd - delta, 0.0)
	flash = maxf(flash - delta, 0.0)
	match state:
		State.IDLE, State.WALK:
			if is_player:
				_player(delta)
			elif is_boss:
				_boss(delta)
			else:
				_ai(delta)
		State.ATTACK:
			_tick_attack(delta)
		State.SPECIAL:
			_tick_special(delta)
		State.HURT:
			_tick_hurt(delta)
		State.DEAD:
			pass
	if state != State.DEAD:
		_separate(delta)
		pos_x += knock_v * delta
		knock_v = move_toward(knock_v, 0.0, delta * 420.0)
		pos_x = clampf(pos_x, game.play_left, game.play_right)
		depth = clampf(depth, 0.04, 0.96)
	_animate(delta)
	_sync()
	queue_redraw()


func take_damage(amount: float, from: Node) -> void:
	if dead or iframe > 0.0 or not _ready_done:
		return
	var armored := is_boss and (_boss_phase == "telegraph" or _boss_phase == "strike")
	hp -= amount
	flash = 0.1
	game.fx.text(position, str(int(round(amount))), Color(1.0, 0.86, 0.55) if team == 1 else Color(1.0, 0.45, 0.4))
	if team == 0 and not is_recruit:
		meter = minf(meter + 6.0, 100.0)
	if hp <= 0.0:
		hp = 0.0
		if team == 1 and not is_boss and not is_recruit and game.can_recruit() and randf() < 0.40:
			become_recruit()
			return
		die()
		return
	iframe = 0.42 if team == 0 and not is_recruit else 0.16
	game.sfx.play("hurt")
	if from:
		var dir := signf(pos_x - from.pos_x)
		if dir == 0.0:
			dir = -facing
		knock_v = dir * (40.0 if is_boss else 110.0)
	if armored or state == State.SPECIAL:
		return
	state = State.HURT
	_hurt_t = 0.16 if is_boss else 0.30
	combo_step = 0
	_combo_queued = false
	_set_anim("hurt")


func become_recruit() -> void:
	team = 0
	is_recruit = true
	max_hp = 48.0
	hp = max_hp
	dmg = maxf(7.0, dmg * 0.6)
	speed *= 0.92
	state = State.IDLE
	iframe = 0.7
	modulate = Color(0.58, 0.76, 1.08)
	_set_anim("idle")
	game.fx.text(position + Vector2(-36, -20), "SURRENDERS", Color(0.62, 0.86, 1.0))
	game.sfx.play("recruit")
	game.banner("An Ashblade kneels — a weak ally joins")
	game.mark_recruit()


func die() -> void:
	if dead:
		return
	dead = true
	hp = 0.0
	state = State.DEAD
	_set_anim("death")
	game.fx.spark(position, Color(1.0, 0.4, 0.25) if team == 1 else Color(0.7, 0.8, 1.0))
	if is_boss:
		game.sfx.play("boom")
		game.add_shake(16.0)
		game.on_boss_dead()
	else:
		game.sfx.play("hurt")
		if team == 0 and not is_recruit:
			game.on_hero_dead(self)


func _player(delta: float) -> void:
	var move: Vector2 = game.read_move()
	_move(move.x, move.y, delta, 1.0)
	if move.x != 0.0:
		facing = signf(move.x)
	if game.consume_special() and meter >= 100.0:
		start_special()
		return
	if kind == "bow":
		if game.attack_held() and attack_cd <= 0.0:
			start_attack()
	elif game.consume_attack():
		start_attack()


func _ai(delta: float) -> void:
	_think -= delta
	if _think <= 0.0:
		_think = 0.18
		_target = _pick_target()
	var foe = _target
	if foe == null or not is_instance_valid(foe) or foe.dead or foe.team == team:
		if team == 0:
			_follow_player(delta)
		else:
			_move(0.0, 0.0, delta, 1.0)
		return
	var dx := float(foe.pos_x) - pos_x
	var dd := float(foe.depth) - depth
	var close := absf(dx) < reach * 0.78 and absf(dd) < 0.12
	if close and attack_cd <= 0.0 and state != State.ATTACK:
		facing = signf(dx) if absf(dx) > 6.0 else facing
		if team == 0 and not is_recruit and meter >= 100.0 and randf() < 0.55:
			start_special()
		else:
			start_attack()
			attack_cd = randf_range(0.48, 0.75) if team == 0 else randf_range(0.7, 1.15)
		return
	var dir_x := 0.0
	if absf(dx) > reach * 0.72:
		dir_x = signf(dx)
	elif absf(dx) < 36.0:
		dir_x = -signf(dx if dx != 0.0 else facing)
	var dir_d := clampf(dd * 5.0, -1.0, 1.0)
	_move(dir_x, dir_d, delta, 0.92 if team == 0 else 0.82)
	if dir_x != 0.0:
		facing = signf(dir_x)


func _follow_player(delta: float) -> void:
	var leader = game.player
	if leader == null or leader == self or leader.dead:
		_move(0.0, 0.0, delta, 1.0)
		return
	var offsets := [Vector2(-100, -0.14), Vector2(90, 0.16), Vector2(-50, 0.12), Vector2(130, -0.08)]
	var slot: Vector2 = offsets[clampi(hero_index, 0, 3)] if hero_index >= 0 else Vector2(60, 0.1)
	var tx := float(leader.pos_x) + slot.x
	var td := clampf(float(leader.depth) + slot.y, 0.06, 0.94)
	var dx := tx - pos_x
	var dd := td - depth
	if absf(dx) < 14.0 and absf(dd) < 0.04:
		_move(0.0, 0.0, delta, 1.0)
		return
	_move(signf(dx) if absf(dx) > 14.0 else 0.0, clampf(dd * 6.0, -1.0, 1.0), delta, 0.9)
	if absf(dx) > 14.0:
		facing = signf(dx)


func _boss(delta: float) -> void:
	_boss_t -= delta
	var hero = game.nearest_living_hero(self)
	match _boss_phase:
		"approach":
			if hero:
				var dx := float(hero.pos_x) - pos_x
				var dd := float(hero.depth) - depth
				facing = signf(dx) if absf(dx) > 8.0 else facing
				var dir_x := 0.0 if absf(dx) < 120.0 else signf(dx)
				_move(dir_x, clampf(dd * 3.0, -1.0, 1.0), delta, 1.0)
				if (absf(dx) < 170.0 and absf(dd) < 0.22) or _boss_t <= 0.0:
					_begin_telegraph(hero)
			else:
				_move(0.0, 0.0, delta, 1.0)
		"telegraph":
			_move(0.0, 0.0, delta, 1.0)
			var pulse := 0.55 + 0.45 * absf(sin(life_t * 16.0))
			_sprite.modulate = Color(1.0, 0.45 + 0.2 * pulse, 0.4)
			if hero:
				facing = signf(float(hero.pos_x) - pos_x) if absf(float(hero.pos_x) - pos_x) > 8.0 else facing
			game.boss_warn = {
				"x": pos_x, "depth": depth, "facing": facing, "kind": _boss_kind,
			}
			if _boss_t <= 0.0:
				_boss_phase = "strike"
				_boss_t = 0.48 if _boss_kind == "charge" else 0.62
				_hit_done = false
				state = State.ATTACK
				_set_anim("attack")
				_attack_t = 0.0
				game.sfx.play("swing")
		"strike":
			# Movement and damage are handled in _tick_attack via is_boss.
			pass
		"recover":
			_move(0.0, 0.0, delta, 1.0)
			if _boss_t <= 0.0:
				_boss_phase = "approach"
				_boss_t = randf_range(0.8, 1.4)


func _begin_telegraph(hero: Node) -> void:
	_boss_pattern += 1
	if _boss_pattern % 3 == 0:
		_boss_kind = "charge"
	elif _boss_pattern % 3 == 1:
		_boss_kind = "slam"
	else:
		_boss_kind = "sweep"
	_boss_phase = "telegraph"
	_boss_t = 0.58 if _boss_kind == "charge" else 0.82
	if hero:
		facing = signf(float(hero.pos_x) - pos_x) if absf(float(hero.pos_x) - pos_x) > 4.0 else facing
	game.sfx.play("boom")


func start_attack() -> void:
	if state == State.DEAD or state == State.HURT or state == State.SPECIAL:
		return
	if kind == "bow" and attack_cd > 0.0 and combo_step == 0:
		return
	state = State.ATTACK
	_attack_t = 0.0
	_hit_done = false
	_hit_this = []
	_lunge_prev = 0.0
	_attack_dur = 0.46
	if kind == "hammer":
		_attack_dur = 0.60
	elif kind == "bow":
		_attack_dur = 0.38
		attack_cd = 0.40
	elif is_boss:
		_attack_dur = 0.62
	_set_anim("attack")
	if not is_boss:
		game.sfx.play("swing")
	if is_player and absf(game.read_move().x) < 0.2:
		_face_nearest()


func start_special() -> void:
	if meter < 100.0 or dead or is_recruit or is_boss:
		return
	if state == State.DEAD or state == State.HURT:
		return
	meter = 0.0
	state = State.SPECIAL
	_special_t = 0.0
	_special_hits = 0
	_hit_done = false
	_hit_this = []
	_set_anim("special")
	game.sfx.play("special")
	_face_nearest()
	if is_player:
		game.banner(display_name + "  ·  " + title)
		game.flash(Color(0.65, 0.82, 1.0, 0.28))
		game.add_shake(5.0)


func _tick_attack(delta: float) -> void:
	if is_boss and _boss_phase == "strike":
		_tick_boss_strike(delta)
		return
	_attack_t += delta
	var progress := clampf(_attack_t / _attack_dur, 0.0, 1.0)
	var amp := 32.0
	if kind == "spear":
		amp = 92.0
	elif kind == "hammer":
		amp = 24.0
	elif kind == "bow":
		amp = 6.0
	var lunge := sin(progress * PI) * amp * (1.0 + float(combo_step) * 0.12)
	pos_x += (lunge - _lunge_prev) * facing
	_lunge_prev = lunge
	if is_player and kind != "bow" and game.consume_attack():
		_combo_queued = true
	var hit_at := 0.40
	if kind == "hammer":
		hit_at = 0.5
	if not _hit_done and progress >= hit_at:
		_hit_done = true
		if kind == "bow":
			game.spawn_arrow(self, dmg, 0.0, 1.0)
		else:
			var mult := 1.0 + float(combo_step) * 0.2
			var reach_now := reach * (1.12 if combo_step == combo_max - 1 else 1.0)
			_deal(reach_now, dmg * mult, 0.15, "front")
			var color := Color(0.75, 0.88, 1.0) if team == 0 else Color(1.0, 0.35, 0.2)
			game.fx.slash(position, facing, color, reach_now * 0.85)
			if combo_step == combo_max - 1:
				game.add_shake(3.5)
	if progress >= 1.0:
		if _combo_queued and combo_step < combo_max - 1 and kind != "bow":
			combo_step += 1
			_combo_queued = false
			start_attack()
		else:
			combo_step = 0
			_combo_queued = false
			state = State.IDLE


func _tick_boss_strike(delta: float) -> void:
	_attack_t += delta
	_boss_t -= delta
	game.boss_warn = null
	if _boss_kind == "charge":
		if _attack_t <= delta + 0.001:
			_hit_this = []
		pos_x += facing * 560.0 * delta
		_deal(96.0, dmg, 0.18, "around")
		game.add_shake(3.0)
	elif not _hit_done and _attack_t > 0.28:
		_hit_done = true
		_hit_this = []
		var reach_now := 250.0 if _boss_kind == "sweep" else 210.0
		var slop := 0.28 if _boss_kind == "sweep" else 0.2
		_deal(reach_now, dmg, slop, "front")
		game.fx.slash(position, facing, Color(1.0, 0.25, 0.12), reach_now)
		game.fx.ring(position, Color(1.0, 0.3, 0.12), 160.0)
		game.add_shake(12.0)
		game.sfx.play("boom")
	if _boss_t <= 0.0:
		state = State.IDLE
		_set_anim("idle")
		_boss_phase = "recover"
		_boss_t = 0.7
		_sprite.modulate = Color.WHITE


func _tick_special(delta: float) -> void:
	_special_t += delta
	var progress := _special_t / _special_dur
	match kind:
		"sword":
			if _special_hits == 0 and progress > 0.28:
				_special_hits = 1
				_deal(210.0, dmg * 1.8, 0.22, "front")
				game.fx.slash(position, facing, Color(0.55, 0.85, 1.0), 170.0, 0.32)
			elif _special_hits == 1 and progress > 0.52:
				_special_hits = 2
				_hit_this = []
				_deal(240.0, dmg * 2.1, 0.26, "front")
				game.fx.slash(position, facing, Color(0.85, 0.95, 1.0), 200.0, 0.34)
				game.add_shake(6.0)
		"hammer":
			if progress < 0.35:
				pos_x += facing * 40.0 * delta
			if _special_hits == 0 and progress > 0.42:
				_special_hits = 1
				_deal(175.0, dmg * 2.2, 0.3, "around")
				game.fx.ring(position, Color(1.0, 0.78, 0.4), 170.0, 0.45)
				game.add_shake(11.0)
				game.sfx.play("boom")
		"bow":
			var need := mini(int(progress * 5.0) + (1 if progress > 0.05 else 0), 5)
			while _special_hits < need:
				var spread: float = [-0.16, -0.08, 0.0, 0.08, 0.16][_special_hits]
				game.spawn_arrow(self, dmg * 1.2, spread, 0.92 + float(_special_hits) * 0.04)
				_special_hits += 1
		"spear":
			if progress < 0.6:
				pos_x += facing * 520.0 * delta
				_deal(78.0, dmg * 1.85, 0.16, "around")
			if _special_hits == 0 and progress > 0.25:
				_special_hits = 1
				game.fx.slash(position, facing, Color(0.7, 1.0, 0.75), 140.0)
	if progress >= 1.0:
		state = State.IDLE


func _tick_hurt(delta: float) -> void:
	_hurt_t -= delta
	if _hurt_t <= 0.0:
		state = State.IDLE


func _move(dir_x: float, dir_d: float, delta: float, rate: float) -> void:
	var moving := absf(dir_x) > 0.1 or absf(dir_d) > 0.1
	pos_x += dir_x * speed * rate * delta
	depth += dir_d * 0.62 * rate * delta
	if moving:
		walk_phase += delta * 11.0
		if state == State.IDLE or state == State.WALK:
			state = State.WALK
	elif state == State.IDLE or state == State.WALK:
		state = State.IDLE


func _deal(reach_px: float, amount: float, depth_slop: float, mode: String) -> void:
	var connected := false
	for other in game.fighters:
		if other == self or other.dead or other.team == team or other.iframe > 0.0:
			continue
		var dx := float(other.pos_x) - pos_x
		var along := dx * facing
		var ad := absf(float(other.depth) - depth)
		var in_range := false
		if mode == "around":
			in_range = absf(dx) < reach_px and ad < depth_slop
		else:
			in_range = along > 8.0 and along < reach_px and ad < depth_slop
		if not in_range:
			continue
		if other in _hit_ids():
			continue
		_remember_hit(other)
		other.take_damage(amount, self)
		connected = true
		game.note_hit(other, true)
	if connected and team == 0 and not is_recruit:
		meter = minf(meter + 14.0, 100.0)


var _hit_this: Array = []


func _hit_ids() -> Array:
	return _hit_this


func _remember_hit(other: Node) -> void:
	_hit_this.append(other)


func _pick_target() -> Node:
	var best: Node = null
	var best_score := 1.0e12
	for other in game.fighters:
		if other == self or other.dead or other.team == team:
			continue
		var dx := float(other.pos_x) - pos_x
		var dd := (float(other.depth) - depth) * 280.0
		var score := dx * dx + dd * dd
		if score < best_score:
			best_score = score
			best = other
	return best


func _face_nearest() -> void:
	var foe := _pick_target()
	if foe:
		var dx := float(foe.pos_x) - pos_x
		if absf(dx) > 6.0:
			facing = signf(dx)


func _separate(delta: float) -> void:
	for other in game.fighters:
		if other == self or other.dead:
			continue
		var dx := pos_x - float(other.pos_x)
		var dd := depth - float(other.depth)
		var min_x := 96.0 if (is_boss or other.is_boss) else 62.0
		if absf(dx) < min_x and absf(dd) < 0.07:
			var dir := signf(dx)
			if dir == 0.0:
				dir = 1.0 if get_instance_id() > other.get_instance_id() else -1.0
			pos_x += dir * 90.0 * delta


func _set_anim(next: String) -> void:
	if not _frames.has(next):
		next = "idle"
	if _anim == next:
		return
	_anim = next
	_anim_t = 0.0


func _animate(delta: float) -> void:
	var desired := _anim
	if state == State.WALK:
		desired = "walk" if _frames.has("walk") else "idle"
	elif state == State.IDLE:
		desired = "idle"
	elif state == State.HURT:
		desired = "hurt"
	elif state == State.DEAD:
		desired = "death"
	elif state == State.ATTACK:
		desired = "attack"
	elif state == State.SPECIAL:
		desired = "special" if _frames.has("special") else "attack"
	_set_anim(desired)
	_anim_t += delta
	var frames: Array = _frames[_anim]
	var fps := 7.0
	var index := 0
	if state == State.ATTACK:
		index = clampi(int(clampf(_attack_t / maxf(_attack_dur, 0.01), 0.0, 0.999) * float(frames.size())), 0, frames.size() - 1)
	elif state == State.SPECIAL:
		index = clampi(int(clampf(_special_t / _special_dur, 0.0, 0.999) * float(frames.size())), 0, frames.size() - 1)
	elif state == State.DEAD:
		index = clampi(int(_anim_t * 6.0), 0, frames.size() - 1)
	else:
		if state == State.WALK:
			fps = 9.0
		elif state == State.HURT:
			fps = 10.0
		index = int(_anim_t * fps) % frames.size()
	var frame: Dictionary = frames[index]
	_sprite.texture = frame["tex"]
	_sprite.offset = frame["off"]


func _sync() -> void:
	position = Vector2(pos_x, game.depth_to_y(depth))
	var depth_scale := lerpf(0.90, 1.08, depth)
	var sc := base_scale * depth_scale
	var bob := 0.0
	var squash := 1.0
	var sway := 0.0
	if state == State.WALK:
		var step := sin(walk_phase)
		bob = step * -6.0
		squash = 1.0 + step * 0.045
		sway = sin(walk_phase * 0.5) * 2.5
	elif state == State.IDLE and not dead:
		var breath := sin(life_t * 2.1)
		bob = breath * -1.6
		squash = 1.0 + breath * 0.012
	_sprite.scale = Vector2(facing * sc / squash, sc * squash)
	_sprite.position = Vector2(sway, bob)
	if flash > 0.0:
		_sprite.modulate = Color(1.6, 1.4, 1.4)
	elif iframe > 0.0 and not dead and not is_boss:
		_sprite.modulate = Color(1, 1, 1, 0.55 if sin(life_t * 36.0) > 0.0 else 1.0)
	elif not (is_boss and _boss_phase == "telegraph"):
		_sprite.modulate = Color.WHITE


func _draw() -> void:
	var shadow := Color(0.05, 0.0, 0.0, 0.45) if team == 1 else Color(0, 0, 0, 0.42)
	var rx := 46.0 * (1.35 if is_boss else 1.0)
	_fill_ellipse(Vector2(0, 4), rx, 13.0, shadow)
	if is_player and not dead:
		var ring := Color(0.95, 0.8, 0.42, 0.85)
		_stroke_ellipse(Vector2(0, 4), rx + 6.0, 16.0, ring, 2.0)
	elif is_recruit and not dead:
		_stroke_ellipse(Vector2(0, 4), rx + 4.0, 15.0, Color(0.45, 0.75, 1.0, 0.8), 2.0)
	if is_recruit and not dead:
		var font := ThemeDB.fallback_font
		if font:
			draw_string(font, Vector2(-22, -base_scale * 330.0), "ALLY", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.65, 0.88, 1))


func _fill_ellipse(center: Vector2, rx: float, ry: float, color: Color) -> void:
	var points := PackedVector2Array()
	for i in 14:
		var angle := TAU * float(i) / 14.0
		points.append(center + Vector2(cos(angle) * rx, sin(angle) * ry))
	draw_colored_polygon(points, color)


func _stroke_ellipse(center: Vector2, rx: float, ry: float, color: Color, width: float) -> void:
	var points := PackedVector2Array()
	for i in 18:
		var angle := TAU * float(i) / 17.0
		points.append(center + Vector2(cos(angle) * rx, sin(angle) * ry))
	points.append(points[0])
	draw_polyline(points, color, width, true)


func _ensure_library() -> void:
	if not _library.is_empty():
		return
	for id in ANIMS.keys():
		_library[id] = {}
		for anim in ANIMS[id]:
			var frames: Array = []
			for n in range(1, 5):
				var path := "res://art/sprites/%s/%s_%s_%d.png" % [id, id, anim, n]
				var tex: Texture2D = load(path)
				var key := "%s/%s_%s_%d.png" % [id, id, anim, n]
				var off: Vector2 = Anchors.DATA.get(key, Vector2.ZERO)
				frames.append({"tex": tex, "off": off})
			_library[id][anim] = frames
