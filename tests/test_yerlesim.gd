extends RefCounted
# Başlangıç yerleşimi (studio/seviye/harita.md) ve eski yerleşimle açılan kayıtlar
const Kayit = preload("res://tests/test_eski_kayit.gd")
const CELLS = {"Tavern": Vector2i(6, 6), "Tree": Vector2i(4, 5), "Tree2": Vector2i(5, 4), "Tree3": Vector2i(4, 4), "StoneMine": Vector2i(7, 5),
	"WheatFarm": Vector2i(7, 8), "WheatFarm2": Vector2i(6, 8), "DiceTower": Vector2i(8, 5)}
const PLOTS = [Vector2i(5, 5), Vector2i(6, 5), Vector2i(4, 6), Vector2i(5, 6), Vector2i(7, 6), Vector2i(8, 6), Vector2i(4, 7), Vector2i(5, 7), Vector2i(6, 7), Vector2i(7, 7), Vector2i(4, 8), Vector2i(5, 8)]

func overlap(m) -> bool:
	var seen := {}
	for grp in ["resources", "buildings", "base"]:
		for n in m.get_tree().get_nodes_in_group(grp):
			if not n.has_node("Sprite2D"): continue
			var c = m.global_to_cell(n.get_node("Sprite2D").global_position)
			if seen.has(c) and seen[c] != n: return true
			seen[c] = n
	return false

func test_yeni_oyun(t):
	var m = await t.open_game()
	var wm = m.world_map
	for n in CELLS:
		var s: Vector2 = wm.to_local(wm.get_node(n + "/Sprite2D").global_position)
		t.ok(s.distance_to(m.cell_to_world(CELLS[n])) < 1.0, "%s hücresi %s yerine %s (%.1f px)" % [n, CELLS[n], m.world_to_cell(s), s.distance_to(m.cell_to_world(CELLS[n]))])
	t.ok(not overlap(m), "aynı hücrede iki nesne")
	var dirt := 0; var free := 0
	for c in m.tile_map.get_used_cells():
		if m.tile_map.get_cell_source_id(c) != 1:
			dirt += 1
			t.ok(c in PLOTS, "beklenmeyen toprak %s" % c)
		if m.is_tile_free(m.cell_to_world(c)): free += 1
	t.ok(m.tile_map.get_used_cells().size() == 56 and dirt == 12 and free == 48, "hücre %d toprak %d boş %d" % [m.tile_map.get_used_cells().size(), dirt, free])
	# menü açık ve 3 sipariş varken nesneler ve arsalar arayüz altında kalmamalı
	var g = t.gm()
	g.orders.clear()
	for i in 3: g.orders.append({"item": "beer", "qty": 2, "reward": 54, "left": 100.0, "total": 100.0})
	g.orders_changed.emit()
	m.toggle_build_menu()
	await t.create_timer(0.5).timeout
	var ui := []
	for c in m.get_node("CanvasLayer").find_children("*", "Control", true, false):
		if c.is_visible_in_tree() and (c is Panel or c is PanelContainer or c is BaseButton) and c != m.tips.panel: ui.append(c)
	for c in CELLS.values() + PLOTS:
		var p: Vector2 = t.root.get_canvas_transform() * wm.to_global(m.cell_to_world(c))
		t.ok(Rect2(0, 0, 1920, 1080).has_point(p), "%s ekran dışında" % c)
		for u in ui: t.ok(not u.get_global_rect().has_point(p), "%s %s arayüz altında: %s %s" % [c, p, u.name, u.get_global_rect()])
	# yeni oyunun kaydı: taşınan tarladaki jeton kapat-aç sonrası durur
	m.attach_token(wm.get_node("WheatFarm"), 8)
	m.save_now()
	t.ok(JSON.parse_string(FileAccess.get_file_as_string(g.SAVE_PATH))["layout"] == 2, "layout 2 yazılmalı")
	t.change_scene_to_file("res://Scenes/UI/main.tscn")
	await t.frames(6)
	m = t.current_scene
	t.ok(m.layout == 2 and m.token_of(m.get_node("WorldMap/WheatFarm")) != null, "jeton kapat-aç")

func test_eski_yerlesim(t):
	var m = await Kayit.new().load_fixture(t, "save_yerlesim1.json")
	for tur in 2:
		t.ok(m.layout == 1 and t.gm().placed_tokens == 5, "tur %d: jeton %d/5" % [tur, t.gm().placed_tokens])
		t.ok(m.placed_buildings.size() == 2 and not overlap(m), "tur %d: bina kaybı veya çakışma" % tur)
		for r in [["Tree", 6], ["Tree2", 5], ["Tree3", 9], ["WheatFarm", 8], ["WheatFarm2", 10]]:
			var k = m.token_of(m.get_node("WorldMap/" + r[0]))
			t.ok(k != null and k.number == r[1], "tur %d: %s jetonu" % [tur, r[0]])
		for w in m.world_map.get_children():
			if "assigned_job" in w and w.target_tree != null and w.current_state == w.State.MOVING:
				t.ok(w.target_position.distance_to(w.target_tree.global_position + Vector2(0, 50)) < 1.0, "işçi eski yere yürüyor")
		m.save_now()
		t.change_scene_to_file("res://Scenes/UI/main.tscn")
		await t.frames(6)
		m = t.current_scene

func test_isci_kapidan_ise(t):
	var m = await t.open_game()
	for job in ["wood", "wheat", "stone"]:
		m.worker_al(job, 50)
		var w = m.world_map.get_child(-1)
		var p: Vector2 = t.root.get_canvas_transform() * w.get_node("Sprite2D").global_position
		t.ok(Rect2(0, 0, 1920, 1080).has_point(p), "işçi ekran dışında doğdu")
		t.ok(w.global_position.distance_to(w.target_position) / w.speed < 3.0, job + " işçisi 3 sn'de varmalı")
