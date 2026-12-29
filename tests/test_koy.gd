extends RefCounted
# 0.8.0 Köy: taş yol, evler, nüfus, kuruluş şöleni (studio/seviye/sehir.md)

func quiet(t) -> Node:
	var m = await t.open_game()
	m.world_map.process_mode = Node.PROCESS_MODE_DISABLED
	t.gm().order_cooldown = 1000.0
	t.gm().orders = []
	t.gm().goal_index = t.gm().GOALS.size()
	t.gm().resources.merge({"gold": 5000, "wood": 5000, "stone": 5000, "beer": 100}, true)
	return m

func free_near(m, id: String) -> Vector2i:
	for c in m.tile_map.get_used_cells():
		if m.is_tile_free(m.cell_to_world(c)) and m.village.why(id, c) == "":
			return c
	return Vector2i(-99, -99)

func put(m, id: String, c: Vector2i):
	m.village.start(id)
	if m.current_ghost == null: return
	m.current_ghost.position = m.cell_to_world(c)
	m.place_building()
	if m.current_ghost != null: m.cancel_building()

# (5,7) (4,7) (3,7): kereste (4,6)'ya değer
func road(m) -> Array:
	return [Vector2i(5, 7), Vector2i(4, 7), Vector2i(3, 7)]

func test_yol_ve_ev(t):
	var m = await quiet(t)
	var g = t.gm()
	var v = m.village
	var stone: int = g.resources["stone"]
	for c in road(m):
		t.ok(m.is_tile_free(m.cell_to_world(c)), "boş %s" % c)
	put(m, "road", Vector2i(3, 7))
	t.ok(v.roads.is_empty() and g.resources["stone"] == stone, "tavernadan kopuk yol döşenmez")
	v.start("road")
	m.current_ghost.position = m.cell_to_world(Vector2i(3, 7))
	m.cancel_building()
	t.ok(m.is_tile_free(m.cell_to_world(Vector2i(3, 7))), "vazgeçilen hayalet hücreyi kapatmaz")
	put(m, "house", Vector2i(3, 7))
	t.ok(v.houses.is_empty(), "yolsuz ev kurulmaz")
	for c in road(m): put(m, "road", c)
	t.ok(v.roads.size() == 3 and v.linked.size() == 3 and g.resources["stone"] == stone - 3 * g.road_cost()["stone"], "yol döşendi %s" % [v.linked])
	t.ok(g.road_ready, "yol işliğe değdi")
	t.ok(not m.is_tile_free(m.cell_to_world(Vector2i(4, 7))), "yola yapı kurulmaz")
	v.start("road")
	v.lift_road(Vector2i(4, 7))
	m.cancel_building()
	t.ok(g.resources["stone"] == stone - 2 * g.road_cost()["stone"] and v.linked.size() == 1 and not g.road_ready, "sökülen yol taşı geri verir, bağ kopar")
	put(m, "road", Vector2i(4, 7))
	var pay: int = g.worker_cost()
	g.workers_total = 20
	var full: int = g.worker_cost()
	for i in 3: put(m, "house", free_near(m, "house"))
	t.ok(v.houses.size() == 3 and g.houses == 3 and g.population() == 9, "üç ev, dokuz kişi")
	t.ok(g.worker_cost() < full and g.worker_cost(0) == full, "ev işçi bedelini düşürür %d < %d" % [g.worker_cost(), full])
	put_blocked(t, m)
	var h: Dictionary = v.houses[0]
	var was: Vector2i = h["cell"]
	var wood: int = g.resources["wood"]
	v.pick(h)
	m.cancel_building()
	t.ok(h["cell"] == was and m.world_to_cell(h["node"].position) == was and m.current_ghost == null, "vazgeçince ev yerinde")
	v.pick(h)
	var to := free_near(m, "house")
	m.current_ghost.position = m.cell_to_world(to)
	m.place_building()
	t.ok(h["cell"] == to and g.resources["wood"] == wood and v.houses.size() == 3, "ev bedava taşınır")
	t.ok(v.walk().size() == 3, "misafir yoldan yürür")

func put_blocked(t, m):
	m.village.start("house")
	t.ok(m.current_ghost == null and t.gm().house_limit() == 3, "şölenden önce dördüncü ev yok")

# Satır yenilenirken gizlenip gösterilirse o an basılı düğmenin tıklaması kaybolur
func test_basiliyken_yenilenen_dugme(t):
	var m = await quiet(t)
	m.village_board.toggle()
	await t.frames(3)
	var b: Button = m.village_board.rows["road"]["btn"]
	for c in b.pressed.get_connections(): b.pressed.disconnect(c["callable"])
	var n := [0]
	b.pressed.connect(func(): n[0] += 1)
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT; e.pressed = down
		e.position = b.get_global_rect().get_center(); e.global_position = e.position
		t.root.push_input(e, true)
		t.gm().resource_changed.emit("wood", 1)      # basılıyken işçi mal getirdi
		await t.frames(3)
	t.ok(n[0] == 1, "tek tık yeter: %d" % n[0])

