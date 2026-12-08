## C2D — порт API HTML5 Canvas 2D поверх RenderingServer.
## Благодаря ему код отрисовки из index.html переносится почти строка в строку:
## save/restore/translate/rotate/scale, пути (moveTo/lineTo/arc/ellipse/arcTo/кривые),
## fill/stroke, fillRect, fillText, градиенты, globalAlpha, 'lighter', clip().
## Все точки преобразуются текущей матрицей заранее, поэтому слой рисуется в экранных пикселях.
class_name C2D
extends RefCounted

class Grad:
	var radial := false
	var x0 := 0.0
	var y0 := 0.0
	var r0 := 0.0
	var x1 := 0.0
	var y1 := 0.0
	var r1 := 0.0
	var stops: Array = []   # [[t, Color], ...]
	func add_color_stop(t: float, col) -> void:
		var n := stops.size()
		stops.append([t, C2D.col(col)])
		if n > 0 and t < stops[n - 1][0]:   # обычно стопы идут по порядку — сортировка не нужна
			stops.sort_custom(func(a, b): return a[0] < b[0])
	func at(p: Vector2) -> Color:
		var t := 0.0
		if radial:
			var d := p.distance_to(Vector2(x1, y1))
			t = (d - r0) / maxf(0.0001, r1 - r0)
		else:
			var v := Vector2(x1 - x0, y1 - y0)
			var l2 := v.length_squared()
			t = 0.0 if l2 < 0.000001 else (p - Vector2(x0, y0)).dot(v) / l2
		return at_t(t)
	func at_t(t: float) -> Color:
		if stops.is_empty():
			return Color(0, 0, 0, 0)
		if t <= stops[0][0]:
			return stops[0][1]
		for i in range(1, stops.size()):
			if t <= stops[i][0]:
				var a = stops[i - 1]
				var b = stops[i]
				var k: float = (t - a[0]) / maxf(0.00001, b[0] - a[0])
				return (a[1] as Color).lerp(b[1], k)
		return stops[stops.size() - 1][1]

# ---------- шрифты ----------
static var _fonts := {}
static var _font_cache := {}
static var _col_cache := {}

static func load_fonts() -> void:
	if not _fonts.is_empty():
		return
	for k in ["regular", "bold", "black", "black_italic", "russo"]:
		var path: String = {
			"regular": "res://assets/fonts/Roboto_400Regular.ttf",
			"bold": "res://assets/fonts/Roboto_700Bold.ttf",
			"black": "res://assets/fonts/Roboto_900Black.ttf",
			"black_italic": "res://assets/fonts/Roboto_900Black_Italic.ttf",
			"russo": "res://assets/fonts/RussoOne_400Regular.ttf",
		}[k]
		var f: Font = load(path)
		_fonts[k] = f

static func font(key: String) -> Font:
	load_fonts()
	return _fonts[key]

## Разбор CSS-строки шрифта: "bold 14px Arial", "900 64px Arial Black", "italic 900 46px ...", "40px 'Russo One'"
static func parse_font(s: String) -> Array:
	if _font_cache.has(s):
		return _font_cache[s]
	var size := 10.0
	var re := RegEx.create_from_string("([0-9.]+)px")
	var m := re.search(s)
	if m:
		size = float(m.get_string(1))
	var low := s.to_lower()
	var key := "regular"
	if low.find("russo") >= 0:
		key = "russo"
	elif low.find("italic") >= 0:
		key = "black_italic"
	elif low.find("900") >= 0 or low.find("black") >= 0 or low.find("800") >= 0:
		key = "black"
	elif low.find("bold") >= 0 or low.find("700") >= 0 or low.find("600") >= 0:
		key = "bold"
	var r := [key, int(round(size))]
	_font_cache[s] = r
	return r

## CSS-цвет → Color (с кэшем): #rgb, #rrggbb, #rrggbbaa, rgb(), rgba(), hsl(), hsla(), имена.
static func col(c) -> Color:
	if c is Color:
		return c
	if c == null:
		return Color(0, 0, 0, 1)
	var s: String = c
	if _col_cache.has(s):
		return _col_cache[s]
	var out := Color(0, 0, 0, 1)
	var t := s.strip_edges().to_lower()
	if t.begins_with("#"):
		out = Color.html(t)
	elif t.begins_with("rgb"):
		var inner := t.substr(t.find("(") + 1).trim_suffix(")").replace(" ", "")
		var p := inner.split(",")
		out = Color(float(p[0]) / 255.0, float(p[1]) / 255.0, float(p[2]) / 255.0, float(p[3]) if p.size() > 3 else 1.0)
	elif t.begins_with("hsl"):
		var inner2 := t.substr(t.find("(") + 1).trim_suffix(")").replace(" ", "").replace("%", "")
		var q := inner2.split(",")
		var h := fposmod(float(q[0]), 360.0) / 360.0
		var sat := float(q[1]) / 100.0
		var lig := float(q[2]) / 100.0
		out = _hsl(h, sat, lig, float(q[3]) if q.size() > 3 else 1.0)
	elif t == "transparent":
		out = Color(0, 0, 0, 0)
	else:
		out = Color.from_string(t, Color(0, 0, 0, 1))
	if _col_cache.size() > 4000: _col_cache.clear()
	_col_cache[s] = out
	return out

static func _hsl(h: float, s: float, l: float, a: float) -> Color:
	var q := l * (1.0 + s) if l < 0.5 else l + s - l * s
	var p := 2.0 * l - q
	return Color(_hue(p, q, h + 1.0 / 3.0), _hue(p, q, h), _hue(p, q, h - 1.0 / 3.0), a)

static func _hue(p: float, q: float, t: float) -> float:
	if t < 0.0: t += 1.0
	if t > 1.0: t -= 1.0
	if t < 1.0 / 6.0: return p + (q - p) * 6.0 * t
	if t < 0.5: return q
	if t < 2.0 / 3.0: return p + (q - p) * (2.0 / 3.0 - t) * 6.0
	return p

