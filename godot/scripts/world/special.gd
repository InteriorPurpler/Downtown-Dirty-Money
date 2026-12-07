## Special — особые здания: гараж Винни и банк.
extends Node

func contact_pos(id):
	if id == "vinnie":
		return { "x": G.garage.doorX + 64, "y": G.garage.doorY + 22 } if G.garage else { "x": 400, "y": 400 }
	if id == "rico":
		var b = Gangs.block_rect(2, 3)
		return { "x": b.x + G.BLOCK - 13, "y": b.y + G.BLOCK / 2.0 }
	var b = Gangs.block_rect(6, 5)
	return { "x": b.x + G.BLOCK / 2.0, "y": b.y + 13 }

# куда приезжают машины к гаражу: проезжая часть перед воротами
func garage_drop():
	return { "x": G.garage.doorX, "y": G.garage.doorY + 50 } if G.garage else { "x": 400, "y": 400 }

# ---------- особые здания: гараж Винни и банк ----------
func gen_special_v2(i, j, bx, by):
	if i == 1 and j == 1:
		var g = Ent.Bld.new().fill({ "x": bx + 30, "y": by + 44, "w": G.BLOCK - 60, "h": G.BLOCK - 44 - 70, "color": "#3a3f47", "details": [], "garageB": true })
		g.doorX = g.x + g.w / 2.0
		g.doorY = g.y + g.h
		g.door = 0
		g.shut = 0
		G.buildings.append(g)
		G.garage = g
		City.add_prop("lamp", g.doorX - 70, by + G.BLOCK - 10)
		City.add_prop("lamp", g.doorX + 70, by + G.BLOCK - 10)
		City.add_prop("dumpster", g.x + g.w + 14, g.y + 40)
		return true
	if i == 4 and j == 5:
		var b = Ent.Bld.new().fill({ "x": bx + 26, "y": by + 30, "w": G.BLOCK - 52, "h": G.BLOCK - 30 - 72, "color": "#e8e2d0", "details": [], "bankB": true })
		b.doorX = b.x + b.w / 2.0
		b.doorY = b.y + b.h
		b.door = 0
		G.buildings.append(b)
		G.bank = b
		City.add_prop("lamp", b.doorX - 56, by + G.BLOCK - 10)
		City.add_prop("lamp", b.doorX + 56, by + G.BLOCK - 10)
		City.add_prop("tree", b.x - 4, by + G.BLOCK - 30)
		City.add_prop("tree", b.x + b.w + 4, by + G.BLOCK - 30)
		return true
	return false

func draw_garage(b):
	var near = G.player and abs(G.player.x - (b.x + b.w / 2.0)) < b.w / 2.0 + 10 and abs(G.player.y - (b.y + b.h / 2.0)) < b.h / 2.0 + 10
	G.ctx.global_alpha = 0.35 if near else 1
	G.ctx.fill_style = "rgba(0,0,0,0.3)"
	G.ctx.fill_rect(b.x + 8, b.y + 10, b.w, b.h)
	G.ctx.fill_style = b.color
	G.ctx.fill_rect(b.x, b.y, b.w, b.h)
	# профнастил
	G.ctx.fill_style = "rgba(255,255,255,0.05)"
	for y in range(int(b.y + 4), ceili(b.y + b.h - 30), 9):
		G.ctx.fill_rect(b.x + 4, y, b.w - 8, 4)
	G.ctx.fill_style = "rgba(0,0,0,0.28)"
	G.ctx.fill_rect(b.x + b.w - 8, b.y, 8, b.h)
	# вывеска
	var cx = b.x + b.w / 2.0
	var cy = b.y + 36
	G.ctx.fill_style = "#151515"
	G.ctx.rr(cx - 70, cy - 18, 140, 36, 6)
	G.ctx.fill()
	G.ctx.stroke_style = "#ffa726"
	G.ctx.line_width = 2
	G.ctx.stroke()
	G.ctx.fill_style = "#ffa726"
	G.ctx.font_str = "900 15px Arial Black, Arial"
	G.ctx.text_align = "center"
	G.ctx.text_baseline = "middle"
	G.ctx.fill_text("VINNIE", cx, cy - 6)
	G.ctx.font_str = "bold 10px Arial"
	G.ctx.fill_style = "#ffe0b2"
	G.ctx.fill_text("MOTORS • ПОКРАСКА", cx, cy + 9)
	# гаечный ключ
	G.ctx.save()
	G.ctx.translate(cx, b.y + b.h * 0.55)
	G.ctx.rotate(-0.6)
	G.ctx.fill_style = "#90a4ae"
	G.ctx.fill_rect(-22, -3, 44, 6)
	G.ctx.begin_path()
	G.ctx.arc(-24, 0, 7, 0, TAU)
	G.ctx.fill()
	G.ctx.fill_style = b.color
	G.ctx.fill_rect(-31, -2.5, 8, 5)
	G.ctx.restore()
	# ворота с полосами (открываются, когда игрок заезжает)
	var gw = 92
	var gx = b.doorX - gw / 2.0
	var gy = b.y + b.h - 12
	var open = clamp(b.door, 0, 1)
	G.ctx.fill_style = "#1c1c1c"
	G.ctx.fill_rect(gx, gy, gw, 12)
	G.ctx.fill_style = "#78909c"
	G.ctx.fill_rect(gx, gy, gw, 12 * (1 - open))
	G.ctx.fill_style = "rgba(0,0,0,0.25)"
	for k in range(3):
		G.ctx.fill_rect(gx, gy + 2 + k * 3.5, gw, 1)
	for k in range(10):
		G.ctx.fill_style = "#111" if U.jmod(k, 2) else "#ffb300"
		G.ctx.fill_rect(gx + k * gw / 10.0, gy + 12, gw / 10.0, 4)
	G.ctx.text_baseline = "alphabetic"
	G.ctx.global_alpha = 1

