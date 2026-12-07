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
