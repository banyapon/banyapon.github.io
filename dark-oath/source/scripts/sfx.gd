extends Node
## Real WAV SFX (randomized sword swings, boosted SFX) + looping BGM capped at 65% max so SFX always cuts through.

var _players: Array[AudioStreamPlayer] = []
var _streams := {}
var _sword_streams: Array[AudioStream] = []
var _select_streams: Array[AudioStream] = []
var _bgm_streams := {}
var _bgm_player: AudioStreamPlayer
var _music_tween: Tween
var _music_fade := 1.0
var _music_duck := 1.0
var _current_bgm := ""
var initial_bgm := "battle1"
var _sfx_linear := 0.85
var _bgm_linear := 0.65


func _ready() -> void:
	for _i in 12:
		var player := AudioStreamPlayer.new()
		add_child(player)
		_players.append(player)

	# Load real WAV SFX from res://sfx/
	for i in range(1, 5):
		var sw := _load_audio("res://sfx/sword%d.wav" % i)
		if sw:
			_sword_streams.append(sw)
		var sel := _load_audio("res://sfx/select_%d.wav" % i)
		if sel:
			_select_streams.append(sel)

	_streams["swing"] = _sword_streams[0] if not _sword_streams.is_empty() else _noise(0.09, 0.55, 1400.0)
	_streams["hit"] = _load_audio("res://sfx/hurt.wav") if ResourceLoader.exists("res://sfx/hurt.wav") else _hit()
	_streams["hurt"] = _load_audio("res://sfx/hurt.wav") if ResourceLoader.exists("res://sfx/hurt.wav") else _tone(96.0, 0.16, 0.55, 10.0, true)
	_streams["coin"] = _load_audio("res://sfx/coin.wav") if ResourceLoader.exists("res://sfx/coin.wav") else _chord([988.0, 1318.0], 0.14)
	_streams["confirm"] = _load_audio("res://sfx/confirm.wav") if ResourceLoader.exists("res://sfx/confirm.wav") else _arpeggio()
	_streams["recruit"] = _load_audio("res://sfx/confirm.wav") if ResourceLoader.exists("res://sfx/confirm.wav") else _arpeggio()
	_streams["footstep"] = _load_audio("res://sfx/footstep.wav") if ResourceLoader.exists("res://sfx/footstep.wav") else _noise(0.05, 0.25, 1800.0)
	_streams["ui"] = _select_streams[0] if not _select_streams.is_empty() else _tone(520.0, 0.055, 0.30, 28.0, false)
	_streams["special"] = _sweep(220.0, 880.0, 0.38, 0.65)
	_streams["boom"] = _tone(52.0, 0.42, 0.85, 4.5, true)
	_streams["potion"] = _sweep(340.0, 760.0, 0.24, 0.50)
	_streams["shield"] = _chord([330.0, 494.0, 659.0], 0.34)
	_streams["win"] = _chord([262.0, 330.0, 392.0, 523.0], 0.7)
	_streams["lose"] = _chord([196.0, 155.0, 130.0], 0.8)

	# Load real looping BGM tracks from res://bgm/
	_bgm_streams["title"] = _load_audio("res://bgm/Title.mp3", true)
	_bgm_streams["battle1"] = _load_audio("res://bgm/BGM07battle1.wav", true)
	_bgm_streams["battle2"] = _load_audio("res://bgm/BGM07battle2.wav", true)
	_bgm_streams["battle3"] = _load_audio("res://bgm/BGM07battle3.wav", true)
	_bgm_streams["boss"] = _load_audio("res://bgm/BGM08boss1.wav", true)

	_bgm_player = AudioStreamPlayer.new()
	_bgm_player.finished.connect(_on_bgm_finished)
	add_child(_bgm_player)
	_apply_volumes()
	play_bgm(initial_bgm)


func _load_audio(path: String, want_loop := false) -> AudioStream:
	if not ResourceLoader.exists(path):
		return null
	var res := load(path)
	if res is AudioStreamMP3 and want_loop:
		var mp3: AudioStreamMP3 = res.duplicate()
		mp3.loop = true
		return mp3
	if res is AudioStreamWAV and want_loop:
		var wav: AudioStreamWAV = res.duplicate()
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		# get_length handles compressed WAV formats; data.size is not PCM frame count.
		wav.loop_end = roundi(wav.get_length() * wav.mix_rate)
		return wav
	return res as AudioStream


