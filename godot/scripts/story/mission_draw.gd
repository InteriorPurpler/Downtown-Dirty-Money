## MissionDraw — отрисовка миссий: маршрут, маркеры, HUD, диалоги.
extends Node

# ---------- рисование: маркеры, маршрут, HUD, диалоги ----------
func marker_col():
	return Story.mission.target.col if Story.mission and U.g(Story.mission, "target") else U.at(Story.CONTACTS, Story.STORY[Story.story.ch].giver).col if Story.story.ch < len(Story.STORY) else "#ffffff"

func draw_route():
	if len(Story.route_pts) < 2:
		return
	G.ctx.save()
	G.ctx.stroke_style = marker_col()
	G.ctx.global_alpha = 0.42
	G.ctx.line_width = 7
	G.ctx.line_cap = "round"
	G.ctx.line_join = "round"
	G.ctx.set_line_dash([2, 16])
	G.ctx.line_dash_offset = -G.time * 40
	G.ctx.begin_path()
	G.ctx.move_to(Story.route_pts[0].x, Story.route_pts[0].y)
	for p in Story.route_pts:
		G.ctx.line_to(p.x, p.y)
	G.ctx.stroke()
	G.ctx.restore()

func draw_marker_icon(icon, x, y, s, col):
	G.ctx.save()
	G.ctx.translate(x, y)
	G.ctx.scale(s, s)
	G.ctx.fill_style = col
	G.ctx.stroke_style = col
	G.ctx.line_width = 2
	if icon == "box":
		G.ctx.fill_rect(-6, -5, 12, 10)
		G.ctx.fill_style = "rgba(0,0,0,0.35)"
		G.ctx.fill_rect(-1, -5, 2, 10)
	elif icon == "flag" or icon == "finish":
		G.ctx.fill_rect(-5, -8, 1.8, 16)
		if icon == "finish":
			for a in range(3):
				for b in range(2):
					G.ctx.fill_style = "#111" if U.jmod(a + b, 2) else "#fff"
					G.ctx.fill_rect(-3 + a * 3.5, -8 + b * 3.5, 3.5, 3.5)
		else:
			G.ctx.begin_path()
			G.ctx.move_to(-3, -8)
			G.ctx.line_to(8, -4.5)
			G.ctx.line_to(-3, -1)
			G.ctx.close_path()
			G.ctx.fill()
	elif icon == "car":
		G.ctx.rr(-5, -8, 10, 16, 3)
		G.ctx.fill()
		G.ctx.fill_style = "rgba(0,0,0,0.4)"
		G.ctx.fill_rect(-3.5, -4, 7, 3)
	elif icon == "garage":
		G.ctx.begin_path()
		G.ctx.move_to(-8, -1)
		G.ctx.line_to(0, -8)
		G.ctx.line_to(8, -1)
		G.ctx.close_path()
		G.ctx.fill()
		G.ctx.fill_rect(-6, -1, 12, 8)
		G.ctx.fill_style = "rgba(0,0,0,0.45)"
		for k in range(3):
			G.ctx.fill_rect(-4, 1 + k * 2, 8, 1)
	elif icon == "skull":
		G.ctx.begin_path()
		G.ctx.arc(0, -1.5, 6, 0, TAU)
		G.ctx.fill()
		G.ctx.fill_rect(-3.5, 2, 7, 4.5)
		G.ctx.fill_style = "#111"
		G.ctx.begin_path()
		G.ctx.arc(-2.3, -1.5, 1.7, 0, TAU)
		G.ctx.arc(2.3, -1.5, 1.7, 0, TAU)
		G.ctx.fill()
	elif icon == "cash":
		G.ctx.font_str = "900 16px Arial Black, Arial"
		G.ctx.text_align = "center"
		G.ctx.text_baseline = "middle"
		G.ctx.fill_text("$", 0, 0.5)
		G.ctx.text_baseline = "alphabetic"
	elif icon == "cp":
		G.ctx.begin_path()
		G.ctx.arc(0, 0, 5, 0, TAU)
		G.ctx.fill()
	elif U.js_typeof(icon) == "string":
		G.ctx.font_str = "900 14px Arial Black, Arial"
		G.ctx.text_align = "center"
		G.ctx.text_baseline = "middle"
		G.ctx.fill_text(icon, 0, 0.5)
		G.ctx.text_baseline = "alphabetic"
	G.ctx.restore()

