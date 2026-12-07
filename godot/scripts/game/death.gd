## Death — WASTED / BUSTED: кинематографичная смерть и арест, больница.
extends Node

# ================= WASTED / BUSTED: кинематографичные сцены =================
# 0.0с     — время замедляется, камера наезжает и слегка наклоняется
# 0.1–1.7с — мир выцветает в серый, звуки глохнут; «минута молчания», тикают часы
# 4.6с     — резкая вспышка цвета темы (WASTED — красный, BUSTED — синий) + надпись
# 5.15с    — мгновенно темно
# 6.4с     — герой спокойно выходит из больницы / полицейского участка
var SCENE_THEME = { "wasted": { "mul": "#ff1c1c", "flash": "#ff2a2a", "title": "WASTED", "dark": "#d32f2f", "sub": "ПОТРАЧЕНО", "vig": "0,0,0" }, "busted": { "mul": "#2a62ff", "flash": "#4d8dff", "title": "BUSTED", "dark": "#2f6bff", "sub": "АРЕСТОВАН", "vig": "0,8,40" } }
var _filled_SCENE_THEME = U.fill_keys([SCENE_THEME])

func start_death(kind):
	kind = kind if kind else "wasted"
	if Story.mission:
		Story.fail_mission(Story.mission, "Тебя арестовали" if kind == "busted" else "Ты погиб")
	Story.phone.ring = null
	G.player.bag = false
	if G.player.anim:
		if U.g(G.player.anim, "car"):
			G.player.anim.car.doorHold = false
		G.player.anim = null
	G.game_state = "dying"
	if kind == "wasted":
		G.stats.deaths += 1
	else:
		G.stats.arrests += 1
	if G.player.state == "driving" and G.player.car:
		var c = G.player.car
		var sa = c.angle + PI / 2.0
		c.driver = null
		G.player.car = null
		G.player.x = clamp(c.x + cos(sa) * (c.wid * 0.5 + 14), 16, G.WORLD - 16)
		G.player.y = clamp(c.y + sin(sa) * (c.wid * 0.5 + 14), 16, G.WORLD - 16)
		if kind == "wasted":
			G.player.vx = c.vx * 0.6
			G.player.vy = c.vy * 0.6
		else:
			G.player.vx = 0
			G.player.vy = 0
			G.player.angle = sa
			c.vx *= 0.2
			c.vy *= 0.2  # вытащили из машины
	G.player.gunT = 0
	G.player.punchT = 0
	if kind == "wasted":
		var v = U.hyp(G.player.vx, G.player.vy)
		G.player.state = "dead"
		G.player.dead = true
		G.player.fallT = 0
		G.player.bloodT = 0
		G.player.pose = U.ri(0, 2)
		G.player.fallAngle = (atan2(G.player.vy, G.player.vx) if v > 25 else G.player.angle + PI) + U.rand(-0.4, 0.4)
	else:
		G.player.state = "arrested"
		G.player.handsUp = true
		G.player.vx = 0
		G.player.vy = 0
		G.player.animSpeed = 0
		# офицеры окружают: выходят из ближайшей патрульной машины или подбегают
		var near = 0
		for p in G.peds:
			if p.cop and p.state == "cop" and U.dist2(p.x, p.y, G.player.x, G.player.y) < 220 * 220:
				near += 1
		if near < 2:
			var car = null
			var bd = 160 * 160
			for c in G.cars:
				if c.ai == "cop" and U.dist2(c.x, c.y, G.player.x, G.player.y) < bd:
					bd = U.dist2(c.x, c.y, G.player.x, G.player.y)
					car = c
			if car:
				Police.deploy_officers(car, 2 - near)
			else:
				for i in range(int(near), 2):
					var a = G.player.angle + PI + (0.9 if i else -0.9)
					var o = Police.make_officer(G.player.x + cos(a) * 90, G.player.y + sin(a) * 90)
					Phys.collide_buildings(o, o.r)
	G.busted_meter = 0
	G.time_scale = 1
	G.death = { "kind": kind, "t": 0, "nextTick": 0.9, "tickHi": true, "red": false, "rot": (-1 if randf() < 0.5 else 1) * 0.07, "cx": G.cam.x + G.view_w / 2.0, "cy": G.cam.y + G.view_h / 2.0 }
	G.cam.shake = max(G.cam.shake, 8 if kind == "wasted" else 4)
	Snd.slowmo()

