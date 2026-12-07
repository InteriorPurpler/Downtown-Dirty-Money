func draw_logos():
	var lt = (U.now_ms() - logo_start) / 1000.0
	for id in Ui.logos:
		var L: Dictionary = Ui.logos[id]
		if not Ui.is_shown(L.panel): continue
		var g: C2D = L.c2d
		g.clear_frame()
		draw_logo(g, 1000, 270, lt if id == 'logoCv' else 99)
