extends RefCounted
# Misafirlerin geliş aralığı, yeni işler (Damak Tadı, Gece Kervanı, Mola Haftası) ve zar tablosu
const Gorevler = preload("res://tests/test_gorevler.gd")
const Lines = preload("res://Scripts/Managers/guest_lines.gd")

func ready_for_tasks(g):
	g.menu = ["beer", "stew"]
	g.made_last = {"wood": 500, "stone": 300}
	g.resources["wood"] = 900; g.resources["stone"] = 100
	g.quest_shown = {"promise": "promise", "rival": "rival", "dice": "dice"}

func test_aralik(t):
	var G = Gorevler.new()
	var m = await G.quiet(t)
	var g = t.gm()
	G.arrive(g)
	t.ok(g.quest_offers.size() == 3 and g.quest_next == 7, "5. haftada gelir, sıradaki 7")
	g.week_time = g.QUEST_LEAVE - 0.2
	g.tick_week(0.1)
	t.ok(g.quest_offers.size() == 3, "saati dolmadan gitmez")
	g.tick_week(0.2)
	t.ok(g.quest_offers.is_empty() and g.quest.is_empty() and m.guests.waiting.is_empty(), "öğleden sonra gider")
	m = await G.reopen(t)
	g.goal_index = g.GOALS.size()
	for w in [[6, false], [7, true]]:
		g.start_next_week("gift"); g.skip_feast(); t.paused = false
		t.ok(g.week == w[0] and g.quest_due == w[1], "%d. hafta gelir mi: %s" % [g.week, g.quest_due])
		g.week_time = 14.9; g.tick_week(0.2)
		t.ok(g.quest_offers.is_empty() != w[1], "kapı")

func test_isler_degisir(t):
	var G = Gorevler.new()
	var m = await G.quiet(t)
	var g = t.gm()
	ready_for_tasks(g)
	G.arrive(g)
	var ids: Array = g.quest_offers.map(func(o): return o["id"])
	t.ok(ids[0] == "cook" and ids[1] == "caravan" and ids[2] == "fallow", "yeni işler %s" % [ids])
	t.ok(m.guests.waiting.keys() == ["promise", "rival", "dice"], "aynı üç kişi")
	t.ok(g.quest_offers[1]["choices"].map(func(c): return c["value"]) == [120, 240, 330], "kervan %s" % [g.quest_offers[1]["choices"]])
	var old = str(g.quest_offers)
	m = await G.reopen(t)
	t.ok(str(g.quest_offers) == old, "teklifler kayıttan aynı")
	m.guests.quest_ui.open()
	await t.frames(3)
	t.ok(m.guests.quest_ui.is_open(), "kart")
	m.guests.quest_ui.close()
	g.draw_quests()
	t.ok(g.quest_offers.map(func(o): return o["id"]) == ["promise", "rival", "dice"], "sonra yine öbürleri")
	g.menu = ["beer"]; g.made_last = {}
	g.draw_quests()
	t.ok(g.quest_offers.map(func(o): return o["id"]) == ["promise", "rival", "dice"], "şartı olmayan iş gelmez")
	for id in Lines.TASKS:
		for k in ["offer", "accept", "win", "fail"]:
			for l in Lines.TASKS[id][k]: t.ok(l.length() <= (140 if k == "offer" else 60), "uzun %d: %s" % [l.length(), l])

func test_sonuclar(t):
	var G = Gorevler.new()
	for d in [["cook", true], ["cook", false], ["caravan", true], ["caravan", false], ["fallow", true]]:
		var m = await G.quiet(t)
		var g = t.gm()
		var ad: String = "%s %s" % d
		ready_for_tasks(g)
		G.arrive(g)
		var i: int = ["cook", "caravan", "fallow"].find(d[0])
		var goal: int = g.quest_offers[i]["target"]
		t.ok(g.accept_quest(i, 240 if d[0] == "caravan" else 0), ad + ": kabul")
		match d[0]:
			"cook":
				g.resources["game"] = 100; g.resources["wheat"] = 100
				g.orders = [{"item": "stew", "qty": goal - (0 if d[1] else 1), "reward": 1, "left": 50.0, "total": 100.0}, {"item": "beer", "qty": 1, "reward": 1, "left": 50.0, "total": 100.0}]
				g.resources["beer"] = 9
				g.fulfill_order(1); g.fulfill_order(0)
			"caravan":
				g.add_resource("stone", 250)
				if not d[1]: g.spend({"stone": 200})
			"fallow":
				t.ok(g.on_break("stone") and not g.on_break("wood") and g.quest_have() == 0, ad + ": taşçılar durur")
		m = await G.reopen(t)
		t.ok(g.quest["id"] == d[0] and m.guests.quest_ui.tracker.visible, ad + ": kayıttan %s" % g.quest)
		var stone: int = g.resources["stone"]
		await G.end_week(t)
		t.ok(g.quest_last["ok"] == d[1] and g.favors == ({"cook": 1, "caravan": 2, "fallow": 2}[d[0]] if d[1] else 0), "%s: %s hatır %d" % [ad, g.quest_last, g.favors])
		t.ok(stone - g.resources["stone"] == (240 if d[0] == "caravan" and d[1] else 0), ad + ": mal %d" % (stone - g.resources["stone"]))
		t.ok(not g.on_break("stone"), ad + ": mola biter")
		g.start_next_week("gift"); g.skip_feast()
		await t.frames(2)
		t.ok(m.guests.speech_ui.is_talking(), ad + ": sonuç sözü")
		t.paused = false

func test_mola_isci(t):
	var m = await Gorevler.new().quiet(t)
	var g = t.gm()
	var w = m.manual_worker
	w.assigned_job = "stone"
	t.ok(not w.bosta(), "çalışır")
	g.quest = {"id": "fallow", "item": "stone", "reward": 2, "need": 6, "number": 0, "hits": 0, "orders": 0, "failed": 0, "beers": 0}
	t.ok(w.bosta(), "dinlenir")
	g.quest = {}
	t.ok(not w.bosta(), "yine çalışır")

func test_zar_tablosu(t):
	for size in [Vector2i(1920, 1080), Vector2i(1280, 720)]:
		t.root.size = size
		var m = await Gorevler.new().quiet(t)
		var g = t.gm()
		var b = m.dice_board
		b.toggle()
		await t.frames(4)
		t.ok(b.visible and "Henüz jetonun yok" in b.note.text, "jetonsuz")
		t.ok("zar tablosu" in m.hint_text(m.tower_cell(), null), "kule ipucu")
		m.attach_token(m.get_node("WorldMap/Tree"), 8)
		var had: int = g.resources["wood"]
		g.zar_sonucu_islesin(8)
		t.ok(g.week_stats["tokens"] == g.TOKEN_BONUS and g.resources["wood"] == had + g.TOKEN_BONUS, "sayaç")
		await t.frames(3)
		# 36 atışın 5'i, atış arası roll_time
		t.ok(is_equal_approx(b.weekly()["wood"], 5.0 / 36.0 * g.TOKEN_BONUS * g.WEEK_LENGTH / m.roll_time()), "haftalık %s" % b.weekly())
		t.ok("Son atış: 8" in b.note.text and "odun" in b.note.text, b.note.text)
		t.ok(Rect2(Vector2.ZERO, b.get_viewport_rect().size).encloses(b.get_global_rect()), "%s sığar %s" % [size, b.get_global_rect()])
		m.menu_board.visible = true
		b.toggle(); b.toggle()
		t.ok(not m.menu_board.visible and b.visible, "tek tahta")
		b.toggle()
	t.root.size = Vector2i(1920, 1080)
