extends RefCounted
# 0.6.2: sahne, zar masası, şen masa ve haftanın eli.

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


func test_sen_masa_kurali(t):
	var i = _rich(t)
	var g = t.gm()
	t.ok(i.table_kind(Vector2i(1, 1)) == "hot" and i.table_kind(Vector2i(0, 2)) == "quiet", "başta sıcak ve kuytu")
	t.ok(i.place("sahne", Vector2i(0, 1), 0) and g.resources["gold"] == 4750 and g.resources["wood"] == 4650, "sahne bedeli")
	t.ok(i.table_kind(Vector2i(1, 1)) == "both" and i.table_kind(Vector2i(0, 2)) == "merry", "sahnenin yanı şen")
	t.ok(i.why_place("sahne", Vector2i(1, 0)) != "", "ikinci sahne konmaz")
	t.ok(i.place("zar_masasi", Vector2i(2, 2), 0) and g.resources["gold"] == 4450 and g.resources["stone"] == 4900, "zar masası bedeli")
	t.ok(i.order_tables().is_empty() and i.commit() and i.order_tables().size() == 2, "Bitti kuralı başlatır, zar masasından sipariş gelmez")
	var seen := {"both": {}, "merry": {}}
	seed(5)
	for n in 400:
		var o: Dictionary = g.new_order()
		var kind: String = i.table_kind(i.item(o["table"])["c"])
		seen[kind]["%s %d" % [o["item"], o["total"]]] = true
		if kind == "merry" and o["reward"] != int(o["qty"] * g.ORDER_UNIT[o["item"]] * 1.5 * 1.25): t.ok(false, "şen ödül %s" % o)
	t.ok(seen["merry"].size() == 4 and seen["merry"].keys().all(func(k): return k.ends_with(" 60")), "şen masa: dört mal, 60 sn")
	t.ok(seen["both"].has("beer 100") and seen["both"].has("wood 60") and not seen["both"].has("wood 100"), "iki tür birden: bazen sıcak bazen şen")
	i.begin()
	i.put_away(i.item_at(Vector2i(0, 1))["no"])
	t.ok(i.order_tables().any(func(x): return x["kind"] == "merry"), "taslakta eski düzen geçer")
	i.commit()
	t.ok(not i.order_tables().any(func(x): return x["kind"] == "merry") and i.store["sahne"] == 1, "sahne kalkınca şenlik biter")


func test_sahne_yer_kurali(t):
	var i = _rich(t, 6)
	t.ok(i.why_place("sahne", Vector2i(2, 2)) != "", "saksının yanına sığmaz")
	i.place("kasa", Vector2i(0, 1), 0, "s3")
	t.ok(i.why_place("sahne", Vector2i(0, 1)) != "", "köşesi dolu hücreye sığmaz")
	i.undo()
	i.place("sahne", Vector2i(0, 1), 0)
	var no: int = i.item_at(Vector2i(0, 1))["no"]
	t.ok(i.why_place("kasa", Vector2i(0, 1), -1, "s3") != "" and i.why_place("avize", Vector2i(0, 1), -1, "top") != "" and i.why_place("hali", Vector2i(0, 1), -1, "rug") == "", "sahneye köşe süsü ve avize gelmez")
	i.place("avize", Vector2i(1, 1), 3, "top")
	t.ok(i.why_place("sahne", Vector2i(1, 1), no) != "", "avizeli masayla yer değiştirmez")
	i.place("masa_fici", Vector2i(2, 2), 0)
	t.ok(i.why_place("masa_fici", Vector2i(0, 1), i.item_at(Vector2i(2, 2))["no"]) != "", "saksılı hücredeki masayla da")
	for c in Interior.GUEST + Interior.CELLAR: i.open_cell(c)
	t.ok(i.why_place("sahne", Interior.GUEST[0], no) != "" and i.why_place("zar_masasi", Interior.CELLAR[0]) != "", "odaya konmaz")
	i.place("zar_masasi", Vector2i(3, 2), 2)
	i.commit()
	var again = Interior.new(t.gm())
	again.from_save(JSON.parse_string(JSON.stringify(i.to_save())), 6)
	t.ok(JSON.stringify(again.to_save()) == JSON.stringify(i.to_save()), "kaydet ve yükle aynı")
	var bad: Dictionary = i.to_save()
	for x in bad["items"]:
		if x["id"] == "sahne": x["q"] = 2; x["r"] = 3
		if x["id"] == "zar_masasi": x["q"] = 4; x["r"] = 0
	bad["items"].append({"no": 90, "id": "kasa", "q": 2, "r": 3, "slot": "s2", "rot": 0})
	again.from_save(bad, 6)
	t.ok(again.store.get("zar_masasi", 0) == 1 and again.items.any(func(x): return x["id"] == "sahne") != again.items.any(func(x): return x["no"] == 90), "bozuk yer onarılır")


