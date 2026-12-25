class_name SoundSynth
extends Node

const SAMPLE_RATE := 22050
const POOL_SIZE := 8

var muted: bool = false
var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next_player: int = 0


func _ready() -> void:
	for i in POOL_SIZE:
		var p := AudioStreamPlayer.new()
		p.volume_db = -6.0
		add_child(p)
		_players.append(p)

	_streams["graze"] = _make_sweep(780.0, 1480.0, 0.085, 0.32, "sine")
	_streams["crystal"] = _make_arpeggio([587.3, 880.0, 1174.6], 0.055, 0.28)
	_streams["dash"] = _make_sweep(220.0, 920.0, 0.28, 0.42, "saw")
	_streams["smash"] = _make_noise_burst(0.14, 0.40, 160.0)
	_streams["shield"] = _make_arpeggio([440.0, 659.2, 880.0, 1318.5], 0.06, 0.30)
	_streams["shield_break"] = _make_sweep(680.0, 180.0, 0.24, 0.38, "saw")
	_streams["crash"] = _make_noise_burst(0.32, 0.48, 95.0)
	_streams["start"] = _make_arpeggio([392.0, 523.2, 784.0], 0.05, 0.26)


func play(sfx_name: String, pitch_scale: float = 1.0) -> void:
	if muted:
		return
	if not _streams.has(sfx_name):
		return
	var p := _players[_next_player]
	_next_player = (_next_player + 1) % POOL_SIZE
	p.stream = _streams[sfx_name]
	p.pitch_scale = pitch_scale
	p.play()


func _make_wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		var s := clampf(samples[i], -1.0, 1.0)
		var v := int(round(s * 32767.0))
		data[i * 2] = v & 0xFF
		data[i * 2 + 1] = (v >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = data
	return wav


func _make_sweep(f0: float, f1: float, duration: float, amp: float, wave: String) -> AudioStreamWAV:
	var count := int(SAMPLE_RATE * duration)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var phase := 0.0
	for i in count:
		var t := float(i) / float(max(count - 1, 1))
		var freq := lerpf(f0, f1, t)
		phase += TAU * freq / float(SAMPLE_RATE)
		var env := (1.0 - t) * (1.0 - t)
		if t < 0.06:
			env *= t / 0.06
		var val := sin(phase)
		if wave == "saw":
			val = (fmod(phase, TAU) / PI) - 1.0
		samples[i] = val * env * amp
	return _make_wav(samples)


func _make_arpeggio(freqs: Array, note_len: float, amp: float) -> AudioStreamWAV:
	var per_note := int(SAMPLE_RATE * note_len)
	var count := per_note * freqs.size()
	var samples := PackedFloat32Array()
	samples.resize(count)
	for n in freqs.size():
		var freq := float(freqs[n])
		var phase := 0.0
		for i in per_note:
			var t := float(i) / float(max(per_note - 1, 1))
			phase += TAU * freq / float(SAMPLE_RATE)
			var env := (1.0 - t * 0.75)
			if t < 0.08:
				env *= t / 0.08
			samples[n * per_note + i] = (sin(phase) * 0.75 + sin(phase * 2.0) * 0.25) * env * amp
	return _make_wav(samples)


func _make_noise_burst(duration: float, amp: float, low_freq: float) -> AudioStreamWAV:
	var count := int(SAMPLE_RATE * duration)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4201
	var phase := 0.0
	for i in count:
		var t := float(i) / float(max(count - 1, 1))
		var env := pow(1.0 - t, 1.8)
		phase += TAU * lerpf(low_freq, low_freq * 0.4, t) / float(SAMPLE_RATE)
		var noise := rng.randf_range(-1.0, 1.0) * 0.65
		var thump := sin(phase) * 0.55
		samples[i] = (noise + thump) * env * amp
	return _make_wav(samples)
