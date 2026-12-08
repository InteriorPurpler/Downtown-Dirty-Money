## Phys — коллизии: дома, пропсы, машины друг с другом, машины с пешеходами; поломка пропсов.
## Порт раздела «КОЛЛИЗИИ».
extends Node

const SOLID_PROPS := { "tree": 1, "lamp": 1, "bench": 1, "pump": 1, "fountain": 1, "statue": 1, "dumpster": 1, "tlight": 1 }
const HARD_PROPS := { "tree": 1, "fountain": 1, "statue": 1 }   # не ломаются

func car_local(c, lx: float, ly: float) -> Dictionary:
	var ca := cos(c.angle)
	var sa := sin(c.angle)
	return { "x": c.x + ca * lx - sa * ly, "y": c.y + sa * lx + ca * ly }

func point_in_building(x: float, y: float) -> bool:
	for b in near_buildings(x, y):
		if x > b.x and x < b.x + b.w and y > b.y and y < b.y + b.h: return true
	return false

# ---------- пространственная сетка (в JS перебор всех объектов дешёвый, в GDScript — нет) ----------
const CELL := 160.0
var _grid_t := -1.0
var _grid_n := -1
var _gp := {}      # ячейка -> твёрдые пропсы
var _ga := {}      # ячейка -> все пропсы (для машин: ломают и мелочь)
var _gi := {}      # ячейка -> индексы пропсов в G.props (для отрисовки в исходном порядке)
var _gi_src: Array = []
var _gl := {}      # ячейка -> светящиеся пропсы (фонари, светофоры, колонки)
const LIGHT_PROPS := { "lamp": true, "tlight": true, "pump": true }
var _gb := {}      # ячейка -> здания
const _EMPTY := []

func _cell(x: float, y: float) -> int:
	return int(floorf(x / CELL)) * 1000 + int(floorf(y / CELL))

func _rebuild_grid() -> void:
	_gp.clear(); _gb.clear(); _ga.clear(); _gl.clear(); _gi.clear()
	_gi_src = G.props
	for pi in G.props.size():
		var p = G.props[pi]
		if not p.alive: continue
		var k := _cell(p.x, p.y)
		if not _gi.has(k): _gi[k] = PackedInt32Array()
		_gi[k].append(pi)
		if not _ga.has(k): _ga[k] = []
		_ga[k].append(p)
		if LIGHT_PROPS.has(p.type):
			if not _gl.has(k): _gl[k] = []
			_gl[k].append(p)
		if not SOLID_PROPS.has(p.type): continue
		if not _gp.has(k): _gp[k] = []
		_gp[k].append(p)
	for b in G.buildings:
		for i in range(int(floorf((b.x - 40) / CELL)), int(floorf((b.x + b.w + 40) / CELL)) + 1):
			for j in range(int(floorf((b.y - 40) / CELL)), int(floorf((b.y + b.h + 40) / CELL)) + 1):
				var k := i * 1000 + j
				if not _gb.has(k): _gb[k] = []
				_gb[k].append(b)
	_grid_t = G.time
	_grid_n = G.props.size() * 7919 + G.buildings.size()

func _check_grid() -> void:
	if G.props.size() * 7919 + G.buildings.size() != _grid_n or absf(G.time - _grid_t) > 0.5 or not is_same(_gi_src, G.props): _rebuild_grid()

## здания рядом с точкой (ячейка с запасом 40 px)
func near_buildings(x: float, y: float) -> Array:
	_check_grid()
	return _gb.get(_cell(x, y), _EMPTY)

func collide_buildings(e, r: float) -> void:
	for b in near_buildings(e.x, e.y):
		var nx := clampf(e.x, b.x, b.x + b.w)
		var ny := clampf(e.y, b.y, b.y + b.h)
		var dx: float = e.x - nx
		var dy: float = e.y - ny
		var d2 := dx * dx + dy * dy
		if d2 < r * r:
			if d2 < 0.01:
				e.y = b.y - r; continue
			var d := sqrt(d2)
			e.x = nx + dx / d * r; e.y = ny + dy / d * r
			var vn: float = e.vx * dx / d + e.vy * dy / d
			if vn < 0:
				e.vx -= vn * dx / d; e.vy -= vn * dy / d

