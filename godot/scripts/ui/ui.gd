## Ui — экраны поверх игры (порт HTML/CSS-оверлеев index.html): главное меню, пауза, сохранения,
## оружейный магазин, экран конца и всплывающие сообщения. Логика (что показывать) — в Saves / Shop / Flow,
## здесь только построение узлов и стили.
extends CanvasLayer

const GOLD := Color("#f5d76e")
var font_r: Font
var font_b: Font
var font_k: Font      # Arial Black → Roboto Black
var font_russo: Font

var panels := {}      # menu / end / pause / saves / shop
var texts := {}       # menuNote, pauseNote, savesTitle, savesHint, shopMoney, shopArmor, endTitle, endStats
var logos := {}       # id -> { "c2d": C2D, "ctl": Control, "panel": String }
var toast_label: Label
var slot_list: VBoxContainer
var shop_tabs: HFlowContainer
var shop_grid: GridContainer

func _ready() -> void:
	layer = 10
	font_r = load("res://assets/fonts/Roboto_400Regular.ttf")
	font_b = load("res://assets/fonts/Roboto_700Bold.ttf")
	font_k = load("res://assets/fonts/Roboto_900Black.ttf")
	font_russo = load("res://assets/fonts/RussoOne_400Regular.ttf")
	var root := Control.new()
	root.name = "UiRoot"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var th := Theme.new()
	th.default_font = font_r
	th.default_font_size = 15
	root.theme = th
	add_child(root)
	_build_toast(root)
	_build_menu(root)
	_build_end(root)
	_build_pause(root)
	_build_saves(root)
	_build_shop(root)
	get_viewport().size_changed.connect(_on_resize)
	_on_resize()

func _on_resize() -> void:
	if shop_grid:
		var w := get_viewport().get_visible_rect().size.x
		shop_grid.columns = maxi(1, int(minf(1180, w * 0.96) / 222))

