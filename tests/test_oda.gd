extends RefCounted
# 0.6.1 odalar: kapı, bedel, sıra, oda eşyası, bira saklama, kayıt; kabuk sanat kaynağıyla aynı.

const Interior = preload("res://Scripts/Managers/interior.gd")
const Shell = preload("res://Scripts/View3D/interior_shell.gd")
const SAMPLES := "res://tests/veri/ic_kabuk.json"


func _rich(t, salon := 6):
	t.gm().reset_game()
	for k in ["gold", "wood", "stone"]: t.gm().resources[k] = 50000
	var i = t.gm().interior
	i.begin()
	for n in salon: i.open_next()
	return i


func test_kabuk_kaynakla_ayni(t):
	var rows: Array = JSON.parse_string(FileAccess.get_file_as_string(SAMPLES))
	var seen := {"salon": 0, "yan": 0}
	for row in rows:
		if not seen.has(row["tur"]): continue
		var at := func(list): return list.map(func(c): return Vector2i(c[0], c[1]))
		var opened: Array = at.call(row["acik"])
		var locked: Array = Interior.GROW.filter(func(c): return not c in opened) if row["tur"] == "salon" else []
		var got: Dictionary = Shell.tavern(opened, locked, at.call(row["yan"]) if row["tur"] == "yan" else [])
		var a: Array = got["parts"].map(func(p): return "%s %d %d %d %d" % [p[0], p[1], -25 * p[2], p[3], p[4]])
		var b: Array = row["kabuk"].map(func(p): return "%s %d %d %d %d" % [p[0], p[1], p[2], p[3], p[4]])
		a.sort()
		b.sort()
		seen[row["tur"]] += 1
		t.ok(a == b, "kabuk %s %s: fazla %s eksik %s" % [row["tur"], row.get("yan"), a.filter(func(p): return not p in b).slice(0, 3), b.filter(func(p): return not p in a).slice(0, 3)])
	t.ok(seen["salon"] == 10 and seen["yan"] == 9, "örnek sayısı %s" % seen)


# Kuraldaki duvar, çizilen duvarla her salon ve oda birleşiminde aynı
func test_oda_duvarlari_kabukla_ayni(t):
	var i = _rich(t, 0)
	var bad := []
	var tried := 0
	for a in 64:
		i.cells.assign(range(6).filter(func(b): return a >> b & 1).map(func(b): return Interior.GROW[b]))
		for r in range(0, 64):
			i.rooms.clear()
			var want: Array = range(6).filter(func(b): return r >> b & 1).map(func(b): return (Interior.GUEST + Interior.CELLAR)[b])
			for c in want:
				if i.why_room(c) == "": i.rooms.append(c)
			if i.rooms.size() < want.size(): continue
			tried += 1
			var backs: Dictionary = Shell.tavern(i.cells, [], i.rooms)["backs"]
			for c in i.floor_cells():
				for s in ["w0", "w1"]:
					if i.has_wall(c, s) != backs.has(Shell.j(c) - Vector2i(1 if s == "w0" else 0, 0)): bad.append([i.cells.duplicate(), i.rooms.duplicate(), c, s])
	t.ok(bad.is_empty() and tried > 300, "%d birleşim, farklı: %s" % [tried, bad.slice(0, 2)])


