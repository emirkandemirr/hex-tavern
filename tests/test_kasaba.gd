extends RefCounted
# 0.8.1 Kasaba: pazar, meydan, kuruluş şöleni, beş mahalle (studio/seviye/sehir.md)

# Yolu ve n evi hazır, köy aşamasında bir oyun
func village(t, n := 7) -> Node:
	var m = await t.open_game()
	var g = t.gm()
	m.world_map.process_mode = Node.PROCESS_MODE_DISABLED
	g.order_cooldown = 1000.0
	g.orders = []
	g.goal_index = g.GOALS.size()
	g.resources.merge({"gold": 50000, "wood": 50000, "stone": 50000, "wheat": 500, "beer": 400}, true)
	for c in [Vector2i(5, 7), Vector2i(4, 7), Vector2i(3, 7)]: put(m, "road", c)
	g.stage = 1
	for i in n: put_near(m, "house")
	return m

func put(m, id: String, c: Vector2i):
	m.village.start(id)
	if m.current_ghost == null: return
	m.current_ghost.position = m.cell_to_world(c)
	m.place_building()
	if m.current_ghost != null: m.cancel_building()

func put_near(m, id: String):
	for c in m.tile_map.get_used_cells():
		if not c in m.village.front() and m.is_tile_free(m.cell_to_world(c)) and m.village.why(id, c) == "":
			put(m, id, c)
			return

func town(t) -> Node:
	var m = await village(t)
	put_near(m, "market")
	t.gm().give_founding()
	return m

func test_pazar_ve_kurulus(t):
	var m = await village(t, 6)
	var g = t.gm()
	var v = m.village
	t.ok(v.front().size() == 2 and Vector2i(5, 7) in v.front(), "tavernanın önü %s" % [v.front()])
	put(m, "market", v.front()[0] if not v.roads.has(v.front()[0]) else v.front()[1])
	t.ok(not g.market, "pazar tavernanın önüne kurulmaz")
	var wheat: int = g.resources["wheat"]
	put_near(m, "market")
	t.ok(g.market and v.places.size() == 1 and g.resources["wheat"] == wheat - 60, "pazar kuruldu, dört mal ödendi")
	t.ok(g.featured == "beer", "ilk yemek öne çıkar")
	put_near(m, "market")
	t.ok(v.places.size() == 1, "ikinci pazar yok")
	t.ok(not g.can_found(), "altı evle şölen yok")
	put_near(m, "house")
	var crowd: float = g.crowd()
	t.ok(g.can_found() and g.give_founding() == 150, "yedi ev ve pazar: 150 bira")
	t.ok(g.stage == 2 and g.founding == 0 and not g.can_found(), "kasaba oldu")
	t.ok(g.crowd() == crowd + 5.0 and g.house_limit() == 14, "daha çok masa, daha çok ev")
	t.ok(g.district_offer.size() == 2, "iki mahalle önerilir")
	var tall: int = v.houses.filter(func(h): return h["node"].get_meta("tall")).size()
	t.ok(tall == 5, "üç evden ikisi iki katlı: %d" % tall)
	t.ok(m.orders_panel.rep_next.text.contains("~%d " % roundi(g.crowd())), "plaka yeni masa sayısını yazar")
	await t.frames(3)
	var view = m.get_node("View3D")
	t.ok(view.views[v.houses[0]["node"]]["model"].begins_with("building_townhouse"), "model değişti")
	t.ok(view.plaza().size() == 3 and view.town_props.size() >= 3, "meydan üç hücre, fenerler durur")
	var p: Dictionary = v.places[0]
	var was: Vector2i = p["cell"]
	v.pick(p)
	m.cancel_building()
	t.ok(p["cell"] == was and g.market, "vazgeçilen pazar yerinde")

