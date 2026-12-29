extends RefCounted
# Misafir hikâyeleri: bölümler, elden verme, kalıcı kazançlar, kayıt (stories.gd)
const Gorevler = preload("res://tests/test_gorevler.gd")
const Lines = preload("res://Scripts/Managers/guest_lines.gd")

func begin(g, by: String, chapter: int):
	g.stories.state[by]["done"] = chapter
	g.stories.accept("s_%s_%d" % [by, chapter])

func test_teklif(t):
	var G = Gorevler.new()
	var m = await G.quiet(t)
	var g = t.gm()
	var s = g.stories
	g.quests_done = {}
	t.ok(s.next_teller() == "", "önce bir işi tutmalı")
	g.quests_done = {"cook": 1}
	t.ok(s.next_teller() == "promise", "başka işi de sayılır")
	G.arrive(g)
	t.ok(g.quest_offers[0]["id"] == "s_promise_0" and g.quest_offers.size() == 3 and g.quest_offers[1]["id"] == "rival", "tek hikâye, öbürleri iş")
	var old := str(g.quest_offers)
	m = await G.reopen(t)
	t.ok(str(g.quest_offers) == old, "teklif kayıttan aynı")
	m.guests.quest_ui.open()
	await t.frames(3)
	m.guests.quest_ui.close()
	m.guests.quest_ui.accepted.emit(0, 0)
	t.ok(g.quest.is_empty() and s.active() == ["promise"] and g.quest_offers.is_empty() and not s.ready("promise"), "haftalık iş yeri boş kalır")
	t.ok(m.guests.speech_ui.line.text in Lines.task("s_promise_0")["accept"], "kabul sözü")
	g.draw_quests()
	t.ok(g.quest_offers.all(func(o): return not o["id"].begins_with("s_")) and g.accept_quest(0) and s.active() == ["promise"], "hikâyeyle birlikte haftalık iş")
	for by in Lines.STORIES:
		t.ok(Lines.STORIES[by]["chapters"].size() == s.CHAPTERS, by)
		for c in Lines.STORIES[by]["chapters"]:
			for k in c:
				for l in c[k]: t.ok(l.length() <= (140 if k == "offer" else 60), "uzun %d: %s" % [l.length(), l])

func test_nazmi(t):
	var G = Gorevler.new()
	var m = await G.quiet(t)
	var g = t.gm()
	var s = g.stories
	begin(g, "promise", 0)
	s.on_dish("beer", 50); s.on_dish("stew", 30); s.on_dish("grill", 7)
	t.ok(s.have("promise") == 15 and s.need("promise") == 16, "ayrı yemek sayılır %d" % s.have("promise"))
	m = await G.reopen(t)
	t.ok(s.have("promise") == 15, "kayıttan")
	s.on_dish("grill", 1); s.tick()
	t.ok(s.state["promise"]["done"] == 1 and s.active().is_empty() and s.ready("promise"), "bölüm biter, sıradaki hazır")
	begin(g, "promise", 1)
	G.serve(g, 3); G.miss(g)
	s.week_end(); s.tick()
	t.ok(s.active() == ["promise"], "kızan varsa olmaz")
	g.reset_week_stats()
	G.serve(g, 3); s.week_end(); s.tick()
	t.ok(s.state["promise"]["done"] == 2, "sakin hafta")
	begin(g, "promise", 2)
	g.orders = []; g.eating = []
	var seats: int = 1 + g.interior.order_tables().size()
	for i in seats - 1: g.orders.append({"item": "beer", "qty": 1, "reward": 1, "left": 50.0, "total": 50.0, "table": g.free_seats()[0]["no"]})
	t.ok(g.free_seats().is_empty(), "bir masa ayrılı")
	s.week_end(); s.tick()
	t.ok(s.active() == ["promise"], "bir hafta yetmez")
	s.week_end(); s.tick()
	t.ok(s.finished("promise") and g.free_seats().size() == 1, "masa geri açılır")
	t.ok(m.guests.speech_ui.is_talking(), "bölüm sözü")
	# haftada bir, akşam, iki kat
	g.menu = ["beer"]; g.resources["beer"] = 99; g.orders = []
	g.week_time = 10.0
	t.ok(not g.new_order({"no": 1, "kind": "hot"}).has("vip"), "gündüz gelmez")
	g.week_time = g.WEEK_LENGTH * 0.8
	var o = g.new_order({"no": 1, "kind": "hot"})
	t.ok(o.has("vip") and not g.new_order({"no": 1, "kind": "hot"}).has("vip"), "akşam bir kez")
	g.orders = [o]
	m = await G.reopen(t)
	t.ok(g.orders[0].get("vip", false) and not s.vip_comes(), "kayıttan")
	g.interior.begin()
	t.ok(g.interior.store.get("sapka_nazmi", 0) == 1, "şapka depoda")
	g.interior.commit()

