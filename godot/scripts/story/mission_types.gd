## MissionTypes — типы миссий: доставка, угон, гонка, территория, ограбление.
extends Node

# ---------- типы миссий ----------
var MT = {
	"deliver": { "start": deliver_start, "update": deliver_update },
	"steal": { "start": steal_start, "update": steal_update },
	"race": { "start": race_start, "update": race_update },
	"turf": { "start": turf_start, "update": turf_update },
	"heist": { "start": heist_start, "update": heist_update },
}

func deliver_start(m):
	m.data.pick = Story.sidewalk_point(G.player.x, G.player.y, 350, 900)
	m.target = { "x": m.data.pick.x, "y": m.data.pick.y, "r": 30, "col": "#ffd54f", "icon": "box" }
	m.obj = "Забери посылку"

func deliver_update(m, dt):
	var D = m.data
	if m.stage == 0 and Story.at_point(D.pick):
		m.stage = 1
		Snd.checkpoint()
		D.drop = Story.sidewalk_point(D.pick.x, D.pick.y, 900, 1700)
		var dd = U.hyp(D.drop.x - D.pick.x, D.drop.y - D.pick.y)
		m.timer = round(clamp(dd / 150.0 + 18, 30, 80) * U.gor(m.o, "time", 1))
		m.target = { "x": D.drop.x, "y": D.drop.y, "r": 30, "col": "#ffd54f", "icon": "flag" }
		m.obj = "Доставь хрупкий груз — не бейся!" if U.g(m.o, "fragile") else "Доставь посылку"
		D.carHp = G.player.car.hp if G.player.car else null
		Hud.toast("Груз хрупкий: аварии разобьют его" if U.g(m.o, "fragile") else "Посылка у тебя — время пошло!")
		return
	if m.stage == 1:
		m.timer -= dt
		if m.timer <= 0:
			return Story.fail_mission(m, "Не успел вовремя")
		if U.g(m.o, "fragile") and G.player.car:
			if U.g(D, "carHp") == null or D.carCar != G.player.car:
				D.carHp = G.player.car.hp
				D.carCar = G.player.car
			if D.carHp - G.player.car.hp > 26:
				return Story.fail_mission(m, "Груз разбит")
			D.carHp = max(G.player.car.hp, D.carHp - 0.0001)
		if U.g(m.o, "ambush") and not U.g(D, "ambushed") and U.hyp(G.player.x - D.drop.x, G.player.y - D.drop.y) < 650:
			D.ambushed = true
			var c = Gangs.cell_of(D.drop.x, D.drop.y)
			m.hostile.append(m.o.ambush)
			m.crew = Gangs.spawn_crew(c.i, c.j, m.o.ambush, 3, G.player)
			for p in m.crew:
				p.missionCrew = true
				p.gw = U.choice(["uzi", "pistol"])
				p.aggro = 60
			Hud.toast(U.cat("Засада! ", U.at(Gangs.GANGS, m.o.ambush).name, " ждут тебя у точки!"))
		if Story.at_point(D.drop, 34):
			return Story.complete_mission(m, { "note": "быстрая доставка" if m.timer > 15 else null, "payK": 1.15 if m.timer > 15 else 1 })

func steal_start(m):
	var p = Story.far_road_point(G.player.x, G.player.y, 650, 1300)
	var c = Ent.make_car(p.x, p.y, p.ang, m.o.carType, m.o.color)
	c.missionCar = true
	G.cars.append(c)
	m.cars.append(c)
	m.data.car = c
	m.target = { "car": c, "r": 34, "col": "#b0bec5" if m.o.color == "#212121" else m.o.color, "icon": "car" }
	m.obj = U.cat("Угони ", m.o.colorName, " ", U.orv(U.at(Story.CAR_NAMES, m.o.carType), "автомобиль"))

