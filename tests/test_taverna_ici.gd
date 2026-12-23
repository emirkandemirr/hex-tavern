extends RefCounted
# Taverna içi teknik denemesi (0.6): kabuk kuralları, yerleştirme ve geçiş

const Kabuk = preload("res://Scripts/Deneme/ic_kabuk.gd")
const SAMPLES := "res://tests/veri/ic_kabuk.json"      # art-src/kit/interior_aktar.py -- kabuk


func _cells(list: Array) -> Array:
	return list.map(func(c): return Vector2i(c[0], c[1]))


# GDScript kabuğu, Blender'daki kaynakla parça parça aynı mı; dönen satır sayısı kadar örnek
func compare(t, path: String) -> int:
	var rows: Array = JSON.parse_string(FileAccess.get_file_as_string(path))
	var bad := 0
	for row in rows:
		var got: Dictionary
		match row["tur"]:
			"salon": got = Kabuk.tavern(_cells(row["acik"]), [], Kabuk.GROW)
			"yan": got = Kabuk.tavern(_cells(row["acik"]), _cells(row["yan"]))
			_: got = Kabuk.shell(_cells(row["acik"]))
		var a: Array = got["parts"].map(func(p): return "%s %d %d %d %d" % [p[0], p[1], -25 * p[2], p[3], p[4]])
		var b: Array = row["kabuk"].map(func(p): return "%s %d %d %d %d" % [p[0], p[1], p[2], p[3], p[4]])
		a.sort()
		b.sort()
		if a != b:
			bad += 1
			if bad < 4:
				t.ok(false, "%s %s: fazla %s, eksik %s" % [row["tur"], row["yan"] if row["tur"] == "yan" else row["acik"], a.filter(func(p): return not p in b), b.filter(func(p): return not p in a)])
	t.ok(bad == 0, "%d kabuk örneğinden %d farklı" % [rows.size(), bad])
	return rows.size()


func test_kabuk_kaynakla_ayni(t):
	t.ok(compare(t, SAMPLES) > 30, "örnek sayısı")
	for c in [Vector2i(-3, 1), Vector2i(2, 3), Vector2i(-1, 0)]:
		t.ok(Kabuk.cell(Kabuk.j(c)) == c, "hücre gidiş dönüş %s" % c)


# Her salon açılış sırasında: taşınan masa kurala uyar, duvar kendiliğinden kapanır
func test_yerlestirme_kurallari(t):
	var s = load("res://Scripts/Deneme/ic_sahne.gd").new()
	t.root.add_child(s)
	s.build(1)
	var table = s.group_at(Vector2i(1, 1))
	t.ok(s.groups.size() == 2 and table != null, "hal 1'de iki masa")
	t.ok(not s.can_move(table, Vector2i(0, 0)) and not s.can_move(table, Vector2i(2, 0)), "tezgâh ve ocak hücresine konmaz")
	t.ok(not s.can_move(table, Vector2i(1, 2)) and not s.can_move(table, Vector2i(3, 0)), "girişe ve kapalı hücreye konmaz")
	# arka duvarlı hücre: 60 ve 120 derecedeki tabureler duvara girmez
	t.ok(s.move(table, Vector2i(1, 0)), "duvarlı hücreye taşındı")
	var high := 0.0
	for c in table.node.get_children():
		high = minf(high, c.position.z)
	t.ok(high > -0.4 and s.walls_of(Vector2i(1, 0)) == [true, true], "duvara giren tabure yok: %.2f" % high)
	t.ok(s.people.filter(func(p): return table.node.is_ancestor_of(p[0])).size() == 2, "oturanlar masayla geldi")
	# dolu yere bırakınca yer değişir
	var other = s.group_at(Vector2i(0, 2))
	t.ok(s.move(table, Vector2i(0, 2)) and other.cell == Vector2i(1, 0), "dolu yerde iki masa yer değiştirir")
	# hücre açma
	var walls: Callable = func(): return s.plan["parts"].filter(func(p): return p[0] == "duvar" or p[0].begins_with("duvar_")).size()
	var before: int = walls.call()
	t.ok(not s.open_cell(Vector2i(4, 0)), "oda hücresi salon bitmeden açılmaz")
	t.ok(s.open_cell(Vector2i(3, 0)) and walls.call() == before + 2, "yeni hücreye iki arka duvar geldi")
	t.ok(s.open_cell(Vector2i(1, 3)) and s.door.position == Kabuk.at(Vector2i(1, 3)), "giriş öne kaydı")
	t.ok(s.can_move(table, Vector2i(1, 2)), "eski giriş boşaldı")
	for c in Kabuk.GROW:
		s.open_cell(c)
	t.ok(s.plots().size() == 6 and s.open_cell(Vector2i(4, 0)), "salon bitince odalar açılır")
	s.build(3)
	t.ok(s.count_people() >= 15 and s.plots().is_empty(), "hal 3: %d kişi" % s.count_people())
	var bed = s.group_at(Vector2i(-1, 0))
	t.ok(not s.can_move(bed, Vector2i(1, 2)) and s.can_move(bed, Vector2i(5, 0)), "yatak yalnız arka duvara")
	var long = s.group_at(Vector2i(0, 2))
	long.turn = 1
	s.move(long, Vector2i(3, 0))
	t.ok(long.turn in [0, 3], "uzun masa duvarda yalnız düz durur: %d" % long.turn)
	s.queue_free()
	await t.frames(2)


