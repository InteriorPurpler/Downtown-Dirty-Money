## People — отрисовка людей (тело, руки, голова, лежащие).
extends Node

# ===== ЛЮДИ: вид строго сверху (как в GTA 2) =====
# Видно макушку, плечи, руки по бокам и ступни, которые шагают вперёд-назад.
# Ноги ориентированы по направлению движения, корпус — по направлению взгляда.
const PERSON_SCALE = 1.2

func draw_arm(p, side, hx, hy):
	var sx = 0.4
	var sy = side * 7.6
	G.ctx.line_cap = "round"
	G.ctx.stroke_style = p.skin
	G.ctx.line_width = 3.2
	G.ctx.begin_path()
	G.ctx.move_to(sx, sy)
	G.ctx.line_to(hx, hy)
	G.ctx.stroke()
	G.ctx.stroke_style = p.shirt
	G.ctx.line_width = 3.9  # рукав футболки
	G.ctx.begin_path()
	G.ctx.move_to(sx, sy)
	G.ctx.line_to(lerpf(sx, hx, 0.5), lerpf(sy, hy, 0.5))
	G.ctx.stroke()
	G.ctx.fill_style = p.skin
	G.ctx.begin_path()
	G.ctx.arc(hx, hy, 2.1, 0, TAU)
	G.ctx.fill()

func draw_head(p, hx):
	G.ctx.fill_style = p.skin
	G.ctx.begin_path()
	G.ctx.arc(hx - 0.6, -4.7, 1.4, 0, TAU)
	G.ctx.fill()  # уши
	G.ctx.begin_path()
	G.ctx.arc(hx - 0.6, 4.7, 1.4, 0, TAU)
	G.ctx.fill()
	G.ctx.begin_path()
	G.ctx.arc(hx, 0, 4.6, 0, TAU)
	G.ctx.fill()
	G.ctx.fill_style = "rgba(0,0,0,0.12)"  # нос
	G.ctx.begin_path()
	G.ctx.ellipse(hx + 4.6, 0, 1.3, 1.1, 0, 0, TAU)
	G.ctx.fill()
	if p.cap:
		G.ctx.fill_style = p.hair
		G.ctx.begin_path()
		G.ctx.arc(hx - 0.4, 0, 4.8, 0, TAU)
		G.ctx.fill()
		G.ctx.begin_path()
		G.ctx.ellipse(hx + 4.3, 0, 2.7, 4.1, 0, 0, TAU)
		G.ctx.fill()  # козырёк
		G.ctx.fill_style = "rgba(0,0,0,0.18)"
		G.ctx.begin_path()
		G.ctx.ellipse(hx + 4.3, 0, 1.6, 3.2, 0, 0, TAU)
		G.ctx.fill()
		if p.cop:
			G.ctx.fill_style = "#f5d76e"
			G.ctx.begin_path()
			G.ctx.arc(hx + 2.2, 0, 1.3, 0, TAU)
			G.ctx.fill()
		else:
			G.ctx.fill_style = "rgba(255,255,255,0.22)"
			G.ctx.begin_path()
			G.ctx.arc(hx - 1.8, -1.6, 1.8, 0, TAU)
			G.ctx.fill()
	else:
		G.ctx.fill_style = p.hair
		G.ctx.begin_path()
		G.ctx.arc(hx - 1.1, 0, 4.4, 0, TAU)
		G.ctx.fill()
		G.ctx.fill_style = "rgba(255,255,255,0.13)"
		G.ctx.begin_path()
		G.ctx.arc(hx - 2.4, -1.5, 1.9, 0, TAU)
		G.ctx.fill()

