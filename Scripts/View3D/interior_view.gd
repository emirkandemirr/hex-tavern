extends Node3D
# Taverna içinin 3D görünümü: kabuk, eşya, kişiler, ışık, kamera. Kural hesaplamaz: hücre ve eşyayı interior.gd'den okur,
# sync() ile farkı bulup çizer. Fare ve arayüz interior_ui.gd'de.
# Ölçüler art-src/kit/interior.py'deki gibi yazılır: x sağa, y arkaya, z yukarı; to3() Godot'a çevirir.
# Rastgelelik kendi üretecinden gelir: genel randi() aynı tohumun aynı oyunu vermesini bozardı.

const Shell = preload("res://Scripts/View3D/interior_shell.gd")
const Rules = preload("res://Scripts/Managers/interior.gd")
const Life = preload("res://Scripts/View3D/interior_life.gd")
const KIT := "res://Assets/Models/"
const PALETTE := "res://hextavern_test_set/hextavern_palette.png"
const SIN_E := 110.0 * 1.7320508 / 262.0       # oyundaki kamera eğimi
const W := Shell.W
const BACK := Shell.BACK
const HOME := 1.15             # içeri girince yakınlık; WASD ile gezilir, tekerlek 1.0'a kadar uzaklaşır
const LAMP := 1.0 / 32.0       # Blender ışık gücü (W) -> Godot enerjisi
const FIRE := Color(1.0, 0.77, 0.53)
const SHADE := Color("5b5166")                 # mor fon
const VISIT := 48.0            # gündüz bir masanın gelip gitme süresi (sn)
const NONE := Vector2i(99, 99)
const STAIR := Vector2(-0.5, -0.4)      # merdivenin geçit hücresindeki yeri
const TOP := {"masa_altigen": 0.305, "masa_uzun": 0.305, "masa_fici": 0.365, "zar_masasi": 0.292}      # masa üstünün yüksekliği
const SEAT := {"masa_altigen": 0.56, "masa_fici": 0.52, "zar_masasi": 0.66}
const BARD := "merchant"        # etekli model oturamaz, ama ayakta çalar; adı olan misafirlerden değil
const BANKS: Array[Vector2] = [Vector2(-0.24, 0.38), Vector2(0.24, -0.38), Vector2(0.24, 0.38), Vector2(-0.24, -0.38)]
const SLEEPERS: Array[String] = ["villager_a", "villager_c", "villager_b"]
const BEDTIME := 0.76          # haftanın bu anında yataklar dolmaya başlar
const CROWD: Array[String] = ["patron_a", "patron_b", "patron_c", "villager_a", "villager_b", "villager_c"]

# Bir hücreyi kaplayan eşya, tabureleri ve oturanlarıyla
class Group:
	var no := -1               # eşyanın numarası; -1 henüz konmamış
	var id := ""
	var cell := Vector2i.ZERO
	var slot := "big"          # masa; süslerde "rug", "s0"-"s5" ya da "w0", "w1"
	var turn := 0
	var node: Node3D
	var seats: Array = []      # _seats çıktısı
	var look := ""             # çizilmiş hâlin özeti: aynıysa yeniden kurulmaz
	var lift := 0.0            # elde tutulurken kalkar
	var drop := 0.0            # yerine otururken 1 -> 0

var rules: Rules
var mat: StandardMaterial3D
var glow: StandardMaterial3D
var env: Environment
var cam: Camera3D
var scenes := {}
var plan := {}                 # Shell çıktısı
var shell_nodes := {}          # parça anahtarı -> düğüm
var shell_root: Node3D
var loose: Node3D              # yeri sabit eşya
var door: Node3D               # paspas ve fenerler: giriş hücresiyle taşınır
var wood: Node3D               # odun yığını: (2,1) açılınca ocağın köşesine çekilir, büyük ocakta oraya sığmaz
var sconce: Node3D             # sabit aplik: ocak oraya gelince kalkar
var barrels: Array = []        # soldaki iki fıçı: misafir odasının kapısı açılınca kalkar
var groups: Array[Group] = []
var held: Group = null         # eldeki; sync dokunmaz
var level := 0                 # bakılan kat: Rules.FLOOR, 0 zemin
var stairs := {}               # kat -> [görünüş, düğümler]: çıkışı ve kendi sahanlığı
var stairs_look := ""          # üst katın merdiveni ya da iskelesi
var room_plots := false        # raf açık: satın alınabilecek oda hücreleri de görünür
var room_lights := {}          # açık oda -> ışıkları
var hung := {}                 # raf veya ocak gelen duvar modülleri (düz duvar olur)
var fires: Array = []          # [ışık, güç, faz]
var life := Life.new()          # oturanların hareketi
var night := 0.0
var ordering: Array = []       # siparişi süren masaların numaraları
var barkeep: Node3D            # tezgâhtaki; Rıza ile aynı model
var helper: Node3D             # Rıza misafirken tezgâha bakan
var visitors := {}             # görev adı -> {node, sitter, at}
var visiting: Array = []       # içeride duran görev misafirleri
var places_old := true         # masalar değişti: misafirlerin yeri yeniden bulunur
var seen := false              # geçen karede içerisi görünüyordu
var rng := RandomNumberGenerator.new()
var clock := 0.0
var zoom := HOME
var pan := Vector2.ZERO        # bakılan yerin ortaya uzaklığı; x ve ekran dikeyi
var view_size := 9.0
var view_at := Vector2.ZERO
var snap_cam := true
var margin := Vector4(24, 24, 24, 24)      # arayüzün kapladığı kenarlar: sol, üst, sağ, alt (ekran birimi)
var sun: DirectionalLight3D
var lamp_gain := 1.0           # akşam mumlar ve ocak güçlenir


func setup(p_rules: Rules):
	rules = p_rules
	rng.seed = 6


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
	add_child(life)
	life.rng.seed = 8
	life.route = route
	_light()
	shell_root = _child(self)
	loose = _child(self)
	door = _child(self)
	_furnish()
	sync(false)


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
	pm.size = Vector2(260, 60)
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
	night = n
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
	fires.append([l, l.light_energy, rng.randf() * TAU])


