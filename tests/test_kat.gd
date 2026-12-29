extends RefCounted
# Üst kat (studio/tasarim/katlar.md): çıkma şartı, bir hafta yapım, yerler, üç oda, sabah parası ve sofrası, kayıt, ekran

const Interior = preload("res://Scripts/Managers/interior.gd")
const Shell = preload("res://Scripts/View3D/interior_shell.gd")


func _town(t):
	var g = t.gm()
	g.reset_game()
	for k in ["gold", "wood", "stone"]: g.resources[k] = 200000
	g.stage = 2
	var i = g.interior
	i.begin()
	for n in 6: i.open_next()
	for c in [Vector2i(-1, 0), Vector2i(-2, 1), Vector2i(-2, 0)]: i.open_cell(c)
	return i


func _loft(t):
	var i = _town(t)
	i.raise_loft()
	t.gm().week += 1
	for c in Interior.LOFT: i.open_cell(c)
	return i


func test_kat_cikma(t):
	var i = _town(t)
	var g = t.gm()
	g.stage = 1
	t.ok("kasaba" in i.why_raise(), i.why_raise())
	g.stage = 2
	i.undo()
	t.ok("misafir" in i.why_raise() and not i.raise_loft(), i.why_raise())
	i.open_cell(Vector2i(-2, 0))
	var had: Dictionary = g.resources.duplicate()
	t.ok(i.raise_loft() and g.resources["gold"] == had["gold"] - 6000 and g.resources["wood"] == had["wood"] - 2500 and g.resources["stone"] == had["stone"] - 800, "bedel")
	t.ok(not i.loft_ready() and not i.is_open(Interior.LOFT_FIRST) and i.why_open(Interior.LOFT[0]) != "" and not i.raise_loft(), "yapım sürüyor")
	i.undo()
	t.ok(i.loft_week == 0 and g.resources["gold"] == had["gold"], "geri al")
	i.raise_loft()
	i.commit()
	var done := []
	var on := func(): done.append(1)
	g.loft_done.connect(on)
	g.start_next_week("gift")
	g.loft_done.disconnect(on)
	t.ok(i.loft_ready() and done.size() == 1 and i.is_open(Interior.LOFT_FIRST) and g.stats["marks"].has("ust_kat"), "gelecek hafta hazır")
	i.begin()
	t.ok(i.why_open(Vector2i(23, 0)) != "" and i.why_open(Vector2i(22, 0)) == "", "yanındaki açılmadan uçtaki açılmaz")
	var paid := []
	for c in [Vector2i(22, 0), Vector2i(23, 0), Vector2i(20, 0), Vector2i(20, 1), Vector2i(22, 1)]:
		var was: int = g.resources["gold"]
		t.ok(i.open_cell(c), "açıldı %s" % c)
		paid.append(was - g.resources["gold"])
	t.ok(paid == [3000, 4500, 6000, 7500, 9000], "yer bedelleri %s" % [paid])


func test_oda_kurallari(t):
	var i = _loft(t)
	var a := Vector2i(20, 0)
	t.ok(i.why_place("oda_yolcu", Vector2i(1, 1)) != "" and i.why_place("oda_yolcu", Vector2i(-1, 0)) != "" and i.why_place("oda_yolcu", Interior.LOFT_GATE) != "", "oda yalnız üst katta, sahanlık boş")
	for id in ["masa_altigen", "sahne", "yatak", "fici_istifi", "avize"]:
		t.ok(i.why_place(id, a, -1, i.slots_of(id)[0]) != "", "%s üst kata konmaz" % id)
	t.ok(i.why_place("ocak", a, 0) != "", "ocak üst kata çıkmaz")
	t.ok(i.place("oda_konak", a, 0) and i.lodge_pay("oda_konak", a, i.items) == 500, "çıplak konak")
	var calm: int = i.comfort()
	for d in [["hali", "rug"], ["samdan", "s0"], ["saksi", "s2"], ["samdan", "s3"], ["flama", "w0"]]:
		t.ok(i.place(d[0], a, 0, d[1]), "süs %s" % d[0])
	t.ok(i.noble_decor(a, i.items) == 3 and i.lodge_pay("oda_konak", a, i.items) == 875, "üç süs %d" % i.lodge_pay("oda_konak", a, i.items))
	t.ok(i.place("oda_yatakhane", Vector2i(22, 0), 0) and not i.noisy(a, i.items), "uzak yatakhane duyulmaz")
	i.place("oda_yatakhane", Vector2i(21, 0), 0)
	t.ok(i.noisy(a, i.items) and i.lodge_pay("oda_konak", a, i.items) == 438, "yanında gürültü")
	t.ok(i.place("oda_konak", Vector2i(22, 1), 0) and i.why_place("oda_konak", Vector2i(23, 0)) != "", "en çok iki konak")
	i.commit()
	t.ok(i.comfort() == calm, "üst katın süsü salona sayılmaz")
	t.ok(i.order_tables().size() == 2, "odadan sipariş gelmez")


