## World — живой город: время суток, погода, свет фар и фонарей, сирены, обновление машин.
extends Node

# =====================================================================
# ================= v0.2: ЖИВОЙ МИР — ВРЕМЯ СУТОК, ПОГОДА, СВЕТ =========
# =====================================================================
# Сутки длятся 12 минут: 1 реальная секунда = 2 игровые минуты.
# Ночь: экран темнеет, светят фонари, фары, мигалки, огонь, вывески.
# Погода: ясно → дождь → гроза; в дождь асфальт мокрый, машины скользят, у прохожих зонты.
const DAY_SPEED = 2  # игровых минут в реальную секунду
var clock_min = 17 * 60
var weather = { "kind": "clear", "t": 70, "rainK": 0, "target": 0, "flash": 0, "boltT": 12, "wind": 0.35 }
var rain_drops = []
var splashes = []

func update_cars(dt):
	for c in G.cars:
		if U.nn(c.hitCd) > 0:
			c.hitCd -= dt
		if c.dmg:
			Damage.update_car_damage(c, dt)
		if not c.doorHold and c.door > 0:
			var was = c.door
			c.door = max(0, c.door - dt * 5)
			if was > 0.3 and c.door <= 0.3:
				Snd.tone(150, 0.06, "square", 0.08, 90)
		if c.driver == G.player:
			continue
		if c.ai == "cop":
			Police.update_cop(c, dt)
		elif c.ai == "traffic":
			Traffic.update_traffic(c, dt)
		elif c.ai == "racer":
			Story.update_racer(c, dt)
		elif U.hyp(c.vx, c.vy) > 2:
			var fr = 7 if c.stopping else 3
			c.vx *= exp(-fr * dt)
			c.vy *= exp(-fr * dt)
			c.x += c.vx * dt
			c.y += c.vy * dt
			c.speed = U.hyp(c.vx, c.vy)
			Phys.collide_car_buildings(c)
			Phys.collide_car_props(c)
	Phys.collide_cars()
	Phys.collide_car_peds()
	for i in range(len(G.cars) - 1, -1, -1):
		var c = G.cars[i]
		if c.remove or c.ai == "traffic" and U.dist2(c.x, c.y, G.player.x, G.player.y) > 1250 * 1250:
			G.cars.remove_at(i)
	var tc = len(G.cars.filter(func(c): return c.ai == "traffic"))
	if tc < 9 and randf() < dt * 2:
		Traffic.spawn_traffic(false)

func update_hydrants(dt):
	for i in range(len(G.hydrants) - 1, -1, -1):
		var h = G.hydrants[i]
		h.t -= dt
		if h.t <= 0:
			G.hydrants.remove_at(i)
			continue
		if randf() < dt * 30:
			Fx.spawn_particles(h.x, h.y - 4, 1, { "type": "water", "color": "#74b9ff", "spMin": 20, "spMax": 60, "lifeMin": 0.3, "lifeMax": 0.7, "sMin": 2, "sMax": 4, "grav": 600, "vy": -80 })

func clock_str():
	var m = U.jmod(floor(clock_min), 1440)
	return U.cat(U.pad_start(U.cat(floor(m / 60.0)), 2, "0"), ":", U.pad_start(U.cat(U.jmod(m, 60)), 2, "0"))

# 0 — день, 1 — глубокая ночь
func night_k():
	var h = U.jmod(clock_min, 1440) / 60.0
	if h >= 7 and h < 18:
		return 0
	if h >= 18 and h < 21:
		return U.ease_io((h - 18) / 3.0)
	if h >= 21 or h < 4.5:
		return 1
	return 1 - U.ease_io((h - 4.5) / 2.5)

# закат (оранжевый) и рассвет (розовый)
func dusk_k():
	var h = U.jmod(clock_min, 1440) / 60.0
	return sin((h - 16.5) / 4.0 * PI) if h >= 16.5 and h < 20.5 else 0

