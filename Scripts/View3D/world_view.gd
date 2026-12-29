extends Node3D
# 3D GÖRÜNÜM KATMANI
# Oyun mantığı (yürüme, tıklama, yerleştirme, kayıt) 2D WorldMap'te aynen çalışır; bu düğüm
# onu yalnızca izler ve 3D modellerle çizer. Ortografik kamera 2D kamerayla birebir eşleştiği
# için ekrandaki her piksel iki dünyada da aynı zemine denk gelir.

const KIT := "res://Assets/Models/"
const PALETTE := "res://hextavern_test_set/hextavern_palette.png"
const PPU := 131.0 / 1.7320508                 # 2D piksel / 3D birim
const SIN_E := 110.0 / (2.0 * PPU)             # hex 131x110 px -> kamera yükselişi ~46.65 derece
const HEX_FIT := Vector3(1.0 / 0.985, 1.0, 1.0 / 0.985)   # kit hex yarıçapı 0.985 -> projedeki 1.0

const FXLib = preload("res://Scripts/FX/fx.gd")
const CharView = preload("res://Scripts/View3D/char_view.gd")

const BUILDING_MODELS := {
	"res://Scenes/Buildings/tavern.tscn": "building_tavern",
	"res://Scenes/Buildings/Windmill.tscn": "building_mill",
	"res://Scenes/Buildings/Blacksmith.tscn": "building_blacksmith",
	"res://Scenes/Buildings/Lumbermill.tscn": "building_lumbermill",
	"res://Scenes/Buildings/dice_tower.tscn": "building_dice_tower",
}
# Taverna görünümleri: seviye 0-1 / 2-3 / 4-6
const TAVERN_TIERS := ["building_tavern", "building_tavern_l2", "building_tavern_l3"]
# Baca ağızları (model birimi): ilki her seviyede, ikincisi yalnız l2/l3'te
const TAVERN_CHIMNEYS := [Vector3(0.36, 1.52, -0.26), Vector3(-0.625, 1.68, -0.06)]
# Toprak hex'ler: TileSet kaynak numarası -> model
const DIRT_MODELS := {0: "tile_dirt_a", 8: "tile_dirt_b", 9: "tile_dirt_c", 10: "tile_dirt_d"}
# Boş çıkan yeni bölgelerin zemin çeşidi: hücre özeti (0-6) -> model; dosyası olmayan çim kalır
const MEADOW_MODELS := {1: "tile_meadow", 2: "tile_stumps", 3: "tile_heath", 5: "tile_pebbles", 6: "tile_mushroom"}
# tile_path burada yok: düz bir parça, uçları ancak başka patikaya bağlanınca anlamlı. Yukarıdaki özet
# komşu hücrelere hiç aynı numarayı vermez, yani patika tek başına kalıp çimde biterdi.
# Başlangıç haritasındaki çimin çeşitleri; hücreye göre sabit, komşu hücreler aynı çeşidi almaz
const LAWN_MODELS := ["tile_meadow", "tile_heath", "tile_pebbles", "tile_mushroom"]
const LAWN_SHARE := 0.35
# Sis hücresindeki kaynak izi: tür -> [model, ölçek, dik durması için Z dönüşü]
const TRACE_MODELS := {
	"wood": ["prop_tree", 0.62, 0.0],
	"wheat": ["prop_carry_wheat", 2.2, PI / 2.0],
	"stone": ["prop_carry_stone", 2.2, 0.0],
	"fish": ["prop_carry_fish", 2.4, 0.0],
	"game": ["prop_carry_game", 2.2, 0.0],
	"grape": ["prop_carry_grape", 2.3, 0.0],
}
# Yerleştirme renkleri (palet: leaf2+, roof+, cream+)
const PLACE_OK := Color("8ec355")
const PLACE_BAD := Color("bc5b43")
const PLACE_HINT := Color("fdecc5")
const WORKER_MODELS := {"wood": "char_lumberjack", "wheat": "char_farmer", "stone": "char_miner",
	"fish": "char_fisher", "game": "char_hunter", "grape": "char_vintner", "garson": "char_waiter"}
const HEX_MODELS := {"wheat": "tile_wheat", "stone": "tile_stone", "fish": "tile_lake", "game": "tile_hunt", "grape": "tile_vineyard"}      # hücrenin tamamını kaplayan kaynaklar
const STRIKE_LEAD := 0.42     # vuruş, kaynağa varmadan bu kadar saniye önce başlar
const GROW_TIME := 0.6        # taverna büyüme animasyonu
const DICE_TIME := 0.5        # zar kulesi tepkisi
const DELIVER_TIME := 0.35    # yük giren yapının esnemesi
const LOAD_COLORS := {"wood": Color("af7847"), "stone": Color("aca69d"), "wheat": Color("ffce53"),
	"fish": Color("fdecc5"), "game": Color("bc5b43"), "grape": Color("784682")}
const SPIN_SPEED := 0.9

# Modeli yoksa kullanılan eski resim, ayakta duran düzlem olarak (taban çizgisi px)
const OLD_SPRITES := {
	"res://Scenes/Buildings/dice_tower.tscn": 34.0,
	"res://Scenes/Buildings/Blacksmith.tscn": 74.0,
	"res://Scenes/Buildings/Lumbermill.tscn": 74.0,
}

var main: Node
var world_map: Node2D
var tile_map: TileMapLayer
var fog_layer: TileMapLayer
var camp_at := Vector2i.MAX
var camp_node: MeshInstance3D = null
var cam2d: Camera2D
var cam: Camera3D
var sun: DirectionalLight3D
var env: Environment
var back_mat: ShaderMaterial
var tavern_light: OmniLight3D
var feasting := false     # şölen sürüyor: taverna gündüz de ışıklı
var feast_glow := 0.0     # 0..1, yumuşak geçiş; kabul anında kısa süre 1'i aşar
var mat_palette: StandardMaterial3D
var mat_glow: StandardMaterial3D
var mat_fog: StandardMaterial3D
var mat_land: StandardMaterial3D      # zemin ve ağaçlar: mevsimle boyanan palet
var mat_built: ShaderMaterial         # yapılar ve surlar: kışın üstü karlı
var mat_rock: ShaderMaterial          # kayalar: aynısı, mevsim paletiyle
var land := preload("res://Scripts/View3D/season_palette.gd").new()
var meshes := {}          # model adı -> Mesh
var scenes := {}          # model adı -> PackedScene (dosya yoksa null)
var grounds := {}         # "grass"/"fog"/toprak kaynak no/çeşit modeli -> MultiMeshInstance3D
var lawn := {}            # hücre -> çim çeşidi (setup_lawn)
var traces := {}          # kaynak türü -> MultiMeshInstance3D (sisteki iz)
var free_cells: MultiMeshInstance3D    # yapı koyarken kurulabilir hücreler
var place_mark: MeshInstance3D         # hayaletin altındaki hücre
var mat_ghost: StandardMaterial3D
var mat_mark: StandardMaterial3D
var ghost_seen: Node = null            # vurgusu hesaplanmış hayalet
var ghost_cell := Vector2i(-999, -999)
var views := {}           # 2D düğüm -> {root, kind, ...}
var flat_sprites := {}    # Sprite2D -> Sprite3D (modeli olmayan işçi, yük, müşteri)
var chars := {}           # 2D düğüm (işçi ya da müşteri resmi) -> CharView
var ground_dirty := true
var unlocked_seen := 0    # açılan bölge sayısı; TileMapLayer.changed hücre değişiminde gelmiyor
var dt := 0.0
var clock := 0.0          # görünüm saati (sn)
var cos_e := sqrt(1.0 - SIN_E * SIN_E)
var approach := 0.0        # 0..1: tavernaya girerken kamera kapıya yaklaşır (interior_ui)