func person(parent: Node3D, who: String, x: float, y: float, rz := 0.0, z := 0.0, sit := false, arm_r := INF, arm_l := INF) -> Life.Sitter:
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
	var s := life.add(m, arms, rng.randf() * 20.0, sit, parent)
	for d in ["leg_l", "leg_r"]:
		var leg := m.find_child(d, true, false) as Node3D
		if leg != null:
			s.legs.append([leg, leg.rotation.x])
	return s


# ---------- sabit eşya ----------
func _furnish():
	put(loose, "tezgah", 0, 0)
	put(loose, "tezgah", 0, 0, 0, PI)
	barkeep = person(loose, "guest_c", 0.42, 0.33).body
	helper = person(loose, "villager_a", 0.42, 0.33).body
	helper.visible = false
	for i in [-1, 0]:
		put(loose, "raf", (i + 0.5) * W, BACK)
		hung[Vector2i(i, 0)] = true
	put(loose, "tezgah_musluk", -0.42, 0.02, 0.37)
	put(loose, "kupa", 0.1, -0.08, 0.37)
	put(loose, "mum", 0.72, -0.04, 0.37)
	lamp(loose, 0.72, -0.1, 0.75, 4)
	wood = put(loose, "odun_yigini", 0, 0)
	for y in [-1.25 * Shell.AIR, -1.25 * Shell.AIR - 0.43]:
		barrels.append(put(loose, "fici", -W + 0.3, y))
	sconce = _child(loose)
	put(sconce, "aplik", 2 * W, BACK)
	lamp(sconce, 2 * W, 0.3, 0.92, 5)
	for c in Rules.POTS:
		for k in Rules.POTS[c]:
			var o := Shell.at(c)
			var a: float = PI / 6 + k * PI / 3
			put(loose, "saksi", o.x + cos(a) * 0.6, -o.z + sin(a) * 0.6)
	put(door, "paspas", 0, 0)
	for d in [[3, 0.0], [5, PI]]:
		var a: float = PI / 6 + d[0] * PI / 3
		put(door, "direk_fener", cos(a) * 0.72, sin(a) * 0.72, 0, d[1])
		lamp(door, cos(a) * 0.72 + cos(d[1]) * 0.12, sin(a) * 0.72 - 0.15, 0.5, 3)


# ---------- veriden çizim ----------
# Veri değişince: yeni hücre yerden yükselir, taşınan ve yeni eşya yerine oturur
func sync(animate := true):
	rebuild_shell(animate)
	_light_rooms()
	_stairs()
	for b in barrels:
		b.visible = not rules.is_open(Rules.GUEST_GATE)
	door.position = Shell.at(Rules.entrance(rules.cells))
	if Vector2i(2, 1) in rules.cells:
		wood.transform = Transform3D(Basis.IDENTITY, Shell.at(rules.hearth) + to3(0.54, -0.31))
	else:
		wood.transform = Transform3D(Basis(Vector3.UP, PI / 2), to3(5 * W - 0.34, -1.45 * Shell.AIR))
	wood.visible = not (rules.big_hearth and Vector2i(2, 1) in rules.cells)
	sconce.visible = rules.hearth != Vector2i(1, 0)
	for g in groups.duplicate():
		if g != held and rules.item(g.no).is_empty():
			_drop_group(g)
	for i in rules.items + [rules.item(Rules.HEARTH_NO)]:
		var g := group_of(i["no"])
		if g == held and g != null:
			continue
		var fresh := g == null
		if fresh:
			g = _add_group(i["no"], i["id"])
		g.id = i["id"]      # ocak büyüyünce aynı yerde model değişir
		var turn := fit_turn(i["id"], i["c"], i["rot"])
		if fresh or g.cell != i["c"] or g.turn != turn or g.slot != i["slot"]:
			g.drop = 1.0 if animate else 0.0
		g.cell = i["c"]
		g.slot = i["slot"]
		g.turn = turn
	layout_all()


func layout_all():
	var used := {}
	var built := false
	for g in groups:
		var was := g.look
		layout(g, used)
		built = built or was != g.look
	places_old = true
	if built:
		life.expect(wanted, true)


func _add_group(no: int, id: String) -> Group:
	var g := Group.new()
	g.no = no
	g.id = id
	g.node = _child(self)
	groups.append(g)
	return g


func _drop_group(g: Group):
	_empty(g)
	groups.erase(g)
	g.node.queue_free()


func group_of(no: int) -> Group:
	for g in groups:
		if g.no == no and no >= 0:
			return g
	return null


func group_at(c: Vector2i, slot := "big") -> Group:
	for g in groups:
		if g.cell == c and g.slot == slot and g != held:
			return g
	return null


# Eşyanın üstünde yazının duracağı yer
func above(g: Group) -> Vector3:
	# duvarın üstünde hafta çubuğu var: duvar süsünün yazısı yerde, önünde durur
	return g.node.position + (Vector3(0, 0, 1.0) if g.id in Rules.WALL else Vector3(0, 0.95, 0))


# ---------- el ----------
# no -1: rafta seçilen, henüz konmamış eşya
func take(id: String, no: int, turn: int, at: Vector2i, slot := "big") -> Group:
	held = group_of(no)
	if held == null:
		held = _add_group(-1, id)
		held.cell = at
		held.turn = turn
		held.node.position = Shell.at(at) + slot_at(at, slot)
	held.slot = slot
	held.lift = 0.22
	layout_all()
	return held


# Eldeki bırakıldı ya da vazgeçildi; gerçek yerini sync verir
func release():
	if held == null:
		return
	var g := held
	held = null
	g.lift = 0.0
	if g.no < 0:
		_drop_group(g)


func hover_held(c: Vector2i, turn: int, slot := "big"):
	if held.cell != c or held.turn != turn or held.slot != slot:
		held.cell = c
		held.slot = slot
		held.turn = turn
		if slot.begins_with("w") or held.no == Rules.HEARTH_NO:
			rebuild_shell(false)
		layout_all()


# Duvar yuvasının modülü: rebuild_shell ve plan["backs"] ile aynı anahtar
static func module(c: Vector2i, slot: String) -> Vector2i:
	return Shell.j(c) - Vector2i(1 if slot == "w0" else 0, 0)