func dawn_k():
	var h = U.jmod(clock_min, 1440) / 60.0
	return sin((h - 4.5) / 3.5 * PI) if h >= 4.5 and h < 8 else 0

func update_living_world(dt):
	clock_min = U.jmod(clock_min + dt * DAY_SPEED, 1440)
	# погода: смена состояний
	var W = weather
	W.t -= dt
	if W.t <= 0:
		var r = randf()
		W.kind = ("clear" if r < 0.75 else "rain") if W.kind != "clear" else "clear" if r < 0.55 else "rain" if r < 0.85 else "storm"
		W.t = U.rand(110, 220) if W.kind == "clear" else U.rand(70, 140)
		W.wind = U.rand(0.15, 0.6) * (-1 if randf() < 0.5 else 1)
		if W.kind != "clear" and G.game_state == "playing":
			Hud.toast("Надвигается гроза" if W.kind == "storm" else "Начинается дождь")
	W.target = 0 if W.kind == "clear" else 0.7 if W.kind == "rain" else 1
	W.rainK += clamp(W.target - W.rainK, -dt * 0.06, dt * 0.06)
	W.flash = max(0, W.flash - dt * 2.4)
	if W.kind == "storm" and W.rainK > 0.6:
		W.boltT -= dt
		if W.boltT <= 0:
			W.boltT = U.rand(7, 18)
			W.flash = 1
			var near = randf()
			U.later(250 + (1 - near) * 2200, func(): Snd.thunder(near))
	# брызги от капель — в мировых координатах, только в поле зрения
	if W.rainK > 0.05:
		var n = floor(W.rainK * 70 * dt + randf())
		var hw = G.view_w / 2.0 / float(G.cam.zoom)
		var hh = G.view_h / 2.0 / float(G.cam.zoom)
		var cx = G.cam.x + G.view_w / 2.0
		var cy = G.cam.y + G.view_h / 2.0
		for i in range(n):
			splashes.append({ "x": cx + U.rand(-hw, hw), "y": cy + U.rand(-hh, hh), "t": 0 })
	for i in range(len(splashes) - 1, -1, -1):
		splashes[i].t += dt
		if splashes[i].t > 0.35:
			splashes.remove_at(i)
	if len(splashes) > 260:
		U.splice(splashes, 0, len(splashes) - 260)

# мокрый асфальт и брызги (мировые координаты, под машинами)
func draw_weather_ground():
	var k = weather.rainK
	if k < 0.02:
		return
	var hw = G.view_w / 2.0 / float(G.cam.zoom) + 40
	var hh = G.view_h / 2.0 / float(G.cam.zoom) + 40
	var cx = G.cam.x + G.view_w / 2.0
	var cy = G.cam.y + G.view_h / 2.0
	G.ctx.fill_style = U.cat("rgba(20,32,52,", 0.2 * k, ")")
	G.ctx.fill_rect(cx - hw, cy - hh, hw * 2, hh * 2)
	G.ctx.stroke_style = U.cat("rgba(200,220,255,", 0.5 * k, ")")
	G.ctx.line_width = 0.8
	for s in splashes:
		var r = 1 + s.t * 14
		G.ctx.global_alpha = 1 - s.t / 0.35
		G.ctx.begin_path()
		G.ctx.ellipse(s.x, s.y, r, r * 0.6, 0, 0, TAU)
		G.ctx.stroke()
	G.ctx.global_alpha = 1

