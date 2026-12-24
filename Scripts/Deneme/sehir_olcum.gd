extends SceneTree
# 0.7 öncesi ölçüm: şehir kurulunca oyun yetişir mi? (studio/seviye/sehir.md bölüm 4). Oyuna bağlı değildir.
#   source tools/ci/env.sh; gd sehir --screen 0 --resolution 1920x1080 -s res://Scripts/Deneme/sehir_olcum.gd -- [görüntü klasörü]
# Aynı koşuda sırayla: bugünkü oyun, şehir ayrı düğümlerle, şehir MultiMesh ile, artı kutu sur, sonra işçisiz.

const KAYIT := "res://tests/fixtures/save_yerlesim2.json"
const WORKERS := 75
const HOUSES := ["building_house_a", "building_house_b", "building_house_c", "building_townhouse_a", "building_townhouse_b", "building_townhouse_c"]
const GUILDS := ["building_guild_bakers", "building_guild_coopers", "building_guild_minstrels"]
const ROADS := ["prop_road_03", "prop_road_013", "prop_road_024", "prop_road_0123"]
const SEC := 3.0

var m: Node
var view: Node3D
var vp: RID


func _initialize():
	_run.call_deferred()


func _run():
	if not "ud_" in OS.get_user_data_dir():
		printerr("Yalıtılmış klasör değil, durdum: " + OS.get_user_data_dir())
		quit(1)
		return
	var a := OS.get_cmdline_user_args()
	var out: String = a[0] if a.size() > 0 else ""
	_write_save()
	vp = root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	change_scene_to_file("res://Scenes/UI/main.tscn")
	while current_scene == null or not current_scene.has_node("View3D"):
		await process_frame
	m = current_scene
	view = m.get_node("View3D")
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	for c in m.fog_layer.get_used_cells():
		m.do_unlock(c, ["wood", "wheat", "stone", ""][absi(c.x * 3 + c.y) % 4])
	m.get_node("Camera2D").zoom = Vector2(0.8, 0.8)
	await create_timer(4.0).timeout      # açılış perdesi kalksın, işçiler dağılsın
	var town := _plan()
	print("OLCUM %s, %d işçi, %d şehir parçası" % [RenderingServer.get_video_adapter_name(), m.get_tree().get_nodes_in_group("workers").size() if m.get_tree().has_group("workers") else WORKERS, town.size()])
	await _fps("bugün")
	var loose := _loose(town)
	await _fps("şehir, ayrı düğüm")
	await _shot(out, "sehir")
	loose.queue_free()
	var multi := _multi(town)
	await _fps("şehir, MultiMesh")
	var wall := _wall()
	await _fps("şehir, MultiMesh + sur")
	await _shot(out, "sehir_sur")
	for n in m.world_map.get_children():
		if "assigned_job" in n:
			n.queue_free()
	await _fps("aynısı, işçisiz")
	multi.queue_free()
	wall.queue_free()
	await _fps("bugün, işçisiz")
	quit()


