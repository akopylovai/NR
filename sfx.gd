class_name RetroSFX
extends Node

const SAMPLE_RATE := 22050.0

static func play(parent: Node, type: String) -> void:
	var player := AudioStreamPlayer.new()
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = SAMPLE_RATE
	gen.buffer_length = 0.5
	player.stream = gen
	player.volume_db = -8.0
	parent.add_child(player)
	player.play()
	
	var pb := player.get_stream_playback() as AudioStreamGeneratorPlayback
	var dur := 0.15
	if type == "win":
		dur = 0.45
	elif type == "die":
		dur = 0.3
	elif type == "star":
		dur = 0.18
		
	var frames := int(SAMPLE_RATE * dur)
	var phase := 0.0
	for i in range(frames):
		var t := float(i) / SAMPLE_RATE
		var progress := float(i) / float(frames)
		var freq := 440.0
		var env := 1.0 - progress
		
		match type:
			"jump":
				freq = lerp(240.0, 560.0, progress)
			"double_jump":
				freq = lerp(380.0, 820.0, progress)
			"star":
				freq = 880.0 if progress < 0.45 else 1320.0
			"die":
				freq = lerp(320.0, 90.0, progress)
			"win":
				if progress < 0.25: freq = 523.25
				elif progress < 0.5: freq = 659.25
				elif progress < 0.75: freq = 783.99
				else: freq = 1046.50
				
		phase = fmod(phase + freq / SAMPLE_RATE, 1.0)
		var sample := (1.0 if phase < 0.5 else -1.0) * env * 0.25
		pb.push_frame(Vector2(sample, sample))
		
	parent.get_tree().create_timer(dur + 0.1).timeout.connect(player.queue_free)
