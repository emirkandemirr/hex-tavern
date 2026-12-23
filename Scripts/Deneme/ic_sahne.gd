extends Node3D
# Taverna içinin 3D görünümü: kabuk, eşya, ışık, kişiler, kamera. Yerleştirme kuralları burada, el (fare) taverna_ici.gd'de.
# Ölçüler art-src/kit/interior.py'deki gibi yazılır: x sağa, y arkaya, z yukarı; to3() Godot'a çevirir.

const Kabuk = preload("res://Scripts/Deneme/ic_kabuk.gd")
const CharView = preload("res://Scripts/View3D/char_view.gd")
const KIT := "res://Assets/Models/"
const PALETTE := "res://hextavern_test_set/hextavern_palette.png"
const SIN_E := 110.0 * 1.7320508 / 262.0       # oyundaki kamera eğimi
const W := Kabuk.W
const LAMP := 1.0 / 32.0       # Blender ışık gücü (W) -> Godot enerjisi
const FIRE := Color(1.0, 0.77, 0.53)
const SHADE := Color("5b5166")                 # taslaktaki mor fon
# Büyük eşya: arka duvarlı hücrede izinli dönüş -> öne kayma (ic_parcalar.md)
const WALL_TURNS := {
	"masa_altigen": {0: 0.0, 1: 0.0, 2: 0.0, 3: 0.0, 4: 0.0, 5: 0.0},
	"masa_fici": {0: 0.0, 1: 0.0, 2: 0.0, 3: 0.0, 4: 0.0, 5: 0.0},
	"masa_uzun": {0: 0.0, 3: 0.0},
	"zar_masasi": {0: 0.06, 1: 0.06, 2: 0.06, 3: 0.06, 4: 0.06, 5: 0.06},
	"sahne": {0: 0.0, 1: 0.0, 2: 0.0, 3: 0.0, 4: 0.0, 5: 0.0},
	"fici_istifi": {0: 0.0, 1: 0.0, 2: 0.0, 3: 0.0, 4: 0.0, 5: 0.0},
	"yatak": {0: 0.07},
}
const TOP := {"masa_altigen": 0.305, "masa_uzun": 0.305, "masa_fici": 0.365, "zar_masasi": 0.292}
const SEAT := {"masa_altigen": 0.56, "masa_fici": 0.52, "zar_masasi": 0.66}
const ALL_MODELS: Array[String] = ["char_patron_a", "char_patron_b", "char_patron_c", "char_villager_a", "char_villager_b", "char_villager_c"]

# Bir hücreyi kaplayan büyük eşya, yanındaki tabure ve kişilerle birlikte
class Group:
	var kind := ""
	var cell := Vector2i.ZERO
	var turn := 0
	var seats := {}            # açı (derece) -> kişi; uzun masada 0,1 arka bank, 2,3 ön bank
	var stools: Array = []     # boş taburelerin açıları
	var stuff: Array = []      # masanın üstü: [ad, dx, dy]
	var rug := false
	var candle := true
	var avize := -1            # avizenin dönüşü, -1 yok
	var node: Node3D
	var lift := 0.0            # elde tutulurken kalkar
	var drop := 0.0            # yerine otururken 1 -> 0

class Walker:
	var view: Node3D
	var cell := Vector2i.ZERO  # J
	var goal := Vector2i.ZERO
	var at := Vector3.ZERO
	var wait := 0.0

