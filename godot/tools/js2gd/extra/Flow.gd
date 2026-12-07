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