func test_sabah(t):
	var i = _loft(t)
	var g = t.gm()
	i.place("oda_yatakhane", Vector2i(23, 0), 0)
	i.place("oda_yolcu", Vector2i(21, 0), 0)
	i.place("oda_konak", Vector2i(20, 0), 0)
	i.commit()
	g.resources["wheat"] = 40; g.resources["beer"] = 3; g.resources["wine"] = 2
	var gold: int = g.resources["gold"]
	var got := []
	var on := func(x): got.append(x)
	g.loft_paid.connect(on)
	g.start_next_week("patient")
	g.loft_paid.disconnect(on)
	t.ok(got.size() == 1 and got[0] == {"folk": 6, "gold": 450 + 380 + 500 + 200 + 200, "meals": 2, "missed": 1}, "sabah %s" % [got])
	t.ok(g.resources["wheat"] == 0 and g.resources["beer"] == 3 and g.resources["wine"] == 0 and g.resources["gold"] == gold + 1730, "sofra malı gitti, bira yetmedi")


func test_kat_kaydi(t):
	var i = _loft(t)
	i.place("oda_konak", Vector2i(23, 0), 0)
	i.place("hali", Vector2i(23, 0), 0, "rug")
	i.commit()
	var g = t.gm()
	var d: Dictionary = JSON.parse_string(JSON.stringify(i.to_save()))
	var again = Interior.new(g)
	again.from_save(d, 6)
	t.ok(again.loft == i.loft and again.loft_ready() and again.items.size() == i.items.size() and again.store.is_empty(), "kayıttan aynı")
	d.erase("loft"); d.erase("loft_week")
	again.from_save(d, 6)
	t.ok(not again.loft_ready() and again.store.get("oda_konak", 0) == 1, "katsız eski kayıtta oda depoda")
	# bütün oyun kaydı: hafta, içeriden önce okunmalı
	var m = await t.open_game()
	i = _loft(t)
	i.commit()
	g.week = 9
	i.loft_week = 8
	g.stats["real_time"] = 77.0
	g.mark("deneme")
	m.save_now()
	g.clear()
	var back: Dictionary = g.load_game()
	t.ok(not back.is_empty() and g.interior.loft.size() == 5 and g.interior.loft_ready(), "oyun kaydında kat duruyor: %s" % [g.interior.loft])
	t.ok(g.stats["real_time"] >= 77.0 and g.stats["marks"].has("deneme"), "süre ve dönümler")


func test_kat_duvarlari(t):
	var i = _town(t)
	i.raise_loft()
	t.gm().week += 1
	var bad := []
	for a in 32:
		i.loft.assign(range(5).filter(func(b): return a >> b & 1).map(func(b): return Interior.LOFT[b]))
		var backs: Dictionary = Shell.tavern(i.cells, [], i.rooms, i.hearth, i.loft_floor())["backs"]
		for c in i.floor_cells():
			for s in ["w0", "w1"]:
				if i.has_wall(c, s) != backs.has(Shell.j(c) - Vector2i(1 if s == "w0" else 0, 0)): bad.append([a, c, s])
	t.ok(bad.is_empty(), "kural ve çizim ayrı: %s" % [bad.slice(0, 3)])


func test_kat_ekrani(t):
	var i = _town(t)
	i.commit()
	var m = await t.open_game()
	var ui: Node = null
	for c in m.get_children():
		if c.has_method("climb"): ui = c
	for n in 600:
		if not ui.busy: break
		await t.process_frame
	i = _town(t)
	i.commit()
	ui.enter(true)
	for n in 600:
		if not ui.busy: break
		await t.process_frame
	await t.click("Odalar")
	t.ok(ui.loft_card.visible and not ui.floor_btn.visible and not ui.cards["oda_konak"]["btn"].visible, "kat kartı var, odalar yok")
	ui.loft_card.pressed.emit()
	await t.frames(2)
	t.ok(i.loft_week > 0 and ui.view.stairs_look == "merdiven_iskele" and not ui.loft_card.visible, "iskele kuruldu")
	await t.click("Bitti")
	t.gm().start_next_week("gift")
	await t.frames(2)
	t.ok(ui.view.stairs_look == "merdiven" and ui.floor_btn.visible, "merdiven ve düğme")
	await t.click("Üst kat")
	ui.furnish()
	await t.frames(2)
	t.ok(ui.view.upper and ui.cards["oda_konak"]["btn"].visible and not ui.cards["yatak"]["btn"].visible and not ui.tab_btns[0].visible, "üst katın rafı")
	ui.loft_card.pressed.emit()
	await t.frames(2)
	t.ok(ui.picked in Interior.LOFT and ui.price_title.text == "Üst katı büyüt", "yer seçildi")
	await t.click("Aç")
	ui.cards["oda_yatakhane"]["btn"].pressed.emit()
	await t.frames(2)
	t.ok(ui.hold.get("id", "") == "oda_yatakhane" and Interior.upstairs(ui.hover), "oda üst katta başlar")
	ui.drop()
	await t.frames(2)
	t.ok(i.items.any(func(x): return x["id"] == "oda_yatakhane") and not t.paused, "oda kuruldu")
	for id in Interior.LODGE: t.ok(ui.effect(id).size() == 2, "%s açıklaması" % id)
	var off: Array = ui._here().filter(func(c): return not ui.box.get_global_rect().has_point(ui.view.cam.unproject_position(Shell.at(c))))
	t.ok(off.is_empty(), "yerler ekranda %s" % [off])
	await t.click("Zemin kat")
	t.ok(not ui.view.upper, "indi")
