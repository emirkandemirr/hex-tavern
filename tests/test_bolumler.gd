extends RefCounted
# 0.13.0: hikâye sayfası, kaynağın üstüne iki tıkla kurma, fazla yolları toplama

const Kasaba = preload("res://tests/test_kasaba.gd")

func test_hikaye_sayfasi(t):
	var m = await t.open_game()
	var g = t.gm()
	var c = m.chapters
	t.ok(c.now() == 0 and not c.visible, "oyun ilk bölümde başlar, testte kendiliğinden açılmaz")
	for i in c.CHAPTERS.size(): t.ok(not c.goals(i).is_empty(), "bölümün hedefi var: %d" % i)
	c.auto = true
	await t.frames(3)
	t.ok(c.visible and t.paused, "yeni bölüm açılır, zaman durur")
	c.toggle()
	await t.frames(3)
	t.ok(not c.visible and not t.paused, "bir kez açılır")
	g.goal_index = g.GOALS.size()
	m.win_seen = true
	m.win_panel.visible = false
	await t.frames(3)
	t.ok(c.now() == 1 and c.visible, "köy bölümü başlayınca yine açılır")
	for s in [Vector2i(1280, 720), Vector2i(1024, 768), Vector2i(1920, 1080)]:
		t.root.size = s
		await t.frames(2)
		c.visible = false
		c.toggle()
		await t.frames(3)
		t.ok(t.root.get_visible_rect().encloses(c.get_global_rect()), "%s sığar %s" % [s, c.get_global_rect()])
	c.toggle()
	c.auto = false

func test_iki_tikla_bosalt(t):
	var m = await Kasaba.new().village(t, 3)
	var g = t.gm()
	m.village.start("road")
	for i in 20:      # yolu bir kaynağın yanına kadar uzat
		if not m.village.room_spots("road").is_empty(): break
		for c in m.tile_map.get_used_cells().filter(func(x): return m.village.why("road", x) == "" and m.is_tile_free(m.cell_to_world(x))): m.village.roads[c] = true
	m.village.refresh()
	var spot: Array = m.village.room_spots("road")
	t.ok(not spot.is_empty(), "yolun yanında kaynak var")
	var n: int = m.village.roads.size()
	var gold: int = g.resources["gold"]
	var cost: int = g.clear_cost(m.cleared.size())["gold"]
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT; e.pressed = true
	m.current_ghost.position = m.cell_to_world(spot[0])
	m._unhandled_input(e)
	t.ok(g.resources["gold"] == gold and m.resource_at(spot[0]) != null, "ilk tık yalnız sorar")
	m.current_ghost.position = m.cell_to_world(spot[0])
	m._unhandled_input(e)
	t.ok(m.resource_at(spot[0]) == null and m.village.roads.size() == n + 1 and not m.clearing, "ikinci tık boşaltır ve kurar")
	t.ok(g.resources["gold"] == gold - cost, "yalnız boşaltma bedeli")
	if m.current_ghost != null: m.cancel_building()

func test_fazla_yol(t):
	var m = await Kasaba.new().village(t, 3)
	var g = t.gm()
	var v = m.village
	v.tidy_roads()
	var base: int = v.roads.size()
	var reach := func(): return v.houses.filter(func(h): return v.near(h["cell"]).any(func(c): return v.linked.has(c))).size()
	var was: int = reach.call()
	var extra: Array = m.tile_map.get_used_cells().filter(func(c): return v.why("road", c) == "" and m.is_tile_free(m.cell_to_world(c)))
	for c in extra: v.roads[c] = true
	v.refresh()
	var all: int = reach.call()
	var stone: int = g.resources["stone"]
	var n: int = v.tidy_roads()
	t.ok(n > 0 and v.roads.size() == base + extra.size() - n, "fazlası söküldü: %d" % n)
	t.ok(g.resources["stone"] == stone + n * g.road_cost()["stone"], "taşı geri geldi")
	t.ok(reach.call() == all and all >= was and v.linked.size() == v.roads.size(), "bütün evler yola bağlı kaldı")
	t.ok(v.tidy_roads() == 0, "ikinci kez sökecek yol yok")
