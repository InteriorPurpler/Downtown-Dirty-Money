## Police — полиция: уровни розыска, патрульные машины, офицеры, кордоны, задержание.
## Порт раздела «ПОЛИЦИЯ».
##  ★      — 1 машина; офицеры выходят и пытаются надеть наручники (не стреляют)
##  ★★     — 2 машины; офицеры стреляют, машины идут на таран
##  ★★★    — 3 машины по 2 офицера; кордоны на дороге впереди игрока
##  ★★★★   — 4 машины; стрельба из окон на ходу
##  ★★★★★  — 5 машин; два кордона сразу, быстрое подкрепление
extends Node

const COP_SHIRT := '#1f3c88'
const COP_PANTS := '#141c30'
const COP_CAP := '#0d1730'
const BUST_TIME := 1.8
var roadblock_cd := 6.0

func cop_params() -> Dictionary:
	var w := G.wanted
	return {
		"cars": w, "officers": 2 if w >= 3 else 1, "shoot": w >= 2, "ram": w >= 2,
		"roadblocks": w >= 3, "maxRoadblocks": 2 if w >= 5 else 1, "carShoot": w >= 4,
		"fireRate": [1.2, 1.2, 1.05, 0.85, 0.7, 0.55][w], "spread": [0.2, 0.2, 0.17, 0.15, 0.13, 0.11][w],
		"dmg": 6 + w,
	}

func los_clear(x1: float, y1: float, x2: float, y2: float) -> bool:
	var n := int(ceil(U.hyp(x2 - x1, y2 - y1) / 18))
	for i in range(1, n):
		var t := float(i) / n
		var x := x1 + (x2 - x1) * t
		var y := y1 + (y2 - y1) * t
		for b in G.buildings:
			if x > b.x and x < b.x + b.w and y > b.y and y < b.y + b.h: return false
	return true

func officer_count() -> int:
	var n := 0
	for p in G.peds:
		if p.cop: n += 1
	return n

func make_officer(x: float, y: float) -> Ent.Ped:
	var p := Ent.make_ped(clampf(x, 20, G.WORLD - 20), clampf(y, 20, G.WORLD - 20))
	p.cop = true; p.state = 'cop'; p.shirt = COP_SHIRT; p.pants = COP_PANTS; p.hair = COP_CAP; p.cap = true
	p.homeCar = null; p.post = null; p.shootCd = U.rand(0.5, 1.2); p.gunT = 0; p.sayT = U.rand(0.5, 2)
	p.strafe = -1 if randf() < 0.5 else 1; p.los = false; p.losT = 0; p.detourT = 0; p.detourS = 1; p.diveT = 0; p.diveA = 0
	G.peds.append(p)
	return p

func cop_fire(sx: float, sy: float, spread: float) -> void:
	var player = G.player
	var pc = player.car if player.state == 'driving' else null
	var tvx: float = pc.vx if pc else player.vx
	var tvy: float = pc.vy if pc else player.vy
	var tx: float = player.x + tvx * 0.18
	var ty: float = player.y + tvy * 0.18
	var a := atan2(ty - sy, tx - sx) + U.rand(-spread, spread)
	var mx := sx + cos(a) * 14
	var my := sy + sin(a) * 14
	G.bullets.append({ "x": mx, "y": my, "vx": cos(a) * 640, "vy": sin(a) * 640, "life": 0.75, "owner": 'cop', "carDmg": null, "knock": null, "pierce": null, "lethal": null, "color": null, "width": null, "hit": null, "gang": null, "dmg": null })
	Fx.spawn_particles(mx, my, 2, { "type": 'flash', "color": '#ffeaa7', "spMin": 10, "spMax": 50, "lifeMin": 0.03, "lifeMax": 0.07, "sMin": 3, "sMax": 6 })
	Snd.cop_shot(clampf(1 - U.hyp(player.x - sx, player.y - sy) / 700, 0.15, 1))