# зонты у прохожих
func draw_umbrella(p):
	G.ctx.save()
	G.ctx.translate(p.x + cos(p.angle) * 2, p.y + sin(p.angle) * 2)
	G.ctx.rotate(p.angle + G.time * 0.3 * (1 if p.speed > 50 else -1))
	G.ctx.fill_style = "rgba(0,0,0,0.22)"
	G.ctx.begin_path()
	G.ctx.arc(4, 5, 16, 0, TAU)
	G.ctx.fill()
	G.ctx.fill_style = p.umbrella
	G.ctx.begin_path()
	G.ctx.arc(0, 0, 16, 0, TAU)
	G.ctx.fill()
	G.ctx.fill_style = "rgba(255,255,255,0.14)"
	for i in range(0, 8, 2):
		G.ctx.begin_path()
		G.ctx.move_to(0, 0)
		G.ctx.arc(0, 0, 16, i * TAU / 8.0, (i + 1) * TAU / 8.0)
		G.ctx.close_path()
		G.ctx.fill()
	G.ctx.stroke_style = "rgba(0,0,0,0.3)"
	G.ctx.line_width = 0.8
	for i in range(8):
		G.ctx.begin_path()
		G.ctx.move_to(0, 0)
		G.ctx.line_to(cos(i * TAU / 8.0) * 16, sin(i * TAU / 8.0) * 16)
		G.ctx.stroke()
	G.ctx.fill_style = "#ddd"
	G.ctx.begin_path()
	G.ctx.arc(0, 0, 1.6, 0, TAU)
	G.ctx.fill()
	G.ctx.restore()

# дождь поверх всего (экранные координаты) и вспышки молний
func draw_rain_screen():
	var k = weather.rainK
	if k > 0.02:
		var want = floor(380 * k)
		while len(rain_drops) < want:
			rain_drops.append({ "x": U.rand(-80, G.view_w + 80), "y": U.rand(-G.view_h, G.view_h), "l": U.rand(10, 22), "v": U.rand(900, 1300) })
		if len(rain_drops) > want:
			rain_drops.resize(want)
		var wx = weather.wind
		var dt = 1 / 60.0
		G.ctx.stroke_style = U.cat("rgba(190,210,240,", 0.18 + 0.22 * k, ")")
		G.ctx.line_width = 1
		G.ctx.begin_path()
		for d in rain_drops:
			if G.game_state == "playing" or G.game_state == "menu" or G.game_state == "dialog":
				d.y += d.v * dt
				d.x += d.v * wx * dt
			if d.y > G.view_h + 20 or d.x < -100 or d.x > G.view_w + 100:
				d.y = U.rand(-60, -10)
				d.x = U.rand(-80, G.view_w + 80)
			G.ctx.move_to(d.x, d.y)
			G.ctx.line_to(d.x - d.l * wx, d.y - d.l)
		G.ctx.stroke()
	else:
		rain_drops.clear()
	if weather.flash > 0:
		G.ctx.fill_style = U.cat("rgba(225,235,255,", weather.flash * 0.55, ")")
		G.ctx.fill_rect(0, 0, G.view_w, G.view_h)

# ---------- Свет ----------
func cam_apply(g):
	g.translate(G.view_w / 2.0 + U.gor(G.cam, "shx", 0), G.view_h / 2.0 + U.gor(G.cam, "shy", 0))
	if U.g(G.cam, "rot"):
		g.rotate(G.cam.rot)
	g.scale(G.cam.zoom, G.cam.zoom)
	g.translate(-(G.cam.x + G.view_w / 2.0), -(G.cam.y + G.view_h / 2.0))

func in_view(x, y, m):
	var hw = G.view_w / 2.0 / float(G.cam.zoom) + (m if m else 0)
	var hh = G.view_h / 2.0 / float(G.cam.zoom) + (m if m else 0)
	return abs(x - G.cam.x - G.view_w / 2.0) < hw and abs(y - G.cam.y - G.view_h / 2.0) < hh

