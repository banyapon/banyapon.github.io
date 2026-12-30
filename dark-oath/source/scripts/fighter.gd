extends Node2D
## One combatant: hero, companion, recruited soldier, enemy, or the boss.
## Spine-centered & foot-planted anchors with smooth velocity, distinct weapon ranges,
## anti-clustering tactical positioning, and translucent Alpha combat effects.

const Anchors = preload("res://scripts/anchors.gd")
const BLOOD_POOL = preload("res://art/sprites/blood/blood.png")
# Head-to-heel lengths in source pixels: standing / lying, excluding weapons.
# Malrec remains curled up, so preserve his deliberately shortened pose.
const CORPSE_BODY_LENGTHS := {
	"hero1": Vector2(288, 288), "hero2": Vector2(284, 284),
	"hero3": Vector2(292, 292), "hero4": Vector2(270, 270),
	"ally1": Vector2(274, 274),
	"ally2": Vector2(292, 292),
	"skel1": Vector2(227, 227),
	"enemy1": Vector2(252, 252), "enemy2": Vector2(298, 298),
	"boss1": Vector2(229, 229), "boss2": Vector2(306, 311),
	"boss5": Vector2(259, 249),
	"enemy3": Vector2(304, 304),
	"boss3": Vector2(304, 304),
	"enemy4": Vector2(287, 287),
	"boss4": Vector2(304, 304),
	"enemy5": Vector2(300, 300),
	"boss6": Vector2(280, 280),
	"enemy6": Vector2(285, 285),
	"boss7": Vector2(320, 320),
}

const ANIMS := {
	"hero1": ["idle", "walk", "attack", "hurt", "death", "special"],
	"hero2": ["idle", "walk", "attack", "hurt", "death", "special"],
	"hero3": ["idle", "walk", "attack", "hurt", "death", "special"],
	"hero4": ["idle", "walk", "attack", "hurt", "death", "special"],
	"ally1": ["idle", "walk", "attack", "hurt", "death"],
	"ally2": ["idle", "walk", "attack", "hurt", "death"],
	"skel1": ["idle", "walk", "attack", "hurt", "death"],
	"enemy1": ["idle", "walk", "attack", "hurt", "death"],
	"enemy2": ["idle", "walk", "attack", "hurt", "death"],
	"boss1": ["idle", "attack", "hurt", "death"],
	"boss2": ["idle", "attack", "hurt", "death", "special"],
	"boss5": ["idle", "walk", "attack", "hurt", "death"],
	"enemy3": ["idle", "walk", "attack", "hurt", "death"],
	"boss3": ["idle", "walk", "attack", "hurt", "death", "special"],
	"enemy4": ["idle", "walk", "attack", "hurt", "death"],
	"boss4": ["idle", "walk", "attack", "hurt", "death", "special"],
	"enemy5": ["idle", "walk", "attack", "hurt", "death"],
	"boss6": ["idle", "walk", "attack", "hurt", "death", "special"],
	"enemy6": ["idle", "walk", "attack", "hurt", "death"],
	"boss7": ["idle", "walk", "attack", "hurt", "death"],
}

const PING_PONG_WALK := {

	"enemy1": true,

}

const PING_PONG_SEQ := [0, 1, 2, 3, 2, 1]
const OSRIC_LANES: Array = [-0.30, -0.20, -0.10, 0.0, 0.10, 0.20, 0.30]
const CAPTAIN_LANES: Array = [-0.28, -0.14, 0.0, 0.14, 0.28]
const SEAL_LANES: Array = [-0.24, -0.12, 0.0, 0.12, 0.24]

const HALF_BODY_RECTS := {
	"hero1": Rect2(114, 20, 112, 126),
	"hero2": Rect2(82, 18, 112, 126),
	"hero3": Rect2(92, 14, 114, 128),
	"hero4": Rect2(84, 28, 108, 122),
	"ally1": Rect2(80, 22, 120, 136),
	"ally2": Rect2(115, 24, 140, 145),
	"skel1": Rect2(78, 28, 124, 136),
	"enemy1": Rect2(82, 40, 113, 128),
	"enemy2": Rect2(78, 16, 124, 150),
	"boss1": Rect2(87, 28, 124, 141),
	"boss2": Rect2(78, 18, 130, 150),
	"boss5": Rect2(130, 56, 150, 150),
	"enemy3": Rect2(110, 20, 130, 155),
	"boss3": Rect2(78, 22, 124, 150),
	"enemy4": Rect2(120, 20, 130, 155),
	"boss4": Rect2(72, 12, 136, 156),
	"enemy5": Rect2(90, 16, 110, 150),
	"boss6": Rect2(70, 40, 160, 120),
	"enemy6": Rect2(185, 20, 140, 155),
	"boss7": Rect2(235, 22, 145, 160),
}

const STATS := {
	"ally2": {
		"name": "Silver Lancer", "title": "Spear Guard", "range_tag": "Long - 210",
		"hp": 148.0, "dmg": 17.5, "speed": 188.0,
		"reach": 210.0, "engage_min": 130.0, "engage_max": 188.0, "depth_slop": 0.16,
		"scale": 0.48, "kind": "spear", "combo": 1, "aura": Color(0.36, 0.78, 1.0),
	},
	"hero1": {
		"name": "Kael", "title": "Oathblade", "range_tag": "Mid - 162",
		"hp": 155.0, "dmg": 15.5, "speed": 250.0,
		"reach": 162.0, "engage_min": 102.0, "engage_max": 144.0, "depth_slop": 0.16,
		"scale": 0.50, "kind": "sword", "combo": 3, "aura": Color(0.48, 0.82, 1.0),
	},
	"hero2": {
		"name": "Brynn", "title": "Warhammer", "range_tag": "Close AoE - 114",
		"hp": 205.0, "dmg": 26.0, "speed": 202.0,
		"reach": 114.0, "engage_min": 64.0, "engage_max": 98.0, "depth_slop": 0.23,
		"scale": 0.52, "kind": "hammer", "combo": 2, "aura": Color(1.0, 0.64, 0.28),
	},
	"hero3": {
		"name": "Sera", "title": "Ashbow", "range_tag": "Ranged - 480",
		"hp": 122.0, "dmg": 13.5, "speed": 240.0,
		"reach": 480.0, "engage_min": 255.0, "engage_max": 430.0, "depth_slop": 0.13,
		"scale": 0.50, "kind": "bow", "combo": 1, "aura": Color(0.42, 0.95, 0.88),
	},
	"hero4": {
		"name": "Doran", "title": "Spear", "range_tag": "Long - 252",
		"hp": 145.0, "dmg": 17.5, "speed": 232.0,
		"reach": 252.0, "engage_min": 168.0, "engage_max": 228.0, "depth_slop": 0.14,
		"scale": 0.50, "kind": "spear", "combo": 3, "aura": Color(0.60, 1.0, 0.72),
	},
	"ally1": {
		"name": "Vardim Guard", "title": "Infantry", "range_tag": "Melee - 134",
		"hp": 85.0, "dmg": 11.5, "speed": 172.0,
		"reach": 134.0, "engage_min": 78.0, "engage_max": 116.0, "depth_slop": 0.16,
		"scale": 0.47, "kind": "sword", "combo": 1, "aura": Color(0.36, 0.78, 1.0),
	},
	"skel1": {
		"name": "Bone Raider", "title": "Undead", "range_tag": "Melee - 130",
		"hp": 92.0, "dmg": 14.5, "speed": 168.0,
		"reach": 130.0, "engage_min": 78.0, "engage_max": 112.0, "depth_slop": 0.15,
		"scale": 0.48, "kind": "axe", "combo": 1, "aura": Color(0.84, 0.78, 0.62),
	},
	"enemy1": {
		"name": "Ashblade", "title": "Soldier", "range_tag": "Melee - 124",
		"hp": 58.0, "dmg": 9.0, "speed": 156.0,
		"reach": 124.0, "engage_min": 78.0, "engage_max": 108.0, "depth_slop": 0.15,
		"scale": 0.47, "kind": "axe", "combo": 1, "aura": Color(1.0, 0.36, 0.22),
	},
	"boss1": {
		"name": "Malrec", "title": "Warlord", "range_tag": "Colossal - 236",
		"hp": 880.0, "dmg": 28.0, "speed": 128.0,
		"reach": 236.0, "engage_min": 128.0, "engage_max": 196.0, "depth_slop": 0.22,
		"scale": 0.68, "kind": "boss", "combo": 1, "aura": Color(1.0, 0.24, 0.16),
	},
	"enemy2": {
		"name": "Veyra", "title": "Ashwitch", "range_tag": "Hex - 240",
		"hp": 96.0, "dmg": 14.0, "speed": 150.0,
		"reach": 230.0, "engage_min": 160.0, "engage_max": 230.0, "depth_slop": 0.16,
		"scale": 0.50, "kind": "magic", "combo": 1, "aura": Color(0.62, 0.28, 1.0),
	},
	"boss2": {
		"name": "Halven", "title": "Oathbreaker", "range_tag": "Runeblade - 260",
		"hp": 1260.0, "dmg": 34.0, "speed": 138.0,
		"reach": 250.0, "engage_min": 120.0, "engage_max": 210.0, "depth_slop": 0.22,
		"scale": 0.70, "kind": "boss", "combo": 1, "aura": Color(0.72, 0.45, 1.0),
	},
	"boss5": {
		"name": "Veyron", "title": "Crimson Visor", "range_tag": "Cavalry - 275",
		"hp": 1620.0, "dmg": 36.0, "speed": 225.0,
		"reach": 275.0, "engage_min": 130.0, "engage_max": 235.0, "depth_slop": 0.22,
		"scale": 0.74, "kind": "boss", "combo": 1, "aura": Color(0.95, 0.22, 0.24),
	},
	"enemy3": {
		"name": "Hestra", "title": "Bell-Maul", "range_tag": "Close AoE - 128",
		"hp": 140.0, "dmg": 18.0, "speed": 146.0,
		"reach": 128.0, "engage_min": 70.0, "engage_max": 108.0, "depth_slop": 0.20,
		"scale": 0.52, "kind": "hammer", "combo": 1, "aura": Color(0.92, 0.42, 0.22),
	},
	"boss3": {
		"name": "Ysold", "title": "Bell-Warden", "range_tag": "Bellbow - 320",
		"hp": 1980.0, "dmg": 40.0, "speed": 310.0,
		"reach": 320.0, "engage_min": 160.0, "engage_max": 280.0, "depth_slop": 0.20,
		"scale": 0.50, "kind": "boss", "combo": 1, "aura": Color(0.95, 0.55, 0.22),
	},
	"enemy4": {
		"name": "Orren", "title": "Pike-Saint", "range_tag": "Long - 248",
		"hp": 168.0, "dmg": 20.0, "speed": 158.0,
		"reach": 248.0, "engage_min": 160.0, "engage_max": 220.0, "depth_slop": 0.14,
		"scale": 0.50, "kind": "spear", "combo": 1, "aura": Color(0.86, 0.82, 0.62),
	},
	"boss4": {
		"name": "Solun", "title": "Choir-Mage", "range_tag": "Canticle - 280",
		"hp": 2400.0, "dmg": 46.0, "speed": 126.0,
		"reach": 280.0, "engage_min": 140.0, "engage_max": 240.0, "depth_slop": 0.22,
		"scale": 0.74, "kind": "boss", "combo": 1, "aura": Color(0.95, 0.78, 0.34),
	},
	"enemy5": {
		"name": "Hask", "title": "Coin-Warden", "range_tag": "Flail - 150",
		"hp": 190.0, "dmg": 22.0, "speed": 150.0,
		"reach": 150.0, "engage_min": 80.0, "engage_max": 128.0, "depth_slop": 0.18,
		"scale": 0.50, "kind": "axe", "combo": 1, "aura": Color(0.95, 0.72, 0.28),
	},
	"boss6": {
		"name": "Mintwyrm", "title": "Die-Beast", "range_tag": "Beast - 280",
		"hp": 3100.0, "dmg": 52.0, "speed": 280.0,
		"reach": 280.0, "engage_min": 80.0, "engage_max": 220.0, "depth_slop": 0.28,
		"scale": 0.78, "kind": "boss", "combo": 1, "aura": Color(1.0, 0.72, 0.18),
	},
	"enemy6": {
		"name": "Ash Hand", "title": "Vael's Levy", "range_tag": "Spear - 140",
		"hp": 72.0, "dmg": 9.0, "speed": 150.0,
		"reach": 140.0, "engage_min": 80.0, "engage_max": 120.0, "depth_slop": 0.16,
		"scale": 0.46, "kind": "spear", "combo": 1, "aura": Color(0.85, 0.2, 0.16),
	},
	"boss7": {
		"name": "Vael", "title": "Wyrmlance", "range_tag": "Dragon - 300",
		"hp": 2600.0, "dmg": 44.0, "speed": 210.0,
		"reach": 300.0, "engage_min": 120.0, "engage_max": 240.0, "depth_slop": 0.24,
		"scale": 0.62, "kind": "boss", "combo": 1, "aura": Color(0.95, 0.45, 0.12),
	},
}

