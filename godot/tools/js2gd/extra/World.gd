## слой темноты рисуется в отдельный прозрачный SubViewport (аналог offscreen-canvas с destination-out)
var _light_vp: SubViewport
var light_ctx: C2D

func light_layer_begin(W, H):
	if _light_vp == null:
		_light_vp = SubViewport.new()
		_light_vp.transparent_bg = true
		_light_vp.disable_3d = true
		_light_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		add_child(_light_vp)
		var holder := Node2D.new()
		_light_vp.add_child(holder)
		light_ctx = C2D.new(holder.get_canvas_item())
	var sz := Vector2i(int(W), int(H))
	if _light_vp.size != sz: _light_vp.size = sz
	light_ctx.clear_frame()
	# перерисовывается только в кадрах, где слой темноты действительно нужен (днём — ни разу)
	_light_vp.render_target_update_mode = SubViewport.UPDATE_ONCE

func draw_light_layer():
	G.ctx.draw_texture(_light_vp.get_texture(), 0, 0, G.view_w, G.view_h)

## «дырка» в темноте и цветное свечение — как в index.html, но цвета передаются готовыми Color,
## без сборки и разбора строк "rgba(…)" (их альфа меняется каждый кадр, кэш цветов не помогает)
var _lcol := {}
func _light_rgb(s) -> Color:
	var c = _lcol.get(s)
	if c == null:
		var p: PackedStringArray = String(s).split(",")
		c = Color(int(p[0]) / 255.0, int(p[1]) / 255.0, int(p[2]) / 255.0)
		_lcol[s] = c
	return c

func _cone_path(g, l) -> void:
	g.begin_path()
	g.move_to(0, -3)
	g.line_to(l.r, -l.r * l.cone.spread)
	g.quadratic_curve_to(l.r * 1.12, 0, l.r, l.r * l.cone.spread)
	g.line_to(0, 3)
	g.close_path()

func punch_light(g, l, alpha_mul):
	var a: float = l.a * alpha_mul
	if U.g(l, "cone"):
		g.save()
		g.translate(l.x, l.y)
		g.rotate(l.cone.ang)
		var gr = g.create_radial_gradient(0, 0, 3, 0, 0, l.r)
		gr.add_color_stop(0, Color(0, 0, 0, a))
		gr.add_color_stop(0.55, Color(0, 0, 0, a * 0.55))
		gr.add_color_stop(1, Color(0, 0, 0, 0))
		g.fill_style = gr
		_cone_path(g, l)
		g.fill()
		g.restore()
	else:
		var gr = g.create_radial_gradient(l.x, l.y, 0, l.x, l.y, l.r)
		gr.add_color_stop(0, Color(0, 0, 0, a))
		gr.add_color_stop(0.5, Color(0, 0, 0, a * 0.6))
		gr.add_color_stop(1, Color(0, 0, 0, 0))
		g.fill_style = gr
		g.fill_rect(l.x - l.r, l.y - l.r, l.r * 2, l.r * 2)

func glow_light(l, k):
	if not U.g(l, "col") or not U.g(l, "glow"):
		return
	var a: float = l.glow * k
	if a < 0.01:
		return
	var c0 := _light_rgb(l.col)
	var c1 := Color(c0, 0.0)
	c0.a = a
	var g = G.ctx
	if U.g(l, "cone"):
		g.save()
		g.translate(l.x, l.y)
		g.rotate(l.cone.ang)
		var gr = g.create_radial_gradient(0, 0, 2, 0, 0, l.r)
		gr.add_color_stop(0, c0)
		gr.add_color_stop(1, c1)
		g.fill_style = gr
		_cone_path(g, l)
		g.fill()
		g.restore()
	else:
		var r: float = l.r * 0.75
		var gr = g.create_radial_gradient(l.x, l.y, 0, l.x, l.y, r)
		gr.add_color_stop(0, c0)
		gr.add_color_stop(1, c1)
		g.fill_style = gr
		g.fill_rect(l.x - r, l.y - r, r * 2, r * 2)
