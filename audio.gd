extends Node

const RATE := 22050
# Start time, duration, start/end frequency in Hz, and relative gain.
const SCORES := {
	"sonar": [[0.0, 0.55, 980, 840, 0.40], [0.19, 0.42, 870, 800, 0.13], [0.39, 0.40, 845, 790, 0.06]],
	"sample": [[0.0, 0.24, 415, 415, 0.42], [0.10, 0.38, 622, 622, 0.34]],
	"refill": [[0.0, 0.10, 190, 390, 0.35], [0.09, 0.10, 235, 490, 0.40], [0.21, 0.20, 282, 568, 0.37]],
	"damage": [[0.0, 0.32, 113, 53, 0.58], [0.0, 0.18, 339, 71, 0.20]],
	"win": [[0.0, 0.47, 311, 311, 0.36], [0.16, 0.45, 392, 392, 0.36],
		[0.34, 0.57, 466, 466, 0.32], [0.53, 0.78, 622, 622, 0.30]],
	"loss": [[0.0, 0.46, 233, 212, 0.35], [0.30, 0.74, 156, 143, 0.40]],
	"log": [[0.0, 0.12, 523, 523, 0.31], [0.15, 0.14, 523, 523, 0.31], [0.29, 0.38, 698, 698, 0.28]]
}

var sounds: Dictionary = {}
var voices: Array[AudioStreamPlayer] = []
var next_voice := 0
var enabled := true


func _ready() -> void:
	for cue in SCORES:
		sounds[cue] = make_sound(SCORES[cue], cue == "damage")
	for i in range(4):
		var player := AudioStreamPlayer.new()
		player.volume_db = -5.0
		add_child(player)
		voices.append(player)


func set_enabled(value: bool) -> void:
	enabled = value
	if not enabled:
		for voice in voices:
			voice.stop()


func play_cue(cue: String) -> void:
	if not enabled or not sounds.has(cue) or voices.is_empty():
		return
	var player := voices[next_voice]
	next_voice = (next_voice + 1) % voices.size()
	player.stream = sounds[cue]
	player.play()


func make_sound(notes: Array, metal_hit: bool) -> AudioStreamWAV:
	var length := 0.0
	for note in notes:
		length = maxf(length, note[0] + note[1])
	var mix := PackedFloat32Array()
	mix.resize(ceili(length * RATE) + 1)
	for note in notes:
		var offset := roundi(float(note[0]) * RATE)
		var duration: float = note[1]
		var first_hz: float = note[2]
		var sweep: float = (note[3] - first_hz) / duration
		for i in range(floori(duration * RATE)):
			var t := float(i) / RATE
			var phase := TAU * (first_hz * t + 0.5 * sweep * t * t)
			var envelope := minf(1.0, t / 0.009) * exp(-3.4 * t / duration)
			envelope *= minf(1.0, (duration - t) / 0.025)
			var tone := sin(phase) + 0.14 * sin(phase * 2.002) * exp(-9.0 * t)
			if metal_hit:
				tone += 0.28 * sin(phase * 3.73) * sin(phase * 1.43) * exp(-22.0 * t)
			mix[offset + i] += tone * envelope * float(note[4])
	var pcm := PackedByteArray()
	pcm.resize(mix.size() * 2)
	for i in range(mix.size()):
		pcm.encode_s16(i * 2, roundi(clampf(mix[i], -0.88, 0.88) * 32767.0))
	var clip := AudioStreamWAV.new()
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	clip.mix_rate = RATE
	clip.data = pcm
	return clip