func test_fareyle_gir_tasi_cik(t):
	var size: Vector2i = t.root.size
	t.root.size = Vector2i(1920, 1080)
	t.change_scene_to_file("res://Scenes/Deneme/taverna_ici.tscn")
	await t.frames(3)
	var m = t.current_scene
	await _until(t, func(): return not m.busy)
	var mouse = load("res://tests/test_bonus_gorunumu.gd").new()
	t.ok(not m.inside and m.dis.visible and not m.ic.visible, "dışarıda başlar")
	await mouse.click(t, m.dis.cam.unproject_position(Vector3(0, 0.4, 0)))
	await _until(t, func(): return m.inside and not m.busy)
	t.ok(m.ic.visible and not m.dis.visible and m.CLOSE + m.OPEN < 1.0, "tavernaya tıklayınca içeri girildi")
	var at: Callable = func(c: Vector2i): return m.ic.cam.unproject_position(Kabuk.at(c) + Vector3(0, 0.12, 0))
	await mouse.click(t, at.call(Vector2i(1, 1)))
	t.ok(m.held != null and m.spots.visible, "masa ele alındı")
	var key := InputEventKey.new()
	key.keycode = KEY_R
	key.pressed = true
	Input.parse_input_event(key)
	await t.frames(2)
	t.ok(m.held != null and m.held.turn == 1, "R döndürdü")
	await mouse.click(t, at.call(Vector2i(0, 1)))
	var g = m.ic.group_at(Vector2i(0, 1))
	t.ok(m.held == null and g != null and g.turn == 1, "masa yeni yerinde ve dönük")
	await mouse.click(t, at.call(Vector2i(3, 0)))
	t.ok(Vector2i(3, 0) in m.ic.opened, "arsaya tıklayınca hücre açıldı")
	await mouse.click(t, m.out_btn.get_global_rect().get_center())
	await _until(t, func(): return not m.inside and not m.busy)
	t.ok(m.dis.visible and not m.ic.visible and m.dis.close < 0.3, "dışarı çıkıldı")
	t.root.size = size


func _until(t, done: Callable):
	var start := Time.get_ticks_msec()
	while not done.call() and Time.get_ticks_msec() - start < 15000:
		await t.frames(1)


# Arayüz payı: salonun köşeleri her halde kirişin altında, fişlerin sağında, düğmelerin üstünde kalır
func test_kamera_arayuze_yer_birakir(t):
	var s = load("res://Scripts/Deneme/ic_sahne.gd").new()
	t.root.add_child(s)
	s.cam.make_current()
	s.margin = Vector4(424, 196, 24, 112)
	var area: Vector2 = t.root.get_visible_rect().size
	var free := Rect2(424, 196, area.x - 448, area.y - 308).grow(1.0)
	for hal in [[1, false], [1, true], [3, true]]:
		s.rooms = hal[1]
		s.build(hal[0])
		await t.frames(2)
		for c in Kabuk.START + s.opened + s.sides + s.plots():
			for p in [Vector3(-Kabuk.W, 0, 0), Vector3(Kabuk.W, 0, 0), Vector3(0, 0, 1)] + ([Vector3(0, 1.65, -0.5)] if c.y == 0 else []):
				var at: Vector2 = s.cam.unproject_position(Kabuk.at(c) + p)
				t.ok(free.has_point(at), "hal %d, hücre %s: %s" % [hal[0], c, at])
	s.rooms = false
	for c in Kabuk.GROW:
		s.open_cell(c)
	t.ok(s.opened.size() == 6 and s.plots().is_empty(), "odasız sürümde salon bitince arsa kalmaz")
	s.queue_free()
	await t.frames(2)