# ---------- состояние ----------
var root: RID                 # корневой canvas item слоя
var fill_style = "#000000"    # String | Color | Grad
var stroke_style = "#000000"
var line_width := 1.0
var line_cap := "butt"
var line_join := "miter"
var global_alpha := 1.0
var composite := "source-over"
var font_str := "10px sans-serif"
var text_align := "start"
var text_baseline := "alphabetic"
var line_dash := PackedFloat32Array()
## прямоугольник видимой области слоя в его пикселях; пустой — без отсечения
var cull := Rect2()
var line_dash_offset := 0.0
var xf := Transform2D.IDENTITY
var _stack: Array = []

# путь: подпути в экранных координатах
var _subs: Array = []                 # Array[PackedVector2Array]
var _closed: Array = []               # Array[bool]
var _convex: Array = []               # Array[bool]
var _cur := PackedVector2Array()
var _cur_closed := false
var _cur_convex := false
var _last := Vector2.ZERO             # последняя точка в локальных координатах (для arcTo/кривых)
var _has_last := false

# слои: [parent RID] стек + текущий item
# Пул canvas item'ов: создаются один раз и переиспользуются (canvas_item_clear), а не удаляются/создаются
# заново каждый кадр — free/create сотен RID за кадр в RenderingServer заметно тормозит.
var _pool: Array[RID] = []
var _pool_parent: Array[RID] = []
var _pool_mat: Array[RID] = []
var _pool_xf: PackedByteArray = PackedByteArray()   # 1 — у item'а задана своя матрица
var _used := 0
var _clips: Array[RID] = []
var _clips_used := 0
var _parents: Array = []              # стек родителей (для clip)
var _item: RID
var _seq := 0
var _cur_comp := ""
var _add_mat: CanvasItemMaterial
var retained := false                 # true — слой не очищается каждый кадр (земля, следы шин)

# запись примитивов для headless-тестов (рендер в PNG снаружи)
var rec: Array = []
var recording := false

# Пакет: все сплошные заливки и линии текущего item'а копятся в один массив треугольников и уходят
# в RenderingServer одной командой (canvas_item_add_triangle_array). В рендерере Compatibility каждая
# отдельная команда-полигон — это отдельный draw call; без пакетов их было ~24 000 за кадр.
var _bP := PackedVector2Array()
var _bC := PackedColorArray()
var _bI := PackedInt32Array()
var _queued := false
static var _queue: Array = []
static var _hooked := false

func _init(parent_item: RID = RID(), keep := false) -> void:
	root = RenderingServer.canvas_item_create()
	if parent_item.is_valid():
		RenderingServer.canvas_item_set_parent(root, parent_item)
	retained = keep
	_add_mat = CanvasItemMaterial.new()
	_add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_parents = [root]
	if not _hooked:
		_hooked = true
		# страховка: всё недосланное уходит перед отрисовкой кадра
		RenderingServer.frame_pre_draw.connect(C2D.flush_all)
	_new_item()

## Дослать накопленные пакеты всех холстов (конец кадра).
static func flush_all() -> void:
	for c in _queue:
		if is_instance_valid(c): c._flush()
	_queue.clear()

func _flush() -> void:
	_queued = false
	if _geo_key != null: _geo_ok = false   # посреди записи кэша ушла команда — такую запись не сохраняем
	if _bI.is_empty():
		return
	RenderingServer.canvas_item_add_triangle_array(_item, _bI, _bP, _bC)
	_bP.clear(); _bC.clear(); _bI.clear()

## Кэш геометрии («display list»): неизменная часть рисунка (например, кузов целой машины) один раз
## записывается как набор треугольников в локальных координатах, а дальше выводится одной нативной операцией
## (матрица × массив точек) и одной командой отрисовки — вместо десятков вызовов rr/arc/fill в GDScript.
##   if not ctx.geo_begin(ключ):
##       …обычная отрисовка…
##       ctx.geo_end()
static var _geo := {}
var _geo_key = null
var _geo_inv := Transform2D.IDENTITY
var _geo_ok := false

func geo_begin(key) -> bool:
	if recording or global_alpha != 1.0 or composite != "source-over":
		return false
	_sync_comp()
	if not _bI.is_empty(): _flush()
	var e = _geo.get(key)
	if e != null:
		RenderingServer.canvas_item_add_triangle_array(_item, e[2], xf * (e[0] as PackedVector2Array), e[1])
		return true
	_geo_key = key; _geo_inv = xf.affine_inverse(); _geo_ok = true
	return false

func geo_end() -> void:
	if _geo_key == null:
		return
	if _geo_ok and not _bI.is_empty():
		if _geo.size() > 400: _geo.clear()
		_geo[_geo_key] = [_geo_inv * _bP, _bC.duplicate(), _bI.duplicate()]
	_geo_key = null

func _bq() -> void:
	if not _queued:
		_queued = true
		_queue.append(self)

## Добавить в пакет выпуклый многоугольник (веер) одного цвета.
func _b_fan(pts: PackedVector2Array, c: Color) -> void:
	var n := pts.size()
	var b := _bP.size()
	_bP.append_array(pts)
	var cols := PackedColorArray(); cols.resize(n); cols.fill(c)
	_bC.append_array(cols)
	var j := _bI.size()
	_bI.resize(j + 3 * (n - 2))
	for i in range(1, n - 1):
		_bI[j] = b; _bI[j + 1] = b + i; _bI[j + 2] = b + i + 1
		j += 3
	_bq()

## Добавить в пакет произвольные треугольники (индексы относительно pts).
func _b_tris(pts: PackedVector2Array, idx: PackedInt32Array, cols: PackedColorArray) -> void:
	var b := _bP.size()
	_bP.append_array(pts)
	_bC.append_array(cols)
	var j := _bI.size()
	_bI.resize(j + idx.size())
	for k in idx:
		_bI[j] = b + k
		j += 1
	_bq()

## Круг (скруглённые концы линий) в пакет.
func _b_circle(p: Vector2, r: float, c: Color) -> void:
	var segs := clampi(int(r * 1.5) + 6, 8, 24)
	var pts := PackedVector2Array(); pts.resize(segs)
	for i in segs:
		var a := TAU * i / segs
		pts[i] = p + Vector2(cos(a), sin(a)) * r
	_b_fan(pts, c)