# Fare altındaki arka duvar yarısı: [hücre, yuva, duvardaki yer (x ortadan, y yerden)]; yoksa boş
func wall_under(mouse: Vector2) -> Array:
	var o := cam.project_ray_origin(mouse)
	var d := cam.project_ray_normal(mouse)
	var best := []
	var near := INF
	for m in plan["backs"]:
		var t: float = (Shell.ROW * m.y - BACK - o.z) / d.z
		var p := o + d * t
		var x: float = p.x - (m.x + 0.5) * W
		if t < near and absf(x) <= W / 2.0 and p.y > 0.0 and p.y < 1.65:
			near = t
			var right: bool = posmod(m.x - m.y, 2) == 0      # hücre sütunu modülün kendisi mi
			best = [Shell.cell(m if right else m + Vector2i(1, 0)), "w1" if right else "w0", Vector2(x, p.y)]
	return best


# Yuvanın hücre ortasına göre yeri. Arka duvarın yanındaki köşe biraz öne kayar.
func slot_at(c: Vector2i, slot: String) -> Vector3:
	if slot.begins_with("w"):
		return to3(W / 2.0 * (1 if slot == "w1" else -1), BACK)
	if not slot.begins_with("s"):
		return Vector3.ZERO
	var k := int(slot.substr(1))
	var a := PI / 6.0 + k * PI / 3.0
	var y := sin(a) * 0.6
	if k == 0 and walls_of(c)[1] or k == 2 and walls_of(c)[0]:
		y = 0.2
	return to3(cos(a) * 0.6, y)


# Köşe duvarın içinde kalıyor mu
func slot_walled(c: Vector2i, slot: String) -> bool:
	return slot == "s1" and true in walls_of(c)


# Fare altındaki yuva: süs köşesi, ortası için ""
func corner_under(mouse: Vector2, c: Vector2i) -> String:
	var o := cam.project_ray_origin(mouse)
	var d := cam.project_ray_normal(mouse)
	var p := o + d * ((0.12 - o.y) / d.y) - Shell.at(c)
	return "s%d" % posmod(floori(atan2(-p.z, p.x) / (PI / 3.0)), 6)


# Fare köşedeki eşyanın üstünde mi (ekranda gövdesinin ortasına yakın)
func near_slot(mouse: Vector2, c: Vector2i, slot: String) -> bool:
	var at := cam.unproject_position(Shell.at(c) + slot_at(c, slot) + Vector3(0, 0.18, 0))
	return at.distance_to(mouse) < 0.3 * get_viewport().get_visible_rect().size.y / view_size


# Uzun masa arka duvarın önünde yalnız duvara koşut durur (ic_parcalar.md)
func turns_at(id: String, c: Vector2i) -> Array:
	if id == "avize":
		var free := rules.avize_turns(c)
		return free if not free.is_empty() else [0]
	if id in Rules.WALL or id in Rules.FURNITURE or id in Rules.LODGE or id.begins_with("ocak"):
		return [0]
	return [0, 3] if id == "masa_uzun" and true in walls_of(c) else range(6)


func fit_turn(id: String, c: Vector2i, turn: int, step := 1) -> int:
	var ok := turns_at(id, c)
	for d in 6:
		var t := posmod(turn + d * step, 6)
		if t in ok:
			return t
	return turn


# ---------- kabuk ----------
# Yalnız değişen parçalar kurulur; yenileri yerden yükselir
func rebuild_shell(animate := true):
	plan = Shell.tavern(rules.cells + rules.wing, plots(), rules.rooms, rules.hearth, extra_floors())
	var flat := hung.duplicate()      # askı gelen modülde pencere, kapı ve payanda kalkar
	for i in rules.items + ([{"no": -1, "c": held.cell, "slot": held.slot}] if held != null else []):
		if (i["slot"] as String).begins_with("w") and (held == null or i["no"] != held.no or i["no"] < 0):
			flat[module(i["c"], i["slot"])] = true
	var fire := held.cell if held != null and held.no == Rules.HEARTH_NO else rules.hearth
	for s in ["w0", "w1"]:
		flat[module(fire, s)] = true
	var want := {}
	for p in plan["parts"]:
		var q: Array = p.duplicate()
		if q[0].begins_with("duvar_") and q[0] != "duvar_tas" and flat.has(Vector2i(floori(q[1] / 2.0), (q[2] + 2) / 6)):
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
		m.transform = Shell.place(want[k])
		shell_root.add_child(m)
		shell_nodes[k] = m
		if animate and want[k][0] != "arsa":
			var home := m.position
			var tw := m.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			if (want[k][0] as String).begins_with("zemin"):
				m.position = home + Vector3(0, -0.5, 0)
				tw.tween_property(m, "position", home, 0.28)
			else:
				m.scale.y = 0.01
				tw.tween_interval(0.12)
				tw.tween_property(m, "scale:y", 1.0, 0.32)


# Ek katların açık hücreleri
func extra_floors() -> Array:
	var out := []
	for n in Rules.FLOOR:
		out.append_array(rules.floor_tiles(n))
	return out


# Satın alınabilir görünen hücreler
func plots() -> Array:
	return rules.hall_plots() + (rules.room_plots() + rules.annex_plots(1) + rules.annex_plots(2) + rules.annex_plots(-1) if room_plots else [])


