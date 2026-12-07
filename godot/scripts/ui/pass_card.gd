## PassCard — карточка прохождения миссии (в стиле видео).
extends Node

const LOGO_FONT = "\"Russo One\", \"Arial Black\", Arial, sans-serif"

func spaced_text(g, text, x, y, sp):
	var w = 0
	for ch in text:
		w += g.measure_text(ch) + sp
	w -= sp
	var cx = x - w / 2.0
	var a0 = g.text_align
	g.text_align = "left"
	for ch in text:
		g.fill_text(ch, cx, y)
		cx += g.measure_text(ch) + sp
	g.text_align = a0

func draw_pass_card():
	var P = Story.pass_card
	if not P:
		return
	var lt = P.t
	var fade = clamp((P.dur - lt) / 0.45, 0, 1)
	var k = clamp(min(G.view_w / 1000.0, G.view_h / 700.0), 0.5, 1.15)
	G.ctx.save()
	G.ctx.set_transform(G.dpr, 0, 0, G.dpr, 0, 0)
	# фон: виньетка и затемнение (в роликах — размытый кадр)
	G.ctx.global_alpha = fade * clamp(lt / 0.25, 0, 1)
	var gr = G.ctx.create_radial_gradient(G.view_w / 2.0, G.view_h / 2.0, min(G.view_w, G.view_h) * 0.2, G.view_w / 2.0, G.view_h / 2.0, max(G.view_w, G.view_h) * 0.75)
	gr.add_color_stop(0, "rgba(5,7,12,0.45)")
	gr.add_color_stop(1, "rgba(0,0,0,0.88)")
	G.ctx.fill_style = gr
	G.ctx.fill_rect(0, 0, G.view_w, G.view_h)
	# вспышка-переход
	if lt < 0.3:
		G.ctx.global_alpha = (1 - lt / 0.3) * 0.6
		G.ctx.fill_style = "#ffffff"
		G.ctx.fill_rect(0, 0, G.view_w, G.view_h)
	var rows = P.rows
	var top = -((len(rows) * 52 + 110) / 2.0)
	G.ctx.translate(G.view_w / 2.0, G.view_h / 2.0)
	G.ctx.scale(k, k)
	# заголовок: влетает с масштабом 2.6 → 1 и «отскоком», чуть наклонён
	var q = clamp(lt / 0.35, 0, 1)
	var sc = lerpf(2.6, 1, U.ease_back(q))
	G.ctx.save()
	G.ctx.translate(0, top + 40)
	G.ctx.rotate(-0.04)
	G.ctx.scale(sc, sc)
	G.ctx.global_alpha = q * fade
	G.ctx.font_str = U.cat("64px ", LOGO_FONT)
	G.ctx.text_align = "center"
	G.ctx.text_baseline = "alphabetic"
	G.ctx.fill_style = "rgba(0,0,0,0.6)"
	G.ctx.fill_text("МИССИЯ ВЫПОЛНЕНА", 4, 4)
	G.ctx.fill_style = "#ffd54f"
	G.ctx.fill_text("МИССИЯ ВЫПОЛНЕНА", 0, 0)
	G.ctx.restore()
	# название миссии
	var qt = U.ease_out3((lt - 0.3) / 0.4)
	if qt > 0:
		G.ctx.global_alpha = qt * fade
		G.ctx.font_str = U.cat("20px ", LOGO_FONT)
		G.ctx.fill_style = P.col
		G.ctx.text_align = "center"
		spaced_text(G.ctx, U.cat("«", U.cat(P.title).to_upper(), "»"), 0, top + 78, 3)
	# строки статистики въезжают по очереди
	for i in range(len(rows)):
		var qq = U.ease_out3((lt - 0.6 - i * 0.28) / 0.3)
		if qq <= 0:
			continue
		var y = top + 140 + i * 52
		var dx = 40 * (1 - qq)
		G.ctx.global_alpha = qq * fade
		G.ctx.fill_style = "rgba(10,12,18,0.78)"
		G.ctx.rr(-300 + dx, y - 34, 600, 44, 8)
		G.ctx.fill()
		G.ctx.text_align = "left"
		G.ctx.font_str = "22px Arial"
		G.ctx.fill_style = "#cfd8dc"
		G.ctx.fill_text(rows[i][0], -280 + dx, y - 4)
		G.ctx.text_align = "right"
		G.ctx.font_str = "bold 24px Arial"
		G.ctx.fill_style = U.at(rows[i], 2) if U.at(rows[i], 2) else "#ffffff"
		G.ctx.fill_text(rows[i][1], 280 + dx, y - 4)
	G.ctx.restore()
	G.ctx.text_align = "left"
	G.ctx.global_alpha = 1

