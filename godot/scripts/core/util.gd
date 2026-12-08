## Утилиты из index.html (rand, randi, clamp, lerp, choice, angDiff, lerpAngle, easing …)
class_name U
extends RefCounted

## маркер «аргумент не передан» (вместо вариадических функций Godot 4.5+)
const _NA := &"__no_arg__"

static func rand(a: float, b: float) -> float:
	return a + randf() * (b - a)

## randi(a, b) из JS: целое от a до b включительно
static func ri(a: int, b: int) -> int:
	return int(floor(rand(a, b + 1)))

static func choice(arr: Array):
	return arr[int(randf() * arr.size()) % arr.size()]

static func dist2(x1: float, y1: float, x2: float, y2: float) -> float:
	var dx := x2 - x1
	var dy := y2 - y1
	return dx * dx + dy * dy

static func hyp(x: float, y: float) -> float:
	return sqrt(x * x + y * y)

static func ang_diff(a: float, b: float) -> float:
	var d := fmod(a - b, TAU)
	if d > PI: d -= TAU
	if d < -PI: d += TAU
	return d

static func lerp_angle(a: float, b: float, t: float) -> float:
	return a + ang_diff(b, a) * clampf(t, 0.0, 1.0)

static func ease_io(t: float) -> float:
	return 2.0 * t * t if t < 0.5 else 1.0 - pow(-2.0 * t + 2.0, 2.0) / 2.0

static func ease_out3(t: float) -> float:
	t = clampf(t, 0.0, 1.0)
	return 1.0 - pow(1.0 - t, 3.0)

static func ease_back(t: float) -> float:
	t = clampf(t, 0.0, 1.0)
	var c1 := 1.70158
	var c3 := c1 + 1.0
	return 1.0 + c3 * pow(t - 1.0, 3.0) + c1 * pow(t - 1.0, 2.0)

static func sgn(v: float) -> float:
	return 1.0 if v > 0.0 else (-1.0 if v < 0.0 else 0.0)

## JS: '#rrggbb' * k → 'rgb(...)'
static func shade_color(hex: String, k: float) -> String:
	var n := hex.substr(1).hex_to_int()
	var r := clampi(int(round(((n >> 16) & 255) * k)), 0, 255)
	var g := clampi(int(round(((n >> 8) & 255) * k)), 0, 255)
	var b := clampi(int(round((n & 255) * k)), 0, 255)
	return "rgb(%d,%d,%d)" % [r, g, b]

static func rects_overlap(a, b, pad: float) -> bool:
	return a.x < b.x + b.w + pad and b.x < a.x + a.w + pad and a.y < b.y + b.h + pad and b.y < a.y + a.h + pad

## '#rrggbb' + альфа → 'rgba(r,g,b,a)' (аналог hexA из HUD)
static func hex_a(hex: String, a: float) -> String:
	var n := hex.substr(1).hex_to_int()
	return "rgba(%d,%d,%d,%s)" % [(n >> 16) & 255, (n >> 8) & 255, n & 255, str(snappedf(a, 0.001))]

## fmt$: 1234567 → "$1 234 567"
static func fmt_money(v: float) -> String:
	var neg := v < 0
	var s := str(int(round(absf(v))))
	var out := ""
	var c := 0
	for i in range(s.length() - 1, -1, -1):
		out = s[i] + out
		c += 1
		if c % 3 == 0 and i > 0:
			out = " " + out
	return ("-$" if neg else "$") + out

static func now_ms() -> float:
	return Time.get_ticks_msec()

## время с 1970 года в мс (Date.now)
static func epoch_ms() -> float:
	return Time.get_unix_time_from_system() * 1000.0