func setup(p_main: Node):
	main = p_main
	world_map = main.world_map
	tile_map = main.tile_map
	fog_layer = main.fog_layer
	cam2d = main.get_node("Camera2D")

func _ready():
	process_priority = 100   # 2D hareketlerden sonra eşitle
	setup_materials()
	setup_environment()
	# karakterler oyun sırasında belirir: ilk belirişte takılmasın diye önceden yükle
	for n in WORKER_MODELS.values() + ["char_guest_a", "char_guest_b", "char_guest_c"] + TAVERN_TIERS:
		has_model(n)
	var dirt_fallback: Mesh = null
	var kinds: Array = ["grass", "fog"] + DIRT_MODELS.keys()
	for n in MEADOW_MODELS.values() + ["tile_plain", "tile_plaza", "tile_cobble_a", "tile_cobble_b"]:
		if has_model(n):
			kinds.append(n)
	for k in kinds:
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = MultiMesh.new()
		mi.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		if k is String and k.begins_with("tile_"):
			mi.multimesh.mesh = model_mesh(k)
		elif not DIRT_MODELS.has(k):
			mi.multimesh.mesh = model_mesh("tile_grass")
		elif has_model(DIRT_MODELS[k]):
			mi.multimesh.mesh = model_mesh(DIRT_MODELS[k])
		else:
			if dirt_fallback == null:
				dirt_fallback = make_dirt_mesh()
			mi.multimesh.mesh = dirt_fallback
		if k is String and k == "fog":
			mi.material_override = mat_fog
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif k is String and k == "tile_plaza":      # açık taş güneşte ve akşam ışığında patlamasın
			var m: StandardMaterial3D = mat_land.duplicate()
			m.albedo_color = Color(0.74, 0.76, 0.82)
			mi.material_override = m
		elif k is String and k.begins_with("tile_cobble"):      # sokak taşı sıcak: üstündeki yol seçilsin
			var m: StandardMaterial3D = mat_land.duplicate()
			m.albedo_color = Color(1.0, 0.9, 0.74)
			mi.material_override = m
		elif not DIRT_MODELS.has(k) or has_model(DIRT_MODELS[k]):
			mi.material_override = mat_land
		add_child(mi)
		grounds[k] = mi
	setup_lawn()
	setup_traces()
	setup_placement()
	setup_roads()
	setup_walls()
	var back: CanvasItem = main.get_node_or_null("BackgroundLayer/TextureRect")
	if back != null and back.material == null:
		back_mat = ShaderMaterial.new()
		back_mat.shader = preload("res://Assets/Shaders/season_back.gdshader")
		back.material = back_mat
	# 2D zemini gizle (veri olarak kalır)
	tile_map.self_modulate.a = 0.0
	fog_layer.self_modulate.a = 0.0
	tile_map.visibility_layer = 0      # saydam karolar da tam ekran çiziliyordu (retina'da 2,5 ms); 0 = hiç çizilmez
	fog_layer.visibility_layer = 0
	GameManager.zar_atildi.connect(_on_dice)
	feasting = not GameManager.feast.is_empty()
	feast_glow = float(feasting)
	GameManager.feast_changed.connect(_on_feast)
	world_map.child_entered_tree.connect(_on_new_node)
	sync()

# ---------- koordinat ----------
func to3(p: Vector2) -> Vector3:
	return Vector3(p.x / PPU, 0.0, p.y / (PPU * SIN_E))

func cell_pos(c: Vector2i) -> Vector3:
	return to3(tile_map.to_global(tile_map.map_to_local(c)))

# ---------- malzeme, ışık ----------
func setup_materials():
	var tex := load(PALETTE)
	mat_palette = StandardMaterial3D.new()
	mat_palette.albedo_texture = tex
	mat_palette.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat_palette.roughness = 1.0
	mat_palette.metallic_specular = 0.0
	land.setup(tex)
	mat_land = mat_palette.duplicate()
	mat_land.albedo_texture = land.texture
	mat_built = ShaderMaterial.new()
	mat_built.shader = preload("res://Assets/Shaders/snowy.gdshader")
	mat_built.set_shader_parameter("palette", tex)
	mat_rock = mat_built.duplicate()
	mat_rock.set_shader_parameter("palette", land.texture)
	mat_rock.set_shader_parameter("low", 0.12)
	mat_rock.set_shader_parameter("bare", 0.42)
	mat_glow = mat_palette.duplicate()
	mat_glow.emission_enabled = true
	mat_glow.emission_texture = tex
	mat_glow.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	mat_glow.emission = Color(1.0, 0.78, 0.45)
	mat_fog = mat_land.duplicate()
	mat_fog.albedo_color = Color(0.72, 0.72, 0.95, 0.6)
	mat_fog.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS

func setup_environment():
	env = Environment.new()
	env.background_mode = Environment.BG_CANVAS      # arkadaki 2D manzara katmanı
	env.background_canvas_max_layer = -1
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.62, 0.86)   # mor-mavi
	env.ambient_light_energy = 0.75
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.05
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.light_angular_distance = 0.0   # sabit yumuşaklık; büyük değer çatıda kumlanma yapıyor
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH)
	sun.shadow_blur = 1.4
	sun.shadow_normal_bias = 2.5
	sun.shadow_bias = 0.18
	sun.shadow_opacity = 0.85
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 46.0
	add_child(sun)

	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.keep_aspect = Camera3D.KEEP_HEIGHT
	cam.rotation.x = -asin(SIN_E)
	cam.near = 1.0
	cam.far = 46.0
	add_child(cam)
	cam.make_current()
	get_viewport().msaa_3d = Viewport.MSAA_4X
	fit_scale()
	get_viewport().size_changed.connect(fit_scale)

	tavern_light = OmniLight3D.new()
	tavern_light.light_color = Color(1.0, 0.48, 0.20)     # çim yeşiliyle çarpılınca sarıya kaçmasın
	tavern_light.omni_range = 4.2
	tavern_light.omni_attenuation = 1.0
	add_child(tavern_light)

# 3D en çok 1440 satır çizilir: retina ve 4K ekranda kare süresini piksel sayısı belirliyor (M3, 3600x2260: 24 -> 14 ms).
# Kenarları MSAA yumuşatır, arayüz ve yazılar tam çözünürlükte kalır.
const MAX_ROWS := 1440.0

func fit_scale():
	var w := get_window()
	if w != null:
		get_viewport().scaling_3d_scale = clampf(MAX_ROWS / maxf(w.size.y, 1.0), 0.5, 1.0)

# ---------- modeller ----------
func has_model(n: String) -> bool:
	if not scenes.has(n):
		var path := KIT + n + ".glb"
		scenes[n] = load(path) if ResourceLoader.exists(path) else null
	return scenes[n] != null

