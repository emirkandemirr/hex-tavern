extends RefCounted
# Şölen ekranlarının ortak çizimleri: yıldız sırası ve zar jetonu

const UIStyle = preload("res://Scripts/UI/ui_style.gd")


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
		var k := px / 44.0
		draw_set_transform(Vector2(px, px) / 2.0, 0.0, Vector2(k, k))
		draw_circle(Vector2(1.5, 3.0), 22.0, Color(0, 0, 0, 0.35))
		draw_circle(Vector2.ZERO, 22.0, Color(0.36, 0.22, 0.10))
		draw_circle(Vector2.ZERO, 19.5, Color(0.97, 0.91, 0.74))
		var col := Color(0.78, 0.10, 0.10) if number == 6 or number == 8 else Color(0.22, 0.13, 0.06)
		var font := UIStyle.TITLE_FONT
		var w := font.get_string_size(str(number), HORIZONTAL_ALIGNMENT_LEFT, -1, 27).x
		draw_string(font, Vector2(-w / 2.0, 7.0), str(number), HORIZONTAL_ALIGNMENT_LEFT, -1, 27, col)
		var dots := 6 - absi(7 - number)
		for i in dots:
			draw_circle(Vector2((i - (dots - 1) / 2.0) * 4.8, 13.0), 1.5, col)