enum State { IDLE, WALK, ATTACK, SPECIAL, HURT, DEAD }

var revive_remaining := 120.0
var pending_death := false
var arrival_height := 0.0
var arrival_velocity := 0.0
var formation_slot := Vector2.ZERO
var game: Node
var char_id := "hero1"
var team := 0
var is_player := false
var is_boss := false
var is_recruit := false
var is_conscript := false
var is_promoted := false
var is_undead := false
var unit_level := 0
var hero_index := -1
var custom_name := ""
var custom_title := ""
var pos_x := 400.0
var depth := 0.5
var facing := 1.0

var display_name := "Kael"
var title := ""
var range_tag := ""
var max_hp := 100.0
var hp := 100.0
var dmg := 10.0
var speed := 200.0
var reach := 120.0
var engage_min := 80.0
var engage_max := 110.0
var depth_slop := 0.16
var base_scale := 0.5
var kind := "sword"
var combo_max := 1
var aura_color := Color(0.55, 0.82, 1.0)
var meter := 0.0
var dead := false
var gibbed := false
var oath_abandoned := false
var _blood_pool: Sprite2D
var portrait: Texture2D

var state: int = State.IDLE
var iframe := 0.0
var attack_cd := 0.0
var flash := 0.0
var shield_t := 0.0
var ranged_slash_t := 0.0
var life_t := 0.0
var knock_v := 0.0

var _vel_x := 0.0
var _vel_d := 0.0
var _move_mag := 0.0
var _idle_hold := 0.0
var _turn_cd := 0.0
var _lane_bias := 0.0
var _flank_pref := -1.0

var _attack_t := 0.0
var _attack_dur := 0.5
var _hit_done := false
var _lunge_prev := 0.0
var combo_step := 0
var _combo_queued := false
var _ghost_cd := 0.0

var _special_t := 0.0
var _special_dur := 0.72
var _special_hits := 0

var _hurt_t := 0.0
var _anim := "idle"
var _anim_t := 0.0
var _walk_cycle_t := 0.0
var _cur_anim_scale := 1.0
var _vis_bob := 0.0
var _sprite: Sprite2D
var _frames := {}
var _ready_done := false

var _boss_phase := "approach"
var _boss_t := 0.0
var _boss_dur := 0.8
var _boss_kind := "slam"
var _leap_y := 0.0
var _boss_pattern := 0
var _target: Node = null
var _think := 0.0
var _hit_this: Array = []

var no_surrender := false
var cutscene_walking := false
var _cut_tx := 0.0
var _cut_td := 0.5
var _cut_face := 0.0
var _cut_spd := 1.0

static var _library := {}
static var _spawn_serial := 0


func _ready() -> void:
	var stats: Dictionary = STATS[char_id] if STATS.has(char_id) else PatchManager.actor_definition(char_id)
	display_name = custom_name if not custom_name.is_empty() else stats["name"]
	title = custom_title if not custom_title.is_empty() else stats["title"]
	range_tag = stats["range_tag"]
	max_hp = float(stats["hp"])
	hp = max_hp
	dmg = float(stats["dmg"])
	speed = float(stats["speed"])
	reach = float(stats["reach"])
	engage_min = float(stats["engage_min"])
	engage_max = float(stats["engage_max"])
	depth_slop = float(stats["depth_slop"])
	base_scale = float(stats["scale"])
	kind = stats["kind"]
	combo_max = int(stats["combo"])
	aura_color = stats["aura"]
	if char_id == "skel1":
		is_undead = true
		no_surrender = true

	_spawn_serial += 1
	formation_slot = Vector2(-100.0-float(_spawn_serial % 8)*60.0+randf_range(-22,22), (float(_spawn_serial % 5)-2)*0.14)
	var slot_idx := hero_index if hero_index >= 0 else (_spawn_serial % 7)
	var biases := [-0.11, 0.11, -0.06, 0.06, -0.025, 0.025, 0.0]
	_lane_bias = float(biases[slot_idx % biases.size()])
	_flank_pref = -1.0 if (slot_idx % 2 == 0) else 1.0
	_walk_cycle_t = randf() * 2.0

	if char_id == "enemy1" or char_id == "enemy2" or char_id == "enemy3" or char_id == "enemy4" or char_id == "enemy5" or char_id == "skel1":
		max_hp *= randf_range(0.9, 1.15)
		hp = max_hp
		speed *= randf_range(0.92, 1.08)
		var r_mul := randf_range(0.92, 1.10)
		reach *= r_mul
		engage_min *= r_mul
		engage_max *= r_mul
		attack_cd = randf_range(0.15, 0.65)

	_ensure_library()
	_frames = _library[char_id]
	_blood_pool = Sprite2D.new()
	_blood_pool.texture = BLOOD_POOL
	_blood_pool.visible = false
	_blood_pool.position = Vector2(0, 4)
	add_child(_blood_pool)
	_sprite = Sprite2D.new()
	_sprite.centered = true
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(_sprite)
	var idle_frames: Array = _frames["idle"]
	var atlas := AtlasTexture.new()
	atlas.atlas = idle_frames[0]["tex"]
	atlas.region = HALF_BODY_RECTS.get(char_id, Rect2(180, 20, 160, 170))
	portrait = atlas
	_ready_done = true
	_animate(0.0)
	_sync(1.0)


func get_target() -> Node:
	return _target


static func content_sprite(id: String, anim: String, n: int) -> String:
	var base := "res://art/sprites/%s/%s_%s_%d.png" % [id, id, anim, n]
	if FileAccess.file_exists(base):
		return base
	var act4 := "res://dlc/act4/sprites/%s/%s_%s_%d.png" % [id, id, anim, n]
	if FileAccess.file_exists(act4):
		return act4
	var act3 := "res://dlc/act3/sprites/%s/%s_%s_%d.png" % [id, id, anim, n]
	if FileAccess.file_exists(act3):
		return act3
	return "res://dlc/act2/sprites/%s/%s_%s_%d.png" % [id, id, anim, n]


static func make_half_portrait(cid: String) -> AtlasTexture:
	var path := "res://art/sprites/%s/%s_idle_1.png" % [cid, cid]
	var tex: Texture2D = load(path) if STATS.has(cid) else Engine.get_main_loop().root.get_node("PatchManager").texture(content_sprite(cid, "idle", 1))
	var atlas := AtlasTexture.new()
	atlas.atlas = tex
	atlas.region = HALF_BODY_RECTS.get(cid, Rect2(180, 20, 160, 170))
	return atlas


func walk_to(tx: float, td: float, end_facing := 0.0, spd_mul := 1.0) -> void:
	cutscene_walking = true
	_cut_tx = tx
	_cut_td = clampf(td, 0.06, 0.94)
	_cut_face = end_facing
	_cut_spd = spd_mul
	if state != State.DEAD:
		state = State.WALK


func stop_cutscene_walk(snap_to_goal := false) -> void:
	if snap_to_goal and cutscene_walking:
		pos_x = _cut_tx
		depth = _cut_td
	cutscene_walking = false
	_vel_x = 0.0
	_vel_d = 0.0
	_move_mag = 0.0
	if _cut_face != 0.0:
		facing = _cut_face
	if not dead:
		state = State.IDLE


func has_arrived() -> bool:
	return not cutscene_walking


func _tick_cutscene(delta: float) -> void:
	if dead:
		return
	if not cutscene_walking:
		_move_smooth(0.0, 0.0, delta, 1.0)
		return
	var dx := _cut_tx - pos_x
	var dd := _cut_td - depth
	if absf(dx) <= 9.0 and absf(dd) <= 0.024:
		pos_x = _cut_tx
		depth = _cut_td
		stop_cutscene_walk(false)
		return
	var mx := clampf(dx / 32.0, -1.0, 1.0) if absf(dx) > 6.0 else 0.0
	var md := clampf(dd * 5.0, -1.0, 1.0) if absf(dd) > 0.015 else 0.0
	if absf(dx) > 6.0:
		facing = signf(dx)
	_move_smooth(mx, md, delta, _cut_spd)


func _process(delta: float) -> void:
	if not _ready_done or game == null:
		return
	delta = minf(delta, 0.033)
	if game.paused or pending_death:
		return
	if arrival_height > 0.0:
		arrival_velocity += 1000.0 * delta
		arrival_height = maxf(0.0, arrival_height-arrival_velocity*delta)
		_animate(delta)
		_sync(delta)
		return
	if "in_cutscene" in game and bool(game.in_cutscene):
		life_t += delta
		flash = maxf(flash - delta, 0.0)
		_tick_cutscene(delta)
		_animate(delta)
		_sync(delta)
		queue_redraw()
		return
	if game.hitstop > 0.0 or game.phase != "play":
		_animate(delta if game.phase != "play" else 0.0)
		_sync(delta)
		queue_redraw()
		return

	life_t += delta
	iframe = maxf(iframe - delta, 0.0)
	attack_cd = maxf(attack_cd - delta, 0.0)
	flash = maxf(flash - delta, 0.0)
	shield_t = maxf(shield_t - delta, 0.0)
	ranged_slash_t = maxf(ranged_slash_t - delta, 0.0)
	_turn_cd = maxf(_turn_cd - delta, 0.0)
	_ghost_cd = maxf(_ghost_cd - delta, 0.0)

	match state:
		State.IDLE, State.WALK:
			if is_player:
				_player(delta)
			elif is_boss:
				_boss(delta)
			else:
				_ai(delta)
		State.ATTACK:
			_vel_x = move_toward(_vel_x, 0.0, speed * 9.0 * delta)
			_vel_d = move_toward(_vel_d, 0.0, 4.5 * delta)
			_tick_attack(delta)
		State.SPECIAL:
			_vel_x = move_toward(_vel_x, 0.0, speed * 9.0 * delta)
			_vel_d = move_toward(_vel_d, 0.0, 4.5 * delta)
			_tick_special(delta)
		State.HURT:
			_vel_x = move_toward(_vel_x, 0.0, speed * 8.0 * delta)
			_vel_d = move_toward(_vel_d, 0.0, 4.5 * delta)
			_tick_hurt(delta)
		State.DEAD:
			_vel_x = 0.0
			_vel_d = 0.0

	if state != State.DEAD:
		_separate(delta)
		game.campaign.resolve_obstacles(self)
		pos_x += knock_v * delta
		knock_v = move_toward(knock_v, 0.0, delta * 460.0)
		pos_x = clampf(pos_x, game.play_left, game.play_right)
		if not is_player and team == 0 and "cam_x" in game:
			var cx := float(game.cam_x)
			var tether := 760.0 if is_conscript else 620.0
			if absf(pos_x - cx) > tether:
				pos_x = move_toward(pos_x, clampf(pos_x, cx - (tether - 60.0), cx + (tether - 60.0)), speed * 1.45 * delta)
		depth = clampf(depth, 0.05, 0.95)

	_animate(delta)
	_sync(delta)
	if char_id == "boss3" and not dead and state == State.WALK and _move_mag > 0.35 and _ghost_cd <= 0.0:
		_ghost_cd = 0.065
		_emit_afterimage(0.28, 0.22)
	queue_redraw()


