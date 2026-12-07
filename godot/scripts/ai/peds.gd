## Peds — прохожие: появление, ходьба, бегство, падение и подъём.
extends Node

func spawn_ped(x, y):
	var p = Ent.make_ped(clamp(x, 30, G.WORLD - 30), clamp(y, 30, G.WORLD - 30))
	p.target = City.random_sidewalk_point(p.x, p.y, 60, 420)
	G.peds.append(p)

# ================= ПЕШЕХОДЫ =================
func update_ped(p, dt):
	p.bubbleT -= dt
	if p.bubbleT <= 0:
		p.bubble = null
	if U.nn(p.burnT) > 0 and Weapons.update_burning(p, dt):
		return
	if p.cop and p.state != "downed":
		Police.update_officer(p, dt)
		return
	if p.gang and p.state != "downed":
		Gangs.update_gangster(p, dt)
		return
	if p.state == "downed":
		p.x += p.vx * dt
		p.y += p.vy * dt
		p.vx *= exp(-4 * dt)
		p.vy *= exp(-4 * dt)
		p.animSpeed = 0
		Phys.collide_buildings(p, p.r)
		p.fallT += dt
		p.bloodT += dt
		if not p.dead:
			p.downT += dt
			if U.nn(p.downT) > U.nn(p.getUpAt):
				p.state = "cop" if p.cop else "gang" if p.gang else "walk"
				p.target = City.random_sidewalk_point(p.x, p.y, 80, 400)
				if p.hijacked and not p.cop:
					p.hijacked = false
					Damage.ped_flee(p, G.player.x, G.player.y)
					Fx.ped_say(p, U.choice(["Полиция! Угон!", "Верни машину!", "Бандит!"]))
		return
	var tx = null
	var ty = null
	var sp = null
	if p.state == "flee":
		p.stateT -= dt
		var a = atan2(p.y - p.threatY, p.x - p.threatX) + U.rand(-0.4, 0.4)
		tx = p.x + cos(a) * 100
		ty = p.y + sin(a) * 100
		sp = p.panicSpeed
		if p.stateT <= 0:
			p.state = "walk"
			p.target = City.random_sidewalk_point(p.x, p.y, 80, 400)
	else:
		if not p.target or U.hyp(p.target.x - p.x, p.target.y - p.y) < 10:
			p.target = City.random_sidewalk_point(p.x, p.y, 60, 420)
		tx = p.target.x
		ty = p.target.y
		sp = p.speed * (1 + World.weather.rainK * (0.1 if p.umbrella else 0.45))
		p.chatterT -= dt
		if p.chatterT <= 0:
			p.chatterT = U.rand(6, 18)
			if randf() < 0.4:
				Fx.ped_say(p, U.choice(["Хороший день!", "...", "Куда спешишь?", "Погода супер", "Хм..."]))
	var a = atan2(ty - p.y, tx - p.x)
	p.angle = U.lerp_angle(p.angle, a, dt * 8)
	p.moveAng = a
	p.x += cos(a) * sp * dt
	p.y += sin(a) * sp * dt
	p.animSpeed = clamp(sp / 60.0, 0, 1.6)
	p.walkPhase += dt * sp * 0.115
	Phys.collide_buildings(p, p.r)
	Phys.collide_props_solid(p)
	if p.state == "walk" and randf() < dt * 2:
		for c in G.cars:
			var cs = U.hyp(c.vx, c.vy)
			if cs > 170 and U.dist2(c.x, c.y, p.x, p.y) < 130 * 130:
				var ca = atan2(c.vy, c.vx)
				var pa = atan2(p.y - c.y, p.x - c.x)
				if abs(U.ang_diff(ca, pa)) < 0.5:
					Damage.ped_flee(p, c.x, c.y)
					break
	p.x = clamp(p.x, 16, G.WORLD - 16)
	p.y = clamp(p.y, 16, G.WORLD - 16)

func update_peds(dt):
	for i in range(len(G.peds) - 1, -1, -1):
		var p = G.peds[i]
		if U.dist2(p.x, p.y, G.player.x, G.player.y) > 1200 * 1200:
			G.peds.remove_at(i)
			continue
		update_ped(p, dt)
	if len(G.peds) < 42 and randf() < dt * 3:
		var a = U.rand(0, TAU)
		var d = U.rand(500, 850)
		spawn_ped(G.player.x + cos(a) * d, G.player.y + sin(a) * d)

