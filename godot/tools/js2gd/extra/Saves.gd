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