## Линия шириной w со сглаживанием (по 1 px прозрачной каймы с каждой стороны) и стыками «митра».
func _b_line(src: PackedVector2Array, w: float, c: Color, square: bool) -> void:
	if src.size() == 2:
		var a := src[0]; var e := src[1]
		var dv := e - a
		var ln := dv.length()
		if ln < 0.01: return
		dv /= ln
		var h2 := w * 0.5
		if square: a -= dv * h2; e += dv * h2
		var nv := Vector2(-dv.y, dv.x)
		var no := nv * (h2 + 0.5); var nc := nv * maxf(h2 - 0.5, 0.0)
		var b0 := _bP.size()
		_bP.append_array(PackedVector2Array([a + no, a + nc, a - nc, a - no, e + no, e + nc, e - nc, e - no]))
		var t := Color(c.r, c.g, c.b, 0.0)
		_bC.append_array(PackedColorArray([t, c, c, t, t, c, c, t]))
		_bI.append_array(PackedInt32Array([b0, b0 + 1, b0 + 5, b0, b0 + 5, b0 + 4, b0 + 1, b0 + 2, b0 + 6, b0 + 1, b0 + 6, b0 + 5, b0 + 2, b0 + 3, b0 + 7, b0 + 2, b0 + 7, b0 + 6]))
		_bq()
		return
	var pts := PackedVector2Array()
	pts.append(src[0])
	for k in range(1, src.size()):
		if src[k].distance_squared_to(pts[pts.size() - 1]) > 0.0001: pts.append(src[k])
	var n := pts.size()
	if n < 2:
		return
	var hw := w * 0.5
	var core := maxf(hw - 0.5, 0.0)
	var outer := hw + 0.5
	if square:
		pts[0] -= (pts[1] - pts[0]).normalized() * hw
		pts[n - 1] += (pts[n - 1] - pts[n - 2]).normalized() * hw
	var ce := Color(c.r, c.g, c.b, 0.0)
	var b := _bP.size()
	var P := PackedVector2Array(); P.resize(n * 4)
	var C := PackedColorArray(); C.resize(n * 4)
	var prev_n := Vector2.ZERO
	for k in n:
		var nm: Vector2
		if k < n - 1:
			var d := (pts[k + 1] - pts[k]).normalized()
			var n1 := Vector2(-d.y, d.x)
			if k == 0:
				nm = n1
			else:
				nm = prev_n + n1
				var l := nm.length()
				if l < 0.001: nm = n1
				else:
					nm /= l
					nm /= maxf(nm.dot(n1), 0.25)
			prev_n = n1
		else:
			nm = prev_n
		var p := pts[k]
		var q := k * 4
		P[q] = p + nm * outer; P[q + 1] = p + nm * core; P[q + 2] = p - nm * core; P[q + 3] = p - nm * outer
		C[q] = ce; C[q + 1] = c; C[q + 2] = c; C[q + 3] = ce
	_bP.append_array(P)
	_bC.append_array(C)
	var j := _bI.size()
	_bI.resize(j + (n - 1) * 18)
	for k in n - 1:
		var a0 := b + k * 4
		var a1 := a0 + 4
		for s in 3:
			_bI[j] = a0 + s; _bI[j + 1] = a0 + s + 1; _bI[j + 2] = a1 + s + 1
			_bI[j + 3] = a0 + s; _bI[j + 4] = a1 + s + 1; _bI[j + 5] = a1 + s
			j += 6
	_bq()

func free_all() -> void:
	clear_frame()
	for it in _pool: RenderingServer.free_rid(it)
	for it in _clips: RenderingServer.free_rid(it)
	_pool.clear(); _clips.clear(); _used = 0; _clips_used = 0
	RenderingServer.free_rid(root)

## сколько item'ов занято в этом кадре (для замеров)
func items_used() -> int:
	return _used + _clips_used

## Начало кадра: всё, что было нарисовано, стирается.
func clear_frame() -> void:
	_bP.clear(); _bC.clear(); _bI.clear()
	for i in _used:
		RenderingServer.canvas_item_clear(_pool[i])
	for i in _clips_used:
		RenderingServer.canvas_item_clear(_clips[i])
		RenderingServer.canvas_item_set_visible(_clips[i], false)
	_used = 0
	_clips_used = 0
	_parents = [root]
	_seq = 0
	_cur_comp = ""
	xf = Transform2D.IDENTITY
	_stack.clear()
	global_alpha = 1.0
	composite = "source-over"
	line_dash = PackedFloat32Array()
	if recording:
		rec.clear()
	_new_item()

func set_z(z: int) -> void:
	RenderingServer.canvas_item_set_z_index(root, z)

func set_visible(v: bool) -> void:
	RenderingServer.canvas_item_set_visible(root, v)

func _new_item() -> void:
	if not _bI.is_empty(): _flush()
	var parent: RID = _parents.back()
	var i := _used
	if i == _pool.size():
		_pool.append(RenderingServer.canvas_item_create())
		_pool_parent.append(RID()); _pool_mat.append(RID()); _pool_xf.append(0)
	_used += 1
	_item = _pool[i]
	if _pool_parent[i] != parent:
		RenderingServer.canvas_item_set_parent(_item, parent)
		_pool_parent[i] = parent
	RenderingServer.canvas_item_set_draw_index(_item, _seq)
	_seq += 1
	if _pool_xf[i]:
		RenderingServer.canvas_item_set_transform(_item, Transform2D.IDENTITY)
		_pool_xf[i] = 0
	_cur_comp = composite
	var mat := RID()
	if composite == "lighter":
		mat = _add_mat.get_rid()
	elif composite == "destination-out" or composite == "multiply":
		mat = _mul_material().get_rid()
	elif composite == "saturation":
		mat = _sat_material().get_rid()
	if _pool_mat[i] != mat:
		RenderingServer.canvas_item_set_material(_item, mat)
		_pool_mat[i] = mat
	if recording:
		rec.append({"op": "layer", "comp": composite})

func _sync_comp() -> void:
	if composite != _cur_comp:
		_new_item()

