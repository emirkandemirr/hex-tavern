extends RefCounted
# Yerleşim bonusunun görünümü (Scripts/UI/placement_ui.gd) ve yükün girdiği yapının tepkisi. Hesap burada sahte: yalnız gösterim denenir.

class Fake extends RefCounted:
	var bonus := 2
	var cells: Array[Vector2i] = [Vector2i(6, 8), Vector2i(7, 8)]
	func placement_info(_id, _cell) -> Dictionary: return {"bonus": bonus, "cells": cells}
	func building_bonus(_n) -> int: return bonus

func ghost(m, id: String, cell: Vector2i):
	m.placing_id = id
	m.start_placing_building(load(m.BUILDINGS[id]["scene"]))
	m.set_process(false)      # hayalet fareyi izlemesin
	m.current_ghost.position = m.cell_to_world(cell)

func test_hayalet_bonusu(t):
	var m = await t.open_game()
	var ui = m.get_node("View3D/PlacementUI")
	var fake = Fake.new()
	ui.source = fake
	ghost(m, "windmill", Vector2i(6, 9))
	await t.frames(3)
	t.ok(ui.sign_box.visible and ui.sign_num.text == "+2" and not ui.sign_note.visible, "tabela " + ui.sign_num.text)
	t.ok(ui.rings.multimesh.instance_count == 2 and ui.tags.filter(func(l): return l.visible).size() == 2, "bonus veren iki hücre belli olmalı")
	fake.bonus = 0
	fake.cells.clear()
	m.current_ghost.position = m.cell_to_world(Vector2i(2, 6))
	await t.frames(3)
	t.ok(ui.sign_num.text == "+0" and ui.sign_note.text == "yanında buğday yok" and ui.sign_icon.modulate.a < 0.5, "+0 zayıf görünmeli")
	t.ok(ui.rings.multimesh.instance_count == 0 and ui.tags.all(func(l): return not l.visible), "+0'da vurgu olmamalı")
	m.current_ghost.position = m.cell_to_world(Vector2i(6, 6))
	await t.frames(3)
	t.ok(not ui.sign_box.visible, "dolu hücrede tabela olmamalı")
	m.cancel_building()
	await t.frames(3)
	t.ok(not ui.sign_box.visible, "iptalde tabela kalkmalı")
	# hesap yoksa sessiz
	ui.source = RefCounted.new()
	ghost(m, "windmill", Vector2i(6, 9))
	await t.frames(3)
	t.ok(not ui.sign_box.visible and not ui.tip.visible, "API yokken hiçbir şey görünmemeli")
	m.cancel_building()
	m.set_process(true)

# Gerçek hesapla, yeni oyunun yerleşiminde
func test_gercek_bonus(t):
	var m = await t.open_game()
	var ui = m.get_node("View3D/PlacementUI")
	for d in [["lumbermill", Vector2i(4, 5), 3], ["windmill", Vector2i(7, 7), 2], ["blacksmith", Vector2i(7, 4), 2], ["windmill", Vector2i(5, 3), 0]]:
		ghost(m, d[0], d[1])
		await t.frames(3)
		t.ok(ui.sign_box.visible and ui.sign_num.text == "+%d" % d[2], "%s %s: +%d beklenirken %s" % [d[0], d[1], d[2], ui.sign_num.text])
		t.ok(ui.rings.multimesh.instance_count == ui.source.placement_info(d[0], d[1])["cells"].size(), "%s: halka sayısı" % d[0])
		t.ok(not ui.UIStyle.covered(ui.sign_box.get_rect(), m.get_node("CanvasLayer")), "%s: tabela paneli örtmemeli %s" % [d[1], ui.sign_box.get_rect()])
		m.cancel_building()
	m.set_process(true)

