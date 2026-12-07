## Cam — камера: зум от скорости, тряска, преобразование координат.
extends Node

# ================= КАМЕРА =================
# Камера ближе к герою: пешком — крупный план, в машине отъезжает по мере разгона.
# Масштаб подстраивается под размер экрана.
const ZOOM_FOOT = 1.7
const ZOOM_CAR = 1.55
const ZOOM_FAST = 0.9

func cam_base_zoom():
	var scr = clamp(min(G.view_w, G.view_h) / 720.0, 0.9, 1.1)
	var z = ZOOM_FOOT
	if G.player and G.player.state == "driving" and G.player.car:
		# чем быстрее едешь, тем дальше камера: на максималке видно почти квартал вперёд
		var k = clamp((U.hyp(G.player.car.vx, G.player.car.vy) - 30) / 430.0, 0, 1)
		z = lerpf(ZOOM_CAR, ZOOM_FAST, k * (2 - k))
	return z * scr

# экранные координаты (мышь) → мировые с учётом масштаба
func screen_to_world(sx, sy):
	return { "x": G.cam.x + G.view_w / 2.0 + (sx - G.view_w / 2.0) / float(G.cam.zoom), "y": G.cam.y + G.view_h / 2.0 + (sy - G.view_h / 2.0) / float(G.cam.zoom) }

func update_camera(dt):
	var tx = G.player.x
	var ty = G.player.y
	if G.player.state == "driving" and G.player.car:
		tx += G.player.car.vx * 0.32
		ty += G.player.car.vy * 0.32
	elif U.g(Weapons.weapon_def(), "scope") and not Inp.is_touch:
		tx += (Inp.mouse.x - G.view_w / 2.0) * 0.55 / float(G.cam.zoom)
		ty += (Inp.mouse.y - G.view_h / 2.0) * 0.55 / float(G.cam.zoom)
	G.cam.zoom = lerpf(G.cam.zoom, cam_base_zoom(), 1 - exp(-dt * (1.6 if G.player.state == "driving" else 2.2)))
	G.cam.x = lerpf(G.cam.x, tx - G.view_w / 2.0, dt * 6)
	G.cam.y = lerpf(G.cam.y, ty - G.view_h / 2.0, dt * 6)
	var hw = G.view_w / 2.0 / float(G.cam.zoom)
	var hh = G.view_h / 2.0 / float(G.cam.zoom)
	G.cam.x = clamp(G.cam.x + G.view_w / 2.0, hw - 60, max(hw - 60, G.WORLD - hw + 60)) - G.view_w / 2.0
	G.cam.y = clamp(G.cam.y + G.view_h / 2.0, hh - 60, max(hh - 60, G.WORLD - hh + 60)) - G.view_h / 2.0
	G.cam.shake = max(0, G.cam.shake - dt * 30)

# ---------- вручную: замена DOM / браузерных API ----------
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