func draw_ground_marker(x, y, r, col, icon, label = null):
	var pulse = 0.5 + sin(G.time * 4) * 0.5
	G.ctx.save()
	var g = G.ctx.create_radial_gradient(x, y, 0, x, y, r)
	g.add_color_stop(0, U.hex_a(col, 0.05))
	g.add_color_stop(0.75, U.hex_a(col, 0.22))
	g.add_color_stop(1, U.hex_a(col, 0))
	G.ctx.fill_style = g
	G.ctx.begin_path()
	G.ctx.arc(x, y, r, 0, TAU)
	G.ctx.fill()
	G.ctx.stroke_style = U.hex_a(col, 0.55 + pulse * 0.45)
	G.ctx.line_width = 3
	G.ctx.begin_path()
	G.ctx.arc(x, y, r * (0.82 + pulse * 0.12), 0, TAU)
	G.ctx.stroke()
	# столб света: «парящая» иконка с тенью
	var hy = y - 18 - sin(G.time * 3) * 3
	G.ctx.fill_style = "rgba(0,0,0,0.3)"
	G.ctx.begin_path()
	G.ctx.ellipse(x + 3, y + 2, 9, 4, 0, 0, TAU)
	G.ctx.fill()
	G.ctx.fill_style = "rgba(10,10,14,0.85)"
	G.ctx.begin_path()
	G.ctx.arc(x, hy, 13, 0, TAU)
	G.ctx.fill()
	G.ctx.stroke_style = col
	G.ctx.line_width = 2.5
	G.ctx.stroke()
	draw_marker_icon(icon, x, hy, 1, col)
	if label:
		G.ctx.font_str = "bold 11px Arial"
		G.ctx.text_align = "center"
		G.ctx.fill_style = "rgba(0,0,0,0.65)"
		var w = G.ctx.measure_text(label) + 10
		G.ctx.rr(x - w / 2.0, hy - 34, w, 16, 5)
		G.ctx.fill()
		G.ctx.fill_style = "#ffffff"
		G.ctx.fill_text(label, x, hy - 22)
	G.ctx.restore()

func draw_mission_world():
	if G.game_state == "menu":
		return
	draw_route()
	if Story.mission and U.g(Story.mission, "target"):
		var T = Story.mission.target
		if U.g(T, "car"):
			var c = T.car
			var pulse = 0.5 + sin(G.time * 5) * 0.5
			G.ctx.stroke_style = U.hex_a(T.col, 0.5 + pulse * 0.5)
			G.ctx.line_width = 3
			G.ctx.begin_path()
			G.ctx.arc(c.x, c.y, 38 + pulse * 5, 0, TAU)
			G.ctx.stroke()
			draw_marker_icon("car", c.x, c.y - 46 - pulse * 3, 1.1, T.col)
		elif U.g(T, "enemy"):
			G.ctx.save()
			G.ctx.translate(T.x, T.y - 34 - sin(G.time * 6) * 2)
			G.ctx.fill_style = T.col
			G.ctx.begin_path()
			G.ctx.move_to(-6, -6)
			G.ctx.line_to(6, -6)
			G.ctx.line_to(0, 3)
			G.ctx.close_path()
			G.ctx.fill()
			G.ctx.restore()
		else:
			draw_ground_marker(T.x, T.y, T.r, T.col, U.cat(T.num) if T.icon == "cp" else T.icon)
			if U.g(T, "next"):
				G.ctx.global_alpha = 0.35
				draw_ground_marker(T.next.x, T.next.y, 50, T.col, "cp")
				G.ctx.global_alpha = 1
		if Story.mission.type == "race" and Story.mission.stage >= 1:
			for c in Story.mission.cars:
				if not c.wrecked:
					G.ctx.fill_style = "#ff5252"
					G.ctx.begin_path()
					G.ctx.move_to(c.x - 5, c.y - 36)
					G.ctx.line_to(c.x + 5, c.y - 36)
					G.ctx.line_to(c.x, c.y - 28)
					G.ctx.close_path()
					G.ctx.fill()
	elif Story.story.ch < len(Story.STORY) and G.game_state == "playing":
		var def = Story.STORY[Story.story.ch]
		var C = U.at(Story.CONTACTS, def.giver)
		var cp = Special.contact_pos(def.giver)
		draw_ground_marker(cp.x, cp.y, 30, C.col, C.letter, U.cat(C.name, ": «", def.title, "»"))

