extends RefCounted
# Zar jetonu: pahlı ahşap pul, krem yüz, sert gölge. Dünyadaki jeton ve arayüz aynı çizimi kullanır.
# Merkez (0,0), yarıçap 22; boy çizenin dönüşümünden gelir.

const FONT := preload("res://Assets/Fonts/baslik.tres")
const SIDES := 10
const RIM := ["af7847", "9c6b3f", "865c36"]     # ışığa bakan, yan, gölgede kalan pah


static func draw(ci: CanvasItem, number: int) -> void:
	_poly(ci, _ring(22.0, Vector2(3.5, 5.0)), Color(0.12, 0.07, 0.03, 0.4))
	_poly(ci, _ring(22.0, Vector2(0, 3.0)), Color("4d3221"))      # pulun kalınlığı
	_poly(ci, _ring(22.0, Vector2(0, -1.0)), Color("65412b"))
	var outer := _ring(21.3, Vector2(0, -1.0))
	var inner := _ring(18.4, Vector2(0, -1.0))
	for i in SIDES:
		var j := (i + 1) % SIDES
		var facing := (outer[i] + outer[j]).normalized().dot(Vector2(-0.55, -0.83))
		_poly(ci, PackedVector2Array([outer[i], outer[j], inner[j], inner[i]]), Color(RIM[0 if facing > 0.35 else (1 if facing > -0.35 else 2)]))
	_poly(ci, _ring(18.7, Vector2(0, -1.0)), Color("65412b"))     # yüz oyuğun içinde
	_poly(ci, _ring(18.0, Vector2(0.3, -0.4)), Color("fdecc5"))
	var col := Color("a8513c") if number == 6 or number == 8 else Color(0.12, 0.07, 0.03)
	var w := FONT.get_string_size(str(number), HORIZONTAL_ALIGNMENT_LEFT, -1, 27).x
	ci.draw_string(FONT, Vector2(-w / 2.0, 6.0), str(number), HORIZONTAL_ALIGNMENT_LEFT, -1, 27, col)
	var dots := 6 - absi(7 - number)      # olasılık: 6 ve 8 en sık
	for i in dots:
		var at := Vector2((i - (dots - 1) / 2.0) * 4.6, 11.5)
		_poly(ci, PackedVector2Array([at + Vector2(0, -1.7), at + Vector2(1.7, 0), at + Vector2(0, 1.7), at + Vector2(-1.7, 0)]), col)


static func _ring(r: float, at: Vector2) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in SIDES:
		pts.append(at + Vector2.UP.rotated((i + 0.5) * TAU / SIDES) * r)
	return pts


# Kenarı yumuşatılmış çokgen
static func _poly(ci: CanvasItem, pts: PackedVector2Array, col: Color) -> void:
	ci.draw_colored_polygon(pts, col)
	if col.a == 1.0:
		var line := pts.duplicate()
		line.append(pts[0])
		ci.draw_polyline(line, col, 0.7, true)
