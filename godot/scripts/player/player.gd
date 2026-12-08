## Player — игрок: ходьба, посадка/высадка с анимацией, пули.
extends Node

func door_point(c, side, out):
	return Phys.car_local(c, -c.len * 0.15, side * (c.wid / 2.0 + out))

func seat_point(c, side):
	return Phys.car_local(c, c.len * 0.02, side * c.wid * 0.17)

func pick_door_side(c, prefer):
	for sd in [prefer, -prefer]:
		var d = door_point(c, sd, 12)
		if not Phys.point_in_building(d.x, d.y) and d.x > 10 and d.y > 10 and d.x < G.WORLD - 10 and d.y < G.WORLD - 10:
			return sd
	return prefer

func try_enter_exit():
	if G.game_state == "shop":
		Shop.close_shop()
		return
	if G.game_state != "playing":
		return
	if G.player.anim:
		if G.player.anim.type == "enter" and G.player.anim.phase == "walk":
			cancel_enter()
		return
	if G.player.state == "driving" and G.player.car:
		start_exit()
		return
	if Shop.near_shop():
		Shop.open_shop()
		return
	var best = null
	var bd = 95 * 95
	for c in G.cars:
		if c.wrecked or U.hyp(c.vx, c.vy) > 160:
			continue
		var d2 = U.dist2(c.x, c.y, G.player.x, G.player.y)
		if d2 < bd:
			bd = d2
			best = c
	if best:
		start_enter(best)

func start_enter(c):
	var look = Traffic.car_driver_look(c)
	# водитель за рулём — подходим с его стороны (слева); пустая машина — с ближней свободной стороны
	var side = null
	if look:
		side = pick_door_side(c, -1)
	else:
		var l = door_point(c, -1, 12)
		var r = door_point(c, 1, 12)
		side = pick_door_side(c, -1 if U.dist2(l.x, l.y, G.player.x, G.player.y) <= U.dist2(r.x, r.y, G.player.x, G.player.y) else 1)
	var was_traffic = c.ai == "traffic"
	var was_cop = c.ai == "cop"
	if was_traffic or was_cop and look:
		c.ai = null
		c.stopping = true  # водитель притормаживает
	G.player.anim = { "type": "enter", "car": c, "side": side, "phase": "walk", "t": 0, "look": look, "wasTraffic": was_traffic, "wasCop": was_cop and not not look, "victimCop": not not (look and U.g(look, "cop")) }
	G.player.trigHeld = false

func cancel_enter():
	var A = G.player.anim
	if not A:
		return
	var c = A.car
	if U.g(A, "wasTraffic") and not c.wrecked and c.occupant and not c.driver:
		c.ai = "traffic"
		c.stopping = false
	if U.g(A, "wasCop") and not c.wrecked and c.cop and not U.g(c.cop, "deployed") and not c.driver:
		c.ai = "cop"
		c.stopping = false
	c.doorHold = false
	G.player.anim = null

func finish_enter():
	var A = G.player.anim
	var c = A.car
	if Story.mission:
		Story.mission.jacks = U.gor(Story.mission, "jacks", 0) + 1
	if c.type == "police":
		Fx.add_crime(1)
		Hud.toast("Угон полицейской машины!")
	elif U.g(A, "look"):
		Fx.add_crime(1)
		Hud.toast("Угон автомобиля!")
	for rb in G.roadblocks:
		rb.cars = rb.cars.filter(func(q): return q != c)
	c.ai = null
	c.cop = null
	c.occupant = null
	c.stopping = false
	c.driver = G.player
	c.doorHold = false
	G.player.car = c
	G.player.state = "driving"
	G.player.anim = null
	G.player.x = c.x
	G.player.y = c.y
	Snd.tone(150, 0.08, "square", 0.12, 90)  # хлопок двери