func draw_bank(b):
	var near = G.player and abs(G.player.x - (b.x + b.w / 2.0)) < b.w / 2.0 + 10 and abs(G.player.y - (b.y + b.h / 2.0)) < b.h / 2.0 + 10
	G.ctx.global_alpha = 0.35 if near else 1
	G.ctx.fill_style = "rgba(0,0,0,0.3)"
	G.ctx.fill_rect(b.x + 9, b.y + 11, b.w, b.h)
	G.ctx.fill_style = b.color
	G.ctx.fill_rect(b.x, b.y, b.w, b.h)
	# ступенчатая крыша-фронтон
	G.ctx.fill_style = "#d7cfb8"
	G.ctx.fill_rect(b.x + 12, b.y + 12, b.w - 24, b.h - 40)
	G.ctx.fill_style = "#c9c0a6"
	G.ctx.fill_rect(b.x + 26, b.y + 24, b.w - 52, b.h - 64)
	# колонны вдоль фасада
	for k in range(6):
		var x = b.x + 18 + k * (b.w - 36) / 5.0
		G.ctx.fill_style = "#f5f1e6"
		G.ctx.begin_path()
		G.ctx.arc(x, b.y + b.h - 14, 5, 0, TAU)
		G.ctx.fill()
		G.ctx.fill_style = "rgba(0,0,0,0.12)"
		G.ctx.begin_path()
		G.ctx.arc(x + 1.5, b.y + b.h - 13, 2.5, 0, TAU)
		G.ctx.fill()
	var cx = b.x + b.w / 2.0
	var cy = b.y + b.h / 2.0 - 10
	G.ctx.fill_style = "#263238"
	G.ctx.rr(cx - 56, cy - 16, 112, 32, 6)
	G.ctx.fill()
	G.ctx.stroke_style = "#ffd54f"
	G.ctx.line_width = 2
	G.ctx.stroke()
	G.ctx.fill_style = "#ffd54f"
	G.ctx.font_str = "900 16px Arial Black, Arial"
	G.ctx.text_align = "center"
	G.ctx.text_baseline = "middle"
	G.ctx.fill_text("$ БАНК $", cx, cy + 1)
	G.ctx.text_baseline = "alphabetic"
	Render.draw_doors(b, b.y + b.h - 6)
	# сигнализация во время ограбления
	if Story.mission and Story.mission.type == "heist" and Story.mission.stage >= 1 and U.jmod(floor(G.time * 4), 2):
		G.ctx.fill_style = "rgba(255,40,40,0.35)"
		G.ctx.fill_rect(b.x, b.y, b.w, b.h)
	G.ctx.global_alpha = 1

