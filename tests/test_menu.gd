extends RefCounted
# 0.7.0: menü tahtası, garson, balık ve av, konfor, tüccar.

const Interior = preload("res://Scripts/Managers/interior.gd")

func quiet(t) -> Node:
	var m = await t.open_game()
	m.world_map.process_mode = Node.PROCESS_MODE_DISABLED
	t.gm().order_cooldown = 1000.0
	t.gm().orders = []
	return m

func test_tahta(t):
	var m = await quiet(t)
	var g = t.gm()
	t.ok(g.menu == ["beer"] and not g.toggle_menu("beer"), "son tarif inmez")
	var learned := []
	var on = func(id): learned.append(id)
	g.dish_learned.connect(on)
	g.resources["fish"] = 0
	g.add_resource("fish", 2)
	t.ok(g.menu == ["beer", "grill"] and learned == ["grill"], "ilk balıkla ızgara asılır %s" % [g.menu])
	g.toggle_menu("grill")
	g.dish_learned.disconnect(on)
	m.menu_board.toggle()
	await t.frames(3)
	t.ok(m.menu_board.visible and m.menu_board.rows["grill"]["btn"].text == "As" and not t.paused, "tahta açılır, oyun durmaz")
	m.menu_board.rows["grill"]["btn"].pressed.emit()
	await t.frames(2)
	t.ok("grill" in g.menu and m.menu_board.rows["grill"]["btn"].text == "İndir", "düğmeyle asılır")
	var scr: Rect2 = Rect2(Vector2.ZERO, m.get_viewport().get_visible_rect().size)
	t.ok(scr.encloses(m.menu_board.get_global_rect()), "ekrana sığar")
	g.tavern_level = 0
	g.menu = ["beer", "grill"]
	t.ok(g.menu_slots() == 2 and not g.toggle_menu("stew"), "başta iki yer")
	g.tavern_level = 2
	t.ok(g.menu_slots() == 3 and g.toggle_menu("stew"), "salon büyüyünce üçüncü")
	m.save_now()
	g.menu = []
	g.load_game()
	t.ok(g.menu == ["beer", "grill", "stew"], "tahta kaydedilir")
	t.ok(g.dish_lower("grill") == "ızgara balık", "Türkçe küçük harf")

func test_garson(t):
	var m = await quiet(t)
	var g = t.gm()
	g.resources["beer"] = 20
	var make = func(left, table): return {"item": "beer", "qty": 2, "reward": 30, "left": left, "total": 70.0, "table": table, "kind": "bar", "round": 1}
	g.orders = [make.call(60.0, -1), make.call(20.0, 1)]
	g.waiters = 0
	g.tick_orders(10.0)
	t.ok(g.orders.size() == 2, "garsonsuz kimse götürmez")
	g.waiters = 1
	g.tick_orders(0.1)
	t.ok(g.orders[1].has("serve") and not g.orders[0].has("serve"), "vakti az olanı alır")
	var gold: int = g.resources["gold"]
	g.tick_orders(g.SERVE_TIME + 0.1)
	t.ok(g.resources["gold"] == gold + 30 and g.orders.size() == 1 and g.orders[0].has("serve"), "masaya varınca para gelir, sıradakine geçer")
	g.resources["beer"] = 0
	g.tick_orders(g.SERVE_TIME + 0.1)
	t.ok(g.orders.size() == 1 and not g.orders[0].has("serve"), "malzeme biterse eli boş döner")
	g.resources["gold"] = 5000
	var was: int = g.workers_total
	m.worker_al("garson")
	t.ok(g.waiters == 1 and g.workers_total == was + 1, "raftan garson alınır")

# İçeride garson tepsiyle masaya yürür, masanın içine girmez
func test_garson_yurur(t):
	var m = await quiet(t)
	var g = t.gm()
	var ui = m.interior_ui
	while ui.busy: await t.process_frame
	ui.enter()
	while ui.busy: await t.process_frame
	var v = ui.view
	v.set_process(false)
	m.set_process(false)      # sayım elle ilerler
	g.waiters = 1
	g.resources["beer"] = 20
	var o := {"item": "beer", "qty": 2, "reward": 30, "left": 70.0, "total": 70.0, "table": 2, "kind": "quiet", "round": 1, "serve": g.SERVE_TIME}
	g.orders = [o]
	v._serve(0.01)
	var w = v.staff[0]
	t.ok(v.staff.size() == 1 and is_same(w.order, o) and w.load["beer"].visible, "siparişi tepsiye alır")
	var table: Vector3 = v.group_of(2).node.position
	var near := INF
	while o["serve"] > 0.05:
		o["serve"] -= 0.05
		v._serve(0.05)
		near = minf(near, Vector2(w.body.position.x - table.x, w.body.position.z - table.z).length())
	t.ok(near > 0.5 and near < 1.0, "masanın yanına varır: %.2f" % near)
	g.orders = []
	v._serve(0.01)
	t.ok(w.order.is_empty() and not w.load["beer"].visible, "verince tepsi boşalır")
	for i in 200: v._serve(0.05)
	t.ok(w.body.position.distance_to(w.home) < 0.6, "tezgâha döner: %.2f" % w.body.position.distance_to(w.home))
	g.waiters = 0
	v._serve(0.01)
	t.ok(v.staff.is_empty(), "çıkarılınca gider")

