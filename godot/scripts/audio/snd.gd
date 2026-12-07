## Snd — звук: синтез всех эффектов без файлов (порт объекта Snd на Web Audio).
## Короткие звуки (выстрелы, удары, взрывы, крики …) синтезируются в буфер и кэшируются,
## постоянные (мотор, визг шин, дождь, две сирены) генерируются в реальном времени.
## Шины: Sfx (фильтр «ваты» + реверберация города) ← Echo (эхо от домов), Dry (часы, интерфейс), Music.
extends Node

const SR := 22050
var muted := false
var music_vol := 0.42
var engine_level := 0.0
var skid_level := 0.0
var siren_level := 0.0
var siren_set: Array = []
var siren_t := 0.0

var _on := false
var _cache := {}
var _pool: Array = []
var _def_o = null
var _scream_t := -1.0
var _clock := 0.0
var _muffle := 0.0            # цель
var _muffle_cur := 0.0
var _sfx_gain_target := 1.0
var _sfx_gain := 1.0
var _lp: AudioEffectLowPassFilter
# постоянные голоса
var _gen: AudioStreamGeneratorPlayback
var _gen_player: AudioStreamPlayer
var _eng := { "g": 0.0, "tg": 0.0, "f": 55.0, "tf": 55.0, "ph": 0.0, "z": [0.0, 0.0, 0.0, 0.0] }
var _skid := { "g": 0.0, "tg": 0.0, "z": [0.0, 0.0, 0.0, 0.0] }
var _rain := { "g": 0.0, "tg": 0.0, "z": [0.0, 0.0, 0.0, 0.0], "z2": [0.0, 0.0, 0.0, 0.0] }
var _sirens := [
	{ "g": 0.0, "tg": 0.0, "f": 700.0, "tf": 700.0, "pan": 0.0, "tpan": 0.0, "ph": 0.0, "ph2": 0.0 },
	{ "g": 0.0, "tg": 0.0, "f": 700.0, "tf": 700.0, "pan": 0.0, "tpan": 0.0, "ph": 0.0, "ph2": 0.0 },
]
var _bq_eng: Array
var _bq_skid: Array
var _bq_rain_h: Array
var _bq_rain_l: Array

func init() -> void:
	if _on: return
	_on = true
	AudioServer.set_bus_volume_db(0, linear_to_db(0.5))
	var sfx := _bus("Sfx", "Master")
	_lp = AudioEffectLowPassFilter.new(); _lp.cutoff_hz = 18000
	AudioServer.add_bus_effect(sfx, _lp)
	var verb := AudioEffectReverb.new(); verb.room_size = 0.55; verb.damping = 0.6; verb.wet = 0.2; verb.dry = 1.0; verb.predelay_msec = 31
	AudioServer.add_bus_effect(sfx, verb)
	var echo := _bus("Echo", "Sfx")
	var dl := AudioEffectDelay.new(); dl.dry = 0.0
	dl.tap1_active = true; dl.tap1_delay_ms = 230; dl.tap1_level_db = linear_to_db(0.55)
	dl.tap2_active = false
	dl.feedback_active = true; dl.feedback_delay_ms = 230; dl.feedback_level_db = linear_to_db(0.34); dl.feedback_lowpass = 2400
	AudioServer.add_bus_effect(echo, dl)
	_bus("Dry", "Master")
	_bus("Music", "Master")
	_bq_eng = _biquad('lowpass', 420, 0.7071)
	_bq_skid = _biquad('bandpass', 900, 2)
	_bq_rain_h = _biquad('highpass', 1400, 0.7071)
	_bq_rain_l = _biquad('lowpass', 7500, 0.7071)
	var gs := AudioStreamGenerator.new(); gs.mix_rate = SR; gs.buffer_length = 0.15
	_gen_player = AudioStreamPlayer.new(); _gen_player.stream = gs; _gen_player.bus = "Sfx"
	add_child(_gen_player); _gen_player.play()
	_gen = _gen_player.get_stream_playback()