func take_damage(amount: float, from: Node) -> void:
	if dead or pending_death or arrival_height > 0.0 or iframe > 0.0 or not _ready_done:
		return
	var shielded := shield_t > 0.0
	var armored := shielded or (is_boss and (_boss_phase == "telegraph" or _boss_phase == "strike"))
	if shielded:
		amount = maxf(1.0, amount * 0.20)
		game.fx.ring(position, Color(0.42, 0.88, 1.0), 78.0, 0.24)
	var hit_direction := -facing
	if is_instance_valid(from):
		hit_direction = signf(pos_x - float(from.pos_x))
		if hit_direction == 0.0:
			hit_direction = -facing
	if not shielded:
		game.fx.blood_hit(position + Vector2(0, -100.0 * base_scale), hit_direction, amount >= hp)
	hp -= amount
	flash = 0.11
	game.fx.text(position, str(int(round(amount))), Color(0.55, 0.92, 1.0) if shielded else (Color(1.0, 0.88, 0.56) if team == 1 else Color(1.0, 0.45, 0.4)))
	if team == 0 and not is_recruit and not is_conscript:
		meter = minf(meter + 7.0, 100.0)
	if hp <= 0.0:
		hp = 0.0
		if not no_surrender and not is_undead and team == 1 and not is_boss and not is_recruit and game.can_recruit() and randf() < 0.40:
			become_recruit()
			return
		die()
		return
	iframe = 0.42 if team == 0 and not is_recruit else 0.16
	game.sfx.play("hurt")
	if from:
		var dir := signf(pos_x - float(from.pos_x))
		if dir == 0.0:
			dir = -facing
		var push := 42.0 if is_boss else 125.0
		if from.kind == "hammer":
			push *= 1.35
		elif from.kind == "spear":
			push *= 1.15
		knock_v = dir * push
	if armored or state == State.SPECIAL:
		return
	state = State.HURT
	_hurt_t = 0.16 if is_boss else 0.28
	combo_step = 0
	_combo_queued = false
	_set_anim("hurt")


func become_recruit() -> void:
	team = 0
	is_recruit = true
	max_hp = 52.0
	hp = max_hp
	dmg = maxf(7.0, dmg * 0.65)
	speed *= 0.94
	aura_color = Color(0.48, 0.78, 1.0)
	state = State.IDLE
	iframe = 0.7
	modulate = Color(0.66, 0.82, 1.08)
	_set_anim("idle")
	game.fx.aura_burst(position, Color(0.55, 0.85, 1.0), 95.0)
	game.fx.text(position + Vector2(-36, -20), "SURRENDERS", Color(0.62, 0.86, 1.0))
	game.sfx.play("recruit")
	game.banner("%s has defected to our side!" % display_name)
	game.mark_recruit()


func configure_blue_soldier(level: int) -> void:
	team = 0
	is_conscript = true
	no_surrender = true
	unit_level = clampi(level, 1, 3)
	aura_color = Color(0.32, 0.78, 1.0)
	match unit_level:
		1:
			display_name = "Vardim Levy"
			max_hp = 85.0
			dmg = 11.5
			speed = 170.0
			reach = 130.0
			engage_min = 76.0
			engage_max = 114.0
			base_scale = 0.46
			modulate = Color(0.92, 0.94, 1.0)
		2:
			display_name = "Vardim Guard"
			max_hp = 148.0
			dmg = 17.5
			speed = 188.0
			reach = 144.0
			engage_min = 82.0
			engage_max = 128.0
			base_scale = 0.48
			modulate = Color(0.96, 1.0, 1.08)
		_:
			display_name = "Royal Oathguard"
			max_hp = 235.0
			dmg = 25.5
			speed = 204.0
			reach = 160.0
			engage_min = 88.0
			engage_max = 142.0
			base_scale = 0.51
			modulate = Color(1.02, 1.08, 1.18)
	if char_id == "ally2":
		display_name = "Silver Lancer"
		title = "Spear Guard"
		kind = "spear"
		reach = 210.0
		engage_min = 130.0
		engage_max = 188.0
		range_tag = "Long - 210"
	hp = max_hp


func can_revive() -> bool:
	return dead and not gibbed and not oath_abandoned and hero_index >= 0 and revive_remaining > 0.0


func revive(hp_ratio: float = 0.65) -> bool:
	if not can_revive():
		return false
	dead = false
	revive_remaining = 120.0
	hp = maxf(25.0, max_hp * hp_ratio)
	meter = maxf(meter, 25.0)
	state = State.IDLE
	iframe = 1.6
	_blood_pool.visible = false
	_sprite.visible = true
	_set_anim("idle")
	game.fx.aura_burst(position, Color(1.0, 0.90, 0.48), 145.0)
	game.fx.ring(position, Color(1.0, 0.92, 0.56), 115.0, 0.45)
	game.fx.text(position + Vector2(-30, -34), "REVIVED!", Color(1.0, 0.92, 0.54))
	game.sfx.play("special")
	return true


func promote_to_hero(slot_index: int, new_name: String, new_title: String) -> void:
	team = 0
	hero_index = slot_index
	is_promoted = true
	is_recruit = false
	is_conscript = false
	no_surrender = true
	dead = false
	gibbed = false
	custom_name = new_name
	custom_title = new_title
	display_name = new_name
	title = new_title
	max_hp = maxf(max_hp * 1.45, 155.0)
	hp = max_hp
	dmg = maxf(dmg * 1.35, 16.5)
	speed = maxf(speed * 1.18, 224.0)
	combo_max = 3 if kind != "bow" and kind != "magic" else 1
	meter = 65.0
	base_scale = maxf(base_scale, 0.50)
	aura_color = Color(0.46, 0.86, 1.0) if char_id in ["ally1", "ally2"] else (Color(0.76, 0.52, 1.0) if char_id == "enemy2" else Color(1.0, 0.72, 0.36))
	modulate = Color.WHITE
	state = State.IDLE
	iframe = 1.4
	_set_anim("idle")
	game.fx.aura_burst(position, aura_color, 165.0)
	game.fx.text(position + Vector2(-46, -34), "PROMOTED TO HERO!", Color(1.0, 0.90, 0.48))
	game.sfx.play("recruit")


func die(shatter: Variant = null) -> void:
	if dead or pending_death:
		return
	gibbed = false if char_id in ["hero1", "teren", "cord_archer", "osric", "gate_ghost", "wall_dead", "night_captain", "slag_door", "sealwright"] else (bool(shatter) if shatter != null else randf() < 0.30)
	var scripted := "scripted_doom" in game and bool(game.scripted_doom)
	if gibbed and hero_index >= 0 and not scripted and game.campaign.begin_permanent_death(self):
		return
	if gibbed:
		var source_bounds := Rect2i()
		for frame in _frames[_anim]:
			if frame["tex"] == _sprite.texture:
				source_bounds = frame["bounds"]
				break
		game.fx.shatter_body(_sprite.texture, position + _sprite.position, _sprite.offset, _sprite.scale, source_bounds)
	game.fx.blood_hit(position + Vector2(0, -100.0 * base_scale), -facing, true)
	_blood_pool.visible = true
	_sprite.visible = not gibbed
	dead = true
	revive_remaining = 120.0
	hp = 0.0
	shield_t = 0.0
	ranged_slash_t = 0.0
	state = State.DEAD
	_set_anim("death")
	game.fx.spark(position, Color(1.0, 0.4, 0.25) if team == 1 else Color(0.7, 0.82, 1.0), true)
	if team == 1 and not is_recruit and not is_conscript and game.has_method("spawn_gold_drop"):
		var drop_val := 60 if is_boss else randi_range(3, 7)
		game.spawn_gold_drop(pos_x, depth, drop_val)
		if is_boss or randf() < 0.20:
			game.campaign.spawn_potion(pos_x, depth)
	if is_boss:
		game.fx.aura_burst(position, Color(1.0, 0.28, 0.14), 210.0)
		game.sfx.play("boom")
		game.add_shake(16.0)
		game.on_boss_dead()
	else:
		game.sfx.play("hurt")
		if team == 0 and not is_recruit and not is_conscript and not scripted:
			game.on_hero_dead(self)


func _player(delta: float) -> void:
	var move: Vector2 = game.read_move()
	_move_smooth(move.x, move.y, delta, 1.0)
	if absf(move.x) > 0.18:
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
	if team == 0 and game.flow == "giant" and is_instance_valid(game.giant):
		var dodge: float = game.giant.dodge_direction(self)
		if dodge != 0.0:
			_move_smooth(0.0, dodge, delta, 1.0)
			return
	if team == 0 and hero_index >= 0 and hp < max_hp * 0.65:
		var potion: Node = game.campaign.nearest_potion(self)
		if potion != null:
			_move_smooth(clampf((potion.pos_x-pos_x)/35.0,-1,1), clampf((potion.depth-depth)*5,-1,1),delta,1.0)
			return
	_think -= delta
	if _think <= 0.0:
		_think = randf_range(0.16, 0.26)
		_target = _pick_target()
	var foe = _target
	if foe == null or not is_instance_valid(foe) or foe.dead or foe.team == team:
		_target = null
		if team == 0:
			_follow_player(delta)
		else:
			_move_smooth(0.0, 0.0, delta, 1.0)
		return

	var foe_x := float(foe.pos_x)
	var foe_d := float(foe.depth)
	var dx := foe_x - pos_x
	var abs_dx := absf(dx)
	var target_d := clampf(foe_d + _lane_bias, 0.07, 0.93)
	var dd := target_d - depth
	var raw_dd := absf(foe_d - depth)
	var strike_slop := maxf(depth_slop, 0.24) if foe.char_id == "giant" else depth_slop

	# Ranged archer kiting & firing lane logic (stays inside visible camera window)
	if kind == "bow":
		var cx: float = float(game.cam_x) if ("cam_x" in game) else (float(game.play_left) + float(game.play_right)) * 0.5
		var win_left: float = maxf(float(game.play_left) + 65.0, cx - 520.0)
		var win_right: float = minf(float(game.play_right) - 65.0, cx + 520.0)
		var nearest := _nearest_enemy_dist()
		var dir_x := 0.0
		var dir_d := 0.0
		if nearest.x < engage_min:
			var away := -signf(nearest.y)
			if away == 0.0:
				away = -1.0 if pos_x > cx else 1.0
			if (away < 0.0 and pos_x < win_left) or (away > 0.0 and pos_x > win_right):
				dir_x = -away * 0.65
				dir_d = 1.0 if depth < 0.5 else -1.0
			else:
				dir_x = away
				dir_d = clampf(dd * 4.2, -1.0, 1.0)
		elif abs_dx > engage_max:
			dir_x = signf(dx)
			dir_d = clampf(dd * 4.2, -1.0, 1.0)
		else:
			if absf(dd) > 0.032:
				dir_d = clampf(dd * 4.5, -0.85, 0.85)
		_move_smooth(dir_x, dir_d, delta, 0.94)
		if dir_x != 0.0 and _turn_cd <= 0.0:
			_set_ai_facing(signf(dir_x))
		elif abs_dx > 18.0 and dir_x == 0.0:
			_set_ai_facing(signf(dx))
		if abs_dx <= reach and abs_dx >= 110.0 and raw_dd < strike_slop and attack_cd <= 0.0:
			facing = signf(dx) if abs_dx > 8.0 else facing
			if meter >= 100.0 and randf() < 0.55:
				start_special()
			else:
				start_attack()
				attack_cd = randf_range(0.52, 0.78)
		return

	# Melee / Polearm tactical flank & distinct standoff range
	# Allied soldiers vs Boss: max 2-3 engage at once; others hold outer perimeter watching!
	var active_peers := 0
	for ally in game.fighters:
		if ally == self or ally.dead or ally.team != team:
			continue
		if ally.has_method("get_target") and ally.get_target() == foe and ((ally.get_instance_id() + int(life_t / 2.5)) % 17) < ((get_instance_id() + int(life_t / 2.5)) % 17):
			active_peers += 1
	var max_peers := 3 if (foe.is_boss and (is_conscript or is_recruit)) else 4
	var over_cap := active_peers >= max_peers

	var side := _desired_side(foe)
	var ring_mul := 1.95 if (foe.is_boss and over_cap) else (1.55 if over_cap else 0.5)
	var desired_dist := (engage_min + engage_max) * ring_mul
	var goal_x := clampf(foe_x + side * desired_dist, game.play_left + 28.0, game.play_right - 28.0)
	var to_goal_x := goal_x - pos_x

	var in_strike_x := (not over_cap) and abs_dx >= engage_min * 0.72 and abs_dx <= engage_max * 1.04
	var in_strike_d := raw_dd < strike_slop * 0.82
	if in_strike_x and in_strike_d and attack_cd <= 0.0 and state != State.ATTACK:
		if abs_dx > 8.0:
			facing = signf(dx)
		if team == 0 and not is_recruit and meter >= 100.0 and randf() < 0.55:
			start_special()
		else:
			start_attack()
			attack_cd = randf_range(0.50, 0.80) if team == 0 else randf_range(0.78, 1.25)
		return

	var move_x := 0.0
	if absf(to_goal_x) > 22.0:
		move_x = clampf(to_goal_x / 52.0, -1.0, 1.0)
	elif abs_dx < engage_min * 0.82:
		move_x = -signf(dx if abs_dx > 2.0 else facing) * 0.85

	var move_d := 0.0
	if absf(dd) > 0.032:
		move_d = clampf(dd * 4.6, -1.0, 1.0)

	_move_smooth(move_x, move_d, delta, 0.90 if team == 0 else 0.82)
	if absf(move_x) > 0.35:
		_set_ai_facing(signf(move_x))
	elif abs_dx > 16.0:
		_set_ai_facing(signf(dx))