## перемещение офицера с обходом препятствий: упёрся — пробует обойти боком
func officer_move(p, a: float, sp: float, dt: float) -> void:
	if p.detourT > 0:
		p.detourT -= dt; a += p.detourS * 1.15
	var ox: float = p.x
	var oy: float = p.y
	p.x += cos(a) * sp * dt; p.y += sin(a) * sp * dt
	Phys.collide_buildings(p, p.r); Phys.collide_props_solid(p)
	p.x = clampf(p.x, 16, G.WORLD - 16); p.y = clampf(p.y, 16, G.WORLD - 16)
	if sp > 60 and p.detourT <= 0 and U.hyp(p.x - ox, p.y - oy) < sp * dt * 0.3:
		p.detourT = 0.7; p.detourS = -1 if randf() < 0.5 else 1
	p.moveAng = a; p.animSpeed = clampf(sp / 60, 0, 1.8); p.walkPhase += dt * sp * 0.115

func update_officer(p, dt: float) -> void:
	var player = G.player
	p.gunT -= dt; p.shootCd -= dt; p.sayT -= dt; p.losT -= dt
	var dx: float = player.x - p.x
	var dy: float = player.y - p.y
	var d := U.hyp(dx, dy)
	var to_p := atan2(dy, dx)
	var mv_a = null
	var sp := 0.0
	var face = null
	if G.game_state == 'dying':
		# сцена: при аресте окружают и держат на мушке
		var busted: bool = G.death != null and G.death.kind == 'busted'
		if busted and d > 48:
			mv_a = to_p; sp = 95
		face = to_p
		if busted and d < 300: p.gunT = 0.3
	elif G.wanted == 0 or G.game_state != 'playing':
		# отбой — расходятся
		if p.target == null or U.hyp(p.target.x - p.x, p.target.y - p.y) < 12: p.target = City.random_sidewalk_point(p.x, p.y, 200, 600)
		mv_a = atan2(p.target.y - p.y, p.target.x - p.x); sp = 60; face = mv_a
	else:
		var P := cop_params()
		if p.losT <= 0:
			p.los = d < 480 and los_clear(p.x, p.y, player.x, player.y); p.losT = 0.25
		# уклонение от несущейся машины игрока
		var pc = player.car if player.state == 'driving' else null
		if pc != null and p.diveT <= 0:
			var cs := U.hyp(pc.vx, pc.vy)
			var cd := U.hyp(p.x - pc.x, p.y - pc.y)
			if cs > 130 and cd < 150:
				var ca := atan2(pc.vy, pc.vx)
				var rel := U.ang_diff(atan2(p.y - pc.y, p.x - pc.x), ca)
				if absf(rel) < 0.45 and randf() < 0.75:
					p.diveT = 0.45; p.diveA = ca + (1.0 if rel > 0 else -1.0) * PI / 2
					if randf() < 0.4: Fx.ped_say(p, 'Осторожно!')
				elif absf(rel) < 0.45:
					p.diveT = 0.3; p.diveA = -999  # не успел среагировать
		var arrest: bool = player.state == 'foot' and (not P.shoot or d < 90)
		if p.diveT > 0:
			p.diveT -= dt
			if p.diveA != -999:
				mv_a = p.diveA; sp = 240
		elif p.post != null and not arrest:
			# офицер на кордоне: держит позицию и стреляет
			var pd := U.hyp(p.post.x - p.x, p.post.y - p.y)
			if pd > 24:
				mv_a = atan2(p.post.y - p.y, p.post.x - p.x); sp = 110
			face = to_p
			if P.shoot and p.los and d < 420:
				p.gunT = 0.4
				if p.shootCd <= 0:
					cop_fire(p.x, p.y, P.spread); p.shootCd = P.fireRate * U.rand(0.8, 1.3)
			if d > 900: p.post = null
		elif arrest:
			face = to_p
			if d > 24:
				mv_a = to_p; sp = 175
		elif P.shoot and p.los and d < 320:
			# огневая позиция: держим дистанцию 120–230 и смещаемся вбок
			if d > 230:
				mv_a = to_p; sp = 130
			elif d < 120:
				mv_a = to_p + PI; sp = 95
			else:
				mv_a = to_p + p.strafe * PI / 2; sp = 50
				if randf() < dt * 0.5: p.strafe *= -1
			face = to_p; p.gunT = 0.4
			if p.shootCd <= 0:
				cop_fire(p.x, p.y, P.spread); p.shootCd = P.fireRate * U.rand(0.8, 1.3)
		else:
			mv_a = to_p; sp = 170
		if p.sayT <= 0:
			p.sayT = U.rand(3, 6)
			if d < 380 and randf() < 0.6:
				Fx.ped_say(p, U.choice(['Стоять!', 'Руки вверх!', 'Ты арестован!', 'На землю!'] if arrest else ['Полиция!', 'Брось оружие!', 'Огонь!', 'Он здесь!', 'Прикройте!', 'Нужна поддержка!']))
	if mv_a != null: officer_move(p, mv_a, sp, dt)
	else: p.animSpeed = lerpf(p.animSpeed, 0, 1 - exp(-dt * 10))
	if face != null or mv_a != null: p.angle = U.lerp_angle(p.angle, face if face != null else mv_a, dt * 10)

