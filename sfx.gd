extends Node

var muted := false
var _player: AudioStreamPlayer
var _pb: AudioStreamGeneratorPlayback
var _voices: Array = []
var _sr := 22050.0

func _ready() -> void:
	_player = AudioStreamPlayer.new()
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = _sr
	gen.buffer_length = 0.08
	_player.stream = gen
	add_child(_player)
	_player.play()
	_pb = _player.get_stream_playback()

func _process(_delta: float) -> void:
	if not _pb:
		return
	var frames := _pb.get_frames_available()
	for _i in range(frames):
		var s := 0.0
		for idx in range(_voices.size() - 1, -1, -1):
			var v: Dictionary = _voices[idx]
			v.t += 1.0 / _sr
			if v.t >= v.d:
				_voices.remove_at(idx)
				continue
			var prog: float = v.t / v.d
			var env: float = min(1.0, v.t / 0.01) * pow(1.0 - prog, 2.2)
			var sample := 0.0
			if v.noise:
				v.lp += (randf_range(-1.0, 1.0) - v.lp) * v.cutoff
				sample = v.lp
			else:
				var freq: float = lerp(v.f1, v.f2, prog)
				v.ph += freq / _sr
				sample = sin(v.ph * TAU)
			s += sample * env * v.vol
		_pb.push_frame(Vector2(s, s))

func tone(f1: float, f2: float, d := 0.16, vol := 0.18) -> void:
	if muted:
		return
	_voices.append({noise = false, f1 = f1, f2 = f2, d = d, vol = vol, t = 0.0, ph = 0.0})

func noise(d := 0.08, cutoff := 0.25, vol := 0.14) -> void:
	if muted:
		return
	_voices.append({noise = true, cutoff = cutoff, d = d, vol = vol, t = 0.0, lp = 0.0})

func jump(dbl: bool) -> void:
	if dbl:
		tone(392.0, 587.0, 0.14, 0.16)
		tone(587.0, 784.0, 0.15, 0.12)
		noise(0.05, 0.45, 0.08)
	else:
		tone(262.0, 440.0, 0.13, 0.16)
		noise(0.045, 0.35, 0.07)

func step() -> void:
	noise(0.038, 0.3, 0.08)
	tone(randf_range(145.0, 165.0), 115.0, 0.03, 0.05)

func slide() -> void:
	noise(0.13, 0.22, 0.10)

func land(fast: bool) -> void:
	if fast:
		tone(140.0, 58.0, 0.16, 0.22)
		noise(0.09, 0.18, 0.14)
	else:
		tone(165.0, 98.0, 0.08, 0.10)
		noise(0.04, 0.22, 0.06)

func spring() -> void:
	tone(330.0, 659.0, 0.22, 0.18)
	tone(494.0, 988.0, 0.20, 0.12)

func crack() -> void:
	noise(0.12, 0.42, 0.12)
	tone(240.0, 150.0, 0.10, 0.09)

func grab() -> void:
	noise(0.05, 0.3, 0.09)
	tone(220.0, 330.0, 0.09, 0.12)

func record() -> void:
	tone(523.0, 659.0, 0.14, 0.16)
	tone(784.0, 1046.0, 0.22, 0.18)

func die() -> void:
	tone(294.0, 147.0, 0.26, 0.16)
	tone(220.0, 110.0, 0.28, 0.12)
