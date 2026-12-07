## Shop — оружейный магазин: здание на карте и логика покупок.
extends Node

var shop_tab = "all"

func draw_shop_building(b):
	var near = G.game_state == "playing" and G.player and abs(G.player.x - (b.x + b.w / 2.0)) < b.w / 2.0 + 10 and abs(G.player.y - (b.y + b.h / 2.0)) < b.h / 2.0 + 10
	G.ctx.global_alpha = 0.35 if near else 1
	G.ctx.fill_style = "rgba(0,0,0,0.3)"
	G.ctx.fill_rect(b.x + 7, b.y + 9, b.w, b.h)
	G.ctx.fill_style = b.color
	G.ctx.fill_rect(b.x, b.y, b.w, b.h)
	# рифлёная крыша
	G.ctx.fill_style = "rgba(255,255,255,0.04)"
	for x in range(int(b.x + 6), ceili(b.x + b.w - 6), 10):
		G.ctx.fill_rect(x, b.y + 6, 5, b.h - 34)
	G.ctx.fill_style = "rgba(0,0,0,0.25)"
	G.ctx.fill_rect(b.x, b.y + b.h - 8, b.w, 8)
	G.ctx.fill_rect(b.x + b.w - 8, b.y, 8, b.h)
	G.ctx.stroke_style = "#c62828"
	G.ctx.line_width = 3
	G.ctx.stroke_rect(b.x + 3, b.y + 3, b.w - 6, b.h - 6)
	# огромная вывеска-пистолет на крыше
	var cx = b.x + b.w / 2.0
	var cy = b.y + b.h * 0.42
	G.ctx.fill_style = "#111"
	G.ctx.rr(cx - 62, cy - 26, 124, 52, 8)
	G.ctx.fill()
	G.ctx.stroke_style = "#ff5252" if U.jmod(floor(G.time * 2), 2) else "#ff8a80"
	G.ctx.line_width = 2
	G.ctx.stroke()
	Weapons.draw_weapon_icon(G.ctx, "pistol", cx - 58, cy - 24, 70, 34)
	G.ctx.fill_style = "#ff5252"
	G.ctx.font_str = "900 13px Arial Black, Arial"
	G.ctx.text_align = "center"
	G.ctx.text_baseline = "middle"
	G.ctx.fill_text("GUNS", cx + 30, cy - 8)
	G.ctx.fill_text("AMMO", cx + 30, cy + 8)
	# вентиляторы
	G.ctx.fill_style = "#546e7a"
	for vx in [b.x + 20, b.x + b.w - 20]:
		G.ctx.begin_path()
		G.ctx.arc(vx, b.y + 20, 8, 0, TAU)
		G.ctx.fill()
		G.ctx.save()
		G.ctx.translate(vx, b.y + 20)
		G.ctx.rotate(G.time * 6)
		G.ctx.fill_style = "#263238"
		G.ctx.fill_rect(-6, -1.2, 12, 2.4)
		G.ctx.fill_rect(-1.2, -6, 2.4, 12)
		G.ctx.restore()
		G.ctx.fill_style = "#546e7a"
	# козырёк в полоску над входом
	for k in range(8):
		G.ctx.fill_style = "#111" if U.jmod(k, 2) else "#c62828"
		G.ctx.fill_rect(b.doorX - 40 + k * 10, b.y + b.h - 22, 10, 14)
	G.ctx.fill_style = "#ffd54f"
	G.ctx.font_str = "bold 9px Arial"
	G.ctx.fill_text("ОРУЖИЕ", b.doorX, b.y + b.h - 15)
	G.ctx.text_baseline = "alphabetic"
	Render.draw_doors(b, b.y + b.h - 6)
	G.ctx.global_alpha = 1
	# маркер у входа
	if G.game_state == "playing" or G.game_state == "menu":
		var pulse = 0.5 + sin(G.time * 4) * 0.5
		G.ctx.stroke_style = U.cat("rgba(255,82,82,", 0.5 + pulse * 0.5, ")")
		G.ctx.line_width = 2.5
		G.ctx.begin_path()
		G.ctx.arc(b.markX, b.markY, 14 + pulse * 4, 0, TAU)
		G.ctx.stroke()
		G.ctx.fill_style = "rgba(255,82,82,0.18)"
		G.ctx.begin_path()
		G.ctx.arc(b.markX, b.markY, 14, 0, TAU)
		G.ctx.fill()

# ----- оружейный магазин -----
func near_shop():
	return G.shop and G.player.state == "foot" and U.dist2(G.player.x, G.player.y, G.shop.markX, G.shop.markY) < 28 * 28

# open_shop — см. ручную реализацию