# ---------- стили ----------
static func box(bg: Color, radius := 10, border := Color(0, 0, 0, 0), bw := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(radius)
	if bw > 0:
		s.border_color = border; s.set_border_width_all(bw)
	s.content_margin_left = 12; s.content_margin_right = 12; s.content_margin_top = 8; s.content_margin_bottom = 8
	return s

func label(txt: String, size := 15, col := Color.WHITE, font: Font = null, align := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	if font: l.add_theme_font_override("font", font)
	l.horizontal_alignment = align
	return l

## кнопки в стиле CSS-классов игры
func button(txt: String, cls := "btn") -> Button:
	var b := Button.new()
	b.text = txt
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	style_button(b, cls)
	return b

func style_button(b: Button, cls: String) -> void:
	var bg := Color("#f5c842"); var fg := Color("#1a0b2e"); var sh := Color("#b8860b")
	var size := 20; var font := font_russo; var pad := Vector2(44, 14); var radius := 10; var border := 0; var bcol := Color(0, 0, 0, 0)
	match cls:
		"btn2":
			bg = Color("#cfd8dc"); sh = Color("#607d8b")
		"btnS":
			bg = Color("#cfd8dc"); sh = Color("#607d8b"); size = 15; pad = Vector2(28, 10)
		"sMain":
			bg = Color("#9cf233"); fg = Color("#0b1205"); sh = Color(0, 0, 0, 0); size = 13; pad = Vector2(14, 8); radius = 8
		"sAlt":
			bg = Color("#eceff1"); fg = Color("#263238"); sh = Color(0, 0, 0, 0); size = 13; pad = Vector2(14, 8); radius = 8
		"sDel":
			bg = Color(0, 0, 0, 0); fg = Color("#ff8a80"); sh = Color(0, 0, 0, 0); size = 11; pad = Vector2(10, 5); radius = 8; border = 1; bcol = Color(1, 0.54, 0.5, 0.45)
		"warn":
			bg = Color("#e53935"); fg = Color.WHITE; sh = Color(0, 0, 0, 0); size = 13; pad = Vector2(14, 8); radius = 8
		"shopTab", "shopTabOn":
			bg = Color("#ff5252") if cls == "shopTabOn" else Color(1, 1, 1, 0.06); fg = Color("#ffffff") if cls == "shopTabOn" else Color("#eceff1"); sh = Color(0, 0, 0, 0)
			size = 13; font = font_b; pad = Vector2(14, 8); radius = 20; border = 1; bcol = Color("#ff5252") if cls == "shopTabOn" else Color(1, 1, 1, 0.18)
		"buy":
			bg = Color("#f5c842"); fg = Color("#2a1a00"); sh = Color(0, 0, 0, 0); size = 13; font = font_k; pad = Vector2(10, 8); radius = 7
		"ammo":
			bg = Color("#455a64"); fg = Color.WHITE; sh = Color(0, 0, 0, 0); size = 13; font = font_k; pad = Vector2(10, 8); radius = 7
		"take":
			bg = Color("#2e7d32"); fg = Color.WHITE; sh = Color(0, 0, 0, 0); size = 13; font = font_k; pad = Vector2(10, 8); radius = 7
		"shake":
			bg = Color("#e53935"); fg = Color.WHITE; sh = Color(0, 0, 0, 0); size = 13; font = font_k; pad = Vector2(10, 8); radius = 7
		"close":
			bg = Color("#eceff1"); fg = Color("#222222"); sh = Color(0, 0, 0, 0); size = 15; font = font_k; pad = Vector2(18, 10); radius = 8
	for st in ["normal", "hover", "pressed", "disabled", "focus"]:
		var s := box(bg.lightened(0.08) if st == "hover" else bg, radius, bcol, border)
		s.content_margin_left = pad.x; s.content_margin_right = pad.x; s.content_margin_top = pad.y; s.content_margin_bottom = pad.y
		if sh.a > 0:
			s.shadow_color = sh; s.shadow_size = 0; s.shadow_offset = Vector2(0, 2 if st == "pressed" else 6)
			s.expand_margin_bottom = 0
		if st == "disabled": s.bg_color.a *= 0.5
		if st == "focus": s.draw_center = false; s.bg_color = Color(0, 0, 0, 0)
		b.add_theme_stylebox_override(st, s)
	for st in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(st, fg)
	b.add_theme_color_override("font_disabled_color", Color(fg, 0.5))
	b.add_theme_font_override("font", font)
	b.add_theme_font_size_override("font_size", size)

func _overlay(root: Control, nm: String, bg_inner: Color, bg_outer: Color, z := 0) -> Control:
	var p := Control.new()
	p.name = nm
	p.set_anchors_preset(Control.PRESET_FULL_RECT)
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	p.z_index = z
	var tr := TextureRect.new()
	tr.set_anchors_preset(Control.PRESET_FULL_RECT)
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var gt := GradientTexture2D.new()
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5); gt.fill_to = Vector2(1.05, 1.05)
	var gr := Gradient.new(); gr.set_color(0, bg_inner); gr.set_color(1, bg_outer)
	gt.gradient = gr
	tr.texture = gt
	p.add_child(tr)
	root.add_child(p)
	panels[nm] = p
	return p

func _center_col(parent: Control, scroll := false) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 0)
	if scroll:
		var sc := ScrollContainer.new()
		sc.set_anchors_preset(Control.PRESET_FULL_RECT)
		sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		parent.add_child(sc)
		var cc := CenterContainer.new()
		cc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cc.use_top_left = false
		sc.add_child(cc)
		var m := MarginContainer.new()
		m.add_theme_constant_override("margin_top", 18); m.add_theme_constant_override("margin_bottom", 24)
		cc.add_child(m)
		m.add_child(v)
	else:
		var cc := CenterContainer.new()
		cc.set_anchors_preset(Control.PRESET_FULL_RECT)
		parent.add_child(cc)
		cc.add_child(v)
	return v

func _gap(v: Control, h: float) -> void:
	var c := Control.new(); c.custom_minimum_size = Vector2(0, h); v.add_child(c)

## холст логотипа (1000×270), рисуется Logo.draw_logo каждый кадр
func _logo(v: Control, id: String, panel: String, w: float) -> void:
	var ctl := Control.new()
	ctl.custom_minimum_size = Vector2(w, w * 0.27)
	ctl.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ctl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(ctl)
	var g := C2D.new(ctl.get_canvas_item())
	RenderingServer.canvas_item_set_transform(g.root, Transform2D().scaled(Vector2(w / 1000.0, w / 1000.0)))
	logos[id] = { "c2d": g, "ctl": ctl, "panel": panel }

# ---------- экраны ----------
func _build_toast(root: Control) -> void:
	toast_label = label("", 30, Color.WHITE, font_k)
	toast_label.set_anchors_preset(Control.PRESET_TOP_WIDE)
	toast_label.offset_top = 0
	toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	toast_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 1))
	toast_label.add_theme_constant_override("shadow_offset_y", 2)
	toast_label.add_theme_constant_override("shadow_outline_size", 8)
	toast_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_label.modulate.a = 0
	toast_label.z_index = 5
	root.add_child(toast_label)

