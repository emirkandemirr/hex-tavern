extends RefCounted
# Ortak arayüz teması: koyu ahşap panel + altın çerçeve (palet: art/palette.json ile uyumlu)

const WOOD_DARK := Color("3a281b")
const WOOD_MID := Color("5a3d27")
const WOOD_PRESSED := Color("261910")
const GOLD := Color("d9a24a")
const GOLD_LIGHT := Color("ffd27a")
const CREAM := Color("fff1cf")
const OUTLINE := Color("1b0f08")


static func box(bg: Color, border: Color, radius: int = 14, border_w: int = 3, shadow: bool = true) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(border_w)
	s.set_corner_radius_all(radius)
	s.content_margin_left = 16
	s.content_margin_right = 16
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	s.anti_aliasing = true
	if shadow:
		s.shadow_color = Color(0, 0, 0, 0.45)
		s.shadow_size = 6
		s.shadow_offset = Vector2(0, 3)
	return s


static func panel(p: Control, alpha: float = 0.82) -> void:
	var bg := WOOD_DARK
	bg.a = alpha
	p.add_theme_stylebox_override("panel", box(bg, GOLD, 18, 3))


static func button(b: Button, font_size: int = 18) -> void:
	var n := box(WOOD_DARK, GOLD)
	var h := box(WOOD_MID, GOLD_LIGHT)
	var pr := box(WOOD_PRESSED, GOLD, 14, 3, false)
	pr.content_margin_top = 11  # basılınca hafif çöker
	pr.content_margin_bottom = 5
	var d := box(Color(0.2, 0.2, 0.2, 0.8), Color(0.45, 0.45, 0.45))
	b.add_theme_stylebox_override("normal", n)
	b.add_theme_stylebox_override("hover", h)
	b.add_theme_stylebox_override("pressed", pr)
	b.add_theme_stylebox_override("disabled", d)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(c, CREAM)
	b.add_theme_color_override("font_disabled_color", Color(CREAM, 0.8))   # gri zeminde okunur kalsın
	b.add_theme_color_override("font_outline_color", OUTLINE)
	b.add_theme_constant_override("outline_size", 5)
	b.add_theme_font_size_override("font_size", font_size)
	b.add_theme_constant_override("h_separation", 12)
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


static func label(l: Label, font_size: int = 22) -> void:
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", CREAM)
	l.add_theme_color_override("font_outline_color", OUTLINE)
	l.add_theme_constant_override("outline_size", 6)


static func progress(p: ProgressBar) -> void:
	var bg := box(Color(0, 0, 0, 0.45), Color(0, 0, 0, 0), 6, 0, false)
	var fg := box(GOLD, Color(0, 0, 0, 0), 6, 0, false)
	p.add_theme_stylebox_override("background", bg)
	p.add_theme_stylebox_override("fill", fg)
	p.show_percentage = false
	p.custom_minimum_size = Vector2(0, 12)


# ---- main ve bildirim köprüsü: düğüm yoksa (test, henüz eklenmemiş) sessizce geçer ----
static func sfx(from: Node, id: String, volume_db: float = -6.0) -> void:
	var main := from.get_tree().current_scene
	if main != null and main.has_method("play_sfx"):
		main.play_sfx(id, volume_db)

static func notify(from: Node, text: String, kind: String = "bilgi") -> void:
	var t := from.get_parent().get_node_or_null("Tips")
	if t != null and t.has_method("notify"):
		t.notify(text, kind)


# Fare üstüne gelince hafif büyüme (merkezden)
static func hover_pop(c: Control, amount: float = 1.06) -> void:
	c.resized.connect(func(): c.pivot_offset = c.size / 2.0)
	c.pivot_offset = c.size / 2.0
	c.mouse_entered.connect(func():
		var t := c.create_tween()
		t.tween_property(c, "scale", Vector2(amount, amount), 0.1))
	c.mouse_exited.connect(func():
		var t := c.create_tween()
		t.tween_property(c, "scale", Vector2.ONE, 0.1))


# ---- Rozet: tüm ikonlar aynı yuvarlak ahşap-altın rozet üzerinde (tek görsel dil) ----
static var _badge_base: Image

static func _base_disc(size: int) -> Image:
	if _badge_base == null:
		var g := Gradient.new()
		var offs := PackedFloat32Array([0.0, 0.78, 0.80, 0.83, 0.93, 0.95, 0.985, 1.0])
		var cols := PackedColorArray([
			Color("6a4a30"), Color("3a281b"), Color("8a6228"), Color("d9a24a"),
			Color("f2c46a"), Color("8a6228"), Color("1b0f08"), Color(0.1, 0.06, 0.03, 0.0)])
		g.offsets = offs
		g.colors = cols
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		t.width = 192
		t.height = 192
		_badge_base = t.get_image()
		_badge_base.convert(Image.FORMAT_RGBA8)
	var img: Image = _badge_base.duplicate()
	if size != 192:
		img.resize(size, size, Image.INTERPOLATE_LANCZOS)
	return img

# icon'un dolu bölgesini kırpıp rozetin ortasına (içeriğin ~%64'ü) yerleştirir
static func badge(tex: Texture2D, size: int = 96, fill: float = 0.64, inset: float = 0.0) -> Texture2D:
	var dsz := int(round(size * (1.0 - inset)))
	var disc := _base_disc(size)
	if inset > 0.0:
		var canvas := Image.create(size, size, false, Image.FORMAT_RGBA8)
		var d2 := _base_disc(dsz)
		canvas.blend_rect(d2, Rect2i(0, 0, dsz, dsz), Vector2i((size - dsz) / 2, (size - dsz) / 2))
		disc = canvas
	if tex == null:
		return ImageTexture.create_from_image(disc)
	var src := tex.get_image()
	if src.is_compressed():
		src.decompress()
	src.convert(Image.FORMAT_RGBA8)
	var r := src.get_used_rect()
	if r.size.x <= 0 or r.size.y <= 0:
		return ImageTexture.create_from_image(disc)
	src = src.get_region(r)
	var m := float(dsz) * fill
	var k := m / float(maxi(src.get_width(), src.get_height()))
	var w := maxi(1, int(round(src.get_width() * k)))
	var h := maxi(1, int(round(src.get_height() * k)))
	src.resize(w, h, Image.INTERPOLATE_LANCZOS)
	disc.blend_rect(src, Rect2i(0, 0, w, h), Vector2i((size - w) / 2, (size - h) / 2))
	return ImageTexture.create_from_image(disc)
