extends RefCounted
# Taverna içinin görünümü ve arayüzü: v06_sozlesme.md bölüm 7, testler 6-9 (kod-gorunum yazar).

const Fare = preload("res://tests/test_bonus_gorunumu.gd")
const Shell = preload("res://Scripts/View3D/interior_shell.gd")
var fare := Fare.new()


func _open(t) -> Node:
	var m: Node = await t.open_game()
	await _wait(t, m)      # pencere varken açılış perdesi
	for id in ["gold", "wood", "stone"]:
		t.gm().resources[id] = 5000
	return m


func _enter(t, m, with_shelf := false):
	m.interior_ui.enter(with_shelf)
	await _wait(t, m)


func _wait(t, m):
	for i in 600:
		if not m.interior_ui.busy:
			return
		await t.process_frame


func _spot(ui, c: Vector2i) -> Vector2:
	return ui.view.cam.unproject_position(Shell.at(c) + Vector3(0, 0.12, 0))


func _click(t, ui, c: Vector2i):
	await fare.click(t, _spot(ui, c))
	await t.frames(2)


func _press(t, key: int, ctrl := false, cmd := false):
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = key
		e.physical_keycode = key
		e.pressed = down
		e.ctrl_pressed = ctrl
		e.meta_pressed = cmd
		Input.parse_input_event(e)
		await t.frames(2)


# 2D dünyadan ekrana: tavernanın kendi hücresi
func _tavern(m) -> Vector2:
	var n: Node2D = m.get_tree().get_nodes_in_group("base")[0]
	return m.get_canvas_transform() * n.get_node("Sprite2D").global_position


# --- 6: zaman ---
func test_esya_eldeyken_zaman_durur(t):
	var m := await _open(t)
	var ui = m.interior_ui
	await _enter(t, m, true)
	t.ok(m.inside and ui.shelf_open and ui.view.visible and not m.get_node("View3D").visible, "karttan girince içerideyiz, raf açık, harita gizli")
	var w: float = t.gm().week_time
	await t.create_timer(0.2).timeout
	t.ok(t.gm().week_time != w, "raf açıkken hafta akar")
	await _click(t, ui, Vector2i(1, 1))
	t.ok(ui.hold.get("no", 0) == 1 and t.paused, "masa ele alındı, zaman durdu")
	w = t.gm().week_time
	var worker: Vector2 = m.manual_worker.position
	await t.create_timer(0.2).timeout
	t.ok(t.gm().week_time == w and m.manual_worker.position == worker, "eşya eldeyken hafta ve işçi durur")
	await _click(t, ui, Vector2i(2, 2))
	t.ok(ui.hold.is_empty() and not t.paused, "bırakınca sürer")
	t.ok(t.gm().interior.item(1)["c"] == Vector2i(2, 2), "masa taşındı")
	await _click(t, ui, Vector2i(2, 2))
	await _press(t, KEY_ESCAPE)
	t.ok(ui.hold.is_empty() and not t.paused and ui.shelf_open, "Esc yalnız eldekini bırakır")
	await _press(t, KEY_Z, true)
	t.ok(t.gm().interior.item(1)["c"] == Vector2i(1, 1), "Ctrl+Z taşımayı geri alır")
	if OS.get_name() == "macOS":
		await _click(t, ui, Vector2i(1, 1))
		await _click(t, ui, Vector2i(2, 2))
		await _press(t, KEY_Z, false, true)
		t.ok(t.gm().interior.item(1)["c"] == Vector2i(1, 1), "Mac'te Cmd+Z de geri alır")
	await t.click("Dışarı çık")
	await _wait(t, m)
	t.ok(not m.inside and not t.gm().interior.drafting and m.get_node("View3D").visible and not ui.box.visible, "çıkış taslağı bitirir, harita döner")
	t.ok(m.goal_panel.visible and m.build_button.visible and m.orders_panel.position.y > m.goal_panel.position.y, "dış arayüz geri geldi")


