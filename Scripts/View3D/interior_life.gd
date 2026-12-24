extends Node3D
# İçerideki insanların canlılığı: yudum, kadeh tokuşturma, sevinç, üzüntü, akşam sallanması, uçan altın.
# Yalnız görünüştür: kural, sipariş ve kayıt bunu bilmez. Kişileri interior_view.gd ekler ve çıkarır.
# Modelin ön yüzü +Z; kol omuz köklü, eksi x dönüşü kolu öne ve yukarı kaldırır.

signal clinked                       # kadehler değdi (ses için)

const HAND := Vector3(0, -0.165, 0.02)      # kolun ucunda, kol düğümüne göre
const GRIP := Vector3(0, -0.045, 0)         # kupanın kökü tabanında, el ortasından tutar
const SIP := 9.0                            # iki yudum arası (sn)
const TOAST := 2.6                          # tokuşturmanın tamamı (sn)
const MEET := 0.62                          # kadehlerin değdiği an
const CHEER := 1.7
const SAD := 2.4
const REACH := 0.27                         # tokuştururken ortaya uzanma payı
const COINS := 7
const FLY := 0.7

class Sitter:
	var body: Node3D
	var arms: Array = []       # [kol, duruş açısı]; sonuncusu sağ kol
	var phase := 0.0
	var sit := false
	var table: Node3D          # aynı masadakilerin ortak düğümü
	var mug: Node3D            # yoksa null
	var home: Transform3D      # kupanın masadaki yeri
	var tipsy := false         # akşam sallanır

var sitters: Array[Sitter] = []
var clock := 0.0
var toast: Node3D = null       # kadeh kaldıran masa
var toast_t := 0.0
var toast_in := 3.0
var moods := {}                # masa -> [sevinç mi, geçen süre]
var coins: Array = []          # [düğüm, başlangıç, bitiş, geçen süre]
var coin_mesh: CylinderMesh
var rng := RandomNumberGenerator.new()


func add(body: Node3D, arms: Array, phase: float, sit: bool, table: Node3D) -> Sitter:
	var s := Sitter.new()
	s.body = body
	s.arms = arms
	s.phase = phase
	s.sit = sit
	s.table = table
	sitters.append(s)
	return s


func give_mug(s: Sitter, mug: Node3D):
	s.mug = mug
	s.home = mug.transform
	s.tipsy = fmod(s.phase, 1.0) < 0.35


# Masa yeniden kuruluyor ya da kalkıyor
func forget(table: Node3D):
	sitters = sitters.filter(func(s): return not table.is_ancestor_of(s.body))
	moods.erase(table)
	if toast == table:
		toast = null


func drinkers(table: Node3D) -> int:
	return sitters.filter(func(s): return s.table == table and s.mug != null).size()


func start_toast(table: Node3D):
	toast = table
	toast_t = 0.0


func feel(table: Node3D, happy: bool):
	if toast == table:
		toast = null
	moods[table] = [happy, 0.0]


# Altınlar masadan tezgâha uçar
func pay(from: Vector3, to: Vector3):
	if coin_mesh == null:
		coin_mesh = CylinderMesh.new()
		coin_mesh.top_radius = 0.045
		coin_mesh.bottom_radius = 0.045
		coin_mesh.height = 0.014
		coin_mesh.radial_segments = 8
		coin_mesh.rings = 0
		var m := StandardMaterial3D.new()
		m.albedo_color = Color("ffce53")
		m.roughness = 1.0
		m.metallic_specular = 0.0
		m.emission_enabled = true
		m.emission = Color("ffce53")
		m.emission_energy_multiplier = 0.35
		coin_mesh.material = m
	for i in COINS:
		var n := MeshInstance3D.new()
		n.mesh = coin_mesh
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.visible = false
		add_child(n)
		var off := Vector3(rng.randf_range(-0.1, 0.1), 0, rng.randf_range(-0.08, 0.08))
		coins.append([n, from + off, to + off * 0.6, -0.07 * i])


# 0 -> 1 -> 0: a'da başlar, b'de dolar, c'de bırakır, d'de biter
static func _swell(t: float, a: float, b: float, c: float, d: float) -> float:
	return smoothstep(a, b, t) * (1.0 - smoothstep(c, d, t))


