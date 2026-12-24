extends Node
# Kapıdaki görev misafirleri ve bütün misafirlerin sözleri. Kural GameManager'da (quest_*), çizim quest_ui ve speech_ui'de;
# burası ikisini bağlar. Görev misafirleri spawn_guest sayımına (guests_alive) girmez.

const Lines = preload("res://Scripts/Managers/guest_lines.gd")
const SPOTS := {"promise": Vector2(-46, 6), "rival": Vector2(-4, 10), "dice": Vector2(38, 6)}   # kapıya göre, ayak
const FEET := Vector2(0, -18)
const PACE := 55.0             # yürüme hızı, piksel/sn
const TALK := 3.8              # bir sözün süresi (speech_ui HOLD) ve payı

var main: Node
var tavern: Node2D
var quest_ui: Node
var speech_ui: Node
var waiting := {}              # görev id -> kapıdaki düğüm
var present := {}              # görev id -> kapıdaki ya da sözünü bitirmeyen düğüm; içeride bunlar oturur
var trader: Sprite2D = null
var idle := 0.0                # kapıda bekleyenin bir sonraki sözüne (sn)
var acc := 0.0
var held: Array = []           # konuşan sıradan misafirin durdurulan yürüyüşü


func setup(p_main: Node):
	main = p_main
	tavern = main.get_node("WorldMap/Tavern")


func _ready():
	quest_ui = preload("res://Scripts/UI/quest_ui.gd").new()
	quest_ui.setup(main)
	add_child(quest_ui)
	quest_ui.attach_tracker(main.orders_panel)
	quest_ui.accepted.connect(_on_accepted)
	speech_ui = preload("res://Scripts/UI/speech_ui.gd").new()
	speech_ui.setup(main)
	speech_ui.quest_ui = quest_ui
	speech_ui.source = self
	add_child(speech_ui)
	GameManager.quest_changed.connect(sync)
	GameManager.quest_told.connect(_on_told)
	sync(false)      # kayıttan gelen misafirler zaten kapıda


# Tüccar kapının solunda durur, vakti dolunca gider
func _trader():
	var here := GameManager.trader_here()
	if here == (trader != null):
		return
	if here:
		trader = _sprite("a", Vector2(-92, 14), GameManager.week_time < GameManager.TRADER_TIME[0] + 2.0)
		trader.set_meta("model", "char_merchant")
		if GameManager.week_time < GameManager.TRADER_TIME[0] + 2.0:
			get_tree().call_group("tips", "notify", "Tüccar geldi. Fazla odunu, buğdayı ve taşı alır.")
	else:
		_leave(trader, 0.0)
		trader = null


func _process(delta):
	_trader()
	acc += delta
	if acc >= 0.25:
		acc = 0.0
		quest_ui.set_state(GameManager.quest_state())
	_hold_speaker()
	if waiting.is_empty() or quest_ui.is_open() or main.current_ghost != null or speech_ui.is_talking():
		return
	idle -= delta
	if idle <= 0.0:
		idle = randf_range(20.0, 35.0)
		var id: String = waiting.keys().pick_random()
		speech_ui.say_any(waiting[id], id + "_wait", lines_of(id, "wait"))


# ---------- görev misafirleri ----------
func sync(walk := true):
	quest_ui.set_state(GameManager.quest_state())
	if GameManager.quest_offers.is_empty():
		if not waiting.is_empty():      # seçilmeden hafta bitti
			var who := waiting
			waiting = {}
			var sad: String = who.keys().pick_random()
			_say(who[sad], sad, "refuse")
			for id in who:
				_leave(who[id], TALK if id == sad else 0.5)
	elif waiting.is_empty():
		for o in GameManager.quest_offers:
			waiting[o["id"]] = _spawn(o["id"], walk)
		quest_ui.set_guests(waiting.values())
		idle = randf_range(6.0, 12.0)


func _on_accepted(i: int, choice: int):
	var who := waiting
	waiting = {}      # sync onları uğurlamasın, sözlerini burada söylüyorlar
	var id: String = GameManager.quest_offers[i]["id"] if i < GameManager.quest_offers.size() else ""
	if not GameManager.accept_quest(i, choice):
		waiting = who
		return
	var others := who.keys().filter(func(k): return k != id)
	var sad: String = others.pick_random()
	_say(who[id], id, "accept")
	_say(who[sad], sad, "refuse")
	for k in who:
		_leave(who[k], {id: TALK, sad: TALK * 2.0}.get(k, 0.5))


# Yeni hafta başladı: görevi veren sonucu söyler, gider
func _on_told(r: Dictionary):
	if r.is_empty():
		return
	var id: String = r["id"]
	var s := _spawn(id, false)
	_say(s, id, "win" if r["ok"] else "fail", {"text": quest_ui.done_text(r), "ok": r["ok"]}, r.get("missed", false))
	_leave(s, TALK)