func test_balikci_ve_avci(t):
	var m = await quiet(t)
	var g = t.gm()
	g.resources["gold"] = 9000
	var was: int = g.workers_total
	m.worker_al("fish")
	t.ok(g.workers_total == was, "göl yokken balıkçı alınmaz")
	for k in ["fish", "game"]:
		t.ok(m.wild.has(k) and m.cell_type(m.wild[k]) == k, "haritada yeri belli: " + k)
		m.try_unlock(m.wild[k])
		t.ok(m.unlocked[-1][2] == k, "bölge açılınca çıkar: %s" % [m.unlocked[-1]])
		m.worker_al(k)
	t.ok(g.workers_total == was + 2 and m.workers_of("fish").size() == 1 and m.workers_of("game").size() == 1, "sonra alınır")
	m.save_now()
	var wild: Dictionary = m.wild.duplicate()
	t.change_scene_to_file("res://Scenes/UI/main.tscn")
	await t.frames(6)
	t.ok(t.current_scene.wild == wild and t.current_scene.workers_of("fish").size() == 1, "kaydedilir")

func test_konfor(t):
	var g = t.gm()
	g.reset_game()
	for k in ["gold", "wood", "stone"]: g.resources[k] = 50000
	var i = g.interior
	t.ok(i.comfort() == 0 and g.tip_mult() == 1.0, "başta yok")
	i.begin()
	i.place("hali", Vector2i(1, 1), 0, "rug")
	t.ok(i.comfort() == 0, "Bitti denmeden sayılmaz")
	i.place("hali", Vector2i(0, 2), 0, "rug")
	i.commit()
	var one: int = Interior.COMFORT["hali"]
	t.ok(i.comfort() == int(one * 1.5), "ikincisi yarım: %d" % i.comfort())
	t.ok(Interior.comfort_step("hali", 2) == 0.0, "üçüncüsü sıfır")
	t.ok(is_equal_approx(g.tip_mult(), 1.0 + i.comfort() / 100.0), "her puan yüzde bir bahşiş")
	g.reset_game()

func test_tuccar(t):
	var m = await quiet(t)
	var g = t.gm()
	g.week = 1
	g.week_time = g.TRADER_TIME[0] + 1.0
	t.ok(not g.trader_here(), "ilk hafta gelmez")
	g.week = 2
	g.resources.merge({"wood": 130, "wheat": 10, "stone": 0, "gold": 0}, true)
	await t.frames(3)
	var ui = m.find_children("*", "PanelContainer", true, false).filter(func(n): return n.has_method("_sell"))[0]
	t.ok(g.trader_here() and ui.btn.visible and m.guests.trader != null, "ikinci hafta kapıda")
	ui.btn.pressed.emit()
	await t.frames(2)
	t.ok(ui.visible, "düğme açar")
	ui.rows["wood"]["one"].pressed.emit()
	t.ok(g.resources["wood"] == 105 and g.resources["gold"] == 25, "25 odun 25 altın")
	ui.rows["wood"]["all"].pressed.emit()
	t.ok(g.resources["wood"] == 30 and g.resources["gold"] == 100 and g.trader_room("wood") == 0, "haftada en çok 100")
	g.orders = [{"item": "stew", "qty": 2, "reward": 1, "left": 90.0, "total": 90.0, "table": -1}]
	t.ok(g.trader_room("wheat") == 6, "siparişe ayrılan satılmaz")
	g.orders = []
	m.save_now()
	g.traded = {}
	g.load_game()
	t.ok(g.trader_left("wood") == 0, "kapat aç sınırı sıfırlamaz")
	g.form = [{"week": 1, "wood": 1672, "stone": 200, "wheat": 900}, {"week": 2, "wood": 900, "stone": 90, "wheat": 1721}]
	t.ok(g.trader_limit("wood") == 500 and g.trader_limit("wheat") == 520 and g.trader_limit("stone") == 100, "sınır en iyi haftayla büyür, 100'den az olmaz")
	g.resources["wood"] = 1000
	ui.stale = true
	await t.frames(2)
	t.ok(ui.rows["wood"]["all"].text == "400 sat", "satılan sayılır: " + ui.rows["wood"]["all"].text)
	ui.rows["wood"]["all"].pressed.emit()
	t.ok(g.resources["wood"] == 600 and g.trader_left("wood") == 0, "tek basışta hepsi")
	g.week_time = g.TRADER_TIME[1] + 1.0
	await t.frames(3)
	t.ok(not ui.visible and not ui.btn.visible and m.guests.trader == null, "vakti dolunca gider")
	t.ok(g.trader_sell("stone", 5) == 0, "gidince satılmaz")

