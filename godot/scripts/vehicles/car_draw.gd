## CarDraw — отрисовка повреждений машин: вмятины, двери, стёкла.
extends Node

# контур кузова с учётом вмятин (сглажен квадратичными кривыми)
func car_body_path(c):
	var S = Damage.car_shape(c)
	var D = c.dmg.dent if c.dmg else null
	var n = len(S)
	var P = []
	for i in range(n):
		var dd = D[i] if D else 0
		P.append([S[i].x + S[i].nx * dd, S[i].y + S[i].ny * dd])
	G.ctx.begin_path()
	G.ctx.move_to((P[0][0] + P[1][0]) / 2.0, (P[0][1] + P[1][1]) / 2.0)
	for i in range(1, n + 1):
		var a = P[U.jmod(i, n)]
		var b = P[U.jmod(i + 1, n)]
		G.ctx.quadratic_curve_to(a[0], a[1], (a[0] + b[0]) / 2.0, (a[1] + b[1]) / 2.0)
	G.ctx.close_path()
	return P

func seeded(seed_, i):
	var x = sin(seed_ * 12.9898 + i * 78.233) * 43758.5453
	return x - floor(x)

func draw_door_leaf(c, sd, ang, body):
	var hx = c.len * 0.2
	var hy = sd * (c.wid / 2.0 - 1)
	var L = c.len * 0.33
	G.ctx.fill_style = "rgba(15,15,20,0.85)"
	G.ctx.fill_rect(hx - L, -c.wid / 2.0 if sd < 0 else c.wid / 2.0 - 3, L, 3)
	var ex = hx - cos(ang) * L
	var ey = hy + sd * sin(ang) * L
	G.ctx.line_cap = "round"
	G.ctx.stroke_style = "rgba(0,0,0,0.25)"
	G.ctx.line_width = 6
	G.ctx.begin_path()
	G.ctx.move_to(hx + 2, hy + 3)
	G.ctx.line_to(ex + 2, ey + 3)
	G.ctx.stroke()
	G.ctx.stroke_style = "rgba(0,0,0,0.6)"
	G.ctx.line_width = 6
	G.ctx.begin_path()
	G.ctx.move_to(hx, hy)
	G.ctx.line_to(ex, ey)
	G.ctx.stroke()
	G.ctx.stroke_style = body
	G.ctx.line_width = 4.2
	G.ctx.begin_path()
	G.ctx.move_to(hx, hy)
	G.ctx.line_to(ex, ey)
	G.ctx.stroke()
	G.ctx.stroke_style = "rgba(140,200,235,0.8)"
	G.ctx.line_width = 1.2
	G.ctx.begin_path()
	G.ctx.move_to(lerpf(hx, ex, 0.15), lerpf(hy, ey, 0.15))
	G.ctx.line_to(lerpf(hx, ex, 0.6), lerpf(hy, ey, 0.6))
	G.ctx.stroke()

