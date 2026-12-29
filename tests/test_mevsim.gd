extends RefCounted
# 0.9.7 Mevsimler (studio/tasarim/mevsimler.md)

func test_takvim(t):
	var m = await t.open_game()
	var g = t.gm()
	var s = g.seasons
	t.ok(range(1, 12).map(func(w): return s.now(w)) == ["spring", "spring", "summer", "summer", "autumn", "autumn", "winter", "winter", "spring", "spring", "summer"], "ikişer hafta")
	t.ok(s.mult("game", 1) == 1.0 and s.mult("game", 9) == 0.7 and s.mult("build", 1) == 0.8, "ilk ilkbaharın zor yanı yok")
	var wheat := 0.0
	for w in range(9, 17): wheat += s.mult("wheat", w)
	t.ok(absf(wheat - 7.8) < 0.01, "yılın buğdayı: %s" % wheat)
	for d in [[2, "Haftaya mevsim değişiyor\nYaz: %15 fazla müşteri"], [3, ""], [4, "Haftaya mevsim değişiyor\nSonbahar: buğday"], [5, "Kışa bir hafta kaldı"], [6, "Haftaya mevsim değişiyor\nKış: yahni"], [8, "Haftaya mevsim değişiyor\nİlkbahar: yol ve ev %20 ucuz, av eti"]]:
		g.week = d[0]
		t.ok(s.forecast().begins_with(d[1]) and (d[1] != "" or s.forecast() == ""), "%d: %s" % [d[0], s.forecast()])

func test_etkiler(t):
	var m = await t.open_game()
	var g = t.gm()
	g.reputation = 50
	g.week = 3
	var crowd: float = g.crowd()
	t.ok(absf(crowd - (34 + 22.5) * 1.15) < 0.01, "yazın kalabalık %s" % crowd)
	g.menu = ["beer"]; g.resources["beer"] = 100
	t.ok(absf(g.new_order({"no": -1, "kind": "bar"})["total"] - g.SEATS["bar"]["wait"] * 0.85) < 0.01, "yazın az beklerler")
	t.ok(g.house_cost()["wood"] == 150 and g.road_cost()["stone"] == 20, "yazın tam bedel")
	g.week = 9
	t.ok(g.house_cost() == {"wood": 120, "stone": 48} and g.road_cost()["stone"] == 16, "ilkbaharda ucuz")
	g.week = 7
	t.ok(absf(g.dish_price("stew") / 26.0 - 1.15) < 0.01 and absf(g.dish_price("beer") - 18.0) < 0.01, "kışın sıcak yemek pahalı, bira aynı")
	var got := 0
	for i in 10: got += g.seasons.yield_of("wheat", 3)
	t.ok(got == 18, "kesir kaybolmaz: 30 x 0,6 = %d" % got)
	t.ok(g.seasons.yield_of("wood", 3) == 3, "odun değişmez")
	t.ok(g.rival_target(100) == 47, "kışa girerken karşı hanın hedefi iner: %d" % g.rival_target(100))
	var plain: Dictionary = g.make_feast(3, "wheat", 6)
	for pending in [true, false]:      # teklif hafta sonunda gelecek haftaya, yeniden çekilişte bu haftaya göre çıkar
		g.week = 6 if pending else 7
		g.week_pending = pending
		g.draw_feast_offers()
		var f: Dictionary = g.feast_offers[2]
		t.ok(f["beer"] == roundi(plain["beer"] * 0.6) and f["beer_left"] == f["beer"] and f["goods_left"] == f["goods_total"], "kış şöleni daha az bira ister: %s" % f)
	g.week_pending = false
	g.week = 5
	t.ok(g.rival_target(100) == 100, "sonbaharda yükselmez")

func test_tabela_ve_hava(t):
	var m = await t.open_game()
	var g = t.gm()
	var hud = m.get_node("CanvasLayer").get_children().filter(func(c): return "week_label" in c)[0]
	var sky = m.find_children("*", "Node2D", true, false).filter(func(n): return "parts" in n and "shown" in n)[0]
	for d in [[1, "Hafta 1 · İlkbahar", "spring"], [5, "Hafta 5 · Sonbahar", "autumn"], [7, "Hafta 7 · Kış", "winter"], [3, "Hafta 3 · Yaz", "summer"]]:
		g.week = d[0]
		hud.refresh_hud()
		await t.frames(2)
		t.ok(hud.week_label.text == d[1] and hud.hud.tooltip_text == g.seasons.words(), "%s / %s" % [hud.week_label.text, hud.hud.tooltip_text])
		var up: Array = sky.parts.keys().filter(func(k): return sky.parts[k].emitting)
		t.ok(up == ([d[2]] if d[2] != "summer" else []), "hava %s: %s" % [d[2], up])
	t.ok(hud.hud.size.x <= 431, "tabela genişledi: %s" % hud.hud.size)
	m.inside = true; await t.frames(2)
	t.ok(not sky.is_visible_in_tree(), "içeride hava görünmez")
	m.inside = false; await t.frames(2)
	t.ok(sky.is_visible_in_tree(), "dışarıda görünür")
	g.week = 6; g.week_time = g.WEEK_LENGTH - 0.01
	g.tick_week(0.1)
	await t.frames(3)
	t.ok(m.find_children("*", "Label", true, false).any(func(l): return l.is_visible_in_tree() and l.text.begins_with("Haftaya mevsim değişiyor\nKış")), "özet kışı haber verir")
	t.paused = false
