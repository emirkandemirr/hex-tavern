extends Node2D
# Zar jetonu (Catan tarzı): 2 zarın toplamı jetondaki sayıya eşit olunca bağlı kaynak türünden bonus verir.
# hand_mode: elde taşınan jeton — fareyi izler, zar dinlemez.

const FXLib = preload("res://Scripts/FX/fx.gd")

var number: int = 6
var hand_mode := false

func _ready():
	z_index = 60
	if not hand_mode:
		GameManager.zar_atildi.connect(_on_roll)
	queue_redraw()

func _process(_delta):
	if hand_mode:
		position = get_global_mouse_position() + Vector2(34, -34)

func _draw():
	var hot = number == 6 or number == 8
	draw_circle(Vector2(1.5, 3.0), 22.0, Color(0, 0, 0, 0.35))
	draw_circle(Vector2.ZERO, 22.0, Color(0.36, 0.22, 0.10))
	draw_circle(Vector2.ZERO, 19.5, Color(0.97, 0.91, 0.74))
	var font = ThemeDB.fallback_font
	var txt = str(number)
	var fs = 24
	var sz = font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	var col = Color(0.78, 0.10, 0.10) if hot else Color(0.22, 0.13, 0.06)
	draw_string(font, Vector2(-sz.x / 2.0, 6.0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
	# olasılık noktaları (Catan'daki gibi): 6 ve 8 en sık
	var dots = 6 - abs(7 - number)
	var x0 = -(dots - 1) * 2.4
	for i in dots:
		draw_circle(Vector2(x0 + i * 4.8, 13.0), 1.5, col)

func _on_roll(n):
	if n != number:
		return
	var res = get_parent()
	var type = res.resource_type
	var gain = int(GameManager.TOKEN_BONUS * GameManager.perk_mult("token"))
	GameManager.add_resource(type, gain)
	# geri bildirim: sıçrama + kıvılcım + yüzen yazı
	var tw = create_tween()
	tw.tween_property(self, "scale", scale * 1.5, 0.12)
	tw.tween_property(self, "scale", scale, 0.2)
	var world = res.get_parent()
	var p = res.position + position * res.scale
	FXLib.burst(world, p, Color(1.0, 0.9, 0.4, 0.95), 8, 80.0, 0.25)
	var l = Label.new()
	l.text = "+%d %s" % [gain, type]
	l.add_theme_font_size_override("font_size", 20)
	l.add_theme_color_override("font_color", Color(1.0, 0.92, 0.55))
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	l.position = p + Vector2(-26, -34)
	l.z_index = 100
	world.add_child(l)
	var tw2 = l.create_tween()
	tw2.set_parallel(true)
	tw2.tween_property(l, "position:y", l.position.y - 44, 1.0)
	tw2.tween_property(l, "modulate:a", 0.0, 1.0)
	tw2.chain().tween_callback(l.queue_free)
