extends RefCounted
# 0.9.8 Mevsim olayları (studio/tasarim/mevsimler.md)

func at(t, week: int, extra := {}) -> Node:
	var m = await t.open_game()
	var g = t.gm()
	m.world_map.process_mode = Node.PROCESS_MODE_DISABLED
	g.order_cooldown = 1000.0
	g.orders = []
	g.week = week
	g.week_time = g.happenings.ARRIVE + 0.1
	g.resources.merge({"gold": 5000, "wood": 1000, "stone": 1000, "wheat": 1000, "beer": 200}.merged(extra, true), true)
	await t.frames(3)
	return m

func test_takvim(t):
	var m = await at(t, 2)
	var g = t.gm()
	var h = g.happenings
	t.ok(not h.here() and range(1, 17).filter(h.is_week) == [4, 6, 8, 10, 12, 14, 16], "ilk ilkbaharda yok")
	g.week = 8; g.week_time = h.ARRIVE - 0.5
	t.ok(not h.here(), "sabah erken gelmez")
	g.week_time = h.LEAVE + 0.1
	t.ok(not h.here(), "öğleden sonra gider")
	g.goal_index = g.GOALS.size()
	for w in range(3, 14):
		g.week = w; g.week_pending = true
		g.start_next_week("fame"); g.skip_feast()
		t.ok(not (g.quest_due and h.is_week()), "%d. haftada kapıda iki iş yok" % g.week)
		if g.quest_due: g.draw_quests()
		t.ok(not h.is_week(g.quest_next), "sıradaki görev haftası %d" % g.quest_next)
	t.paused = false

func test_secenekler(t):
	for d in [[10, "a", {"wood": -60}, 1, 0], [10, "b", {}, 0, 0], [4, "a", {"beer": -20}, 0, 0], [4, "b", {"gold": -300}, 0, 3],
			[6, "a", {"wheat": -60}, 0, 2], [6, "b", {}, 0, 0], [8, "a", {"beer": -15}, 1, 0], [8, "b", {}, 0, 0]]:
		var m = await at(t, d[0])
		var g = t.gm()
		var h = g.happenings
		var ad := "%s %s" % [g.seasons.now(), d[1]]
		var was: Dictionary = g.resources.duplicate()
		var rep: int = g.reputation
		t.ok(h.choose(d[1]), ad + " seçildi: " + h.why(d[1]))
		for k in was: t.ok(g.resources[k] - was[k] == d[2].get(k, 0), "%s %s: %d" % [ad, k, g.resources[k] - was[k]])
		t.ok(g.favors == d[3] and g.reputation - rep == d[4], "%s hatır %d itibar %d" % [ad, g.favors, g.reputation - rep])
		t.ok(not h.here() and not h.choose("a") and not h.choose("b"), ad + ": ikinci seçim yok")

func test_etkiler(t):
	var m = await at(t, 10)
	var g = t.gm()
	var h = g.happenings
	h.choose("b")
	t.ok(h.harvest("wood") == 1.2 and h.harvest("wheat") == 1.0 and g.seasons.yield_of("stone", 10) == 12, "kervancılar odun ve taş toplar")
	g.week = 11
	t.ok(h.harvest("wood") == 1.0, "yalnız o hafta")
	m = await at(t, 6)
	h.choose("b")
	t.ok(h.harvest("wood") == 0.9, "izinde az")
	g.week = 7
	t.ok(h.harvest("wood") == 1.3 and h.now_words() != "", "sonra çok")
	m = await at(t, 4)
	var day: float = g.crowd_gap()
	g.week_time = 120.0
	var gap: float = g.crowd_gap()
	g.week_time = 20.0
	h.choose("a")
	t.ok(g.crowd_gap() == day, "gündüz aynı")
	g.week_time = 120.0
	t.ok(is_equal_approx(g.crowd_gap(), gap / 2.0), "akşam iki kat")
	m = await at(t, 8)
	var free: int = g.free_seats().size()
	var pay: int = h.rooms_pay()
	h.choose("b")
	t.ok(h.keeps_table() and h.due == pay and pay == 80, "yolcular kalıyor: %d" % h.due)
	g.eating = []
	for s in g.free_seats().slice(0, free - 1): g.eating.append({"table": s["no"], "kind": "bar", "round": 9, "left": 99.0})
	t.ok(g.free_seats().is_empty(), "bir masa dolu")
	g.eating = []
	m.save_now()
	t.change_scene_to_file("res://Scenes/UI/main.tscn")
	await t.frames(6)
	t.ok(h.keeps_table() and h.due == pay and not h.here(), "kayıttan")
	g.week_time = 149.9; g.tick_week(1.0)
	var gold: int = g.resources["gold"]
	g.start_next_week("fame"); g.skip_feast()
	t.ok(g.resources["gold"] - gold == pay and h.due == 0 and not h.keeps_table(), "sabah öderler: %d" % (g.resources["gold"] - gold))
	t.paused = false

