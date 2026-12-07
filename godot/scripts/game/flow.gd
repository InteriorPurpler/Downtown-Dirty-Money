## Flow — состояние игры: старт, рестарт, пауза, инициализация мира.
extends Node

# «Играть» в главном меню всегда открывает меню сохранений: новый игрок выбирает слот, вернувшийся — продолжает
func start_game():
	Snd.init()
	if G.game_state == "menu":
		Saves.open_saves("menu")

# restart — см. ручную реализацию

# toggle_pause — см. ручную реализацию

func init_game():
	G.player = Ent.make_player()
	City.gen_world()
	G.money = 0
	G.wanted = 0
	G.crime_cd = 0
	G.decay_t = 0
	G.busted_meter = 0
	G.cop_spawn_t = 0
	G.combo = { "count": 0, "timer": 0, "mult": 1 }
	G.play_time = 0
	G.milestones_hit = {}
	Gangs.init_turf()
	Story.init_missions()
	G.stats = { "earned": 0, "carsDestroyed": 0, "pedsHit": 0, "propsDestroyed": 0, "deaths": 0, "arrests": 0 }
	Police.roadblock_cd = 6
	G.death = null
	G.respawn = null
	G.time_scale = 1
	G.cam.x = G.player.x - G.view_w / 2.0
	G.cam.y = G.player.y - G.view_h / 2.0
	G.cam.shake = 0
	G.cam.zoom = Cam.cam_base_zoom()
	G.cam.rot = 0
	Snd.muffle(0)

# ---------- вручную: замена DOM / браузерных API ----------
func restart():
	Ui.show_panel('end', false)
	if Saves.cur_slot and Saves.read_slot(Saves.cur_slot):
		Saves.load_slot(Saves.cur_slot)
		return
	init_game()
	G.game_state = 'playing'
	G.hint_t = 14
	Snd.init()
	Snd.click()

func toggle_pause():
	if G.game_state == 'playing':
		G.game_state = 'paused'
		Inp.mouse.down = false
		Saves.update_pause_note()
		Ui.show_panel('pause', true)
		Snd.click()
	elif G.game_state == 'paused':
		Saves.close_saves()
		G.game_state = 'playing'
		Ui.show_panel('pause', false)
		Snd.click()
