extends SceneTree
# Tanıtım videosunun sahneleri: gerçek oyun, yalıtılmış kullanıcı klasörü. Kurgu ve kullanım: cek.sh
#   HT_SAHNE=<ad> HT_KAYIT=<şehir kaydı klasörü> gd <ad> --write-movie x.avi --fixed-fps 60 -s art-src/tanitim/cekim.gd

const UIStyle = preload("res://Scripts/UI/ui_style.gd")
const FXLib = preload("res://Scripts/FX/fx.gd")
const VEIL := 0.3

var g: Node
var m: Node
var v: Node3D
var cam: Camera2D
var veil: ColorRect
var paper: PanelContainer
var line: Label
var over: CanvasLayer
var act := ""


func _initialize():
	act = OS.get_environment("HT_SAHNE")
	_run.call_deferred()


func _run():
	if not "ud_" in OS.get_user_data_dir():
		printerr("Yalıtılmış klasör değil, durdum")
		quit(1)
		return
	seed(7)
	g = root.get_node("GameManager")
	_overlay()
	await call(act)
	print("KES son ", Engine.get_process_frames())
	quit()


# ---------- ortak ----------
func frames(n: int):
	for i in n: await process_frame


func sec(t: float):
	await create_timer(t).timeout


func _overlay():
	over = CanvasLayer.new()
	over.layer = 120
	root.add_child(over)
	paper = PanelContainer.new()
	UIStyle.panel(paper, "invite")
	paper.modulate.a = 0.0
	line = UIStyle.text("", 46, true, true)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var pad := MarginContainer.new()
	for side in ["left", "right"]: pad.add_theme_constant_override("margin_" + side, 26)
	pad.add_child(line)
	paper.add_child(pad)
	over.add_child(paper)
	veil = ColorRect.new()
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://Scripts/Deneme/perde.gdshader")
	veil.material = mat
	over.add_child(veil)
	_veil(0.0)


func _veil(open: float):
	var s := root.get_visible_rect().size
	veil.visible = open < 1.0
	for k in {"screen": s, "center": s / 2.0, "open": open, "reach": s.length() * 0.62}:
		veil.material.set_shader_parameter(k, {"screen": s, "center": s / 2.0, "open": open, "reach": s.length() * 0.62}[k])


func open_():
	print("KES bas ", Engine.get_process_frames())
	var tw := create_tween()
	tw.tween_method(func(x: float): _veil(x * x), 0.0, 1.0, VEIL)


func close_():
	var tw := create_tween()
	tw.tween_method(func(x: float): _veil((1.0 - x) * (1.0 - x)), 0.0, 1.0, VEIL)
	await tw.finished
	await frames(3)


func say(t: String, hold := 0.0, up := false):
	line.text = t
	paper.reset_size()
	var s := root.get_visible_rect().size
	var y := 104.0 if up else s.y - paper.size.y - 70.0
	paper.position = Vector2((s.x - paper.size.x) / 2.0, y + 26.0)
	var tw := create_tween().set_parallel()
	tw.tween_property(paper, "modulate:a", 1.0, 0.25)
	tw.tween_property(paper, "position:y", y, 0.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	if hold > 0.0:
		tw.chain().tween_interval(hold)
		tw.chain().tween_property(paper, "modulate:a", 0.0, 0.2)


func city() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("HT_KAYIT") + "/economy_save_v1.json"))


# save boşsa yeni oyun
func start(save: Dictionary, warm := 40):
	g.inns.now = "yol"
	if not save.is_empty():
		var f := FileAccess.open("user://economy_save_v1.json", FileAccess.WRITE)
		f.store_string(JSON.stringify(save))
		f.close()
	change_scene_to_file("res://Scenes/UI/main.tscn")
	while current_scene == null or not current_scene.has_node("View3D"): await process_frame
	m = current_scene
	v = m.get_node("View3D")
	cam = m.get_node("Camera2D")
	cam.set_process(false)
	m.sound.music_t = -9999.0      # müzik kurguda eklenir
	paused = false
	await frames(warm)