## Вставить в текущую позицию порядка отрисовки уже готовый (retained) слой с текущей матрицей — аналог drawImage(offscreenCanvas).
func draw_layer(layer: C2D, alpha := 1.0) -> void:
	RenderingServer.canvas_item_set_parent(layer.root, _parents.back())
	RenderingServer.canvas_item_set_draw_index(layer.root, _seq)
	_seq += 1
	RenderingServer.canvas_item_set_transform(layer.root, xf)
	RenderingServer.canvas_item_set_modulate(layer.root, Color(1, 1, 1, alpha * global_alpha))
	if recording:
		rec.append({"op": "image", "layer": layer.get_instance_id(), "xf": [xf.x.x, xf.x.y, xf.y.x, xf.y.y, xf.origin.x, xf.origin.y]})
	_new_item()

## Прямоугольник с шейдерным материалом в текущем месте порядка отрисовки (дождь и т. п. — вся работа на GPU).
func draw_shader_rect(mat: Material, x: float, y: float, w: float, h: float) -> void:
	if recording:
		return
	_new_item()
	var i := _used - 1
	if _pool_mat[i] != mat.get_rid():
		RenderingServer.canvas_item_set_material(_item, mat.get_rid())
		_pool_mat[i] = mat.get_rid()
	RenderingServer.canvas_item_add_set_transform(_item, xf)
	RenderingServer.canvas_item_add_rect(_item, Rect2(x, y, w, h), Color.WHITE)
	RenderingServer.canvas_item_add_set_transform(_item, Transform2D.IDENTITY)
	_new_item()

## Нарисовать текстуру (например, SubViewport) прямоугольником в текущей матрице — drawImage(canvas, x, y, w, h).
func draw_texture(tex: Texture2D, x: float, y: float, w: float, h: float) -> void:
	_new_item()
	RenderingServer.canvas_item_set_transform(_item, xf)
	_pool_xf[_used - 1] = 1
	RenderingServer.canvas_item_add_texture_rect(_item, Rect2(x, y, w, h), tex.get_rid(), false, Color(1, 1, 1, global_alpha))
	_new_item()

# ---------- матрица ----------
func save() -> void:
	_stack.append([xf, fill_style, stroke_style, line_width, line_cap, line_join, global_alpha, composite, font_str, text_align, text_baseline, line_dash, line_dash_offset, _parents.size()])

func restore() -> void:
	if _stack.is_empty():
		return
	var s: Array = _stack.pop_back()
	xf = s[0]; fill_style = s[1]; stroke_style = s[2]; line_width = s[3]; line_cap = s[4]; line_join = s[5]
	global_alpha = s[6]; composite = s[7]; font_str = s[8]; text_align = s[9]; text_baseline = s[10]
	line_dash = s[11]; line_dash_offset = s[12]
	var depth: int = s[13]
	if _parents.size() > depth:
		while _parents.size() > depth:
			_parents.pop_back()
		_new_item()

func translate(x: float, y: float) -> void:
	xf = xf * Transform2D(0.0, Vector2(x, y))

func rotate(a: float) -> void:
	xf = xf * Transform2D(a, Vector2.ZERO)

func scale(sx: float, sy: float) -> void:
	xf = xf * Transform2D(Vector2(sx, 0), Vector2(0, sy), Vector2.ZERO)

func transform(a: float, b: float, c: float, d: float, e: float, f: float) -> void:
	xf = xf * Transform2D(Vector2(a, b), Vector2(c, d), Vector2(e, f))

func set_transform(a: float, b: float, c: float, d: float, e: float, f: float) -> void:
	xf = Transform2D(Vector2(a, b), Vector2(c, d), Vector2(e, f))

func reset_transform() -> void:
	xf = Transform2D.IDENTITY

func set_line_dash(d: Array) -> void:
	line_dash = PackedFloat32Array(d)

func _sf() -> float:
	return sqrt(absf(xf.determinant()))

# ---------- пути ----------
func begin_path() -> void:
	_subs.clear(); _closed.clear(); _convex.clear()
	_cur = PackedVector2Array(); _cur_closed = false; _cur_convex = false
	_has_last = false

func _flush_sub() -> void:
	if _cur.size() > 0:
		_subs.append(_cur); _closed.append(_cur_closed); _convex.append(_cur_convex)
	_cur = PackedVector2Array(); _cur_closed = false; _cur_convex = false

func move_to(x: float, y: float) -> void:
	_flush_sub()
	_cur.append(xf * Vector2(x, y))
	_last = Vector2(x, y); _has_last = true

func line_to(x: float, y: float) -> void:
	if not _has_last:
		move_to(x, y)
		return
	_cur.append(xf * Vector2(x, y))
	_last = Vector2(x, y)

func close_path() -> void:
	if _cur.size() > 0:
		_cur_closed = true
		var first := _cur[0]
		_flush_sub()
		# новая подпуть начинается с первой точки закрытой
		_last = xf.affine_inverse() * first

func rect(x: float, y: float, w: float, h: float) -> void:
	_flush_sub()
	_cur = xf * PackedVector2Array([Vector2(x, y), Vector2(x + w, y), Vector2(x + w, y + h), Vector2(x, y + h)])
	_cur_closed = true; _cur_convex = true
	_flush_sub()
	_last = Vector2(x, y); _has_last = true

func _segs(r: float, sweep: float) -> int:
	var rd := r * _sf()
	return clampi(int(ceil(absf(sweep) * sqrt(maxf(rd, 0.5)) * 1.6)), 4, 96)

func arc(x: float, y: float, r: float, a0: float, a1: float, ccw := false) -> void:
	ellipse(x, y, r, r, 0.0, a0, a1, ccw)