func deploy_officers(c, n: int) -> void:
	for i in n:
		if officer_count() >= 16: break
		var side := 1.0 if i == 0 else -1.0
		var sa: float = c.angle + side * PI / 2
		var o := make_officer(c.x + cos(sa) * (c.wid * 0.5 + 10) + cos(c.angle) * (-6.0 if i else 6.0),
							  c.y + sin(sa) * (c.wid * 0.5 + 10) + sin(c.angle) * (-6.0 if i else 6.0))
		o.homeCar = c; o.angle = sa
		Phys.collide_buildings(o, o.r)
		if i == 0: Fx.ped_say(o, U.choice(['Стоять! Полиция!', 'Руки вверх!', 'Ни с места!']))
	Snd.click()

## Навигация патрульной машины по сетке дорог (манхэттенский маршрут от перекрёстка к перекрёстку).
## Если до цели прямая видимость и недалеко — едем напрямик.
func cop_nav(c, tx: float, ty: float) -> Dictionary:
	if U.hyp(tx - c.x, ty - c.y) < 320 and los_clear(c.x, c.y, tx, ty): return { "x": tx, "y": ty, "turn": false }
	var P := G.PITCH
	var lim := G.ROAD / 2 + 10
	var ci := int(round(c.x / P))
	var cj := int(round(c.y / P))
	var ti := clampi(int(round(tx / P)), 0, G.CELLS)
	var tj := clampi(int(round(ty / P)), 0, G.CELLS)
	var on_v: bool = absf(c.x - ci * P) < lim
	var on_h: bool = absf(c.y - cj * P) < lim
	if on_v and on_h:
		# на перекрёстке: выбираем следующий перекрёсток в сторону цели
		if ti != ci and (tj == cj or absf(tx - c.x) >= absf(ty - c.y)):
			var ni := ci + signi(ti - ci)
			return { "x": ni * P, "y": cj * P, "turn": ni == ti and tj != cj }
		if tj != cj:
			var nj := cj + signi(tj - cj)
			return { "x": ci * P, "y": nj * P, "turn": nj == tj and ti != ci }
		return { "x": tx, "y": ty, "turn": false }
	if on_v:
		if ti == ci: return { "x": ci * P, "y": ty, "turn": false }            # цель на этой же улице
		var dir := U.sgn(ty - c.y)
		if dir == 0: dir = 1
		var ny = (ceil(c.y / P) if dir > 0 else floor(c.y / P)) * P
		return { "x": ci * P, "y": clampf(ny, 0, G.WORLD), "turn": true }
	if on_h:
		if tj == cj: return { "x": tx, "y": cj * P, "turn": false }
		var dir2 := U.sgn(tx - c.x)
		if dir2 == 0: dir2 = 1
		var nx = (ceil(c.x / P) if dir2 > 0 else floor(c.x / P)) * P
		return { "x": clampf(nx, 0, G.WORLD), "y": cj * P, "turn": true }
	# съехали с дороги — возвращаемся на ближайшую
	if absf(c.x - ci * P) < absf(c.y - cj * P): return { "x": ci * P, "y": c.y, "turn": false }
	return { "x": c.x, "y": cj * P, "turn": false }

func new_cop_state(mode := 'chase') -> Obj:
	return Obj.from({ "mode": mode, "t": 0.0, "shootCd": U.rand(0.5, 1.5), "stuckT": 0.0, "revT": 0.0, "stuckN": 0, "deployed": false })

