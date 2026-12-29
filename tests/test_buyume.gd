extends RefCounted
# 0.9.14 Mevsimli zemin, arazi açma, salonun avlu kanadı

const K = preload("res://tests/test_kasaba.gd")
const Interior = preload("res://Scripts/Managers/interior.gd")
const Season = preload("res://Scripts/View3D/season_palette.gd")
var k = K.new()

func test_mevsim_paleti(t):
	var s = Season.new()
	s.setup(load("res://hextavern_test_set/hextavern_palette.png"))
	s.tick("winter", 0.016)
	t.ok(s.shown.get_pixel(1, 0).get_luminance() > 0.78 and s.snow == 1.0, "kışın açılan kayıt hemen karlı")
	t.ok(s.shown.get_pixel(44, 0) == s.base.get_pixel(44, 0), "çatı rengi değişmez")
	s.tick("spring", 1.0)
	var mid: Color = s.shown.get_pixel(1, 0)
	t.ok(mid != s.base.get_pixel(1, 0) and mid.get_luminance() < s.to.get_pixel(1, 0).lerp(Color.WHITE, 0.9).get_luminance(), "geçiş yavaş")
	for i in 60: s.tick("spring", 0.1)
	t.ok(s.shown.get_data() == s.base.get_data() and s.snow == 0.0, "ilkbahar özgün palet")
	s.tick("autumn", 9.0)
	t.ok(s.shown.get_pixel(48, 0).r > s.shown.get_pixel(48, 0).g, "sonbahar yaprağı kızıl")

func test_arazi_acma(t):
	var m = await k.village(t, 2)
	var g = t.gm()
	var woods: Array = t.get_nodes_in_group("resources").filter(func(r): return r.resource_type == "wood")
	var res = woods[0]
	var cell: Vector2i = m.res_cell(res)
	m.start_clearing()
	t.ok(m.clearing and "250 altın" in m.hint_text(cell, res) and m.why_clear(null) != "", m.hint_text(cell, res))
	var w = m.workers_of("wood")[0]
	w.go_harvest(res)
	w.toplanan = 2
	w.current_state = w.State.HARVESTING
	var gold: int = g.resources["gold"]
	m.clear_resource(res)
	t.ok(g.resources["gold"] == gold - 250 and m.resource_at(cell) == null and m.is_tile_free(m.cell_to_world(cell)), "kaynak kalktı, hex boş")
	t.ok(w.tasinan_miktar == 2 and w.current_state == w.State.RETURNING, "toplanan yük kaybolmaz")
	t.ok(m.clearing and g.clear_cost(m.cleared.size())["gold"] == 300, "sıradaki daha pahalı")
	var token = t.get_nodes_in_group("resources")[0]
	m.attach_token(token, 6)
	t.ok("jeton" in m.why_clear(token), "jetonlu kaynak korunur")
	m.token_of(token).free()
	for type in ["wood", "wheat", "stone", "fish"]:
		for r in t.get_nodes_in_group("resources").filter(func(x): return x.resource_type == type): m.clear_resource(r)
		var left: int = t.get_nodes_in_group("resources").filter(func(x): return x.resource_type == type).size()
		t.ok(left == g.CLEAR_KEEP.get(type, 1) or left == 0 and type == "fish", "%s: %d kalır" % [type, left])
	g.resources["gold"] = 10
	var last = t.get_nodes_in_group("resources").filter(func(x): return x.resource_type == "game")
	m.clearing = false
	m.start_clearing()
	t.ok(not m.clearing, "parası yetmeyen başlatamaz")
	var n: int = m.cleared.size()
	var cells: Array = t.get_nodes_in_group("resources").map(func(r): return m.res_cell(r))
	m.save_now()
	t.change_scene_to_file("res://Scenes/UI/main.tscn")
	await t.frames(6)
	m = t.current_scene
	m.world_map.process_mode = Node.PROCESS_MODE_DISABLED
	var now: Array = t.get_nodes_in_group("resources").map(func(r): return m.res_cell(r))
	cells.sort(); now.sort()
	t.ok(m.cleared.size() == n and now == cells, "kayıttan aynı kaynaklar: %d / %d" % [now.size(), cells.size()])

func test_yol_ipucu(t):
	var m = await k.village(t, 0)
	t.ok("Araziyi aç" in m.full_text(m.res_cell(t.get_nodes_in_group("resources")[0])) and "kaynak" not in m.full_text(Vector2i(5, 7)), "dolu hex nedenini söyler")

