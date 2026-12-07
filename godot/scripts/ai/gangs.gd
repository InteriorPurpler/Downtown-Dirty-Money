## Gangs — банды, территории и войны за районы.
extends Node

# =====================================================================
# ================= v0.2: БАНДЫ И РАЙОНЫ =================================
# =====================================================================
# Город поделён на кварталы трёх банд. Бойцы тусуются на своих улицах, на границах
# время от времени вспыхивают войны: проигравший квартал переходит к победителю.
# Тронешь бойца — вся банда на время становится враждебной.
var GANGS = { "skulls": { "name": "Черепа", "gen": "«Черепов»", "col": "#66bb6a", "dark": "#1b5e20", "shirt": "#2e7d32", "pants": "#1b1b1b", "tag": "SKL", "hate": 0 }, "dragons": { "name": "Драконы", "gen": "«Драконов»", "col": "#ffd54f", "dark": "#e65100", "shirt": "#f9a825", "pants": "#3e2723", "tag": "DRG", "hate": 0 }, "roses": { "name": "Розы", "gen": "«Роз»", "col": "#f06292", "dark": "#880e4f", "shirt": "#c2185b", "pants": "#1a1a2e", "tag": "RSS", "hate": 0 } }
var _filled_GANGS = U.fill_keys([GANGS])
# карта районов: строка — ряд кварталов (j), символ — столбец (i). S/D/R — банды, точка — ничья земля
var TURF_MAP = ["....DDDD", "....DDDD", "....DDDD", ".....DDD", "SSS..RRR", "SSS..RRR", "SSSSRRRR", "SSSSRRRR"]
var GW = { "pistol": { "rate": 0.95, "spread": 0.15, "dmg": 7, "n": 1, "snd": "pistol" }, "uzi": { "rate": 0.32, "spread": 0.22, "dmg": 4, "n": 1, "snd": "smg" }, "sawnoff": { "rate": 1.35, "spread": 0.28, "dmg": 5, "n": 4, "snd": "shotgun" }, "ak": { "rate": 0.4, "spread": 0.13, "dmg": 6, "n": 1, "snd": "rifle" } }
var _filled_GW = U.fill_keys([GW])
var turf = []
var gang_war = null
var gang_war_cd = 40
var gang_spawn_t = 1
var district_shown = null
var district_t = 0
var GANG_TAUNTS = ["Это наш район!", "Вали отсюда!", "Чего уставился?", "Проваливай!", "Ищешь проблем?"]

func init_turf():
	turf = []
	for i in range(G.CELLS):
		turf.append([])
		for j in range(G.CELLS):
			var ch = TURF_MAP[j][i]
			turf[i].append("skulls" if ch == "S" else "dragons" if ch == "D" else "roses" if ch == "R" else null)
	for k in GANGS:
		GANGS[k].hate = 0
	gang_war = null
	gang_war_cd = U.rand(35, 50)
	gang_spawn_t = 1
	district_shown = null
	district_t = 0

func cell_of(x, y):
	return { "i": clamp(floor(x / float(G.PITCH)), 0, G.CELLS - 1), "j": clamp(floor(y / float(G.PITCH)), 0, G.CELLS - 1) }

func gang_at(x, y):
	var c = cell_of(x, y)
	return U.at(turf[c.i], c.j) if U.at(turf, c.i) else null

func block_rect(i, j):
	return { "x": i * G.PITCH + G.ROAD / 2.0, "y": j * G.PITCH + G.ROAD / 2.0, "w": G.BLOCK, "h": G.BLOCK }

# точка на тротуаре квартала (i,j) со стороны, ближайшей к (x,y)
func sidewalk_of(i, j, x, y, jitter = null):
	var b = block_rect(i, j)
	var inset = 13
	var J = 70 if jitter == null else jitter
	var cx = b.x + G.BLOCK / 2.0
	var cy = b.y + G.BLOCK / 2.0
	var dx = x - cx
	var dy = y - cy
	if abs(dx) > abs(dy):
		return { "x": b.x + G.BLOCK - inset if dx > 0 else b.x + inset, "y": clamp(cy + U.rand(-J, J), b.y + 30, b.y + G.BLOCK - 30) }
	return { "x": clamp(cx + U.rand(-J, J), b.x + 30, b.x + G.BLOCK - 30), "y": b.y + G.BLOCK - inset if dy > 0 else b.y + inset }

