## City — генерация города: кварталы, дома, крыши, пропсы, светофоры, фон земли.
## Порт разделов «ГЕНЕРАЦИЯ ГОРОДА», «ГОРОД: кварталы разных типов» и «отрисовка крыш».
extends Node

const PROP_R := { "tree": 9, "lamp": 5, "bench": 12, "trash": 8, "hydrant": 6, "cone": 6, "pump": 7, "fountain": 24, "statue": 14, "dumpster": 12, "bush": 8, "tlight": 4 }

func add_prop(type: String, x: float, y: float) -> Ent.Prop:
	var p := Ent.Prop.new()
	p.type = type; p.x = x; p.y = y; p.r = float(PROP_R.get(type, 6)); p.rot = U.rand(0, TAU)
	G.props.append(p)
	return p

func gen_world() -> void:
	G.buildings = []; G.props = []; G.cars = []; G.peds = []; G.particles = []; G.pickups = []; G.bullets = []; G.floaters = []; G.pending_booms = []; G.hydrants = []; G.car_parts = []
	G.hospital = null; G.station = null; G.roadblocks = []; G.shop = null; G.blocks = []; G.overlays = []; G.garage = null; G.bank = null
	G.projectiles = []; G.flames = []; G.fires = []; G.crates = []; G.crate_t = 0.0
	var BLOCK := G.BLOCK
	for i in G.CELLS:
		for j in G.CELLS:
			var bx := i * G.PITCH + G.ROAD / 2
			var by := j * G.PITCH + G.ROAD / 2
			if i == 4 and j == 3:
				# Больница: вход снизу, перед ним площадка до дороги
				var h := Ent.make_bld({ "x": bx + 20, "y": by + 22, "w": BLOCK - 40, "h": BLOCK - 22 - 72, "color": '#eef1f4', "details": [], "tiers": [], "hgt": 2, "hospital": true })
				h.doorX = h.x + h.w / 2; h.doorY = h.y + h.h; h.blockBottom = by + BLOCK; h.door = 0.0; h.outDir = 1
				G.buildings.append(h); G.hospital = h
				add_prop('tree', h.doorX - 80, h.doorY + 30); add_prop('tree', h.doorX + 80, h.doorY + 30)
				add_prop('bench', h.doorX - 50, h.doorY + 22); add_prop('bench', h.doorX + 50, h.doorY + 22)
				add_prop('lamp', h.doorX - 30, by + BLOCK - 10); add_prop('lamp', h.doorX + 30, by + BLOCK - 10)
				continue
			if i == 3 and j == 4:
				# Полицейский участок: вход сверху, к дороге
				var st := Ent.make_bld({ "x": bx + 20, "y": by + 72, "w": BLOCK - 40, "h": BLOCK - 72 - 22, "color": '#3d4f73', "details": [], "tiers": [], "hgt": 2, "station": true })
				st.doorX = st.x + st.w / 2; st.doorY = st.y; st.outDir = -1; st.blockTop = by; st.door = 0.0
				G.buildings.append(st); G.station = st
				add_prop('tree', st.doorX - 80, st.doorY - 30); add_prop('tree', st.doorX + 80, st.doorY - 30)
				add_prop('lamp', st.doorX - 30, by + 10); add_prop('lamp', st.doorX + 30, by + 10)
				continue
			if i == 3 and j == 3:
				# Оружейный магазин: вход снизу, к перекрёстку у старта
				var sh := Ent.make_bld({ "x": bx + 34, "y": by + 40, "w": BLOCK - 68, "h": BLOCK - 40 - 64, "color": '#2b2b30', "details": [], "tiers": [], "hgt": 2, "shop": true })
				sh.doorX = sh.x + sh.w / 2; sh.doorY = sh.y + sh.h; sh.door = 0.0
				sh.markX = sh.doorX; sh.markY = sh.doorY + 22
				G.buildings.append(sh); G.shop = sh
				add_prop('lamp', sh.doorX - 46, by + BLOCK - 10); add_prop('lamp', sh.doorX + 46, by + BLOCK - 10)
				add_prop('trash', sh.x + sh.w + 14, sh.doorY + 10)
				continue
			if Special.gen_special_v2(i, j, bx, by):
				continue
			gen_block(i, j, bx, by)
			var n_props := U.ri(2, 5)
			for k in n_props:
				var side := U.ri(0, 3)
				var px := 0.0
				var py := 0.0
				if side == 0: px = bx + U.rand(14, BLOCK - 14); py = by + 13
				elif side == 1: px = bx + U.rand(14, BLOCK - 14); py = by + BLOCK - 13
				elif side == 2: px = bx + 13; py = by + U.rand(14, BLOCK - 14)
				else: px = bx + BLOCK - 13; py = by + U.rand(14, BLOCK - 14)
				if (px - bx < 26 or bx + BLOCK - px < 26) and (py - by < 26 or by + BLOCK - py < 26):
					continue
				add_prop(U.choice(['tree','lamp','trash','hydrant','bench','lamp','tree','lamp']), px, py)
	for k in 34:
		var vert := randf() < 0.5
		var road_idx := U.ri(0, G.CELLS)
		var along := U.rand(80, G.WORLD - 80)
		if absf(fmod(along, G.PITCH)) < 90 or absf(fmod(along, G.PITCH) - G.PITCH) < 90:
			continue
		var lane_off := (G.ROAD / 2 - 15) * (-1.0 if randf() < 0.5 else 1.0)
		var x := 0.0
		var y := 0.0
		var ang := 0.0
		if vert:
			x = road_idx * G.PITCH + lane_off; y = along; ang = PI / 2 if randf() < 0.5 else -PI / 2
		else:
			x = along; y = road_idx * G.PITCH + lane_off; ang = 0.0 if randf() < 0.5 else PI
		G.cars.append(Ent.make_car(x, y, ang, U.choice(['sedan','sedan','van','sport','taxi'])))
	if G.hospital:
		# припаркованная скорая — её тоже можно угнать
		var amb := Ent.make_car(G.hospital.doorX + 75, G.hospital.blockBottom + 15, 0, 'van', '#ffffff')
		amb.ambulance = true; G.cars.append(amb)
	if G.station:
		for off in [-80, 80]:
			var pc := Ent.make_car(G.station.doorX + off, G.station.blockTop - 15, 0, 'police', '#ecf0f1')
			pc.stationCar = true; G.cars.append(pc)
	gen_traffic_lights()
	# ничего не должно стоять внутри домов
	G.props = G.props.filter(func(pr): return pr.type == 'tlight' or not G.buildings.any(func(b): return pr.x > b.x - pr.r and pr.x < b.x + b.w + pr.r and pr.y > b.y - pr.r and pr.y < b.y + b.h + pr.r))
	G.cars = G.cars.filter(func(c): return not G.buildings.any(func(b): return c.x > b.x - 14 and c.x < b.x + b.w + 14 and c.y > b.y - 14 and c.y < b.y + b.h + 14))
	for k in 9: Traffic.spawn_traffic(true)
	for k in 12: Crates.spawn_crate(true)
	for k in 40: Peds.spawn_ped(U.rand(G.WORLD/2 - 700, G.WORLD/2 + 700), U.rand(G.WORLD/2 - 700, G.WORLD/2 + 700))
	render_ground()
	if G.skids: G.skids.clear_frame()

