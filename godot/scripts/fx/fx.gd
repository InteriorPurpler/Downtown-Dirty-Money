## Fx — частицы, всплывающие тексты, деньги на земле, комбо, цели, розыск за преступления.
## Порт раздела «ЧАСТИЦЫ / ТЕКСТЫ / ДЕНЬГИ».
extends Node

func spawn_particles(x: float, y: float, n: int, o: Dictionary) -> void:
	var P: Array = G.particles
	for i in n:
		if P.size() > 600: P.pop_front()
		var a := U.rand(0, TAU)
		var sp := U.rand(o.get("spMin", 20), o.get("spMax", 120))
		P.append({
			"x": x + U.rand(-4, 4), "y": y + U.rand(-4, 4),
			"vx": cos(a) * sp + o.get("vx", 0.0), "vy": sin(a) * sp + o.get("vy", 0.0),
			"life": 0.0, "maxLife": U.rand(o.get("lifeMin", 0.4), o.get("lifeMax", 1.0)),
			"size": U.rand(o.get("sMin", 3), o.get("sMax", 8)),
			"color": o.get("color", "#888888"), "type": o.get("type", "smoke"), "grav": float(o.get("grav", 0)),
			"rot": U.rand(0, TAU), "vr": U.rand(-8, 8), "maxR": float(o.get("maxR", 0)),
		})

func update_particles(dt: float) -> void:
	var P: Array = G.particles
	var i := P.size() - 1
	while i >= 0:
		var p = P[i]
		p.life += dt
		if p.life >= p.maxLife:
			P.remove_at(i); i -= 1; continue
		p.vy += p.grav * dt
		p.x += p.vx * dt; p.y += p.vy * dt
		p.rot += p.vr * dt
		if p.type == 'smoke':
			p.vx *= 0.98; p.vy *= 0.98; p.size += dt * 10
		i -= 1

func add_floater(x: float, y: float, text: String, color := '#7CFC00') -> void:
	G.floaters.append({ "x": x, "y": y, "text": text, "color": color, "life": 0.0, "maxLife": 1.4 })

func ped_say(p, text: String) -> void:
	p.bubble = text; p.bubbleT = 1.4

func spawn_money(x: float, y: float, val: int) -> void:
	G.pickups.append({ "x": x + U.rand(-14, 14), "y": y + U.rand(-14, 14), "vx": U.rand(-40, 40), "vy": U.rand(-40, 40), "val": val, "t": U.rand(0, TAU) })

func update_pickups(dt: float) -> void:
	var player = G.player
	var i: int = G.pickups.size() - 1
	while i >= 0:
		var m = G.pickups[i]
		m.t += dt * 4
		m.x += m.vx * dt; m.y += m.vy * dt; m.vx *= 0.9; m.vy *= 0.9
		var d := U.hyp(player.x - m.x, player.y - m.y)
		if d < 70 and player.state == 'foot':
			m.x += (player.x - m.x) * dt * 6; m.y += (player.y - m.y) * dt * 6
		if d < 26:
			var gain := int(round(m.val * G.combo.mult))
			G.money += gain; G.stats.earned += gain
			add_floater(m.x, m.y - 10, '+$' + U.cat(gain), '#7CFC00')
			Snd.coin()
			G.pickups.remove_at(i)
			check_milestones()
		i -= 1

func add_combo() -> void:
	var combo = G.combo
	combo.count += 1; combo.timer = 4.0
	var m := mini(5, 1 + int(floor(combo.count / 4.0)))
	if m > combo.mult:
		combo.mult = m; add_floater(G.player.x, G.player.y - 30, 'КОМБО x' + U.cat(m), '#ffd700')

func check_milestones() -> void:
	for ms in G.MILESTONES:
		if G.money >= ms and not G.milestones_hit.has(ms):
			G.milestones_hit[ms] = true
			Hud.toast('Цель достигнута: $' + U.cat(ms) + '! Продолжай хаос!')

func add_crime(n: int) -> void:
	if G.game_state != 'playing': return
	var before := G.wanted
	G.wanted = clampi(G.wanted + n, 0, 5)
	G.crime_cd = 6.0
	if G.wanted > before:
		Hud.toast('Уровень розыска повышен!'); Snd.tone(500, 0.15, 'square', 0.1, 800)