# ---------- помощники для перенесённого JS ----------
## конкатенация строк как в JS: целые числа без «.0»
## (до 16 аргументов; без «...args», чтобы работало в Godot 4.3+)
static func cat(a0 = _NA, a1 = _NA, a2 = _NA, a3 = _NA, a4 = _NA, a5 = _NA, a6 = _NA, a7 = _NA, a8 = _NA, a9 = _NA, a10 = _NA, a11 = _NA, a12 = _NA, a13 = _NA, a14 = _NA, a15 = _NA) -> String:
	var s := ""
	for v in [a0, a1, a2, a3, a4, a5, a6, a7, a8, a9, a10, a11, a12, a13, a14, a15]:
		if v is StringName and v == _NA: break
		if v is String: s += v
		elif v is float and v == floorf(v) and absf(v) < 1e15: s += str(int(v))
		elif v == null: s += "undefined"
		else: s += str(v)
	return s

## чтение поля, которого может не быть: словарь или объект → null вместо ошибки
static func g(o, k: StringName):
	if o is Dictionary: return o.get(k)
	if o is Object: return o.get(k)
	return null

## o.k || def
static func gor(o, k: StringName, def):
	var v = g(o, k)
	return v if v else def

## a || b
static func orv(a, b):
	return a if a else b

## a ?? b
static func nz(a, b):
	return a if a != null else b

## a % b как в JS (знак делимого, работает и для дробных)
static func jmod(a, b):
	if a is int and b is int: return a % b if b != 0 else NAN
	return fmod(a, b)

static func js_typeof(v) -> String:
	match typeof(v):
		TYPE_NIL: return "undefined"
		TYPE_BOOL: return "boolean"
		TYPE_INT, TYPE_FLOAT: return "number"
		TYPE_STRING, TYPE_STRING_NAME: return "string"
		TYPE_CALLABLE: return "function"
	return "object"

static func merged(a0 = _NA, a1 = _NA, a2 = _NA, a3 = _NA, a4 = _NA, a5 = _NA) -> Dictionary:
	var args := [a0, a1, a2, a3, a4, a5].filter(func(v): return not (v is StringName and v == _NA))
	var d := {}
	for a in args:
		if a is Dictionary: d.merge(a, true)
	return d

static func entries(o) -> Array:
	var out := []
	for k in o: out.append([k, o[k]])
	return out

## Object.assign(a, b, …)
static func assign(a, b0 = _NA, b1 = _NA, b2 = _NA, b3 = _NA, b4 = _NA, b5 = _NA):
	var rest := [b0, b1, b2, b3, b4, b5].filter(func(v): return not (v is StringName and v == _NA))
	# Object.assign({}, сущность, …) — копия сущности: отсутствующие поля должны читаться как null
	if a is Dictionary and a.is_empty() and rest.size() > 0 and rest[0] is Obj: a = Obj.new()
	for b in rest:
		if b == null: continue
		if b is Object:
			# копия сущности (Obj): объявленные поля + динамические
			for pr in b.get_property_list():
				if pr.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and not str(pr.name).begins_with("_"):
					if a is Dictionary: a[pr.name] = b.get(pr.name)
					else: a.set(pr.name, b.get(pr.name))
			if "_dyn" in b:
				for k in b._dyn:
					if a is Dictionary: a[k] = b._dyn[k]
					else: a.set(k, b._dyn[k])
			continue
		for k in b:
			if a is Dictionary: a[k] = b[k]
			else: a.set(k, b[k])
	return a

## Array.from({ length: n }, (_, i) => …) / Array.from(arr)
static func array_from(src, fn = null) -> Array:
	var out := []
	var n: int = int(src.length) if src is Dictionary else len(src)
	for i in n:
		var v = src[i] if src is Array else null
		out.append(fn.call(v, i) if fn else v)
	return out

static func new_array(n = 0) -> Array:
	var a := []
	a.resize(int(n))
	return a

static func splice(arr: Array, i, n = null, x0 = _NA, x1 = _NA, x2 = _NA, x3 = _NA, x4 = _NA, x5 = _NA) -> Array:
	var items := [x0, x1, x2, x3, x4, x5].filter(func(v): return not (v is StringName and v == _NA))
	i = int(i)
	if i < 0: i = maxi(0, arr.size() + i)
	var cnt: int = arr.size() - i if n == null else clampi(int(n), 0, arr.size() - i)
	var removed := arr.slice(i, i + cnt)
	for k in cnt: arr.remove_at(i)
	for k in items.size(): arr.insert(i + k, items[k])
	return removed