var mat: StandardMaterial3D
var glow: StandardMaterial3D
var env: Environment
var cam: Camera3D
var scenes := {}
var opened: Array[Vector2i] = []
var sides: Array[Vector2i] = []
var stage := 1
var plan := {}                 # Kabuk çıktısı
var shell_nodes := {}          # parça anahtarı -> düğüm
var shell_root: Node3D
var loose: Node3D              # yeri sabit eşya
var door: Node3D               # paspas ve fenerler: giriş hücresiyle taşınır
var groups: Array[Group] = []
var corners := {}              # hücre -> dolu köşe yuvaları
var reserved := {}             # büyük eşya konmayan hücreler
var hung := {}                 # askı veya ocak gelen duvar modülleri (düz duvar olur)
var fires: Array = []          # [ışık, güç, faz]
var people: Array = []         # [gövde, kollar, faz, oturuyor mu]
var walkers: Array[Walker] = []
var clock := 0.0
var zoom := 1.0
var focus := Vector2.ZERO      # yakınken bakılan yer; x ve ekran dikeyi
var view_size := 9.0
var view_at := Vector2.ZERO
var snap_cam := true
var margin := Vector4.ZERO     # arayüzün kapladığı kenarlar: sol, üst, sağ, alt (ekran birimi)
var rooms := true              # 0.6.0'da odalar yok: arsaları görünmez, kamera onlara yer ayırmaz
var sun: DirectionalLight3D
var lamp_gain := 1.0         # akşam mumlar ve ocak güçlenir


func _ready():
	var tex := load(PALETTE)
	mat = StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.roughness = 1.0
	mat.metallic_specular = 0.0
	glow = mat.duplicate()
	glow.emission_enabled = true
	glow.emission_texture = tex
	glow.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	glow.emission = Color(1.0, 0.80, 0.50)
	glow.emission_energy_multiplier = 1.5
	_light()
	shell_root = _child(self)
	loose = _child(self)
	door = _child(self)


static func to3(x: float, y: float, z := 0.0) -> Vector3:
	return Vector3(x, z, -y)


func _child(parent: Node) -> Node3D:
	var n := Node3D.new()
	parent.add_child(n)
	return n


func _light():
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = SHADE
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.86, 0.80, 0.90)      # mor gölge, duvarlardan seken sıcaklıkla ısınmış
	env.ambient_light_energy = 0.42
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.ssao_enabled = true
	env.ssao_radius = 0.45
	env.ssao_intensity = 1.6
	env.ssao_power = 1.4
	env.ssao_light_affect = 0.25
	env.glow_enabled = true
	env.glow_intensity = 0.5
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.1
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	sun = DirectionalLight3D.new()
	sun.look_at_from_position(Vector3.ZERO, Vector3(0.354, -0.743, -0.567))
	sun.shadow_enabled = true
	sun.shadow_blur = 1.6
	sun.shadow_normal_bias = 1.5
	sun.shadow_bias = 0.06
	sun.shadow_opacity = 0.9
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 40.0
	add_child(sun)
	var floor_ := MeshInstance3D.new()       # fon: gölge düşsün
	var pm := PlaneMesh.new()
	pm.size = Vector2(80, 60)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("5f5775")
	m.roughness = 1.0
	m.metallic_specular = 0.0
	pm.material = m
	floor_.mesh = pm
	floor_.position.y = -0.44
	add_child(floor_)
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.keep_aspect = Camera3D.KEEP_HEIGHT
	cam.rotation.x = -asin(SIN_E)
	cam.near = 1.0
	cam.far = 40.0
	cam.environment = env
	add_child(cam)
	set_night(0.0)


# 0 gündüz, 1 akşam: haftanın sonuna doğru dışarının ışığı çekilir, mum ve ocak öne çıkar
func set_night(n: float):
	sun.light_color = Color(1.0, 0.93, 0.83).lerp(Color(1.0, 0.72, 0.55), n)
	sun.light_energy = lerpf(0.68, 0.26, n)
	env.ambient_light_color = Color(0.86, 0.80, 0.90).lerp(Color(0.66, 0.60, 0.88), n)
	env.ambient_light_energy = lerpf(0.42, 0.34, n)
	lamp_gain = lerpf(1.0, 1.35, n)


func model(n: String) -> Node3D:
	if not scenes.has(n):
		scenes[n] = load(KIT + n + ".glb")
	var inst: Node3D = scenes[n].instantiate()
	for mi in inst.find_children("*", "MeshInstance3D", true, false):
		for s in mi.mesh.get_surface_count():
			var m = mi.mesh.surface_get_material(s)
			mi.set_surface_override_material(s, glow if m != null and m.resource_name.begins_with("HT_Glow") else mat)
	return inst