# вытащенный водитель вываливается на асфальт
func eject_victim(A):
	var c = A.car
	var out = door_point(c, A.side, 30)
	var p = Police.make_officer(out.x, out.y) if U.g(A, "victimCop") else Ent.make_ped(clamp(out.x, 20, G.WORLD - 20), clamp(out.y, 20, G.WORLD - 20))
	if not U.g(A, "victimCop"):
		U.assign(p, A.look)
		G.peds.append(p)
	if U.g(A, "victimCop") and c.cop:
		c.cop.deployed = true
	var oa = c.angle + A.side * PI / 2.0
	Damage.knock_ped(p, cos(oa) * 170 - cos(c.angle) * 40, sin(oa) * 170 - sin(c.angle) * 40, false, true, true)
	p.hijacked = true
	p.getUpAt = U.rand(1.4, 2.2)
	Fx.ped_say(p, "Ах ты...!" if U.g(A, "victimCop") else U.choice(["Моя машина!", "Эй!!!", "Помогите, угон!", "Отпусти!"]))
	c.occupant = null
	Snd.punch()
	G.cam.shake = min(8, G.cam.shake + 2)

func start_exit():
	var c = G.player.car
	var spd = U.hyp(c.vx, c.vy)
	if spd > 120:
		# на скорости — выпрыгиваем на ходу, как раньше
		var sd = pick_door_side(c, -1)
		var d = door_point(c, sd, 16)
		G.player.car = null
		G.player.state = "foot"
		c.driver = null
		G.player.x = clamp(d.x, 16, G.WORLD - 16)
		G.player.y = clamp(d.y, 16, G.WORLD - 16)
		G.player.vx = c.vx * 0.3
		G.player.vy = c.vy * 0.3
		Snd.click()
		return
	var side = pick_door_side(c, -1)
	c.driver = null
	c.stopping = true
	c.doorHold = true
	c.doorSide = side
	G.player.car = null
	G.player.state = "foot"
	G.player.vx = 0
	G.player.vy = 0
	var sp = seat_point(c, side)
	G.player.x = sp.x
	G.player.y = sp.y
	G.player.anim = { "type": "exit", "car": c, "side": side, "phase": "open", "t": 0 }
	Snd.click()

