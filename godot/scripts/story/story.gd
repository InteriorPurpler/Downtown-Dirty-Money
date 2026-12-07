## Story — сюжет, контакты, миссии: старт, провал, завершение, маршруты.
extends Node

var story = { "ch": 0, "rep": 0, "done": false }
var mission = null
var dialog = null
var m_banner = null
var route_pts = []
var route_t = 0
var pass_card = null
var phone = { "ring": null, "t": 0, "cd": 45 }
var marker_lock = false
var REP_RANKS = [[0, "Новичок"], [150, "Шестёрка"], [450, "Бегунок"], [900, "Свой человек"], [1600, "Авторитет"], [3000, "Легенда района"]]
var CONTACTS = { "vinnie": { "name": "Винни", "role": "автосервис «Винни Моторс»", "col": "#ffa726", "skin": "#e0ac69", "hair": "#3b2a1a", "shirt": "#6d4c41", "cap": true, "letter": "В" }, "rico": { "name": "Рико", "role": "король уличных гонок", "col": "#4fc3f7", "skin": "#c68642", "hair": "#111111", "shirt": "#0277bd", "cap": false, "letter": "Р" }, "rosa": { "name": "Мама Роза", "role": "глава банды «Розы»", "col": "#f06292", "skin": "#8d5524", "hair": "#2b1b14", "shirt": "#ad1457", "cap": false, "letter": "М" }, "me": { "name": "Ты", "role": "", "col": "#ce93d8", "skin": "#f1c27d", "hair": "#f1c40f", "shirt": "#8e44ad", "cap": true } }
var _filled_CONTACTS = U.fill_keys([CONTACTS])
var CAR_NAMES = { "sport": "спорткар", "sedan": "седан", "van": "фургон", "taxi": "такси" }
var STORY = [{ "giver": "vinnie", "type": "steal", "title": "Первая тачка", "reward": 1200, "rep": 120, "o": { "carType": "sport", "color": "#d50000", "colorName": "красный", "minHp": 0.4 }, "intro": [["vinnie", "Так-так, новенький... Говорят, ты ищешь работу и не задаёшь вопросов."], ["me", "Деньги нужны. Много."], ["vinnie", U.cat("Тогда начнём с простого. Есть клиент — хочет красный спорткар. На ", "восточных улицах один такой стоит без присмотра.")], ["vinnie", "Пригони его в мой гараж. Поцарапаешь — вычту из твоей доли."]], "outro": [["vinnie", "Неплохо, неплохо. Ворота закрылись — копы этот номер больше не увидят."], ["vinnie", "Заходи ещё. И держи телефон включённым — я звоню, когда есть работа."]] }, { "giver": "vinnie", "type": "deliver", "title": "Горячая посылка", "reward": 1800, "rep": 150, "o": { "ambush": "dragons", "time": 1.0 }, "intro": [["vinnie", "Нужно забрать посылку и доставить её одному человеку. Быстро."], ["me", "Что внутри?"], ["vinnie", "Меньше знаешь — дольше живёшь. Говорят, «Драконы» охотятся за ней. Не тормози."]], "outro": [["vinnie", "«Драконы» устроили засаду? Ха! Значит, посылка того стоила."], ["vinnie", "Кстати, тобой интересовался Рико — местный гонщик. Загляни к нему."]] }, { "giver": "rico", "type": "race", "title": "Ночной заезд", "reward": 2500, "rep": 200, "o": { "cps": 9, "rivals": 2, "skill": 0.9 }, "intro": [["rico", "Так это ты угнал «Фурию» у Винни из-под носа? Уважаю."], ["rico", "Посмотрим, как ты водишь. Гонка через весь район: держись чекпойнтов."], ["rico", "Придёшь первым — деньги твои. Бери тачку побыстрее."]], "outro": [["rico", "Чёрт, да ты псих за рулём! Мне такие нравятся."], ["rico", "Мама Роза ищет людей. Скажи, что от меня."]] }, { "giver": "rosa", "type": "turf", "title": "Черепа на нашей улице", "reward": 3000, "rep": 260, "o": { "gang": "skulls", "n": 6 }, "intro": [["rosa", "Рико говорит, ты надёжный. Посмотрим."], ["rosa", "«Черепа» торгуют дрянью рядом с нашими домами. Их бригада засела в квартале на границе."], ["rosa", "Выбей их оттуда — и квартал станет нашим. Розы своих не забывают."]], "outro": [["rosa", "Квартал наш. Мои девочки и парни теперь будут звать тебя братом."], ["rosa", "Но «Драконы» видели, что ты сделал. Будь осторожен."]] }, { "giver": "rosa", "type": "turf", "title": "Ответ Драконам", "reward": 4500, "rep": 320, "o": { "gang": "dragons", "n": 8 }, "intro": [["rosa", "«Драконы» сожгли наш магазин этой ночью. Ответим."], ["rosa", "Их боевики собрались у нашей северной границы. Восемь человек. Хорошо вооружены."], ["me", "Запасусь патронами."], ["rosa", "Возьми лучшее, что есть у Аммо. Я плачу."]], "outro": [["rosa", "Ты сделал то, что мои люди не могли годами."], ["rosa", "Винни звонил. Говорит, у него есть план на большие деньги. Очень большие."]] }, { "giver": "vinnie", "type": "heist", "title": "Грязные деньги", "reward": 25000, "rep": 600, "o": { "hold": 18 }, "intro": [["vinnie", "Центральный банк. В пятницу туда привозят наличку для всего даунтауна."], ["vinnie", "Заходишь, вскрываешь хранилище — нужно секунд двадцать. Сигнализация сработает сразу."], ["rosa", "Мои люди займут копов на соседних улицах. Но погоня будет жёсткой."], ["vinnie", "Ворвёшься ко мне в гараж — ворота закроются, и копы останутся с носом. Удачи, партнёр."]], "outro": [["vinnie", "ХА-ХА! Ты посмотри на это! Мешки с деньгами!"], ["rosa", U.cat("Город теперь знает твоё имя. Даунтаун твой, ", "партнёр.")], ["me", "Это только начало."]] }]
var _filled_STORY = U.fill_keys([STORY, STORY.map(func(d): return d.o)])
# подработки по телефону
var SIDE_JOBS = { "vinnie": [{ "type": "steal", "title": "Угон на заказ" }, { "type": "deliver", "title": "Срочная доставка" }], "rico": [{ "type": "race", "title": "Уличная гонка" }], "rosa": [{ "type": "turf", "title": "Зачистка района" }, { "type": "deliver", "title": "Передача для Роз" }] }

