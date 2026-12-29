extends RefCounted
# Oyun sistemleri: hafta sonu, bina sınırı, taverna, sipariş süresi, işçi yükü

# Oyunu açar ve dünyayı durdurur: zar, işçi ve taverna sonucu etkilemesin
func quiet(t) -> Node:
	var m = await t.open_game()
	m.world_map.process_mode = Node.PROCESS_MODE_DISABLED
	t.gm().order_cooldown = 1000.0
	return m

# Hediyeler biten haftayla büyür ama üst üste seçilince katlanmaz
func test_hediye_buyur(t):
	var m = await quiet(t)
	var g = t.gm()
	t.ok(g.perk_gift("gift") == 200 and g.perk_gift("fame") == 2 and g.perk_gift("crowd") == 0, "en az eski sayılar")
	g.week_stats["gold"] = 17726
	g.reputation = 547; g.week_stats["rep_start"] = 531
	t.ok(g.perk_desc("gift") == "Hemen +2660 altın" and g.perk_desc("fame") == "Hemen +16 itibar", g.perk_desc("gift"))
	g.start_next_week("fame"); g.skip_feast(); t.paused = false
	t.ok(g.reputation == 563 and g.perk_gift("fame") == 2, "ozan 16 verdi, kendisi sayılmaz")
	m.save_now()
	t.change_scene_to_file("res://Scenes/UI/main.tscn")
	await t.frames(6)
	t.current_scene.world_map.process_mode = Node.PROCESS_MODE_DISABLED
	t.ok(g.perk_desc("fame", true) == "Hemen +16 itibar" and g.perk_gift("fame") == 2, "kayıttan: " + g.perk_desc("fame", true))
	g.reputation += 5
	g.week_stats["gold"] = 10000
	t.ok(g.perk_gift("fame") == 5, "yalnız kazanılan")
	var had: int = g.resources["gold"]
	g.start_next_week("gift"); g.skip_feast(); t.paused = false
	t.ok(g.resources["gold"] == had + 1500 and g.week_stats["gold"] == 1500 and g.perk_gift("gift") == 200, "altın da katlanmaz")
	g.reset_game()

# Kuleli kayıt: jeton altını bir kez geri gelir, hedef sırası kayar, süren şölen hafifler, kuleye bakan görev cezasız kapanır
func test_kule_cikisi(t):
	var m = await quiet(t)
	var g = t.gm()
	g.goal_index = 5
	g.resources["gold"] = 1000
	m.save_now()
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(g.SAVE_PATH))
	d.erase("rules")
	d.merge({"tokens_bought": 3, "token_hand": 9, "tokens": [[1, 2, 6]], "goal_index": 5, "medals": ["lucky"],
		"feast": {"goods": "wood", "stars": 1, "beer": 25, "beer_left": 25, "goods_total": 100, "goods_left": 60, "gold": 900, "lucky": 6, "fresh": true, "hold": true},
		"quest": {"id": "dice", "reward": 3, "need": 3, "number": 12, "hits": 1},
		"stories": {"who": {"dice": {"done": 1, "on": true, "n": 0}}, "call_week": 2, "called": {"n": 6, "left": 3}}}, true)
	var f := FileAccess.open(g.SAVE_PATH, FileAccess.WRITE)
	f.store_string(JSON.stringify(d)); f.close()
	for tur in 2:
		t.change_scene_to_file("res://Scenes/UI/main.tscn")
		await t.frames(6)
		m = t.current_scene
		m.world_map.process_mode = Node.PROCESS_MODE_DISABLED
		t.ok(g.resources["gold"] == 1288 and g.goal_index == 4, "tur %d: altın %d hedef %d" % [tur, g.resources["gold"], g.goal_index])
		t.ok(g.tokens_back == (288 if tur == 0 else 0), "bir kez ödenir")
		t.ok(g.feast["goods_left"] == 37 and g.feast["goods_total"] == 62 and g.quest.is_empty() and g.quest_penalty_week == 0, "şölen %s görev %s" % [g.feast, g.quest])
		t.ok(g.stories.state["dice"]["done"] == 1 and g.stories.state["dice"]["on"], "hikâye sürer")
		if tur == 0:      # haber: ipuçları kapalıyken de görünür, bildirim yağmurunda düşmez
			for i in 6: m.tips.notify("Bildirim %d" % i)
			await t.frames(3)
			t.ok(m.tips.current["id"] == "news" or m.tips.queue.any(func(q): return q["id"] == "news"), "haber sırada kalır")
			m.tips.queue = m.tips.queue.filter(func(q): return q["id"] == "news")
			if m.tips.current["id"] == "": m.tips.current["left"] = 0.0
			await t.frames(3)
			t.ok("Zar kulesi yıkıldı" in m.tips.label.text, "haber görünür: " + m.tips.label.text)
		m.save_now()
	t.ok(m.get_node_or_null("WorldMap/DiceTower") == null and m.is_tile_free(m.cell_to_world(Vector2i(8, 5))), "kulenin yeri boş")
	# Bereketli hafta
	var w = m.manual_worker
	var got := []
	for p in ["", "bounty"]:
		g.perk = p
		w.tasinan_kaynak_turu = "wood"; w.tasinan_miktar = 2
		var had: int = g.resources["wood"]
		w.on_arrival("base")
		got.append(g.resources["wood"] - had)
	t.ok(got[1] == got[0] + 1, "her teslimat bir fazla: %s" % [got])
	g.reset_game()

