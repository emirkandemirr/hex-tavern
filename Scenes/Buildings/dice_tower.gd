extends Node2D

# Sahnedeki parçalara erişim
@onready var label = $Label
@onready var timer = $Timer

func _ready():
	# Kuleler aynı anda başlamasın diye rastgele bir hız belirliyoruz (2-4 sn).
	randomize()
	timer.wait_time = randf_range(2.0, 4.0)
	timer.start()
	label.pivot_offset = label.size / 2.0

func _on_timer_timeout():
	zar_at()

# İki zar at (2-12; 7 en sık, 2 ve 12 en nadir) ve herkese bildir.
# Kaynak hücrelerdeki zar jetonları (resource_token.gd) eşleşirse bonus verir.
func zar_at():
	var said = GameManager.stories.take_call()      # Rıza'nın hikâyesi: oyuncunun söylettiği sayı
	var toplam = said if said > 0 else randi_range(1, 6) + randi_range(1, 6)
	label.text = str(toplam)
	var tw = create_tween()
	tw.tween_property(label, "scale", Vector2(1.6, 1.6), 0.08)
	tw.tween_property(label, "scale", Vector2.ONE, 0.18)
	GameManager.zar_sonucu_islesin(toplam, said > 0)