func _nearest_enemy_dist() -> Vector2:
	var best_d := 1.0e9
	var best_dx := 0.0
	for other in game.combat_targets():
		if other == self or other.dead or other.team == team:
			continue
		var dx := float(other.pos_x) - pos_x
		var d := absf(dx) + absf(float(other.depth) - depth) * 190.0
		if d < best_d:
			best_d = d
			best_dx = dx
	return Vector2(best_d, best_dx)


func _desired_side(foe: Node) -> float:
	if foe.char_id == "giant":
		return -1.0
	var foe_x := float(foe.pos_x)
	# Long-range spear prefers staying on the party side rather than running past enemies
	if kind == "spear":
		var natural := -1.0 if pos_x <= foe_x else 1.0
		if natural < 0.0 and foe_x - engage_max < game.play_left + 20.0:
			return 1.0
		if natural > 0.0 and foe_x + engage_max > game.play_right - 20.0:
			return -1.0
		return natural

	var left_allies := 0
	var right_allies := 0
	for other in game.fighters:
		if other == self or other.dead or other.team != team:
			continue
		if other.has_method("get_target") and other.get_target() == foe:
			if float(other.pos_x) <= foe_x:
				left_allies += 1
			else:
				right_allies += 1
	var cur_side := -1.0 if pos_x <= foe_x else 1.0
	var want := cur_side
	if cur_side < 0.0 and left_allies >= 1 and right_allies == 0:
		want = 1.0
	elif cur_side > 0.0 and right_allies >= 1 and left_allies == 0:
		want = -1.0
	elif left_allies == right_allies and absf(pos_x - foe_x) < 28.0:
		want = _flank_pref
	if want < 0.0 and foe_x - engage_min < game.play_left + 36.0:
		want = 1.0
	elif want > 0.0 and foe_x + engage_min > game.play_right - 36.0:
		want = -1.0
	return want


func _set_ai_facing(dir: float) -> void:
	if dir == 0.0 or dir == facing or _turn_cd > 0.0:
		return
	facing = dir
	_turn_cd = 0.20


func _follow_player(delta: float) -> void:
	var leader = game.player
	if leader == null or leader == self or leader.dead:
		_move_smooth(0.0, 0.0, delta, 1.0)
		return
	# Wide tactical formation slots matching each hero's combat role
	var offsets := [
		Vector2(-115.0, -0.16),
		Vector2(105.0, 0.15),
		Vector2(-210.0, -0.06),
		Vector2(-145.0, 0.16),
	]
	var slot: Vector2 = offsets[clampi(hero_index, 0, 3)] if hero_index >= 0 else formation_slot
	if hero_index < 0:
		if game.formation == "line":
			slot = Vector2(formation_slot.x, formation_slot.y * 0.4)
		elif game.formation == "wedge":
			slot = Vector2(formation_slot.x, signf(formation_slot.y) * absf(formation_slot.x) / 1600.0)
	var f_dir := float(leader.facing)
	var tx := clampf(float(leader.pos_x) + slot.x * f_dir, game.play_left + 40.0, game.play_right - 40.0)
	var td := clampf(float(leader.depth) + slot.y, 0.08, 0.92)
	var dx := tx - pos_x
	var dd := td - depth
	if absf(dx) < 24.0 and absf(dd) < 0.045:
		_move_smooth(0.0, 0.0, delta, 1.0)
		_set_ai_facing(f_dir)
		return
	var mx := clampf(dx / 55.0, -1.0, 1.0) if absf(dx) > 18.0 else 0.0
	var md := clampf(dd * 4.5, -1.0, 1.0) if absf(dd) > 0.035 else 0.0
	_move_smooth(mx, md, delta, 0.88)
	if absf(dx) > 28.0:
		_set_ai_facing(signf(dx))


func _boss(delta: float) -> void:
	_boss_t -= delta
	var hero = game.nearest_living_hero(self)
	match _boss_phase:
		"approach":
			if hero:
				var dx := float(hero.pos_x) - pos_x
				var dd := float(hero.depth) - depth
				if absf(dx) > 16.0:
					_set_ai_facing(signf(dx))
				var dir_x := 0.0 if absf(dx) < 145.0 else signf(dx)
				_move_smooth(dir_x, clampf(dd * 3.0, -1.0, 1.0), delta, 1.0)
				if (absf(dx) < 190.0 and absf(dd) < 0.22) or _boss_t <= 0.0:
					_begin_telegraph(hero)
			else:
				_move_smooth(0.0, 0.0, delta, 1.0)
		"telegraph":
			_move_smooth(0.0, 0.0, delta, 1.0)
			var pulse := 0.55 + 0.45 * absf(sin(life_t * 16.0))
			_sprite.modulate = Color(1.0, 0.45 + 0.2 * pulse, 0.4)
			if hero:
				facing = signf(float(hero.pos_x) - pos_x) if absf(float(hero.pos_x) - pos_x) > 8.0 else facing
			var prog := 1.0 - clampf(_boss_t / maxf(_boss_dur, 0.01), 0.0, 1.0)
			game.boss_warn = {
				"x": pos_x, "depth": depth, "facing": facing, "kind": _boss_kind, "prog": prog,
			}
			if char_id == "osric" and (_boss_kind == "pages" or _boss_kind == "seal"):
				game.boss_warn["lanes"] = OSRIC_LANES
			if char_id == "night_captain" and _boss_kind == "beacon":
				game.boss_warn["lanes"] = CAPTAIN_LANES
			if char_id == "sealwright" and _boss_kind == "sparks":
				game.boss_warn["lanes"] = SEAL_LANES
			if _boss_t <= 0.0:
				_boss_phase = "strike"
				if char_id == "boss5":
					_boss_t = 0.50 if _boss_kind == "charge" else (0.84 if _boss_kind == "rhythm" else 0.46)
				elif char_id == "boss3" or char_id == "boss4":
					_boss_t = 0.46 if _boss_kind == "charge" else 0.64
				elif char_id == "boss6":
					_boss_t = 0.40 if _boss_kind == "charge" else (0.70 if _boss_kind == "leap" else 0.88)
					_attack_dur = _boss_t
					_leap_y = 0.0
				elif char_id == "boss7":
					_boss_t = 0.48 if _boss_kind == "charge" else 0.7
					_attack_dur = _boss_t
				elif char_id == "teren":
					_boss_t = 0.78 if _boss_kind == "horn" else (0.66 if _boss_kind == "leap" else 0.48)
					_attack_dur = _boss_t
				elif char_id == "osric":
					_boss_t = 0.70 if _boss_kind == "seal" else (0.58 if _boss_kind == "pages" else (0.52 if _boss_kind == "leap" else 0.38))
					_attack_dur = _boss_t
				elif char_id == "night_captain":
					_boss_t = 0.62 if _boss_kind == "beacon" else (0.50 if _boss_kind == "leap" else (0.56 if _boss_kind == "hold" else 0.36))
					_attack_dur = _boss_t
				elif char_id == "sealwright":
					_boss_t = 0.64 if _boss_kind == "sparks" else (0.50 if _boss_kind == "leap" else (0.54 if _boss_kind == "stamp" else 0.36))
					_attack_dur = _boss_t
				else:
					_boss_t = 0.48 if _boss_kind == "charge" else 0.62
				_hit_done = false
				_special_hits = 0
				state = State.ATTACK
				if char_id == "boss3" or char_id == "boss4":
					_attack_dur = _boss_t
				var use_special := ((char_id == "boss2" or char_id == "boss3" or char_id == "boss4") and _boss_kind == "sweep") or (char_id == "boss6" and _boss_kind != "charge") or (char_id == "teren" and _boss_kind == "horn") or (char_id == "osric" and (_boss_kind == "pages" or _boss_kind == "seal")) or (char_id == "night_captain" and (_boss_kind == "beacon" or _boss_kind == "hold")) or (char_id == "sealwright" and (_boss_kind == "sparks" or _boss_kind == "stamp"))
				_set_anim("special" if use_special else "attack")
				_attack_t = 0.0
				game.sfx.play("swing")
		"strike":
			pass
		"recover":
			if char_id == "teren" or char_id == "osric" or char_id == "night_captain" or char_id == "sealwright":
				_leap_y = 0.0
			_move_smooth(0.0, 0.0, delta, 1.0)
			if _boss_t <= 0.0:
				_boss_phase = "approach"
				if char_id == "boss5":
					_boss_t = randf_range(0.36, 0.62)
				elif char_id == "boss3" or char_id == "boss4":
					_boss_t = randf_range(0.62, 1.05)
				elif char_id == "boss6":
					_boss_t = randf_range(0.18, 0.32) if hp < max_hp * 0.5 else randf_range(0.34, 0.55)
					_leap_y = 0.0
				else:
					_boss_t = randf_range(0.85, 1.45)


