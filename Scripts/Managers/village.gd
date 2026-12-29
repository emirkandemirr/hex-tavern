extends Node
# Tavernanın çevresindeki köy ve kasaba (studio/seviye/sehir.md): oyuncunun döşediği yol, yerleştirdiği ev, pazar ve mahalleler.
# Yer kuralı buradadır; bedel, nüfus ve aşama GameManager'da (KÖY ve KASABA bölümleri). Çizim: world_view.gd.

const FXLib = preload("res://Scripts/FX/fx.gd")
const FloatText = preload("res://Scripts/WorkerScr/float_text.gd")
const UIStyle = preload("res://Scripts/UI/ui_style.gd")
const HOUSE := "res://Scenes/Buildings/House.tscn"
const KINDS := ["building_house_a", "building_house_b", "building_house_c"]
const GATE_RING := 4            # kapı, tavernadan bu kadar uzaktaki yol hücresinin dış kenarında: ilerideki sur çizgisi
const PLACES := {"aqueduct": "building_aqueduct_3", "barracks": "building_barracks", "gate": "building_gate", "market": "building_market", "bakers": "building_guild_bakers", "coopers": "building_guild_coopers",
	"carpenters": "building_guild_carpenters", "dicers": "building_guild_dicers", "minstrels": "building_guild_minstrels"}

signal changed                 # yol ya da ev değişti: görünüm yeniden kurulur

var main: Node
var roads := {}                # hücre -> true
var houses: Array = []         # {id: "house", cell, kind, node}
var places: Array = []         # {id, cell, node}: pazar ve mahalle yapıları
var linked := {}               # tavernaya kesintisiz bağlı yol hücresi -> tavernaya uzaklığı
var moving := {}               # taşınan ev, pazar ya da mahalle; yerleşene dek eski hücresi kayıtta kalır


func setup(p_main: Node):
	main = p_main


func home() -> Vector2i:
	return main.global_to_cell(main.get_node("WorldMap/Tavern/Sprite2D").global_position)


func near(c: Vector2i) -> Array:
	return main.tile_map.get_surrounding_cells(c)


func house_at(c: Vector2i) -> Dictionary:
	for h in houses:
		if h["cell"] == c:
			return h
	return {}


func thing_at(c: Vector2i) -> Dictionary:
	for p in places:
		if p["cell"] == c:
			return p
	return house_at(c)


func owns(id: String) -> bool:
	return id in ["road", "house"] or PLACES.has(id)


# Tavernanın önündeki iki hücre: kasabada meydan olur
func front() -> Array:
	var y: float = main.cell_to_world(home()).y
	return near(home()).filter(func(c): return main.cell_to_world(c).y > y + 1.0)


# Tavernaya uzaklık (hücre); GATE_RING + 1'den ötesi yazılmaz
var _rings := {}

func ring(c: Vector2i) -> int:
	if _rings.is_empty():
		_rings[home()] = 0
		var edge := [home()]
		for d in range(1, GATE_RING + 2):
			var next := []
			for e in edge:
				for n in near(e):
					if not _rings.has(n):
						_rings[n] = d
						next.append(n)
			edge = next
	return _rings.get(c, 99)


func gate() -> Dictionary:
	for p in places:
		if p["id"] == "gate":
			return p
	return {}


# Kapının baktığı dış komşu: yol dışarı sürüyorsa oraya, yoksa gelen yolun tam karşısına
func gate_side(c: Vector2i) -> Vector2i:
	var here: Vector2 = main.cell_to_world(c)
	var from: Vector2 = here - main.cell_to_world(home())
	for n in near(c):
		if linked.get(n, 99) < linked.get(c, 99):
			from = here - main.cell_to_world(n)
	var out: Array = near(c).filter(func(n): return ring(n) > GATE_RING)
	if out.is_empty():
		return c
	var score := func(n): return (main.cell_to_world(n) - here).normalized().dot(from.normalized()) + (2.0 if roads.has(n) else 0.0)
	return out.reduce(func(a, b): return b if score.call(b) > score.call(a) else a)


