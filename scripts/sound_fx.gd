class_name SoundFX
extends Node

## Procedural SFX + Gravity Pop Intro Sting + Seamless Ambient Space BGM.
## Requires zero external audio assets.

const MIX_RATE := 22050
const POOL_SIZE := 6

const TIER_FREQS: Array[float] = [
	261.63, 293.66, 329.63, 392.00, 440.00,
	523.25, 587.33, 659.25, 783.99, 880.00
]

var _players: Array[AudioStreamPlayer] = []
var _bgm_player: AudioStreamPlayer
var _next_player: int = 0

var muted: bool = false
var music_muted: bool = false

var _drop_wav: AudioStreamWAV
var _ui_tap_wav: AudioStreamWAV
var _game_over_wav: AudioStreamWAV
var _milestone_wav: AudioStreamWAV
var _new_best_wav: AudioStreamWAV
var _intro_sting_wav: AudioStreamWAV
var _bgm_wav: AudioStreamWAV
var _merge_wavs: Array[AudioStreamWAV] = []


func _ready() -> void:
	for i in range(POOL_SIZE):
		var p := AudioStreamPlayer.new()
		p.volume_db = -6.0
		add_child(p)
		_players.append(p)

	_bgm_player = AudioStreamPlayer.new()
	_bgm_player.volume_db = -17.0
	add_child(_bgm_player)

	_drop_wav = _make_sweep_wav(0.065, 340.0, 170.0, 0.35, 22.0)
	_ui_tap_wav = _make_sweep_wav(0.038, 520.0, 760.0, 0.24, 34.0)
	_game_over_wav = _make_sweep_wav(0.32, 330.0, 145.0, 0.4, 5.5)
	_milestone_wav = _make_arpeggio_wav([523.25, 659.25, 783.99], 0.065, 0.16, 0.36)
	_new_best_wav = _make_arpeggio_wav([523.25, 659.25, 783.99, 1046.50], 0.08, 0.24, 0.42)
	_intro_sting_wav = _make_gravity_pop_intro()
	_bgm_wav = _make_ambient_bgm_loop()

	for freq in TIER_FREQS:
		_merge_wavs.append(_make_pop_wav(freq))

	_bgm_player.stream = _bgm_wav


func _exit_tree() -> void:
	if _bgm_player:
		_bgm_player.stop()
		_bgm_player.stream = null
	for p in _players:
		p.stop()
		p.stream = null
	_drop_wav = null
	_ui_tap_wav = null
	_game_over_wav = null
	_milestone_wav = null
	_new_best_wav = null
	_intro_sting_wav = null
	_bgm_wav = null
	_merge_wavs.clear()


func play_intro_sting() -> void:
	if muted:
		return
	_play(_intro_sting_wav, -2.0)


func update_bgm(in_gameplay: bool) -> void:
	if _bgm_player == null:
		return
	if music_muted:
		if _bgm_player.playing:
			_bgm_player.stop()
		return
	_bgm_player.volume_db = -19.0 if in_gameplay else -15.5
	if not _bgm_player.playing:
		_bgm_player.play()


func set_muted(p_muted: bool) -> void:
	muted = p_muted


func set_music_muted(p_muted: bool, in_gameplay: bool = false) -> void:
	music_muted = p_muted
	update_bgm(in_gameplay)


func play_drop() -> void:
	_play(_drop_wav, -5.0)


func play_ui_tap() -> void:
	_play(_ui_tap_wav, -7.0)


func play_merge(tier: int) -> void:
	var idx := clampi(tier - 1, 0, _merge_wavs.size() - 1)
	_play(_merge_wavs[idx], -3.0)


func play_milestone() -> void:
	_play(_milestone_wav, -2.5)


func play_new_best() -> void:
	_play(_new_best_wav, -2.0)


func play_game_over() -> void:
	_play(_game_over_wav, -4.0)