func _begin_telegraph(hero: Node) -> void:
	_boss_pattern += 1
	if char_id in ["elder_golem", "wendigo", "verdant_knight", "minotaur", "stone_saint", "werewolf", "makkar", "teren", "osric", "night_captain", "sealwright"]:
		_boss_kind = "slam" if _boss_pattern % 2 == 0 else "sweep"
		if char_id == "wendigo":
			_boss_kind = "charge" if _boss_pattern % 3 != 0 else "sweep"
		elif char_id == "verdant_knight" and _boss_pattern % 3 == 0:
			_boss_kind = "charge"
		elif char_id == "minotaur":
			_boss_kind = "slam"
		elif char_id == "stone_saint":
			_boss_kind = "sweep"
		elif char_id == "werewolf":
			_boss_kind = "charge" if _boss_pattern % 3 == 0 else "sweep"
		elif char_id == "makkar":
			_boss_kind = "breath" if _boss_pattern % 2 == 0 else "sweep"
		elif char_id == "teren":
			var horn_phase := hp < max_hp * 0.35
			var step := _boss_pattern % 3
			_boss_kind = "horn" if step == 0 or horn_phase and step != 1 else ("leap" if step == 1 else "charge")
		elif char_id == "osric":
			var furious := hp < max_hp * 0.40
			var step := _boss_pattern % 4
			if furious and step == 1:
				_boss_kind = "seal"
			elif step == 0:
				_boss_kind = "pages"
			elif step == 1:
				_boss_kind = "charge"
			elif step == 2:
				_boss_kind = "leap"
			else:
				_boss_kind = "seal"
		elif char_id == "night_captain":
			var wounded := hp < max_hp * 0.40
			var step := _boss_pattern % 4
			if wounded and step == 0:
				_boss_kind = "beacon"
			elif step == 0:
				_boss_kind = "beacon"
			elif step == 1:
				_boss_kind = "charge"
			elif step == 2:
				_boss_kind = "leap"
			else:
				_boss_kind = "hold"
		elif char_id == "sealwright":
			var step := _boss_pattern % 4
			if step == 0:
				_boss_kind = "sparks"
			elif step == 1:
				_boss_kind = "charge"
			elif step == 2:
				_boss_kind = "leap"
			else:
				_boss_kind = "stamp"
		_boss_phase = "telegraph"
		_boss_dur = 1.15 if char_id == "elder_golem" else (0.70 if char_id == "wendigo" else 0.85)
		if char_id == "minotaur":
			_boss_dur = 1.05
		elif char_id == "stone_saint":
			_boss_dur = 0.95
		elif char_id == "werewolf":
			_boss_dur = 0.88
		elif char_id == "makkar":
			_boss_dur = 1.10
		elif char_id == "teren":
			_boss_dur = 0.78 if _boss_kind == "horn" else (0.66 if _boss_kind == "leap" else 0.48)
		elif char_id == "osric":
			var quick := 0.78 if hp < max_hp * 0.40 else 1.0
			_boss_dur = (0.58 if _boss_kind == "seal" else (0.48 if _boss_kind == "pages" else (0.40 if _boss_kind == "leap" else 0.30))) * quick
		elif char_id == "night_captain":
			var quick_wall := 0.76 if hp < max_hp * 0.40 else 1.0
			_boss_dur = (0.52 if _boss_kind == "beacon" else (0.46 if _boss_kind == "hold" else (0.38 if _boss_kind == "leap" else 0.28))) * quick_wall
		elif char_id == "sealwright":
			var quick_forge := 0.74 if hp < max_hp * 0.40 else 1.0
			_boss_dur = (0.54 if _boss_kind == "sparks" else (0.46 if _boss_kind == "stamp" else (0.38 if _boss_kind == "leap" else 0.28))) * quick_forge
	elif char_id == "boss5":
		if _boss_pattern % 3 == 0:
			_boss_kind = "charge"
		elif _boss_pattern % 3 == 1:
			_boss_kind = "rhythm"
		else:
			_boss_kind = "sweep"
		_boss_phase = "telegraph"
		_boss_dur = 0.42 if _boss_kind == "charge" else 0.48
	elif char_id == "boss3" or char_id == "boss4":
		if _boss_pattern % 3 == 0:
			_boss_kind = "charge"
		elif _boss_pattern % 3 == 1:
			_boss_kind = "slam"
		else:
			_boss_kind = "sweep"
		_boss_phase = "telegraph"
		_boss_dur = 0.50 if _boss_kind == "charge" else 0.62
	elif char_id == "boss6":
		var enraged := hp < max_hp * 0.5
		var cycle := _boss_pattern % 4
		if enraged and cycle == 3:
			_boss_kind = "storm"
		elif cycle == 0:
			_boss_kind = "charge"
		elif cycle == 1:
			_boss_kind = "leap"
		elif cycle == 2:
			_boss_kind = "volley"
		else:
			_boss_kind = "charge"
		_boss_phase = "telegraph"
		_boss_dur = 0.26 if enraged else 0.40
	elif char_id == "boss7":
		var cycle := _boss_pattern % 3
		_boss_kind = "charge" if cycle == 0 else ("sweep" if cycle == 1 else "breath")
		_boss_phase = "telegraph"
		_boss_dur = 0.38 if _boss_kind == "charge" else 0.5
	else:
		if _boss_pattern % 3 == 0:
			_boss_kind = "charge"
		elif _boss_pattern % 3 == 1:
			_boss_kind = "slam"
		else:
			_boss_kind = "sweep"
		_boss_phase = "telegraph"
		_boss_dur = 0.58 if _boss_kind == "charge" else 0.82
	_boss_t = _boss_dur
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
	_attack_dur = 0.44
	if kind == "hammer":
		_attack_dur = 0.58
	elif kind == "spear":
		_attack_dur = 0.46
	elif kind == "bow":
		_attack_dur = 0.36
		attack_cd = 0.40
	elif is_boss:
		_attack_dur = 0.62
	_set_anim("attack")
	if not is_boss:
		game.sfx.play("swing")
	if is_player and absf(game.read_move().x) < 0.2:
		_face_nearest()
	if combo_step >= 1 or kind == "spear":
		_emit_afterimage(0.30, 0.22)


func start_special() -> void:
	if "skill_mode_unlocked" in game and not bool(game.skill_mode_unlocked):
		return
	if meter < 100.0 or dead or is_recruit or is_boss:
		return
	if state == State.DEAD or state == State.HURT:
		return
	meter = 0.0
	state = State.SPECIAL
	_special_t = 0.0
	_special_dur = 0.92 if is_promoted else 0.72
	_special_hits = 0
	_hit_done = false
	_hit_this = []
	_set_anim("attack" if is_promoted else "special")
	game.sfx.play("special")
	_face_nearest()
	game.fx.aura_burst(position, aura_color, 135.0)
	_emit_afterimage(0.45, 0.30)
	if is_player:
		game.banner(display_name + "  -  " + title)
		game.flash(Color(aura_color.r, aura_color.g, aura_color.b, 0.24))
		game.add_shake(5.0)


func _emit_afterimage(alpha := 0.34, life := 0.22) -> void:
	if _sprite and _sprite.texture:
		game.fx.afterimage(_sprite.texture, position + _sprite.position, _sprite.offset, _sprite.scale, aura_color, alpha, life)


func _tick_attack(delta: float) -> void:
	if is_boss and _boss_phase == "strike":
		_tick_boss_strike(delta)
		return
	_attack_t += delta
	var progress := clampf(_attack_t / _attack_dur, 0.0, 1.0)
	var amp := 24.0
	if kind == "spear":
		amp = 22.0
	elif kind == "hammer":
		amp = 18.0
	elif kind == "bow":
		amp = -8.0
	elif kind == "axe":
		amp = 16.0
	var lunge := sin(progress * PI) * amp * (1.0 + float(combo_step) * 0.12)
	pos_x += (lunge - _lunge_prev) * facing
	_lunge_prev = lunge

	if is_player and kind != "bow" and game.consume_attack():
		_combo_queued = true

	var hit_at := 0.40
	if kind == "hammer":
		hit_at = 0.48
	elif kind == "spear":
		hit_at = 0.36

	if not _hit_done and progress >= hit_at:
		_hit_done = true
		var is_finisher := combo_step == combo_max - 1 and combo_max > 1
		if kind == "bow":
			game.fx.bow_release(position, facing, aura_color)
			game.spawn_arrow(self, dmg, 0.0, 1.0, 0)
		elif kind == "magic":
			game.fx.bow_release(position, facing, aura_color)
			game.spawn_arrow(self, dmg, 0.0, 0.7, 0, true)
		elif kind == "spear":
			var mult := 1.0 + float(combo_step) * 0.22
			var reach_now := reach * (1.10 if is_finisher else 1.0)
			_deal(reach_now, dmg * mult, depth_slop, "front")
			game.fx.thrust(position, facing, aura_color, reach_now, 0.30 if is_finisher else 0.24)
			if is_finisher:
				_emit_afterimage(0.38, 0.24)
				game.add_shake(3.2)
		elif kind == "hammer":
			var mult := 1.0 + float(combo_step) * 0.25
			var reach_now := reach * (1.18 if is_finisher else 1.0)
			_deal(reach_now, dmg * mult, depth_slop, "around" if is_finisher else "front")
			game.fx.slash(position, facing, aura_color, reach_now * 1.02, 0.32, 0.12, 1.28)
			game.fx.ring(position + Vector2(facing * 48.0, 0), aura_color, 118.0 if is_finisher else 86.0, 0.36)
			if is_finisher:
				_emit_afterimage(0.38, 0.25)
				game.add_shake(5.0)
		else:
			var mult := 1.0 + float(combo_step) * 0.20
			var reach_now := reach * (1.14 if is_finisher else 1.0)
			_deal(reach_now, dmg * mult, depth_slop, "front")
			var tilt := -0.22 if (combo_step % 2 == 1) else 0.14
			game.fx.slash(position, facing, aura_color, reach_now * 0.90, 0.28, tilt, 1.08)
			if is_finisher:
				game.fx.slash(position, facing, aura_color.lightened(0.28), reach_now * 1.02, 0.32, -tilt, 1.24)
				_emit_afterimage(0.38, 0.24)
				game.add_shake(3.5)
		if ranged_slash_t > 0.0 and game.has_method("spawn_slash_wave"):
			game.spawn_slash_wave(self, dmg * 1.2, Color(0.98, 0.44, 0.58))

	if progress >= 1.0:
		if _combo_queued and combo_step < combo_max - 1 and kind != "bow":
			combo_step += 1
			_combo_queued = false
			start_attack()
		else:
			combo_step = 0
			_combo_queued = false
			state = State.IDLE


func _mint_coins(spreads: Array) -> void:
	for spread in spreads:
		game.spawn_arrow(self, dmg * 0.42, float(spread), 0.92, 0, true)
	game.fx.bow_release(position, facing, aura_color)


