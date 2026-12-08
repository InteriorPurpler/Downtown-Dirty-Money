## Запекание звуков игры в WAV (assets/audio/sfx/*.wav).
## Весь синтез (тоны, фильтрованный шум, формантные крики, петли мотора/шин/дождя/сирены) живёт ТОЛЬКО здесь —
## в игре звуки не синтезируются, а просто проигрываются из готовых файлов.
##
## Запуск (из папки godot/):
##   godot --headless --path . -s "$PWD/tools/sfx/bake.gd"
## Потом: godot --headless --import   (и закоммитить .wav + .import + manifest.json)
extends SceneTree

const SR := 22050
const OUT := "res://assets/audio/sfx/"

var manifest := {}     # имя → { "gain": усиление при воспроизведении, "vol": громкость запекания (для сырых тонов), "base": частота }

# ---------- синтез (как Web Audio в index.html) ----------
static func _osc(type: String, ph: float) -> float:
	match type:
		"square": return 1.0 if ph < 0.5 else -1.0
		"sawtooth": return 2.0 * ph - 1.0
		"triangle": return 1.0 - 4.0 * absf(ph - 0.5)
	return sin(ph * TAU)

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

## тон: частота скользит к slide, громкость экспоненциально спадает до 0.001 (exponentialRampToValueAtTime)
static func tone_buf(freq: float, dur: float, type := "sine", vol := 0.1, slide = null) -> PackedFloat32Array:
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

## шум через биквад, частота фильтра скользит к 60 Гц, громкость спадает до 0.001
static func noise_buf(dur: float, vol: float, freq := 800.0, type := "lowpass") -> PackedFloat32Array:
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
static func scream_buf(vi: int) -> PackedFloat32Array:
	var r := RandomNumberGenerator.new(); r.seed = 7919 * (vi + 1)
	var fem := vi < 8
	var f0 := snappedf(r.randf_range(520, 760) if fem else r.randf_range(290, 420), 10)
	var dur := snappedf(r.randf_range(0.45, 0.95), 0.05)
	var vib_f := snappedf(r.randf_range(5, 8.5), 0.5)
	var forms := [[(980 if fem else 760) * r.randf_range(0.9, 1.1), 6, 1.0], [(1550 if fem else 1220) * r.randf_range(0.9, 1.1), 8, 0.7], [2900 * r.randf_range(0.9, 1.1), 10, 0.3]]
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

## тик строки карточки «Миссия выполнена»: меандр 1800 Гц, 0.03 с
static func card_tick_buf() -> PackedFloat32Array:
	var n := int(0.05 * SR)
	var b := PackedFloat32Array(); b.resize(n)
	for i in n:
		var t := float(i) / SR
		var g := 0.06 * (t / 0.001 if t < 0.001 else pow(0.0001 / 0.06, minf(1.0, (t - 0.001) / 0.03)))
		b[i] = (1.0 if fmod(t * 1800, 1.0) < 0.5 else -1.0) * g * 0.42
	return b

# ---------- сборка составных звуков ----------
## слои: ["t", start, freq, dur, type, vol, slide] | ["n", start, dur, vol, freq, type] | ["b", start, buffer]
static func mix(layers: Array) -> PackedFloat32Array:
	var bufs := []
	var total := 0
	for L in layers:
		var b: PackedFloat32Array
		match L[0]:
			"t": b = tone_buf(L[2], L[3], L[4], L[5], L[6] if L.size() > 6 else null)
			"n": b = noise_buf(L[2], L[3], L[4] if L.size() > 4 else 800.0, L[5] if L.size() > 5 else "lowpass")
			"b": b = L[2]
		var off := int(L[1] * SR)
		bufs.append([off, b])
		total = maxi(total, off + b.size())
	var out := PackedFloat32Array(); out.resize(total)
	for e in bufs:
		var off: int = e[0]
		var b: PackedFloat32Array = e[1]
		for i in b.size(): out[off + i] += b[i]
	return out

static func T(start: float, freq: float, dur: float, type := "sine", vol := 0.1, slide = null) -> Array:
	return ["t", start, freq, dur, type, vol, slide]
static func N(start: float, dur: float, vol: float, freq := 800.0, type := "lowpass") -> Array:
	return ["n", start, dur, vol, freq, type]

## записать WAV; если пик > 1 — уменьшить и запомнить компенсацию в манифесте (без клиппинга)
func save(name: String, buf: PackedFloat32Array, extra := {}, loop := false) -> void:
	var peak := 0.0
	for v in buf: peak = maxf(peak, absf(v))
	var scale := 1.0
	if peak > 0.97: scale = 0.97 / peak
	var bytes := PackedByteArray(); bytes.resize(buf.size() * 2)
	for i in buf.size():
		bytes.encode_s16(i * 2, int(clampf(buf[i] * scale, -1, 1) * 32767))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS; w.stereo = false; w.mix_rate = SR; w.data = bytes
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD; w.loop_begin = 0; w.loop_end = buf.size()
	w.save_to_wav(OUT + name + ".wav")
	var m := { "gain": snappedf(1.0 / scale, 0.0001) }
	m.merge(extra)
	manifest[name] = m