func _bus(nm: String, send: String) -> int:
	var i := AudioServer.get_bus_index(nm)
	if i < 0:
		AudioServer.add_bus()
		i = AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, nm)
	AudioServer.set_bus_send(i, send)
	return i

# ---------- синтез ----------
static func _osc(type: String, ph: float) -> float:
	match type:
		"square": return 1.0 if ph < 0.5 else -1.0
		"sawtooth": return 2.0 * ph - 1.0
		"triangle": return 1.0 - 4.0 * absf(ph - 0.5)
	return sin(ph * TAU)

## коэффициенты биквада (RBJ) — как BiquadFilterNode
static func _biquad(type: String, f: float, q: float) -> Array:
	f = clampf(f, 10, SR * 0.45)
	var w := TAU * f / SR
	var cw := cos(w)
	var al := sin(w) / (2.0 * q)
	var b0: float; var b1: float; var b2: float
	match type:
		"highpass":
			b0 = (1 + cw) / 2; b1 = -(1 + cw); b2 = (1 + cw) / 2
		"bandpass":
			b0 = al; b1 = 0; b2 = -al
		_:
			b0 = (1 - cw) / 2; b1 = 1 - cw; b2 = (1 - cw) / 2
	var a0 := 1 + al
	return [b0 / a0, b1 / a0, b2 / a0, -2 * cw / a0, (1 - al) / a0]

static func _bq(c: Array, z: Array, x: float) -> float:
	var y: float = c[0] * x + c[1] * z[0] + c[2] * z[1] - c[3] * z[2] - c[4] * z[3]
	z[1] = z[0]; z[0] = x; z[3] = z[2]; z[2] = y
	return y

func _render_tone(freq: float, dur: float, type: String, vol: float, slide) -> PackedFloat32Array:
	var n := int((dur + 0.02) * SR)
	var out := PackedFloat32Array(); out.resize(n)
	var steps := maxf(1.0, dur * SR)
	var fm := pow(maxf(20.0, slide) / freq, 1.0 / steps) if slide != null else 1.0
	var gm := pow(0.001 / vol, 1.0 / steps)
	var f := freq
	var g := vol
	var ph := 0.0
	var lim := int(steps)
	for i in n:
		ph += f / SR; ph -= floorf(ph)
		out[i] = _osc(type, ph) * g
		if i < lim:
			f *= fm; g *= gm
	return out

func _render_noise(dur: float, vol: float, freq: float, type: String) -> PackedFloat32Array:
	var n := int((dur + 0.02) * SR)
	var out := PackedFloat32Array(); out.resize(n)
	var steps := maxf(1.0, dur * SR)
	var fm := pow(60.0 / freq, 1.0 / steps)
	var gm := pow(0.001 / vol, 1.0 / steps)
	var f := freq
	var g := vol
	var z := [0.0, 0.0, 0.0, 0.0]
	var c := _biquad(type, f, 1.0)
	var lim := int(steps)
	for i in n:
		if i % 32 == 0: c = _biquad(type, f, 1.0)
		out[i] = _bq(c, z, randf() * 2 - 1) * g
		if i < lim:
			f *= fm; g *= gm
	return out

## крик: пила с вибрато через три полосовых фильтра (форманты «а»)
func _render_scream(fem: bool, f0: float, dur: float, vib_f: float, forms: Array) -> PackedFloat32Array:
	var n := int((dur + 0.05) * SR)
	var out := PackedFloat32Array(); out.resize(n)
	var cs := []
	var zs := []
	for F in forms:
		cs.append(_biquad('bandpass', F[0], F[1])); zs.append([0.0, 0.0, 0.0, 0.0])
	var ph := 0.0
	for i in n:
		var t := float(i) / SR
		var f: float
		if t < 0.08: f = lerpf(f0 * 0.8, f0 * 1.18, t / 0.08)
		else: f = f0 * 1.18 * pow(0.62 / 1.18, minf(1.0, (t - 0.08) / maxf(0.01, dur - 0.08)))
		f += sin(t * vib_f * TAU) * f0 * 0.045
		ph += f / SR; ph -= floorf(ph)
		var x := 2.0 * ph - 1.0
		var y := 0.0
		for k in cs.size(): y += _bq(cs[k], zs[k], x) * forms[k][2] * 3
		var g: float
		if t < 0.05: g = 0.0001 * pow(1000.0, t / 0.05)
		else: g = 0.1 * pow(0.01, minf(1.0, (t - 0.05) / maxf(0.01, dur - 0.05)))
		out[i] = y * g
	return out