func rep_rank():
	var k = 0
	for i in range(len(REP_RANKS)):
		if story.rep >= REP_RANKS[i][0]:
			k = i
	return k

# сюжет теперь живёт в слоте сохранения; при новой игре — с начала
func load_story():
	story = { "ch": 0, "rep": 0, "done": false }

func save_story():
	Saves.autosave()

# ---------- запуск, завершение, провал ----------
func far_road_point(fx, fy, min_d, max_d):
	# точка на проезжей части (у обочины), подальше от перекрёстков
	for t in range(40):
		var vert = randf() < 0.5
		var idx = U.ri(1, G.CELLS - 1)
		var along = U.rand(90, G.WORLD - 90)
		var m = U.jmod(along, G.PITCH)
		if m < 100 or m > G.PITCH - 100:
			continue
		var side = -1 if randf() < 0.5 else 1
		var off = (G.ROAD / 2.0 - 16) * side
		var x = idx * G.PITCH + off if vert else along
		var y = along if vert else idx * G.PITCH + off
		var d = U.hyp(x - fx, y - fy)
		if d < min_d or d > max_d:
			continue
		if G.cars.any(func(c): return U.dist2(c.x, c.y, x, y) < 60 * 60):
			continue
		var ang = (PI / 2.0 if side > 0 else -PI / 2.0) if vert else PI if side > 0 else 0
		return { "x": x, "y": y, "ang": ang, "vert": vert }
	return { "x": fx + 400, "y": round(fy / float(G.PITCH)) * G.PITCH + 44, "ang": 0, "vert": false }

