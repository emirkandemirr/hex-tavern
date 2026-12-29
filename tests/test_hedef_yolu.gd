extends RefCounted
# 0.9.6 Sekiz hedeften sonra köy, kasaba, şehir ve sofra hedefleri

const Town = preload("res://tests/test_kasaba.gd")

func test_yol_sirasi(t):
	var m = await t.open_game()
	var g = t.gm()
	g.path_next()
	t.ok(m.goal_label.text == g.GOALS[0]["text"] and not m.goal_open.visible, "önce ilk sekiz hedef")
	g.goal_index = g.GOALS.size()
	m.win_seen = true
	m.update_goal_ui()
	t.ok(m.goal_label.text == g.PATH[0]["text"] and m.goal_step.text == "Köy 1/3" and m.goal_open.visible, "sonra yol: %s %s" % [m.goal_label.text, m.goal_step.text])
	m.goal_open.pressed.emit()
	t.ok(m.village_board.visible, "düğme köy tahtasını açar")
	m.village_board.toggle()
	g.road_length = 5
	t.ok(g.path_next()["id"] == "road", "işliğe değmeyen uzun yol yetmez")
	# her durumda gösterilecek hedef: [durum, beklenen]
	for d in [
		[{"road_ready": true}, "house3"], [{"houses": 3}, "found1"], [{"stage": 1}, "market"], [{"market": true}, "house7"],
		[{"houses": 7}, "found2"], [{"stage": 2}, "district"], [{"districts": ["bakers", "coopers"]}, "house14"],
		[{"houses": 14}, "found3"], [{"stage": 3}, "gate"], [{"gate": true}, "walls"]]:
		for k in d[0]: g.set(k, d[0][k])
		t.ok(g.path_next()["id"] == d[1], "%s -> %s" % [d, g.path_next()["id"]])
	g.army.envoy = true
	t.ok(g.path_next()["id"] == "envoy", "elçi gelince onun hedefi öne geçer")
	g.army.bonds["taskale"]["steps"] = 1
	t.ok(g.path_next()["id"] == "walls", "anlaşınca sıraya dönülür")
	g.army.walls = {"left": false, "middle": false, "right": true}
	t.ok(g.path_next()["id"] == "friends", "çatlak kol da kurulu sayılır")
	for v in g.army.bonds: g.army.bonds[v]["steps"] = 3
	m.update_goal_ui()
	t.ok(g.path_next().is_empty() and m.goal_label.text.begins_with("Şöhret") and not m.goal_open.visible, "hepsi bitince şöhret")

func test_haber_ve_kayit(t):
	var m = await Town.new().village(t, 6)
	var g = t.gm()
	m.win_seen = true
	await t.frames(3)
	t.ok(m.goal_label.text == "Pazar kur", m.goal_label.text)
	m.tips.queue.clear(); m.tips.current = {}
	Town.new().put_near(m, "market")
	await t.frames(3)
	var said: Array = ([m.tips.current] + m.tips.queue).map(func(n): return n.get("text", ""))
	t.ok(said.count("Hedef tamam: Pazar kur") == 1, "bir kez söyler: %s" % [said])
	t.ok(m.goal_label.text == "7 ev kur" and m.goal_count.text == "6/7", "panel kendiliğinden ilerler: %s %s" % [m.goal_label.text, m.goal_count.text])
	m.save_now()
	t.change_scene_to_file("res://Scenes/UI/main.tscn")
	await t.frames(8)
	m = t.current_scene
	said = ([m.tips.current] + m.tips.queue).map(func(n): return n.get("text", ""))
	t.ok(m.goal_label.text == "7 ev kur" and not said.any(func(s): return s.begins_with("Hedef tamam")), "kayıt aynı hedefte, eski haber yinelenmez: %s" % [said])

# Her hedefin yazısı panele, panel de sipariş fişleriyle işçi düğmesinin arasına sığar
func test_panele_sigar(t):
	var m = await t.open_game()
	var g = t.gm()
	m.world_map.process_mode = Node.PROCESS_MODE_DISABLED
	g.order_cooldown = 1000.0
	m.win_seen = true
	g.goal_index = g.GOALS.size()
	g.orders = []
	for i in 3: g.orders.append({"item": "wheat", "qty": 18, "reward": 236, "left": 150.0, "total": 150.0})
	g.orders_changed.emit()
	for size in [Vector2i(1920, 1080), Vector2i(1280, 720)]:
		t.root.size = size
		m.fit_ui()
		for i in g.PATH.size():
			var p: Dictionary = g.PATH[i]
			m.goal_open.visible = true
			m.set_goal_text(p["text"], p["how"], "%s 3/3" % p["part"], "%d/%d" % [p["target"], p["target"]], 1.0)
			await t.frames(3)
			var r: Rect2 = m.goal_panel.get_global_rect()
			t.ok(r.size.x <= 461 and r.size.y < 200, "%s %s: panel %s" % [size, p["id"], r])
			for c in [m.goal_label, m.goal_how, m.goal_count, m.goal_open]:
				t.ok(r.encloses(c.get_global_rect()), "%s taşıyor: %s" % [p["id"], c.text])
			t.ok(m.goal_bar.size.x > 60, "%s çubuğu dar: %d" % [p["id"], m.goal_bar.size.x])
			var op: Rect2 = m.orders_panel.get_global_rect()
			t.ok(op.position.y >= r.end.y and op.end.y < 822, "%s %s: siparişler %s" % [size, p["id"], op])
	t.root.size = Vector2i(1920, 1080)