func _tick_mintwyrm(delta: float) -> void:
	_attack_t += delta
	_boss_t -= delta
	game.boss_warn = null
	var enraged := hp < max_hp * 0.5
	var dur := 0.40 if _boss_kind == "charge" else (0.70 if _boss_kind == "leap" else 0.88)
	var prog := clampf(_attack_t / dur, 0.0, 1.0)
	if _boss_kind == "charge":
		if _attack_t <= delta + 0.001:
			_hit_this = []
		var charge_spd := 1040.0 if enraged else 860.0
		pos_x += facing * charge_spd * delta
		_leap_y = 0.0
		if _ghost_cd <= 0.0:
			_ghost_cd = 0.04
			_emit_afterimage(0.48, 0.2)
		_deal(130.0, dmg, 0.26, "around")
		game.add_shake(4.2)
	elif _boss_kind == "leap" or _boss_kind == "storm":
		pos_x += facing * (640.0 if enraged else 480.0) * delta
		_leap_y = -sin(prog * PI) * (180.0 if _boss_kind == "storm" else 130.0)
		_set_anim("special")
		if _boss_kind == "storm" and _special_hits == 0 and prog > 0.34:
			_special_hits = 1
			_mint_coins([-0.34, -0.2, -0.08, 0.08, 0.2, 0.34])
		if prog > 0.82 and not _hit_done:
			_hit_done = true
			_hit_this = []
			_deal(170.0, dmg * 1.35, 0.34, "around")
			game.fx.ring(position, aura_color, 210.0, 0.42)
			game.add_shake(14.0)
			game.sfx.play("boom")
			if enraged:
				_mint_coins([-0.24, -0.08, 0.08, 0.24])
	else:
		_leap_y = 0.0
		_set_anim("special")
		if _special_hits == 0 and prog > 0.2:
			_special_hits = 1
			_mint_coins([-0.32, -0.18, -0.06, 0.06, 0.18, 0.32])
		if _special_hits == 1 and prog > 0.55:
			_special_hits = 2
			_mint_coins([-0.26, -0.1, 0.1, 0.26] if not enraged else [-0.36, -0.22, -0.1, 0.0, 0.1, 0.22, 0.36])
	if _boss_t <= 0.0:
		_leap_y = 0.0
		state = State.IDLE
		_set_anim("idle")
		_boss_phase = "recover"
		_boss_t = 0.22 if enraged else 0.4
		_sprite.modulate = Color.WHITE


func _tick_vael(delta: float) -> void:
	_attack_t += delta
	_boss_t -= delta
	game.boss_warn = null
	if _boss_kind == "charge":
		if _attack_t <= delta + 0.001:
			_hit_this = []
		pos_x += facing * 720.0 * delta
		if _ghost_cd <= 0.0:
			_ghost_cd = 0.05
			_emit_afterimage(0.4, 0.18)
		_deal(120.0, dmg, 0.24, "around")
		game.add_shake(3.2)
	elif _boss_kind == "sweep":
		if not _hit_done and _attack_t > 0.28:
			_hit_done = true
			_deal(280.0, dmg, 0.22, "front")
			game.fx.slash(position, facing, aura_color, 260.0, 0.34, 0.1, 1.2)
			game.add_shake(8.0)
	elif not _hit_done and _attack_t > 0.3:
		_hit_done = true
		for spread in [-0.2, -0.06, 0.08, 0.22]:
			game.spawn_arrow(self, dmg * 0.55, spread, 0.8, 0, true)
		game.fx.bow_release(position, facing, aura_color)
	if _boss_t <= 0.0:
		state = State.IDLE
		_set_anim("idle")
		_boss_phase = "recover"
		_boss_t = 0.45
		_sprite.modulate = Color.WHITE


func _tick_boss_strike(delta: float) -> void:
	if char_id == "boss6":
		_tick_mintwyrm(delta)
		return
	if char_id == "boss7":
		_tick_vael(delta)
		return
	_attack_t += delta
	_boss_t -= delta
	game.boss_warn = null
	if _boss_kind == "charge":
		if _attack_t <= delta + 0.001:
			_hit_this = []
		var charge_spd := 760.0 if char_id == "boss5" else (720.0 if char_id == "sealwright" else (740.0 if char_id == "night_captain" else (700.0 if char_id == "osric" else (640.0 if char_id == "boss3" else 560.0))))
		pos_x += facing * charge_spd * delta
		if _ghost_cd <= 0.0:
			_ghost_cd = 0.05 if char_id == "boss5" else 0.065
			_emit_afterimage(0.42 if char_id == "boss5" else 0.36, 0.22)
		_deal(114.0 if char_id == "boss5" else 102.0, dmg, 0.19, "around")
		game.add_shake(3.5)
	elif _boss_kind == "rhythm":
		# Boss 5: Fast 3-beat rhythmic greatsword flurry!
		var beats := [0.16, 0.42, 0.68]
		if _special_hits < beats.size() and _attack_t >= float(beats[_special_hits]):
			_hit_this = []
			pos_x += facing * 42.0
			var is_last := _special_hits == 2
			var reach_now := 275.0 if is_last else 235.0
			_deal(reach_now, dmg * (1.25 if is_last else 0.82), 0.24, "front")
			var tilt := -0.22 if _special_hits == 0 else (0.24 if _special_hits == 1 else 0.0)
			game.fx.slash(position, facing, Color(1.0, 0.25, 0.24) if not is_last else Color(1.0, 0.82, 0.36), reach_now, 0.28, tilt, 1.38)
			if is_last and game.has_method("spawn_slash_wave"):
				game.spawn_slash_wave(self, dmg * 0.95, Color(0.98, 0.22, 0.24))
				game.fx.ring(position + Vector2(facing * 60.0, 0), aura_color, 175.0, 0.40)
				game.sfx.play("boom")
				game.add_shake(11.0)
			else:
				game.sfx.play("swing")
				game.add_shake(4.5)
			_emit_afterimage(0.44, 0.24)
			_special_hits += 1
	elif _boss_kind == "leap" and (char_id == "teren" or char_id == "osric" or char_id == "night_captain" or char_id == "sealwright"):
		var leap_len := 0.48 if char_id == "sealwright" else (0.50 if char_id == "night_captain" else (0.52 if char_id == "osric" else 0.66))
		var leap_prog := clampf(_attack_t / leap_len, 0.0, 1.0)
		var leap_spd := 560.0 if char_id == "sealwright" else (580.0 if char_id == "night_captain" else (540.0 if char_id == "osric" else 460.0))
		pos_x += facing * leap_spd * delta
		_leap_y = -sin(leap_prog * PI) * (122.0 if char_id == "sealwright" else (126.0 if char_id == "night_captain" else (118.0 if char_id == "osric" else 96.0)))
		if leap_prog > 0.8 and not _hit_done:
			_hit_done = true
			_hit_this = []
			var leap_reach := 200.0 if char_id == "sealwright" else (196.0 if char_id == "night_captain" else (188.0 if char_id == "osric" else 168.0))
			var leap_mul := 1.34 if char_id == "sealwright" else (1.32 if char_id == "night_captain" else (1.28 if char_id == "osric" else 1.15))
			_deal(leap_reach, dmg * leap_mul, 0.32, "around")
			game.add_shake(11.0 if char_id == "sealwright" or char_id == "night_captain" else (10.0 if char_id == "osric" else 9.0))
			game.add_hitstop(60 if char_id == "sealwright" else (58 if char_id == "night_captain" else (56 if char_id == "osric" else 48)))
			game.sfx.play("boom")
	elif _boss_kind == "pages" and char_id == "osric":
		_leap_y = 0.0
		var furious := hp < max_hp * 0.40
		if not _hit_done and _attack_t > 0.20:
			_hit_done = true
			_fire_osric_pages(0.46 if furious else 0.38)
			game.add_shake(7.0)
			game.add_hitstop(28)
			game.sfx.play("swing")
		if furious and _special_hits == 0 and _attack_t > 0.42:
			_special_hits = 1
			_fire_osric_pages(0.32)
			game.add_shake(5.0)
	elif _boss_kind == "beacon" and char_id == "night_captain":
		_leap_y = 0.0
		var wounded := hp < max_hp * 0.40
		if not _hit_done and _attack_t > 0.18:
			_hit_done = true
			_fire_captain_beacons(0.42 if wounded else 0.36)
			game.add_shake(7.0)
			game.add_hitstop(26)
			game.sfx.play("swing")
		if wounded and _special_hits == 0 and _attack_t > 0.40:
			_special_hits = 1
			_fire_captain_beacons(0.30)
			game.add_shake(5.0)
	elif _boss_kind == "sparks" and char_id == "sealwright":
		_leap_y = 0.0
		var hot := hp < max_hp * 0.40
		if not _hit_done and _attack_t > 0.18:
			_hit_done = true
			_fire_seal_sparks(0.44 if hot else 0.36)
			game.add_shake(7.0)
			game.add_hitstop(26)
			game.sfx.play("swing")
		if hot and _special_hits == 0 and _attack_t > 0.40:
			_special_hits = 1
			_fire_seal_sparks(0.32)
			game.add_shake(5.0)
	elif _boss_kind == "stamp" and char_id == "sealwright":
		_leap_y = 0.0
		if not _hit_done and _attack_t > 0.24:
			_hit_done = true
			_hit_this = []
			_deal(214.0, dmg * 1.28, 0.34, "around")
			_fire_seal_sparks(0.28)
			game.fx.ring(position, Color(1.0, 0.92, 0.7), 200.0, 0.40)
			game.add_shake(12.0)
			game.add_hitstop(54)
			game.sfx.play("boom")
	elif _boss_kind == "hold" and char_id == "night_captain":
		_leap_y = 0.0
		if not _hit_done and _attack_t > 0.24:
			_hit_done = true
			_hit_this = []
			_deal(210.0, dmg * 1.26, 0.34, "around")
			game.fx.ring(position, aura_color, 200.0, 0.40)
			game.fx.slash(position, facing, Color(0.55, 0.74, 1.0), 220.0, 0.32, 0.0, 1.2)
			game.add_shake(12.0)
			game.add_hitstop(52)
			game.sfx.play("boom")
	elif _boss_kind == "seal" and char_id == "osric":
		_leap_y = 0.0
		if not _hit_done and _attack_t > 0.26:
			_hit_done = true
			_hit_this = []
			_deal(200.0, dmg * 1.22, 0.36, "around")
			_fire_osric_pages(0.34)
			game.fx.ring(position, aura_color, 190.0, 0.42)
			game.add_shake(12.0)
			game.add_hitstop(54)
			game.sfx.play("boom")
	elif _boss_kind == "horn":
		_leap_y = 0.0
		if not _hit_done and _attack_t > 0.34:
			_hit_done = true
			for spread in [-0.22, -0.12, -0.02, 0.08, 0.18]:
				game.spawn_arrow(self, dmg * 0.48, spread, 0.86, 0, false)
			game.fx.bow_release(position, facing, aura_color)
			game.add_shake(6.0)
			game.add_hitstop(36)
			game.sfx.play("swing")
	elif _boss_kind == "breath":
		if not _hit_done and _attack_t > 0.32:
			_hit_done = true
			for spread in [-0.14, -0.04, 0.06, 0.16]:
				game.spawn_arrow(self, dmg * 0.62, spread, 0.62, 0, false, true)
			game.fx.slash(position, facing, Color(1.0, 0.42, 0.08), 360.0, 0.42, 0.0, 1.15)
			game.add_shake(9.0)
			game.sfx.play("boom")
	elif not _hit_done and _attack_t > (0.20 if char_id == "boss5" else 0.28):
		_hit_done = true
		_hit_this = []
		var reach_now := 262.0 if _boss_kind == "sweep" else 224.0
		var slop := 0.28 if _boss_kind == "sweep" else 0.21
		_deal(reach_now, dmg, slop, "front")
		if char_id == "verdant_knight" and _boss_kind == "sweep":
			game.spawn_slash_wave(self, dmg * 0.7, Color(0.72,0.25,1.0))
		elif char_id == "elder_golem" and _boss_kind == "slam":
			for spread in [-0.18,0.0,0.18]:
				game.spawn_arrow(self,dmg*0.55,spread,0.48,0,true)
		elif char_id == "boss2" and _boss_kind == "sweep":
			for spread in [-0.12, 0.0, 0.12]:
				game.spawn_arrow(self, dmg * 0.72, spread, 0.64, 0, true)
		elif char_id == "boss3" and _boss_kind == "sweep":
			for spread in [-0.18, -0.06, 0.06, 0.18]:
				game.spawn_arrow(self, dmg * 0.62, spread, 1.05, 0, false)
		elif char_id == "boss4" and _boss_kind == "sweep":
			for spread in [-0.16, -0.05, 0.05, 0.16]:
				game.spawn_arrow(self, dmg * 0.58, spread, 0.72, 0, true)
		game.fx.slash(position, facing, aura_color, reach_now, 0.36, 0.0, 1.32)
		game.fx.ring(position + Vector2(facing * 64.0, 0), aura_color, 175.0, 0.44)
		_emit_afterimage(0.42, 0.28)
		game.add_shake(12.0)
		game.sfx.play("boom")
	if _boss_t <= 0.0:
		state = State.IDLE
		_set_anim("idle")
		_boss_phase = "recover"
		if char_id == "osric":
			_leap_y = 0.0
			_boss_t = 0.32 if hp < max_hp * 0.40 else 0.48
		elif char_id == "night_captain":
			_leap_y = 0.0
			_boss_t = 0.28 if hp < max_hp * 0.40 else 0.42
		elif char_id == "sealwright":
			_leap_y = 0.0
			_boss_t = 0.26 if hp < max_hp * 0.40 else 0.40
		else:
			_boss_t = 1.35 if char_id == "elder_golem" else (0.95 if char_id == "verdant_knight" else 0.72)
		_sprite.modulate = Color.WHITE