func mission_lights(L):
	var T = Story.mission_target_pos()
	if not T:
		return
	L.append({ "x": T.x, "y": T.y, "r": 80, "a": 0.75, "col": U.slice(U.hex_a(marker_col(), 1), 5, -3), "glow": 0.14, "cone": null })

func mission_marks():
	var T = Story.mission_target_pos()
	if not T:
		return []
	var icon = (U.cat(Story.mission.target.num) if U.g(Story.mission, "target") and Story.mission.target.icon == "cp" else Story.mission.target.icon if U.g(Story.mission, "target") else "flag") if Story.mission else U.at(Story.CONTACTS, Story.STORY[Story.story.ch].giver).letter
	return [{ "x": T.x, "y": T.y, "kind": "mission", "col": marker_col(), "icon": icon }]

func draw_edge_mission(m, px, py, a, cy):
	G.ctx.save()
	G.ctx.rotate(a)
	G.ctx.fill_style = m.col
	G.ctx.begin_path()
	G.ctx.move_to(22, 0)
	G.ctx.line_to(13, -7)
	G.ctx.line_to(13, 7)
	G.ctx.close_path()
	G.ctx.fill()
	G.ctx.restore()
	G.ctx.fill_style = "rgba(10,10,12,0.85)"
	G.ctx.begin_path()
	G.ctx.arc(0, 0, 12, 0, TAU)
	G.ctx.fill()
	G.ctx.stroke_style = m.col
	G.ctx.line_width = 2
	G.ctx.stroke()
	draw_marker_icon(m.icon, 0, 0, 0.8, m.col)
	var dm = round(U.hyp(m.x - G.player.x, m.y - G.player.y) / 10.0)
	G.ctx.font_str = "bold 10px Arial"
	G.ctx.text_align = "center"
	G.ctx.fill_style = "#ffffff"
	G.ctx.fill_text(U.cat(dm, " м"), 0, -17 if py > cy else 24)

