## Saves — сохранения: 3 слота, автосохранение, миграция.
extends Node

# =====================================================================
# ================= v0.3-test: СОХРАНЕНИЯ ПО СЛОТАМ ====================
# =====================================================================
# 3 слота в localStorage (ddm_slot_1..3). Сохраняются деньги, сюжет, репутация, оружие и патроны,
# броня, статистика, время в игре, часы и погода, карта районов банд и место, где стоит игрок.
# Автосохранение: после миссии (успех / провал), после магазина, раз в 45 с без задания и при уходе со страницы.
const SLOTS = 3
var cur_slot = null
var auto_t = 0
var save_flash = 0
var last_save_at = 0
# ---------- меню сохранений ----------
var saves_mode = null
var saves_sel = 0
var saves_confirm = null

func slot_key(n):
	return U.cat("ddm_slot_", n)

func read_slot(n):
	var d = JSON.parse_string(U.orv(Store.get_item(slot_key(n)), "null"))
	return d if d and U.g(d, "v") else null

func last_slot():
	return U.orv(U.num(Store.get_item("ddm_last_slot")), 0)

func any_saves():
	for n in range(1, floori(SLOTS) + 1):
		if read_slot(n):
			return true
	return false

# прогресс из v0.2 (ddm_story) переносится в слот 1, чтобы ничего не потерялось
func migrate_legacy():
	if Store.get_item("ddm_migrated"):
		return
	var s = JSON.parse_string(U.orv(Store.get_item("ddm_story"), "null"))
	if s and U.js_typeof(s.ch) == "number" and not any_saves():
		Store.set_item(slot_key(1), JSON.stringify({ "v": 1, "savedAt": U.epoch_ms(), "playTime": 0, "money": 0, "story": { "ch": clamp(s.ch, 0, len(Story.STORY)), "rep": U.gor(s, "rep", 0), "done": not not U.g(s, "done") }, "legacy": true }))
		Store.set_item("ddm_last_slot", "1")
	Store.set_item("ddm_migrated", "1")

func make_save():
	var ammo = {}
	for id in G.player.ammo:
		ammo[id] = -1 if U.at(G.player.ammo, id) == INF else round(U.at(G.player.ammo, id))
	var P = G.player.car if G.player.state == "driving" and G.player.car else G.player
	return { "v": 1, "savedAt": U.epoch_ms(), "playTime": round(G.play_time), "money": round(G.money), "story": { "ch": Story.story.ch, "rep": Story.story.rep, "done": not not U.g(Story.story, "done") }, "weapon": G.player.weapon, "ammo": ammo, "armor": round(G.player.armor if G.player.armor else 0), "stats": U.assign({}, G.stats), "clock": round(World.clock_min), "weather": World.weather.kind, "turf": Gangs.turf.map(func(col): return U.slice(col)), "pos": { "x": round(P.x), "y": round(P.y) } }

func write_slot(n, quiet = null):
	if not n:
		return false
	Store.set_item(slot_key(n), JSON.stringify(make_save()))
	Store.set_item("ddm_last_slot", U.cat(n))
	last_save_at = U.epoch_ms()
	auto_t = 0
	if not quiet:
		save_flash = 1.8
	return true

func autosave(quiet = null):
	if not cur_slot or not G.player or not G.stats:
		return
	if G.game_state == "dying" or G.game_state == "respawn" or G.game_state == "menu":
		return
	write_slot(cur_slot, quiet)

func free_spot(x, y):
	if not (x > 40 and y > 40 and x < G.WORLD - 40 and y < G.WORLD - 40):
		return false
	return not G.buildings.any(func(B): return x > B.x - 16 and x < B.x + B.w + 16 and y > B.y - 16 and y < B.y + B.h + 16)

