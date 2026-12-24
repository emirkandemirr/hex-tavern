extends RefCounted
# 0.5: kaynak kendi yapısına, yerleşim bonusu, hazır yapılar, işçi bedeli (studio/tasarim/v05_sozlesme.md, studio/seviye/baslangic_v3.md)
const Kayit = preload("res://tests/test_eski_kayit.gd")

func quiet(t) -> Node:
	var m = await t.open_game()
	m.world_map.process_mode = Node.PROCESS_MODE_DISABLED
	t.gm().order_cooldown = 1000.0
	return m

func reopen(t) -> Node:
	t.current_scene.save_now()
	t.paused = false
	t.change_scene_to_file("res://Scenes/UI/main.tscn")
	await t.frames(6)
	t.current_scene.world_map.process_mode = Node.PROCESS_MODE_DISABLED
	return t.current_scene

func put(m, id: String, cell: Vector2i):
	m.try_start_building(id)
	m.current_ghost.position = m.cell_to_world(cell)
	m.place_building()

func depots(m, res: String) -> Array:
	return m.get_tree().get_nodes_in_group("depot_" + res)

func mines(m) -> Array:
	return m.get_tree().get_nodes_in_group("resources").filter(func(r): return r.resource_type == "stone")

func test_baslangic_v3(t):
	var m = await quiet(t)
	var g = t.gm()
	for d in [["lumbermill", "wood", Vector2i(4, 6), Vector2i(3, 5)], ["windmill", "wheat", Vector2i(8, 7), Vector2i(8, 8)], ["blacksmith", "stone", Vector2i(8, 6), Vector2i(7, 5)]]:
		var b = depots(m, d[1])
		t.ok(b.size() == 1 and b[0].get_meta("cell") == d[2] and m.building_bonus(b[0]) == 1 and b[0].get_meta("bonus") == 1, "hazır " + d[0])
		t.ok(m.placement_info(d[0], d[2])["cells"] == [d[3]], "bonusu veren hücre " + d[0])
	for d in [["lumbermill", Vector2i(4, 5), 3], ["lumbermill", Vector2i(4, 3), 2], ["windmill", Vector2i(7, 7), 2], ["windmill", Vector2i(7, 9), 2], ["blacksmith", Vector2i(7, 4), 2], ["windmill", Vector2i(4, 5), 0]]:
		var info = m.placement_info(d[0], d[1])
		t.ok(info["bonus"] == d[2] and info["cells"].size() == d[2] and m.is_tile_free(m.cell_to_world(d[1])), "%s %s: %s" % [d[0], d[1], info])
	t.ok(g.tool_level == 0 and g.goal_progress("blacksmith") == 1 and g.goal_progress("mills") == 0, "hazır demirci taşıma vermez")
	t.ok(m.building_bonus(m.get_node("WorldMap/Tavern")) == 0, "taverna bonusu 0")
	m.attach_token(mines(m)[-1], 5)
	for tur in 2:
		m = await reopen(t)
		t.ok(m.layout == 3 and m.placed_buildings.size() == 3 and mines(m).size() == 2 and g.placed_tokens == 1, "kapat-aç %d: yapı %d ocak %d jeton %d" % [tur, m.placed_buildings.size(), mines(m).size(), g.placed_tokens])
		t.ok(g.building_count.values() == [1, 1, 1] and g.tool_level == 0 and depots(m, "wood").size() == 1, "sayaçlar")
		t.ok(m.world_to_cell(m.token_of(mines(m)[-1]).get_parent().get_node("Sprite2D").global_position - m.world_map.global_position) == Vector2i(8, 4), "jeton (8,4) ocağında")