func bare():      # arayüzsüz harita
	m.get_node("CanvasLayer").visible = false


func look_at_(c: Vector2, zoom: float):
	cam.zoom = Vector2.ONE * zoom
	cam.position = c
	cam.reset_smoothing()


func glide(to: Vector2, zoom: float, t: float, ease_ := Tween.EASE_IN_OUT):
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(ease_)
	tw.tween_property(cam, "position", to, t)
	tw.tween_property(cam, "zoom", Vector2.ONE * zoom, t)


func at(c: Vector2i) -> Vector2:
	return m.world_map.to_global(m.cell_to_world(c))


# ---------- sahneler ----------
# 1. Küçük taverna
func kucuk():
	await start({}, 20)
	g.resources["gold"] = 900
	for j in ["wheat", "wood", "wheat", "stone", "wood", "wheat"]: m.worker_al(j)
	bare()
	g.week_time = 6.0
	var home := at(m.village.home())
	look_at_(home + Vector2(30, 0), 2.1)
	await sec(3.0)
	open_()
	glide(home + Vector2(20, 20), 1.6, 4.2)
	say("Her şey küçük bir tavernayla başlar.", 2.2)
	await sec(2.9)
	await close_()


# 2. Buğday tarladan değirmene
func tarla():
	var s := city()
	s["week"] = 34
	s["week_time"] = 40.0
	await start(s, 60)
	bare()
	var mill := at(Vector2i(8, 9))
	for b in m.placed_buildings:
		if b["id"] == "windmill": mill = m.world_map.to_global(Vector2(b["x"], b["y"]))
	look_at_(mill + Vector2(-60, 60), 2.5)
	await sec(2.5)
	open_()
	glide(mill + Vector2(-100, 70), 2.15, 4.0)
	say("Tarladan gelen buğday bira olur…", 2.1)
	await sec(2.7)
	await close_()


# 3. Akşam, içeride: bira altına döner
func servis():
	var s := city()
	s["week"] = 34
	s["week_time"] = 118.0
	s["interior"].erase("wing")
	await start(s, 40)
	m.interior_ui.enter(false)
	await sec(3.0)
	_calm()
	var view = m.interior_ui.view
	_only_gold()
	_aim(view, Vector2i(1, 1), 2.2)
	await sec(0.6)
	open_()
	say("…bira da altın.", 2.3)
	var tw := create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_property(view, "zoom", 1.9, 4.4)
	await sec(3.2)
	await close_()


func _calm():      # bildirim ve ipuçları görüntüyü kapatmasın
	for n in m.interior_ui.layer.get_children():
		if n.name == "Tips": n.visible = false
	if m.tips != null: m.tips.visible = false


func _only_gold():      # üstteki kaynak kirişi kalsın, düğmeler kalksın
	var ui = m.interior_ui
	for b in [ui.out_btn, ui.side_btn, ui.fit_btn, ui.hand_tag, m.orders_panel]: b.modulate.a = 0.0
	ui.week.hud.modulate.a = 0.0
	for b in m.find_children("*", "Button", true, false):
		if b.text == "Ana menü": b.get_parent().get_child(b.get_index() - 1).modulate.a = 0.0; b.modulate.a = 0.0


func _aim(view: Node3D, c: Vector2i, zoom: float):
	view.zoom = zoom
	var p: Vector3 = view.Shell.at(c)
	view.focus = Vector2(p.x, -p.z * view.SIN_E)
	view.snap_cam = true


