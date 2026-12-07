## Cars — физика машины (газ, тормоз, занос, ручник, мокрый асфальт), следы шин, дым из-под капота.
## Порт раздела «ФИЗИКА МАШИНЫ».
extends Node

var _skid_marks := PackedVector2Array()
const SKID_MAX := 9000

func add_skid(x: float, y: float) -> void:
	_skid_marks.append(Vector2(x, y))
	if _skid_marks.size() > SKID_MAX:
		_skid_marks = _skid_marks.slice(_skid_marks.size() - SKID_MAX + 2000)
		redraw_skids()
	else:
		_draw_skid(Vector2(x, y))

func _draw_skid(p: Vector2) -> void:
	var g := G.skids
	g.fill_style = 'rgba(15,15,18,0.4)'
	g.begin_path(); g.arc(p.x, p.y, 4, 0, TAU); g.fill()

func redraw_skids() -> void:
	G.skids.clear_frame()
	for p in _skid_marks: _draw_skid(p)

func clear_skids() -> void:
	_skid_marks = PackedVector2Array()
	G.skids.clear_frame()

## input: { throttle, brake, steer, handbrake, noReverse }
func update_car(c, dt: float, input: Dictionary) -> void:
	if c.wrecked:
		c.vx *= exp(-2 * dt); c.vy *= exp(-2 * dt)
		c.x += c.vx * dt; c.y += c.vy * dt
		c.speed = U.hyp(c.vx, c.vy)
		c.smokeT -= dt
		if c.smokeT <= 0 and randf() < 0.3:
			c.smokeT = 0.1; Fx.spawn_particles(c.x, c.y - 6, 1, { "type": 'smoke', "color": '#444444', "spMin": 5, "spMax": 25, "lifeMin": 0.8, "lifeMax": 1.8, "sMin": 6, "sMax": 14 })
		Phys.collide_car_buildings(c)
		return
	var t: Dictionary = G.CAR_TYPES[c.type]
	var fx := cos(c.angle)
	var fy := sin(c.angle)
	var vf: float = c.vx * fx + c.vy * fy
	var vl: float = -c.vx * fy + c.vy * fx
	var throttle: float = input.get("throttle", 0.0)
	var brake: bool = input.get("brake", false)
	if throttle > 0: vf += t.accel * throttle * dt
	if brake:
		if vf > 5:
			vf -= t.brake * dt; c.brakeT = 0
		elif input.get("noReverse", false): vf = maxf(0, vf - t.brake * dt)
		else:
			c.brakeT += dt
			if c.brakeT > 0.3: vf -= t.accel * 0.5 * dt
			else: vf = maxf(0, vf - t.brake * dt)
	else: c.brakeT = 0
	vf -= vf * 0.35 * dt
	vf = clampf(vf, -t.max * 0.35, t.max)
	var grip: float = 1.1 if input.get("handbrake", false) else t.grip * (1 - World.weather.rainK * 0.35)   # мокрый асфальт — заносит
	vl *= exp(-grip * dt)
	var sf := clampf(absf(vf) / 50, 0, 1) * (1 - clampf(absf(vf) / t.max, 0, 1) * 0.3)
	var steer: float = input.get("steer", 0.0)
	c.angle += steer * t.turn * sf * dt * (-1.0 if vf < 0 else 1.0)
	c.steerVis = lerpf(c.steerVis, steer * 0.45, dt * 10)
	var nfx := cos(c.angle)
	var nfy := sin(c.angle)
	c.vx = nfx * vf + (-nfy) * vl
	c.vy = nfy * vf + nfx * vl
	c.x += c.vx * dt; c.y += c.vy * dt
	c.x = clampf(c.x, 24, G.WORLD - 24); c.y = clampf(c.y, 24, G.WORLD - 24)
	c.speed = U.hyp(c.vx, c.vy)
	c.drift = absf(vl)
	c.brakeLight = 1.0 if brake else 0.0
	if c.drift > 55 and c.speed > 60:
		var rx: float = c.x - nfx * c.len * 0.32
		var ry: float = c.y - nfy * c.len * 0.32
		var lx := -nfy
		var ly := nfx
		add_skid(rx + lx * c.wid * 0.42, ry + ly * c.wid * 0.42)
		add_skid(rx - lx * c.wid * 0.42, ry - ly * c.wid * 0.42)
		if randf() < 0.5: Fx.spawn_particles(rx, ry, 1, { "type": 'smoke', "color": '#cccccc', "spMin": 10, "spMax": 40, "lifeMin": 0.3, "lifeMax": 0.8, "sMin": 3, "sMax": 7 })
		if c.driver == G.player: Snd.skid_level = clampf(c.drift / 200, 0, 1)
	if c.hp < c.maxHp * 0.6:
		c.smokeT -= dt
		if c.smokeT <= 0:
			c.smokeT = 0.05 if c.hp < c.maxHp * 0.3 else 0.15
			var fire: bool = c.hp < c.maxHp * 0.3 and randf() < 0.5
			Fx.spawn_particles(c.x + nfx * c.len * 0.3, c.y + nfy * c.len * 0.3, 1, { "type": 'fire' if fire else 'smoke', "color": '#ff6b35' if fire else '#555555', "spMin": 5, "spMax": 30, "lifeMin": 0.5, "lifeMax": 1.2, "sMin": 5, "sMax": 12 })
	Phys.collide_car_buildings(c)
	Phys.collide_car_props(c)
	c.crashCd -= dt
