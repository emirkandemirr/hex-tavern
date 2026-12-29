extends Node2D
# Mevsimin havası: ilkbaharda taç yaprağı, sonbaharda yaprak, kışın kar. Yazın boş (akşam ateş böcekleri var).
# Görünen alanın üstünden süzülür; zemini season_palette.gd boyar. Renkler art/palette.json'dan.

const KINDS := {
	"spring": {"amount": 26, "life": 9.0, "fall": 42.0, "size": [1.1, 1.7], "spin": 70.0, "colors": ["f2efe0", "e3b58a", "e8d8b0"]},
	"autumn": {"amount": 34, "life": 8.0, "fall": 55.0, "size": [1.5, 2.4], "spin": 110.0, "colors": ["d9b94a", "9a3f2b", "c98b50"]},
	"winter": {"amount": 190, "life": 9.0, "fall": 60.0, "size": [0.2, 0.46], "spin": 0.0, "colors": ["f2efe0", "d9d9d9"]},
}

var parts := {}               # mevsim -> CPUParticles2D
var shown := ""

static var _leaf: ImageTexture


# Küçük eşkenar dörtgen: low-poly yaprak
static func leaf_tex() -> Texture2D:
	if _leaf == null:
		var img := Image.create_empty(14, 8, false, Image.FORMAT_RGBA8)
		for x in 14:
			for y in 8:
				if absf(x - 6.5) / 7.0 + absf(y - 3.5) / 4.0 <= 1.0:
					img.set_pixel(x, y, Color.WHITE if y < 4 else Color(0.86, 0.86, 0.86))
		_leaf = ImageTexture.create_from_image(img)
	return _leaf


func _make(id: String) -> CPUParticles2D:
	var k: Dictionary = KINDS[id]
	var p := CPUParticles2D.new()
	p.texture = preload("res://Scripts/FX/fx.gd").soft_tex() if id == "winter" else leaf_tex()
	p.amount = k["amount"]
	p.lifetime = k["life"]
	p.preprocess = k["life"]
	p.local_coords = false          # kamera kayınca taneler dünyada kalır
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.direction = Vector2(0.35, 1)
	p.spread = 16.0
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = k["fall"] * 0.7
	p.initial_velocity_max = k["fall"] * 1.2
	p.angle_max = 360.0
	p.angular_velocity_min = -k["spin"]
	p.angular_velocity_max = k["spin"]
	p.scale_amount_min = k["size"][0]
	p.scale_amount_max = k["size"][1]
	var hues := Gradient.new()
	hues.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	hues.offsets = PackedFloat32Array(range(k["colors"].size()).map(func(i): return float(i) / k["colors"].size()))
	hues.colors = PackedColorArray(k["colors"].map(func(c): return Color(c)))
	p.color_initial_ramp = hues
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.15, 0.8, 1.0])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0.9), Color(1, 1, 1, 0.9), Color(1, 1, 1, 0)])
	p.color_ramp = fade
	add_child(p)
	return p


func _process(_dt: float):
	visible = get_tree().current_scene == null or get_tree().current_scene.get("inside") != true      # salona kar yağmaz
	var id: String = GameManager.seasons.now() if GameManager.seasons.on else ""
	if id != shown:
		if parts.has(shown): parts[shown].emitting = false      # havadakiler inip biter
		shown = id
		if KINDS.has(id):
			if not parts.has(id): parts[id] = _make(id)
			parts[id].emitting = true
	if KINDS.has(shown):
		var view: Rect2 = get_canvas_transform().affine_inverse() * get_viewport_rect()
		parts[shown].position = view.get_center() - Vector2(0, view.size.y * 0.15)
		parts[shown].emission_rect_extents = view.size * Vector2(0.55, 0.5)
