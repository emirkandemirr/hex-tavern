extends Node2D
# Dünya ortamı: akşama doğru ateş böcekleri, gündüz ara sıra geçen kuş sürüsü.
# Yoğunluk GameManager.week_progress()'e bağlı (hafta = bir gün).

const FXLib = preload("res://Scripts/FX/fx.gd")

var flies: CPUParticles2D
var weather: Node2D         # mevsimin yaprağı ya da karı
var bird_timer := 18.0
var birds: Array = []   # {node, speed, phase}

func _ready():
	z_index = 40
	flies = CPUParticles2D.new()
	flies.texture = FXLib.soft_tex()
	var mat = CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	flies.material = mat
	flies.position = Vector2(850, 520)
	flies.amount = 26
	flies.lifetime = 5.0
	flies.preprocess = 5.0
	flies.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	flies.emission_rect_extents = Vector2(760, 420)
	flies.direction = Vector2(0, -1)
	flies.spread = 180.0
	flies.gravity = Vector2.ZERO
	flies.initial_velocity_min = 4.0
	flies.initial_velocity_max = 14.0
	flies.scale_amount_min = 0.09
	flies.scale_amount_max = 0.16
	var g = Gradient.new()
	g.set_color(0, Color(1.0, 0.9, 0.45, 0.0))
	g.add_point(0.25, Color(1.0, 0.9, 0.45, 0.9))
	g.add_point(0.75, Color(1.0, 0.85, 0.4, 0.9))
	g.set_color(1, Color(1.0, 0.85, 0.4, 0.0))
	flies.color_ramp = g
	flies.modulate.a = 0.0
	add_child(flies)
	weather = preload("res://Scripts/FX/weather.gd").new()
	add_child(weather)

func _process(delta):
	var p = GameManager.week_progress()
	# akşam: 0.62'den sonra belirir; şafakta (p<0.06) hafifçe kalır
	var night = clampf((p - 0.62) / 0.2, 0.0, 1.0)
	flies.modulate.a = night
	flies.emitting = night > 0.01 or flies.modulate.a > 0.01
	# kuşlar: gündüz
	bird_timer -= delta
	if bird_timer <= 0.0 and p > 0.1 and p < 0.7:
		bird_timer = randf_range(30.0, 55.0)
		spawn_birds()
	var right = maxf(view_rect().end.x + 150.0, 2300.0)
	for i in range(birds.size() - 1, -1, -1):
		var b = birds[i]
		b["node"].position.x += b["speed"] * delta
		b["node"].position.y += sin(Time.get_ticks_msec() / 900.0 + b["phase"]) * 4.0 * delta
		b["node"].queue_redraw()
		if b["node"].position.x > right:
			b["node"].queue_free()
			birds.remove_at(i)

# Kameranın o an gördüğü alan (dünya koordinatı)
func view_rect() -> Rect2:
	return get_canvas_transform().affine_inverse() * get_viewport_rect()

# Sürü, görünen alanın üst dörtte birinden geçer ve sol kenarının dışından girer
func spawn_birds():
	var view = view_rect()
	var y0 = view.position.y + view.size.y * randf_range(0.06, 0.25)
	var n = randi_range(3, 5)
	for k in n:
		var bn = Node2D.new()
		bn.set_script(preload("res://Scripts/FX/bird.gd"))
		bn.position = Vector2(view.position.x - 60 - k * 46, y0 + (k % 2) * 22 + randf_range(-8, 8))
		add_child(bn)
		birds.append({"node": bn, "speed": 90.0 + randf_range(-8, 8), "phase": randf() * 6.0})