func test_oda_sirasi_ve_bedeli(t):
	var i = _rich(t, 0)
	var g = t.gm()
	t.ok("3" in i.why_open(Vector2i(-1, 0)), "salon büyümeden oda yok: %s" % i.why_open(Vector2i(-1, 0)))
	i.open_cell(Vector2i(3, 0)); i.open_cell(Vector2i(1, 3)); i.open_cell(Vector2i(0, 3))
	t.ok(i.why_open(Vector2i(-1, 0)) == "" and i.why_open(Vector2i(4, 0)) != "", "kiler kapısının önü kapalı")
	t.ok(i.why_open(Vector2i(-2, 0)) != "", "uçtaki hücre önce açılmaz")
	i.open_cell(Vector2i(2, 1))
	var level: int = i.cells.size()
	# taverna_ici_bedel.md bölüm 3: 700/500/200, 1050/300/750, ...
	var want := [[Vector2i(-1, 0), 700, 500, 200], [Vector2i(4, 1), 1050, 300, 750], [Vector2i(-2, 0), 1400, 1000, 400], [Vector2i(5, 0), 1750, 500, 1250], [Vector2i(-2, 1), 2100, 1500, 600], [Vector2i(4, 0), 2450, 700, 1750]]
	for w in want:
		var was: Dictionary = g.resources.duplicate()
		t.ok(i.open_cell(w[0]) and was["gold"] - g.resources["gold"] == w[1] and was["wood"] - g.resources["wood"] == w[2] and was["stone"] - g.resources["stone"] == w[3], "bedel %s" % [w])
	t.ok(i.is_open(Interior.GUEST_GATE) and i.is_open(Interior.CELLAR_GATE) and i.why_place("kasa", Interior.GUEST_GATE, -1, "s0") != "", "kapılar açık ve boş kalır")
	for n in 6: i.undo()
	t.ok(i.rooms.is_empty() and not i.is_open(Interior.GUEST_GATE), "geri alınca kapı da gider")
	i.commit()
	t.ok(g.tavern_level == level, "oda seviye vermez")


func test_oda_esyasi(t):
	var i = _rich(t)
	for c in Interior.GUEST + Interior.CELLAR: i.open_cell(c)
	t.ok(i.why_place("masa_fici", Vector2i(-1, 0)) != "" and i.why_place("yatak", Vector2i(1, 1)) != "" and i.why_place("yatak", Vector2i(4, 0)) != "" and i.why_place("fici_istifi", Vector2i(-1, 0)) != "", "eşya kendi odasına")
	t.ok(i.place("yatak", Vector2i(-1, 0), 0) and i.place("yatak", Vector2i(-2, 0), 0) and i.why_place("yatak", Vector2i(-2, 1)) != "", "en çok iki yatak")
	t.ok(i.why_place("sandik", Vector2i(-1, 0), -1, "s4") != "" and i.place("sandik", Vector2i(-1, 0), 0, "s3"), "yatağın ayak ucuna süs girmez, yanına girer")
	t.ok(i.why_place("kiler_rafi", Vector2i(-1, 0), -1, "w0") != "" and i.place("flama", Vector2i(-1, 0), 0, "w0"), "yatağın arkasına yalnız asılan süs")
	t.ok(i.place("fici_istifi", Vector2i(4, 0), 0) and i.why_place("kasa", Vector2i(4, 0), -1, "s0") != "", "fıçı istifi")
	i.commit()
	t.ok(not i.arranged and i.order_tables().is_empty(), "oda eşyası masa kuralını başlatmaz")
	i.arranged = true
	t.ok(i.order_tables().size() == 2, "sipariş yataktan gelmez")
	var d: Dictionary = JSON.parse_string(JSON.stringify(i.to_save()))
	var again = Interior.new(t.gm())
	again.from_save(d, 6)
	t.ok(JSON.stringify(again.to_save()) == JSON.stringify(i.to_save()), "kaydet ve yükle aynı")
	again.from_save(d, 2)
	t.ok(again.rooms.is_empty() and again.store.get("yatak", 0) == 2 and again.store.get("fici_istifi", 0) == 1, "odasız kalan eşya depoya")
	d.erase("rooms"); d.erase("keep_beer")
	again.from_save(d, 6)
	t.ok(again.rooms.is_empty() and again.keep_beer, "odasız eski kayıt açılır")