func model_scene(n: String, mat: Material = null) -> Node3D:
	has_model(n)
	if mat == null:
		mat = mat_built if n.begins_with("building_") and n != "building_dice_tower" or n == "prop_well" else mat_palette
	var inst: Node3D = scenes[n].instantiate()
	for mi in inst.find_children("*", "MeshInstance3D", true, false):
		for s in mi.mesh.get_surface_count():
			var m = mi.mesh.surface_get_material(s)
			var is_glow: bool = m != null and m.resource_name.begins_with("HT_Glow")
			mi.set_surface_override_material(s, mat_glow if is_glow else mat)
	return inst

func model_mesh(n: String) -> Mesh:
	if not meshes.has(n):
		has_model(n)
		var inst: Node3D = scenes[n].instantiate()
		var mi: MeshInstance3D = inst.find_children("*", "MeshInstance3D", true, false)[0]
		var m: Mesh = mi.mesh.duplicate()
		for s in m.get_surface_count():
			m.surface_set_material(s, mat_built if n.begins_with("prop_wall") else mat_palette)
		meshes[n] = m
		inst.free()
	return meshes[n]

# Düğüm ağaçta olmasa da çalışsın diye global_transform yerine üst zinciri çarpılır
func local_xform(n: Node3D, root: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY
	var p: Node = n
	while p != null and p != root:
		if p is Node3D:
			t = p.transform * t
		p = p.get_parent()
	return t

# Modelin en tepesi (bacanın ağzı): en üstteki köşelerin ortası
func model_top(root: Node3D) -> Vector3:
	var pts := PackedVector3Array()
	var top := -INF
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var t := local_xform(mi, root)
		for v in mi.mesh.get_faces():
			pts.append(t * v)
			top = maxf(top, pts[-1].y)
	var sum := Vector3.ZERO
	var count := 0
	for v in pts:
		if v.y > top - 0.02:
			sum += v
			count += 1
	return sum / maxf(count, 1.0)

# 3D noktanın, zemindeki kökene göre ekrandaki 2D karşılığı (px)
func to2(v: Vector3) -> Vector2:
	return Vector2(v.x, v.z * SIN_E - v.y * cos_e) * PPU

# Yedek toprak hex'i: tile_dirt_* dosyaları yoksa kullanılır. Renkler kit paletinden.
func make_dirt_mesh() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ring := func(r: float, y: float) -> Array:
		var a := []
		for i in 6:
			var t := PI / 6.0 + i * PI / 3.0
			a.append(Vector3(cos(t) * r, y, sin(t) * r))
		return a
	var quad := func(a: Array, b: Array, col: Color):
		for i in 6:
			var j := (i + 1) % 6
			var n: Vector3 = (a[j] - a[i]).cross(b[i] - a[i]).normalized()
			if n.dot(a[i] + a[j] + Vector3(0, 0.6, 0)) < 0.0:
				n = -n
			for v in [a[i], a[j], b[j], a[i], b[j], b[i]]:
				st.set_color(col)
				st.set_normal(n)
				st.add_vertex(v)
	var cap := func(a: Array, col: Color):
		for i in 6:
			for v in [Vector3(0, a[0].y, 0), a[i], a[(i + 1) % 6]]:
				st.set_color(col)
				st.set_normal(Vector3.UP)
				st.add_vertex(v)
	var top: Array = ring.call(0.985, 0.0)
	var rim: Array = ring.call(0.985, -0.12)
	var low: Array = ring.call(0.93, -0.42)
	var inn: Array = ring.call(0.86, 0.0)
	var pit: Array = ring.call(0.84, -0.03)
	quad.call(top, inn, Color("7da34a"))
	quad.call(inn, pit, Color("6b4529"))
	cap.call(pit, Color("8a5f3e"))
	quad.call(top, rim, Color("7da34a"))
	quad.call(rim, low, Color("8a5f3e"))
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 1.0
	mat.metallic_specular = 0.0
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	st.set_material(mat)
	return st.commit()

# ---------- çim çeşitleri ----------
func setup_lawn():
	var kinds := LAWN_MODELS.filter(func(n): return grounds.has(n))
	if kinds.is_empty():
		return
	# yalnız başlangıç haritası: açılan bölgeler ve oyuncunun yapıları seçimi değiştirmesin
	var skip := {}
	for u in main.unlocked:
		skip[Vector2i(int(u[0]), int(u[1]))] = true
	for n in world_map.get_children():
		if n.is_in_group("resources") or n.is_in_group("base") or n.scene_file_path.ends_with("dice_tower.tscn"):
			skip[tile_map.local_to_map(tile_map.to_local(n.get_node("Sprite2D").global_position))] = true
	var cells := []
	for c in tile_map.get_used_cells():
		if tile_map.get_cell_source_id(c) == 1 and not skip.has(c):
			cells.append([hash(c), c])
	cells.sort()      # karışık ama her açılışta aynı sıra
	var want := roundi(cells.size() * LAWN_SHARE)
	var used := {}
	# önce birbirinden ayrık hücreler, oran dolmazsa komşusundan farklı çeşitle ara hücreler
	for apart in [true, false]:
		for e in cells:
			if lawn.size() >= want:
				return
			if lawn.has(e[1]):
				continue
			var near := tile_map.get_surrounding_cells(e[1]).filter(func(c): return lawn.has(c)).map(func(c): return lawn[c])
			if apart and not near.is_empty():
				continue
			var best := ""
			for kind in kinds:      # en az kullanılan uygun çeşit
				if not near.has(kind) and (best == "" or used.get(kind, 0) < used.get(best, 0)):
					best = kind
			if best != "":
				lawn[e[1]] = best
				used[best] = used.get(best, 0) + 1

# ---------- sisteki kaynak izi ----------
func setup_traces():
	var mat := mat_land.duplicate()
	mat.albedo_color = Color(0.72, 0.72, 0.95, 0.7)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
	for k in TRACE_MODELS:
		if not has_model(TRACE_MODELS[k][0]):
			continue
		var mi := new_multi(model_mesh(TRACE_MODELS[k][0]), mat)
		traces[k] = mi

func new_multi(mesh: Mesh, mat: Material) -> MultiMeshInstance3D:
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = MultiMesh.new()
	mi.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	mi.multimesh.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi

func rebuild_traces():
	if not main.has_method("cell_trace"):
		return
	var lists := {}
	for k in traces:
		lists[k] = []
	for c in fog_layer.get_used_cells():
		var t: String = main.cell_trace(c)
		if lists.has(t) and c != camp_at:
			lists[t].append(c)
	for k in traces:
		var mm: MultiMesh = traces[k].multimesh
		mm.instance_count = lists[k].size()
		var b := Basis(Vector3.BACK, TRACE_MODELS[k][2]).scaled(Vector3.ONE * TRACE_MODELS[k][1])
		for i in lists[k].size():
			mm.set_instance_transform(i, Transform3D(b, cell_pos(lists[k][i])))

# ---------- taş yol ----------
# Parça adı kolların yönleridir (0 doğu, saat yönünün tersine 60 derece): studio/tasarim/yol_parcalari.md
const ROAD_PARTS := ["x", "0", "01", "02", "03", "012", "013", "014", "024", "0123", "0124", "0134", "01234", "012345"]
var roads := {}          # parça -> MultiMeshInstance3D
var road_pick := {}      # kol kümesi (bit) -> [parça, dönüş]

func setup_roads():
	for p in ROAD_PARTS:
		var mi := new_multi(model_mesh("prop_road_" + p), mat_palette)
		roads[p] = mi
		for r in 6:
			var bits := 0
			if p != "x":
				for ch in p:
					bits |= 1 << ((int(ch) + r) % 6)
			road_pick.get_or_add(bits, [p, r])
	main.village.changed.connect(func(): ground_dirty = true)

# Yol komşu yola kol uzatır; taverna, işlik ve ev, tavernaya en yakın tek yol hücresinden kapı yolu alır
func rebuild_roads():
	var doors := {}      # yol hücresi -> kol uzattığı yapıların hücreleri
	for g in ["buildings", "base"]:
		for b in get_tree().get_nodes_in_group(g):
			if b != main.current_ghost and b.has_node("Sprite2D"):
				var at := tile_map.local_to_map(tile_map.to_local(b.get_node("Sprite2D").global_position))
				var near := tile_map.get_surrounding_cells(at).filter(func(n): return main.village.roads.has(n))
				if not near.is_empty():
					near.sort_custom(func(x, y): return main.village.linked.get(x, 99) < main.village.linked.get(y, 99))
					doors.get_or_add(near[0], []).append(at)
	var lists := {}
	for p in roads:
		lists[p] = []
	var square := plaza()
	var gate_cell = main.village.gate().get("cell")
	for c in main.village.roads:
		if square.has(c):      # döşeli meydanda ayrıca yol çizilmez
			continue
		var bits := 0
		for n in tile_map.get_surrounding_cells(c):
			if main.village.roads.has(n) or n in doors.get(c, []) or square.has(n) or (c == gate_cell and n == main.village.gate_side(c)):
				var d := cell_pos(n) - cell_pos(c)
				bits |= 1 << posmod(roundi(atan2(-d.z, d.x) / (PI / 3.0)), 6)
		var pick: Array = road_pick[bits]
		lists[pick[0]].append(Transform3D(Basis(Vector3.UP, pick[1] * PI / 3.0).scaled(HEX_FIT), cell_pos(c)))
	for p in roads:
		var mm: MultiMesh = roads[p].multimesh
		mm.instance_count = lists[p].size()
		for i in lists[p].size():
			mm.set_instance_transform(i, lists[p][i])

# ---------- surlar ----------
const WALL_PARTS := ["prop_wall", "prop_wall_torch", "prop_wall_gap", "prop_wall_broken"]
var walls := {}          # parça -> MultiMeshInstance3D
var wall_gaps := 0       # açılan geçit sayısı (ölçüm ve test)

func setup_walls():
	for p in WALL_PARTS:
		if has_model(p):
			var mi := new_multi(model_mesh(p), null)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			if p == "prop_wall_torch":      # meşale akşam parlasın
				for s in mi.multimesh.mesh.get_surface_count():
					var m = scenes[p].instantiate()
					var from: Material = m.find_children("*", "MeshInstance3D", true, false)[0].mesh.surface_get_material(s)
					if from != null and from.resource_name.begins_with("HT_Glow"):
						mi.multimesh.mesh.surface_set_material(s, mat_glow)
					m.free()
			walls[p] = mi
	GameManager.village_changed.connect(func(): ground_dirty = true)

# İşçilerin yürüdüğü düz çizgiler: her kaynaktan en yakın uygun yapıya, o türün yapısı yoksa tavernaya (worker.gd depo_sec)
func work_lines() -> Array:
	var out := []
	var home := cell_pos(main.village.home())
	for r in get_tree().get_nodes_in_group("resources"):
		var best := home
		var least := INF
		for b in get_tree().get_nodes_in_group("depot_" + r.resource_type):
			var d: float = b.global_position.distance_to(r.global_position)
			if d < least:
				least = d
				best = to3(b.get_node("Sprite2D").global_position)
		out.append([to3(r.get_node("Sprite2D").global_position), best])
	return out

# Çizgilerin ve yolların kestiği kenarlar geçit olur: sur işçinin yolunu değiştirmez. Komşu kenarda geçit varsa o yeter.
func wall_openings(edges: Array) -> Dictionary:
	var lines := work_lines()
	var out := {}
	for i in edges.size():
		if edges[i][2] == "gate":
			continue
		var a := cell_pos(edges[i][0])
		var b := cell_pos(edges[i][1])
		if main.village.roads.has(edges[i][0]) and main.village.roads.has(edges[i][1]):
			out[i] = true
			continue
		var mid := Vector2(a.x + b.x, a.z + b.z) / 2.0
		var side := Vector2(b.x - a.x, b.z - a.z).normalized().orthogonal() * 0.5
		for l in lines:
			if Geometry2D.segment_intersects_segment(mid - side, mid + side, Vector2(l[0].x, l[0].z), Vector2(l[1].x, l[1].z)) != null:
				if not out.has(i - 1):
					out[i] = true
				break
	return out

func rebuild_walls():
	var lists := {}
	for p in walls:
		lists[p] = []
	var army = GameManager.army
	var edges: Array = [] if army.walls.is_empty() or walls.is_empty() else main.village.wall_edges()
	var open := wall_openings(edges)
	wall_gaps = 0
	for i in edges.size():
		var arm: String = edges[i][2]
		if not army.walls.has(arm):
			continue
		var a := cell_pos(edges[i][0])
		var out: Vector3 = cell_pos(edges[i][1]) - a
		var kind := "prop_wall"
		if open.has(i):
			kind = "prop_wall_gap"
			wall_gaps += 1
		elif army.walls[arm] and i % 3 == 0:
			kind = "prop_wall_broken"
		elif i % 4 == 0:
			kind = "prop_wall_torch"
		lists[kind].append(Transform3D(Basis(Vector3.UP, atan2(out.x, out.z)), a + out * 0.5))
	for p in walls:
		var mm: MultiMesh = walls[p].multimesh
		mm.instance_count = lists[p].size()
		for i in lists[p].size():
			mm.set_instance_transform(i, lists[p][i])

# ---------- meydan ve fenerler ----------
var town_props := []      # kuyu ve sokak fenerleri; zemin yenilenince yeniden dizilir

# Döşeli hücreler: pazarın altı; kasabada tavernanın önündeki iki hücre de (ekilmiş ya da kapalı değilse)
func plaza() -> Dictionary:
	var out := {}
	if not grounds.has("tile_plaza"):
		return out
	for p in main.village.places:
		if p["id"] == "market" and p != main.village.moving:
			out[p["cell"]] = true
	if GameManager.stage >= 3:      # taverna taşların ortasında yeşil ada kalmasın
		out[main.village.home()] = true
	if GameManager.stage >= 2:
		for c in main.village.front():
			if fog_layer.get_cell_source_id(c) == -1:
				out[c] = true
	return out

# Şehirde evlerin, mahallelerin ve sur içinde kalan yolun altı taş döşenir
func streets() -> Dictionary:
	var out := {}
	if GameManager.stage < 3 or not grounds.has("tile_cobble_a") or not grounds.has("tile_cobble_b"):
		return out
	for p in main.village.houses + main.village.places:
		if p != main.village.moving:
			out[p["cell"]] = true
	for c in main.village.linked:
		if main.village.ring(c) <= main.village.GATE_RING:
			out[c] = true
	# taşların arasında kalan işlik ve zar kulesi çim adası olmasın
	for n in views:
		var kind: String = views[n]["kind"]
		if views[n]["ghost"] or n == main.current_ghost or not kind in ["building_mill", "building_lumbermill", "building_blacksmith", "building_dice_tower"]:
			continue
		var c := tile_map.local_to_map(tile_map.to_local(n.get_node("Sprite2D").global_position))
		if main.village.ring(c) <= main.village.GATE_RING and tile_map.get_surrounding_cells(c).filter(func(x): return out.has(x)).size() >= 2:
			out[c] = true
	return out

func rebuild_town():
	for p in town_props:
		p.queue_free()
	town_props = []
	if GameManager.stage < 2:
		return
	var front: Array = main.village.front()
	front.sort_custom(func(a, b): return cell_pos(a).x > cell_pos(b).x)
	for c in front:
		if main.is_tile_free(main.cell_to_world(c)):      # kuyu boş meydan hücresinde; oraya yapı kurulunca kalkar
			town_prop("prop_well", cell_pos(c) + Vector3(0.25, 0.0, 0.2))
			break
	for i in front.size():
		town_prop("prop_street_lamp", cell_pos(front[i]) + Vector3(0.62 if i == 0 else -0.62, 0.0, -0.42))
	for c in main.village.linked:      # yolda her üç hücrede bir, kolların arasındaki köşede
		if main.village.linked[c] % 3 == 0 and town_props.size() < 12:
			town_prop("prop_street_lamp", cell_pos(c) + Vector3(0.0, 0.0, -0.62))

func town_prop(model: String, at: Vector3):
	if has_model(model):
		var m := model_scene(model)
		m.position = at
		add_child(m)
		town_props.append(m)

# ---------- yapı yerleştirme ----------
func setup_placement():
	mat_ghost = StandardMaterial3D.new()
	mat_ghost.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
	mat_ghost.roughness = 1.0
	mat_ghost.metallic_specular = 0.0
	mat_ghost.emission_enabled = true
	mat_mark = StandardMaterial3D.new()
	mat_mark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_mark.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var hint := mat_mark.duplicate()
	hint.albedo_color = Color(PLACE_HINT, 0.3)
	free_cells = new_multi(hex_ring(0.74, 0.81), hint)
	place_mark = MeshInstance3D.new()
	place_mark.mesh = hex_ring(0.0, 0.96)
	place_mark.material_override = mat_mark
	place_mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	place_mark.visible = false
	add_child(place_mark)
	var bonus := preload("res://Scripts/UI/placement_ui.gd").new()
	bonus.name = "PlacementUI"
	bonus.setup(self)
	add_child(bonus)

# Yere yatık altıgen halka (iç yarıçap 0 = dolu)
func hex_ring(inner: float, outer: float) -> Mesh:
	var v := PackedVector3Array()
	for i in 6:
		var a := Vector3(cos(PI / 6.0 + i * PI / 3.0), 0, sin(PI / 6.0 + i * PI / 3.0))
		var b := Vector3(cos(PI / 6.0 + (i + 1) * PI / 3.0), 0, sin(PI / 6.0 + (i + 1) * PI / 3.0))
		v.append_array([a * inner, a * outer, b * outer, a * inner, b * outer, b * inner])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m

func sync_placement():
	var g = main.current_ghost
	if not is_instance_valid(g):
		g = null
	if g == null:
		if ghost_seen != null or place_mark.visible:
			ghost_seen = null
			place_mark.visible = false
			free_cells.multimesh.instance_count = 0
		return
	if not is_same(g, ghost_seen):
		ghost_seen = g
		ghost_cell = Vector2i(-999, -999)
		var cells := []
		for c in tile_map.get_used_cells():
			if main.can_place(main.cell_to_world(c)):
				cells.append(c)
		free_cells.multimesh.instance_count = cells.size()
		for i in cells.size():
			free_cells.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, cell_pos(cells[i]) + Vector3(0, 0.03, 0)))
	var cell: Vector2i = main.world_to_cell(g.position)
	if cell != ghost_cell:
		ghost_cell = cell
		var ok: bool = main.can_place(g.position)
		var col := PLACE_OK if ok else PLACE_BAD
		# dolu hücrede hayalet oradaki yapının içinde kalır: üstüne çiz
		mat_ghost.no_depth_test = not ok
		mat_mark.no_depth_test = not ok
		mat_ghost.albedo_color = Color(col, 0.85)
		mat_ghost.emission = col * 0.12
		mat_mark.albedo_color = Color(col, 0.75)
		place_mark.position = cell_pos(cell) + Vector3(0, 0.04, 0)
		place_mark.visible = true