func ellipse(x: float, y: float, rx: float, ry: float, rot: float, a0: float, a1: float, ccw := false) -> void:
	rx = absf(rx); ry = absf(ry)
	var sweep := a1 - a0
	var full := false
	if not ccw:
		if sweep >= TAU - 0.0001: sweep = TAU; full = true
		else:
			sweep = fposmod(sweep, TAU)
	else:
		if -sweep >= TAU - 0.0001: sweep = -TAU; full = true
		else:
			sweep = -fposmod(-sweep, TAU)
	var n := _segs(maxf(rx, ry), sweep)
	if full:
		# T(x,y)·R(rot)·S(rx,ry)·R(a0) × единичная окружность — без цикла по точкам в GDScript
		var L := Transform2D(rot, Vector2(rx, ry), 0.0, Vector2(x, y)) * Transform2D(a0, Vector2.ZERO)
		if sweep < 0.0: L = L * Transform2D(Vector2(1, 0), Vector2(0, -1), Vector2.ZERO)
		var u := _unit(n)
		if _cur.size() > 0: _flush_sub()
		_cur_convex = true
		_cur.append_array((xf * L) * u)
		_last = L * u[0]; _has_last = true
		return
	var pts := PackedVector2Array()
	pts.resize(n + 1)
	var cr := cos(rot)
	var sr := sin(rot)
	for i in n + 1:
		var a := a0 + sweep * float(i) / float(n)
		var ex := cos(a) * rx
		var ey := sin(a) * ry
		pts[i] = Vector2(x + ex * cr - ey * sr, y + ex * sr + ey * cr)
	var dev := xf * pts
	if _cur.size() == 0 and full and not _has_last:
		_cur_convex = true
	elif _cur.size() == 0 and full:
		_cur_convex = true
	if full and _cur.size() > 0:
		_flush_sub()
		_cur_convex = true
	_cur.append_array(dev)
	_last = pts[n]; _has_last = true

static var _utab := {}
static func _unit(n: int) -> PackedVector2Array:
	var u: PackedVector2Array = _utab.get(n, PackedVector2Array())
	if u.is_empty():
		u.resize(n + 1)
		for i in n + 1: u[i] = Vector2(cos(TAU * i / n), sin(TAU * i / n))
		_utab[n] = u
	return u

## четверти окружности для скруглённых углов: [правый верх, правый низ, левый низ, левый верх]
static var _qtab := {}
static func _quarters(n: int) -> Array:
	var q: Array = _qtab.get(n, [])
	if q.is_empty():
		for k in 4:
			var a0 := -PI / 2 + k * PI / 2
			var arr := PackedVector2Array(); arr.resize(n + 1)
			for i in n + 1:
				var a := a0 + PI / 2 * i / n
				arr[i] = Vector2(cos(a), sin(a))
			q.append(arr)
		_qtab[n] = q
	return q

func arc_to(x1: float, y1: float, x2: float, y2: float, r: float) -> void:
	if not _has_last:
		move_to(x1, y1)
	var p0 := _last
	var p1 := Vector2(x1, y1)
	var p2 := Vector2(x2, y2)
	var v1 := (p0 - p1)
	var v2 := (p2 - p1)
	if r <= 0.0 or v1.length() < 0.0001 or v2.length() < 0.0001:
		line_to(x1, y1)
		return
	v1 = v1.normalized(); v2 = v2.normalized()
	var ang := acos(clampf(v1.dot(v2), -1.0, 1.0))
	if absf(ang) < 0.0001 or absf(ang - PI) < 0.0001:
		line_to(x1, y1)
		return
	var t := r / tan(ang / 2.0)
	var s1 := p1 + v1 * t
	var s2 := p1 + v2 * t
	var bis := (v1 + v2).normalized()
	var c := p1 + bis * (r / sin(ang / 2.0))
	var a0 := (s1 - c).angle()
	var a1 := (s2 - c).angle()
	var cross := v1.x * v2.y - v1.y * v2.x
	line_to(s1.x, s1.y)
	var was_conv := _cur_convex
	ellipse(c.x, c.y, r, r, 0.0, a0, a1, cross > 0.0)
	_cur_convex = was_conv

func quadratic_curve_to(cx: float, cy: float, x: float, y: float) -> void:
	if not _has_last: move_to(cx, cy)
	var p0 := _last
	var n := 12
	for i in range(1, n + 1):
		var t := float(i) / n
		var p := p0 * (1 - t) * (1 - t) + Vector2(cx, cy) * 2 * (1 - t) * t + Vector2(x, y) * t * t
		_cur.append(xf * p)
	_last = Vector2(x, y)

func bezier_curve_to(c1x: float, c1y: float, c2x: float, c2y: float, x: float, y: float) -> void:
	if not _has_last: move_to(c1x, c1y)
	var p0 := _last
	var n := 16
	for i in range(1, n + 1):
		var t := float(i) / n
		var u := 1.0 - t
		var p := p0 * u * u * u + Vector2(c1x, c1y) * 3 * u * u * t + Vector2(c2x, c2y) * 3 * u * t * t + Vector2(x, y) * t * t * t
		_cur.append(xf * p)
	_last = Vector2(x, y)

# ---------- заливка / обводка ----------
static var _fan_cache := {}
static func _fan(n: int) -> PackedInt32Array:
	if _fan_cache.has(n):
		return _fan_cache[n]
	var idx := PackedInt32Array()
	for i in range(1, n - 1):
		idx.append(0); idx.append(i); idx.append(i + 1)
	_fan_cache[n] = idx
	return idx

func _style_color(st) -> Color:
	var c := C2D.col(st) if not (st is Grad) else Color(1, 1, 1, 1)
	c.a *= global_alpha
	return _cc(c)

## Режимы наложения, которых нет в Godot напрямую, сводятся к умножению (BLEND_MODE_MUL: dst × src, включая альфу):
##   destination-out: dst × (1 − a)            → цвет (1−a, 1−a, 1−a, 1−a)
##   multiply:        dst × lerp(1, src, a)    → цвет (lerp(1,r,a) …, 1)
## saturation — шейдер по экранной текстуре, альфа вершины = сила обесцвечивания.
func _cc(c: Color) -> Color:
	if _cur_comp == "destination-out":
		var k := 1.0 - c.a
		return Color(k, k, k, k)
	if _cur_comp == "multiply":
		return Color(lerpf(1, c.r, c.a), lerpf(1, c.g, c.a), lerpf(1, c.b, c.a), 1)
	return c

static var _mul_mat: CanvasItemMaterial
static var _sat_mat: ShaderMaterial
static func _mul_material() -> CanvasItemMaterial:
	if _mul_mat == null:
		_mul_mat = CanvasItemMaterial.new(); _mul_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_MUL
	return _mul_mat