func render_ground() -> void:
	var g := G.ground
	g.clear_frame()
	var W := G.WORLD
	var ROAD := G.ROAD
	var PITCH := G.PITCH
	var BLOCK := G.BLOCK
	g.fill_style = '#4e7a3d'; g.fill_rect(0, 0, W, W)
	for i in G.CELLS:
		for j in G.CELLS:
			var bx := i * PITCH + ROAD / 2
			var by := j * PITCH + ROAD / 2
			g.fill_style = '#9ea5ac'; g.fill_rect(bx, by, BLOCK, BLOCK)
			g.stroke_style = 'rgba(0,0,0,0.07)'; g.line_width = 1
			var k := 0.0
			while k <= BLOCK:
				g.begin_path(); g.move_to(bx + k, by); g.line_to(bx + k, by + BLOCK); g.move_to(bx, by + k); g.line_to(bx + BLOCK, by + k); g.stroke()
				k += 16
			g.fill_style = '#929aa1'; g.fill_rect(bx + 22, by + 22, BLOCK - 44, BLOCK - 44)
			g.stroke_style = '#6f767d'; g.line_width = 3; g.stroke_rect(bx + 1.5, by + 1.5, BLOCK - 3, BLOCK - 3)   # бордюр
	for blk in G.blocks: render_block_ground(g, blk)
	g.fill_style = '#3b4048'
	for i in G.CELLS + 1:
		g.fill_rect(i * PITCH - ROAD / 2, 0, ROAD, W)
		g.fill_rect(0, i * PITCH - ROAD / 2, W, ROAD)
	for k in 700:
		g.fill_style = 'rgba(255,255,255,' + str(snappedf(U.rand(0.01, 0.04), 0.001)) + ')'
		g.fill_rect(U.rand(0, W), U.rand(0, W), U.rand(8, 40), U.rand(8, 40))
	g.stroke_style = 'rgba(245,215,110,0.55)'; g.line_width = 4; g.set_line_dash([34, 30])
	for i in G.CELLS + 1:
		g.begin_path(); g.move_to(i * PITCH, 0); g.line_to(i * PITCH, W); g.stroke()
		g.begin_path(); g.move_to(0, i * PITCH); g.line_to(W, i * PITCH); g.stroke()
	g.set_line_dash([])
	g.stroke_style = 'rgba(255,255,255,0.28)'; g.line_width = 3
	for i in G.CELLS + 1:
		for off in [-ROAD/2 + 5, ROAD/2 - 5]:
			g.begin_path(); g.move_to(i * PITCH + off, 0); g.line_to(i * PITCH + off, W); g.stroke()
			g.begin_path(); g.move_to(0, i * PITCH + off); g.line_to(W, i * PITCH + off); g.stroke()
	if G.hospital:
		var h = G.hospital
		var top: float = h.doorY
		var bot: float = h.blockBottom
		g.fill_style = '#d5d9de'; g.fill_rect(h.doorX - 38, top, 76, bot - top)
		g.stroke_style = 'rgba(0,0,0,0.08)'; g.line_width = 1
		var yy := top
		while yy < bot:
			g.begin_path(); g.move_to(h.doorX - 38, yy); g.line_to(h.doorX + 38, yy); g.stroke(); yy += 12
		var xx: float = h.doorX - 38
		while xx <= h.doorX + 38:
			g.begin_path(); g.move_to(xx, top); g.line_to(xx, bot); g.stroke(); xx += 19
		g.fill_style = 'rgba(229,57,53,0.85)'; g.fill_rect(h.doorX - 5, top + 24, 10, 26); g.fill_rect(h.doorX - 13, top + 32, 26, 10)
		g.stroke_style = 'rgba(245,215,110,0.7)'; g.line_width = 3; g.set_line_dash([10, 8])
		g.stroke_rect(h.doorX + 42, bot + 2, 66, 26); g.set_line_dash([])
	if G.station:
		var s = G.station
		var top2: float = s.blockTop
		var bot2: float = s.doorY
		g.fill_style = '#c3c9d1'; g.fill_rect(s.doorX - 38, top2, 76, bot2 - top2)
		g.stroke_style = 'rgba(0,0,0,0.08)'; g.line_width = 1
		var y2 := top2
		while y2 < bot2:
			g.begin_path(); g.move_to(s.doorX - 38, y2); g.line_to(s.doorX + 38, y2); g.stroke(); y2 += 12
		g.fill_style = 'rgba(21,101,192,0.75)'; g.fill_rect(s.doorX - 38, top2 + 4, 76, 5); g.fill_rect(s.doorX - 38, bot2 - 9, 76, 5)
		g.star_path(s.doorX, (top2 + bot2) / 2, 13, -PI / 2); g.fill_style = 'rgba(245,215,110,0.8)'; g.fill()
	# люки, трещины, стоп-линии и стрелки
	for k in 140:
		var vert := randf() < 0.5
		var ri := U.ri(0, G.CELLS)
		var al := U.rand(0, W)
		var off := U.rand(-ROAD / 2 + 10, ROAD / 2 - 10)
		var x := ri * PITCH + off if vert else al
		var y := al if vert else ri * PITCH + off
		if randf() < 0.4:
			g.fill_style = '#2b2f35'; g.begin_path(); g.arc(x, y, 7, 0, TAU); g.fill(); g.stroke_style = '#555b63'; g.line_width = 1.5; g.stroke()
			g.begin_path(); g.move_to(x - 4, y); g.line_to(x + 4, y); g.move_to(x, y - 4); g.line_to(x, y + 4); g.stroke()
		else:
			g.stroke_style = 'rgba(0,0,0,0.25)'; g.line_width = 1.2; g.begin_path(); g.move_to(x, y)
			var cx2 := x
			var cy2 := y
			for q in 4:
				cx2 += U.rand(-14, 14); cy2 += U.rand(-14, 14); g.line_to(cx2, cy2)
			g.stroke()
	for i in range(1, G.CELLS):
		for j in range(1, G.CELLS):
			var cx := i * PITCH
			var cy := j * PITCH
			var sl := ROAD / 2 + 21
			g.fill_style = 'rgba(255,255,255,0.75)'
			g.fill_rect(cx - sl - 2, cy + 2, 4, ROAD / 2 - 8)       # на восток
			g.fill_rect(cx + sl - 2, cy - ROAD / 2 + 6, 4, ROAD / 2 - 8)
			g.fill_rect(cx - ROAD / 2 + 6, cy - sl - 2, ROAD / 2 - 8, 4)
			g.fill_rect(cx + 2, cy + sl - 2, ROAD / 2 - 8, 4)
			g.fill_style = 'rgba(255,255,255,0.45)'
			_arrow(g, cx - sl - 50, cy + 28, 0); _arrow(g, cx + sl + 50, cy - 28, PI)
			_arrow(g, cx - 28, cy - sl - 50, PI / 2); _arrow(g, cx + 28, cy + sl + 50, -PI / 2)
	g.fill_style = 'rgba(255,255,255,0.5)'
	for i in G.CELLS + 1:
		for j in G.CELLS + 1:
			var cx := i * PITCH
			var cy := j * PITCH
			for s in 5:
				var o := -ROAD/2 + 12 + s * ((ROAD - 24) / 5)
				g.fill_rect(cx + o, cy - ROAD/2 - 16, (ROAD - 24) / 5 - 4, 12)
				g.fill_rect(cx + o, cy + ROAD/2 + 4, (ROAD - 24) / 5 - 4, 12)
				g.fill_rect(cx - ROAD/2 - 16, cy + o, 12, (ROAD - 24) / 5 - 4)
				g.fill_rect(cx + ROAD/2 + 4, cy + o, 12, (ROAD - 24) / 5 - 4)

