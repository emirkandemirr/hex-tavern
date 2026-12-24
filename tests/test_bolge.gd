extends RefCounted
# Bölge açma: kalıcı içerik, iz, kötü şans koruması, maliyet (studio/seviye/genisleme.md C3)

func test_karma_vektorleri(t):
	var m = await t.open_game()
	for v in [[6, 10, 1, 164618246], [5, 10, 1, 858096776], [2, 3, 12345, 1323029027], [12, 11, 2147483647, 1434537588], [0, 0, 0, 0]]:
		m.map_seed = v[2]
		var h = m.cell_hash(Vector2i(v[0], v[1]))
		t.ok(h == v[3], "(%d,%d),%d -> %d, beklenen %d" % [v[0], v[1], v[2], h, v[3]])

func test_sira_bagimsiz(t):
	var m = await t.open_game()
	m.map_seed = 77
	var cells = m.fog_layer.get_used_cells().slice(0, 5)
	var first := {}
	for order in [cells, [cells[4], cells[2], cells[0], cells[3], cells[1]]]:
		m.unlocked.clear()
		for c in order:
			var tr_ = m.cell_trace(c)
			var got = m.roll_resource(c)
			t.ok(tr_ == first.get(c, tr_) and (got == "" or got == m.cell_type(c)), "%s sıraya bağlı" % c)
			first[c] = tr_
			m.unlocked.append([c.x, c.y, got])

func test_kotu_sans_korumasi(t):
	var m = await t.open_game()
	var cells = m.fog_layer.get_used_cells()
	var bad := 0; var empty := 0
	for s in 200:
		m.map_seed = s * 7919 + 3
		m.unlocked.clear()
		for i in 20:
			var c = cells[(i * 7 + s) % cells.size()]
			var got = m.roll_resource(c)
			if got == "":
				empty += 1
				if i == 0 or m.unlocked[-1][2] == "": bad += 1
			m.unlocked.append([c.x, c.y, got])
	t.ok(bad == 0 and empty > 400 and empty < 1600, "üst üste boş %d, toplam boş %d/4000" % [bad, empty])

func test_maliyet(t):
	var m = await t.open_game()
	m.world_map.process_mode = Node.PROCESS_MODE_DISABLED
	var g = t.gm()
	for p in [[0, 80], [4, 280], [5, 340], [6, 400], [99, 5980]]:
		m.unlocked.resize(p[0])
		m.unlocked.fill([0, 0, "wood"])
		t.ok(m.unlock_cost() == p[1], "%d bölgede %d" % [p[0], m.unlock_cost()])
	m.unlocked.clear()
	g.resources["gold"] = 500
	for i in 2:
		var c = m.fog_layer.get_used_cells()[3]
		var h = m.hint_text(c, null)
		var had = m.cell_trace(c)
		m.try_unlock(c)
		var got = m.unlocked[-1][2]
		if m.TRACE_ON:
			t.ok(m.TRACE_NAMES[had] in h and (got == had or (got == "" and "boş çıkabilir" in h)), "ipucu '%s', çıkan '%s'" % [h, got])
			t.ok(("Kesin" in h) == (i == 0 or m.unlocked[0][2] == ""), "Kesin yazısı: " + h)
		t.ok(m.cell_trace(c) == "", "açılmış hücrede iz olmamalı")
	t.ok(g.resources["gold"] == 500 - 80 - 130, "altın %d" % g.resources["gold"])

func test_eski_kayit_tohumu(t):
	var g = t.gm()
	g.reset_game()
	var f = FileAccess.open(g.SAVE_PATH, FileAccess.WRITE)
	f.store_string('{"resources":{"gold":5000},"unlocked":[[2,2,"wood"],[3,2,""]]}')
	f.close()
	t.change_scene_to_file("res://Scenes/UI/main.tscn")
	await t.frames(6)
	var m = t.current_scene
	t.ok(m.unlocked.size() == 4 and m.unlocked[2][2] == "wood" and m.unlocked[3][2] == "" and m.unlock_cost() == 180, "açık bölgeler değişmemeli, hediye göl ve av fiyatı artırmaz: %d" % m.unlock_cost())
	t.ok(m.luck_protected(), "boştan sonra koruma")
	var s = m.map_seed
	m.try_unlock(m.fog_layer.get_used_cells()[0])
	t.ok(m.unlocked.size() == 5 and m.unlocked[4][2] != "", "sonraki bölge boş çıkmamalı")
	m.save_now()
	var m_wild: Dictionary = m.wild.duplicate()
	t.change_scene_to_file("res://Scenes/UI/main.tscn")
	await t.frames(6)
	t.ok(t.current_scene.map_seed == s and t.current_scene.unlocked.size() == 5 and t.current_scene.wild == m_wild, "tohum kaydedilmeli")
