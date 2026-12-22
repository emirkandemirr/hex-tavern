extends RefCounted
# Çekirdek akış: 2D/3D hizalama, yerleştirme, kayıt gidiş-dönüşü

func test_hizalama(t):
	var m = await t.open_game()
	var v = m.get_node("View3D")
	var worst := 0.0
	for z in [0.5, 1.5, 3.0]:
		m.get_node("Camera2D").zoom = Vector2(z, z)
		await t.frames(3)
		for c in m.tile_map.get_used_cells():
			var a = t.root.get_canvas_transform() * m.tile_map.to_global(m.tile_map.map_to_local(c))
			worst = maxf(worst, a.distance_to(v.cam.unproject_position(v.cell_pos(c))))
	t.ok(worst < 0.5, "2D/3D sapma %f px" % worst)

func test_her_bina_yerlesir(t):
	var m = await t.open_game()
	var g = t.gm()
	for id in m.BUILDINGS:
		for k in ["gold", "wood", "stone"]: g.resources[k] = 5000
		m.placing_id = id
		m.start_placing_building(load(m.BUILDINGS[id]["scene"]))
		var cell = null
		for c in m.tile_map.get_used_cells():
			if m.is_tile_free(m.cell_to_world(c)): cell = c; break
		t.ok(cell != null, "boş hücre yok: " + id)
		if cell == null: return
		m.current_ghost.position = m.cell_to_world(cell)
		var n = m.placed_buildings.size()
		m.place_building()
		t.ok(m.placed_buildings.size() == n + 1, "yerleşmedi: " + id)
		await t.frames(3)
		await t.create_timer(1.2).timeout
		t.ok(not m.is_tile_free(m.cell_to_world(cell)), "hücre hâlâ boş görünüyor: " + id)

func test_kayit_gidis_donus(t):
	var m = await t.open_game()
	var g = t.gm()
	g.resources["gold"] = 1234; g.reputation = 7; g.week = 3; g.tavern_level = 2
	m.do_unlock(m.fog_layer.get_used_cells()[0], "stone")
	m.save_now()
	g.resources["gold"] = 0; g.reputation = 0; g.week = 1; g.tavern_level = 0
	t.change_scene_to_file("res://Scenes/UI/main.tscn")
	await t.frames(6)
	t.ok(g.resources["gold"] == 1234, "altın %d" % g.resources["gold"])
	t.ok(g.reputation == 7 and g.week == 3 and g.tavern_level == 2, "itibar/hafta/seviye")
	t.ok(t.current_scene.unlocked.size() == 1, "açılan bölge")

func test_siparis(t):
	await t.open_game()
	var g = t.gm()
	g.orders = [{"item": "wood", "qty": 5, "reward": 60, "left": 50.0}]
	g.resources["wood"] = 4
	t.ok(not g.fulfill_order(0), "eksik malla teslim edilmemeli")
	g.resources["wood"] = 5
	var gold = g.resources["gold"]
	t.ok(g.fulfill_order(0) and g.resources["gold"] == gold + 60 and g.resources["wood"] == 0, "teslim")
