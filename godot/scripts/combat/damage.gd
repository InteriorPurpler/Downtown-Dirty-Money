## Damage — урон, взрывы, детальные повреждения машин (вмятины, капот, двери, стёкла, дыры).
## Порт раздела «УРОН / ВЗРЫВЫ» (данные; отрисовка повреждений — в CarDraw).
extends Node

const OCT_DIV := [4, 1, 6, 1, 4, 1, 6, 1]

## Кузов — контур из 24 точек (в координатах машины)
func car_shape(c) -> Array:
	if c.get("shape") != null: return c.shape
	var L: float = c.len / 2.0
	var W: float = c.wid / 2.0
	var k := 4.5
	var pts := []
	var oct := [[L, -W + k], [L, W - k], [L - k, W], [-L + k, W], [-L, W - k], [-L, -W + k], [-L + k, -W], [L - k, -W]]
	for e in 8:
		var a = oct[e]
		var b = oct[(e + 1) % 8]
		var ex: float = b[0] - a[0]
		var ey: float = b[1] - a[1]
		var el := U.hyp(ex, ey)
		for q in OCT_DIV[e]:
			var t = float(q) / OCT_DIV[e]
			var nx := -ey / el
			var ny := ex / el
			if q == 0:
				var pe = oct[(e + 7) % 8]
				var px: float = a[0] - pe[0]
				var py: float = a[1] - pe[1]
				var pl := U.hyp(px, py)
				nx = (nx - py / pl) / 2; ny = (ny + px / pl) / 2
				var nl := U.hyp(nx, ny)
				nx /= nl; ny /= nl
			pts.append({ "x": lerpf(a[0], b[0], t), "y": lerpf(a[1], b[1], t), "nx": nx, "ny": ny })
	c.shape = pts
	return pts

func car_dmg_state(c) -> Dictionary:
	if c.get("dmg") == null:
		var dent := []
		dent.resize(car_shape(c).size()); dent.fill(0.0)
		c.dmg = {
			"dent": dent, "hood": 0.0, "hoodOff": false, "front": 0.0, "rear": 0.0,
			"bumperFOff": false, "bumperROff": false, "glassF": 0.0, "glassR": 0.0, "holes": [], "seed": randf() * 100,
			"doors": { -1: { "hp": 1.0, "st": 'ok', "a": 0.0, "v": 0.0 }, 1: { "hp": 1.0, "st": 'ok', "a": 0.0, "v": 0.0 } },
		}
	return c.dmg

## точка удара (мир) → точка на контуре кузова (локально)
func car_hit_local(c, hx: float, hy: float) -> Dictionary:
	var dx: float = hx - c.x
	var dy: float = hy - c.y
	var ca := cos(c.angle)
	var sa := sin(c.angle)
	var lx := dx * ca + dy * sa
	var ly := -dx * sa + dy * ca
	var L: float = c.len / 2.0
	var W: float = c.wid / 2.0
	var k := minf(L / maxf(absf(lx), 0.01), W / maxf(absf(ly), 0.01))
	return { "x": lx * k, "y": ly * k, "d": U.hyp(lx, ly) }

## зона: 'F' перед, 'R' зад, -1 левый (водительский) бок, 1 правый
func car_hit_zone(c, h):
	if absf(h.x) >= c.len / 2.0 - 0.05:
		return 'F' if h.x > 0 else 'R'
	return -1 if h.y < 0 else 1

func door_share(c, h) -> float:
	return 1.0 if h.x > -c.len * 0.22 and h.x < c.len * 0.27 else 0.4

func car_dent_cap(c, pt) -> float:
	return c.len * 0.1 if absf(pt.nx) > 0.9 else c.wid * 0.17

func dent_car(c, h, amt: float) -> void:
	var S := car_shape(c)
	var D: Array = car_dmg_state(c).dent
	for i in S.size():
		var pt = S[i]
		var d2: float = (pt.x - h.x) ** 2 + (pt.y - h.y) ** 2
		if d2 > 1000: continue
		var cap := car_dent_cap(c, pt)
		D[i] = minf(cap, D[i] + amt * exp(-d2 / 150.0) * U.rand(0.7, 1.2))

func hit_door(c, side: int, k: float) -> void:
	var dr = car_dmg_state(c).doors[side]
	if dr.st == 'off' or k <= 0: return
	dr.hp -= k
	if dr.hp <= 0:
		dr.st = 'off'; detach_part(c, 'door', side)
	elif dr.hp < 0.55 and dr.st == 'ok':
		dr.st = 'hang'; dr.a = 0.2; dr.v = 3.0
		if c.driver == G.player: Fx.add_floater(G.player.x, G.player.y - 30, 'Дверь болтается!', '#ffcc80')