# Sur çizgisi: iç ve dış halka arasındaki 54 kenar, [iç hücre, dış hücre, kol]. Kapının kenarı orta kolun ortasında, arm "gate".
# Kapıdan dışarı bakana göre sol ve sağ. Kapı taşınınca kollar onunla döner.
func wall_edges() -> Array:
	var g := gate()
	if g.is_empty():
		return []
	ring(home())
	var o: Vector2 = main.cell_to_world(home())
	var list := []
	for c in _rings:
		if _rings[c] == GATE_RING:
			for n in near(c):
				if ring(n) > GATE_RING:
					var mid: Vector2 = (main.cell_to_world(c) + main.cell_to_world(n)) / 2.0 - o
					list.append([c, n, "", mid.angle()])
	list.sort_custom(func(a, b): return a[3] < b[3])
	var at := range(list.size()).filter(func(i): return list[i][0] == g["cell"] and list[i][1] == gate_side(g["cell"]))
	if at.is_empty():
		return []
	var n := list.size()
	for i in n:
		var d := posmod(i - at[0] + n / 2, n) - n / 2
		list[i][2] = "gate" if d == 0 else ("middle" if absi(d) <= n / 6 and d != n / 6 else ("left" if d < 0 else "right"))
	return list


# Kapının iç yanındaki iki nöbet yeri, WorldMap'e göre
func sentry_posts() -> Array:
	var g := gate()
	if g.is_empty() or g == moving or not GameManager.army.walled():
		return []
	var c: Vector2 = main.cell_to_world(g["cell"])
	var out: Vector2 = main.cell_to_world(gate_side(g["cell"])) - c
	return [c + out * 0.2 + out.orthogonal() * 0.32, c + out * 0.2 - out.orthogonal() * 0.32]


func describe(c: Vector2i) -> String:
	var p := thing_at(c)
	if p.is_empty():
		return ""
	var s: String = "Ev: %d kişi" % GameManager.HOUSE_FOLK
	if p["id"] == "market":
		s = "Pazar. Öne çıkan: %s" % GameManager.dish_name(GameManager.featured) if GameManager.featured != "" else "Pazar"
	elif p["id"] == "gate":
		s = "Şehir kapısı. Surlar: %d/3 kol" % GameManager.army.WALLS.keys().filter(GameManager.army.whole).size()
	elif p["id"] == "barracks":
		s = "Kışla: %d/%d takım" % [GameManager.army.teams.size(), GameManager.army.MAX_TEAMS]
	elif GameManager.WORKS.has(p["id"]):
		s = "%s, %d/3 aşama" % [GameManager.WORKS[p["id"]]["name"], GameManager.works.get(p["id"], 0)] if not GameManager.work_built(p["id"]) else GameManager.WORKS[p["id"]]["name"]
	elif p["id"] != "house":
		s = GameManager.DISTRICTS[p["id"]]["name"]
	return s + "\nTıkla: bedava taşı"


# Bu iş oraya neden konamaz; "" = konur. Boş yer denetimi main.is_tile_free'de.
func why(id: String, c: Vector2i) -> String:
	if id == "road":
		return "" if near(c).any(func(n): return n == home() or roads.has(n)) else "Yolu tavernanın ya da başka bir yolun yanına döşe."
	if id == "house":
		var ok := near(c).any(func(n): return roads.has(n) or not (house_at(n).is_empty() or house_at(n) == moving))
		return "" if ok else "Evi bir yolun ya da başka bir evin yanına kur."
	if id == "gate":      # yolun üstünde durur, hücre kaplamaz
		return "" if linked.has(c) and ring(c) == GATE_RING else "Kapıyı, tavernaya bağlı yolun %d adım uzaktaki parçasına kur." % GATE_RING
	if id == "market":
		if c in front():
			return "Tavernanın önü meydan kalsın. Pazarı onun yanına kur."
		return "" if near(c).any(func(n): return linked.has(n) or n in front()) else "Pazarı tavernanın önündeki meydanın ya da bir yolun yanına kur."
	if GameManager.WORKS.has(id):
		var farms := get_tree().get_nodes_in_group("resources").filter(func(r): return r.resource_type == "wheat").map(func(r): return main.global_to_cell(r.get_node("Sprite2D").global_position))
		var ok := near(c).any(func(n): return linked.has(n) or not house_at(n).is_empty() or n in farms)
		return "" if ok else "%s bağlı bir yolun, bir evin ya da tarlanın yanına kurulur." % GameManager.WORKS[id]["name"]
	if id == "barracks":
		return "" if near(c).any(func(n): return linked.has(n) or not house_at(n).is_empty()) else "Kışla bağlı bir yolun ya da bir evin yanına kurulur."
	if PLACES.has(id):
		return "" if near(c).filter(func(n): return not house_at(n).is_empty()).size() >= 2 else "Mahalleyi iki eve birden bitişik boş bir altıgene kur."
	return ""


