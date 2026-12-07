## WeaponDraw — оружие в руках и снаряды (вид сверху), огонь, лазерный прицел.
extends Node

# ----- отрисовка оружия в руках (вид сверху, локальные координаты человека) -----
func draw_held_top(w, x0, y):
	var t = w.top
	G.ctx.fill_style = t.c
	G.ctx.rr(x0, y - t.w / 2.0, t.len, t.w, min(1.5, t.w / 2.0))
	G.ctx.fill()
	G.ctx.fill_style = "rgba(255,255,255,0.18)"
	G.ctx.fill_rect(x0 + 1, y - t.w / 2.0 + 0.5, t.len - 2, 0.9)
	var fx = x0 + t.len
	if w.id == "rpg":
		G.ctx.fill_style = "#33691e"
		G.ctx.begin_path()
		G.ctx.move_to(fx, y - 4)
		G.ctx.line_to(fx + 7, y)
		G.ctx.line_to(fx, y + 4)
		G.ctx.close_path()
		G.ctx.fill()
		G.ctx.fill_style = "#3e2723"
		G.ctx.fill_rect(x0 + 9, y - t.w / 2.0 - 2, 3, 2)
	elif w.id == "minigun":
		var ph = G.time * 50 * G.player.spin
		G.ctx.fill_style = "#757575"
		for i in range(3):
			G.ctx.fill_rect(fx, y + sin(ph + i * 2.1) * 2.2 - 0.8, 8, 1.6)
		G.ctx.fill_style = "#b8860b"
		G.ctx.fill_rect(x0 + 4, y + t.w / 2.0, 5, 3)
	elif w.id == "gravity":
		G.ctx.fill_style = U.cat("rgba(0,229,255,", 0.5 + sin(G.time * 10) * 0.3, ")")
		G.ctx.begin_path()
		G.ctx.arc(fx + 1, y, 3.2, 0, TAU)
		G.ctx.fill()
	elif w.id == "flamer":
		G.ctx.fill_style = "#616161"
		G.ctx.fill_rect(fx, y - 1.2, 5, 2.4)
		G.ctx.fill_style = "#ffab00" if randf() < 0.5 else "#ff6d00"
		G.ctx.begin_path()
		G.ctx.arc(fx + 5.5, y, 1.4, 0, TAU)
		G.ctx.fill()
	elif w.id == "sniper":
		G.ctx.fill_style = "#111"
		G.ctx.fill_rect(x0 + 8, y - 1.6, 9, 3.2)
		G.ctx.fill_style = "#4fc3f7"
		G.ctx.fill_rect(x0 + 16.5, y - 1, 1.2, 2)
	elif w.id == "chainsaw":
		G.ctx.fill_style = "#9e9e9e"
		G.ctx.rr(fx - 2, y - 2, 16, 4, 2)
		G.ctx.fill()
		G.ctx.stroke_style = "#424242"
		G.ctx.line_width = 0.8
		G.ctx.set_line_dash([1.5, 1.5])
		G.ctx.line_dash_offset = -G.time * 60
		G.ctx.rr(fx - 1.5, y - 1.6, 15, 3.2, 1.6)
		G.ctx.stroke()
		G.ctx.set_line_dash([])
		G.ctx.fill_style = "#212121"
		G.ctx.fill_rect(x0 + 2, y - 4.5, 8, 2)
	elif w.id == "gl":
		G.ctx.fill_style = "#263238"
		G.ctx.begin_path()
		G.ctx.arc(x0 + 7, y, 3.8, 0, TAU)
		G.ctx.fill()
	elif w.id == "tommy":
		G.ctx.fill_style = "#263238"
		G.ctx.begin_path()
		G.ctx.arc(x0 + 8, y + 3.4, 3, 0, TAU)
		G.ctx.fill()
	elif w.id == "ak":
		G.ctx.fill_style = "#212121"
		G.ctx.begin_path()
		G.ctx.move_to(x0 + 9, y + 1.5)
		G.ctx.line_to(x0 + 12, y + 1.5)
		G.ctx.line_to(x0 + 13, y + 6)
		G.ctx.line_to(x0 + 10.5, y + 6)
		G.ctx.close_path()
		G.ctx.fill()
	elif w.id == "uzi":
		G.ctx.fill_style = "#212121"
		G.ctx.fill_rect(x0 + 4, y + t.w / 2.0, 2.4, 3.5)
	elif w.id == "deagle":
		G.ctx.fill_style = "#616161"
		G.ctx.fill_rect(fx - 4, y - 0.6, 4, 1.2)
	elif w.id == "sawnoff":
		G.ctx.fill_style = "#263238"
		G.ctx.fill_rect(x0 + 4, y - 0.4, t.len - 4, 0.8)