func collide_props_solid(e) -> void:
	var er: float = e.r if e.r else 11.0
	_check_grid()
	var ci := int(floorf(e.x / CELL)); var cj := int(floorf(e.y / CELL))
	for di in 3:
		for dj in 3:
			for p in _gp.get((ci + di - 1) * 1000 + cj + dj - 1, _EMPTY):
				_push_prop(e, p, er)

func _push_prop(e, p, er: float) -> void:
		if not p.alive: return
		var rr: float = p.r + er
		var d2 := U.dist2(e.x, e.y, p.x, p.y)
		if d2 < rr * rr and d2 > 0.01:
			var d := sqrt(d2)
			e.x = p.x + (e.x - p.x) / d * rr
			e.y = p.y + (e.y - p.y) / d * rr

func collide_car_buildings(c) -> void:
	var player = G.player
	var fx := cos(c.angle)
	var fy := sin(c.angle)
	var r: float = c.wid * 0.52
	for off in [c.len * 0.32, -c.len * 0.32]:
		var px: float = c.x + fx * off
		var py: float = c.y + fy * off
		for b in near_buildings(px, py):
			var nx := clampf(px, b.x, b.x + b.w)
			var ny := clampf(py, b.y, b.y + b.h)
			var dx := px - nx
			var dy := py - ny
			var d2 := dx * dx + dy * dy
			if d2 < r * r and d2 > 0.001:
				var d := sqrt(d2)
				var ux := dx / d
				var uy := dy / d
				var depth := r - d
				c.x += ux * depth; c.y += uy * depth
				var vn: float = c.vx * ux + c.vy * uy
				if vn < 0:
					var impact := -vn
					c.vx -= vn * ux * 1.5; c.vy -= vn * uy * 1.5
					if impact > 60 and c.crashCd <= 0:
						c.crashCd = 0.15
						Damage.damage_car(c, impact * 0.12, false, c.x - ux * 60, c.y - uy * 60, 'crash')   # точка удара — по нормали от центра
						Fx.spawn_particles(px, py, 8, { "type": 'spark', "color": '#ffd700', "spMin": 60, "spMax": 220, "lifeMin": 0.15, "lifeMax": 0.5, "sMin": 1.5, "sMax": 3, "grav": 200 })
						if c.driver == player:
							G.cam.shake = minf(14, G.cam.shake + impact * 0.05); Snd.crash(impact / 400)
						elif U.dist2(c.x, c.y, player.x, player.y) < 500 * 500: Snd.crash(impact / 600)
						if c.driver == player: Fx.add_combo()

## все живые и мёртвые пропсы из соседних 3×3 ячеек вокруг точки (для пуль; радиус пропса < CELL)
func props_around(x: float, y: float) -> Array:
	_check_grid()
	var ci := int(floorf(x / CELL)); var cj := int(floorf(y / CELL))
	var out := []
	for di in 3:
		for dj in 3:
			out.append_array(_ga.get((ci + di - 1) * 1000 + cj + dj - 1, _EMPTY))
	return out

## пропсы в поле зрения камеры (запас m, как у Cam.on_screen) — в том же порядке, что и в G.props
func props_visible(m: float) -> Array:
	_check_grid()
	var z: float = maxf(0.05, G.cam.zoom)
	var hw: float = G.view_w * 0.5 / z
	var hh: float = G.view_h * 0.5 / z
	if U.g(G.cam, "rot"):
		hw = sqrt(hw * hw + hh * hh); hh = hw
	hw += m + 30; hh += m + 30
	var cx: float = G.cam.x + G.view_w * 0.5
	var cy: float = G.cam.y + G.view_h * 0.5
	var ids := PackedInt32Array()
	for i in range(int(floorf((cx - hw) / CELL)), int(floorf((cx + hw) / CELL)) + 1):
		for j in range(int(floorf((cy - hh) / CELL)), int(floorf((cy + hh) / CELL)) + 1):
			var cell = _gi.get(i * 1000 + j)
			if cell != null: ids.append_array(cell)
	ids.sort()
	var out := []
	out.resize(ids.size())
	for n in ids.size():
		out[n] = G.props[ids[n]]
	return out

