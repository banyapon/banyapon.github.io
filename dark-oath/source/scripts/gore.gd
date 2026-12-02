extends Node2D
## Pooled blood and body chunks. Only our blue soldiers use this.

const MAX_GIBS := 96

var _x: PackedFloat32Array
var _y: PackedFloat32Array
var _vx: PackedFloat32Array
var _vy: PackedFloat32Array
var _life: PackedFloat32Array
var _max: PackedFloat32Array
var _size: PackedFloat32Array
var _rot: PackedFloat32Array
var _spin: PackedFloat32Array
var _chunk: PackedByteArray
var _used := 0
var _cursor := 0

func _ready() -> void:
	z_index = 24
	_x.resize(MAX_GIBS)
	_y.resize(MAX_GIBS)
	_vx.resize(MAX_GIBS)
	_vy.resize(MAX_GIBS)
	_life.resize(MAX_GIBS)
	_max.resize(MAX_GIBS)
	_size.resize(MAX_GIBS)
	_rot.resize(MAX_GIBS)
	_spin.resize(MAX_GIBS)
	_chunk.resize(MAX_GIBS)


func burst(origin: Vector2) -> void:
	for i in 22:
		var slot := _cursor
		_cursor = (_cursor + 1) % MAX_GIBS
		_used = mini(_used + 1, MAX_GIBS)
		var ang := randf() * TAU
		var spd := randf_range(110.0, 360.0) if i < 14 else randf_range(80.0, 260.0)
		_x[slot] = origin.x + randf_range(-8.0, 8.0)
		_y[slot] = origin.y + randf_range(-36.0, -6.0)
		_vx[slot] = cos(ang) * spd
		_vy[slot] = -absf(sin(ang)) * spd * 0.9 - randf_range(60.0, 200.0)
		var life := randf_range(0.9, 1.45)
		_life[slot] = life
		_max[slot] = life
		_size[slot] = randf_range(5.0, 11.0) if i < 14 else randf_range(12.0, 22.0)
		_rot[slot] = randf() * TAU
		_spin[slot] = randf_range(-9.0, 9.0)
		_chunk[slot] = 0 if i < 14 else 1
	queue_redraw()


func _process(delta: float) -> void:
	if _used == 0:
		return
	var alive := false
	for i in MAX_GIBS:
		if _life[i] <= 0.0:
			continue
		_life[i] -= delta
		_vy[i] += 640.0 * delta
		_x[i] += _vx[i] * delta
		_y[i] += _vy[i] * delta
		_rot[i] += _spin[i] * delta
		if _life[i] > 0.0:
			alive = true
	if not alive:
		_used = 0
	queue_redraw()


func _draw() -> void:
	for i in MAX_GIBS:
		if _life[i] <= 0.0:
			continue
		var a := clampf(_life[i] / _max[i], 0.0, 1.0)
		var center := Vector2(_x[i], _y[i])
		if _chunk[i] == 0:
			draw_circle(center, _size[i], Color(0.62, 0.03, 0.05, a))
			draw_circle(center + Vector2(_size[i] * 0.3, -1.0), _size[i] * 0.45, Color(0.85, 0.12, 0.1, a * 0.8))
		else:
			var s := _size[i]
			var pts := PackedVector2Array([
				Vector2(-s, -s * 0.4).rotated(_rot[i]),
				Vector2(s * 0.8, -s * 0.55).rotated(_rot[i]),
				Vector2(s * 0.45, s * 0.7).rotated(_rot[i]),
				Vector2(-s * 0.7, s * 0.35).rotated(_rot[i]),
			])
			for p in pts.size():
				pts[p] = center + pts[p]
			draw_colored_polygon(pts, Color(0.32, 0.08, 0.1, a))