func sidewalk_point(fx, fy, min_d, max_d):
	for t in range(40):
		var i = U.ri(0, G.CELLS - 1)
		var j = U.ri(0, G.CELLS - 1)
		if Gangs.is_special_cell(i, j):
			continue
		var b = Gangs.block_rect(i, j)
		var cxx = b.x + G.BLOCK / 2.0
		var cyy = b.y + G.BLOCK / 2.0
		var d = U.hyp(cxx - fx, cyy - fy)
		if d < min_d or d > max_d:
			continue
		var s = U.ri(0, 3)
		var J = U.rand(-80, 80)
		var p = { "x": cxx + J, "y": b.y + 13 } if s == 0 else { "x": cxx + J, "y": b.y + G.BLOCK - 13 } if s == 1 else { "x": b.x + 13, "y": cyy + J } if s == 2 else { "x": b.x + G.BLOCK - 13, "y": cyy + J }
		if G.buildings.any(func(B): return p.x > B.x - 8 and p.x < B.x + B.w + 8 and p.y > B.y - 8 and p.y < B.y + B.h + 8):
			continue
		return p
	return { "x": fx + 300, "y": fy }

func start_mission(def):
	var rk = rep_rank()
	var m = { "type": def.type, "title": def.title, "giver": def.giver, "side": not not U.g(def, "side"), "story": def.story, "o": U.assign({}, U.gor(def, "o", {})), "reward": U.gor(def, "reward", 0), "rep": U.gor(def, "rep", 0), "stage": 0, "t": 0, "timer": 0, "obj": "", "target": null, "hostile": [], "crew": [], "cars": [], "data": {} }
	if U.g(m, "side"):
		var base = U.at({ "steal": 900, "deliver": 700, "race": 1400, "turf": 1600 }, m.type)
		m.reward = round(base * (1 + rk * 0.3) * U.rand(0.9, 1.25) / 50.0) * 50
		m.rep = U.at({ "steal": 40, "deliver": 30, "race": 55, "turf": 60 }, m.type)
		if m.type == "steal":
			var t = U.choice(["sport", "sport", "sedan", "van", "taxi"])
			m.o = { "carType": t, "color": U.choice(["#d50000", "#ffd600", "#00c853", "#2962ff", "#212121", "#ff6d00"]), "minHp": 0.35 }
			m.o.colorName = U.at({ "#d50000": "красный", "#ffd600": "жёлтый", "#00c853": "зелёный", "#2962ff": "синий", "#212121": "чёрный", "#ff6d00": "оранжевый" }, m.o.color)
		if m.type == "deliver":
			m.o = { "ambush": U.choice(["skulls", "dragons"]) if randf() < 0.35 else null, "time": U.rand(0.85, 1.05), "fragile": randf() < 0.35 }
		if m.type == "race":
			m.o = { "cps": U.ri(7, 10), "rivals": U.ri(2, 3), "skill": clamp(0.84 + rk * 0.025, 0.84, 0.97) }
		if m.type == "turf":
			m.o = { "gang": "skulls" if randf() < 0.5 else "dragons", "n": U.ri(5, 7) }
	m.maxW = G.wanted
	m.booms = 0
	m.jacks = 0  # статистика для итоговой карточки
	mission = m
	U.at(MissionTypes.MT, m.type).start.call(m)
	Snd.mission_start()
	m_banner = { "text": U.cat(m.title).to_upper(), "sub": U.cat(U.at(CONTACTS, m.giver).name, " • ", m.obj), "col": U.at(CONTACTS, m.giver).col, "t": 0, "dur": 3.2 }

func cleanup_mission(m):
	for c in m.cars:
		if c.ai == "racer":
			c.ai = null
			c.stopping = true
		c.missionCar = false
	for p in m.crew:
		p.missionCrew = false
	if G.garage:
		G.garage.doorOpen = false

