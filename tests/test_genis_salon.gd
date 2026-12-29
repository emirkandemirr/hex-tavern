extends RefCounted
# Geniş salon (0.10.1): masalar arasında yürünecek yol, garsonun yolu, WASD ile gezinme

const Shell = preload("res://Scripts/View3D/interior_shell.gd")
const Rules = preload("res://Scripts/Managers/interior.gd")


func _in(t):
	var m = await t.open_game()
	var g = t.gm()
	for k in ["gold", "wood", "stone"]: g.resources[k] = 200000
	g.interior.begin()
	for n in 6: g.interior.open_next()
	for c in [Vector2i(0, 1), Vector2i(1, 1), Vector2i(0, 2), Vector2i(2, 2), Vector2i(3, 2)]:
		if g.interior.why_place("masa_altigen", c) == "": g.interior.place("masa_altigen", c, 0)
	g.interior.commit()
	for n in 600:
		if not m.interior_ui.busy: break
		await t.process_frame
	m.interior_ui.enter()
	for n in 600:
		if not m.interior_ui.busy and m.inside: break
		await t.process_frame
	return m


func test_yollar(t):
	var m = await _in(t)
	var v = m.interior_ui.view
	# komşu iki masanın tabureleri (0.56 + 0.15) arasında bir garson eni kalır
	var gap: float = Shell.at(Vector2i(0, 1)).distance_to(Shell.at(Vector2i(1, 1))) - 2.0 * (v.SEAT["masa_altigen"] + 0.15)
	t.ok(gap > 0.6, "masalar arası %.2f" % gap)
	var tables: Array = v.groups.filter(func(g): return g.id in Rules.TABLES)
	t.ok(tables.size() >= 3, "masa %d" % tables.size())
	var hit := []
	for a in tables:
		var way: PackedVector3Array = v.path(v.Shell.at(Rules.COUNTER) + Vector3(0.75, 0, 0.72), Shell.at(a.cell))
		for i in range(1, way.size() - 1):
			for b in tables:
				if b != a and Geometry3D.get_closest_point_to_segment(Shell.at(b.cell), way[i - 1], way[i]).distance_to(Shell.at(b.cell)) < 0.75: hit.append([a.cell, b.cell])
	t.ok(hit.is_empty(), "garson masaya girer: %s" % [hit])
	for c in t.gm().interior.floor_cells():
		t.ok(v.cell_under(v.cam.unproject_position(Shell.at(c) + Vector3(0.6, 0.12, 0.5))) == c, "fare %s" % c)


func test_wasd(t):
	var m = await _in(t)
	var ui = m.interior_ui
	var v = ui.view
	await t.frames(3)
	var map: Vector2 = m.get_node("Camera2D").position
	for d in [["ui_right", 0, 1], ["ui_left", 0, -1], ["ui_up", 1, 1], ["ui_down", 1, -1]]:
		v.home()
		await t.frames(2)
		var was: Vector2 = v.view_at
		Input.action_press(d[0])
		await t.create_timer(0.25).timeout
		Input.action_release(d[0])
		t.ok((v.view_at - was)[d[1]] * d[2] > 0.1, "%s kaydırdı %s" % [d[0], v.view_at - was])
	for n in 200: v.walk(Vector2(1, 0), 0.1)
	var room: Vector2 = v._room(v.fit()[1])
	t.ok(is_equal_approx(v.pan.x, room.x) and room.x < v.fit()[1] / 2.0, "kenarda durur")
	t.ok(m.get_node("Camera2D").position == map, "harita yerinde")
	v.home()
	ui.furnish()
	t.ok(v.zoom == 1.0, "döşerken bütün yerler görünür")
	ui.finish()
	t.ok(v.zoom == v.HOME, "bitince yakınlaşır")
	v.zoom = 2.0
	ui.furnish()
	ui.finish()
	t.ok(v.zoom == 2.0, "oyuncunun yakınlığı kalır")
