extends Control
# Hücumda çarpışan sayı: pahlı kemik levha. Bizimki krem, düşmanınki taş rengi.

const UIStyle = preload("res://Scripts/UI/ui_style.gd")
const SIDE := 92.0

var number := 0
var foe := false
var crack := false             # yenilen levha çatlar


func _init(n: int, is_foe: bool):
	number = n
	foe = is_foe
	size = Vector2(SIDE, SIDE)
	pivot_offset = size / 2.0
	mouse_filter = MOUSE_FILTER_IGNORE


func _ready():
	var l := UIStyle.text(str(number), 48, true, true)
	l.size = size - Vector2(0, 8)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(l)


func break_up():
	crack = true
	queue_redraw()


func _draw():
	var top := Color("b0aab4") if foe else Color("fdecc5")
	var low := Color("6e6875") if foe else Color("c9bb9c")
	_plate(Vector2(4, 8), Color(UIStyle.INK, 0.45))
	_plate(Vector2(0, 6), low)
	_plate(Vector2.ZERO, top)
	if crack:
		draw_polyline(PackedVector2Array([Vector2(20, 2), Vector2(32, 26), Vector2(24, 44), Vector2(40, 66), Vector2(34, 88)]), UIStyle.INK, 4.0)


func _plate(at: Vector2, color: Color):
	var a := SIDE - 8.0
	var c := 16.0
	draw_colored_polygon(Transform2D(0.0, at) * PackedVector2Array([Vector2(c, 0), Vector2(a + 8 - c, 0), Vector2(a + 8, c), Vector2(a + 8, a - c), Vector2(a + 8 - c, a), Vector2(c, a), Vector2(0, a - c), Vector2(0, c)]), color)