func cellar(g, n: int):
	g.tavern_level = 6
	for c in [Interior.CELLAR[0], Interior.CELLAR[1]].slice(0, n):
		if not c in g.interior.rooms:
			g.interior.rooms.append(c)
		g.interior.items.append({"no": 90 + g.interior.items.size(), "id": "fici_istifi", "c": c, "rot": 0, "slot": ""})

func test_sarap(t):
	var g = t.gm()
	g.reset_game()
	g.resources["grape"] = 40
	g.tick_wine(1000.0)
	t.ok(g.resources["grape"] == 40 and g.resources["wine"] == 0 and g.casks.is_empty(), "istif yokken üzüm bekler")
	cellar(g, 1)
	g.tick_wine(0.1)
	t.ok(g.casks.size() == 1 and g.casks[0]["qty"] == g.CASK and g.resources["grape"] == 10, "bir istif bir parti alır %s" % [g.casks])
	g.tick_wine(g.WINE_TIME - 1.0)
	t.ok(g.resources["wine"] == 0, "süre dolmadan şarap yok")
	g.tick_wine(1.5)
	t.ok(g.resources["wine"] == g.CASK and g.casks.size() == 1 and g.casks[0]["qty"] == 3 and g.resources["grape"] == 1, "süre dolunca şarap, sıradaki parti kurulur %s" % [g.casks])
	t.ok("wine" in g.menu, "ilk şarapta tarif asılır %s" % [g.menu])
	g.save_game({})
	var was: Array = g.casks.duplicate(true)
	g.casks = []
	g.load_game()
	t.ok(g.casks.size() == 1 and g.casks[0]["qty"] == 3 and absf(g.casks[0]["left"] - was[0]["left"]) < 0.01, "bekleyen parti kaydedilir")
	g.menu = ["beer", "wine"]
	g.resources.merge({"beer": 50, "wine": 50}, true)
	var got := {}
	for i in 20:
		got[g.pick_dish("quiet")] = true
	t.ok(got.keys() == ["wine"], "kuytu masa şarap seçer %s" % [got])
	g.resources["wine"] = 0
	t.ok(g.pick_dish("quiet") == "beer", "şarap bitince ne varsa")
	g.tavern_level = 3
	t.ok(g.menu_slots() == 3, "sv.3 üç yer")
	g.tavern_level = 4
	t.ok(g.menu_slots() == 4, "sv.4 dört yer")
	g.reset_game()
	t.ok(g.casks.is_empty() and g.resources["wine"] == 0, "yeni oyunda fıçı boş")

func test_bag(t):
	var m = await quiet(t)
	var g = t.gm()
	g.resources["gold"] = 9000
	await t.frames(2)
	t.ok(not m.food_labels["grape"].get_parent().visible and not m.food_labels["wine"].get_parent().visible, "bağ yokken kirişte üzüm yok")
	t.ok(m.wild.has("grape") and m.cell_trace(m.wild["grape"]) == "grape", "haritada asma izi var")
	m.worker_al("grape")
	t.ok(m.workers_of("grape").is_empty(), "bağ yokken bağcı alınmaz")
	m.try_unlock(m.wild["grape"])
	t.ok(m.unlocked[-1][2] == "grape", "bölge bağ çıkar")
	m.worker_al("grape")
	t.ok(m.workers_of("grape").size() == 1, "bağcı alınır")
	await t.frames(3)
	t.ok(m.food_labels["grape"].get_parent().visible and m.food_labels["wine"].get_parent().visible, "üzüm ve şarap kirişe gelir")
	g.resources.merge({"gold": 123456, "beer": 1234}, true)
	m.update_ui_all()
	m.fit_beam()
	await t.frames(2)
	t.ok(m.beam.position.x >= 476.0 and m.beam.position.x + m.beam.size.x <= 1673.0, "kiriş sığar %s" % m.beam.get_rect())
	m.save_now()
	var at: Vector2i = m.wild["grape"]
	t.change_scene_to_file("res://Scenes/UI/main.tscn")
	await t.frames(6)
	t.ok(t.current_scene.wild["grape"] == at and t.current_scene.workers_of("grape").size() == 1, "kaydedilir")
	# 0.7.0 kaydı: bağın yeri yok, sonradan seçilir
	var d = JSON.parse_string(FileAccess.get_file_as_string(g.SAVE_PATH))
	d["wild"].erase("grape")
	d["unlocked"] = d["unlocked"].filter(func(u): return u[2] != "grape")
	d.erase("casks")
	var f = FileAccess.open(g.SAVE_PATH, FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()
	t.change_scene_to_file("res://Scenes/UI/main.tscn")
	await t.frames(6)
	m = t.current_scene
	t.ok(m.wild.has("grape") and m.wild["grape"] in m.fog_layer.get_used_cells() and m.wild["fish"] != m.wild["grape"], "eski kayda bağ sisin altına eklenir")