static func _sat_material() -> ShaderMaterial:
	if _sat_mat == null:
		var sh := Shader.new()
		sh.code = "shader_type canvas_item;\nuniform sampler2D screen_tex : hint_screen_texture, filter_linear;\nvoid fragment() {\n\tvec3 s = texture(screen_tex, SCREEN_UV).rgb;\n\tfloat l = dot(s, vec3(0.299, 0.587, 0.114));\n\tCOLOR = vec4(mix(s, vec3(l), COLOR.a), 1.0);\n}\n"
		_sat_mat = ShaderMaterial.new(); _sat_mat.shader = sh
	return _sat_mat

func fill() -> void:
	_sync_comp()
	for i in _subs.size():
		var pts: PackedVector2Array = _subs[i]
		if pts.size() >= 3: _fill_poly(pts, _convex[i], fill_style)
	if _cur.size() >= 3: _fill_poly(_cur, _cur_convex, fill_style)

func _fill_poly(pts: PackedVector2Array, convex: bool, st) -> void:
	var idx: PackedInt32Array
	if convex:
		idx = _fan(pts.size())
	else:
		idx = Geometry2D.triangulate_polygon(pts)
		if idx.is_empty():
			idx = _fan(pts.size())
	if st is Grad:
		_fill_grad(pts, idx, st)
		return
	var c := _style_color(st)
	if c.a <= 0.002:
		return
	if convex:
		_b_fan(pts, c)
	else:
		var cols := PackedColorArray()
		cols.resize(pts.size())
		cols.fill(c)
		_b_tris(pts, idx, cols)
	if recording:
		rec.append({"op": "tri", "p": pts, "i": idx, "c": [c.r, c.g, c.b, c.a]})

# Градиент как текстура. Кэш по форме стопов: общая прозрачность (globalAlpha и максимум альфы стопов)
# выносится в цвет вершин, цвета стопов квантуются — анимированные свечения не плодят новые текстуры
# каждый кадр (раньше: до 100 генераций 96×96 за кадр → рывки по 50–300 мс).
static var _gtex := {}
static var _rbucket := PackedInt32Array()
const _RS := 64
var _grad_mul := 1.0

func _grad_plain() -> bool:
	return _cur_comp != "destination-out" and _cur_comp != "multiply"

func _grad_tex(g: Grad, q: float) -> Texture2D:
	var plain := _grad_plain()
	var m := 1.0
	if plain:
		m = 0.0
		for st in g.stops: m = maxf(m, (st[1] as Color).a)
		_grad_mul = m * global_alpha
		if _grad_mul <= 0.002: return null
	else:
		_grad_mul = 1.0
	var ga := 1.0 if plain else snappedf(global_alpha, 0.02)
	var key := [g.radial, snappedf(q, 0.01), "" if plain else _cur_comp, ga]
	var qs: Array = []
	for st in g.stops:
		var c: Color = st[1]
		var qc := Color(roundf(c.r * 64) / 64, roundf(c.g * 64) / 64, roundf(c.b * 64) / 64, roundf(c.a / m * 32) / 32)
		key.append(snappedf(st[0], 0.01)); key.append(qc)
		qs.append([st[0], qc])
	var tex: Texture2D = _gtex.get(key)
	if tex: return tex
	var qg := Grad.new(); qg.stops = qs
	var n := 129 if g.radial else 256
	var tb := PackedByteArray(); tb.resize(n * 4)
	for i in n:
		var c: Color
		if g.radial:
			c = qg.at_t((i / 128.0 * 1.5 - q) / maxf(0.0001, 1.0 - q))
		else:
			c = qg.at_t((i + 0.5) / 256.0)
		c.a *= ga
		c = _cc(c)
		tb[i * 4] = c.r8; tb[i * 4 + 1] = c.g8; tb[i * 4 + 2] = c.b8; tb[i * 4 + 3] = c.a8
	var img: Image
	if g.radial:
		if _rbucket.is_empty():
			var h := _RS * 0.5
			_rbucket.resize(_RS * _RS)
			for y in _RS:
				for x in _RS:
					var d := Vector2(x + 0.5 - h, y + 0.5 - h).length() / h
					_rbucket[y * _RS + x] = mini(128, int(d / 1.5 * 128.0 + 0.5)) * 4
		var data := PackedByteArray(); data.resize(_RS * _RS * 4)
		for i in _RS * _RS:
			data.encode_u32(i * 4, tb.decode_u32(_rbucket[i]))
		img = Image.create_from_data(_RS, _RS, false, Image.FORMAT_RGBA8, data)
	else:
		img = Image.create_from_data(256, 1, false, Image.FORMAT_RGBA8, tb)
	tex = ImageTexture.create_from_image(img)
	if _gtex.size() > 600: _gtex.clear()
	_gtex[key] = tex
	return tex

