## Автотест: запускает игру и прогоняет основные сценарии (ходьба, стрельба, машины, полиция,
## смерть/арест, магазин, все сюжетные миссии, ночь и ливень, пауза и сохранения).
## godot --headless --fixed-fps 30 res://tests/autotest.tscn
extends Node

var main: Node
var t := 0.0
var step := 0
var step_t := 0.0
var log_steps := []

var shots_dir := ""

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="): shots_dir = a.substr(8)
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	Store.remove_item("ddm_slot_1"); Store.remove_item("ddm_slot_2")

func say(s: String) -> void:
	print("[autotest] %6.1fs  %s" % [t, s])

func keys(d: Dictionary) -> void:
	Inp.keys.clear()
	for k in d: Inp.keys[k] = true

func key_ev(kc: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = kc; e.physical_keycode = kc; e.pressed = down
	Input.parse_input_event(e)

func tap(kc: Key) -> void:
	key_ev(kc, true); key_ev(kc, false)

func mouse_move(x: float, y: float) -> void:
	var e := InputEventMouseMotion.new()
	e.position = Vector2(x, y); e.global_position = e.position
	Input.parse_input_event(e)

func mouse_btn(b: MouseButton, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = b; e.pressed = down
	e.position = Vector2(Inp.mouse.x, Inp.mouse.y); e.global_position = e.position
	Input.parse_input_event(e)

func near_car(parked := true):
	var best = null
	var bd := 1e9
	for c in G.cars:
		if c.wrecked or (parked and c.driver): continue
		var d := U.hyp(c.x - G.player.x, c.y - G.player.y)
		if d < bd: bd = d; best = c
	return best

var STEPS := [
	[2.0, "меню", func(): pass],
	[0.5, "новая игра в слоте 1", func(): Saves.new_game(1)],
	# ---- настоящие события ввода (как от игрока): мышь, колесо, клавиатура ----
	[0.5, "ввод: мышь двигается", func():
		for i in 20: mouse_move(300 + i * 30, 200 + i * 10)],
	[0.5, "ввод: ЛКМ зажата (огонь)", func(): mouse_btn(MOUSE_BUTTON_LEFT, true)],
	[0.5, "ввод: ЛКМ отпущена", func(): mouse_btn(MOUSE_BUTTON_LEFT, false)],
	[0.3, "ввод: колесо", func():
		mouse_btn(MOUSE_BUTTON_WHEEL_DOWN, true); mouse_btn(MOUSE_BUTTON_WHEEL_UP, true)],
	[0.3, "ввод: ПКМ", func(): mouse_btn(MOUSE_BUTTON_RIGHT, true); mouse_btn(MOUSE_BUTTON_RIGHT, false)],
	[1.0, "ввод: W+Shift зажаты", func(): key_ev(KEY_W, true); key_ev(KEY_SHIFT, true)],
	[0.3, "ввод: отпустить", func(): key_ev(KEY_W, false); key_ev(KEY_SHIFT, false)],
	[0.5, "ввод: 1–5, Q, Tab, G, F, J, Y, N, M", func():
		for k in [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_Q, KEY_TAB, KEY_G, KEY_F, KEY_J, KEY_Y, KEY_N, KEY_M, KEY_M]: tap(k)],
	[0.5, "ввод: стрелки", func():
		for k in [KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT]: tap(k)],
	[0.5, "ввод: P — пауза", func(): tap(KEY_P)],
	[0.5, "ввод: Esc — продолжить", func(): tap(KEY_ESCAPE)],
	[2.0, "ввод: E — сесть в машину", func():
		var c = near_car(false)
		G.player.x = c.x + 30; G.player.y = c.y + 30; tap(KEY_E)],
	[1.5, "ввод: W + Space в машине", func(): key_ev(KEY_W, true); key_ev(KEY_SPACE, true); mouse_btn(MOUSE_BUTTON_LEFT, true)],
	[2.0, "ввод: E — выйти", func():
		key_ev(KEY_W, false); key_ev(KEY_SPACE, false); mouse_btn(MOUSE_BUTTON_LEFT, false); tap(KEY_E)],
	[0.5, "ввод: Esc → пауза, кнопка «Сохранения»", func(): tap(KEY_ESCAPE); Saves.open_saves("pause")],
	[0.5, "ввод: стрелки и Esc в меню слотов", func(): tap(KEY_DOWN); tap(KEY_UP); tap(KEY_ESCAPE)],
	[0.5, "ввод: Esc — из паузы", func(): tap(KEY_ESCAPE); keys({})],
	[3.0, "ходьба + бег", func(): keys({"w": true, "shift": true})],
	[2.0, "стрельба из пистолета", func():
		Weapons.give_weapon("pistol", 60); Weapons.select_weapon("pistol"); keys({"d": true}); Inp.mouse.down = true],
	[2.0, "огнемёт и гранаты", func():
		Weapons.give_weapon("flamer", 200); Weapons.select_weapon("flamer")],
	[2.0, "РПГ", func():
		Weapons.give_weapon("rpg", 5); Weapons.select_weapon("rpg")],
	[2.0, "миниган", func():
		Weapons.give_weapon("minigun", 500); Weapons.select_weapon("minigun")],
	[1.5, "кулаки", func():
		Inp.mouse.down = false; Weapons.select_weapon("fists"); keys({" ": true})],
	[3.0, "сесть в машину", func():
		keys({}); var c = near_car(false)
		G.player.x = c.x + 30; G.player.y = c.y + 30; Player.try_enter_exit()],
	[5.0, "езда", func(): keys({"w": true})],
	[2.0, "ручник + поворот", func(): keys({"w": true, " ": true, "a": true})],
	[2.0, "выход", func(): keys({}); Player.try_enter_exit()],
	[12.0, "розыск 4 звезды", func():
		G.wanted = 4; Weapons.give_weapon("uzi", 300); Weapons.select_weapon("uzi"); Inp.mouse.down = true],
	[16.0, "смерть (WASTED)", func():
		Inp.mouse.down = false; G.player.health = 0; Damage.hurt_player(999) if Damage.has_method("hurt_player") else Death.start_death("wasted")],
	[16.0, "арест (BUSTED)", func(): G.wanted = 2; Death.start_death("busted")],
	[1.0, "магазин", func():
		G.wanted = 0; G.money = 50000; G.game_state = "playing"; Shop.open_shop()],
	[0.5, "купить", func():
		Shop.shop_buy(500, func(): Weapons.give_weapon("ak", 90), null); Shop.close_shop()],
	[6.0, "ночь и ливень", func():
		World.clock_min = 23 * 60; World.weather.kind = "storm"; World.weather.target = 1; World.weather.rainK = 1],
	[8.0, "миссия 1", func(): Story.story.ch = 0; Story.start_mission(U.assign({"story": true}, Story.STORY[0]))],
	[8.0, "миссия 2", func(): _next_mission(1)],
	[10.0, "миссия 3 (гонка)", func(): _next_mission(2)],
	[8.0, "миссия 4", func(): _next_mission(3)],
	[8.0, "миссия 5", func(): _next_mission(4)],
	[10.0, "миссия 6 (банк)", func(): _next_mission(5)],
	[8.0, "пройти миссию → карточка", func():
		if Story.mission: Story.complete_mission(Story.mission, null)],
	[1.0, "пауза", func(): G.game_state = "playing"; Flow.toggle_pause()],
	[1.0, "сохранения", func(): Saves.open_saves("pause")],
	[1.0, "сохранить в слот 2", func(): Saves.saves_key("arrowdown"); Saves.saves_key("enter")],
	[1.0, "главное меню", func(): Saves.close_saves(); Saves.to_main_menu()],
	[1.0, "меню сохранений", func(): Saves.open_saves("menu")],
	[3.0, "загрузить слот 1", func(): Saves.load_slot(1)],
	[1.0, "конец", func(): pass],
]

func _next_mission(i: int) -> void:
	if Story.mission: Story.fail_mission(Story.mission, "тест")
	G.game_state = "playing"; G.wanted = 0
	Story.story.ch = i
	Story.start_mission(U.assign({"story": true}, Story.STORY[i]))

func _process(dt: float) -> void:
	t += dt
	step_t -= dt
	if step_t > 0: return
	if step >= STEPS.size():
		say("ГОТОВО: ошибок выполнения не найдено (если выше нет SCRIPT ERROR)")
		get_tree().quit(0)
		return
	if shots_dir != "" and step > 0:
		var img := get_viewport().get_texture().get_image()
		img.save_png("%s/%02d.png" % [shots_dir, step])
	var s: Array = STEPS[step]
	say("%s  [state=%s hp=%s $%s wanted=%s cars=%d peds=%d]" % [s[1], G.game_state, G.player.health if G.player else "-", G.money, G.wanted, G.cars.size(), G.peds.size()])
	(s[2] as Callable).call()
	step_t = s[0]
	step += 1
