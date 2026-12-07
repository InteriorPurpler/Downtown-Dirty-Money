## Phone — телефон и диалоги.
extends Node

# ---------- телефон и диалоги ----------
func start_dialog(lines, on_done = null):
	Story.dialog = { "lines": lines, "i": 0, "t": 0, "onDone": on_done }
	G.game_state = "dialog"
	Inp.mouse.down = false

func advance_dialog():
	if not Story.dialog:
		return
	var L = Story.dialog.lines[Story.dialog.i]
	if Story.dialog.t * 45 < len(L[1]):
		Story.dialog.t = 99
		return  # сначала дописываем текст
	Story.dialog.i += 1
	Story.dialog.t = 0
	Snd.click()
	if Story.dialog.i >= len(Story.dialog.lines):
		var f = Story.dialog.onDone
		Story.dialog = null
		G.game_state = "playing"
		if f:
			f.call()

func phone_ring(from = null):
	if U.g(Story.phone, "ring") or Story.mission:
		return
	var id = from if from else (U.choice(["vinnie", "rico", "rosa"]) if Story.story.ch >= 4 else U.choice(["vinnie", "rico"]) if Story.story.ch >= 3 else "vinnie")
	var job = U.choice(U.at(Story.SIDE_JOBS, id).filter(func(j): return j.type != "turf" or Story.story.ch >= 4))
	Story.phone.ring = { "from": id, "job": job, "t": 14 }
	Snd.phone()

func answer_phone(yes):
	var R = Story.phone.ring
	if not R:
		return
	Story.phone.ring = null
	Story.phone.cd = U.rand(60, 110)
	if not yes:
		Snd.click()
		Hud.toast("Звонок сброшен")
		return
	var C = U.at(Story.CONTACTS, R.from)
	var pitch = U.at({ "steal": "Есть заказ на тачку. Пригони — заплачу хорошо.", "deliver": "Нужно быстро перевезти пакет. Справишься?", "race": "Ребята собираются на заезд. Ставки высокие — подъезжай.", "turf": "Чужая бригада опять лезет на нашу землю. Разберись." }, R.job.type)
	start_dialog([[R.from, pitch]], func(): return Story.start_mission({ "giver": R.from, "type": R.job.type, "title": R.job.title, "side": true }))
	null

func update_phone(dt):
	if U.g(Story.phone, "ring"):
		Story.phone.ring.t -= dt
		if floor(Story.phone.ring.t * 1.25) != floor((Story.phone.ring.t + dt) * 1.25):
			Snd.phone()
		if Story.phone.ring.t <= 0:
			Story.phone.ring = null
			Story.phone.cd = U.rand(50, 90)
		return
	if Story.mission or G.wanted > 0 or Story.story.ch < 1:
		return
	Story.phone.cd -= dt
	if Story.phone.cd <= 0:
		phone_ring()