func steal_update(m, dt):
	var c = m.data.car
	if c.wrecked:
		return Story.fail_mission(m, "Машина уничтожена")
	if c.remove or not G.cars.has(c):
		return Story.fail_mission(m, "Машина пропала")
	if G.player.car == c and G.player.state == "driving":
		if m.stage == 0:
			m.stage = 1
			if randf() < 0.6 or U.g(m, "story"):
				Fx.add_crime(1)
				Hud.toast("Сработала сигнализация!")
				Snd.alarm()
		var g = Special.garage_drop()
		m.target = { "x": g.x, "y": g.y, "r": 46, "col": "#ffa726", "icon": "garage" }
		m.obj = U.cat("Пригони машину в «Винни Моторс»", " — она сильно побита!" if c.hp < c.maxHp * 0.6 else "")
		if G.garage:
			G.garage.doorOpen = U.hyp(c.x - g.x, c.y - g.y) < 260
		if Story.in_marker(g.x, g.y, 46, true, 90):
			var k = clamp(c.hp / float(c.maxHp), 0, 1)
			if k < m.o.minHp:
				return Story.fail_mission(m, "Клиенту не нужен металлолом")
			Story.garage_take_car(c)
			return Story.complete_mission(m, { "payK": 0.5 + 0.6 * k, "note": U.cat("состояние ", round(k * 100), "%") })
	elif m.stage == 1:
		m.target = { "car": c, "r": 34, "col": m.target.col, "icon": "car" }
		m.obj = "Вернись в машину"

func race_start(m):
	var s = { "x": Special.contact_pos("rico").x + 60, "y": Special.contact_pos("rico").y }
	if m.giver != "rico" or U.g(m, "side"):
		# подработка — старт на ближайшем перекрёстке
		s.x = clamp(round(G.player.x / float(G.PITCH)), 1, G.CELLS - 1) * G.PITCH
		s.y = clamp(round(G.player.y / float(G.PITCH)), 1, G.CELLS - 1) * G.PITCH
	else:
		s.x = round(s.x / float(G.PITCH)) * G.PITCH
		s.y = round(s.y / float(G.PITCH)) * G.PITCH
	m.data.start = s
	m.target = { "x": s.x, "y": s.y, "r": 60, "col": "#4fc3f7", "icon": "flag" }
	m.obj = "Подъезжай на машине к старту"

func race_update(m, dt):
	var D = m.data
	if m.stage == 0:
		if G.player.state == "foot":
			m.obj = "Найди машину и подъезжай к старту"
		else:
			m.obj = "Подъезжай на машине к старту"
		if Story.in_marker(D.start.x, D.start.y, 70, true, 120):
			Story.begin_race(m)
		return
	if m.stage == 1:
		# отсчёт: все стоят
		m.t += dt
		for c in [G.player.car] + m.cars:
			if c:
				c.vx *= 0.8
				c.vy *= 0.8
		var n = 3 - floor(m.t)
		if n != D.lastN:
			D.lastN = n
			if n > 0:
				Snd.countdown(false)
		if m.t >= 3:
			m.stage = 2
			m.t = 0
			Snd.countdown(true)
			Story.m_banner = { "text": "ВПЕРЁД!", "sub": "", "col": "#69f0ae", "t": 0, "dur": 1.2 }
		return
	m.t += dt
	m.timer -= dt
	var cps = D.cps
	var k = D.k
	if G.player.state != "driving":
		D.outT = U.gor(D, "outT", 0) + dt
		if D.outT > 12:
			return Story.fail_mission(m, "Ты бросил гонку")
	else:
		D.outT = 0
	if m.timer <= 0:
		return Story.fail_mission(m, "Время вышло")
	var P = G.player.car if G.player.car and G.player.state == "driving" else G.player
	if U.dist2(P.x, P.y, cps[k].x, cps[k].y) < 80 * 80:
		D.k += 1
		Snd.checkpoint()
		if D.k >= len(cps):
			var place = 1 + len(m.cars.filter(func(c): return c.racer.done if c.racer else c.racer))
			if place == 1:
				return Story.complete_mission(m, { "note": U.cat("время ", U.to_fixed(m.t, 1), " с") })
			return Story.fail_mission(m, U.cat("Ты пришёл ", place, "-м"))
	var kk = min(D.k, len(cps) - 1)
	m.target = { "x": U.at(cps, kk).x, "y": U.at(cps, kk).y, "r": 70, "col": "#ffffff" if kk == len(cps) - 1 else "#4fc3f7", "icon": "finish" if kk == len(cps) - 1 else "cp", "num": kk + 1, "next": U.at(cps, kk + 1) }
	# место в гонке
	var ahead = 0
	for c in m.cars:
		if c.racer and (U.g(c.racer, "done") or c.racer.k > D.k or c.racer.k == D.k and U.dist2(c.x, c.y, U.at(cps, kk).x, U.at(cps, kk).y) < U.dist2(P.x, P.y, U.at(cps, kk).x, U.at(cps, kk).y)):
			ahead += 1
	D.place = ahead + 1
	m.obj = U.cat("Чекпойнт ", min(D.k + 1, len(cps)), "/", len(cps), "  •  место ", D.place, "/", len(m.cars) + 1)