# Katın çıkışı (yapım sürerken iskele ya da kazı) ve kendi sahanlığı
func _stairs():
	for n in Rules.FLOOR:
		var want := "" if rules.built[n] == 0 else ("hazir" if rules.floor_ready(n) else "yapim")
		if n == 1 and want == "hazir" and rules.built[2] > 0:      # çatının merdivenine yer açılır
			want = "hazir2"
		if want == stairs.get(n, [""])[0]:
			continue
		for old in stairs.get(n, ["", []])[1]:
			fires = fires.filter(func(f): return not old.is_ancestor_of(f[0]))
			old.queue_free()
		var made: Array = []
		stairs[n] = [want, made]
		if n == 1:
			stairs_look = "" if want == "" else ("merdiven_iskele" if want == "yapim" else "merdiven")
		if want == "":
			continue
		var from := _child(self)
		made.append(from)
		from.position = Shell.at({1: Rules.GUEST_GATE, 2: Rules.LOFT_GATE, -1: Rules.CELLAR_GATE}[n])
		match n:
			1: put(from, stairs_look, STAIR.x, STAIR.y)
			2: put(from, "merdiven_iskele" if want == "yapim" else "merdiven", 0.5, 0.05)
			-1: put(from, "mahzen_kazi" if want == "yapim" else "merdiven_basi", 0.45, -0.42 if want == "hazir" else -0.3)
		if want == "yapim":
			continue
		var to := _child(self)
		made.append(to)
		to.position = Shell.at(Rules.FLOOR[n]["gate"])
		if n < 0:
			put(to, "merdiven", 0.0, 0.0)
			for x in [-3.0, 0.0, 3.0]:      # mahzenin fenerleri
				lamp(to, x, 1.3, 1.1, 8)
		else:
			put(to, "merdiven_basi", -0.38 if want == "hazir2" else 0.0, 0)
			lamp(to, 0, 0.1, 1.0, 9)
		if n == 2:
			var gable := put(to, "cati_alin", 0, Shell.ROW + BACK)
			gable.scale.x = Shell.AIR


# Oda açılınca kapısının ve içinin ışığı yanar
func _light_rooms():
	for r in [[Rules.GUEST, -W, -3 * W], [Rules.CELLAR, 7 * W, 9 * W]]:
		var on: bool = r[0].any(func(c): return c in rules.rooms)
		if on and not room_lights.has(r[1]):
			var n := _child(self)
			lamp(n, r[1] + 0.1, -1.2 * Shell.AIR, 1.05, 5)
			lamp(n, r[2], -0.35, 1.0, 12)
			room_lights[r[1]] = n
		elif not on and room_lights.has(r[1]):
			var n: Node3D = room_lights[r[1]]
			fires = fires.filter(func(f): return not n.is_ancestor_of(f[0]))
			n.queue_free()
			room_lights.erase(r[1])


# Üst eğik kenarı duvarlı mı: [sol, sağ]
func walls_of(c: Vector2i) -> Array:
	var k := Shell.j(c)
	return [plan["backs"].has(Vector2i(k.x - 1, k.y)), plan["backs"].has(k)]


# ---------- oturanlar ----------
# Hücrede kapalı tabure açıları: duvara girenler ve dolu köşe yuvasına değenler
func _closed(c: Vector2i) -> Array:
	var out := [60, 120] if true in walls_of(c) else []
	for k in rules.corners(c, held.no if held != null else -1) + ([int(held.slot.substr(1))] if held != null and held.cell == c and held.slot.begins_with("s") else []):
		out.append_array([posmod(60 * k, 360), posmod(60 * k + 60, 360)])
	return out


# O açıdaki komşu hücrede masa var mı (oturanın sırtı oraya bakar)
func _behind(c: Vector2i, angle: int) -> bool:
	var k: Vector2i = Shell.j(c) + {0: Vector2i(2, 0), 60: Vector2i(1, -1), 120: Vector2i(-1, -1), 180: Vector2i(-2, 0), 240: Vector2i(-1, 1), 300: Vector2i(1, 1)}[angle]
	return rules.has_table(Shell.cell(k))


# Kimin nereye oturacağı: masa numarasından türer, her açılışta aynı.
# Sepetli patron_b'nin sırtı masaya bakmaz ve villager_b ile yan yana gelmez; patron_c öne oturmaz (yüzü görünmez).
func _seats(g: Group, used: Dictionary) -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = absi(g.no) * 7919 + 17
	var places := []           # [açı, sırtın baktığı açılar, önde mi]; uzun masada açı yerine oturma sırası
	if g.id == "masa_uzun":
		for i in 3:
			var out_ := 90 + g.turn * 60 + (0 if BANKS[i].y > 0.0 else 180)
			places.append([i, [posmod(out_ - 30, 360), posmod(out_ + 30, 360)], sin(deg_to_rad(out_)) < -0.1])
	else:
		var closed := _closed(g.cell)
		var first := r.randi_range(0, 5) * 60 + g.turn * 60
		for d in [0, 180, 60, 240, 120, 300]:
			var a := posmod(first + d, 360)
			if not a in closed and places.size() < (2 if g.id == "masa_fici" else 3):
				places.append([a, [a], a in [240, 300]])
	var out := []
	for n in places.size():
		var p: Array = places[n]
		var who := ""
		if n < 2 or g.id == "masa_uzun":
			var from := r.randi_range(0, CROWD.size() - 1)
			var spare := ""
			for i in CROWD.size():
				var c: String = CROWD[(from + i) % CROWD.size()]
				if c == "patron_b" and (p[1].any(func(a): return _behind(g.cell, a)) or out.any(func(o): return o[1] == "villager_b")):
					continue
				if c == "villager_b" and out.any(func(o): return o[1] == "patron_b"):
					continue
				if c == "patron_c" and p[2]:
					continue
				if out.any(func(o): return o[1] == c):
					continue
				if not used.has(c):
					who = c
					break
				if spare == "":
					spare = c
			if who == "":
				who = spare
			used[who] = true
		out.append([p[0], who])
	return out


func _empty(g: Group):
	fires = fires.filter(func(f): return not g.node.is_ancestor_of(f[0]))
	life.forget(g.node)
	for c in g.node.get_children():
		g.node.remove_child(c)
		c.queue_free()


func _hearth(n: Node3D, big: bool):
	n = _child(n)      # duvara yaslanır
	n.position.z = 0.5 - BACK
	put(n, "ocak_buyuk" if big else "ocak_kucuk", 0, 0.5)
	if not big:
		lamp(n, 0, -0.14, 0.42, 26)
		return
	lamp(n, 0, -0.32, 0.5, 46)
	put(n, "kazan", 0.54, -0.31)
	for d in [[-0.6, "kupa"], [0.55, "mum"], [0.68, "kupa"]]:      # davlumbazın rafı
		put(n, d[1], d[0], -0.05, 0.87)