func apply_save(d):
	G.money = U.gor(d, "money", 0)
	Story.story = { "ch": clamp(int(d.story.ch), 0, len(Story.STORY)), "rep": U.gor(d.story, "rep", 0), "done": not not U.g(d.story, "done") } if U.g(d, "story") else { "ch": 0, "rep": 0, "done": false }
	G.play_time = U.gor(d, "playTime", 0)
	if U.g(d, "ammo"):
		G.player.ammo = { "fists": INF }
		for id in d.ammo:
			if U.at(Weapons.WEAPON_BY_ID, id):
				G.player.ammo[id] = INF if U.at(d.ammo, id) < 0 else U.at(d.ammo, id)
		if U.g(G.player.ammo, "pistol") == null and len(G.player.ammo.keys()) == 1:
			G.player.ammo.pistol = 90
	if U.g(d, "weapon") and U.at(G.player.ammo, d.weapon) != null:
		G.player.weapon = d.weapon
	G.player.armor = U.g(d, "armor") if U.g(d, "armor") else 0
	if U.g(d, "stats"):
		U.assign(G.stats, d.stats)
	if U.js_typeof(d.clock) == "number":
		World.clock_min = d.clock
	if U.g(d, "weather"):
		World.weather.kind = d.weather
		World.weather.rainK = 0 if d.weather == "clear" else 0.7 if d.weather == "rain" else 1
		World.weather.target = World.weather.rainK
	if d.turf is Array and len(d.turf) == len(Gangs.turf):
		for i in range(len(Gangs.turf)):
			if d.turf[i] is Array and len(d.turf[i]) == len(Gangs.turf[i]):
				Gangs.turf[i] = U.slice(d.turf[i])
	var sp = d.pos if U.g(d, "pos") and free_spot(d.pos.x, d.pos.y) else null
	if not sp:
		var g = Special.contact_pos("vinnie")
		sp = { "x": g.x, "y": g.y + 30 }
	G.player.x = sp.x
	G.player.y = sp.y
	G.cam.x = G.player.x - G.view_w / 2.0
	G.cam.y = G.player.y - G.view_h / 2.0
	Story.marker_lock = true

func fmt_play(sec):
	sec = max(0, floor(sec if sec else 0))
	var h = floor(sec / 3600.0)
	var m = U.jmod(floor(sec / 60.0), 60)
	return U.cat(h, " ч ", m, " мин") if h else U.cat(m, " мин")

# fmt_date — см. ручную реализацию

func slot_summary(d):
	var ch = d.story.ch if U.g(d, "story") else 0
	var done = d.story.done if U.g(d, "story") else U.g(d, "story")
	var next = U.at(Story.STORY, ch) if not done and U.at(Story.STORY, ch) else null
	return { "title": "Сюжет пройден — город твой" if done else U.cat("Глава ", ch + 1, " из ", len(Story.STORY), " • «", next.title if next else "", "»"), "prog": 1 if done else ch / float(len(Story.STORY)), "rank": U.at(Story.REP_RANKS, U.reduce_i(Story.REP_RANKS, func(a, r, i): return i if U.g(d, "story") and d.story.rep >= r[0] else a, 0))[1] }

# open_saves — см. ручную реализацию

# close_saves — см. ручную реализацию

# slot_button — см. ручную реализацию

# confirm_then — см. ручную реализацию

# build_slots — см. ручную реализацию

# saves_key — см. ручную реализацию

# hide_menus — см. ручную реализацию

func new_game(n):
	cur_slot = n
	Flow.init_game()
	hide_menus()
	G.game_state = "playing"
	G.hint_t = 14
	write_slot(n, true)
	Snd.init()
	Snd.click()
	Hud.toast(U.cat("Новая игра • слот ", n))

func load_slot(n):
	var d = read_slot(n)
	if not d:
		return
	cur_slot = n
	Flow.init_game()
	apply_save(d)
	hide_menus()
	G.game_state = "playing"
	G.hint_t = 8 if U.g(d, "legacy") else 0
	Store.set_item("ddm_last_slot", U.cat(n))
	Snd.init()
	Snd.click()
	Hud.toast(U.cat("Слот ", n, " загружен"))

# to_main_menu — см. ручную реализацию

# update_menu_note — см. ручную реализацию

# update_pause_note — см. ручную реализацию

# значок «сохранено» в углу экрана
func draw_save_flash():
	if save_flash <= 0:
		return
	var a = clamp(save_flash, 0, 1)
	var x = G.view_w - 150
	var y = G.view_h - 112
	G.ctx.save()
	G.ctx.set_transform(G.dpr, 0, 0, G.dpr, 0, 0)
	G.ctx.global_alpha = a
	G.ctx.fill_style = "rgba(0,0,0,0.55)"
	G.ctx.rr(x, y, 132, 30, 8)
	G.ctx.fill()
	G.ctx.fill_style = "#7CFC00"
	G.ctx.rr(x + 9, y + 7, 16, 16, 2)
	G.ctx.fill()
	G.ctx.fill_style = "#0b1205"
	G.ctx.fill_rect(x + 12, y + 8, 10, 5)
	G.ctx.fill_rect(x + 12, y + 17, 10, 5)
	G.ctx.fill_style = "#ffffff"
	G.ctx.font_str = U.cat("13px ", PassCard.LOGO_FONT)
	G.ctx.text_align = "left"
	G.ctx.fill_text("СОХРАНЕНО", x + 33, y + 20)
	G.ctx.restore()