func _arrow(g: C2D, x: float, y: float, a: float) -> void:
	g.save(); g.translate(x, y); g.rotate(a); g.fill_rect(-14, -2, 16, 4)
	g.begin_path(); g.move_to(2, -6); g.line_to(10, 0); g.line_to(2, 6); g.close_path(); g.fill(); g.restore()

# ================= кварталы разных типов =================
func add_building(x: float, y: float, w: float, h: float, opts := {}) -> Ent.Bld:
	var b := Ent.make_bld({ "x": x, "y": y, "w": w, "h": h, "color": U.choice(G.ROOF_COLORS), "hgt": U.ri(1, 4), "details": [], "tiers": [] })
	b.fill(opts)
	if not b.plain: decorate_roof(b)
	G.buildings.append(b)
	return b

const ROOF_SZ := { "ac": [15, 11], "vent": [7, 7], "tank": [22, 22], "sky": [26, 16], "stair": [18, 14], "solar": [34, 20], "garden": [30, 24] }

func decorate_roof(b: Ent.Bld) -> void:
	if b.w > 70 and b.h > 70 and randf() < 0.55:
		var tw: float = b.w * U.rand(0.35, 0.6)
		var th: float = b.h * U.rand(0.35, 0.6)
		b.tiers.append({ "x": b.x + U.rand(10, b.w - tw - 10), "y": b.y + U.rand(10, b.h - th - 10), "w": tw, "h": th, "color": U.shade_color(b.color, 1.12) })
	if b.hgt >= 3 and b.w > 96 and b.h > 96 and randf() < 0.35:
		var r := 22.0
		var d := { "t": 'heli', "x": b.x + b.w / 2 - r, "y": b.y + b.h / 2 - r, "w": r * 2, "h": r * 2 }
		b.tiers = []; b.details.append(d)
	var n := int(floor(b.w * b.h / 2600.0)) + U.ri(1, 3)
	for k in n:
		var t: String = U.choice(['ac', 'ac', 'ac', 'vent', 'vent', 'tank', 'sky', 'stair', 'solar', 'garden'])
		var w: float = ROOF_SZ[t][0]
		var h: float = ROOF_SZ[t][1]
		if randf() < 0.5 and t != 'tank':
			var tmp := w; w = h; h = tmp
		if w > b.w - 16 or h > b.h - 16:
			continue
		for tr in 8:
			var d := { "t": t, "x": b.x + U.rand(8, b.w - w - 8), "y": b.y + U.rand(8, b.h - h - 8), "w": w, "h": h }
			if b.details.any(func(o): return U.rects_overlap(o, d, 4)) or b.tiers.any(func(o): return U.rects_overlap(o, d, 3)):
				continue
			b.details.append(d)
			break