func _to_stream(mono: PackedFloat32Array, pan) -> AudioStreamWAV:
	var n := mono.size()
	var bytes := PackedByteArray(); bytes.resize(n * 4)
	var gl := 1.0
	var gr := 1.0
	if pan != null:
		var x := (clampf(pan, -1, 1) + 1) / 2
		gl = cos(x * PI / 2); gr = sin(x * PI / 2)
	for i in n:
		var v := mono[i]
		bytes.encode_s16(i * 4, int(clampf(v * gl, -1, 1) * 32767))
		bytes.encode_s16(i * 4 + 2, int(clampf(v * gr, -1, 1) * 32767))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS; s.stereo = true; s.mix_rate = SR; s.data = bytes
	return s

func _player() -> AudioStreamPlayer:
	for p in _pool:
		if not p.playing: return p
	var p := AudioStreamPlayer.new()
	add_child(p)
	if _pool.size() < 64: _pool.append(p)
	else: p.finished.connect(p.queue_free)
	return p

func _play(key: String, maker: Callable, dry, o) -> void:
	if o == null and not dry: o = _def_o
	var pan = null
	if o != null and U.g(o, "pan"): pan = snappedf(clampf(o.pan, -1, 1), 0.2)
	var k := key + "|" + str(pan)
	var s: AudioStreamWAV = _cache.get(k)
	if s == null:
		if _cache.size() > 400: _cache.clear()
		s = _to_stream(maker.call(), pan)
		_cache[k] = s
	var delay: float = U.g(o, "delay") if o != null and U.g(o, "delay") else 0.0
	var echo: float = U.g(o, "echo") if o != null and U.g(o, "echo") and not dry else 0.0
	if delay > 0.005:
		get_tree().create_timer(delay).timeout.connect(func(): _start(s, dry, echo))
	else: _start(s, dry, echo)

func _start(s: AudioStreamWAV, dry, echo: float) -> void:
	var p := _player()
	p.stream = s; p.bus = "Dry" if dry else "Sfx"; p.volume_db = 0; p.play()
	if echo > 0:
		var e := _player()
		e.stream = s; e.bus = "Echo"; e.volume_db = linear_to_db(echo); e.play()

# ---------- API как в игре ----------
func tone(freq: float, dur: float, type = null, vol = null, slide_to = null, dry = null, opt = null) -> void:
	if not _on or muted: return
	var ty: String = type if type else 'sine'
	var v: float = vol if vol else 0.1
	var fq := snappedf(freq, 1.0)
	var vq := snappedf(v, 0.005)
	var sl = snappedf(slide_to, 1.0) if slide_to else null
	_play("t|%s|%s|%s|%s|%s" % [fq, snappedf(dur, 0.01), ty, vq, sl], func(): return _render_tone(fq, dur, ty, maxf(vq, 0.002), sl), dry, opt)

func noise(dur: float, vol: float, freq = null, type = null, dry = null, opt = null) -> void:
	if not _on or muted: return
	var ty: String = type if type else 'lowpass'
	var f: float = freq if freq else 800.0
	var fq := snappedf(f, 50.0) if f > 1000 else snappedf(f, 10.0)
	var vq := snappedf(vol, 0.01)
	_play("n|%s|%s|%s|%s" % [snappedf(dur, 0.01), vq, fq, ty], func(): return _render_noise(dur, maxf(vq, 0.002), maxf(fq, 20.0), ty), dry, opt)