func test_haftanin_eli(t):
	var i = _rich(t)
	var g = t.gm()
	t.ok(not i.hand_open() and not i.throw_hand(), "zar masası yokken el yok")
	i.place("zar_masasi", Vector2i(1, 0), 0)
	t.ok(not i.hand_open(), "taslakta atılmaz")
	i.commit()
	t.ok(i.hand_open() and i.take_hand("wood") == 0, "atmadan alınmaz")
	t.ok(i.throw_hand() and i.hand_left() == 1, "ilk el")
	var again = Interior.new(g)
	again.from_save(JSON.parse_string(JSON.stringify(i.to_save())), 0)
	t.ok(again.hand_dice() == i.hand_dice() and again.hand_left() == 1, "kapat aç zarı değiştirmez")
	t.ok(i.throw_hand() and not i.throw_hand(), "yalnız bir kez daha atılır")
	var total: int = i.hand_dice()[0] + i.hand_dice()[1]
	t.ok(i.hand_prize("wheat") == total * 5 and i.hand_prize("stone") == total * 10, "az toplayana taban ödül")
	g.made_last = {"wood": 3000}
	var had: int = g.resources["wood"]
	var made: int = g.week_stats["wood"]
	t.ok(i.take_hand("wood") == total * 30 and g.resources["wood"] == had + total * 30 and g.week_stats["wood"] == made, "çok toplayana yüzdesi; toplanan sayılmaz")
	t.ok(not i.hand_open() and not i.throw_hand() and i.take_hand("wood") == 0, "haftada bir")
	g.add_resource("stone", 700)
	g.start_next_week("crowd")
	t.ok(i.hand_open() and i.hand_left() == 2 and g.made_last["stone"] == 700, "yeni hafta yeni el")
	g.reset_game()


func test_fareyle_zar_ve_sahne(t):
	var fare := Fare.new()
	var m = await t.open_game()
	var ui = m.interior_ui
	for n in 600:
		if not ui.busy: break
		await t.process_frame
	var g = t.gm()
	for k in ["gold", "wood", "stone"]: g.resources[k] = 5000
	var i = g.interior
	ui.enter()
	for n in 600:
		if not ui.busy: break
		await t.process_frame
	var at := func(c): return ui.view.cam.unproject_position(Shell.at(c) + Vector3(0, 0.12, 0))
	await t.click("Döşe ve büyüt")
	await t.click("Özel")
	await t.frames(2)
	t.ok(not ui.shelf.get_global_rect().intersects(ui.out_btn.get_global_rect()), "dolu Özel rafı çıkış düğmesine değmez")
	ui.cards["sahne"]["btn"].pressed.emit()
	await t.frames(2)
	t.ok(ui.sign_text.text == "Yanındaki masalar şen olur", "sahne eldeyken ne yaptığı yazar")
	await t.create_timer(0.6).timeout
	await fare.click(t, at.call(Vector2i(0, 1)))
	await t.frames(2)
	t.ok(i.item_at(Vector2i(0, 1)).get("id", "") == "sahne" and not ui.cards["sahne"]["btn"].visible, "sahne kondu, kartı kalktı")
	ui.cards["zar_masasi"]["btn"].pressed.emit()
	await t.frames(2)
	await fare.click(t, at.call(Vector2i(1, 0)))
	await t.frames(2)
	t.ok(i.item_at(Vector2i(1, 0)).get("id", "") == "zar_masasi" and not ui.hand_tag.visible, "zar masası kondu, taslakta el yok")
	await t.click("Bitti")
	await t.create_timer(0.6).timeout
	t.ok(ui.hand_tag.visible, "bekleyen el masanın üstünde yazar")
	var bards: Array = ui.view.life.sitters.filter(func(s): return s.bard)
	t.ok(bards.size() == 1 and not bards[0].body.visible, "ozan gündüz yok")
	await fare.click(t, at.call(Vector2i(1, 0)))
	await t.frames(2)
	t.ok(ui.hand_box.visible and ui.hold.is_empty() and ui.hand_throw.visible, "zar masasına tıklayınca el açılır")
	await t.click("Zar at")
	await t.create_timer(0.9).timeout
	var d: Array = i.hand_dice()
	t.ok(ui.hand_dice[0].face == d[0] and ui.hand_dice[1].face == d[1] and ui.hand_take["wood"].visible, "görünen zar atılan zardır")
	await t.click("Bir daha at (son)")
	await t.create_timer(0.9).timeout
	t.ok(not ui.hand_throw.visible, "üçüncü kez atılmaz")
	var n: int = i.hand_prize("wood")
	var had: int = g.resources["wood"]
	ui.hand_take["wood"].pressed.emit()
	await t.frames(2)
	t.ok(g.resources["wood"] >= had + n and not ui.hand_box.visible and not ui.hand_tag.visible, "mal alındı, el kapandı")
	g.week_time = g.WEEK_LENGTH * 0.8
	await t.create_timer(1.0).timeout
	t.ok(bards[0].state != 0, "akşam ozan gelir")
	g.reset_game()