# список источников света: { x, y, r, a — сила «просвета», col — цвет свечения, glow — сила свечения, cone }
func collect_lights():
	var L = []
	var nk = night_k()
	var wet = 1 + weather.rainK * 0.25
	for p in G.props:
		if not p.alive or not in_view(p.x, p.y, 140):
			continue
		if p.type == "lamp":
			L.append({ "x": p.x, "y": p.y, "r": 96 * wet, "a": 0.92, "col": "255,206,130", "glow": 0.22, "cone": null })
		elif p.type == "tlight":
			L.append({ "x": p.x, "y": p.y, "r": 34, "a": 0.6, "col": null, "glow": null, "cone": null })
		elif p.type == "pump":
			L.append({ "x": p.x, "y": p.y, "r": 60, "a": 0.7, "col": "220,240,255", "glow": 0.1, "cone": null })
	for c in G.cars:
		if c.wrecked or not in_view(c.x, c.y, 220):
			continue
		var driven = U.orv(c.driver == G.player or c.ai == "traffic" or c.ai == "cop" or c.ai == "racer", c.occupant and U.hyp(c.vx, c.vy) > 5)
		if driven:
			var D = c.dmg.dent if c.dmg else null
			for sd in [-1, 1]:
				if D and U.at(D, 0 if sd < 0 else 4) > 3:
					continue  # фара разбита
				var f = Phys.car_local(c, c.len / 2.0, sd * c.wid * 0.3)
				L.append({ "x": f.x, "y": f.y, "r": 175, "a": 0.85, "col": "255,245,200", "glow": 0.07, "cone": { "ang": c.angle + sd * 0.06, "spread": 0.36 } })
			var b = Phys.car_local(c, -c.len / 2.0, 0)
			L.append({ "x": b.x, "y": b.y, "r": 40 if c.brakeLight else 26, "a": 0.55, "col": "255,30,30", "glow": 0.4 if c.brakeLight else 0.22, "cone": null })
		if c.type == "police" and (c.ai == "cop" or c.driver == G.player) or c.ambulance:
			var ph = U.jmod(floor(G.time * 5 + (c.lightPhase if c.lightPhase else 0)), 2)
			L.append({ "x": c.x, "y": c.y, "r": 105, "a": 0.7, "col": "60,120,255" if ph else "255,40,40", "glow": 0.42, "cone": null })
	for f in G.fires:
		if in_view(f.x, f.y, 100):
			L.append({ "x": f.x, "y": f.y, "r": (U.g(f, "r") if U.g(f, "r") else 30) * 3, "a": 0.85, "col": "255,140,50", "glow": 0.35 * clamp(f.t / float(max(U.gor(f, "max", 1), 0.01)), 0.3, 1), "cone": null })
	var pc = 0
	for p in G.particles:
		if pc > 50:
			break
		if (p.type == "fire" or p.type == "flash") and in_view(p.x, p.y, 60):
			pc += 1
			L.append({ "x": p.x, "y": p.y, "r": p.size * (9 if p.type == "flash" else 5), "a": 0.8 * (1 - p.life / float(p.maxLife)), "col": "255,230,160" if p.type == "flash" else "255,130,40", "glow": 0.25 * (1 - p.life / float(p.maxLife)), "cone": null })
		elif p.type == "ring":
			pc += 1
			L.append({ "x": p.x, "y": p.y, "r": U.gor(p, "maxR", 120) * 1.4, "a": 0.9 * (1 - p.life / float(p.maxLife)), "col": "255,160,60", "glow": 0.5 * (1 - p.life / float(p.maxLife)), "cone": null })
	for f in G.flames:
		if in_view(f.x, f.y, 40):
			L.append({ "x": f.x, "y": f.y, "r": 40, "a": 0.5, "col": "255,150,40", "glow": 0.12, "cone": null })
	for m in G.pickups:
		if not Cam.on_screen(m.x, m.y, 40): continue
		if in_view(m.x, m.y, 20):
			L.append({ "x": m.x, "y": m.y, "r": 22, "a": 0.5, "col": "120,255,120", "glow": 0.25, "cone": null })
	# вывески особых зданий
	if G.shop:
		L.append({ "x": G.shop.doorX, "y": G.shop.y + 40, "r": 120, "a": 0.6, "col": "255,60,60", "glow": 0.3 * nk, "cone": null })
	if G.hospital:
		L.append({ "x": G.hospital.doorX, "y": G.hospital.doorY - 18, "r": 110, "a": 0.65, "col": "255,80,80", "glow": 0.22, "cone": null })
	if G.station:
		L.append({ "x": G.station.doorX, "y": G.station.doorY + 18, "r": 110, "a": 0.65, "col": "70,140,255", "glow": 0.25, "cone": null })
	if U.js_typeof(G.garage) != "undefined" and G.garage:
		L.append({ "x": G.garage.doorX, "y": G.garage.doorY + 16, "r": 130, "a": 0.7, "col": "255,160,50", "glow": 0.28, "cone": null })
	if U.js_typeof(G.bank) != "undefined" and G.bank:
		L.append({ "x": G.bank.doorX, "y": G.bank.doorY + 16, "r": 120, "a": 0.65, "col": "255,215,120", "glow": 0.25, "cone": null })
	if U.js_typeof(MissionDraw.mission_lights) == "function":
		MissionDraw.mission_lights(L)
	# вокруг героя немного видно всегда
	L.append({ "x": G.player.x, "y": G.player.y, "r": 95, "a": 0.4, "col": null, "glow": null, "cone": null })
	return L