# ---------- eşitleme ----------
func _process(delta):
	dt = delta
	clock += delta
	land.tick(GameManager.seasons.now() if GameManager.seasons.on else "spring", delta)
	mat_fog.albedo_color = Color(0.72, 0.72, 0.95, 0.6).lerp(Color(0.5, 0.52, 0.7, 0.72), land.snow)
	for m in [mat_built, mat_rock]:
		m.set_shader_parameter("snow", land.snow)
	if back_mat != null:
		back_mat.set_shader_parameter("snow", land.snow)
		back_mat.set_shader_parameter("gold", land.gold)
	sync()

func sync():
	sync_camera()
	sync_nodes()
	sync_placement()
	var at: Vector2i = GameManager.stories.camp()      # Kadir'in sisteki kampı
	if at != camp_at:
		camp_at = at
		if camp_node != null:
			camp_node.queue_free()
			camp_node = null
		if at != Vector2i.MAX and has_model("prop_camp"):
			camp_node = MeshInstance3D.new()
			camp_node.mesh = model_mesh("prop_camp")
			camp_node.scale = Vector3.ONE * 0.62
			camp_node.position = cell_pos(at)
			add_child(camp_node)
			ground_dirty = true      # izin üstüne binmesin
	if main.unlocked.size() != unlocked_seen:
		unlocked_seen = main.unlocked.size()
		ground_dirty = true
	if ground_dirty:
		ground_dirty = false
		rebuild_ground()
		rebuild_traces()
		rebuild_roads()
		rebuild_walls()
		rebuild_town()
	sync_light()