func complete_mission(m, extra):
	var pay = m.reward
	if extra and U.g(extra, "payK"):
		pay = round(pay * extra.payK / 10.0) * 10
	G.money += pay
	G.stats.earned += pay
	story.rep += m.rep
	cleanup_mission(m)
	mission = null
	marker_lock = true
	phone.cd = U.rand(35, 70)
	Fx.add_floater(G.player.x, G.player.y - 30, U.cat("+$", pay), "#7CFC00")
	# итоговая карточка как в роликах: награда, репутация, время, розыск, взрывы / машины
	var mw = max(U.gor(m, "maxW", 0), G.wanted)
	var tm = floor(U.gor(m, "t0", 0))
	var rows = [["Награда", U.cat("+", U.fmt_money(pay)), "#7CFC00"], ["Репутация", U.cat("+", m.rep), "#ffd54f"], ["Время миссии", U.cat(floor(tm / 60.0), ":", U.pad_start(U.cat(U.jmod(tm, 60)), 2, "0"))], ["Максимальный розыск", U.cat(mw, " из 5") if mw else "чисто", "#ff8a80" if mw >= 3 else "#ffffff"], ["Взрывов / машин сменено", U.cat(U.gor(m, "booms", 0), " / ", U.gor(m, "jacks", 0))]]
	if extra and U.g(extra, "note"):
		rows.append(["Итог", extra.note, "#82b1ff"])
	m_banner = null
	pass_card = { "t": 0, "dur": OutroMusic.LEN, "title": m.title, "col": U.at(CONTACTS, m.giver).col if U.at(CONTACTS, m.giver) else "#ffd54f", "rows": rows }
	Snd.mission_pass(len(rows))
	Fx.check_milestones()
	var rk = rep_rank()
	if U.g(m, "story"):
		var def = STORY[story.ch]
		story.ch += 1
		if story.ch >= len(STORY):
			story.done = true
		save_story()
		U.later(OutroMusic.LEN * 1000 + 250, func():
			if G.game_state != "playing":
				return
			var lines = U.slice(def.outro)
			if U.g(story, "done"):
				lines.append(["me", "Конец истории «Грязные деньги». Город твой — гуляй, хулигань, бери подработки по телефону (J)."])
			Phone.start_dialog(lines)
		)
	else:
		save_story()
	if rep_rank() > rk or U.g(m, "story") and rk != rep_rank():
		U.later(OutroMusic.LEN * 1000 + 600, func(): Hud.toast(U.cat("Новый ранг: ", REP_RANKS[rep_rank()][1], "! Оплата подработок выросла")))

func fail_mission(m, reason):
	cleanup_mission(m)
	mission = null
	marker_lock = true
	story.rep = max(0, story.rep - 10)
	save_story()
	phone.cd = U.rand(45, 80)
	m_banner = { "text": "МИССИЯ ПРОВАЛЕНА", "sub": reason, "col": "#ff5252", "t": 0, "dur": 3.6, "fail": true }
	Snd.mission_fail()

func in_marker(x, y, r, need_car, max_speed):
	if need_car and (G.player.state != "driving" or not G.player.car):
		return false
	if G.player.anim:
		return false
	var P = G.player.car if G.player.state == "driving" and G.player.car else G.player
	if max_speed != null and G.player.state == "driving" and G.player.car and U.hyp(P.vx, P.vy) > max_speed:
		return false
	return U.dist2(P.x, P.y, x, y) < r * r

# пешком или на машине — забрал ли игрок что-то в точке
func at_point(pt, r = null):
	return in_marker(pt.x, pt.y, r if r else 32, false, 230)

# машина заезжает в гараж: ворота закрываются, игрок выходит, копы теряют след
func garage_take_car(c):
	c.driver = null
	c.remove = true
	c.missionCar = false
	G.player.car = null
	G.player.state = "foot"
	G.player.anim = null
	G.player.x = G.garage.doorX - 70
	G.player.y = G.garage.doorY + 22
	G.player.vx = 0
	G.player.vy = 0
	G.player.angle = PI / 2.0
	G.player.moveAng = G.player.angle
	G.wanted = 0
	G.crime_cd = 0
	G.decay_t = 0
	G.busted_meter = 0
	for cc in G.cars:
		if cc.ai == "cop" and U.g(cc, "cop"):
			cc.cop.mode = "leave"
	G.garage.door = 1
	G.garage.doorOpen = false
	Snd.garage()