func test_hafta_sonu_iceride(t):
	var m := await _open(t)
	var ui = m.interior_ui
	await _enter(t, m, true)
	t.gm().week_time = t.gm().WEEK_LENGTH - 0.05
	for i in 60:
		if t.paused: break
		await t.process_frame
	t.ok(t.paused and t.gm().week_flow_pending(), "hafta sonu ekranı içeride açılır")
	await _click(t, ui, Vector2i(1, 1))
	await _press(t, KEY_ESCAPE)
	t.ok(ui.hold.is_empty() and m.inside and ui.shelf_open, "özet açıkken içerisi girdi almaz")
	for i in 12:      # sıradaki ekranların ilk düğmesine bas
		if not t.paused: break
		var b: Array = t.buttons().filter(func(x): return not ui.box.is_ancestor_of(x) and week_of(m).is_ancestor_of(x))
		if b.is_empty():
			await t.frames(5)
			continue
		b[-1].pressed.emit()
		await t.frames(4)
	t.ok(not t.paused and m.inside and ui.shelf_open and t.gm().interior.drafting, "seçimden sonra oyuncu içeride, zaman akıyor, taslak duruyor")


func week_of(m) -> Node:
	for c in m.get_node("CanvasLayer").get_children():
		if "week_bar" in c:
			return c
	return null


# --- 7: içerideki girdi haritaya geçmez ---
func test_girdi_haritaya_gecmez(t):
	var m := await _open(t)
	var ui = m.interior_ui
	var cam: Camera2D = m.get_node("Camera2D")
	await _enter(t, m)
	var before := [cam.position, cam.zoom, m.unlocked.size(), t.gm().resources["gold"], t.gm().token_hand]
	var goal = m.manual_worker.target_tree
	Input.action_press("ui_right")
	await t.frames(5)
	Input.action_release("ui_right")
	for at in [Vector2(700, 400), Vector2(1200, 300), Vector2(1500, 800), Vector2(500, 900)]:
		await fare.click(t, at)
		for b in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_RIGHT]:
			for down in [true, false]:      # basılı kalan tuş sonraki testleri bozar
				var e := InputEventMouseButton.new()
				e.button_index = b
				e.pressed = down
				e.position = t.root.get_final_transform() * at
				Input.parse_input_event(e)
				await t.frames(1)
		ui.put_back()
	t.ok(before == [cam.position, cam.zoom, m.unlocked.size(), t.gm().resources["gold"], t.gm().token_hand], "kamera, sis, altın ve jeton değişmedi")
	t.ok(is_same(goal, m.manual_worker.target_tree), "oduncu yeni hedef almadı")
	t.ok(not m.hint_label.visible, "harita ipucu görünmez")


func test_taverna_tiki_iceri_sokar(t):
	var m := await _open(t)
	var goal = m.manual_worker.target_tree
	t.ok(m.get_node("View3D").over_tavern(_tavern(m)), "tavernanın hücresi")
	t.ok(not m.get_node("View3D").over_tavern(_tavern(m) + Vector2(400, 0)), "uzağı değil")
	await fare.click(t, _tavern(m))
	await _wait(t, m)
	t.ok(m.inside, "tavernaya tıklayınca içeri girilir")
	t.ok(is_same(goal, m.manual_worker.target_tree), "oduncu tavernaya yürümez")
	await _press(t, KEY_ESCAPE)
	await _wait(t, m)
	t.ok(not m.inside, "Esc dışarı çıkarır")
	t.gm().token_hand = 1
	m.interior_ui.enter()
	t.ok(not m.inside and not m.interior_ui.busy, "elde jeton varken girilmez")
	t.gm().token_hand = 0


