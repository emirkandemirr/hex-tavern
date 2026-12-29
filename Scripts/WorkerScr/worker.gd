extends CharacterBody2D
const FXLib = preload("res://Scripts/FX/fx.gd")
const FloatText = preload("res://Scripts/WorkerScr/float_text.gd")

# -- DURUMLAR --
enum State { IDLE, MOVING, HARVESTING, RETURNING, HOMING, RESTING }      # akşam: tavernaya yürür, içeride kalır
var current_state = State.IDLE

# -- AYARLAR --
var speed = 150
var target_position = Vector2.ZERO
var target_tree = null # Hedeflenen kaynak (Ağaç, Taş vb.)
var home_base = null   # Ev (Taverna)
var depo = null        # Yükün gideceği yapı: kaynağın yapısı, yoksa taverna
var toplama = 0.0      # kaynak başında kalan süre
var toplanan = 0       # süre dolunca ele geçecek miktar

# -- MESLEK SİSTEMİ --
# Editörden seçilebilir: İşçinin görevi ne?
@export_enum("none", "wood", "stone", "wheat", "fish", "game", "grape", "garson") var assigned_job = "none"

# Boşta: işi yok, tavernada bekler, bedavaya yeni iş alır (main.gd işçi menüsü). "none" ile karışmaz, kayda yazılır.
const BOSTA = "bos"

# Garson içeride çalışır (GameManager.tick_waiters): haritada görünmez, boştaki gibi tavernadadır
const GARSON = "garson"

# Şantiyedeki işçi (GameManager.work): işi durur, şantiyeye yürür. INF = şantiyede değil
var santiye := Vector2.INF

func bosta() -> bool:
	return santiye != Vector2.INF or assigned_job in [BOSTA, GARSON] or GameManager.on_break(assigned_job)

# İş değişir; eldeki yük ya da yarım toplama önce teslim edilir
func is_ver(meslek: String):
	assigned_job = meslek
	bekleyen_kaynak = null
	if JOB_TEXTURES.has(meslek):
		$Sprite2D.texture = load(JOB_TEXTURES[meslek])
	if tasinan_miktar > 0 or current_state in [State.HARVESTING, State.RETURNING]:
		return
	if bosta() or GameManager.is_evening():
		if current_state != State.RESTING:
			eve_don()
	else:
		sabah()

func santiyeye(yer: Vector2):
	if santiye == yer:
		return
	santiye = yer
	if yer == Vector2.INF or tasinan_miktar > 0 or current_state in [State.HARVESTING, State.RETURNING]:
		return
	visible = true
	eve_don()

# -- HAFIZA VE GÖRSEL --
var tasinan_kaynak_turu = ""
var tasinan_miktar = 0
var bekleyen_kaynak = null   # eli doluyken verilen emir: önce teslim, sonra buraya
@onready var carried_item_sprite = $CarriedItem

const JOB_TEXTURES = {
	"wood": "res://Assets/Art/Hi/worker_wood.png",
	"wheat": "res://Assets/Art/Hi/worker_wheat.png",
	"stone": "res://Assets/Art/Hi/worker_stone.png",
	"fish": "res://Assets/Art/Hi/worker_fish.png",
	"game": "res://Assets/Art/Hi/worker_game.png",
	"grape": "res://Assets/Art/Hi/worker_grape.png",
}

func _ready():
	# Mesleğe göre görünüm (none -> oduncu)
	$Sprite2D.texture = load(JOB_TEXTURES.get(assigned_job, JOB_TEXTURES["wood"]))
	# 1. Evi (Tavernayı) bul
	var bases = get_tree().get_nodes_in_group("base")
	if bases.size() > 0:
		home_base = bases[0]
	
	# 2. Başlangıçta eli boş olsun
	if carried_item_sprite:
		carried_item_sprite.visible = false
	
	# 3. Eğer doğuştan bir mesleği varsa, hemen iş aramaya başla
	if assigned_job != "none":
		find_and_go_to_resource()