func begin_race(m):
	var D = m.data
	var pc = G.player.car
	# маршрут — случайная прогулка по перекрёсткам без разворотов и повторов
	var ci = clamp(round(D.start.x / float(G.PITCH)), 1, G.CELLS - 1)
	var cj = clamp(round(D.start.y / float(G.PITCH)), 1, G.CELLS - 1)
	var cps = []
	var seen = {}
	var dir = null
	for n in range(ceili(m.o.cps)):
		var opts = []
		for _e in [[1, 0], [-1, 0], [0, 1], [0, -1]]:
			var di = _e[0]
			var dj = _e[1]
			if dir and di == -dir[0] and dj == -dir[1]:
				continue
			# по 1–3 квартала по прямой
			var L = U.ri(1, 2)
			var ni = ci + di * L
			var nj = cj + dj * L
			if ni < 1 or nj < 1 or ni > G.CELLS - 1 or nj > G.CELLS - 1 or seen.has(U.cat(ni, ",", nj)):
				continue
			opts.append([di, dj, ni, nj])
		if not len(opts):
			break
		# чаще продолжаем прямо — скорость!
		var st = U.find(opts, func(o): return o[0] == dir[0] and o[1] == dir[1]) if dir else dir
		var o = st if st and randf() < 0.45 else U.choice(opts)
		for s in range(1, floori(abs(o[2] - ci) + abs(o[3] - cj)) + 1):
			seen[U.cat(ci + o[0] * s, ",", cj + o[1] * s)] = true
		ci = o[2]
		cj = o[3]
		dir = [o[0], o[1]]
		cps.append({ "x": ci * G.PITCH, "y": cj * G.PITCH })
	D.cps = cps
	D.k = 0
	# соперники рядом со стартом
	var a0 = atan2(cps[0].y - pc.y, cps[0].x - pc.x)
	var ax = cos(a0)
	var ay = sin(a0)
	var slots = [[-60, 0], [0, -32], [-60, -32], [-110, 0]]
	pc.angle = round(a0 / float(PI / 2.0)) * (PI / 2.0)
	pc.vy = 0
	pc.vx = pc.vy
	for r in range(ceili(m.o.rivals)):
		var b = U.at(slots, r)[0]
		var s = U.at(slots, r)[1]
		var lx = -ay
		var ly = ax
		var x = pc.x + ax * b + lx * s * (1 if U.jmod(r, 2) else -1)
		var y = pc.y + ay * b + ly * s * (1 if U.jmod(r, 2) else -1)
		var c = Ent.make_car(clamp(x, 30, G.WORLD - 30), clamp(y, 30, G.WORLD - 30), pc.angle, "sport", U.choice(["#00e5ff", "#ff4081", "#76ff03", "#ffea00", "#e040fb"]))
		c.ai = "racer"
		c.occupant = Traffic.random_look()
		c.missionCar = true
		c.racer = { "k": 0, "done": false, "skill": m.o.skill * U.rand(0.95, 1.04), "stuckT": 0, "revT": 0 }
		G.cars.append(c)
		m.cars.append(c)
	m.stage = 1
	m.t = 0
	m.timer = 40 + len(cps) * 13
	# мешающий трафик у старта убираем
	G.cars = G.cars.filter(func(c): return not (c.ai == "traffic" and U.dist2(c.x, c.y, pc.x, pc.y) < 140 * 140))

func update_racer(c, dt):
	var R = c.racer
	var m = mission
	if not m or m.type != "race" or m.stage < 2:
		Cars.update_car(c, dt, { "throttle": 0, "brake": true, "steer": 0, "handbrake": false, "noReverse": true })
		return
	var cps = m.data.cps
	if U.g(R, "done"):
		Cars.update_car(c, dt, { "throttle": 0, "brake": true, "steer": 0, "handbrake": false, "noReverse": true })
		return
	var cp = U.at(cps, R.k)
	if U.dist2(c.x, c.y, cp.x, cp.y) < 70 * 70:
		R.k += 1
		if R.k >= len(cps):
			R.done = true
			return
	var tgt = U.at(cps, R.k)
	var nav = Police.cop_nav(c, tgt.x, tgt.y)
	var tx = nav.x
	var ty = nav.y
	var d_t = U.hyp(tx - c.x, ty - c.y)
	# резиновая лента: отставшие разгоняются, лидеры чуть притормаживают
	var my_k = m.data.k
	var lead = R.k - my_k
	var want = G.CAR_TYPES.sport.max * R.skill * (0.88 if lead > 1 else 1.08 if lead < -1 else 1) * (1 - World.weather.rainK * 0.12)
	var nxt = U.at(cps, R.k + 1)
	if nxt and d_t < 170:
		var turn = abs(U.ang_diff(atan2(nxt.y - tgt.y, nxt.x - tgt.x), atan2(tgt.y - c.y, tgt.x - c.x)))
		if turn > 0.6:
			want = min(want, 230)
	if U.g(nav, "turn") and d_t < 160:
		want = min(want, 220)
	var ad = U.ang_diff(atan2(ty - c.y, tx - c.x), c.angle)
	var throttle = 1
	var brake = false
	var hb = false
	if c.speed > want + 30:
		brake = true
		throttle = 0
	elif c.speed > want - 15:
		throttle = 0.4
	if abs(ad) > 1.0 and c.speed > 200:
		hb = true
	if R.revT > 0:
		R.revT -= dt
		Cars.update_car(c, dt, { "throttle": 0, "brake": true, "steer": -clamp(ad * 2.4, -1, 1), "handbrake": false, "noReverse": false })
		return
	Cars.update_car(c, dt, { "throttle": throttle, "brake": brake, "steer": clamp(ad * 2.6, -1, 1), "handbrake": hb, "noReverse": true })
	if c.speed < 20 and throttle > 0.5:
		R.stuckT += dt
		if R.stuckT > 1:
			R.stuckT = 0
			R.revT = 0.8
	else:
		R.stuckT = 0