# вмятины, капот, пустые проёмы дверей, дыры от пуль — рисуется поверх кузова, под стёклами
func draw_car_damage(c, body, P):
	var d = c.dmg
	var S = Damage.car_shape(c)
	var L = c.len / 2.0
	var W = c.wid / 2.0
	var sd0 = d.seed
	var bay = U.g(d, "hoodOff") or d.hood > 0.6
	if not bay and d.hood <= 0.15 and d.holes.is_empty() and not d.dent.any(func(v): return v >= 1.4):
		return
	G.ctx.save()
	if bay:
		car_body_path(c)
		G.ctx.clip()
	# складки металла у вмятин
	G.ctx.line_cap = "round"
	for i in range(len(S)):
		var dd = d.dent[i]
		if dd < 1.4:
			continue
		var pt = P[i]
		var len_ = min(7, dd * 1.1)
		G.ctx.stroke_style = "rgba(0,0,0,0.35)"
		G.ctx.line_width = 1.1
		G.ctx.begin_path()
		G.ctx.move_to(pt[0], pt[1])
		G.ctx.line_to(pt[0] + S[i].nx * len_ + S[i].ny * (seeded(sd0, i) - 0.5) * 4, pt[1] + S[i].ny * len_ - S[i].nx * (seeded(sd0, i) - 0.5) * 4)
		G.ctx.stroke()
		G.ctx.stroke_style = "rgba(255,255,255,0.22)"
		G.ctx.line_width = 0.8
		G.ctx.begin_path()
		G.ctx.move_to(pt[0] + S[i].ny * 1.5, pt[1] - S[i].nx * 1.5)
		G.ctx.line_to(pt[0] + S[i].nx * len_ * 0.7 + S[i].ny * 1.5, pt[1] + S[i].ny * len_ * 0.7 - S[i].nx * 1.5)
		G.ctx.stroke()
	# капот: смятый → вздыбленный → сорван (видно двигатель)
	var hinge_x = c.len * 0.25
	var front_x = min(P[1][0], P[2][0], P[3][0]) - 0.5
	var popped = not U.g(d, "hoodOff") and d.hood > 0.6
	var pk = clamp((d.hood - 0.6) / 0.6, 0, 1)
	var hl = 0 if U.g(d, "hoodOff") else (front_x - hinge_x) * lerpf(0.8, 0.55, pk) if popped else 0
	if U.g(d, "hoodOff") or popped:
		# моторный отсек: целиком (капота нет) или в щели перед вздыбленным капотом
		var bx = hinge_x + max(0, hl - 1.5)
		G.ctx.fill_style = "#1c1d20"
		G.ctx.fill_rect(bx, -W + 2, L - bx + 2, c.wid - 4)
		G.ctx.fill_style = "#4a4d52"
		G.ctx.rr(hinge_x + 1.5, -W * 0.5, max(3, (front_x - hinge_x) * 0.6), W, 1.5)
		G.ctx.fill()  # блок двигателя
		G.ctx.fill_style = "#6b7078"
		G.ctx.fill_rect(hinge_x + 3, -W * 0.3, 1.2, W * 0.6)
		G.ctx.fill_style = "#2f3134"
		G.ctx.fill_rect(front_x - 2.5, -W + 3, 2, c.wid - 6)  # радиатор
		G.ctx.fill_style = "#c0392b"
		G.ctx.fill_rect(hinge_x + 1.5, W * 0.45, 2.5, 2.5)
		G.ctx.fill_style = "#95a5a6"
		G.ctx.fill_rect(hinge_x + 1.5, -W * 0.78, 3, 2.5)
	if not U.g(d, "hoodOff"):
		if popped:
			# вздыбленный капот: короче (поднят к камере), светлее, перекошен, с изломом
			var skew = (seeded(sd0, 99) - 0.5) * 0.3 * pk
			G.ctx.save()
			G.ctx.translate(hinge_x, 0)
			G.ctx.rotate(skew)
			G.ctx.fill_style = "rgba(0,0,0,0.4)"
			G.ctx.fill_rect(1.2, -W + 2.5, hl + 0.8, c.wid - 3)
			G.ctx.fill_style = body
			G.ctx.begin_path()
			G.ctx.move_to(-0.5, -W + 1)
			G.ctx.line_to(hl, -W + 0.5)
			G.ctx.line_to(hl - 1.2, -W * 0.2)
			G.ctx.line_to(hl + 0.8, W * 0.25)
			G.ctx.line_to(hl, W - 0.5)
			G.ctx.line_to(-0.5, W - 1)
			G.ctx.close_path()
			G.ctx.fill()
			G.ctx.fill_style = "rgba(255,255,255,0.2)"
			G.ctx.fill()
			G.ctx.stroke_style = "rgba(0,0,0,0.55)"
			G.ctx.line_width = 0.9
			G.ctx.stroke()
			G.ctx.stroke_style = "rgba(0,0,0,0.35)"
			G.ctx.begin_path()
			G.ctx.move_to(hl * 0.45, -W + 1.5)
			G.ctx.line_to(hl * 0.65, -W * 0.1)
			G.ctx.line_to(hl * 0.4, W - 1.5)
			G.ctx.stroke()
			G.ctx.restore()
		elif d.hood > 0.15:
			# смятый: поперечные складки
			var n = min(4, 1 + floor(d.hood * 5))
			G.ctx.stroke_style = "rgba(0,0,0,0.3)"
			G.ctx.line_width = 1
			for q in range(n):
				var x = front_x - 2.5 - q * 3
				G.ctx.begin_path()
				G.ctx.move_to(x, -W + 2)
				for t in range(1, 5):
					G.ctx.line_to(x + (seeded(sd0, q * 7 + t) - 0.5) * 3.5, -W + 2 + (c.wid - 4) * t / 4.0)
				G.ctx.stroke()
	# дыры от пуль
	for hl2 in d.holes:
		var ix = hl2.x - sign(hl2.x) * (1.8 if abs(hl2.x) > L - 0.5 else 0)
		var iy = hl2.y - sign(hl2.y) * (1.8 if abs(hl2.y) > W - 0.5 else 0)
		G.ctx.fill_style = "rgba(255,255,255,0.35)"
		G.ctx.begin_path()
		G.ctx.arc(ix, iy, 1.6, 0, TAU)
		G.ctx.fill()
		G.ctx.fill_style = "#111"
		G.ctx.begin_path()
		G.ctx.arc(ix, iy, 1, 0, TAU)
		G.ctx.fill()
	G.ctx.restore()

func draw_car_glass_damage(c):
	var d = c.dmg
	var sd0 = d.seed
	var pane = func(x0, w, lvl, salt):
		if lvl < 0.2:
			return
		var y0 = -c.wid * 0.36
		var h = c.wid * 0.72
		if lvl >= 0.85:
			# выбито
			G.ctx.fill_style = "rgba(18,22,30,0.95)"
			G.ctx.rr(x0, y0, w, h, 3)
			G.ctx.fill()
			G.ctx.fill_style = "rgba(200,230,250,0.7)"
			for i in range(5):
				var sx = x0 + seeded(sd0, salt + i) * w
				var sy = y0 + (0.5 if U.jmod(i, 2) else h - 2)
				G.ctx.fill_rect(sx, sy, 1.6, 1.5)
			return
		var cx = x0 + w * (0.3 + seeded(sd0, salt) * 0.4)
		var cy = y0 + h * (0.2 + seeded(sd0, salt + 1) * 0.6)
		var n = 3 + floor(lvl * 7)
		G.ctx.stroke_style = "rgba(255,255,255,0.75)"
		G.ctx.line_width = 0.6
		G.ctx.begin_path()
		for i in range(n):
			var a = i / float(n) * TAU + seeded(sd0, salt + i + 3)
			var r = 3 + seeded(sd0, salt + i + 9) * 8
			G.ctx.move_to(cx, cy)
			G.ctx.line_to(clamp(cx + cos(a) * r, x0, x0 + w), clamp(cy + sin(a) * r, y0, y0 + h))
		G.ctx.stroke()
	
	pane.call(c.len * 0.14, c.len * 0.1, d.glassF, 10)
	pane.call(-c.len * 0.3, c.len * 0.08, d.glassR, 40)