func gen_block(i: int, j: int, bx: float, by: float) -> void:
	var BLOCK := G.BLOCK
	var ix := bx + 24
	var iy := by + 24
	var iw := BLOCK - 48
	var r := randf()
	var type := 'towers' if r < 0.46 else 'lshape' if r < 0.58 else 'park' if r < 0.68 else 'parking' if r < 0.77 else 'plaza' if r < 0.83 else 'gas' if r < 0.88 else 'court' if r < 0.93 else 'construction'
	var blk := { "i": i, "j": j, "x": bx, "y": by, "type": type, "yard": [], "fountain": false, "rows": [], "vert": false, "courtColor": "" }
	G.blocks.append(blk)
	var ins := func() -> float: return U.rand(0, 8)
	if type == 'towers':
		var lay: String = U.choice(['single', 'split2', 'split2', 'split3', 'split4'])
		var al := U.rand(16, 22)
		var vert := randf() < 0.5
		if lay == 'single':
			var a: float = ins.call()
			var b2: float = ins.call()
			add_building(ix + a, iy + b2, iw - a - ins.call(), iw - b2 - ins.call(), { "hgt": U.ri(2, 4) })
		elif lay == 'split2':
			var cut := iw * U.rand(0.4, 0.6)
			if vert:
				add_building(ix + ins.call(), iy + ins.call(), cut - al / 2 - 4, iw - 12); add_building(ix + cut + al / 2, iy + ins.call(), iw - cut - al / 2 - ins.call(), iw - 12)
				blk.yard.append({ "t": 'alley', "x": ix + cut - al / 2, "y": by, "w": al, "h": BLOCK }); add_prop('dumpster', ix + cut, iy + U.rand(30, iw - 30))
			else:
				add_building(ix + ins.call(), iy + ins.call(), iw - 12, cut - al / 2 - 4); add_building(ix + ins.call(), iy + cut + al / 2, iw - 12, iw - cut - al / 2 - ins.call())
				blk.yard.append({ "t": 'alley', "x": bx, "y": iy + cut - al / 2, "w": BLOCK, "h": al }); add_prop('dumpster', ix + U.rand(30, iw - 30), iy + cut)
		elif lay == 'split3':
			var cut := iw * U.rand(0.42, 0.58)
			var cut2 := iw * U.rand(0.4, 0.6)
			add_building(ix + ins.call(), iy + ins.call(), cut - al / 2 - 4, iw - 12)
			add_building(ix + cut + al / 2, iy + ins.call(), iw - cut - al / 2 - 4, cut2 - al / 2 - 4)
			add_building(ix + cut + al / 2, iy + cut2 + al / 2, iw - cut - al / 2 - 4, iw - cut2 - al / 2 - 4)
			blk.yard.append({ "t": 'alley', "x": ix + cut - al / 2, "y": by, "w": al, "h": BLOCK })
			blk.yard.append({ "t": 'alley', "x": ix + cut, "y": iy + cut2 - al / 2, "w": BLOCK - (ix + cut - bx), "h": al })
			add_prop('dumpster', ix + cut, iy + U.rand(30, iw - 30))
		else:
			var c1 := iw * U.rand(0.42, 0.58)
			var c2 := iw * U.rand(0.42, 0.58)
			for xs in [[0.0, c1 - al / 2], [c1 + al / 2, iw]]:
				for ys in [[0.0, c2 - al / 2], [c2 + al / 2, iw]]:
					add_building(ix + xs[0] + 2, iy + ys[0] + 2, xs[1] - xs[0] - 4, ys[1] - ys[0] - 4, { "hgt": U.ri(1, 3) })
			blk.yard.append({ "t": 'alley', "x": ix + c1 - al / 2, "y": by, "w": al, "h": BLOCK })
			blk.yard.append({ "t": 'alley', "x": bx, "y": iy + c2 - al / 2, "w": BLOCK, "h": al })
			add_prop('trash', ix + c1, iy + c2 + 20)
	elif type == 'lshape':
		# Г-образный дом и внутренний дворик
		var t := U.rand(70, 92)
		var fx := randf() < 0.5
		var fy := randf() < 0.5
		var ax := ix + iw - t if fx else ix
		var ay := iy + iw - t if fy else iy
		add_building(ax, iy, t, iw, { "hgt": U.ri(2, 3) })
		var bx2 := ix if fx else ix + t
		var bw := iw - t
		add_building(bx2, ay, bw, t, { "hgt": U.ri(1, 3) })
		var cx := ix if fx else ix + t
		var cy := iy if fy else iy + t
		blk.yard.append({ "t": 'lawn', "x": cx, "y": cy, "w": iw - t, "h": iw - t })
		add_prop('tree', cx + (iw - t) / 2 + U.rand(-20, 20), cy + (iw - t) / 2 + U.rand(-20, 20))
		add_prop('bench', cx + 20, cy + (iw - t) - 18)
		add_prop('bush', cx + (iw - t) - 14, cy + 14)
	elif type == 'park':
		var cx := bx + BLOCK / 2
		var cy := by + BLOCK / 2
		blk.fountain = randf() < 0.6
		if blk.fountain: add_prop('fountain', cx, cy)
		for k in U.ri(7, 11):
			for tr in 10:
				var x := U.rand(ix + 6, ix + iw - 6)
				var y := U.rand(iy + 6, iy + iw - 6)
				var u := (x - bx) / BLOCK
				var v := (y - by) / BLOCK
				if absf(u - v) < 0.12 or absf(u + v - 1) < 0.12 or U.hyp(x - cx, y - cy) < 46:
					continue   # не на дорожках
				add_prop('tree' if randf() < 0.7 else 'bush', x, y)
				break
		for e in [[-40, -40, PI / 4], [40, 40, PI / 4], [40, -40, -PI / 4], [-40, 40, -PI / 4]]:
			if randf() < 0.7:
				var b := add_prop('bench', cx + e[0] + 12, cy + e[1] - 12 * U.sgn(e[0] * e[1])); b.rot = e[2]
	elif type == 'parking':
		blk.rows = []
		var vert := randf() < 0.5
		blk.vert = vert
		for row in 2:
			var n := 6
			for k in n:
				var along := ix + 16 + k * ((iw - 32) / (n - 1))
				var across := iy + iw - 28 if row else iy + 28
				var x := across if vert else along
				var y := along if vert else across
				blk.rows.append({ "x": x, "y": y })
				if randf() < 0.55:
					var ang := (0.0 if vert else PI / 2) + (PI if row else 0.0) + (PI if randf() < 0.5 else 0.0)
					G.cars.append(Ent.make_car(x, y, ang, U.choice(['sedan', 'sedan', 'van', 'sport', 'taxi'])))
		add_building(bx + BLOCK / 2 - 9, by + BLOCK / 2 - 9, 18, 18, { "color": '#d7ccc8', "hgt": 1, "plain": true, "booth": true })
	elif type == 'plaza':
		var cx := bx + BLOCK / 2
		var cy := by + BLOCK / 2
		add_prop('fountain' if randf() < 0.5 else 'statue', cx, cy)
		for e in [[-62, -62], [62, -62], [-62, 62], [62, 62]]: add_prop('tree', cx + e[0], cy + e[1])
		for e in [[0, -56, 0.0], [0, 56, 0.0], [-56, 0, PI / 2], [56, 0, PI / 2]]:
			var b := add_prop('bench', cx + e[0], cy + e[1]); b.rot = e[2]
	elif type == 'gas':
		# АЗС: магазинчик в глубине, навес и колонки (взрываются!)
		var side := U.ri(0, 3)
		var kw := 74.0
		var kh := 42.0
		var kx := bx + BLOCK / 2 - kw / 2
		var ky := iy + 4
		if side == 1: ky = iy + iw - kh - 4
		add_building(kx, ky, kw, kh, { "color": '#eceff1', "hgt": 1, "plain": true, "gasShop": true })
		var cy := iy + iw * 0.36 if side == 1 else iy + iw * 0.64
		var cx := bx + BLOCK / 2
		G.overlays.append({ "kind": 'canopy', "x": cx - 70, "y": cy - 34, "w": 140, "h": 68, "a": null, "len": null })
		for dx in [-38, 38]:
			for dy in [-12, 12]: add_prop('pump', cx + dx, cy + dy)
	elif type == 'court':
		blk.courtColor = U.choice(['#2e6b9e', '#3d7a45', '#a0522d'])
		add_prop('bench', bx + BLOCK / 2, iy + iw - 2)
	else:
		# стройка: каркас будущего дома, кран, кучи материалов
		var fw := U.rand(90, 120)
		var fh := U.rand(80, 110)
		var fx := ix + U.rand(10, iw - fw - 10)
		var fy := iy + U.rand(10, iw - fh - 10)
		add_building(fx, fy, fw, fh, { "plain": true, "frame": true, "color": '#8d8d8d', "hgt": 2 })
		G.overlays.append({ "kind": 'crane', "x": fx - 12 if fx + fw + 10 > ix + iw else fx + fw + 12, "y": fy + fh / 2, "a": U.rand(0, TAU), "len": U.rand(120, 170), "w": null, "h": null })
		for k in 4: add_prop(U.choice(['cone', 'cone', 'trash']), ix + U.rand(10, iw - 10), iy + U.rand(10, iw - 10))