## громкость и панорама источника относительно героя
func at(x, y, range_ = null) -> Dictionary:
	if not G.player or x == null: return { "v": 1.0, "pan": 0.0, "d": 0.0 }
	var d := U.hyp(x - G.player.x, y - G.player.y)
	return { "v": pow(clampf(1 - d / (range_ if range_ else 900.0), 0, 1), 1.3), "pan": clampf((x - G.player.x) / 520, -1, 1) * 0.8, "d": d }

func _later(ms: float, f: Callable) -> void:
	get_tree().create_timer(ms / 1000.0).timeout.connect(f)

func crash(v) -> void:
	noise(0.25, clampf(v, 0.05, 0.4), 1200); tone(90, 0.2, 'sine', 0.25, 40)

## многослойный взрыв: треск ударной волны, удар, гул, раскатистый хвост с эхом и падающие обломки.
## Далёкие взрывы глуше и приходят с задержкой (скорость звука).
func explosion(x = null, y = null) -> void:
	var P := at(x, y, 2400)
	if P.v <= 0.01 or not _on: return
	var v: float = 0.35 + P.v * 0.65
	var far: float = 1 - P.v
	var o := { "pan": P.pan, "echo": 0.45 + far * 0.4, "delay": far * 0.3 }
	if P.v > 0.35: noise(0.14, 0.5 * v, 7000, 'highpass', false, o)
	tone(110, 0.9, 'sine', 0.55 * v, 24, false, o)
	tone(52, 1.7, 'sine', 0.42 * v, 19, false, o)
	noise(1.0, 0.55 * v, 1500 - far * 1000, 'lowpass', false, o)
	noise(2.6, 0.26 * v, 320, 'lowpass', false, o)
	if P.v > 0.25:
		for k in 6:
			_later(380 + k * U.rand(80, 200), func(): noise(0.05, 0.07 * v, U.rand(2200, 5200), 'bandpass', false, { "pan": clampf(P.pan + U.rand(-0.4, 0.4), -1, 1) }))

func shot() -> void:
	noise(0.09, 0.22, 3000, 'highpass'); tone(220, 0.06, 'square', 0.08, 60)
func punch() -> void:
	tone(140, 0.12, 'sine', 0.3, 60); noise(0.08, 0.12, 600)
func coin() -> void:
	tone(950, 0.07, 'sine', 0.12); _later(60, func(): tone(1450, 0.12, 'sine', 0.12))

## крик — формантный синтез, мужской или женский голос
func scream(x = null, y = null) -> void:
	if not _on or muted: return
	var P := { "v": 0.7, "pan": 0.0 } if x == null else at(x, y, 750)
	if P.v < 0.03: return
	if _clock - _scream_t < 0.12: return
	_scream_t = _clock
	var fem := randf() < 0.5
	var f0 := snappedf(U.rand(520, 760) if fem else U.rand(290, 420), 10)
	var dur := snappedf(U.rand(0.45, 0.95), 0.05)
	var vib := snappedf(U.rand(5, 8.5), 0.5)
	var forms := [[(980 if fem else 760) * snappedf(U.rand(0.9, 1.1), 0.05), 6, 1.0], [(1550 if fem else 1220) * snappedf(U.rand(0.9, 1.1), 0.05), 8, 0.7], [2900 * snappedf(U.rand(0.9, 1.1), 0.05), 10, 0.3]]
	var vq := snappedf(P.v, 0.1)
	_play("s|%s|%s|%s|%s|%s|%s" % [fem, f0, dur, vib, forms, vq], func():
		var b := _render_scream(fem, f0, dur, vib, forms)
		for i in b.size(): b[i] *= vq
		return b
	, false, { "pan": P.pan, "echo": 0.18 })

func thud() -> void:
	tone(100, 0.15, 'sine', 0.25, 50); noise(0.1, 0.15, 500)
func click() -> void:
	tone(600, 0.06, 'square', 0.08, 900)
func empty() -> void:
	tone(1400, 0.03, 'square', 0.05); _later(70, func(): tone(900, 0.03, 'square', 0.05))