func _physics_process(delta):
	# --- DURUM MAKİNESİ (Mantık) ---
	match current_state:
		State.IDLE:
			if GameManager.is_evening() or bosta():
				eve_don()

		State.HOMING:
			if not GameManager.is_evening() and not bosta():
				sabah()
			else:
				move_and_check_arrival(teslim_noktasi(home_base) if santiye == Vector2.INF else santiye, delta, "home")

		State.RESTING:
			# hepsi aynı anda kapıdan çıkmasın
			if not bosta() and not GameManager.is_evening() and GameManager.week_time >= get_index() % 24 * 0.12:
				sabah()

		State.MOVING:
			if GameManager.is_evening() and tasinan_miktar == 0:
				eve_don()
				return
			move_and_check_arrival(target_position, delta, "target")

		State.RETURNING:
			if not is_instance_valid(depo):
				depo_sec(global_position)
			if depo:
				move_and_check_arrival(teslim_noktasi(depo), delta, "base")

		State.HARVESTING:
			toplama -= delta
			if toplama <= 0.0:
				yuku_al()

	# --- GÖRSEL CİLA (Sallanma Animasyonu) ---
	# Eğer yürüyorsa sağa sola yatsın (Waddle effect)
	if current_state in [State.MOVING, State.RETURNING, State.HOMING]:
		var sallanma_acisi = sin(Time.get_ticks_msec() * 0.015) * 10
		if has_node("Sprite2D"):
			$Sprite2D.rotation_degrees = sallanma_acisi
	else:
		# Duruyorsa düzelsin
		if has_node("Sprite2D"):
			$Sprite2D.rotation_degrees = 0

# Hareketi yöneten yardımcı fonksiyon
func move_and_check_arrival(target, delta, destination_type):
	var current_pos = global_position
	var new_pos = current_pos.move_toward(target, speed * delta)
	global_position = new_pos
	
	# Hedefe vardık mı? (Mesafe 5 pikselden azsa)
	if current_pos.distance_to(target) < 5.0:
		on_arrival(destination_type)

# Varış Mantığı
func on_arrival(place):
	if place == "home":
		current_state = State.RESTING
		visible = false
	elif place == "target" and tasinan_miktar > 0:
		current_state = State.RETURNING   # eli dolu yürütüldü: yükü kaybetmeden eve
	elif place == "target":
		# Kaynağa vardık
		if is_instance_valid(target_tree):
			# Miktar varışta ayrılır (başkası kapmasın), toplama süresi dolunca ele geçer
			toplanan = target_tree.harvest(1 + GameManager.tool_level)
			if toplanan > 0:
				toplama = GameManager.harvest_time(target_tree.resource_type)
				current_state = State.HARVESTING
			else:
				# Kaynak bitmiş, yenisini ara
				find_and_go_to_resource()
		else:
			# Hedef yok olmuş, yenisini ara
			find_and_go_to_resource()

	elif place == "base":
		# Eve vardık
		if tasinan_kaynak_turu != "":
			if not is_instance_valid(depo):
				depo_sec(global_position)
			var toplam = tasinan_miktar + int(depo.get_meta("bonus", 0))   # komşu bonusu: main.gd refresh_bonuses
			toplam += int(GameManager.perk == "bounty")
			toplam = GameManager.seasons.yield_of(tasinan_kaynak_turu, toplam)
			GameManager.add_resource(tasinan_kaynak_turu, toplam)
			if toplam > 0: FloatText.over(depo, "+%d %s" % [toplam, GameManager.RES_TR[tasinan_kaynak_turu]])
		depo = null
		
		# Yükü indir
		if carried_item_sprite:
			carried_item_sprite.visible = false
		tasinan_kaynak_turu = ""
		tasinan_miktar = 0
		
		# Döngü: Mesleğim varsa tekrar işe dön
		if GameManager.is_evening() or bosta():
			eve_don()
		elif is_instance_valid(bekleyen_kaynak):
			go_harvest(bekleyen_kaynak)
			bekleyen_kaynak = null
		elif assigned_job != "none":
			find_and_go_to_resource()
		else:
			current_state = State.IDLE

