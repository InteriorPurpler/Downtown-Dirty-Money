## Crates — ящики с оружием на улицах.
extends Node

# ----- ящики с оружием на улицах -----
func drop_crate(x, y, id, amount, life):
	G.crates.append({ "x": x, "y": y, "id": id, "amount": amount, "t": U.rand(0, TAU), "life": life if life else 0 })

func spawn_crate(anywhere):
	var pt = City.random_sidewalk_point(G.WORLD / 2.0, G.WORLD / 2.0, 0, 3000) if anywhere else City.random_sidewalk_point(G.player.x, G.player.y, 500, 1100)
	if Phys.point_in_building(pt.x, pt.y):
		return
	var id = U.choice(Weapons.CRATE_POOL)
	var w = U.at(Weapons.WEAPON_BY_ID, id)
	drop_crate(pt.x, pt.y, id, 0 if w.kind == "melee" else ceil(U.gor(w, "ammoPack", 10) * U.rand(0.6, 1.1)), 0)

func update_crates(dt):
	G.crate_t -= dt
	if G.crate_t <= 0:
		G.crate_t = 8
		if len(G.crates.filter(func(c): return not U.g(c, "life"))) < 12:
			spawn_crate(false)
	for i in range(len(G.crates) - 1, -1, -1):
		var c = G.crates[i]
		c.t += dt * 3
		if U.g(c, "life"):
			c.life -= dt
			if c.life <= 0:
				G.crates.remove_at(i)
				continue
		if G.player.state != "foot" or U.dist2(c.x, c.y, G.player.x, G.player.y) > 22 * 22:
			continue
		var w = U.at(Weapons.WEAPON_BY_ID, c.id)
		var is_new = Weapons.give_weapon(c.id, c.amount)
		if is_new:
			Hud.toast(U.cat("Новое оружие: ", w.name, "!"))
			if Weapons.weapon_def().id == "fists" or Weapons.weapon_def().kind == "melee":
				Weapons.select_weapon(c.id)
		Fx.add_floater(c.x, c.y - 12, w.name if w.kind == "melee" else w.name if is_new else U.cat("+", c.amount, " ", w.name), "#ffd54f")
		Snd.coin()
		Snd.click()
		G.crates.remove_at(i)

func draw_crates():
	for c in G.crates:
		if not Cam.on_screen(c.x, c.y, 60): continue
		if U.g(c, "life") and c.life < 3 and U.jmod(floor(c.life * 6), 2):
			continue
		var bob = sin(c.t) * 1.5
		G.ctx.fill_style = U.cat("rgba(255,200,60,", 0.18 + sin(c.t * 1.3) * 0.08, ")")
		G.ctx.begin_path()
		G.ctx.arc(c.x, c.y, 17, 0, TAU)
		G.ctx.fill()
		G.ctx.fill_style = "rgba(0,0,0,0.25)"
		G.ctx.begin_path()
		G.ctx.ellipse(c.x + 2, c.y + 4, 10, 5, 0, 0, TAU)
		G.ctx.fill()
		G.ctx.save()
		G.ctx.translate(c.x, c.y + bob)
		G.ctx.fill_style = "#8d6e63"
		G.ctx.rr(-9, -7, 18, 14, 2)
		G.ctx.fill()
		G.ctx.stroke_style = "#5d4037"
		G.ctx.line_width = 1.2
		G.ctx.stroke_rect(-8, -6, 16, 12)
		G.ctx.begin_path()
		G.ctx.move_to(-8, -6)
		G.ctx.line_to(8, 6)
		G.ctx.move_to(8, -6)
		G.ctx.line_to(-8, 6)
		G.ctx.stroke()
		G.ctx.fill_style = "rgba(15,15,20,0.75)"
		G.ctx.rr(-14, -24, 28, 13, 3)
		G.ctx.fill()
		Weapons.draw_weapon_icon(G.ctx, c.id, -13, -23.5, 26, 12)
		G.ctx.restore()

