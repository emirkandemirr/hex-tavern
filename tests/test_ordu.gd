extends RefCounted
# 0.9.0 Ordu: Taşkale elçisi, ticaret, kışla, sefer, yenilgi, kayıt (studio/tasarim/ordu.md, dilim 1)

const Kasaba = preload("res://tests/test_kasaba.gd")
const Savas = preload("res://Scripts/Deneme/savas.gd")
var k = Kasaba.new()

func army_town(t, types := ["shield", "shield", "archer"]) -> Node:
	var m = await k.town(t)
	var a = t.gm().army
	k.put_near(m, "barracks")
	for type in types: a.teams.append({"type": type, "rest": 0})
	return m

func go(a, n: int) -> bool:
	a.dice = n
	return a.march()

func envoy_comes(g, who := "taskale"):
	g.army.coming = who
	g.week = maxi(g.week, g.army.envoy_week)
	g.week_time = 89.0
	g.tick_week(1.5)

func test_elci(t):
	var m = await k.village(t)
	var g = t.gm()
	var a = g.army
	envoy_comes(g)
	t.ok(not a.envoy and not a.open(), "köyde elçi gelmez")
	k.put_near(m, "market"); g.give_founding()
	g.week_time = 40.0; g.tick_week(1.0)
	t.ok(a.open() and not a.envoy, "elçi haftanın ortasından sonra gelir")
	envoy_comes(g)
	await t.frames(2)
	t.ok(a.envoy and m.guests.envoy != null and m.army_board.btn.visible, "elçi geldi, kapıda ve düğmede")
	var seats: int = g.free_seats().size()
	g.week += 1; g.week_time = 50.0; g.tick_week(1.0)
	t.ok(a.envoy, "ertesi hafta aynı saate dek bekler")
	g.week_time = 91.0; g.tick_week(1.0)
	t.ok(not a.envoy and not a.road_cut() and g.free_seats().size() == seats, "cevapsız döndü, ceza bu hafta değil")
	g.week += 1; g.week_time = 0.0
	t.ok(a.road_cut(), "gelecek hafta yol kesik")
	g.interior.items.append({"no": 990, "id": "masa_altigen", "c": Vector2i(90, 90), "rot": 0})
	var all: int = 1 + g.interior.order_tables().size()
	g.eating = []
	for i in all - 1: g.eating.append({"table": 500 + i, "kind": "bar", "round": 9, "left": 50.0})
	t.ok(all >= 2 and g.free_seats().is_empty(), "bir yer boş kalır")
	g.week += 1
	t.ok(not a.road_cut() and not g.free_seats().is_empty(), "bir hafta sonra açılır")
	g.eating = []; g.interior.items.pop_back()
	g.week_time = 0.0
	envoy_comes(g)
	g.resources["gold"] = 1000
	t.ok(a.pay_toll() and g.resources["gold"] == 500 and a.toll() == 750 and a.steps == 0, "yol parası pahalanır, adım vermez")
	t.ok(a.envoy_week == g.week + 2, "iki hafta sonra yenisi")

func test_ticaret(t):
	var m = await k.town(t)
	var g = t.gm()
	var a = g.army
	envoy_comes(g)
	t.ok(a.set_deal("trade") and not a.envoy, "ticarete söz")
	g.resources.merge({"wood": 100, "wheat": 500, "beer": 10}, true)
	g.orders = [{"item": "beer", "qty": 4, "reward": 1, "left": 99.0, "total": 99.0, "table": -1}]
	t.ok(a.give() == 206 and g.resources["beer"] == 4 and g.resources["wheat"] == 400, "siparişin birası kalır: %s" % [a.given])
	t.ok(a.give() == 0, "verecek yok")
	t.ok(a.set_deal("war") and a.set_deal("trade") and a.given["wheat"] == 100, "söz değişir, mal durur")
	g.orders = []
	g.resources.merge({"wood": 90, "beer": 100}, true)
	a.give()
	t.ok(a.steps == 1 and a.deal == "" and a.given.is_empty() and g.resources["beer"] == 46, "tamamlanınca bir adım")
	for i in 2:
		envoy_comes(g)
		a.set_deal("trade")
		g.resources.merge({"wood": 900, "wheat": 900, "beer": 900}, true)
		a.give()
	t.ok(a.friend("taskale") and a.coming != "taskale", "üç ticaretle, savaşmadan dost")
	g.week += 5
	envoy_comes(g)
	t.ok(a.envoy and a.at == "kurucay", "dosttan elçi gelmez, sıradaki köy gelir")
	t.ok(g.gate_cost() == {"wood": 200, "stone": 225} and a.team_cost("shield")["stone"] == 45 and g.GATE_COST["stone"] == 300, "taş %25 ucuz")