func turf_start(m):
	var g = m.o.gang
	# квартал банды поближе к игроку (сюжет — граничащий с Розами)
	var best = null
	var bd = 1e12
	for i in range(G.CELLS):
		for j in range(G.CELLS):
			if Gangs.turf[i][j] != g or Gangs.is_special_cell(i, j):
				continue
			var w = U.dist2(i * G.PITCH + 180, j * G.PITCH + 180, G.player.x, G.player.y)
			if U.g(m, "story"):
				var adj = false
				for _e in [[1, 0], [-1, 0], [0, 1], [0, -1]]:
					var a = _e[0]
					var b = _e[1]
					if U.at(Gangs.turf, i + a) and U.at(U.at(Gangs.turf, i + a), j + b) == "roses":
						adj = true
				if adj:
					w *= 0.2
			if w < bd:
				bd = w
				best = { "i": i, "j": j }
	if not best:
		var b = Gangs.cell_of(G.player.x, G.player.y)
		best = b
	m.data.cell = best
	var r = Gangs.block_rect(best.i, best.j)
	m.data.center = { "x": r.x + G.BLOCK / 2.0, "y": r.y + G.BLOCK / 2.0 }
	var sp = Gangs.sidewalk_of(best.i, best.j, G.player.x, G.player.y, 0)
	m.target = { "x": sp.x, "y": sp.y, "r": 40, "col": U.at(Gangs.GANGS, g).col, "icon": "skull" }
	m.obj = U.cat("Езжай в квартал ", U.at(Gangs.GANGS, g).gen)
	if Gangs.gang_war:
		Gangs.end_war()

func turf_update(m, dt):
	var D = m.data
	var g = m.o.gang
	var dc = U.hyp(G.player.x - D.center.x, G.player.y - D.center.y)
	if m.stage == 0:
		if dc < 620:
			m.stage = 1
			m.hostile.append(g)
			var n1 = ceil(m.o.n / 2.0)
			var n2 = m.o.n - n1
			m.crew = Gangs.spawn_crew(D.cell.i, D.cell.j, g, n1, G.player) + Gangs.spawn_crew(D.cell.i, D.cell.j, g, n2, { "x": 2 * D.center.x - G.player.x, "y": 2 * D.center.y - G.player.y })
			for p in m.crew:
				p.missionCrew = true
				if randf() < 0.35:
					p.gw = U.choice(["uzi", "ak", "sawnoff"])
			# союзники из Роз
			if Story.story.ch >= 3 and Gangs.turf.any(func(col): return col.has("roses")):
				var al = Gangs.spawn_crew(Gangs.cell_of(G.player.x, G.player.y).i, Gangs.cell_of(G.player.x, G.player.y).j, "roses", 2, G.player)
				for p in al:
					p.warPt = { "x": D.center.x + U.rand(-60, 60), "y": D.center.y + U.rand(-60, 60) }
					p.home = p.warPt
			Hud.toast(U.cat(U.at(Gangs.GANGS, g).name, " заметили тебя!"))
		return
	var left = len(m.crew.filter(func(p): return G.peds.has(p) and p.state != "downed"))
	m.obj = U.cat("Выбей бойцов ", U.at(Gangs.GANGS, g).gen, ": осталось ", left)
	var alive = m.crew.filter(func(p): return G.peds.has(p) and p.state != "downed")
	var near = alive.reduce(func(a, b): return a if U.dist2(a.x, a.y, G.player.x, G.player.y) < U.dist2(b.x, b.y, G.player.x, G.player.y) else b) if len(alive) else null
	m.target = { "x": near.x, "y": near.y, "r": 0, "col": U.at(Gangs.GANGS, g).col, "icon": "skull", "enemy": true } if near else null
	if dc > 1150:
		return Story.fail_mission(m, "Ты покинул район")
	if left == 0:
		Gangs.capture_turf(D.cell, "roses", true)
		U.at(Gangs.GANGS, g).hate = 1.4
		return Story.complete_mission(m, { "note": "квартал перешёл к Розам" })

