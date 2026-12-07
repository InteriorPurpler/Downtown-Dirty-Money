## точка (с радиусом m) попадает в кадр с учётом зума, тряски и наклона камеры
func on_screen(x, y, m) -> bool:
	var z: float = maxf(0.05, G.cam.zoom)
	var hw: float = G.view_w * 0.5 / z
	var hh: float = G.view_h * 0.5 / z
	if U.g(G.cam, "rot"):
		hw = sqrt(hw * hw + hh * hh); hh = hw
	var cx: float = G.cam.x + G.view_w * 0.5
	var cy: float = G.cam.y + G.view_h * 0.5
	return absf(x - cx) < hw + m + 30 and absf(y - cy) < hh + m + 30