func update_car_anim(dt):
	var A = G.player.anim
	var c = A.car
	A.t += dt
	G.player.animSpeed = 0
	G.player.punchT -= dt
	var face_in = c.angle - A.side * PI / 2.0  # лицом к машине
	if A.type == "enter":
		if c.wrecked or G.cars.find(c) < 0 or A.phase == "walk" and (A.t > 3.5 or U.hyp(c.vx, c.vy) > 200 or c.driver and c.driver != G.player):
			cancel_enter()
			return
		if A.phase != "walk":
			c.vx *= exp(-10 * dt)
			c.vy *= exp(-10 * dt)
		if A.phase == "walk":
			var inp = Inp.move_input()
			if A.t > 0.25 and U.hyp(inp.x, inp.y) > 0.5:
				# игрок пошёл в другую сторону — передумал
				var dp = door_point(c, A.side, 12)
				if inp.x * (dp.x - G.player.x) + inp.y * (dp.y - G.player.y) < 0:
					cancel_enter()
					return
			var dp = door_point(c, A.side, 12)
			var dx = dp.x - G.player.x
			var dy = dp.y - G.player.y
			var d = U.hyp(dx, dy)
			if d < 5:
				A.phase = "open"
				A.t = 0
				c.doorHold = true
				c.doorSide = A.side
				Snd.tone(420, 0.05, "square", 0.06, 300)
				return
			var sp = min(205, d / dt)
			G.player.vx = dx / float(d) * sp
			G.player.vy = dy / float(d) * sp
			G.player.x += G.player.vx * dt
			G.player.y += G.player.vy * dt
			Phys.collide_buildings(G.player, G.player.r)
			G.player.angle = U.lerp_angle(G.player.angle, atan2(dy, dx), dt * 12)
			G.player.moveAng = atan2(dy, dx)
			G.player.animSpeed = clamp(sp / 70.0, 0, 1.8)
			G.player.walkPhase += dt * sp * 0.115
			return
		var dp = door_point(c, A.side, 12)
		if A.phase == "open":
			G.player.x = dp.x
			G.player.y = dp.y
			G.player.angle = U.lerp_angle(G.player.angle, face_in, dt * 14)
			c.door = min(1, A.t / 0.22)
			if A.t >= 0.24:
				A.t = 0
				A.phase = "pull" if U.g(A, "look") else "in"
				if U.g(A, "look"):
					c.occupant = null
					A.victim = U.assign({ "x": 0, "y": 0, "angle": 0, "animSpeed": 0, "walkPhase": 0, "moveAng": 0, "state": "flee", "gunT": 0, "punchT": 0, "r": 11 }, A.look)
					A.victim.cop = A.victimCop
			return
		if A.phase == "pull":
			var k = clamp(A.t / 0.8, 0, 1)
			# игрок отступает назад вдоль машины, выдёргивая водителя
			var back = Phys.car_local(c, -c.len * 0.15 - 16 * U.ease_io(k), A.side * (c.wid / 2.0 + 12 + 4 * sin(k * PI)))
			G.player.x = back.x
			G.player.y = back.y
			G.player.angle = face_in + A.side * 0.5 * k
			if floor(A.t * 7) != floor((A.t - dt) * 7):
				G.player.punchT = 0.18
			var s0 = seat_point(c, A.side)
			var s1 = Phys.car_local(c, -c.len * 0.02, A.side * (c.wid / 2.0 + 30))
			var e = U.ease_io(k)
			var V = A.victim
			V.x = lerpf(s0.x, s1.x, e) + sin(k * 25) * 1.2
			V.y = lerpf(s0.y, s1.y, e) + cos(k * 23) * 1.2
			V.angle = face_in + PI + sin(G.time * 20) * 0.3
			V.walkPhase += dt * 20
			V.animSpeed = 0.8 * sin(k * PI)
			if A.t > 0.08 and not U.g(A, "yelled"):
				A.yelled = true
				Fx.ped_say(V, U.choice(["А-а-а!", "Что?!", "Не надо!", "Эй!"]))
				Snd.scream()
			if k >= 1:
				eject_victim(A)
				A.victim = null
				A.phase = "in"
				A.t = 0
			return
		if A.phase == "in":
			var k = clamp(A.t / 0.42, 0, 1)
			var sp = seat_point(c, A.side)
			G.player.x = lerpf(dp.x, sp.x, U.ease_io(k))
			G.player.y = lerpf(dp.y, sp.y, U.ease_io(k))
			G.player.angle = U.lerp_angle(face_in, c.angle, k)
			G.player.animSpeed = 0.5 * sin(k * PI)
			G.player.walkPhase += dt * 12
			if k >= 1:
				finish_enter()
			return
	else:
		# высадка
		if G.cars.find(c) < 0:
			G.player.anim = null
			return
		c.vx *= exp(-6 * dt)
		c.vy *= exp(-6 * dt)
		var sp = seat_point(c, A.side)
		var dp = door_point(c, A.side, 14)
		if A.phase == "open":
			G.player.x = sp.x
			G.player.y = sp.y
			G.player.angle = c.angle
			c.door = min(1, A.t / 0.2)
			if A.t >= 0.22:
				A.phase = "out"
				A.t = 0
			return
		var k = clamp(A.t / 0.38, 0, 1)
		G.player.x = lerpf(sp.x, dp.x, U.ease_io(k))
		G.player.y = lerpf(sp.y, dp.y, U.ease_io(k))
		G.player.angle = U.lerp_angle(c.angle, c.angle + A.side * PI / 2.0, k)
		G.player.moveAng = G.player.angle
		G.player.animSpeed = 0.6 * sin(k * PI)
		G.player.walkPhase += dt * 12
		if k >= 1:
			c.doorHold = false
			c.stopping = false
			G.player.anim = null
			Snd.tone(150, 0.08, "square", 0.12, 90)

# игрок во время посадки: в машину «ныряет» под крышу (уменьшаясь и исчезая)
func car_anim_fade():
	var A = G.player.anim
	if not A:
		return 1
	if A.type == "enter" and A.phase == "in":
		return 1 - clamp(A.t / 0.42, 0, 1)
	if A.type == "exit":
		return 0 if A.phase == "open" else clamp(A.t / 0.38, 0, 1)
	return 1

