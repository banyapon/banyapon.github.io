extends Node2D
## Lightweight 50-vs-50 battle. One multimesh per depth lane, AI on a slow tick.
## No physics bodies. Blue deaths explode into pooled gore. Red deaths play the sprite.

const ArmyShader = preload("res://shaders/army.gdshader")
const AtlasTex = preload("res://art/ui/soldier_atlas.png")
const GoreScript = preload("res://scripts/gore.gd")

const PER_SIDE := 50
const LANES := 5
const LANE_CAP := 24
const LANE_DEPTH := [0.20, 0.36, 0.52, 0.68, 0.84]

const ST_WALK := 0
const ST_ATTACK := 1
const ST_DEATH := 2
const ST_GONE := 3

var game: Node
var alive_blue := PER_SIDE
var alive_red := PER_SIDE

var _x: PackedFloat32Array
var _depth: PackedFloat32Array
var _hp: PackedFloat32Array
var _vx: PackedFloat32Array
var _side: PackedByteArray
var _lane: PackedByteArray
var _state: PackedByteArray
var _frame: PackedByteArray
var _facing: PackedFloat32Array
var _timer: PackedFloat32Array
var _hit_cd: PackedFloat32Array

var _meshes: Array[MultiMeshInstance2D] = []
var _gore: Node2D
var _ai_acc := 0.0
var _deployed := false
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	var total := PER_SIDE * 2
	_x.resize(total)
	_depth.resize(total)
	_hp.resize(total)
	_vx.resize(total)
	_side.resize(total)
	_lane.resize(total)
	_state.resize(total)
	_frame.resize(total)
	_facing.resize(total)
	_timer.resize(total)
	_hit_cd.resize(total)
	for i in total:
		_state[i] = ST_GONE
	_gore = GoreScript.new()
	add_child(_gore)
	var mat := ShaderMaterial.new()
	mat.shader = ArmyShader
	var quad := QuadMesh.new()
	quad.size = Vector2(86, 118)
	quad.center_offset = Vector3(0, -59, 0)
	for lane in LANES:
		var mmi := MultiMeshInstance2D.new()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_2D
		mm.use_custom_data = true
		mm.use_colors = true
		mm.mesh = quad
		mm.instance_count = LANE_CAP
		mmi.multimesh = mm
		mmi.texture = AtlasTex
		mmi.material = mat
		mmi.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		add_child(mmi)
		_meshes.append(mmi)
		for slot in LANE_CAP:
			mm.set_instance_custom_data(slot, Color(0, 0, 0, 0))
			mm.set_instance_color(slot, Color(1, 1, 1, 0))


func deploy(origin_x: float) -> void:
	_rng.seed = 77021
	alive_blue = PER_SIDE
	alive_red = PER_SIDE
	for i in PER_SIDE:
		_place(i, 0, origin_x + _rng.randf_range(-40.0, 620.0), i % LANES, 1.0)
		var red := PER_SIDE + i
		var spread := _rng.randf_range(380.0, 2100.0)
		_place(red, 1, origin_x + spread, (i + 2) % LANES, -1.0)
	_deployed = true
	_sync_meshes()
	print("WAR_READY blue %d red %d" % [alive_blue, alive_red])


func _place(i: int, side: int, px: float, lane: int, face: float) -> void:
	_x[i] = px
	_lane[i] = lane
	_depth[i] = LANE_DEPTH[lane]
	_hp[i] = 36.0 if side == 0 else 30.0
	_vx[i] = 0.0
	_side[i] = side
	_state[i] = ST_WALK
	_frame[i] = 0
	_facing[i] = face
	_timer[i] = _rng.randf()
	_hit_cd[i] = _rng.randf_range(0.1, 0.45)


func _process(delta: float) -> void:
	if not _deployed or game == null:
		return
	if game.paused or game.phase != "play" or game.hitstop > 0.0:
		_sync_meshes()
		return
	delta = minf(delta, 0.033)
	_ai_acc += delta
	var steps := 0
	while _ai_acc >= 0.12 and steps < 2:
		_ai_acc -= 0.12
		_ai_tick(0.12)
		steps += 1
	for i in _x.size():
		if _state[i] == ST_GONE:
			continue
		if _state[i] == ST_DEATH:
			_timer[i] += delta
			_frame[i] = mini(int(_timer[i] * 8.0), 3)
			if _timer[i] > 0.85:
				_state[i] = ST_GONE
			continue
		_x[i] += _vx[i] * delta
		_timer[i] += delta
		if _state[i] == ST_ATTACK:
			_frame[i] = int(_timer[i] * 10.0) % 4
		else:
			_frame[i] = int(_timer[i] * 8.0) % 4
	_sync_meshes()


