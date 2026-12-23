extends Node3D
# Geçiş denemesi için dışarının yerine geçen küçük harita: oyundaki gibi 13x12 hücre, ortada taverna,
# birkaç yapı ve yürüyen işçi. Gerçek haritaya ve kayda dokunmaz; içerideyken gizlenir ama çalışır.

const CharView = preload("res://Scripts/View3D/char_view.gd")
const HEX_W := 1.7320508
const SIZE := 14.3             # oyundaki yakınlık: 1080 / PPU

var ic: Node3D                 # model() ve malzemeler oradan
var cam: Camera3D
var tavern_at := Vector3.ZERO
var walkers: Array = []        # [görünüm, merkez, yarıçap, açı, hız]
var clock := 0.0
var close := 0.0               # 0 uzak, 1 kapının dibinde


func setup(p_ic: Node3D):
	ic = p_ic
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("6e6875")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.62, 0.86)
	env.ambient_light_energy = 0.95
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-deg_to_rad(42.0), -deg_to_rad(38.0), 0.0)
	sun.light_color = Color(1.0, 0.89, 0.72)
	sun.light_energy = 1.35
	sun.shadow_enabled = true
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
	cam.rotation.x = -asin(ic.SIN_E)
	cam.near = 1.0
	cam.far = 46.0
	cam.environment = env
	add_child(cam)
	_ground()
	for d in [["building_tavern_l2", 0, 0], ["building_mill", -3, -1], ["building_lumbermill", 2, 2], ["building_blacksmith", 3, -2], ["building_house_a", -2, 2],
			["building_house_b", -4, 1], ["building_dice_tower", 1, -3], ["prop_tree", 4, 1], ["prop_tree", 5, 0], ["prop_tree", 4, -1], ["prop_tree", -5, -2], ["prop_tree", -1, -3]]:
		var m: Node3D = ic.model(d[0])
		m.position = spot(d[1], d[2])
		add_child(m)
	for i in 6:
		var v := CharView.new()
		v.setup(ic.model(["char_farmer", "char_miner", "char_lumberjack"][i % 3]))
		add_child(v)
		walkers.append([v, spot(-3 + i, 1 - i % 3), 1.1 + 0.2 * (i % 2), i * 1.3, 0.6])
	_process(0.0)


func spot(c: int, r: int) -> Vector3:
	return Vector3((c + (0.5 if posmod(r, 2) == 1 else 0.0)) * HEX_W, 0.0, r * 1.5)


func _ground():
	var kinds := {}
	for r in range(-6, 7):
		for c in range(-7, 8):
			var k: String = ["tile_grass", "tile_grass", "tile_meadow", "tile_dirt_a", "tile_pebbles", "tile_dirt_b"][posmod(r * 5 + c * 3, 6)]
			if not kinds.has(k):
				kinds[k] = []
			kinds[k].append(Transform3D(Basis.from_scale(Vector3(1.0 / 0.985, 1.0, 1.0 / 0.985)), spot(c, r)))
	for k in kinds:
		var one: Node3D = ic.model(k)
		var mm := MultiMeshInstance3D.new()
		mm.multimesh = MultiMesh.new()
		mm.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		mm.multimesh.mesh = one.find_children("*", "MeshInstance3D", true, false)[0].mesh
		mm.multimesh.instance_count = kinds[k].size()
		for i in kinds[k].size():
			mm.multimesh.set_instance_transform(i, kinds[k][i])
		mm.material_override = ic.mat
		add_child(mm)
		one.free()


# Taverna ekranda nerede: tıklama ve üstüne gelme
func over_tavern(mouse: Vector2) -> bool:
	return mouse.distance_to(cam.unproject_position(tavern_at + Vector3(0, 0.5, 0))) < cam.unproject_position(Vector3(0.95, 0, 0)).distance_to(cam.unproject_position(Vector3.ZERO))


func _process(dt: float):
	clock += dt
	for w in walkers:
		w[3] += dt * w[4] / w[2]
		w[0].tick(w[1] + Vector3(cos(w[3]), 0, sin(w[3])) * w[2], dt, 1.0)
	# kapı modelin önünde: yaklaşırken oraya kayar
	var look := Vector3.ZERO.lerp(tavern_at + Vector3(0, 0.25, 0.6), close)
	cam.size = lerpf(SIZE, SIZE * 0.34, close)
	cam.position = look + cam.basis.z * 24.0
