extends SceneTree
## Makes the sounds that are made by code: three versions of the sound when a player joins, and three of the
## engine hum. Change the numbers here, and run it again to make them again:
##   sh scripts/godot.sh --headless --path game -s tools/make_sounds.gd
## Sounds.gd says which version the game plays.
##
## Every frequency of an engine hum is a whole number of hertz, and each hum is exactly one second long,
## so that it loops without a click.

const RATE := 44100
## The loudest that a sound gets, from 0 to 1.
const PEAK := 0.8


func _init() -> void:
	_save("res://sounds/join_1.wav", _chime())
	_save("res://sounds/join_2.wav", _arpeggio())
	_save("res://sounds/join_3.wav", _sweep())
	_save("res://sounds/engine_1.wav", _low_hum())
	_save("res://sounds/engine_2.wav", _buzz())
	_save("res://sounds/engine_3.wav", _beating_drone())
	_save("res://sounds/afterburner.wav", _whoosh())
	_save("res://sounds/tick.wav", _tick())
	_save("res://sounds/ding.wav", _ding())
	quit()


## A drone's tick, as a Geiger counter's: a sharp click of noise with a short, bright knock under it,
## so that it cuts through the engines.
func _tick() -> PackedFloat32Array:
	var out := _silence(0.03)
	var noise := RandomNumberGenerator.new()
	noise.seed = 3  # the same click every time
	for i in out.size():
		var t := float(i) / RATE
		out[i] = noise.randf_range(-1.0, 1.0) * exp(-t / 0.003) + 0.8 * sin(TAU * 2400.0 * t) * exp(-t / 0.006)
	return out


## A drone's warning that it is about to burst: one high, clear note that rings.
func _ding() -> PackedFloat32Array:
	var out := _silence(0.45)
	_add_note(out, 0.0, 0.45, 1760.0, 0.12, [1.0, 0.0, 0.3, 0.0, 0.1])
	return out


## Join 1: two bright notes going up, and the second one rings.
func _chime() -> PackedFloat32Array:
	var out := _silence(0.5)
	_add_note(out, 0.0, 0.09, 659.25, 0.02, [1.0, 0.0, 0.25])
	_add_note(out, 0.08, 0.42, 987.77, 0.09, [1.0, 0.0, 0.25, 0.0, 0.1])
	return out


## Join 2: four quick notes going up, square-like, as the sounds made in jsfxr.
func _arpeggio() -> PackedFloat32Array:
	var out := _silence(0.45)
	var notes := [523.25, 659.25, 783.99, 1046.5]
	for i in notes.size():
		var length := 0.06 if i < notes.size() - 1 else 0.25
		_add_note(out, i * 0.055, length, notes[i], 0.05 if i < notes.size() - 1 else 0.08, [1.0, 0.0, 0.33, 0.0, 0.2, 0.0, 0.14])
	return out


## Join 3: a tone that sweeps up, with a little vibrato, and a soft ring at the top.
func _sweep() -> PackedFloat32Array:
	var out := _silence(0.5)
	var phase := 0.0
	for i in out.size():
		var t := float(i) / RATE
		var rise := clampf(t / 0.25, 0.0, 1.0)
		var frequency := lerpf(300.0, 1200.0, rise * rise) * (1.0 + 0.02 * sin(TAU * 7.0 * t))
		phase += TAU * frequency / RATE
		var envelope := minf(t / 0.01, 1.0) * exp(-maxf(t - 0.25, 0.0) / 0.08)
		out[i] = (sin(phase) + 0.2 * sin(2.0 * phase)) * envelope
	return out


## Engine 1: a soft, low hum with a slow pulse.
func _low_hum() -> PackedFloat32Array:
	return _hum([[55, 1.0], [110, 0.5], [165, 0.2], [220, 0.08]], 6, 0.15)


## Engine 2: a buzzier hum, rich in overtones, with a faster pulse.
func _buzz() -> PackedFloat32Array:
	var parts := []
	for n in range(1, 14):
		parts.append([50 * n, 1.0 / pow(n, 1.4)])
	return _hum(parts, 9, 0.12)


## Engine 3: two close tones that beat against each other, once a second, with a quiet high part.
func _beating_drone() -> PackedFloat32Array:
	return _hum([[60, 1.0], [61, 0.9], [120, 0.35], [181, 0.15], [362, 0.05]], 3, 0.08)


## The afterburner lighting: a burst of rushing noise that brightens and fades, over a low rumble.
func _whoosh() -> PackedFloat32Array:
	var out := _silence(0.8)
	var noise := RandomNumberGenerator.new()
	noise.seed = 7  # the same whoosh every time
	var low := 0.0
	for i in out.size():
		var t := float(i) / RATE
		# A filter that lets more of the high noise through as the burst grows, then less as it fades.
		var brightness := 0.04 + 0.25 * sin(PI * clampf(t / 0.8, 0.0, 1.0))
		low += (noise.randf_range(-1.0, 1.0) - low) * brightness
		var envelope := minf(t / 0.05, 1.0) * exp(-maxf(t - 0.1, 0.0) / 0.22)
		out[i] = (low * 2.0 + 0.5 * sin(TAU * 70.0 * t)) * envelope
	return out


## One second of hum. parts are [hertz, loudness] pairs. It pulses pulse_hertz times a second, by pulse_depth.
func _hum(parts: Array, pulse_hertz: int, pulse_depth: float) -> PackedFloat32Array:
	var out := _silence(1.0)
	for i in out.size():
		var t := float(i) / RATE
		var value := 0.0
		for part in parts:
			value += part[1] * sin(TAU * part[0] * t)
		out[i] = value * (1.0 - pulse_depth + pulse_depth * sin(TAU * pulse_hertz * t))
	return out


## Adds a note that starts at start seconds and lasts length seconds, and that fades out over its last part.
## harmonics are the loudness of each multiple of the frequency.
func _add_note(out: PackedFloat32Array, start: float, length: float, frequency: float, fade: float, harmonics: Array) -> void:
	var first := int(start * RATE)
	for i in int(length * RATE):
		if first + i >= out.size():
			return
		var t := float(i) / RATE
		var envelope := minf(t / 0.004, 1.0) * clampf((length - t) / fade, 0.0, 1.0)
		var value := 0.0
		for h in harmonics.size():
			value += harmonics[h] * sin(TAU * frequency * (h + 1) * t)
		out[first + i] += value * envelope


func _silence(seconds: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(seconds * RATE))
	return out


## Scales the sound to the peak loudness, and saves it as a 16-bit WAV file.
func _save(path: String, samples: PackedFloat32Array) -> void:
	var loudest := 0.0
	for value in samples:
		loudest = maxf(loudest, absf(value))
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		data.encode_s16(i * 2, roundi(clampf(samples[i] * PEAK / maxf(loudest, 0.0001), -1.0, 1.0) * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.data = data
	stream.save_to_wav(ProjectSettings.globalize_path(path))
	print("saved ", path)