func cost(id: String) -> Dictionary:
	if not moving.is_empty():
		return {}
	match id:
		"road": return GameManager.road_cost()
		"house": return GameManager.house_cost()
		"market": return GameManager.MARKET_COST
		"gate": return GameManager.gate_cost()
		"barracks": return GameManager.army.masons(GameManager.army.BARRACKS_COST)
	if GameManager.WORKS.has(id):
		return GameManager.work_cost(id)
	return GameManager.district_cost()


# ---------- yerleştirme ----------
func start(id: String):
	if main.current_ghost != null:
		return
	if id == "house" and GameManager.houses >= GameManager.house_limit():
		main.error("Önce kuruluş şölenini ver, sonra yeni aileler gelir." if GameManager.stage == 0 else "Burası şimdilik bu kadar ev alır.")
		return
	if id == "market" and GameManager.market:
		return
	if id == "barracks" and (not GameManager.army.open() or GameManager.army.barracks):
		return
	if GameManager.WORKS.has(id) and GameManager.why_work(id) != "":
		main.error(GameManager.why_work(id))
		return
	if id == "gate" and (GameManager.stage < 3 or GameManager.gate):
		return
	if id == "gate" and not linked.keys().any(func(c): return ring(c) == GATE_RING):
		main.error("Önce yolu uzat: tavernadan %d hücre uzağa varsın." % GATE_RING)
		return
	if GameManager.DISTRICTS.has(id) and GameManager.why_district(id) != "":
		main.error(GameManager.why_district(id))
		return
	if not GameManager.can_afford(cost(id)):
		main.error(main.missing_text(cost(id)))
		return
	if places.any(func(p): return p["id"] == id):      # büyük yapının sonraki aşaması: yeri belli
		if GameManager.WORKS.has(id):
			GameManager.spend(cost(id))
			GameManager.start_work(id)
			_work_begins(id)
		return
	if not has_room(id):
		var spots := room_spots(id)
		main.error(no_room(id))
		if not spots.is_empty() and GameManager.can_afford(GameManager.clear_cost(main.cleared.size())):
			main.start_clearing()
			main.room_for = id if main.clearing else ""
		return
	if main.is_menu_open:
		main.toggle_build_menu()
	_ghost(id)


func has_room(id: String) -> bool:
	if id == "gate" or id == "road" and not roads.is_empty():      # yol eldeyken döşeli yol sökülür
		return true
	return main.tile_map.get_used_cells().any(func(c): return why(id, c) == "" and main.is_tile_free(main.cell_to_world(c)))


# Kaynağı kaldırılırsa yapının sığacağı hücreler
func room_spots(id: String) -> Array:
	return main.tile_map.get_used_cells().filter(func(c):
		return why(id, c) == "" and main.resource_at(c) != null and main.why_clear(main.resource_at(c)) == "")


# Kurallı boş yer kalmadıysa: neden ve ne yapmalı
func no_room(id: String) -> String:
	var fix := "Çerçeveli yerlerden birine tıkla, %d altına boşalt." % GameManager.clear_cost(main.cleared.size())["gold"]
	if room_spots(id).is_empty():
		fix = "Yer açmak için bir eve tıkla, onu bedava taşı."
	if GameManager.DISTRICTS.has(id):
		return "%s için boş yer yok: iki eve birden bitişik olmalı. %s" % [GameManager.DISTRICTS[id]["name"], fix]
	return why(id, Vector2i(-99, -99)).trim_suffix(".") + ", ama orada boş yer kalmadı. " + fix


func _ghost(id: String):
	main.placing_id = id
	var n: Node2D = load(HOUSE).instantiate()
	n.set_meta("model", PLACES.get(id, "prop_road_03" if id == "road" else KINDS[houses.size() % KINDS.size()]))
	main.current_ghost = n
	n.position = main.cell_to_world(main.global_to_cell(main.get_global_mouse_position()))
	main.world_map.add_child(n)