func _fire_osric_pages(amount_mul: float) -> void:
	for spread in OSRIC_LANES:
		game.spawn_arrow(self, dmg * amount_mul, float(spread), 1.12, 0, false, false, true)


func _fire_captain_beacons(amount_mul: float) -> void:
	for spread in CAPTAIN_LANES:
		game.spawn_arrow(self, dmg * amount_mul, float(spread), 1.18, 0, false, false, false, true)


func _fire_seal_sparks(amount_mul: float) -> void:
	for spread in SEAL_LANES:
		game.spawn_arrow(self, dmg * amount_mul, float(spread), 1.16, 0, false, true)


func _tick_special(delta: float) -> void:
	_special_t += delta
	var progress := _special_t / _special_dur
	if _ghost_cd <= 0.0 and progress < 0.85:
		_ghost_cd = 0.065 if is_promoted else 0.09
		_emit_afterimage(0.36 if is_promoted else 0.32, 0.22)
	if is_promoted:
		# Promoted Hero Oath Skill: Hyper-speed rapid-slash / rapid-fire flurry!
		var total_hits := 6
		var need := mini(int(progress * float(total_hits)) + (1 if progress > 0.04 else 0), total_hits)
		while _special_hits < need:
			_hit_this = []
			if kind == "magic" or kind == "bow":
				var spread := randf_range(-0.10, 0.10)
				game.fx.bow_release(position, facing, aura_color)
				game.spawn_arrow(self, dmg * 0.95, spread, 1.05 + float(_special_hits) * 0.05, 1, kind == "magic")
			else:
				pos_x += facing * 14.0
				var reach_now := reach * 1.24
				_deal(reach_now, dmg * 0.82, depth_slop + 0.06, "front")
				var tilt := -0.26 if (_special_hits % 2 == 0) else 0.24
				game.fx.slash(position, facing, aura_color.lightened(0.18), reach_now * 0.98, 0.22, tilt, 1.18)
				if _special_hits == total_hits - 1:
					game.fx.ring(position + Vector2(facing * 52.0, 0), aura_color, 130.0, 0.34)
					game.add_shake(5.5)
			game.sfx.play("swing")
			_special_hits += 1
		if progress >= 1.0:
			state = State.IDLE
		return
	match kind:
		"sword":
			if _special_hits == 0 and progress > 0.26:
				_special_hits = 1
				_deal(215.0, dmg * 1.8, 0.22, "front")
				game.fx.slash(position, facing, Color(0.50, 0.85, 1.0), 185.0, 0.34, -0.18, 1.2)
			elif _special_hits == 1 and progress > 0.52:
				_special_hits = 2
				_hit_this = []
				_deal(248.0, dmg * 2.1, 0.26, "front")
				game.fx.slash(position, facing, Color(0.82, 0.95, 1.0), 218.0, 0.38, 0.16, 1.35)
				game.fx.ring(position + Vector2(facing * 60.0, 0), aura_color, 140.0, 0.38)
				game.add_shake(6.0)
		"hammer":
			if progress < 0.35:
				pos_x += facing * 42.0 * delta
			if _special_hits == 0 and progress > 0.42:
				_special_hits = 1
				_deal(188.0, dmg * 2.25, 0.32, "around")
				game.fx.ring(position, Color(1.0, 0.72, 0.32), 195.0, 0.48)
				game.fx.slash(position, facing, aura_color, 175.0, 0.36, 0.0, 1.4)
				game.add_shake(11.0)
				game.sfx.play("boom")
		"bow":
			var need := mini(int(progress * 5.0) + (1 if progress > 0.05 else 0), 5)
			while _special_hits < need:
				var spread: float = [-0.16, -0.08, 0.0, 0.08, 0.16][_special_hits]
				game.fx.bow_release(position, facing, aura_color)
				game.spawn_arrow(self, dmg * 1.25, spread, 0.96 + float(_special_hits) * 0.04, 1)
				_special_hits += 1
		"spear":
			if progress < 0.56:
				pos_x += facing * 420.0 * delta
				_deal(115.0, dmg * 1.85, 0.17, "around")
			if _special_hits == 0 and progress > 0.20:
				_special_hits = 1
				game.fx.thrust(position, facing, Color(0.68, 1.0, 0.78), 285.0, 0.36)
	if progress >= 1.0:
		state = State.IDLE


func _tick_hurt(delta: float) -> void:
	_hurt_t -= delta
	if _hurt_t <= 0.0:
		state = State.IDLE


func _move_smooth(dir_x: float, dir_d: float, delta: float, rate: float) -> void:
	var target_vx := dir_x * speed * rate
	var target_vd := dir_d * 0.62 * rate
	var blend_x := 1.0 - exp(-delta * (15.0 if absf(dir_x) > 0.05 else 18.0))
	var blend_d := 1.0 - exp(-delta * (15.0 if absf(dir_d) > 0.05 else 18.0))
	_vel_x = lerpf(_vel_x, target_vx, blend_x)
	_vel_d = lerpf(_vel_d, target_vd, blend_d)
	if absf(_vel_x) < 1.5 and absf(dir_x) < 0.05:
		_vel_x = 0.0
	if absf(_vel_d) < 0.004 and absf(dir_d) < 0.05:
		_vel_d = 0.0

	pos_x += _vel_x * delta
	depth += _vel_d * delta

	var norm_x := absf(_vel_x) / maxf(speed, 1.0)
	var norm_d := absf(_vel_d) / 0.62
	_move_mag = clampf(maxf(norm_x, norm_d), 0.0, 1.2)

	if state == State.IDLE or state == State.WALK:
		if _move_mag > 0.15 or absf(dir_x) > 0.14 or absf(dir_d) > 0.14:
			_idle_hold = 0.08
			state = State.WALK
		else:
			_idle_hold = maxf(_idle_hold - delta, 0.0)
			if _idle_hold <= 0.0 and _move_mag < 0.08:
				state = State.IDLE


func _deal(reach_px: float, amount: float, slop: float, mode: String) -> void:
	var connected := false
	for other in game.combat_targets():
		if other == self or other.dead or other.team == team or other.iframe > 0.0:
			continue
		var dx := float(other.pos_x) - pos_x
		var along := dx * facing
		var ad := absf(float(other.depth) - depth)
		var is_dragon: bool = str(other.char_id) in ["dragon_head", "giant"]
		var eff_reach := reach_px + (92.0 if is_dragon else 0.0)
		var eff_slop := maxf(slop, 0.24) if is_dragon else slop
		var in_range := false
		if mode == "around":
			in_range = absf(dx) < eff_reach and ad < eff_slop
		else:
			in_range = along > (-52.0 if is_dragon else -12.0) and along < eff_reach and ad < eff_slop
		if not in_range:
			continue
		if other in _hit_this:
			continue
		_hit_this.append(other)
		other.take_damage(amount, self)
		connected = true
		game.note_hit(other, true)
	if connected and team == 0 and not is_recruit:
		meter = minf(meter + 14.0, 100.0)


func _pick_target() -> Node:
	var best: Node = null
	var best_score := 1.0e12
	var fallback: Node = null
	var fallback_score := 1.0e12
	var is_war: bool = game.fighters.size() > 14

	for other in game.combat_targets():
		if other == self or other.dead or other.team == team:
			continue
		var crowd: int = game.campaign.target_crowd(other, team)

		var dx := absf(float(other.pos_x) - pos_x)
		var dd := absf(float(other.depth) - depth) * (360.0 if is_war else 260.0)
		var dist := sqrt(dx * dx + dd * dd)
		var stickiness := -45.0 if other == _target else 0.0
		var crowd_pen := float(crowd) * (360.0 if is_war else 230.0)
		if is_war and crowd >= 2:
			crowd_pen += 420.0
		var jitter := randf_range(-26.0, 26.0)
		var score := dist + crowd_pen + stickiness + jitter
		if kind == "bow":
			score = absf(dist - 340.0) * 0.65 + absf(float(other.depth) - depth) * 240.0 + float(crowd) * 200.0 + stickiness + jitter

		# Hard 4-vs-1 cap: never dogpile > 4 attackers onto any single target when another target exists
		if crowd < 4:
			if score < best_score:
				best_score = score
				best = other
		else:
			if score < fallback_score:
				fallback_score = score
				fallback = other

	if best != null:
		return best
	# If every living enemy already has 4 attackers, hold reserve/flank on fallback (boss/last foe)
	return fallback


func _face_nearest() -> void:
	var foe := _pick_target()
	if foe:
		var dx := float(foe.pos_x) - pos_x
		if absf(dx) > 8.0:
			facing = signf(dx)


func _separate(delta: float) -> void:
	var push_x := 0.0
	var push_d := 0.0
	for other in game.fighters:
		if other == self or other.dead:
			continue
		var same_team: bool = other.team == team
		var boss_pair: bool = is_boss or other.is_boss
		var sep_x := 124.0 if boss_pair else (98.0 if same_team else 76.0)
		var sep_d := 0.15 if boss_pair else (0.135 if same_team else 0.092)
		var dx := pos_x - float(other.pos_x)
		var dd := depth - float(other.depth)
		var nx := dx / sep_x
		var nd := dd / sep_d
		var d2 := nx * nx + nd * nd
		if d2 >= 1.0:
			continue
		var d := sqrt(maxf(d2, 0.0001))
		var overlap := 1.0 - d
		var strength := overlap * overlap * (1.35 if same_team else 1.0)
		if d < 0.02:
			nx = 1.0 if get_instance_id() > other.get_instance_id() else -1.0
			nd = 0.5 if (get_instance_id() % 2 == 0) else -0.5
			d = sqrt(nx * nx + nd * nd)
		push_x += (nx / d) * strength * 165.0
		push_d += (nd / d) * strength * 0.36
	pos_x += clampf(push_x, -180.0, 180.0) * delta
	depth += clampf(push_d, -0.42, 0.42) * delta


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
	var index := 0
	if state == State.ATTACK:
		index = clampi(int(clampf(_attack_t / maxf(_attack_dur, 0.01), 0.0, 0.999) * float(frames.size())), 0, frames.size() - 1)
	elif state == State.SPECIAL:
		if is_promoted:
			index = int(_special_t * 22.0) % frames.size()
		else:
			index = clampi(int(clampf(_special_t / _special_dur, 0.0, 0.999) * float(frames.size())), 0, frames.size() - 1)
	elif state == State.DEAD:
		index = clampi(int(_anim_t * 6.0), 0, frames.size() - 1)
	elif state == State.HURT:
		index = clampi(int(_anim_t * 10.0), 0, frames.size() - 1)
	elif state == State.WALK:
		var walk_fps := lerpf(5.8, 9.6, clampf(_move_mag, 0.2, 1.0))
		_walk_cycle_t += delta * walk_fps
		if PING_PONG_WALK.get(char_id, false) and frames.size() == 4:
			index = PING_PONG_SEQ[int(_walk_cycle_t) % PING_PONG_SEQ.size()]
		else:
			index = int(_walk_cycle_t) % frames.size()
	else:
		# Seamless ping-pong breathing for 4-frame idle
		var idle_step := int(_anim_t * 5.2)
		if frames.size() == 4:
			index = PING_PONG_SEQ[idle_step % PING_PONG_SEQ.size()]
		else:
			index = idle_step % frames.size()

	var frame: Dictionary = frames[index]
	_sprite.texture = frame["tex"]
	_sprite.offset = frame["off"]
	if dead:
		# Place the visible body on the ground, independent of transparent padding.
		var bounds: Rect2i = frame["bounds"]
		_sprite.offset = _sprite.texture.get_size() * 0.5 - Vector2(bounds.position) - Vector2(bounds.size.x * 0.5, bounds.size.y)


