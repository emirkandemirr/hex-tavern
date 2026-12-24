extends RefCounted
# 0.6.1 son parça: büyük ve taşınabilir ocak, avize, nişan flamaları ve altın kupa.

const Interior = preload("res://Scripts/Managers/interior.gd")
const Shell = preload("res://Scripts/View3D/interior_shell.gd")
const Fare = preload("res://tests/test_bonus_gorunumu.gd")


func _rich(t, salon := 0):
	t.gm().reset_game()
	for k in ["gold", "wood", "stone"]: t.gm().resources[k] = 5000
	var i = t.gm().interior
	i.begin()
	for n in salon: i.open_next()
	return i


func _again(t, i, level: int):
	var again = Interior.new(t.gm())
	again.from_save(JSON.parse_string(JSON.stringify(i.to_save())), level)
	return again


func test_buyuk_ocak_iki_hucre_isitir(t):
	var i = _rich(t)
	var g = t.gm()
	var hot := func(): return (Interior.START + Interior.GROW).filter(func(c): return i.table_kind(c) == "hot").size()
	var few: int = hot.call()
	for a in Interior.START + Interior.GROW:
		for b in Interior.START:
			if (Interior.steps(a, b) == 1) != Interior.touching(a, b): t.ok(false, "adım sayısı %s %s" % [a, b])
	t.ok(i.table_kind(Vector2i(0, 2)) == "quiet", "kuytu masa kuytu")
	t.ok(i.buy_hearth() and g.resources["gold"] == 4750 and g.resources["stone"] == 4650 and g.resources["wood"] == 5000, "bedel")
	t.ok(hot.call() > few and i.table_kind(Vector2i(1, 2)) == "hot" and not i.buy_hearth(), "sıcak yer %d -> %d, ikinci kez alınmaz" % [few, hot.call()])
	i.undo()
	t.ok(not i.big_hearth and g.resources["gold"] == 5000 and hot.call() == few, "geri alınır")


func test_ocak_tasinir(t):
	var i = _rich(t, 1)
	i.arranged = true
	var kind := func(): return i.order_tables().filter(func(x): return x["no"] == 1)[0]["kind"]
	t.ok(kind.call() == "hot", "ilk masa sıcak")
	t.ok(i.why_place("ocak_kucuk", Vector2i(0, 0), 0) != "" and i.why_place("ocak_kucuk", Vector2i(0, 1), 0) != "", "tezgâha ve duvarsız yere konmaz")
	i.place("kasa", Vector2i(3, 0), 0, "s3")
	t.ok(i.why_place("ocak_kucuk", Vector2i(3, 0), 0) != "", "dolu hücreye konmaz")
	i.undo()
	t.ok(i.move(0, Vector2i(3, 0), 0) and i.hearth == Vector2i(3, 0), "taşındı")
	t.ok(i.table_kind(Vector2i(1, 1)) == "quiet" and kind.call() == "hot", "tür Bitti'de değişir")
	t.ok(i.why_place("masa_fici", Vector2i(2, 0)) == "" and i.why_place("masa_fici", Vector2i(3, 0)) != "", "eski yeri boşaldı, yenisi dolu")
	t.ok(not i.put_away(0), "ocak depoya kalkmaz")
	i.buy_hearth()
	i.commit()
	t.ok(kind.call() == "hot", "büyük ocak iki hücre öteden ısıtır")
	t.ok(JSON.stringify(_again(t, i, 1).to_save()) == JSON.stringify(i.to_save()), "kaydet ve yükle aynı")
	t.ok(_again(t, i, 0).hearth == Interior.HEARTH, "yeri kapanan ocak ilk yerine döner")
	var old: Dictionary = i.to_save()
	old.erase("hearth"); old.erase("big_hearth")
	i.from_save(old, 1)
	t.ok(i.hearth == Interior.HEARTH and not i.big_hearth, "ocaksız eski kayıt")


func test_avize_masayla_durur(t):
	var i = _rich(t)
	var c := Vector2i(1, 1)
	t.ok(i.place("avize", c, 1, "top") and i.item_at(c, "top")["rot"] in Interior.POLE, "masanın üstüne, izinli dönüşle")
	var no: int = i.item_at(c, "top")["no"]
	i.move(no, c, 3, "top")
	t.ok(i.why_place("kasa", c, -1, "s3") != "" and i.why_place("kasa", c, -1, "s4") == "", "direğin köşesi dolu")
	t.ok(i.why_place("avize", c, -1, "top") != "", "hücrede bir avize")
	i.place("kasa", c, 0, "s5")
	i.move(no, c, 5, "top")
	t.ok(i.item_at(c, "top")["rot"] != 5, "direk süsün üstüne gelmez")
	i.place("raf", Vector2i(1, 0), 0, "w1")
	t.ok(not 0 in i.avize_turns(Vector2i(1, 0)) and 2 in i.avize_turns(Vector2i(1, 0)), "direk raftan geçmez")
	i.commit()
	t.ok(JSON.stringify(_again(t, i, 0).to_save()) == JSON.stringify(i.to_save()), "kaydet ve yükle aynı")