func test_kisla(t):
	var m = await k.village(t)
	var g = t.gm()
	var a = g.army
	k.put_near(m, "barracks")
	t.ok(not a.barracks, "köyde kışla yok")
	k.put_near(m, "market"); g.give_founding()
	t.ok(not a.hire("shield"), "kışlasız takım yok")
	var stone: int = g.resources["stone"]
	k.put_near(m, "barracks")
	t.ok(a.barracks and g.resources["stone"] == stone - 200, "kışla kuruldu")
	k.put_near(m, "barracks")
	t.ok(m.village.places.filter(func(p): return p["id"] == "barracks").size() == 1, "ikinci kışla yok")
	t.ok("Kışla" in m.village.describe(m.village.places[-1]["cell"]), "ipucu")
	for i in 3:
		t.ok(a.hire(["shield", "archer", "shield"][i]) and not a.hire("shield"), "haftada bir takım")
		t.ok(a.teams.size() == i, "hafta sonunu bekler")
		g.week_time = g.WEEK_LENGTH; g.tick_week(0.1); g.start_next_week("")
		t.ok(a.teams.size() == i + 1, "katıldı")
	t.ok(not a.hire("shield"), "kışla dolu")
	t.paused = false      # hafta özeti elle geçildi
	await t.frames(3)
	t.ok(m.guests.guards.size() == 3, "avluda üç asker")
	m.save_now()
	t.change_scene_to_file("res://Scenes/UI/main.tscn")
	await t.frames(6)
	t.ok(a.barracks and a.teams.map(func(x): return x["type"]) == ["shield", "archer", "shield"], "kayıttan")

func test_sefer_kural(t):
	var m = await army_town(t)
	var g = t.gm()
	var a = g.army
	t.ok(not go(a, 3), "davetsiz sefer yok")
	envoy_comes(g)
	a.set_deal("war")
	g.resources["beer"] = 59
	t.ok(a.beer_for(4) == 60 and not go(a, 4) and g.resources["beer"] == 59, "bira yetmez")
	g.resources["beer"] = 100
	t.ok(go(a, 4) and g.resources["beer"] == 40 and a.sortie["dice"] == 4 and a.sortie["strength"] == 12, "bira ödendi")
	t.ok(go(a, 4) and g.resources["beer"] == 40, "süren sefer ikinci kez ödemez")
	t.ok(not a.set_deal("trade"), "sefer sürerken söz değişmez")
	a.from_save(JSON.parse_string(JSON.stringify(a.to_save())))
	t.ok(a.sortie["who"] == [0, 1, 2] and a.sortie["seed"] is int, "sefer kayıttan: %s" % [a.sortie])
	a.come_back({"result": -1, "lost": [0, 2]})
	t.ok(a.steps == 0 and a.lesson and a.deal == "war" and a.ready_teams() == [1], "yenilgi: ikisi yaralı, davet sürer")
	t.ok(a.why_march() != "", "tek takımla çıkılmaz")
	g.week += 1
	t.ok(a.ready_teams().size() == 1, "gelecek hafta da dinlenir")
	g.week += 1
	t.ok(go(a, 2) and a.sortie["dice"] == 3, "sonra hazır, bir zar fazla")
	a.come_back({"result": 1, "lost": [0]})
	t.ok(a.steps == 2 and not a.lesson and a.deal == "" and a.ready_teams().size() == 3, "zafer iki adım, yaralı yok")
	envoy_comes(g); a.set_deal("war")
	t.ok(a.strength() == 18, "yakınlaştıkça güçlü rakip")
	g.resources["beer"] = 100
	go(a, 3); a.come_back({"result": 0, "lost": []})
	t.ok(a.friend(), "beraberlik bir adım")
	t.ok(a.come_back({"result": 1, "lost": []}).is_empty(), "sefersiz sonuç işlenmez")