func detach_part(c, kind: String, side := 0) -> void:
	var lx := 0.0
	var ly := 0.0
	var len := 0.0
	var wid := 0.0
	if kind == 'door': lx = c.len * 0.035; ly = side * (c.wid / 2.0 + 1); len = c.len * 0.33; wid = 4.5
	elif kind == 'hood': lx = c.len * 0.36; len = c.len * 0.27; wid = c.wid * 0.84
	elif kind == 'bumperF': lx = c.len / 2.0; len = 4; wid = c.wid * 0.96
	else: lx = -c.len / 2.0; len = 4; wid = c.wid * 0.96
	var pt := Phys.car_local(c, lx, ly)
	var na: float = c.angle + PI / 2
	var out := float(side) if kind == 'door' else 0.0
	var fwd := 1.0 if kind == 'bumperF' else (-1.0 if kind == 'bumperR' else 0.0)
	var up := 1.0 if kind == 'hood' else 0.0
	G.car_parts.append({
		"x": pt.x, "y": pt.y, "a": c.angle + U.rand(-0.3, 0.3) + (PI / 2 if kind.begins_with('bumper') else 0.0), "kind": kind, "len": len, "wid": wid,
		"color": '#3a3a3a' if c.wrecked else c.color, "police": c.type == 'police',
		"vx": c.vx * 0.75 + cos(na) * out * U.rand(70, 140) + cos(c.angle) * (fwd * U.rand(40, 110) + up * U.rand(-120, 120)) + U.rand(-30, 30),
		"vy": c.vy * 0.75 + sin(na) * out * U.rand(70, 140) + sin(c.angle) * (fwd * U.rand(40, 110) + up * U.rand(-120, 120)) + U.rand(-30, 30),
		"va": U.rand(-6, 6), "t": 0.0, "h": 1.0 if up else 0.4,
	})
	if G.car_parts.size() > 45: G.car_parts.pop_front()
	Fx.spawn_particles(pt.x, pt.y, 10, { "type": 'spark', "color": '#ffd700', "spMin": 60, "spMax": 240, "lifeMin": 0.15, "lifeMax": 0.5, "sMin": 1.5, "sMax": 3, "grav": 200 })
	Fx.spawn_particles(pt.x, pt.y, 4, { "type": 'debris', "color": '#9aa4ad', "spMin": 40, "spMax": 160, "lifeMin": 0.4, "lifeMax": 1, "sMin": 2, "sMax": 4, "grav": 200 })
	if U.dist2(c.x, c.y, G.player.x, G.player.y) < 600 * 600: Snd.tone(110 if kind == 'door' else 160, 0.18, 'sawtooth', 0.12, 50)
	if c.driver == G.player and kind == 'door': G.floaters = G.floaters.filter(func(f): return f.text != 'Дверь болтается!')
	if c.driver == G.player:
		Fx.add_floater(G.player.x, G.player.y - 34, 'Дверь оторвало!' if kind == 'door' else ('Капот сорвало!' if kind == 'hood' else 'Бампер отвалился!'), '#ffb74d')