func test_isci_kendi_yapisina(t):
	var m = await quiet(t)
	var g = t.gm()
	for d in [["wood", "Tree"], ["wheat", "WheatFarm2"], ["stone", "StoneMine"]]:
		var w = m.manual_worker
		for k in ["wood", "wheat", "stone"]: g.resources[k] = 0
		w.go_harvest(m.get_node("WorldMap/" + d[1]))
		var gordu = false
		for i in 4000:
			w._physics_process(0.05)
			if w.current_state == w.State.RETURNING and not gordu:
				gordu = true
				t.ok(w.depo == depots(m, d[0])[0], d[0] + " kendi yapısına gitmeli")
			if g.resources[d[0]] > 0: break
		t.ok(gordu and g.resources[d[0]] == 2 and g.resources.values().max() <= 500, "%s: 1 yük + 1 bonus, %s" % [d[0], g.resources])
		t.ok(w.global_position.distance_to(depots(m, d[0])[0].global_position + g.DEPOT_DOOR) < 6.0, "kapıda teslim")

# İkinci yapı: kaynağa yakın olanı seçilir; bonus o yapının komşusundan gelir ve en çok 3
func test_en_yakin_yapi_ve_bonus(t):
	var m = await quiet(t)
	var g = t.gm()
	for k in ["gold", "wood", "stone"]: g.resources[k] = 5000
	put(m, "lumbermill", Vector2i(4, 5))
	var yeni = depots(m, "wood")[-1]
	t.ok(yeni.get_meta("bonus") == 3 and m.building_bonus(yeni) == 3 and g.goal_progress("mills") == 1, "+3 yeri")
	var w = m.manual_worker
	for d in [["Tree2", yeni], ["Tree", null]]:
		w.tasinan_kaynak_turu = "wood"
		w.depo_sec(m.get_node("WorldMap/" + d[0]).global_position)
		var best = depots(m, "wood").reduce(func(a, b): return a if a.global_position.distance_to(m.get_node("WorldMap/" + d[0]).global_position) <= b.global_position.distance_to(m.get_node("WorldMap/" + d[0]).global_position) else b)
		t.ok(w.depo == best and (d[1] == null or w.depo == d[1]), d[0] + " en yakın kereste")
	w.tasinan_miktar = 2; w.depo = yeni; g.resources["wood"] = 0
	w.on_arrival("base")
	t.ok(g.resources["wood"] == 5, "2 yük + 3 bonus: %d" % g.resources["wood"])
	m.get_node("WorldMap/Tree2").amount_left = 0
	t.ok(m.building_bonus(yeni) == 3, "tükenmiş kaynak komşu sayılır")
	g.resources["wood"] = 5000
	put(m, "windmill", Vector2i(7, 7))
	t.ok(g.goal_progress("mills") == 2, "ikinci değirmen ve kereste")
	# bölge açılınca bonus yenilenir, 3'ü geçmez
	put(m, "windmill", Vector2i(7, 9))
	var deg = depots(m, "wheat")[-1]
	for c in [Vector2i(7, 10), Vector2i(8, 10)]:
		t.ok(m.fog_layer.get_cell_source_id(c) != -1 and c in m.tile_map.get_surrounding_cells(Vector2i(7, 9)), "%s sisli komşu olmalı" % c)
		m.do_unlock(c, "wheat")
		t.ok(deg.get_meta("bonus") == 3, "açılan tarla sayılmalı, tavan 3: %d" % deg.get_meta("bonus"))
	t.ok(m.placement_info("windmill", Vector2i(7, 9))["cells"].size() == 4, "dört komşu, bonus 3")
	m = await reopen(t)
	t.ok(depots(m, "wheat")[-1].get_meta("bonus") == 3 and depots(m, "wood")[-1].get_meta("bonus") == 3, "kapat-aç bonusu")

func test_yapi_yoksa_taverna(t):
	var m = await quiet(t)
	depots(m, "wood")[0].remove_from_group("depot_wood")
	var w = m.manual_worker
	w.yuk_ver("wood", 2)
	w._physics_process(0.01)
	t.ok(w.depo == w.home_base, "kereste yoksa taverna")
	t.gm().resources["wood"] = 0
	w.on_arrival("base")
	t.ok(t.gm().resources["wood"] == 2, "tavernada bonus yok")