func draw_person_body(p):
	var sp = clamp(p.animSpeed, 0, 1.8)
	var ph = p.walkPhase
	var s = sin(ph)
	var moving = sp > 0.05
	var panic = U.orv(p.state == "flee", p.handsUp)
	var stride = s * (2.2 + sp * 3.6) if moving else 0
	# подпрыгивание при шаге = чуть ближе к камере; в покое — дыхание
	var bob_k = 1 + (abs(cos(ph)) * sp * 0.04 if moving else sin(G.time * 2.4 + ph) * 0.012)
	var lean = sp * 0.9
	var twist = s * 0.15 * min(sp, 1.2)
	var leg_rel = U.ang_diff(p.moveAng if U.g(p, "moveAng") != null else p.angle, p.angle)
	if leg_rel > PI / 2.0:
		leg_rel -= PI
	elif leg_rel < -PI / 2.0:
		leg_rel += PI
	G.ctx.fill_style = "rgba(0,0,0,0.2)"
	G.ctx.begin_path()
	G.ctx.ellipse(p.x + 3.5, p.y + 4.5, 8.5, 9.5, p.angle, 0, TAU)
	G.ctx.fill()
	G.ctx.save()
	G.ctx.translate(p.x, p.y)
	G.ctx.rotate(p.angle)
	G.ctx.scale(bob_k * PERSON_SCALE, bob_k * PERSON_SCALE)
	# ноги и обувь
	G.ctx.save()
	G.ctx.rotate(leg_rel if moving else 0)
	G.ctx.line_cap = "round"
	for side in [-1, 1]:
		var fx = stride if side < 0 else -stride
		G.ctx.stroke_style = p.pants
		G.ctx.line_width = 4.4
		G.ctx.begin_path()
		G.ctx.move_to(-0.5, side * 3.1)
		G.ctx.line_to(fx, side * 3.4)
		G.ctx.stroke()
		G.ctx.fill_style = "#1e1e1e"
		G.ctx.begin_path()
		G.ctx.ellipse(fx + 1.3, side * 3.4, 3.3, 2.1, 0, 0, TAU)
		G.ctx.fill()
	G.ctx.restore()
	# руки (за корпусом) — качаются противофазно ногам, плечи чуть поворачиваются
	G.ctx.save()
	G.ctx.rotate(-twist)
	var arm_sw = -stride * 1.05
	var gun = p.gunT > 0
	var punch = p.punchT > 0
	var pose = WeaponDraw.player_pose(p, arm_sw) if p == G.player and not panic else null
	if pose:
		for a in pose.arms:
			draw_arm(p, a[0], a[1], a[2])
	elif not panic:
		if gun:
			draw_arm(p, -1, 9.5, 0.5)
			draw_arm(p, 1, 12.5, 1.8)
		else:
			draw_arm(p, -1, arm_sw, -10)
			if punch:
				var k = 1 - max(0, p.punchT) / 0.18
				draw_arm(p, 1, lerpf(3, 15, sin(k * PI)), lerpf(8, 2.5, sin(k * PI)))
			else:
				draw_arm(p, 1, -arm_sw, 10)
	# корпус: широкие плечи, узкий «в глубину»
	G.ctx.fill_style = p.shirt
	G.ctx.begin_path()
	G.ctx.ellipse(0, 0, 5, 9.4, 0, 0, TAU)
	G.ctx.fill()
	G.ctx.stroke_style = "rgba(0,0,0,0.22)"
	G.ctx.line_width = 1
	G.ctx.stroke()
	G.ctx.fill_style = "rgba(255,255,255,0.15)"
	G.ctx.begin_path()
	G.ctx.ellipse(1.2, 0, 2.8, 6.8, 0, 0, TAU)
	G.ctx.fill()
	if p.cop:
		G.ctx.star_path(1.2, -4.8, 2.1, 0)
		G.ctx.fill_style = "#f5d76e"
		G.ctx.fill()  # жетон
		G.ctx.fill_style = "rgba(255,255,255,0.35)"
		G.ctx.fill_rect(-1.5, -9, 3, 1.6)
		G.ctx.fill_rect(-1.5, 7.4, 3, 1.6)  # погоны
	if gun and not pose:
		G.ctx.fill_style = "#1b1b1b"
		G.ctx.fill_rect(11.5, 0.2, 9, 3.2)
		G.ctx.fill_style = "#444444"
		G.ctx.fill_rect(11.5, 2.4, 3, 2.6)
	if pose:
		pose.after.call()
	G.ctx.restore()
	draw_head(p, 0.6 + lean)
	# паника: руки вскинуты над головой и машут
	if panic:
		var fa = 0.25 if p.handsUp else 2.4
		var f1 = sin(G.time * 19 + ph) * fa
		var f2 = sin(G.time * 19 + ph + 2.1) * fa
		draw_arm(p, -1, 4 + f1, -5.5 - abs(f1) * 0.5)
		draw_arm(p, 1, 4 + f2, 5.5 + abs(f2) * 0.5)
	G.ctx.restore()

