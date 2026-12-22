extends RefCounted
# Şölen ekranlarının ortak çizimleri: yıldız sırası ve zar jetonu

const UIStyle = preload("res://Scripts/UI/ui_style.gd")
const TokenArt = preload("res://Scripts/UI/token_art.gd")


static func stars(count: int, px: float) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", roundi(px * 0.06))
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in count:
		row.add_child(UIStyle.ornament("icon_star", px) if UIStyle.part("icon_star") != null else Star.new(px))
	return row


# icon_star.png yokken
class Star extends Control:
	func _init(px: float):
		custom_minimum_size = Vector2(px, px)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw():
		var pts := PackedVector2Array()
		for k in 10:
			pts.append(size / 2.0 + Vector2.UP.rotated(k * PI / 5.0) * size.x * (0.48 if k % 2 == 0 else 0.22))
		draw_colored_polygon(pts, UIStyle.GOLD_LIGHT)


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
		draw_set_transform(Vector2(px, px) / 2.0, 0.0, Vector2.ONE * px / 48.0)
		TokenArt.draw(self, number)


# Hafta özetindeki sipariş fişi: teslim edilen onaylı, kaçan ortadan yırtık ve üstü çizili
class Slip extends Control:
	var lost := false

	func _init(is_lost: bool):
		lost = is_lost
		custom_minimum_size = Vector2(38, 38)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw():
		if lost:
			var left := PackedVector2Array([Vector2(3, 5), Vector2(19, 5), Vector2(15, 12), Vector2(20, 18), Vector2(14, 25), Vector2(17, 33), Vector2(3, 33)])
			var right := PackedVector2Array([Vector2(22, 5), Vector2(35, 5), Vector2(35, 33), Vector2(20, 33), Vector2(17, 25), Vector2(23, 18), Vector2(18, 12)])
			_half(left, Transform2D(0.10, Vector2(0, -1)))
			_half(right, Transform2D(-0.12, Vector2(1, 5)))
			for d in [[Color(UIStyle.INK, 0.5), Vector2(1, 2)], [Color("bc5b43"), Vector2.ZERO]]:
				draw_line(Vector2(4, 31) + d[1], Vector2(35, 7) + d[1], d[0], 5.0, true)
		else:
			_half(PackedVector2Array([Vector2(6, 4), Vector2(32, 4), Vector2(32, 34), Vector2(6, 34)]), Transform2D.IDENTITY)
			for y in [11, 17]:
				draw_line(Vector2(11, y), Vector2(27, y), Color("c2b597"), 2.0)
			draw_polyline(PackedVector2Array([Vector2(12, 25), Vector2(18, 31), Vector2(33, 15)]), UIStyle.GREEN, 5.0, true)

	func _half(pts: PackedVector2Array, at: Transform2D):
		draw_colored_polygon(Transform2D(0.0, Vector2(2, 3)) * (at * pts), Color(UIStyle.INK, 0.5))
		draw_colored_polygon(at * pts, Color("fdecc5"))
