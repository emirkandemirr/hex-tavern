extends RefCounted
# Şölen ekranlarının ortak çizimleri: yıldız sırası, zar jetonu, kaynak rozeti

const UIStyle = preload("res://Scripts/UI/ui_style.gd")
const OK := Color("8ec355")
const SHORT := Color(1.0, 0.45, 0.45)

static var _icons := {}

static func icon(res: String, size: int) -> TextureRect:
	var key := "%s%d" % [res, size]
	if not _icons.has(key):
		_icons[key] = UIStyle.badge(load("res://Assets/Art/UI/kit/icon_%s.png" % res), size * 2)
	var t := TextureRect.new()
	t.texture = _icons[key]
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.custom_minimum_size = Vector2(size, size)
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


class Stars extends Control:
	var count := 1
	var px := 40.0

	func _init(n: int, size_px: float):
		count = n
		px = size_px
		custom_minimum_size = Vector2(px * (n + (n - 1) * 0.1), px)
		size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw():
		for i in count:
			var at := Vector2(px * (0.5 + i * 1.1), px * 0.53)
			draw_colored_polygon(_star(at, px * 0.54), UIStyle.OUTLINE)
			draw_colored_polygon(_star(at, px * 0.44), UIStyle.GOLD)
			draw_colored_polygon(_star(at - Vector2(0, px * 0.02), px * 0.33), UIStyle.GOLD_LIGHT)

	func _star(at: Vector2, r: float) -> PackedVector2Array:
		var pts := PackedVector2Array()
		for k in 10:
			pts.append(at + Vector2.UP.rotated(k * PI / 5.0) * (r if k % 2 == 0 else r * 0.5))
		return pts


# Haritadaki zar jetonunun (resource_token.gd) aynısı, arayüz için
class Token extends Control:
	var number := 6
	var px := 44.0

	func _init(n: int, size_px: float):
		number = n
		px = size_px
		custom_minimum_size = Vector2(px, px)
		size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		pivot_offset = Vector2(px, px) / 2.0
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw():
		var k := px / 44.0
		draw_set_transform(Vector2(px, px) / 2.0, 0.0, Vector2(k, k))
		draw_circle(Vector2(1.5, 3.0), 22.0, Color(0, 0, 0, 0.35))
		draw_circle(Vector2.ZERO, 22.0, Color(0.36, 0.22, 0.10))
		draw_circle(Vector2.ZERO, 19.5, Color(0.97, 0.91, 0.74))
		var col := Color(0.78, 0.10, 0.10) if number == 6 or number == 8 else Color(0.22, 0.13, 0.06)
		var font := ThemeDB.fallback_font
		var w := font.get_string_size(str(number), HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
		draw_string(font, Vector2(-w / 2.0, 6.0), str(number), HORIZONTAL_ALIGNMENT_LEFT, -1, 24, col)
		var dots := 6 - absi(7 - number)
		for i in dots:
			draw_circle(Vector2((i - (dots - 1) / 2.0) * 4.8, 13.0), 1.5, col)
