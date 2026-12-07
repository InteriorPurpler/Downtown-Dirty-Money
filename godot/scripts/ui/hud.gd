## Hud — интерфейс поверх игры: деньги, здоровье, розыск, оружие, тосты.
extends Node

# ================= ИГРОВОЕ СОСТОЯНИЕ =================
var toast_to = null

func draw_weapon_hud():
	var w = Weapons.weapon_def()
	var x = 10
	var y = 92
	G.ctx.fill_style = "rgba(0,0,0,0.45)"
	G.ctx.rr(x, y, 190, 58, 10)
	G.ctx.fill()
	Weapons.draw_weapon_icon(G.ctx, w.id, x + 8, y + 6, 82, 32)
	G.ctx.text_align = "left"
	G.ctx.fill_style = "#ffffff"
	G.ctx.font_str = "bold 12px Arial"
	G.ctx.fill_text(w.name, x + 10, y + 51)
	G.ctx.text_align = "right"
	G.ctx.font_str = "bold 22px Arial"
	var am = U.at(G.player.ammo, w.id)
	if w.kind == "melee":
		G.ctx.fill_style = "rgba(255,255,255,0.5)"
		G.ctx.fill_text("∞", x + 180, y + 32)
	else:
		G.ctx.fill_style = "#ffffff" if am > 0 else "#ff5252"
		G.ctx.fill_text(U.cat(am), x + 180, y + 32)
	if U.g(w, "spin") and G.player.spin > 0:
		G.ctx.fill_style = "rgba(255,255,255,0.2)"
		G.ctx.fill_rect(x + 100, y + 40, 80, 4)
		G.ctx.fill_style = "#7CFC00" if G.player.spin >= 0.55 else "#ffb300"
		G.ctx.fill_rect(x + 100, y + 40, 80 * G.player.spin, 4)
	var c4n = len(G.projectiles.filter(func(q): return q.kind == "c4"))
	if c4n:
		G.ctx.fill_style = "#ff5252"
		G.ctx.font_str = "bold 11px Arial"
		G.ctx.fill_text(U.cat("C4 × ", c4n, " — G"), x + 180, y + 51)
	G.ctx.text_align = "left"
	# полоса выбора оружия при переключении
	if G.player.wSwitchT > 0:
		var list = Weapons.owned_weapons()
		var cw = 78
		var ch = 44
		var tot = len(list) * (cw + 6) - 6
		var sx = G.view_w / 2.0 - tot / 2.0
		var sy = G.view_h - ch - 22
		G.ctx.global_alpha = clamp(G.player.wSwitchT * 2, 0, 1)
		for it in list:
			var on = it.id == G.player.weapon
			G.ctx.fill_style = "rgba(255,82,82,0.85)" if on else "rgba(0,0,0,0.55)"
			G.ctx.rr(sx, sy, cw, ch, 8)
			G.ctx.fill()
			Weapons.draw_weapon_icon(G.ctx, it.id, sx + 6, sy + 4, cw - 12, 26)
			G.ctx.fill_style = "#fff"
			G.ctx.font_str = "bold 10px Arial"
			G.ctx.text_align = "center"
			G.ctx.fill_text("∞" if it.kind == "melee" else U.cat(U.at(G.player.ammo, it.id)), sx + cw / 2.0, sy + ch - 5)
			sx += cw + 6
		G.ctx.text_align = "left"
		G.ctx.global_alpha = 1

# ================= HUD =================
# Миникарты нет: розыск — звёзды в правом верхнем углу, магазин и патрули — стрелки у края экрана.
func draw_wanted_stars():
	var x0 = G.view_w - 14 - 5 * 27
	var y0 = 30
	G.ctx.fill_style = "rgba(0,0,0,0.35)"
	G.ctx.rr(x0 - 8, y0 - 18, 5 * 27 + 10, 36, 10)
	G.ctx.fill()
	var blink = G.wanted > 0 and G.crime_cd > 4 and U.jmod(floor(G.time * 6), 2)
	for i in range(5):
		G.ctx.star_path(x0 + 12 + i * 27, y0, 11, -PI / 2.0)
		G.ctx.fill_style = ("#ffffff" if blink else "#ffd700") if i < G.wanted else "rgba(255,255,255,0.16)"
		G.ctx.fill()
		if i < G.wanted:
			G.ctx.stroke_style = "rgba(0,0,0,0.5)"
			G.ctx.line_width = 1.5
			G.ctx.stroke()

func world_to_screen(x, y):
	return { "x": (x - G.cam.x - G.view_w / 2.0) * G.cam.zoom + G.view_w / 2.0, "y": (y - G.cam.y - G.view_h / 2.0) * G.cam.zoom + G.view_h / 2.0 }