# Baştan sona: tahta, meydan sahnesi, dönüş
func test_sefer_yolculugu(t):
	var m = await army_town(t, ["shield", "archer"])
	var g = t.gm()
	var a = g.army
	g.week = 7
	envoy_comes(g); a.set_deal("war")
	g.resources["beer"] = 100
	m.save_now()
	m.army_board.toggle()
	await t.frames(3)
	t.ok(m.army_board.visible and m.army_board.find_child("yola", true, false) != null, "tahtada Yola çık")
	var clock: float = g.week_time
	m.army_board.find_child("yola", true, false).pressed.emit()
	var guard := 0
	while (t.current_scene == null or t.current_scene == m or not "war" in t.current_scene) and guard < 3000:
		guard += 1
		await t.frames(1)
	await t.frames(5)
	var b = t.current_scene
	t.ok("war" in b and b.war.teams.size() == 2 and b.war.strength == 12 and b.war.morale == 3, "meydan iki takımla açıldı")
	if not "war" in b: return
	clock = g.week_time
	t.ok(g.resources["beer"] == 80 and b.battle.visible, "20 bira gitti")
	for turn in 3:
		if turn == 0:
			b.war.place(0, 0); b.war.place(1, 1)
		b._on_main()
		for i in b.war.dice.size(): b.war.put(i, i % 2)
		b._on_main()
		b.fast = true; Engine.time_scale = 7.0
		guard = 0
		while b.charging and guard < 5000:
			guard += 1
			await t.frames(1)
		b._on_main()
	var res: int = b.war.result()
	t.ok(b.overlay.find_child("eve", true, false) != null, "Eve dön")
	t.ok(g.week_time == clock, "meydandayken şehirde zaman durur")
	b.overlay.find_child("eve", true, false).pressed.emit()
	await t.frames(8)
	m = t.current_scene
	t.ok("village" in m and g.week == 7 and a.sortie.is_empty(), "eve dönüldü")
	t.ok(a.steps == a.GAIN[res] and a.deal == ("war" if res < 0 else ""), "sonuç %d işlendi" % res)
	t.ok(g.resources["beer"] <= 82 and not m.army_board.leaving, "bira geri gelmez")

func test_savas_iki_takim(t):
	var w := Savas.new()
	w.kinds = ["shield", "archer"]
	w.start(12, 2, 3)
	w.place(0, 0)
	t.ok(not w.can_roll(), "biri rafta")
	w.place(1, 1)
	t.ok(w.can_roll() and w.power(0)["total"] == 3 and w.power(2)["total"] == 1, "iki takımla kural aynı")

func test_eski_kayit(t):
	var g = t.gm()
	var a = g.army
	a.teams = [{"type": "shield", "rest": 3}]; a.steps = 2; a.envoy = true
	a.from_save({})
	t.ok(a.teams.is_empty() and a.steps == 0 and not a.envoy and a.sortie.is_empty(), "ordusuz kayıt boş başlar")
	a.from_save({"teams": [{"type": "ejder"}, {"type": "archer"}], "sortie": {"who": [4], "dice": 3, "seed": 1, "strength": 12, "kinds": [], "lesson": false}})
	t.ok(a.teams.size() == 1 and a.sortie.is_empty(), "bozuk veri atılır")
	g.reset_game()
	t.ok(a.teams.is_empty(), "yeni oyunda sıfır")

# ---------- 0.9.3: üç köy ----------
func test_uc_koy(t):
	var m = await k.town(t)
	var g = t.gm()
	var a = g.army
	var seen := []
	for i in 4:
		g.week = maxi(g.week, a.envoy_week); g.week_time = 89.0; g.tick_week(1.5)
		seen.append(a.at)
		g.resources["gold"] = 9000
		a.pay_toll()
	t.ok(seen == ["taskale", "kurucay", "yedikuyu", "taskale"], "elçiler sırayla: %s" % [seen])
	t.ok(a.bonds["taskale"]["tolls"] == 2 and a.bonds["kurucay"]["tolls"] == 1, "yol parası köy köy pahalanır")
	envoy_comes(g, "yedikuyu")
	await t.frames(2)
	t.ok(m.guests.envoy.get_meta("model") == "char_envoy_yedikuyu", "kendi elçisi")
	t.ok(a.wants.size() == 3 and a.wants["gold"] == 300 and a.gain("trade") == 2, "zarla iki mal daha: %s" % [a.wants])
	var asked: Dictionary = a.wants.duplicate()
	a.set_deal("trade")
	a.from_save(JSON.parse_string(JSON.stringify(a.to_save())))
	t.ok(a.at == "yedikuyu" and a.wants == asked and a.bonds["taskale"]["tolls"] == 2, "kayıttan aynı liste")
	g.resources.merge({"wood": 900, "wheat": 900, "stone": 900, "beer": 900}, true)
	a.give()
	t.ok(a.steps == 2 and a.deal == "", "Yedikuyu ticareti iki adım")
	a.bonds["yedikuyu"]["steps"] = 3
	g.favors = 0; g.week = 20; a.new_week()
	g.week = 21; a.new_week()
	t.ok(g.favors == 1, "iki haftada bir hatır")

