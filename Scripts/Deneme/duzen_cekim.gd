extends SceneTree
# İçerideki arayüz düzeninin görüntüleri: gerçek main, yalıtılmış klasör, kullanıcı kaydına dokunmaz.
#   gd cekim --screen 1 --resolution 1920x1080 -s res://Scripts/Deneme/duzen_cekim.gd -- <klasör>

const Duzen = preload("res://Scripts/Deneme/ic_duzen.gd")
const Kabuk = preload("res://Scripts/Deneme/ic_kabuk.gd")
var out: String
var ic: Node3D


func _initialize():
	_run.call_deferred()


func _run():
	if not "ud_" in OS.get_user_data_dir():
		printerr("Yalıtılmış klasör değil, durdum")
		quit(1)
		return
	out = OS.get_cmdline_user_args()[0]
	var s: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/save_yerlesim2.json"))
	s["week_time"] = 60.0
	s["resources"] = {"gold": 24000, "wood": 6098, "wheat": 900, "stone": 3029, "beer": 14}
	s["orders"] = [["beer", 6, 336], ["wood", 18, 189], ["stone", 18, 243]].map(func(o):
		return {"item": o[0], "qty": o[1], "reward": o[2], "left": 70.0, "total": 100.0})
	var f := FileAccess.open("user://economy_save_v1.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(s))
	f.close()
	change_scene_to_file("res://Scenes/UI/main.tscn")
	while current_scene == null or not current_scene.has_node("View3D"):
		await process_frame
	var m := current_scene
	var g := root.get_node("GameManager")
	await _frames(10)
	for c in m.get_children():
		if c.name != "CanvasLayer" and "visible" in c:
			c.visible = false
	ic = preload("res://Scripts/Deneme/ic_sahne.gd").new()
	root.add_child(ic)
	ic.cam.make_current()
	ic.build(3)
	await _shot("once_hal3")
	var d := Duzen.new()
	d.setup(m, ic)
	root.add_child(d)
	await _shot("hal3")
	ic.rooms = false
	ic.build(1)
	await _shot("hal1")
	for c in Kabuk.GROW:
		ic.open_cell(c)
	await create_timer(1.5).timeout      # duvarlar yükselsin
	await _shot("orta")
	# en dolu sütun: üç sipariş, görev ve şölen birlikte
	g.draw_quests()
	g.accept_quest(0, 0)
	g.draw_feast_offers()
	if not g.accept_feast(2):
		print("CEKIM şölen kabul edilmedi")
	ic.rooms = true
	ic.build(3)
	await _shot("dolu_hal3")
	quit()


func _frames(n: int):
	for i in n:
		await process_frame


func _shot(n: String):
	ic.snap_cam = true
	await _frames(20)
	ic.snap_cam = true
	await _frames(3)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s_%d.png" % [out, n, root.size.y])
	print("CEKIM %s kenar %s, hücre eni %.0f birim, sütun altı %.0f" % [n, ic.margin, 1.732 / ic.cam.size * root.get_visible_rect().size.y,
		_bottom()])


func _bottom() -> float:
	var ui := current_scene.get_node("CanvasLayer")
	var f: Control = ui.get_node("Feast")
	return (f if f.visible else current_scene.orders_panel).get_global_rect().end.y