## slice для массивов и строк (отрицательные индексы как в JS)
static func slice(x, a = 0, b = null):
	var n: int = len(x)
	var s: int = int(a)
	var e: int = n if b == null else int(b)
	if s < 0: s = maxi(0, n + s)
	if e < 0: e = maxi(0, n + e)
	s = mini(s, n); e = mini(e, n)
	if x is String: return x.substr(s, maxi(0, e - s))
	return x.slice(s, maxi(s, e))

static func join(arr, sep = ",") -> String:
	var s := ""
	for i in len(arr):
		if i: s += str(sep)
		s += cat(arr[i])
	return s

static func find(arr, fn: Callable):
	for v in arr:
		if fn.call(v): return v
	return null

static func find_index(arr, fn: Callable) -> int:
	for i in len(arr):
		if fn.call(arr[i]): return i
	return -1

## arr.sort(cmp) — сортирует на месте и возвращает тот же массив
static func sorted(arr: Array, cmp: Callable) -> Array:
	arr.sort_custom(func(x, y): return cmp.call(x, y) < 0)
	return arr

static func reversed(arr: Array) -> Array:
	arr.reverse()
	return arr

static func fill(arr: Array, v, a = 0, b = null) -> Array:
	for i in range(int(a), arr.size() if b == null else int(b)): arr[i] = v
	return arr

## Number.toFixed
static func to_fixed(v, n = 0) -> String:
	return ("%." + str(int(n)) + "f") % float(v)

static func pad_start(s, n, ch = " ") -> String:
	var t := cat(s)
	while t.length() < int(n): t = str(ch) + t
	return t

## toLocaleString('ru-RU') для чисел
static func locale(v) -> String:
	return fmt_money(v).trim_prefix("$").trim_prefix("-$")

## setTimeout
static func later(ms, fn: Callable) -> void:
	(Engine.get_main_loop() as SceneTree).create_timer(float(ms) / 1000.0, false).timeout.connect(fn)

## Number(x) / +x: null → 0, строка → число, «не число» → 0 (NaN в JS ложен, поэтому || 0 даёт 0)
static func num(v) -> float:
	if v == null: return 0.0
	if v is bool: return 1.0 if v else 0.0
	if v is int or v is float: return float(v)
	var s := str(v).strip_edges()
	if s == "": return 0.0
	return s.to_float() if s.is_valid_float() else 0.0

## Для каждой коллекции словарей (массив или словарь словарей) дописывает недостающие ключи со значением null —
## так поля, которых нет у части записей, читаются как undefined в JS, а не падают.
static func fill_keys(colls: Array) -> bool:
	for coll in colls:
		var items: Array = coll.values() if coll is Dictionary else coll
		var all := {}
		for d in items:
			if d is Dictionary:
				for k in d: all[k] = true
		for d in items:
			if d is Dictionary:
				for k in all:
					if not d.has(k): d[k] = null
	return true

## obj[key] для чтения: отсутствующий ключ / индекс вне массива → null (как undefined в JS)
static func at(o, k):
	if o is Dictionary: return o.get(k)
	if o is Array:
		var i := int(k)
		return o[i] if i >= 0 and i < o.size() else null
	if o is String:
		var i := int(k)
		return o[i] if i >= 0 and i < o.length() else null
	if o is Object: return o.get(k)
	if o == null: push_error("U.at: чтение [%s] у null" % [k])
	return null

## arr.reduce((acc, x, i) => …, init) — с индексом
static func reduce_i(arr: Array, fn: Callable, init):
	var acc = init
	for i in arr.size(): acc = fn.call(acc, arr[i], i)
	return acc

## число для сравнения: null → NAN (в JS undefined < x и undefined > x оба ложны)
static func nn(v) -> float:
	return NAN if v == null else float(v)