func car_damage_detail(c, dmg: float, hx: float, hy: float, kind: String) -> void:
	var d := car_dmg_state(c)
	var r: float = dmg / c.maxHp
	var h := car_hit_local(c, hx, hy)
	if kind == 'blast' and h.d < 10:        # взрыв самой машины: детали разлетаются
		var S := car_shape(c)
		for i in S.size(): d.dent[i] = minf(car_dent_cap(c, S[i]), d.dent[i] + U.rand(1, 3))
		d.glassF = 1.0; d.glassR = 1.0
		if not d.hoodOff and randf() < 0.7:
			d.hoodOff = true; d.hood = 1.5; detach_part(c, 'hood')
		for sd in [-1, 1]:
			if d.doors[sd].st != 'off' and randf() < 0.45: hit_door(c, sd, 9)
			elif d.doors[sd].st == 'ok': hit_door(c, sd, 0.6)
		if not d.bumperFOff and randf() < 0.4:
			d.bumperFOff = true; detach_part(c, 'bumperF')
		if not d.bumperROff and randf() < 0.4:
			d.bumperROff = true; detach_part(c, 'bumperR')
		return
	var z = car_hit_zone(c, h)
	if kind == 'bullet':
		if d.holes.size() < 18: d.holes.append({ "x": h.x, "y": h.y })
		else: d.holes[int(randf() * 18)] = { "x": h.x, "y": h.y }
		if typeof(z) == TYPE_STRING and z == 'F':
			d.glassF = minf(1, d.glassF + 0.07); d.hood += r * 0.4
		elif typeof(z) == TYPE_STRING and z == 'R':
			d.glassR = minf(1, d.glassR + 0.09)
		else: hit_door(c, z, r * 0.9 * door_share(c, h))
		dent_car(c, h, 0.6)
		return
	dent_car(c, h, clampf(r * (22.0 if kind == 'blast' else 30.0), 0, 6))
	if typeof(z) == TYPE_STRING and z == 'F':
		d.front += r; d.hood += r * 2.2; d.glassF = minf(1, d.glassF + r * 1.3)
		if not d.hoodOff and d.hood > 1.3 and dmg > 10 and randf() < 0.5:
			d.hoodOff = true; detach_part(c, 'hood')
		if not d.bumperFOff and d.front > 0.55 and dmg > 8 and randf() < 0.55:
			d.bumperFOff = true; detach_part(c, 'bumperF')
	elif typeof(z) == TYPE_STRING and z == 'R':
		d.rear += r * 2.2; d.glassR = minf(1, d.glassR + r * 1.5)
		if not d.bumperROff and d.rear > 1 and dmg > 8 and randf() < 0.6:
			d.bumperROff = true; detach_part(c, 'bumperR')
	else:
		hit_door(c, z, r * (2.0 if kind == 'blast' else 2.6) * door_share(c, h))
		if h.x > c.len * 0.27: d.hood += r * 0.8          # удар в переднее крыло ведёт и капот
		elif h.x < -c.len * 0.22: d.rear += r * 0.8
	if kind == 'blast':
		hit_door(c, -1, r * 1.3); hit_door(c, 1, r * 1.3); d.hood += r
		d.glassF = minf(1, d.glassF + r * 2); d.glassR = minf(1, d.glassR + r * 2)

## насколько открыт водитель для пули, прилетевшей в точку h (0 — броня кузова)
func car_exposure(c, h) -> float:
	if c.get("dmg") == null: return 0.0
	var z = car_hit_zone(c, h)
	var d = c.dmg
	if typeof(z) == TYPE_STRING and z == 'F': return 0.35 if d.glassF >= 0.85 else 0.0
	if typeof(z) == TYPE_STRING and z == 'R': return 0.25 if d.glassR >= 0.85 else 0.0
	var st: String = d.doors[z].st
	var k := door_share(c, h)
	return (0.8 if st == 'off' else (0.4 if st == 'hang' else 0.0)) * k

func update_car_damage(c, dt: float) -> void:
	var d = c.dmg
	var pvx: float = c.vx if c.get("pvx") == null else c.pvx
	var pvy: float = c.vy if c.get("pvy") == null else c.pvy
	var ax: float = (c.vx - pvx) / maxf(dt, 1e-3)
	var ay: float = (c.vy - pvy) / maxf(dt, 1e-3)
	c.pvx = c.vx; c.pvy = c.vy
	var sa := sin(c.angle)
	var ca := cos(c.angle)
	var sp := U.hyp(c.vx, c.vy)
	var a_lat := clampf(-ax * sa + ay * ca, -2500, 2500)
	for sd in [-1, 1]:
		var dr = d.doors[sd]
		if dr.st != 'hang': continue
		# дверь на передней петле: на поворотах её выносит наружу, встречный поток на скорости прижимает
		dr.v += (-sd * a_lat * 0.0045 - sp * sp * 0.000005 * sin(dr.a) + (0.32 - dr.a) * 3 - dr.v * 1.8 + (randf() - 0.5) * (6 + sp * 0.04)) * dt
		dr.a += dr.v * dt
		if dr.a < 0.04:
			if dr.v < -1.5 and U.dist2(c.x, c.y, G.player.x, G.player.y) < 400 * 400: Snd.tone(140, 0.05, 'square', 0.06, 80)
			dr.a = 0.04; dr.v = -dr.v * 0.35
		if dr.a > 1.35:
			var hard: bool = dr.v > 2.6
			dr.a = 1.35; dr.v = -dr.v * 0.4
			if hard and randf() < 0.35:
				dr.st = 'off'; detach_part(c, 'door', sd)
		if dr.st == 'hang' and sp > 220 and randf() < dt * 0.025 * sp / 300:
			dr.st = 'off'; detach_part(c, 'door', sd)
	if not c.wrecked and (d.hood > 0.6 or d.front > 0.5) and randf() < dt * 2.5:   # пар из-под капота
		var pt := Phys.car_local(c, c.len * 0.36, U.rand(-4, 4))
		Fx.spawn_particles(pt.x, pt.y, 1, { "type": 'smoke', "color": '#b0bec5', "spMin": 5, "spMax": 25, "lifeMin": 0.3, "lifeMax": 0.7, "sMin": 2, "sMax": 4 })

