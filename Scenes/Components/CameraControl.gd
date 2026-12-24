extends Camera2D

# Ayarlar
var move_speed = 600  # Gezinme hızı
var zoom_speed = 0.1  # Yakınlaşma hızı
var min_zoom = 0.5    # En uzak (Kuş bakışı)
var max_zoom = 3.0    # En yakın (Detay)
const MIN_POS := Vector2(12, 330)      # harita hücre merkezleri + üstte arayüz payı
const MAX_POS := Vector2(1650, 1096)
const TOP_UI := 190.0                  # kaynak kirişi + hafta çubuğu (ekran)
var reveal_tween: Tween
var room := Vector2.ZERO               # şehirde harita büyüyünce eklenen pay (main.refresh_fog)

# Çatısı (dünya y'si) üst arayüzün arkasında kalan yapı için yalnız gerektiği kadar yukarı kayar
func reveal(top_y: float):
	var y := top_y + (get_viewport_rect().size.y / 2.0 - TOP_UI) / zoom.y
	if y < position.y:
		if reveal_tween: reveal_tween.kill()
		reveal_tween = create_tween()
		reveal_tween.tween_property(self, "position:y", maxf(y, MIN_POS.y - room.y), 0.5).set_trans(Tween.TRANS_SINE)

# Tavernanın içindeyken harita bıraktığı yerde kalır
func _away() -> bool:
	return get_parent().get("inside") == true

func _process(delta):
	if _away():
		return
	# 1. HAREKET (WASD veya Ok Tuşları)
	var input_dir = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	position = (position + input_dir * move_speed * delta).clamp(MIN_POS - room, MAX_POS + room)

	# 2. ZOOM (Mouse Tekerleği) - Godot'nun Input Map'ine girmeden hızlı yol:
	if Input.is_action_just_released("ui_text_scroll_up"): # Tekerlek Yukarı (Bazen tuş atamak gerekir)
		zoom_yap(zoom_speed)
	elif Input.is_action_just_released("ui_text_scroll_down"): # Tekerlek Aşağı
		zoom_yap(-zoom_speed)

# Input Event ile daha garanti Zoom (Tekerlek için)
func _unhandled_input(event):
	if _away():
		return
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			zoom_yap(zoom_speed)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			zoom_yap(-zoom_speed)

func zoom_yap(miktar):
	# Mevcut zooma ekle
	var yeni_zoom = zoom.x + miktar
	# Sınırla (Clamp)
	yeni_zoom = clamp(yeni_zoom, min_zoom, max_zoom)
	# Uygula
	zoom = Vector2(yeni_zoom, yeni_zoom)
