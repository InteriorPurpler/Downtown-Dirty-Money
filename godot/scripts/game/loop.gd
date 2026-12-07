## Loop — главный цикл: update() каждый кадр.
extends Node

var last_t = 0

# ================= ЦИКЛ =================
func update(dt):
	if G.game_state == "dying":
		Death.update_dying(dt)
		return
	if G.game_state == "respawn":
		Death.update_respawn(dt)
		return
	G.time += dt
	if G.game_state == "menu":
		var a = G.time * 0.05
		G.cam.x = G.WORLD / 2.0 + cos(a) * 500 - G.view_w / 2.0
		G.cam.y = G.WORLD / 2.0 + sin(a) * 500 - G.view_h / 2.0
		for p in G.peds:
			Peds.update_ped(p, dt)
		for c in G.cars:
			if c.ai == "traffic":
				Traffic.update_traffic(c, dt)
		Fx.update_particles(dt)
		World.update_living_world(dt)
		return
	if G.game_state != "playing":
		return
	G.play_time += dt
	G.hint_t -= dt
	if Saves.save_flash > 0:
		Saves.save_flash -= dt
	Saves.auto_t += dt
	if Saves.auto_t > 45 and Saves.cur_slot and not Story.mission and not Story.dialog:
		Saves.autosave()
	Player.update_player(dt)
	World.update_cars(dt)
	Damage.update_car_parts(dt)
	Peds.update_peds(dt)
	Police.update_police(dt)
	Gangs.update_gangs(dt)
	Story.update_missions(dt)
	World.update_living_world(dt)
	Player.update_bullets(dt)
	Weapons.update_projectiles(dt)
	Weapons.update_flames(dt)
	Weapons.update_fires(dt)
	Fx.update_pickups(dt)
	Crates.update_crates(dt)
	Fx.update_particles(dt)
	World.update_hydrants(dt)
	for i in range(len(G.floaters) - 1, -1, -1):
		G.floaters[i].life += dt
		if G.floaters[i].life > G.floaters[i].maxLife:
			G.floaters.remove_at(i)
	for i in range(len(G.pending_booms) - 1, -1, -1):
		G.pending_booms[i].t -= dt
		if G.pending_booms[i].t <= 0:
			Damage.explode(G.pending_booms[i].x, G.pending_booms[i].y, 90, G.pending_booms[i].byPlayer)
			G.pending_booms.remove_at(i)
	if G.combo.timer > 0:
		G.combo.timer -= dt
		if G.combo.timer <= 0:
			G.combo.count = 0
			G.combo.mult = 1
	Cam.update_camera(dt)
	Snd.siren_level = clamp(1 - Police.nearest_cop_dist() / 800.0, 0, 1) if G.wanted > 0 else 0
	Snd.siren_set = World.siren_voices()

# loop — см. ручную реализацию

# ---------- вручную: замена DOM / браузерных API ----------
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
