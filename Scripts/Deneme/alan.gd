extends Node3D
# Savaş meydanının 3D görünümü: zemin, sancaklar, karakterler, hücum canlandırması. Kuralı bilmez;
# meydan.gd kaç kişinin nerede duracağını ve kimin kazandığını söyler. Biz +Z tarafındayız, yüzümüz -Z.

signal clashed(front: int)     # iki taraf çarpıştı: sayılar şimdi vursun
signal settled(front: int)     # sancak yerini aldı

const KIT := "res://Assets/Models/"
const PALETTE := "res://hextavern_test_set/hextavern_palette.png"
const CharView = preload("res://Scripts/View3D/char_view.gd")
const SIN_E := 110.0 * 1.7320508 / 262.0       # oyundaki kamera eğimi
const HEX_W := 1.7320508
const LANE := HEX_W * 2.5                      # cepheler arası
const STEP := 0.5                              # sancağın bir adımı
const GAP := 0.95                              # sancaktan ön sıraya
const SPREAD := 0.54                           # yan yana iki kişi arası
const BODY := 1.32                             # karakterler oyundakinden iri: cephe uzaktan okunsun
const FLAG_X := -1.3                           # sancak cephenin solunda
const VIEW_H := 8.5                            # ekranın yüksekliği, 3D birim
const CENTER_Y := 0.415                        # meydanın ortası ekranın bu oranında
const OURS := {"shield": ["char_shield"], "archer": ["char_archer"]}
const FOES: Array[String] = ["char_villager_a", "char_villager_b", "char_villager_c", "char_villager_d", "char_farmer", "char_miner"]
const DIRT: Array[String] = ["tile_dirt_a", "tile_dirt_b", "tile_dirt_c", "tile_dirt_d"]
const FLAG_COLORS := {1: Color("a8513c"), 0: Color("fdecc5"), -1: Color("6e6875")}

class Actor:
	var view: Node3D
	var at := Vector3.ZERO
	var goal := Vector3.ZERO
	var run := 2.4
	var face := 0.0
	var foe := false
	var archer := false
	var team := -1
	var front := -1
	var row := 0
	var sit := 0.0
	var sitting := false
	var hop := 1.0             # 0..1 zıplama, 1 = yerde
	var hop_h := 0.0
	var wait := 0.0            # herkes aynı anda kalkmasın

var home := false          # savunma: şehrin önündeyiz, konuklar çadırlarıyla gelir
var walls: Array = [false, false, false]
var mat: StandardMaterial3D
var glow: StandardMaterial3D
var cam: Camera3D
var scenes := {}
var ours: Array[Actor] = []
var foes: Array[Actor] = []
var banners: Array[Node3D] = []
var flag_at: Array[float] = [0.0, 0.0, 0.0]    # sancağın görünen yeri, adım
var flag_to: Array[int] = [0, 0, 0]
var push: Array[float] = [0.0, 0.0, 0.0]       # itişme salınımı
var clock := 0.0
var shake := 0.0
var cam_rest := Vector3.ZERO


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
	glow.emission = Color(1.0, 0.78, 0.45)
	_light()
	_ground()
	for f in 3:
		banners.append(_banner(f))


func _light():
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("6f8f3f")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.62, 0.86)
	env.ambient_light_energy = 0.9
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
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
	sun.directional_shadow_max_distance = 40.0
	add_child(sun)
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.keep_aspect = Camera3D.KEEP_HEIGHT
	cam.size = VIEW_H
	cam.rotation.x = -asin(SIN_E)
	cam.near = 1.0
	cam.far = 40.0
	add_child(cam)
	cam.make_current()
	cam_rest = cam.basis.z * 20.0 + cam.basis.y * (CENTER_Y - 0.5) * VIEW_H
	cam.position = cam_rest
	get_viewport().msaa_3d = Viewport.MSAA_4X