func punch_light(g, l, alpha_mul):
	var a = l.a * alpha_mul
	if U.g(l, "cone"):
		g.save()
		g.translate(l.x, l.y)
		g.rotate(l.cone.ang)
		var gr = g.create_radial_gradient(0, 0, 3, 0, 0, l.r)
		gr.add_color_stop(0, U.cat("rgba(0,0,0,", a, ")"))
		gr.add_color_stop(0.55, U.cat("rgba(0,0,0,", a * 0.55, ")"))
		gr.add_color_stop(1, "rgba(0,0,0,0)")
		g.fill_style = gr
		g.begin_path()
		g.move_to(0, -3)
		g.line_to(l.r, -l.r * l.cone.spread)
		g.quadratic_curve_to(l.r * 1.12, 0, l.r, l.r * l.cone.spread)
		g.line_to(0, 3)
		g.close_path()
		g.fill()
		g.restore()
	else:
		var gr = g.create_radial_gradient(l.x, l.y, 0, l.x, l.y, l.r)
		gr.add_color_stop(0, U.cat("rgba(0,0,0,", a, ")"))
		gr.add_color_stop(0.5, U.cat("rgba(0,0,0,", a * 0.6, ")"))
		gr.add_color_stop(1, "rgba(0,0,0,0)")
		g.fill_style = gr
		g.fill_rect(l.x - l.r, l.y - l.r, l.r * 2, l.r * 2)

func glow_light(l, k):
	if not U.g(l, "col") or not U.g(l, "glow"):
		return
	var a = l.glow * k
	if a < 0.01:
		return
	if U.g(l, "cone"):
		G.ctx.save()
		G.ctx.translate(l.x, l.y)
		G.ctx.rotate(l.cone.ang)
		var gr = G.ctx.create_radial_gradient(0, 0, 2, 0, 0, l.r)
		gr.add_color_stop(0, U.cat("rgba(", l.col, ",", a, ")"))
		gr.add_color_stop(1, U.cat("rgba(", l.col, ",0)"))
		G.ctx.fill_style = gr
		G.ctx.begin_path()
		G.ctx.move_to(0, -3)
		G.ctx.line_to(l.r, -l.r * l.cone.spread)
		G.ctx.quadratic_curve_to(l.r * 1.12, 0, l.r, l.r * l.cone.spread)
		G.ctx.line_to(0, 3)
		G.ctx.close_path()
		G.ctx.fill()
		G.ctx.restore()
	else:
		var r = l.r * 0.75
		var gr = G.ctx.create_radial_gradient(l.x, l.y, 0, l.x, l.y, r)
		gr.add_color_stop(0, U.cat("rgba(", l.col, ",", a, ")"))
		gr.add_color_stop(1, U.cat("rgba(", l.col, ",0)"))
		G.ctx.fill_style = gr
		G.ctx.fill_rect(l.x - r, l.y - r, r * 2, r * 2)

