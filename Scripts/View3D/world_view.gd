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

const BUILDING_MODELS := {
	"res://Scenes/Buildings/tavern.tscn": "building_tavern",
	"res://Scenes/Buildings/Windmill.tscn": "building_mill",
}
# Modeli henüz üretilmemiş yapılar: eski resim, ayakta duran düzlem olarak (taban çizgisi px)
const OLD_SPRITES := {
	"res://Scenes/Buildings/dice_tower.tscn": 34.0,
	"res://Scenes/Buildings/Blacksmith.tscn": 74.0,
	"res://Scenes/Buildings/Lumbermill.tscn": 74.0,
}

var main: Node
var world_map: Node2D
var tile_map: TileMapLayer
var fog_layer: TileMapLayer
var cam2d: Camera2D
var cam: Camera3D
var sun: DirectionalLight3D
var env: Environment
var tavern_light: OmniLight3D
var mat_palette: StandardMaterial3D
var mat_glow: StandardMaterial3D
var mat_fog: StandardMaterial3D
var meshes := {}          # model adı -> Mesh
var grounds := {}         # "grass"/"dirt"/"fog" -> MultiMeshInstance3D
var views := {}           # 2D düğüm -> {root, kind, ...}
var flat_sprites := {}    # Sprite2D -> Sprite3D (işçi, yük, müşteri)
var ground_dirty := true
var cos_e := sqrt(1.0 - SIN_E * SIN_E)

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
	for k in ["grass", "dirt", "fog"]:
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = MultiMesh.new()
		mi.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		mi.multimesh.mesh = make_dirt_mesh() if k == "dirt" else model_mesh("tile_grass")
		if k == "fog":
			mi.material_override = mat_fog
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		grounds[k] = mi
	# 2D zemini gizle (veri olarak kalır)
	tile_map.self_modulate.a = 0.0
	fog_layer.self_modulate.a = 0.0
	tile_map.changed.connect(func(): ground_dirty = true)
	fog_layer.changed.connect(func(): ground_dirty = true)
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
	mat_palette.cull_mode = BaseMaterial3D.CULL_DISABLED   # kitteki bazı üçgenler ters yöne bakıyor
	mat_palette.roughness = 1.0
	mat_palette.metallic_specular = 0.0
	mat_glow = mat_palette.duplicate()
	mat_glow.emission_enabled = true
	mat_glow.emission_texture = tex
	mat_glow.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	mat_glow.emission = Color(1.0, 0.78, 0.45)
	mat_fog = mat_palette.duplicate()
	mat_fog.cull_mode = BaseMaterial3D.CULL_BACK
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

	tavern_light = OmniLight3D.new()
	tavern_light.light_color = Color(1.0, 0.70, 0.42)
	tavern_light.omni_range = 2.2
	tavern_light.omni_attenuation = 1.4
	add_child(tavern_light)

# ---------- modeller ----------
func model_scene(n: String) -> Node3D:
	var inst: Node3D = load(KIT + n + ".glb").instantiate()
	for mi in inst.find_children("*", "MeshInstance3D", true, false):
		for s in mi.mesh.get_surface_count():
			var m = mi.mesh.surface_get_material(s)
			var is_glow: bool = m != null and m.resource_name.begins_with("HT_Glow")
			mi.set_surface_override_material(s, mat_glow if is_glow else mat_palette)
	return inst

func model_mesh(n: String) -> Mesh:
	if not meshes.has(n):
		var inst: Node3D = load(KIT + n + ".glb").instantiate()
		var mi: MeshInstance3D = inst.find_children("*", "MeshInstance3D", true, false)[0]
		var m: Mesh = mi.mesh.duplicate()
		for s in m.get_surface_count():
			m.surface_set_material(s, mat_palette)
		meshes[n] = m
		inst.free()
	return meshes[n]

# GEÇİCİ toprak hex'i: tile_dirt 3. aşamada üretilecek. Renkler kit paletinden.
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

# ---------- eşitleme ----------
func _process(_delta):
	sync()

func sync():
	sync_camera()
	sync_nodes()
	if ground_dirty:
		ground_dirty = false
		rebuild_ground()
	sync_light()

func sync_camera():
	var h: float = get_viewport().get_visible_rect().size.y / cam2d.zoom.y
	cam.size = h / PPU
	cam.position = to3(cam2d.get_screen_center_position()) + cam.basis.z * 22.0

func kind_of(n: Node) -> String:
	if "resource_type" in n and n.is_in_group("resources"):
		return n.resource_type
	if BUILDING_MODELS.has(n.scene_file_path):
		return BUILDING_MODELS[n.scene_file_path]
	if OLD_SPRITES.has(n.scene_file_path):
		return "old"
	if "assigned_job" in n:
		return "worker"
	return ""