func draw_edge_markers():
	var marks = []
	if G.shop and G.wanted == 0:
		marks.append({ "x": G.shop.doorX, "y": U.g(G.shop, "doorY") if U.g(G.shop, "doorY") != null else G.shop.y + G.shop.h / 2.0, "kind": "shop" })
	if G.wanted > 0:
		for c in G.cars:
			if c.ai == "cop" and not c.wrecked and U.dist2(c.x, c.y, G.player.x, G.player.y) < 1500 * 1500:
				marks.append({ "x": c.x, "y": c.y, "kind": "cop" })
	for mk in MissionDraw.mission_marks():
		marks.append(mk)
	var mg = 30
	var cx = G.view_w / 2.0
	var cy = G.view_h / 2.0
	for m in marks:
		var sp = world_to_screen(m.x, m.y)
		if sp.x > mg and sp.x < G.view_w - mg and sp.y > mg + 40 and sp.y < G.view_h - mg:
			continue  # и так видно
		var dx = sp.x - cx
		var dy = sp.y - cy
		var k = min((cx - mg) / float(max(abs(dx), 1e-3)), (cy - mg) / float(max(abs(dy), 1e-3)))
		var px = cx + dx * k
		var py = cy + dy * k
		var a = atan2(dy, dx)
		# не залезать на панели HUD
		if px < 215 and py < 188:
			if abs(dy) * G.view_w > abs(dx) * G.view_h:
				px = 228
			else:
				py = 200
		if px > G.view_w - 160 and py < 84:
			py = 96
		if U.g(Story.phone, "ring") and px > G.view_w - 330 and py < 156:
			py = 168
		if Story.mission and abs(px - G.view_w / 2.0) < 230 and py < 90:
			py = 104  # не налезать на панель задания
		if G.player.state == "driving" and px > G.view_w - 265 and py > G.view_h - 100:
			if abs(dy) * G.view_w > abs(dx) * G.view_h:
				px = G.view_w - 278
			else:
				py = G.view_h - 112
		G.ctx.save()
		G.ctx.translate(px, py)
		if m.kind == "mission":
			MissionDraw.draw_edge_mission(m, px, py, a, cy)
		elif m.kind == "cop":
			G.ctx.rotate(a)
			G.ctx.fill_style = "#ff2d2d" if U.jmod(floor(G.time * 5), 2) else "#2d7dff"
			G.ctx.begin_path()
			G.ctx.move_to(9, 0)
			G.ctx.line_to(-6, -7)
			G.ctx.line_to(-3, 0)
			G.ctx.line_to(-6, 7)
			G.ctx.close_path()
			G.ctx.fill()
		else:
			G.ctx.save()
			G.ctx.rotate(a)
			G.ctx.fill_style = "#ff5252"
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
			G.ctx.stroke_style = "#ff5252"
			G.ctx.line_width = 2
			G.ctx.stroke()
			G.ctx.fill_style = "#ffffff"
			G.ctx.fill_rect(-6, -3.5, 11, 3.2)
			G.ctx.fill_rect(-6, -1, 3.2, 6)  # пистолет
			var dm = round(U.hyp(m.x - G.player.x, m.y - G.player.y) / 10.0)
			G.ctx.font_str = "bold 10px Arial"
			G.ctx.text_align = "center"
			G.ctx.fill_style = "#ffffff"
			G.ctx.fill_text(U.cat(dm, " м"), 0, -17 if py > cy else 24)
		G.ctx.restore()

