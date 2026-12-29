extends RefCounted
# Çatı katı ve mahzen (studio/tasarim/katlar.md dilim 2): şart, oda ve fıçı kuralı, yıllanan şarap, kayıt, ekran

const Interior = preload("res://Scripts/Managers/interior.gd")
const Shell = preload("res://Scripts/View3D/interior_shell.gd")


func _city(t):
	var g = t.gm()
	g.reset_game()
	for k in ["gold", "wood", "stone", "grape"]: g.resources[k] = 500000
	g.stage = 3
	var i = g.interior
	i.begin()
	for n in 6: i.open_next()
	for c in Interior.GUEST + Interior.CELLAR: i.open_cell(c)
	return i


func _all(t):
	var i = _city(t)
	i.raise(1)
	i.raise(-1)
	t.gm().week += 1
	for c in Interior.LOFT + Interior.FLOOR[-1]["plots"]: i.open_cell(c)
	i.raise(2)
	t.gm().week += 1
	for c in Interior.FLOOR[2]["plots"]: i.open_cell(c)
	return i


func test_sartlar(t):
	var i = _city(t)
	var g = t.gm()
	g.stage = 2
	t.ok("şehir" in i.why_raise(2) and "şehir" in i.why_raise(-1) and i.why_raise(1) == "", "çatı ve mahzen şehir ister")
	g.stage = 3
	t.ok("üst kat" in i.why_raise(2) and i.why_raise(-1) == "", "çatı üst katı bekler")
	i.raise(1)
	g.week += 1
	t.ok("yerlerini" in i.why_raise(2), "üst kat dolmadan çatı yok")
	var had: int = g.resources["gold"]
	t.ok(i.raise(-1) and g.resources["gold"] == had - 12000 and not i.floor_ready(-1), "mahzen bedeli")
	i.undo()
	t.ok(i.built[-1] == 0 and g.resources["gold"] == had and i.built[1] > 0, "geri al yalnız mahzeni")
	i = _all(t)
	for n in Interior.FLOOR:
		t.ok(i.floor_ready(n) and i.annex_plots(n).is_empty() and i.floor_tiles(n).size() == i.annex[n].size() + Interior.FLOOR[n]["first"].size() + 1, "kat %d tamam" % n)
		for c in i.floor_tiles(n): t.ok(Interior.floor_of(c) == n, "%s kat %d" % [c, n])


func test_yerler(t):
	var i = _all(t)
	var up := Vector2i(31, 0)
	var deep := Vector2i(41, 0)
	t.ok("ranza" in i.why_place("oda_yatakhane", up), "çatıya ranza sığmaz")
	for c in [Vector2i(20, 0), Vector2i(20, 1), up, Vector2i(32, 0)]: t.ok(i.place("oda_konak", c, 0), "konak %s" % c)
	t.ok(i.why_place("oda_konak", Vector2i(30, 1)) != "" and i.why_place("oda_konak", Vector2i(23, 0)) != "", "kat başına iki konak")
	t.ok(i.night(1)[0] == 2 and i.night(2)[0] == 2, "misafir kata göre")
	t.ok(i.place("mahzen_fici", deep, 0) and i.why_place("mahzen_fici", Vector2i(4, 0)) != "" and i.why_place("oda_yolcu", Vector2i(40, 0)) != "", "fıçı yalnız mahzende, oda değil")
	for c in [Vector2i(4, 0), Vector2i(4, 1), Vector2i(40, 0), Vector2i(40, 1), Vector2i(42, 0), Vector2i(42, 1)]: t.ok(i.place("fici_istifi", c, 0), "istif %s" % c)
	t.ok(i.why_place("fici_istifi", Vector2i(43, 0)) != "", "yedinci istif yok")
	i.commit()
	t.ok(i.why_place("fici_istifi", Vector2i(43, 0)) != "" and i.stacks() == 6 and i.items.filter(func(x): return x["id"] == "yatak").is_empty(), "en çok altı istif")
	t.ok(i.furniture_max("yatak") == 2, "yatak sınırı aynı")


func test_yillanma(t):
	var i = _all(t)
	var g = t.gm()
	i.place("mahzen_fici", Vector2i(41, 0), 0)
	var no: int = i.item_at(Vector2i(41, 0))["no"]
	t.ok(not i.fill_vat(no), "döşerken dolmaz")
	i.commit()
	g.resources["grape"] = 59
	t.ok(not i.fill_vat(no) and i.vat_age(no) == -1, "üzüm yetmez")
	g.resources["grape"] = 130
	t.ok(i.fill_vat(no) and g.resources["grape"] == 70 and not i.fill_vat(no) and i.open_vat(no, true) == 0, "doldu, bu hafta açılmaz")
	i.begin()
	t.ok(not i.put_away(no) and i.move(no, Vector2i(40, 0), 0) and i.vat_age(no) == 0, "dolu fıçı depoya kalkmaz, taşınır")
	i.commit()
	var seen := []
	for n in 6:
		g.week += 1
		seen.append(Interior.vat_pay(i.vat_age(no)))
	t.ok(seen == [500, 1200, 2000, 2700, 3100, 3100], "değer %s" % [seen])
	var again = Interior.new(g)
	again.from_save(JSON.parse_string(JSON.stringify(i.to_save())), 6)
	t.ok(again.vat_age(no) == 6 and again.annex == i.annex and again.built == i.built and again.items.size() == i.items.size(), "kayıttan aynı")
	var gold: int = g.resources["gold"]
	t.ok(i.open_vat(no, true) == 3100 and g.resources["gold"] == gold + 3100 and i.vat_age(no) == -1, "satıldı")
	i.fill_vat(no)
	g.week += 1
	var wine: int = g.resources["wine"]
	t.ok(i.open_vat(no, false) == 20 and g.resources["wine"] == wine + 20, "sofraya açıldı")


