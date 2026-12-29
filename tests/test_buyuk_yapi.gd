extends RefCounted
# 0.9.12 Büyük yapılar: Su Kemeri (studio/tasarim/buyuk_isler.md B)

const K = preload("res://tests/test_kasaba.gd")
var k = K.new()

func crew(m) -> Array:
	return m.world_map.get_children().filter(func(n): return "santiye" in n and n.santiye != Vector2.INF)

# Kasaba ve 14 işçi
func town(t) -> Node:
	var m = await k.town(t)
	var g = t.gm()
	g.resources["gold"] = 90000
	while g.workers_total < 14: m.worker_al(["wood", "wheat", "wood", "stone"][g.workers_total % 4])
	return m

func test_uc_asama(t):
	var m = await town(t)
	var g = t.gm()
	var v = m.village
	t.ok(g.stage == 2 and g.why_work("aqueduct") == "", "kasabada açık: %s" % g.why_work("aqueduct"))
	var had: Dictionary = g.resources.duplicate()
	k.put_near(m, "aqueduct")
	var p: Dictionary = v.places[-1]
	t.ok(p["id"] == "aqueduct" and g.resources["gold"] == had["gold"] - 5000 and g.resources["stone"] == had["stone"] - 600, "ilk aşama ödendi")
	t.ok(crew(m).size() == 10 and crew(m).all(func(w): return w.bosta() and w.santiye == p["node"].global_position), "10 işçi şantiyede: %d" % crew(m).size())
	t.ok(["wood", "wheat", "stone"].all(func(j): return m.workers_of(j).any(func(w): return w.santiye == Vector2.INF)), "her işte biri kalır")
	t.ok(p["node"].get_meta("step") == 1 and "Su Kemeri, 0/3" in v.describe(p["cell"]), v.describe(p["cell"]))
	var gold: int = g.resources["gold"]
	v.start("aqueduct")
	t.ok(g.resources["gold"] == gold and g.why_work("aqueduct") != "", "aşama sürerken ikincisi başlamaz")
	g.tick_work(100.0)
	t.ok(g.works["aqueduct"] == 0 and is_equal_approx(g.work["left"], 50.0), "yarısı")
	m.save_now()
	t.change_scene_to_file("res://Scenes/UI/main.tscn")
	await t.frames(6)
	m = t.current_scene; v = m.village
	m.world_map.process_mode = Node.PROCESS_MODE_DISABLED
	t.ok(g.work.get("id") == "aqueduct" and g.work["left"] > 40.0 and g.work["left"] <= 50.0 and crew(m).size() == 10, "kayıttan: %s, ekip %d" % [g.work, crew(m).size()])
	g.tick_work(60.0)
	t.ok(g.works["aqueduct"] == 1 and g.work.is_empty() and crew(m).is_empty(), "aşama bitti, işçiler döndü")
	for step in [2, 3]:
		t.ok(g.seasons.mult("wheat", 15) == 0.6, "bitmeden etkisi yok")
		var before: int = g.resources["gold"]
		v.start("aqueduct")
		t.ok(m.current_ghost == null and g.resources["gold"] == before - g.WORKS["aqueduct"]["cost"][step - 1]["gold"] and crew(m).size() == 10, "%d. aşama yerinde başlar" % step)
		t.ok(v.places[-1]["node"].get_meta("step") == 2, "su iş bitmeden akmaz")
		g.tick_work(151.0)
	t.ok(g.work_built("aqueduct") and v.places[-1]["node"].get_meta("step") == 3, "bitti")
	t.ok(g.seasons.mult("wheat", 15) == 1.0 and g.seasons.mult("grape", 15) == 1.0 and g.seasons.mult("wheat", 13) == 1.3 and g.seasons.mult("stew", 15) == 1.15, "kış tarlaya dokunmaz, başka şey değişmez")
	g.week = 14
	t.ok(g.seasons.forecast() != "" and "az" not in g.seasons.forecast(), g.seasons.forecast())
	g.week = 13
	t.ok(g.seasons.forecast() == "", "biriktir uyarısı kalkar")
	v.start("aqueduct")
	t.ok(g.work.is_empty() and v.places.filter(func(x): return x["id"] == "aqueduct").size() == 1, "ikincisi yok")
	g.inns.start(); g.load_town({})

func test_kosullar(t):
	var m = await town(t)
	var g = t.gm()
	g.stage = 1
	t.ok(g.why_work("aqueduct") != "", "köyde yok")
	g.stage = 2
	g.inns.debt = 100
	t.ok(g.why_work("aqueduct") == "Önce borcu kapat.", "borçluyken yok")
	g.inns.debt = 0
	for w in m.workers_of("wood") + m.workers_of("stone"): w.is_ver("garson")
	m.update_worker_counts()
	t.ok("10 işçi" in g.why_work("aqueduct"), "garson sayılmaz: %s" % g.why_work("aqueduct"))
	for w in m.workers_of("garson"): w.is_ver("wood")
	m.update_worker_counts()
	k.put_near(m, "aqueduct")
	t.ok(crew(m).size() == 10, "ekip")
	m.isten_al("wood")
	t.ok(crew(m).size() == 10, "iş değişse de ekip on kişi: %d" % crew(m).size())
	for w in m.workers_of("wheat"): w.is_ver("garson")
	m.update_worker_counts()
	t.ok(m.workers_of("garson").all(func(w): return w.santiye == Vector2.INF), "garson şantiyeye gitmez")
	g.load_town({})
	m.assign_builders()
	t.ok(crew(m).is_empty(), "iş yoksa ekip yok")

func test_iscinin_yolu(t):
	var m = await town(t)
	var g = t.gm()
	k.put_near(m, "aqueduct")
	m.world_map.process_mode = Node.PROCESS_MODE_INHERIT
	g.week_time = 20.0
	var w = crew(m)[0]
	for i in 900:
		await t.frames(1)
		if w.current_state == w.State.RESTING: break
	t.ok(w.current_state == w.State.RESTING and w.global_position.distance_to(w.santiye) < 6.0, "işçi şantiyeye varır")
	g.tick_work(151.0)
	await t.frames(3)
	t.ok(w.visible and w.current_state != w.State.RESTING, "bitince işe döner")
	g.load_town({})

func test_tahta(t):
	var m = await town(t)
	var g = t.gm()
	var b = m.village_board
	b.toggle()
	await t.frames(2)
	t.ok(b.rows["aqueduct"]["slip"].visible and b.rows["aqueduct"]["btn"].text == "Kur", b.rows["aqueduct"]["state"].text)
	k.put_near(m, "aqueduct")
	b.stale = true
	await t.frames(2)
	t.ok("7 gün kaldı" in b.rows["aqueduct"]["state"].text and not b.rows["aqueduct"]["btn"].visible, b.rows["aqueduct"]["state"].text)
	g.stage = 3; g.districts = ["bakers", "coopers"]; g.district_offer = ["dicers", "minstrels"]
	for size in [Vector2i(1920, 1080), Vector2i(1280, 720)]:
		t.root.size = size
		m.fit_ui()
		b.stale = true
		await t.frames(3)
		t.ok(t.root.get_visible_rect().encloses(b.get_global_rect()), "%s tahta sığar %s" % [size, b.get_global_rect()])
	t.root.size = Vector2i(1920, 1080); m.fit_ui()
	g.load_town({})