# 4. Altın yeni salona: hücre hücre
func salon():
	var s := city()
	s["week"] = 34
	s["week_time"] = 62.0
	s["orders"] = []
	s["eating"] = []
	s["tavern_level"] = 2
	s["workers"] = s["workers"].slice(0, 12)
	s["worker_loads"] = s["worker_loads"].slice(0, 12)
	s["interior"] = {"arranged": true, "cells": [], "items": [], "store": {}}
	await start(s, 30)
	g.resources.merge({"gold": 90000, "wood": 60000, "stone": 60000}, true)
	m.interior_ui.enter(true)
	await sec(3.0)
	_calm()
	var i = g.interior
	i.items.clear()
	m.interior_ui.layer.visible = false
	var view = m.interior_ui.view
	i.begin()
	i.place("masa_altigen", Vector2i(1, 1), 0)
	i.commit()
	i.begin()
	view.sync(false)
	_aim(view, Vector2i(1, 2), 1.75)
	await sec(6.0)
	create_tween().set_trans(Tween.TRANS_SINE).tween_property(view, "zoom", 1.12, 5.0)
	open_()
	say("Altınla salonu büyütürsün.", 3.4)
	await sec(0.35)
	var ids := ["masa_uzun", "masa_altigen", "masa_fici"]
	var n := 0
	while true:
		var left: Array = i.hall_plots().filter(func(c): return not c in i.WING)
		if left.is_empty(): left = i.room_plots().filter(func(c): return i.why_open(c) == "")
		if left.is_empty(): left = i.hall_plots()
		if left.is_empty(): break
		var c: Vector2i = left[0]
		if not i.open_cell(c): print("ACILMADI ", c, i.why_open(c)); break
		m.play_sfx("build", -8.0)
		view.sync()
		await sec(0.1)
		for f in i.floor_cells():
			if i.why_place(ids[n % 3], f) == "" and i.place(ids[n % 3], f, 0):
				n += 1
				break
		i.commit()
		i.begin()
		view.sync()
		await sec(0.1)
	await sec(0.8)
	await close_()


# 5. Köy, kasaba, şehir: kayıttaki şehir baştan kurulur
func sehir():
	var s := city()
	var full: Dictionary = s["village"]
	var land: Array = s["unlocked"]
	var works: Array = s["buildings"]
	s["village"] = {}
	s["unlocked"] = land.slice(0, 14)
	s["buildings"] = works.slice(0, 3)
	s["tokens"] = []
	s["stage"] = 0
	s["tavern_level"] = 1
	s["town"]["works"] = {}
	s["town"]["districts"] = []
	s["army"]["walls"] = {}
	s["army"]["teams"] = []
	s["orders"] = []
	s["eating"] = []
	s["week"] = 33
	s["week_time"] = 10.0
	s["workers"] = s["workers"].filter(func(j): return j != "garson").slice(0, 30)
	s["worker_loads"] = []
	await start(s, 30)
	bare()
	var home := at(m.village.home())
	look_at_(home + Vector2(0, 0), 1.25)
	await sec(3.0)
	var steps := []      # [an, ne, veri]
	var t := 0.5
	var roads: Array = full["roads"]
	for k in roads.size(): steps.append([0.4 + k * 0.17, "road", roads[k]])
	for k in full["houses"].size(): steps.append([0.8 + k * 0.32, "house", full["houses"][k]])
	for k in full["places"].size(): steps.append([2.0 + k * 0.62, "place", full["places"][k]])
	for k in range(14, land.size()): steps.append([0.2 + (k - 14) * 4.6 / (land.size() - 14), "land", land[k]])
	for k in range(3, works.size()): steps.append([0.9 + (k - 3) * 0.6, "work", works[k]])
	for k in 5: steps.append([1.0 + k * 0.8, "tavern", k + 2])
	steps.append([1.5, "stage", 1]); steps.append([3.0, "stage", 2]); steps.append([4.6, "stage", 3])
	for k in 3: steps.append([5.5 + k * 0.25, "wall", ["left", "middle", "right"][k]])
	steps.sort_custom(func(a, b): return a[0] < b[0])
	open_()
	glide(home + Vector2(20, 0), 0.85, 6.0)
	say("Çevresinde önce bir köy…", 2.2)
	var clock := 0.0
	var told := false
	while clock < 6.4:
		while not steps.is_empty() and steps[0][0] <= clock: _grow(steps.pop_front())
		if clock > 3.2 and not told:
			told = true
			say("…sonra bir şehir büyür.", 3.0)
		await process_frame
		clock += 1.0 / 60.0
	await close_()