func test_pazar_biriktirir(t):
	var m = await village(t, 1)
	var g = t.gm()
	g.resources.merge({"wheat": 50, "beer": 5}, true)
	t.ok(g.can_brew(4), "taverna buğdayı biraya çevirir")
	m.village_board._press("market")
	t.ok(g.market_hold and not g.can_brew(4) and m.current_ghost == null, "biriktirirken buğday durur")
	g.resources["wheat"] = 64
	t.ok(g.can_brew(4), "fazlası bira olur")
	g.resources["beer"] = 20
	t.ok(g.pick_dish("bar") == "", "ayrılan bira masaya gitmez")
	put_near(m, "market")
	t.ok(g.market and not g.market_hold, "kurulunca ayırma biter")

func test_one_cikan_yemek(t):
	await village(t)
	var g = t.gm()
	g.menu = ["beer", "stew"]
	g.resources.merge({"game": 5000, "wheat": 5000, "beer": 5000}, true)
	g.market = true
	g.featured = "beer"
	var n := 0
	for i in 600: n += int(g.pick_dish("bar") == "beer")
	t.ok(n > 360 and n < 480, "bira payı %%50 yerine %%70 civarı: %d/600" % n)
	g.next_featured()
	t.ok(g.featured == "stew", "sıradaki yemek")

func test_mahalle_kurali(t):
	var m = await town(t)
	var g = t.gm()
	var v = m.village
	g.district_offer = ["carpenters", "bakers"]
	put_near(m, "dicers")
	t.ok(g.districts.is_empty(), "önerilmeyen kurulmaz")
	var gold: int = g.resources["gold"]
	var wood: int = m.building_cost("windmill")["wood"]
	var table: int = g.interior.item_cost("masa_altigen")["gold"]
	put_near(m, "carpenters")
	t.ok(g.districts == ["carpenters"] and g.resources["gold"] == gold - 2500, "ilk mahalle 2500 altın")
	t.ok(m.building_cost("windmill")["wood"] < wood and g.interior.item_cost("masa_altigen")["gold"] < table, "marangoz ucuzlatır")
	t.ok(g.district_cost()["gold"] == roundi(3750 * 0.75), "ikinci mahalleye de sayar")
	t.ok(g.district_offer.size() == 2 and not "carpenters" in g.district_offer, "yeni öneri")
	g.district_offer = ["bakers", "dicers"]
	put_near(m, "bakers")
	t.ok(g.districts.size() == 1, "aynı hafta ikinci mahalle yok")
	g.week += 1
	var slots: int = g.menu_slots()
	t.ok(not g.can_hang("bread"), "fırınsız ekmek yok")
	put_near(m, "bakers")
	t.ok(g.districts.size() == 2 and g.menu_slots() == slots + 1 and "bread" in g.menu, "ekmek asıldı")
	t.ok(g.district_offer.is_empty(), "kasabada iki mahalle")
	m.save_now()
	var saved: Array = v.places.map(func(p): return [p["id"], p["cell"]])
	g.districts = []
	t.change_scene_to_file("res://Scenes/UI/main.tscn")
	await t.frames(6)
	m = t.current_scene
	t.ok(g.districts == ["carpenters", "bakers"] and g.market and g.stage == 2 and "bread" in g.menu, "mahalleler kayıttan")
	t.ok(m.village.places.map(func(p): return [p["id"], p["cell"]]) == saved, "yerleri kayıttan")
	g.reset_game()
	t.ok(g.districts.is_empty() and not g.market and g.featured == "", "yeni oyunda mahalle yok")

