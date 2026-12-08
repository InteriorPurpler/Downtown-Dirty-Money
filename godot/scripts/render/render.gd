## Render — отрисовка мира: здания, пропсы, машины, частицы, кадр целиком.
extends Node

# ================= ОТРИСОВКА =================
func draw_props():
	var vx = G.cam.x + G.view_w / 2.0
	var vy = G.cam.y + G.view_h / 2.0
	var R = max(G.view_w, G.view_h) / float(min(1, G.cam.zoom)) * 0.75 + 40
	for p in Phys.props_visible(120):
		if not p.alive or not Cam.on_screen(p.x, p.y, 120):
			continue
		G.ctx.save()
		G.ctx.translate(p.x, p.y)
		if p.type == "tree":
			G.ctx.fill_style = "rgba(0,0,0,0.25)"
			G.ctx.begin_path()
			G.ctx.ellipse(3, 5, 16, 12, 0, 0, TAU)
			G.ctx.fill()
			G.ctx.fill_style = "#6d4c2f"
			G.ctx.fill_rect(-3, -3, 6, 6)
			G.ctx.fill_style = "#3f7a2e"
			G.ctx.begin_path()
			G.ctx.arc(0, 0, 15, 0, TAU)
			G.ctx.fill()
			G.ctx.fill_style = "#4e9440"
			G.ctx.begin_path()
			G.ctx.arc(-4, -4, 10, 0, TAU)
			G.ctx.fill()
			G.ctx.fill_style = "#5cab4e"
			G.ctx.begin_path()
			G.ctx.arc(3, -6, 6, 0, TAU)
			G.ctx.fill()
		elif p.type == "lamp":
			G.ctx.fill_style = "rgba(0,0,0,0.2)"
			G.ctx.begin_path()
			G.ctx.ellipse(2, 3, 7, 5, 0, 0, TAU)
			G.ctx.fill()
			G.ctx.fill_style = "#37474f"
			G.ctx.begin_path()
			G.ctx.arc(0, 0, 4, 0, TAU)
			G.ctx.fill()
			G.ctx.fill_style = "#ffeaa7"
			G.ctx.begin_path()
			G.ctx.arc(0, 0, 2.2, 0, TAU)
			G.ctx.fill()
		elif p.type == "trash":
			G.ctx.fill_style = "rgba(0,0,0,0.2)"
			G.ctx.begin_path()
			G.ctx.ellipse(2, 3, 9, 6, 0, 0, TAU)
			G.ctx.fill()
			G.ctx.fill_style = "#546e7a"
			G.ctx.rr(-6, -6, 12, 12, 3)
			G.ctx.fill()
			G.ctx.fill_style = "#37474f"
			G.ctx.rr(-4, -4, 8, 8, 2)
			G.ctx.fill()
		elif p.type == "hydrant":
			G.ctx.fill_style = "rgba(0,0,0,0.2)"
			G.ctx.begin_path()
			G.ctx.ellipse(2, 3, 7, 5, 0, 0, TAU)
			G.ctx.fill()
			G.ctx.fill_style = "#d63031"
			G.ctx.rr(-4, -5, 8, 10, 3)
			G.ctx.fill()
			G.ctx.fill_style = "#a71e22"
			G.ctx.begin_path()
			G.ctx.arc(0, -5, 3.5, 0, TAU)
			G.ctx.fill()
			G.ctx.fill_style = "#f1c40f"
			G.ctx.fill_rect(-5, -1, 10, 2.5)
		elif p.type == "bench":
			G.ctx.rotate(p.rot)
			G.ctx.fill_style = "rgba(0,0,0,0.2)"
			G.ctx.begin_path()
			G.ctx.ellipse(2, 4, 14, 7, 0, 0, TAU)
			G.ctx.fill()
			G.ctx.fill_style = "#8d6e63"
			G.ctx.rr(-12, -5, 24, 10, 3)
			G.ctx.fill()
			G.ctx.fill_style = "#6d4c2f"
			G.ctx.fill_rect(-12, -5, 24, 3)
		elif p.type == "pump":
			G.ctx.fill_style = "rgba(0,0,0,0.25)"
			G.ctx.fill_rect(-4, -5, 12, 12)
			G.ctx.fill_style = "#e53935"
			G.ctx.rr(-6, -7, 12, 14, 2)
			G.ctx.fill()
			G.ctx.fill_style = "#ffffff"
			G.ctx.fill_rect(-4, -5, 8, 4)
			G.ctx.fill_style = "#212121"
			G.ctx.fill_rect(4, -2, 4, 2)
		elif p.type == "fountain":
			G.ctx.fill_style = "#9e9e9e"
			G.ctx.begin_path()
			G.ctx.arc(0, 0, 24, 0, TAU)
			G.ctx.fill()
			G.ctx.fill_style = "#4fa3d9"
			G.ctx.begin_path()
			G.ctx.arc(0, 0, 20, 0, TAU)
			G.ctx.fill()
			G.ctx.stroke_style = "rgba(255,255,255,0.5)"
			G.ctx.line_width = 1.5
			for k in range(3):
				var rr0 = U.jmod(G.time * 12 + k * 7, 20)
				G.ctx.global_alpha = 1 - rr0 / 20.0
				G.ctx.begin_path()
				G.ctx.arc(0, 0, rr0, 0, TAU)
				G.ctx.stroke()
			G.ctx.global_alpha = 1
			G.ctx.fill_style = "#bdbdbd"
			G.ctx.begin_path()
			G.ctx.arc(0, 0, 6, 0, TAU)
			G.ctx.fill()
			G.ctx.fill_style = "rgba(220,240,255,0.9)"
			for k in range(6):
				var a = k / 6.0 * TAU + G.time
				G.ctx.begin_path()
				G.ctx.arc(cos(a) * 9, sin(a) * 9, 1.6, 0, TAU)
				G.ctx.fill()
		elif p.type == "statue":
			G.ctx.fill_style = "rgba(0,0,0,0.25)"
			G.ctx.fill_rect(-10, -8, 26, 26)
			G.ctx.fill_style = "#8d8d8d"
			G.ctx.fill_rect(-14, -14, 28, 28)
			G.ctx.fill_style = "#a5a5a5"
			G.ctx.fill_rect(-11, -11, 22, 22)
			G.ctx.fill_style = "#5d8a7a"
			G.ctx.begin_path()
			G.ctx.ellipse(0, 0, 4.5, 7.5, 0, 0, TAU)
			G.ctx.fill()
			G.ctx.begin_path()
			G.ctx.arc(1, 0, 3.6, 0, TAU)
			G.ctx.fill()
			G.ctx.stroke_style = "#5d8a7a"
			G.ctx.line_width = 2
			G.ctx.begin_path()
			G.ctx.move_to(0, -6)
			G.ctx.line_to(9, -10)
			G.ctx.stroke()
		elif p.type == "dumpster":
			G.ctx.rotate(p.rot)
			G.ctx.fill_style = "rgba(0,0,0,0.25)"
			G.ctx.fill_rect(-10, -6, 24, 16)
			G.ctx.fill_style = "#2e7d32"
			G.ctx.rr(-12, -8, 24, 16, 2)
			G.ctx.fill()
			G.ctx.fill_style = "#1b5e20"
			G.ctx.fill_rect(-12, -8, 12, 16)
			G.ctx.fill_style = "#388e3c"
			G.ctx.fill_rect(0, -8, 12, 16)
		elif p.type == "bush":
			G.ctx.fill_style = "rgba(0,0,0,0.2)"
			G.ctx.begin_path()
			G.ctx.ellipse(2, 4, 10, 7, 0, 0, TAU)
			G.ctx.fill()
			G.ctx.fill_style = "#4c8a3a"
			G.ctx.begin_path()
			G.ctx.arc(0, 0, 9, 0, TAU)
			G.ctx.fill()
			G.ctx.fill_style = "#62a64d"
			G.ctx.begin_path()
			G.ctx.arc(-3, -2, 5, 0, TAU)
			G.ctx.fill()
			G.ctx.begin_path()
			G.ctx.arc(3, 1, 4, 0, TAU)
			G.ctx.fill()
		elif p.type == "tlight":
			G.ctx.fill_style = "rgba(0,0,0,0.25)"
			G.ctx.begin_path()
			G.ctx.arc(2, 2, 4, 0, TAU)
			G.ctx.fill()
			G.ctx.fill_style = "#37474f"
			G.ctx.begin_path()
			G.ctx.arc(0, 0, 3.5, 0, TAU)
			G.ctx.fill()
		elif p.type == "cone":
			G.ctx.fill_style = "#e67e22"
			G.ctx.begin_path()
			G.ctx.move_to(0, -7)
			G.ctx.line_to(6, 6)
			G.ctx.line_to(-6, 6)
			G.ctx.close_path()
			G.ctx.fill()
			G.ctx.fill_style = "#ffffff"
			G.ctx.fill_rect(-3.5, -1, 7, 2.5)
		G.ctx.restore()