# ================= светофоры =================
## по одному на подход к каждому внутреннему перекрёстку, справа от полосы
func gen_traffic_lights() -> void:
	G.tl_map = {}
	var ROAD := G.ROAD
	var o := ROAD / 2 + 9
	for ii in range(1, G.CELLS):
		for jj in range(1, G.CELLS):
			var cx := ii * G.PITCH
			var cy := jj * G.PITCH
			var defs := [
				{ "axis": 'h', "sign": 1, "px": cx - o, "py": cy + o, "hx": cx - ROAD / 2 - 4, "hy": cy + 22 },
				{ "axis": 'h', "sign": -1, "px": cx + o, "py": cy - o, "hx": cx + ROAD / 2 + 4, "hy": cy - 22 },
				{ "axis": 'v', "sign": 1, "px": cx - o, "py": cy - o, "hx": cx - 22, "hy": cy - ROAD / 2 - 4 },
				{ "axis": 'v', "sign": -1, "px": cx + o, "py": cy + o, "hx": cx + 22, "hy": cy + ROAD / 2 + 4 },
			]
			for d in defs:
				var pr := add_prop('tlight', d.px, d.py)
				pr.tl = { "ix": ii, "iy": jj, "axis": d.axis, "sign": d.sign, "hx": d.hx, "hy": d.hy }
				G.tl_map[str(ii) + ',' + str(jj) + ',' + d.axis + ',' + str(d.sign)] = pr

## цикл: зелёный по горизонтали → жёлтый → все красные → зелёный по вертикали → ...
func tl_state(ix: int, iy: int, axis: String) -> String:
	var t := fmod(G.time + ((ix * 3 + iy * 5) % 5) * 3, G.TL_CYCLE)
	var tt := t if axis == 'h' else fmod(t + G.TL_CYCLE / 2, G.TL_CYCLE)
	return 'g' if tt < 5.6 else 'y' if tt < 7 else 'r'

func draw_traffic_lights(layer: int) -> void:
	var ctx := G.ctx
	var cam = G.cam
	var vx: float = cam.x + G.view_w / 2
	var vy: float = cam.y + G.view_h / 2
	var R: float = maxf(G.view_w, G.view_h) / minf(1.0, cam.zoom) * 0.75 + 80
	for k in G.tl_map:
		var pr = G.tl_map[k]
		if not pr.alive: continue
		var tl = pr.tl
		if not Cam.on_screen(tl.hx, tl.hy, 60): continue
		var st := tl_state(tl.ix, tl.iy, tl.axis)
		var col: String = G.TL_COL[st]
		if layer == 0:
			# свет на асфальте
			var g := ctx.create_radial_gradient(tl.hx, tl.hy, 2, tl.hx, tl.hy, 46)
			g.add_color_stop(0, 'rgba(' + col + ',0.5)'); g.add_color_stop(0.45, 'rgba(' + col + ',0.16)'); g.add_color_stop(1, 'rgba(' + col + ',0)')
			ctx.fill_style = g; ctx.begin_path(); ctx.arc(tl.hx, tl.hy, 46, 0, TAU); ctx.fill()
		else:
			# кронштейн от столба и головка светофора
			ctx.stroke_style = '#263238'; ctx.line_width = 2.5; ctx.line_cap = 'round'
			ctx.begin_path(); ctx.move_to(pr.x, pr.y); ctx.line_to(tl.hx, tl.hy); ctx.stroke()
			var horiz: bool = tl.axis == 'v'
			ctx.fill_style = '#1c1f22'
			if horiz: ctx.rr(tl.hx - 9, tl.hy - 4, 18, 8, 2)
			else: ctx.rr(tl.hx - 4, tl.hy - 9, 8, 18, 2)
			ctx.fill()
			ctx.fill_style = 'rgba(' + col + ',1)'
			ctx.begin_path(); ctx.arc(tl.hx, tl.hy, 3, 0, TAU); ctx.fill()
			ctx.fill_style = 'rgba(' + col + ',0.35)'; ctx.begin_path(); ctx.arc(tl.hx, tl.hy, 7, 0, TAU); ctx.fill()

## сигнал для машины трафика перед ближайшим перекрёстком
func traffic_light_ahead(c):
	var d = c.aiData
	var ix := int(round(d.wp.x / G.PITCH))
	var iy := int(round(d.wp.y / G.PITCH))
	var pr = G.tl_map.get(str(ix) + ',' + str(iy) + ',' + d.axis + ',' + str(d.sign))
	if not pr or not pr.alive: return null
	var along: float = (ix * G.PITCH - c.x) * d.sign if d.axis == 'h' else (iy * G.PITCH - c.y) * d.sign
	return { "st": tl_state(ix, iy, d.axis), "gap": along - c.len / 2 - (G.ROAD / 2 + 22) }