func _play(stream: AudioStreamWAV, volume_db: float) -> void:
	if muted or _players.is_empty() or stream == null:
		return
	var player := _players[_next_player]
	_next_player = (_next_player + 1) % _players.size()
	player.stream = stream
	player.volume_db = volume_db
	player.play()


func _make_sweep_wav(duration: float, start_hz: float, end_hz: float, amp: float, decay: float) -> AudioStreamWAV:
	var sample_count := int(MIX_RATE * duration)
	var bytes := PackedByteArray()
	bytes.resize(sample_count * 2)
	var phase := 0.0

	for i in range(sample_count):
		var t := float(i) / float(MIX_RATE)
		var progress := float(i) / float(sample_count)
		var freq := lerpf(start_hz, end_hz, progress)
		phase += TAU * freq / float(MIX_RATE)
		var env := exp(-decay * t) * minf(1.0, t * 250.0)
		var sample := sin(phase) * env * amp
		bytes.encode_s16(i * 2, clampi(int(sample * 32767.0), -32768, 32767))

	return _build_wav(bytes)


func _make_pop_wav(base_hz: float) -> AudioStreamWAV:
	var duration := 0.13
	var sample_count := int(MIX_RATE * duration)
	var bytes := PackedByteArray()
	bytes.resize(sample_count * 2)
	var phase := 0.0

	for i in range(sample_count):
		var t := float(i) / float(MIX_RATE)
		var progress := float(i) / float(sample_count)
		var freq := base_hz * lerpf(0.82, 1.08, minf(1.0, progress * 2.5))
		phase += TAU * freq / float(MIX_RATE)
		var env := exp(-20.0 * t) * minf(1.0, t * 350.0)
		var tone := sin(phase) * 0.78 + sin(phase * 2.0) * 0.22
		var sample := tone * env * 0.42
		bytes.encode_s16(i * 2, clampi(int(sample * 32767.0), -32768, 32767))

	return _build_wav(bytes)


func _make_arpeggio_wav(notes: Array, note_step: float, last_tail: float, amp: float) -> AudioStreamWAV:
	var total_dur := note_step * float(notes.size() - 1) + last_tail
	var sample_count := int(MIX_RATE * total_dur)
	var samples := PackedFloat32Array()
	samples.resize(sample_count)

	for n_idx in range(notes.size()):
		var freq: float = notes[n_idx]
		var start_i := int(float(n_idx) * note_step * float(MIX_RATE))
		var dur := last_tail if n_idx == notes.size() - 1 else (note_step * 2.2)
		var len_i := int(dur * float(MIX_RATE))
		var decay := 7.0 if n_idx == notes.size() - 1 else 13.0
		var phase := 0.0
		for j in range(len_i):
			var idx := start_i + j
			if idx >= sample_count:
				break
			var t := float(j) / float(MIX_RATE)
			phase += TAU * freq / float(MIX_RATE)
			var env := exp(-decay * t) * minf(1.0, t * 260.0)
			var tone := sin(phase) * 0.72 + sin(phase * 2.0) * 0.28
			samples[idx] += tone * env * amp

	return _floats_to_wav(samples)