# Sökülünce hiçbir yapıyı yolsuz bırakmayan yollar, uzaktan yakına. Kapı ve kapıya yer olacak uzak uç kalır.
var _spare := []
var _spare_key := 0

func spare_roads() -> Array:
	var things: Array = (houses + places).map(func(t): return t["cell"])
	things += get_tree().get_nodes_in_group("buildings").filter(func(b): return b.has_meta("cell")).map(func(b): return b.get_meta("cell"))
	var key := hash([roads.keys(), things])
	if key == _spare_key:
		return _spare
	_spare_key = key
	var left := roads.duplicate()
	var net := _net(left)
	var gated: Vector2i = gate().get("cell", home())
	var far: bool = net.keys().any(func(c): return ring(c) == GATE_RING)
	var need: Array = things.filter(func(t): return near(t).any(func(n): return net.has(n)))
	_spare = roads.keys().filter(func(c): return not net.has(c))      # tavernaya bağlı olmayanlar
	for c in _spare: left.erase(c)
	var order := net.keys()
	order.sort_custom(func(a, b): return net[a] > net[b])
	for c in order:
		left.erase(c)
		var now := _net(left)
		var ok: bool = c != gated and now.size() == left.size() and need.all(func(t): return near(t).any(func(n): return now.has(n))) \
			and (not far or now.keys().any(func(n): return ring(n) == GATE_RING))
		if ok: _spare.append(c)
		else: left[c] = true
	return _spare


# Verilen yollardan tavernaya kesintisiz bağlı olanlar: hücre -> uzaklık
func _net(from: Dictionary) -> Dictionary:
	var out := {}
	var queue: Array = near(home()).filter(func(n): return from.has(n))
	for c in queue: out[c] = 1
	while not queue.is_empty():
		var c: Vector2i = queue.pop_front()
		for n in near(c):
			if from.has(n) and not out.has(n):
				out[n] = out[c] + 1
				queue.append(n)
	return out


# Fazla yolları söker, taşını geri verir
func tidy_roads() -> int:
	var out := spare_roads().duplicate()
	for c in out:
		roads.erase(c)
		for k in GameManager.road_cost():
			GameManager.add_resource(k, GameManager.road_cost()[k])
	if not out.is_empty():
		main.play_sfx("collect", -8.0)
		refresh()
		main.save_now.call_deferred()
	return out.size()


# Hayaletin durduğu yere koyar. Yol eli bırakmaz: arka arkaya döşenir.
func place():
	var id: String = main.placing_id
	var c: Vector2i = main.world_to_cell(main.current_ghost.position)
	var bad: String = why(id, c) if id == "gate" or main.is_tile_free(main.current_ghost.position) else main.full_text(c)
	if bad != "":
		main.error(bad)
		return
	if not GameManager.can_afford(cost(id)):
		main.error(main.missing_text(cost(id)))
		cancel()
		return
	GameManager.spend(cost(id))
	if id == "road":
		roads[c] = true
		main.current_ghost.free()
		main.current_ghost = null
		main.play_sfx("build", -8.0)
		if GameManager.can_afford(GameManager.road_cost()):
			_ghost("road")
		else:
			main.placing_id = ""
	else:
		var n: Node2D = main.current_ghost
		main.current_ghost = null
		main.placing_id = ""
		n.position = main.cell_to_world(c)
		if moving.is_empty() and id != "house":
			places.append({"id": id, "cell": c, "node": n})
			if id == "market":
				GameManager.market_hold = false
				GameManager.featured = GameManager.menu[0]
				main.tips.notify("Pazar açıldı. Soldaki Köy düğmesinden bir yemeği öne çıkar, daha çok istenir.", "iyi")
			elif id == "barracks":
				main.tips.notify("Kışla kuruldu. Ordu tahtasından gönüllü topla.", "iyi")
			elif id == "gate":
				main.tips.notify("Şehir kapısı dikildi. Misafirler artık buradan girer.", "iyi")
			elif GameManager.WORKS.has(id):
				GameManager.start_work(id)
				_work_begins(id)
			else:
				GameManager.build_district(id)
				main.tips.notify("%s mahallesi kuruldu. %s" % [GameManager.DISTRICTS[id]["name"], GameManager.DISTRICTS[id]["text"]], "iyi")
			FXLib.confetti(n, Vector2(0, -40))
		elif moving.is_empty():
			_add_house(c, n.get_meta("model"), n)
			FloatText.show(main.world_map, n.position, "+%d kişi" % GameManager.HOUSE_FOLK, UIStyle.CREAM)
		else:
			moving["cell"] = c
			moving = {}
		main.play_sfx("build", -3.0)
	refresh()
	main.save_now.call_deferred()


