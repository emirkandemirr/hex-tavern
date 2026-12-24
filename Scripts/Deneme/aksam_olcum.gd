extends SceneTree
# Akşam kalabalığının hızı: 75 işçi, sv.6 taverna; gündüz, işçiler dönerken, müşteriler gelirken, içeride dolu salon.
#   source tools/ci/env.sh; gd aksam --screen 0 --resolution 1920x1080 -s res://Scripts/Deneme/aksam_olcum.gd -- [görüntü klasörü]
var g: Node
var m: Node


func _initialize():
	_run.call_deferred()


func _run():
	if not "ud_" in OS.get_user_data_dir():
		printerr("Yalıtılmış klasör değil, durdum"); quit(1); return
	var s: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/save_yerlesim2.json"))
	s["week_time"] = 60.0
	s["medal_offer"] = []
	s["resources"]["beer"] = 2000
	s["workers"] = range(75).map(func(i): return ["wheat", "wood", "stone"][i % 3])
	s["worker_loads"] = []
	var f := FileAccess.open("user://economy_save_v1.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(s))
	f.close()
	change_scene_to_file("res://Scenes/UI/main.tscn")
	while current_scene == null or not current_scene.has_node("View3D"):
		await process_frame
	m = current_scene
	g = root.get_node("GameManager")
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	await create_timer(5.0).timeout
	await _fps("gündüz, dışarıda", 60.0)
	await _fps("akşam, işçiler dönüyor", 106.0)
	await create_timer(6.0).timeout
	await _fps("akşam, müşteriler geliyor", 120.0)
	m.interior_ui.enter()
	await create_timer(1.5).timeout
	await _fps("içeride, müşteriler yürüyor", 118.0)
	await create_timer(6.0).timeout
	await _fps("içeride, salon dolu", 135.0)
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		m.tips.current = {}
		m.tips.queue.clear()
		m.tips.notify("Bu akşam taverna dolu, ipucu düğmelerin arasında duruyor.")
		await create_timer(0.6).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(a[0] + "/ipucu.png")
	quit()


func _fps(what: String, at: float):
	g.week_time = at
	await create_timer(0.3).timeout
	var t: Array[float] = []
	var start := Time.get_ticks_usec()
	var last := start
	while last - start < 3000000:
		await process_frame
		var now := Time.get_ticks_usec()
		t.append((now - last) / 1000.0)
		last = now
	t.sort()
	print("OLCUM %-28s %4.0f kare/sn | %%1 en yavaş %.1f ms%s" % [what, t.size() / ((last - start) / 1e6), t[int(t.size() * 0.99)], " DURAKLI" if paused else ""])