func draw_hospital(b):
	var near = G.game_state == "playing" and G.player and abs(G.player.x - (b.x + b.w / 2.0)) < b.w / 2.0 + 10 and abs(G.player.y - (b.y + b.h / 2.0)) < b.h / 2.0 + 10
	G.ctx.global_alpha = 0.35 if near else 1
	G.ctx.fill_style = "rgba(0,0,0,0.28)"
	G.ctx.fill_rect(b.x + 7, b.y + 9, b.w, b.h)
	G.ctx.fill_style = b.color
	G.ctx.fill_rect(b.x, b.y, b.w, b.h)
	G.ctx.fill_style = "rgba(0,0,0,0.12)"
	G.ctx.fill_rect(b.x, b.y + b.h - 8, b.w, 8)
	G.ctx.fill_rect(b.x + b.w - 8, b.y, 8, b.h)
	G.ctx.stroke_style = "rgba(0,0,0,0.12)"
	G.ctx.line_width = 4
	G.ctx.stroke_rect(b.x + 9, b.y + 9, b.w - 18, b.h - 18)
	# вертолётная площадка
	var hx = b.x + b.w * 0.3
	var hy = b.y + b.h * 0.47
	G.ctx.fill_style = "#5d6d7e"
	G.ctx.begin_path()
	G.ctx.arc(hx, hy, 33, 0, TAU)
	G.ctx.fill()
	G.ctx.stroke_style = "#f5d76e"
	G.ctx.line_width = 3
	G.ctx.begin_path()
	G.ctx.arc(hx, hy, 27, 0, TAU)
	G.ctx.stroke()
	G.ctx.fill_style = "#ffffff"
	G.ctx.font_str = "900 30px Arial Black, Arial"
	G.ctx.text_align = "center"
	G.ctx.text_baseline = "middle"
	G.ctx.fill_text("H", hx, hy + 1)
	# красный крест
	var cx = b.x + b.w * 0.72
	var cy = b.y + b.h * 0.47
	G.ctx.fill_style = "#ffffff"
	G.ctx.begin_path()
	G.ctx.arc(cx, cy, 30, 0, TAU)
	G.ctx.fill()
	G.ctx.stroke_style = "rgba(0,0,0,0.1)"
	G.ctx.line_width = 2
	G.ctx.stroke()
	G.ctx.fill_style = "#e53935"
	G.ctx.fill_rect(cx - 8, cy - 23, 16, 46)
	G.ctx.fill_rect(cx - 23, cy - 8, 46, 16)
	# кондиционеры
	G.ctx.fill_style = "#b0bec5"
	G.ctx.fill_rect(b.x + 16, b.y + 14, 16, 12)
	G.ctx.fill_rect(b.x + b.w - 34, b.y + 14, 16, 12)
	# вывеска и раздвижные двери
	G.ctx.fill_style = "#c62828"
	G.ctx.rr(b.doorX - 44, b.y + b.h - 26, 88, 15, 4)
	G.ctx.fill()
	G.ctx.fill_style = "#ffffff"
	G.ctx.font_str = "bold 10px Arial"
	G.ctx.fill_text("БОЛЬНИЦА", b.doorX, b.y + b.h - 18)
	G.ctx.text_baseline = "alphabetic"
	draw_doors(b, b.y + b.h - 6)
	G.ctx.global_alpha = 1

