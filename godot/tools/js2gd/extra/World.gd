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
