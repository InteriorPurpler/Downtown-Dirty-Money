## Snd — звук игры. Все звуки заранее записаны в WAV (assets/audio/sfx/, генератор — tools/sfx/bake.gd),
## здесь они только проигрываются: никакого синтеза во время игры.
## Громкость и высота — у плеера (volume_db, pitch_scale), панорама — шины Sfx_p-5…Sfx_p5 с AudioEffectPanner.
## Шины: Sfx (фильтр «ваты» + реверберация города) ← Echo (эхо от домов), Dry (часы, интерфейс), Music.
extends Node

const SFX := "res://assets/audio/sfx/"
var muted := false
var music_vol := 0.42
var engine_level := 0.0
var skid_level := 0.0
var siren_level := 0.0
var siren_set: Array = []
var siren_t := 0.0

var _on := false
var _s := {}                 # имя → AudioStream
var _m := {}                 # имя → { gain, vol, base, v }
var _tone_groups := {}       # "длительность|тип|скольжение" → имя (для тонов с переменной частотой)
var _missing := {}
var _pool: Array[AudioStreamPlayer] = []
var _def_o = null
var _scream_t := -1.0
var _clock := 0.0
var _muffle := 0.0
var _muffle_cur := 0.0
var _sfx_gain_target := 1.0
var _sfx_gain := 1.0
var _sfx_bus := 0
var _lp: AudioEffectLowPassFilter

# постоянные голоса: зацикленные WAV (высота — pitch_scale, громкость — volume_db)
const ENG_BASE := 55.0
const SIR_BASE := 700.0
var _p_eng: AudioStreamPlayer
var _p_skid: AudioStreamPlayer
var _p_rain: AudioStreamPlayer
var _p_sir: Array = []
var _pan_sir: Array = []
var _eng := { "g": 0.0, "tg": 0.0, "f": 55.0, "tf": 55.0 }
var _skid := { "g": 0.0, "tg": 0.0 }
var _rain := { "g": 0.0, "tg": 0.0 }
var _sirens := [
	{ "g": 0.0, "tg": 0.0, "f": 700.0, "tf": 700.0, "pan": 0.0, "tpan": 0.0 },
	{ "g": 0.0, "tg": 0.0, "f": 700.0, "tf": 700.0, "pan": 0.0, "tpan": 0.0 },
]

func init() -> void:
	if _on: return
	_on = true
	AudioServer.set_bus_volume_db(0, linear_to_db(0.5))
	_sfx_bus = _bus("Sfx", "Master")
	_lp = AudioEffectLowPassFilter.new(); _lp.cutoff_hz = 18000
	AudioServer.add_bus_effect(_sfx_bus, _lp)
	var verb := AudioEffectReverb.new(); verb.room_size = 0.55; verb.damping = 0.6; verb.wet = 0.2; verb.dry = 1.0; verb.predelay_msec = 31
	AudioServer.add_bus_effect(_sfx_bus, verb)
	var echo := _bus("Echo", "Sfx")
	var dl := AudioEffectDelay.new(); dl.dry = 0.0
	dl.tap1_active = true; dl.tap1_delay_ms = 230; dl.tap1_level_db = linear_to_db(0.55)
	dl.tap2_active = false
	dl.feedback_active = true; dl.feedback_delay_ms = 230; dl.feedback_level_db = linear_to_db(0.34); dl.feedback_lowpass = 2400
	AudioServer.add_bus_effect(echo, dl)
	_bus("Dry", "Master")
	_bus("Music", "Master")
	for k in range(-5, 6):
		if k == 0: continue
		var pb := _bus("Sfx_p%d" % k, "Sfx")
		var pn := AudioEffectPanner.new(); pn.pan = k / 5.0
		AudioServer.add_bus_effect(pb, pn)
	_load_bank()
	_init_loops()

func _bus(nm: String, send: String) -> int:
	var i := AudioServer.get_bus_index(nm)
	if i < 0:
		AudioServer.add_bus()
		i = AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, nm)
	AudioServer.set_bus_send(i, send)
	return i