func parked_physics(c, dt: float) -> void:
	if U.hyp(c.vx, c.vy) <= 2:
		c.speed = 0; return
	c.vx *= exp(-3 * dt); c.vy *= exp(-3 * dt)
	c.x += c.vx * dt; c.y += c.vy * dt
	c.speed = U.hyp(c.vx, c.vy)
	Phys.collide_car_buildings(c); Phys.collide_car_props(c)

func spawn_cop() -> void:
	# на дороге за пределами экрана; в погоне на машине — чаще спереди и сбоку
	var player = G.player
	var pc = player.car if player.state == 'driving' else null
	var a := U.rand(0, TAU)
	if pc != null and U.hyp(pc.vx, pc.vy) > 150 and randf() < 0.55: a = atan2(pc.vy, pc.vx) + U.rand(-1, 1)
	var d := U.rand(780, 1000)
	var x := clampf(player.x + cos(a) * d, 60, G.WORLD - 60)
	var y := clampf(player.y + sin(a) * d, 60, G.WORLD - 60)
	if randf() < 0.5: x = clampf(round(x / G.PITCH) * G.PITCH, 20, G.WORLD - 20)
	else: y = clampf(round(y / G.PITCH) * G.PITCH, 20, G.WORLD - 20)
	var c := Ent.make_car(x, y, atan2(player.y - y, player.x - x), 'police', '#ecf0f1')
	c.ai = 'cop'; c.cop = new_cop_state('chase')
	G.cars.append(c)

