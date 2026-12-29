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
	_floors(t, g)
	m.update_goal_ui()
	t.ok(g.path_next().is_empty() and m.goal_label.text.begins_with("Şöhret") and not m.goal_open.visible, "hepsi bitince şöhret")

# Son bölüm: katlar. Her adımda beklenen hedef gelir, sonunda yol biter
func _floors(t, g):
	var i = g.interior
	for k in ["gold", "wood", "stone", "grape"]: g.resources[k] = 900000
	var next := func(id): t.ok(g.path_next().get("id", "") == id, "beklenen %s, gelen %s" % [id, g.path_next().get("id", "")])
	next.call("guest3")
	i.begin()
	for n in 6: i.open_next()
	for c in i.GUEST: i.open_cell(c)
	next.call("loft")
	i.raise(1); i.commit()
	next.call("loft")
	g.start_next_week("gift")
	next.call("cellar3")
	i.begin()
	for c in i.CELLAR: i.open_cell(c)
	next.call("deep")
	i.raise(-1); i.commit()
	g.start_next_week("gift")
	next.call("aged")
	i.begin(); i.place(i.VAT, Vector2i(41, 0), 0); i.commit()
	var no: int = i.item_at(Vector2i(41, 0))["no"]
	i.fill_vat(no)
	for n in 2: g.start_next_week("gift")
	t.ok(g.path_progress("aged") == 2, "iki hafta bekledi")
	i.open_vat(no, true)
	t.ok(g.path_progress("aged") == 0, "erken satış sayılmaz")
	i.fill_vat(no)
	for n in 3: g.start_next_week("gift")
	next.call("aged")
	i.open_vat(no, false)
	next.call("loft5")
	i.begin()
	for c in i.LOFT: i.open_cell(c)
	next.call("attic")
	i.raise(2); i.commit()
	g.start_next_week("gift")
	next.call("nobles")
	i.begin()
	for c in [Vector2i(20, 0), Vector2i(20, 1), Vector2i(31, 0), Vector2i(32, 0)]: i.place("oda_konak", c, 0)
	i.commit()
	t.ok(g.path_progress("nobles") == 3, "sabahı bekler")
	g.start_next_week("gift")
	i.begin(); i.put_away(i.item_at(Vector2i(31, 0))["no"]); i.commit()
	t.ok(g.path_progress("nobles") == 4, "oda kalkınca hedef geri gelmez")


# Bütün hedefler bitince hafta sonunda bir kez kutlama gelir
func test_han_tamam(t):
	var m = await t.open_game()
	var g = t.gm()
	g.goal_index = g.GOALS.size()
	m.win_seen = true
	for x in [["road_ready", true], ["stage", 3], ["houses", 14], ["market", true], ["districts", ["bakers", "coopers"]], ["gate", true]]: g.set(x[0], x[1])
	g.army.walls = {"left": false, "middle": false, "right": false}
	for v in g.army.bonds: g.army.bonds[v]["steps"] = 3
	g.army.sofra = true
	t.ok(not g.house_due(), "katlar bitmeden gelmez")
	_floors(t, g)
	t.ok(g.path_next().is_empty() and g.house_due(), "sırası geldi")
	g.week_pending = true
	var week_ui = m.get_node("CanvasLayer").get_children().filter(func(n): return n.has_method("show_house"))[0]
	week_ui.summary_seen = true
	week_ui.next_step()
	await t.frames(3)
	var seen := func(): return m.find_children("*", "Label", true, false).any(func(l): return l.text == "Mahzenden çatıya" and l.is_visible_in_tree())
	t.ok(seen.call(), "kutlama açıldı")
	await t.click("Oynamaya devam et")
	await t.frames(3)
	t.ok(not seen.call() and not g.house_due() and g.stats["marks"].has("han_tamam"), "bir kez")


# Panelin düğmesi ilgili kata götürür
func test_kata_goturur(t):
	var m = await t.open_game()
	var g = t.gm()
	var ui = m.interior_ui
	for n in 600:
		if not ui.busy: break
		await t.process_frame
	g.goal_index = g.GOALS.size()
	m.win_seen = true
	for d in {"road_ready": true, "stage": 3, "houses": 14, "market": true, "districts": ["bakers", "coopers"], "gate": true}: g.set(d, {"road_ready": true, "stage": 3, "houses": 14, "market": true, "districts": ["bakers", "coopers"], "gate": true}[d])
	g.army.walls = {"left": false, "middle": false, "right": false}
	for v in g.army.bonds: g.army.bonds[v]["steps"] = 3
	for k in ["gold", "wood", "stone"]: g.resources[k] = 900000
	var i = g.interior
	i.begin()
	for n in 6: i.open_next()
	for c in i.GUEST + i.CELLAR: i.open_cell(c)
	i.commit()
	for step in [["loft", 0, true], ["aged", -1, false]]:
		m.update_goal_ui()
		t.ok(g.path_next()["id"] == step[0] and m.goal_step.text.begins_with("Katlar"), "hedef %s" % m.goal_label.text)
		m.goal_open.pressed.emit()
		for n in 900:
			if m.inside and not ui.busy and ui.view.level == step[1] and ui.shelf_open == step[2]: break
			await t.process_frame
		await t.frames(2)
		t.ok(m.inside and ui.view.level == step[1] and ui.shelf_open == step[2] and ui.page == 3, "%s: kat %d raf %s" % [step[0], ui.view.level, ui.shelf_open])
		ui.leave()
		for n in 900:
			if not m.inside and not ui.busy: break
			await t.process_frame
		i.begin(); i.raise(1); i.raise(-1); i.commit()
		g.start_next_week("gift")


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