func is_special_cell(i, j):
	for b in [G.hospital, G.station, G.shop, G.garage, G.bank]:
		if b:
			var c = cell_of(b.x + b.w / 2.0, b.y + b.h / 2.0)
			if c.i == i and c.j == j:
				return true
	return false

func gang_count(g, side):
	var n = 0
	for p in G.peds:
		if p.gang == g and p.state != "downed" and (not side or p.warSide == side):
			n += 1
	return n

func gang_hostile(g):
	return U.orv(U.at(GANGS, g).hate >= 1, Story.mission and U.g(Story.mission, "hostile") and Story.mission.hostile.has(g))

func make_gangster(x, y, g, home, opts):
	var G_ = U.at(GANGS, g)
	var p = Ent.make_ped(clamp(x, 20, G.WORLD - 20), clamp(y, 20, G.WORLD - 20))
	U.assign(p, { "gang": g, "state": "gang", "shirt": G_.shirt, "pants": G_.pants, "band": G_.col, "cap": randf() < 0.3, "hair": G_.dark if randf() < 0.35 else U.choice(G.HAIRS), "home": home if home else { "x": p.x, "y": p.y }, "shootCd": U.rand(0.5, 1.4), "gunT": 0, "sayT": U.rand(1, 5), "losT": U.rand(0, 0.3), "tgt": null, "strafe": -1 if randf() < 0.5 else 1, "detourT": 0, "detourS": 1, "idleT": U.rand(0, 3), "wander": null, "gw": U.choice(["pistol", "pistol", "pistol", "uzi", "sawnoff"]), "warPt": null, "warSide": null, "aggro": 0, "speed": U.rand(40, 55), "umbrella": null, "hp": 3 }, opts if opts else {})
	G.peds.append(p)
	return p

func gang_fire(p, T):
	var w = U.orv(U.at(GW, p.gw), GW.pistol)
	var tx = T.x
	var ty = T.y
	if T == G.player:
		var pc = G.player.car if G.player.state == "driving" else null
		tx += (pc.vx if pc else G.player.vx) * 0.15
		ty += (pc.vy if pc else G.player.vy) * 0.15
	var a0 = atan2(ty - p.y, tx - p.x)
	for k in range(ceili(w.n)):
		var a = a0 + U.rand(-w.spread, w.spread)
		var mx = p.x + cos(a) * 14
		var my = p.y + sin(a) * 14
		G.bullets.append({ "x": mx, "y": my, "vx": cos(a) * 620, "vy": sin(a) * 620, "life": 0.7, "owner": "gang", "gang": p.gang, "dmg": w.dmg, "carDmg": null, "knock": null, "pierce": null, "lethal": null, "color": null, "width": null, "hit": null })
	Fx.spawn_particles(p.x + cos(a0) * 15, p.y + sin(a0) * 15, 2, { "type": "flash", "color": "#ffeaa7", "spMin": 10, "spMax": 50, "lifeMin": 0.03, "lifeMax": 0.07, "sMin": 3, "sMax": 6 })
	Snd.npc_gun(p.x, p.y, w.snd)

# задели бойца: банда злится, свои рядом бросаются в атаку
func gang_hit(p, by_player):
	if not by_player:
		return
	var G_ = U.at(GANGS, p.gang)
	G_.hate = min(2.5, G_.hate + 0.55)
	for q in G.peds:
		if q.gang == p.gang and q != p and U.dist2(q.x, q.y, p.x, p.y) < 400 * 400:
			q.aggro = 25
			q.losT = 0
	if randf() < 0.35:
		Crates.drop_crate(p.x + U.rand(-8, 8), p.y + U.rand(-8, 8), "sawnoff" if p.gw == "sawnoff" else "uzi" if p.gw == "uzi" else "pistol", U.ri(10, 24), 25)

