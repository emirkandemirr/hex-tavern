extends RefCounted
# Şölen Defteri: ekonomi.md (c) kabul ölçütleri 1-8

func quiet(t) -> Node:
	var m = await t.open_game()
	m.world_map.process_mode = Node.PROCESS_MODE_DISABLED
	t.gm().order_cooldown = 1000.0
	return m

func reopen(t) -> Node:
	t.current_scene.save_now()
	var g = t.gm()
	# bellekteki durumu boz: her şey dosyadan gelmeli
	g.load_feast({}); g.week_pending = false; g.perk_offer = []
	t.paused = false
	t.change_scene_to_file("res://Scenes/UI/main.tscn")
	await t.frames(6)
	t.current_scene.world_map.process_mode = Node.PROCESS_MODE_DISABLED
	return t.current_scene

func start(g, m_stars := 1, goods := "wood"):
	g.feast = {}
	g.feast_offers = [g.make_feast(m_stars, goods, 6)]
	g.resources["gold"] = 9000
	g.accept_feast(0)

func test_maliyet_tablosu(t):
	var g = t.gm()
	g.reset_game()
	var table = {0: [[900, 25, 50], [1800, 50, 100], [2700, 75, 150]], 5: [[1450, 35, 70], [2900, 70, 140], [4300, 105, 210]],
		10: [[2000, 45, 90], [3950, 90, 180], [5950, 135, 270]], 15: [[2500, 55, 110], [5050, 110, 220], [7550, 165, 330]]}
	for s in table:
		g.feast_stars = s
		for i in 3:
			var f = g.make_feast(i + 1, "wheat", 5)
			t.ok([f["gold"], f["beer"], f["goods_total"]] == table[s][i], "S=%d %d yıldız: %s" % [s, i + 1, f])
			t.ok(g.make_feast(i + 1, "stone", 5)["goods_total"] == roundi(table[s][i][2] * 0.7), "taş çarpanı")
	g.feast_stars = 40
	t.ok(g.make_feast(1, "wood", 5)["gold"] == table[15][0][0], "15 yıldızdan sonra bedel sabit")

func test_kabul_ve_ver(t):
	await quiet(t)
	var g = t.gm()
	g.feast_offers = [g.make_feast(1, "wood", 6), g.make_feast(2, "stone", 8)]
	g.resources["gold"] = 899
	t.ok(not g.can_accept_feast(0) and not g.accept_feast(0) and g.resources["gold"] == 899 and g.feast.is_empty() and g.feast_offers.size() == 2, "parasız kabul")
	t.ok(not g.accept_feast(-1) and not g.accept_feast(5), "olmayan davet")
	g.resources["gold"] = 1000
	t.ok(g.accept_feast(0) and not g.accept_feast(0) and g.resources["gold"] == 100, "altın bir kez düşmeli")
	t.ok(g.feast["hold"] and g.feast_offers.is_empty() and not g.week_flow_pending(), "kabul sonrası durum")
	g.resources.merge({"wood": 20, "beer": 500, "stone": 70}, true)
	t.ok(g.give_feast("goods") == 0 and g.resources["wood"] == 20, "depodaki eski mal sayılmaz")
	g.week_stats["wood"] = 20
	t.ok(g.give_feast("goods") == 20 and g.resources["wood"] == 0 and g.feast["goods_left"] == 30, "eldeki kadar ver")
	t.ok(g.give_feast("goods") == 0 and g.resources["wood"] == 0, "boş elle verilmez")
	t.ok(g.give_feast("beer") == 25 and g.resources["beer"] == 475 and g.give_feast("beer") == 0, "eksik kadar ver")
	t.ok(g.give_feast("gold") == 0 and g.resources["stone"] == 70, "yanlış tür")
	g.feast = {}
	g.feast_offers = [g.make_feast(1, "wood", 6)]
	g.skip_feast()
	t.ok(g.feast.is_empty() and g.feast_offers.is_empty() and g.give_feast("beer") == 0, "şölensiz hafta")

func test_ugurlu_sayi(t):
	await quiet(t)
	var g = t.gm()
	start(g)
	g.zar_sonucu_islesin(5)
	t.ok(g.feast["goods_left"] == 50, "başka sayı etkisiz")
	g.zar_sonucu_islesin(6)
	t.ok(g.feast["goods_left"] == 47 and g.feast["beer_left"] == 25, "uğurlu sayı yalnız malı 3 azaltmalı")
	g.medals = ["lucky"]
	g.zar_sonucu_islesin(6)
	t.ok(g.feast["goods_left"] == 42, "Uğurlu El 5 azaltmalı")
	g.feast["goods_left"] = 2
	g.zar_sonucu_islesin(6)
	g.zar_sonucu_islesin(6)
	t.ok(g.feast["goods_left"] == 0 and g.feast["beer_left"] == 25, "0'ın altına inmemeli")