func update_car_parts(dt: float) -> void:
	var i: int = G.car_parts.size() - 1
	while i >= 0:
		var pt = G.car_parts[i]
		pt.t += dt
		if pt.t > 50:
			G.car_parts.remove_at(i); i -= 1; continue
		var sp := U.hyp(pt.vx, pt.vy)
		if sp > 1:
			pt.x += pt.vx * dt; pt.y += pt.vy * dt; pt.a += pt.va * dt
			var f := exp(-(1.2 if pt.h > 0.05 else 3.2) * dt)
			pt.vx *= f; pt.vy *= f; pt.va *= exp(-3 * dt)
			if pt.h <= 0.05 and sp > 60 and randf() < dt * 20:
				Fx.spawn_particles(pt.x, pt.y, 1, { "type": 'spark', "color": '#ffd700', "spMin": 30, "spMax": 120, "lifeMin": 0.1, "lifeMax": 0.3, "sMin": 1, "sMax": 2, "grav": 200 })
			if Phys.point_in_building(pt.x, pt.y):
				pt.x -= pt.vx * dt * 2; pt.y -= pt.vy * dt * 2; pt.vx *= -0.3; pt.vy *= -0.3
		pt.h = maxf(0, pt.h - dt * 1.6)
		for c in G.cars:   # проезжающие машины пинают обломки
			if absf(c.x - pt.x) > 30 or absf(c.y - pt.y) > 30: continue
			var cs := U.hyp(c.vx, c.vy)
			if cs > 70 and U.dist2(c.x, c.y, pt.x, pt.y) < (c.wid * 0.8) ** 2:
				pt.vx = c.vx * 0.9 + U.rand(-50, 50); pt.vy = c.vy * 0.9 + U.rand(-50, 50); pt.va = U.rand(-9, 9); pt.h = 0.3
				if U.dist2(c.x, c.y, G.player.x, G.player.y) < 500 * 500: Snd.tone(220, 0.06, 'square', 0.07, 120)
		i -= 1

## hx == null — урон без точки удара (огонь и т.п.)
func damage_car(c, dmg: float, by_player := false, hx = null, hy = null, kind := 'crash') -> void:
	if hx != null and dmg > 0.5: car_damage_detail(c, dmg, hx, hy, kind)
	if c.wrecked: return
	var player = G.player
	if by_player or c.driver == player: c.lastPlayerHit = G.time
	c.hp -= dmg
	if c.hp <= 0:
		c.hp = 0; c.wrecked = true
		if c.get("dmg") != null:
			for sd in [-1, 1]:
				if c.dmg.doors[sd].st == 'hang' and randf() < 0.5: hit_door(c, sd, 9)
		if c.driver == player:
			c.driver = null; player.car = null; player.state = 'foot'
			var side := -1.0 if randf() < 0.5 else 1.0
			var sa: float = c.angle + side * PI / 2
			player.x = clampf(c.x + cos(sa) * (c.wid * 0.5 + 14), 16, G.WORLD - 16)
			player.y = clampf(c.y + sin(sa) * (c.wid * 0.5 + 14), 16, G.WORLD - 16)
			player.vx = c.vx * 0.5 + cos(sa) * 140; player.vy = c.vy * 0.5 + sin(sa) * 140
			damage_player(55)
		c.ai = null
		G.stats.carsDestroyed += 1
		var lph: float = -99.0 if c.get("lastPlayerHit") == null else c.lastPlayerHit
		G.pending_booms.append({ "x": c.x, "y": c.y, "t": U.rand(0.05, 0.3), "byPlayer": G.time - lph < 5 })

func damage_player(dmg: float) -> void:
	if G.game_state != 'playing': return
	var player = G.player
	if player.armor > 0:
		var ab := minf(player.armor, dmg * 0.7)
		player.armor -= ab; dmg -= ab
	player.health -= dmg
	player.lastDmg = G.time
	G.cam.shake = minf(16, G.cam.shake + dmg * 0.15)
	if player.health <= 0:
		player.health = 0; Death.game_over('wasted')