func sync_camera():
	var h: float = get_viewport().get_visible_rect().size.y / cam2d.zoom.y
	cam.size = h / PPU
	cam.position = to3(cam2d.get_screen_center_position()) + cam.basis.z * 22.0
	if approach > 0.0:
		for v in views.values():
			if v["kind"] == "building_tavern":
				cam.position = cam.position.lerp(v["root"].position + Vector3(0, 0.25, 0.6) + cam.basis.z * 22.0, approach)
		cam.size *= lerpf(1.0, 0.34, approach)

# Ekrandaki nokta tavernada mı: kendi hücresi, ya da arkasındaki hücre boşsa oraya taşan çatısı
func over_tavern(screen: Vector2) -> bool:
	var at: Vector2 = main.get_canvas_transform().affine_inverse() * screen
	var cell := tile_map.local_to_map(tile_map.to_local(at))
	for n in views:
		if views[n]["kind"] != "building_tavern":
			continue
		var foot: Vector2 = n.get_node("Sprite2D").global_position
		if cell == tile_map.local_to_map(tile_map.to_local(foot)):
			return true
		var d := at - foot
		return absf(d.x) < 0.6 * PPU and d.y < 0.0 and d.y > -1.35 * PPU * cos_e and main.is_tile_free(main.cell_to_world(cell))
	return false