# ---------- вручную: замена DOM / браузерных API ----------
var _rows := []    # кнопки каждого слота (для Enter / Delete с клавиатуры)

func fmt_date(ts):
	var d := Time.get_datetime_dict_from_unix_time(int(ts / 1000.0) + int(Time.get_time_zone_from_system().bias * 60))
	return "%02d.%02d.%d, %02d:%02d" % [d.day, d.month, d.year, d.hour, d.minute]

func open_saves(mode):
	saves_mode = mode
	saves_confirm = null
	var ls = last_slot()
	saves_sel = cur_slot - 1 if mode == "pause" and cur_slot else (ls - 1 if ls else 0)
	if mode == "menu" and not any_saves(): saves_sel = 0
	Ui.texts.savesTitle.text = "СОХРАНЕНИЯ" if mode == "pause" else ("ВЫБЕРИ СОХРАНЕНИЕ" if any_saves() else "ВЫБЕРИ СЛОТ")
	if mode == "pause":
		Ui.texts.savesHint.text = "Сохрани игру в любой слот или загрузи другой. Начатое задание не сохраняется — его можно взять снова у маркера."
	elif any_saves():
		Ui.texts.savesHint.text = "Продолжи с сохранения или начни новую игру в пустом слоте. ↑ ↓ — выбор, Enter — играть."
	else:
		Ui.texts.savesHint.text = "Новая игра: выбери слот, в который будет сохраняться прогресс. Игра сохраняется сама после каждой миссии."
	build_slots()
	Ui.show_panel("saves", true)
	Snd.click()

func close_saves():
	if not saves_mode:
		return
	Ui.show_panel("saves", false)
	saves_mode = null
	saves_confirm = null
	if G.game_state == "paused": update_pause_note()

func slot_button(box, label, cls, fn):
	var b := Ui.button(label, cls)
	b.pressed.connect(func(): fn.call(b))
	box.add_child(b)
	return b

func confirm_then(key, b, label, fn):
	if saves_confirm == key:
		saves_confirm = null
		fn.call()
		return
	saves_confirm = key
	b.text = label
	Ui.style_button(b, "warn")
	Snd.error()
	U.later(3000, func():
		if saves_confirm == key:
			saves_confirm = null
			build_slots())