# --- 8: tür yazısı, fiş, alışveriş ---
func test_masa_turu_ve_fis(t):
	var m := await _open(t)
	var ui = m.interior_ui
	var it = t.gm().interior
	await _enter(t, m, true)
	var gold: int = t.gm().resources["gold"]
	for c in [Vector2i(1, 0), Vector2i(0, 1)]:
		ui.cards["masa_fici"]["btn"].pressed.emit()
		await fare.move_to(t, _spot(ui, c))
		await t.frames(2)
		var said: String = ui.sign_text.text
		await _click(t, ui, c)
		t.ok(not it.item_at(c).is_empty() and said == ui.KINDS[it.table_kind(c)], "yazan tür konunca aynı: %s" % said)
		t.ok(ui.view.group_at(c) != null, "masa çizildi")
	t.ok(t.gm().resources["gold"] == gold - 60, "iki masa 60 altın")
	ui.cards["masa_uzun"]["btn"].pressed.emit()
	await fare.move_to(t, _spot(ui, Vector2i(2, 0)))
	await t.frames(2)
	await _click(t, ui, Vector2i(2, 0))
	t.ok(not ui.hold.is_empty() and ui.sign_text.text != ui.KINDS["hot"], "ocağın önüne konmaz")
	await _press(t, KEY_ESCAPE)
	var no: int = it.item_at(Vector2i(0, 2))["no"]
	t.gm().orders.append({"item": "wood", "qty": 8, "reward": 90, "left": 100.0, "total": 150.0, "table": no})
	t.gm().orders_changed.emit()
	await t.frames(3)
	var slip: Control = ui.slips.get_child(0) if ui.slips.get_child_count() > 0 else null
	t.ok(slip != null and slip.visible, "masanın sipariş fişi görünür")
	if slip != null:
		var mid := slip.get_global_rect().get_center()
		var at := _spot(ui, Vector2i(0, 2))
		t.ok(absf(mid.x - at.x) < 6.0 and mid.y < at.y and at.y - mid.y < 260.0, "fiş doğru masanın üstünde")
	# depoya kaldır, geri al
	await _click(t, ui, Vector2i(0, 1))
	await t.click("Depoya kaldır")
	t.ok(it.store.get("masa_fici", 0) == 1 and not t.paused and ui.cards["masa_fici"]["stored"].visible, "masa depoda, kartta yazıyor")
	await t.click("Geri al")
	t.ok(it.store.is_empty() and ui.view.group_at(Vector2i(0, 1)) != null, "geri alınca yerine döner")
	await t.click("Bitti")
	t.ok(it.arranged and not it.drafting and not ui.shelf_open, "Bitti masa kuralını başlatır")


func test_hucre_acma(t):
	var m := await _open(t)
	var ui = m.interior_ui
	await _enter(t, m)
	await _click(t, ui, Vector2i(3, 0))
	t.ok(ui.price.visible and ui.price_cost.nums["gold"].text == str(t.gm().interior.next_cost()["gold"]), "arsaya basınca fiyat çıkar")
	await t.click("Aç")
	t.ok(t.gm().interior.is_open(Vector2i(3, 0)) and t.gm().tavern_level == 0 and ui.shelf_open, "hücre açıldı, seviye Bitti'yi bekler")
	t.ok(ui.view.plan["cells"].has(Shell.j(Vector2i(3, 0))), "kabuk büyüdü")
	await t.click("Bitti")
	t.ok(t.gm().tavern_level == 1, "Bitti deyince taverna büyür")


# Oturma ve dönüş kuralları: her dolulukta
func test_oturma(t):
	var m := await _open(t)
	var ui = m.interior_ui
	var it = t.gm().interior
	await _enter(t, m, true)
	while it.open_next(): pass
	var kinds := ["masa_altigen", "masa_uzun", "masa_fici"]
	var n := 0
	for c in it.START + it.cells:
		if it.place(kinds[n % 3], c, n):
			n += 1
	t.ok(it.items.size() == 11, "salon doldu: %d masa" % it.items.size())
	var bad := []
	var sat := 0
	var used := {}
	for g in ui.view.groups:
		var seats: Array = ui.view._seats(g, used)
		var names := seats.map(func(s): return s[1])
		sat += names.filter(func(s): return s != "").size()
		if "patron_b" in names and "villager_b" in names: bad.append("yan yana %s" % g.cell)
		if g.id == "masa_uzun":
			if true in ui.view.walls_of(g.cell) and not g.turn in [0, 3]: bad.append("dönüş %s" % g.cell)
			continue
		for s in seats:
			if s[1] == "patron_b" and ui.view._behind(g.cell, s[0]): bad.append("sepet %s" % g.cell)
			if s[1] == "patron_c" and s[0] in [240, 300]: bad.append("önde %s" % g.cell)
			if s[0] in [60, 120] and true in ui.view.walls_of(g.cell): bad.append("duvarda %s" % g.cell)
	t.ok(bad.is_empty(), "oturma kuralı: %s" % [bad])
	t.ok(sat >= 15, "salon kalabalık: %d kişi" % sat)