# ================= крыши =================
func draw_roof_detail(d, b) -> void:
	var ctx := G.ctx
	match d.t:
		'ac':
			ctx.fill_style = 'rgba(0,0,0,0.25)'; ctx.fill_rect(d.x + 2, d.y + 2, d.w, d.h)
			ctx.fill_style = '#b0bec5'; ctx.fill_rect(d.x, d.y, d.w, d.h)
			ctx.fill_style = '#78909c'; ctx.begin_path(); ctx.arc(d.x + d.w / 2, d.y + d.h / 2, minf(d.w, d.h) * 0.36, 0, TAU); ctx.fill()
			ctx.stroke_style = '#455a64'; ctx.line_width = 1; ctx.begin_path()
			ctx.move_to(d.x + d.w / 2 - 3, d.y + d.h / 2); ctx.line_to(d.x + d.w / 2 + 3, d.y + d.h / 2); ctx.stroke()
		'vent':
			ctx.fill_style = 'rgba(0,0,0,0.25)'; ctx.fill_rect(d.x + 1.5, d.y + 1.5, d.w, d.h)
			ctx.fill_style = '#90a4ae'; ctx.fill_rect(d.x, d.y, d.w, d.h); ctx.fill_style = '#37474f'; ctx.fill_rect(d.x + 2, d.y + 2, d.w - 4, d.h - 4)
		'tank':
			var cx: float = d.x + d.w / 2
			var cy: float = d.y + d.h / 2
			var r: float = d.w / 2
			ctx.fill_style = 'rgba(0,0,0,0.3)'; ctx.begin_path(); ctx.arc(cx + 5, cy + 5, r, 0, TAU); ctx.fill()
			ctx.fill_style = '#8d6e63'; ctx.begin_path(); ctx.arc(cx, cy, r, 0, TAU); ctx.fill()
			ctx.stroke_style = '#5d4037'; ctx.line_width = 1.2; ctx.begin_path(); ctx.arc(cx, cy, r * 0.7, 0, TAU); ctx.stroke()
			ctx.fill_style = '#6d4c41'; ctx.begin_path(); ctx.move_to(cx, cy - r * 0.45); ctx.line_to(cx + r * 0.4, cy + r * 0.25); ctx.line_to(cx - r * 0.4, cy + r * 0.25); ctx.close_path(); ctx.fill()
		'sky':
			ctx.fill_style = 'rgba(0,0,0,0.2)'; ctx.fill_rect(d.x - 1, d.y - 1, d.w + 2, d.h + 2)
			ctx.fill_style = 'rgba(150,205,235,0.75)'; ctx.fill_rect(d.x, d.y, d.w, d.h)
			ctx.stroke_style = 'rgba(40,60,80,0.6)'; ctx.line_width = 1
			var x: float = d.x + 6
			while x < d.x + d.w - 1:
				ctx.begin_path(); ctx.move_to(x, d.y); ctx.line_to(x, d.y + d.h); ctx.stroke(); x += 6
			ctx.fill_style = 'rgba(255,255,255,0.35)'; ctx.fill_rect(d.x + 1, d.y + 1, d.w * 0.4, 2)
		'stair':
			ctx.fill_style = 'rgba(0,0,0,0.3)'; ctx.fill_rect(d.x + 4, d.y + 4, d.w, d.h)
			ctx.fill_style = U.shade_color(b.color, 0.85); ctx.fill_rect(d.x, d.y, d.w, d.h)
			ctx.fill_style = 'rgba(255,255,255,0.12)'; ctx.fill_rect(d.x, d.y, d.w, 2)
			ctx.fill_style = '#4e342e'; ctx.fill_rect(d.x + d.w / 2 - 3, d.y + d.h - 2, 6, 2)
		'solar':
			ctx.fill_style = 'rgba(0,0,0,0.2)'; ctx.fill_rect(d.x + 2, d.y + 2, d.w, d.h)
			ctx.fill_style = '#1a3a6b'; ctx.fill_rect(d.x, d.y, d.w, d.h)
			ctx.stroke_style = 'rgba(160,200,255,0.45)'; ctx.line_width = 0.8
			var sx: float = d.x
			while sx <= d.x + d.w + 0.001:
				ctx.begin_path(); ctx.move_to(sx, d.y); ctx.line_to(sx, d.y + d.h); ctx.stroke(); sx += d.w / 4
			var sy: float = d.y
			while sy <= d.y + d.h + 0.001:
				ctx.begin_path(); ctx.move_to(d.x, sy); ctx.line_to(d.x + d.w, sy); ctx.stroke(); sy += d.h / 2
		'garden':
			ctx.fill_style = '#6d4c41'; ctx.fill_rect(d.x, d.y, d.w, d.h)
			ctx.fill_style = '#558b2f'; ctx.fill_rect(d.x + 2, d.y + 2, d.w - 4, d.h - 4)
			ctx.fill_style = '#7cb342'
			for k in 4:
				ctx.begin_path(); ctx.arc(d.x + 6 + (k % 2) * (d.w - 12), d.y + 6 + (k >> 1) * (d.h - 12), 4, 0, TAU); ctx.fill()
		'heli':
			var hx: float = d.x + d.w / 2
			var hy: float = d.y + d.h / 2
			ctx.fill_style = '#546e7a'; ctx.begin_path(); ctx.arc(hx, hy, d.w / 2, 0, TAU); ctx.fill()
			ctx.stroke_style = '#f5d76e'; ctx.line_width = 2; ctx.begin_path(); ctx.arc(hx, hy, d.w / 2 - 4, 0, TAU); ctx.stroke()
			ctx.fill_style = '#ffffff'; ctx.font_str = '900 20px Arial'; ctx.text_align = 'center'; ctx.text_baseline = 'middle'; ctx.fill_text('H', hx, hy + 1); ctx.text_baseline = 'alphabetic'

func draw_roof(b) -> void:
	var ctx := G.ctx
	var wall: float = 3 + b.hgt * 2
	ctx.fill_style = U.shade_color(b.color, 0.62); ctx.fill_rect(b.x, b.y, b.w, b.h)                     # стены (видны снизу и справа)
	ctx.fill_style = U.shade_color(b.color, 0.82); ctx.fill_rect(b.x, b.y, b.w - wall, b.h - wall)      # парапет
	ctx.fill_style = b.color; ctx.fill_rect(b.x + 3, b.y + 3, b.w - wall - 6, b.h - wall - 6)         # крыша
	ctx.fill_style = 'rgba(255,255,255,0.10)'; ctx.fill_rect(b.x, b.y, b.w - wall, 2); ctx.fill_rect(b.x, b.y, 2, b.h - wall)
	if b.frame:
		# каркас стройки: перекрытия и балки
		ctx.fill_style = '#9e9e9e'; ctx.fill_rect(b.x, b.y, b.w, b.h)
		ctx.fill_style = '#7d6e5d'; ctx.fill_rect(b.x + 6, b.y + 6, b.w - 12, b.h - 12)
		ctx.stroke_style = '#e0a526'; ctx.line_width = 3
		var x: float = b.x + 4
		while x < b.x + b.w:
			ctx.begin_path(); ctx.move_to(x, b.y + 2); ctx.line_to(x, b.y + b.h - 2); ctx.stroke(); x += 24
		var y: float = b.y + 4
		while y < b.y + b.h:
			ctx.begin_path(); ctx.move_to(b.x + 2, y); ctx.line_to(b.x + b.w - 2, y); ctx.stroke(); y += 24
		ctx.fill_style = 'rgba(160,160,160,0.85)'; ctx.fill_rect(b.x + 4, b.y + 4, b.w * 0.45, b.h * 0.5)
		return
	if b.booth:
		ctx.fill_style = '#ffca28'; ctx.fill_rect(b.x + 2, b.y + 2, b.w - 4, 4); return
	if b.gasShop:
		ctx.fill_style = '#e53935'; ctx.fill_rect(b.x, b.y + b.h - 10, b.w, 6)
		ctx.fill_style = '#ffffff'; ctx.font_str = 'bold 10px Arial'; ctx.text_align = 'center'; ctx.fill_text('24/7', b.x + b.w / 2, b.y + b.h / 2)
		ctx.fill_style = '#b0bec5'; ctx.fill_rect(b.x + 6, b.y + 6, 14, 10); ctx.fill_rect(b.x + b.w - 20, b.y + 6, 14, 10)
		return
	for t in b.tiers:
		ctx.fill_style = 'rgba(0,0,0,0.25)'; ctx.fill_rect(t.x + 6, t.y + 6, t.w, t.h)
		ctx.fill_style = U.shade_color(b.color, 0.7); ctx.fill_rect(t.x, t.y, t.w, t.h)
		ctx.fill_style = t.color; ctx.fill_rect(t.x, t.y, t.w - 4, t.h - 4)
		ctx.fill_style = 'rgba(255,255,255,0.12)'; ctx.fill_rect(t.x, t.y, t.w - 4, 2)
	for d in b.details: draw_roof_detail(d, b)