# ---------- parçalar ----------
func put(parent: Node3D, n: String, x: float, y: float, z := 0.0, rz := 0.0, s := 1.0) -> Node3D:
	var m := model("ic_" + n)
	m.transform = Transform3D(Basis(Vector3.UP, rz).scaled(Vector3.ONE * s), to3(x, y, z))
	parent.add_child(m)
	return m


func lamp(parent: Node3D, x: float, y: float, z: float, watt: float, color := FIRE):
	var l := OmniLight3D.new()
	l.position = to3(x, y, z)
	l.light_color = color
	l.light_energy = watt * LAMP
	l.omni_range = clampf(sqrt(watt) * 1.05, 1.3, 5.5)
	l.omni_attenuation = 1.5
	l.light_specular = 0.0
	parent.add_child(l)
	fires.append([l, l.light_energy, randf() * TAU])


func person(parent: Node3D, who: String, x: float, y: float, rz := 0.0, z := 0.0, sit := false, arm_r := INF, arm_l := INF):
	var m := model("char_" + who)
	m.position = to3(x, y, z)
	m.rotation.y = rz
	parent.add_child(m)
	var arms := []
	for d in [["leg_l", -PI / 2 if sit else 0.0], ["leg_r", -PI / 2 if sit else 0.0],
			["arm_l", arm_l if arm_l != INF else (-0.75 if sit else 0.0)], ["arm_r", arm_r if arm_r != INF else (-0.75 if sit else 0.0)]]:
		var n := m.find_child(d[0], true, false) as Node3D
		if n != null:
			n.rotation.x = d[1]
			if d[0].begins_with("arm"):
				arms.append([n, d[1]])
	var tool := m.find_child("tool", true, false) as Node3D
	if tool != null:
		tool.visible = false   # içeride el boş
	people.append([m, arms, randf() * 20.0, sit])


# ---------- haller ----------
func clear():
	for g in groups:
		g.node.queue_free()
	groups.clear()
	for w in walkers:
		w.view.queue_free()
	walkers.clear()
	for n in shell_nodes.values():
		n.queue_free()
	shell_nodes.clear()
	for root in [loose, door]:
		for c in root.get_children():
			root.remove_child(c)
			c.queue_free()
	fires.clear()
	people.clear()
	corners.clear()
	reserved.clear()
	hung.clear()


# interior.py build_state() ile aynı üç halden 1 ve 3
func build(n: int):
	clear()
	stage = n
	opened.assign([] if n == 1 else Kabuk.GROW)
	sides.assign(Kabuk.GUEST + Kabuk.CELLAR if n == 3 else [])
	var big := n == 3
	var hx := 4 * W            # ocağın hücresi (2, 0)
	reserved = {Vector2i(0, 0): true, Vector2i(2, 0): true}
	# tezgâh
	put(loose, "tezgah", 0, 0)
	put(loose, "tezgah", 0, 0, 0, PI)
	person(loose, "guest_c", 0.42, 0.33)
	for i in [-1, 0]:
		put(loose, "raf", (i + 0.5) * W, 0.5)
		hung[Vector2i(i, 0)] = true
	put(loose, "tezgah_musluk", -0.42, 0.02, 0.37)
	put(loose, "kupa", 0.1, -0.08, 0.37)
	put(loose, "mum", 0.72, -0.04, 0.37)
	lamp(loose, 0.72, -0.1, 0.75, 4)
	for i in [3, 4]:
		hung[Vector2i(i, 0)] = true
	if not big:
		put(loose, "odun_yigini", 5 * W - 0.34, -1.45, 0, PI / 2)
		put(loose, "ocak_kucuk", hx, 0.5)
		lamp(loose, hx, -0.14, 0.42, 26)
		put(loose, "fici", -W + 0.3, -1.25)
		put(loose, "fici", -W + 0.3, -1.68)
		put(loose, "aplik", 2 * W, 0.5)
		lamp(loose, 2 * W, 0.3, 0.92, 5)
		table(Vector2i(1, 1), "masa_altigen", {180: "patron_a", 60: "patron_c"}, [300], [["kupa", -0.24, 0.06], ["kupa", 0.16, 0.18], ["tabak", 0.0, -0.2]])
		table(Vector2i(0, 2), "masa_altigen", {60: "patron_b"}, [0, 240], [["kupa", 0.1, 0.2], ["tabak", -0.18, 0.02]])
		corner("saksi", Vector2i(2, 2), 5)
		person(door, "guest_b", 0.1, 0.25, -2.5)
	else:
		_build_big(hx)
	rebuild_shell(false)
	_place_door()
	for g in groups:
		layout(g)
	snap_cam = true