## сырые тоны/шумы, которые игра вызывает напрямую (Snd.tone / Snd.noise): ключ из параметров
static func tkey(freq: float, dur: float, type: String, slide) -> String:
	return "t_%d_%d_%s_%d" % [roundi(freq), roundi(dur * 1000), type, roundi(slide) if slide else 0]
static func nkey(dur: float, freq: float, type: String) -> String:
	return "n_%d_%d_%s" % [roundi(dur * 1000), roundi(freq), type]

func raw_tone(freq: float, dur: float, type := "sine", vol := 0.1, slide = null) -> void:
	save(tkey(freq, dur, type, slide), tone_buf(freq, dur, type, vol, slide), { "vol": vol, "base": freq })
func raw_noise(dur: float, vol: float, freq := 800.0, type := "lowpass") -> void:
	save(nkey(dur, freq, type), noise_buf(dur, vol, freq, type), { "vol": vol })

## «бесшовная» петля шума: конец плавно перетекает в начало
static func xfade(d: PackedFloat32Array) -> PackedFloat32Array:
	var n := d.size(); var m := int(SR * 0.05)
	var out := d.slice(0, n - m)
	for i in m:
		var t := float(i) / m
		out[i] = d[i] * t + d[n - m + i] * (1.0 - t)
	return out