# Ozan akşam kapıdan gelir, çalar, gider (wanted); lavtasını taşır
func _stage(n: Node3D, rz: float):
	var r := _child(n)
	r.rotation.y = rz
	put(r, "davul", 0.5, 0.18, 0.135)
	lamp(n, 0, -0.1, 1.0, 6)
	var who := person(r, BARD, -0.05, 0, 0.1, 0.135, false, -0.95, -1.1)
	who.table = n
	who.bard = true
	put(who.body, "lavta", -0.05, -0.2, 0.155).basis = Basis(Vector3.BACK, -0.95)


# Gece misafiri: başı yastıkta, gövdesi yorganın altında
func _sleeper(n: Node3D, no: int, rz: float, off := Vector3.ZERO, wide := 0.58, cloth := "bc5b43"):
	var r := _child(n)
	r.rotation.y = rz
	var who := person(r, SLEEPERS[no % SLEEPERS.size()], 0, 0)
	who.table = n
	who.bed = true
	who.place = Transform3D(Basis(Vector3.RIGHT, -PI / 2), to3(off.x, off.y - 0.28, off.z + 0.24))
	who.body.transform = who.place
	who.quilt = MeshInstance3D.new()      # modeldeki yorgan düz: yatanın üstüne kabarığı serilir
	var m := BoxMesh.new()
	m.size = Vector3(wide, 0.16, 0.72 if off == Vector3.ZERO else 0.6)
	var c := StandardMaterial3D.new()
	c.albedo_color = Color(cloth)
	c.roughness = 1.0
	c.metallic_specular = 0.0
	m.material = c
	who.quilt.mesh = m
	who.quilt.position = to3(off.x, off.y - (0.42 if off == Vector3.ZERO else 0.45), off.z + 0.27)
	r.add_child(who.quilt)


func layout(g: Group, used := {}):
	if not g.id in Rules.SEATED:
		if g != held:
			var to := Shell.at(g.cell) + slot_at(g.cell, g.slot)
			if (g.id in Rules.FURNITURE or g.id in Rules.LODGE) and g.id != Rules.VAT and true in walls_of(g.cell):
				to.z -= BACK - 0.5      # yatak ve raf duvara yaslanır
			g.node.position = Vector3(to.x, g.node.position.y, to.z)
		var now := "%s %d" % [g.id, g.turn]
		if now != g.look:
			g.look = now
			_empty(g)
			if g.id.begins_with("ocak"):
				_hearth(g.node, g.id == "ocak_buyuk")
				return
			put(g.node, g.id, 0, -0.07 if g.id == "yatak" else 0.0, 0.012 if g.id == "hali" else 0.0, g.turn * PI / 3.0)
			if g.id == "sahne":
				_stage(g.node, g.turn * PI / 3.0)
			elif g.id == "yatak":
				_sleeper(g.node, g.no, g.turn * PI / 3.0)
			elif g.id == "oda_yatakhane":
				_sleeper(g.node, g.no, 0.0, Vector3(-0.42, 0.24, 0.49), 0.55, "8ec355")
				_sleeper(g.node, g.no + 1, 0.0, Vector3(0.42, 0.24, 0.49), 0.55, "ffc850")
			elif g.id == "oda_yolcu":
				_sleeper(g.node, g.no, 0.0, Vector3(-0.36, 0.22, 0.01), 0.57)
				lamp(g.node, 0.22, 0.1, 0.5, 4)
			elif g.id == "oda_konak":
				_sleeper(g.node, g.no, 0.0, Vector3(0, 0.22, 0.06), 0.63)
				lamp(g.node, 0, -0.3, 1.0, 7)
			elif g.id == "samdan":
				lamp(g.node, 0, 0, 0.95, 3)
			elif g.id == "aplik":
				lamp(g.node, 0, -0.2, 0.92, 5)
			elif g.id == "avize":
				lamp(g.node, 0, 0, 0.92, 20)
		return
	var seats := _seats(g, used)
	g.seats = seats
	if g != held:
		var at := Shell.at(g.cell)
		g.node.position = Vector3(at.x, g.node.position.y, at.z + (0.06 if g.id == "zar_masasi" and true in walls_of(g.cell) else 0.0))
	var look := "%s %d %s" % [g.id, g.turn, seats]
	if look == g.look:
		return
	g.look = look
	_empty(g)
	var n := g.node
	var rz := g.turn * PI / 3.0
	var top: float = TOP[g.id]
	put(n, g.id, 0, 0, 0, rz)
	if g.id == "zar_masasi":
		for d in [[-0.1, -0.09, 0.5], [0.1, 0.02, 1.2]]:
			var v := Vector2(d[0], d[1]).rotated(rz)
			put(n, "zar", v.x, v.y, top, d[2] + rz, 0.15)
	else:
		put(n, "mum", 0, 0, top)
	lamp(n, 0, 0, top + 0.28, 2.6)
	if g.id == "masa_uzun":
		var r := _child(n)
		r.rotation.y = rz
		for s in [-1, 1]:
			put(r, "bank", 0, s * 0.36)
		for s in seats:
			var b := BANKS[s[0]]
			var who := person(r, s[1], b.x, b.y, 0.0 if b.y > 0.0 else PI, 0.0, true)
			who.table = n
			life.give_mug(who, put(r, "kupa", b.x + 0.06, b.y * 0.36, top, b.x * 9))
		put(r, "tabak", -0.24, -0.08, top)
		return
	var barrel := g.id == "masa_fici"
	for s in seats:
		var t := deg_to_rad(s[0])
		var p: Vector2 = Vector2(cos(t), sin(t)) * SEAT[g.id]
		if not barrel:
			put(n, "tabure", p.x, p.y, 0, t)
		var inner := Vector2(cos(t - 0.3), sin(t - 0.3)) * (0.16 if barrel else 0.25)
		if s[1] == "":
			put(n, "tabak", inner.x, inner.y, top)
			continue
		life.give_mug(person(n, s[1], p.x, p.y, t - PI / 2, 0.0, not barrel), put(n, "kupa", inner.x, inner.y, top, t))


