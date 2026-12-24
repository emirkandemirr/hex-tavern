extends RefCounted
# 0.6.1 süsler: yuva kuralı, bedel, geri al, kayıt; raftan alıp köşeye koyma.

const Interior = preload("res://Scripts/Managers/interior.gd")


func _rich(t):
	t.gm().reset_game()
	for k in ["gold", "wood", "stone"]: t.gm().resources[k] = 5000
	return t.gm()


func test_sus_kurali(t):
	var g = _rich(t)
	var i = g.interior
	i.begin()
	var c := Vector2i(0, 1)
	t.ok(i.place("hali", c, 0, "rug") and i.place("masa_fici", c, 0), "halının üstüne masa konur")
	t.ok(i.place("kasa", c, 0, "s0") and i.place("saksi", c, 0, "s3"), "masanın yanında iki süs")
	t.ok(i.why_place("fici", c, -1, "s4") != "" and i.why_place("fici", c, -1, "s0") != "", "üçüncüsü ve dolu köşe olmaz")
	t.ok(i.why_place("fici", c, -1, "big") != "" and i.why_place("masa_uzun", c, -1, "s4") != "", "eşya kendi yuvasına konur")
	t.ok(i.why_place("fici", Interior.entrance(i.cells), -1, "s0") != "", "kapının önü boş")
	t.ok(i.why_place("fici", Vector2i(2, 2), -1, "s5") != "", "sabit saksının köşesi dolu")
	t.ok(g.resources["gold"] == 5000 - 20 - 30 - 10 - 10 and g.resources["wood"] == 5000 - 40 - 60 - 30 and g.resources["stone"] == 5000 - 30, "bedel")
	for n in 4: i.undo()
	t.ok(g.resources["gold"] == 5000 and g.resources["wood"] == 5000 and g.resources["stone"] == 5000 and i.items.size() == 2, "geri al hepsini döndürür")


func test_sus_siparis_kuralini_baslatmaz(t):
	var g = _rich(t)
	var i = g.interior
	i.begin()
	i.place("samdan", Vector2i(0, 1), 0, "s0")
	t.ok(not i.commit() and not i.arranged, "yalnız süs koymak masa kuralını başlatmaz")
	i.arranged = true
	t.ok(i.order_tables().size() == 2, "sipariş süslerden gelmez")


func test_sus_tasinir_ve_kaydedilir(t):
	var g = _rich(t)
	var i = g.interior
	i.begin()
	i.place("kasa", Vector2i(0, 1), 2, "s0")
	i.place("cuval", Vector2i(2, 2), 0, "s3")
	var a: Dictionary = i.item_at(Vector2i(0, 1), "s0")
	t.ok(i.move(a["no"], Vector2i(2, 2), 1, "s3"), "dolu köşeye taşınca yer değişir")
	t.ok(i.item_at(Vector2i(2, 2), "s3")["id"] == "kasa" and i.item_at(Vector2i(0, 1), "s0")["id"] == "cuval", "iki süs yer değişti")
	i.place("hali", Vector2i(2, 2), 0, "rug")
	i.commit()
	var d: Dictionary = JSON.parse_string(JSON.stringify(i.to_save()))
	var again = Interior.new(g)
	again.from_save(d, 0)
	t.ok(JSON.stringify(again.to_save()) == JSON.stringify(i.to_save()), "kaydet ve yükle aynı")
	d["items"].append({"no": 90, "id": "kasa", "q": 2, "r": 2, "slot": "s5", "rot": 0})
	d["items"].append({"no": 91, "id": "kasa", "q": 2, "r": 2, "slot": "s9", "rot": 0})
	again.from_save(d, 0)
	t.ok(again.store.get("kasa", 0) == 2, "bozuk yuvadaki süs depoya gider")


func test_raftan_sus_konur(t):
	var m = await t.open_game()
	for n in 600:
		if not m.interior_ui.busy: break
		await t.process_frame
	for k in ["gold", "wood", "stone"]: t.gm().resources[k] = 5000
	var ui = m.interior_ui
	ui.enter(true)
	for n in 600:
		if not ui.busy: break
		await t.process_frame
	await t.click("Süsler")
	t.ok(ui.cards["kasa"]["btn"].is_visible_in_tree() and not ui.cards["masa_uzun"]["btn"].is_visible_in_tree(), "raf süsleri gösterir")
	for b in [ui.out_btn, ui.fit_btn, ui.side_btn]:
		t.ok(not b.visible or not ui.shelf.get_global_rect().intersects(b.get_global_rect()), "raf düğmeye değmez")
	ui.cards["kasa"]["btn"].pressed.emit()
	await t.frames(2)
	t.ok(ui.hold.get("id", "") == "kasa" and t.paused, "kasa elde, zaman durdu")
	ui.hover = Vector2i(2, 2)
	ui.corner = "s3"
	ui._show_hold()
	t.ok(not ui.help.visible or not ui.help.get_global_rect().intersects(ui.shelf.get_global_rect()), "yardım yazısı rafı örtmez")
	await t.create_timer(0.5).timeout
	var held: Vector3 = ui.view.held.node.position
	t.ok(held.distance_to(ui.Shell.at(Vector2i(2, 2)) + ui.view.slot_at(Vector2i(2, 2), "s3")) < 0.35, "eldeki süs köşede durur")
	ui.drop()
	await t.frames(2)
	var i = t.gm().interior
	t.ok(i.item_at(Vector2i(2, 2), "s3").get("id", "") == "kasa" and not t.paused, "kasa köşeye kondu")
	var g = ui.view.group_at(Vector2i(2, 2), "s3")
	t.ok(g != null and Vector2(g.node.position.x, g.node.position.z).distance_to(Vector2(ui.Shell.at(Vector2i(2, 2)).x, ui.Shell.at(Vector2i(2, 2)).z)) > 0.5, "köşede çizildi")
	ui.corner = "s3"
	ui.near_corner = true
	ui.hover = Vector2i(2, 2)
	ui._click()
	t.ok(ui.hold.get("id", "") == "kasa", "tıklayınca geri ele gelir")
	ui._on_side()
	t.ok(i.store.get("kasa", 0) == 1 and ui.hold.is_empty(), "depoya kalkar")


# Duvar dibinde de her masada en az iki kişilik yer kalır
func test_her_masada_yer_kalir(t):
	var m = await t.open_game()
	for n in 600:
		if not m.interior_ui.busy: break
		await t.process_frame
	var g = t.gm()
	for k in ["gold", "wood", "stone"]: g.resources[k] = 50000
	var ui = m.interior_ui
	ui.enter(true)
	for n in 600:
		if not ui.busy: break
		await t.process_frame
	var i = g.interior
	for no in i.items.map(func(x): return x["no"]): i.put_away(no)
	var tried := 0
	for c in Interior.START:
		if i.why_place("masa_altigen", c) != "": continue
		for a in 6:
			for b in 6:
				var put := 0
				for k in [a, b]:
					if ui._why("kasa", c, -1, "s%d" % k) == "" and i.place("kasa", c, 0, "s%d" % k): put += 1
				if ui._why("masa_altigen", c, -1, "big") == "" and i.place("masa_altigen", c, 0):
					put += 1
					tried += 1
					var seats: Array = ui.view._seats(ui.view.group_at(c), {})
					if seats.size() < 2: t.ok(false, "%s köşe %d %d: %d kişi" % [c, a, b, seats.size()])
				for n in put: i.undo()
	t.ok(tried > 60, "denenen düzen: %d" % tried)