func _build_big(hx: float):
	reserved[Vector2i(1, 0)] = true
	put(loose, "tezgah", 2 * W, 0, 0, PI)
	put(loose, "tezgah_gobek", 2 * W, 0)
	put(loose, "tabak", 1.2, -0.04, 0.37)
	put(loose, "kupa", 1.55, -0.08, 0.37, 2)
	corner("fici", Vector2i(1, 0), 5, 0.72)
	put(loose, "ocak_buyuk", hx, 0.5)
	corner("kazan", Vector2i(2, 0), 5, 0.62)
	lamp(loose, hx, -0.32, 0.5, 46)
	for d in [[-0.6, "kupa"], [0.55, "mum"], [0.68, "kupa"]]:
		put(loose, d[1], hx + d[0], -0.05, 0.87)
	put(loose, "altin_kupa", hx, 0.09, 0.22)
	put(loose, "aplik", 6 * W, 0.5)
	lamp(loose, 6 * W, 0.3, 0.92, 5)
	put(loose, "nisan_yedi", 6.5 * W, 0.5)
	hung[Vector2i(6, 0)] = true
	for x in [-1, 7]:
		lamp(loose, x * W + 0.1, -1.2, 1.05, 5)
	table(Vector2i(3, 0), "sahne", {}, [], [])
	table(Vector2i(0, 1), "masa_altigen", {180: "patron_a", 0: "villager_c"}, [300], [["kupa", -0.24, 0.06], ["kupa", 0.24, 0.05], ["tabak", 0.0, -0.2]])
	var dice := table(Vector2i(1, 1), "zar_masasi", {180: "patron_c", 60: "villager_a", 0: "patron_b"}, [300], [])
	dice.rug = true
	dice.candle = false
	dice.avize = 2
	table(Vector2i(2, 1), "masa_altigen", {120: "villager_b"}, [0, 300], [["kupa", -0.14, 0.18], ["tabak", 0.16, 0.0]])
	table(Vector2i(0, 2), "masa_uzun", {0: "patron_c", 1: "patron_a"}, [], [["kupa", -0.3, 0.08], ["tabak", 0.28, 0.02], ["kupa", 0.42, -0.1]])
	table(Vector2i(3, 2), "masa_altigen", {180: "villager_b", 60: "villager_c"}, [300], [["kupa", -0.22, 0.06], ["kupa", 0.12, 0.2], ["tabak", 0.08, -0.18]])
	table(Vector2i(2, 3), "masa_fici", {180: "patron_b", 0: "villager_a"}, [], [["kupa", -0.17, 0.05], ["kupa", 0.15, 0.08]])
	person(door, "patron_a", 0, 0.3, PI - 0.3)
	corner("saksi", Vector2i(0, 3), 3)
	# misafir odası
	for q in [-2, -1]:
		table(Vector2i(q, 0), "yatak", {}, [], [])
	put(loose, "komodin", -3 * W, 0.3)
	put(loose, "mum", -3 * W, 0.28, 0.275)
	lamp(loose, -3 * W, 0.02, 0.62, 13)
	var gx := Kabuk.at(Vector2i(-2, 1)).x
	put(loose, "hali", gx, -1.5)
	put(loose, "sandik", -5 * W + 0.38, -1.5)
	var s := corner("samdan", Vector2i(-2, 1), 0)
	lamp(loose, s.x, s.y - 0.15, 0.8, 5)
	person(loose, "guest_b", gx - 0.1, -1.5, 0.5)
	# kiler
	table(Vector2i(4, 0), "fici_istifi", {}, [], [])
	put(loose, "kiler_rafi", 9.5 * W, 0.5)
	put(loose, "aski_et", 10.5 * W, 0.5)
	corner("fici", Vector2i(5, 0), 0, 0.55)
	corner("cuval", Vector2i(5, 0), 5)
	put(loose, "kasa", 11 * W - 0.62, -1.5)
	put(loose, "cuval", 11 * W - 0.28, -1.35)
	corner("cuval", Vector2i(4, 1), 5)
	corner("kasa", Vector2i(4, 1), 0, 0.6, PI / 3)
	person(loose, "farmer", Kabuk.at(Vector2i(4, 1)).x - 0.2, -1.5, -0.5)
	put(loose, "aplik", 9 * W, 0.5)
	lamp(loose, 9 * W, 0.15, 0.9, 13)