# Akşam: iş biter, işçi tavernaya girer
func eve_don():
	if home_base == null:
		return
	target_tree = null
	bekleyen_kaynak = null
	current_state = State.HOMING

func sabah():
	visible = true
	current_state = State.IDLE
	if assigned_job != "none":
		find_and_go_to_resource()

func yuku_al():
	tasinan_kaynak_turu = target_tree.resource_type
	tasinan_miktar = toplanan
	toplanan = 0
	carried_item_sprite.visible = true
	var fx_col = {"wood": Color(0.62, 0.42, 0.22, 0.9), "stone": Color(0.72, 0.72, 0.75, 0.9), "wheat": Color(0.98, 0.84, 0.35, 0.9),
		"fish": Color(0.72, 0.8, 0.85, 0.9), "game": Color(0.62, 0.36, 0.24, 0.9), "grape": Color(0.47, 0.27, 0.51, 0.9)}[tasinan_kaynak_turu]
	FXLib.burst(get_parent(), position + Vector2(70, 95), fx_col, 7)
	depo_sec(target_tree.global_position)
	current_state = State.RETURNING

# Verilen yere en yakın uygun yapı; o türün yapısı yoksa taverna
func depo_sec(yer: Vector2):
	depo = home_base
	var en_kisa = INF
	for b in get_tree().get_nodes_in_group("depot_" + tasinan_kaynak_turu):
		var mesafe = b.global_position.distance_to(yer)
		if mesafe < en_kisa:
			en_kisa = mesafe
			depo = b

func teslim_noktasi(yapi: Node2D) -> Vector2:
	return yapi.global_position + (GameManager.DOOR if yapi == home_base else GameManager.DEPOT_DOOR)

# -- ZEKA: En Yakın Kaynağı Bul --
func find_and_go_to_resource():
	if GameManager.is_evening() or bosta():
		eve_don()
		return
	var kaynaklar = get_tree().get_nodes_in_group("resources")
	var en_yakin_kaynak = null
	var en_kisa_mesafe = 999999.0
	
	for kaynak in kaynaklar:
		# 1. Mesleğime uygun mu?
		if kaynak.resource_type == assigned_job:
			# 2. Kaynak bitmemiş mi?
			if kaynak.amount_left > 0:
				var mesafe = global_position.distance_to(kaynak.global_position)
				if mesafe < en_kisa_mesafe:
					en_kisa_mesafe = mesafe
					en_yakin_kaynak = kaynak
	
	if en_yakin_kaynak != null:
		go_harvest(en_yakin_kaynak)
	else:
		# Kaynak tukenmis olabilir (yenilenir): bosta kalma, 1.5 sn sonra tekrar ara
		current_state = State.IDLE
		if assigned_job != "none":
			get_tree().create_timer(1.5, false).timeout.connect(_retry_job)

# Kayıttan dönen yük: işçi doğrudan teslimata gider
func yuk_ver(tur: String, miktar: int):
	if miktar <= 0 or not JOB_TEXTURES.has(tur):
		return
	tasinan_kaynak_turu = tur
	tasinan_miktar = miktar
	carried_item_sprite.visible = true
	visible = true
	current_state = State.RETURNING

# -- EMİRLER --
func go_harvest(resource_node):
	if GameManager.is_evening() or bosta():
		return
	if current_state == State.HARVESTING:   # yarım iş bitsin, ayrılan miktar kaybolmasın
		yuku_al()
	if tasinan_miktar > 0:
		bekleyen_kaynak = resource_node
		current_state = State.RETURNING
		return
	target_tree = resource_node
	# Görsel ayar: Kaynağın biraz altına (+40) git ki önünde dur
	target_position = resource_node.global_position + Vector2(0, 50) 
	current_state = State.MOVING

func move_to(pos: Vector2):
	if GameManager.is_evening() or bosta():
		return
	if current_state == State.HARVESTING:
		yuku_al()
	target_position = pos
	target_tree = null
	bekleyen_kaynak = null
	current_state = State.MOVING

func _retry_job():
	if is_inside_tree() and current_state == State.IDLE and assigned_job != "none":
		find_and_go_to_resource()