func _grow(e: Array):
	var d = e[2]
	var vil = m.village
	match e[1]:
		"road":
			vil.roads[Vector2i(int(d[0]), int(d[1]))] = true
			vil.refresh()
			m.play_sfx("build", -20.0)
		"house":
			var c := Vector2i(int(d[0]), int(d[1]))
			var kind: String = vil.KINDS[int(d[2])]
			var n: Node2D = vil._stand(kind, c)
			vil._add_house(c, kind, n)
			vil.refresh()
			_puff(n)
		"place":
			var c := Vector2i(int(d[1]), int(d[2]))
			var n: Node2D = vil._stand(vil.PLACES[d[0]], c)
			if d[0] == "aqueduct": g.works["aqueduct"] = 3
			vil.places.append({"id": d[0], "cell": c, "node": n})
			vil.refresh()
			_puff(n)
		"land": m.do_unlock(Vector2i(int(d[0]), int(d[1])), d[2])
		"work": m.add_building(d["id"], Vector2(d["x"], d["y"]))
		"tavern": g.tavern_level = d
		"stage":
			g.stage = d
			vil.refresh()
			m.refresh_fog()
			m.play_sfx("chime", -10.0)
		"wall":
			g.army.walls[d] = false
			vil.refresh()
			v.ground_dirty = true
			m.play_sfx("build", -8.0)


func _puff(n: Node2D):
	m.play_sfx("build", -12.0)
	FXLib.burst(m.world_map, n.position + Vector2(0, -10), UIStyle.CREAM, 10, 110.0, 0.24)


# 6. Dört mevsim
func mevsim():
	var s := city()
	s["week"] = 33
	s["week_time"] = 55.0
	await start(s, 60)
	bare()
	var weeks := {}
	for k in range(33, 45): weeks.get_or_add(_season(k), k)
	print("MEVSIM ", weeks)
	g.week = weeks["spring"]
	look_at_(at(m.village.home()) + Vector2(-40, 10), 1.0)
	await sec(6.0)
	open_()
	glide(at(m.village.home()) + Vector2(60, 10), 1.12, 7.0)
	say("Mevsimler döner, düzenin değişir.", 4.2)
	await _fast(0.9, 0)
	for id in ["summer", "autumn", "winter"]:
		g.week = weeks[id]
		await _fast(1.3, 6)
	await sec(0.3)
	await close_()


func _season(w: int) -> String:
	g.week = w
	return g.seasons.now()


func _fast(t: float, times: int):      # renk geçişi videoda bir saniyeye sığsın
	for i in int(t * 60.0):
		for k in times: v.land.tick(g.seasons.now(), 1.0 / 60.0)
		await process_frame


# 7. Meydan: takım, zar, hücum
func savas():
	set_meta("sefer", {"dice": 4, "seed": int(OS.get_environment("HT_TOHUM")) if OS.has_environment("HT_TOHUM") else 5, "strength": 12, "who": [0, 1, 2], "kinds": ["shield", "archer", "shield"], "lesson": true})
	change_scene_to_file("res://Scenes/Deneme/meydan.tscn")
	while current_scene == null: await process_frame
	var b = current_scene
	await sec(1.5)
	open_()
	say("Komşun meydan okursa zarını sen dizersin.", 3.0, true)
	await sec(0.6)
	var order := [[0, 0], [1, 1], [2, 2]]
	for p in order:
		b._put(b.teams[p[0]], p[1])
		await sec(0.3)
	b._on_main()
	await sec(0.8)
	for d in b.dice.size():      # zar, en az eksiği kalan cepheye
		var best := 0
		var least := 99
		for f in 3:
			var gap: int = b.war.intent[f] - b.war.power(f)["total"]
			if gap > 0 and gap < least:
				least = gap
				best = f
		b._on_grab(b.dice[d])
		await sec(0.2)
		b._put(b.dice[d], best)
		await sec(0.3)
	print("GUC ", range(3).map(func(f): return [b.war.power(f)["total"], b.war.intent[f]]))
	await sec(0.3)
	print("KES hucum ", Engine.get_process_frames())
	b._on_main()
	Engine.time_scale = 2.1
	while b.charging: await process_frame
	print("KES bitti ", Engine.get_process_frames())
	Engine.time_scale = 1.0
	await sec(0.4)
	await close_()


