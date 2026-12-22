extends CharacterBody2D
const FXLib = preload("res://Scripts/FX/fx.gd")

# -- DURUMLAR --
enum State { IDLE, MOVING, HARVESTING, RETURNING }
var current_state = State.IDLE

# -- AYARLAR --
var speed = 100
var target_position = Vector2.ZERO
var target_tree = null # Hedeflenen kaynak (Ağaç, Taş vb.)
var home_base = null   # Ev (Taverna)

# -- MESLEK SİSTEMİ --
# Editörden seçilebilir: İşçinin görevi ne?
@export_enum("none", "wood", "stone", "wheat") var assigned_job = "none"

# -- HAFIZA VE GÖRSEL --
var tasinan_kaynak_turu = ""
var tasinan_miktar = 0
var bekleyen_kaynak = null   # eli doluyken verilen emir: önce teslim, sonra buraya
@onready var carried_item_sprite = $CarriedItem

const JOB_TEXTURES = {
	"wood": "res://Assets/Art/Hi/worker_wood.png",
	"wheat": "res://Assets/Art/Hi/worker_wheat.png",
	"stone": "res://Assets/Art/Hi/worker_stone.png",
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
			pass
			
		State.MOVING:
			move_and_check_arrival(target_position, delta, "target")

		State.RETURNING:
			if home_base:
				var kapi_onu = home_base.global_position + Vector2(0, 20)
				
				move_and_check_arrival(kapi_onu, delta, "base")

		State.HARVESTING:
			pass # (Burada vurma animasyonu oynatılabilir)

	# --- GÖRSEL CİLA (Sallanma Animasyonu) ---
	# Eğer yürüyorsa sağa sola yatsın (Waddle effect)
	if current_state == State.MOVING or current_state == State.RETURNING:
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
	if place == "target" and tasinan_miktar > 0:
		current_state = State.RETURNING   # eli dolu yürütüldü: yükü kaybetmeden eve
	elif place == "target":
		# Kaynağa vardık
		if is_instance_valid(target_tree):
			# Kaynağın türünü öğren
			var tur = target_tree.resource_type
			
			current_state = State.HARVESTING
			var alinan = target_tree.harvest(1 + GameManager.tool_level)
			
			if alinan > 0:
				# Kaynağı aldım
				tasinan_kaynak_turu = tur
				tasinan_miktar = alinan
				
				# Yükü görselleştir
				if carried_item_sprite:
					carried_item_sprite.visible = true
					# (İstersen burada textura'yı kaynağa göre değiştirebilirsin)
				
				var fx_col = {"wood": Color(0.62, 0.42, 0.22, 0.9), "stone": Color(0.72, 0.72, 0.75, 0.9), "wheat": Color(0.98, 0.84, 0.35, 0.9)}.get(tur, Color(1, 1, 1, 0.8))
				FXLib.burst(get_parent(), position + Vector2(70, 95), fx_col, 7)
				#print("🎒 " + tur + " alındı. Eve dönüyorum.")
				current_state = State.RETURNING
			else:
				# Kaynak bitmiş, yenisini ara
				find_and_go_to_resource()
		else:
			# Hedef yok olmuş, yenisini ara
			find_and_go_to_resource()

	elif place == "base":
		# Eve vardık
		if tasinan_kaynak_turu != "":
			var toplam = tasinan_miktar + GameManager.delivery_bonus.get(tasinan_kaynak_turu, 0)
			GameManager.add_resource(tasinan_kaynak_turu, toplam)
			yuzen_yazi("+" + str(toplam) + " " + tasinan_kaynak_turu)
			#print("💰 " + tasinan_kaynak_turu + " depoya eklendi.")
		
		# Yükü indir
		if carried_item_sprite:
			carried_item_sprite.visible = false
		tasinan_kaynak_turu = ""
		tasinan_miktar = 0
		
		# Döngü: Mesleğim varsa tekrar işe dön
		if is_instance_valid(bekleyen_kaynak):
			go_harvest(bekleyen_kaynak)
			bekleyen_kaynak = null
		elif assigned_job != "none":
			find_and_go_to_resource()
		else:
			current_state = State.IDLE

# -- ZEKA: En Yakın Kaynağı Bul --
func find_and_go_to_resource():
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
			get_tree().create_timer(1.5).timeout.connect(_retry_job)

# -- EMİRLER --
func go_harvest(resource_node):
	if tasinan_miktar > 0:
		bekleyen_kaynak = resource_node
		current_state = State.RETURNING
		return
	target_tree = resource_node
	# Görsel ayar: Kaynağın biraz altına (+40) git ki önünde dur
	target_position = resource_node.global_position + Vector2(0, 50) 
	current_state = State.MOVING

func move_to(pos: Vector2):
	target_position = pos
	target_tree = null
	bekleyen_kaynak = null
	current_state = State.MOVING

# Teslimatta yukari suzulup kaybolan yazi
func yuzen_yazi(metin: String):
	var l = Label.new()
	l.text = metin
	l.add_theme_font_size_override("font_size", 18)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	l.global_position = global_position + Vector2(-20, -60)
	l.z_index = 100
	get_parent().add_child(l)
	var tw = l.create_tween()
	tw.set_parallel(true)
	tw.tween_property(l, "position:y", l.position.y - 40, 0.9)
	tw.tween_property(l, "modulate:a", 0.0, 0.9)
	tw.chain().tween_callback(l.queue_free)

func _retry_job():
	if is_inside_tree() and current_state == State.IDLE and assigned_job != "none":
		find_and_go_to_resource()