# Kim otursun: masadakiler gerçek müşteridir (GameManager.orders, eating)
func wanted(s: Life.Sitter) -> bool:
	if s.guest != "":
		return s.guest in visiting
	if s.bard:
		return GameManager.is_evening()
	if s.bed:      # biraz oturulduktan sonra odasına çıkar
		return GameManager.week_progress() >= BEDTIME
	for g in groups:
		if g.node == s.table:
			if g.id in Rules.TABLES:      # sipariş veren ya da yiyen masa doludur, öbürü boştur
				return g == held or g.no in ordering
			return GameManager.is_evening() or fposmod(GameManager.week_time / VISIT, 1.0) < 0.62      # zar masası
	return true


# Kapıdan tabureye: hücrelerin kenarından dolaşır, masanın ve tezgâhın içinden geçmez
func route(to: Vector3) -> PackedVector3Array:
	if to.x > 15.0 * 2.0 * W:      # üst katlar: merdivenin başından odaya
		var n := Rules.floor_of(Vector2i(roundi(to.x / (2.0 * W)), 0))
		var top: Vector2i = Rules.FLOOR[n]["gate"]
		var head := Shell.at(top) + Vector3(0, 0, 0.55)
		var up := PackedVector3Array([head])
		for c in rules.floor_tiles(n):
			if Vector2(to.x - Shell.at(c).x, to.z - Shell.at(c).z).length() < 1.0 and not Rules.touching(c, top):
				up.append(Shell.at(top).lerp(Shell.at(c), 0.5) + Vector3(0, 0, 0.35))
		up.append(Vector3(to.x, 0, to.z + 0.9))
		up.append(Vector3(to.x, 0, to.z))
		return up
	var gate := Shell.at(Rules.entrance(rules.cells))
	for c in rules.rooms:      # odanın içi: misafir kapısına kadar salondan, sonra hücreden hücreye
		if c in Rules.GUEST and Vector2(to.x - Shell.at(c).x, to.z - Shell.at(c).z).length() < 1.0:
			var gate_at := Shell.at(Rules.GUEST_GATE)
			var way := route(gate_at + Vector3(W, 0, 0))
			way.append(gate_at)
			if not Rules.touching(c, Rules.GUEST_GATE):
				way.append(Shell.at(Rules.GUEST[0] if Rules.GUEST[0] in rules.rooms else Rules.GUEST[1]) + Vector3(0, 0, 0.75 * Shell.AIR))
			way.append(Vector3(to.x + 0.5, 0, to.z + 0.1))      # yatağın yanından
			way.append(Vector3(to.x, 0, to.z))
			return way
	var out := PackedVector3Array([gate + Vector3(0, 0, 1.25 * Shell.AIR)])
	out.append_array(path(gate + Vector3(0, 0, Shell.AIR), to))
	return out


# Salonda iki yer arası: hücrelerin kenarından
func path(from: Vector3, to: Vector3) -> PackedVector3Array:
	var star := AStar3D.new()
	var ids := {}
	var spots := {}            # köşe ve kenar ortası -> [toplam merkez, kaç hücre]
	var rings := {}
	for c in Rules.START + rules.cells + rules.wing:
		var o := Shell.at(c)
		var ring := []
		for i in 12:
			var a := i * PI / 6.0
			var p := o + Vector3(cos(a), 0, -sin(a)) * (Shell.AIR if i % 2 == 1 else W)
			var key := Vector2i(roundi(p.x * 20.0), roundi(p.z * 20.0))
			var e: Array = spots.get(key, [p, Vector3.ZERO, 0, 3 if i % 2 == 1 else 2])      # köşeyi üç, kenarı iki hücre paylaşır
			spots[key] = [p, e[1] + o, e[2] + 1, e[3]]
			ring.append(key)
		rings[c] = ring
	for key in spots:
		var e: Array = spots[key]
		var inner: bool = e[2] == e[3]
		ids[key] = ids.size()
		# duvar dibindeki nokta içeri çekilir ve uzak sayılır
		star.add_point(ids[key], e[0] if inner else (e[0] as Vector3).lerp(e[1] / e[2], 0.16), 1.0 if inner else 1.6)
	for c in rings:
		var ring: Array = rings[c]
		for i in 12:
			star.connect_points(ids[ring[i]], ids[ring[(i + 1) % 12]])
		if group_at(c) == null and not c in [Rules.COUNTER, rules.hearth]:
			var mid := star.get_available_point_id()
			star.add_point(mid, Shell.at(c))
			# köşede süs varsa o köşeden değil kenar ortasından geçilir
			var bare := rules.corners(c).is_empty()
			for i in 12:
				if bare or i % 2 == 0:
					star.connect_points(mid, ids[ring[i]])
	var goal := Vector3(to.x, 0, to.z)
	var out := PackedVector3Array()
	out.append_array(star.get_point_path(star.get_closest_point(from), star.get_closest_point(goal)))
	out.append(goal)
	return out


# ---------- kamera ----------
# Bütün hücreler (arsalar dahil) arayüzün arasında kalan boşluğa sığar: [ekran merkezi, yükseklik]
func fit() -> Array:
	var x0 := INF
	var x1 := -INF
	var y0 := INF
	for c in [Rules.FLOOR[level]["gate"]] + Rules.FLOOR[level]["plots"] + Rules.FLOOR[level]["first"] if level != 0 else Rules.START + Rules.GROW + rules.wing + (rules.hall_plots() if room_plots else []) + rules.rooms + (rules.room_plots() if room_plots else []):
		var p := Shell.at(c)
		x0 = minf(x0, p.x - W)
		x1 = maxf(x1, p.x + W)
		y0 = minf(y0, -(p.z + Shell.AIR) * SIN_E - 0.3)
	var y1 := BACK * SIN_E + (2.6 if level == 2 else 1.9) * cos(asin(SIN_E))
	var box := Rect2(x0 - 0.12, y0, x1 - x0 + 0.24, y1 + 0.12 - y0)
	var rect := get_viewport().get_visible_rect().size
	var free := Rect2(margin.x, margin.y, rect.x - margin.x - margin.z, rect.y - margin.y - margin.w)
	var unit := maxf(box.size.x / free.size.x, box.size.y / free.size.y)      # bir ekran biriminin dünyadaki boyu
	var off := free.get_center() - rect / 2.0
	return [box.get_center() - Vector2(off.x, -off.y) * unit, unit * rect.y]