func _init() -> void:
	seed(20261206)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var t0 := Time.get_ticks_msec()

	# --- взрывы: близко / средне / далеко (громкость и панорама — при воспроизведении) ---
	for e in [["explosion_near", 1.0], ["explosion_mid", 0.55], ["explosion_far", 0.2]]:
		var pv: float = e[1]
		var v := 0.35 + pv * 0.65
		var far := 1.0 - pv
		var L := []
		if pv > 0.35: L.append(N(0, 0.14, 0.5 * v, 7000, "highpass"))
		L.append(T(0, 110, 0.9, "sine", 0.55 * v, 24))
		L.append(T(0, 52, 1.7, "sine", 0.42 * v, 19))
		L.append(N(0, 1.0, 0.55 * v, 1500 - far * 1000, "lowpass"))
		L.append(N(0, 2.6, 0.26 * v, 320, "lowpass"))
		if pv > 0.25:   # падающие обломки
			var at := 0.38
			for k in 6:
				at += randf_range(0.08, 0.2)
				L.append(N(at, 0.05, 0.07 * v, randf_range(2200, 5200), "bandpass"))
		save(e[0], mix(L), { "v": v })

	# --- удары машин: три силы ---
	for c in [["crash_soft", 0.1], ["crash_mid", 0.22], ["crash_hard", 0.4]]:
		save(c[0], mix([N(0, 0.25, c[1], 1200), T(0, 90, 0.2, "sine", 0.25, 40)]), { "v": c[1] })

	# --- оружие игрока ---
	save("gun_pistol", mix([N(0, 0.09, 0.22, 3000, "highpass"), T(0, 220, 0.06, "square", 0.08, 60)]))
	save("gun_deagle", mix([N(0, 0.18, 0.32, 1800, "highpass"), T(0, 140, 0.14, "square", 0.14, 40)]))
	save("gun_shotgun", mix([N(0, 0.26, 0.4, 1200), T(0, 110, 0.18, "square", 0.14, 35)]))
	save("gun_smg", mix([N(0, 0.06, 0.18, 3400, "highpass"), T(0, 260, 0.04, "square", 0.06, 90)]))
	save("gun_rifle", mix([N(0, 0.1, 0.26, 2200, "highpass"), T(0, 180, 0.07, "square", 0.1, 50)]))
	save("gun_minigun", mix([N(0, 0.05, 0.16, 2600, "highpass"), T(0, 170, 0.04, "sawtooth", 0.05, 70)]))
	save("gun_sniper", mix([N(0, 0.35, 0.4, 1500, "highpass"), T(0, 90, 0.3, "sine", 0.3, 30), T(0, 1800, 0.25, "sine", 0.03, 600)]))
	save("gun_flame", mix([N(0, 0.18, 0.08, 700)]))
	save("gun_wave", mix([T(0, 80, 0.5, "sine", 0.35, 30), T(0, 900, 0.35, "sawtooth", 0.06, 60), N(0, 0.4, 0.2, 400)]))
	save("gun_gl", mix([T(0, 260, 0.12, "sine", 0.2, 90), N(0, 0.08, 0.12, 900)]))
	save("gun_rocket", mix([N(0, 0.6, 0.25, 700), T(0, 300, 0.5, "sawtooth", 0.06, 900)]))
	save("gun_swing", mix([N(0, 0.12, 0.08, 1600, "bandpass")]))
	save("gun_saw", mix([T(0, 105, 0.1, "sawtooth", 0.07, 105), N(0, 0.08, 0.06, 2500, "bandpass")]))
	save("gun_slash", mix([N(0, 0.07, 0.1, 5000, "highpass")]))
	save("gun_throw", mix([N(0, 0.15, 0.07, 1200, "bandpass")]))

	# --- выстрелы NPC (запечены на полной громкости; тише — при воспроизведении) ---
	save("npc_shotgun", mix([N(0, 0.24, 0.32, 1200, "lowpass"), T(0, 170, 0.06, "square", 0.07, 55)]))
	save("npc_smg", mix([N(0, 0.06, 0.16, 3200, "highpass"), T(0, 170, 0.06, "square", 0.07, 55)]))
	save("npc_rifle", mix([N(0, 0.1, 0.22, 2200, "highpass"), T(0, 170, 0.06, "square", 0.07, 55)]))
	save("npc_pistol", mix([N(0, 0.08, 0.2, 2600, "highpass"), T(0, 170, 0.06, "square", 0.07, 55)]))
	save("cop_shot", mix([N(0, 0.08, 0.2, 2600, "highpass"), T(0, 170, 0.06, "square", 0.07, 55)]))

	# --- гроза ---
	for th in [["thunder_near", 1.0], ["thunder_far", 0.3]]:
		var near: float = th[1]
		var v := 0.3 + near * 0.6
		var L := []
		if near > 0.55: L.append(N(0, 0.3, 0.45 * v, 6500, "highpass"))
		L.append(N(0, 3.6, 0.42 * v, 520, "lowpass"))
		L.append(T(0, 44, 2.6, "sine", 0.3 * v, 24))
		L.append(N(0.45, 2.4, 0.28 * v, 300, "lowpass"))
		save(th[0], mix(L), { "v": v })

	# --- крики: 8 женских + 8 мужских ---
	for i in 16: save("scream_%d" % i, scream_buf(i))

	# --- интерфейс, сюжет, разное ---
	save("punch", mix([T(0, 140, 0.12, "sine", 0.3, 60), N(0, 0.08, 0.12, 600)]))
	save("coin", mix([T(0, 950, 0.07, "sine", 0.12), T(0.06, 1450, 0.12, "sine", 0.12)]))
	save("thud", mix([T(0, 100, 0.15, "sine", 0.25, 50), N(0, 0.1, 0.15, 500)]))
	save("click", mix([T(0, 600, 0.06, "square", 0.08, 900)]))
	save("empty", mix([T(0, 1400, 0.03, "square", 0.05), T(0.07, 900, 0.03, "square", 0.05)]))
	save("error", mix([T(0, 180, 0.18, "square", 0.08, 120)]))
	save("hurt", mix([T(0, 320, 0.12, "sawtooth", 0.09, 120)]))
	save("door_whoosh", mix([N(0, 0.45, 0.12, 2500, "bandpass")]))
	save("chime", mix([T(0, 659, 0.6, "sine", 0.08), T(0.38, 523, 0.9, "sine", 0.08)]))
	save("checkpoint", mix([T(0, 880, 0.08, "square", 0.06), T(0.07, 1320, 0.14, "square", 0.06)]))
	save("countdown", mix([T(0, 880, 0.25, "square", 0.07)]))
	save("countdown_go", mix([T(0, 1760, 0.6, "square", 0.07)]))
	var al := []
	for k in 6: al.append(T(k * 0.095, 820 if k % 2 else 1040, 0.09, "square", 0.05))
	save("alarm", mix(al))
	save("garage", mix([N(0, 1.1, 0.16, 500, "bandpass"), T(1.0, 100, 0.15, "sine", 0.25, 50), N(1.0, 0.1, 0.15, 500)]))
	save("radio_noise", mix([N(0, 0.25, 0.08, 3000, "bandpass")]))
	save("radio_beep", mix([T(0, 1200, 0.08, "square", 0.05), T(0.13, 1500, 0.1, "square", 0.05)]))
	var ph := []
	for k in 3:
		ph.append(T(k * 0.09, 1320, 0.07, "square", 0.045)); ph.append(T(k * 0.09, 1760, 0.07, "square", 0.03))
	save("phone", mix(ph))
	var ms := []
	var fs := [392, 523, 659]
	for i in 3: ms.append(T(i * 0.09, fs[i], 0.5, "triangle", 0.08))
	save("mission_start", mix(ms))
	var mf := []
	var fs2 := [392, 330, 262, 196]
	for i in 4: mf.append(T(i * 0.17, fs2[i], 0.45, "triangle", 0.09, fs2[i] * 0.97))
	save("mission_fail", mix(mf))
	save("tick", mix([N(0, 0.035, 0.32, 3600, "highpass"), T(0, 1900, 0.045, "sine", 0.13), T(0, 950, 0.07, "triangle", 0.05)]))
	save("tick_hi", mix([N(0, 0.035, 0.32, 5200, "highpass"), T(0, 2600, 0.045, "sine", 0.13), T(0, 1300, 0.07, "triangle", 0.05)]))
	save("slowmo", mix([T(0, 420, 1.2, "sine", 0.14, 45), N(0, 1.0, 0.12, 1400, "lowpass")]))
	save("wasted_hit", mix([T(0, 64, 1.6, "sine", 0.55, 28), T(0, 180, 0.9, "sawtooth", 0.14, 50), N(0, 1.1, 0.4, 500, "lowpass"), N(0, 0.15, 0.3, 6000, "highpass")]))
	save("busted_hit", mix([T(0, 64, 1.4, "sine", 0.5, 30), N(0, 0.9, 0.3, 500, "lowpass"), N(0, 0.04, 0.45, 6000, "highpass"), N(0.095, 0.05, 0.4, 5000, "highpass"), T(0, 600, 0.38, "square", 0.07, 1300)]))
	save("card_tick", card_tick_buf())

	# --- сырые Snd.tone / Snd.noise из кода игры ---
	raw_tone(110, 0.18, "sawtooth", 0.12, 50)      # отлетела дверь
	raw_tone(160, 0.18, "sawtooth", 0.12, 50)      # отлетел капот/бампер
	raw_tone(140, 0.05, "square", 0.06, 80)        # дверь болтается
	raw_tone(220, 0.06, "square", 0.07, 120)       # стекло/фара
	raw_tone(120, 0.08, "sawtooth", 0.04)          # раскрутка (частота — pitch_scale)
	raw_tone(1800, 0.06, "square", 0.06)           # чека гранаты
	raw_tone(900, 0.05, "square", 0.05)            # писк C4
	raw_tone(300, 0.04, "square", 0.03)
	raw_tone(500, 0.15, "square", 0.1, 800)        # розыск повышен
	raw_tone(300, 0.08, "square", 0.06, 150)
	raw_tone(150, 0.08, "square", 0.12, 90)        # хлопок двери
	raw_tone(420, 0.05, "square", 0.06, 300)
	raw_tone(150, 0.06, "square", 0.08, 90)
	raw_noise(0.25, 0.2, 5000, "highpass")         # гравипушка
	raw_noise(0.7, 0.25, 900)
	raw_noise(0.4, 0.2, 2000, "highpass")          # гидрант

	# --- постоянные петли (высота — pitch_scale, громкость — volume_db) ---
	var d := PackedFloat32Array(); d.resize(SR)
	for i in SR: d[i] = 2.0 * fmod(i * 55.0 / SR, 1.0) - 1.0          # мотор: пила 55 Гц
	save("loop_engine", d, { "base": 55.0 }, true)
	var z := [0.0, 0.0, 0.0, 0.0]
	var cs := _biquad("bandpass", 900, 2)
	d = PackedFloat32Array(); d.resize(SR * 2)
	for i in d.size(): d[i] = _bq(cs, z, randf() * 2 - 1)               # визг шин
	save("loop_skid", xfade(d), {}, true)
	var z1 := [0.0, 0.0, 0.0, 0.0]; var z2 := [0.0, 0.0, 0.0, 0.0]
	var ch := _biquad("highpass", 1400, 0.7071); var cl := _biquad("lowpass", 7500, 0.7071)
	d = PackedFloat32Array(); d.resize(SR * 3)
	for i in d.size(): d[i] = _bq(cl, z2, _bq(ch, z1, randf() * 2 - 1))  # дождь
	save("loop_rain", xfade(d), {}, true)
	d = PackedFloat32Array(); d.resize(SR)
	for i in SR:
		var p := fmod(i * 700.0 / SR, 1.0)
		d[i] = (_osc("triangle", p) + (1.0 if p < 0.5 else -1.0) * 0.18) / 1.18   # сирена 700 Гц
	save("loop_siren", d, { "base": 700.0 }, true)

	var f := FileAccess.open(OUT + "manifest.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(manifest, "\t", true))
	f.close()
	print("[bake] %d звуков за %.1f с → %s" % [manifest.size(), (Time.get_ticks_msec() - t0) / 1000.0, OUT])
	quit()