func _sync(delta: float) -> void:
	position = Vector2(pos_x, game.depth_to_y(depth))
	var depth_scale := lerpf(0.90, 1.08, depth)
	var char_scales: Dictionary = Anchors.ANIM_SCALE.get(char_id, {})
	var target_anim_sc := float(char_scales.get(_anim, 1.0))
	if dead:
		var lengths: Vector2 = CORPSE_BODY_LENGTHS.get(char_id, Vector2(250.0, 200.0))
		var final_death_sc := clampf(lengths.x / maxf(lengths.y, 1.0), 0.85, 1.08)
		# Smoothly blend from standing 1.0x into exact lying corpse length across frames 1..4
		var death_prog := clampf(_anim_t * 2.0, 0.0, 1.0)
		target_anim_sc = lerpf(1.0, final_death_sc, death_prog)
	var sc_blend := 1.0 if delta >= 0.5 else (1.0 - exp(-maxf(delta, 0.008) * 16.0))
	_cur_anim_scale = lerpf(_cur_anim_scale, target_anim_sc, sc_blend)
	var sc := base_scale * depth_scale * _cur_anim_scale

	var target_bob := 0.0
	if state == State.WALK:
		target_bob = sin(_walk_cycle_t * PI) * -0.9
	elif state == State.IDLE and not dead:
		target_bob = sin(life_t * 2.2) * -0.7
	_vis_bob = lerpf(_vis_bob, target_bob, 1.0 - exp(-maxf(delta, 0.008) * 14.0))

	var pool_width: float = CORPSE_BODY_LENGTHS.get(char_id, Vector2(280,280)).x * base_scale * depth_scale * 1.12
	_blood_pool.scale = Vector2(pool_width, pool_width * 0.40) / BLOOD_POOL.get_size()
	_sprite.scale = Vector2(facing * (-1.0 if char_id == "enemy5" and not dead else 1.0) * sc, sc)
	_sprite.position = Vector2(0.0, _vis_bob + _leap_y - arrival_height)

	if flash > 0.0:
		_sprite.modulate = Color(1.55, 1.38, 1.38, 1.0)
	elif iframe > 0.0 and not dead and not is_boss:
		var a := 0.62 + 0.35 * sin(life_t * 28.0)
		_sprite.modulate = Color(1.0, 1.0, 1.0, a)
	elif not (is_boss and _boss_phase == "telegraph"):
		_sprite.modulate = Color.WHITE


func _draw() -> void:
	var shadow := Color(0.05, 0.0, 0.0, 0.44) if team == 1 else Color(0, 0, 0, 0.40)
	var rx := 46.0 * (1.35 if is_boss and char_id != "boss3" else 1.0)
	if not dead:
		_fill_ellipse(Vector2(0, 4), rx, 13.0, shadow)

	# Subtle Alpha Aura when Special meter is ready
	if team == 0 and not dead and not is_recruit and meter >= 100.0:
		var pulse := 0.5 + 0.5 * sin(life_t * 4.5)
		var ac := aura_color
		ac.a = 0.14 + 0.10 * pulse
		_fill_ellipse(Vector2(0, 4), rx + 10.0, 17.0, ac)

	# Optional Alpha Attack-Range Indicator (configured in ESC -> Settings)
	var rmode: String = game.range_indicator_mode if (game and "range_indicator_mode" in game) else "player"
	var show_range := false
	if not dead:
		if rmode == "all" and team == 0 and not is_recruit:
			show_range = true
		elif rmode == "player" and is_player:
			show_range = true
	if show_range:
		_draw_range_guide()

	if is_player and not dead:
		var pulse := 0.5 + 0.5 * sin(life_t * 5.0)
		var gold_aura := aura_color.lerp(Color(1.0, 0.88, 0.48), 0.45)
		var fill_c := gold_aura
		fill_c.a = 0.14 + 0.08 * pulse
		_fill_ellipse(Vector2(0, 4), rx + 9.0, 17.5, fill_c)
		var outer_ring := gold_aura
		outer_ring.a = 0.92
		_stroke_ellipse(Vector2(0, 4), rx + 8.0, 17.0, outer_ring, 2.4)
		var inner_ring := Color(1.0, 0.94, 0.72, 0.65)
		_stroke_ellipse(Vector2(0, 4), rx + 2.0, 13.5, inner_ring, 1.4)

		# Coherent overhead crest matching the active HUD card highlight
		var bob_y := -base_scale * 336.0 + sin(life_t * 4.2) * 3.0
		var crest := PackedVector2Array([
			Vector2(0, bob_y + 9.0),
			Vector2(-7.5, bob_y - 2.0),
			Vector2(0, bob_y - 8.5),
			Vector2(7.5, bob_y - 2.0),
		])
		draw_colored_polygon(crest, outer_ring)
		draw_polyline(PackedVector2Array([crest[0], crest[1], crest[2], crest[3], crest[0]]), Color(1, 0.97, 0.85, 0.95), 1.4, true)
	elif is_conscript and not dead:
		_stroke_ellipse(Vector2(0, 4), rx + 4.0, 14.5, Color(0.32, 0.78, 1.0, 0.85), 2.0)
		var bar_y := -base_scale * 318.0
		var ratio := clampf(hp / maxf(max_hp, 1.0), 0.0, 1.0)
		draw_rect(Rect2(-20, bar_y, 40, 4), Color(0.06, 0.08, 0.14, 0.78), true)
		draw_rect(Rect2(-20, bar_y, 40.0 * ratio, 4), Color(0.34, 0.80, 1.0, 0.94), true)
	elif is_recruit and not dead:
		_stroke_ellipse(Vector2(0, 4), rx + 4.0, 14.5, Color(0.45, 0.78, 1.0, 0.72), 1.8)

	# Active Relic Skill Visuals: Alpha Circle Shield & Ranged Slash Aura
	if shield_t > 0.0 and not dead:
		var pulse := 0.5 + 0.5 * sin(life_t * 6.5)
		var center := Vector2(0, -76.0)
		var r := 68.0 + pulse * 3.0
		draw_circle(center, r, Color(0.28, 0.76, 1.0, 0.15 + 0.06 * pulse))
		draw_circle(center, r * 0.74, Color(0.68, 0.94, 1.0, 0.10))
		draw_arc(center, r, 0.0, TAU, 36, Color(0.55, 0.92, 1.0, 0.82), 2.8, true)
		var rot := life_t * 2.2
		draw_arc(center, r + 5.0, rot, rot + 1.6, 16, Color(1.0, 0.92, 0.62, 0.78), 2.2, true)
		draw_arc(center, r + 5.0, rot + PI, rot + PI + 1.6, 16, Color(1.0, 0.92, 0.62, 0.78), 2.2, true)
	if ranged_slash_t > 0.0 and not dead:
		var r_pulse := 0.5 + 0.5 * sin(life_t * 8.0)
		_stroke_ellipse(Vector2(0, 4), rx + 13.0, 19.5, Color(1.0, 0.42, 0.56, 0.45 + 0.30 * r_pulse), 2.0)


func _draw_range_guide() -> void:
	var base_a := 0.22 if (state == State.ATTACK or state == State.SPECIAL) else 0.10
	if not is_player:
		base_a *= 0.65
	var c := aura_color
	if kind == "bow":
		var x0 := facing * 42.0
		var x1 := facing * minf(reach, 420.0)
		var band := PackedVector2Array([
			Vector2(x0, -8.0),
			Vector2(x1, -14.0),
			Vector2(x1, 20.0),
			Vector2(x0, 14.0),
		])
		c.a = base_a * 0.55
		draw_colored_polygon(band, c)
		var tip_c := aura_color.lightened(0.25)
		tip_c.a = base_a * 1.4
		draw_line(Vector2(x1, -14.0), Vector2(x1, 20.0), tip_c, 2.0)
	elif kind == "spear":
		var poly := PackedVector2Array([
			Vector2(facing * 18.0, -7.0),
			Vector2(facing * reach, -18.0),
			Vector2(facing * reach, 24.0),
			Vector2(facing * 18.0, 13.0),
		])
		c.a = base_a * 0.75
		draw_colored_polygon(poly, c)
		var edge := aura_color.lightened(0.2)
		edge.a = base_a * 1.5
		draw_line(Vector2(facing * reach, -18.0), Vector2(facing * reach, 24.0), edge, 2.2)
	else:
		var ry := 28.0 if kind == "hammer" else 20.0
		var steps := 14
		var pts := PackedVector2Array([Vector2(0, 3)])
		var arc_pts := PackedVector2Array()
		for i in steps + 1:
			var ang := lerpf(-0.95, 0.95, float(i) / float(steps))
			var p := Vector2(cos(ang) * facing * reach, 3.0 + sin(ang) * ry)
			pts.append(p)
			arc_pts.append(p)
		c.a = base_a * 0.75
		draw_colored_polygon(pts, c)
		var rim := aura_color.lightened(0.22)
		rim.a = base_a * 1.55
		draw_polyline(arc_pts, rim, 1.8, true)


func _fill_ellipse(center: Vector2, rx: float, ry: float, color: Color) -> void:
	var points := PackedVector2Array()
	for i in 16:
		var angle := TAU * float(i) / 16.0
		points.append(center + Vector2(cos(angle) * rx, sin(angle) * ry))
	draw_colored_polygon(points, color)


func _stroke_ellipse(center: Vector2, rx: float, ry: float, color: Color, width: float) -> void:
	var points := PackedVector2Array()
	for i in 20:
		var angle := TAU * float(i) / 19.0
		points.append(center + Vector2(cos(angle) * rx, sin(angle) * ry))
	points.append(points[0])
	draw_polyline(points, color, width, true)


func _ensure_library() -> void:
	if _library.has(char_id):
		return
	for id in [char_id]:
		_library[id] = {}
		var anims: Array = ANIMS.get(id, ["idle", "walk", "attack", "hurt", "death"])
		if id == "teren" or id == "osric" or id == "night_captain" or id == "sealwright":
			anims = ["idle", "walk", "attack", "hurt", "death", "special"]
		for anim in anims:
			var frames: Array = []
			for n in range(1, 5):
				var base := "res://art/sprites/%s/%s_%s_%d.png" % [id, id, anim, n]
				var dlc := not STATS.has(id) and not FileAccess.file_exists(base)
				var path := content_sprite(id, anim, n) if dlc else base
				var tex: Texture2D = PatchManager.texture(path) if dlc else load(path)
				var key := "%s/%s_%s_%d.png" % [id, id, anim, n]
				var off: Vector2 = Vector2(0,-146) if dlc or id in ["teren", "cord_archer", "osric", "gate_ghost", "wall_dead", "night_captain", "slag_door", "sealwright"] else Anchors.DATA.get(key, Vector2.ZERO)
				frames.append({"tex": tex, "off": off, "bounds": tex.get_image().get_used_rect()})
			_library[id][anim] = frames
