## OutroMusic — музыка из концовки роликов (синт-хип-хоп в ля миноре, 2 такта при 96 BPM = ровно 5 с).
## Дорожка отрендерена тем же кодом Web Audio, что и в index.html, поэтому звучит один в один.
extends Node

const BPM := 96
const LEN := 4 * 2 * 60.0 / BPM

var _stream: AudioStream
var _tick: AudioStreamWAV

func stream() -> AudioStream:
	if _stream == null: _stream = load("res://assets/audio/outro.wav")
	return _stream

## тик строки статистики карточки: квадрат 1800 Гц, 0.03 с
func tick() -> void:
	if _tick == null:
		var n := int(0.05 * Snd.SR)
		var b := PackedFloat32Array(); b.resize(n)
		for i in n:
			var t := float(i) / Snd.SR
			var g := 0.06 * (t / 0.001 if t < 0.001 else pow(0.0001 / 0.06, minf(1.0, (t - 0.001) / 0.03)))
			b[i] = (1.0 if fmod(t * 1800, 1.0) < 0.5 else -1.0) * g * 0.42
		_tick = Snd._to_stream(b, null)
	var p := AudioStreamPlayer.new()
	p.stream = _tick; p.bus = "Music"
	add_child(p); p.play(); p.finished.connect(p.queue_free)