# Yük, yanında başka yapı olsa da götürüldüğü yapıyı esnetir; yazı o yapının üstünde çıkar
func test_teslim_tepkisi(t):
	var m = await t.open_game()
	var v = m.get_node("View3D")
	for d in [["wheat", "windmill"], ["wood", "lumbermill"], ["stone", "blacksmith"]]:
		var home = m.get_tree().get_nodes_in_group("depot_" + d[0])[0]
		var w = m.world_map.get_children().filter(func(n): return n.get("assigned_job") == d[0])[0]
		w.set_physics_process(false)
		w.yuk_ver(d[0], 1)
		w.depo = home
		w.global_position = w.teslim_noktasi(home)
		await t.frames(2)
		var old: Array = m.world_map.get_children()
		w.on_arrival("base")
		var note = m.world_map.get_children().filter(func(n): return n is Label and n not in old)
		await t.frames(1)
		var hit: Array = v.views.keys().filter(func(n): return v.views[n].has("deliver"))
		t.ok(home in hit and hit.all(func(n): return n == home), "%s: esneyen %s" % [d[1], hit])
		var roof: Vector2 = home.get_node("Sprite2D").global_position
		t.ok(note.size() == 1 and note[0].text.begins_with("+2 "), "%s: yazı %s" % [d[1], note.map(func(l): return l.text)])
		if note.size() == 1:
			t.ok(absf(m.world_map.to_global(note[0].position + note[0].size / 2.0).x - roof.x) < 3.0, "%s: yazı yapının ortasında olmalı" % d[1])
		for n in hit: v.views[n].erase("deliver")

# ---------- gerçek fare olayları ----------
func move_to(t, at: Vector2):
	var e := InputEventMouseMotion.new()
	e.position = t.root.get_final_transform() * at
	e.global_position = e.position
	Input.parse_input_event(e)
	await t.frames(2)

func click(t, at: Vector2):
	await move_to(t, at)
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = t.root.get_final_transform() * at
		e.global_position = e.position
		Input.parse_input_event(e)
		await t.frames(1)

func screen(m, cell: Vector2i) -> Vector2:
	return m.get_canvas_transform() * m.world_map.to_global(m.cell_to_world(cell))

func test_fareyle_kurma(t):
	for size in [Vector2i(1920, 1080), Vector2i(1280, 720)]:
		t.root.size = size
		var m = await t.open_game()
		var ui = m.get_node("View3D/PlacementUI")
		for k in t.gm().resources: t.gm().resources[k] = 900
		for d in [["windmill", Vector2i(8, 7)], ["lumbermill", Vector2i(4, 6)], ["blacksmith", Vector2i(8, 6)]]:
			await move_to(t, screen(m, d[1]))
			t.ok(ui.tip.visible and ui.tip_name.text == m.BUILDINGS[d[0]]["name"] and ui.tip_num.text == "+1", "%s %s: ipucu %s %s" % [size, d[0], ui.tip_name.text, ui.tip_num.text])
		await click(t, m.btn_toggle_menu.get_global_rect().get_center())
		await t.create_timer(0.4).timeout
		await click(t, m.build_buttons["lumbermill"].get_global_rect().get_center())
		t.ok(m.current_ghost != null, "%s: karta basınca hayalet çıkmalı" % size)
		await t.create_timer(0.4).timeout
		await move_to(t, screen(m, Vector2i(4, 5)))
		await t.frames(2)
		t.ok(ui.sign_box.visible and ui.sign_num.text == "+3", "%s: fareyle tabela %s" % [size, ui.sign_num.text])
		var count: int = m.placed_buildings.size()
		await click(t, screen(m, Vector2i(4, 5)))
		await t.frames(2)
		t.ok(m.current_ghost == null and m.placed_buildings.size() == count + 1, "%s: tıklayınca kurulmalı" % size)
		t.ok(not ui.sign_box.visible, "%s: kurunca tabela kalkmalı" % size)
		await t.create_timer(0.4).timeout
		await move_to(t, screen(m, Vector2i(4, 5)))
		t.ok(ui.tip.visible and ui.tip_num.text == "+3", "%s: yeni yapının ipucu %s" % [size, ui.tip_num.text])
	t.root.size = Vector2i(1920, 1080)