func _on_bgm_finished() -> void:
	if _bgm_player and _bgm_player.stream and _bgm_linear > 0.001:
		_bgm_player.play()


func play_bgm(track: String) -> void:
	if _bgm_player == null:
		return
	if _current_bgm == track:
		return
	var st: AudioStream = _bgm_streams.get(track)
	if st == null:
		st = _bgm_streams.get("battle1")
	if st == null:
		return
	var first := _current_bgm.is_empty()
	_current_bgm = track
	if _music_tween:
		_music_tween.kill()
	if first:
		_bgm_player.stream = st
		_bgm_player.play()
		_apply_volumes()
		return
	_music_tween = create_tween()
	_music_tween.tween_method(_set_music_fade, _music_fade, 0.0, 0.35)
	_music_tween.tween_callback(func():
		_bgm_player.stream = st
		_bgm_player.play()
	)
	_music_tween.tween_method(_set_music_fade, 0.0, 1.0, 0.75)


func play_stage_bgm(stage_num: int) -> void:
	# Escalate the campaign's three battle themes; reserve the boss track for duels.
	if stage_num <= 3:
		play_bgm("battle1")
	elif stage_num <= 6:
		play_bgm("battle2")
	else:
		play_bgm("battle3")


func play_boss_bgm() -> void:
	play_bgm("boss")


func set_sfx_volume(linear: float) -> void:
	_sfx_linear = clampf(linear, 0.0, 1.0)
	_apply_volumes()


func set_bgm_volume(linear: float) -> void:
	_bgm_linear = clampf(linear, 0.0, 1.0)
	_apply_volumes()


func _apply_volumes() -> void:
	# Boost SFX so slashes and impacts feel punchy (+2.5 dB headroom)
	var sfx_db := -80.0 if _sfx_linear <= 0.001 else linear_to_db(_sfx_linear * 1.30)
	for player in _players:
		player.volume_db = sfx_db
	if _bgm_player:
		# Cap BGM strictly at 65% max relative volume so it never overpowers SFX
		_bgm_player.volume_db = -80.0 if _bgm_linear <= 0.001 else linear_to_db(maxf(0.0001, _bgm_linear * 0.42 * _music_fade * _music_duck))


func play(sfx_name: String) -> void:
	if _sfx_linear <= 0.001:
		return
	var stream: AudioStream = null
	var pitch := 1.0
	var boost_db := 0.0

	if sfx_name == "swing" and not _sword_streams.is_empty():
		stream = _sword_streams[randi() % _sword_streams.size()]
		pitch = randf_range(0.93, 1.09)
		boost_db = 2.0
	elif sfx_name == "hit":
		if not _sword_streams.is_empty() and randf() < 0.45:
			stream = _sword_streams[randi() % _sword_streams.size()]
			pitch = randf_range(0.82, 0.96)
			boost_db = 2.5
		else:
			stream = _streams.get("hit")
			pitch = randf_range(0.92, 1.08)
			boost_db = 1.5
	elif sfx_name == "ui" and not _select_streams.is_empty():
		stream = _select_streams[randi() % _select_streams.size()]
		pitch = randf_range(0.96, 1.04)
	else:
		stream = _streams.get(sfx_name)

	if stream == null:
		return
	var base_db := linear_to_db(_sfx_linear * 1.30) + boost_db
	for player in _players:
		if not player.playing:
			player.stream = stream
			player.pitch_scale = pitch
			player.volume_db = base_db
			player.play()
			return
	_players[0].stream = stream
	_players[0].pitch_scale = pitch
	_players[0].volume_db = base_db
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


func _set_music_fade(value: float) -> void:
	_music_fade = value
	_apply_volumes()

func set_music_duck(value: float) -> void:
	if is_equal_approx(_music_duck, value):
		return
	_music_duck = value
	_apply_volumes()