func test_duvarlar(t):
	var i = _all(t)
	var bad := []
	for n in [2, -1]:
		var plots: Array = Interior.FLOOR[n]["plots"]
		for a in 1 << plots.size():
			i.annex[n] = range(plots.size()).filter(func(b): return a >> b & 1).map(func(b): return plots[b])
			var backs: Dictionary = Shell.tavern(i.cells, [], i.rooms, i.hearth, i.floor_tiles(1) + i.floor_tiles(2) + i.floor_tiles(-1))["backs"]
			for c in i.floor_cells():
				for s in ["w0", "w1"]:
					if i.has_wall(c, s) != backs.has(Shell.j(c) - Vector2i(1 if s == "w0" else 0, 0)): bad.append([n, a, c, s])
	t.ok(bad.is_empty(), "kural ve çizim ayrı: %s" % [bad.slice(0, 3)])


func test_ekran(t):
	var m = await t.open_game()
	var ui = m.interior_ui
	for n in 600:
		if not ui.busy: break
		await t.process_frame
	var i = _city(t)
	var g = t.gm()
	i.commit()
	ui.enter(true)
	for n in 600:
		if not ui.busy and m.inside: break
		await t.process_frame
	await t.click("Odalar")
	t.ok(ui.floor_cards[0][0].visible and ui.floor_cards[1][0].visible, "üst kat ve mahzen kartı")
	for k in 2: ui.floor_cards[k][0].pressed.emit()
	await t.frames(2)
	t.ok(i.built[1] > 0 and i.built[-1] > 0 and not ui.floor_cards[1][0].visible, "ikisi başladı")
	ui.finish()
	g.start_next_week("gift")
	await t.frames(2)
	await t.click("Mahzen")
	t.ok(ui.view.level == -1 and ui.floor_btn.text == "Zemin kat" and not ui.down_btn.visible, "mahzene indi")
	ui.furnish()
	await t.frames(2)
	t.ok(ui.cards["mahzen_fici"]["btn"].visible and not ui.cards["yatak"]["btn"].visible and not ui.cards["oda_konak"]["btn"].visible, "mahzen rafı")
	ui.cards["mahzen_fici"]["btn"].pressed.emit()
	await t.frames(2)
	ui.drop()
	ui.finish()
	await t.frames(2)
	await t.click("Boş")
	t.ok(ui.vat_box.visible and not t.paused, "fıçı kâğıdı")
	await t.click("60 üzümle doldur")
	t.ok(i.vats.size() == 1, "doldu")
	g.start_next_week("gift")
	await t.frames(2)
	await t.click("500 altına sat")
	t.ok(i.vats.is_empty() and not ui.vat_box.visible, "satıldı")
	await t.click("Zemin kat")
	i.begin()
	for c in Interior.LOFT: i.open_cell(c)
	i.commit()
	await t.click("Üst kat")
	t.ok(ui.floor_btn.text == "" or not ui.floor_btn.visible, "çatı yokken yukarı düğmesi yok")
	ui.furnish()
	await t.frames(2)
	ui.floor_cards[0][0].pressed.emit()
	ui.finish()
	g.start_next_week("gift")
	await t.frames(2)
	await t.click("Çatı katı")
	ui.furnish()
	await t.frames(3)
	t.ok(ui.view.level == 2 and not ui.cards["oda_yatakhane"]["btn"].visible and ui.cards["oda_konak"]["btn"].visible, "çatı rafı")
	var off: Array = ui._here().filter(func(c): return not ui.box.get_global_rect().has_point(ui.view.cam.unproject_position(Shell.at(c))))
	t.ok(off.is_empty(), "yerler ekranda")
	for n in Interior.FLOOR:
		ui.climb(n)
		ui.view._aim(1.0)
		t.ok(ui.view.cell_under(ui.view.cam.unproject_position(Shell.at(Interior.FLOOR[n]["gate"]) + Vector3(0, 0.12, 0))) == Interior.FLOOR[n]["gate"], "fare kat %d" % n)
	for id in ["kat", "mahzen", "mahzen_fici"]: ui.effect(id)