func error() -> void:
	tone(180, 0.18, 'square', 0.08, 120)

func gun(t: String) -> void:
	_def_o = { "echo": 0.28 }
	gun_sw(t)
	_def_o = null

func gun_sw(t: String) -> void:
	match t:
		'pistol': shot()
		'deagle':
			noise(0.18, 0.32, 1800, 'highpass'); tone(140, 0.14, 'square', 0.14, 40)
		'shotgun':
			noise(0.26, 0.4, 1200); tone(110, 0.18, 'square', 0.14, 35)
		'smg':
			noise(0.06, 0.18, 3400, 'highpass'); tone(260, 0.04, 'square', 0.06, 90)
		'rifle':
			noise(0.1, 0.26, 2200, 'highpass'); tone(180, 0.07, 'square', 0.1, 50)
		'minigun':
			noise(0.05, 0.16, 2600, 'highpass'); tone(U.rand(150, 190), 0.04, 'sawtooth', 0.05, 70)
		'sniper':
			noise(0.35, 0.4, 1500, 'highpass'); tone(90, 0.3, 'sine', 0.3, 30); tone(1800, 0.25, 'sine', 0.03, 600)
		'flame': noise(0.18, 0.08, 700)
		'wave':
			tone(80, 0.5, 'sine', 0.35, 30); tone(900, 0.35, 'sawtooth', 0.06, 60); noise(0.4, 0.2, 400)
		'gl':
			tone(260, 0.12, 'sine', 0.2, 90); noise(0.08, 0.12, 900)
		'rocket':
			noise(0.6, 0.25, 700); tone(300, 0.5, 'sawtooth', 0.06, 900)
		'swing': noise(0.12, 0.08, 1600, 'bandpass')
		'saw':
			tone(U.rand(95, 115), 0.1, 'sawtooth', 0.07, U.rand(80, 130)); noise(0.08, 0.06, 2500, 'bandpass')
		'slash': noise(0.07, 0.1, 5000, 'highpass')
		'throw': noise(0.15, 0.07, 1200, 'bandpass')

## приглушение мира: 0 — обычный звук, 1 — глухая «вата»
func muffle(k: float) -> void:
	_muffle = k
	_sfx_gain_target = lerpf(1, 0.18, k)

## часы: «тик» и «так» — сухие, мимо фильтра
func tick(hi = null) -> void:
	noise(0.035, 0.32, 5200 if hi else 3600, 'highpass', true)
	tone(2600 if hi else 1900, 0.045, 'sine', 0.13, null, true)
	tone(1300 if hi else 950, 0.07, 'triangle', 0.05, null, true)
func slowmo() -> void:
	tone(420, 1.2, 'sine', 0.14, 45, true); noise(1.0, 0.12, 1400, 'lowpass', true)
func wasted_hit() -> void:
	tone(64, 1.6, 'sine', 0.55, 28, true)
	tone(180, 0.9, 'sawtooth', 0.14, 50, true)
	noise(1.1, 0.4, 500, 'lowpass', true)
	noise(0.15, 0.3, 6000, 'highpass', true)
func busted_hit() -> void:
	tone(64, 1.4, 'sine', 0.5, 30, true)
	noise(0.9, 0.3, 500, 'lowpass', true)
	noise(0.04, 0.45, 6000, 'highpass', true)                       # щёлк наручников
	_later(95, func(): noise(0.05, 0.4, 5000, 'highpass', true))
	tone(600, 0.38, 'square', 0.07, 1300, true)                     # «вуп» сирены
func radio() -> void:
	noise(0.25, 0.08, 3000, 'bandpass'); tone(1200, 0.08, 'square', 0.05, null, true)
	_later(130, func(): tone(1500, 0.1, 'square', 0.05, null, true))
func cop_shot(v: float) -> void:
	noise(0.08, 0.2 * v, 2600, 'highpass', false, { "echo": 0.3 }); tone(170, 0.06, 'square', 0.07 * v, 55, false, { "echo": 0.2 })