func update_gangster(p, dt):
	p.gunT -= dt
	p.shootCd -= dt
	p.sayT -= dt
	p.losT -= dt
	p.aggro -= dt
	var G_ = U.at(GANGS, p.gang)
	var live = G.game_state == "playing"
	var hostile_p = live and G.player.state != "dead" and (gang_hostile(p.gang) or U.nn(p.aggro) > 0)
	if p.losT <= 0:
		p.losT = U.rand(0.25, 0.4)
		var best = null
		var bd = 370
		if hostile_p:
			var d = U.hyp(G.player.x - p.x, G.player.y - p.y)
			if d < 400 and Police.los_clear(p.x, p.y, G.player.x, G.player.y):
				best = G.player
				bd = d * 0.85
		for q in G.peds:
			if not q.gang or q.gang == p.gang or q.state == "downed":
				continue
			var d = U.hyp(q.x - p.x, q.y - p.y)
			if d < bd and Police.los_clear(p.x, p.y, q.x, q.y):
				best = q
				bd = d
		p.tgt = best
	var mv_a = null
	var sp = 0
	var face = null
	var T = p.tgt
	var valid = (hostile_p if T == G.player else T.state != "downed" and G.peds.has(T)) if T else T
	if valid:
		var dx = T.x - p.x
		var dy = T.y - p.y
		var d = U.hyp(dx, dy)
		var to_t = atan2(dy, dx)
		face = to_t
		p.gunT = 0.4
		if d > 250:
			mv_a = to_t
			sp = 135
		elif d < 100:
			mv_a = to_t + PI
			sp = 90
		else:
			mv_a = to_t + p.strafe * PI / 2.0
			sp = 55
			if randf() < dt * 0.6:
				p.strafe *= -1
		if p.shootCd <= 0 and d < 400:
			gang_fire(p, T)
			p.shootCd = U.orv(U.at(GW, p.gw), GW.pistol).rate * U.rand(0.85, 1.35) * (1.15 if T == G.player else 1)
		if p.sayT <= 0:
			p.sayT = U.rand(3, 6)
			if randf() < 0.55:
				Fx.ped_say(p, U.choice(["Мочи его!", "Тебе конец!", U.cat(G_.name, " не прощают!"), "Огонь!"]) if T == G.player else U.choice([U.cat("За ", G_.name, "!"), "Это наша улица!", "Валите отсюда!", "Прикрой!"]))
	else:
		p.tgt = null
		var goal = p.warPt if p.warPt else p.home
		var d = U.hyp(goal.x - p.x, goal.y - p.y)
		if d > (36 if p.warPt else 75):
			mv_a = atan2(goal.y - p.y, goal.x - p.x)
			sp = 125 if p.warPt else 52
		else:
			p.idleT -= dt
			if p.idleT <= 0:
				p.idleT = U.rand(2, 6)
				p.wander = { "x": goal.x + U.rand(-45, 45), "y": goal.y + U.rand(-45, 45) } if randf() < 0.6 else null
			if p.wander and U.hyp(p.wander.x - p.x, p.wander.y - p.y) > 8:
				mv_a = atan2(p.wander.y - p.y, p.wander.x - p.x)
				sp = 34
			# курят и болтают друг с другом — поворачиваются к ближайшему своему
			else:
				for q in G.peds:
					if q != p and q.gang == p.gang and q.state == "gang" and U.dist2(q.x, q.y, p.x, p.y) < 60 * 60:
						face = atan2(q.y - p.y, q.x - p.x)
						break
		if live and G.player.state == "foot":
			var dp = U.hyp(G.player.x - p.x, G.player.y - p.y)
			if dp < 80:
				face = atan2(G.player.y - p.y, G.player.x - p.x)
				var ally = p.gang == "roses" and Story.story and Story.story.ch >= 4
				if p.sayT <= 0:
					p.sayT = U.rand(4, 8)
					Fx.ped_say(p, U.choice(["Привет, брат!", "Мама Роза тебя ценит", "Всё тихо"]) if ally else U.choice(GANG_TAUNTS))
				# оружие в руках у чужака на своей земле — повод начать стрелять
				if not ally and dp < 60 and Weapons.weapon_def().kind != "melee" and G.player.trigHeld:
					p.aggro = 15
	if mv_a != null:
		Police.officer_move(p, mv_a, sp, dt)
	else:
		p.animSpeed = lerpf(p.animSpeed, 0, 1 - exp(-dt * 10))
	if face != null or mv_a != null:
		p.angle = U.lerp_angle(p.angle, face if face != null else mv_a, dt * 10)