func build_slots():
	for c in Ui.slot_list.get_children():
		Ui.slot_list.remove_child(c)
		c.queue_free()
	_rows.clear()
	for n in range(1, SLOTS + 1):
		var d = read_slot(n)
		var S = Ui.slot_card(n, saves_sel == n - 1, d == null)
		var info: VBoxContainer = S.info
		var tag := ""
		if saves_mode == "pause" and cur_slot == n: tag = "ТЕКУЩИЙ"
		elif saves_mode == "menu" and d and last_slot() == n: tag = "ПОСЛЕДНИЙ"
		var top := HBoxContainer.new()
		if d:
			var sm = slot_summary(d)
			var t := Ui.label(sm.title, 18, Color("#eceff1"), Ui.font_russo, HORIZONTAL_ALIGNMENT_LEFT)
			t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			t.clip_text = true
			t.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			top.add_child(t)
			if tag: top.add_child(_tag(tag))
			info.add_child(top)
			var line := RichTextLabel.new()
			line.bbcode_enabled = true
			line.fit_content = true
			line.scroll_active = false
			line.autowrap_mode = TextServer.AUTOWRAP_OFF
			line.mouse_filter = Control.MOUSE_FILTER_IGNORE
			line.add_theme_font_size_override("normal_font_size", 13)
			line.add_theme_color_override("default_color", Color("#b0bec5"))
			line.text = "[color=#7CFC00][b]%s[/b][/color] • [color=#ffd54f]%s[/color] • в игре %s" % [U.fmt_money(U.gor(d, "money", 0)), sm.rank, fmt_play(d.playTime)]
			info.add_child(line)
			info.add_child(Ui.label(U.cat("перенесено из v0.2 • " if U.g(d, "legacy") else "сохранено ", fmt_date(d.savedAt)), 13, Color("#b0bec5"), null, HORIZONTAL_ALIGNMENT_LEFT))
			var bar := ProgressBar.new()
			bar.show_percentage = false
			bar.custom_minimum_size = Vector2(0, 6)
			bar.max_value = 1.0
			bar.value = sm.prog
			bar.add_theme_stylebox_override("background", Ui.box(Color(1, 1, 1, 0.1), 3))
			bar.add_theme_stylebox_override("fill", Ui.box(Color("#9de629"), 3))
			for st in ["background", "fill"]:
				var sb: StyleBoxFlat = bar.get_theme_stylebox(st)
				sb.content_margin_top = 0; sb.content_margin_bottom = 0; sb.content_margin_left = 0; sb.content_margin_right = 0
			info.add_child(bar)
		else:
			var t := Ui.label("Пустой слот", 18, Color("#eceff1"), Ui.font_russo, HORIZONTAL_ALIGNMENT_LEFT)
			t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			top.add_child(t)
			if tag: top.add_child(_tag(tag))
			info.add_child(top)
			info.add_child(Ui.label("Сохрани сюда текущую игру" if saves_mode == "pause" else "Новая игра с начала истории", 13, Color("#b0bec5"), null, HORIZONTAL_ALIGNMENT_LEFT))
		var box: VBoxContainer = S.btns
		var main_btn = null
		var del_btn = null
		var nn := n
		if saves_mode == "menu":
			if d:
				main_btn = slot_button(box, "ПРОДОЛЖИТЬ", "sMain", func(_b): load_slot(nn))
				del_btn = slot_button(box, "Удалить", "sDel", func(b): confirm_then(U.cat("del", nn), b, "Точно удалить?", func():
					Store.remove_item(slot_key(nn))
					build_slots()
					Hud.toast(U.cat("Слот ", nn, " удалён"))))
			else:
				main_btn = slot_button(box, "НОВАЯ ИГРА", "sMain", func(_b): new_game(nn))
		else:
			var has_d: bool = d != null
			main_btn = slot_button(box, "СОХРАНИТЬ" if cur_slot == n else "СОХРАНИТЬ СЮДА", "sMain", func(b):
				var go := func():
					cur_slot = nn
					if write_slot(nn):
						Snd.chime()
						Hud.toast(U.cat("Игра сохранена в слот ", nn))
					build_slots()
				if has_d and cur_slot != nn: confirm_then(U.cat("save", nn), b, "Перезаписать?", go)
				else: go.call())
			if d and cur_slot != n:
				slot_button(box, "ЗАГРУЗИТЬ", "sAlt", func(_b):
					autosave(true)
					load_slot(nn))
		_rows.append({ "main": main_btn, "del": del_btn })
		var card: PanelContainer = S.card
		card.gui_input.connect(func(e):
			if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
				if saves_sel != nn - 1:
					saves_sel = nn - 1
					build_slots.call_deferred()
					return
				if main_btn: main_btn.pressed.emit())
		Ui.slot_list.add_child(card)

func _tag(t: String) -> Label:
	var l := Ui.label(t, 11, Color("#2a1a00"), Ui.font_k)
	var st := Ui.box(Color("#ffd54f"), 8)
	st.content_margin_left = 9; st.content_margin_right = 9; st.content_margin_top = 2; st.content_margin_bottom = 2
	l.add_theme_stylebox_override("normal", st)
	l.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	return l

func saves_key(k, _e = null):
	if k == "escape":
		close_saves()
		Snd.click()
		return
	if k == "arrowdown" or k == "s":
		saves_sel = (saves_sel + 1) % SLOTS
		build_slots()
		Snd.click()
	if k == "arrowup" or k == "w":
		saves_sel = (saves_sel + SLOTS - 1) % SLOTS
		build_slots()
		Snd.click()
	if k == "enter" and saves_sel < _rows.size() and _rows[saves_sel].main:
		_rows[saves_sel].main.pressed.emit()
	if k == "delete" and saves_mode == "menu" and saves_sel < _rows.size() and _rows[saves_sel].del:
		_rows[saves_sel].del.pressed.emit()

func hide_menus():
	for id in ["menu", "pause", "saves", "end"]: Ui.show_panel(id, false)
	saves_mode = null

func to_main_menu():
	autosave(true)
	hide_menus()
	cur_slot = null
	Flow.init_game()
	G.game_state = "menu"
	Ui.show_panel("menu", true)
	update_menu_note()
	Logo.logo_start = U.now_ms()

func update_menu_note():
	var n = last_slot()
	var d = read_slot(n) if n else null
	Ui.texts.menuNote.text = U.cat("Последнее сохранение: слот ", n, " — ", slot_summary(d).title) if d else ""

func update_pause_note():
	if not cur_slot:
		Ui.texts.pauseNote.text = ""
		return
	var sec = round((U.epoch_ms() - last_save_at) / 1000.0) if last_save_at else null
	Ui.texts.pauseNote.text = U.cat("Слот ", cur_slot, "" if sec == null else U.cat(" • сохранено ", (U.cat(sec, " с") if sec < 60 else U.cat(round(sec / 60.0), " мин")), " назад"))
