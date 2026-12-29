extends RefCounted
# 0.8.2 Şehir: üçüncü mahalle, kapı, büyüyen harita, taş sokak (studio/seviye/sehir.md)

const Kasaba = preload("res://tests/test_kasaba.gd")
var k = Kasaba.new()

# İki mahallesi ve 14 evi olan kasaba, şölene hazır
func ready_town(t) -> Node:
	var m = await k.town(t)
	var g = t.gm()
	for id in ["bakers", "carpenters"]:
		g.district_offer = [id, "dicers"]
		k.put_near(m, id)
		g.week += 1
	g.resources["beer"] = 400
	return m

func fill(m, g, n: int):
	while g.houses < n:
		var was: int = g.houses
		k.put_near(m, "house")
		if g.houses == was: return

func city(t) -> Node:
	var m = await ready_town(t)
	fill(m, t.gm(), 14)
	t.gm().give_founding()
	return m

func reload(t) -> Node:
	t.current_scene.save_now()
	t.change_scene_to_file("res://Scenes/UI/main.tscn")
	await t.frames(6)
	return t.current_scene

func test_kurulus(t):
	var m = await ready_town(t)
	var g = t.gm()
	t.ok(g.districts.size() == 2, "iki mahalle %s" % [g.districts])
	fill(m, g, 13)
	t.ok(g.houses == 13 and not g.can_found(), "13 evle şehir olmaz: %d" % g.houses)
	fill(m, g, 14)
	var kept: Array = g.districts
	g.districts = ["bakers"]
	t.ok(not g.can_found(), "tek mahalleyle şehir olmaz")
	g.districts = kept
	k.put(m, "gate", Vector2i(3, 7))
	t.ok(not g.gate, "kasabada kapı yok")
	var crowd: float = g.crowd()
	t.ok(g.can_found() and g.give_founding() == 300 and g.stage == 3, "300 birayla şehir")
	t.ok(is_equal_approx(g.crowd(), crowd + 5.0 * g.seasons.mult("crowd")) and g.house_limit() == 18, "masa ve ev artar")
	t.ok(m.village.houses.all(func(h): return h["node"].get_meta("tall")), "bütün evler iki katlı")
	t.ok(not g.can_found(), "son aşama")
	t.ok(g.district_offer.size() == 2, "üçüncü mahalle önerilir")
	g.district_offer = ["dicers", "coopers"]
	k.put_near(m, "dicers")
	t.ok(g.districts.size() == 3 and g.district_offer.is_empty(), "üç mahalle, sonra biter")

func test_harita_buyur(t):
	var m = await ready_town(t)
	var g = t.gm()
	fill(m, g, 14)
	# kenara varınca eski sınırda durur, şehirde bir hücre daha açılır
	for y in range(9, 12): m.do_unlock(Vector2i(6, y), "")
	for x in range(1, -1, -1): m.do_unlock(Vector2i(x, 7), "")
	var before: Array = m.fog_layer.get_used_cells()
	t.ok(before.all(func(c): return c.x >= 0 and c.y >= 0 and c.x <= 12 and c.y <= 11), "kasabada eski sınır")
	var types: Array = before.map(func(c): return m.cell_type(c))
	g.give_founding()
	var after: Array = m.fog_layer.get_used_cells()
	t.ok(before.all(func(c): return c in after) and before.map(func(c): return m.cell_type(c)) == types, "eski bölgeler ve izleri aynı")
	var fresh := after.filter(func(c): return not c in before)
	t.ok(fresh.any(func(c): return c.x == -1) and fresh.any(func(c): return c.y == 12), "yeni halka %s" % [fresh])
	var far: Vector2i = fresh.filter(func(c): return c.x == -1)[0]
	t.ok(m.world_to_cell(m.cell_to_world(far)) == far, "eksi koordinat gidip gelir")
	m.do_unlock(far, "wood")
	t.ok(m.get_node("Camera2D").room.x > 0.0, "kamera payı")
	m = await reload(t)
	t.ok(g.stage == 3 and m.tile_map.get_cell_source_id(far) != -1 and m.get_node("Camera2D").room.x > 0.0, "eksi hücre kayıttan")
	t.ok(m.fog_layer.get_used_cells().any(func(c): return c.x == -1 or c.y == 12), "sis kayıttan sonra da geniş")
	t.ok(m.fog_layer.get_used_cells().all(func(c): return c.x >= -1 and c.y >= -1), "ikinci halka yok")
	g.reset_game()
	m = await t.open_game()
	t.ok(m.get_node("Camera2D").room == Vector2.ZERO, "yeni oyunda eski sınır")