func draw_doors(b, y):
	var open = b.door if b.door else 0
	G.ctx.fill_style = "#263238"
	G.ctx.fill_rect(b.doorX - 22, y, 44, 6)
	G.ctx.fill_style = "rgba(150,210,240,0.9)"
	G.ctx.fill_rect(b.doorX - 21 - open * 17, y + 1, 20, 4)
	G.ctx.fill_rect(b.doorX + 1 + open * 17, y + 1, 20, 4)

func draw_station(b):
	var near = G.game_state == "playing" and G.player and abs(G.player.x - (b.x + b.w / 2.0)) < b.w / 2.0 + 10 and abs(G.player.y - (b.y + b.h / 2.0)) < b.h / 2.0 + 10
	G.ctx.global_alpha = 0.35 if near else 1
	G.ctx.fill_style = "rgba(0,0,0,0.28)"
	G.ctx.fill_rect(b.x + 7, b.y + 9, b.w, b.h)
	G.ctx.fill_style = b.color
	G.ctx.fill_rect(b.x, b.y, b.w, b.h)
	G.ctx.fill_style = "rgba(0,0,0,0.18)"
	G.ctx.fill_rect(b.x, b.y + b.h - 8, b.w, 8)
	G.ctx.fill_rect(b.x + b.w - 8, b.y, 8, b.h)
	G.ctx.fill_style = "rgba(255,255,255,0.08)"
	G.ctx.fill_rect(b.x, b.y, b.w, 6)
	G.ctx.fill_rect(b.x, b.y, 6, b.h)
	G.ctx.stroke_style = "rgba(0,0,0,0.2)"
	G.ctx.line_width = 4
	G.ctx.stroke_rect(b.x + 9, b.y + 9, b.w - 18, b.h - 18)
	# эмблема: золотая звезда на синем круге
	var cx = b.x + b.w * 0.5
	var cy = b.y + b.h * 0.56
	G.ctx.fill_style = "#1b2a4a"
	G.ctx.begin_path()
	G.ctx.arc(cx, cy, 33, 0, TAU)
	G.ctx.fill()
	G.ctx.stroke_style = "#f5d76e"
	G.ctx.line_width = 3
	G.ctx.begin_path()
	G.ctx.arc(cx, cy, 28, 0, TAU)
	G.ctx.stroke()
	G.ctx.star_path(cx, cy, 21, -PI / 2.0)
	G.ctx.fill_style = "#f5d76e"
	G.ctx.fill()
	G.ctx.fill_style = "#1b2a4a"
	G.ctx.begin_path()
	G.ctx.arc(cx, cy, 6, 0, TAU)
	G.ctx.fill()
	# кондиционеры и антенна с огоньком
	G.ctx.fill_style = "#90a4ae"
	G.ctx.fill_rect(b.x + 16, b.y + b.h - 30, 16, 12)
	G.ctx.fill_rect(b.x + 36, b.y + b.h - 30, 16, 12)
	G.ctx.fill_style = "#b0bec5"
	G.ctx.begin_path()
	G.ctx.arc(b.x + b.w - 24, b.y + b.h - 26, 5, 0, TAU)
	G.ctx.fill()
	G.ctx.fill_style = "#ff5252" if U.jmod(floor(G.time * 2), 2) else "#5d1f1f"
	G.ctx.begin_path()
	G.ctx.arc(b.x + b.w - 24, b.y + b.h - 26, 2, 0, TAU)
	G.ctx.fill()
	# вывеска и двери (вход сверху)
	G.ctx.fill_style = "#1565c0"
	G.ctx.rr(b.doorX - 44, b.y + 10, 88, 15, 4)
	G.ctx.fill()
	G.ctx.fill_style = "#ffffff"
	G.ctx.font_str = "bold 10px Arial"
	G.ctx.text_align = "center"
	G.ctx.text_baseline = "middle"
	G.ctx.fill_text("ПОЛИЦИЯ", b.doorX, b.y + 18)
	G.ctx.text_baseline = "alphabetic"
	draw_doors(b, b.y)
	G.ctx.global_alpha = 1