# 8. Dolu salon, dost köylerin sancakları duvarda
func sofra():
	var s := city()
	s["week"] = 34
	s["week_time"] = 128.0
	await start(s, 30)
	m.interior_ui.enter(false)
	await sec(3.0)
	_calm()
	m.interior_ui.layer.visible = false
	var i = g.interior
	i.begin()
	while not i.hall_plots().is_empty(): i.open_cell(i.hall_plots()[0])
	for c in i.wing: i.place("masa_uzun", c, 0)
	i.commit()
	i.begin()
	var view = m.interior_ui.view
	view.sync(false)
	_aim(view, Vector2i(1, 1), 1.75)
	await sec(5.0)
	print("DEPO ", i.store, " ACIK ", i.floor_cells())
	open_()
	say("Kazandığın dostun sancağı duvarına asılır.", 2.9)
	await sec(0.7)
	for id in ["flama_taskale", "flama_kurucay", "flama_yedikuyu"]:
		var done := false
		for c in [Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0), Vector2i(0, 0), Vector2i(-1, 0), Vector2i(4, 0)]:
			for slot in ["w0", "w1"]:
				if not done and i.why_place(id, c, -1, slot) == "" and i.place(id, c, 0, slot):
					done = true
					print("ASILDI ", id, c, slot)
		m.play_sfx("build", -10.0)
		view.sync()
		await sec(0.45)
	m.play_sfx("chime", -10.0)
	await sec(1.3)
	await close_()


# 9. Gece ve isim
func son():
	var s := city()
	s["week"] = 34
	s["week_time"] = 132.0
	await start(s, 60)
	bare()
	var home := at(m.village.home())
	look_at_(home + Vector2(0, 40), 1.35)
	await sec(3.0)
	var sign_ := PanelContainer.new()
	UIStyle.panel(sign_, "sign")
	var col := VBoxContainer.new()
	sign_.add_child(col)
	for t in [["HexTavern", 150], ["Tarlanı işlet, biranı yap, misafirini ağırla.", 40]]:
		var l := UIStyle.text(t[0], t[1], false, true)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(l)
	over.add_child(sign_)
	over.move_child(sign_, 0)
	sign_.reset_size()
	var size := root.get_visible_rect().size
	var x := (size.x - sign_.size.x) / 2.0
	sign_.position = Vector2(x, -sign_.size.y - 60)
	open_()
	glide(home + Vector2(0, -40), 0.95, 5.5, Tween.EASE_OUT)
	await sec(0.9)
	var tw := create_tween()
	tw.tween_property(sign_, "position:y", 70.0, 0.7).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	await sec(0.6)
	m.play_sfx("chime", -6.0)
	var tav: Node2D = m.get_node("WorldMap/Tavern")
	for k in 3:
		for h in m.village.houses + [{"node": tav}]:
			if randf() < 0.5: FXLib.confetti(h["node"], Vector2(0, -40))
		await sec(0.7)
	await sec(1.1)
	var dark := create_tween()
	veil.material.set_shader_parameter("open", 0.0)
	veil.visible = true
	veil.modulate.a = 0.0
	dark.tween_property(veil, "modulate:a", 1.0, 0.7)
	await dark.finished
	await frames(20)