# темнота с «дырками» от источников света + цветное свечение + оттенок заката/рассвета
func draw_lighting():
	var nk = night_k()
	var dk = min(0.9, nk * 0.84 + weather.rainK * 0.16 * (1 - nk) + weather.rainK * 0.05)
	var du = dusk_k()
	var da = dawn_k()
	if du > 0.01:
		G.ctx.fill_style = U.cat("rgba(255,120,40,", 0.13 * du, ")")
		G.ctx.fill_rect(0, 0, G.view_w, G.view_h)
	if da > 0.01:
		G.ctx.fill_style = U.cat("rgba(255,150,180,", 0.09 * da, ")")
		G.ctx.fill_rect(0, 0, G.view_w, G.view_h)
	if dk < 0.02:
		return
	var W = ceil(G.view_w * G.dpr)
	var H = ceil(G.view_h * G.dpr)
	light_layer_begin(W, H)
	var g = light_ctx
	var lights = collect_lights()
	g.set_transform(G.dpr, 0, 0, G.dpr, 0, 0)
	g.composite = "source-over"
	g.clear_rect(0, 0, G.view_w, G.view_h)
	g.fill_style = U.cat("rgba(6,10,30,", dk, ")")
	g.fill_rect(0, 0, G.view_w, G.view_h)
	g.composite = "destination-out"
	g.save()
	cam_apply(g)
	var light_k = clamp(nk * 1.3, 0.35, 1)  # днём в грозу светят только фары и огонь
	for l in lights:
		punch_light(g, l, clamp(nk * 1.4, 0, 1) if l.col == "255,206,130" else light_k)
	g.restore()
	g.composite = "source-over"
	draw_light_layer()
	# цветное свечение — аддитивно
	G.ctx.save()
	cam_apply(G.ctx)
	G.ctx.composite = "lighter"
	for l in lights:
		glow_light(l, nk if l.col == "255,206,130" else dk / 0.84)
	G.ctx.restore()

# часы и погода в HUD (под звёздами розыска)
func draw_clock_hud():
	var x = G.view_w - 14 - 108
	var y = 52
	G.ctx.fill_style = "rgba(0,0,0,0.35)"
	G.ctx.rr(x, y, 108, 26, 8)
	G.ctx.fill()
	var nk = night_k()
	G.ctx.save()
	G.ctx.translate(x + 15, y + 13)
	if weather.rainK > 0.3:
		G.ctx.fill_style = "#b0bec5"
		G.ctx.begin_path()
		G.ctx.arc(-3, -1, 5, 0, TAU)
		G.ctx.arc(3, -2, 6, 0, TAU)
		G.ctx.arc(7, 1, 4, 0, TAU)
		G.ctx.fill()
		G.ctx.stroke_style = "#64b5f6"
		G.ctx.line_width = 1.5
		G.ctx.begin_path()
		for i in range(int(-1), 2):
			G.ctx.move_to(i * 4 + 1, 5)
			G.ctx.line_to(i * 4 - 1, 9)
		G.ctx.stroke()
		if weather.kind == "storm":
			G.ctx.fill_style = "#ffd54f"
			G.ctx.begin_path()
			G.ctx.move_to(2, 2)
			G.ctx.line_to(-2, 8)
			G.ctx.line_to(1, 8)
			G.ctx.line_to(-1, 12)
			G.ctx.line_to(4, 6)
			G.ctx.line_to(1, 6)
			G.ctx.close_path()
			G.ctx.fill()
	elif nk > 0.5:
		G.ctx.fill_style = "#fff3c4"
		G.ctx.begin_path()
		G.ctx.arc(0, 0, 7, 0, TAU)
		G.ctx.fill()
		G.ctx.fill_style = "rgba(30,30,40,1)"
		G.ctx.begin_path()
		G.ctx.arc(3.5, -2.5, 6, 0, TAU)
		G.ctx.fill()
	else:
		G.ctx.fill_style = "#ffd54f"
		G.ctx.begin_path()
		G.ctx.arc(0, 0, 5, 0, TAU)
		G.ctx.fill()
		G.ctx.stroke_style = "#ffd54f"
		G.ctx.line_width = 1.6
		G.ctx.begin_path()
		for i in range(8):
			var a = i * TAU / 8.0
			G.ctx.move_to(cos(a) * 7, sin(a) * 7)
			G.ctx.line_to(cos(a) * 9.5, sin(a) * 9.5)
		G.ctx.stroke()
	G.ctx.restore()
	G.ctx.font_str = "bold 15px Arial"
	G.ctx.text_align = "right"
	G.ctx.fill_style = "#ffffff"
	G.ctx.fill_text(clock_str(), x + 100, y + 18)
	G.ctx.text_align = "left"

