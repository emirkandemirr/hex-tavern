extends Camera2D

# Ayarlar
var move_speed = 600  # Gezinme hızı
var zoom_speed = 0.1  # Yakınlaşma hızı
var min_zoom = 0.5    # En uzak (Kuş bakışı)
var max_zoom = 3.0    # En yakın (Detay)

func _process(delta):
	# 1. HAREKET (WASD veya Ok Tuşları)
	var input_dir = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	position += input_dir * move_speed * delta

	# 2. ZOOM (Mouse Tekerleği) - Godot'nun Input Map'ine girmeden hızlı yol:
	if Input.is_action_just_released("ui_text_scroll_up"): # Tekerlek Yukarı (Bazen tuş atamak gerekir)
		zoom_yap(zoom_speed)
	elif Input.is_action_just_released("ui_text_scroll_down"): # Tekerlek Aşağı
		zoom_yap(-zoom_speed)

# Input Event ile daha garanti Zoom (Tekerlek için)
func _unhandled_input(event):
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