func update_bullets(dt):
	for i in range(len(G.bullets) - 1, -1, -1):
		var b = G.bullets[i]
		var by_cop = b.owner == "cop"
		var npc = by_cop or b.owner == "gang"
		b.life -= dt
		b.x += b.vx * dt
		b.y += b.vy * dt
		var dead = b.life <= 0
		if not dead:
			for bd in Phys.near_buildings(b.x, b.y):
				if b.x > bd.x and b.x < bd.x + bd.w and b.y > bd.y and b.y < bd.y + bd.h:
					Fx.spawn_particles(b.x, b.y, 4, { "type": "spark", "color": "#ffd700", "spMin": 40, "spMax": 160, "lifeMin": 0.1, "lifeMax": 0.4, "sMin": 1.5, "sMax": 3, "grav": 200 })
					dead = true
					break
		# полицейская пуля попадает в игрока / его машину
		if not dead and npc and G.game_state == "playing":
			if G.player.state == "foot" and U.dist2(b.x, b.y, G.player.x, G.player.y) < 13 * 13:
				Damage.damage_player(b.dmg if b.dmg else Police.cop_params().dmg)
				Snd.hurt()
				Fx.spawn_particles(b.x, b.y, 6, { "type": "spark", "color": "#b71c1c", "spMin": 40, "spMax": 140, "lifeMin": 0.15, "lifeMax": 0.4, "sMin": 2, "sMax": 3.5, "grav": 150 })
				dead = true
			elif G.player.state == "driving" and G.player.car:
				var pc = G.player.car
				if U.dist2(b.x, b.y, pc.x, pc.y) < (pc.wid * 0.9 + 4) * (pc.wid * 0.9 + 4):
					# пуля прилетела со стороны без двери / с выбитым стеклом — попадает в водителя
					var ix = b.x - b.vx * 0.02
					var iy = b.y - b.vy * 0.02
					var ex = Damage.car_exposure(pc, Damage.car_hit_local(pc, ix, iy))
					Damage.damage_car(pc, 4, false, ix, iy, "bullet")
					if ex > 0:
						Damage.damage_player((b.dmg if b.dmg else Police.cop_params().dmg) * ex)
						Snd.hurt()
						Weapons.blood(b.x, b.y, 3)
					else:
						Damage.damage_player(1.2)
					Fx.spawn_particles(b.x, b.y, 5, { "type": "spark", "color": "#b71c1c" if ex > 0 else "#ffd700", "spMin": 60, "spMax": 200, "lifeMin": 0.1, "lifeMax": 0.4, "sMin": 1.5, "sMax": 3, "grav": 200 })
					dead = true
		if not dead:
			for p in G.peds:
				if p.state == "downed" or by_cop and p.cop or b.gang and p.gang == b.gang or U.g(b, "hit") and b.hit.has(p):
					continue
				if U.dist2(b.x, b.y, p.x, p.y) < 15 * 15:
					# бойцы банд держат 3 попадания от чужих стволов (перестрелки длятся дольше); игрок валит с одного
					if npc and p.gang:
						p.hp -= 1
					if npc and p.gang and p.hp > 0:
						Weapons.blood(b.x, b.y, 3)
						p.aggro = 6
						p.losT = 0
						dead = true
						break
					if U.g(b, "knock"):
						var v = U.orv(U.hyp(b.vx, b.vy), 1)
						Damage.knock_ped(p, b.vx / float(v) * b.knock, b.vy / float(v) * b.knock, not not U.g(b, "lethal"), not npc)
					else:
						Damage.knock_ped(p, b.vx * 0.35, b.vy * 0.35, false, not npc)
					if not npc:
						if not p.cop:
							Fx.add_crime(1)
						Fx.add_combo()
						G.stats.pedsHit += 1
						Weapons.blood(b.x, b.y, 5)
					if U.nn(b.pierce) > 0:
						b.pierce -= 1
						b.hit = U.gor(b, "hit", [])
						b.hit.append(p)
						continue
					dead = true
					break
		if not dead:
			for c in G.cars:
				if c.wrecked or npc and (c.driver == G.player or by_cop and c.ai == "cop") or not npc and c == G.player.car or U.g(b, "hit") and b.hit.has(c):
					continue
				if U.dist2(b.x, b.y, c.x, c.y) < (c.wid * 0.9 + 6) * (c.wid * 0.9 + 6):
					Damage.damage_car(c, U.gor(b, "carDmg", 7), not npc, b.x - b.vx * 0.02, b.y - b.vy * 0.02, "bullet")
					if not npc and c.ai == "traffic" and randf() < 0.3:
						c.ai = null
					if U.nn(b.pierce) > 0:
						b.pierce -= 1
						b.hit = U.gor(b, "hit", [])
						b.hit.append(c)
						if not npc and c.ai == "cop":
							Fx.add_crime(1)
						continue
					if not npc and c.ai == "cop":
						Fx.add_crime(1)
					Fx.spawn_particles(b.x, b.y, 5, { "type": "spark", "color": "#ffd700", "spMin": 60, "spMax": 200, "lifeMin": 0.1, "lifeMax": 0.4, "sMin": 1.5, "sMax": 3, "grav": 200 })
					dead = true
					break
		if not dead:
			for p in Phys.props_around(b.x, b.y):
				if not p.alive:
					continue
				if U.dist2(b.x, b.y, p.x, p.y) < (p.r + 4) * (p.r + 4):
					if not U.at(Phys.HARD_PROPS, p.type):
						Phys.destroy_prop(p, { "driver": null } if npc else null)
					dead = true
					break
		if dead:
			G.bullets.remove_at(i)