func update_cop(c, dt: float) -> void:
	if c.cop == null: c.cop = new_cop_state()
	var st = c.cop
	var player = G.player
	st.t += dt; st.shootCd -= dt
	if st.mode == 'block':
		parked_physics(c, dt); return
	if G.game_state != 'playing' and st.mode != 'leave':
		Cars.update_car(c, dt, { "throttle": 0, "brake": true, "steer": 0, "handbrake": false, "noReverse": true }); return
	if G.wanted == 0 and st.mode != 'leave': st.mode = 'leave'
	var P := cop_params()
	var pc = player.car if player.state == 'driving' else null
	var dx: float = player.x - c.x
	var dy: float = player.y - c.y
	var d := U.hyp(dx, dy)
	var tx := 0.0
	var ty := 0.0
	var throttle := 1.0
	var brake := false
	var hb := false
	var want_speed: float = G.CAR_TYPES.police.max
	if st.mode == 'leave':
		tx = c.x - dx; ty = c.y - dy; want_speed = 240
		if d > 1100: c.remove = true
	elif st.mode == 'wait':
		# офицеры работают пешком, машина ждёт
		Cars.update_car(c, dt, { "throttle": 0, "brake": true, "steer": 0, "handbrake": false, "noReverse": true })
		var player_fast: bool = pc != null and U.hyp(pc.vx, pc.vy) > 110
		if d > 420 or (player_fast and d > 200):
			G.peds = G.peds.filter(func(p): return not (p.homeCar == c and p.state == 'cop' and U.dist2(p.x, p.y, c.x, c.y) < 170 * 170))
			st.mode = 'chase'; st.deployed = false; st.t = 0
		return
	elif pc != null:
		if P.ram and d < 280:
			# таран: целимся в машину игрока с небольшим упреждением и не тормозим
			var lead := clampf(d / 600, 0.08, 0.35)
			tx = pc.x + pc.vx * lead; ty = pc.y + pc.vy * lead
		else:
			var lead := clampf(d / 450, 0.2, 1.0)
			tx = player.x + pc.vx * lead; ty = player.y + pc.vy * lead
			if not P.ram and d < 200: want_speed = U.hyp(pc.vx, pc.vy) + 70
	else:
		tx = player.x + player.vx * 0.3; ty = player.y + player.vy * 0.3
		want_speed = clampf((d - 70) * 1.3, 0, G.CAR_TYPES.police.max)
		# рядом с пешим игроком: тормозим и высаживаем офицеров
		if (d < 150 or (d < 280 and c.speed < 20 and st.t > 2)) and not st.deployed:
			brake = true; throttle = 0
			if c.speed < 45:
				deploy_officers(c, P.officers); st.mode = 'wait'; st.deployed = true; return
	# стрельба из окна на ходу
	if st.mode != 'leave' and P.carShoot and d < 280 and st.shootCd <= 0:
		st.shootCd = U.rand(0.45, 0.8)
		if los_clear(c.x, c.y, player.x, player.y): cop_fire(c.x, c.y, P.spread * 1.3)
	if st.mode != 'leave':
		var nav := cop_nav(c, tx, ty)
		if nav.x != tx or nav.y != ty:
			tx = nav.x; ty = nav.y
			# перед поворотом на перекрёстке сбрасываем скорость
			if nav.turn and U.hyp(tx - c.x, ty - c.y) < 160: want_speed = minf(want_speed, 210)
	var ad := U.ang_diff(atan2(ty - c.y, tx - c.x), c.angle)
	var steer := clampf(ad * 2.4, -1, 1)
	if not brake:
		if c.speed > want_speed + 30:
			brake = true; throttle = 0
		elif c.speed > want_speed - 20: throttle = 0.3
	if absf(ad) > 1.1 and c.speed > 220: hb = true
	if absf(ad) > 2.4 and c.speed > 150: brake = true
	# упёрлись — сдаём назад с обратным рулём
	if st.revT > 0:
		st.revT -= dt
		Cars.update_car(c, dt, { "throttle": 0, "brake": true, "steer": -steer, "handbrake": false, "noReverse": false })
		return
	Cars.update_car(c, dt, { "throttle": throttle, "brake": brake, "steer": steer, "handbrake": hb, "noReverse": true })
	if c.speed < 18 and not brake and throttle > 0.5:
		st.stuckT += dt
		if st.stuckT > 0.9:
			st.stuckT = 0; st.revT = 0.9; st.stuckN += 1
			if st.stuckN > 3 and d > 550:
				# совсем застрял далеко от игрока — переставляем на дорогу
				var a := U.rand(0, TAU)
				c.x = clampf(player.x + cos(a) * 800, 60, G.WORLD - 60)
				c.y = clampf(player.y + sin(a) * 800, 60, G.WORLD - 60)
				if randf() < 0.5: c.x = clampf(round(c.x / G.PITCH) * G.PITCH, 20, G.WORLD - 20)
				else: c.y = clampf(round(c.y / G.PITCH) * G.PITCH, 20, G.WORLD - 20)
				c.vx = 0; c.vy = 0; st.stuckN = 0; st.revT = 0
	else:
		st.stuckT = 0
		if c.speed > 120: st.stuckN = 0

## Кордон: две машины поперёк дороги перед перекрёстком впереди игрока + офицеры с оружием
func try_spawn_roadblock() -> bool:
	var player = G.player
	var pc = player.car
	if pc == null or U.hyp(pc.vx, pc.vy) < 120: return false
	var horiz: bool = absf(pc.vx) > absf(pc.vy)
	var sign := U.sgn(pc.vx if horiz else pc.vy)
	var cross: float = player.y if horiz else player.x
	var road_c = round(cross / G.PITCH) * G.PITCH
	if absf(cross - road_c) > G.ROAD / 2 + 10 or road_c <= 0 or road_c >= G.WORLD: return false
	var along: float = player.x if horiz else player.y
	for k in range(1, G.CELLS):
		var ix := k * G.PITCH
		var dd := (ix - along) * sign
		if dd < 650 or dd > 1050: continue
		var pos := ix - sign * (G.ROAD / 2 + 40)
		build_roadblock(pos if horiz else road_c, road_c if horiz else pos, horiz, sign)
		return true
	return false

