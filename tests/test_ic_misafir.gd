extends RefCounted
# Görev misafirleri ve sözler tavernanın içinde.

const Shell = preload("res://Scripts/View3D/interior_shell.gd")
const Lines = preload("res://Scripts/Managers/guest_lines.gd")
const Fare = preload("res://tests/test_bonus_gorunumu.gd")


func _enter(t, offers := true) -> Node:
	var m = await t.open_game()
	var g = t.gm()
	for n in 600:
		if not m.interior_ui.busy: break
		await t.process_frame
	if offers:
		g.week = 4
		g.draw_quests()
	m.interior_ui.enter()
	for n in 600:
		if not m.interior_ui.busy: break
		await t.process_frame
	await t.frames(3)
	return m


func test_misafirler_iceride(t):
	var fare := Fare.new()
	var m = await _enter(t)
	var g = t.gm()
	var ui = m.interior_ui
	var v = ui.view
	t.ok(v.visitors.size() == 3 and v.visitors.values().all(func(x): return x["sitter"].state == v.Life.SEATED), "üç misafir yerinde")
	t.ok(not v.visitors["dice"]["at"][2] and v.visitors["promise"]["at"][2], "Rıza ayakta, Nazmi masada")
	t.ok(not v.barkeep.visible and v.helper.visible, "Rıza misafirken tezgâhta ikinci Rıza yok")
	var places: Array = v.visitors.values().map(func(x): return x["at"][0])
	t.ok(places[0].distance_to(places[1]) > 0.3 and places[1].distance_to(places[2]) > 0.3 and places[0].distance_to(places[2]) > 0.3, "üst üste durmazlar")
	t.ok(ui.visit_btns.size() == 3 and ui.visit_btns.values().all(func(b): return b.visible), "başlarında işaret")
	var at: Vector2 = v.head_of(v.visitors["dice"]["sitter"].body) + Vector2(0, 20)
	await fare.click(t, at)
	await t.frames(2)
	t.ok(m.guests.quest_ui.is_open() and ui.hold.is_empty(), "misafire tıklayınca kart açılır")
	await fare.click(t, Vector2(60, 700))
	await t.frames(2)
	t.ok(not m.guests.quest_ui.is_open() and m.inside, "dışına tıklayınca kapanır")
	# masa taşınınca oturan yeni yerini bulur
	g.interior.begin()
	for no in [1, 2]: g.interior.put_away(no)
	await t.frames(3)
	t.ok(v.visitors.values().all(func(x): return not x["at"][2] and x["sitter"].state == v.Life.SEATED), "masa kalmayınca hepsi tezgâhta")
	g.interior.undo(); g.interior.undo(); g.interior.commit()
	await t.frames(3)
	t.ok(v.visitors["promise"]["at"][2], "masa gelince yine oturur")
	m.guests.quest_ui.accepted.emit(1, 0)
	await t.frames(3)
	t.ok(ui.visit_btns.values().all(func(b): return not b.visible) and v.visitors.size() == 3, "kabul: işaretler kalkar, sözünü bitirmeden gitmez")
	await t.create_timer(1.0).timeout
	t.ok(m.guests.speech_ui.shown and m.guests.speech_ui.bubble.visible, "kabul sözü içeride okunur")
	m.guests.present.clear()
	for n in 200:
		if v.visitors.is_empty(): break
		await t.create_timer(0.1).timeout
	t.ok(v.visitors.is_empty() and v.barkeep.visible, "yürüyüp çıktılar, Rıza tezgâha döndü")
	g.reset_game()


func test_yeni_gelen_yurur(t):
	var m = await _enter(t, false)
	var g = t.gm()
	var v = m.interior_ui.view
	t.ok(v.visitors.is_empty() and v.barkeep.visible, "görev yokken misafir yok")
	g.week = 4
	g.draw_quests()
	await t.frames(4)
	t.ok(v.visitors.size() == 3 and v.visitors.values().all(func(x): return x["sitter"].state == v.Life.COMING), "içerideyken gelen kapıdan yürür")
	g.reset_game()


func test_esyaya_bagli_sozler(t):
	var m = await _enter(t, false)
	var g = t.gm()
	var gu = m.guests
	var i = g.interior
	t.ok(gu.indoor_lines("hot").size() == 2 and gu.indoor_lines("quiet").size() == 2 and gu.indoor_lines("merry").size() == 1, "başta: masanın türü ve saksı")
	for k in ["gold", "wood", "stone"]: g.resources[k] = 9000
	i.begin(); i.place("sahne", Vector2i(0, 1), 0); i.place("hali", Vector2i(1, 1), 0, "rug"); i.commit()
	t.ok(gu.indoor_lines("both").size() == 4, "sahne ve halı eklendi")
	var had: int = gu.lines_of("promise", "wait").size()
	i.begin(); i.place("flama", Vector2i(1, 0), 0, "w0"); i.commit()
	t.ok(gu.lines_of("promise", "wait").size() == had + 1, "Nazmi flamayı görür")
	m.inside = false
	t.ok(gu.lines_of("promise", "wait").size() == had, "dışarıdayken görmez")
	m.inside = true
	t.ok((Lines.INDOOR + Lines.INDOOR_WAIT.values().map(func(x): return x[0])).all(func(l): return l[0].length() <= 60), "balon boyu")
	g.week_time = g.WEEK_LENGTH * 0.9
	g.orders = [{"item": "beer", "qty": 2, "reward": 40, "left": 900.0, "total": 900.0, "table": 1, "kind": "hot", "round": 1}]      # konuşacak müşteri
	for n in 100:
		if not m.interior_ui.view.talkers().is_empty(): break
		await t.create_timer(0.1).timeout
	gu.speech_ui.stop()
	gu.speech_ui.wait = 0.0
	await t.create_timer(0.6).timeout
	t.ok(gu.speech_ui.talking and gu.speech_ui.who is Node3D and gu.speech_ui.shown, "müşteri masasında konuşur")
	m.interior_ui.leave()
	for n in 600:
		if not m.interior_ui.busy: break
		await t.process_frame
	t.ok(not (gu.speech_ui.talking and gu.speech_ui.who is Node3D), "çıkınca içerideki söz biter")
	g.reset_game()