func free_cell(m):
	for c in m.tile_map.get_used_cells():
		if m.is_tile_free(m.cell_to_world(c)): return m.cell_to_world(c)
	return null

func test_hafta_sonu(t):
	var m = await quiet(t)
	var g = t.gm()
	g.stats["beers_sold"] += 4
	g.add_resource("gold", 70)
	g.week_time = g.WEEK_LENGTH - 0.001
	await t.frames(3)
	t.ok(g.week_pending and t.paused, "hafta sonunda oyun durmalı")
	t.ok(g.week_stats["beers"] == 4 and g.week_stats["gold"] == 70, "özet sayıları")
	await t.click("Devam")
	var btns := []
	for b in m.find_children("*", "Button", true, false):
		for id in g.PERKS:
			if b.is_visible_in_tree() and b.text.begins_with(g.PERKS[id]["name"]): btns.append([b, id])
	t.ok(btns.size() == 3, "3 avantaj düğmesi olmalı, %d var" % btns.size())
	if btns.is_empty(): return
	btns[0][0].pressed.emit()
	t.ok(not t.paused and g.week == 2 and g.week_time == 0.0 and g.perk == btns[0][1], "seçim sonrası yeni hafta")
	t.ok(g.week_stats["beers"] == 0 and g.week_stats["gold"] == (g.week_stats["gift"] if g.perk == "gift" else 0), "yeni hafta sayaçları")
	var gold = g.resources["gold"]
	g.start_next_week("gift")
	t.ok(g.resources["gold"] == gold + 200 and g.week_stats["gold"] == 200, "Cömert misafir +200, yeni haftanın geliri")
	var rep = g.reputation
	g.start_next_week("fame")
	t.ok(g.reputation == rep + 2 and g.week_stats["rep_start"] == rep, "Ünlü ozan +2 itibar, yeni haftanın özetinde")

func test_bina_sinirlari(t):
	var m = await quiet(t)
	var g = t.gm()
	for k in ["gold", "wood", "stone"]: g.resources[k] = 9000
	for id in m.BUILDINGS:
		for i in range(1, g.MAX_BUILDINGS):      # ilki hazır gelir
			m.try_start_building(id)
			t.ok(m.current_ghost != null, "%s %d. başlamadı" % [id, i + 1])
			if m.current_ghost == null: return
			m.current_ghost.position = free_cell(m)
			m.place_building()
			await t.create_timer(0.35).timeout   # yerleşme animasyonu bitsin, hücre dolsun
		var gold = g.resources["gold"]
		m.try_start_building(id)
		t.ok(m.at_limit(id) and m.current_ghost == null and g.resources["gold"] == gold, "sınır aşıldı: " + id)
	t.ok(g.tool_level == 2, "taşıma artışı yalnız sonradan kurulan demircilerden: %d" % g.tool_level)

# Hayalet açıkken altın başka yere harcanırsa bina bedava/eksiye kurulmamalı
func test_bina_parasi_biterse(t):
	var m = await quiet(t)
	var g = t.gm()
	g.resources.merge({"gold": 100, "wood": 10, "stone": 10}, true)
	m.try_start_building("blacksmith")
	m.current_ghost.position = free_cell(m)
	m.worker_al("wood")
	m.place_building()
	t.ok(g.resources["gold"] == 50 and g.tool_level == 0 and m.placed_buildings.size() == 3, "altın %d, seviye %d" % [g.resources["gold"], g.tool_level])