func test_yer_yoksa_nedeni(t):
	var m = await quiet(t)
	t.gm().add_resource("gold", 5000); t.gm().add_resource("wood", 500); t.gm().add_resource("stone", 500)
	m.tips.notify("Tüccar geldi.")
	m.village.start("house")      # hiç yol yok
	t.ok(m.current_ghost == null, "konamayacak yapı ele alınmaz")
	var said: Array = m.tips.queue.map(func(q): return q["text"]) + [m.tips.current.get("text", "")]
	t.ok(m.tips.current.get("kind", "") == "hata", "hata sıra beklemez")
	t.ok(said.any(func(s): return "yolun ya da başka bir evin" in s), "nedeni söylenir: %s" % [said])

func test_kurulus(t):
	var m = await quiet(t)
	var g = t.gm()
	t.ok(g.give_founding() == 0 and g.stage == 0, "işler bitmeden bira verilmez")
	for c in road(m): put(m, "road", c)
	for i in 3: put(m, "house", free_near(m, "house"))
	g.resources["beer"] = 25
	g.orders = [{"item": "beer", "qty": 4, "reward": 30, "left": 60.0, "total": 70.0, "table": -1, "kind": "bar", "round": 1}]
	t.ok(g.give_founding() == 21 and g.resources["beer"] == 4 and g.founding == 21, "masanın birası kalır")
	g.orders = []
	t.ok(g.give_founding() == 4 and g.founding == 25, "masa kalkınca o da verilir")
	m.village_board._press("feast")
	g.resources["beer"] = 6
	t.ok(g.founding_hold and g.portions("beer") == 0 and g.founding_room() == 6, "biriktirirken bira masaya gitmez")
	m.village_board._press("feast")
	t.ok(g.founding == 31 and g.founding_hold, "biriken verilir, ayırma sürer")
	g.resources["beer"] = 90
	m.village_board.toggle()
	await t.frames(3)
	t.ok(m.village_board.rows["feast"]["btn"].visible, "tahtada bira düğmesi")
	m.village_board.rows["feast"]["btn"].pressed.emit()
	t.ok(g.stage == 1 and g.resources["beer"] == 61, "60 bira tamam: köy oldu")
	t.ok(g.house_limit() == 10, "yeni evler açıldı")
	put(m, "house", free_near(m, "house"))
	t.ok(g.houses == 4 and g.house_cost()["wood"] > 168 * g.seasons.mult("build"), "sonraki ev pahalanır %s" % [g.house_cost()])
	await t.frames(3)
	m.save_now()
	var roads: Array = m.village.roads.keys()
	var cells: Array = m.village.houses.map(func(h): return h["cell"])
	g.stage = 0
	t.change_scene_to_file("res://Scenes/UI/main.tscn")
	await t.frames(6)
	m = t.current_scene
	t.ok(g.stage == 1 and g.houses == 4 and g.road_ready, "aşama ve sayılar kayıttan")
	t.ok(m.village.roads.keys() == roads and m.village.houses.map(func(h): return h["cell"]) == cells, "yerler kayıttan")
	g.reset_game()
	t.ok(g.stage == 0 and g.houses == 0 and g.founding == 0, "yeni oyun handan başlar")

func test_arayuz(t):
	var m = await t.open_game()
	var g = t.gm()
	await t.frames(3)
	t.ok(not g.village_open() and not m.village_row.visible, "başta köy kartları yok")
	g.goal_index = g.GOALS.size()
	m.refresh_build_buttons()
	t.ok(m.village_row.visible, "hedefler bitince yol ve ev kartı gelir")
	m.toggle_build_menu()
	await t.create_timer(0.5).timeout
	var scr: Rect2 = m.get_viewport().get_visible_rect()
	for b in [m.road_button, m.house_button]:
		t.ok(scr.encloses(b.get_global_rect()), "kart ekranda %s" % b.get_global_rect())
	t.ok(not m.road_button.get_global_rect().intersects(m.btn_build_blacksmith.get_global_rect()), "sıralar üst üste binmez")
	m.toggle_build_menu()
	await t.create_timer(0.5).timeout
	t.ok(m.menu_shelf.get_global_rect().position.y >= scr.size.y, "kapanınca raf gizlenir %s" % m.menu_shelf.get_global_rect())
	m.village_board.toggle()
	await t.frames(3)
	t.ok(scr.encloses(m.village_board.get_global_rect()), "tahta sığar")
