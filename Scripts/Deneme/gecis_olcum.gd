extends SceneTree
# Gerçek haritayla taverna içi geçiş ölçümü (0.6). Oyuna bağlı değildir; yalnız yalıtılmış kullanıcı klasöründe çalışır.
#   source tools/ci/env.sh; gd olcum --screen 1 --resolution 1920x1080 -s res://Scripts/Deneme/gecis_olcum.gd -- isit|soguk|yok [işçi] [görüntü klasörü]
# isit: iki dünya perde ardında önceden çizilir. soguk: içerisi kurulur, çizilmez. yok: içerisi hiç kurulmaz (karşılaştırma).

const CLOSE := 0.28
const OPEN := 0.34
const KAYIT := "res://tests/fixtures/save_yerlesim2.json"      # sv.6
const TURS := 10

# Kapıya yaklaşma: world_view kamerayı eşitledikten sonra üstüne yazar
class Yaklas extends Node:
	var view: Node3D
	var close := 0.0
	func _ready():
		process_priority = 200
	func _process(_dt):
		if close <= 0.0:
			return
		var door := Vector3.ZERO
		for n in view.views:
			if view.views[n]["kind"] == "building_tavern":
				door = view.views[n]["root"].position + Vector3(0, 0.25, 0.6)
		view.cam.position = view.cam.position.lerp(door + view.cam.basis.z * 22.0, close)
		view.cam.size *= lerpf(1.0, 0.34, close)

var m: Node
var view: Node3D
var ic: Node3D
var near: Yaklas
var veil: ColorRect
var hidden: Array = []
var vp: RID


func _initialize():
	_run.call_deferred()


func _run():
	if not "ud_" in OS.get_user_data_dir():
		printerr("Yalıtılmış klasör değil, durdum: " + OS.get_user_data_dir())
		quit(1)
		return
	var a := OS.get_cmdline_user_args()
	var mode: String = a[0] if a.size() > 0 else "isit"
	var workers := int(a[1]) if a.size() > 1 else 75
	var out: String = a[2] if a.size() > 2 else ""
	_write_save(workers)
	vp = root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	var t0 := Time.get_ticks_usec()
	change_scene_to_file("res://Scenes/UI/main.tscn")
	while current_scene == null or not current_scene.has_node("View3D"):
		await process_frame
	m = current_scene
	view = m.get_node("View3D")
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	_curtain_node()
	_curtain(0.0)
	var t1 := Time.get_ticks_usec()
	for c in m.fog_layer.get_used_cells():
		m.do_unlock(c, ["wood", "wheat", "stone", ""][absi(c.x * 3 + c.y) % 4])
	var t2 := Time.get_ticks_usec()
	for i in 3:
		await process_frame
	var t3 := Time.get_ticks_usec()
	var mem := _mem()
	near = Yaklas.new()
	near.view = view
	root.add_child(near)
	var built := 0.0
	var warm := 0.0
	if mode != "yok":
		var t := Time.get_ticks_usec()
		ic = preload("res://Scripts/Deneme/ic_sahne.gd").new()
		ic.visible = false
		root.add_child(ic)
		ic.build(3)
		built = _ms(t)
		if mode == "isit":
			t = Time.get_ticks_usec()
			_show(true)
			for i in 3:
				await process_frame
			_show(false)
			await process_frame
			warm = _ms(t)
	print("OLCUM %s işçi=%d kişi=%d | main %.0f ms, ilk üç kare %.0f ms, içerisi kurma %.0f ms, ön çizim %.0f ms" % [mode, workers, ic.count_people() if ic else 0, (t1 - t0) / 1000.0, (t3 - t2) / 1000.0, built, warm])
	_print_mem("dışarı", mem)
	_print_mem("içeri kurulu", _mem())
	await _tween(_curtain, 0.0, 1.0, OPEN)
	await _wait(3.0)      # işçiler dağılsın
	await _fps("dışarıda")
	await _shot(out, "1_disarida")
	if ic == null:
		quit()
		return
	for i in TURS:
		_calm()
		var g := await _pass(true)
		await _wait(0.5)
		var c := await _pass(false)
		await _wait(0.5)
		print("OLCUM geçiş %d: giriş %.3f sn, en uzun kare %.1f ms | çıkış %.3f sn, en uzun kare %.1f ms" % [i + 1, g[0], g[1], c[0], c[1]])
	_calm()
	var still := 0.0
	var last := Time.get_ticks_usec()
	var end := last + 3000000
	while last < end:
		await process_frame
		still = maxf(still, _ms(last))
		last = Time.get_ticks_usec()
	print("OLCUM geçişsiz 3 sn dışarıda en uzun kare %.1f ms" % still)
	await _pass(true)
	await _fps("içeride, dış harita gizli")
	await _shot(out, "2_iceride")
	view.set_process(false)
	await _fps("içeride, dış harita gizli, eşitleme de durmuş")
	view.set_process(true)
	# iki dünya üst üste gelmesin diye içerisi uzağa alınır; dışarının güneşi ve 2D katmanı da açık kalır
	ic.position.x = 300.0
	view.visible = true
	await _fps("içeride, dış harita kapatılmamış")
	quit()


