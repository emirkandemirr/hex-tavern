extends Node2D
# Küçük "V" kuş: kanat çırpar (çizgiyle çizilir, sprite gerekmez).
var t := randf() * 6.0

func _process(delta):
	t += delta * 9.0

func _draw():
	var f = sin(t) * 7.0
	var col = Color(0.16, 0.11, 0.14, 0.75)
	draw_polyline(PackedVector2Array([Vector2(-11, -f), Vector2(0, 2), Vector2(11, -f)]), col, 2.2)