func test_fici_zar_calgi(t):
	var m = await town(t)
	var g = t.gm()
	g.districts = ["coopers", "dicers", "minstrels"]
	g.menu = ["beer"]
	g.resources["beer"] = 45
	t.ok(g.age_beer() and g.resources["beer"] == 15 and not g.age_beer(), "30 bira fıçıya, haftada bir")
	g.week_pending = true
	g.start_next_week("gift")
	t.ok(g.resources["beer"] == 45 and g.aged == 30 and g.aged_next == 0, "gelecek hafta çıkar")
	g.perk = ""
	var seat := {"no": -1, "kind": "bar"}
	var o: Dictionary = g.new_order(seat)
	t.ok(o["aged"] == o["qty"] and g.aged == 30 - o["qty"], "önce fıçınınki gider")
	t.ok(absi(o["reward"] - roundi(o["qty"] * 1.6 * g.dish_price("beer") * g.tip_mult())) <= 1, "%%60 pahalı: %s" % o)
	o["left"] = 0.0
	g.orders = [o]
	g.tick_orders(0.01)
	t.ok(g.aged == 30, "kaçan masanın birası fıçıda kalır")
	# zarcılar
	g.interior.hand = {"week": g.week, "dice": [4, 5], "tries": 1, "done": false}
	g.made_last = {}
	var twice: int = g.interior.hand_prize("wood")
	g.districts = ["coopers", "minstrels"]
	t.ok(twice == 180 and g.interior.hand_prize("wood") == 90, "haftanın eli iki kat")
	# çalgıcılar
	g.feast_offers = []
	g.favors = 1
	g.week_pending = true
	g.minstrel_used = false
	t.ok(g.reroll() and g.favors == 1 and g.minstrel_used, "ilki bedava")
	t.ok(g.reroll() and g.favors == 0 and not g.can_reroll(), "ikincisi hatırla")

func test_eski_koy_kaydi(t):
	await village(t)
	var g = t.gm()
	g.founding = 60
	t.current_scene.save_now()
	var f := FileAccess.open(g.SAVE_PATH, FileAccess.READ)
	var d: Dictionary = JSON.parse_string(f.get_as_text())
	f.close()
	d.erase("town")
	d["village"].erase("places")
	f = FileAccess.open(g.SAVE_PATH, FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()
	t.change_scene_to_file("res://Scenes/UI/main.tscn")
	await t.frames(6)
	t.ok(g.stage == 1 and g.founding == 0 and g.houses == 7 and not g.market, "0.8.0 köyü açılır, verilen bira sayılmaz")

func test_tahta(t):
	var m = await town(t)
	var g = t.gm()
	var b = m.village_board
	g.district_offer = ["coopers", "dicers"]
	put_near(m, "coopers")
	b.toggle()
	await t.frames(4)
	var on: Array = b.rows.keys().filter(func(id): return b.rows[id]["slip"].visible)
	t.ok(on.size() == 6 and "aqueduct" in on and "barracks" in on and "market" in on and "coopers" in on, "satırlar %s" % [on])
	t.ok(m.get_viewport().get_visible_rect().encloses(b.get_global_rect()), "tahta sığar %s" % b.get_global_rect())
	b.rows["coopers"]["btn"].pressed.emit()
	t.ok(g.aged_next == 30, "düğme birayı ayırır")
	b.rows["market"]["btn"].pressed.emit()
	t.ok(g.featured in g.menu, "öne çıkan yemek tahtadan")

# Mahalleye boş yer yoksa: açılabilecek yerler belli olur, biri açılınca yapı ele gelir
func test_yer_ac_ve_kur(t):
	var m = await town(t)
	var g = t.gm()
	for k in ["gold", "wood", "stone"]: g.add_resource(k, 20000)
	g.district_offer = ["minstrels"]
	var v = m.village
	for i in 60:      # kurallı boş yerleri evle doldur
		var free: Array = m.tile_map.get_used_cells().filter(func(c): return v.why("minstrels", c) == "" and m.is_tile_free(m.cell_to_world(c)))
		if free.is_empty(): break
		v._add_house(free[0], v.KINDS[0], v._stand(v.KINDS[0], free[0]))
	v.refresh()
	t.ok(not v.has_room("minstrels"), "boş yer kalmadı")
	var spots: Array = v.room_spots("minstrels")
	t.ok(not spots.is_empty(), "açılacak yer var")
	v.start("minstrels")
	t.ok(m.current_ghost == null and m.clearing and m.room_for == "minstrels", "yer açma eline gelir")
	m.clear_resource(m.resource_at(spots[0]))
	t.ok(not m.clearing and m.placing_id == "minstrels" and m.can_place(m.cell_to_world(spots[0])), "açılan yere kurulur")
	m.cancel_building()