func test_kanat(t):
	var m = await t.open_game()
	var g = t.gm()
	var i = g.interior
	g.resources.merge({"gold": 90000, "wood": 90000, "stone": 90000}, true)
	i.begin()
	t.ok(i.why_open(Interior.WING[0]) == "Önce salonu bitir." and i.hall_plots().size() == 6, "önce ilk altı hücre")
	while i.cells.size() < 6: i.open_cell(i.hall_plots()[0])
	var gold: int = g.resources["gold"]
	t.ok(i.hall_plots() == Interior.WING and i.grow_cost()["gold"] == 4000, "sonra kanat")
	i.open_cell(i.hall_plots()[0])
	t.ok(g.resources["gold"] == gold - 4000 and i.grow_cost()["gold"] == 7000, "bedel")
	i.undo()
	t.ok(i.wing.is_empty() and g.resources["gold"] == gold, "geri alınır")
	for c in Interior.WING: t.ok(i.open_cell(c) and i.place("masa_altigen", c, 0), "kanada masa %s" % c)
	i.commit()
	t.ok(g.tavern_level == 6 and i.hall_plots().is_empty() and i.entrance(i.cells) == Vector2i(1, 3), "seviye 6 kalır, kapı yerinde")
	var tables: int = i.order_tables().size()
	var out: int = i.item_at(Interior.WING[0])["no"]
	var home: int = i.items.filter(func(x): return x["id"] == "masa_altigen" and x["c"] in Interior.START)[0]["no"]
	var per := func(no: int) -> float:
		seed(5)
		g.aged = 0
		for r in g.resources: g.resources[r] = maxi(g.resources[r], 500)      # mutfak dolu
		var o: Dictionary = g.new_order({"no": no, "kind": "quiet"}, 2)
		return float(o["reward"]) / o["qty"]
	t.ok(i.seat_pay(home) == 1.0 and i.seat_pay(-1) == 1.0 and absf(per.call(out) / per.call(home) - Interior.WING_PAY) < 0.03, "avlu masası az öder: %.2f" % (per.call(out) / per.call(home)))
	var copy = Interior.new(g)
	copy.from_save(JSON.parse_string(JSON.stringify(i.to_save())), 6)
	t.ok(copy.wing == i.wing and copy.order_tables().size() == tables, "kayıttan")
	var old: Dictionary = i.to_save(); old.erase("wing")
	copy.from_save(old, 6)
	t.ok(copy.wing.is_empty() and copy.store.get("masa_altigen", 0) == 4, "kanatsız kayıtta masalar depoya")
	var v = m.interior_ui
	v.enter(true)
	for n in 600:      # perde açılana dek
		await t.frames(1)
		if not v.busy and v.box.visible and v.shelf.position != Vector2.ZERO: break
	t.ok(v.box.visible and v.shelf.position != Vector2.ZERO, "içerideyiz")
	for c in Interior.WING:
		var to: Vector3 = v.Shell.at(c)
		var way: PackedVector3Array = v.view.route(to)
		t.ok(way.size() > 1 and way.size() < 40 and way[-1].distance_to(to) < 0.1, "kapıdan %s masasına yol" % c)
	i.wing.clear()
	v._refresh()
	t.ok("Avlu masası %35 az öder" in v.effect("salon")[1] and not "fiyat" in v.effect("salon")[1], "kart doğruyu söyler: %s" % v.effect("salon")[1])
	for size in [Vector2i(1280, 720), Vector2i(1920, 1080)]:
		t.root.size = size
		m.fit_ui()
		await t.frames(3)
		t.ok(v.grow_card.visible and not v.shelf.get_global_rect().intersects(v.out_btn.get_global_rect()) and not v.shelf.get_global_rect().intersects(v.fit_btn.get_global_rect()), "raf düğmelere değmez %s %s" % [v.shelf.get_global_rect(), v.out_btn.get_global_rect()])
		t.ok(t.root.get_visible_rect().encloses(v.shelf.get_global_rect()), "raf sığar %s" % size)
	v.leave()

func test_karli_yapilar(t):
	var m = await k.village(t, 3)
	var view = m.get_node("View3D")
	t.gm().seasons.on = true
	view.land.tick("winter", 9.0)
	view.land.tick("winter", 9.0)
	view._process(0.0)
	t.ok(view.mat_built.get_shader_parameter("snow") == view.land.snow and view.mat_rock.get_shader_parameter("snow") == view.land.snow, "kar yapılara ve kayalara gider: %.2f" % view.land.snow)
	var used := func(name: String) -> Material:
		var n: Node3D = view.model_scene(name)
		var mi: MeshInstance3D = n.find_children("*", "MeshInstance3D", true, false)[0]
		var out: Material = mi.get_surface_override_material(0)
		n.free()
		return out
	t.ok(used.call("building_mill") == view.mat_built and used.call("building_tavern") == view.mat_built, "yapılar kar tutar")
	t.ok(used.call("building_dice_tower") == view.mat_palette and used.call("char_merchant") == view.mat_palette, "zar kulesi ve kişiler tutmaz")
	for r in t.get_nodes_in_group("resources"):
		if r.resource_type == "stone":
			t.ok(view.views[r]["meshes"].size() > 0 and view.views[r]["meshes"][0].get_surface_override_material(0) == view.mat_rock, "kaya karlı")
			break
	# şehirde değirmenin altı da taş: komşularına yol gelince
	var mills: Array = view.views.keys().filter(func(n): return view.views[n]["kind"] == "building_mill")
	t.ok(mills.size() > 0, "değirmen var")
	var c: Vector2i = view.tile_map.local_to_map(view.tile_map.to_local(mills[0].get_node("Sprite2D").global_position))
	t.gm().stage = 3
	var near: Array = view.tile_map.get_surrounding_cells(c).filter(func(n): return m.village.ring(n) <= m.village.GATE_RING)
	t.ok(m.village.ring(c) <= m.village.GATE_RING and near.size() >= 2, "değirmen surların içinde")
	for n in near.slice(0, 2): m.village.linked[n] = 1
	t.ok(view.streets().has(c), "değirmenin altı taş")