# Лежачее тело: видно в полный рост. Анимация падения «раскрывает» тело из стоячего силуэта,
# при подъёме — обратно.
func draw_downed_ped(p):
	var ft = p.fallT if p.fallT else 0
	var k = 1 - pow(1 - clamp(ft / 0.3, 0, 1), 3)
	if not p.dead and p.state == "downed":
		var left = p.getUpAt - p.downT
		if left < 0.35:
			k = min(k, clamp(left / 0.35, 0, 1))
	var L = lerpf(0.4, 1, k)
	var fa = p.fallAngle
	if p.dead:
		var br = clamp((p.bloodT - 0.4) * 7, 0, 15)
		if br > 0:
			G.ctx.fill_style = "rgba(115,0,0,0.55)"
			G.ctx.begin_path()
			G.ctx.ellipse(p.x + cos(fa) * 3, p.y + sin(fa) * 3, br * 1.35, br, fa, 0, TAU)
			G.ctx.fill()
	G.ctx.fill_style = "rgba(0,0,0,0.24)"
	G.ctx.begin_path()
	G.ctx.ellipse(p.x + 2, p.y + 4, 17 * L, 9, fa, 0, TAU)
	G.ctx.fill()
	G.ctx.save()
	G.ctx.translate(p.x, p.y)
	G.ctx.rotate(fa)
	G.ctx.scale(L * PERSON_SCALE, PERSON_SCALE)
	# ноги
	var legs = [[-15, -3.5], [-14, 5.5]] if p.pose == 1 else [[-13, -7], [-16, 2]] if p.pose == 2 else [[-16, -6.5], [-16, 6.5]]
	G.ctx.line_cap = "round"
	for i in len(legs):
		var fx = legs[i][0]
		var fy = legs[i][1]
		var hy = -2.6 if i == 0 else 2.6
		G.ctx.stroke_style = p.pants
		G.ctx.line_width = 4.6
		G.ctx.begin_path()
		G.ctx.move_to(-5, hy)
		G.ctx.line_to(fx, fy)
		G.ctx.stroke()
		G.ctx.fill_style = "#1e1e1e"
		G.ctx.begin_path()
		G.ctx.ellipse(fx - 1.5, fy, 2.4, 2.8, 0, 0, TAU)
		G.ctx.fill()
	# руки
	var arms = [[9, -13], [9, 13]] if p.pose == 0 else [[-4, -9], [-3, 9]] if p.pose == 1 else [[11, -10], [-5, 9]]
	for i in len(arms):
		var hx = arms[i][0]
		var hy = arms[i][1]
		var sy = -6 if i == 0 else 6
		G.ctx.stroke_style = p.skin
		G.ctx.line_width = 3.2
		G.ctx.begin_path()
		G.ctx.move_to(3, sy)
		G.ctx.line_to(hx, hy)
		G.ctx.stroke()
		G.ctx.stroke_style = p.shirt
		G.ctx.line_width = 3.9
		G.ctx.begin_path()
		G.ctx.move_to(3, sy)
		G.ctx.line_to(lerpf(3, hx, 0.5), lerpf(sy, hy, 0.5))
		G.ctx.stroke()
		G.ctx.fill_style = p.skin
		G.ctx.begin_path()
		G.ctx.arc(hx, hy, 2.1, 0, TAU)
		G.ctx.fill()
	# туловище
	G.ctx.fill_style = p.shirt
	G.ctx.rr(-7, -6.8, 13, 13.6, 5.5)
	G.ctx.fill()
	G.ctx.stroke_style = "rgba(0,0,0,0.2)"
	G.ctx.line_width = 1
	G.ctx.stroke()
	G.ctx.fill_style = "rgba(255,255,255,0.14)"
	G.ctx.rr(-5, -4.5, 9, 4, 2)
	G.ctx.fill()
	# голова лицом вверх: волосы по краю, лицо видно
	G.ctx.fill_style = p.skin
	G.ctx.begin_path()
	G.ctx.arc(10.5, 0, 5, 0, TAU)
	G.ctx.fill()
	G.ctx.fill_style = p.skin if p.cap else p.hair
	G.ctx.begin_path()
	G.ctx.arc(10.5, 0, 5.2, -PI / 2.2, PI / 2.2)
	G.ctx.close_path()
	G.ctx.fill()
	G.ctx.fill_style = p.skin
	G.ctx.begin_path()
	G.ctx.ellipse(10, 0, 3.6, 4, 0, 0, TAU)
	G.ctx.fill()
	if p.dead:
		G.ctx.stroke_style = "#222222"
		G.ctx.line_width = 1.3
		for ey in [-1.9, 1.9]:
			G.ctx.begin_path()
			G.ctx.move_to(9.4, ey - 1.1)
			G.ctx.line_to(11.4, ey + 1.1)
			G.ctx.move_to(11.4, ey - 1.1)
			G.ctx.line_to(9.4, ey + 1.1)
			G.ctx.stroke()
	else:
		G.ctx.stroke_style = "#222222"
		G.ctx.line_width = 1.1
		for ey in [-1.9, 1.9]:
			G.ctx.begin_path()
			G.ctx.move_to(10.4, ey - 1)
			G.ctx.line_to(10.4, ey + 1)
			G.ctx.stroke()
	G.ctx.restore()
	# слетевшая кепка рядом
	if p.cap and k > 0.6:
		var cx = p.x + cos(fa + 0.5) * 21
		var cy = p.y + sin(fa + 0.5) * 21
		G.ctx.fill_style = p.hair
		G.ctx.begin_path()
		G.ctx.arc(cx, cy, 4.5, 0, TAU)
		G.ctx.fill()
		G.ctx.begin_path()
		G.ctx.ellipse(cx + cos(fa + 1.2) * 4, cy + sin(fa + 1.2) * 4, 3.4, 2, fa + 1.2, 0, TAU)
		G.ctx.fill()
	# оглушён — звёздочки над головой
	if not p.dead and p.state == "downed" and k > 0.9:
		var hx = p.x + cos(fa) * 10.5
		var hy = p.y + sin(fa) * 10.5
		for i in range(3):
			var a = G.time * 4 + i * TAU / 3.0
			G.ctx.star_path(hx + cos(a) * 9, hy - 6 + sin(a) * 3.5, 2.8, a)
			G.ctx.fill_style = "#ffd700"
			G.ctx.fill()