func draw_buildings():
	var vx = G.cam.x + G.view_w / 2.0
	var vy = G.cam.y + G.view_h / 2.0
	var R = max(G.view_w, G.view_h) / float(min(1, G.cam.zoom)) * 0.75 + 60
	var vis = G.buildings.filter(func(b): return abs(b.x + b.w / 2.0 - vx) < R + b.w / 2.0 and abs(b.y + b.h / 2.0 - vy) < R + b.h / 2.0)
	# тени от высоты (солнце слева сверху)
	G.ctx.fill_style = "rgba(0,0,0,0.24)"
	for b in vis:
		if b.hospital or b.station or b.shop or U.g(b, "garageB") or U.g(b, "bankB"):
			continue
		var sh = 4 + b.hgt * 5
		G.ctx.begin_path()
		G.ctx.move_to(b.x + b.w, b.y)
		G.ctx.line_to(b.x + b.w + sh, b.y + sh)
		G.ctx.line_to(b.x + b.w + sh, b.y + b.h + sh)
		G.ctx.line_to(b.x + sh, b.y + b.h + sh)
		G.ctx.line_to(b.x, b.y + b.h)
		G.ctx.line_to(b.x + b.w, b.y + b.h)
		G.ctx.close_path()
		G.ctx.fill()
	for b in vis:
		if b.hospital:
			draw_hospital(b)
			continue
		if b.station:
			draw_station(b)
			continue
		if b.shop:
			Shop.draw_shop_building(b)
			continue
		if U.g(b, "garageB"):
			Special.draw_garage(b)
			continue
		if U.g(b, "bankB"):
			Special.draw_bank(b)
			continue
		var near = G.player and abs(G.player.x - (b.x + b.w / 2.0)) < b.w / 2.0 + 30 and abs(G.player.y - (b.y + b.h / 2.0)) < b.h / 2.0 + 30
		G.ctx.global_alpha = 0.3 if near else 1
		City.draw_roof(b)
		G.ctx.global_alpha = 1