func explode(x: float, y: float, radius := 90.0, by_player := false) -> void:
	if radius <= 0: radius = 90.0
	if Story.mission: Story.mission.booms = U.gor(Story.mission, "booms", 0) + 1
	Fx.spawn_particles(x, y, 26, { "type": 'fire', "color": '#ff6b35', "spMin": 40, "spMax": 260, "lifeMin": 0.2, "lifeMax": 0.6, "sMin": 6, "sMax": 16 })
	Fx.spawn_particles(x, y, 18, { "type": 'smoke', "color": '#555555', "spMin": 20, "spMax": 120, "lifeMin": 0.6, "lifeMax": 1.6, "sMin": 10, "sMax": 22 })
	Fx.spawn_particles(x, y, 20, { "type": 'spark', "color": '#ffd700', "spMin": 150, "spMax": 420, "lifeMin": 0.2, "lifeMax": 0.7, "sMin": 2, "sMax": 4, "grav": 300 })
	G.particles.append({ "x": x, "y": y, "vx": 0.0, "vy": 0.0, "life": 0.0, "maxLife": 0.45, "size": 10.0, "color": '#ffffff', "type": 'ring', "grav": 0.0, "rot": 0.0, "vr": 0.0, "maxR": radius * 1.6 })
	G.cam.shake = minf(22, G.cam.shake + 14)
	Snd.explosion(x, y)
	for c in G.cars:
		var d := U.hyp(c.x - x, c.y - y)
		if d < radius + 30:
			damage_car(c, (1 - d / (radius + 30)) * 90, by_player, x, y, 'blast')
			c.vx += (c.x - x) / maxf(d, 1) * 220; c.vy += (c.y - y) / maxf(d, 1) * 220
	for p in G.peds:
		var d := U.hyp(p.x - x, p.y - y)
		if d < radius: knock_ped(p, (p.x - x) / maxf(d, 1) * 260, (p.y - y) / maxf(d, 1) * 260, true, by_player)
		elif d < radius * 2.2: ped_flee(p, x, y)
	for pr in G.props:
		if pr.alive and not Phys.HARD_PROPS.has(pr.type) and U.dist2(pr.x, pr.y, x, y) < (radius * 0.7) ** 2:
			Phys.destroy_prop(pr, null if by_player else { "driver": null })
	var player = G.player
	var pd := U.hyp(player.x - x, player.y - y)
	if pd < radius: damage_player((1 - pd / radius) * 70)
	# хаос засчитывается игроку, только если взрыв — его рук дело
	if by_player and pd < 700:
		Fx.add_combo()
		if Police.nearest_cop_dist() < 700: Fx.add_crime(1)

func knock_ped(p, vx: float, vy: float, by_explosion := false, by_player := false, non_lethal := false) -> void:
	if p.state == 'downed':
		p.vx += vx * 0.5; p.vy += vy * 0.5
		if not p.dead and not non_lethal and (U.hyp(vx, vy) > 250 or by_explosion): p.dead = true
		p.downT = minf(p.downT, 0.5)
		return
	p.state = 'downed'
	p.vx = vx; p.vy = vy
	p.downT = 0.0; p.fallT = 0.0; p.bloodT = 0.0; p.getUpAt = U.rand(2.6, 4.2); p.pose = U.ri(0, 2)
	p.dead = not non_lethal and (U.hyp(vx, vy) > 330 or by_explosion)
	p.fallAngle = atan2(vy, vx) + U.rand(-0.6, 0.6)
	if p.cop:
		p.gunT = 0.0
		if by_player: Fx.add_crime(2 if p.dead else 1)
		if randf() < 0.45: Crates.drop_crate(p.x + U.rand(-10, 10), p.y + U.rand(-10, 10), 'pistol', U.ri(8, 16), 25)   # табельный ствол
	if randf() < 0.75: Fx.spawn_money(p.x, p.y, U.ri(40, 160))
	if randf() < 0.5: Fx.ped_say(p, U.choice(['ААА!', 'Ой!', 'Мама!', 'Помогите!', 'О нет!']))
	Snd.scream(p.x, p.y)
	if p.gang: Gangs.gang_hit(p, by_player)
	for q in G.peds:
		if q != p and U.dist2(q.x, q.y, p.x, p.y) < 160 * 160: ped_flee(q, p.x, p.y)

func ped_flee(p, x: float, y: float) -> void:
	if p.state == 'downed' or p.cop or p.gang: return
	p.state = 'flee'; p.stateT = U.rand(2, 4); p.threatX = x; p.threatY = y
	if randf() < 0.4: Fx.ped_say(p, U.choice(['ААА!', 'Беги!', 'Полиция!', 'Что происходит?!', 'Спасите!']))
