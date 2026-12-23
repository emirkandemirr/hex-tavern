extends SceneTree
# Görsel kontrol: sabit bir sahne kurar, gün içi 3 an ve yakın plan, açık menü + 3 sipariş ve hafta sonu ekranlarını çeker, fps ölçer.
# Sonra misafir görevlerini 1080 ve 720 pencerede çeker: gorev_*_1080.png, gorev_*_720.png.
# Kullanım: bash tools/ci/shots.sh <çıktı_klasörü>
var out: String
func _initialize():
	out = OS.get_cmdline_user_args()[0]
	seed(7)
	run.call_deferred()
func wait(n):
	for i in n: await process_frame
func shot(n):
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out + "/" + n + ".png")
func press(m, names):
	for b in m.find_children("*", "Button", true, false):
		if b.is_visible_in_tree() and names.any(func(n): return b.text.begins_with(n)):
			b.pressed.emit(); return
	print("FAIL düğme yok: ", names)
func run():
	await process_frame
	var gm = root.get_node("GameManager")
	gm.reset_game()
	change_scene_to_file("res://Scenes/UI/main.tscn")
	await wait(20)
	var m = current_scene
	var cam = m.get_node("Camera2D")
	var home: Vector2 = cam.position
	for id in m.BUILDINGS:
		for k in ["gold", "wood", "stone"]: gm.resources[k] = 900
		m.placing_id = id
		m.start_placing_building(load(m.BUILDINGS[id]["scene"]))
		var best = null; var bd = 1e9
		for c in m.tile_map.get_used_cells():
			var w = m.cell_to_world(c); var dd = w.distance_to(m.get_node("WorldMap/Tavern").position + Vector2(83, 96) + Vector2(150, 20))
			if m.is_tile_free(w) and dd < bd: bd = dd; best = c
		m.current_ghost.position = m.cell_to_world(best)
		m.place_building()
	await create_timer(1.2).timeout
	for s in [[0.12, "sabah"], [0.45, "ogle"], [0.95, "aksam"]]:
		gm.week_time = gm.WEEK_LENGTH * s[0]
		await wait(20); await shot(s[1])
	gm.week_time = gm.WEEK_LENGTH * 0.4
	cam.zoom = Vector2(3, 3); cam.position = m.get_node("WorldMap/Tavern").global_position + Vector2(180, 100)
	await wait(20); await shot("yakin")
	cam.zoom = Vector2(1.5, 1.5); cam.position = home
	# arayüz: açık menü + 3 sipariş, sonra hafta özeti
	gm.orders = []
	for o in [["beer", 2, 54], ["wood", 9, 94], ["stone", 6, 81]]:
		gm.orders.append({"item": o[0], "qty": o[1], "reward": o[2], "left": 25.0 + 25.0 * gm.orders.size(), "total": 100.0})
	gm.orders_changed.emit()
	m.toggle_build_menu(); m.set_menu_info("tavern")
	await create_timer(0.6).timeout; await shot("menu")
	m.toggle_build_menu()
	await create_timer(0.5).timeout
	gm.week = 2; gm.week_time = gm.WEEK_LENGTH
	await wait(20); await shot("hafta_ozeti")
	# hafta sonu akışı: özet -> avantaj -> davetler -> kabul (fps ölçümü duraklamış oyunda yapılmasın)
	press(m, ["Devam"]); await wait(5); await shot("avantaj")
	press(m, gm.PERKS.values().map(func(k): return k["name"])); await wait(5); await shot("davetler")
	for k in ["beer", "wood", "stone", "wheat"]: gm.resources[k] = 30
	gm.resources["gold"] = 9000
	if not gm.accept_feast(2): print("FAIL davet kabul edilmedi")
	m.find_children("*", "Control", true, false).filter(func(c): return c.has_method("next_step"))[0].next_step()
	await create_timer(0.4).timeout; await shot("solen")
	if paused: print("FAIL oyun duraklı kaldı"); quit(1); return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); Engine.max_fps = 0
	await wait(60)
	var t0 = Time.get_ticks_usec(); await wait(400)
	var fps = 400e6 / (Time.get_ticks_usec() - t0)
	print("PERF fps %.0f ucgen %d cizim %d" % [fps, Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
	for size in [Vector2i(1920, 1080), Vector2i(1280, 720)]: await quests(gm, size)
	quit(0 if fps >= 90 else 1)

func quests(gm, size: Vector2i):
	root.size = size
	gm.reset_game()
	gm.tips_seen = {"*": true}
	change_scene_to_file("res://Scenes/UI/main.tscn")
	await wait(20)
	var m = current_scene
	m.win_seen = true      # tebrik paneli açılmasın
	var say = m.guests.speech_ui
	var tag := "_%d" % size.y
	gm.goal_index = gm.GOALS.size(); gm.goal_changed.emit()
	gm.week = 5; gm.beers_last_week = 120; gm.tavern_level = 3; gm.favors = 2; gm.reputation = 22; gm.feast_stars = 4
	gm.resources.merge({"gold": 6200, "wood": 310, "stone": 240, "wheat": 60, "beer": 40}, true)
	for o in [["beer", 5, 202], ["wood", 15, 157], ["stone", 12, 162]]:
		gm.orders.append({"item": o[0], "qty": o[1], "reward": o[2], "left": 45.0 + 20.0 * gm.orders.size(), "total": 100.0})
	gm.orders_changed.emit()
	m.update_ui_all()
	gm.quest_due = true; gm.week_time = gm.QUEST_ARRIVE
	await create_timer(5.0).timeout
	say.stop(); say.wait = 99.0
	await wait(3); await shot("gorev_kapida" + tag)
	m.guests.quest_ui.open()
	await wait(10); await shot("gorev_kart" + tag)
	m.guests.quest_ui.close(); m.guests.quest_ui.accepted.emit(1, 0)
	await create_timer(0.6).timeout; await shot("gorev_kabul_balon" + tag)
	await create_timer(8.0).timeout
	m.get_node("WorldMap/Tavern").spawn_guest()
	await create_timer(1.0).timeout
	say.wait = 0.0
	await create_timer(0.6).timeout; await shot("gorev_musteri_balon" + tag)
	gm.quest = {"id": "promise", "reward": 1, "need": gm.PROMISE_ORDERS, "orders": gm.stats["orders_done"] - gm.PROMISE_ORDERS + 1, "failed": gm.week_stats["failed"] - 1, "beers": 0, "number": 0, "hits": 0}
	await wait(30); await shot("gorev_fis" + tag)
	if size.y == 720: gm.quest["orders"] -= 1; gm.favors = gm.FAVOR_MAX      # 1080: tutmadı, 720: tuttu ve hatır dolu
	gm.week_time = gm.WEEK_LENGTH
	await wait(20); await shot("gorev_ozet" + tag)
	press(m, ["Devam"]); await wait(5); await shot("gorev_avantaj" + tag)
	press(m, gm.PERKS.values().map(func(k): return k["name"])); await wait(5); await shot("gorev_davetler" + tag)
	press(m, ["Bu hafta şölen yok"])
	await create_timer(0.6).timeout; await shot("gorev_sonuc_balon" + tag)
	if paused: print("FAIL görev sahnesinde oyun duraklı kaldı")