func _aim(dt: float):
	var rect := get_viewport().get_visible_rect().size
	var f := fit()
	var size: float = f[1] / zoom
	var room := _room(f[1])
	var off := pan.clamp(-room, room)
	var k := 1.0 if snap_cam else 1.0 - exp(-9.0 * dt)
	snap_cam = false
	view_size = lerpf(view_size, size, k)
	view_at = view_at.lerp(f[0] + off, k)
	cam.size = view_size
	cam.position = Vector3(view_at.x, 0, 0) + cam.basis.y * view_at.y + cam.basis.z * 20.0


# Ortadan ne kadar uzağa bakılabilir; en uzakta da biraz oynar
func _room(whole: float) -> Vector2:
	var rect := get_viewport().get_visible_rect().size
	return Vector2(rect.x / rect.y, 1.0) * whole * ((1.0 - 1.0 / zoom) / 2.0 + 0.06)


# WASD: dir ekran yönü (aşağı artı)
func walk(dir: Vector2, dt: float):
	var room := _room(fit()[1])
	pan = (pan + Vector2(dir.x, -dir.y) * view_size * 0.9 * dt).clamp(-room, room)


# Kata ya da içeri girince: ortaya döner
func home():
	zoom = 1.0 if level != 0 else HOME      # ek katlar küçük, bütünü sığar
	pan = Vector2.ZERO
	snap_cam = true


# Tekerlek: farenin altındaki yer ekranda aynı kalır
func zoom_at(mouse: Vector2, factor: float):
	var rect := get_viewport().get_visible_rect().size
	var under := view_at + Vector2(mouse.x - rect.x / 2, rect.y / 2 - mouse.y) * view_size / rect.y
	var was := zoom
	zoom = clampf(zoom * factor, 1.0, 2.4)
	pan = under + (view_at - under) * was / zoom - (fit()[0] as Vector2)


# Fare altındaki hücre; masanın üstüne tıklamak da hücresini seçsin diye biraz yukarıdan
func cell_under(mouse: Vector2) -> Vector2i:
	var o := cam.project_ray_origin(mouse)
	var d := cam.project_ray_normal(mouse)
	var p := o + d * ((0.12 - o.y) / d.y)
	var best := NONE
	var near := Shell.AIR
	var r := roundi(p.z / Shell.ROW)
	for row in range(maxi(r - 1, 0), r + 2):
		var q := roundi((p.x / W - (row & 1)) / 2.0)
		var c := Vector2i(q, row)
		var dist := Vector2(p.x, p.z).distance_to(Vector2(Shell.at(c).x, Shell.at(c).z))
		if dist < near:
			near = dist
			best = c
	return best


# ---------- her kare ----------
func _process(dt: float):
	if not is_visible_in_tree():
		seen = false
		return
	clock += dt
	_aim(dt)
	for f in fires:
		f[0].light_energy = f[1] * lamp_gain * (1.0 + 0.07 * sin(clock * 9.0 + f[2]) * sin(clock * 5.3 + f[2] * 2.0))
	for g in groups:
		g.drop = move_toward(g.drop, 0.0, dt * 5.0)
		g.node.position.y = g.lift + 0.16 * g.drop * g.drop
	ordering = (GameManager.orders + GameManager.eating).map(func(o): return int(o.get("table", -1)))
	_serve(dt)
	life.expect(wanted, not seen)
	seen = true
	life.tick(dt, night, held.node if held != null else null)


# ---------- garsonlar ----------
# Kural sipariş başına kalan süreyi verir (order["serve"]); garson o sürede tezgâhtan masaya varır, sonra döner. Yalnız görünüş.
class Waiter:
	var body: Node3D
	var legs: Array = []
	var load := {}                         # yemek adı -> tepsideki model
	var order := {}                        # taşıdığı sipariş; {} = boşta
	var path := PackedVector3Array()
	var gone := 0.0
	var home := Vector3.ZERO


const TRAY := {"beer": "kupa", "grill": "tabak", "stew": "tabak", "wine": "kadeh", "bread": "tabak"}
var staff: Array[Waiter] = []


func _hire() -> Waiter:
	var w := Waiter.new()
	w.body = model("char_waiter")
	add_child(w.body)
	for d in ["leg_l", "leg_r"]:
		w.legs.append(w.body.find_child(d, true, false))
	var tray := w.body.find_child("tray", true, false) as Node3D
	for id in TRAY:
		w.load[id] = _child(tray)
		for x in ([-0.045, 0.045] if id in ["beer", "wine"] else [0.0]):
			put(w.load[id], TRAY[id], x, 0, 0.014, 0, 0.8)
		w.load[id].visible = false
	w.home = Shell.at(Rules.COUNTER) + to3(0.75 - 0.3 * (staff.size() % 3), -0.72 - 0.24 * (staff.size() / 3))
	w.body.position = w.home
	staff.append(w)
	return w


func _serve(dt: float):
	while staff.size() < mini(GameManager.waiters, 6):
		_hire()
	while staff.size() > mini(GameManager.waiters, 6):
		var w: Waiter = staff.pop_back()
		w.body.queue_free()
	var live := GameManager.orders.filter(func(o): return o.has("serve"))
	for w in staff:
		if not w.order.is_empty() and not live.any(func(o): return is_same(o, w.order)):      # verdi ya da oyuncu önce davrandı
			w.order = {}
			w.path = path(w.body.position, w.home)
			w.gone = 0.0
			for id in w.load: w.load[id].visible = false
	for o in live:
		if staff.any(func(w): return is_same(w.order, o)):
			continue
		for w in staff:
			if w.order.is_empty():
				w.order = o
				var g := group_of(int(o["table"]))
				var to: Vector3 = Shell.at(g.cell) if g != null else Shell.at(Rules.COUNTER) + to3(0.3, -0.9)
				w.path = path(w.body.position, to)
				if g != null and w.path.size() > 1:      # masanın içine girmez, kenarında durur
					w.path[-1] = to + (w.path[-2] - to).limit_length(0.72)
				w.gone = 0.0
				for id in w.load: w.load[id].visible = id == o["item"]
				break
	for w in staff:
		_step_waiter(w, dt)