func test_bira_ayirma(t):
	await quiet(t)
	var g = t.gm()
	g.orders = []
	var goal: int = g.beer_goal()
	start(g)
	g.resources["beer"] = 25
	t.ok(g.portions("beer") == 0 and g.new_order({"no": -1, "kind": "bar"}).is_empty(), "ayrılan birayı masa isteyemez")
	t.ok(g.beer_goal() == goal + 25, "taverna şölen için fazla biriktirir")
	g.resources["beer"] = 27
	t.ok(g.new_order({"no": -1, "kind": "bar"})["qty"] == 2, "fazlasını ister")
	g.set_feast_hold(false)
	t.ok(g.portions("beer") == 27 and g.beer_goal() == goal + 25, "ayırma kapalıyken hepsi masaya")

func test_nisan_etkileri(t):
	var m = await quiet(t)
	var g = t.gm()
	m.attach_token(m.get_node("WorldMap/WheatFarm"), 8)
	m.attach_token(m.get_node("WorldMap/StoneMine"), 5)
	g.perk = "bounty"
	g.resources.merge({"wheat": 0, "stone": 0}, true)
	g.zar_sonucu_islesin(7)
	t.ok(g.resources["wheat"] == 0, "nişansız 7 etkisiz")
	g.medals = ["seven", "loyal", "safety"]
	g.zar_sonucu_islesin(7)
	t.ok(g.resources["wheat"] == 1 and g.resources["stone"] == 1, "Yedi Nişanı her jetondan +1")
	g.perk = ""
	g.resources["beer"] = 20
	t.ok(g.new_order({"no": -1, "kind": "bar"})["total"] == g.SEATS["bar"]["wait"] * 1.25, "Sadık Dostlar")
	start(g)
	var gold = g.resources["gold"]
	g.resolve_feast()
	t.ok(g.resources["gold"] == gold + 450, "Cömert Sofra altının yarısını vermeli")

# Hafta sonu akışının her adımında kapat-aç: ödül, ceza ve seçenekler değişmemeli
func test_akis_kapat_ac(t):
	for ok in [true, false]:
		var m = await quiet(t)
		var g = t.gm()
		g.week = 3; g.reputation = 5; g.feast_stars = 2
		start(g, 3)
		g.feast["beer_left"] = 0; g.feast["goods_left"] = 0 if ok else 1
		var beer = g.feast["beer"]; var gold = g.feast["gold"]
		m = await reopen(t)
		t.ok(g.feast.get("stars", 0) == 3 and g.feast["beer"] == beer and g.feast["gold"] == gold and g.feast["goods_left"] == (0 if ok else 1), "süren şölen kaydı %s" % g.feast)
		g.week_time = g.WEEK_LENGTH - 0.001
		await t.frames(3)
		var stars = 5 if ok else 2
		var rep = 8 if ok else 4
		var medal = g.medal_offer.duplicate()
		for i in 3:
			t.ok(g.feast_stars == stars and g.reputation == rep and g.feast.is_empty() and g.feasts_done + g.feasts_failed == 1, "özet %d: yıldız %d itibar %d" % [i, g.feast_stars, g.reputation])
			t.ok(g.feast_last == {"ok": ok, "stars": 3} and g.week_pending and g.week_flow_pending(), "özet %d sonucu %s" % [i, g.feast_last])
			t.ok(g.medal_offer == medal and medal.size() == (2 if ok else 0), "nişan önerisi %s" % [g.medal_offer])
			m = await reopen(t)
		if ok:
			g.pick_medal(medal[0])
			g.pick_medal(medal[0])
			m = await reopen(t)
			t.ok(g.medals == [medal[0]] and g.medal_offer.is_empty() and g.week_pending, "nişan bir kez alınmalı")
		g.start_next_week("fame")
		var offers = g.feast_offers.duplicate(true)
		t.ok(offers.size() == 3 and offers.map(func(o): return o["stars"]) == [1, 2, 3] and g.feast_last.is_empty(), "davetler")
		m = await reopen(t)
		t.ok(g.feast_offers == offers and g.week == 4 and not g.week_pending and g.week_flow_pending(), "davetler yeniden çekilmemeli")
		g.skip_feast()
		m = await reopen(t)
		t.ok(not g.week_flow_pending() and g.feast_stars == stars, "seçimden sonra oyun sürer")
		t.paused = false

