## кадр: вызывается из main.gd (_process) вместо requestAnimationFrame
func loop(dt):
	dt = min(0.033, dt)
	update(dt)
	Render.render()
	Logo.draw_logos()
	var eng = 0
	var skid = 0
	var sir = 0
	if G.game_state == "playing":
		sir = Snd.siren_level if Snd.siren_level else 0
		if G.player.state == "driving":
			eng = Snd.engine_level if Snd.engine_level else 0
			skid = Snd.skid_level if Snd.skid_level else 0
	Snd.update(dt, eng, skid, sir)