# ---------- Звук: сирены с эффектом Доплера ----------
# два ближайших патруля; высота тона растёт, когда машина приближается, и падает, когда удаляется
func siren_voices():
	var out = []
	if not G.player or G.game_state != "playing" and G.game_state != "dying" or G.wanted <= 0:
		return out
	var L = G.player.car if G.player.state == "driving" and G.player.car else G.player
	var lvx = U.g(L, "vx") if U.g(L, "vx") else 0
	var lvy = U.g(L, "vy") if U.g(L, "vy") else 0
	var list = []
	for c in G.cars:
		if c.type != "police" or c.wrecked or c.ai != "cop":
			continue
		var d = U.hyp(c.x - G.player.x, c.y - G.player.y)
		if d < 1000:
			list.append({ "c": c, "d": d, "id": null, "kind": null })
	list.sort_custom(func(a, b): return a.d - b.d < 0)
	for _e in U.slice(list, 0, 2):
		var c = _e.c
		var d = _e.d
		var ux = (G.player.x - c.x) / float(d if d else 1)
		var uy = (G.player.y - c.y) / float(d if d else 1)
		var vr = (c.vx - lvx) * ux + (c.vy - lvy) * uy  # скорость сближения (+ — едет к нам)
		out.append({ "dop": clamp(1500.0 / (1500 - vr), 0.72, 1.4), "g": pow(clamp(1 - d / 1000.0, 0, 1), 1.4), "pan": clamp((c.x - G.player.x) / 520.0, -1, 1) * 0.85, "att": null, "def": null, "from": null, "cell": null })
	return out

# ---------- вручную: замена DOM / браузерных API ----------
## слой темноты рисуется в отдельный прозрачный SubViewport (аналог offscreen-canvas с destination-out)
var _light_vp: SubViewport
var light_ctx: C2D

func light_layer_begin(W, H):
	if _light_vp == null:
		_light_vp = SubViewport.new()
		_light_vp.transparent_bg = true
		_light_vp.disable_3d = true
		_light_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		add_child(_light_vp)
		var holder := Node2D.new()
		_light_vp.add_child(holder)
		light_ctx = C2D.new(holder.get_canvas_item())
	var sz := Vector2i(int(W), int(H))
	if _light_vp.size != sz: _light_vp.size = sz
	light_ctx.clear_frame()
	# перерисовывается только в кадрах, где слой темноты действительно нужен (днём — ни разу)
	_light_vp.render_target_update_mode = SubViewport.UPDATE_ONCE

func draw_light_layer():
	G.ctx.draw_texture(_light_vp.get_texture(), 0, 0, G.view_w, G.view_h)