func test_taverna_yukseltme(t):
	var m = await quiet(t)
	var g = t.gm()
	for lv in g.MAX_TAVERN_LEVEL:
		var n = lv + 1
		g.resources.merge({"gold": 120 * n, "wood": 48 * n, "stone": 12 * n - 1}, true)
		m.upgrade_tavern()
		t.ok(g.tavern_level == lv and g.resources["gold"] == 120 * n, "eksik taşla yükselmemeli (%d)" % n)
		g.resources["stone"] += 1
		m.upgrade_tavern()
		t.ok(g.tavern_level == n and g.resources["gold"] == 0 and g.resources["wood"] == 0 and g.resources["stone"] == 0, "sv.%d maliyeti" % n)
	g.resources.merge({"gold": 9999, "wood": 9999, "stone": 9999, "beer": 5}, true)
	m.upgrade_tavern()
	t.ok(g.tavern_level == g.MAX_TAVERN_LEVEL and g.resources["gold"] == 9999, "en üst seviyede harcamamalı")
	t.ok(absf(g.dish_price("beer") - 18.0 * (1.0 + 0.1 * g.MAX_TAVERN_LEVEL)) < 0.01, "fiyat seviyeyle artmalı")
	g.orders = []; g.eating = []
	var tav = m.get_node("WorldMap/Tavern")
	for i in 200: tav._process(0.1)
	t.ok(g.resources["beer"] >= 5 and g.resources["gold"] == 9999, "bira kendiliğinden satılmaz")

func test_siparis_suresi(t):
	await quiet(t)
	var g = t.gm()
	g.reputation = 1
	for i in 2:
		g.orders = [{"item": "beer", "qty": 2, "reward": 50, "left": 0.5}]
		g.resources["beer"] = 5
		t.ok(g.reserved("beer") == 2 and g.portions("beer") == 3, "bira siparişe ayrılmalı")
		g.tick_orders(0.4)
		t.ok(g.orders.size() == 1, "süre dolmadan silinmemeli")
		g.tick_orders(0.2)
		t.ok(g.orders.is_empty() and g.reputation == 0 and g.week_stats["failed"] == i + 1, "süresi dolan sipariş (%d)" % i)
	t.ok(g.resources["beer"] == 5 and g.reserved("beer") == 0 and not g.fulfill_order(0), "dolan sipariş kaynak almamalı")

# Yüklü işçiye tıklamayla yeni emir verilince taşıdığı mal kaybolmamalı
func test_isci_yuku_kaybolmaz(t):
	var m = await quiet(t)
	var g = t.gm()
	var w = m.manual_worker
	for emir in ["kaynak", "zemin"]:
		g.resources["wheat"] = 0; g.resources["wood"] = 0
		w.tasinan_kaynak_turu = "wood"; w.tasinan_miktar = 3
		w.current_state = w.State.RETURNING
		if emir == "kaynak": w.go_harvest(m.get_node("WorldMap/WheatFarm"))
		else: w.move_to(w.global_position + Vector2(40, 0))
		for i in 4000:
			w._physics_process(0.05)
			if g.resources["wood"] + g.resources["wheat"] > 0: break
		t.ok(g.resources["wood"] == 4, "%s emri yükü yuttu (odun %d)" % [emir, g.resources["wood"]])

func test_hasat_kalandan_fazla_vermez(t):
	var m = await quiet(t)
	var r = m.get_node("WorldMap/Tree")
	r.amount_left = 10
	var got = []
	for i in 4: got.append(r.harvest(4))
	t.ok(got == [4, 4, 2, 0] and r.amount_left == 0, "10 birimlik kaynaktan %s çıktı" % [got])

# Hafta özeti veya onay penceresi açıkken kaynak yenilenmemeli, işçi iş aramamalı
func test_duraklatmada_zaman_durur(t):
	var m = await t.open_game()
	var r = m.get_node("WorldMap/Tree")
	var w = m.manual_worker
	for x in m.get_tree().get_nodes_in_group("resources"):
		if x.resource_type == "wood": x.amount_left = 0
	r.amount_left = 1
	r.harvest(1)
	w.find_and_go_to_resource()
	t.ok(w.current_state == w.State.IDLE, "kaynak yokken beklemeli")
	r.amount_left = 5   # kaynak var ama oyun duruyor
	t.paused = true
	Engine.time_scale = 20.0
	await t.create_timer(10.0).timeout
	t.ok(r.amount_left == 5 and w.current_state == w.State.IDLE, "duraklatmada zaman işledi (%d)" % r.amount_left)
	t.paused = false
	await t.create_timer(6.0).timeout
	Engine.time_scale = 1.0
	t.ok(w.current_state != w.State.IDLE, "oyun sürünce işçi işe dönmeli")
	t.ok(r.sprite.modulate.a == 1.0, "oyun sürünce kaynak yenilenmeli")