func draw_ped(p):
	if p.state == "downed":
		draw_downed_ped(p)
	else:
		draw_person_body(p)
		if U.g(p, "band"):
			Gangs.draw_bandana(p)
		if p.umbrella and World.weather.rainK > 0.3 and not p.cop and not p.gang:
			World.draw_umbrella(p)
	if p.bubble and p.bubbleT > 0:
		G.ctx.font_str = "bold 11px Arial"
		var w = G.ctx.measure_text(p.bubble) + 12
		var bx = p.x - w / 2.0
		var by = p.y - 40
		G.ctx.fill_style = "rgba(255,255,255,0.95)"
		G.ctx.rr(bx, by, w, 18, 6)
		G.ctx.fill()
		G.ctx.begin_path()
		G.ctx.move_to(p.x - 4, by + 18)
		G.ctx.line_to(p.x + 4, by + 18)
		G.ctx.line_to(p.x, by + 24)
		G.ctx.close_path()
		G.ctx.fill()
		G.ctx.fill_style = "#222222"
		G.ctx.text_align = "center"
		G.ctx.fill_text(p.bubble, p.x, by + 13)

func draw_player():
	var A = G.player.anim
	if A and U.g(A, "victim"):
		draw_ped(U.assign(Ent.Ped.new(), A.victim, { "state": "flee", "bubbleT": 1 if U.g(A.victim, "bubble") else 0 }))
	var f = Player.car_anim_fade()
	if f <= 0.02:
		return
	if f < 1:
		G.ctx.save()
		G.ctx.global_alpha = f
		G.ctx.translate(G.player.x, G.player.y)
		var sc = 0.7 + 0.3 * f
		G.ctx.scale(sc, sc)
		G.ctx.translate(-G.player.x, -G.player.y)
		draw_person_body(G.player)
		G.ctx.restore()
	else:
		draw_person_body(G.player)

