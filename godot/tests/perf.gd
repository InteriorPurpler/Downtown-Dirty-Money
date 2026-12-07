## Замер времени кадра по подсистемам (update и render).
extends Node
var main: Node
var n := 0
var acc := {}
const N := 200
func _ready() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	main.set_process(false)
	Saves.new_game(3)
	World.clock_min = 22 * 60
func T(nm: String, f: Callable) -> void:
	var t0 := Time.get_ticks_usec()
	f.call()
	if n > 30: acc[nm] = acc.get(nm, 0) + Time.get_ticks_usec() - t0
func _process(_dt: float) -> void:
	n += 1
	var dt := 1.0 / 60
	G.ctx.clear_frame()
	T("U.player", func(): Player.update_player(dt))
	T("U.cars", func(): World.update_cars(dt))
	T("U.peds", func(): Peds.update_peds(dt))
	T("U.police", func(): Police.update_police(dt))
	T("U.gangs", func(): Gangs.update_gangs(dt))
	T("U.story", func(): Story.update_missions(dt))
	T("U.living", func(): World.update_living_world(dt))
	T("U.bullets+proj", func(): Player.update_bullets(dt); Weapons.update_projectiles(dt); Weapons.update_flames(dt); Weapons.update_fires(dt))
	T("U.fx", func(): Fx.update_pickups(dt); Crates.update_crates(dt); Fx.update_particles(dt); World.update_hydrants(dt))
	T("U.cam", func(): Cam.update_camera(dt))
	T("U.siren", func(): Snd.siren_set = World.siren_voices())
	var g := G.ctx
	T("R.head", func():
		g.set_transform(1, 0, 0, 1, 0, 0); g.fill_style = "#20242c"; g.fill_rect(0, 0, G.view_w, G.view_h); g.save()
		g.translate(G.view_w / 2.0, G.view_h / 2.0); g.scale(G.cam.zoom, G.cam.zoom); g.translate(-(G.cam.x + G.view_w / 2.0), -(G.cam.y + G.view_h / 2.0))
		g.draw_layer(G.ground); g.draw_layer(G.skids))
	T("R.turf", func(): Gangs.draw_turf())
	T("R.weather", func(): World.draw_weather_ground())
	T("R.mission", func(): MissionDraw.draw_mission_world())
	T("R.lights0", func(): City.draw_traffic_lights(0))
	T("R.props", func(): Render.draw_props())
	T("R.parts/pickups/crates/bullets", func(): Render.draw_car_parts(); Render.draw_pickups(); Crates.draw_crates(); Render.draw_bullets())
	T("R.cars", func():
		for c in G.cars:
			if Cam.on_screen(c.x, c.y, 90): Render.draw_car(c))
	T("R.peds", func():
		for p in G.peds:
			if Cam.on_screen(p.x, p.y, 70): People.draw_ped(p)
		People.draw_player())
	T("R.flames/proj/particles", func(): WeaponDraw.draw_flames_and_fires(); WeaponDraw.draw_projectiles(); Render.draw_particles())
	T("R.lights1", func(): City.draw_traffic_lights(1))
	T("R.buildings", func(): Render.draw_buildings())
	T("R.overlays", func(): City.draw_overlays())
	T("R.lighting", func(): g.save(); g.set_transform(1, 0, 0, 1, 0, 0); World.draw_lighting(); g.restore())
	T("R.rest(hud...)", func(): g.restore(); Render.draw_floaters(); Hud.draw_hud() if Hud.has_method("draw_hud") else null)
	if n == 30 + N:
		var tot := 0
		for k in acc: tot += acc[k]
		for k in acc: print("%-32s %6.2f ms" % [k, acc[k] / 1000.0 / N])
		var vc := G.cars.filter(func(c): return Cam.on_screen(c.x, c.y, 90)).size()
		var vp := G.peds.filter(func(c): return Cam.on_screen(c.x, c.y, 70)).size()
		print("TOTAL %.2f ms; cars=%d (vis %d) peds=%d (vis %d) bld=%d props=%d zoom=%.2f" % [tot / 1000.0 / N, G.cars.size(), vc, G.peds.size(), vp, G.buildings.size(), G.props.size(), G.cam.zoom])
		get_tree().quit()