func test_ziyafet(t):
	await k.town(t)
	var g = t.gm()
	var a = g.army
	envoy_comes(g, "kurucay")
	if g.interior.order_tables().is_empty():
		t.ok(not a.set_deal("feast") and a.envoy, "masasız ziyafet yok")
		g.interior.items.append({"no": 990, "id": "masa_altigen", "c": Vector2i(90, 90), "rot": 0})
	g.interior.items.append({"no": 991, "id": "masa_altigen", "c": Vector2i(91, 90), "rot": 0})
	t.ok(a.set_deal("feast") and a.goods() == {"beer": 60} and a.gain("feast") == 2, "ziyafete söz")
	var all: int = 1 + g.interior.order_tables().size()
	g.orders = []; g.eating = []
	for i in all - 1: g.eating.append({"table": 500 + i, "kind": "bar", "round": 9, "left": 50.0})
	t.ok(g.free_seats().is_empty(), "heyet bir yer tutar")
	g.resources["beer"] = 25
	a.hold = true
	t.ok(a.give() == 25 and a.held() == 35, "azar azar")
	g.resources["beer"] = 50
	a.give()
	t.ok(a.steps == 2 and a.deal == "" and g.resources["beer"] == 15 and not g.free_seats().is_empty(), "bitince iki adım, yer açılır")
	envoy_comes(g, "taskale")
	a.set_deal("trade")
	g.resources.merge({"wood": 0, "wheat": 0, "beer": 90}, true)
	a.give()
	t.ok(a.given["beer"] == 60 and a.set_deal("feast") and a.deal == "" and a.steps == 1, "birası verilmiş söz ziyafete dönünce tamamlanır")
	g.eating = []

func test_gonullu(t):
	await army_town(t)
	var g = t.gm()
	var a = g.army
	a.bonds["kurucay"]["steps"] = 3
	envoy_comes(g); a.set_deal("war")
	g.resources["beer"] = 100
	t.ok(go(a, 3) and g.resources["beer"] == 70, "gönüllü bira istemez")
	t.ok(a.sortie["kinds"].size() == 4 and a.sortie["who"] == [0, 1, 2, -1] and a.sortie["name"] == "Taşkale", "dördüncü takım")
	a.from_save(JSON.parse_string(JSON.stringify(a.to_save())))
	t.ok(a.sortie["who"][3] == -1, "kayıttan")
	a.come_back({"result": -1, "lost": [0, 3]})
	t.ok(a.ready_teams() == [1, 2], "gönüllü kışlada yatmaz")

func test_dort_koy_sofrasi(t):
	var m = await k.town(t)
	var g = t.gm()
	var a = g.army
	m.win_seen = true      # tebrik paneli araya girmesin
	for id in a.bonds: a.bonds[id]["steps"] = 3
	g.week += 4
	g.week_time = 89.0; g.tick_week(1.5)
	t.ok(not a.envoy and a.all_friends(), "herkes dost, elçi gelmez")
	g.interior.grant_prizes()
	t.ok(["flama_taskale", "flama_kurucay", "flama_yedikuyu"].all(func(x): return g.interior.store.get(x, 0) == 1), "üç flama depoda")
	g.week_time = g.WEEK_LENGTH; g.tick_week(0.1)
	await t.frames(3)
	await t.click("Devam")
	t.ok(not a.sofra and m.find_children("*", "Label", true, false).any(func(l): return l.text == "Dört Köy Sofrası" and l.is_visible_in_tree()), "sofra kuruldu")
	await t.click("Oynamaya devam et")
	t.ok(a.sofra, "bir kez")
	a.from_save(JSON.parse_string(JSON.stringify(a.to_save())))
	t.ok(a.sofra and a.all_friends(), "kayıttan")