func _fill_grad(pts: PackedVector2Array, idx: PackedInt32Array, g: Grad) -> void:
	var inv := xf.affine_inverse()
	var concentric := not g.radial or (absf(g.x0 - g.x1) < 0.01 and absf(g.y0 - g.y1) < 0.01 and g.r1 > 0.01)
	if concentric and _cur_comp != "saturation" and not recording:
		var UV: PackedVector2Array
		var tex: Texture2D = _grad_tex(g, g.r0 / g.r1 if g.radial else 0.0)
		if tex == null: return
		var W := PackedColorArray(); W.resize(pts.size()); W.fill(Color(1, 1, 1, _grad_mul))
		if g.radial:
			var c1 := Vector2(g.x1, g.y1); var k := 1.0 / (2.0 * g.r1)
			UV = (Transform2D(Vector2(k, 0), Vector2(0, k), Vector2(0.5, 0.5) - c1 * k) * inv) * pts
		else:
			var v := Vector2(g.x1 - g.x0, g.y1 - g.y0); var l2 := maxf(0.000001, v.length_squared()); var p0 := Vector2(g.x0, g.y0)
			UV = (Transform2D(Vector2(v.x / l2, 0), Vector2(v.y / l2, 0), Vector2(-p0.dot(v) / l2, 0.5)) * inv) * pts
		if not _bI.is_empty(): _flush()
		RenderingServer.canvas_item_add_triangle_array(_item, idx, pts, W, UV, PackedInt32Array(), PackedFloat32Array(), tex.get_rid())
		return
	var P := PackedVector2Array()
	var C := PackedColorArray()
	var I := PackedInt32Array()
	if g.radial:
		# веер из центра градиента с кольцами — для мягких свечений
		var cen := xf * Vector2(g.x1, g.y1)
		var rings := 10
		var n := pts.size()
		P.append(cen)
		var cc: Color = g.at(Vector2(g.x1, g.y1)); cc.a *= global_alpha; cc = _cc(cc)
		C.append(cc)
		for k in range(1, rings + 1):
			var t := float(k) / rings
			for j in n:
				var q := cen.lerp(pts[j], t)
				P.append(q)
				var c2: Color = g.at(inv * q); c2.a *= global_alpha; c2 = _cc(c2)
				C.append(c2)
		for j in n:
			var j2 := (j + 1) % n
			I.append(0); I.append(1 + j); I.append(1 + j2)
		for k in range(1, rings):
			var b0 := 1 + (k - 1) * n
			var b1 := 1 + k * n
			for j in n:
				var j2 := (j + 1) % n
				I.append(b0 + j); I.append(b1 + j); I.append(b1 + j2)
				I.append(b0 + j); I.append(b1 + j2); I.append(b0 + j2)
	else:
		P = pts
		I = idx
		for j in pts.size():
			var c3: Color = g.at(inv * pts[j]); c3.a *= global_alpha; c3 = _cc(c3)
			C.append(c3)
	_b_tris(P, I, C)
	if recording:
		rec.append({"op": "trig", "p": P, "i": I, "c": C})

func stroke() -> void:
	_sync_comp()
	var c := _style_color(stroke_style)
	if c.a <= 0.002:
		return
	var w := line_width * _sf()
	for i in _subs.size() + 1:
		var pts: PackedVector2Array = _subs[i] if i < _subs.size() else _cur
		if pts.size() < 2:
			continue
		if _closed[i] if i < _subs.size() else _cur_closed:
			pts = pts.duplicate(); pts.append(pts[0])
		if line_dash.size() > 0:
			_dashed(pts, w, c)
		else:
			_polyline(pts, w, c)

func _polyline(pts: PackedVector2Array, w: float, c: Color) -> void:
	var cc := c
	var ww := w
	if w < 1.0:
		cc.a *= maxf(w, 0.25)
		ww = 1.0
	_b_line(pts, ww, cc, line_cap == "square")
	if recording:
		rec.append({"op": "line", "p": pts, "w": ww, "c": [cc.r, cc.g, cc.b, cc.a], "cap": line_cap})
	if line_cap == "round" and ww > 2.0:
		_b_circle(pts[0], ww * 0.5, cc)
		_b_circle(pts[pts.size() - 1], ww * 0.5, cc)
		if pts.size() > 2 and line_join == "round":
			for k in range(1, pts.size() - 1):
				_b_circle(pts[k], ww * 0.5, cc)

func _dashed(pts: PackedVector2Array, w: float, c: Color) -> void:
	var sf := _sf()
	var pattern := line_dash
	if pattern.size() % 2 == 1:
		pattern = pattern + pattern
	var total := 0.0
	for d in pattern: total += d * sf
	if total <= 0.0:
		_polyline(pts, w, c)
		return
	var pi := 0
	var left := pattern[0] * sf
	var on := true
	# смещение
	var off := fposmod(line_dash_offset * sf, total)
	while off > 0.0:
		if off >= left:
			off -= left; pi = (pi + 1) % pattern.size(); left = pattern[pi] * sf; on = not on
		else:
			left -= off; off = 0.0
	var curp := PackedVector2Array()
	if on: curp.append(pts[0])
	var do_cull := cull.has_area() and not recording
	var view := cull.grow(w + 2.0)
	for i in range(1, pts.size()):
		var a := pts[i - 1]
		var b := pts[i]
		var seg := a.distance_to(b)
		var pos := 0.0
		if do_cull and not view.intersects(Rect2(a, Vector2.ZERO).expand(b)):
			# отрезок целиком за экраном: только продвигаем фазу пунктира, ничего не строим
			while seg - pos > left:
				pos += left
				on = not on
				pi = (pi + 1) % pattern.size()
				left = pattern[pi] * sf
			left -= (seg - pos)
			curp = PackedVector2Array([b]) if on else PackedVector2Array()
			continue
		var vis_seg := not do_cull
		while seg - pos > left:
			pos += left
			var p := a.lerp(b, pos / seg)
			if on:
				curp.append(p)
				if curp.size() >= 2 and (vis_seg or view.intersects(Rect2(curp[0], Vector2.ZERO).expand(p))): _polyline(curp, w, c)
				curp = PackedVector2Array()
			else:
				curp = PackedVector2Array([p])
			on = not on
			pi = (pi + 1) % pattern.size()
			left = pattern[pi] * sf
		left -= (seg - pos)
		if on: curp.append(b)
	if on and curp.size() >= 2:
		_polyline(curp, w, c)

func fill_rect(x: float, y: float, w: float, h: float) -> void:
	_sync_comp()
	var pts := xf * PackedVector2Array([Vector2(x, y), Vector2(x + w, y), Vector2(x + w, y + h), Vector2(x, y + h)])
	_fill_poly(pts, true, fill_style)

func stroke_rect(x: float, y: float, w: float, h: float) -> void:
	_sync_comp()
	var c := _style_color(stroke_style)
	var pts := xf * PackedVector2Array([Vector2(x, y), Vector2(x + w, y), Vector2(x + w, y + h), Vector2(x, y + h), Vector2(x, y)])
	if line_dash.size() > 0:
		_dashed(pts, line_width * _sf(), c)
	else:
		_polyline(pts, line_width * _sf(), c)

func clear_rect(_x: float, _y: float, _w: float, _h: float) -> void:
	pass

