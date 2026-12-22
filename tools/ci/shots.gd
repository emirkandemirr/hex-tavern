extends SceneTree
# Görsel kontrol: sabit bir sahne kurar, gün içi 3 an ve yakın plan, açık menü + 3 sipariş ve hafta sonu ekranlarını çeker, fps ölçer.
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
	quit(0 if fps >= 90 else 1)