# Yalnız Taşkale'yi bilen 0.9.2 kaydı
func test_092_kaydi(t):
	var a = t.gm().army
	a.from_save({"steps": 2.0, "lesson": true, "tolls": 1.0, "envoy_week": 9.0, "deal": "trade", "given": {"wood": 40.0, "beer": 10.0}, "teams": []})
	t.ok(a.at == "taskale" and a.steps == 2 and a.lesson and a.tolls == 1, "dostluk Taşkale'ye geçer")
	t.ok(a.trade_left("wood") == 110 and a.trade_left("beer") == 50 and a.coming == "kurucay", "yarım ticaret sürer")
	a.from_save({"steps": 3.0, "envoy_week": 9.0})
	t.ok(a.friend("taskale") and not a.all_friends() and a.coming == "kurucay", "dost Taşkale'den sonra Kuruçay")
	a.from_save({})

# Bira biriktirme: masalar bekler, taverna üst sınırı aşar
func test_biriktir(t):
	await army_town(t)
	var g = t.gm()
	var a = g.army
	envoy_comes(g)
	a.set_deal("war")
	a.dice = 4
	g.resources["beer"] = 50
	var goal: int = g.beer_goal()
	t.ok(g.portions("beer") > 0 and a.held() == 0, "biriktirmeden masalar içer")
	a.hold = true
	t.ok(g.reserved("beer") == 60 and g.portions("beer") == 0 and g.beer_goal() == goal + 60, "60 bira saklanır, sınır genişler")
	t.ok(a.beer_room() == 50 and a.why_march() != "" and g.saving_beer(), "daha yetmez")
	g.resources["beer"] = 62
	t.ok(a.march() and g.resources["beer"] == 2 and not a.hold, "yetince çıkılır")
	a.come_back({"result": 0, "lost": []})
	envoy_comes(g); a.set_deal("trade"); a.hold = true
	g.resources["beer"] = 20
	t.ok(a.trade_room("beer") == 20 and g.portions("beer") == 0, "ticarette de")
	a.give()
	t.ok(a.given["beer"] == 20 and a.held() == 40, "verdikçe azalır")


# ---------- 0.9.4: surlar ve savunma ----------
const Sehir = preload("res://tests/test_sehir.gd")

func gated(t) -> Node:
	var c = Sehir.new()
	var m = await c.city(t)
	for x in [2, 1, 0]:
		if m.tile_map.get_cell_source_id(Vector2i(x, 7)) == -1: m.do_unlock(Vector2i(x, 7), "")
		k.put(m, "road", Vector2i(x, 7))
	t.gm().resources.merge({"stone": 5000, "wood": 5000, "gold": 5000}, true)
	k.put(m, "gate", m.village.linked.keys().filter(func(x): return m.village.ring(x) == m.village.GATE_RING)[0])
	return m