func hand_dot(p, x, y):
	G.ctx.fill_style = p.skin
	G.ctx.begin_path()
	G.ctx.arc(x, y, 2.1, 0, TAU)
	G.ctx.fill()

# поза игрока с оружием: arms — руки до корпуса, after — оружие и кисти поверх
func player_pose(p, arm_sw):
	var w = Weapons.weapon_def()
	if p.handsUp or p.state == "arrested" or w.id == "fists" or p.anim:
		return null
	if w.kind == "melee" and not U.g(w, "top"):
		if w.id == "knife":
			var hx = 6
			var hy = 8
			var a = 0.25
			if p.swingT > 0:
				var k = sin((1 - p.swingT / float(p.swingDur)) * PI)
				hx = lerpf(6, 16, k)
				hy = lerpf(8, 2, k)
				a = lerpf(0.25, 0, k)
			return { "arms": [[-1, arm_sw, -10], [1, hx, hy]], "after": func():
				draw_melee_weapon(w, hx, hy, a)
				hand_dot(p, hx, hy)
			}
		var a = 0.8
		if p.swingT > 0:
			var k = 1 - p.swingT / float(p.swingDur)
			a = lerpf(0.8, -1.5, k / 0.25) if k < 0.25 else lerpf(-1.5, 1.35, U.ease_io((k - 0.25) / 0.75))
		var hx = 3 + cos(a) * 8
		var hy = sin(a) * 8
		var hx2 = hx - cos(a) * 3
		var hy2 = hy - sin(a) * 3
		return { "arms": [[-1, hx2, hy2], [1, hx, hy]], "after": func():
			if p.swingT > 0 and p.swingT < p.swingDur * 0.75:
				G.ctx.stroke_style = "rgba(255,255,255,0.28)"
				G.ctx.line_width = 5
				G.ctx.begin_path()
				G.ctx.arc(3, 0, 8 + U.gor(w, "mlen", 12) * 0.8, -1.4, a)
				G.ctx.stroke()
			draw_melee_weapon(w, hx, hy, a)
			hand_dot(p, hx2, hy2)
			hand_dot(p, hx, hy)
		}
	if w.kind == "throw":
		var has = U.at(G.player.ammo, w.id) > 0
		var hx = 3 - arm_sw * 0.5
		var hy = 10
		if p.throwT > 0:
			var k = 1 - p.throwT / 0.3
			hx = lerpf(3, -8, k / 0.35) if k < 0.35 else lerpf(-8, 15, (k - 0.35) / 0.65)
			hy = lerpf(10, 4, k)
		return { "arms": [[-1, arm_sw, -10], [1, hx, hy]], "after": func():
			if has and not (p.throwT > 0.05 and p.throwT < 0.2):
				draw_throw_item(w.id, hx + 1.5, hy)
			hand_dot(p, hx, hy)
		}
	var t = w.top
	var g = Weapons.held_geom(w)
	var x0 = g.x0 - (p.recoil if p.recoil else 0) * (1.8 if U.g(t, "two") else 2.6) + (U.rand(-0.7, 0.7) if U.g(w, "saw") and p.trigHeld else 0)
	var back = null
	var front = null
	if w.id == "rpg":
		back = [x0 + 11, g.y + 1.5]
		front = [x0 + 18, g.y - 1]
	elif U.g(t, "two"):
		back = [x0 + 3, g.y + 0.8]
		front = [min(x0 + t.len * 0.6, 14), g.y - 0.6]
	else:
		back = [x0 + 1.5, g.y + 0.2]
		front = [x0 - 1, g.y - 1.1]
	if U.g(w, "tank"):
		# баллоны огнемёта на спине
		G.ctx.fill_style = "#8d2a1a"
		G.ctx.rr(-9, -6, 5, 5, 2)
		G.ctx.fill()
		G.ctx.rr(-9, 1, 5, 5, 2)
		G.ctx.fill()
	return { "arms": [[-1, front[0], front[1]], [1, back[0], back[1]]], "after": func():
		draw_held_top(w, x0, g.y)
		hand_dot(p, front[0], front[1])
		hand_dot(p, back[0], back[1])
	}

# рука с оружием из окна машины
func draw_drive_by():
	if G.player.state != "driving" or not G.player.car or G.player.driveT <= 0:
		return
	var c = G.player.car
	var a = G.player.driveAng
	var w = Weapons.weapon_def()
	var bx = c.x
	var by = c.y
	var hx = bx + cos(a) * (c.wid * 0.5 + 4)
	var hy = by + sin(a) * (c.wid * 0.5 + 4)
	G.ctx.line_cap = "round"
	G.ctx.stroke_style = G.player.shirt
	G.ctx.line_width = 4.5
	G.ctx.begin_path()
	G.ctx.move_to(bx, by)
	G.ctx.line_to(hx, hy)
	G.ctx.stroke()
	G.ctx.save()
	G.ctx.translate(hx, hy)
	G.ctx.rotate(a)
	G.ctx.scale(People.PERSON_SCALE, People.PERSON_SCALE)
	if U.g(w, "top"):
		draw_held_top(w, -1, 0)
	hand_dot(G.player, 0, 0)
	G.ctx.restore()

