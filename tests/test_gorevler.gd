extends RefCounted
# Misafir görevleri, dilim A: kazanma, kaçırma, kayıttan dönme (gorevler.md kabul ölçütleri), hatır, sözler
const Solen = preload("res://tests/test_solen.gd")
const Lines = preload("res://Scripts/Managers/guest_lines.gd")
const IDS := ["promise", "rival", "dice"]

func quiet(t) -> Node:
	return await Solen.new().quiet(t)

# Her şey dosyadan gelmeli: bellekteki görev durumu bozulur
func reopen(t) -> Node:
	t.current_scene.save_now()
	var g = t.gm()
	g.load_quests({}); g.load_feast({}); g.week_pending = false; g.perk_offer = []
	t.paused = false
	t.change_scene_to_file("res://Scenes/UI/main.tscn")
	await t.frames(6)
	t.current_scene.world_map.process_mode = Node.PROCESS_MODE_DISABLED
	return t.current_scene

func arrive(g, last := 100):
	g.week = 5
	g.tavern_level = 2
	g.beers_last_week = last
	g.week_time = 14.0
	g.quest_due = true
	g.tick_week(0.5)
	assert(g.quest_offers.is_empty())
	g.tick_week(0.6)

func end_week(t):
	t.gm().week_time = t.gm().WEEK_LENGTH - 0.001
	await t.frames(3)

func serve(g, n: int):
	for i in n:
		g.orders = [{"item": "wood", "qty": 1, "reward": 1, "left": 50.0, "total": 100.0}]
		g.resources["wood"] = 5
		g.fulfill_order(0)
	g.order_cooldown = 1000.0

func miss(g):
	g.orders = [{"item": "wood", "qty": 1, "reward": 1, "left": 0.01, "total": 100.0}]
	g.tick_orders(0.1)
	g.order_cooldown = 1000.0

func test_gelis(t):
	var m = await quiet(t)
	var g = t.gm()
	for d in [[1, false, false], [2, false, false], [3, false, false], [4, false, true], [1, true, true]]:      # 4. hafta mevsim olayının
		g.week = d[0]; g.goal_index = g.GOALS.size() if d[1] else 0
		g.start_next_week("fame")
		t.ok(g.quest_due == d[2] and g.quest_offers.is_empty(), "%d. haftadan sonra, hedefler %s: %s" % [d[0], d[1], g.quest_due])
		g.skip_feast()
	t.paused = false
	arrive(g)
	t.ok(g.quest_offers.map(func(o): return o["id"]) == IDS and not t.paused, "üç misafir, oyun durmadan")
	t.ok(m.guests.waiting.size() == 3 and m.get_node("WorldMap/Tavern").guests_alive == 0, "kapıda üç kişi, müşteri sayımına girmez")
	t.ok("en az 100 bira" in g.quest_offers[1]["condition"] and "haftan:\u00a0100" in g.quest_offers[1]["condition"], g.quest_offers[1]["condition"])
	m = await reopen(t)
	t.ok(g.quest_offers.size() == 3 and m.guests.waiting.size() == 3 and not g.quest_due, "teklifler kayıttan")
	var quotes = g.quest_offers.map(func(o): return o["quote"])
	m = await reopen(t)
	t.ok(g.quest_offers.map(func(o): return o["quote"]) == quotes and "en az 100 bira" in g.quest_offers[1]["condition"], "yenisi çekilmemeli")
	# hiç tıklamayan bir şey kaybetmez
	var rep = g.reputation
	await end_week(t)
	t.ok(g.quest_offers.is_empty() and g.quest_last.is_empty() and g.favors == 0 and g.reputation == rep and g.quest_penalty_week == 0, "seçmeyene ceza yok")
	t.ok(m.guests.waiting.is_empty(), "misafirler gitmeli")
	t.paused = false

func test_kabul(t):
	await quiet(t)
	var g = t.gm()
	arrive(g)
	t.ok(not g.accept_quest(-1) and not g.accept_quest(3) and not g.accept_quest(2) and not g.accept_quest(2, 7) and g.quest.is_empty(), "geçersiz kabul")
	t.ok(g.accept_quest(2, 12) and g.quest["reward"] == 3 and g.quest_offers.is_empty() and not g.accept_quest(0), "aynı anda bir görev")