# Köşe yuvasındaki küçük eşya; yanına tabure gelmesin diye yuva dolu yazılır. Döner: yeri (x, y)
func corner(n: String, c: Vector2i, k: int, far := 0.6, rz := 0.0) -> Vector2:
	var o := Kabuk.at(c)
	var a := PI / 6 + k * PI / 3
	var p := Vector2(o.x + cos(a) * far, -o.z + sin(a) * far)
	put(loose, n, p.x, p.y, 0, rz)
	if not corners.has(c):
		corners[c] = []
	corners[c].append(k)
	return p


func table(c: Vector2i, kind: String, seats: Dictionary, stools: Array, stuff: Array) -> Group:
	var g := Group.new()
	g.kind = kind
	g.cell = c
	g.seats = seats
	g.stools = stools
	g.stuff = stuff
	g.node = _child(self)
	groups.append(g)
	return g


func _place_door():
	var c := Kabuk.entrance(opened)
	door.position = Kabuk.at(c)
	if door.has_node("paspas"):
		return
	var mat_ := put(door, "paspas", 0, 0)
	mat_.name = "paspas"
	for d in [[3, 0.0], [5, PI]]:
		var a: float = PI / 6 + d[0] * PI / 3
		put(door, "direk_fener", cos(a) * 0.72, sin(a) * 0.72, 0, d[1])
		lamp(door, cos(a) * 0.72 + cos(d[1]) * 0.12, sin(a) * 0.72 - 0.15, 0.5, 3)


# ---------- kabuk ----------
# Yalnız değişen parçalar kurulur; yenileri yerden yükselir
func rebuild_shell(animate := true):
	plan = Kabuk.tavern(opened, sides, plots())
	var want := {}
	for p in plan["parts"]:
		var q: Array = p.duplicate()
		if q[0].begins_with("duvar_") and hung.has(Vector2i(floori(q[1] / 2.0), (q[2] + 2) / 6)) and q[0] != "duvar_tas":
			q[0] = "duvar"
		want["%s|%d|%d|%d" % [q[0], q[1], q[2], q[4]]] = q
	for k in shell_nodes.keys():
		if not want.has(k):
			shell_nodes[k].queue_free()
			shell_nodes.erase(k)
	for k in want:
		if shell_nodes.has(k):
			continue
		var m := model("ic_" + want[k][0])
		m.transform = Kabuk.place(want[k])
		shell_root.add_child(m)
		shell_nodes[k] = m
		if animate and want[k][0] != "arsa":
			var up := not (want[k][0] as String).begins_with("zemin")
			var home := m.position
			var tw := m.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			if up:
				m.scale.y = 0.01
				tw.tween_interval(0.12)
				tw.tween_property(m, "scale:y", 1.0, 0.32)
			else:
				m.position = home + Vector3(0, -0.5, 0)
				tw.tween_property(m, "position", home, 0.28)


# Satın alınabilir görünen hücreler: önce salon, salon bitince odalar
func plots() -> Array:
	var left := Kabuk.GROW.filter(func(c): return not c in opened)
	if not rooms:
		return left
	return left if not left.is_empty() else (Kabuk.GUEST + Kabuk.CELLAR).filter(func(c): return not c in sides)


func open_cell(c: Vector2i) -> bool:
	if not c in plots():
		return false
	(opened if c in Kabuk.GROW else sides).append(c)
	rebuild_shell()
	_place_door()
	# duvarlı hücre duvarsız olabilir: tabureler yeni duruma göre dizilir; giriş taşındıysa üstündeki masa yer değiştirmez
	for g in groups:
		layout(g)
	return true


