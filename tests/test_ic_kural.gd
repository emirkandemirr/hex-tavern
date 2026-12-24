extends RefCounted
# Taverna içinin kuralları: v06_sozlesme.md bölüm 7, testler 1-5 ve main.gd kapıları.
const Interior = preload("res://Scripts/Managers/interior.gd")
const C := Vector2i(1, 1)      # başlangıçtaki sıcak masa
const Q := Vector2i(0, 2)      # kuytu masa

# interior.gd oyunsuz da çalışmalı: yalnız kasa
class Bank extends Object:
	signal interior_changed
	signal tavern_grew(level)
	var tavern_level := 0
	var orders := []
	var resources := {"gold": 0, "wood": 0, "stone": 0}
	func tavern_cost(n: int) -> Dictionary: return {"gold": 120 * n, "wood": 48 * n, "stone": 12 * n}
	func can_afford(cost: Dictionary) -> bool: return cost.keys().all(func(k): return resources[k] >= cost[k])
	func spend(cost: Dictionary): for k in cost: resources[k] -= cost[k]
	func refund(cost: Dictionary): for k in cost: resources[k] += cost[k]
	func missing_text(_cost: Dictionary) -> String: return "yetersiz"

func write_save(g, d: Dictionary):
	var f = FileAccess.open(g.SAVE_PATH, FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()

func read(g) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(g.SAVE_PATH))