func update_player(dt):
	if G.player.state == "driving" and G.player.car:
		var c = G.player.car
		G.player.x = c.x
		G.player.y = c.y
		G.player.angle = c.angle
		var inp = Inp.move_input()
		var hb = U.orv(not not Inp.key(" "), Inp.touch_btn.brake)
		Snd.skid_level = 0
		Cars.update_car(c, dt, { "throttle": 1 if inp.y < -0.2 else 0, "brake": U.orv(inp.y > 0.2, hb), "steer": inp.x, "handbrake": hb })
		var vf = c.vx * cos(c.angle) + c.vy * sin(c.angle)
		Snd.engine_level = clamp(abs(vf) / float(U.at(G.CAR_TYPES, c.type).max), 0, 1) * (1 if inp.y < -0.2 else 0.45)
		if G.player.car:
			Weapons.update_weapon(dt, true)  # стрельба из окна (drive-by)
		return
	if G.player.anim:
		update_car_anim(dt)
		if G.time - G.player.lastDmg > 6 and G.player.health < 100:
			G.player.health = min(100, G.player.health + 5 * dt)
		return
	var inp = Inp.move_input()
	var run = Inp.key("shift")
	var max_sp = (215 if run else 125) * (0.55 if U.g(Weapons.weapon_def(), "slow") and G.player.trigHeld else 1)
	var accel = 1400
	G.player.vx += inp.x * accel * dt
	G.player.vy += inp.y * accel * dt
	var sp = U.hyp(G.player.vx, G.player.vy)
	if sp > max_sp:
		G.player.vx *= max_sp / float(sp)
		G.player.vy *= max_sp / float(sp)
	if inp.x == 0 and inp.y == 0:
		G.player.vx *= exp(-10 * dt)
		G.player.vy *= exp(-10 * dt)
	G.player.x += G.player.vx * dt
	G.player.y += G.player.vy * dt
	G.player.x = clamp(G.player.x, 16, G.WORLD - 16)
	G.player.y = clamp(G.player.y, 16, G.WORLD - 16)
	Phys.collide_buildings(G.player, G.player.r)
	Phys.collide_props_solid(G.player)
	for c in G.cars:
		var rr = c.wid * 0.7 + G.player.r
		var d2 = U.dist2(c.x, c.y, G.player.x, G.player.y)
		if d2 < rr * rr and d2 > 0.01:
			var d = sqrt(d2)
			G.player.x = c.x + (G.player.x - c.x) / float(d) * rr
			G.player.y = c.y + (G.player.y - c.y) / float(d) * rr
	var mw = Cam.screen_to_world(Inp.mouse.x, Inp.mouse.y)
	var mwx = mw.x
	var mwy = mw.y
	if not Inp.is_touch:
		G.player.angle = atan2(mwy - G.player.y, mwx - G.player.x)
	elif sp > 20:
		G.player.angle = atan2(G.player.vy, G.player.vx)
	if sp > 12:
		G.player.moveAng = atan2(G.player.vy, G.player.vx)
	G.player.animSpeed = clamp(sp / 70.0, 0, 1.8)
	G.player.walkPhase += dt * sp * 0.115
	G.player.punchCd -= dt
	if (Inp.key(" ") or U.g(Inp.touch_btn, "brake")) and G.player.punchCd <= 0:
		# быстрый удар: текущим холодным оружием, иначе кулаком
		var cw = Weapons.weapon_def()
		var mw2 = cw if cw.kind == "melee" else Weapons.WEAPON_BY_ID.fists
		Weapons.do_melee(mw2)
		G.player.punchCd = mw2.cd
	Weapons.update_weapon(dt, false)
	if G.time - G.player.lastDmg > 6 and G.player.health < 100:
		G.player.health = min(100, G.player.health + 5 * dt)