# ---------- yerleştirme ----------
# Üst eğik kenarı duvarlı mı: [sol, sağ]
func walls_of(c: Vector2i) -> Array:
	var k := Kabuk.j(c)
	return [plan["backs"].has(Vector2i(k.x - 1, k.y)), plan["backs"].has(k)]


func group_at(c: Vector2i) -> Group:
	for g in groups:
		if g.cell == c:
			return g
	return null


func blocked(c: Vector2i) -> bool:
	return not plan["cells"].has(Kabuk.j(c)) or reserved.has(c) or c == Kabuk.entrance(opened) \
			or (c == Kabuk.GUEST_GATE and not sides.is_empty()) or (c == Kabuk.CELLAR_GATE and not sides.is_empty())


func turns_at(kind: String, c: Vector2i) -> Array:
	if true in walls_of(c):
		return WALL_TURNS[kind].keys()
	return [] if kind == "yatak" else range(6)      # yatak yalnız arka duvara


# Boşsa konur, doluysa öteki eşya bizim eski yerimize geçebiliyorsa yer değişir
func can_move(g: Group, c: Vector2i) -> bool:
	if blocked(c) or turns_at(g.kind, c).is_empty():
		return false
	var other := group_at(c)
	return other == null or other == g or not turns_at(other.kind, g.cell).is_empty()


func move(g: Group, c: Vector2i) -> bool:
	if not can_move(g, c):
		return false
	var other := group_at(c)
	if other != null and other != g:
		other.cell = g.cell
		other.turn = _fit_turn(other, other.cell, other.turn)
		other.drop = 1.0
		layout(other)
	g.cell = c
	g.turn = _fit_turn(g, c, g.turn)
	g.drop = 1.0
	layout(g)
	return true


func _fit_turn(g: Group, c: Vector2i, turn: int) -> int:
	var ok := turns_at(g.kind, c)
	for d in 6:
		if (turn + d) % 6 in ok:
			return (turn + d) % 6
	return turn


# Bir sonraki izinli dönüş; elde tutulurken "over" altındaki hücrenin kuralı geçer
func rotate_group(g: Group, step: int, over: Vector2i):
	var ok := turns_at(g.kind, over)
	for d in range(1, 7):
		var t := posmod(g.turn + d * step, 6)
		if t in ok:
			g.turn = t
			break
	layout(g)


# Hücrede kapalı tabure açıları: duvara girenler ve dolu köşe yuvasına değenler
func _closed(c: Vector2i) -> Array:
	var out := []
	if true in walls_of(c):
		out = [60, 120]
	for k in corners.get(c, []):
		out.append_array([posmod(60 * k, 360), posmod(60 * k + 60, 360)])
	return out


