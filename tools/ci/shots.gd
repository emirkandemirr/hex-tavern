extends SceneTree
# Görsel kontrol: sabit bir sahne kurar, gün içi 3 an ve yakın plan çeker, fps ölçer.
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
func run():
	await process_frame
	var gm = root.get_node("GameManager")
	gm.reset_game()
	change_scene_to_file("res://Scenes/UI/main.tscn")
	await wait(20)
	var m = current_scene
	var cam = m.get_node("Camera2D")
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
	cam.zoom = Vector2(1.5, 1.5); cam.position = Vector2(965, 542)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); Engine.max_fps = 0
	await wait(60)
	var t0 = Time.get_ticks_usec(); await wait(400)
	var fps = 400e6 / (Time.get_ticks_usec() - t0)
	print("PERF fps %.0f ucgen %d cizim %d" % [fps, Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
	quit(0 if fps >= 90 else 1)