func spawn_crew(i, j, g, n, near, opts = null):
	var home = sidewalk_of(i, j, near.x, near.y)
	var out = []
	for k in range(n):
		var p = make_gangster(home.x + U.rand(-26, 26), home.y + U.rand(-26, 26), g, { "x": home.x + U.rand(-20, 20), "y": home.y + U.rand(-20, 20) }, opts)
		Phys.collide_buildings(p, p.r)
		out.append(p)
	return out

func update_gangs(dt):
	var c = cell_of(G.player.x, G.player.y)
	var g = U.at(turf[c.i], c.j)
	if g != district_shown:
		if district_shown != null:
			district_t = 3.2
		district_shown = g
	district_t -= dt
	for k in GANGS:
		GANGS[k].hate = max(0, GANGS[k].hate - dt * 0.01)
	# компании бойцов на своих улицах вне экрана
	gang_spawn_t -= dt
	if gang_spawn_t <= 0:
		gang_spawn_t = U.rand(1.5, 3)
		var n_g = 0
		for p in G.peds:
			if p.gang:
				n_g += 1
		if n_g < 14:
			var a = U.rand(0, TAU)
			var d = U.rand(560, 820)
			var sx = G.player.x + cos(a) * d
			var sy = G.player.y + sin(a) * d
			if sx > 40 and sy > 40 and sx < G.WORLD - 40 and sy < G.WORLD - 40:
				var sc = cell_of(sx, sy)
				var sg = U.at(turf[sc.i], sc.j)
				if sg and not is_special_cell(sc.i, sc.j):
					spawn_crew(sc.i, sc.j, sg, U.ri(2, 3), { "x": sx, "y": sy })
	update_gang_war(dt)

# ---------- Войны банд ----------
func border_pairs():
	var out = []
	for i in range(G.CELLS):
		for j in range(G.CELLS):
			var a = turf[i][j]
			if not a:
				continue
			for _e in [[1, 0], [-1, 0], [0, 1], [0, -1]]:
				var di = _e[0]
				var dj = _e[1]
				var ni = i + di
				var nj = j + dj
				if ni < 0 or nj < 0 or ni >= G.CELLS or nj >= G.CELLS:
					continue
				var b = U.at(turf[ni], nj)
				if b and b != a and not is_special_cell(ni, nj):
					out.append({ "att": a, "def": b, "from": { "i": i, "j": j }, "cell": { "i": ni, "j": nj }, "dop": null, "g": null, "pan": null })
	return out

func turf_size(g):
	var n = 0
	for i in range(G.CELLS):
		for j in range(G.CELLS):
			if turf[i][j] == g:
				n += 1
	return n

func capture_turf(cell, g, quiet = null):
	var was = U.at(turf[cell.i], cell.j)
	turf[cell.i][cell.j] = g
	if not quiet:
		Hud.toast(U.cat(U.at(GANGS, g).name, " захватили квартал", U.cat(" у банды ", U.at(GANGS, was).gen) if was else "", "!"))
	district_shown = null