func test_kart(t):
	for w in [4, 6, 8, 10]:
		var m = await at(t, w, {"beer": 0, "wood": 0, "wheat": 0})
		var g = t.gm()
		var p = m.event_panel
		t.ok(p.btn.visible and m.guests.caller != null and p.btn.text.ends_with("kapıda"), "kapıda: " + p.btn.text)
		for size in [Vector2i(1920, 1080), Vector2i(1280, 720)]:
			t.root.size = size
			m.fit_ui()
			p.toggle()
			await t.frames(3)
			var r: Rect2 = p.get_global_rect()
			t.ok(p.visible and p.get_viewport().get_visible_rect().encloses(r), "%d %s kart sığar: %s" % [w, size, r])
			for l in p.find_children("*", "Label", true, false) + p.find_children("*", "Button", true, false):
				if l.is_visible_in_tree(): t.ok(r.encloses(l.get_global_rect()), "taşıyor: " + l.text)
			p.toggle()
		t.root.size = Vector2i(1920, 1080)
		m.fit_ui()
		p.toggle()
		p.picks["a"]["btn"].pressed.emit()
		t.ok(p.visible and g.happenings.week == 0, "malı yetmeyen seçemez: " + p.picks["a"]["state"].text)
		m.village_board.toggle()
		t.ok(not p.visible, "köy tahtası kartı kapatır")
		m.village_board.toggle(); p.toggle()
		g.resources.merge({"beer": 500, "wood": 500, "wheat": 500, "gold": 5000}, true)
		p.picks["b"]["btn"].pressed.emit()
		await t.frames(2)
		t.ok(not p.visible and not p.btn.visible and m.guests.caller == null and g.happenings.week == w, "seçince gider")

# Tüccar da kapıdayken siparişler işçi düğmesine değmez
func test_dugmeler_sigar(t):
	var m = await at(t, 4)
	var g = t.gm()
	g.goal_index = g.GOALS.size(); m.win_seen = true
	g.week_time = 60.0
	for i in 8: g.orders.append({"item": "beer", "qty": 2, "reward": 98, "left": 150.0, "total": 150.0, "table": i, "kind": "bar", "round": 1})
	g.orders_changed.emit()
	for size in [Vector2i(1920, 1080), Vector2i(1280, 720)]:
		t.root.size = size
		m.fit_ui()
		m.update_goal_ui()
		await t.create_timer(0.6).timeout
		t.ok(m.trader_panel.btn.visible and m.event_panel.btn.visible, "ikisi de kapıda")
		var bottom := 0.0
		for c in m.orders_panel.find_children("*", "Control", true, false):
			if c.is_visible_in_tree(): bottom = maxf(bottom, c.get_global_rect().end.y)
		t.ok(bottom < 822, "%s siparişler %d'e iniyor" % [size, bottom])
	t.root.size = Vector2i(1920, 1080)

# Kart açıkken zaman durur, dışına basınca kapanıp yürür
func test_kart_zamani_durdurur(t):
	var m = await t.open_game()
	var g = t.gm()
	t.paused = false
	g.week = g.TRADER_WEEK
	g.week_time = g.TRADER_TIME[0] + 5.0
	m.trader_panel.toggle()
	await t.frames(3)
	t.ok(m.trader_panel.visible and t.paused, "tüccar kartı zamanı durdurur")
	var at: float = g.week_time
	await t.frames(10)
	t.ok(g.week_time == at, "tüccar beklerken gitmez")
	var b: Button = m.trader_panel.rows["wood"]["one"]
	var hit := [0]
	b.pressed.connect(func(): hit[0] += 1)
	await tap(t, b.get_global_rect().get_center())
	t.ok(hit[0] == 1 and m.trader_panel.visible, "karartma kartın düğmesini yutmaz")
	await tap(t, Vector2(960, 1050))
	t.ok(not m.trader_panel.visible and not t.paused, "dışına basınca kapanır, zaman yürür")

func tap(t, p: Vector2):
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT; e.pressed = down
		e.position = p; e.global_position = p
		t.root.push_input(e, true)
		await t.frames(2)
