extends Node2D

@export_enum("wood", "stone", "wheat") var resource_type = "wood"

# Maksimum kapasite (Büyüyünce buna dönecek)
var max_amount = 10
@export var amount_left: int = 10

# Fare kontrolü
var fare_uzerimde_mi = false

# Görsel referansı
@onready var sprite = $Sprite2D
@onready var base_scale: Vector2 = $Sprite2D.scale

# Odun ağaçları iki katman: zemin+gölge (sabit) ve taç (rüzgarda sallanır)
const TREE_VARIANTS = ["tree", "tree_b", "tree_c", "tree_d"]

@onready var crown: Sprite2D = get_node_or_null("Sprite2D/Crown")

func _ready():
	# Odun kaynaklarında konuma göre ağaç çeşidi (her açılışta aynı)
	if resource_type == "wood":
		var idx = int(abs(position.x * 7.0 + position.y * 13.0)) % TREE_VARIANTS.size()
		sprite.texture = load("res://Assets/Art/Hi/%s_ground.png" % TREE_VARIANTS[idx])
		crown.texture = load("res://Assets/Art/Hi/%s_top.png" % TREE_VARIANTS[idx])
		crown.visible = true
		start_wind_sway()
	if has_node("Hitbox"):
		$Hitbox.mouse_entered.connect(func(): fare_uzerimde_mi = true)
		$Hitbox.mouse_exited.connect(func(): fare_uzerimde_mi = false)

func harvest(amount_to_take: int):
	# Eğer kaynak varsa ver
	if amount_left > 0:
		amount_to_take = mini(amount_to_take, amount_left)   # kalandan fazlası çıkmaz
		amount_left -= amount_to_take
		
		# Görsel Efekt: Sallanma
		sallanma_efekti()
		
		# Bitti mi?
		if amount_left <= 0:
			tukenme_efekti()
			
		return amount_to_take
	else:
		return 0

# Rüzgar: tacı yatay eğ (skew); taban sabit kalır. Her ağacın hızı/fazı farklı.
func start_wind_sway():
	var amp = randf_range(0.04, 0.07)
	var dur = randf_range(1.8, 2.8)
	crown.skew = randf_range(-amp, amp)
	var tw = create_tween().set_loops()
	tw.tween_property(crown, "skew", amp, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(crown, "skew", -amp, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func sallanma_efekti():
	# Hasat sarsıntısı: taç varsa yalnız taç, yoksa tüm sprite
	var hedef: Node2D = crown if (crown != null and crown.visible) else sprite
	var tween = create_tween()
	tween.tween_property(hedef, "rotation_degrees", 5, 0.05)
	tween.tween_property(hedef, "rotation_degrees", -5, 0.05)
	tween.tween_property(hedef, "rotation_degrees", 0, 0.05)

# -- YENİ: TÜKENME VE YENİLENME --
func tukenme_efekti():
	#print(resource_type + " tükendi! Yenilenme süreci başlıyor...")
	
	get_tree().call_group("tips", "tip", "tukendi")
	# 1. Görseli değiştir (Şeffaflaştır veya Kütük yap)
	# (İstersen buraya 'kütük.png' yükleme kodu da yazabiliriz)
	sprite.modulate = Color(0.5, 0.5, 0.5, 0.5) # Gri ve yarı şeffaf yap
	
	# 2. Yenilenme Zamanlayıcısı Kur (Kodla Timer yaratıyoruz)
	var timer = get_tree().create_timer(5.0) # 5 Saniye sonra büyü
	timer.timeout.connect(yenilen)

func yenilen():
	#print(resource_type + " yeniden büyüdü!")
	
	# Kapasiteyi doldur
	amount_left = max_amount
	
	# Görseli düzelt (Eski parlak haline dön)
	sprite.modulate = Color(1, 1, 1, 1)
	
	# Büyüme efekti (Pop-up)
	sprite.scale = Vector2(0, 0)
	var tween = create_tween()
	tween.tween_property(sprite, "scale", base_scale, 0.5).set_trans(Tween.TRANS_BOUNCE)