func model(n: String) -> Node3D:
	if not scenes.has(n):
		scenes[n] = load(KIT + n + ".glb")
	var inst: Node3D = scenes[n].instantiate()
	for mi in inst.find_children("*", "MeshInstance3D", true, false):
		for s in mi.mesh.get_surface_count():
			var m = mi.mesh.surface_get_material(s)
			mi.set_surface_override_material(s, glow if m != null and m.resource_name.begins_with("HT_Glow") else mat)
	return inst


func lane_x(front: int) -> float:
	return (front - 1) * LANE


func _ground():
	var cells := {}            # model -> dönüşümler
	for r in range(-5, 6):
		for c in range(-7, 8):
			var at := Vector3((c + (0.5 if posmod(r, 2) == 1 else 0.0)) * HEX_W, 0.0, r * 1.5)
			var kind := "tile_grass"
			if range(3).any(func(f): return absf(at.x - lane_x(f)) < 0.9) and absi(r) < 3:
				kind = DIRT[posmod(r * 3 + c, 4)]
			elif posmod(r * 5 + c * 3, 7) == 1:
				kind = "tile_meadow"
			elif posmod(r * 5 + c * 3, 7) == 4:
				kind = "tile_pebbles"
			if not cells.has(kind):
				cells[kind] = []
			cells[kind].append(Transform3D(Basis.from_scale(Vector3(1.0 / 0.985, 1.0, 1.0 / 0.985)), at))
	for kind in cells:
		var one := model(kind)
		var mesh: Mesh = one.find_children("*", "MeshInstance3D", true, false)[0].mesh
		one.free()
		var mm := MultiMeshInstance3D.new()
		mm.multimesh = MultiMesh.new()
		mm.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		mm.multimesh.mesh = mesh
		mm.multimesh.instance_count = cells[kind].size()
		for i in cells[kind].size():
			mm.multimesh.set_instance_transform(i, cells[kind][i])
		mm.material_override = mat
		add_child(mm)
	# kenar süsü: bizim çadırlar önde, karşı köyün evleri arkada
	var ends := [["building_house_a", -6.93, 1.5], ["building_house_b", 6.93, 1.5], ["building_knight_tent", -2.17, -3.0], ["prop_camp", 2.17, -3.0]] if home \
		else [["building_knight_tent", -6.93, 1.5], ["prop_camp", 6.93, 1.5], ["building_house_a", -2.17, -3.0], ["building_house_b", 2.17, -3.0]]
	for d in ends + [["prop_tree", -6.9, -3.0], ["prop_tree", 6.9, -3.0], ["prop_tree", -7.0, 0.0], ["prop_tree", 7.0, 0.0]]:
		var m := model(d[0])
		m.position = Vector3(d[1], 0.0, d[2])
		add_child(m)
	for f in 3:      # ayakta kalan kol, takımlarımızın arkasında
		if walls[f]:
			for k in 4:
				var w := model("prop_wall_torch" if k == 1 else "prop_wall")
				w.position = Vector3(lane_x(f) + k - 1.5, 0.0, 2.75)
				w.rotation.y = PI
				add_child(w)
	# sancağın yürüdüğü yol: adım başına bir taş
	for f in 3:
		for k in range(-3, 4):
			var s := _block(Vector3(0.34 if k == 0 else 0.2, 0.05, 0.1), Color("fdecc5") if k == 0 else Color("b0aab4"))
			s.position = Vector3(lane_x(f) + FLAG_X, 0.03, -k * STEP)
			add_child(s)


func _block(size: Vector3, color: Color) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 1.0
	m.metallic_specular = 0.0
	b.material = m
	var mi := MeshInstance3D.new()
	mi.mesh = b
	return mi