func _load_bank() -> void:
	var f := FileAccess.open(SFX + "manifest.json", FileAccess.READ)
	if f == null:
		push_error("Snd: нет %smanifest.json" % SFX)
		return
	_m = JSON.parse_string(f.get_as_text())
	for nm in _m:
		var st = load(SFX + nm + ".wav")
		if st == null:
			push_error("Snd: не загрузился %s.wav" % nm)
			continue
		_s[nm] = st
		if nm.begins_with("t_"):
			var p: PackedStringArray = nm.split("_")   # t_частота_мс_тип_скольжение
			_tone_groups["%s|%s|%s" % [p[2], p[3], p[4]]] = nm

func _player() -> AudioStreamPlayer:
	for p in _pool:
		if not p.playing: return p
	var p := AudioStreamPlayer.new()
	add_child(p)
	if _pool.size() < 48: _pool.append(p)
	else: p.finished.connect(p.queue_free)
	return p

## Проиграть звук из банка. vol — линейная громкость (1 = как записан), pan −1…1, echo — доля эха.
func play(nm: String, vol := 1.0, pan := 0.0, echo := 0.0, dry := false, delay := 0.0, pitch := 1.0) -> void:
	if not _on or muted or vol <= 0.002: return
	var st: AudioStream = _s.get(nm)
	if st == null:
		if not _missing.has(nm):
			_missing[nm] = true
			push_error("Snd: нет звука «%s» в банке (tools/sfx/bake.gd)" % nm)
		return
	var g: float = vol * float(_m[nm].get("gain", 1.0))
	if delay > 0.005:
		get_tree().create_timer(delay).timeout.connect(func(): _start(st, g, pan, echo, dry, pitch))
	else:
		_start(st, g, pan, echo, dry, pitch)

func _start(st: AudioStream, g: float, pan: float, echo: float, dry: bool, pitch: float) -> void:
	var p := _player()
	var k := clampi(roundi(pan * 5.0), -5, 5)
	p.stream = st
	p.bus = "Dry" if dry else ("Sfx" if k == 0 else "Sfx_p%d" % k)
	p.volume_db = linear_to_db(g)
	p.pitch_scale = pitch
	p.play()
	if echo > 0.0 and not dry:
		var e := _player()
		e.stream = st; e.bus = "Echo"; e.volume_db = linear_to_db(g * echo); e.pitch_scale = pitch
		e.play()

static func _o(o, key: String, def = 0.0):
	if o == null: return def
	var v = o.get(key) if o is Dictionary else U.g(o, key)
	return def if v == null else v

# ---------- сырые тоны / шумы (вызовы Snd.tone / Snd.noise из кода игры) ----------
func tone(freq: float, dur: float, type = null, vol = null, slide_to = null, dry = null, opt = null) -> void:
	if not _on or muted: return
	var ty: String = type if type else "sine"
	var v: float = vol if vol else 0.1
	var o = opt if opt != null else (null if dry else _def_o)
	var nm := "t_%d_%d_%s_%d" % [roundi(freq), roundi(dur * 1000), ty, roundi(slide_to) if slide_to else 0]
	var pitch := 1.0
	if not _s.has(nm):
		# та же форма звука, другая высота — pitch_scale
		var alt = _tone_groups.get("%d|%s|%d" % [roundi(dur * 1000), ty, roundi(slide_to) if slide_to else 0])
		if alt != null:
			pitch = clampf(freq / float(_m[alt].get("base", freq)), 0.25, 4.0)
			nm = alt
	var bv: float = float(_m[nm].get("vol", v)) if _m.has(nm) else v
	play(nm, v / bv, _o(o, "pan"), _o(o, "echo"), dry == true, _o(o, "delay"), pitch)

func noise(dur: float, vol: float, freq = null, type = null, dry = null, opt = null) -> void:
	if not _on or muted: return
	var ty: String = type if type else "lowpass"
	var f: float = freq if freq else 800.0
	var o = opt if opt != null else (null if dry else _def_o)
	var nm := "n_%d_%d_%s" % [roundi(dur * 1000), roundi(f), ty]
	var bv: float = float(_m[nm].get("vol", vol)) if _m.has(nm) else vol
	play(nm, vol / bv, _o(o, "pan"), _o(o, "echo"), dry == true, _o(o, "delay"))

## громкость и панорама источника относительно героя
func at(x, y, range_ = null) -> Dictionary:
	if not G.player or x == null: return { "v": 1.0, "pan": 0.0, "d": 0.0 }
	var d := U.hyp(x - G.player.x, y - G.player.y)
	return { "v": pow(clampf(1 - d / (range_ if range_ else 900.0), 0, 1), 1.3), "pan": clampf((x - G.player.x) / 520, -1, 1) * 0.8, "d": d }