func _write_save(workers: int):
	var s: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(KAYIT))
	s["week_time"] = 100.0
	s["medal_offer"] = []
	s["workers"] = range(workers).map(func(i): return ["wheat", "wood", "stone"][i % 3])
	s["worker_loads"] = []
	s["resources"] = {"gold": 5000, "wood": 5000, "wheat": 5000, "stone": 5000, "beer": 0}
	var f := FileAccess.open("user://economy_save_v1.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(s))
	f.close()


func _curtain_node():
	var layer := CanvasLayer.new()
	layer.layer = 50
	root.add_child(layer)
	veil = ColorRect.new()
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	veil.material = ShaderMaterial.new()
	veil.material.shader = load("res://Scripts/Deneme/perde.gdshader")
	layer.add_child(veil)


func _curtain(open: float):
	var s := root.get_visible_rect().size
	veil.visible = open < 1.0
	veil.material.set_shader_parameter("screen", s)
	veil.material.set_shader_parameter("center", s / 2.0)
	veil.material.set_shader_parameter("open", open * open)
	veil.material.set_shader_parameter("reach", s.length() * 1.1)


# main'in arayüz dışındaki bütün çizimleri (3D harita, 2D dünya, kuşlar, bulut, renk katmanı)
func _show(inside: bool):
	if inside:
		hidden = m.get_children().filter(func(c): return c.name != "CanvasLayer" and "visible" in c and c.visible)
	for c in hidden:
		c.visible = not inside
	ic.visible = inside
	ic.snap_cam = true
	(ic if inside else view).cam.make_current()


func _pass(inside: bool) -> Array:
	var start := Time.get_ticks_usec()
	var w1: float = await _tween(func(v: float):
		if inside:
			near.close = v * v
		_curtain(1.0 - v), 0.0, 1.0, CLOSE)
	_show(inside)
	var w2: float = await _tween(func(v: float):
		near.close = 0.0 if inside else 1.0 - v
		_curtain(v), 0.0, 1.0, OPEN)
	near.close = 0.0
	return [(Time.get_ticks_usec() - start) / 1e6, maxf(w1, w2)]


# Süreyi gerçek saatten sayar; döner: en uzun kare (ms)
func _tween(f: Callable, a: float, b: float, dur: float) -> float:
	var start := Time.get_ticks_usec()
	var last := start
	var worst := 0.0
	while true:
		var k := minf((last - start) / 1e6 / dur, 1.0)
		f.call(lerpf(a, b, k))
		if k >= 1.0:
			break
		await process_frame
		worst = maxf(worst, _ms(last))
		last = Time.get_ticks_usec()
	return worst


# Hafta bitip oyun durmasın, gün ışığı her ölçümde aynı olsun
func _calm():
	root.get_node("GameManager").week_time = 60.0
	if paused:
		printerr("OLCUM oyun duraklı, ölçüm geçersiz")


func _wait(sec: float):
	await create_timer(sec).timeout


func _fps(what: String):
	_calm()
	await _wait(0.5)
	var start := Time.get_ticks_usec()
	var n := 0
	var gpu := 0.0
	var draws := 0.0
	while Time.get_ticks_usec() - start < 3000000:
		await process_frame
		n += 1
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp)
		draws += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	print("OLCUM %s: %.0f kare/sn, GPU %.2f ms, %.0f çizim" % [what, n / ((Time.get_ticks_usec() - start) / 1e6), gpu / n, draws / n])


func _mem() -> Array:
	return [Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0]


func _print_mem(what: String, v: Array):
	print("OLCUM bellek, %s: ana %.0f MB, ekran kartı %.0f MB" % [what, v[0], v[1]])


func _ms(from: int) -> float:
	return (Time.get_ticks_usec() - from) / 1000.0


func _shot(dir: String, name_: String):
	if dir == "":
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(dir + "/" + name_ + ".png")
