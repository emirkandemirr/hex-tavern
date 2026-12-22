extends RefCounted
# Hafif parçacık efektleri (CPUParticles2D). Tek paylaşılan yumuşak daire dokusu.

static var _soft: GradientTexture2D

static func soft_tex() -> Texture2D:
	if _soft == null:
		_soft = GradientTexture2D.new()
		_soft.fill = GradientTexture2D.FILL_RADIAL
		_soft.fill_from = Vector2(0.5, 0.5)
		_soft.fill_to = Vector2(1.0, 0.5)
		_soft.width = 48
		_soft.height = 48
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		_soft.gradient = g
	return _soft


# Sürekli duman (bacadan). parent: yapı düğümü, pos: yerel konum
static func smoke(parent: Node, pos: Vector2) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.texture = soft_tex()
	p.position = pos
	p.z_index = 5
	p.amount = 14
	p.lifetime = 2.6
	p.preprocess = 2.6
	p.direction = Vector2(0.25, -1)
	p.spread = 14.0
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = 14.0
	p.initial_velocity_max = 22.0
	p.scale_amount_min = 0.45
	p.scale_amount_max = 0.7
	var sc := Curve.new()
	sc.add_point(Vector2(0, 0.5))
	sc.add_point(Vector2(1, 1.9))
	p.scale_amount_curve = sc
	var grad := Gradient.new()
	grad.set_color(0, Color(0.85, 0.85, 0.85, 0.0))
	grad.add_point(0.2, Color(0.92, 0.92, 0.92, 0.75))
	grad.set_color(grad.get_point_count() - 1, Color(0.9, 0.9, 0.9, 0.0))
	p.color_ramp = grad
	parent.add_child(p)
	return p


# Konfeti (şölen kutlaması): palet renklerinde küçük kareler havaya saçılıp süzülür
static func confetti(parent: Node, pos: Vector2, count: int = 60) -> void:
	var p := CPUParticles2D.new()
	p.position = pos
	p.z_index = 25
	p.one_shot = true
	p.emitting = true
	p.explosiveness = 0.75
	p.amount = count
	p.lifetime = 2.4
	p.direction = Vector2(0, -1)
	p.spread = 50.0
	p.gravity = Vector2(0, 95)
	p.damping_min = 25.0
	p.damping_max = 45.0
	p.initial_velocity_min = 90.0
	p.initial_velocity_max = 190.0
	p.angle_max = 360.0
	p.angular_velocity_min = -260.0
	p.angular_velocity_max = 260.0
	p.scale_amount_min = 3.0
	p.scale_amount_max = 5.5
	var cols := Gradient.new()
	cols.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	cols.offsets = PackedFloat32Array([0.0, 0.3, 0.55, 0.8])
	cols.colors = PackedColorArray([Color("ffc850"), Color("bc5b43"), Color("fdecc5"), Color("8ec355")])
	p.color_initial_ramp = cols
	var fade := Gradient.new()
	fade.set_color(0, Color.WHITE)
	fade.add_point(0.75, Color.WHITE)
	fade.set_color(2, Color(1, 1, 1, 0))
	p.color_ramp = fade
	parent.add_child(p)
	p.finished.connect(p.queue_free)


# Tek seferlik patlama (hasat tozu, altın kıvılcımı)
static func burst(parent: Node, pos: Vector2, color: Color, count: int = 8, speed: float = 70.0, size: float = 0.32) -> void:
	var p := CPUParticles2D.new()
	p.texture = soft_tex()
	p.position = pos
	p.z_index = 20
	p.one_shot = true
	p.emitting = true
	p.explosiveness = 0.95
	p.amount = count
	p.lifetime = 0.6
	p.direction = Vector2(0, -1)
	p.spread = 70.0
	p.gravity = Vector2(0, 120)
	p.initial_velocity_min = speed * 0.6
	p.initial_velocity_max = speed
	p.scale_amount_min = size * 0.7
	p.scale_amount_max = size
	var grad := Gradient.new()
	grad.set_color(0, color)
	grad.set_color(1, Color(color.r, color.g, color.b, 0.0))
	p.color_ramp = grad
	parent.add_child(p)
	p.finished.connect(p.queue_free)