func test_ilk_davet_haftasi(t):
	await quiet(t)
	var g = t.gm()
	g.start_next_week("fame")
	t.ok(g.week == 2 and g.feast_offers.is_empty(), "1. haftanın sonunda davet yok")
	g.start_next_week("fame")
	t.ok(g.feast_offers.size() == 3, "2. haftanın sonunda davet var")

func test_nisanlar_ve_efsane(t):
	var m = await quiet(t)
	var g = t.gm()
	var legend = [0]
	var on = func(): legend[0] += 1
	g.legend_reached.connect(on)
	g.goal_index = g.GOALS.size()
	for i in 7:
		start(g, 3)
		g.feast["beer_left"] = 0; g.feast["goods_left"] = 0
		g.resolve_feast()
		if not g.medal_offer.is_empty():
			t.ok(g.medal_offer.size() == 2 and not g.medal_offer.any(func(id): return id in g.medals), "öneri sahip olunanı içermemeli")
			g.pick_medal(g.medal_offer[0])
		if i == 1: t.ok(g.feast_stars == 6 and m.goal_label.text == g.PATH[0]["text"], "şölen sürerken hedef köye bakar: " + m.goal_label.text)
	var uniq = {}
	for id in g.medals: uniq[id] = true
	t.ok(g.medals.size() == 3 and uniq.size() == 3, "nişanlar %s" % [g.medals])
	t.ok(legend[0] == 1 and g.legend_shown and g.feast_stars == 21, "efsane bir kez: %d" % legend[0])
	m = await reopen(t)
	start(g, 1)
	g.feast["beer_left"] = 0; g.feast["goods_left"] = 0
	g.resolve_feast()
	t.ok(legend[0] == 1 and g.medal_offer.is_empty(), "kapat-aç sonrası da bir kez")
	g.legend_reached.disconnect(on)

func test_eski_kayit(t):
	var m = await preload("res://tests/test_eski_kayit.gd").new().load_fixture(t, "save_yerlesim1.json")
	var g = t.gm()
	t.ok(g.feast.is_empty() and g.feast_offers.is_empty() and g.feast_stars == 0 and g.medals.is_empty() and not g.legend_shown, "varsayılanlar")
	t.ok(g.resources["gold"] == 900 and g.week == 2 and g.goal_index == 5 and m.placed_buildings.size() == 2, "eski durum aynı")
	t.ok(not g.week_flow_pending(), "bekleyen seçim olmamalı")

# Ekranların gerçek düğmeleriyle bütün hafta sonu; her ekranda kapat-aç
func test_dugmelerle_hafta_sonu(t):
	await quiet(t)
	var g = t.gm()
	g.week = 5; g.feast_stars = 12; g.medals = ["seven", "loyal"]
	start(g, 3, "stone")
	g.resources.merge({"beer": 500, "stone": 500}, true)
	g.week_stats["stone"] = 500
	g.feast_changed.emit()
	await t.frames(2)
	await t.click("Ver ")
	await t.click("Ver ")
	t.ok(g.feast["beer_left"] == 0 and g.feast["goods_left"] == 0, "paneldeki Ver düğmeleri %s" % g.feast)
	g.week_time = g.WEEK_LENGTH - 0.001
	await t.frames(3)
	t.ok(t.paused and g.feast_stars == 15 and g.legend_shown, "hafta sonu")
	await reopen(t)
	t.ok(t.paused, "özette kapat-aç duraklı kalmalı")
	await t.click("Devam")
	await t.click("Oynamaya devam et")
	t.ok(t.paused and g.medal_offer.size() == 2, "nişan ekranı")
	await t.click(g.MEDALS[g.medal_offer[0]]["name"])
	t.ok(g.medals.size() == 3 and t.paused and g.week_pending, "nişan alındı")
	await t.click(g.PERKS[g.perk_offer[0]]["name"])
	t.ok(t.paused and g.week == 6 and g.feast_offers.size() == 3, "davet ekranı, oyun duraklı")
	g.resources["gold"] = 3000      # S=15: yalnız 1 yıldızlı (2500) alınabilir
	await reopen(t)
	t.ok(t.paused and g.week == 6 and g.feast_offers.size() == 3, "davette kapat-aç duraklı kalmalı")
	t.ok(t.buttons("Daveti kabul et").size() == 1, "yalnız parası yeten davet basılabilir")
	await t.click("Daveti kabul et")
	t.ok(not t.paused and g.feast["stars"] == 1 and g.resources["gold"] == 500, "kabul sonrası oyun sürer")
	t.ok(t.current_scene.get_node("CanvasLayer/Feast").visible, "şölen paneli görünmeli")
	g.feast = {}; g.feast_changed.emit()
	t.ok(not t.current_scene.get_node("CanvasLayer/Feast").visible, "şölen yokken panel gizli")