func test_surlar(t):
	var m = await gated(t)
	var g = t.gm()
	var a = g.army
	var v = m.village
	var edges: Array = v.wall_edges()
	var count := func(id): return edges.filter(func(e): return e[2] == id).size()
	t.ok(edges.size() == 54 and count.call("gate") == 1 and count.call("middle") == 17 and count.call("left") == 18 and count.call("right") == 18,
		"üç kol: %s" % [["gate", "middle", "left", "right"].map(count)])
	var stone: int = g.resources["stone"]
	t.ok(a.build_wall("left") and g.resources["stone"] == stone - 720 and not a.build_wall("left"), "kol bir kez kurulur")
	await t.frames(3)
	var view = m.get_node("View3D")
	var drawn := func(): return view.walls.values().reduce(func(n, w): return n + w.multimesh.instance_count, 0)
	t.ok(drawn.call() == 18, "18 parça çizildi: %d" % drawn.call())
	a.build_wall("middle"); a.build_wall("right")
	await t.frames(3)
	t.ok(a.walled() and drawn.call() == 53 and view.wall_gaps < 27, "çember tamam, geçit %d" % view.wall_gaps)
	t.ok(m.guests.guards.size() == 2, "kapıda iki nöbetçi")
	# surun dışında bir kaynak: işçinin çizgisi dolu surdan geçmez, geçit en çok bir kenar ötede
	var gate_cell: Vector2i = v.gate()["cell"]
	var far: Array = edges.filter(func(e): return e[2] != "gate" and e[0] != gate_cell and m.tile_map.get_cell_source_id(e[1]) == -1).map(func(e): return e[1])
	var was: int = view.wall_gaps
	m.do_unlock(far[far.size() / 2], "wood")
	await t.frames(4)
	var line: Array = view.work_lines().filter(func(l): return l[0].distance_to(view.cell_pos(far[far.size() / 2])) < 0.6)[0]
	var hit := []
	for i in edges.size():
		var p: Vector3 = view.cell_pos(edges[i][0]); var q: Vector3 = view.cell_pos(edges[i][1])
		var mid := Vector2(p.x + q.x, p.z + q.z) / 2.0; var side := Vector2(q.x - p.x, q.z - p.z).normalized().orthogonal() * 0.5
		if Geometry2D.segment_intersects_segment(mid - side, mid + side, Vector2(line[0].x, line[0].z), Vector2(line[1].x, line[1].z)) != null: hit.append(i)
	var open: Dictionary = view.wall_openings(edges)
	t.ok(hit.size() > 0 and hit.all(func(i): return open.has(i) or open.has(i - 1)) and view.wall_gaps > was, "geçit açıldı: çizgi %s, geçit %s" % [hit, open.keys()])
	a.envoy = true; a.envoy_week = g.week - 1; g.week_time = 91.0; g.tick_week(1.0)
	t.ok(not a.envoy and a.cut_week <= g.week, "surlar tamamsa yol kesilmez")
	a.walls["right"] = true
	stone = g.resources["stone"]
	t.ok(not a.walled() and a.wall_cost("right")["stone"] == 180 and a.build_wall("right") and g.resources["stone"] == stone - 180 and a.walled(), "onarım bedelin çeyreği")
	a.from_save(JSON.parse_string(JSON.stringify(a.to_save())))
	t.ok(a.walls == {"left": false, "middle": false, "right": false}, "surlar kayıttan")
	m.army_board.show_page("walls")
	await t.frames(3)
	t.ok(m.army_board.visible and m.army_board.title.text == "Surlar", "sur sayfası")

func test_savunma(t):
	await k.town(t)
	var g = t.gm()
	var a = g.army
	envoy_comes(g)
	t.ok(not a.set_deal("raid") and a.envoy, "takımsız çağrılmaz")
	for x in ["shield", "shield", "archer"]: a.teams.append({"type": x, "rest": 0})
	t.ok(a.set_deal("raid") and a.strength() == 16, "gelin alın, dört güç fazla")
	g.resources.merge({"wood": 1000, "wheat": 200, "beer": 100}, true)
	t.ok(not go(a, 3), "bu hafta gelmezler")
	g.week += 1
	a.walls = {"middle": false}
	t.ok(a.loot() == {"wood": 100, "wheat": 20, "beer": 10}, "en çok onda biri: %s" % [a.loot()])
	t.ok(go(a, 3) and a.sortie["walls"] == [false, true, false] and a.sortie["loot"]["beer"] == 7, "savunma kuruldu: %s" % [a.sortie])
	a.from_save(JSON.parse_string(JSON.stringify(a.to_save())))
	t.ok(a.sortie["walls"] == [false, true, false] and a.sortie["loot"]["wood"] == 100 and a.deal == "raid", "kayıttan")
	var out: Dictionary = a.come_back({"result": -1, "lost": [0], "fronts": [0, 1]})
	t.ok(g.resources["wood"] == 900 and g.resources["wheat"] == 180 and g.resources["beer"] == 63, "yalnız yazılan mal gitti")
	t.ok(out["broken"] == "middle" and not a.whole("middle") and a.ready_teams().size() == 3, "kol çatladı, kimse yatmaz")
	t.ok(a.deal == "" and a.lesson and a.bonds["taskale"]["steps"] == 0, "giderler, gelecek savaşta bir zar fazla")

func test_savas_sur(t):
	var w := Savas.new()
	w.walls = [true, false, false]
	w.start(18, 2, 3)
	w.place(0, 1); w.place(1, 1); w.place(2, 2)
	t.ok(w.power(0)["total"] == 2 and w.power(1)["wall"] == 0, "sur iki güç")
	w.intent = [9, 2, 7]
	w.roll()
	for i in w.dice.size(): w.put(i, 1)
	var r: Array = w.charge()
	t.ok(r[0]["by_wall"] and w.flags[0] == 0 and w.flags[2] == -1, "ilk turda sancağı tutar")
	w.next_round(); w.intent = [9, 2, 7]; w.roll()
	for i in w.dice.size(): w.put(i, 1)
	w.charge()
	t.ok(w.flags[0] == -1, "sonra tutmaz")