func build_roadblock(x: float, y: float, horiz: bool, sign: float) -> void:
	var rb := { "x": x, "y": y, "cars": [], "officers": [] }
	for off in [-26, 26]:
		var ang := (PI / 2 if horiz else 0.0) + (0.25 if off > 0 else -0.25)
		var c := Ent.make_car(x if horiz else x + off, y + off if horiz else y, ang, 'police', '#ecf0f1')
		c.ai = 'cop'; c.cop = new_cop_state('block')
		G.cars.append(c); rb.cars.append(c)
	for off in [-50, 50]:
		City.add_prop('cone', x - sign * 22 if horiz else x + off, y + off if horiz else y - sign * 22)
	var n := 3 if G.wanted >= 5 else 2
	for i in n:
		var off := (i - (n - 1) / 2.0) * 34
		var px := x + sign * 36 if horiz else x + off
		var py := y + off if horiz else y + sign * 36
		var o := make_officer(px, py)
		o.post = { "x": px, "y": py }
		o.angle = (PI if sign > 0 else 0.0) if horiz else (-PI / 2 if sign > 0 else PI / 2)
		rb.officers.append(o)
	G.roadblocks.append(rb)
	Hud.toast('Впереди полицейский кордон!')
	Snd.radio()

func nearest_cop_dist() -> float:
	var player = G.player
	var m := INF
	for c in G.cars:
		if c.ai == 'cop' and not (c.cop != null and c.cop.mode == 'leave'): m = minf(m, U.hyp(c.x - player.x, c.y - player.y))
	for p in G.peds:
		if p.cop and p.state == 'cop': m = minf(m, U.hyp(p.x - player.x, p.y - player.y))
	return m

func update_police(dt: float) -> void:
	var player = G.player
	var P := cop_params()
	var chasers := 0
	for c in G.cars:
		if c.ai == 'cop' and not c.wrecked and c.cop != null and c.cop.mode != 'block' and c.cop.mode != 'leave': chasers += 1
	if G.wanted > 0 and chasers < P.cars:
		G.cop_spawn_t -= dt
		if G.cop_spawn_t <= 0:
			spawn_cop(); G.cop_spawn_t = 0.8 if G.wanted >= 4 else 1.4
	# кордоны
	roadblock_cd -= dt
	if P.roadblocks and roadblock_cd <= 0 and player.state == 'driving' and G.roadblocks.size() < P.maxRoadblocks:
		roadblock_cd = (9.0 if G.wanted >= 5 else 14.0) if try_spawn_roadblock() else 1.0
	var i: int = G.roadblocks.size() - 1
	while i >= 0:
		var rb = G.roadblocks[i]
		if U.dist2(rb.x, rb.y, player.x, player.y) > 1300 * 1300:
			G.cars = G.cars.filter(func(c): return not rb.cars.has(c) or c.driver == player)
			G.peds = G.peds.filter(func(p): return not rb.officers.has(p))
			G.roadblocks.remove_at(i)
		i -= 1
	# задержание: пешком — офицер вплотную или стоящая рядом патрульная машина;
	# в машине — почти стоим, а рядом офицер или нас зажали патрульные машины
	var arrest := false
	if G.wanted > 0:
		if player.state == 'foot':
			for p in G.peds:
				if p.cop and p.state == 'cop' and U.dist2(p.x, p.y, player.x, player.y) < 34 * 34:
					arrest = true; break
			if not arrest:
				for c in G.cars:
					if c.ai == 'cop' and c.speed < 70 and U.dist2(c.x, c.y, player.x, player.y) < 55 * 55:
						arrest = true; break
		elif player.car != null and U.hyp(player.car.vx, player.car.vy) < 30:
			var pc = player.car
			for p in G.peds:
				if p.cop and p.state == 'cop' and U.dist2(p.x, p.y, pc.x, pc.y) < 44 * 44:
					arrest = true; break
			if not arrest:
				for c in G.cars:
					if c != pc and c.ai == 'cop' and U.dist2(c.x, c.y, pc.x, pc.y) < 58 * 58:
						arrest = true; break
	if arrest:
		G.busted_meter += dt * (1.0 if player.state == 'foot' else 0.6)
		if G.busted_meter > BUST_TIME: Death.game_over('busted')
	else: G.busted_meter = maxf(0, G.busted_meter - dt * 1.5)
	G.crime_cd -= dt
	if G.crime_cd <= 0 and G.wanted > 0:
		if nearest_cop_dist() > 650:
			G.decay_t += dt
			if G.decay_t > 9:
				G.wanted -= 1; G.decay_t = 0
				if G.wanted == 0: Hud.toast('Полиция потеряла ваш след')
		else: G.decay_t = 0
