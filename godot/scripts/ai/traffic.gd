## Traffic — ИИ городского трафика: полосы, перекрёстки, светофоры, дистанция, водители.
## Порт раздела «ИИ ТРАФИКА».
extends Node

const COP_LOOK := { "skin": '#e0ac69', "shirt": '#1f3c88', "pants": '#141c30', "hair": '#0d1730', "cap": true, "cop": true }

func lane_offset(axis: String, sign: int) -> float:
	return sign * 14.0 if axis == 'h' else -sign * 14.0

func next_intersection_raw(c, axis: String, sign: int) -> Dictionary:
	var P := G.PITCH
	if axis == 'h':
		var road_y := round(c.y / P) * P
		var nx := round(c.x / P) * P + sign * P
		return { "x": nx, "y": road_y + lane_offset('h', sign) }
	var road_x := round(c.x / P) * P
	var ny := round(c.y / P) * P + sign * P
	return { "x": road_x + lane_offset('v', sign), "y": ny }

func next_wp(c, axis: String, sign: int) -> Dictionary:
	var w := next_intersection_raw(c, axis, sign)
	return { "x": clampf(w.x, 0, G.WORLD), "y": clampf(w.y, 0, G.WORLD) }

func random_look() -> Dictionary:
	var c: Dictionary = U.choice(G.PED_COLORS)
	return { "skin": U.choice(G.SKINS), "shirt": c.shirt, "pants": c.pants, "hair": U.choice(G.HAIRS), "cap": randf() < 0.25 }

## кто сидит за рулём (для отрисовки и угона)
func car_driver_look(c):
	var player = G.player
	if c.driver == player: return player
	if c.ai == 'cop' or (c.cop and player.anim != null and player.anim.car == c):
		return COP_LOOK if c.cop and not c.cop.deployed else null
	return c.occupant

func spawn_traffic(anywhere := false) -> void:
	var vert := randf() < 0.5
	var x := 0.0
	var y := 0.0
	if anywhere:
		x = U.rand(100, G.WORLD - 100); y = U.rand(100, G.WORLD - 100)
	else:
		var a := U.rand(0, TAU)
		var d := U.rand(750, 1000)
		x = clampf(G.player.x + cos(a) * d, 60, G.WORLD - 60)
		y = clampf(G.player.y + sin(a) * d, 60, G.WORLD - 60)
	var axis := 'h'
	if vert:
		x = clampf(round(x / G.PITCH) * G.PITCH, 0, G.WORLD); axis = 'v'
	else:
		y = clampf(round(y / G.PITCH) * G.PITCH, 0, G.WORLD); axis = 'h'
	var sign := 1 if randf() < 0.5 else -1
	var ang := (0.0 if sign > 0 else PI) if axis == 'h' else (PI / 2 if sign > 0 else -PI / 2)
	var c := Ent.make_car(x, y, ang, U.choice(['sedan','sedan','van','taxi','sport']))
	c.ai = 'traffic'; c.occupant = random_look()
	c.aiData = { "axis": axis, "sign": sign, "wp": null }
	c.aiData.wp = next_wp(c, axis, sign)
	G.cars.append(c)

func traffic_at_intersection(c) -> void:
	var d = c.aiData
	var other := 'v' if d.axis == 'h' else 'h'
	var options := [
		{ "axis": d.axis, "sign": d.sign },
		{ "axis": other, "sign": 1 },
		{ "axis": other, "sign": -1 },
	]
	var filtered := options.filter(func(o):
		var w := next_intersection_raw(c, o.axis, o.sign)
		return w.x >= -20 and w.x <= G.WORLD + 20 and w.y >= -20 and w.y <= G.WORLD + 20)
	var pick: Dictionary = U.choice(filtered if filtered.size() else options)
	d.axis = pick.axis; d.sign = pick.sign
	d.wp = next_wp(c, pick.axis, pick.sign)

func update_traffic(c, dt: float) -> void:
	var d = c.aiData
	var player = G.player
	if U.hyp(d.wp.x - c.x, d.wp.y - c.y) < 34: traffic_at_intersection(c)
	var desired := atan2(d.wp.y - c.y, d.wp.x - c.x)
	var steer := clampf(U.ang_diff(desired, c.angle) * 2.2, -1, 1)
	var throttle := 0.55
	var brake := false
	var fx := cos(c.angle)
	var fy := sin(c.angle)
	# ограничение скорости: горожане не гоняют и сбрасывают скорость перед поворотом/перекрёстком
	var v: float = c.vx * fx + c.vy * fy
	var d_wp := U.hyp(d.wp.x - c.x, d.wp.y - c.y)
	var v_max := 100.0 if d_wp < 110 or absf(U.ang_diff(desired, c.angle)) > 0.5 else 165.0
	if v > v_max:
		throttle = 0
		if v > v_max + 35: brake = true
	for o in G.cars:
		if o == c: continue
		var dx: float = o.x - c.x
		var dy: float = o.y - c.y
		var ahead := dx * fx + dy * fy
		var side := absf(-dx * fy + dy * fx)
		if ahead > 0 and ahead < 85 and side < 26:
			throttle = 0
			if ahead < 45: brake = true
			break
	if player.state == 'foot':
		var dx: float = player.x - c.x
		var dy: float = player.y - c.y
		var ahead := dx * fx + dy * fy
		var side := absf(-dx * fy + dy * fx)
		if ahead > 0 and ahead < 70 and side < 22:
			throttle = 0; brake = true
	# светофор: на красный стоим у стоп-линии, на жёлтый — тормозим, если успеваем
	var tl = City.traffic_light_ahead(c)
	c.redLight = false
	if tl != null and tl.st != 'g' and tl.gap > -6:
		var vv := maxf(0, c.vx * fx + c.vy * fy)
		var stop_d := vv * vv / 800 + 4
		if tl.st == 'r' or tl.gap > stop_d + 6:
			if tl.gap < stop_d + 8:
				throttle = 0; brake = true; c.redLight = true
			elif tl.gap < 110: throttle = minf(throttle, 0.3)
	Cars.update_car(c, dt, { "throttle": throttle, "brake": brake, "steer": steer, "handbrake": false, "noReverse": true })
