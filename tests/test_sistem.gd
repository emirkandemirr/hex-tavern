extends RefCounted
# Oyun sistemleri: jeton, hafta sonu, bina sınırı, taverna, sipariş süresi, işçi yükü

# Oyunu açar ve dünyayı durdurur: zar, işçi ve taverna sonucu etkilemesin
func quiet(t) -> Node:
	var m = await t.open_game()
	m.world_map.process_mode = Node.PROCESS_MODE_DISABLED
	t.gm().order_cooldown = 1000.0
	return m

func free_cell(m):
	for c in m.tile_map.get_used_cells():
		if m.is_tile_free(m.cell_to_world(c)): return m.cell_to_world(c)
	return null

func test_jeton(t):
	var m = await quiet(t)
	var g = t.gm()
	g.resources["gold"] = 59
	m.buy_token()
	t.ok(g.token_hand == 0 and g.resources["gold"] == 59, "parasız jeton alınmamalı")
	g.resources["gold"] = 1000
	m.buy_token()
	t.ok(g.token_hand in g.TOKEN_POOL and g.resources["gold"] == 940, "jeton 60 altın olmalı")
	m.buy_token()
	t.ok(g.tokens_bought == 1 and g.resources["gold"] == 940, "elde jeton varken ikinci alınmamalı")
	t.ok(g.token_cost() == 96, "ikinci jeton 96 olmalı")
	var res = m.get_node("WorldMap/WheatFarm")
	var n = g.token_hand
	m.place_token_on(res)
	t.ok(g.token_hand == 0 and g.placed_tokens == 1 and m.token_of(res).number == n, "yerleştirme")
	var wheat = g.resources["wheat"]
	g.zar_sonucu_islesin(7)
	t.ok(g.resources["wheat"] == wheat, "eşleşmeyen zar bonus vermemeli")
	g.zar_sonucu_islesin(n)
	t.ok(g.resources["wheat"] == wheat + g.TOKEN_BONUS, "eşleşen zar bonusu")
	g.perk = "bounty"
	g.zar_sonucu_islesin(n)
	t.ok(g.resources["wheat"] == wheat + 3 * g.TOKEN_BONUS, "Bereketli zarlar iki kat vermeli")
	m.set_hand(12)
	m.place_token_on(res)
	t.ok(m.token_of(res).number == 12 and g.token_hand == n and g.placed_tokens == 1, "dolu kaynakta takas")
	g.token_hand = 0
	m.pick_token(res)
	t.ok(g.token_hand == 12 and g.placed_tokens == 0, "geri alma")
	m.set_hand(0)
	g.tokens_bought = g.MAX_TOKENS
	m.buy_token()
	t.ok(g.token_hand == 0, "jeton sınırı")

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
	t.ok(g.week_stats["beers"] == 0 and g.week_stats["gold"] == (200 if g.perk == "gift" else 0), "yeni hafta sayaçları")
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
