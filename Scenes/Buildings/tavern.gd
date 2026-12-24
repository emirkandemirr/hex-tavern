extends Node2D
const FXLib = preload("res://Scripts/FX/fx.gd")

# -- AYARLAR --
var wheat_per_beer = 4   # 1 Bira için kaç buğday lazım?
var production_speed = GameManager.TAVERN_TURN # Kaç saniyede bir üretim/satış yapılsın?

# -- YAŞAM: müşteriler ve pencere ışığı --
const GUEST_TEX = ["res://Assets/Art/Hi/guest_a.png", "res://Assets/Art/Hi/guest_b.png", "res://Assets/Art/Hi/guest_c.png"]
const DOOR = Vector2(73, 136)      # kapı önü (yerel, ayak konumu)
const WINDOWS = [Vector2(56, 91), Vector2(86, 91)]
const EVENING_GUESTS = 8
const DAY_GUESTS = 5
var guests_alive := 0
var glows: Array = []
var arrive_next := true

# -- DEPO (Sadece Tavernanın içindeki Bira stoku) --
var stored_beer = 0

func _ready():
	setup_glows()
	# Tavernayı "base" grubuna ekle (Eğer editörden eklemediysen kodla garantiye alalım)
	if not is_in_group("base"):
		add_to_group("base")
	
	# Üretim Zamanlayıcısını Başlat
	var timer = Timer.new()
	timer.wait_time = production_speed
	timer.autostart = true
	timer.one_shot = false
	timer.timeout.connect(_on_timer_tick)
	add_child(timer)
	GameManager.order_event.connect(_on_order)

# Her 3 saniyede bir çalışan döngü
func setup_glows():
	var mat = CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	for wp in WINDOWS:
		var s = Sprite2D.new()
		s.texture = FXLib.soft_tex()
		s.material = mat
		s.position = wp
		s.scale = Vector2(0.55, 0.55)
		s.modulate = Color(1.0, 0.72, 0.3, 0.0)
		s.z_index = 3
		add_child(s)
		glows.append(s)

# Pencereler akşama doğru parlar, hafif titrer (mum ışığı)
func _process(_delta):
	var night = clampf((GameManager.week_progress() - 0.5) / 0.3, 0.0, 1.0)
	var flick = 0.9 + 0.1 * sin(Time.get_ticks_msec() / 170.0) * sin(Time.get_ticks_msec() / 410.0)
	for g in glows:
		g.modulate.a = (0.12 + 0.75 * night) * flick

# Gündüz sırayla biri gelir, biri gider. Akşam hep gelirler. Uzaktan, iki yandan yürüyüp kapıdan girerler.
func spawn_guest(evening := false):
	if guests_alive >= (EVENING_GUESTS if evening else DAY_GUESTS):
		return
	if evening:
		arrive_next = true
	guests_alive += 1
	var s = Sprite2D.new()
	s.texture = load(GUEST_TEX[randi() % GUEST_TEX.size()])
	s.scale = Vector2(0.34, 0.34)
	s.z_index = 2
	var feet_to_center = Vector2(0, -18)
	var far = DOOR + Vector2(randf_range(240, 420) * (1 if randf() < 0.5 else -1), randf_range(60, 170))
	var walk: Tween
	var way = [far]              # yolun ucundan kapıya; yol yoksa düz gelir
	var village = get_tree().current_scene.get("village") if get_tree().current_scene != null else null
	var road = village.walk() if village != null else []
	if road.size() >= 3 and randf() < 0.7:
		way = road.map(func(p): return to_local(get_parent().to_global(p)) + Vector2(randf_range(-6, 6), 0))
		far = way[0]
	if arrive_next:
		s.position = far + feet_to_center
		add_child(s)
		var tw = create_tween()
		walk = tw
		_along(tw, s, way + [DOOR], feet_to_center)
		tw.tween_property(s, "modulate:a", 0.0, 0.35)
		tw.tween_callback(_guest_done.bind(s))
	else:
		s.position = DOOR + feet_to_center
		s.modulate.a = 0.0
		add_child(s)
		var tw2 = create_tween()
		walk = tw2
		tw2.tween_property(s, "modulate:a", 1.0, 0.3)
		way.reverse()
		_along(tw2, s, [DOOR] + way, feet_to_center)
		tw2.tween_property(s, "modulate:a", 0.0, 0.4)
		tw2.tween_callback(_guest_done.bind(s))
	arrive_next = not arrive_next
	# yürürken hafif zıplama
	var bob = s.create_tween().set_loops()
	bob.tween_property(s, "offset:y", -3.0, 0.16)
	bob.tween_property(s, "offset:y", 0.0, 0.16)
	# konuşurken durur, sözü bitince yürür (Scripts/Managers/guests.gd)
	s.add_to_group("guests")
	s.set_meta("walk", [walk, bob])

func _along(tw: Tween, s: Sprite2D, points: Array, lift: Vector2):
	for i in range(1, points.size()):
		tw.tween_property(s, "position", points[i] + lift, points[i - 1].distance_to(points[i]) / 55.0)

func _guest_done(s: Sprite2D):
	guests_alive -= 1
	s.queue_free()

func _on_timer_tick():
	uretim_yap()
	misafir_yuru()

# Tek turda islenen bira sayisi: 2 + taverna seviyesi (darbogazi acar)
func batch_size() -> int:
	return GameManager.beer_batch()

func uretim_yap():
	for i in batch_size():
		uretim_tek()

func uretim_tek():
	if GameManager.can_brew(wheat_per_beer):
		# Buğdayı harca
		GameManager.add_resource("wheat", -wheat_per_beer)
		
		# Birayı depola (Tavernanın içinde)
		GameManager.add_resource("beer", 1)
		#print("🍺 Bira üretildi! Stok: " + str(GameManager.resources["beer"]))
		
		# Efekt: Taverna hafifçe zıplasın (Çalışıyor hissi)
		var tween = create_tween()
		tween.tween_property($Sprite2D, "scale", Vector2(0.55, 0.45), 0.1) # Ezil
		tween.tween_property($Sprite2D, "scale", Vector2(0.5, 0.5), 0.1) # Düzel
	else:
		# print("Yetersiz buğday...") # Konsolu kirletmemek için kapalı
		pass

# Bira yalnız siparişle satılır; kapıda gidip gelenler görüntüdür
func misafir_yuru():
	if GameManager.is_evening():
		# sabaha az kala yeni müşteri yola çıkmaz
		if GameManager.week_progress() < 0.93:
			for i in 1 + int(GameManager.tavern_level >= 3):
				spawn_guest(true)
	elif randf() < 0.6:
		spawn_guest()

# Masa ödedi: kapıda altın kıvılcımı
func _on_order(kind: String, order: Dictionary):
	if kind == "done":
		FXLib.burst(self, Vector2(83, 50), Color(1.0, 0.85, 0.3, 0.95), 5 + order["qty"] * 2, 70.0, 0.2)