func _later(ms: float, f: Callable) -> void:
	get_tree().create_timer(ms / 1000.0).timeout.connect(f)

# ---------- звуки игры ----------
func crash(v) -> void:
	var x := clampf(float(v), 0.05, 0.4)
	var nm := "crash_soft" if x < 0.16 else ("crash_mid" if x < 0.31 else "crash_hard")
	var vb: float = float(_m.get(nm, {}).get("v", x))
	play(nm, sqrt(x / vb))

## многослойный взрыв (записан целиком): далёкие глуше и приходят с задержкой (скорость звука)
func explosion(x = null, y = null) -> void:
	var P := at(x, y, 2400)
	if P.v <= 0.01: return
	var v: float = 0.35 + P.v * 0.65
	var far: float = 1 - P.v
	var nm := "explosion_near" if P.v > 0.7 else ("explosion_mid" if P.v > 0.35 else "explosion_far")
	var bv: float = float(_m.get(nm, {}).get("v", v))
	play(nm, v / bv, P.pan, 0.45 + far * 0.4, false, far * 0.3)

func shot() -> void:
	play("gun_pistol", 1.0, 0.0, _o(_def_o, "echo"))
func punch() -> void: play("punch")
func coin() -> void: play("coin")

## крик — один из 16 записанных голосов (8 женских, 8 мужских)
func scream(x = null, y = null) -> void:
	if not _on or muted: return
	var P := { "v": 0.7, "pan": 0.0 } if x == null else at(x, y, 750)
	if P.v < 0.03: return
	if _clock - _scream_t < 0.12: return
	_scream_t = _clock
	play("scream_%d" % (randi() % 16), P.v, P.pan, 0.18)

func thud() -> void: play("thud")
func click() -> void: play("click")
func empty() -> void: play("empty")
func error() -> void: play("error")

func gun(t: String) -> void:
	_def_o = { "echo": 0.28 }
	gun_sw(t)
	_def_o = null

func gun_sw(t: String) -> void:
	var echo: float = _o(_def_o, "echo")
	match t:
		"minigun": play("gun_minigun", 1.0, 0.0, echo, false, 0.0, randf_range(150, 190) / 170.0)
		"saw": play("gun_saw", 1.0, 0.0, echo, false, 0.0, randf_range(95, 115) / 105.0)
		_: play("gun_" + t, 1.0, 0.0, echo)

## приглушение мира: 0 — обычный звук, 1 — глухая «вата»
func muffle(k: float) -> void:
	_muffle = k
	_sfx_gain_target = lerpf(1, 0.18, k)

## часы: «тик» и «так» — сухие, мимо фильтра
func tick(hi = null) -> void: play("tick_hi" if hi else "tick", 1.0, 0.0, 0.0, true)
func slowmo() -> void: play("slowmo", 1.0, 0.0, 0.0, true)
func wasted_hit() -> void: play("wasted_hit", 1.0, 0.0, 0.0, true)
func busted_hit() -> void: play("busted_hit", 1.0, 0.0, 0.0, true)
func radio() -> void:
	play("radio_noise"); play("radio_beep", 1.0, 0.0, 0.0, true)
func cop_shot(v: float) -> void:
	play("cop_shot", v, 0.0, 0.3)
func npc_gun(x, y, kind = null) -> void:
	var P := at(x, y, 950)
	if P.v < 0.03: return
	var nm: String = "npc_" + (kind if kind in ["shotgun", "smg", "rifle"] else "pistol")
	play(nm, 0.2 + 0.8 * P.v, P.pan, 0.35 + (1 - P.v) * 0.3)
func thunder(near: float) -> void:
	var v := 0.3 + near * 0.6
	var nm := "thunder_near" if near > 0.55 else "thunder_far"
	play(nm, v / float(_m.get(nm, {}).get("v", v)), 0.0, 0.45)