# busy: eldeki masa; kadeh kaldırmaz
func tick(dt: float, night: float, busy: Node3D = null):
	clock += dt
	_advance(dt, night, busy)
	for s in sitters:
		_pose(s, night)
	for i in range(coins.size() - 1, -1, -1):
		var c: Array = coins[i]
		c[3] += dt
		var k: float = c[3] / FLY
		var n: MeshInstance3D = c[0]
		n.visible = k >= 0.0
		if k >= 1.0:
			n.queue_free()
			coins.remove_at(i)
		elif k >= 0.0:
			n.position = (c[1] as Vector3).lerp(c[2], k * k * (3.0 - 2.0 * k)) + Vector3(0, 1.7 * k * (1.0 - k), 0)
			n.rotation = Vector3(c[3] * 11.0, i, 0.4)


func _advance(dt: float, night: float, busy: Node3D):
	for t in moods.keys():
		moods[t][1] += dt
		if moods[t][1] >= (CHEER if moods[t][0] else SAD):
			moods.erase(t)
	if toast != null:
		var before := toast_t
		toast_t += dt
		if before < MEET and toast_t >= MEET:
			clinked.emit()
		if toast_t >= TOAST or toast == busy:
			toast = null
		return
	toast_in -= dt
	if toast_in > 0.0:
		return
	toast_in = rng.randf_range(4.0, 9.0) * lerpf(1.6, 1.0, night)
	var ready_ := {}
	for s in sitters:
		if s.mug != null and s.table != busy and not moods.has(s.table) and drinkers(s.table) >= 2:
			ready_[s.table] = true
	if not ready_.is_empty():
		start_toast(ready_.keys()[rng.randi() % ready_.size()])


func _pose(s: Sitter, night: float):
	var t := clock + s.phase
	var raise := 0.0           # kupa masadan kalkar
	var tilt := 0.0            # kupa ağza eğilir
	var meet := 0.0            # kupa ortaya uzanır
	var lean := 0.0
	var side := 0.0
	var hop := 0.0
	var up := 0.0              # iki kol havada
	if s.mug != null and toast == s.table:
		raise = _swell(toast_t, 0.0, 0.4, 2.0, 2.5)
		meet = _swell(toast_t, 0.35, MEET, 0.8, 1.1)
		tilt = _swell(toast_t, 1.1, 1.35, 1.75, 2.0)
		lean = 0.42 * meet - 0.12 * tilt
	elif moods.has(s.table) and (s.mug != null or s.sit):
		var m: Array = moods[s.table]
		if m[0]:
			up = _swell(m[1], 0.0, 0.18, CHEER - 0.4, CHEER)
			hop = absf(sin(m[1] * 9.0 + s.phase * 0.2)) * 0.11 * up
		else:
			lean = 0.3 * _swell(m[1], 0.0, 0.4, SAD - 0.6, SAD)
	elif s.sit or s.mug != null:
		var p := fmod(t, SIP)
		raise = _swell(p, 0.0, 0.6, 1.8, 2.4)
		tilt = _swell(p, 0.55, 0.9, 1.4, 1.75)
		lean = -0.08 * tilt
	if s.tipsy:
		side = 0.13 * night * sin(t * 1.3)
		lean += 0.05 * night * sin(t * 0.9)
	s.body.scale.y = 1.0 + 0.015 * sin(t * 2.2)
	s.body.position.y = hop
	s.body.rotation.x = lean
	s.body.rotation.z = side
	for i in s.arms.size():
		var a: Array = s.arms[i]
		var x: float = lerpf(a[1], -2.75, up)
		if i == s.arms.size() - 1:
			x = lerpf(x, lerpf(-1.75, -2.15, maxf(tilt, meet)), raise)
		(a[0] as Node3D).rotation.x = x
	if s.mug == null or s.arms.is_empty():
		return
	if raise <= 0.0:
		s.mug.transform = s.home
		return
	var arm: Node3D = s.arms[-1][0]
	var space: Transform3D = (s.mug.get_parent() as Node3D).global_transform.affine_inverse()
	var hand: Vector3 = space * (arm.global_transform * HAND)
	hand += ((Vector3(0, hand.y, 0) - hand).limit_length(REACH) + Vector3(0, 0.17, 0)) * meet      # mumun üstünde buluşurlar
	var right: Vector3 = (space.basis * s.body.global_basis.x).normalized()
	s.mug.transform = Transform3D(Basis(right, -0.95 * tilt) * s.home.basis, s.home.origin.lerp(hand + GRIP, smoothstep(0.0, 0.6, raise)))
