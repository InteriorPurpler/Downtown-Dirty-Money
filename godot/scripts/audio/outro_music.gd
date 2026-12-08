## OutroMusic — музыка из концовки роликов (синт-хип-хоп в ля миноре, 2 такта при 96 BPM = ровно 5 с).
## Дорожка отрендерена тем же кодом Web Audio, что и в index.html, поэтому звучит один в один.
extends Node

const BPM := 96
const LEN := 4 * 2 * 60.0 / BPM

var _stream: AudioStream
var _tick: AudioStream

func stream() -> AudioStream:
	if _stream == null: _stream = load("res://assets/audio/outro.wav")
	return _stream

## тик строки статистики карточки (записан в assets/audio/sfx/card_tick.wav)
func tick() -> void:
	if _tick == null: _tick = load(Snd.SFX + "card_tick.wav")
	var p := AudioStreamPlayer.new()
	p.stream = _tick; p.bus = "Music"
	add_child(p); p.play(); p.finished.connect(p.queue_free)
