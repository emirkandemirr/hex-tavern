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
var caller: Sprite2D = null    # mevsim olayının konuğu, tüccarın solunda
var envoy: Sprite2D = null     # komşu köyün elçisi, kapının sağında
var guards: Array = []         # kışlanın önünde duran, takım başına bir asker
var guard_key := []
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
	GameManager.stories.told.connect(_on_story)
	var story = preload("res://Scripts/UI/story_ui.gd").new()
	story.setup(main)
	main.orders_panel.add_child(story)
	main.orders_panel.move_child(story, main.orders_panel.list.get_index())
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


func _caller():
	var h = GameManager.happenings
	if h.here() == (caller != null):
		return
	if caller == null:
		caller = _sprite("a", Vector2(-138, 26), GameManager.week_time < h.ARRIVE + 2.0)
		caller.set_meta("model", h.info()["model"])
	else:
		_leave(caller, 0.0)
		caller = null


func _envoy():
	var here: bool = GameManager.army.envoy
	if here == (envoy != null):
		return
	if here:
		envoy = _soldier(GameManager.army.info()["model"], tavern.DOOR + Vector2(84, 10) + FEET)
	else:
		_leave(envoy, 0.0)
		envoy = null


func _soldier(model: String, at: Vector2) -> Sprite2D:
	var s := _sprite("a", Vector2.ZERO, false)
	s.set_meta("model", model)
	s.position = at
	return s


# Dinlenmiş takımlar kışlanın avlusunda bekler, nöbetçiler kapının iç yanında
func _guards():
	var a = GameManager.army
	var at: Array = main.village.places.filter(func(p): return p["id"] == "barracks" and p != main.village.moving)
	var kinds: Array = [] if at.is_empty() or not a.sortie.is_empty() else a.ready_teams().map(func(i): return a.teams[i]["type"])
	var posts: Array = main.village.sentry_posts()
	var key := [at[0]["cell"] if not at.is_empty() else null, kinds, posts]
	if key == guard_key:
		return
	guard_key = key
	for s in guards:
		s.queue_free()
	guards = []
	for i in kinds.size():
		guards.append(_soldier(a.TEAMS[kinds[i]]["model"], _barracks_spot() + Vector2(-34 + i * 34, 0)))
	for p in posts:      # surlar tamamsa kapıda iki nöbetçi
		guards.append(_soldier("char_shield", tavern.to_local(main.world_map.to_global(p)) + FEET))


func _barracks_spot() -> Vector2:      # tavernaya göre
	for p in main.village.places:
		if p["id"] == "barracks":
			return tavern.to_local(main.world_map.to_global(main.cell_to_world(p["cell"]))) + Vector2(0, 46) + FEET
	return tavern.DOOR + FEET


# Ordu kışladan çıkar, yolun ucundan (şehirde kapıdan) gider; ekran kararınca meydan açılır
func march_out(kinds: Array):
	var way: Array = main.village.walk()
	var to: Vector2 = tavern.to_local(main.world_map.to_global(way[0])) + FEET if not way.is_empty() else tavern.DOOR + Vector2(-300, 120)
	var from := _barracks_spot()
	for i in kinds.size() * 2:
		var s := _soldier(GameManager.army.TEAMS[kinds[i / 2]]["model"], from + Vector2(-30 + (i / 2) * 30, (i % 2) * 20))
		_bob(s)
		s.create_tween().tween_property(s, "position", s.position + (to - from).limit_length(170.0), 1.7).set_delay(0.12 * (i / 2))
	var layer := CanvasLayer.new()
	layer.layer = 40
	var veil := ColorRect.new()
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)      # tıklamayı da tutar
	veil.color = Color(0.10, 0.06, 0.03, 0.0)
	layer.add_child(veil)
	main.add_child(layer)
	var tw := veil.create_tween()
	tw.tween_property(veil, "color:a", 1.0, 0.7).set_delay(1.1)
	await tw.finished


func _process(delta):
	_trader()
	_caller()
	_envoy()
	_guards()
	if GameManager.stories.needs_camp():
		GameManager.stories.set_camp(main.camp_cells())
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
			if not GameManager.week_pending:
				get_tree().call_group("tips", "notify", "Misafirler gitti. %d hafta sonra yine uğrarlar." % (GameManager.quest_next - GameManager.week))
			var sad: String = who.keys().pick_random()
			_say(who[sad], sad, "refuse")
			for id in who:
				_leave(who[id], TALK if id == sad else 0.5)
	elif waiting.is_empty():
		for o in GameManager.quest_offers:
			var by: String = Lines.who(o["id"])
			waiting[by] = _spawn(by, walk)
		if walk:
			get_tree().call_group("tips", "notify", "Üç misafirin senden bir isteği var. Öğleden sonra giderler.")
		quest_ui.set_guests(waiting.values())
		idle = randf_range(6.0, 12.0)


func _on_accepted(i: int, choice: int):
	var who := waiting
	waiting = {}      # sync onları uğurlamasın, sözlerini burada söylüyorlar
	var id: String = GameManager.quest_offers[i]["id"] if i < GameManager.quest_offers.size() else ""
	if not GameManager.accept_quest(i, choice):
		waiting = who
		return
	var by := Lines.who(id)
	var others := who.keys().filter(func(k): return k != by)
	var sad: String = others.pick_random()
	_say(who[by], id, "accept")
	_say(who[sad], sad, "refuse")
	for k in who:
		_leave(who[k], {by: TALK, sad: TALK * 2.0}.get(k, 0.5))


# Yeni hafta başladı: görevi veren sonucu söyler, gider
func _on_told(r: Dictionary):
	if r.is_empty():
		return
	var id: String = r["id"]
	var s := _spawn(Lines.who(id), false)
	_say(s, id, "win" if r["ok"] else "fail", {"text": quest_ui.done_text(r), "ok": r["ok"]}, r.get("missed", false))
	_leave(s, TALK)


# Bölüm bitti: kişi kapıya gelir, sözünü söyler, gider. Son bölümde kazancı da verilir.
func _on_story(by: String, chapter: int):
	var s: Sprite2D = waiting[by] if waiting.has(by) else _spawn(by, false)
	var last: bool = chapter >= GameManager.stories.CHAPTERS
	_say(s, "s_%s_%d" % [by, chapter - 1], "win", {"text": "Hikâye bitti" if last else "Bölüm tamam: %d/%d" % [chapter, GameManager.stories.CHAPTERS], "ok": true})
	if not waiting.has(by):
		_leave(s, TALK)
	if by == "rival" and last:
		main.free_waiter()
	get_tree().call_group("tips", "notify", {"promise": "Nazmi artık her hafta gelir, iki kat öder. Şapkası Döşe ve büyüt, Özel sekmesinde.",
		"rival": "Karşı han kapandı. Garsonu artık senin yanında çalışıyor.",
		"dice": "Kule onarıldı. Kuleye tıkla, haftada bir ona sayı söylet."}[by] if last else "%s: bölüm tamam. Gelecek gelişinde sürecek." % Lines.STORIES[by]["title"], "iyi")
	main.save_now.call_deferred()


func lines_of(id: String, kind: String, missed := false) -> Array:
	var own: Array = Lines.INDOOR_WAIT.get(id, []) if kind == "wait" and main.inside else []      # içerideki eşyaya bakar
	return own.filter(func(l): return has_item(l[1])).map(func(l): return l[0]) + Lines.task(id)[kind].filter(func(l): return l is String or missed == (l[1] == "missed")).map(func(l): return l if l is String else l[0])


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
