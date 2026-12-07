## Logo — логотип «Downtown: Dirty Money».
extends Node

# ---------- логотип из роликов: DOWNTOWN + зелёная плашка DIRTY MONEY (порт titleLogo) ----------
var logo_start = 0

func draw_logo(g, W, H, lt):
	g.set_transform(1, 0, 0, 1, 0, 0)
	g.clear_rect(0, 0, W, H)
	var s = min(W / 1000.0, H / 270.0)
	g.save()
	g.translate(W / 2.0, H / 2.0 - 4 * s)
	g.scale(s, s)
	var word = "DOWNTOWN"
	g.font_str = U.cat("118px ", PassCard.LOGO_FONT)
	g.text_baseline = "alphabetic"
	g.text_align = "left"
	var wsum = 0
	var ws = []
	for ch in word:
		var w = g.measure_text(ch).width + 6
		ws.append(w)
		wsum += w
	var x = -wsum / 2.0
	var shine = U.jmod(lt - 1.9, 7) / 0.7  # блик пробегает по буквам, повторяется каждые 7 с
	for i in range(len(word)):
		var q = clamp((lt - 0.15 - i * 0.055) / 0.35, 0, 1)
		if q > 0:
			var sc = lerp(2.4, 1, U.ease_out3(q))
			g.save()
			g.translate(x + ws[i] / 2.0, -10)
			g.scale(sc, sc)
			g.global_alpha = q
			g.fill_style = "rgba(0,0,0,0.6)"
			g.fill_text(word[i], -ws[i] / 2.0 + 5, 6)
			if lt > 1.9 and shine > 0 and shine < 1:
				var sx = lerp(-wsum * 0.7, wsum * 0.7, shine) - (x + ws[i] / 2.0)
				var gr = g.create_linear_gradient(sx - 70, 0, sx + 70, 0)
				gr.addColorStop(0, "#ffffff")
				gr.addColorStop(0.5, "#ffe082")
				gr.addColorStop(1, "#ffffff")
				g.fill_style = gr
			else:
				g.fill_style = "#ffffff"
			g.fill_text(word[i], -ws[i] / 2.0, 0)
			g.restore()
		x += ws[i]
	var q2 = clamp((lt - 0.75) / 0.45, 0, 1)
	if q2 > 0:
		g.save()
		g.global_alpha = q2
		g.translate(lerp(260, 0, U.ease_out3(q2)), 64)
		g.transform(1, 0, -0.18, 1, 0, 0)
		g.font_str = U.cat("58px ", PassCard.LOGO_FONT)
		var w2 = g.measure_text("DIRTY MONEY").width
		g.fill_style = "rgba(0,0,0,0.5)"
		g.rr(-w2 / 2.0 - 26 + 6, -50 + 7, w2 + 52, 66, 6)
		g.fill()
		g.fill_style = "#7CFC00"
		g.rr(-w2 / 2.0 - 26, -50, w2 + 52, 66, 6)
		g.fill()
		g.fill_style = "#0b1205"
		g.text_align = "center"
		g.fill_text("DIRTY MONEY", 0, 0)
		g.restore()
	g.restore()

# draw_logos — см. ручную реализацию

# ---------- вручную: замена DOM / браузерных API ----------
func draw_logos():
	var lt = (U.now_ms() - logo_start) / 1000.0
	for id in Ui.logos:
		var L: Dictionary = Ui.logos[id]
		if not Ui.is_shown(L.panel): continue
		var g: C2D = L.c2d
		g.clear_frame()
		draw_logo(g, 1000, 270, lt if id == 'logoCv' else 99)