func draw_mission_hud():
	# ранг/репутация под панелью денег
	var rk = Story.rep_rank()
	var nx = U.at(Story.REP_RANKS, rk + 1)
	G.ctx.fill_style = "rgba(0,0,0,0.45)"
	G.ctx.rr(10, 154, 190, 22, 8)
	G.ctx.fill()
	G.ctx.font_str = "bold 11px Arial"
	G.ctx.text_align = "left"
	G.ctx.fill_style = "#ffd54f"
	G.ctx.fill_text(U.cat("★ ", U.at(Story.REP_RANKS, rk)[1]), 18, 169)
	G.ctx.text_align = "right"
	G.ctx.fill_style = "#cfd8dc"
	G.ctx.fill_text(U.cat(Story.story.rep, U.cat(" / ", nx[0]) if nx else "", " реп."), 192, 169)
	if nx:
		G.ctx.fill_style = "rgba(255,213,79,0.5)"
		G.ctx.fill_rect(18, 172, 174 * clamp((Story.story.rep - U.at(Story.REP_RANKS, rk)[0]) / float(nx[0] - U.at(Story.REP_RANKS, rk)[0]), 0, 1), 2)
	G.ctx.text_align = "left"
	World.draw_clock_hud()
	# задание
	if Story.mission:
		var C = U.at(Story.CONTACTS, Story.mission.giver)
		var y = 62 if G.combo.mult > 1 and G.combo.timer > 0 else 14
		G.ctx.font_str = "bold 15px Arial"
		var ow = G.ctx.measure_text(Story.mission.obj)
		var w = max(240, ow + 40 + (70 if Story.mission.timer > 0 and Story.mission.stage > 0 else 0))
		var x = G.view_w / 2.0 - w / 2.0
		G.ctx.fill_style = "rgba(0,0,0,0.55)"
		G.ctx.rr(x, y, w, 46, 10)
		G.ctx.fill()
		G.ctx.fill_style = C.col
		G.ctx.fill_rect(x, y + 8, 3, 30)
		G.ctx.font_str = "bold 10px Arial"
		G.ctx.fill_style = C.col
		G.ctx.text_align = "left"
		G.ctx.fill_text(U.cat("ПОДРАБОТКА" if U.g(Story.mission, "side") else "СЮЖЕТ", " • ", U.cat(C.name).to_upper(), " • «", Story.mission.title, "»"), x + 14, y + 17)
		G.ctx.font_str = "bold 15px Arial"
		G.ctx.fill_style = "#ffffff"
		G.ctx.fill_text(Story.mission.obj, x + 14, y + 36)
		if Story.mission.timer > 0 and Story.mission.stage > 0:
			var tl = ceil(Story.mission.timer)
			var urgent = Story.mission.timer < 10
			G.ctx.text_align = "right"
			G.ctx.font_str = "bold 20px Arial"
			G.ctx.fill_style = "#ff5252" if urgent and U.jmod(floor(G.time * 4), 2) else "#ffffff"
			G.ctx.fill_text(U.cat(floor(tl / 60.0), ":", U.pad_start(U.cat(U.jmod(tl, 60)), 2, "0")), x + w - 12, y + 32)
		if Story.mission.type == "heist" and Story.mission.stage == 1:
			G.ctx.fill_style = "rgba(255,255,255,0.2)"
			G.ctx.rr(x + 14, y + 40, w - 28, 4, 2)
			G.ctx.fill()
			G.ctx.fill_style = "#ffd54f"
			G.ctx.rr(x + 14, y + 40, (w - 28) * clamp(Story.mission.data.prog, 0, 1), 4, 2)
			G.ctx.fill()
		G.ctx.text_align = "left"
		if Story.mission.type == "race" and Story.mission.stage == 1:
			var n = 3 - floor(Story.mission.t)
			var k = U.jmod(Story.mission.t, 1)
			G.ctx.save()
			G.ctx.translate(G.view_w / 2.0, G.view_h / 2.0 - 40)
			G.ctx.scale(1.6 - k * 0.6, 1.6 - k * 0.6)
			G.ctx.global_alpha = 1 - k * 0.6
			G.ctx.font_str = "900 80px Arial Black, Arial"
			G.ctx.text_align = "center"
			G.ctx.fill_style = "#000"
			G.ctx.fill_text(U.cat(n), 3, 3)
			G.ctx.fill_style = "#ffd54f"
			G.ctx.fill_text(U.cat(n), 0, 0)
			G.ctx.restore()
	# входящий звонок
	if U.g(Story.phone, "ring"):
		var C = U.at(Story.CONTACTS, Story.phone.ring.from)
		var w = 300
		var x = G.view_w - w - 14
		var y = 88
		var sh = sin(G.time * 30) * (2 if U.jmod(floor(G.time * 2), 2) else 0)
		G.ctx.fill_style = "rgba(0,0,0,0.7)"
		G.ctx.rr(x, y, w, 58, 12)
		G.ctx.fill()
		G.ctx.stroke_style = C.col
		G.ctx.line_width = 2
		G.ctx.stroke()
		G.ctx.save()
		G.ctx.translate(x + 26 + sh, y + 29)
		G.ctx.fill_style = "#263238"
		G.ctx.rr(-10, -17, 20, 34, 4)
		G.ctx.fill()
		G.ctx.fill_style = C.col
		G.ctx.rr(-8, -13, 16, 24, 2)
		G.ctx.fill()
		G.ctx.restore()
		G.ctx.font_str = "bold 13px Arial"
		G.ctx.fill_style = "#ffffff"
		G.ctx.text_align = "left"
		G.ctx.fill_text(U.cat(C.name, " звонит…"), x + 48, y + 22)
		G.ctx.font_str = "12px Arial"
		G.ctx.fill_style = "#cfd8dc"
		G.ctx.fill_text(U.cat("«", Story.phone.ring.job.title, "»"), x + 48, y + 38)
		G.ctx.font_str = "bold 11px Arial"
		G.ctx.fill_style = "#69f0ae"
		G.ctx.fill_text("тап — ответить" if Inp.is_touch else "Y — ответить", x + 48, y + 52)
		G.ctx.fill_style = "#ff8a80"
		G.ctx.fill_text("" if Inp.is_touch else "N — сбросить", x + 140, y + 52)
	Gangs.draw_district_hud()
	# баннер
	if Story.m_banner:
		var B = Story.m_banner
		var k = B.t / float(B.dur)
		var a = clamp(B.t * 4, 0, 1) * clamp((B.dur - B.t) * 2, 0, 1)
		var sc = 1 + max(0, 0.25 - B.t) * 2 if U.g(B, "pass") or U.g(B, "fail") else 1
		G.ctx.save()
		G.ctx.global_alpha = a
		G.ctx.translate(G.view_w / 2.0, G.view_h * 0.3)
		G.ctx.scale(sc, sc)
		G.ctx.text_align = "center"
		if U.g(B, "pass") or U.g(B, "fail"):
			G.ctx.fill_style = "rgba(0,0,0,0.45)"
			G.ctx.fill_rect(-G.view_w, -46, G.view_w * 2, 88)
		G.ctx.font_str = U.cat("italic 900 ", 46 if U.g(B, "pass") or U.g(B, "fail") else 34, "px Arial Black, Arial")
		G.ctx.fill_style = "rgba(0,0,0,0.7)"
		G.ctx.fill_text(B.text, 3, 3)
		G.ctx.fill_style = B.col
		G.ctx.fill_text(B.text, 0, 0)
		if U.g(B, "sub"):
			G.ctx.font_str = "bold 16px Arial"
			G.ctx.fill_style = "#ffffff"
			G.ctx.fill_text(B.sub, 0, 30)
		G.ctx.restore()
		null