# Sonradan eklenen düğüm 2D resmiyle bir kare görünmez: çizimden önce gizlenmiş olmalı
func test_gec_eklenen_dugum(t):
	var m := await _open(t)
	var seen := {}
	var made := []
	t.create_timer(0.05).timeout.connect(func():
		var w = m.worker_scene.instantiate()
		m.world_map.add_child(w)
		w.assigned_job = "wheat"
		w.position = Vector2(300, 300)
		var tree = load("res://Resources/Items/tree.tscn").instantiate()
		m.world_map.add_child(tree)
		tree.position = Vector2(500, 300)
		var tavern: Node = t.get_nodes_in_group("base")[0]
		var s := Sprite2D.new()
		tavern.add_child(s)
		s.texture = load("res://Assets/Art/Hi/guest_a.png") if ResourceLoader.exists("res://Assets/Art/Hi/guest_a.png") else null
		made.append_array([w, tree, s])
		var frame := Engine.get_process_frames()
		var look := func():
			seen["frame"] = Engine.get_process_frames() == frame
			seen["worker"] = w.get_node("Sprite2D").self_modulate.a
			seen["tree"] = tree.get_node("Sprite2D").visible
			seen["guest"] = s.self_modulate.a if s.texture != null else 0.0
		if DisplayServer.get_name() == "headless": look.call_deferred()      # başsızken çizim sinyali yok
		else: RenderingServer.frame_pre_draw.connect(look, CONNECT_ONE_SHOT))
	for i in 30:
		if not seen.is_empty(): break
		await t.process_frame
	t.ok(seen.get("frame", false), "aynı karede bakıldı")
	if seen.is_empty(): return
	t.ok(seen["worker"] == 0.0, "geç eklenen işçi 2D görünmez")
	t.ok(seen["tree"] == false, "geç eklenen kaynak 2D görünmez")
	t.ok(seen["guest"] == 0.0, "geç eklenen misafir 2D görünmez")
	for n in made: n.queue_free()


# İpucu içeride düğmelerin arasına iner: salonu da düğmeleri de örtmez
func test_ipucu_dugmelerin_arasinda(t):
	var m := await _open(t)
	var ui = m.interior_ui
	await _enter(t, m, false)
	m.tips.current = {}
	m.tips.queue.clear()
	m.tips.tip("siparis")
	await t.frames(20)
	var r: Rect2 = m.tips.panel.get_global_rect()
	for b in [ui.out_btn, ui.fit_btn, ui.side_btn]:
		t.ok(not b.is_visible_in_tree() or not r.intersects(b.get_global_rect()), "ipucu düğmeyi örtmez")
	t.ok(r.position.y >= ui.out_btn.get_global_rect().position.y - 12.0, "ipucu düğme sırasında durur: %s" % r)


# Genişletme bulunur: raftaki kart arsayı ve bedelini gösterir, Aç salonu büyütür
func test_raftan_salon_buyur(t):
	var m := await _open(t)
	var ui = m.interior_ui
	var g = t.gm()
	for k in ["gold", "wood", "stone"]: g.resources[k] = 5000
	await _enter(t, m, false)
	await t.click("Döşe ve büyüt")
	t.ok(ui.grow_card.is_visible_in_tree(), "rafta Salonu büyüt var")
	ui.grow_card.pressed.emit()
	await t.frames(2)
	var first: Vector2i = ui.picked
	t.ok(ui.price.visible and first in ui.view_plots(), "arsa ve bedeli göründü")
	t.ok(g.resources["gold"] == 5000, "görmek para harcamaz")
	ui.grow_card.pressed.emit()
	await t.frames(2)
	t.ok(ui.picked != first, "bir daha basınca sıradaki arsa")
	await t.click("Aç")
	await t.click("Bitti")
	t.ok(g.tavern_level == 1, "salon büyüdü")
	for r in [ui.shelf.get_global_rect()]:
		t.ok(not r.intersects(ui.out_btn.get_global_rect()) and not r.intersects(ui.fit_btn.get_global_rect()), "raf düğmelere değmez")