func draw_car(c):
	G.ctx.save()
	G.ctx.translate(c.x, c.y)
	G.ctx.rotate(c.angle)
	G.ctx.fill_style = "rgba(0,0,0,0.3)"
	G.ctx.begin_path()
	G.ctx.ellipse(3, 5, c.len * 0.52, c.wid * 0.55, 0, 0, TAU)
	G.ctx.fill()
	var body = "#3a3a3a" if c.wrecked else c.color
	G.ctx.fill_style = "#151515"
	var wy = c.wid / 2.0 - 2
	var wx = c.len * 0.32
	var wheel = func(x, y, steer):
		G.ctx.save()
		G.ctx.translate(x, y)
		G.ctx.rotate(steer)
		G.ctx.rr(-5, -3, 10, 6, 2)
		G.ctx.fill()
		G.ctx.restore()
	
	wheel.call(wx, -wy, c.steerVis)
	wheel.call(wx, wy, c.steerVis)
	wheel.call(-wx, -wy, 0)
	wheel.call(-wx, wy, 0)
	var dm = c.dmg
	var P = null
	if dm or not G.ctx.geo_begin("%s|%s|%s" % [body, c.len, c.wid]):
		G.ctx.fill_style = body
		if dm:
			P = CarDraw.car_body_path(c)
		else:
			G.ctx.rr(-c.len / 2.0, -c.wid / 2.0, c.len, c.wid, 7)
		G.ctx.fill()
		G.ctx.stroke_style = "rgba(0,0,0,0.35)"
		G.ctx.line_width = 2
		G.ctx.stroke()
		G.ctx.stroke_style = "rgba(0,0,0,0.2)"
		G.ctx.line_width = 1.5
		if not dm or not U.g(dm, "hoodOff") and dm.hood <= 0.6:
			G.ctx.begin_path()
			G.ctx.move_to(c.len * 0.18, -c.wid / 2.0 + 3)
			G.ctx.line_to(c.len * 0.18, c.wid / 2.0 - 3)
			G.ctx.stroke()
		if dm:
			CarDraw.draw_car_damage(c, body, P)
		G.ctx.fill_style = "rgba(20,30,45,0.85)"
		G.ctx.rr(-c.len * 0.24, -c.wid * 0.38, c.len * 0.42, c.wid * 0.76, 5)
		G.ctx.fill()
		G.ctx.fill_style = "rgba(140,200,235,0.7)"
		G.ctx.rr(c.len * 0.14, -c.wid * 0.36, c.len * 0.1, c.wid * 0.72, 3)
		G.ctx.fill()
		G.ctx.rr(-c.len * 0.3, -c.wid * 0.36, c.len * 0.08, c.wid * 0.72, 3)
		G.ctx.fill()
		G.ctx.fill_style = "rgba(255,255,255,0.14)"
		G.ctx.rr(-c.len * 0.2, -c.wid * 0.3, c.len * 0.3, c.wid * 0.6, 4)
		G.ctx.fill()
		if dm:
			CarDraw.draw_car_glass_damage(c)
		G.ctx.geo_end()
	if c.type == "police" and not c.wrecked:
		G.ctx.fill_style = "#2c3e50"
		G.ctx.rr(-c.len * 0.24, -c.wid * 0.38, c.len * 0.42, c.wid * 0.76, 5)
		G.ctx.fill()
		G.ctx.fill_style = "#ecf0f1"
		G.ctx.font_str = "bold 7px Arial"
		G.ctx.text_align = "center"
		G.ctx.fill_text("POLICE", 0, 2.5)
		var lit = c.ai == "cop" or c.driver == G.player
		var ph = U.jmod(floor(G.time * 5 + c.lightPhase), 2)
		# мигалка: половинки красная/синяя, горят только у патрульных в деле
		G.ctx.fill_style = "#ff2d2d" if lit and ph == 0 else "#7a2a2a"
		G.ctx.rr(-5, -c.wid * 0.3, 10, c.wid * 0.3, 2)
		G.ctx.fill()
		G.ctx.fill_style = "#2d7dff" if lit and ph == 1 else "#2a3f7a"
		G.ctx.rr(-5, 0, 10, c.wid * 0.3, 2)
		G.ctx.fill()
		if lit:
			G.ctx.fill_style = "rgba(255,45,45,0.22)" if ph == 0 else "rgba(45,125,255,0.22)"
			G.ctx.begin_path()
			G.ctx.arc(0, -6 if ph == 0 else 6, 28, 0, TAU)
			G.ctx.fill()
	# водитель виден через лобовое стекло
	var look = Traffic.car_driver_look(c) if not c.wrecked and not (G.player.anim and G.player.anim.car == c and G.player.anim.phase != "walk") else null
	if look:
		var sx = c.len * 0.06
		var sy = -c.wid * 0.17
		G.ctx.fill_style = look.shirt
		G.ctx.begin_path()
		G.ctx.ellipse(sx - 1.5, sy, 3.2, 5, 0, 0, TAU)
		G.ctx.fill()
		G.ctx.fill_style = look.skin
		G.ctx.begin_path()
		G.ctx.arc(sx + 0.5, sy, 3.3, 0, TAU)
		G.ctx.fill()
		G.ctx.fill_style = look.hair
		G.ctx.begin_path()
		G.ctx.arc(sx - 0.3, sy, 3.4 if U.g(look, "cap") else 3, 0, TAU)
		G.ctx.fill()
		if U.g(look, "cap"):
			G.ctx.begin_path()
			G.ctx.ellipse(sx + 2.8, sy, 1.6, 2.6, 0, 0, TAU)
			G.ctx.fill()
		# руки на руле
		G.ctx.fill_style = look.skin
		G.ctx.begin_path()
		G.ctx.arc(sx + 5, sy - 2.6, 1.3, 0, TAU)
		G.ctx.arc(sx + 5, sy + 2.6, 1.3, 0, TAU)
		G.ctx.fill()
	# двери: открытая при посадке, болтающаяся на петле или оторванная (пустой проём)
	for sd in [-1, 1]:
		var st = U.at(dm.doors, sd).st if dm else "ok"
		var anim_a = c.door * 1.05 if c.door > 0.01 and (c.doorSide if c.doorSide else -1) == sd else 0
		if st == "off":
			var x0 = -c.len * 0.13
			var x1 = c.len * 0.2
			var y = -c.wid / 2.0 if sd < 0 else c.wid / 2.0 - 4.5
			G.ctx.fill_style = "#121216"
			G.ctx.fill_rect(x0, y, x1 - x0, 4.5)
			G.ctx.fill_style = "#4b3a2c"
			G.ctx.fill_rect(x0 + 2, y + 2.5 if sd < 0 else y, (x1 - x0) * 0.55, 2)  # край сиденья
			if look and sd < 0:
				G.ctx.fill_style = look.shirt
				G.ctx.begin_path()
				G.ctx.ellipse(c.len * 0.02, -c.wid / 2.0 + 3.2, 4, 2, 0, 0, TAU)
				G.ctx.fill()  # плечо водителя
			G.ctx.fill_style = "#8a8f96"
			G.ctx.fill_rect(x1 - 1.5, y + (0 if sd < 0 else 2.5), 1.5, 2)
			G.ctx.fill_rect(x1 - 1.5, y + (2.5 if sd < 0 else 0), 1.5, 1.5)  # петли
		elif st == "hang" or anim_a > 0:
			CarDraw.draw_door_leaf(c, sd, max(anim_a, U.at(dm.doors, sd).a if st == "hang" else 0), body)
	if c.type == "taxi" and not c.wrecked:
		G.ctx.fill_style = "#111111"
		G.ctx.fill_rect(-c.len * 0.24, -2, c.len * 0.42, 4)
		G.ctx.fill_style = "#f5d76e"
		G.ctx.rr(-5, -4, 10, 8, 2)
		G.ctx.fill()
	if c.ambulance and not c.wrecked:
		G.ctx.fill_style = "#e53935"
		G.ctx.fill_rect(-c.len / 2.0 + 2, -c.wid / 2.0, c.len - 4, 2.5)
		G.ctx.fill_rect(-c.len / 2.0 + 2, c.wid / 2.0 - 2.5, c.len - 4, 2.5)
		G.ctx.fill_style = "#ffffff"
		G.ctx.rr(-c.len * 0.42, -c.wid * 0.4, c.len * 0.5, c.wid * 0.8, 4)
		G.ctx.fill()
		G.ctx.fill_style = "#e53935"
		G.ctx.fill_rect(-c.len * 0.17 - 2.5, -7, 5, 14)
		G.ctx.fill_rect(-c.len * 0.17 - 7, -2.5, 14, 5)
		var ph = U.jmod(floor(G.time * 4), 2)
		G.ctx.fill_style = "#ff3b30" if ph else "#ffffff"
		G.ctx.fill_rect(c.len * 0.1, -c.wid * 0.3, 3, c.wid * 0.6)
	elif c.type == "van" and not c.wrecked:
		G.ctx.fill_style = "rgba(255,255,255,0.18)"
		G.ctx.rr(-c.len * 0.42, -c.wid * 0.4, c.len * 0.5, c.wid * 0.8, 4)
		G.ctx.fill()
	if not c.wrecked:
		var D = dm.dent if dm else null
		var lamp = func(x, y, on, off, dd, dir):
			var bx = x - dir * dd
			if dd > 3:
				G.ctx.fill_style = "#2a2a2a"
				G.ctx.fill_rect(bx, y, 3, 5)
				G.ctx.fill_style = "rgba(220,240,255,0.6)"
				G.ctx.fill_rect(bx + 1, y + 1.5, 1.2, 1.2)
			else:
				G.ctx.fill_style = on if on else off
				G.ctx.fill_rect(bx, y, 3, 5)
		
		lamp.call(c.len / 2.0 - 3, -c.wid / 2.0 + 3, "#fff8c9", null, D[0] if D else 0, 1)
		lamp.call(c.len / 2.0 - 3, c.wid / 2.0 - 8, "#fff8c9", null, D[4] if D else 0, 1)
		var tl = "#ff3b30" if c.brakeLight else "#a71e22"
		lamp.call(-c.len / 2.0, -c.wid / 2.0 + 3, tl, null, D[16] if D else 0, -1)
		lamp.call(-c.len / 2.0, c.wid / 2.0 - 8, tl, null, D[12] if D else 0, -1)
	if dm and U.g(dm, "bumperFOff"):
		G.ctx.fill_style = "#2b2b2b"
		G.ctx.fill_rect(c.len / 2.0 - 2 - (U.at(dm.dent, 2) if U.at(dm.dent, 2) else 0), -c.wid * 0.3, 1.5, c.wid * 0.6)
	G.ctx.restore()