func npc_gun(x, y, kind = null) -> void:
	var P := at(x, y, 950)
	if P.v < 0.03: return
	var o := { "pan": P.pan, "echo": 0.35 + (1 - P.v) * 0.3 }
	var v: float = 0.2 + 0.8 * P.v
	if kind == 'shotgun': noise(0.24, 0.32 * v, 1200, 'lowpass', false, o)
	elif kind == 'smg': noise(0.06, 0.16 * v, 3200, 'highpass', false, o)
	elif kind == 'rifle': noise(0.1, 0.22 * v, 2200, 'highpass', false, o)
	else: noise(0.08, 0.2 * v, 2600, 'highpass', false, o)
	tone(170, 0.06, 'square', 0.07 * v, 55, false, o)
func thunder(near: float) -> void:
	var v := 0.3 + near * 0.6
	if near > 0.55: noise(0.3, 0.45 * v, 6500, 'highpass', false, { "echo": 0.6 })
	noise(3.6, 0.42 * v, 520, 'lowpass', false, { "echo": 0.4 })
	tone(44, 2.6, 'sine', 0.3 * v, 24)
	_later(450, func(): noise(2.4, 0.28 * v, 300, 'lowpass', false, { "echo": 0.5 }))
func phone() -> void:
	for k in 3:
		_later(k * 90, func():
			tone(1320, 0.07, 'square', 0.045, null, true); tone(1760, 0.07, 'square', 0.03, null, true))
func mission_start() -> void:
	var fs := [392, 523, 659]
	for i in 3:
		var f: float = fs[i]
		_later(i * 90, func(): tone(f, 0.5, 'triangle', 0.08, null, true))

## «Миссия выполнена»: музыка из концовки роликов, ровно 5 секунд; мир на это время приглушается
func mission_pass(rows = null) -> void:
	if not _on or muted: return
	var p := AudioStreamPlayer.new()
	p.stream = OutroMusic.stream(); p.bus = "Music"
	add_child(p); p.play(); p.finished.connect(p.queue_free)
	for i in int(rows if rows else 0):
		_later(630 + i * 280, func():
			if _on and not muted: OutroMusic.tick())
	_sfx_gain_target = 0.45
	_later(OutroMusic.LEN * 1000 + 120, func():
		if G.game_state != 'dying' and G.game_state != 'respawn': _sfx_gain_target = lerpf(1, 0.18, _muffle))
func mission_fail() -> void:
	var fs := [392, 330, 262, 196]
	for i in 4:
		var f: float = fs[i]
		_later(i * 170, func(): tone(f, 0.45, 'triangle', 0.09, f * 0.97, true))
func checkpoint() -> void:
	tone(880, 0.08, 'square', 0.06, null, true); _later(70, func(): tone(1320, 0.14, 'square', 0.06, null, true))
func countdown(go = null) -> void:
	tone(1760 if go else 880, 0.6 if go else 0.25, 'square', 0.07, null, true)
func alarm() -> void:
	for k in 6:
		_later(k * 95, func(): tone(820 if k % 2 else 1040, 0.09, 'square', 0.05, null, false, { "echo": 0.4 }))
func garage() -> void:
	noise(1.1, 0.16, 500, 'bandpass'); _later(1000, thud)
func hurt() -> void:
	tone(320, 0.12, 'sawtooth', 0.09, 120)
func door_whoosh() -> void:
	noise(0.45, 0.12, 2500, 'bandpass')
func chime() -> void:
	tone(659, 0.6, 'sine', 0.08, null, true); _later(380, func(): tone(523, 0.9, 'sine', 0.08, null, true))

