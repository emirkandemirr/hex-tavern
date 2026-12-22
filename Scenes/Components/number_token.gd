extends Node2D

@export_enum("gold", "wood", "wheat", "stone") var resource_type: String = "gold"
@export var target_number: int = 6
@export var amount: int = 1

@onready var label = $Label

# YENİ: Başlangıç boyutunu saklayacak bir değişken
var baslangic_boyutu: Vector2

func _ready():
	# Oyun başlarken editörde ayarladığın boyutu (0.5) hafızaya al
	baslangic_boyutu = scale
	
	label.text = str(target_number)
	
	# Renk ayarları (Mevcut kodun)
	if resource_type == "wood":
		label.modulate = Color.SADDLE_BROWN
	elif resource_type == "wheat":
		label.modulate = Color.GOLD
	
	GameManager.zar_atildi.connect(_on_zar_atildi)

func _on_zar_atildi(gelen_zar):
	if gelen_zar == target_number:
		GameManager.add_resource(resource_type, amount)
		efekt_oynat()

func efekt_oynat():
	var tween = create_tween()
	
	# YENİ: Sabit sayı yerine, başlangıç boyutunun 1.5 katına çık diyoruz
	var buyuk_boyut = baslangic_boyutu * 1.5
	
	tween.tween_property(self, "scale", buyuk_boyut, 0.1)
	
	# YENİ: Animasyon bitince hafızadaki başlangıç boyutuna (0.5) dön
	tween.tween_property(self, "scale", baslangic_boyutu, 0.1)