# Her görev: tutar / tutmaz, yolda ve özette kapat-aç; sonuç bir kez işlenir
func test_kazan_kacir(t):
	for id in IDS:
		for ok in [true, false]:
			var m = await quiet(t)
			var g = t.gm()
			var ad = "%s %s" % [id, "tutar" if ok else "kaçar"]
			arrive(g)
			g.accept_quest(IDS.find(id), 10 if id == "dice" else 0)
			match id:
				"promise": serve(g, 2)
				"rival": g.stats["beers_sold"] += 60
				"dice":
					g.quest["number"] = 13
					t.ok(g.throw_quest().size() == 2 and g.quest_state()["active"]["note"] == "%d geldi, 2 atış kaldı" % g.quest["roll"], "ilk atış")
			var have = g.quest_have()
			m = await reopen(t)
			t.ok(g.quest.get("id", "") == id and g.quest_have() == have and (have > 0 or id == "dice" and g.quest["throws"] == 2) and m.guests.quest_ui.tracker.visible, "%s: yolda kayıt %s" % [ad, g.quest])
			match id:
				"promise":
					serve(g, 2)
					miss(g)
					t.ok(g.quest_state()["active"]["note"] == "son hakkın" and not g.quest_state()["active"].has("failed"), ad + ": bir sipariş kaçabilir")
					if not ok: miss(g)
				"rival":      # şölene verilen bira da sayılır
					Solen.new().start(g, 1)
					g.resources["beer"] = 25
					t.ok(g.give_feast("beer") == 25 and g.quest_have() == 85, "%s: şölen birası %d" % [ad, g.quest_have()])
					g.stats["beers_sold"] += 15 if ok else 14
				"dice":
					if ok: g.quest["number"] = 2
					t.ok(g.throw_quest().size() == 2, "ikinci atış")
					t.ok(g.throw_quest().is_empty() == ok and g.throw_quest().is_empty(), "tutunca ya da üçten sonra atılmaz")
			if id in ["promise", "dice"]: t.ok(g.quest_state()["active"].get("failed", false) == not ok, ad + ": fiş notu")
			await end_week(t)
			var gain = {"promise": 1, "rival": 2, "dice": 2}[id] if ok else 0
			for i in 3:
				t.ok(g.favors == gain and g.quest.is_empty() and g.quest_last["ok"] == ok and g.quest_last["id"] == id and g.week_pending, "%s: özet %d hatır %d %s" % [ad, i, g.favors, g.quest_last])
				t.ok(t.current_scene.find_children("*", "Label", true, false).any(func(l): return l.is_visible_in_tree() and l.text.begins_with(Lines.GUESTS[id]["title"] + ": görev")), ad + ": özet satırı")
				m = await reopen(t)
			t.ok(g.quests_done.get(id, 0) == int(ok), ad + ": sayaç")
			g.reputation = 25
			g.start_next_week("gift")
			g.skip_feast()
			var full: float = (g.CROWD[0] + g.CROWD[1] * 25) * g.seasons.mult("crowd")
			var less: float = full * (g.CROWD_PENALTY if id == "rival" and not ok else 1.0)
			g.reputation = 25
			t.ok(is_equal_approx(g.crowd(), less), "%s: kalabalık %.1f" % [ad, g.crowd()])
			t.ok(m.guests.speech_ui.is_talking() and m.guests.speech_ui.note.text == ("Görev tamam: +%d hatır" % gain if ok else "Görev tutmadı"), ad + ": sonuç sözü")
			m = await reopen(t)
			t.ok(is_equal_approx(g.crowd(), less) and g.quest_last.is_empty() and g.favors == gain, ad + ": yeni hafta kaydı")
			g.reputation = 25
			g.week_pending = true
			g.start_next_week("gift")
			g.reputation = 25
			t.ok(is_equal_approx(g.crowd(), (g.CROWD[0] + g.CROWD[1] * 25) * g.seasons.mult("crowd")), "ceza bir hafta sürer")
			t.paused = false

func test_soz_eksik_ve_onceki(t):
	await quiet(t)
	var g = t.gm()
	serve(g, 6); miss(g)      # kabulden önce olanlar sayılmaz
	arrive(g)
	g.accept_quest(0)
	t.ok(g.quest_have() == 0 and g.quest_misses() == 0, "önceki siparişler")
	serve(g, 2)
	await end_week(t)
	t.ok(not g.quest_last["ok"] and not g.quest_last["missed"], "2 sipariş yetmez")
	t.paused = false