## светящиеся пропсы в прямоугольнике обзора (центр cx, cy, полуразмеры hw, hh)
func light_props_in(cx: float, cy: float, hw: float, hh: float) -> Array:
	_check_grid()
	var out := []
	for i in range(int(floorf((cx - hw) / CELL)), int(floorf((cx + hw) / CELL)) + 1):
		for j in range(int(floorf((cy - hh) / CELL)), int(floorf((cy + hh) / CELL)) + 1):
			out.append_array(_gl.get(i * 1000 + j, _EMPTY))
	return out

func collide_car_props(c) -> void:
	var cs := U.hyp(c.vx, c.vy)
	_check_grid()
	# пропсы не двигаются, радиус машины + пропса < CELL — достаточно соседних 3×3 ячеек (раньше — перебор всех ~560 на каждую машину)
	var ci := int(floorf(c.x / CELL)); var cj := int(floorf(c.y / CELL))
	for di in 3:
		for dj in 3:
			for p in _ga.get((ci + di - 1) * 1000 + cj + dj - 1, _EMPTY):
				_car_prop(c, p, cs)

func _car_prop(c, p, cs: float) -> void:
		if not p.alive: return
		var d2 := U.dist2(c.x, c.y, p.x, p.y)
		var rr: float = c.wid * 0.7 + p.r
		if d2 > rr * rr: return
		if SOLID_PROPS.has(p.type):
			if cs > 40:
				if HARD_PROPS.has(p.type):
					var d := sqrt(d2)
					if d == 0: d = 1
					var ux: float = (c.x - p.x) / d
					var uy: float = (c.y - p.y) / d
					c.x = p.x + ux * rr; c.y = p.y + uy * rr
					var vn: float = c.vx * ux + c.vy * uy
					if vn < 0:
						c.vx -= vn * ux * 1.4; c.vy -= vn * uy * 1.4
						if -vn > 80 and c.crashCd <= 0:
							c.crashCd = 0.15; Damage.damage_car(c, -vn * 0.1, false, p.x, p.y, 'crash'); Snd.crash(0.2)
							Fx.spawn_particles(p.x, p.y, 10, { "type": 'debris', "color": '#4e7a3d', "spMin": 40, "spMax": 160, "lifeMin": 0.4, "lifeMax": 1, "sMin": 3, "sMax": 7, "grav": 200 })
				else: destroy_prop(p, c)
			else:
				var d := sqrt(d2)
				if d == 0: d = 1
				c.x = p.x + (c.x - p.x) / d * rr; c.y = p.y + (c.y - p.y) / d * rr
		elif cs > 50: destroy_prop(p, c)