func draw_melee_weapon(w, hx, hy, a):
	G.ctx.save()
	G.ctx.translate(hx, hy)
	G.ctx.rotate(a)
	var L = U.gor(w, "mlen", 10)
	if w.id == "bat":
		G.ctx.fill_style = "#3e2723"
		G.ctx.fill_rect(-2, -1, 4, 2)
		G.ctx.fill_style = "#b07a3c"
		G.ctx.begin_path()
		G.ctx.move_to(1, -1)
		G.ctx.line_to(L, -2.2)
		G.ctx.line_to(L, 2.2)
		G.ctx.line_to(1, 1)
		G.ctx.close_path()
		G.ctx.fill()
	elif w.id == "golf":
		G.ctx.fill_style = "#212121"
		G.ctx.fill_rect(-2, -1, 5, 2)
		G.ctx.fill_style = "#cfd8dc"
		G.ctx.fill_rect(2, -0.6, L - 2, 1.2)
		G.ctx.fill_style = "#90a4ae"
		G.ctx.rr(L - 1, -1.5, 3.5, 5, 1)
		G.ctx.fill()
	elif w.id == "knife":
		G.ctx.fill_style = "#3e2723"
		G.ctx.fill_rect(-2, -1.2, 4, 2.4)
		G.ctx.fill_style = "#cfd8dc"
		G.ctx.begin_path()
		G.ctx.move_to(2, -1.4)
		G.ctx.line_to(L, 0)
		G.ctx.line_to(2, 1.4)
		G.ctx.close_path()
		G.ctx.fill()
	elif w.id == "katana":
		G.ctx.fill_style = "#1a1a1a"
		G.ctx.fill_rect(-3, -1, 6, 2)
		G.ctx.fill_style = "#b8860b"
		G.ctx.fill_rect(3, -2, 1.4, 4)
		G.ctx.fill_style = "#eceff1"
		G.ctx.begin_path()
		G.ctx.move_to(4.4, -1)
		G.ctx.line_to(L, -0.3)
		G.ctx.line_to(L - 1, 1)
		G.ctx.line_to(4.4, 1)
		G.ctx.close_path()
		G.ctx.fill()
		if G.player.swingT > 0:
			G.ctx.stroke_style = "rgba(255,255,255,0.35)"
			G.ctx.line_width = 3
			G.ctx.begin_path()
			G.ctx.arc(-hx * 0, 0, L, -0.9, 0.1)
			G.ctx.stroke()
	G.ctx.restore()

func draw_throw_item(id, x, y):
	if id == "grenade":
		G.ctx.fill_style = "#556b2f"
		G.ctx.begin_path()
		G.ctx.arc(x, y, 2.6, 0, TAU)
		G.ctx.fill()
		G.ctx.fill_style = "#9e9e9e"
		G.ctx.fill_rect(x - 0.8, y - 3.6, 1.6, 1.6)
	elif id == "molotov":
		G.ctx.fill_style = "#2e7d32"
		G.ctx.begin_path()
		G.ctx.arc(x, y, 2.6, 0, TAU)
		G.ctx.fill()
		G.ctx.fill_style = "#ffab00" if randf() < 0.5 else "#ff6d00"
		G.ctx.begin_path()
		G.ctx.arc(x + 2.6, y, 1.5, 0, TAU)
		G.ctx.fill()
	else:
		G.ctx.fill_style = "#9e9e9e"
		G.ctx.fill_rect(x - 2.5, y - 2, 5, 4)
		G.ctx.fill_style = "#ff1744" if U.jmod(floor(G.time * 4), 2) else "#550000"
		G.ctx.fill_rect(x + 0.5, y - 1.5, 1.4, 1.4)