func _write_save():
	var s: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(KAYIT))
	s["week_time"] = 60.0
	s["medal_offer"] = []
	s["workers"] = range(WORKERS).map(func(i): return ["wheat", "wood", "stone"][i % 3])
	s["worker_loads"] = []
	var f := FileAccess.open("user://economy_save_v1.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(s))
	f.close()


# Şehrin son hâli (sehir.md): 14 ev, 3 mahalle, pazar, kuyu, 3 meydan, 8 yol, fener, çit. [model, yer, dönüş]
func _plan() -> Array:
	var home: Vector3 = view.to3(m.get_node("WorldMap/Tavern").position + Vector2(83, 96))
	var free := []
	for c in m.tile_map.get_used_cells():
		if m.is_tile_free(m.cell_to_world(c)):
			free.append(view.cell_pos(c))
	free.sort_custom(func(p, q): return p.distance_squared_to(home) < q.distance_squared_to(home))
	var kinds := ["tile_plaza+prop_well", "tile_plaza+building_market", "tile_plaza"]
	for i in 14:
		kinds.append("tile_cobble_a+" + HOUSES[i % HOUSES.size()])
		if i % 5 == 1:
			kinds.append("tile_cobble_b+" + GUILDS[i / 5])
		if i % 7 < 4:
			kinds.append("tile_path+" + ROADS[i % 4])
	kinds.append("building_gate")
	var out := []
	for i in mini(kinds.size(), free.size()):
		for k in kinds[i].split("+"):
			out.append([k, free[i], 0.0])
		var side: float = PI / 6 + (i % 6) * PI / 3
		if i % 2 == 0:
			out.append(["prop_street_lamp", free[i] + Vector3(cos(side), 0, sin(side)) * 0.7, side])
		elif i % 5 == 0:
			out.append(["prop_fence", free[i], side])
	if free.size() < kinds.size():
		print("OLCUM yer yetmedi: %d boş hücre, %d parça" % [free.size(), kinds.size()])
	return out.filter(func(e): return view.has_model(e[0]))


func _loose(town: Array) -> Node3D:
	var box := Node3D.new()
	view.add_child(box)
	for e in town:
		var n: Node3D = view.model_scene(e[0])
		n.position = e[1]
		n.rotation.y = e[2]
		box.add_child(n)
	return box


# Modelin her ağı bir MultiMesh; pencere ışığı ayrı yüzey olarak kalır
func _multi(town: Array) -> Node3D:
	var box := Node3D.new()
	view.add_child(box)
	var by := {}
	for e in town:
		by.get_or_add(e[0], []).append(Transform3D(Basis(Vector3.UP, e[2]), e[1]))
	for k in by:
		var src: Node3D = view.model_scene(k)
		box.add_child(src)
		for mi in src.find_children("*", "MeshInstance3D", true, false):
			var mesh: Mesh = mi.mesh.duplicate()
			for s in mesh.get_surface_count():
				mesh.surface_set_material(s, mi.get_surface_override_material(s))
			var local: Transform3D = box.global_transform.affine_inverse() * mi.global_transform
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = mesh
			mm.instance_count = by[k].size()
			for i in by[k].size():
				mm.set_instance_transform(i, by[k][i] * local)
			var node := MultiMeshInstance3D.new()
			node.multimesh = mm
			box.add_child(node)
		src.free()
	return box


# Sur modeli henüz yok: 54 parça, parça başına 500 üçgenlik kutu (prop bütçesi)
func _wall() -> MultiMeshInstance3D:
	var home: Vector3 = view.to3(m.get_node("WorldMap/Tavern").position + Vector2(83, 96))
	var b := BoxMesh.new()
	b.size = Vector3(0.95, 0.45, 0.18)
	b.subdivide_width = 13
	b.subdivide_height = 5
	b.subdivide_depth = 1
	b.material = view.mat_palette
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = b
	mm.instance_count = 54
	for i in 54:
		var t := TAU * i / 54.0
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, PI / 2 - t), home + Vector3(cos(t) * 7.9, 0.22, sin(t) * 7.9)))
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	view.add_child(node)
	return node


func _fps(what: String):
	root.get_node("GameManager").week_time = 60.0
	await create_timer(0.6).timeout
	if paused:
		printerr("OLCUM oyun duraklı, ölçüm geçersiz")
	var times: Array[float] = []
	var gpu := 0.0
	var draws := 0.0
	var tris := 0.0
	var start := Time.get_ticks_usec()
	var last := start
	while last - start < SEC * 1e6:
		await process_frame
		var now := Time.get_ticks_usec()
		times.append((now - last) / 1000.0)
		last = now
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp)
		draws += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		tris += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
	var n := times.size()
	times.sort()
	print("OLCUM %-24s %4.0f kare/sn | %%1 en yavaş %.1f ms | GPU %.1f ms | %.0f bin üçgen | %.0f çizim" % [what, n / ((last - start) / 1e6), times[int(n * 0.99)], gpu / n, tris / n / 1000.0, draws / n])


func _shot(dir: String, name_: String):
	if dir == "":
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(dir + "/" + name_ + ".png")
