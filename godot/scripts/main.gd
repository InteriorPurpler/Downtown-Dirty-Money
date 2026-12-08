## Главная сцена: холсты (экран, земля города, следы шин), запуск игры и кадр.
## Порт раздела «ИНИЦИАЛИЗАЦИЯ» index.html.
extends Node2D

func _ready() -> void:
	get_window().title = "Downtown: Dirty Money " + G.VERSION
	_resize()
	get_viewport().size_changed.connect(_resize)
	G.ctx = C2D.new(get_canvas_item())
	G.ground = C2D.new(RID(), true)
	G.skids = C2D.new(RID(), true)
	_resize()
	Inp.mouse.x = G.view_w / 2; Inp.mouse.y = G.view_h / 2
	Saves.migrate_legacy()
	Flow.init_game()
	G.game_state = 'menu'
	Saves.update_menu_note()
	Logo.logo_start = U.now_ms()

func _resize() -> void:
	var s := get_viewport().get_visible_rect().size
	G.view_w = s.x; G.view_h = s.y
	G.dpr = 1.0
	if G.ctx: G.ctx.cull = Rect2(Vector2.ZERO, s)   # экранный слой: штрихи за краем экрана не строятся

func _process(dt: float) -> void:
	G.ctx.clear_frame()
	Loop.loop(dt)
	C2D.flush_all()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and G.player:
		Saves.autosave(true)