func _ai_tick(dt: float) -> void:
	var hero_x := float(game.player.pos_x) if (game.player and is_instance_valid(game.player)) else float(game.cam_x)
	for i in _x.size():
		if _state[i] == ST_GONE or _state[i] == ST_DEATH:
			continue
		_hit_cd[i] = maxf(_hit_cd[i] - dt, 0.0)
		var foe := _nearest_foe(i)
		var goal := hero_x + (420.0 if _side[i] == 1 else 40.0)
		var face := _facing[i]
		if foe >= 0:
			goal = _x[foe]
			face = signf(goal - _x[i])
			if face == 0.0:
				face = _facing[i]
			var gap := absf(_x[foe] - _x[i])
			var same_band := absf(_depth[foe] - _depth[i]) < 0.2
			if gap < 48.0 and same_band:
				_state[i] = ST_ATTACK
				_vx[i] = move_toward(_vx[i], 0.0, 400.0 * dt)
				_facing[i] = face
				if _hit_cd[i] <= 0.0:
					_hit_cd[i] = 0.48
					_damage(foe, 8.0, false)
				continue
		_state[i] = ST_WALK
		_facing[i] = face if absf(goal - _x[i]) > 12.0 else _facing[i]
		var dir := signf(goal - _x[i])
		var speed := 78.0 if _side[i] == 0 else 70.0
		if absf(goal - _x[i]) < 18.0:
			dir = 0.0
		_vx[i] = dir * speed
		_separate(i)


func _nearest_foe(i: int) -> int:
	var best := -1
	var best_d := 780.0
	var my_side := _side[i]
	for j in _x.size():
		if _side[j] == my_side or _state[j] == ST_GONE or _state[j] == ST_DEATH:
			continue
		var d := absf(_x[j] - _x[i]) + absf(_depth[j] - _depth[i]) * 220.0
		if d < best_d:
			best_d = d
			best = j
	return best


func _separate(i: int) -> void:
	var lane := _lane[i]
	for j in _x.size():
		if j == i or _lane[j] != lane or _state[j] == ST_GONE:
			continue
		var dx := _x[i] - _x[j]
		if absf(dx) < 36.0:
			_x[i] += (16.0 if dx >= 0.0 else -16.0)


func hurt_area(origin_x: float, origin_depth: float, facing: float, reach: float, slop: float, mode: String, amount: float, victim_side: int, max_hits: int, from_boss: bool) -> int:
	if not _deployed:
		return 0
	var hits := 0
	for i in _x.size():
		if _side[i] != victim_side or _state[i] == ST_GONE or _state[i] == ST_DEATH:
			continue
		var dx := _x[i] - origin_x
		var along := dx * facing
		var ad := absf(_depth[i] - origin_depth)
		var in_range := absf(dx) < reach and ad < slop if mode == "around" else (along > -16.0 and along < reach and ad < slop)
		if not in_range:
			continue
		_damage(i, amount, from_boss)
		hits += 1
		if hits >= max_hits:
			break
	return hits


func _damage(i: int, amount: float, from_boss: bool) -> void:
	if _state[i] == ST_GONE or _state[i] == ST_DEATH:
		return
	_hp[i] -= amount
	if _hp[i] > 0.0:
		return
	if _side[i] == 1 and game.can_recruit() and _rng.randf() < 0.18:
		_state[i] = ST_GONE
		alive_red = maxi(alive_red - 1, 0)
		game.spawn_recruit_at(_x[i], _depth[i])
		return
	if _side[i] == 0:
		alive_blue = maxi(alive_blue - 1, 0)
		_state[i] = ST_GONE
		var foot := Vector2(_x[i], game.depth_to_y(_depth[i]))
		_gore.burst(foot)
		if from_boss:
			print("BOSS_GORE")
			game.add_shake(5.0)
	else:
		alive_red = maxi(alive_red - 1, 0)
		_state[i] = ST_DEATH
		_timer[i] = 0.0
		_frame[i] = 0
		_vx[i] = 0.0


func _sync_meshes() -> void:
	var buckets: Array = []
	buckets.resize(LANES)
	for lane in LANES:
		buckets[lane] = []
	for i in _x.size():
		if _state[i] == ST_GONE:
			continue
		buckets[_lane[i]].append(i)
	for lane in LANES:
		var mmi := _meshes[lane]
		mmi.position = Vector2(0, game.depth_to_y(LANE_DEPTH[lane]))
		var mm := mmi.multimesh
		var ids: Array = buckets[lane]
		for slot in LANE_CAP:
			if slot >= ids.size():
				mm.set_instance_custom_data(slot, Color(0, 0, 0, 0))
				continue
			var i: int = ids[slot]
			var row := 1.0
			if _state[i] == ST_ATTACK:
				row = 2.0
			elif _state[i] == ST_DEATH:
				row = 4.0
			elif absf(_vx[i]) < 8.0:
				row = 0.0
			var bob := sin(_timer[i] * 10.0) * 3.0 if row == 1.0 else 0.0
			mm.set_instance_transform_2d(slot, Transform2D(0.0, Vector2(_x[i], bob)))
			var flip := 1.0 if _facing[i] < 0.0 else 0.0
			mm.set_instance_custom_data(slot, Color(float(_frame[i]), row, flip, 1.0))
			var tint := Color(0.55, 0.75, 1.35) if _side[i] == 0 else Color(1.28, 0.40, 0.36)
			mm.set_instance_color(slot, tint)