## Option B: Gravity Pop Intro Sting (~2.2s) — 3 rising orb-pops into a warm major-9 chord.
func _make_gravity_pop_intro() -> AudioStreamWAV:
	var total_dur := 2.25
	var sample_count := int(MIX_RATE * total_dur)
	var samples := PackedFloat32Array()
	samples.resize(sample_count)

	# 3 rising bubbly pops
	var pops := [
		{"start": 0.04, "f0": 220.0, "f1": 340.0, "dur": 0.14, "amp": 0.30},
		{"start": 0.27, "f0": 330.0, "f1": 510.0, "dur": 0.15, "amp": 0.32},
		{"start": 0.50, "f0": 440.0, "f1": 680.0, "dur": 0.18, "amp": 0.35},
	]
	for p in pops:
		var s_i := int(float(p["start"]) * MIX_RATE)
		var l_i := int(float(p["dur"]) * MIX_RATE)
		var phase := 0.0
		for j in range(l_i):
			var idx := s_i + j
			if idx >= sample_count:
				break
			var t := float(j) / float(MIX_RATE)
			var prog := float(j) / float(l_i)
			var freq := lerpf(float(p["f0"]), float(p["f1"]), prog)
			phase += TAU * freq / float(MIX_RATE)
			var env := exp(-16.0 * t) * minf(1.0, t * 320.0)
			samples[idx] += sin(phase) * env * float(p["amp"])

	# Cosmic Cmaj9 bloom at 0.72s
	var chord := [261.63, 329.63, 392.00, 587.33, 1046.50]
	var chord_start := int(0.72 * MIX_RATE)
	var chord_len := sample_count - chord_start
	for c_idx in range(chord.size()):
		var freq: float = chord[c_idx]
		var amp := 0.22 if c_idx == 4 else 0.14
		var decay := 3.0 if c_idx == 4 else 2.2
		var phase := 0.0
		for j in range(chord_len):
			var idx := chord_start + j
			var t := float(j) / float(MIX_RATE)
			phase += TAU * freq / float(MIX_RATE)
			var env := exp(-decay * t) * minf(1.0, t * 40.0)
			var tone := sin(phase) * 0.8 + sin(phase * 2.0) * 0.2
			samples[idx] += tone * env * amp

	return _floats_to_wav(samples)


## Seamless 12-second Deep Space ambient loop (Cmaj9 -> Am9 -> Fmaj7 -> G6) with integer-cycle frequencies.
func _make_ambient_bgm_loop() -> AudioStreamWAV:
	var loop_dur := 12.0
	var sample_count := int(MIX_RATE * loop_dur)
	var samples := PackedFloat32Array()
	samples.resize(sample_count)

	var chords := [
		[130.81, 196.00, 246.94, 293.66],
		[110.00, 164.81, 246.94, 261.63],
		[87.31,  174.61, 220.00, 261.63],
		[98.00,  196.00, 246.94, 329.63],
	]
	var chord_dur := 3.0
	var chord_len := int(chord_dur * MIX_RATE)

	for c_i in range(chords.size()):
		var start_i := c_i * chord_len
		var notes: Array = chords[c_i]
		for f_raw in notes:
			var f: float = f_raw
			var phase := 0.0
			for j in range(chord_len):
				var idx := start_i + j
				if idx >= sample_count:
					break
				var norm := float(j) / float(chord_len)
				phase += TAU * f / float(MIX_RATE)
				# Smooth sine window crossfades seamlessly at chord boundaries
				var env := sin(PI * norm)
				samples[idx] += sin(phase) * env * 0.14

	# Gentle star chimes every 1.5s
	var chimes := [523.25, 659.25, 783.99, 587.33, 880.00, 659.25, 783.99, 523.25]
	for k in range(chimes.size()):
		var s_i := int(float(k) * 1.5 * MIX_RATE)
		var l_i := int(1.4 * MIX_RATE)
		var freq: float = chimes[k]
		var phase := 0.0
		for j in range(l_i):
			var idx := (s_i + j) % sample_count
			var t := float(j) / float(MIX_RATE)
			phase += TAU * freq / float(MIX_RATE)
			var env := exp(-3.4 * t) * minf(1.0, t * 45.0)
			samples[idx] += sin(phase) * env * 0.08

	var wav := _floats_to_wav(samples)
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = sample_count
	return wav


func _floats_to_wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in range(samples.size()):
		bytes.encode_s16(i * 2, clampi(int(tanh(samples[i]) * 32767.0), -32768, 32767))
	return _build_wav(bytes)


func _build_wav(pcm_bytes: PackedByteArray) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	wav.data = pcm_bytes
	return wav