func test_kapi(t):
	var m = await city(t)
	var g = t.gm()
	var v = m.village
	v.start("gate")
	t.ok(m.current_ghost == null, "yol kısayken kapı ele gelmez")
	for x in [2, 1, 0]:
		if m.tile_map.get_cell_source_id(Vector2i(x, 7)) == -1: m.do_unlock(Vector2i(x, 7), "")
		k.put(m, "road", Vector2i(x, 7))
	var spots: Array = v.linked.keys().filter(func(c): return v.ring(c) == v.GATE_RING)
	t.ok(spots.size() > 0, "dördüncü halkada yol var")
	if spots.is_empty(): return
	var c: Vector2i = spots[0]
	k.put(m, "gate", Vector2i(3, 7))
	t.ok(not g.gate, "yanlış yere kapı konmaz")
	var stone: int = g.resources["stone"]
	k.put(m, "gate", c)
	t.ok(g.gate and g.resources["stone"] == stone - 300, "kapı kuruldu, bedel ödendi")
	var side: Vector2i = v.gate_side(c)
	t.ok(v.ring(side) == v.GATE_RING + 1, "kapı dışarı bakar")
	t.ok(v.walk()[0] == m.cell_to_world(side), "misafir kapının dışından girer")
	v.lift_road(c)
	t.ok(v.roads.has(c), "kapının altındaki taş sökülmez")
	k.put(m, "gate", c)
	t.ok(v.places.filter(func(p): return p["id"] == "gate").size() == 1, "ikinci kapı yok")
	stone = g.resources["stone"]
	v.pick(v.gate())
	m.current_ghost.position = m.cell_to_world(c)
	m.place_building()
	t.ok(m.current_ghost == null and g.resources["stone"] == stone and v.gate()["cell"] == c, "taşıma bedava")
	await t.frames(3)
	var view = m.get_node("View3D")
	t.ok(view.views[v.gate()["node"]]["model"] == "building_gate", "kapı modeli")
	t.ok(view.streets().has(v.houses[0]["cell"]) and view.plaza().has(v.home()), "sokak ve meydan döşeli")
	m = await reload(t)
	t.ok(g.gate and m.village.gate()["cell"] == c, "kapı kayıttan")
	v = m.village
	v.roads.erase(Vector2i(4, 7))      # yol kopsa da misafir gelir
	v.refresh()
	v.walk()
	t.ok(not v.linked.has(c), "kopuk yolda kapı atlanır")

func test_tahta(t):
	var m = await city(t)
	var g = t.gm()
	var b = m.village_board
	g.week += 1
	b.toggle()
	await t.frames(4)
	var on: Array = b.rows.keys().filter(func(id): return b.rows[id]["slip"].visible)
	t.ok(b.title.text == "Şehir" and "gate" in on and on.size() == 8 and "aqueduct" in on, "satırlar %s" % [on])
	t.ok(m.orders_panel.village_btn.text == "Şehir", "düğme adı")
	for s in [Vector2i(1920, 1080), Vector2i(1280, 720)]:
		t.root.size = s
		await t.frames(4)
		t.ok(m.get_viewport().get_visible_rect().encloses(b.get_global_rect()), "%s tahta sığar %s / %s" % [s, b.get_global_rect(), m.get_viewport().get_visible_rect()])
	t.root.size = Vector2i(1920, 1080)

# Fırıncılar kuruluyken şölen aç kalmasın (24 haftalık bot ölçümünde üç oyun buradan takıldı)
func test_ekmek_soleni_ac_birakmaz(t):
	var m = await ready_town(t)
	var g = t.gm()
	fill(m, g, 14)
	g.menu = ["beer", "bread"]
	g.feast = {}
	g.resources.merge({"wheat": 8, "beer": 0}, true)
	t.ok(g.portions("bread") == 2 and not g.can_brew(4), "olağan günde ekmek önce")
	g.founding_hold = true
	t.ok(g.portions("bread") == 0 and g.can_brew(4), "biriktirirken buğday biraya")
	g.resources["beer"] = 300
	t.ok(g.portions("bread") == 2, "bira tamamsa ekmek yine pişer")
	g.founding_hold = false
	g.resources["beer"] = 5
	g.feast = {"hold": true, "beer": 40, "beer_left": 40, "goods": {}, "goods_left": {}}
	t.ok(g.portions("bread") == 0 and g.can_brew(4), "haftalık şölende de")
	g.feast["hold"] = false
	t.ok(g.portions("bread") == 2, "ayırma kapalıysa ekmek pişer")
	g.feast = {}