func _banner(f: int) -> Node3D:
	var root := Node3D.new()
	root.position = Vector3(lane_x(f) + FLAG_X, 0.0, 0.0)
	var pole := _block(Vector3(0.06, 1.25, 0.06), Color("65412b"))
	pole.position.y = 0.62
	root.add_child(pole)
	var cloth := Node3D.new()
	cloth.name = "cloth"
	cloth.position.y = 1.0
	root.add_child(cloth)
	for i in 3:      # kademeli üç parça: katlanan kumaş
		var p := _block(Vector3(0.17, 0.42 - i * 0.07, 0.035), FLAG_COLORS[0])
		p.position.x = -0.11 - i * 0.16
		cloth.add_child(p)
	add_child(root)
	return root


# ---------- kadro ----------
func clear():
	for a in ours + foes:
		a.view.queue_free()
	ours.clear()
	foes.clear()
	for f in 3:
		flag_to[f] = 0
		flag_at[f] = 0.0
		_paint(f)


func _spawn(name_: String, foe: bool, at: Vector3) -> Actor:
	var a := Actor.new()
	a.view = CharView.new()
	a.view.setup(model(name_))
	add_child(a.view)
	a.foe = foe
	a.at = at
	a.goal = at
	a.face = 0.0 if foe else PI
	a.view.yaw = a.face
	a.view.goal_yaw = a.face
	return a


# Takımı ekler: kadro başta kendi tarafımızın arkasında, cepheler arasında bekler
func add_team(id: int, kind: String):
	for i in 4:
		var a := _spawn(OURS[kind][i % OURS[kind].size()], false, bench(id, i))
		a.team = id
		a.archer = kind == "archer"
		ours.append(a)


func bench(id: int, i: int) -> Vector3:
	return Vector3((id - 1) * LANE + (i - 1.5) * SPREAD, 0.0, 2.35)


func set_foes(count: Array):
	# fazlası olan cepheden eksiği olana yürüsünler
	var need := count.duplicate()
	var free: Array[Actor] = []
	for a in foes:
		if a.front >= 0 and need[a.front] > 0:
			need[a.front] -= 1
		else:
			free.append(a)
	for f in 3:
		while need[f] > 0:
			need[f] -= 1
			var a: Actor
			if free.is_empty():
				a = _spawn(FOES[foes.size() % FOES.size()], true, Vector3(lane_x(f) + randf_range(-0.8, 0.8), 0.0, -4.6 - randf()))
				foes.append(a)
			else:
				a = free.pop_back()
			a.front = f


# teams: takım -> cephe (-1 = bekliyor)
func form(teams: Array):
	for a in ours:
		a.front = teams[a.team]
	for f in 3:
		var z := -flag_to[f] * STEP
		_rows(foes.filter(func(a): return a.front == f), f, z - GAP, -1.0)
		var mine: Array = ours.filter(func(a): return a.front == f)
		mine.sort_custom(func(a, b): return int(a.archer) < int(b.archer))      # okçular arkada
		_rows(mine, f, z + GAP, 1.0)
	var n := {}
	for a in ours:
		if a.front < 0:
			n[a.team] = n.get(a.team, -1) + 1
			a.goal = bench(a.team, n[a.team])


func _rows(list: Array, f: int, z: float, dir: float):
	var wide := 4 if list.size() <= 12 else 5
	for i in list.size():
		var row: int = i / wide
		var here := mini(wide, list.size() - row * wide)
		list[i].row = row
		list[i].goal = Vector3(lane_x(f) + (i % wide - (here - 1) / 2.0) * SPREAD + (0.08 if row % 2 == 1 else 0.0), 0.0, z + dir * row * 0.5)
		list[i].wait = randf() * 0.15


func stand_all():
	for a in ours + foes:
		a.sitting = false
		a.run = 2.4