func draw_car_parts():
	for pt in G.car_parts:
		if not Cam.on_screen(pt.x, pt.y, 60): continue
		G.ctx.save()
		G.ctx.translate(pt.x, pt.y)
		G.ctx.rotate(pt.a)
		G.ctx.global_alpha = clamp((50 - pt.t) / 6.0, 0, 1)
		var sc = 1 + pt.h * 0.25
		G.ctx.scale(sc, sc)
		G.ctx.fill_style = "rgba(0,0,0,0.28)"
		G.ctx.rr(-pt.len / 2.0 + 1.5 + pt.h * 5, -pt.wid / 2.0 + 2 + pt.h * 6, pt.len, pt.wid, 2)
		G.ctx.fill()
		if pt.kind == "door":
			G.ctx.fill_style = pt.color
			G.ctx.rr(-pt.len / 2.0, -pt.wid / 2.0, pt.len, pt.wid, 1.5)
			G.ctx.fill()
			G.ctx.stroke_style = "rgba(0,0,0,0.55)"
			G.ctx.line_width = 1
			G.ctx.stroke()
			G.ctx.fill_style = "rgba(140,200,235,0.75)"
			G.ctx.fill_rect(-pt.len * 0.28, -0.9, pt.len * 0.45, 1.8)
			G.ctx.fill_style = "#8a8f96"
			G.ctx.fill_rect(pt.len / 2.0 - 1.5, -pt.wid / 2.0, 1.5, pt.wid)
		elif pt.kind == "hood":
			G.ctx.fill_style = pt.color
			G.ctx.rr(-pt.len / 2.0, -pt.wid / 2.0, pt.len, pt.wid, 3)
			G.ctx.fill()
			G.ctx.stroke_style = "rgba(0,0,0,0.5)"
			G.ctx.line_width = 1
			G.ctx.stroke()
			G.ctx.stroke_style = "rgba(0,0,0,0.3)"
			G.ctx.begin_path()
			G.ctx.move_to(-pt.len * 0.1, -pt.wid * 0.45)
			G.ctx.line_to(pt.len * 0.12, -pt.wid * 0.05)
			G.ctx.line_to(-pt.len * 0.05, pt.wid * 0.45)
			G.ctx.stroke()
			G.ctx.fill_style = "rgba(255,255,255,0.12)"
			G.ctx.fill_rect(-pt.len / 2.0 + 2, -pt.wid / 2.0 + 2, pt.len * 0.4, pt.wid - 4)
		else:
			G.ctx.fill_style = "#2b2b2b"
			G.ctx.rr(-pt.len / 2.0, -pt.wid / 2.0, pt.len, pt.wid, 2)
			G.ctx.fill()
			G.ctx.fill_style = pt.color
			G.ctx.fill_rect(-pt.len / 2.0 + 0.8, -pt.wid / 2.0 + 2, 1.2, pt.wid - 4)
		G.ctx.restore()
	G.ctx.global_alpha = 1