func sync_nodes():
	for n in views.keys():
		if not is_instance_valid(n) or n.is_queued_for_deletion():
			views[n]["root"].queue_free()
			views.erase(n)
			ground_dirty = true
	for n in flat_sprites.keys():
		if not is_instance_valid(n) or n.is_queued_for_deletion():
			flat_sprites[n].queue_free()
			flat_sprites.erase(n)
	for n in world_map.get_children():
		var k := kind_of(n)
		if k == "":
			continue
		if k == "worker":
			sync_flat(n.get_node("Sprite2D"), 26.0, n)
			sync_flat(n.get_node("CarriedItem"), 9.0, n)
			continue
		if not views.has(n):
			views[n] = make_view(n, k)
			ground_dirty = true
		update_view(n, views[n])
		if k == "building_tavern":
			for c in n.get_children():
				if c is Sprite2D and c.texture != null and c.texture.resource_path.contains("guest_"):
					sync_flat(c, 18.0, n)

func make_view(n: Node2D, k: String) -> Dictionary:
	var root := Node3D.new()
	add_child(root)
	var v := {"root": root, "kind": k, "ghost": false, "sails": null}
	var sp: Sprite2D = n.get_node("Sprite2D")
	match k:
		"wood":
			# beş ağaç; yer ve boy konumdan türetilir (her açılışta aynı)
			var rng := RandomNumberGenerator.new()
			rng.seed = int(n.position.x * 7.0 + n.position.y * 13.0)
			var a0 := rng.randf() * TAU
			for i in 5:
				var t := model_scene("prop_tree")
				var a := a0 + i * TAU / 5.0 + rng.randf_range(-0.2, 0.2)
				t.position = Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.46, 0.56)
				t.rotation.y = rng.randf() * TAU
				t.scale = Vector3.ONE * rng.randf_range(0.72, 1.0)
				t.set_meta("phase", rng.randf() * TAU)
				root.add_child(t)
		"wheat":
			root.add_child(model_scene("tile_wheat"))
			root.scale = HEX_FIT
		"stone":
			root.add_child(model_scene("tile_stone"))
			root.scale = HEX_FIT
		"old":
			var s3 := new_flat(sp)
			root.add_child(s3)
			v["flat"] = s3
			v["base"] = OLD_SPRITES[n.scene_file_path]
			if n.has_node("Ground"):
				n.get_node("Ground").visible = false
		_:
			root.add_child(model_scene(k))
			v["sails"] = root.find_child("mill_sails", true, false)
			if n.has_node("Ground"):
				n.get_node("Ground").visible = false
			if "glows" in n:
				for g in n.glows:
					g.visible = false
	sp.visible = false
	return v

func update_view(n: Node2D, v: Dictionary):
	var sp: Sprite2D = n.get_node("Sprite2D")
	var root: Node3D = v["root"]
	var pos := to3(sp.global_position)
	if not pos.is_equal_approx(root.position):
		root.position = pos
		if main.current_ghost != n:
			ground_dirty = true      # yerleşme animasyonu bitince zemin doğru hücreye otursun
	if v["kind"].begins_with("building_"):
		root.scale = Vector3(n.scale.x, n.scale.y, n.scale.x)
	if v["kind"] == "old":
		place_flat(sp, v["flat"], v["base"], root.position)
		v["flat"].modulate = sp.modulate * n.modulate * main.day_modulate.color
	elif v["kind"] in ["wood", "wheat", "stone"]:
		# tükenen kaynak küçülür, yenilenince büyür (2D ölçek ve saydamlığı izler)
		var full: Vector2 = n.base_scale
		var k: float = clampf(sp.scale.x / full.x, 0.05, 1.5) * (0.55 if sp.modulate.a < 0.9 else 1.0)
		if v["kind"] == "wood":
			var shake: float = n.crown.rotation if n.crown != null else 0.0
			var time := Time.get_ticks_msec() / 1000.0
			for t in root.get_children():
				t.rotation.z = shake + sin(time * 1.3 + t.get_meta("phase")) * 0.025
			root.scale = Vector3.ONE * k
		else:
			root.scale.y = k
	if v["sails"] != null:
		v["sails"].rotation.z = Time.get_ticks_msec() / 1000.0 * 0.9 + n.position.x
	# yerleştirme hayaleti: yarı saydam, yeşil/kırmızı
	var ghost: bool = main.current_ghost == n
	if ghost or v["ghost"]:
		if v["ghost"] != ghost:
			ground_dirty = true
		v["ghost"] = ghost
		for mi in root.find_children("*", "MeshInstance3D", true, false):
			mi.transparency = 0.35 if ghost else 0.0
			mi.material_overlay = ghost_overlay(n.modulate) if ghost else null

var _overlay: StandardMaterial3D
func ghost_overlay(c: Color) -> Material:
	if _overlay == null:
		_overlay = StandardMaterial3D.new()
		_overlay.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_overlay.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_overlay.albedo_color = Color(c.r, c.g, c.b, 0.35)
	return _overlay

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
		if v["kind"] in ["wheat", "stone"]:
			full_hex[c] = true
		else:
			grass[c] = true
	var lists := {"grass": [], "dirt": [], "fog": []}
	for c in tile_map.get_used_cells():
		if full_hex.has(c):
			continue
		lists["grass" if grass.has(c) or tile_map.get_cell_source_id(c) == 1 else "dirt"].append(c)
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
			tavern_light.position = views[n]["root"].position + Vector3(0.0, 0.45, 0.85)
	tavern_light.light_energy = lerpf(0.2, 0.9, night) * flick