func draw_overlays() -> void:
	var ctx := G.ctx
	var player = G.player
	for o in G.overlays:
		if o.kind == 'canopy':
			var near: bool = player != null and player.x > o.x - 10 and player.x < o.x + o.w + 10 and player.y > o.y - 10 and player.y < o.y + o.h + 10
			ctx.global_alpha = 0.35 if near else 0.95
			ctx.fill_style = 'rgba(0,0,0,0.25)'; ctx.fill_rect(o.x + 6, o.y + 7, o.w, o.h)
			ctx.fill_style = '#eceff1'; ctx.fill_rect(o.x, o.y, o.w, o.h)
			ctx.fill_style = '#e53935'; ctx.fill_rect(o.x, o.y, o.w, 6); ctx.fill_rect(o.x, o.y + o.h - 6, o.w, 6)
			ctx.fill_style = 'rgba(255,255,255,0.9)'
			for k in 4: ctx.fill_rect(o.x + 14 + k * 32, o.y + o.h / 2 - 3, 20, 6)
			ctx.fill_style = '#c62828'; ctx.font_str = '900 13px Arial'; ctx.text_align = 'center'; ctx.fill_text('FUEL', o.x + o.w / 2, o.y + o.h / 2 - 9)
			ctx.global_alpha = 1
		elif o.kind == 'crane':
			var a: float = o.a + sin(G.time * 0.15) * 0.6
			var ex: float = o.x + cos(a) * o.len
			var ey: float = o.y + sin(a) * o.len
			ctx.stroke_style = 'rgba(0,0,0,0.22)'; ctx.line_width = 7
			ctx.begin_path(); ctx.move_to(o.x + 14, o.y + 16); ctx.line_to(ex + 14, ey + 16); ctx.stroke()
			ctx.fill_style = '#f9a825'; ctx.fill_rect(o.x - 8, o.y - 8, 16, 16)
			ctx.stroke_style = '#f9a825'; ctx.line_width = 6; ctx.begin_path(); ctx.move_to(o.x - cos(a) * 30, o.y - sin(a) * 30); ctx.line_to(ex, ey); ctx.stroke()
			ctx.stroke_style = '#c17900'; ctx.line_width = 1
			var k2 := 0.0
			while k2 < o.len:
				var x: float = o.x + cos(a) * k2
				var y: float = o.y + sin(a) * k2
				ctx.begin_path(); ctx.move_to(x - sin(a) * 3, y + cos(a) * 3); ctx.line_to(x + cos(a) * 10 + sin(a) * 3, y + sin(a) * 10 - cos(a) * 3); ctx.stroke()
				k2 += 10
			ctx.fill_style = '#616161'; ctx.fill_rect(o.x - cos(a) * 34 - 6, o.y - sin(a) * 34 - 6, 12, 12)
			ctx.stroke_style = '#333'; ctx.line_width = 1
			var hx: float = o.x + cos(a) * o.len * 0.7
			var hy: float = o.y + sin(a) * o.len * 0.7
			ctx.fill_style = '#795548'; ctx.fill_rect(hx - 5, hy - 5, 10, 10)