func heist_start(m):
	m.target = { "x": G.bank.doorX, "y": G.bank.doorY + 22, "r": 26, "col": "#ffd54f", "icon": "cash" }
	m.obj = "Войди в банк"

func heist_update(m, dt):
	var D = m.data
	var door = { "x": G.bank.doorX, "y": G.bank.doorY + 22 }
	if m.stage == 0:
		if G.player.state == "foot" and Story.at_point(door, 26):
			m.stage = 1
			D.prog = 0
			Snd.alarm()
			G.wanted = max(G.wanted, 2)
			G.crime_cd = 8
			Hud.toast("Тревога! Хранилище вскрывается...")
			for p in G.peds:
				if not p.cop and not p.gang and U.dist2(p.x, p.y, door.x, door.y) < 300 * 300:
					Damage.ped_flee(p, door.x, door.y)
		elif G.player.state != "foot" and U.hyp(G.player.x - door.x, G.player.y - door.y) < 120:
			m.obj = "Выйди из машины и войди в банк"
		else:
			m.obj = "Войди в банк"
		return
	if m.stage == 1:
		var inside = G.player.state == "foot" and U.dist2(G.player.x, G.player.y, door.x, door.y) < 75 * 75
		if inside:
			D.prog += dt / m.o.hold
		D.alarmT = U.gor(D, "alarmT", 0) - dt
		if D.alarmT <= 0:
			D.alarmT = 1.1
			Snd.alarm()
		if D.prog > 0.45 and G.wanted < 3:
			G.wanted = 3
			G.crime_cd = 8
			Hud.toast("Уровень розыска повышен!")
		m.obj = U.cat("Вскрываем хранилище... ", round(D.prog * 100), "%") if inside else "Вернись к хранилищу!"
		m.target = { "x": door.x, "y": door.y, "r": 75, "col": "#ffd54f", "icon": "cash", "prog": D.prog }
		if D.prog >= 1:
			m.stage = 2
			G.wanted = 4
			G.crime_cd = 10
			for k in range(14):
				Fx.spawn_particles(door.x + U.rand(-20, 20), door.y, 1, { "type": "debris", "color": "#7CFC00", "spMin": 40, "spMax": 200, "lifeMin": 0.6, "lifeMax": 1.2, "sMin": 3, "sMax": 6, "grav": 260 })
			Snd.coin()
			Hud.toast("Деньги у тебя! Беги к гаражу Винни!")
			G.player.bag = true
		return
	var g = Special.garage_drop()
	m.obj = "Уйди от погони и ворвись в гараж Винни"
	m.target = { "x": g.x, "y": g.y, "r": 50, "col": "#ffa726", "icon": "garage" }
	if G.garage:
		G.garage.doorOpen = U.hyp(G.player.x - g.x, G.player.y - g.y) < 300
	if Story.in_marker(g.x, g.y, 50, false, 200):
		if G.player.car:
			Story.garage_take_car(G.player.car)
		else:
			G.wanted = 0
		G.player.bag = false
		return Story.complete_mission(m, { "note": "копы остались с носом" })