# 0.9.11 Hanın gücüne denk hedefler (studio/tasarim/buyuk_isler.md A)
func test_guce_denk(t):
	await quiet(t)
	var g = t.gm()
	g.feast_stars = 8
	g.form = [{"week": 7, "beers": 200, "served": 400, "wood": 1000, "stone": 800, "wheat": 1500}, {"week": 8, "beers": 20, "served": 30, "wood": 10, "stone": 10, "wheat": 10}]
	g.week = 5
	g.draw_feast_offers()
	t.ok(g.feast_offers[2]["beer"] == g.make_feast(3, "wood", 5)["beer"], "ilk yıl eski sayılar")
	g.week = 13      # sonbahar
	for i in 6:
		g.draw_feast_offers()
		var f = g.feast_offers[2]
		t.ok(f["beer"] == 200 and f["beer_left"] == 200 and f["goods_total"] == {"wood": 1200, "stone": 960, "wheat": 600}[f["goods"]] and f["goods_left"] == f["goods_total"], "en iyi hafta, son hafta değil: %s" % f)
	t.ok(g.task_terms("rival")["target"] == 200 and g.task_terms("rival")["last"] == 200, "Kadir en iyi haftaya bakar")
	g.menu = ["beer", "stew"]
	t.ok(g.task_terms("cook")["target"] == 100, "Damak Tadı servisin dörtte biri: %s" % g.task_terms("cook"))
	g.week = 15      # kış: 7. haftanın kışına eşit
	g.form = [{"week": 13, "beers": 200, "served": 400, "wood": 1000, "stone": 800, "wheat": 1500}]
	t.ok(absf(g.strength("beers", 15) - 200 * 0.6 / 1.3) < 0.1 and g.strength("wood", 15) == 1000.0, "kışın bira ve buğday az istenir")
	g.form = []
	g.draw_feast_offers()
	t.ok(g.feast_offers[0]["goods_total"] > 0, "geçmiş yoksa eski sayılar")
	for w in 5:
		g.week = 20 + w; g.week_stats["wood"] = 100 * w
		g.keep_week()
	t.ok(g.form.size() == 3 and g.form[-1]["wood"] == 400, "üç hafta tutulur")
	await reopen(t)
	t.ok(g.form.size() == 3 and g.form[0]["week"] == 22 and g.form[-1]["wood"] == 400, "kayıttan")
	g.form_from_save({"beers_last_week": 176, "made_last": {"wood": 1623}})
	t.ok(g.form.size() == 1 and g.form[0]["beers"] == 176 and g.form[0]["wood"] == 1623, "eski kayıt geçen haftayla başlar")
	g.skip_feast()

func test_bu_haftanin_mali(t):
	await quiet(t)
	var g = t.gm()
	start(g)
	g.resources.merge({"wood": 900, "beer": 0}, true)
	g.week_stats["wood"] = 30
	t.ok(g.feast_room("goods") == 30 and g.give_feast("goods") == 30 and g.feast_room("goods") == 0, "yalnız toplanan kadar, bir kez")
	g.add_resource("wood", 12)
	t.ok(g.feast_room("goods") == 12, "yeni gelen eklenir")
	await reopen(t)
	t.ok(g.feast["given"] == 30 and g.feast["fresh"] and g.feast_room("goods") == 12, "kayıttan")
	g.week_stats["wood"] = 50; g.resources["beer"] = 25
	g.resolve_feast()
	t.ok(g.feast_last["ok"] and g.resources["beer"] == 0, "hafta sonunda kendiliğinden verilir")
	start(g)
	g.set_feast_hold(false)
	g.week_stats["wood"] = 500; g.resources["beer"] = 25
	g.resolve_feast()
	t.ok(not g.feast_last["ok"] and g.resources["beer"] == 25, "ayırma kapalıysa verilmez")
	var old = g.feast_from_save({"goods": "wood", "stars": 1, "beer_left": 5, "goods_left": 40, "gold": 900, "lucky": 6})
	g.feast = old; g.week_stats["wood"] = 0; g.resources["wood"] = 100
	t.ok(g.give_feast("goods") == 40, "süren eski şölen eski kuralla biter")
	g.feast = g.make_feast(3, "wood", 6); g.feast["goods_total"] = 1200; g.feast["goods_left"] = 1200; g.medals = []
	g.zar_sonucu_islesin(6)
	t.ok(g.feast["goods_left"] == 1152, "uğurlu sayı büyük şölende de işe yarar")
	g.feast = {}