func draw_pickups():
	for m in G.pickups:
		if not Cam.on_screen(m.x, m.y, 40): continue
		G.ctx.save()
		G.ctx.translate(m.x, m.y + sin(m.t) * 2)
		G.ctx.rotate(sin(m.t * 0.7) * 0.3)
		G.ctx.fill_style = "rgba(0,0,0,0.2)"
		G.ctx.begin_path()
		G.ctx.ellipse(1, 4, 8, 4, 0, 0, TAU)
		G.ctx.fill()
		G.ctx.fill_style = "#27ae60"
		G.ctx.rr(-7, -4, 14, 8, 2)
		G.ctx.fill()
		G.ctx.fill_style = "#2ecc71"
		G.ctx.rr(-5, -3, 10, 6, 1)
		G.ctx.fill()
		G.ctx.fill_style = "#145a32"
		G.ctx.font_str = "bold 7px Arial"
		G.ctx.text_align = "center"
		G.ctx.fill_text("$", 0, 2.5)
		G.ctx.restore()

func draw_bullets():
	G.ctx.line_cap = "round"
	for b in G.bullets:
		G.ctx.line_width = U.gor(b, "width", 2.5)
		G.ctx.stroke_style = b.color if b.color else ("rgba(255,120,90,0.95)" if b.owner == "cop" else "rgba(255,240,150,0.9)")
		var tl = 0.035 if b.color else 0.02
		G.ctx.begin_path()
		G.ctx.move_to(b.x - b.vx * tl, b.y - b.vy * tl)
		G.ctx.line_to(b.x, b.y)
		G.ctx.stroke()

func draw_particles():
	for p in G.particles:
		var k = 1 - p.life / float(p.maxLife)
		G.ctx.global_alpha = clamp(k * 1.4, 0, 1)
		if p.type == "wave":
			G.ctx.stroke_style = p.color
			G.ctx.line_width = 6 * k + 1
			var R = p.size + (1 - k) * p.maxR
			G.ctx.begin_path()
			G.ctx.arc(p.x, p.y, R, p.rot - 0.62, p.rot + 0.62)
			G.ctx.stroke()
		elif p.type == "ring":
			G.ctx.stroke_style = p.color
			G.ctx.line_width = 4 * k + 1
			G.ctx.begin_path()
			G.ctx.arc(p.x, p.y, p.size + (1 - k) * p.maxR, 0, TAU)
			G.ctx.stroke()
		elif p.type == "debris":
			G.ctx.save()
			G.ctx.translate(p.x, p.y)
			G.ctx.rotate(p.rot)
			G.ctx.fill_style = p.color
			G.ctx.fill_rect(-p.size / 2.0, -p.size / 2.0, p.size, p.size * 0.7)
			G.ctx.restore()
		elif p.type == "flash":
			G.ctx.fill_style = p.color
			G.ctx.begin_path()
			G.ctx.arc(p.x, p.y, p.size * k + 1, 0, TAU)
			G.ctx.fill()
		elif p.type == "water":
			G.ctx.fill_style = p.color
			G.ctx.begin_path()
			G.ctx.arc(p.x, p.y, p.size, 0, TAU)
			G.ctx.fill()
		elif p.type == "spark":
			G.ctx.fill_style = p.color
			G.ctx.fill_rect(p.x - p.size / 2.0, p.y - p.size / 2.0, p.size, p.size)
		elif p.type == "fire":
			G.ctx.fill_style = p.color
			G.ctx.begin_path()
			G.ctx.arc(p.x, p.y, p.size * (0.5 + k * 0.5), 0, TAU)
			G.ctx.fill()
		else:
			G.ctx.fill_style = p.color
			G.ctx.begin_path()
			G.ctx.arc(p.x, p.y, p.size, 0, TAU)
			G.ctx.fill()
	G.ctx.global_alpha = 1