# ---------- основной апдейт миссий ----------
func update_missions(dt):
	if m_banner:
		m_banner.t += dt
		if m_banner.t > m_banner.dur:
			m_banner = null
	if G.garage:
		G.garage.door = clamp(G.garage.door + (dt * 2 if U.g(G.garage, "doorOpen") else -dt * 1.2), 0, 1)
	Phone.update_phone(dt)
	if pass_card:
		pass_card.t += dt
		if pass_card.t > pass_card.dur:
			pass_card = null
	if mission:
		mission.maxW = max(U.gor(mission, "maxW", 0), G.wanted)
		U.at(MissionTypes.MT, mission.type).update.call(mission, dt)
		if mission:
			mission.t0 = U.gor(mission, "t0", 0) + dt
	elif story.ch < len(STORY):
		var def = STORY[story.ch]
		var cp = Special.contact_pos(def.giver)
		# после миссии маркер срабатывает, только если отойти и вернуться
		if marker_lock:
			if U.hyp(G.player.x - cp.x, G.player.y - cp.y) > 90:
				marker_lock = false
		elif not G.player.anim and G.wanted == 0 and in_marker(cp.x, cp.y, 30, false, 80):
			var C = U.at(CONTACTS, def.giver)
			m_banner = null
			Phone.start_dialog(def.intro, func(): return start_mission(U.assign({ "story": true }, def)))
			null
	route_t -= dt
	if route_t <= 0:
		route_t = 0.4
		route_pts = compute_route()

func mission_target_pos():
	if mission:
		var T = mission.target
		if not T:
			return null
		if U.g(T, "car"):
			return { "x": T.car.x, "y": T.car.y }
		return { "x": T.x, "y": T.y }
	if story.ch < len(STORY):
		return Special.contact_pos(STORY[story.ch].giver)
	return null

# маршрут по дорогам до цели (как навигатор) — пунктир на асфальте
func compute_route():
	var T = mission_target_pos()
	if not T or G.game_state != "playing":
		return []
	var P = G.player.car if G.player.state == "driving" and G.player.car else G.player
	if U.hyp(T.x - P.x, T.y - P.y) < 200:
		return []
	var pts = [{ "x": P.x, "y": P.y }]
	var s = { "x": P.x, "y": P.y }
	for n in range(26):
		var nv = Police.cop_nav(s, T.x, T.y)
		if U.hyp(nv.x - s.x, nv.y - s.y) < 2:
			break
		s.x = nv.x
		s.y = nv.y
		pts.append({ "x": s.x, "y": s.y, "nx": null, "ny": null })
		if nv.x == T.x and nv.y == T.y:
			break
	return pts

func init_missions():
	load_story()
	mission = null
	dialog = null
	m_banner = null
	pass_card = null
	route_pts = []
	phone = { "ring": null, "t": 0, "cd": 40 }

func request_job():
	if mission:
		Hud.toast("Сначала закончи текущее задание")
		return
	if U.g(phone, "ring"):
		return
	if G.wanted > 0:
		Hud.toast("С копами на хвосте никто не даст работу")
		return
	if story.ch < 1:
		Hud.toast("Сначала познакомься с Винни — маркер «В»")
		return
	Phone.phone_ring()