func fixture(name: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/" + name))

func at(i) -> Array:
	return i.items.map(func(x): return [x["no"], x["id"], x["c"]])

func rich(g):
	g.resources.merge({"gold": 100000, "wood": 100000, "stone": 100000}, true)

# ---------- 1: eski kayıt ----------
func test_eski_kayitlar(t):
	var g = t.gm()
	for n in 7:
		g.reset_game()
		var d = fixture("save_v0_5_0.json")
		d["tavern_level"] = n
		write_save(g, d)
		t.ok(not g.load_game().is_empty(), "sv.%d açılmadı" % n)
		t.ok(g.tavern_level == n and g.interior.cells == Interior.GROW.slice(0, n), "sv.%d hücreler %s" % [n, g.interior.cells])
		t.ok(g.resources["gold"] == 270 and g.beer_base_price() == 10 + 3 * n and g.beer_batch() == 2 + n and g.week == 7, "sv.%d altın, fiyat, tur" % n)
		t.ok(g.orders.size() == 2 and g.orders[0]["reward"] == 303 and g.orders[1]["left"] == 150.0 and g.orders[0]["table"] == -1, "sv.%d siparişler" % n)
		t.ok(at(g.interior) == [[1, "masa_altigen", C], [2, "masa_altigen", Q]] and not g.interior.arranged and g.interior.store.is_empty(), "sv.%d hediye masalar" % n)
	t.ok(g.interior.table_kind(C) == "hot" and g.interior.table_kind(Q) == "quiet", "biri sıcak, biri kuytu")
	var hot = (Interior.START + Interior.GROW).filter(func(c): return g.interior.table_kind(c) == "hot")
	t.ok(hot == [Vector2i(1, 0), C, Vector2i(3, 0), Vector2i(2, 1)], "ocağa değen hücreler %s" % [hot])
	for f in DirAccess.get_files_at("res://tests/fixtures"):
		if not f.ends_with(".json"): continue
		g.reset_game()
		var d = fixture(f)
		write_save(g, d)
		var lv = int(d.get("tavern_level", 0))
		t.ok(not g.load_game().is_empty() and g.tavern_level == lv and g.interior.cells.size() == lv and g.interior.items.size() == 2, f)
	g.reset_game()
	t.ok(g.interior.cells.is_empty() and g.interior.items.size() == 2, "yeni oyun")

func test_eski_kopya(t):
	var g = t.gm()
	if FileAccess.file_exists(g.OLD_PATH): DirAccess.remove_absolute(g.OLD_PATH)
	g.reset_game()
	write_save(g, fixture("save_v0_5_1.json"))
	g.load_game()
	t.ok(JSON.parse_string(FileAccess.get_file_as_string(g.OLD_PATH)) == fixture("save_v0_5_1.json"), "eski kaydın kopyası")
	g.save_game({})
	g.load_game()
	write_save(g, fixture("save_v0_5_0.json"))
	g.load_game()
	t.ok(JSON.parse_string(FileAccess.get_file_as_string(g.OLD_PATH)) == fixture("save_v0_5_1.json"), "ilk kopyanın üstüne yazılmamalı")
	DirAccess.remove_absolute(g.OLD_PATH)
	g.reset_game()

# ---------- 2: kayıt ve onarım ----------
func test_kaydet_yukle(t):
	var g = t.gm()
	g.reset_game()
	rich(g)
	var i = g.interior
	i.begin()
	i.open_cell(Vector2i(2, 3)); i.open_cell(Vector2i(3, 0))
	i.place("masa_uzun", Vector2i(3, 0), 4)
	i.place("masa_fici", Vector2i(0, 1), 1)
	i.put_away(2)
	i.commit()
	for k in 3: g.orders.append(g.new_order())
	var tables = g.orders.map(func(o): return o["table"])
	var sorted = tables.duplicate(); sorted.sort()
	t.ok(sorted == [1, 3, 4], "her masadan bir sipariş %s" % [tables])
	g.save_game({})
	var first = read(g)
	for k in 2:
		g.load_game()
		g.save_game({})
		var d = read(g)
		t.ok(d["interior"] == first["interior"] and d["orders"] == first["orders"] and d["tavern_level"] == first["tavern_level"], "%d. kaydet-yükle" % (k + 1))
		t.ok(g.orders.map(func(o): return o["table"]) == tables and g.interior.store == {"masa_altigen": 1} and g.interior.arranged and g.interior.next == 5, "alanlar")
	t.ok(g.interior.cells == [Vector2i(2, 3), Vector2i(3, 0)], "açılış sırası %s" % [g.interior.cells])
	# taşınan masanın siparişi onunla gider; depoya kalkan masanınki masasız kalır, ödülü ve süresi değişmez
	var o = g.orders[tables.find(3)]
	var was = o.duplicate()
	g.interior.begin()
	g.interior.move(3, Vector2i(2, 2), 0)
	g.interior.commit()
	t.ok(o == was, "taşıma siparişe dokunmaz")
	g.interior.begin()
	g.interior.put_away(3)
	t.ok(o["table"] == 3, "taslakta değişmez")
	g.interior.commit()
	was["table"] = -1
	t.ok(o == was, "depoya kalkan masanın siparişi %s" % o)
	g.reset_game()

func test_onarim(t):
	var b = Bank.new()
	var i = Interior.new(b)
	var base = {"v": 1, "cells": [[3, 0], [2, 3]], "arranged": true, "next": 9, "store": {}, "items": []}
	# [değişen alanlar, seviye, hücreler, eşya yerleri, depo]
	for r in [
		[{}, 2, [Vector2i(3, 0), Vector2i(2, 3)], [], {}],
		[{}, 4, [Vector2i(3, 0), Vector2i(2, 3), Vector2i(2, 1), Vector2i(3, 2)], [], {}],
		[{}, 1, [Vector2i(3, 0)], [], {}],
		[{"cells": [[3, 0], [3, 0], [7, 7], "x", [1], [null, 2], [2, 3]]}, 2, [Vector2i(3, 0), Vector2i(2, 3)], [], {}],
		[{"cells": "bozuk", "items": 5, "store": [], "next": null, "arranged": "evet"}, 1, [Vector2i(3, 0)], [], {}],
		[{"items": [{"no": 1, "id": "masa_uzun", "q": 2, "r": 3}, {"no": 2, "id": "masa_uzun", "q": 0, "r": 0}, {"no": 3, "id": "masa_fici", "q": 2, "r": 0}, {"no": 4, "id": "masa_fici", "q": 1, "r": 2}]}, 1, [Vector2i(3, 0)], [], {"masa_uzun": 2, "masa_fici": 2}],
		[{"items": [{"no": 1, "id": "masa_uzun", "q": 1, "r": 1}, {"no": 1, "id": "masa_fici", "q": 1, "r": 1}, {"no": 2, "id": "bilardo", "q": 0, "r": 1}, {"no": 5, "id": "masa_fici", "q": 0, "r": 1, "rot": -1}, 7, {"id": 3}], "store": {"yatak": 1, "masa_fici": -4}}, 2, [Vector2i(3, 0), Vector2i(2, 3)], [C, Vector2i(0, 1)], {"masa_fici": 1, "bilardo": 1, "yatak": 1}],
	]:
		var d = base.duplicate(true)
		d.merge(r[0], true)
		i.from_save(JSON.parse_string(JSON.stringify(d)), r[1])
		t.ok(i.cells == r[2] and i.items.map(func(x): return x["c"]) == r[3] and i.store == r[4], "%s sv.%d: %s %s %s" % [r[0], r[1], i.cells, at(i), i.store])
		var nos = i.items.map(func(x): return x["no"])
		t.ok(nos.all(func(n): return n > 0 and n < i.next and nos.count(n) == 1), "numaralar tek %s, sıradaki %d" % [nos, i.next])
		var once = JSON.stringify(i.to_save())
		i.from_save(JSON.parse_string(once), r[1])
		t.ok(JSON.stringify(i.to_save()) == once, "ikinci yükleme değiştirmez")
	t.ok(i.items[1]["rot"] == 5, "dönüş 0-5")
	i.from_save({"v": 1, "cells": [[1, 3]], "items": [{"no": 1, "id": "masa_uzun", "q": 1, "r": 2}]}, 0)
	t.ok(i.items.is_empty() and i.store == {"masa_uzun": 1}, "kapı geri geldi, önündeki masa depoya")
	b.free()

# ---------- 3: bedel ----------
func test_bedel_her_sirada(t):
	var orders := [[]]
	for c in Interior.GROW:
		var longer := []
		for o in orders:
			for k in o.size() + 1:
				var p = o.duplicate(); p.insert(k, c); longer.append(p)
		orders = longer
	var b = Bank.new()
	var i = Interior.new(b)
	var bad := 0
	for o in orders:
		b.tavern_level = 0
		b.resources = {"gold": 2520, "wood": 1008, "stone": 252}
		i.from_save({}, 0)
		for k in 6:
			if k % 3 == 0: i.begin()
			if not i.open_cell(o[k]): bad += 1
			if k % 3 == 2: i.commit()
		if b.tavern_level != 6 or b.resources != {"gold": 0, "wood": 0, "stone": 0}: bad += 1
	t.ok(orders.size() == 720 and bad == 0, "%d sıra, %d hata" % [orders.size(), bad])
	var g = t.gm()
	for n in range(1, 7):
		g.tavern_level = n - 1
		t.ok(g.tavern_upgrade_cost() == b.tavern_cost(n), "oyundaki bedel sv.%d" % n)
	b.free()
	g.reset_game()

func test_yer_kurallari(t):
	var g = t.gm()
	g.reset_game()
	var i = g.interior
	rich(g)
	t.ok(not i.open_cell(Vector2i(3, 0)) and not i.place("masa_uzun", Vector2i(0, 1), 0) and not i.move(1, Vector2i(0, 1), 0) and not i.put_away(1) and not i.undo(), "taslaksız değişmez")
	i.begin()
	for r in [[Vector2i(0, 0), "Burası dolu."], [Vector2i(2, 0), "Burası dolu."], [C, "Burası dolu."], [Vector2i(1, 2), "Kapının önü boş kalmalı."], [Vector2i(3, 0), "Önce burayı aç."], [Vector2i(0, 1), ""]]:
		t.ok(i.why_place("masa_uzun", r[0]) == r[1], "%s: %s" % [r[0], i.why_place("masa_uzun", r[0])])
	t.ok(i.why_place("bilardo", Vector2i(0, 1)) != "" and i.why_open(C) != "" and i.why_open(Vector2i(4, 0)) != "", "bilinmeyen eşya, açık ve olmayan hücre")
	var free = func(): return (Interior.START + i.cells).filter(func(c): return i.why_place("masa_uzun", c, 1) == "").size()
	t.ok(free.call() == 5, "sv.0'da 5 yer")
	i.open_cell(Vector2i(1, 3))
	t.ok(i.why_place("masa_uzun", Vector2i(1, 3)) != "" and i.why_place("masa_uzun", Vector2i(1, 2)) == "", "giriş kaydı")
	while i.open_next(): pass
	t.ok(free.call() == 11 and not i.open_next(), "sv.6'da 11 yer")
	# dolu yere taşınan masa yer değiştirir
	t.ok(i.move(1, Q, 2) and i.item(1)["c"] == Q and i.item(2)["c"] == C and i.item(1)["rot"] == 2, "yer değiştirme")
	# önce depodan, sonra parayla
	i.put_away(2)
	var had = g.resources.duplicate()
	t.ok(i.place("masa_altigen", C, 0) and g.resources == had and i.store.is_empty(), "depodan bedava")
	t.ok(i.place("masa_altigen", Vector2i(0, 1), 0) and g.resources["gold"] == had["gold"] - 30 and g.resources["wood"] == had["wood"] - 60, "yeni masa 30 altın 60 odun")
	i.commit()
	g.resources["gold"] = 20
	i.begin()
	t.ok(i.why_place("masa_uzun", Vector2i(1, 0)) == "Yetersiz kaynak: 10 altın daha gerekli." and not i.place("masa_uzun", Vector2i(1, 0), 0) and not i.can_undo(), "para yetmezse")
	i.commit()
	g.reset_game()

# ---------- 4: taslak ve geri al ----------
func test_geri_al(t):
	var g = t.gm()
	g.reset_game()
	var rng = RandomNumberGenerator.new()
	rng.seed = 4
	g.resources.merge({"gold": 6000, "wood": 9000, "stone": 900}, true)
	g.tavern_level = 1
	g.interior.from_save({}, 1)
	var i = g.interior
	for turn in 5:
		var res = g.resources.duplicate()
		var was = JSON.stringify(i.to_save())
		var earned = g.week_stats["gold"]
		i.begin()
		var steps := 0
		var tries := 0
		while steps < 200 and tries < 20000:
			tries += 1
			var c = (Interior.START + Interior.GROW)[rng.randi() % 14]
			var no = i.items[rng.randi() % i.items.size()]["no"] if not i.items.is_empty() else -1
			var before = i._steps.size()
			match rng.randi() % 8:
				0: if turn > 0: i.open_cell(c)
				1: i.put_away(no)
				2, 3: i.place(Interior.TABLES[rng.randi() % 3], c, rng.randi() % 6)
				_: i.move(no, c, rng.randi() % 6)
			if i._steps.size() > before: steps += 1
		t.ok(steps == 200 and g.tavern_level == 1 and not i.arranged, "200 adım (%d), taslakta seviye ve kural değişmez" % steps)
		var spots = i.items.map(func(x): return x["c"])
		t.ok(spots.all(func(c): return spots.count(c) == 1 and i._can_hold(c)), "her masa kendi yerinde")
		# taslaktayken alınan kayıt: ödenen hücre ve masa kayıtta
		g.save_game({})
		var d = read(g)
		var paid = {"gold": 0, "wood": 0, "stone": 0}
		for n in range(2, i.cells.size() + 1):
			for k in paid: paid[k] += g.tavern_cost(n)[k]
		var tables = d["interior"]["items"].size()
		for k in d["interior"]["store"]: tables += int(d["interior"]["store"][k])
		paid["gold"] += 30 * (tables - 2); paid["wood"] += 60 * (tables - 2)
		t.ok(int(d["tavern_level"]) == i.cells.size() and d["interior"]["cells"].size() == i.cells.size() and d["interior"]["arranged"], "kayıt bitmiş gibi")
		t.ok(["gold", "wood", "stone"].all(func(k): return res[k] - int(d["resources"][k]) == paid[k]), "kayıtta para kaybı yok %s" % paid)
		var n := 0
		while i.undo(): n += 1
		t.ok(n == 200 and g.resources == res and JSON.stringify(i.to_save()) == was and g.week_stats["gold"] == earned, "hepsi geri alındı")
		t.ok(not i.commit() and g.tavern_level == 1 and not i.arranged, "boş taslak kuralı başlatmaz")
	g.reset_game()

func test_bitti(t):
	var g = t.gm()
	g.reset_game()
	rich(g)
	var i = g.interior
	var grew := []
	var on = func(lv): grew.append(lv)
	g.tavern_grew.connect(on)
	i.begin()
	i.open_next(); i.open_next()
	t.ok(g.tavern_level == 0 and g.beer_base_price() == 10 and g.beer_batch() == 2 and grew == [] and i.next_cost() == g.tavern_cost(3), "Bitti'ye dek seviye aynı, bedel sırası ilerler")
	t.ok(not i.commit() and g.tavern_level == 2 and grew == [2] and not i.arranged, "hücre açmak kuralı başlatmaz")
	i.begin(); i.move(1, C, 3)
	t.ok(not i.commit() and not i.arranged, "yalnız dönüş başlatmaz")
	i.begin(); i.move(1, Vector2i(1, 0), 3)
	t.ok(i.order_tables().is_empty() and i.commit() and i.arranged and grew == [2], "taşımak başlatır")
	i.begin(); i.put_away(1)
	t.ok(i.order_tables().size() == 2 and not i.commit() and i.order_tables() == [{"no": 2, "kind": "quiet"}], "taslakta siparişler eski masalardan")
	g.tavern_grew.disconnect(on)
	g.reset_game()

# ---------- 5: siparişler ----------
# 0.5.x'teki new_order(): bilerek donmuş kopya, oyundaki değişince buna dokunma
func order_05(g) -> Dictionary:
	var items = ["beer", "beer", "wheat", "wood", "stone"]
	var item = items[randi() % items.size()]
	var qty = randi_range(2, 3) + mini(g.reputation / 5, 3)
	if item != "beer":
		qty *= 3
	var reward = int(qty * {"beer": 18, "wheat": 7, "wood": 7, "stone": 9}[item] * 1.5 * (1.25 if g.perk == "patient" else 1.0))
	var time = 100.0 * (1.5 if g.perk == "patient" else 1.0) * (1.25 if "loyal" in g.medals else 1.0)
	return {"item": item, "qty": qty, "reward": reward, "left": time, "total": time, "table": -1}

func test_dosemeyen_ayni(t):
	var g = t.gm()
	for s in 60:
		g.reset_game()
		g.tavern_level = s % 7
		g.interior.from_save({}, g.tavern_level)
		g.reputation = s
		g.perk = ["", "patient", "crowd"][s % 3]
		if s % 2: g.medals = ["loyal"]
		seed(s)
		var old = range(5).map(func(_k): return order_05(g))
		seed(s)
		var fresh = range(5).map(func(_k): return g.new_order())
		t.ok(old == fresh, "tohum %d: %s yerine %s" % [s, old, fresh])
	g.reset_game()

func test_masa_siparisleri(t):
	var g = t.gm()
	for lv in 7:
		g.reset_game()
		g.tavern_level = lv
		g.interior.from_save({}, lv)
		g.interior.arranged = true
		g.interior.items.pop_back()      # yalnız sıcak
		var unit = [27, 27, 32, 38, 44, 50, 56][lv]
		for perk in ["", "crowd", "patient"]:
			g.perk = perk
			for k in 10:
				var o = g.new_order()
				t.ok(o["item"] == "beer" and o["table"] == 1 and o["reward"] == int(o["qty"] * unit * (1.25 if perk == "patient" else 1.0)) and o["total"] == (150.0 if perk == "patient" else 100.0), "sıcak sv.%d %s: %s" % [lv, perk, o])
	# ödül doğarken yazılır
	g.perk = ""
	g.orders = [g.new_order()]
	var was = g.orders[0]["reward"]
	g.tavern_level = 0
	t.ok(g.orders[0]["reward"] == was, "sonradan değişmez")
	# o masanın açık siparişi var: yeni sipariş masasız, bugünkü kuralla
	seed(3)
	var old = order_05(g)
	seed(3)
	t.ok(g.new_order() == old, "boş masa yoksa eski kural")
	# yalnız kuytu
	g.reset_game()
	g.interior.arranged = true
	g.interior.items.pop_front()
	var seen := {}
	for k in 300:
		var o = g.new_order()
		seen[o["item"]] = seen.get(o["item"], 0) + 1
		if o["table"] != 2 or o["total"] != 150.0 or o["reward"] != int(o["qty"] * {"wheat": 7.875, "wood": 7.875, "stone": 10.125}[o["item"]]): t.ok(false, "kuytu %s" % o)
	t.ok(seen.size() == 3 and not seen.has("beer") and seen.values().min() > 70, "eşit dağılım %s" % seen)
	g.medals = ["loyal"]; g.perk = "patient"
	var late = g.new_order()
	t.ok(late["total"] == 150.0 * 1.5 * 1.25 and late["reward"] == int(late["qty"] * (10.125 if late["item"] == "stone" else 7.875) * 1.25), "süre ve ödül çarpanları")
	# iki masa: ikisinden de gelir, biri doluysa öteki
	g.reset_game()
	g.interior.arranged = true
	var from := {}
	for k in 60: from[g.new_order()["table"]] = true
	t.ok(from.size() == 2 and from.has(1) and from.has(2), "rastgele masa %s" % from)
	g.orders = [{"item": "beer", "qty": 1, "reward": 1, "left": 9.0, "total": 9.0, "table": 1}]
	t.ok(range(20).all(func(_k): return g.new_order()["table"] == 2), "açık siparişi olan masadan gelmez")
	g.reset_game()

# ---------- main.gd kapıları ----------
func test_kapilar(t):
	var m = await t.open_game()
	var g = t.gm()
	t.ok(m.why_enter() == "", "girilebilir")
	m.set_hand(5)
	t.ok(m.why_enter() == "Önce elindekini yerleştir.", "elde jeton")
	m.set_hand(0)
	rich(g)
	m.try_start_building("windmill")
	t.ok(m.why_enter() == "Önce elindekini yerleştir.", "elde yapı")
	m.cancel_building()
	m._on_new_game_pressed()
	t.ok(m.why_enter() != "", "yeni oyun paneli açık")
	m.close_new_game_panel()
	g.week = 4; g.draw_quests()
	m.guests.quest_ui.open()
	t.ok(m.why_enter() == "Önce görev kartını kapat.", "görev kartı")
	m.guests.quest_ui.close()
	# zaman: üst üste çağrı bozmaz, önceki duraklama geri gelir
	for before in [false, true]:
		t.paused = before
		m.hold_time(true); m.hold_time(true)
		t.ok(t.paused, "eşya eldeyken durur")
		m.hold_time(false)
		t.ok(t.paused == before, "önceki hâl %s" % before)
		m.hold_time(false)
		t.ok(t.paused == before, "ikinci bırakış")
	t.paused = false
	# dışarısı: gizlenir ama çalışır; önceden gizli olan gizli kalır
	var kept = m.get_children().filter(func(c): return c != m.get_node("CanvasLayer") and c.get("visible") == true)
	var res = t.get_nodes_in_group("resources")[0]
	res.fare_uzerimde_mi = true
	m.inside = true
	m.hide_outside(true); m.hide_outside(true)
	t.ok(kept.size() >= 5 and kept.all(func(c): return not c.visible) and m.get_node("CanvasLayer").visible and not res.fare_uzerimde_mi, "gizlenenler %s" % [kept])
	var time = g.week_time
	await t.frames(5)
	t.ok(g.week_time > time, "dışarısı çalışır")
	# tık haritaya gitmez
	var before_target = m.manual_worker.target_pos if "target_pos" in m.manual_worker else m.manual_worker.position
	var gold = g.resources["gold"]
	var e = InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT; e.pressed = true
	for c in m.fog_layer.get_used_cells().slice(0, 1):
		e.position = m.get_canvas_transform() * m.fog_layer.to_global(m.fog_layer.map_to_local(c))
	m._unhandled_input(e)
	t.ok(g.resources["gold"] == gold and before_target == (m.manual_worker.target_pos if "target_pos" in m.manual_worker else before_target), "içerideyken bölge açılmaz")
	m.inside = false
	m.hide_outside(false)
	t.ok(kept.all(func(c): return c.visible), "hepsi geri gelir")
	m._unhandled_input(e)
	t.ok(g.resources["gold"] < gold, "dışarıda aynı tık bölgeyi açar")

func test_yukseltme(t):
	var m = await t.open_game()
	var g = t.gm()
	rich(g)
	m.upgrade_tavern()
	t.ok(g.tavern_level == 1 and g.interior.cells == [Vector2i(3, 0)] and not g.interior.drafting and not g.interior.arranged, "eski yükseltme yolu bir hücre açar")
	await t.frames(2)
	t.ok(read(g)["interior"]["cells"].size() == 1 and int(read(g)["tavern_level"]) == 1, "kaydedildi")