func update_world(dt):
	World.update_cars(dt)
	Damage.update_car_parts(dt)
	Peds.update_peds(dt)
	Player.update_bullets(dt)
	Weapons.update_projectiles(dt)
	Weapons.update_flames(dt)
	Weapons.update_fires(dt)
	Fx.update_particles(dt)
	World.update_hydrants(dt)
	for i in range(len(G.floaters) - 1, -1, -1):
		G.floaters[i].life += dt
		if G.floaters[i].life > G.floaters[i].maxLife:
			G.floaters.remove_at(i)
	for i in range(len(G.pending_booms) - 1, -1, -1):
		G.pending_booms[i].t -= dt
		if G.pending_booms[i].t <= 0:
			Damage.explode(G.pending_booms[i].x, G.pending_booms[i].y, 90, G.pending_booms[i].byPlayer)
			G.pending_booms.remove_at(i)

func update_dying(dt):
	var d = G.death
	d.t += dt
	# замедление: секунда реального времени ≈ 0.1 игровой
	if d.t > 0.1:
		G.time_scale = lerpf(G.time_scale, 0.1, 1 - exp(-dt * 3.2))
	var sdt = dt * G.time_scale
	G.time += sdt
	if d.kind == "wasted":
		# тело героя скользит и падает (в слоу-мо)
		G.player.x += G.player.vx * sdt
		G.player.y += G.player.vy * sdt
		G.player.vx *= exp(-3 * sdt)
		G.player.vy *= exp(-3 * sdt)
		G.player.x = clamp(G.player.x, 16, G.WORLD - 16)
		G.player.y = clamp(G.player.y, 16, G.WORLD - 16)
		Phys.collide_buildings(G.player, 8)
		G.player.fallT += sdt * 0.7
		G.player.bloodT += dt * 0.55
	else:
		G.player.animSpeed = 0
	update_world(sdt)
	# камера: плавный наезд и лёгкий наклон
	var k = U.ease_io(clamp(d.t / 3.4, 0, 1))
	d.cx = lerpf(d.cx, G.player.x, 1 - exp(-dt * 2.6))
	d.cy = lerpf(d.cy, G.player.y, 1 - exp(-dt * 2.6))
	if U.g(d, "z0") == null:
		d.z0 = G.cam.zoom
	G.cam.zoom = lerpf(d.z0, d.z0 * 1.75, k)
	G.cam.rot = d.rot * k
	G.cam.x = d.cx - G.view_w / 2.0
	G.cam.y = d.cy - G.view_h / 2.0
	G.cam.shake = max(0, G.cam.shake - dt * 14)
	# мир глохнет, остаются только часы
	Snd.muffle(clamp(d.t / 0.9, 0, 1))
	if not U.g(d, "red") and d.t >= d.nextTick:
		Snd.tick(d.tickHi)
		d.tickHi = not U.g(d, "tickHi")
		d.nextTick += 0.62
	if not U.g(d, "red") and d.t >= G.D_RED:
		d.red = true
		if d.kind == "wasted":
			Snd.wasted_hit()
		else:
			Snd.busted_hit()
		G.cam.shake = 12
	if d.t >= G.D_RESPAWN:
		do_respawn(d.kind)

