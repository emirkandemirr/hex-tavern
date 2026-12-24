extends RefCounted
# Gündüz ve akşam: işçiler akşam tavernaya girer, sabah çıkar; akşam daha çok müşteri gelir; müşteriler yürüyüp masaya oturur.

func _evening(t):
	t.gm().week_time = t.gm().WEEK_LENGTH * 0.75


func _workers(m) -> Array:
	return m.world_map.get_children().filter(func(n): return "assigned_job" in n)


func test_isciler_aksam_tavernaya_girer_sabah_cikar(t):
	var m = await t.open_game()
	var g = t.gm()
	var ws := _workers(m)
	ws[0].yuk_ver("wood", 1)
	var wood: int = g.resources["wood"]
	Engine.time_scale = 8.0
	for i in 900:
		_evening(t)
		await t.process_frame
		if ws.all(func(w): return w.current_state == w.State.RESTING): break
	t.ok(ws.all(func(w): return w.current_state == w.State.RESTING and not w.visible), "akşam herkes içeride")
	t.ok(g.resources["wood"] > wood, "eldeki yük kaybolmadı")
	var r = t.get_nodes_in_group("resources")[0]
	ws[0].go_harvest(r)
	ws[0].move_to(Vector2.ZERO)
	t.ok(ws[0].current_state == ws[0].State.RESTING, "akşam emir verilmez")
	for i in 400:
		g.week_time = 10.0
		await t.process_frame
		if ws.all(func(w): return w.visible): break
	Engine.time_scale = 1.0
	t.ok(ws.all(func(w): return w.visible), "sabah herkes çıktı")
	t.ok(ws.filter(func(w): return w.assigned_job != "none").all(func(w): return w.current_state != w.State.RESTING), "sabah iş başladı")


func test_aksam_kalabalik(t):
	await t.open_game()
	var g = t.gm()
	for rep in [0, 20, 80]:
		g.reputation = rep
		g.week_time = 0.0
		var day: float = g.crowd_gap()
		_evening(t)
		var night: float = g.crowd_gap()
		t.ok(night < day, "akşam daha sık gelirler")
		var n: float = g.WEEK_LENGTH * (g.EVENING / day + (1.0 - g.EVENING) / night)
		t.ok(absf(n - g.crowd()) < 0.5, "itibar %d: haftada %.1f, yazan %.1f" % [rep, n, g.crowd()])


func test_musteriler_disaridan_gelir(t):
	var m = await t.open_game()
	var tav = m.get_node("WorldMap/Tavern")
	var before: int = tav.get_child_count()
	for i in 12: tav.spawn_guest(true)
	t.ok(tav.guests_alive == tav.EVENING_GUESTS, "kapıda en çok %d kişi" % tav.EVENING_GUESTS)
	for i in range(before, tav.get_child_count()):
		t.ok(absf(tav.get_child(i).position.x - tav.DOOR.x) >= 200.0, "müşteri uzaktan yola çıkar")


func test_iceride_yuruyup_otururlar(t):
	var m = await t.open_game()
	for i in 600:
		if not m.interior_ui.busy: break
		await t.process_frame
	var g = t.gm()
	g.week_time = 24.0
	g.order_cooldown = 1000.0
	g.eating = []
	g.orders = [{"item": "beer", "qty": 2, "reward": 40, "left": 900.0, "total": 900.0, "table": 1, "kind": "hot", "round": 1}]      # yalnız ilk masa dolu
	m.interior_ui.enter()
	for i in 600:
		if not m.interior_ui.busy: break
		await t.process_frame
	var v = m.interior_ui.view
	var life = v.life
	var who: Array = life.sitters.filter(func(s): return s.mug != null)
	var full: int = who.filter(func(s): return s.state == life.SEATED).size()
	t.ok(full > 0 and full < who.size(), "yalnız siparişi olan masa dolu: %d/%d" % [full, who.size()])
	v.set_process(false)
	life.expect(func(_s): return true)
	var walk: Array = who.filter(func(s): return s.state == life.COMING)
	t.ok(walk.size() == who.size() - full, "gelenler yürür")
	var centers: Array = v.groups.map(func(g): return g.node.global_position)
	var near := INF
	for i in 1200:
		life.tick(1.0 / 60.0, 1.0)
		for s in walk:
			if s.state == life.COMING and s.gone > 0.0 and s.path[-1].distance_to(s.body.global_position) > 0.5:
				for c in centers: near = minf(near, Vector2(s.body.global_position.x - c.x, s.body.global_position.z - c.z).length())
	t.ok(near > 0.6, "masanın içinden geçmez: %.2f" % near)
	t.ok(who.all(func(s): return s.state == life.SEATED and s.body.visible and s.mug.visible), "hepsi oturdu, kupası geldi")
	t.ok(who.all(func(s): return Vector2(s.body.position.x - s.place.origin.x, s.body.position.z - s.place.origin.z).length() < 0.01), "herkes kendi yerinde")
	life.expect(func(_s): return false)
	for i in 1200: life.tick(1.0 / 60.0, 1.0)
	t.ok(who.all(func(s): return s.state == life.AWAY and not s.body.visible and not s.mug.visible), "gidenler çıktı")


func test_muzik_iki_katman(t):
	var m = await t.open_game()
	var s = m.sound
	t.ok(s.MUSIC[0].get_length() == s.MUSIC[1].get_length() and s.MUSIC[0].get_length() > 50.0, "katmanlar aynı uzunlukta")
	for w in s.MUSIC: t.ok(w.loop_mode == AudioStreamWAV.LOOP_FORWARD, "müzik başa sarar")
	s.music_t = 10.0
	t.gm().week_time = 0.0
	s._process(0.0)
	t.ok(s.music.playing and s.layers.get_sync_stream_volume(1) < -50.0, "gündüz yalnız lavta")
	_evening(t)
	s._process(0.0)
	t.ok(s.layers.get_sync_stream_volume(1) > -3.0, "akşam flüt ve davul biner")
	s.music_t = s.MUSIC_PLAY
	s._process(0.0)
	t.ok(not s.music.playing and s.music_t < 0.0, "iki turdan sonra susar")