func draw_hud():
	G.ctx.text_align = "left"
	G.ctx.font_str = "bold 26px Arial"
	G.ctx.fill_style = "rgba(0,0,0,0.45)"
	G.ctx.rr(10, 10, 190, 74, 10)
	G.ctx.fill()
	G.ctx.fill_style = "#7CFC00"
	G.ctx.fill_text(U.cat("$", U.locale(G.money)), 20, 40)
	G.ctx.fill_style = "rgba(255,255,255,0.2)"
	G.ctx.rr(20, 50, 160, 12, 6)
	G.ctx.fill()
	var hpk = clamp(G.player.health / 100.0, 0, 1)
	G.ctx.fill_style = "#2ecc71" if hpk > 0.5 else "#f39c12" if hpk > 0.25 else "#e74c3c"
	if hpk > 0:
		G.ctx.rr(20, 50, 160 * hpk, 12, 6)
		G.ctx.fill()
	if G.player.armor > 0:
		G.ctx.fill_style = "rgba(255,255,255,0.15)"
		G.ctx.rr(20, 64, 160, 5, 2.5)
		G.ctx.fill()
		G.ctx.fill_style = "#4fc3f7"
		G.ctx.rr(20, 64, 160 * clamp(G.player.armor / 100.0, 0, 1), 5, 2.5)
		G.ctx.fill()
	G.ctx.fill_style = "#ffffff"
	G.ctx.font_str = "bold 11px Arial"
	G.ctx.fill_text("ЗДОРОВЬЕ • БРОНЯ" if G.player.armor > 0 else "ЗДОРОВЬЕ", 20, 80)
	draw_weapon_hud()
	if G.combo.mult > 1 and G.combo.timer > 0:
		G.ctx.font_str = "bold 22px Arial"
		G.ctx.text_align = "center"
		G.ctx.fill_style = "#ffd700"
		G.ctx.fill_text(U.cat("КОМБО x", G.combo.mult), G.view_w / 2.0, 40)
		G.ctx.fill_style = "rgba(255,215,0,0.4)"
		G.ctx.fill_rect(G.view_w / 2.0 - 60, 48, 120 * (G.combo.timer / 4.0), 4)
		G.ctx.text_align = "left"
	draw_wanted_stars()
	draw_edge_markers()
	if G.player.state == "driving" and G.player.car:
		var c = G.player.car
		var kmh = round(U.hyp(c.vx, c.vy) * 0.45)
		G.ctx.font_str = "bold 30px Arial"
		G.ctx.text_align = "right"
		G.ctx.fill_style = "rgba(0,0,0,0.45)"
		G.ctx.rr(G.view_w - 190, G.view_h - 86, 180, 76, 10)
		G.ctx.fill()
		G.ctx.fill_style = "#ffffff"
		G.ctx.fill_text(U.cat(kmh, " км/ч"), G.view_w - 22, G.view_h - 48)
		var ck = clamp(c.hp / float(c.maxHp), 0, 1)
		G.ctx.fill_style = "rgba(255,255,255,0.2)"
		G.ctx.rr(G.view_w - 178, G.view_h - 34, 156, 10, 5)
		G.ctx.fill()
		G.ctx.fill_style = "#3498db" if ck > 0.4 else "#e74c3c"
		if ck > 0:
			G.ctx.rr(G.view_w - 178, G.view_h - 34, 156 * ck, 10, 5)
			G.ctx.fill()
		# живая схема своей машины: видно вмятины, капот и каких дверей нет
		G.ctx.fill_style = "rgba(0,0,0,0.45)"
		G.ctx.rr(G.view_w - 252, G.view_h - 86, 56, 76, 10)
		G.ctx.fill()
		G.ctx.save()
		G.ctx.rr(G.view_w - 252, G.view_h - 86, 56, 76, 10)
		G.ctx.clip()
		G.ctx.translate(G.view_w - 224, G.view_h - 48)
		G.ctx.scale(1.3, 1.3)
		G.ctx.rotate(-PI / 2.0 - c.angle)
		G.ctx.translate(-c.x, -c.y)
		Render.draw_car(c)
		G.ctx.restore()
		if c.dmg and (U.at(c.dmg.doors, -1).st != "ok" or c.dmg.doors[1].st != "ok") and U.jmod(floor(G.time * 2), 2):
			G.ctx.font_str = "bold 10px Arial"
			G.ctx.text_align = "center"
			G.ctx.fill_style = "#ff8a65"
			G.ctx.fill_text("ДВЕРЬ!", G.view_w - 224, G.view_h - 90)
		G.ctx.text_align = "left"
	if G.busted_meter > 0.05:
		G.ctx.font_str = "bold 20px Arial"
		G.ctx.text_align = "center"
		G.ctx.fill_style = "#ff5252"
		G.ctx.fill_text("ЗАДЕРЖАНИЕ!", G.view_w / 2.0, G.view_h / 2.0 - 60)
		G.ctx.fill_style = "rgba(0,0,0,0.5)"
		G.ctx.rr(G.view_w / 2.0 - 110, G.view_h / 2.0 - 52, 220, 14, 7)
		G.ctx.fill()
		G.ctx.fill_style = "#ff5252"
		G.ctx.rr(G.view_w / 2.0 - 110, G.view_h / 2.0 - 52, 220 * clamp(G.busted_meter / float(Police.BUST_TIME), 0, 1), 14, 7)
		G.ctx.fill()
		G.ctx.text_align = "left"
	var hurt_k = 1 - (G.time - G.player.lastDmg) / 0.3
	if hurt_k > 0:
		G.ctx.fill_style = U.cat("rgba(255,0,0,", 0.18 * hurt_k, ")")
		G.ctx.fill_rect(0, 0, G.view_w, G.view_h)
	if G.player.health < 40:
		var g = G.ctx.create_radial_gradient(G.view_w / 2.0, G.view_h / 2.0, G.view_h * 0.3, G.view_w / 2.0, G.view_h / 2.0, G.view_h * 0.75)
		g.add_color_stop(0, "rgba(255,0,0,0)")
		g.add_color_stop(1, U.cat("rgba(255,0,0,", 0.35 * (1 - G.player.health / 40.0), ")"))
		G.ctx.fill_style = g
		G.ctx.fill_rect(0, 0, G.view_w, G.view_h)
	MissionDraw.draw_mission_hud()
	if G.hint_t > 0:
		G.ctx.global_alpha = clamp(G.hint_t, 0, 1)
		G.ctx.font_str = "13px Arial"
		G.ctx.fill_style = "#ffffff"
		G.ctx.fill_text("WASD • E — машина • ЛКМ — огонь • 1–5 — оружие • буква-маркер — миссия • J — работа • Y/N — звонок", 14, G.view_h - 14)
		G.ctx.global_alpha = 1

# toast — см. ручную реализацию

# ---------- вручную: замена DOM / браузерных API ----------
func toast(msg):
	Ui.toast(U.cat(msg))