func do_respawn(kind):
	var h = G.station if kind == "busted" else G.hospital
	var dir = h.outDir
	var fee = min(G.money, max(500, round(G.money * 0.2))) if kind == "busted" else min(G.money, max(250, round(G.money * 0.1)))
	G.money -= fee
	G.death = null
	G.time_scale = 1
	# полиция теряет след, у входа чисто
	var ex = h.doorX
	var ey = h.doorY + 40 * dir
	G.cars = G.cars.filter(func(c): return c.ai != "cop" and (c.ambulance or c.stationCar or U.dist2(c.x, c.y, ex, ey) > 150 * 150))
	G.peds = G.peds.filter(func(q): return not q.cop and U.dist2(q.x, q.y, ex, ey) > 120 * 120)
	G.roadblocks = []
	Police.roadblock_cd = 8
	G.bullets = []
	G.pending_booms = []
	G.floaters = []
	G.projectiles = []
	G.flames = []
	G.fires = []
	if kind == "busted":
		# полиция конфискует огнестрел и взрывчатку
		var lost = len(Weapons.WEAPONS.filter(func(w): return w.kind != "melee" and U.at(G.player.ammo, w.id) != null))
		for w in Weapons.WEAPONS:
			if w.kind != "melee":
				G.player.ammo.erase(w.id)
		if U.at(G.player.ammo, G.player.weapon) == null:
			G.player.weapon = "fists"
		if lost:
			U.later(2200, func(): Hud.toast(U.cat("Полиция конфисковала оружие: ", lost, " ед.")))
	G.player.armor = 0 if kind == "busted" else G.player.armor
	G.wanted = 0
	G.crime_cd = 0
	G.decay_t = 0
	G.busted_meter = 0
	G.cop_spawn_t = 0
	G.combo = { "count": 0, "timer": 0, "mult": 1 }
	var ang = PI / 2.0 if dir > 0 else -PI / 2.0
	U.assign(G.player, { "state": "foot", "dead": false, "handsUp": false, "car": null, "health": 100, "lastDmg": -99, "vx": 0, "vy": 0, "x": h.doorX, "y": h.doorY - 14 * dir, "angle": ang, "moveAng": ang, "walkPhase": 0, "animSpeed": 0, "gunT": 0, "punchT": 0, "fallT": 0, "anim": null, "swingT": 0, "throwT": 0, "spin": 0, "recoil": 0, "driveT": 0, "trigHeld": false })
	G.respawn = { "kind": kind, "place": h, "dir": dir, "baseAng": ang, "t": 0, "fee": fee, "chimed": false, "opened": false, "closed": false }
	G.game_state = "respawn"
	G.cam.zoom = Cam.cam_base_zoom() * 1.35
	G.cam.rot = 0
	G.cam.shake = 0
	G.cam.x = h.doorX - G.view_w / 2.0
	G.cam.y = h.doorY + 24 * dir - G.view_h / 2.0

func update_respawn(dt):
	var r = G.respawn
	var h = r.place
	r.t += dt
	G.time += dt
	Snd.muffle(clamp(1 - r.t / 1.4, 0, 1))
	update_world(dt)
	# автоматические двери
	if r.t > 0.35 and not U.g(r, "chimed"):
		r.chimed = true
		if r.kind == "busted":
			Snd.radio()
		else:
			Snd.chime()
	if r.t > 0.9 and not U.g(r, "opened"):
		r.opened = true
		Snd.door_whoosh()
	if r.t > 3.9 and not U.g(r, "closed"):
		r.closed = true
		Snd.door_whoosh()
	h.door = 0 if r.t < 0.9 else min(1, (r.t - 0.9) / 0.35) if r.t < 3.9 else max(0, 1 - (r.t - 3.9) / 0.4)
	# спокойная походка наружу
	if r.t > 1.2 and r.t < 3.4:
		var sp = 34
		G.player.y += sp * dt * r.dir
		G.player.animSpeed = lerpf(G.player.animSpeed, sp / 60.0, 1 - exp(-dt * 6))
		G.player.walkPhase += dt * sp * 0.13
		G.player.angle = r.baseAng
		G.player.moveAng = r.baseAng
	elif r.t >= 3.4:
		G.player.animSpeed = lerpf(G.player.animSpeed, 0, 1 - exp(-dt * 8))
		# осматривается по сторонам
		var lt = r.t - 3.5
		if lt > 0 and lt < 1.3:
			G.player.angle = r.baseAng + sin(lt * 4.8) * 0.55 * (1 - lt / 1.3)
	# камера: отъезд от крупного плана к обычному виду
	var k = U.ease_io(clamp((r.t - 0.4) / 4.4, 0, 1))
	G.cam.zoom = lerpf(Cam.cam_base_zoom() * 1.35, Cam.cam_base_zoom(), k)
	G.cam.x = lerpf(G.cam.x, G.player.x - G.view_w / 2.0, 1 - exp(-dt * 3))
	G.cam.y = lerpf(G.cam.y, G.player.y + 10 * r.dir - G.view_h / 2.0, 1 - exp(-dt * 3))
	if r.t >= 5:
		G.game_state = "playing"
		G.respawn = null
		G.cam.zoom = Cam.cam_base_zoom()
		h.door = 0
		Snd.muffle(0)
		var f = U.cat("$", U.locale(r.fee))
		if r.kind == "busted":
			Hud.toast(U.cat("Штраф за арест: −", f) if r.fee > 0 else "Отпустили под залог")
		else:
			Hud.toast(U.cat("Счёт за лечение: −", f) if r.fee > 0 else "Тебя подлатали бесплатно")
		G.hint_t = 0