func layout(g: Group):
	for f in fires.duplicate():
		if g.node.is_ancestor_of(f[0]):
			fires.erase(f)
	for p in people.duplicate():
		if g.node.is_ancestor_of(p[0]):
			people.erase(p)
	for c in g.node.get_children():
		g.node.remove_child(c)
		c.queue_free()
	var n := g.node
	var rz := g.turn * PI / 3.0
	n.position = Kabuk.at(g.cell)
	if true in walls_of(g.cell):
		n.position.z += WALL_TURNS[g.kind].get(g.turn, 0.0)
	if g.rug:
		put(n, "hali", 0, 0)
	put(n, g.kind, 0, 0, 0, rz)
	if g.kind == "sahne":
		var r := _child(n)
		r.rotation.y = rz
		put(r, "davul", 0.5, 0.18, 0.135)
		person(r, "guest_a", -0.05, 0, 0.1, 0.135, false, -0.95, -1.1)
		var l := put(r, "lavta", -0.1, -0.2, 0.29)
		l.basis = Basis(Vector3.UP, 0.1) * Basis(Vector3.BACK, -0.95)
	if not TOP.has(g.kind):
		return
	var top: float = TOP[g.kind]
	if g.kind == "masa_uzun":
		var r := _child(n)
		r.rotation.y = rz
		for s in [-1, 1]:
			put(r, "bank", 0, s * 0.36)
		for k in g.seats:
			var back: bool = k < 2
			person(r, g.seats[k], [-0.24, 0.24][k % 2], 0.38 if back else -0.38, 0.0 if back else PI, 0.0, true)
	else:
		var closed := _closed(g.cell)
		var taken := []
		for a in g.seats.keys() + g.stools:
			var spot := _free_angle(a + g.turn * 60, closed + taken)
			if spot < 0:
				continue
			taken.append(spot)
			var t := deg_to_rad(spot)
			var p: Vector2 = Vector2(cos(t), sin(t)) * SEAT[g.kind]
			var barrel := g.kind == "masa_fici"
			if not barrel:
				put(n, "tabure", p.x, p.y, 0, t)
			if g.seats.has(a):
				person(n, g.seats[a], p.x, p.y, t - PI / 2, 0.0, not barrel)
	if g.candle:
		put(n, "mum", 0, 0, top)
		lamp(n, 0, 0, top + 0.28, 2.6)
	for s in g.stuff:
		var v := Vector2(s[1], s[2]).rotated(rz)
		put(n, s[0], v.x, v.y, top, s[1] * 7 + s[2] * 3 + rz)
	if g.kind == "zar_masasi":
		for d in [[-0.1, -0.14, 0.5], [0.12, -0.05, 1.2]]:
			var v := Vector2(d[0], d[1]).rotated(rz)
			put(n, "zar", v.x, v.y, 0.292, d[2] + rz, 0.15)
	if g.avize >= 0:
		put(n, "avize", 0, 0, 0, g.avize * PI / 3)
		lamp(n, 0, 0, 0.92, 20, Color(1.0, 0.81, 0.58))


func _free_angle(want: int, no: Array) -> int:
	for d in [0, 60, -60, 120, -120, 180]:
		var a := posmod(want + d, 360)
		if not a in no:
			return a
	return -1


# ---------- yürüyenler ----------
func add_walkers(count: int):
	var free := _walk_cells()
	for i in count:
		if free.is_empty():
			return
		var w := Walker.new()
		w.view = CharView.new()
		w.view.setup(model(ALL_MODELS[i % ALL_MODELS.size()]))
		add_child(w.view)
		w.cell = free[(i * 5) % free.size()]
		w.goal = w.cell
		w.at = Kabuk.at(Kabuk.cell(w.cell)) + Vector3(randf_range(-0.2, 0.2), 0, randf_range(0.1, 0.4))
		w.wait = randf() * 2.0
		walkers.append(w)


func _walk_cells() -> Array:
	return plan["cells"].keys().filter(func(k): return group_at(Kabuk.cell(k)) == null and not reserved.has(Kabuk.cell(k)))


func count_people() -> int:
	return people.size() + walkers.size()


# ---------- kamera ----------
# Bütün hücreler (arsalar dahil) sığacak görünüm: [ekran merkezi, yükseklik]
func fit(aspect: float) -> Array:
	var x0 := INF
	var x1 := -INF
	var y0 := INF
	for c in Kabuk.START + opened + sides + plots():
		var p := Kabuk.at(c)
		x0 = minf(x0, p.x - W)
		x1 = maxf(x1, p.x + W)
		y0 = minf(y0, -(p.z + 1.0) * SIN_E - 0.3)
	var y1 := 0.5 * SIN_E + 1.9 * cos(asin(SIN_E))
	if margin != Vector4.ZERO:
		return _fit_between(Rect2(x0 - 0.12, y0, x1 - x0 + 0.24, y1 + 0.12 - y0))
	var h := maxf((y1 - y0) * 1.30, (x1 - x0 + 1.0) / aspect)
	return [Vector2((x0 + x1) / 2.0, (y0 + y1) / 2.0), h]


