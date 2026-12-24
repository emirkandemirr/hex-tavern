extends RefCounted
# İçerideki canlılık (interior_life.gd): sevinç, altın, kadeh. Yalnız görünüş; kupa hep yerine döner.

func _enter(t) -> Node:
	var m = await t.open_game()
	for on in 2:
		for i in 600:
			if not m.interior_ui.busy: break
			await t.process_frame
		if on == 0: m.interior_ui.enter()
	t.gm().week_time = t.gm().WEEK_LENGTH * 0.9      # akşam: bütün masalar dolu
	m.interior_ui.view.set_process(false)
	m.interior_ui.view.life.expect(func(_s): return true, true)
	return m


func _order(table: int) -> Dictionary:
	return {"item": "beer", "qty": 1, "reward": 50, "left": 60.0, "total": 100.0, "table": table}


func test_teslimde_siparisin_masasi_sevinir(t):
	var m = await _enter(t)
	var g = t.gm()
	var v = m.interior_ui.view
	var table = v.groups[1]
	g.resources["beer"] = 5
	g.orders = [_order(table.no)]
	t.ok(g.fulfill_order(0), "sipariş teslim edildi")
	t.ok(v.life.moods.has(table.node) and v.life.moods[table.node][0], "siparişi veren masa sevindi")
	t.ok(v.life.coins.size() == v.life.COINS, "altınlar havalandı")
	for i in 40: v.life.tick(0.1, 0.0)
	t.ok(v.life.coins.is_empty() and v.life.moods.is_empty(), "altın ve sevinç bitti")
	g.orders = [_order(-1)]
	g.fulfill_order(0)
	t.ok(v.life.moods.size() == 1, "masasız siparişte bir masa sevinir")


func test_kacan_siparis_uzer(t):
	var m = await _enter(t)
	var g = t.gm()
	var v = m.interior_ui.view
	var o := _order(v.groups[0].no)
	g.order_event.emit("failed", o)
	t.ok(v.life.moods.get(v.groups[0].node, [true])[0] == false, "kaçan siparişin masası üzülür")
	t.ok(v.life.coins.is_empty(), "kaçan siparişte altın uçmaz")


func test_kadeh_kalkar_degerken_ses_verir_yerine_doner(t):
	var m = await _enter(t)
	var life = m.interior_ui.view.life
	var table: Node3D = m.interior_ui.view.groups[0].node
	var who = life.sitters.filter(func(s): return s.table == table and s.mug != null)
	t.ok(who.size() >= 2, "masada kadeh kaldıracak iki kişi var")
	var n := [0]
	life.clinked.connect(func(): n[0] += 1)
	life.start_toast(table)
	var high := 0.0
	for i in 60:
		life.toast_in = 99.0
		life.tick(0.05, 0.0)
		high = maxf(high, who[0].mug.position.y - who[0].home.origin.y)
	t.ok(high > 0.08, "kupa masadan kalktı: %.2f" % high)
	t.ok(n[0] == 1, "kadehler bir kez tokuştu: %d" % n[0])
	life.clock = life.SIP * 100.0 - who[0].phase + 5.0      # yudum arası
	life.tick(0.0, 0.0)
	t.ok(who[0].mug.transform.is_equal_approx(who[0].home), "kupa yerine döndü")


func test_kadeh_kaldiran_masa_kaldirilabilir(t):
	var m = await _enter(t)
	var ui = m.interior_ui
	var g = ui.view.groups[0]
	ui.view.life.start_toast(g.node)
	ui.view.life.feel(ui.view.groups[1].node, true)
	ui.furnish()
	ui.rules.put_away(g.no)
	await t.frames(5)
	t.ok(ui.view.life.toast == null, "masası giden kadeh yarıda kalır")
	t.ok(ui.view.life.sitters.all(func(s): return is_instance_valid(s.body) and (s.mug == null or is_instance_valid(s.mug))), "silinen kişi kalmadı")