## clip(): дальнейшая отрисовка (до restore) обрезается текущим путём.
func clip() -> void:
	if _clips_used == _clips.size():
		var h := RenderingServer.canvas_item_create()
		RenderingServer.canvas_item_set_canvas_group_mode(h, RenderingServer.CANVAS_GROUP_MODE_CLIP_ONLY, 4.0, true, 0.0, false)
		_clips.append(h)
	var holder: RID = _clips[_clips_used]
	_clips_used += 1
	RenderingServer.canvas_item_set_visible(holder, true)
	RenderingServer.canvas_item_set_parent(holder, _parents.back())
	RenderingServer.canvas_item_set_draw_index(holder, _seq)
	_seq += 1
	var subs := _subs.duplicate()
	if _cur.size() > 0: subs.append(_cur)
	for pts in subs:
		if pts.size() >= 3:
			var idx := Geometry2D.triangulate_polygon(pts)
			if idx.is_empty(): idx = _fan(pts.size())
			var cols := PackedColorArray(); cols.resize(pts.size()); cols.fill(Color(1, 1, 1, 1))
			RenderingServer.canvas_item_add_triangle_array(holder, idx, pts, cols)
	if recording:
		rec.append({"op": "clip", "p": subs})
	_parents.append(holder)
	_new_item()

# ---------- текст ----------
func measure_text(s: String) -> float:
	var f := parse_font(font_str)
	return font(f[0]).get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, f[1]).x

func _text_origin(s: String, x: float, y: float) -> Vector2:
	var f := parse_font(font_str)
	var fo := font(f[0])
	var size: int = f[1]
	var w := fo.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var ox := x
	match text_align:
		"center": ox = x - w / 2.0
		"right", "end": ox = x - w
	var asc := fo.get_ascent(size)
	var desc := fo.get_descent(size)
	var oy := y
	match text_baseline:
		"middle": oy = y + (asc - desc) / 2.0
		"top", "hanging": oy = y + asc
		"bottom", "ideographic": oy = y - desc
	return Vector2(ox, oy)

func fill_text(s: String, x: float, y: float) -> void:
	_sync_comp()
	var f := parse_font(font_str)
	var c := _style_color(fill_style)
	if fill_style is Grad:
		var g: Grad = fill_style
		c = g.at(Vector2(x, y)); c.a *= global_alpha
	if c.a <= 0.002 or s == "":
		return
	var o := _text_origin(s, x, y)
	if not _bI.is_empty(): _flush()
	RenderingServer.canvas_item_add_set_transform(_item, xf)
	font(f[0]).draw_string(_item, o, s, HORIZONTAL_ALIGNMENT_LEFT, -1, f[1], c)
	RenderingServer.canvas_item_add_set_transform(_item, Transform2D.IDENTITY)
	if recording:
		rec.append({"op": "text", "s": s, "o": o, "xf": [xf.x.x, xf.x.y, xf.y.x, xf.y.y, xf.origin.x, xf.origin.y], "f": f, "c": [c.r, c.g, c.b, c.a]})

func stroke_text(s: String, x: float, y: float) -> void:
	_sync_comp()
	var f := parse_font(font_str)
	var c := _style_color(stroke_style)
	var o := _text_origin(s, x, y)
	if not _bI.is_empty(): _flush()
	RenderingServer.canvas_item_add_set_transform(_item, xf)
	font(f[0]).draw_string_outline(_item, o, s, HORIZONTAL_ALIGNMENT_LEFT, -1, f[1], int(ceil(line_width)), c)
	RenderingServer.canvas_item_add_set_transform(_item, Transform2D.IDENTITY)
	if recording:
		rec.append({"op": "textline", "s": s, "o": o, "xf": [xf.x.x, xf.x.y, xf.y.x, xf.y.y, xf.origin.x, xf.origin.y], "f": f, "w": line_width, "c": [c.r, c.g, c.b, c.a]})

# ---------- градиенты ----------
func create_radial_gradient(x0: float, y0: float, r0: float, x1: float, y1: float, r1: float) -> Grad:
	var g := Grad.new()
	g.radial = true
	g.x0 = x0; g.y0 = y0; g.r0 = r0; g.x1 = x1; g.y1 = y1; g.r1 = r1
	return g

func create_linear_gradient(x0: float, y0: float, x1: float, y1: float) -> Grad:
	var g := Grad.new()
	g.x0 = x0; g.y0 = y0; g.x1 = x1; g.y1 = y1
	return g

# ---------- помощники из index.html ----------
## rr(g, x, y, w, h, r) — скруглённый прямоугольник
func rr(x: float, y: float, w: float, h: float, r: float) -> void:
	begin_path()
	r = minf(r, minf(absf(w), absf(h)) / 2.0)
	if w > 0.0 and h > 0.0:
		if r <= 0.01:
			rect(x, y, w, h)
			return
		var q := _quarters(_segs(r, PI / 2))
		var S := Vector2(r, r)
		_cur = (xf * Transform2D(0.0, S, 0.0, Vector2(x + w - r, y + r))) * q[0]
		_cur.append_array((xf * Transform2D(0.0, S, 0.0, Vector2(x + w - r, y + h - r))) * q[1])
		_cur.append_array((xf * Transform2D(0.0, S, 0.0, Vector2(x + r, y + h - r))) * q[2])
		_cur.append_array((xf * Transform2D(0.0, S, 0.0, Vector2(x + r, y + r))) * q[3])
		_cur_closed = true; _cur_convex = true
		_flush_sub()
		_last = Vector2(x + r, y); _has_last = true
		return
	move_to(x + r, y)
	arc_to(x + w, y, x + w, y + h, r)
	arc_to(x + w, y + h, x, y + h, r)
	arc_to(x, y + h, x, y, r)
	arc_to(x, y, x + w, y, r)
	close_path()
	if _convex.size() > 0:
		_convex[_convex.size() - 1] = true

func star_path(cx: float, cy: float, r: float, rot: float) -> void:
	begin_path()
	for i in 10:
		var rad := r if i % 2 == 0 else r * 0.45
		var a := rot + i * PI / 5.0
		var x := cx + cos(a) * rad
		var y := cy + sin(a) * rad
		if i == 0: move_to(x, y)
		else: line_to(x, y)
	close_path()