# ---------- постоянные голоса ----------
func update(dt: float, eng: float, skid: float, sir: float) -> void:
	if not _on: return
	_eng.tg = 0.0 if muted else eng * 0.06
	_eng.tf = 55 + eng * 170
	_skid.tg = 0.0 if muted else skid * 0.05
	# сирены: на 1–2 звёздах «йелп» (две ноты), с 3 звёзд — плавный вой; высота × Доплер
	siren_t += dt
	var vs: Array = siren_set if G.game_state == 'playing' and sir > 0 and siren_set else []
	var wail := 0.5 + 0.5 * sin(siren_t * 2.3)
	var base: float = 620 + 520 * wail if G.wanted >= 3 else (950.0 if int(floor(siren_t / 0.35)) % 2 else 700.0)
	for i in 2:
		var V: Dictionary = _sirens[i]
		var S = vs[i] if i < vs.size() else null
		V.tg = S.g * 0.055 if S and not muted else 0.0
		if S:
			V.tf = base * S.dop * (1.04 if i else 1.0)
			V.tpan = S.pan
	_rain.tg = 0.0 if muted else World.weather.rainK * 0.06 + (0.01 if World.weather.kind == 'storm' else 0.0)

func _process(dt: float) -> void:
	_clock += dt
	if not _on: return
	# «вата» и громкость мира (setTargetAtTime, τ ≈ 0.12–0.15 с)
	var k := 1 - exp(-dt / 0.12)
	_muffle_cur += (_muffle - _muffle_cur) * k
	_lp.cutoff_hz = lerpf(18000, 260, _muffle_cur)
	_sfx_gain += (_sfx_gain_target - _sfx_gain) * (1 - exp(-dt / 0.15))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Sfx"), linear_to_db(maxf(_sfx_gain, 0.0001)))
	_fill()

func _fill() -> void:
	var n := _gen.get_frames_available()
	if n <= 0: return
	var buf := PackedVector2Array(); buf.resize(n)
	var ke := 1 - exp(-1.0 / (0.08 * SR))
	var ks := 1 - exp(-1.0 / (0.05 * SR))
	var kr := 1 - exp(-1.0 / (0.6 * SR))
	var kf := 1 - exp(-1.0 / (0.025 * SR))
	var kp := 1 - exp(-1.0 / (0.1 * SR))
	var eng_on: bool = _eng.g > 0.0003 or _eng.tg > 0
	var skid_on: bool = _skid.g > 0.0003 or _skid.tg > 0
	var rain_on: bool = _rain.g > 0.0003 or _rain.tg > 0
	var s0: Dictionary = _sirens[0]
	var s1: Dictionary = _sirens[1]
	var sir_on: bool = s0.g > 0.0003 or s0.tg > 0 or s1.g > 0.0003 or s1.tg > 0
	if not (eng_on or skid_on or rain_on or sir_on):
		_gen.push_buffer(buf); return
	for i in n:
		var l := 0.0
		var r := 0.0
		if eng_on:
			_eng.g += (_eng.tg - _eng.g) * ke; _eng.f += (_eng.tf - _eng.f) * ke
			_eng.ph += _eng.f / SR; _eng.ph -= floorf(_eng.ph)
			var e := _bq(_bq_eng, _eng.z, 2.0 * _eng.ph - 1.0) * _eng.g
			l += e; r += e
		if skid_on:
			_skid.g += (_skid.tg - _skid.g) * ks
			var s := _bq(_bq_skid, _skid.z, randf() * 2 - 1) * _skid.g
			l += s; r += s
		if rain_on:
			_rain.g += (_rain.tg - _rain.g) * kr
			var w := _bq(_bq_rain_l, _rain.z2, _bq(_bq_rain_h, _rain.z, randf() * 2 - 1)) * _rain.g
			l += w; r += w
		if sir_on:
			for V in _sirens:
				V.g += (V.tg - V.g) * ke; V.f += (V.tf - V.f) * kf; V.pan += (V.tpan - V.pan) * kp
				V.ph += V.f / SR; V.ph -= floorf(V.ph)
				var x: float = (_osc("triangle", V.ph) + (1.0 if V.ph < 0.5 else -1.0) * 0.18) * V.g
				var pa: float = (clampf(V.pan, -1, 1) + 1) / 2
				l += x * cos(pa * PI / 2); r += x * sin(pa * PI / 2)
		buf[i] = Vector2(l, r)
	_gen.push_buffer(buf)