func test_hanci_hedefi(t):
	var m = await quiet(t)
	var g = t.gm()
	for d in [[0, 0, 20], [40, 0, 40], [200, 0, 200], [500, 6, 500]]:
		g.tavern_level = d[1]
		t.ok(g.rival_target(d[0]) == d[2], "geçen hafta %d, sv.%d: hedef %d" % [d[0], d[1], g.rival_target(d[0])])
	g.tavern_level = 1
	var tav = m.get_node("WorldMap/Tavern")
	t.ok(tav.batch_size() == g.beer_batch() and tav.production_speed == g.TAVERN_TURN, "taverna hızı tek yerden")
	# hedef de aynı sayımla: geçen haftanın satılanı + şölen birası
	g.week_stats["feast_beers"] = 30
	g.stats["beers_sold"] = g.week_stats["beers_start"] + 70
	g.start_next_week("gift")
	t.ok(g.beers_last_week == 100 and g.beers_this_week() == 0, "geçen hafta %d" % g.beers_last_week)
	g.skip_feast()
	# misafirden önce satılan sayılır, bekleyip geç kabul edince aradaki sayılmaz
	g.stats["beers_sold"] += 7
	arrive(g)
	g.stats["beers_sold"] += 80
	g.accept_quest(1)
	t.ok(g.quest_have() == 7, "geç kabul: %d" % g.quest_have())

func test_hatir_ve_yeniden_cek(t):
	await quiet(t)
	var g = t.gm()
	g.favors = 2
	arrive(g)
	g.accept_quest(2, 12)
	g.quest["number"] = 2
	g.throw_quest()
	t.ok(not g.can_reroll() and not g.reroll() and g.favors == 2, "hafta içinde çekilmez")
	await end_week(t)
	t.ok(g.favors == 3 and g.quest_last["reward"] == 1, "hatır 3'ü aşmaz, satır gerçek kazancı yazar")
	var Q = preload("res://Scripts/UI/quest_ui.gd")
	var line = Q.result_line({"title": "Zarın Sözü", "ok": true, "reward": 0})
	t.ok(line.get_child(-1).text == "Zarın Sözü: görev tamam. Hatır zaten dolu" and Q.done_text({"ok": true, "reward": 0}) == "Görev tamam. Hatır zaten dolu", "dolu hatır")
	line.free()
	await t.click("Devam")
	var old = g.perk_offer.duplicate(); old.sort()
	await t.click("Yeniden çek")
	var fresh = g.perk_offer.duplicate(); fresh.sort()
	t.ok(g.favors == 2 and fresh != old and fresh.size() == 3, "avantajlar değişmeli %s %s" % [old, fresh])
	await reopen(t)
	var again = g.perk_offer.duplicate(); again.sort()
	t.ok(g.favors == 2 and again == fresh, "yeni öneri ve hatır kayıttan")
	g.start_next_week("gift")
	var feasts = g.feast_offers.duplicate(true)
	await reopen(t)
	await t.click("Yeniden çek")
	t.ok(g.favors == 1 and g.feast_offers != feasts and g.feast_offers.map(func(f): return f["gold"]) == feasts.map(func(f): return f["gold"]), "davetler değişmeli, bedel aynı")
	await t.click("Yeniden çek")
	t.ok(g.favors == 0 and not g.reroll() and g.favors == 0, "0 hatır")
	var dugme = t.current_scene.find_children("*", "Button", true, false).filter(func(b): return b.text.begins_with("Yeniden çek") and b.is_visible_in_tree())
	t.ok(dugme.size() == 1 and dugme[0].disabled, "0 hatırda düğme pasif")
	await t.click("Bu hafta şölen yok")
	t.ok(not t.paused and not g.week_flow_pending(), "akış sürer")

func test_eski_kayit(t):
	for f in ["save_v0_1_0.json", "save_yerlesim1.json", "save_yerlesim2.json"]:
		var m = await preload("res://tests/test_eski_kayit.gd").new().load_fixture(t, f)
		var g = t.gm()
		t.ok(g.quest.is_empty() and g.quest_offers.is_empty() and g.favors == 0 and not g.quest_due and m.guests.waiting.is_empty(), f + ": görevsiz açılmalı")
		if g.week >= 4:
			g.start_next_week("gift")
			t.ok(g.quest_due, f + ": ilk yeni haftada başlar")
		t.paused = false