func draw_projectiles():
	for p in G.projectiles:
		if p.kind == "rocket":
			G.ctx.save()
			G.ctx.translate(p.x, p.y)
			G.ctx.rotate(p.ang)
			G.ctx.fill_style = "#ffab00" if randf() < 0.5 else "#ff3d00"
			G.ctx.begin_path()
			G.ctx.arc(-9, 0, U.rand(2.5, 4.5), 0, TAU)
			G.ctx.fill()
			G.ctx.fill_style = "#556b2f"
			G.ctx.fill_rect(-7, -2, 10, 4)
			G.ctx.fill_style = "#33691e"
			G.ctx.begin_path()
			G.ctx.move_to(3, -2.6)
			G.ctx.line_to(9, 0)
			G.ctx.line_to(3, 2.6)
			G.ctx.close_path()
			G.ctx.fill()
			G.ctx.restore()
			continue
		var z = p.z if p.z else 0
		G.ctx.fill_style = "rgba(0,0,0,0.3)"
		G.ctx.begin_path()
		G.ctx.ellipse(p.x + 1, p.y + 2, 4, 3, 0, 0, TAU)
		G.ctx.fill()
		var sc = 1 + z / 60.0
		G.ctx.save()
		G.ctx.translate(p.x, p.y - z)
		G.ctx.scale(sc, sc)
		G.ctx.rotate(0 if p.stuck else p.rot)
		if p.kind == "grenade":
			G.ctx.fill_style = "#556b2f"
			G.ctx.begin_path()
			G.ctx.arc(0, 0, 3.4, 0, TAU)
			G.ctx.fill()
			if U.jmod(floor(p.t * (10 if p.t > 1.4 else 4)), 2):
				G.ctx.fill_style = "#ff1744"
				G.ctx.begin_path()
				G.ctx.arc(0, 0, 1.2, 0, TAU)
				G.ctx.fill()
		elif p.kind == "molotov":
			G.ctx.fill_style = "#2e7d32"
			G.ctx.rr(-2, -4, 4, 8, 1.5)
			G.ctx.fill()
			G.ctx.fill_style = "#ffab00" if randf() < 0.5 else "#ff6d00"
			G.ctx.begin_path()
			G.ctx.arc(0, -5, 2, 0, TAU)
			G.ctx.fill()
		elif p.kind == "glnade":
			G.ctx.fill_style = "#37474f"
			G.ctx.rr(-3, -2, 6, 4, 1.5)
			G.ctx.fill()
			G.ctx.fill_style = "#ffb300"
			G.ctx.fill_rect(1.5, -2, 1.5, 4)
		elif p.kind == "c4":
			G.ctx.fill_style = "#9e9e9e"
			G.ctx.fill_rect(-4, -3, 8, 6)
			G.ctx.fill_style = "#424242"
			G.ctx.fill_rect(-4, -0.8, 8, 1.6)
			G.ctx.fill_style = "#ff1744" if U.jmod(floor(G.time * 3), 2) else "#4a0000"
			G.ctx.begin_path()
			G.ctx.arc(2.5, -1.8, 1.1, 0, TAU)
			G.ctx.fill()
		G.ctx.restore()

func draw_flames_and_fires():
	G.ctx.save()
	for f in G.fires:
		var k = clamp(f.t / float(f.max) * 1.5, 0, 1)
		var g = G.ctx.create_radial_gradient(f.x, f.y, 0, f.x, f.y, f.r * 1.3)
		g.add_color_stop(0, U.cat("rgba(255,140,30,", 0.35 * k, ")"))
		g.add_color_stop(1, "rgba(255,60,0,0)")
		G.ctx.fill_style = g
		G.ctx.begin_path()
		G.ctx.arc(f.x, f.y, f.r * 1.3, 0, TAU)
		G.ctx.fill()
	G.ctx.composite = "lighter"
	for f in G.flames:
		var k = f.t / float(f.life)
		var r = 4 + f.t * 26
		G.ctx.fill_style = "rgba(255,220,120,0.55)" if k < 0.3 else "rgba(255,130,30,0.45)" if k < 0.65 else U.cat("rgba(200,50,10,", 0.4 * (1 - k), ")")
		G.ctx.begin_path()
		G.ctx.arc(f.x, f.y, r, 0, TAU)
		G.ctx.fill()
	G.ctx.restore()

# лазерный прицел снайперки
func draw_laser():
	var w = Weapons.weapon_def()
	if not U.g(w, "laser") or G.player.state != "foot" or G.game_state != "playing":
		return
	var a = G.player.angle
	var sx = G.player.x + cos(a) * 28
	var sy = G.player.y + sin(a) * 28
	var ex = sx
	var ey = sy
	for d in range(0, 1400, 10):
		ex = sx + cos(a) * d
		ey = sy + sin(a) * d
		if Phys.point_in_building(ex, ey):
			break
	G.ctx.stroke_style = "rgba(255,40,40,0.55)"
	G.ctx.line_width = 1.2
	G.ctx.begin_path()
	G.ctx.move_to(sx, sy)
	G.ctx.line_to(ex, ey)
	G.ctx.stroke()
	G.ctx.fill_style = "rgba(255,60,60,0.9)"
	G.ctx.begin_path()
	G.ctx.arc(ex, ey, 2.5, 0, TAU)
	G.ctx.fill()