## фон кварталов (рисуется один раз в слой земли)
func render_block_ground(g: C2D, blk) -> void:
	var BLOCK := G.BLOCK
	var bx: float = blk.x
	var by: float = blk.y
	var ix := bx + 22
	var iy := by + 22
	var iw := BLOCK - 44
	match blk.type:
		'towers', 'lshape':
			g.fill_style = '#8e959b'; g.fill_rect(ix, iy, iw, iw)
		'park':
			g.fill_style = '#5f9a4a'; g.fill_rect(ix, iy, iw, iw)
			for k in 40:
				g.fill_style = 'rgba(%d,%d,%d,0.35)' % [U.ri(40, 90), U.ri(110, 160), U.ri(30, 70)]
				g.begin_path(); g.arc(ix + U.rand(0, iw), iy + U.rand(0, iw), U.rand(4, 14), 0, TAU); g.fill()
			g.stroke_style = '#cdbb8e'; g.line_width = 14; g.line_cap = 'butt'
			g.begin_path(); g.move_to(ix, iy); g.line_to(ix + iw, iy + iw); g.move_to(ix + iw, iy); g.line_to(ix, iy + iw); g.stroke()
			g.begin_path(); g.arc(bx + BLOCK / 2, by + BLOCK / 2, 40, 0, TAU); g.fill_style = '#cdbb8e'; g.fill()
			g.stroke_style = 'rgba(0,0,0,0.1)'; g.line_width = 1; g.begin_path(); g.arc(bx + BLOCK / 2, by + BLOCK / 2, 40, 0, TAU); g.stroke()
		'parking':
			g.fill_style = '#4a4f57'; g.fill_rect(ix, iy, iw, iw)
			g.stroke_style = 'rgba(255,255,255,0.7)'; g.line_width = 2
			var n := 6
			for row in 2:
				for k in n + 1:
					var along := ix + 16 + (k - 0.5) * ((iw - 32 + 4) / (n - 1)) - 2
					var a0 := iy + iw - 56 if row else iy
					var a1 := iy + iw if row else iy + 56
					g.begin_path()
					if blk.vert: g.move_to(a0 + 2, along); g.line_to(a1 - 2, along)
					else: g.move_to(along, a0 + 2); g.line_to(along, a1 - 2)
					g.stroke()
			g.fill_style = 'rgba(255,255,255,0.08)'
			for k in 10:
				g.begin_path(); g.ellipse(ix + U.rand(10, iw - 10), iy + U.rand(10, iw - 10), U.rand(5, 12), U.rand(3, 7), U.rand(0, 3), 0, TAU); g.fill()
			g.fill_style = 'rgba(0,0,0,0.25)'
			for k in 6:
				g.begin_path(); g.ellipse(ix + U.rand(10, iw - 10), iy + U.rand(10, iw - 10), U.rand(4, 9), U.rand(3, 6), U.rand(0, 3), 0, TAU); g.fill()
		'plaza':
			var x := 0
			while x < iw:
				var y := 0
				while y < iw:
					g.fill_style = '#c2b8a6' if ((x + y) / 16) % 2 else '#b3a994'
					g.fill_rect(ix + x, iy + y, 16, 16)
					y += 16
				x += 16
			g.stroke_style = '#8d8270'; g.line_width = 3; g.begin_path(); g.arc(bx + BLOCK / 2, by + BLOCK / 2, 44, 0, TAU); g.stroke()
			for e in [[-62, -62], [62, -62], [-62, 62], [62, 62]]:
				g.fill_style = '#6d4c41'; g.fill_rect(bx + BLOCK / 2 + e[0] - 15, by + BLOCK / 2 + e[1] - 15, 30, 30)
				g.fill_style = '#5f8f45'; g.fill_rect(bx + BLOCK / 2 + e[0] - 12, by + BLOCK / 2 + e[1] - 12, 24, 24)
		'gas':
			g.fill_style = '#a4aab0'; g.fill_rect(ix, iy, iw, iw)
			g.stroke_style = 'rgba(0,0,0,0.12)'; g.line_width = 1
			var gx := ix
			while gx < ix + iw:
				g.begin_path(); g.move_to(gx, iy); g.line_to(gx, iy + iw); g.stroke(); gx += 24
			var gy := iy
			while gy < iy + iw:
				g.begin_path(); g.move_to(ix, gy); g.line_to(ix + iw, gy); g.stroke(); gy += 24
			g.fill_style = 'rgba(40,30,20,0.18)'
			for k in 8:
				g.begin_path(); g.ellipse(ix + U.rand(20, iw - 20), iy + U.rand(20, iw - 20), U.rand(4, 10), U.rand(3, 6), U.rand(0, 3), 0, TAU); g.fill()
		'court':
			g.fill_style = '#8e959b'; g.fill_rect(ix, iy, iw, iw)
			var cx := ix + 16
			var cy := iy + 30
			var cw := iw - 32
			var ch := iw - 60
			g.fill_style = blk.courtColor; g.fill_rect(cx, cy, cw, ch)
			g.stroke_style = 'rgba(255,255,255,0.85)'; g.line_width = 2; g.stroke_rect(cx + 4, cy + 4, cw - 8, ch - 8)
			g.begin_path(); g.move_to(cx + cw / 2, cy + 4); g.line_to(cx + cw / 2, cy + ch - 4); g.stroke()
			g.begin_path(); g.arc(cx + cw / 2, cy + ch / 2, 16, 0, TAU); g.stroke()
			g.begin_path(); g.arc(cx + 4, cy + ch / 2, 34, -PI / 2, PI / 2); g.stroke()
			g.begin_path(); g.arc(cx + cw - 4, cy + ch / 2, 34, PI / 2, PI * 1.5); g.stroke()
			g.fill_style = '#ff7043'; g.fill_rect(cx + 4, cy + ch / 2 - 6, 4, 12); g.fill_rect(cx + cw - 8, cy + ch / 2 - 6, 4, 12)
			g.stroke_style = 'rgba(40,40,40,0.6)'; g.set_line_dash([2, 2]); g.stroke_rect(cx - 4, cy - 4, cw + 8, ch + 8); g.set_line_dash([])
		'construction':
			g.fill_style = '#8b7355'; g.fill_rect(ix, iy, iw, iw)
			for k in 30:
				g.fill_style = 'rgba(%d,%d,%d,0.4)' % [U.ri(90, 130), U.ri(70, 100), U.ri(40, 70)]
				g.begin_path(); g.arc(ix + U.rand(0, iw), iy + U.rand(0, iw), U.rand(4, 16), 0, TAU); g.fill()
			g.stroke_style = 'rgba(60,45,30,0.4)'; g.line_width = 3; g.set_line_dash([4, 4])
			g.begin_path(); g.move_to(ix + 10, iy + iw - 10); g.bezier_curve_to(ix + iw * 0.3, iy + iw * 0.4, ix + iw * 0.7, iy + iw * 0.9, ix + iw - 10, iy + 30); g.stroke(); g.set_line_dash([])
			g.stroke_style = '#fbc02d'; g.line_width = 3; g.set_line_dash([10, 6]); g.stroke_rect(ix + 2, iy + 2, iw - 4, iw - 4); g.set_line_dash([])
	for y in blk.yard:
		if y.t == 'alley':
			g.fill_style = '#5a6068'; g.fill_rect(y.x, y.y, y.w, y.h)
			g.fill_style = 'rgba(0,0,0,0.15)'
			for k in 4: g.fill_rect(y.x + U.rand(0, y.w - 6), y.y + U.rand(0, y.h - 6), 6, 6)
		elif y.t == 'lawn':
			g.fill_style = '#5f9a4a'; g.fill_rect(y.x + 4, y.y + 4, y.w - 8, y.h - 8)
			g.fill_style = '#cdbb8e'; g.fill_rect(y.x + 4, y.y + y.h / 2 - 5, y.w - 8, 10)

func random_sidewalk_point(cx: float, cy: float, min_d: float, max_d: float) -> Dictionary:
	var BLOCK := G.BLOCK
	for t in 12:
		var i := U.ri(0, G.CELLS - 1)
		var j := U.ri(0, G.CELLS - 1)
		var bx := i * G.PITCH + G.ROAD / 2
		var by := j * G.PITCH + G.ROAD / 2
		var ccx := bx + BLOCK / 2
		var ccy := by + BLOCK / 2
		var d := U.hyp(ccx - cx, ccy - cy)
		if d < min_d or d > max_d: continue
		var side := U.ri(0, 3)
		var inset := 14.0
		if side == 0: return { "x": bx + U.rand(inset, BLOCK - inset), "y": by + inset }
		if side == 1: return { "x": bx + U.rand(inset, BLOCK - inset), "y": by + BLOCK - inset }
		if side == 2: return { "x": bx + inset, "y": by + U.rand(inset, BLOCK - inset) }
		return { "x": bx + BLOCK - inset, "y": by + U.rand(inset, BLOCK - inset) }
	return { "x": clampf(cx + U.rand(-200, 200), 30, G.WORLD - 30), "y": clampf(cy + U.rand(-200, 200), 30, G.WORLD - 30) }