func test_kadir(t):
	var G = Gorevler.new()
	var m = await G.quiet(t)
	var g = t.gm()
	var s = g.stories
	begin(g, "rival", 0)
	await t.frames(3)
	var at: Vector2i = s.camp()
	t.ok(at != Vector2i.MAX and at in m.fog_layer.get_used_cells() and "kamp" in m.hint_text(at, null), "kamp %s" % at)
	m = await G.reopen(t)
	t.ok(s.camp() == at, "kamp kayıttan")
	g.resources["gold"] = 99999
	m.try_unlock(at); s.tick()
	t.ok(s.state["rival"]["done"] == 1, "bulundu")
	begin(g, "rival", 0)
	s.state["rival"]["cell"] = []; s.set_camp([]); s.tick()
	t.ok(s.state["rival"]["done"] == 1, "sis kalmadıysa takılmaz")
	g.beers_last_week = 100
	begin(g, "rival", 1)
	t.ok(s.state["rival"]["goal"] == 90, "hedef")
	for w in [[95, 1], [80, 0], [90, 1], [91, 2]]:
		g.week_stats["beers_start"] = g.stats["beers_sold"] - w[0]
		s.week_end()
		t.ok(s.have("rival") == w[1], "üst üste: %s" % [w])
	s.tick()
	begin(g, "rival", 2)
	g.orders = []; g.resources["beer"] = 50
	var crew: int = m.workers_of("garson").size()
	t.ok(s.pay("rival") and g.resources["beer"] == 0 and s.have("rival") == 50 and not s.pay("rival"), "azar azar")
	m = await G.reopen(t)
	g.resources["beer"] = 100
	t.ok(s.pay("rival") and g.resources["beer"] == 30, "fazlası alınmaz")
	s.tick()
	t.ok(m.workers_of("garson").size() == crew + 1 and s.finished("rival"), "bedava garson")
	m = await G.reopen(t)
	t.ok(m.workers_of("garson").size() == crew + 1, "garson kayıttan, ikincisi gelmez")
	g.quest_shown = {"rival": "rival"}; g.made_last = {}
	g.draw_quests()
	t.ok(g.quest_offers.map(func(o): return o["id"]) == ["promise", "dice"], "karşı han kapandı")
	await t.frames(2)
	m.guests.quest_ui.open(); await t.frames(2)
	t.ok(m.guests.waiting.size() == 2 and m.guests.quest_ui.is_open(), "iki kişilik kart")
	m.guests.quest_ui.close()
	g.made_last = {"wood": 500, "stone": 500}
	for i in 2:
		g.draw_quests()
		t.ok(g.quest_offers[1]["id"] == "caravan", "Kadir yalnız kervan getirir")

func test_riza(t):
	var G = Gorevler.new()
	var m = await G.quiet(t)
	var g = t.gm()
	var s = g.stories
	begin(g, "dice", 0)
	m.attach_token(m.get_node("WorldMap/Tree"), 8)
	m.attach_token(m.get_node("WorldMap/WheatFarm"), 8)
	t.ok(s.have("dice") == 2, "iki tür")
	begin(g, "dice", 1)
	for i in 8: g.zar_sonucu_islesin(8)
	t.ok(s.have("dice") == 15, "iki jeton sekizer kez")
	g.reset_week_stats()
	t.ok(s.have("dice") == 0, "hafta başında sıfır")
	begin(g, "dice", 2)
	g.resources["stone"] = 299; g.resources["wood"] = 500
	t.ok(not s.pay("dice"), "taş yetmez")
	g.resources["stone"] = 300
	t.ok(s.pay("dice") and g.resources["stone"] == 0 and g.resources["wood"] == 300, "onarım")
	s.tick()
	t.ok(s.can_call() and not s.call_number(13) and s.call_number(12) and not s.call_number(12), "haftada bir")
	g.quest = {"id": "dice", "reward": 3, "need": 3, "number": 12, "hits": 0, "orders": 0, "failed": 0, "beers": 0}
	m = await G.reopen(t)
	var tower = m.get_node("WorldMap/DiceTower")
	for i in s.CALLS:
		tower.zar_at()
		t.ok(g.last_roll == 12, "seçilen sayı")
	t.ok(g.quest["hits"] == 0 and s.take_call() == 0, "Zarın Sözü'ne sayılmaz, sonra kule kendi atar")
	g.quest = {}
	g.week += 1
	t.ok(s.can_call(), "haftaya yine")

func test_sigar(t):
	for size in [Vector2i(1920, 1080), Vector2i(1280, 720)]:
		t.root.size = size
		var m = await Gorevler.new().quiet(t)
		var g = t.gm()
		begin(g, "promise", 1); begin(g, "rival", 2); begin(g, "dice", 2)
		g.stories.state["dice"].merge({"done": 3, "on": false}, true); m.dice_board.toggle()
		await t.frames(20)
		var b: Control = m.dice_board
		t.ok(b.cols[8]["call"].visible and Rect2(Vector2.ZERO, b.get_viewport_rect().size).encloses(b.get_global_rect()), "%s tablo %s" % [size, b.get_global_rect()])
		m.dice_board.toggle(); begin(g, "dice", 2)
		await t.frames(30)
		var ui = m.orders_panel.get_children().filter(func(c): return c.get_script() != null and "shown" in c and "box" in c)[0]
		t.ok(ui.visible and ui.box.get_children().filter(func(c): return c.visible).size() == 3, "üç satır %s" % ui.shown)
	t.root.size = Vector2i(1920, 1080)
