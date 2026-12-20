extends Node
var sounds:= {}
var players: Array[AudioStreamPlayer] = []
var cursor:= 0
var enabled:= true

func _ready():
	for i in 6:
		var player:= AudioStreamPlayer.new()
		add_child(player)
		players.append(player)
	make("bell", 174.6, 2.65, 0.45)
	make("step", 83.0, 0.09, 0.14)
	make("blade", 310.0, 0.17, 0.27)
	make("parry", 1030.0, 0.42, 0.27)
	make("hurt",119.,.16,.24)
	make("strike", 75.0, 0.25, 0.37)
	make("ready", 261.6, 0.24, 0.19)
	make("feint", 156.0, 0.24, 0.21)
	make("paper", 510.0, 0.12, 0.13)
	make("dodge", 143.0, 0.18, 0.2)
	make("found", 392.0, 0.63, 0.25)
	make("fire", 68.0, 1.12, 0.32)
	make("hollow", 97., 1.35, .32)
	make_revival()

func make_revival():
	# Ascending bell tones over a slow, slightly detuned choir-like chord.
	var rate := 22050
	var duration := 3.25
	var mix := PackedFloat32Array()
	mix.resize(roundi(rate * duration))
	var notes := [196., 293.665, 392., 493.883, 587.33, 783.99]
	for n in notes.size():
		var start := roundi(rate * .205 * n)
		for i in range(start, mix.size()):
			var t := float(i - start) / rate
			var phase: float = TAU * notes[n] * t
			var chime := (sin(phase * 2.) + .34 * sin(phase * 4.01)) * smoothstep(0., .025, t) * exp(-3.8 * t)
			var voices := (sin(phase) + sin(phase * 1.003)) * smoothstep(0., .48, t) * exp(-.78 * t)
			mix[i] += .095 * chime + .068 * voices
	var data := PackedByteArray()
	data.resize(mix.size() * 2)
	for i in mix.size():
		var tail := 1. - smoothstep(1.65, duration, float(i) / rate)
		data.encode_s16(i * 2, roundi(clampf(mix[i] * tail, -1., 1.) * 32767.))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.data = data
	sounds["revival"] = stream

func make(key: String, hz: float, dur: float, amp: float):
	var rate:= 22050
	var count:= int(rate * dur)
	var data:= PackedByteArray()
	data.resize(count * 2)
	var rng:= RandomNumberGenerator.new()
	rng.seed = 98
	var rumble := 0.0
	for i in count:
		var t:= float(i) / rate
		var env:= minf(1.0, t / 0.008) * exp(-5.0 * t / dur) * minf(1.0, (dur - t) / 0.025)
		var phase:= TAU * hz * t
		var v:= sin(phase) * 0.58 + sin(phase * 2.401) * 0.24 + sin(phase * 3.91) * 0.18
		if key in ["step", "paper", "blade", "dodge", "strike"]:
			v = v * 0.25 + rng.randf_range( - 0.75, 0.75)
		elif key == "hollow":
			v = sin(phase + 2.*sin(t*6.))*.55 + sin(phase*1.51)*.28 + sin(phase*3.04)*.14
		elif key == "fire":
			rumble = lerpf(rumble, rng.randf_range(-1.0, 1.0), .095)
			v = v * .22 + rumble * 2.2 + rng.randf_range(-.12, .12)
		data.encode_s16(i * 2, int(clampf(v * env * amp, -1, 1) * 32767))
	var stream:= AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.data = data
	sounds[key] = stream

func play(key: String, pitch:= 1.0):
	if not enabled or not sounds.has(key): return
	var player:= players[cursor]
	cursor = (cursor + 1) % players.size()
	player.stream = sounds[key]
	player.pitch_scale = pitch
	player.play()