func _work_begins(id: String):
	main.play_sfx("build", -3.0)
	main.tips.notify("%s: %d. aşama başladı. %d işçi bir hafta şantiyede." % [GameManager.WORKS[id]["name"], GameManager.works[id] + 1, GameManager.WORK_CREW], "iyi")
	refresh()
	main.save_now.call_deferred()


func work_finished(id: String, step: int):
	var w: Dictionary = GameManager.WORKS[id]
	refresh()
	for p in places:
		if p["id"] == id:
			FXLib.confetti(p["node"], Vector2(0, -40))
	main.play_sfx("chime")
	main.tips.notify("%s bitti! %s" % [w["name"], w["text"].replace("Bitince b", "Artık b")] if GameManager.work_built(id) else "%s: %d. aşama bitti. İşçiler tarlaya döndü." % [w["name"], step], "iyi")
	main.save_now.call_deferred()


# Süren işin yeri; yoksa Vector2.INF
func site() -> Vector2:
	for p in places:
		if p["id"] == GameManager.work.get("id", ""):
			return p["node"].global_position
	return Vector2.INF


var _dust := 0.0

func _process(dt: float):
	if GameManager.work.is_empty() or GameManager.is_evening():
		return
	_dust += dt
	if _dust > 1.6 and site() != Vector2.INF:      # şantiyede çalışıldığı belli olsun
		_dust = 0.0
		FXLib.burst(main.world_map, main.world_map.to_local(site()) + Vector2(randf_range(-28, 28), -18), UIStyle.CREAM, 6, 60.0, 0.18)


func cancel():
	if not moving.is_empty():      # yapı eski yerine döner
		moving["node"].position = main.cell_to_world(moving["cell"])
		moving = {}
	elif main.current_ghost != null:
		main.current_ghost.free()      # hemen: beklerse altındaki hücreyi dolu gösterir
	main.current_ghost = null
	main.placing_id = ""
	changed.emit()


# Yol elindeyken döşeli hücreye tık: taş geri gelir
func lift_road(c: Vector2i):
	if gate().get("cell", home()) == c:
		main.error("Bu yolun üstünde kapı var. Önce kapıyı taşı.")
		return
	roads.erase(c)
	for k in GameManager.road_cost():
		GameManager.add_resource(k, GameManager.road_cost()[k])
	main.play_sfx("collect", -8.0)
	var g = main.current_ghost      # kurulabilir hücreler yenilensin
	if g != null:
		g.free()
		_ghost("road")
	refresh()
	main.save_now.call_deferred()


func pick(h: Dictionary):
	moving = h
	main.placing_id = h["id"]
	main.current_ghost = h["node"]
	main.play_sfx("collect", -8.0)


func _add_house(c: Vector2i, kind: String, n: Node2D):
	houses.append({"id": "house", "cell": c, "kind": kind, "node": n})


# Bağlı yolu, ev sayısını ve köy işinin durumunu yeniden hesaplar
func refresh():
	linked = _net(roads)
	GameManager.houses = houses.size()
	GameManager.market = places.any(func(p): return p["id"] == "market")
	GameManager.gate = not gate().is_empty()
	GameManager.army.barracks = places.any(func(p): return p["id"] == "barracks")
	for p in places:
		if GameManager.WORKS.has(p["id"]):      # süren aşama 3 değilse iskelesiyle görünür; suyun akması işin bitmesini bekler
			var step: int = GameManager.works.get(p["id"], 0)
			p["node"].set_meta("step", 3 if step >= 3 else maxi(1, mini(2, step + int(GameManager.work.get("id", "") == p["id"]))))
	main.assign_builders()
	for i in houses.size():      # kasabada üç evden ikisi, şehirde hepsi iki kata çıkar
		houses[i]["node"].set_meta("tall", GameManager.stage >= 3 or GameManager.stage == 2 and i % 3 != 2)
	GameManager.road_length = linked.size()
	GameManager.road_ready = linked.size() >= GameManager.ROAD_NEED and _reaches_work()
	GameManager.village_changed.emit()
	changed.emit()