func update_gang_war(dt):
	if not gang_war:
		if Story.mission and Story.mission.type == "turf":
			return
		gang_war_cd -= dt
		if gang_war_cd > 0:
			return
		gang_war_cd = U.rand(55, 95)
		var pairs = border_pairs().filter(func(p): return turf_size(p.def) > 5)
		if not len(pairs):
			return
		# ближе к игроку — интереснее
		pairs.sort_custom(func(a, b): return U.dist2(a.cell.i * G.PITCH + 180, a.cell.j * G.PITCH + 180, G.player.x, G.player.y) - U.dist2(b.cell.i * G.PITCH + 180, b.cell.j * G.PITCH + 180, G.player.x, G.player.y) < 0)
		var P = pairs[U.ri(0, min(3, len(pairs) - 1))] if randf() < 0.7 else U.choice(pairs)
		var center = { "x": P.cell.i * G.PITCH + G.ROAD / 2.0 + G.BLOCK / 2.0, "y": P.cell.j * G.PITCH + G.ROAD / 2.0 + G.BLOCK / 2.0 }
		var live = U.hyp(center.x - G.player.x, center.y - G.player.y) < 1000
		gang_war = U.merged(P, { "center": center, "t": 75 if live else U.rand(18, 30), "live": live, "started": false })
		if live:
			start_live_war()
		return
	var W = gang_war
	W.t -= dt
	if not U.g(W, "live"):
		if U.hyp(W.center.x - G.player.x, W.center.y - G.player.y) < 700:
			W.live = true
			W.t = 75
			start_live_war()
			return
		if W.t <= 0:
			if randf() < 0.45:
				capture_turf(W.cell, W.att, U.hyp(W.center.x - G.player.x, W.center.y - G.player.y) > 1500)
			gang_war = null
		return
	var na = gang_count(W.att, "att")
	var nd = gang_count(W.def, "def")
	var far = U.hyp(W.center.x - G.player.x, W.center.y - G.player.y) > 1150
	if nd == 0 and na > 0:
		capture_turf(W.cell, W.att)
		end_war()
	elif na == 0 or W.t <= 0 or far:
		if not far:
			Hud.toast(U.cat(U.at(GANGS, W.def).name, " отбили атаку ", U.at(GANGS, W.att).gen))
		end_war()

func start_live_war():
	var W = gang_war
	var ref = { "x": W.from.i * G.PITCH + 180, "y": W.from.j * G.PITCH + 180 }
	var def = spawn_crew(W.cell.i, W.cell.j, W.def, U.ri(3, 4), ref, { "warSide": "def" })
	var target = { "x": def[0].home.x, "y": def[0].home.y } if U.at(def, 0) else W.center
	var att = spawn_crew(W.from.i, W.from.j, W.att, U.ri(4, 5), W.center, { "warSide": "att" })
	for p in att:
		p.warPt = { "x": target.x + U.rand(-30, 30), "y": target.y + U.rand(-30, 30) }
		if randf() < 0.4:
			p.gw = U.choice(["uzi", "ak"])
	for p in def:
		if randf() < 0.3:
			p.gw = "ak"
	if U.hyp(W.center.x - G.player.x, W.center.y - G.player.y) < 1000:
		Hud.toast(U.cat("Война банд: ", U.at(GANGS, W.att).name, " атакуют ", U.at(GANGS, W.def).gen.replace("«", "").replace("»", ""), "!"))
	W.started = true

func end_war():
	for p in G.peds:
		if p.warSide:
			p.warSide = null
			p.warPt = null
			p.home = { "x": p.x, "y": p.y }
	gang_war = null

