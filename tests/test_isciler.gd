extends RefCounted
# İşçinin işi değişir (main.gd isten_al, worker_al; worker.gd is_ver) ve gece misafiri oda parası bırakır

func ws(m) -> Array:
	return m.world_map.get_children().filter(func(n): return "assigned_job" in n and not n.is_queued_for_deletion())

func test_is_degisir(t):
	var m = await t.open_game()
	var g = t.gm()
	var gold = g.resources["gold"]
	var total = g.workers_total
	var fee = g.worker_cost()
	m.isten_al("stone")
	t.ok(m.workers_idle == 1 and g.workers_total == total and g.worker_cost() == fee, "boştaki de işçidir, bedel oynamaz")
	m.isten_al("stone")
	t.ok(m.workers_idle == 1, "kimse yokken boşa alınmaz")
	m.worker_al("wheat")
	t.ok(m.workers_idle == 0 and m.workers_of("wheat").size() == 2 and g.workers_total == total and g.resources["gold"] == gold, "boştan geçiş bedava")
	m.worker_al("wheat")
	t.ok(g.workers_total == total + 1 and g.resources["gold"] == gold - fee, "boşta kimse yoksa yenisi alınır")

func test_yuk_kaybolmaz(t):
	var m = await t.open_game()
	var g = t.gm()
	var w = m.workers_of("stone")[0]
	w.yuk_ver("stone", 3)
	var stone = g.resources["stone"]
	m.isten_al("stone")
	t.ok(w.tasinan_miktar == 3 and w.current_state == w.State.RETURNING, "yük önce teslim edilir")
	w.on_arrival("base")
	t.ok(g.resources["stone"] >= stone + 3 and w.current_state == w.State.HOMING, "teslimden sonra tavernaya")
	w.on_arrival("home")
	w._physics_process(0.1)
	t.ok(w.current_state == w.State.RESTING and not w.visible, "gündüz de içeride bekler")
	m.worker_al("wood")
	t.ok(w.assigned_job == "wood" and w.visible and w.current_state == w.State.MOVING, "yeni işe çıkar")
	await t.frames(3)
	t.ok(m.get_node("View3D").chars[w].get_meta("job") == "wood", "kılığı da değişir")

func test_aksam_is_degisir(t):
	var m = await t.open_game()
	var g = t.gm()
	g.week_time = g.WEEK_LENGTH * 0.8
	m.isten_al("wood")
	m.worker_al("stone")
	t.ok(m.workers_of("stone").size() == 2 and m.workers_of("stone").all(func(w): return w.current_state != w.State.MOVING or w.tasinan_miktar == 0), "akşam işe çıkılmaz")
	g.week_time = 5.0
	for i in 4: await t.physics_frame
	t.ok(m.workers_of("stone").all(func(w): return w.current_state != w.State.RESTING), "sabah yeni işine gider")

func test_kayit(t):
	var m = await t.open_game()
	var g = t.gm()
	g.resources["gold"] = 5000
	for i in 4: m.worker_al("wheat")
	m.isten_al("wood")
	m.isten_al("stone"); m.worker_al("wheat")      # tek boştaki değil: biri çiftçi olur, biri boşta kalır
	var want = {}
	for w in ws(m): want[w.assigned_job] = want.get(w.assigned_job, 0) + 1
	t.ok(want == {"wheat": 6, "bos": 1}, "kurulum %s" % want)
	m.save_now()
	t.change_scene_to_file("res://Scenes/UI/main.tscn")
	await t.frames(6)
	m = t.current_scene
	var got = {}
	for w in ws(m): got[w.assigned_job] = got.get(w.assigned_job, 0) + 1
	t.ok(got == want and g.workers_total == 7 and m.workers_idle == 1, "sahnedeki işçiler fazladan sayılmaz: %s" % got)

func test_oda_parasi(t):
	var m = await t.open_game()
	var g = t.gm()
	var i = g.interior
	g.start_next_week("fame")
	var got = []
	var on = func(n, gold): got.append([n, gold])
	g.beds_paid.connect(on)
	var plain = g.resources["gold"]
	g.start_next_week("fame")
	t.ok(got.is_empty() and g.resources["gold"] == plain, "yataksız para yok")
	g.resources.merge({"gold": 90000, "wood": 90000, "stone": 90000}, true)
	i.begin()
	for n in 6: i.open_next()
	t.ok(i.open_cell(Vector2i(-1, 0)) and i.place("yatak", Vector2i(-1, 0), 0), "yatak kondu")
	i.commit()
	plain = g.resources["gold"]
	g.start_next_week("fame")
	t.ok(i.bed_pay() == 160 and got == [[1, 160]] and g.resources["gold"] == plain + 160, "sabah oda parası %s" % [got])
	t.ok(g.week_stats["gold"] == 160, "yeni haftanın kazancına yazılır: %d" % g.week_stats["gold"])
	g.beds_paid.disconnect(on)
	var ui = m.interior_ui
	ui.enter()
	while ui.busy: await t.process_frame
	var bed = ui.view.life.sitters.filter(func(s): return s.bed)
	t.ok(bed.size() == 1 and bed[0].state == ui.view.Life.AWAY and not bed[0].quilt.visible, "gündüz yatak boş")
	g.week_time = g.WEEK_LENGTH * 0.8
	await t.frames(2)
	t.ok(bed[0].state == ui.view.Life.COMING and bed[0].path.size() > 4, "akşam yürüyerek gelir")
	var at: Vector3 = ui.view.Shell.at(Vector2i(-1, 0))
	t.ok(Vector2(bed[0].path[-1].x - at.x, bed[0].path[-1].z - at.z).length() < 1.0, "yol yatakta biter")
	for k in 200: ui.view.life.tick(0.1, 1.0)
	t.ok(bed[0].state == ui.view.Life.SEATED and bed[0].quilt.visible, "yatar")

# Her kartın ve konmuş eşyanın bir açıklaması olur
func test_aciklamalar(t):
	var m = await t.open_game()
	var g = t.gm()
	var ui = m.interior_ui
	ui.enter(true)
	while ui.busy: await t.process_frame
	await t.frames(2)
	for id in ui.cards.keys() + ["salon", "misafir", "kiler", "ocak_kucuk", "ocak_buyuk"]:
		var e = ui.effect(id)
		t.ok(e.size() == 2 and e[0] != "" and e[1].length() > 8 and not "%d" in e[1] and not "%s" in e[1] and not "%%" in e[1], "%s: %s" % [id, e])
	ui.tip_card = ui.cards["masa_uzun"]["btn"]
	await t.frames(2)
	t.ok(ui.tip.visible and ui.tip_title.text == "Uzun masa" and not ui.tip.get_global_rect().intersects(ui.shelf.get_global_rect()), "kart açıklaması rafın üstünde")
	ui.tip_card = null
	ui.finish()
	for i in g.interior.items:
		if i["c"] == Vector2i(1, 1): t.ok(ui.effect(i["id"], i["no"])[1].begins_with("Sıcak masa"), "ocağın yanı sıcak")
		if i["c"] == Vector2i(0, 2): t.ok(ui.effect(i["id"], i["no"])[1].begins_with("Kuytu masa"), "uzaktaki kuytu")
	ui.hover = Vector2i(1, 1); ui.wall = []; ui.near_corner = false
	await t.frames(2)
	t.ok(ui.tip.visible and ui.tip_title.text == "Altıgen masa", "eşyanın üstünde açıklama")
	ui.hover = ui.NONE
	await t.frames(2)
	t.ok(not ui.tip.visible, "boşlukta yazı yok")