func test_fici_istifi_bira_saklar(t):
	var i = _rich(t)
	var g = t.gm()
	i.open_cell(Vector2i(4, 0)); i.open_cell(Vector2i(4, 1))
	var before: int = g.beer_reserve()
	i.place("fici_istifi", Vector2i(4, 0), 0)
	t.ok(g.beer_reserve() == before, "Bitti denmeden saklamaz")
	i.commit()
	t.ok(g.beer_reserve() == before + 40, "bir istif 40 bira saklar")
	i.set_keep_beer(false)
	t.ok(g.beer_reserve() == before, "kapatınca satılır")
	i.set_keep_beer(true)
	i.begin(); i.place("fici_istifi", Vector2i(4, 1), 0); i.commit()
	t.ok(g.beer_reserve() == before + 80, "iki istif 80")


func test_raftan_oda_acilir(t):
	var m = await t.open_game()
	var ui = m.interior_ui
	for n in 600:
		if not ui.busy: break
		await t.process_frame
	for k in ["gold", "wood", "stone"]: t.gm().resources[k] = 50000
	var i = t.gm().interior
	ui.enter(true)
	for n in 600:
		if not ui.busy: break
		await t.process_frame
	await t.click("Odalar")
	ui.room_cards[0][0].pressed.emit()
	await t.frames(2)
	t.ok(ui.picked == ui.NONE, "salon küçükken oda seçilmez")
	for c in [Vector2i(3, 0), Vector2i(2, 1), Vector2i(3, 2)]: i.open_cell(c)
	await t.frames(2)
	for b in [ui.out_btn, ui.fit_btn, ui.side_btn]:
		t.ok(not b.visible or not ui.shelf.get_global_rect().intersects(b.get_global_rect()), "raf düğmeye değmez")
	for r in [0, 1]:
		ui.room_cards[r][0].pressed.emit()
		await t.frames(2)
		t.ok(ui.picked in ui.ROOMS[r][1] and ui.price_title.text == ui.ROOMS[r][0] and ui.price_note.text == "Kapısıyla birlikte", "oda yeri ve bedeli görünür")
		t.ok(ui.picked in ui.view.plots(), "oda arsası çizildi")
		await t.click("Aç")
	t.ok(i.rooms.size() == 2, "iki oda açıldı")
	t.ok(ui.view.barrels.all(func(b): return not b.visible), "kapının önündeki fıçılar kalktı")
	t.ok(ui.view.shell_nodes.keys().filter(func(k): return k.begins_with("gecit_kapi")).size() == 2 and ui.view.room_lights.size() == 2, "iki kapı ve ışık")
	ui.cards["yatak"]["btn"].pressed.emit()
	await t.frames(2)
	t.ok(ui.hold.get("id", "") == "yatak" and ui.hover in Interior.GUEST, "yatak odasında başlar")
	ui.drop()
	ui.cards["fici_istifi"]["btn"].pressed.emit()
	await t.frames(2)
	ui.drop()
	await t.frames(2)
	t.ok(i.items.size() == 4 and ui.view.groups.size() == 5 and not t.paused, "yatak ve istif kondu")
	t.ok(not ui.barrel_btn.visible, "raf açıkken fıçı düğmesi yok")
	await t.click("Bitti")
	await t.frames(3)
	t.ok(ui.barrel_btn.visible and t.gm().beer_reserve() >= 40, "istif bira saklar: %s" % ui.barrel_btn.text)
	t.ok(not ui.barrel_btn.get_global_rect().intersects(ui.fit_btn.get_global_rect()), "düğmeler üst üste binmez")
	ui.barrel_btn.pressed.emit()
	t.ok(not i.keep_beer, "düğme saklamayı kapatır")
	var out := []
	for g in ui.view.groups:
		if g.id in ["yatak", "fici_istifi"]:
			var p: Vector2 = ui.view.cam.unproject_position(g.node.position)
			if not ui.box.get_global_rect().has_point(p): out.append([g.id, p])
	t.ok(out.is_empty(), "odalar ekranda %s" % [out])