# окно диалога: кинематографичные полосы, портрет, печатающийся текст
func draw_portrait(C, x, y, s):
	G.ctx.save()
	G.ctx.translate(x, y)
	G.ctx.scale(s, s)
	G.ctx.fill_style = C.shirt
	G.ctx.begin_path()
	G.ctx.ellipse(0, 26, 22, 14, 0, PI, 0)
	G.ctx.fill()
	G.ctx.fill_rect(-22, 26, 44, 8)
	G.ctx.fill_style = C.skin
	G.ctx.fill_rect(-5, 6, 10, 10)
	G.ctx.begin_path()
	G.ctx.ellipse(0, -2, 13, 15, 0, 0, TAU)
	G.ctx.fill()
	G.ctx.fill_style = C.hair
	if U.g(C, "cap"):
		G.ctx.begin_path()
		G.ctx.ellipse(0, -10, 14, 8, 0, PI, 0)
		G.ctx.fill()
		G.ctx.fill_rect(-14, -11, 28, 3)
		G.ctx.fill_rect(0, -11, 18, 3)
	elif C == Story.CONTACTS.rosa:
		G.ctx.begin_path()
		G.ctx.ellipse(0, -8, 15, 12, 0, PI, 0)
		G.ctx.fill()
		G.ctx.begin_path()
		G.ctx.arc(0, -19, 6, 0, TAU)
		G.ctx.fill()
		G.ctx.fill_style = "#f06292"
		G.ctx.begin_path()
		G.ctx.arc(8, -15, 3.5, 0, TAU)
		G.ctx.fill()
	else:
		G.ctx.begin_path()
		G.ctx.ellipse(0, -9, 14, 9, 0, PI, 0)
		G.ctx.fill()
	G.ctx.fill_style = "#1a1a1a"
	G.ctx.begin_path()
	G.ctx.arc(-5, -2, 1.6, 0, TAU)
	G.ctx.arc(5, -2, 1.6, 0, TAU)
	G.ctx.fill()
	G.ctx.stroke_style = "#1a1a1a"
	G.ctx.line_width = 1.3
	G.ctx.begin_path()
	G.ctx.move_to(-4, 7)
	G.ctx.quadratic_curve_to(0, 9, 4, 7)
	G.ctx.stroke()
	if C == Story.CONTACTS.vinnie:
		G.ctx.fill_style = C.hair
		G.ctx.begin_path()
		G.ctx.ellipse(0, 4.5, 6, 2, 0, 0, TAU)
		G.ctx.fill()  # усы
	if C == Story.CONTACTS.rico:
		G.ctx.fill_style = "#111"
		G.ctx.rr(-11, -5, 9, 5, 2)
		G.ctx.fill()
		G.ctx.rr(2, -5, 9, 5, 2)
		G.ctx.fill()
		G.ctx.fill_rect(-2, -4, 4, 1.4)  # очки
	G.ctx.restore()