func kind_of(n: Node) -> String:
	if "resource_type" in n and n.is_in_group("resources"):
		return n.resource_type
	if n.has_meta("model"):      # ev ya da yol hayaleti
		return n.get_meta("model")
	if BUILDING_MODELS.has(n.scene_file_path) and has_model(BUILDING_MODELS[n.scene_file_path]):
		return BUILDING_MODELS[n.scene_file_path]
	if OLD_SPRITES.has(n.scene_file_path):
		return "old"
	if "assigned_job" in n:
		return "worker"
	return ""

func sync_nodes():
	for i in world_map.get_child_count():
		sync_node(world_map.get_child(i))

func sync_node(n: Node):
	if views.has(n):
		update_view(n, views[n])
		if views[n]["kind"] == "building_tavern":
			sync_guests(n)
		return
	var k := kind_of(n)
	if k == "worker":
		sync_worker(n)
	elif k != "":
		views[n] = make_view(n, k)
		n.tree_exiting.connect(_forget.bind(n), CONNECT_ONE_SHOT)
		if k == "building_tavern":
			n.child_entered_tree.connect(_on_new_node)
		ground_dirty = true
		update_view(n, views[n])

# Zamanlayıcı ve tween geri çağrıları _process'ten sonra gelir: orada eklenen işçi, yapı veya misafir bir kare
# 2D resmiyle görünürdü. Ertelenen çağrı aynı karede, çizimden önce koşar; yeri ve mesleği de yazılmış olur.
func _on_new_node(n: Node):
	_sync_new.call_deferred(n)

func _sync_new(n):
	if not is_instance_valid(n) or not n.is_inside_tree() or not is_inside_tree():
		return
	dt = 0.0
	var up: Node = n.get_parent()
	if up == world_map:
		sync_node(n)
	elif views.has(up):
		sync_guests(up)

# 2D düğüm silinince 3D karşılığı da gider
func _forget(n: Node):
	if views.has(n):
		views[n]["root"].queue_free()
		views.erase(n)
		ground_dirty = true
	for d in [chars, flat_sprites]:
		if d.has(n):
			d[n].queue_free()
			d.erase(n)

# ---------- karakterler ----------
func make_char(n: Node, model: String) -> CharView:
	var c := CharView.new()
	c.setup(model_scene(model))
	if model == "char_farmer":
		c.lift = 0.65      # yaba geniş şapkaya değmesin
		c.twist = 0.0
	add_child(c)
	chars[n] = c
	if not n.tree_exiting.is_connected(_forget):      # iş değiştirenin bağı zaten var
		n.tree_exiting.connect(_forget.bind(n), CONNECT_ONE_SHOT)
	return c

func sync_worker(n: Node2D):
	var sp: Sprite2D = n.get_node("Sprite2D")
	var item: Sprite2D = n.get_node("CarriedItem")
	var c: CharView = chars.get(n)
	if c != null and WORKER_MODELS.has(n.assigned_job) and c.get_meta("job", n.assigned_job) != n.assigned_job:      # iş değişti: kılık da değişir
		c.queue_free()
		chars.erase(n)
		c = null
	if c == null:
		# mesleksiz işçi 2D'de olduğu gibi oduncu görünür
		var model: String = WORKER_MODELS.get(n.assigned_job, WORKER_MODELS["wood"])
		if not has_model(model):
			sync_flat(sp, 26.0, n)
			sync_flat(item, 9.0, n)
			return
		c = make_char(n, model)
		c.set_meta("job", n.assigned_job)
		c.struck.connect(_on_struck.bind(n))
		sp.self_modulate.a = 0.0      # visible oyun kodunca kullanılıyor, ona dokunma
	# eli boşaldı: yük, götürdüğü yapıya girdi
	if n.tasinan_miktar == 0 and c.load_kind != "" and is_instance_valid(c.load_to):
		_on_delivery(c.load_to, c.load_kind)
	c.load_kind = n.tasinan_kaynak_turu if n.tasinan_miktar > 0 else ""
	c.load_to = n.depo if c.load_kind != "" else null
	# yük: gerçekten taşınan tür, bilinmiyorsa mesleğin türü
	var kind := ""
	if item.visible:
		kind = n.tasinan_kaynak_turu if n.tasinan_kaynak_turu != "" else n.assigned_job
		if not c.has_carry(kind) and has_model("prop_carry_" + kind):
			c.add_carry(kind, model_scene("prop_carry_" + kind))
	c.show_carry(kind)
	if kind == "" or c.has_carry(kind):
		item.self_modulate.a = 0.0
		if flat_sprites.has(item):
			flat_sprites[item].visible = false
	else:
		sync_flat(item, 9.0, n)
	# hasat 2D'de tek karede olup biter: vuruşu varmadan hemen önce başlat, varışta insin
	if n.current_state == n.State.MOVING and is_instance_valid(n.target_tree) \
			and n.global_position.distance_to(n.target_position) < n.speed * STRIKE_LEAD:
		c.strike()
	c.tick(to3(sp.global_position + Vector2(0.0, 26.0)), dt, 1.0 if n.visible and sp.visible else 0.0)

func _on_struck(n: Node2D):
	var to_screen := n.get_viewport().get_canvas_transform()
	if main.get("sound") != null:
		main.sound.work(n.assigned_job, to_screen * n.get_node("Sprite2D").global_position, to_screen.get_scale().x)

func sync_guests(tavern: Node2D):
	for i in tavern.get_child_count():
		var s := tavern.get_child(i) as Sprite2D
		if s == null or s.texture == null:
			continue
		var c: CharView = chars.get(s)
		if c == null:
			if flat_sprites.has(s):
				sync_flat(s, 18.0, tavern)
				continue
			var file := s.texture.resource_path.get_file()
			if not file.begins_with("guest_"):
				continue
			var model: String = s.get_meta("model", "char_" + file.get_basename())
			if not has_model(model):
				sync_flat(s, 18.0, tavern)
				continue
			c = make_char(s, model)
			s.self_modulate.a = 0.0
		# 2D'de saydamlaşarak kaybolur, burada küçülerek
		c.tick(to3(s.global_position + Vector2(0.0, 18.0)), dt, s.modulate.a if s.visible else 0.0)

# ---------- yapılar ----------
func tavern_model() -> String:
	var tier := 0 if GameManager.tavern_level <= 1 else (1 if GameManager.tavern_level <= 3 else 2)
	while tier > 0 and not has_model(TAVERN_TIERS[tier]):
		tier -= 1      # o seviyenin modeli yoksa bir alttakini göster
	return TAVERN_TIERS[tier]

func set_model(v: Dictionary, model: String):
	var root: Node3D = v["root"]
	if v.has("model_node"):
		root.remove_child(v["model_node"])
		v["model_node"].queue_free()
	var m := model_scene(model)
	root.add_child(m)
	v["model"] = model
	v["model_node"] = m
	v["meshes"] = root.find_children("*", "MeshInstance3D", true, false)
	var spins := []
	for p in m.find_children("*", "Node3D", true, false):
		var pn := String(p.name)
		if pn.begins_with("spin_x_"):
			spins.append([p, Vector3.RIGHT, p.basis])
		elif pn.begins_with("spin_z_") or pn == "mill_sails":
			spins.append([p, Vector3.BACK, p.basis])
	v["spins"] = spins