# экранные эффекты сцен: серость, вспышка цвета темы, тьма, надпись, кинорамка
func draw_cinematic():
	var cine = 0
	if G.game_state == "dying" and G.death:
		var d = G.death
		var th = U.at(SCENE_THEME, d.kind)
		cine = clamp(d.t / 0.7, 0, 1)
		var g = clamp((d.t - 0.1) / float(G.D_GRAY - 0.1), 0, 1)
		if g > 0 and d.t < G.D_BLACK:
			G.ctx.save()
			G.ctx.composite = "saturation"
			G.ctx.global_alpha = g
			G.ctx.fill_style = "#808080"
			G.ctx.fill_rect(0, 0, G.view_w, G.view_h)
			G.ctx.composite = "multiply"
			G.ctx.global_alpha = g * 0.4
			G.ctx.fill_style = "#9a9a9a"
			G.ctx.fill_rect(0, 0, G.view_w, G.view_h)
			G.ctx.restore()
			var vg = G.ctx.create_radial_gradient(G.view_w / 2.0, G.view_h / 2.0, G.view_h * 0.2, G.view_w / 2.0, G.view_h / 2.0, G.view_h * 0.85)
			vg.add_color_stop(0, U.cat("rgba(", th.vig, ",0)"))
			vg.add_color_stop(1, U.cat("rgba(", th.vig, ",", 0.65 * g, ")"))
			G.ctx.fill_style = vg
			G.ctx.fill_rect(0, 0, G.view_w, G.view_h)
			# арест: по краям экрана еле заметно переливаются отсветы мигалок
			if d.kind == "busted" and not U.g(d, "red"):
				var ph = U.jmod(floor(G.time * 40), 2)
				var side = 0 if ph else G.view_w
				var lg = G.ctx.create_radial_gradient(side, G.view_h / 2.0, 0, side, G.view_h / 2.0, G.view_w * 0.45)
				lg.add_color_stop(0, U.cat("rgba(60,110,255,", 0.22 * g, ")") if ph else U.cat("rgba(255,60,60,", 0.12 * g, ")"))
				lg.add_color_stop(1, "rgba(0,0,0,0)")
				G.ctx.fill_style = lg
				G.ctx.fill_rect(0, 0, G.view_w, G.view_h)
		if d.t >= G.D_RED and d.t < G.D_BLACK:
			G.ctx.save()
			G.ctx.composite = "multiply"
			G.ctx.fill_style = th.mul
			G.ctx.fill_rect(0, 0, G.view_w, G.view_h)
			G.ctx.composite = "source-over"
			G.ctx.global_alpha = (1 - clamp((d.t - G.D_RED) / 0.22, 0, 1)) * 0.75
			G.ctx.fill_style = th.flash
			G.ctx.fill_rect(0, 0, G.view_w, G.view_h)
			G.ctx.restore()
		if d.t >= G.D_BLACK:
			G.ctx.fill_style = "#000000"
			G.ctx.fill_rect(0, 0, G.view_w, G.view_h)
		if d.t >= G.D_RED:
			var tt = d.t - G.D_RED
			var sc = lerpf(2.6, 1, U.ease_io(tt / 0.16)) if tt < 0.16 else 1 + (tt - 0.16) * 0.02
			var a = 1 if d.t < G.D_BLACK else clamp(1 - (d.t - G.D_BLACK - 0.35) / 0.75, 0, 1)
			var fs = min(G.view_w * 0.17, 140)
			G.ctx.save()
			G.ctx.global_alpha = a
			G.ctx.translate(G.view_w / 2.0, G.view_h / 2.0)
			G.ctx.scale(sc, sc)
			G.ctx.text_align = "center"
			G.ctx.text_baseline = "middle"
			G.ctx.font_str = U.cat("900 ", fs, "px \"Arial Black\", Impact, Arial")
			G.ctx.line_join = "round"
			G.ctx.line_width = fs * 0.09
			G.ctx.stroke_style = "#000000"
			G.ctx.stroke_text(th.title, 0, 0)
			G.ctx.fill_style = "#ffffff" if d.t < G.D_BLACK else th.dark
			G.ctx.fill_text(th.title, 0, 0)
			G.ctx.font_str = U.cat("bold ", round(fs * 0.2), "px Arial")
			G.ctx.fill_style = "rgba(255,255,255,0.85)"
			G.ctx.fill_text(th.sub, 0, fs * 0.62)
			G.ctx.restore()
			G.ctx.text_baseline = "alphabetic"
	elif G.game_state == "respawn" and G.respawn:
		var r = G.respawn
		cine = 1 if r.t < 3.9 else clamp(1 - (r.t - 3.9) / 1.0, 0, 1)
		var fade = clamp(1 - r.t / 1.1, 0, 1)
		if fade > 0:
			G.ctx.fill_style = U.cat("rgba(0,0,0,", fade, ")")
			G.ctx.fill_rect(0, 0, G.view_w, G.view_h)
	if cine > 0:
		var bh = round(G.view_h * 0.1 * cine)
		G.ctx.fill_style = "#000000"
		G.ctx.fill_rect(0, 0, G.view_w, bh)
		G.ctx.fill_rect(0, G.view_h - bh, G.view_w, bh)
		if G.game_state == "respawn" and G.respawn:
			var r = G.respawn
			var a = clamp((r.t - 1.0) / 0.5, 0, 1) * cine
			var busted = r.kind == "busted"
			var f = U.cat("$", U.locale(r.fee))
			G.ctx.global_alpha = a
			G.ctx.text_align = "center"
			G.ctx.fill_style = "#ffffff"
			G.ctx.font_str = U.cat("bold ", max(13, round(bh * 0.28)), "px Arial")
			G.ctx.fill_text("Полицейский участок Downtown" if busted else "Городская больница Downtown", G.view_w / 2.0, G.view_h - bh * 0.55)
			G.ctx.font_str = U.cat(max(11, round(bh * 0.2)), "px Arial")
			G.ctx.fill_style = "#82b1ff" if busted else "#ff8a80"
			G.ctx.fill_text((U.cat("Штраф за арест: −", f) if r.fee > 0 else "Отпущен под залог") if busted else U.cat("Счёт за лечение: −", f) if r.fee > 0 else "Лечение за счёт города", G.view_w / 2.0, G.view_h - bh * 0.2)
			G.ctx.global_alpha = 1

func game_over(kind):
	if G.game_state != "playing":
		return
	start_death(kind)  # WASTED и BUSTED — кинематографичные сцены с возрождением

