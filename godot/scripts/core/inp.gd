## Inp — ввод: клавиатура, мышь, сенсорные кнопки (порт раздела «ВВОД» и обработчиков событий холста).
## Клавиши хранятся так же, как в браузере: по имени `e.key.toLowerCase()` ('w', 'arrowup', ' ', 'shift', 'escape' …).
## Буквы берутся по физическому положению клавиши, поэтому управление работает и в русской раскладке.
extends Node

var keys := {}
var mouse := { "x": 0.0, "y": 0.0, "down": false }
var is_touch := false
var touch_move := { "active": false, "id": -1, "ox": 0.0, "oy": 0.0, "x": 0.0, "y": 0.0 }
var touch_btn := { "enter": false, "brake": false, "fire": false }

func key(k: String) -> bool:
	return keys.get(k, false)

static func key_name(e: InputEventKey) -> String:
	var kc := e.physical_keycode if e.physical_keycode != KEY_NONE else e.keycode
	match kc:
		KEY_UP: return 'arrowup'
		KEY_DOWN: return 'arrowdown'
		KEY_LEFT: return 'arrowleft'
		KEY_RIGHT: return 'arrowright'
		KEY_SPACE: return ' '
		KEY_SHIFT: return 'shift'
		KEY_CTRL: return 'control'
		KEY_ALT: return 'alt'
		KEY_ENTER, KEY_KP_ENTER: return 'enter'
		KEY_ESCAPE: return 'escape'
		KEY_TAB: return 'tab'
		KEY_BACKSPACE: return 'backspace'
		KEY_DELETE: return 'delete'
	if kc >= KEY_A and kc <= KEY_Z: return char(kc).to_lower()
	if kc >= KEY_0 and kc <= KEY_9: return char(kc)
	if kc >= KEY_KP_0 and kc <= KEY_KP_9: return str(kc - KEY_KP_0)
	return OS.get_keycode_string(kc).to_lower()

func move_input() -> Dictionary:
	var x := 0.0
	var y := 0.0
	if key('a') or key('arrowleft'): x -= 1
	if key('d') or key('arrowright'): x += 1
	if key('w') or key('arrowup'): y -= 1
	if key('s') or key('arrowdown'): y += 1
	if touch_move.active:
		var dx: float = touch_move.x - touch_move.ox
		var dy: float = touch_move.y - touch_move.oy
		var m := U.hyp(dx, dy)
		if m > 8:
			x = dx / maxf(m, 40); y = dy / maxf(m, 40)
	var l := U.hyp(x, y)
	if l > 1:
		x /= l; y /= l
	return { "x": x, "y": y }

func _input(e: InputEvent) -> void:
	if e is InputEventKey:
		var k := key_name(e)
		if not e.pressed:
			keys[k] = false
			return
		keys[k] = true
		_keydown(k, e.echo)
		if k == 'tab' or k == ' ' or k.begins_with('arrow'): get_viewport().set_input_as_handled()
	elif e is InputEventMouseMotion:
		mouse.x = e.position.x; mouse.y = e.position.y
	elif e is InputEventMouseButton and not e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		mouse.down = false

## нажатия по игровому полю (не по кнопкам интерфейса)
func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP or e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			if G.game_state == 'playing': Weapons.cycle_weapon(1 if e.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1)
			return
		Snd.init()
		if G.game_state == 'dialog':
			Phone.advance_dialog(); return
		if e.button_index == MOUSE_BUTTON_RIGHT:
			if G.game_state == 'playing': Weapons.detonate_c4()
			return
		if e.button_index == MOUSE_BUTTON_LEFT: mouse.down = true

func _keydown(k: String, rep: bool) -> void:
	Snd.init()
	if k == 'm':
		Snd.muted = not Snd.muted; Hud.toast('Звук выключен' if Snd.muted else 'Звук включён')
	if Saves.saves_mode:
		Saves.saves_key(k); return
	if k == 'enter' and Story.pass_card and G.game_state == 'playing' and not rep:
		Story.pass_card.t = maxf(Story.pass_card.t, Story.pass_card.dur - 0.45); return
	if G.game_state == 'shop':
		if k == 'escape' or (k == 'e' and not rep): Shop.close_shop()
		return
	if G.game_state == 'dialog':
		if k in ['enter', ' ', 'e', 'escape'] and not rep: Phone.advance_dialog()
		return
	if k == 'p' or k == 'escape': Flow.toggle_pause()
	if G.game_state == 'playing' and G.player:
		if k.length() == 1 and k >= '1' and k <= '5': Weapons.slot_weapon(int(k) - 1)
		if k == 'q': Weapons.cycle_weapon(-1)
		if k == 'tab': Weapons.cycle_weapon(1)
		if k == 'g': Weapons.detonate_c4()
		if k == 'y' and Story.phone.ring: Phone.answer_phone(true)
		if k == 'n' and Story.phone.ring: Phone.answer_phone(false)
		if k == 'j' and not rep: Story.request_job()
	if k == 'r' and (G.game_state == 'wasted' or G.game_state == 'busted'): Flow.restart()
	if k == 'enter' and G.game_state == 'menu' and not rep: Flow.start_game()
	if k == 'enter' and (G.game_state == 'wasted' or G.game_state == 'busted'): Flow.restart()
	if k == 'e' and not rep: Player.try_enter_exit()

## потеря фокуса окна — отпускаем все клавиши и тихо сохраняемся (как pagehide / visibilitychange)
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		keys.clear(); mouse.down = false
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if G.player: Saves.autosave(true)