func _build_menu(root: Control) -> void:
	var p := _overlay(root, "menu", Color(0.08, 0.04, 0.16, 0.55), Color(0.02, 0.02, 0.06, 0.92))
	var v := _center_col(p, true)
	_logo(v, "logoCv", "menu", 820)
	var sub := label("2D GTA • ХАОС • ПОГОНИ • ДЕНЬГИ", 22, Color("#cfd8dc"))
	v.add_child(sub)
	_gap(v, 26)
	var b := button("ИГРАТЬ")
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(func(): Flow.start_game())
	v.add_child(b)
	_gap(v, 12)
	texts.menuNote = label("", 13, Color("#90a4ae")); v.add_child(texts.menuNote)
	_gap(v, 24)
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", box(Color(0, 0, 0, 0.45), 12, Color(1, 1, 1, 0.12), 1))
	pc.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var gr := GridContainer.new(); gr.columns = 2
	gr.add_theme_constant_override("h_separation", 18); gr.add_theme_constant_override("v_separation", 6)
	for row in [
		["WASD / стрелки", "движение / вождение"], ["Shift", "бег"], ["E", "сесть в машину / выйти"],
		["ЛКМ / F", "огонь (из машины — пистолеты и ПП)"], ["1–5, Q / Tab, колесо", "смена оружия"],
		["G / ПКМ", "подрыв липких бомб"], ["Space", "ручник (в авто) / удар (пешком)"],
		["E у магазина", "оружейный магазин (красная стрелка у края экрана)"],
		["Буква-маркер", "сюжетная миссия (В — Винни, Р — Рико, М — Мама Роза)"],
		["Y / N, J", "ответить / сбросить звонок, попросить работу"], ["P / Esc", "пауза и сохранения"], ["M", "звук вкл/выкл"]]:
		gr.add_child(label(row[0], 15, GOLD, font_b, HORIZONTAL_ALIGNMENT_LEFT))
		gr.add_child(label(row[1], 15, Color("#eceff1"), null, HORIZONTAL_ALIGNMENT_LEFT))
	pc.add_child(gr)
	v.add_child(pc)
	_gap(v, 14)
	v.add_child(label("Работай на боссов, воюй с бандами, уходи от полиции и грабь банк. Ночью и в ливень — особенно осторожно!", 13, Color("#90a4ae")))
	_gap(v, 10)
	var yt := LinkButton.new()
	yt.text = "▶ Прохождение сюжета на YouTube"
	yt.uri = "https://youtube.com/playlist?list=PLO6FaONCZMtE"
	yt.add_theme_color_override("font_color", Color("#ff8a80"))
	yt.add_theme_font_override("font", font_b); yt.add_theme_font_size_override("font_size", 13)
	yt.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	yt.focus_mode = Control.FOCUS_NONE
	v.add_child(yt)
	_gap(v, 8)
	var h := HBoxContainer.new(); h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(label(G.VERSION, 11, Color("#5f6b75")))
	var tag := label(" ЭКСПЕРИМЕНТАЛЬНАЯ ", 11, Color("#1a0b00"), font_k)
	var ts := box(Color("#ff6d00"), 6); ts.content_margin_left = 7; ts.content_margin_right = 7; ts.content_margin_top = 1; ts.content_margin_bottom = 1
	tag.add_theme_stylebox_override("normal", ts)
	h.add_child(tag)
	v.add_child(h)

func _build_end(root: Control) -> void:
	var p := _overlay(root, "end", Color(0.02, 0.02, 0.05, 0.78), Color(0.02, 0.02, 0.05, 0.78))
	var v := _center_col(p)
	texts.endTitle = label("WASTED", 100, Color.WHITE, font_k); v.add_child(texts.endTitle)
	texts.endStats = label("", 18, Color("#eceff1")); v.add_child(texts.endStats)
	_gap(v, 26)
	var b := button("ЕЩЁ РАЗ (R)"); b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(func(): Flow.restart())
	v.add_child(b)
	p.visible = false

func _build_pause(root: Control) -> void:
	var p := _overlay(root, "pause", Color(0.04, 0.05, 0.08, 0.55), Color(0.01, 0.015, 0.03, 0.88))
	var v := _center_col(p)
	_logo(v, "logoPause", "pause", 460)
	var l := label("ПАУЗА", 22, Color("#ffd54f"), font_russo)
	l.add_theme_constant_override("outline_size", 0)
	v.add_child(l)
	var col := VBoxContainer.new(); col.custom_minimum_size = Vector2(320, 0)
	col.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	for it in [["ПРОДОЛЖИТЬ", "btn", func(): Flow.toggle_pause()], ["СОХРАНЕНИЯ", "btn2", func(): Saves.open_saves('pause')], ["ГЛАВНОЕ МЕНЮ", "btn2", func(): Saves.to_main_menu()]]:
		_gap(col, 14)
		var b := button(it[0], it[1]); b.pressed.connect(it[2]); col.add_child(b)
	v.add_child(col)
	_gap(v, 12)
	texts.pauseNote = label("", 13, Color("#90a4ae")); v.add_child(texts.pauseNote)
	p.visible = false