func test_kart_ve_sozler(t):
	var m = await quiet(t)
	var g = t.gm()
	var gu = m.guests
	arrive(g)
	await t.frames(2)
	gu.quest_ui.open()
	t.ok(gu.quest_ui.is_open(), "kart açılmalı")
	gu.quest_ui.close()
	gu.quest_ui.accepted.emit(1, 0)
	t.ok(g.quest["id"] == "rival" and gu.waiting.is_empty() and gu.speech_ui.line.text in Lines.GUESTS["rival"]["accept"] and gu.speech_ui.queue.size() == 1, "kabul ve ret sözü")
	t.ok(not gu.lines_of("promise", "fail").any(func(l): return l.begins_with("Sipariş kaçtı")) and gu.lines_of("promise", "fail", true).size() == 3 and gu.lines_of("promise", "win").size() == 3 and gu.lines_of("promise", "win", true).size() == 1, "koşullu söz")
	gu.speech_ui.stop()
	for id in IDS:
		for k in Lines.GUESTS[id]:
			if Lines.GUESTS[id][k] is Array:
				for l in Lines.GUESTS[id][k]:
					var s: String = l if l is String else l[0]
					t.ok(s.length() <= (140 if k == "offer" else 60), "uzun: " + s)
	t.ok(Lines.CHATTER.all(func(l): return l[0].length() <= 60 and (l[1] == "" or gu.conditions().has(l[1]))), "sıradan sözler")

func test_siradan_kosullar(t):
	var m = await quiet(t)
	var g = t.gm()
	var gu = m.guests
	g.orders = []
	var before: Array = gu.speech_lines()
	g.tavern_level = 1; g.week_time = g.WEEK_LENGTH * 0.85; g.workers_total = 8
	g.feast = g.make_feast(1, "wood"); g.resources["beer"] = 60
	g.orders = [g.new_order({"no": -1, "kind": "bar"})]
	g.interior.items.append({"no": 99, "id": "zar_masasi", "c": Vector2i(1, 0), "slot": "big", "rot": 0})
	m.unlocked.append([0, 0, ""])
	t.ok(gu.speech_lines().size() == 22 and before.size() == 14, "koşulsuz %d, hepsi %d" % [before.size(), gu.speech_lines().size()])
	m.unlocked.pop_back()
	g.interior.items.pop_back()
	# konuşan müşteri durur, sözü bitince yürür
	var tav = m.get_node("WorldMap/Tavern")
	tav.spawn_guest()
	var s = gu.speech_guests()[0]
	gu.speech_ui.say(s, "Bira güzel. Söylemeyin, fiyatı artar.")
	gu._hold_speaker()
	t.ok(s.get_meta("walk").all(func(w): return not w.is_running()), "konuşurken durmalı")
	gu.speech_ui.stop()
	gu._hold_speaker()
	t.ok(s.get_meta("walk").all(func(w): return w.is_running()), "sonra yürümeli")

# Hafta sonu ekranları "Yeniden çek" satırı ve görev sonucuyla da pencereye sığmalı
func test_hafta_sonu_sigar(t):
	for size in [Vector2i(1920, 1080), Vector2i(1280, 720)]:
		t.root.size = size
		var m = await quiet(t)
		var g = t.gm()
		var wu = m.get_node("CanvasLayer").get_children().filter(func(c): return "sum_box" in c)[0]
		g.favors = 2; g.feast_stars = 4; g.medals = ["safety"]
		arrive(g)
		g.accept_quest(1)
		Solen.new().start(g, 3)
		await end_week(t)
		var fits = func(ad):
			await t.frames(4)
			var r: Rect2 = wu.sum_box.get_parent().get_global_rect()
			t.ok(Rect2(Vector2.ZERO, wu.get_viewport_rect().size).encloses(r), "%s %s: %s / %s" % [size, ad, r, wu.get_viewport_rect().size])
		await fits.call("özet")
		await t.click("Devam")
		await fits.call("avantaj")
		g.start_next_week("gift")
		wu.next_step()
		await fits.call("davetler")
		g.skip_feast()
		t.paused = false
	t.root.size = Vector2i(1920, 1080)