## c — машина/объект с driver, null — сломал игрок (пулей, пешком)
func destroy_prop(p, c) -> void:
	p.alive = false
	# в статистику и комбо идёт только то, что сломал игрок (пулей, пешком или своей машиной)
	var mine: bool = c == null or c.driver == G.player
	if mine:
		G.stats.propsDestroyed += 1; Fx.add_combo()
	match p.type:
		'trash':
			Fx.spawn_particles(p.x, p.y, 12, { "type": 'debris', "color": '#7f8c8d', "spMin": 60, "spMax": 240, "lifeMin": 0.4, "lifeMax": 1.1, "sMin": 3, "sMax": 7, "grav": 350 })
			Fx.spawn_money(p.x, p.y, U.ri(15, 45))
			Snd.crash(0.15)
		'cone':
			Fx.spawn_particles(p.x, p.y, 6, { "type": 'debris', "color": '#e67e22', "spMin": 80, "spMax": 260, "lifeMin": 0.4, "lifeMax": 1, "sMin": 3, "sMax": 6, "grav": 350 })
			Snd.tone(300, 0.08, 'square', 0.06, 150)
		'lamp':
			Fx.spawn_particles(p.x, p.y, 10, { "type": 'debris', "color": '#95a5a6', "spMin": 60, "spMax": 220, "lifeMin": 0.4, "lifeMax": 1, "sMin": 2, "sMax": 5, "grav": 350 })
			Fx.spawn_particles(p.x, p.y, 6, { "type": 'spark', "color": '#ffeaa7', "spMin": 60, "spMax": 200, "lifeMin": 0.2, "lifeMax": 0.5, "sMin": 1.5, "sMax": 3, "grav": 200 })
			Snd.crash(0.2)
		'bench':
			Fx.spawn_particles(p.x, p.y, 12, { "type": 'debris', "color": '#8d6e63', "spMin": 60, "spMax": 240, "lifeMin": 0.4, "lifeMax": 1.1, "sMin": 3, "sMax": 7, "grav": 350 })
			Snd.crash(0.2)
		'pump':
			# бензоколонка: взрыв и пожар, может зацепить соседние
			G.pending_booms.append({ "x": p.x, "y": p.y, "t": U.rand(0.05, 0.25), "byPlayer": mine })
			Weapons.add_fire(p.x, p.y, 40, 7, mine)
			Fx.add_floater(p.x, p.y - 14, 'БАБАХ!', '#ff7043')
		'dumpster':
			Fx.spawn_particles(p.x, p.y, 16, { "type": 'debris', "color": '#2e7d32', "spMin": 60, "spMax": 240, "lifeMin": 0.4, "lifeMax": 1.1, "sMin": 3, "sMax": 7, "grav": 350 })
			Fx.spawn_particles(p.x, p.y, 10, { "type": 'debris', "color": '#795548', "spMin": 60, "spMax": 200, "lifeMin": 0.4, "lifeMax": 1, "sMin": 2, "sMax": 5, "grav": 350 })
			Fx.spawn_money(p.x, p.y, U.ri(30, 90)); Snd.crash(0.3)
		'bush':
			Fx.spawn_particles(p.x, p.y, 12, { "type": 'debris', "color": '#558b2f', "spMin": 40, "spMax": 160, "lifeMin": 0.3, "lifeMax": 0.9, "sMin": 2, "sMax": 5, "grav": 200 })
		'tlight':
			Fx.spawn_particles(p.x, p.y, 10, { "type": 'spark', "color": '#ffeaa7', "spMin": 60, "spMax": 220, "lifeMin": 0.2, "lifeMax": 0.5, "sMin": 1.5, "sMax": 3, "grav": 200 })
			Fx.spawn_particles(p.x, p.y, 6, { "type": 'debris', "color": '#263238', "spMin": 60, "spMax": 200, "lifeMin": 0.4, "lifeMax": 1, "sMin": 2, "sMax": 4, "grav": 350 })
			Snd.crash(0.25)
		'hydrant':
			G.hydrants.append({ "x": p.x, "y": p.y, "t": 18.0 })
			Fx.spawn_money(p.x, p.y, U.ri(20, 60))
			Snd.noise(0.4, 0.2, 2000, 'highpass')
			Fx.add_floater(p.x, p.y - 14, 'Гидрант!', '#74b9ff')
	if c != null and c.driver == G.player: G.cam.shake = minf(10, G.cam.shake + 3)

func _by_x(p, q) -> bool:
	return p.x < q.x