func _reaches_work() -> bool:
	for b in get_tree().get_nodes_in_group("buildings"):
		if b.has_meta("cell") and near(b.get_meta("cell")).any(func(n): return linked.has(n)):
			return true
	return false


# Yolun en uzak ucundan tavernaya, WorldMap'e göre noktalar. Taverna önden girilir: arkadan gelen yolda yürünmez.
func walk() -> Array:
	if linked.is_empty():
		return []
	var c: Vector2i = linked.keys().reduce(func(a, b): return b if linked[b] > linked[a] else a)
	var out := []
	if linked.has(gate().get("cell")):      # şehirde kapının dışından girilir
		c = gate()["cell"]
		out.append(main.cell_to_world(gate_side(c)))
	out.append(main.cell_to_world(c))
	while linked[c] > 1:
		for n in near(c):
			if linked.get(n, 99) == linked[c] - 1:
				c = n
				break
		out.append(main.cell_to_world(c))
	return out if out[-1].y >= main.cell_to_world(home()).y - 1.0 else []


# ---------- şölen ----------
func found():
	refresh()
	main.play_sfx("chime")
	var t: Node2D = main.get_node("WorldMap/Tavern")
	for dx in [-55.0, 55.0]:
		FXLib.confetti(t, t.get_node("Sprite2D").position + Vector2(dx, -70.0))
	for h in houses + places:
		FXLib.confetti(h["node"], Vector2(0, -40))
	main.refresh_fog()      # şehirde harita bir halka büyür
	main.tips.notify(["", "Kuruluş şöleni verildi. Tavernanın çevresi artık bir köy!",
		"Köy kasaba oldu! Meydan döşendi. Soldaki Kasaba düğmesinden ilk mahalleni seç.",
		"Kasaba şehir oldu! Sokaklar döşendi, haritanın kenarında yeni bölgeler var. Şehir düğmesinden kapını dik."][GameManager.stage], "iyi")
	var cam: Camera2D = main.get_node("Camera2D")
	var wide := 0.9 if GameManager.stage >= 3 else 1.0
	if main.inside or cam.zoom.x <= wide:
		return
	var z := cam.zoom
	var tw := cam.create_tween()      # köyün tamamı bir an görünsün
	tw.tween_property(cam, "zoom", Vector2.ONE * wide, 0.9).set_trans(Tween.TRANS_SINE)
	tw.tween_interval(1.6)
	tw.tween_property(cam, "zoom", z, 0.9).set_trans(Tween.TRANS_SINE)


# ---------- kayıt ----------
func to_save() -> Dictionary:
	return {"roads": roads.keys().map(func(c): return [c.x, c.y]), "houses": houses.map(func(h): return [h["cell"].x, h["cell"].y, KINDS.find(h["kind"])]),
		"places": places.map(func(p): return [p["id"], p["cell"].x, p["cell"].y])}


func from_save(d: Dictionary):
	for r in d.get("roads", []):
		roads[Vector2i(int(r[0]), int(r[1]))] = true
	for h in d.get("houses", []):
		var kind: String = KINDS[clampi(int(h[2]), 0, KINDS.size() - 1)]
		_add_house(Vector2i(int(h[0]), int(h[1])), kind, _stand(kind, Vector2i(int(h[0]), int(h[1]))))
	for p in d.get("places", []):
		if PLACES.has(p[0]):
			var c := Vector2i(int(p[1]), int(p[2]))
			places.append({"id": p[0], "cell": c, "node": _stand(PLACES[p[0]], c)})
	refresh()


func _stand(model: String, c: Vector2i) -> Node2D:
	var n: Node2D = load(HOUSE).instantiate()
	n.set_meta("model", model)
	n.position = main.cell_to_world(c)
	main.world_map.add_child(n)
	return n