func test_toplama_suresi(t):
	var m = await quiet(t)
	var g = t.gm()
	var w = m.manual_worker
	var r = m.get_node("WorldMap/Tree")
	w.go_harvest(r)
	w.global_position = w.target_position
	w._physics_process(0.01)
	t.ok(w.current_state == w.State.HARVESTING and w.tasinan_miktar == 0 and r.amount_left == 9, "varışta miktar ayrılır")
	var sure := 0.0
	while w.current_state == w.State.HARVESTING and sure < 20.0:
		w._physics_process(0.05); sure += 0.05
	t.ok(absf(sure - g.DAY_HARVEST * g.HARVEST_TIME["wood"]) < 0.11 and w.tasinan_miktar == 1, "toplama %f sn" % sure)
	# toplarken gelen emir ayrılan miktarı yutmaz
	w.tasinan_miktar = 0; w.tasinan_kaynak_turu = ""
	w.go_harvest(r); w.global_position = w.target_position; w._physics_process(0.01)
	w.go_harvest(m.get_node("WorldMap/WheatFarm"))
	t.ok(w.tasinan_miktar == 1 and w.tasinan_kaynak_turu == "wood" and w.current_state == w.State.RETURNING, "yarım iş")
	# demircinin aleti süreyi kısaltır; eski kayıttaki yüksek seviye taşmaz
	var once := INF
	for lv in 4:
		g.tool_level = lv
		w.tasinan_miktar = 0; w.tasinan_kaynak_turu = ""; r.amount_left = 10
		w.go_harvest(r); w.global_position = w.target_position; w._physics_process(0.01)
		sure = 0.0
		while w.current_state == w.State.HARVESTING and sure < 20.0:
			w._physics_process(0.05); sure += 0.05
		t.ok(absf(sure - g.DAY_HARVEST * g.HARVEST_TIME["wood"] * g.HARVEST_TOOL[lv]) < 0.11 and sure < once and w.tasinan_miktar == 1 + lv, "alet %d: %.2f sn, %d yük" % [lv, sure, w.tasinan_miktar])
		once = sure
	g.tool_level = 7
	t.ok(g.harvest_time("wood") == g.DAY_HARVEST * g.HARVEST_TIME["wood"] * g.HARVEST_TOOL[-1], "alet üst sınırı")
	g.tool_level = 0
	t.ok("daha hızlı toplar" in m.info_text("blacksmith"), "demirci açıklaması")

func test_isci_bedeli(t):
	var m = await quiet(t)
	var g = t.gm()
	g.resources["gold"] = 100000
	var son := 0
	for i in 40:
		var fee = g.worker_cost()
		t.ok(fee >= son and fee % 5 == 0 and (g.workers_total > g.WORKER_FLAT or fee == 50), "%d işçide bedel %d" % [g.workers_total, fee])
		t.ok(m.worker_info[m.farmer_button]["cost"].find_children("*", "Label", true, false).any(func(l): return l.text == str(fee)), "düğmede güncel bedel %d" % fee)
		var gold = g.resources["gold"]
		m.worker_al("wheat")
		t.ok(g.resources["gold"] == gold - fee, "ödenen bedel")
		son = fee
	t.ok(son > 300, "43 işçide bedel artmış olmalı: %d" % son)
	g.resources["gold"] = g.worker_cost() - 1
	var n = g.workers_total
	m.worker_al("wood")
	t.ok(g.workers_total == n and g.resources["gold"] == g.worker_cost() - 1, "parasız işçi alınmaz")
	g.resources["gold"] = 5000
	m = await reopen(t)
	t.ok(g.workers_total == n and g.worker_cost() > son, "bedel kayıttan sonra da işçi sayısından gelir")

