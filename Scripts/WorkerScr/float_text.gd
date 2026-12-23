extends RefCounted

# Yapının üstünde (teslim): yazı çatının ortasından yükselir
static func over(building: Node2D, text: String, color := Color("fff1cf")):
	var world: Node2D = building.get_parent()
	show(world, world.to_local(building.get_node("Sprite2D").global_position) + Vector2(0, -40), text, color)

# Yukarı süzülüp kaybolan yazı. center: yazının ortası, parent'ın yerel konumu.
static func show(parent: Node, center: Vector2, text: String, color := Color("fff1cf"), delay := 0.0):
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", preload("res://Assets/Fonts/baslik.tres"))
	l.add_theme_font_size_override("font_size", 25)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color("1b0f08"))
	l.add_theme_constant_override("outline_size", 6)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.z_index = 100
	parent.add_child(l)
	l.position = center - l.get_minimum_size() / 2.0
	l.modulate.a = 0.0 if delay > 0.0 else 1.0
	var y := l.position.y - 44.0
	var tw := l.create_tween()
	if delay > 0.0:
		tw.tween_interval(delay)
		tw.tween_property(l, "modulate:a", 1.0, 0.05)
	tw.tween_property(l, "position:y", y, 1.1)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 1.1)
	tw.tween_callback(l.queue_free)