func _build_saves(root: Control) -> void:
	var p := _overlay(root, "saves", Color(0.055, 0.07, 0.04, 0.82), Color(0.012, 0.016, 0.024, 0.95), 2)
	var v := _center_col(p, true)
	_logo(v, "logoSaves", "saves", 460)
	texts.savesTitle = label("ВЫБЕРИ СЛОТ", 34, Color.WHITE, font_russo); v.add_child(texts.savesTitle)
	_gap(v, 6)
	texts.savesHint = label("", 13, Color("#90a4ae"))
	texts.savesHint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texts.savesHint.custom_minimum_size = Vector2(720, 0)
	v.add_child(texts.savesHint)
	_gap(v, 12)
	slot_list = VBoxContainer.new(); slot_list.custom_minimum_size = Vector2(720, 0)
	slot_list.add_theme_constant_override("separation", 12)
	v.add_child(slot_list)
	_gap(v, 16)
	var b := button("НАЗАД (Esc)", "btnS"); b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(func():
		Saves.close_saves(); Snd.click())
	v.add_child(b)
	p.visible = false

## карточка слота сохранения
func slot_card(n: int, sel: bool, empty: bool) -> Dictionary:
	var card := PanelContainer.new()
	var st := box(Color("#1d232b"), 14, Color("#7CFC00") if sel else Color(1, 1, 1, 0.1), 2)
	st.content_margin_left = 16; st.content_margin_right = 16; st.content_margin_top = 14; st.content_margin_bottom = 14
	if empty and not sel: st.bg_color = Color(1, 1, 1, 0.03)
	if sel: st.shadow_color = Color(0.49, 0.99, 0, 0.18); st.shadow_size = 3
	card.add_theme_stylebox_override("panel", st)
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 16)
	card.add_child(h)
	var num := label(str(n), 30, Color("#90a4ae") if empty else Color("#0b1205"), font_russo)
	num.custom_minimum_size = Vector2(62, 62)
	num.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	num.add_theme_stylebox_override("normal", box(Color("#37474f") if empty else Color("#7CFC00"), 12))
	h.add_child(num)
	var info := VBoxContainer.new(); info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(info)
	var btns := VBoxContainer.new(); btns.add_theme_constant_override("separation", 6)
	btns.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(btns)
	return { "card": card, "info": info, "btns": btns }

func _build_shop(root: Control) -> void:
	var p := _overlay(root, "shop", Color(0.235, 0.078, 0.078, 0.92), Color(0.03, 0.024, 0.04, 0.97), 1)
	var sc := ScrollContainer.new()
	sc.set_anchors_preset(Control.PRESET_FULL_RECT)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	p.add_child(sc)
	var m := MarginContainer.new()
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side in ["left", "right"]: m.add_theme_constant_override("margin_" + side, 24)
	m.add_theme_constant_override("margin_top", 18)
	sc.add_child(m)
	var v := VBoxContainer.new()
	m.add_child(v)
	var head := HBoxContainer.new(); head.add_theme_constant_override("separation", 16)
	var lg := VBoxContainer.new()
	var t1 := label("ОРУЖЕЙНАЯ «СВИНЕЦ»", 40, Color("#ff5252"), font_k, HORIZONTAL_ALIGNMENT_LEFT)
	t1.add_theme_color_override("font_shadow_color", Color.BLACK); t1.add_theme_constant_override("shadow_offset_x", 3); t1.add_theme_constant_override("shadow_offset_y", 3)
	lg.add_child(t1)
	lg.add_child(label("СТВОЛЫ • ВЗРЫВЧАТКА • БРОНЯ", 14, Color("#ffcdd2"), null, HORIZONTAL_ALIGNMENT_LEFT))
	head.add_child(lg)
	var sp := Control.new(); sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL; head.add_child(sp)
	var inf := VBoxContainer.new()
	texts.shopMoney = label("$0", 30, Color("#7CFC00"), font_k, HORIZONTAL_ALIGNMENT_RIGHT)
	texts.shopMoney.add_theme_color_override("font_shadow_color", Color.BLACK); texts.shopMoney.add_theme_constant_override("shadow_offset_x", 2); texts.shopMoney.add_theme_constant_override("shadow_offset_y", 2)
	inf.add_child(texts.shopMoney)
	texts.shopArmor = label("", 13, Color("#cfd8dc"), null, HORIZONTAL_ALIGNMENT_RIGHT); inf.add_child(texts.shopArmor)
	head.add_child(inf)
	var cl := button("Выйти (E / Esc)", "close"); cl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cl.pressed.connect(func(): Shop.close_shop())
	head.add_child(cl)
	v.add_child(head)
	_gap(v, 14)
	shop_tabs = HFlowContainer.new(); shop_tabs.add_theme_constant_override("h_separation", 6); shop_tabs.add_theme_constant_override("v_separation", 6)
	v.add_child(shop_tabs)
	_gap(v, 10)
	shop_grid = GridContainer.new(); shop_grid.columns = 5
	shop_grid.add_theme_constant_override("h_separation", 12); shop_grid.add_theme_constant_override("v_separation", 12)
	shop_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(shop_grid)
	_gap(v, 30)
	p.visible = false