# Salonu arayüzün arasında kalan boşluğa sığdırır ve ortasına koyar
func _fit_between(box: Rect2) -> Array:
	var rect := get_viewport().get_visible_rect().size
	var free := Rect2(margin.x, margin.y, rect.x - margin.x - margin.z, rect.y - margin.y - margin.w)
	var unit := maxf(box.size.x / free.size.x, box.size.y / free.size.y)      # bir ekran biriminin dünyadaki boyu
	var off := free.get_center() - rect / 2.0
	return [box.get_center() - Vector2(off.x, -off.y) * unit, unit * rect.y]


func _aim(dt: float):
	var rect := get_viewport().get_visible_rect().size
	var f := fit(rect.x / rect.y)
	var size: float = f[1] / zoom
	var room := Vector2(f[1] * rect.x / rect.y - size * rect.x / rect.y, f[1] - size) / 2.0
	var off := (focus - f[0] as Vector2).clamp(-room, room)
	var k := 1.0 if snap_cam else 1.0 - exp(-9.0 * dt)
	snap_cam = false
	view_size = lerpf(view_size, size, k)
	view_at = view_at.lerp(f[0] + off, k)
	cam.size = view_size
	cam.position = Vector3(view_at.x, 0, 0) + cam.basis.y * view_at.y + cam.basis.z * 20.0


# Tekerlek: farenin altındaki yer ekranda aynı kalır
func zoom_at(mouse: Vector2, factor: float):
	var rect := get_viewport().get_visible_rect().size
	var under := view_at + Vector2(mouse.x - rect.x / 2, rect.y / 2 - mouse.y) * view_size / rect.y
	var was := zoom
	zoom = clampf(zoom * factor, 1.0, 2.4)
	focus = under + (view_at - under) * was / zoom


# Fare altındaki hücre; masanın üstüne tıklamak da hücresini seçsin diye biraz yukarıdan
func cell_under(mouse: Vector2) -> Vector2i:
	var o := cam.project_ray_origin(mouse)
	var d := cam.project_ray_normal(mouse)
	var p := o + d * ((0.12 - o.y) / d.y)
	var best := Vector2i(99, 99)
	var near := 1.0
	var r := roundi(p.z / 1.5)
	for row in range(maxi(r - 1, 0), r + 2):
		var q := roundi((p.x / W - (row & 1)) / 2.0)
		var c := Vector2i(q, row)
		var dist := Vector2(p.x, p.z).distance_to(Vector2(Kabuk.at(c).x, Kabuk.at(c).z))
		if dist < near:
			near = dist
			best = c
	return best


# ---------- her kare ----------
func _process(dt: float):
	if not visible:
		return
	clock += dt
	_aim(dt)
	for f in fires:
		f[0].light_energy = f[1] * lamp_gain * (1.0 + 0.07 * sin(clock * 9.0 + f[2]) * sin(clock * 5.3 + f[2] * 2.0))
	for g in groups:
		g.drop = move_toward(g.drop, 0.0, dt * 5.0)
		g.node.position.y = g.lift + 0.16 * g.drop * g.drop
	for p in people:
		var t: float = clock + p[2]
		p[0].scale.y = 1.0 + 0.015 * sin(t * 2.2)
		if p[3]:      # oturan ara sıra kupasını kaldırır
			var sip := smoothstep(0.0, 0.12, fmod(t, 9.0) / 9.0) * (1.0 - smoothstep(0.16, 0.26, fmod(t, 9.0) / 9.0))
			var arm: Array = p[1][-1]
			arm[0].rotation.x = arm[1] - 1.0 * sip
	for w in walkers:
		_walk(w, dt)


func _walk(w: Walker, dt: float):
	w.wait -= dt
	if w.wait <= 0.0:
		var to := Kabuk.at(Kabuk.cell(w.goal)) + Vector3(0, 0, 0.25)
		w.at = w.at.move_toward(to, 0.9 * dt)
		if w.at.distance_to(to) < 0.01:
			w.cell = w.goal
			var free := _walk_cells()
			var next := [Vector2i(2, 0), Vector2i(-2, 0), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)] \
					.map(func(d): return w.cell + d).filter(func(k): return k in free)
			if not next.is_empty():
				w.goal = next.pick_random()
			w.wait = randf_range(0.0, 1.5)
	w.view.tick(w.at, dt, 1.0)