# ---------- hücum ----------
func charge(r: Dictionary, archers_at: Array):
	var f: int = r["front"]
	var a_side: Array = ours.filter(func(a): return a.front == f)
	var b_side: Array = foes.filter(func(a): return a.front == f)
	for front in archers_at:
		_volley(front, f)
	for a in a_side + b_side:
		a.run = 3.4
		a.goal.z += (GAP - 0.33) * (1.0 if a.foe else -1.0)
		a.wait = a.row * 0.05
	await get_tree().create_timer(0.38).timeout
	var meet := Vector3(lane_x(f), 0.25, -flag_to[f] * STEP)
	_dust(meet, 26, 1.5)
	shake = 0.09
	for a in a_side + b_side:
		if a.row == 0:
			a.view.strike()
			_hop(a, 0.16)
	push[f] = 1.0
	clashed.emit(f)
	await get_tree().create_timer(0.75).timeout
	for a in a_side + b_side:
		if a.row <= 1:
			a.view.strike()
	_dust(meet, 14, 1.0)
	await get_tree().create_timer(0.35).timeout
	push[f] = 0.0
	flag_to[f] = r["flag"]
	_paint(f)
	var win: Array = a_side if r["won"] else b_side
	var lose: Array = b_side if r["won"] else a_side
	shake = 0.05
	var dir := -1.0 if r["won"] else 1.0      # kaybedenin savrulduğu yön
	for a in lose:
		_hop(a, 0.26 if not r["held"] else 0.08)
		a.run = 2.2
		a.goal.z += dir * (0.5 if not r["held"] else 0.12)
		a.wait = 0.0
		a.sitting = not r["held"]
	for a in win:
		a.goal.z += -dir * 0.12 if r["held"] else dir * STEP * 0.5
		a.wait = randf() * 0.2
		_hop(a, 0.2)
	if r["held"]:
		for a in win:      # kalkana çarpan geri seker
			a.goal.z -= 0.35
	if not lose.is_empty() and not r["held"]:
		_dust(Vector3(lane_x(f), 0.1, meet.z + dir * 0.8), 18, 1.2)
	settled.emit(f)
	await get_tree().create_timer(0.75).timeout
	if not r["held"]:
		for a in win:
			_hop(a, 0.14)


func _hop(a: Actor, h: float):
	a.hop = 0.0 if a.hop >= 1.0 else a.hop
	a.hop_h = h


func _paint(f: int):
	for p in banners[f].get_node("cloth").get_children():
		p.mesh.material.albedo_color = FLAG_COLORS[signi(flag_to[f])]


func _dust(at: Vector3, count: int, wide: float):
	var p := CPUParticles3D.new()
	var b := BoxMesh.new()
	b.size = Vector3.ONE * 0.09
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("d8bd92")
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	b.material = m
	p.mesh = b
	p.position = at
	p.amount = count
	p.lifetime = 0.7
	p.one_shot = true
	p.explosiveness = 0.95
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(wide * 0.6, 0.05, 0.15)
	p.direction = Vector3.UP
	p.spread = 70.0
	p.initial_velocity_min = 0.8
	p.initial_velocity_max = 2.0
	p.gravity = Vector3(0, -3.2, 0)
	p.damping_min = 1.0
	p.damping_max = 2.0
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.7
	var c := Curve.new()
	c.add_point(Vector2(0, 0.6))
	c.add_point(Vector2(0.25, 1.0))
	c.add_point(Vector2(1, 0.0))
	p.scale_amount_curve = c
	p.finished.connect(p.queue_free)
	add_child(p)
	p.emitting = true