# ---------- Рисование районов ----------
# лёгкий оттенок банды на кварталах + граффити-тэги по углам; квартал под атакой мигает
func draw_turf():
	var vx = G.cam.x + G.view_w / 2.0
	var vy = G.cam.y + G.view_h / 2.0
	var R = max(G.view_w, G.view_h) / float(G.cam.zoom) * 0.75 + 260
	for i in range(G.CELLS):
		for j in range(G.CELLS):
			var g = turf[i][j]
			if not g:
				continue
			var b = block_rect(i, j)
			if abs(b.x + G.BLOCK / 2.0 - vx) > R or abs(b.y + G.BLOCK / 2.0 - vy) > R:
				continue
			var G_ = U.at(GANGS, g)
			var war = gang_war and U.g(gang_war, "live") and gang_war.cell.i == i and gang_war.cell.j == j
			G.ctx.fill_style = G_.col
			G.ctx.global_alpha = 0.07
			G.ctx.fill_rect(b.x, b.y, G.BLOCK, G.BLOCK)
			G.ctx.global_alpha = 1
			G.ctx.stroke_style = G_.col
			G.ctx.line_width = 4 if war else 2
			G.ctx.global_alpha = 0.45 + 0.4 * sin(G.time * 8) if war else 0.3
			G.ctx.set_line_dash([14, 10])
			G.ctx.stroke_rect(b.x + 5, b.y + 5, G.BLOCK - 10, G.BLOCK - 10)
			G.ctx.set_line_dash([])
			G.ctx.global_alpha = 1
			# тэги на тротуаре у двух углов
			G.ctx.save()
			G.ctx.font_str = "italic 900 13px Arial Black, Arial"
			G.ctx.text_align = "center"
			G.ctx.text_baseline = "middle"
			var seed_ = i * 7 + j * 13
			for _e in [[b.x + 30, b.y + 12, -0.12], [b.x + G.BLOCK - 32, b.y + G.BLOCK - 12, 0.1]]:
				var tx = _e[0]
				var ty = _e[1]
				var rot = _e[2]
				G.ctx.save()
				G.ctx.translate(tx, ty)
				G.ctx.rotate(rot + CarDraw.seeded(seed_, tx) * 0.2)
				G.ctx.fill_style = "rgba(0,0,0,0.35)"
				G.ctx.fill_text(G_.tag, 1.2, 1.2)
				G.ctx.fill_style = G_.col
				G.ctx.global_alpha = 0.75
				G.ctx.fill_text(G_.tag, 0, 0)
				G.ctx.restore()
			G.ctx.restore()

# бандана бойца — полоса цвета банды через голову
func draw_bandana(p):
	if not U.g(p, "band") or p.state == "downed":
		return
	G.ctx.save()
	G.ctx.translate(p.x, p.y)
	G.ctx.rotate(p.angle)
	G.ctx.scale(People.PERSON_SCALE, People.PERSON_SCALE)
	var hx = 0.6 + clamp(p.animSpeed, 0, 1.8) * 0.9
	G.ctx.stroke_style = p.band
	G.ctx.line_width = 2.6
	G.ctx.line_cap = "round"
	G.ctx.begin_path()
	G.ctx.arc(hx, 0, 4.4, -1.25, 1.25)
	G.ctx.stroke()
	G.ctx.begin_path()
	G.ctx.move_to(hx - 3.8, 0.6)
	G.ctx.line_to(hx - 7.5, 2.4 + sin(G.time * 6 + p.walkPhase) * 0.8)
	G.ctx.stroke()  # хвостики узла
	G.ctx.restore()

func draw_district_hud():
	if district_t <= 0 or G.game_state != "playing":
		return
	var a = clamp(district_t, 0, 1) * clamp((3.2 - district_t) * 3, 0, 1)
	var g = district_shown
	var txt = U.cat("Территория банды ", U.at(GANGS, g).gen) if g else "Нейтральная зона"
	G.ctx.save()
	G.ctx.global_alpha = a
	G.ctx.text_align = "center"
	G.ctx.font_str = "italic 900 22px Arial Black, Arial"
	G.ctx.fill_style = "rgba(0,0,0,0.6)"
	G.ctx.fill_text(txt, G.view_w / 2.0 + 2, G.view_h - 92)
	G.ctx.fill_style = U.at(GANGS, g).col if g else "#e0e0e0"
	G.ctx.fill_text(txt, G.view_w / 2.0, G.view_h - 94)
	if g:
		G.ctx.font_str = "bold 12px Arial"
		G.ctx.fill_style = "#ffffff"
		G.ctx.fill_text("Банда враждебна — осторожно!" if gang_hostile(g) else "Союзники Мамы Розы" if g == "roses" and Story.story.ch >= 4 else "Не провоцируй бойцов", G.view_w / 2.0, G.view_h - 74)
	G.ctx.restore()

