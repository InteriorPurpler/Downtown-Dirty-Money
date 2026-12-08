## Замер настоящих кадров (обычный игровой цикл + реальная отрисовка): ночь, ливень, погоня.
## godot --rendering-driver opengl3 res://tests/perf_real.tscn   (с окном / под Xvfb, не --headless)
extends Node

var main: Node
var n := 0
var last := 0
var ft := []
var proc := 0.0
var draws := 0.0
var objs := 0.0
var items := 0.0
const WARM := 90
const N := 300

func _ready() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	Saves.new_game(3)
	World.clock_min = 23 * 60
	World.weather.kind = "storm"; World.weather.target = 1; World.weather.rainK = 1

func _process(_dt: float) -> void:
	n += 1
	if n == 20:
		G.wanted = 3
		var c = null
		for cc in G.cars:
			if not cc.driver and not cc.wrecked: c = cc; break
		if c:
			G.player.x = c.x + 30; G.player.y = c.y + 30
			Player.try_enter_exit()
	if n == 80:
		Inp.keys["w"] = true
	if n % 70 == 0: Inp.keys["a"] = not Inp.keys.get("a", false)
	var now := Time.get_ticks_usec()
	if n > WARM:
		ft.append((now - last) / 1000.0)
		if OS.get_environment("PERF_SPIKES") != "" and (now - last) > 50000: print("[spike] %d %.0f ms state=%s gtex=%d wanted=%d" % [n, (now - last) / 1000.0, G.game_state, C2D._gtex.size(), G.wanted])
		proc += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		draws += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		objs += Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)
		items += G.ctx.items_used() if G.ctx.has_method("items_used") else 0
	last = now
	if n == WARM + N:
		ft.sort()
		var avg := 0.0
		for v in ft: avg += v
		avg /= ft.size()
		print("[perf] кадр: среднее %.1f мс, медиана %.1f мс, 95%% %.1f мс | _process %.1f мс | draw calls %.0f | items %.0f | state=%s cars=%d peds=%d" % [
			avg, ft[ft.size() / 2], ft[int(ft.size() * 0.95)], proc / N, draws / N, items / N, G.game_state, G.cars.size(), G.peds.size()])
		get_tree().quit()