func test_nisan_ve_kupa_kazanilir(t):
	var i = _rich(t)
	var g = t.gm()
	var c := Vector2i(1, 0)
	t.ok(i.store.is_empty() and i.why_place("nisan_dost", c, -1, "w0") != "", "kazanılmadan asılmaz")
	i.commit()
	g.medals = ["loyal", "seven"]
	g.legend_shown = true
	i.begin()
	t.ok(i.store == {"nisan_yedi": 1, "nisan_dost": 1, "altin_kupa": 1}, "kazanılanlar depoda %s" % i.store)
	var gold: int = g.resources["gold"]
	t.ok(i.place("nisan_dost", c, 0, "w0") and g.resources["gold"] == gold, "bedava asılır")
	i.commit()
	i.begin()
	t.ok(not i.store.has("nisan_dost") and i.why_place("nisan_dost", c, -1, "w1") != "", "ikincisi verilmez")
	i.commit()
	t.ok(JSON.stringify(_again(t, i, 0).to_save()) == JSON.stringify(i.to_save()), "kaydet ve yükle aynı")
	g.medals = []
	g.legend_shown = false


func test_fareyle_ocak_avize_nisan(t):
	var fare := Fare.new()
	var m = await t.open_game()
	var ui = m.interior_ui
	for n in 600:
		if not ui.busy: break
		await t.process_frame
	var g = t.gm()
	for k in ["gold", "wood", "stone"]: g.resources[k] = 5000
	g.medals = ["lucky"]
	var i = g.interior
	var at := func(c): return ui.view.cam.unproject_position(Shell.at(c) + Vector3(0, 0.12, 0))
	ui.enter()
	for n in 600:
		if not ui.busy: break
		await t.process_frame
	await fare.click(t, at.call(Vector2i(2, 0)))
	await t.frames(2)
	t.ok(ui.hold.is_empty(), "raf kapalıyken ocak ele gelmez")
	await t.click("Döşe ve büyüt")
	await t.click("Duvar")
	t.ok(ui.cards["nisan_ugurlu"]["btn"].is_visible_in_tree() and not ui.cards["nisan_yedi"]["btn"].is_visible_in_tree(), "yalnız kazanılan nişan rafta")
	for b in [ui.out_btn, ui.fit_btn, ui.side_btn]:
		t.ok(not b.visible or not ui.shelf.get_global_rect().intersects(b.get_global_rect()), "raf düğmeye değmez")
	g.medals = ["seven", "lucky", "loyal", "safety"]
	i.grant_prizes()
	ui._refresh()
	await t.frames(3)
	t.ok(i.store.size() == 4 and i.PRIZES.keys().filter(func(p): return ui.cards[p]["btn"].visible).size() == 1, "dört ödül sırayla")
	t.ok(not ui.shelf.get_global_rect().intersects(ui.out_btn.get_global_rect()), "dolu raf çıkış düğmesine değmez")
	for p in ["nisan_yedi", "nisan_dost", "nisan_comert"]: i.store.erase(p)
	ui._refresh()
	await t.click("Özel")
	ui.hearth_card.pressed.emit()
	await t.frames(3)
	t.ok(i.big_hearth and ui.view.group_of(0).id == "ocak_buyuk" and not ui.hearth_card.visible, "büyük ocak yerine geçti")
	await t.create_timer(0.6).timeout
	await fare.click(t, at.call(Vector2i(2, 0)))
	await t.frames(3)
	t.ok(ui.hold.get("no", -1) == 0 and ui.side_btn.text != "Depoya kaldır", "raf açıkken ocak ele gelir, depoya kalkmaz")
	await fare.click(t, at.call(Vector2i(1, 0)))
	await t.frames(3)
	t.ok(i.hearth == Vector2i(1, 0) and ui.hold.is_empty() and not ui.view.sconce.visible, "ocak taşındı, oradaki aplik kalktı")
	t.ok(not ui.view.shell_nodes.keys().any(func(k): return k.begins_with("duvar_kapi")), "ocağın arkası düz duvar")
	i.undo()
	await t.frames(2)
	t.ok(i.hearth == Vector2i(2, 0) and ui.view.group_of(0).cell == Vector2i(2, 0) and ui.view.sconce.visible, "geri alınca yerinde")
	ui.cards["avize"]["btn"].pressed.emit()
	await t.frames(2)
	await fare.click(t, at.call(Vector2i(1, 1)))
	await t.frames(2)
	t.ok(i.item_at(Vector2i(1, 1), "top").get("id", "") == "avize" and i.has_table(Vector2i(1, 1)), "avize masanın üstünde")
	await fare.click(t, at.call(Vector2i(1, 1)))
	await t.frames(2)
	t.ok(ui.hold.get("id", "") == "masa_altigen", "ortaya tıklayınca masa gelir, avize değil")
	ui.put_back()
	ui.cards["nisan_ugurlu"]["btn"].pressed.emit()
	await t.frames(2)
	ui.drop()
	await t.frames(2)
	t.ok(i.items.any(func(x): return x["id"] == "nisan_ugurlu") and i.store.is_empty(), "nişan asıldı")
	g.medals = []