# close_shop — см. ручную реализацию

func shop_items():
	var items = Weapons.WEAPONS.filter(func(w): return w.price > 0) + Weapons.GEAR
	return items if shop_tab == "all" else items.filter(func(w): return w.cat == shop_tab)

# build_shop — см. ручную реализацию

# shop_button — см. ручную реализацию

# shop_buy — см. ручную реализацию

# refresh_shop — см. ручную реализацию

# ---------- вручную: замена DOM / браузерных API ----------
var _cards := []

func open_shop():
	if G.wanted > 0:
		Hud.toast("Магазин закрыт: сначала оторвись от полиции!")
		Snd.error()
		return
	G.game_state = "shop"
	Inp.mouse.down = false
	if not shop_tab: shop_tab = "all"
	build_shop()
	Ui.show_panel("shop", true)
	Snd.chime()

func close_shop():
	if G.game_state != "shop":
		return
	Ui.show_panel("shop", false)
	G.game_state = "playing"
	Inp.mouse.down = false
	Snd.door_whoosh()
	Saves.autosave()

func build_shop():
	for b in Ui.shop_tabs.get_children(): b.queue_free()
	for c in Weapons.WEAPON_CATS:
		var b := Ui.button(c.name, "shopTabOn" if c.id == shop_tab else "shopTab")
		var cid: String = c.id
		b.pressed.connect(func():
			shop_tab = cid
			Snd.click()
			build_shop())
		Ui.shop_tabs.add_child(b)
	for d in _cards: d.g.free_all()
	for c in Ui.shop_grid.get_children():
		Ui.shop_grid.remove_child(c)
		c.queue_free()
	_cards.clear()
	for it in shop_items(): _cards.append(Ui.shop_card(it))
	refresh_shop()

func shop_button(parent, label, cls, on_click, disabled = null):
	var b := Ui.button(label, cls)
	b.disabled = not not disabled
	b.pressed.connect(func(): on_click.call(b))
	parent.add_child(b)

func shop_buy(price, apply, btn):
	if G.money < price:
		Snd.error()
		if btn and is_instance_valid(btn):
			Ui.style_button(btn, "shake")
			var x0: float = btn.position.x
			var tw: Tween = btn.create_tween()
			tw.tween_property(btn, "position:x", x0 - 4, 0.075)
			tw.tween_property(btn, "position:x", x0 + 4, 0.15)
			tw.tween_property(btn, "position:x", x0, 0.075)
		Hud.toast(U.cat("Не хватает денег: нужно ", U.fmt_money(price)))
		return
	G.money -= price
	apply.call()
	Snd.coin()
	refresh_shop()

func refresh_shop():
	Ui.texts.shopMoney.text = U.fmt_money(G.money)
	Ui.texts.shopArmor.text = U.cat("Броня ", round(G.player.armor), " • Здоровье ", round(G.player.health))
	for d in _cards:
		var it: Dictionary = d.item
		var btns: Control = d.btns
		for b in btns.get_children():
			btns.remove_child(b)
			b.queue_free()
		var owned: bool = G.player.ammo.has(it.id)
		Ui.style_card(d.card, owned, G.player.weapon == it.id)
		if it.cat == "gear":
			var full: bool = G.player.armor >= 100 if it.id == "armor" else G.player.health >= 100
			shop_button(btns, "Уже полно" if full else U.cat("Купить ", U.fmt_money(it.price)), "buy", func(b): shop_buy(it.price, func():
				if it.id == "armor": G.player.armor = 100
				else: G.player.health = 100
			, b), full)
			continue
		if not owned:
			shop_button(btns, U.cat("Купить ", U.fmt_money(it.price)), "buy", func(b): shop_buy(it.price, func():
				Weapons.give_weapon(it.id, it.startAmmo)
				G.player.weapon = it.id
				G.player.spin = 0
			, b))
		else:
			if it.kind != "melee":
				shop_button(btns, U.cat("+", it.ammoPack, " патр. · ", U.fmt_money(it.ammoPrice)), "ammo", func(b): shop_buy(it.ammoPrice, func(): Weapons.give_weapon(it.id, it.ammoPack), b))
			shop_button(btns, "В руках ✓" if G.player.weapon == it.id else "Взять", "take", func(_b):
				Weapons.select_weapon(it.id)
				refresh_shop()
			, G.player.weapon == it.id)
			if it.kind != "melee":
				var a := Ui.label(U.cat("Патронов: ", G.player.ammo[it.id]), 11, Color("#cfd8dc"), null, HORIZONTAL_ALIGNMENT_LEFT)
				a.custom_minimum_size = Vector2(180, 0)
				btns.add_child(a)