func _step_waiter(w: Waiter, dt: float):
	var full := Life._length(w.path)
	if w.path.size() < 2 or w.gone >= full:
		for l in w.legs: l.rotation.x = 0.0
		if w.order.is_empty():
			w.body.rotation.y = lerp_angle(w.body.rotation.y, 0.0, 1.0 - exp(-8.0 * dt))
		return
	var pace := 1.7 if w.order.is_empty() else maxf(0.9, (full - w.gone) / maxf(0.05, w.order.get("serve", 0.0)))
	w.gone += dt * minf(pace, 4.0)
	var left := w.gone
	for i in range(1, w.path.size()):
		var a := w.path[i - 1]
		var step := a.distance_to(w.path[i])
		if left > step and i < w.path.size() - 1:
			left -= step
			continue
		var way := w.path[i] - a
		if way.length() > 0.01:
			w.body.rotation.y = lerp_angle(w.body.rotation.y, atan2(way.x, way.z), 1.0 - exp(-12.0 * dt))
		var swing := sin(w.gone * 11.0)
		w.body.position = a + way * minf(1.0, left / maxf(step, 0.001)) + Vector3(0, 0.025 * absf(swing), 0)
		w.legs[0].rotation.x = swing * 0.5
		w.legs[1].rotation.x = -swing * 0.5
		return


# ---------- görev misafirleri ----------
# ids: görev adı -> karakter ("a", "b", "c"). Yeni gelen kapıdan yürür; giden kendi yürüyüp çıkınca silinir.
func host(ids: Dictionary):
	for id in visitors.keys():
		if not ids.has(id) and visitors[id]["sitter"].state == Life.AWAY:
			_drop_visitor(id)
	if visiting == ids.keys() and not places_old:
		return
	visiting = ids.keys()
	places_old = false
	barkeep.visible = not "c" in ids.values()
	helper.visible = not barkeep.visible
	var at := _guest_places(ids)
	for id in at:
		var state := Life.AWAY if seen else Life.SEATED
		if visitors.has(id):
			if visitors[id]["at"] == at[id]:
				continue
			state = Life.SEATED
			_drop_visitor(id)
		var n := _child(self)
		var p: Array = at[id]      # [yer, dönüş, oturuyor mu, kupanın yeri]
		n.position = p[0]
		var who := person(n, "guest_" + ids[id], 0, 0, p[1], 0, p[2])
		who.table = n
		who.guest = id
		if p[2]:
			life.give_mug(who, put(n, "kupa", p[3].x, p[3].y, p[3].z))
			who.tipsy = false
		life._settle(who, state)
		visitors[id] = {"node": n, "sitter": who, "at": p}


func _drop_visitor(id: String):
	var n: Node3D = visitors[id]["node"]
	life.forget(n)
	n.queue_free()
	visitors.erase(id)


# Boş taburelere, önce ayrı masalara; yer kalmazsa tezgâhın önüne. Rıza hep ayakta: "Oturursam iş veriyorlar."
func _guest_places(ids: Dictionary) -> Dictionary:
	var free := []
	for g in groups:
		if g == held or not g.id in Rules.SEATED or g.id == "masa_fici":
			continue
		var o := Shell.at(g.cell)
		if g.id == "masa_uzun":
			var turned := Basis(Vector3.UP, g.turn * PI / 3.0)
			var b := BANKS[3]
			free.append([g.no, [o + turned * to3(b.x, b.y), g.turn * PI / 3.0 + PI, true, _flat_of(turned * to3(0.06, -b.y * 0.64, TOP[g.id]))]])
			continue
		for s in g.seats:
			if s[1] != "":
				continue
			var t := deg_to_rad(s[0])
			var p: Vector2 = Vector2(cos(t), sin(t)) * SEAT[g.id]
			var mug := Vector2(cos(t + 0.35), sin(t + 0.35)) * 0.27 - p
			free.append([g.no, [o + to3(p.x, p.y), t - PI / 2, true, Vector3(mug.x, mug.y, TOP[g.id])]])
	var out := {}
	var bar := [0.05, 0.5, -0.4]
	for id in ids:
		if ids[id] == "c" or free.is_empty():
			out[id] = [Shell.at(Rules.COUNTER) + to3(bar.pop_front(), -0.62), 2.3, false, Vector3.ZERO]
		else:
			var spot: Array = free.pop_front()
			free = free.filter(func(f): return f[0] != spot[0]) + free.filter(func(f): return f[0] == spot[0])
			out[id] = spot[1]
	return out


static func _flat_of(v: Vector3) -> Vector3:
	return Vector3(v.x, -v.z, v.y)


# Kişinin başının ekrandaki yeri; görünmüyorsa Vector2.INF
func head_of(body: Node3D) -> Vector2:
	if level != 0 or not is_instance_valid(body) or not body.is_visible_in_tree():
		return Vector2.INF
	return cam.unproject_position(body.global_position + Vector3(0, 0.74, 0))


# Sıradan söz söyleyebilecekler: [gövde, masanın türü]
func talkers() -> Array:
	var out := []
	for s in life.sitters:
		if s.mug == null or s.guest != "" or s.state != Life.SEATED:
			continue
		for g in groups:
			if g.node == s.table and g != held:
				out.append([s.body, rules.table_kind(g.cell) if g.id in Rules.TABLES else ""])
	return out


# Sipariş sonucu: masa sevinir ve altın tezgâha uçar, ya da üzülür. Masasız siparişte rastgele bir masa. Dönen: o masa
func react(no: int, happy: bool) -> Group:
	var g := group_of(no)
	if g == null:
		var some := groups.filter(func(x): return x != held and life.drinkers(x.node) > 0)
		if some.is_empty():
			return null
		g = some[life.rng.randi() % some.size()]
	life.feel(g.node, happy)
	if happy:
		life.pay(g.node.position + Vector3(0, TOP[g.id] + 0.1, 0), to3(0.25, -0.05, 0.42))
	return g
