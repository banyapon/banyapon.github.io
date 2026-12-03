extends Node
## Procedural sound effects & ambient drone with live volume settings.

var _players: Array[AudioStreamPlayer] = []
var _streams := {}
var _drone: AudioStreamPlayer
var _sfx_linear := 0.80
var _bgm_linear := 0.70


func _ready() -> void:
	for _i in 8:
		var player := AudioStreamPlayer.new()
		add_child(player)
		_players.append(player)
	_streams["swing"] = _noise(0.09, 0.35, 1400.0)
	_streams["hit"] = _hit()
	_streams["hurt"] = _tone(96.0, 0.16, 0.45, 10.0, true)
	_streams["special"] = _sweep(220.0, 880.0, 0.38, 0.4)
	_streams["boom"] = _tone(52.0, 0.42, 0.7, 4.5, true)
	_streams["recruit"] = _arpeggio()
	_streams["coin"] = _chord([988.0, 1318.0], 0.14)
	_streams["potion"] = _sweep(340.0, 760.0, 0.24, 0.34)
	_streams["shield"] = _chord([330.0, 494.0, 659.0], 0.34)
	_streams["ui"] = _tone(520.0, 0.055, 0.24, 28.0, false)
	_streams["win"] = _chord([262.0, 330.0, 392.0, 523.0], 0.7)
	_streams["lose"] = _chord([196.0, 155.0, 130.0], 0.8)
	_drone = AudioStreamPlayer.new()
	_drone.stream = _drone_loop()
	add_child(_drone)
	_apply_volumes()
	_drone.play()


func set_sfx_volume(linear: float) -> void:
	_sfx_linear = clampf(linear, 0.0, 1.0)
	_apply_volumes()


func set_bgm_volume(linear: float) -> void:
	_bgm_linear = clampf(linear, 0.0, 1.0)
	_apply_volumes()


func _apply_volumes() -> void:
	var sfx_db := -80.0 if _sfx_linear <= 0.001 else linear_to_db(_sfx_linear * 0.65)
	for player in _players:
		player.volume_db = sfx_db
	if _drone:
		_drone.volume_db = -80.0 if _bgm_linear <= 0.001 else linear_to_db(_bgm_linear * 0.14)


func play(sfx_name: String) -> void:
	if _sfx_linear <= 0.001:
		return
	var stream: AudioStream = _streams.get(sfx_name)
	if stream == null:
		return
	for player in _players:
		if not player.playing:
			player.stream = stream
			player.play()
			return
	_players[0].stream = stream
	_players[0].play()


func _pack(samples: PackedFloat32Array, loop := false) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		var clamped := clampf(samples[i], -1.0, 1.0)
		var value := int(clamped * 32767.0)
		bytes[i * 2] = value & 255
		bytes[i * 2 + 1] = (value >> 8) & 255
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = 22050
	stream.stereo = false
	stream.data = bytes
	if loop:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		stream.loop_end = samples.size()
	return stream


func _tone(freq: float, dur: float, vol: float, decay: float, add_noise := false) -> AudioStreamWAV:
	var rate := 22050
	var count := int(rate * dur)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var noise := RandomNumberGenerator.new()
	noise.seed = int(freq * 10.0)
	for i in count:
		var t := float(i) / rate
		var env := exp(-t * decay)
		var sample := sin(TAU * freq * t) * env * vol
		if add_noise:
			sample += (noise.randf() * 2.0 - 1.0) * env * vol * 0.35
		samples[i] = sample
	return _pack(samples)


func _noise(dur: float, vol: float, fall: float) -> AudioStreamWAV:
	var rate := 22050
	var count := int(rate * dur)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var noise := RandomNumberGenerator.new()
	noise.seed = 7
	var prev := 0.0
	for i in count:
		var t := float(i) / rate
		var white := noise.randf() * 2.0 - 1.0
		prev = lerpf(prev, white, 0.35)
		var env := exp(-t * fall) * (1.0 - t / dur)
		samples[i] = prev * env * vol
	return _pack(samples)


func _hit() -> AudioStreamWAV:
	var rate := 22050
	var count := int(rate * 0.14)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var noise := RandomNumberGenerator.new()
	noise.seed = 3
	for i in count:
		var t := float(i) / rate
		var env := exp(-t * 22.0)
		var sample := sin(TAU * 140.0 * t) * env * 0.55
		sample += sin(TAU * 320.0 * t) * env * 0.2
		sample += (noise.randf() * 2.0 - 1.0) * env * 0.25
		samples[i] = sample
	return _pack(samples)


func _sweep(a: float, b: float, dur: float, vol: float) -> AudioStreamWAV:
	var rate := 22050
	var count := int(rate * dur)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var phase := 0.0
	for i in count:
		var t := float(i) / count
		var freq := lerpf(a, b, t)
		phase += TAU * freq / rate
		var env := sin(t * PI)
		samples[i] = sin(phase) * env * vol
	return _pack(samples)


func _arpeggio() -> AudioStreamWAV:
	var notes: Array[float] = [523.0, 659.0, 784.0]
	var rate := 22050
	var step := int(rate * 0.09)
	var samples := PackedFloat32Array()
	samples.resize(step * notes.size())
	for n in notes.size():
		for i in step:
			var t := float(i) / rate
			var env := exp(-t * 12.0)
			samples[n * step + i] = sin(TAU * notes[n] * t) * env * 0.4
	return _pack(samples)


func _chord(freqs: Array, dur: float) -> AudioStreamWAV:
	var rate := 22050
	var count := int(rate * dur)
	var samples := PackedFloat32Array()
	samples.resize(count)
	for i in count:
		var t := float(i) / rate
		var env := sin(clampf(t / dur, 0.0, 1.0) * PI)
		var sample := 0.0
		for freq in freqs:
			sample += sin(TAU * float(freq) * t)
		samples[i] = sample / float(freqs.size()) * env * 0.45
	return _pack(samples)


func _drone_loop() -> AudioStreamWAV:
	var rate := 22050
	var dur := 4.0
	var count := int(rate * dur)
	var samples := PackedFloat32Array()
	samples.resize(count)
	for i in count:
		var t := float(i) / rate
		var sample := sin(TAU * 55.0 * t) * 0.5
		sample += sin(TAU * 82.5 * t) * 0.28
		sample += sin(TAU * 110.0 * t) * 0.12
		var wobble := 0.85 + 0.15 * sin(TAU * 0.25 * t)
		samples[i] = sample * wobble * 0.5
	return _pack(samples, true)