func _on_dice(_n):
	for n in views:
		if views[n]["kind"] == "building_dice_tower":
			views[n]["dice"] = 0.0

# Şölen kabul edilince tavernanın üstünde konfeti, ışık bir an parlar
func _on_feast():
	var on: bool = not GameManager.feast.is_empty()
	if on and not feasting:
		feast_glow = 2.2
		for n in views:
			if views[n]["kind"] == "building_tavern":
				var at: Vector2 = n.get_node("Sprite2D").position
				for dx in [-55.0, 55.0]:
					FXLib.confetti(n, at + Vector2(dx, -70.0))
	feasting = on

# Tavernanın akşam dumanı; açıklığı sync_light ayarlar
func tavern_smokes(n: Node2D) -> Array:
	var out := []
	for at in TAVERN_CHIMNEYS:
		var p := FXLib.smoke(n, n.get_node("Sprite2D").position + to2(at))
		p.amount = 8
		p.modulate.a = 0.0
		p.visible = false
		out.append(p)
	return out

# Demircinin 2D dumanını modelin bacasına taşı
func align_smoke(n: Node2D, m: Node3D):
	for c in n.get_children():
		if c is CPUParticles2D:
			c.position = n.get_node("Sprite2D").position + to2(model_top(m))

func make_view(n: Node2D, k: String) -> Dictionary:
	var root := Node3D.new()
	add_child(root)
	var v := {"root": root, "kind": k, "ghost": false, "spins": [], "meshes": []}
	var sp: Sprite2D = n.get_node("Sprite2D")
	match k:
		"wood":
			# beş ağaç; yer ve boy konumdan türetilir (her açılışta aynı)
			var rng := RandomNumberGenerator.new()
			rng.seed = int(n.position.x * 7.0 + n.position.y * 13.0)
			var a0 := rng.randf() * TAU
			for i in 5:
				var t := model_scene("prop_tree", mat_land)
				var a := a0 + i * TAU / 5.0 + rng.randf_range(-0.2, 0.2)
				t.position = Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.46, 0.56)
				t.rotation.y = rng.randf() * TAU
				t.scale = Vector3.ONE * rng.randf_range(0.72, 1.0)
				t.set_meta("phase", rng.randf() * TAU)
				root.add_child(t)
		"wheat", "stone", "fish", "game", "grape":
			root.add_child(model_scene(HEX_MODELS[k], mat_rock if k == "stone" else mat_land))
			root.scale = HEX_FIT
		"old":
			var s3 := new_flat(sp)
			root.add_child(s3)
			v["flat"] = s3
			v["base"] = OLD_SPRITES[n.scene_file_path]
			if n.has_node("Ground"):
				n.get_node("Ground").visible = false
		_:
			set_model(v, tavern_model() if k == "building_tavern" else k)
			if k.begins_with("prop_road"):
				root.scale = HEX_FIT
			elif k.begins_with("building_house") or k == "building_guild_bakers":
				var p := FXLib.smoke(n, sp.position + to2(model_top(v["model_node"])))
				p.amount = 8
				p.modulate.a = 0.6
				v["smoke"] = p
			if k == "building_blacksmith":
				align_smoke(n, v["model_node"])
			elif k == "building_tavern":
				v["smokes"] = tavern_smokes(n)
			if n.has_node("Ground"):
				n.get_node("Ground").visible = false
			if "glows" in n:
				for g in n.glows:
					g.visible = false
	sp.visible = false
	if v["meshes"].is_empty():
		v["meshes"] = root.find_children("*", "MeshInstance3D", true, false)
	return v

func update_view(n: Node2D, v: Dictionary):
	var sp: Sprite2D = n.get_node("Sprite2D")
	var root: Node3D = v["root"]
	var pos := to3(sp.global_position)
	if v["kind"] == "building_gate":      # hücrenin ortasında değil, dış kenarında durur
		var c := tile_map.local_to_map(tile_map.to_local(sp.global_position))
		var out: Vector3 = cell_pos(main.village.gate_side(c)) - cell_pos(c)
		if out != Vector3.ZERO:
			pos += out * 0.5
			root.rotation.y = atan2(out.x, out.z)
	if not pos.is_equal_approx(root.position):
		root.position = pos
		if main.current_ghost != n:
			ground_dirty = true      # yerleşme animasyonu bitince zemin doğru hücreye otursun
	if v["kind"].begins_with("building_"):
		root.scale = Vector3(n.scale.x, n.scale.y, n.scale.x) * building_pulse(v)
	if v["kind"].begins_with("building_house"):
		var want: String = v["kind"].replace("house", "townhouse") if n.get_meta("tall", false) else v["kind"]
		if v["model"] != want and has_model(want):
			set_model(v, want)
			v["ghost"] = false
			v["smoke"].position = sp.position + to2(model_top(v["model_node"]))
	elif v["kind"] == "building_aqueduct_3" and main.current_ghost != n:      # süren aşamanın modeli
		var want := "building_aqueduct_%d" % n.get_meta("step", 3)
		if v["model"] != want and has_model(want):
			set_model(v, want)
			v["ghost"] = false
	elif v["kind"] == "building_tavern":      # kasabada han da büyür, meydanın en yükseği kalır
		var big := 1.12 if GameManager.stage >= 2 else 1.0
		root.scale *= big
		if v.get("big", 1.0) != big:
			v["big"] = big
			for i in v["smokes"].size():
				v["smokes"][i].position = sp.position + to2(TAVERN_CHIMNEYS[i] * big)
	if v["kind"] == "old":
		place_flat(sp, v["flat"], v["base"], root.position)
		v["flat"].modulate = sp.modulate * n.modulate * main.day_modulate.color
	elif v["kind"] == "wood" or HEX_MODELS.has(v["kind"]):
		# tükenen kaynak küçülür, yenilenince büyür (2D ölçek ve saydamlığı izler)
		var full: Vector2 = n.base_scale
		var k: float = clampf(sp.scale.x / full.x, 0.05, 1.5) * (0.55 if sp.modulate.a < 0.9 else 1.0)
		if v["kind"] == "wood":
			var shake: float = n.crown.rotation if n.crown != null else 0.0
			var time := Time.get_ticks_msec() / 1000.0
			for t in root.get_children():
				t.rotation.z = shake + sin(time * 1.3 + t.get_meta("phase")) * 0.025
			root.scale = Vector3.ONE * k
		elif v["kind"] in ["wheat", "stone"]:
			root.scale.y = k
	for s in v["spins"]:
		s[0].basis = s[2] * Basis(s[1], fmod(clock * SPIN_SPEED + n.position.x, TAU))
	# yerleştirme hayaleti: tek renk yeşil/kırmızı; rengi sync_placement ayarlar
	var ghost: bool = main.current_ghost == n
	if v["ghost"] != ghost:
		ground_dirty = true
		v["ghost"] = ghost
		for mi in v["meshes"]:
			mi.material_override = mat_ghost if ghost else null

# Teslim tepkisi: yükün girdiği yapı hafifçe esner, çatısından kaynağın renginde kırıntı saçılır
func _on_delivery(to: Node2D, kind: String):
	if not views.has(to):
		return
	views[to]["deliver"] = 0.0
	FXLib.burst(world_map, world_map.to_local(to.get_node("Sprite2D").global_position) + Vector2(0, -20), LOAD_COLORS.get(kind, PLACE_HINT), 8, 80.0, 0.2)