# 0.4.1'de botla oynanmış gerçek kayıt (layout 2): kaynak yerleri, yapılar, para, işçi ve bölge aynı kalır
func test_eski_kayit_layout2(t):
	var m = await Kayit.new().load_fixture(t, "save_yerlesim2.json")
	var g = t.gm()
	for tur in 2:
		t.paused = false
		m.world_map.process_mode = Node.PROCESS_MODE_DISABLED
		t.ok(m.layout == 2 and g.resources["gold"] == 4404 and g.workers_total == 12 and m.unlocked.size() == 15, "tur %d: altın %d işçi %d bölge %d" % [tur, g.resources["gold"], g.workers_total, m.unlocked.size()])
		t.ok(m.placed_buildings.size() == 7 and g.placed_tokens == 10 and g.tool_level == 3 and g.goal_index == 8, "tur %d: yapı %d jeton %d" % [tur, m.placed_buildings.size(), g.placed_tokens])
		t.ok(m.global_to_cell(m.get_node("WorldMap/Tree/Sprite2D").global_position) == Vector2i(4, 5) and m.global_to_cell(m.get_node("WorldMap/WheatFarm2/Sprite2D").global_position) == Vector2i(6, 8), "kaynaklar yerinde")
		t.ok(g.building_count == {"blacksmith": 3, "windmill": 2, "lumbermill": 2} and depots(m, "wood").size() == 2, "sayaçlar %s" % g.building_count)
		m.save_now()
		t.change_scene_to_file("res://Scenes/UI/main.tscn")
		await t.frames(6)
		m = t.current_scene
	t.paused = false

# Bonus görünümü gerçek hesapla
func test_gercek_bonus_gorunumu(t):
	var m = await t.open_game()
	var ui = m.get_node("View3D/PlacementUI")
	m.placing_id = "lumbermill"
	m.start_placing_building(load(m.BUILDINGS["lumbermill"]["scene"]))
	m.set_process(false)
	for d in [[Vector2i(4, 5), 3], [Vector2i(4, 3), 2], [Vector2i(6, 9), 0]]:
		m.current_ghost.position = m.cell_to_world(d[0])
		await t.frames(3)
		t.ok(ui.sign_box.visible and ui.sign_num.text == "+%d" % d[1] and ui.rings.multimesh.instance_count == d[1], "%s: %s" % [d[0], ui.sign_num.text])
	m.cancel_building()
	m.set_process(true)

# Üst sırada kurulan yapı kirişin arkasında kalmasın; kamera haritadan çıkmasın
func test_kamera(t):
	var m = await quiet(t)
	var g = t.gm()
	for k in ["gold", "wood", "stone"]: g.resources[k] = 5000
	var cam: Camera2D = m.get_node("Camera2D")
	var start := cam.position
	put(m, "windmill", Vector2i(6, 5))
	await t.create_timer(0.7).timeout
	t.ok(cam.position == start, "orta sırada kamera oynamamalı %s -> %s" % [start, cam.position])
	put(m, "windmill", Vector2i(6, 2))
	await t.create_timer(0.7).timeout
	await t.frames(2)
	var roof: float = (t.root.get_canvas_transform() * m.world_map.to_global(m.cell_to_world(Vector2i(6, 2)) - Vector2(0, m.ROOF))).y
	t.ok(roof >= 189.0 and roof < 260.0 and cam.position.x == start.x, "çatı ekranda y=%.0f" % roof)
	var moved := cam.position
	m = await reopen(t)
	t.ok(m.get_node("Camera2D").position == start and moved != start, "kayıt açılırken kamera kaymamalı")
	cam = m.get_node("Camera2D")
	for d in [["ui_up", "y", cam.MIN_POS.y], ["ui_down", "y", cam.MAX_POS.y], ["ui_left", "x", cam.MIN_POS.x], ["ui_right", "x", cam.MAX_POS.x]]:
		Input.action_press(d[0])
		for i in 200: cam._process(0.05)
		Input.action_release(d[0])
		t.ok(absf(cam.position[d[1]] - d[2]) < 0.5, "%s sınırı: %s" % [d[0], cam.position])
	g.resources["gold"] = 9000
	cam.position = start
	var ust = m.fog_layer.get_used_cells().filter(func(c): return c.y == 1)[0]
	m.try_unlock(ust)
	await t.create_timer(0.7).timeout
	t.ok(cam.position.y < start.y and cam.position.y >= cam.MIN_POS.y, "açılan üst bölge görünmeli")