func phone() -> void: play("phone", 1.0, 0.0, 0.0, true)
func mission_start() -> void: play("mission_start", 1.0, 0.0, 0.0, true)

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
func mission_fail() -> void: play("mission_fail", 1.0, 0.0, 0.0, true)
func checkpoint() -> void: play("checkpoint", 1.0, 0.0, 0.0, true)
func countdown(go = null) -> void: play("countdown_go" if go else "countdown", 1.0, 0.0, 0.0, true)
func alarm() -> void: play("alarm", 1.0, 0.0, 0.4)
func garage() -> void: play("garage")
func hurt() -> void: play("hurt")
func door_whoosh() -> void: play("door_whoosh")
func chime() -> void: play("chime", 1.0, 0.0, 0.0, true)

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
	# «вата» и громкость мира (setTargetAtTime, τ ≈ 0.12–0.15 с) — только пока меняются
	if absf(_muffle - _muffle_cur) > 0.0005:
		_muffle_cur += (_muffle - _muffle_cur) * (1 - exp(-dt / 0.12))
		_lp.cutoff_hz = lerpf(18000, 260, _muffle_cur)
	if absf(_sfx_gain_target - _sfx_gain) > 0.0005:
		_sfx_gain += (_sfx_gain_target - _sfx_gain) * (1 - exp(-dt / 0.15))
		AudioServer.set_bus_volume_db(_sfx_bus, linear_to_db(maxf(_sfx_gain, 0.0001)))
	_voices(dt)

func _loop_player(nm: String, bus: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	var st = _s.get(nm)
	if st is AudioStreamWAV and st.loop_mode == AudioStreamWAV.LOOP_DISABLED:
		st.loop_mode = AudioStreamWAV.LOOP_FORWARD; st.loop_begin = 0; st.loop_end = int(st.get_length() * st.mix_rate)
	p.stream = st; p.bus = bus; p.volume_db = -80.0
	add_child(p)
	if st: p.play(); p.stream_paused = true
	return p

func _init_loops() -> void:
	# мотор: пила 55 Гц → ФНЧ 420 Гц на своей шине, как биквад в оригинале
	var eng_bus := _bus("Engine", "Sfx")
	var elp := AudioEffectLowPassFilter.new(); elp.cutoff_hz = 420; elp.resonance = 0.5
	AudioServer.add_bus_effect(eng_bus, elp)
	_p_eng = _loop_player("loop_engine", "Engine")
	_p_skid = _loop_player("loop_skid", "Sfx")
	_p_rain = _loop_player("loop_rain", "Sfx")
	for k in 2:
		var b := _bus("Siren%d" % k, "Sfx")
		var pn := AudioEffectPanner.new()
		AudioServer.add_bus_effect(b, pn)
		_pan_sir.append(pn)
		_p_sir.append(_loop_player("loop_siren", "Siren%d" % k))

func _set_voice(p: AudioStreamPlayer, g: float, nm: String) -> void:
	var on := g > 0.0003
	if p.stream_paused == on: p.stream_paused = not on
	if on: p.volume_db = linear_to_db(g * float(_m.get(nm, {}).get("gain", 1.0)))

func _voices(dt: float) -> void:
	var ke := 1 - exp(-dt / 0.08)
	_eng.g += (_eng.tg - _eng.g) * ke; _eng.f += (_eng.tf - _eng.f) * ke
	_set_voice(_p_eng, _eng.g, "loop_engine")
	_p_eng.pitch_scale = clampf(_eng.f / ENG_BASE, 0.05, 16.0)
	_skid.g += (_skid.tg - _skid.g) * (1 - exp(-dt / 0.05))
	_set_voice(_p_skid, _skid.g, "loop_skid")
	_rain.g += (_rain.tg - _rain.g) * (1 - exp(-dt / 0.6))
	_set_voice(_p_rain, _rain.g, "loop_rain")
	var kf := 1 - exp(-dt / 0.025)
	var kp := 1 - exp(-dt / 0.1)
	for k in 2:
		var V: Dictionary = _sirens[k]
		V.g += (V.tg - V.g) * ke; V.f += (V.tf - V.f) * kf; V.pan += (V.tpan - V.pan) * kp
		var pan := clampf(V.pan, -1.0, 1.0)
		var pa := (pan + 1.0) / 2.0
		# равномощная панорама оригинала: в центре по 0.707 на канал, по краям 1
		_set_voice(_p_sir[k], V.g * 1.18 * maxf(cos(pa * PI / 2), sin(pa * PI / 2)), "loop_siren")
		_p_sir[k].pitch_scale = clampf(V.f / SIR_BASE, 0.05, 16.0)
		_pan_sir[k].pan = pan