func draw_dialog():
	if not Story.dialog:
		return
	Story.dialog.t += 1 / 60.0
	var L = Story.dialog.lines[Story.dialog.i]
	var C = U.at(Story.CONTACTS, L[0])
	var bar = min(70, G.view_h * 0.1)
	G.ctx.fill_style = "#000"
	G.ctx.fill_rect(0, 0, G.view_w, bar)
	G.ctx.fill_rect(0, G.view_h - bar, G.view_w, bar)
	var w = min(760, G.view_w - 30)
	var h = 118
	var x = G.view_w / 2.0 - w / 2.0
	var y = G.view_h - bar - h - 12
	G.ctx.fill_style = "rgba(12,14,20,0.92)"
	G.ctx.rr(x, y, w, h, 14)
	G.ctx.fill()
	G.ctx.stroke_style = C.col
	G.ctx.line_width = 2
	G.ctx.stroke()
	G.ctx.fill_style = U.hex_a(C.col, 0.2)
	G.ctx.begin_path()
	G.ctx.arc(x + 62, y + h / 2.0, 44, 0, TAU)
	G.ctx.fill()
	draw_portrait(C, x + 62, y + h / 2.0 + 2, 1.55)
	G.ctx.text_align = "left"
	G.ctx.font_str = "bold 16px Arial"
	G.ctx.fill_style = C.col
	G.ctx.fill_text(C.name, x + 124, y + 28)
	if U.g(C, "role"):
		G.ctx.font_str = "12px Arial"
		G.ctx.fill_style = "#90a4ae"
		G.ctx.fill_text(C.role, x + 124 + G.ctx.measure_text(C.name) * 1.3 + 10, y + 28)
	var shown = U.slice(L[1], 0, floor(Story.dialog.t * 45))
	G.ctx.font_str = "16px Arial"
	G.ctx.fill_style = "#ffffff"
	var words = shown.split(" ")
	var max_w = w - 140
	var line = ""
	var ly = y + 54
	for wd in words:
		var t = U.cat(line, " ", wd) if line else wd
		if U.nn(G.ctx.measure_text(t)) > max_w:
			G.ctx.fill_text(line, x + 124, ly)
			line = wd
			ly += 21
		else:
			line = t
	G.ctx.fill_text(line, x + 124, ly)
	if U.jmod(floor(G.time * 2), 2) or Story.dialog.t * 45 < len(L[1]):
		G.ctx.font_str = "bold 11px Arial"
		G.ctx.fill_style = "#90a4ae"
		G.ctx.text_align = "right"
		G.ctx.fill_text(U.cat("тап" if Inp.is_touch else "Enter / Space", " — дальше  ", Story.dialog.i + 1, "/", len(Story.dialog.lines)), x + w - 14, y + h - 10)
	G.ctx.text_align = "left"