# Yapının anlık esnemesi: taverna yükselince büyüme, zar atılınca ezilip sıçrama
func building_pulse(v: Dictionary) -> Vector3:
	var k := Vector3.ONE
	if v["kind"] == "building_tavern":
		var want := tavern_model()
		if want != v["model"]:
			set_model(v, want)
			v["grow"] = 0.0
		if v.has("grow"):
			v["grow"] += dt / GROW_TIME
			if v["grow"] >= 1.0:
				v.erase("grow")
			else:
				var t: float = v["grow"] - 1.0
				k *= 0.7 + 0.3 * (1.0 + 2.7 * t * t * t + 1.7 * t * t)    # hafif taşıp oturur
	if v.has("dice"):
		v["dice"] += dt / DICE_TIME
		if v["dice"] >= 1.0:
			v.erase("dice")
		else:
			var y: float = -sin(v["dice"] * TAU * 1.5) * (1.0 - v["dice"]) * 0.2
			k *= Vector3(1.0 - y * 0.6, 1.0 + y, 1.0 - y * 0.6)
	if v.has("deliver"):
		v["deliver"] += dt / DELIVER_TIME
		if v["deliver"] >= 1.0:
			v.erase("deliver")
		else:
			var d: float = sin(v["deliver"] * PI) * 0.05
			k *= Vector3(1.0 + d, 1.0 - d, 1.0 + d)
	return k

# ---------- eski 2D karakterler: ayakta duran düzlem ----------
func new_flat(sp: Sprite2D) -> Sprite3D:
	var s := Sprite3D.new()
	s.texture = sp.texture
	s.pixel_size = 1.0 / PPU
	s.shaded = false
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return s

# Düzlem, taban çizgisinin zemine değdiği yerde dik durur; yükseklik kamera açısına göre uzatılır,
# böylece ekranda 2D'dekiyle aynı görünür ama derinliği doğru olur.
func place_flat(sp: Sprite2D, s: Sprite3D, base_px: float, origin := Vector3.ZERO):
	var gs := sp.global_scale.abs()
	var c := sp.global_position + sp.offset * gs
	s.position = to3(Vector2(c.x, c.y + base_px)) - origin
	s.position.y = base_px / (PPU * cos_e)
	s.scale = Vector3(gs.x, gs.y / cos_e, 1.0)
	s.flip_h = sp.flip_h

func sync_flat(sp: Sprite2D, base_px: float, owner2d: Node2D):
	if not flat_sprites.has(sp):
		var s := new_flat(sp)
		add_child(s)
		flat_sprites[sp] = s
		sp.tree_exiting.connect(_forget.bind(sp), CONNECT_ONE_SHOT)
		sp.self_modulate.a = 0.0     # visible oyun kodunca kullanılıyor, ona dokunma
	var s3: Sprite3D = flat_sprites[sp]
	s3.visible = sp.visible and owner2d.visible
	if s3.texture != sp.texture:
		s3.texture = sp.texture
	place_flat(sp, s3, base_px)
	s3.modulate = sp.modulate * main.day_modulate.color

# ---------- zemin (MultiMesh) ----------
func rebuild_ground():
	var full_hex := {}    # kendi hex'i olan kaynaklar
	var grass := {}       # altına çim gereken yapılar
	for n in views:
		var v: Dictionary = views[n]
		if v["ghost"] or main.current_ghost == n:
			continue
		var c := tile_map.local_to_map(tile_map.to_local(n.get_node("Sprite2D").global_position))
		if HEX_MODELS.has(v["kind"]):
			full_hex[c] = true
		else:
			grass[c] = true
	var plain := {}       # yol hücreleri
	var empties := {}     # boş çıkan yeni bölgeler
	for u in main.unlocked:
		if str(u[2]) == "":
			empties[Vector2i(int(u[0]), int(u[1]))] = true
	for c in main.village.roads:      # çiçek ve taşlar yoldan çıkmasın
		if grounds.has("tile_plain"):
			plain[c] = true
	var square := plaza()
	var paved := streets()
	var lists := {}
	for k in grounds:
		lists[k] = []
	for c in tile_map.get_used_cells():
		if full_hex.has(c):
			continue
		var src := tile_map.get_cell_source_id(c)
		if square.has(c):
			lists["tile_plaza"].append(c)
			continue
		if paved.has(c):
			lists["tile_cobble_a" if absi(c.x + c.y * 2) % 3 != 0 else "tile_cobble_b"].append(c)
			continue
		if plain.has(c):
			lists[8 if src != 1 and grounds.has(8) else "tile_plain"].append(c)
			continue
		if empties.has(c) and not grass.has(c):
			var kind: String = MEADOW_MODELS.get(absi(c.x * 5 + c.y * 11) % 7, "grass")
			for near in tile_map.get_surrounding_cells(c):
				if lawn.get(near, "") == kind and not empties.has(near):
					kind = "grass"
			lists[kind if grounds.has(kind) else "grass"].append(c)
		elif grass.has(c):
			lists["grass"].append(c)
		elif src == 1:
			lists[lawn.get(c, "grass")].append(c)
		else:
			lists[src if DIRT_MODELS.has(src) else 0].append(c)
	lists["fog"] = fog_layer.get_used_cells()
	for k in lists:
		var mm: MultiMesh = grounds[k].multimesh
		mm.instance_count = lists[k].size()
		for i in lists[k].size():
			var c: Vector2i = lists[k][i]
			var turn := absi(c.x * 7 + c.y * 13) % 6     # tekrar hissini kırmak için 60 derecelik dönüş
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, turn * PI / 3.0).scaled(HEX_FIT), cell_pos(c)))

# ---------- gün ışığı ----------
func sync_light():
	var p: float = GameManager.week_progress()
	var night := clampf((p - 0.5) / 0.3, 0.0, 1.0)
	var flick := 0.95 + 0.05 * sin(Time.get_ticks_msec() / 170.0) * sin(Time.get_ticks_msec() / 410.0)
	# güneş soldan öne; akşama doğru alçalır ve kızarır
	sun.rotation = Vector3(-deg_to_rad(lerpf(42.0, 26.0, night)), -deg_to_rad(lerpf(38.0, 52.0, night)), 0.0)
	sun.light_color = Color(1.0, 0.89, 0.72).lerp(Color(1.0, 0.80, 0.60), night)
	sun.light_energy = lerpf(1.35, 1.25, night)
	env.ambient_light_energy = lerpf(0.95, 0.85, night)
	mat_glow.emission_energy_multiplier = lerpf(0.7, 2.2, night) * flick
	for n in views:
		if views[n]["kind"] == "building_tavern":
			tavern_light.position = views[n]["root"].position + Vector3(0.0, 1.3, 1.5)
			var smokes: Array = views[n]["smokes"]
			for i in smokes.size():
				smokes[i].visible = night > 0.0 and (i == 0 or views[n]["model"] != TAVERN_TIERS[0])
				smokes[i].modulate.a = 0.55 * night
	feast_glow = lerpf(feast_glow, float(feasting), 1.0 - exp(-1.2 * get_process_delta_time()))
	tavern_light.light_energy = (lerpf(0.1, 1.1, night) + 0.6 * feast_glow) * flick