func lines_of(id: String, kind: String, missed := false) -> Array:
	var own: Array = Lines.INDOOR_WAIT.get(id, []) if kind == "wait" and main.inside else []      # içerideki eşyaya bakar
	return own.filter(func(l): return has_item(l[1])).map(func(l): return l[0]) + Lines.GUESTS[id][kind].filter(func(l): return l is String or missed == (l[1] == "missed")).map(func(l): return l if l is String else l[0])


func _say(who: Node2D, id: String, kind: String, result := {}, missed := false):
	speech_ui.say_any(who, id + "_" + kind, lines_of(id, kind, missed), result)


func _spawn(id: String, walk: bool) -> Sprite2D:
	var s := _sprite(Lines.GUESTS[id]["guest"], SPOTS[id], walk)
	s.set_meta("quest", id)
	present[id] = s
	return s


func _sprite(tex: String, at: Vector2, walk: bool) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load("res://Assets/Art/Hi/guest_%s.png" % tex)
	s.scale = Vector2(0.34, 0.34)
	s.z_index = 2
	var spot: Vector2 = tavern.DOOR + at + FEET
	s.position = spot
	tavern.add_child(s)
	if walk:
		s.position = spot + Vector2(randf_range(-190, -110), randf_range(70, 110))
		var bob := _bob(s)
		var tw := s.create_tween()
		tw.tween_property(s, "position", spot, s.position.distance_to(spot) / PACE)
		tw.tween_callback(func():
			bob.kill()
			s.offset.y = 0.0)
	return s


func _leave(s: Sprite2D, after: float):
	var to := s.position + Vector2(randf_range(110, 190), randf_range(70, 110))
	var tw := s.create_tween()
	tw.tween_interval(after)
	tw.tween_callback(func():
		var id: String = s.get_meta("quest", "")
		if present.get(id) == s:
			present.erase(id))
	tw.tween_callback(_bob.bind(s))
	tw.tween_property(s, "position", to, s.position.distance_to(to) / PACE)
	tw.tween_property(s, "modulate:a", 0.0, 0.4)
	tw.tween_callback(s.queue_free)


func _bob(s: Sprite2D) -> Tween:
	var bob := s.create_tween().set_loops()
	bob.tween_property(s, "offset:y", -3.0, 0.16)
	bob.tween_property(s, "offset:y", 0.0, 0.16)
	return bob


# ---------- sıradan sözler (speech_ui.source) ----------
# Sıradan misafir kapıda 3 sn kalıyor, söz 3,5 sn sürüyor: konuşan durur, sözü bitince yürür
func _hold_speaker():
	var walk: Array = []
	if speech_ui.is_talking() and is_instance_valid(speech_ui.who):
		walk = speech_ui.who.get_meta("walk", [])
	if walk == held:
		return
	for tw in held:
		if tw.is_valid(): tw.play()
	for tw in walk:
		if tw.is_valid(): tw.pause()
	held = walk


func speech_guests() -> Array:
	return get_tree().get_nodes_in_group("guests")


func speech_lines() -> Array:
	var now := conditions()
	return Lines.CHATTER.filter(func(l): return l[1] == "" or now[l[1]]).map(func(l): return l[0])


func has_item(id: String) -> bool:
	return GameManager.interior.items.any(func(i): return i["id"] == id) or id == "saksi"      # başlangıçtaki saksı hep durur


# İçeride konuşan müşterinin eşyaya bağlı sözleri; kind: masasının türü
func indoor_lines(kind: String) -> Array:
	return Lines.INDOOR.filter(func(l): return l[1] == kind or kind == "both" and l[1] == "hot" or not l[1] in ["hot", "quiet"] and has_item(l[1])).map(func(l): return l[0])


func conditions() -> Dictionary:
	var g = GameManager
	var tokens := []
	var tree_token := false
	for r in get_tree().get_nodes_in_group("resources"):
		var t = main.token_of(r)
		if t != null:
			tokens.append(t.number)
			tree_token = tree_token or r.resource_type == "wood"
	return {"tavern": g.tavern_level >= 1, "order": not g.orders.is_empty(), "seven": g.last_roll == 7, "token12": 12 in tokens,
		"tree_token": tree_token, "week70": g.week_progress() >= 0.7, "week80": g.week_progress() >= 0.8, "workers8": g.workers_total >= 8,
		"empty": main.unlocked.any(func(u): return str(u[2]) == ""), "smith": g.building_count["blacksmith"] > 0,
		"mill": g.building_count["windmill"] > 0, "feast": not g.feast.is_empty()}