# Okçular kendi cephelerine ve yandakine kavisli ok atar
func _volley(from: int, to: int):
	var land := Vector3(lane_x(to), 0.1, -flag_to[to] * STEP - 0.7)
	for a in ours:
		if a.archer and a.front == from:
			var arrow := _block(Vector3(0.03, 0.03, 0.34), Color("65412b"))
			var tip := _block(Vector3(0.08, 0.02, 0.1), Color("fdecc5"))
			tip.position.z = 0.17
			arrow.add_child(tip)
			add_child(arrow)
			var start: Vector3 = a.at + Vector3(0, 0.45, 0)
			var end := land + Vector3(randf_range(-0.7, 0.7), 0.0, randf_range(-0.5, 0.2))
			var high := 1.1 + 0.2 * start.distance_to(end)
			var spot := func(t: float) -> Vector3: return start.lerp(end, t) + Vector3.UP * high * 4.0 * t * (1.0 - t)
			_hop(a, 0.07)
			var tw := arrow.create_tween()
			tw.tween_method(func(t: float):
				var p: Vector3 = spot.call(t)
				arrow.position = p
				arrow.look_at_from_position(p, spot.call(t + 0.02) + Vector3(0.0001, 0, 0)), 0.0, 1.0, 0.5 + randf() * 0.12)
			tw.tween_interval(1.2)
			tw.tween_callback(arrow.queue_free)


# ---------- her kare ----------
func _process(dt: float):
	clock += dt
	shake = maxf(shake - dt * 0.35, 0.0)
	cam.position = cam_rest + cam.basis * Vector3(sin(clock * 71.0), sin(clock * 57.0 + 1.0), 0.0) * shake * 0.6
	for f in 3:
		flag_at[f] = move_toward(flag_at[f], flag_to[f], dt * 2.6)
		banners[f].position.z = -flag_at[f] * STEP
		banners[f].position.y = 0.12 * sin(PI * absf(flag_at[f] - roundf(flag_at[f])))
		var cloth: Node3D = banners[f].get_node("cloth")
		for i in cloth.get_child_count():
			cloth.get_child(i).position.z = sin(clock * 4.0 - i * 1.1 + f) * 0.035 * (i + 1)
	for a in ours + foes:
		_move(a, dt)


func _move(a: Actor, dt: float):
	a.wait -= dt
	if a.wait <= 0.0 and a.sit < 0.3:
		a.at = a.at.move_toward(a.goal, a.run * dt)
	elif a.sitting:
		a.at = a.at.move_toward(a.goal, a.run * dt)
	var v: Node3D = a.view
	var there := a.at.distance_to(a.goal) < 0.02 or a.sitting
	if there:
		v.goal_yaw = a.face
	var shown := a.at
	if a.front >= 0:
		shown.z += sin(clock * 17.0) * 0.05 * push[a.front]
	v.tick(shown, dt, BODY)
	if there or push[maxi(a.front, 0)] > 0.0:
		v.goal_yaw = a.face
	a.sit = move_toward(a.sit, 1.0 if a.sitting else 0.0, dt * 5.0)
	if a.sit > 0.0:
		for j in v.legs:
			j.rotation.x = lerpf(j.rotation.x, -1.7, a.sit)
			j.rotation.z = 0.45 * a.sit * j.get_meta("side")      # bacaklar öne ve yana açık
		for j in v.arms:
			j.rotation.x = lerpf(j.rotation.x, 0.9, a.sit)      # eller arkada yerde
		v.model.position.y -= 0.15 * a.sit
		v.model.rotation.x = -0.42 * a.sit
		v.model.rotation.z += sin(clock * 5.0 + a.at.x * 9.0) * 0.05 * a.sit
	if a.hop < 1.0:
		a.hop = minf(a.hop + dt * 3.2, 1.0)
		v.model.position.y += a.hop_h * 4.0 * a.hop * (1.0 - a.hop)


# Cephenin ortası (sancağın hizası) -> arayüzdeki yer; "screen" arayüz tuvalinin boyu
func to_ui(front: int, flag: float, screen: Vector2) -> Vector2:
	var k := screen.y / VIEW_H
	return Vector2(screen.x / 2.0 + lane_x(front) * k, screen.y * CENTER_Y - flag * STEP * SIN_E * k)


# Kazanınca bizimkiler ayağa kalkar, sırayla zıplar
func cheer():
	stand_all()
	for i in ours.size():
		get_tree().create_timer(i * 0.07).timeout.connect(func():
			if i < ours.size():
				_hop(ours[i], 0.3))