func collide_cars() -> void:
	# «sweep and prune»: машины отсортированы по x, сравниваем только соседей в пределах досягаемости (было N² пар)
	var cars: Array = G.cars.duplicate()
	cars.sort_custom(_by_x)
	var maxw := 0.0
	for c in cars: maxw = maxf(maxw, c.wid)
	var player = G.player
	for i in cars.size():
		var a = cars[i]
		var lim: float = (a.wid + maxw) * 0.62 + 8.0
		for j in range(i + 1, cars.size()):
			var b = cars[j]
			var dx: float = b.x - a.x
			if dx > lim: break
			var dy: float = b.y - a.y
			var rr: float = (a.wid + b.wid) * 0.62
			var d2 := dx * dx + dy * dy
			if d2 > rr * rr or d2 < 0.01: continue
			var d := sqrt(d2)
			var ux := dx / d
			var uy := dy / d
			var overlap := rr - d
			a.x -= ux * overlap * 0.5; a.y -= uy * overlap * 0.5
			b.x += ux * overlap * 0.5; b.y += uy * overlap * 0.5
			var rvx: float = b.vx - a.vx
			var rvy: float = b.vy - a.vy
			var vn := rvx * ux + rvy * uy
			if vn < 0:
				var imp := -vn
				var e := 0.4
				# vn < 0 — сближаются: импульс расталкивает (a назад по u, b вперёд по u)
				a.vx += (1 + e) * vn * ux * 0.5; a.vy += (1 + e) * vn * uy * 0.5
				b.vx -= (1 + e) * vn * ux * 0.5; b.vy -= (1 + e) * vn * uy * 0.5
				# кулдаун пары: машины, прижатые друг к другу, не бьются каждый кадр
				if imp > 70 and a.hitCd <= 0 and b.hitCd <= 0:
					a.hitCd = 0.2; b.hitCd = 0.2
					var by_p: bool = a.driver == player or b.driver == player
					var cmx: float = (a.x + b.x) / 2
					var cmy: float = (a.y + b.y) / 2
					Damage.damage_car(a, imp * 0.1, by_p, cmx, cmy, 'crash'); Damage.damage_car(b, imp * 0.1, by_p, cmx, cmy, 'crash')
					Fx.spawn_particles((a.x + b.x) / 2, (a.y + b.y) / 2, 8, { "type": 'spark', "color": '#ffd700', "spMin": 60, "spMax": 240, "lifeMin": 0.15, "lifeMax": 0.5, "sMin": 1.5, "sMax": 3, "grav": 200 })
					if a.driver == player or b.driver == player:
						G.cam.shake = minf(14, G.cam.shake + imp * 0.05); Snd.crash(imp / 400)
					elif U.dist2(a.x, a.y, player.x, player.y) < 500 * 500: Snd.crash(imp / 600)
					var pcar = a if a.driver == player else (b if b.driver == player else null)
					var ccar = a if a.ai == 'cop' else (b if b.ai == 'cop' else null)
					if pcar != null and ccar != null and imp > 120 and U.hyp(pcar.vx, pcar.vy) > U.hyp(ccar.vx, ccar.vy): Fx.add_crime(1)
					if by_p: Fx.add_combo()

func collide_car_peds() -> void:
	var player = G.player
	for c in G.cars:
		if c.wrecked: continue
		var cs := U.hyp(c.vx, c.vy)
		if cs < 40: continue
		for p in G.peds:
			if p.state == 'downed': continue
			if p.cop and c.ai == 'cop': continue
			var rr: float = c.wid * 0.75 + p.r
			if U.dist2(c.x, c.y, p.x, p.y) > rr * rr: continue
			if cs > 95:
				Damage.knock_ped(p, c.vx * 1.15, c.vy * 1.15, false, c.driver == player)
				if c.driver == player: G.stats.pedsHit += 1
				Snd.thud()
				if cs > 160 and c.driver == player: Fx.add_crime(1)
				if c.driver == player: Fx.add_combo()
				if c.driver == player: G.cam.shake = minf(10, G.cam.shake + 2)
			else: Damage.ped_flee(p, c.x, c.y)