## карточка товара: иконка (холст 240×90), название, описание, полоски характеристик, кнопки
func shop_card(it: Dictionary) -> Dictionary:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size = Vector2(210, 0)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 5)
	card.add_child(v)
	var icon := Control.new(); icon.custom_minimum_size = Vector2(210, 79)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(icon)
	var g := C2D.new(icon.get_canvas_item(), true)
	RenderingServer.canvas_item_set_transform(g.root, Transform2D().scaled(Vector2(210 / 240.0, 210 / 240.0)))
	g.fill_style = "rgba(255,255,255,0.06)"; g.rr(0, 0, 240, 90, 9); g.fill()
	Weapons.draw_weapon_icon(g, it.id, 14, 8, 212, 74)
	v.add_child(label(it.name, 16, Color.WHITE, font_k, HORIZONTAL_ALIGNMENT_LEFT))
	var ds := label(it.desc, 12, Color("#b0bec5"), null, HORIZONTAL_ALIGNMENT_LEFT)
	ds.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; ds.custom_minimum_size = Vector2(186, 30)
	v.add_child(ds)
	if it.has("st"):
		var names := ['Урон', 'Темп', 'Дальн.']
		for i in 3:
			var row := HBoxContainer.new()
			var l := label(names[i], 11, Color("#90a4ae"), null, HORIZONTAL_ALIGNMENT_LEFT); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(l)
			var bars := HBoxContainer.new(); bars.add_theme_constant_override("separation", 2)
			for k in 5:
				var b := ColorRect.new(); b.custom_minimum_size = Vector2(16, 6)
				b.color = Color("#ff5252") if k < int(it.st[i]) else Color(1, 1, 1, 0.12)
				b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
				bars.add_child(b)
			row.add_child(bars)
			v.add_child(row)
	var btns := HFlowContainer.new(); btns.add_theme_constant_override("h_separation", 6); btns.add_theme_constant_override("v_separation", 6)
	var sp := Control.new(); sp.size_flags_vertical = Control.SIZE_EXPAND_FILL; v.add_child(sp)
	v.add_child(btns)
	shop_grid.add_child(card)
	return { "card": card, "btns": btns, "item": it, "g": g }

func style_card(card: PanelContainer, owned: bool, sel: bool) -> void:
	var st := box(Color("#22272f"), 12, Color(0.49, 0.99, 0, 0.35) if owned else Color(1, 1, 1, 0.1), 1)
	st.content_margin_left = 12; st.content_margin_right = 12; st.content_margin_top = 10; st.content_margin_bottom = 12
	if sel:
		st.border_color = Color("#7CFC00"); st.set_border_width_all(2)
	card.add_theme_stylebox_override("panel", st)

func show_panel(nm: String, on: bool) -> void:
	panels[nm].visible = on

func is_shown(nm: String) -> bool:
	return panels[nm].visible

# ---------- всплывающее сообщение ----------
var _toast_tw: Tween
func toast(msg: String) -> void:
	var vh := get_viewport().get_visible_rect().size
	toast_label.offset_top = vh.y * 0.12
	toast_label.add_theme_font_size_override("font_size", int(clampf(vh.x * 0.03, 18, 30)))
	toast_label.text = msg
	if _toast_tw: _toast_tw.kill()
	_toast_tw = create_tween()
	_toast_tw.tween_property(toast_label, "modulate:a", 1.0, 0.3)
	_toast_tw.tween_interval(2.3)
	_toast_tw.tween_property(toast_label, "modulate:a", 0.0, 0.3)