func draw_floaters():
	G.ctx.font_str = "bold 14px Arial"
	G.ctx.text_align = "center"
	for f in G.floaters:
		var k = 1 - f.life / float(f.maxLife)
		G.ctx.global_alpha = clamp(k * 1.5, 0, 1)
		G.ctx.fill_style = "#000000"
		G.ctx.fill_text(f.text, f.x + 1, f.y - f.life * 30 + 1)
		G.ctx.fill_style = f.color
		G.ctx.fill_text(f.text, f.x, f.y - f.life * 30)
	G.ctx.global_alpha = 1

func render():
	G.ctx.set_transform(G.dpr, 0, 0, G.dpr, 0, 0)
	G.ctx.fill_style = "#20242c"
	G.ctx.fill_rect(0, 0, G.view_w, G.view_h)
	var shx = U.rand(-G.cam.shake, G.cam.shake)
	var shy = U.rand(-G.cam.shake, G.cam.shake)
	G.cam.shx = shx
	G.cam.shy = shy
	G.ctx.save()
	# камера с зумом и наклоном вокруг центра экрана
	G.ctx.translate(G.view_w / 2.0 + shx, G.view_h / 2.0 + shy)
	if U.g(G.cam, "rot"):
		G.ctx.rotate(G.cam.rot)
	if G.cam.zoom != 1:
		G.ctx.scale(G.cam.zoom, G.cam.zoom)
	G.ctx.translate(-(G.cam.x + G.view_w / 2.0), -(G.cam.y + G.view_h / 2.0))
	G.ctx.draw_layer(G.ground)
	G.ctx.draw_layer(G.skids)
	Gangs.draw_turf()
	World.draw_weather_ground()
	MissionDraw.draw_mission_world()
	City.draw_traffic_lights(0)
	draw_props()
	draw_car_parts()
	draw_pickups()
	Crates.draw_crates()
	draw_bullets()
	if G.player.state == "dead":
		People.draw_downed_ped(G.player)
	for c in G.cars:
		if Cam.on_screen(c.x, c.y, 90): draw_car(c)
	WeaponDraw.draw_drive_by()
	for p in G.peds:
		if Cam.on_screen(p.x, p.y, 70): People.draw_ped(p)
	if G.player.state == "foot" or G.player.state == "arrested":
		People.draw_player()
	WeaponDraw.draw_laser()
	WeaponDraw.draw_flames_and_fires()
	WeaponDraw.draw_projectiles()
	draw_particles()
	City.draw_traffic_lights(1)
	draw_buildings()
	City.draw_overlays()
	G.ctx.save()
	G.ctx.set_transform(G.dpr, 0, 0, G.dpr, 0, 0)
	World.draw_lighting()
	G.ctx.restore()
	draw_floaters()
	if G.game_state == "playing" and G.player.state == "foot" and Shop.near_shop():
		G.ctx.font_str = "bold 13px Arial"
		G.ctx.text_align = "center"
		G.ctx.fill_style = "rgba(0,0,0,0.7)"
		G.ctx.rr(G.player.x - 86, G.player.y - 52, 172, 20, 6)
		G.ctx.fill()
		G.ctx.fill_style = "#ff8a80" if G.wanted > 0 else "#ffd54f"
		G.ctx.fill_text("Закрыто — ты в розыске!" if G.wanted > 0 else "E — оружейный магазин", G.player.x, G.player.y - 38)
	elif G.game_state == "playing" and G.player.state == "foot":
		var near_car = false
		if not G.player.anim:
			for c in G.cars:
				if not c.wrecked and U.hyp(c.vx, c.vy) < 160 and U.dist2(c.x, c.y, G.player.x, G.player.y) < 80 * 80:
					near_car = true
					break
		if near_car:
			G.ctx.font_str = "bold 13px Arial"
			G.ctx.text_align = "center"
			G.ctx.fill_style = "rgba(0,0,0,0.6)"
			G.ctx.rr(G.player.x - 62, G.player.y - 52, 124, 20, 6)
			G.ctx.fill()
			G.ctx.fill_style = "#ffffff"
			G.ctx.fill_text("E — сесть в машину", G.player.x, G.player.y - 38)
	G.ctx.restore()
	World.draw_rain_screen()
	Death.draw_cinematic()
	if G.game_state == "playing" or G.game_state == "paused":
		Hud.draw_hud()
		PassCard.draw_pass_card()
		Saves.draw_save_flash()
	if G.game_state == "dialog":
		MissionDraw.draw_dialog()
	if U.g(Inp.touch_move, "active"):
		G.ctx.global_alpha = 0.25
		G.ctx.fill_style = "#ffffff"
		G.ctx.begin_path()
		G.ctx.arc(Inp.touch_move.ox, Inp.touch_move.oy, 42, 0, TAU)
		G.ctx.fill()
		G.ctx.global_alpha = 0.5
		G.ctx.begin_path()
		G.ctx.arc(Inp.touch_move.x, Inp.touch_move.y, 24, 0, TAU)
		G.ctx.fill()
		G.ctx.global_alpha = 1

