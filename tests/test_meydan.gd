extends RefCounted
# Savaş deneme meydanı (ordu.md, dilim 0): elle hesaplanmış kural örnekleri ve fareyle baştan sona bir savaş

const Savas = preload("res://Scripts/Deneme/savas.gd")
const Mouse = preload("res://tests/test_bonus_gorunumu.gd")


func _war(intent: Array, teams: Array, dice: Array, at: Array):
	var w := Savas.new()
	w.start(15, dice.size(), 1)
	for i in 3:
		w.intent[i] = intent[i]
		w.place(i, teams[i])
	w.roll()
	for i in dice.size():
		w.dice[i] = dice[i]
		w.put(i, at[i])
	return w


func _totals(w) -> Array:
	return range(3).map(func(f): return w.power(f)["total"])


# Örnek 1: kalkan solda, kalkan sağda, okçu ortada. 1 ve 6 ortada: 1 + 2 + yedi 1 = 4, okçuyla 5
func test_kural_yedi_ve_ok(t):
	var w = _war([4, 5, 6], [0, 2, 1], [1, 6, 4], [1, 1, 0])
	t.ok(_totals(w) == [4, 5, 3], "sol 2+1+1, orta 1+1+2+1, sağ 2+1: %s" % [_totals(w)])
	var r: Array = w.charge()
	t.ok(r[0]["won"] and r[1]["won"] and not r[2]["won"], "eşit güç kazanır, 3'e karşı 6 kaybeder")
	t.ok(w.flags == [1, 1, 0], "sağda kalkan sancağı tutar: %s" % [w.flags])


# Örnek 2: iki kalkan ortada, okçu solda; sağ boş. Sağda sancak geri gider, okun sağa etkisi yok
func test_kural_bos_cephe(t):
	var w = _war([3, 7, 2], [1, 1, 0], [5, 5], [1, 0])
	t.ok(_totals(w) == [3, 7, 0], "sol 1+2, orta 4+1+2, sağ 0: %s" % [_totals(w)])
	w.charge()
	t.ok(w.flags == [1, 1, -1], "sancaklar: %s" % [w.flags])


# Örnek 3: üç turun tamamı, yer değiştirme hakkı ve sonuç
func test_kural_tam_savas(t):
	var w = _war([4, 9, 5], [0, 2, 1], [3, 4], [2, 2])
	t.ok(w.power(2)["total"] == 6, "3 ile 4 yedi eder: 2+1+1+1+1")
	w.charge()
	t.ok(w.flags == [0, -1, 1], "1. tur: %s" % [w.flags])
	w.next_round()
	t.ok(w.place(2, 0) and not w.place(0, 1), "ikinci takım oynayamaz")
	t.ok(w.place(2, 1) and w.place(0, 1), "geri koyunca hak geri gelir")
	t.ok(w.place(0, 0) and not w.place(0, -1), "sonraki turlarda rafa dönülmez")
	for turn in 2:
		w.intent.assign([3, 9, 2])
		w.roll()
		for i in 2:
			w.put(i, 1)
		w.charge()
		w.next_round()
	t.ok(w.flags == [2, -3, 3] and w.result() == 1, "iki cephede önde biten kazanır: %s" % [w.flags])
	t.ok(w.step == Savas.Step.OVER and not w.next_round(), "üç turdan sonra savaş biter")


func test_kural_sonuc(t):
	var w := Savas.new()
	for d in [[[1, 1, -3], 1], [[-1, -2, 3], -1], [[1, 0, -1], 0], [[2, 0, 0], 0], [[0, 0, 0], 0]]:
		w.flags.assign(d[0])
		t.ok(w.result() == d[1], "%s sonucu %d" % d)
	t.ok(Savas.sevens([1, 6, 6]) == 1 and Savas.sevens([3, 4, 2, 5]) == 2 and Savas.sevens([1, 1, 4]) == 0, "bir zar tek çifte girer")
	for total in [12, 15, 18]:
		w.start(total, 2, total)
		t.ok(w.intent.reduce(func(a, b): return a + b) == total and w.intent.min() >= 2, "niyet toplamı %d: %s" % [total, w.intent])


# Kalkan bir cephede sancağı savaş boyunca bir kez tutar
func test_kural_kalkan_bir_kez(t):
	var w := Savas.new()
	w.start(12, 2, 3)
	w.place(0, 0); w.place(1, 1); w.place(2, 2)
	var turn := func(foes: Array):
		w.intent.assign(foes)
		w.roll()
		for i in w.dice.size(): w.put(i, 2)
		return w.charge()
	var r: Array = turn.call([9, 2, 9])
	t.ok(r[0]["held"] and w.flags[0] == 0 and w.spent == [true, false, false], "ilk yenilgide tutar")
	w.next_round()
	r = turn.call([9, 9, 9])
	t.ok(not r[0]["held"] and w.flags[0] == -1, "ikincide tutamaz")
	t.ok(r[1]["held"] and w.flags[1] == 1, "öbür cephenin hakkı ayrı, öndeyken de tutar")
	w.start(12, 2, 3)
	t.ok(w.spent == [false, false, false], "yeni savaşta hak yenilenir")
	w.walls = [true, false, false]
	w.place(0, 0); w.place(1, 1); w.place(2, 2)
	r = turn.call([9, 2, 2])
	t.ok(r[0]["by_wall"] and not w.spent[0], "sur tutunca kalkanın hakkı durur")

func _button(e_at: Vector2, t, down: bool):
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	e.position = t.root.get_final_transform() * e_at
	e.global_position = e.position
	Input.parse_input_event(e)
	await t.frames(1)


func _drag(t, mouse, from: Vector2, to: Vector2):
	await mouse.move_to(t, from)
	await _button(from, t, true)
	await mouse.move_to(t, from.lerp(to, 0.5))
	await mouse.move_to(t, to)
	await _button(to, t, false)


func _center(c: Control) -> Vector2:
	return c.get_global_rect().get_center()


func test_fareyle_bir_savas(t):
	var size: Vector2i = t.root.size
	t.root.size = Vector2i(1920, 1080)
	var save_before := FileAccess.get_file_as_string("user://economy_save_v1.json") if FileAccess.file_exists("user://economy_save_v1.json") else ""
	t.change_scene_to_file("res://Scenes/Deneme/meydan.tscn")
	await t.frames(6)
	var m = t.current_scene
	m.fixed_seed = 104
	var mouse = Mouse.new()
	await mouse.click(t, _center(m.overlay.find_child("secim_4", true, false)))
	await mouse.click(t, _center(m.overlay.find_child("secim_zor", true, false)))
	await mouse.click(t, _center(m.overlay.find_child("go", true, false)))
	await t.frames(3)
	t.ok(m.battle.visible and m.war.morale == 4 and m.war.strength == 18, "seçilen moral ve düşmanla başlar")
	await mouse.click(t, _center(m.main_btn))
	t.ok(m.war.step == Savas.Step.TEAMS, "takımlar konmadan zar atılmaz")
	# biri sürüklenir, biri tıklanıp cepheye tıklanır
	await _drag(t, mouse, _center(m.teams[0]), _center(m.boards[0].panel))
	t.ok(m.war.teams[0] == 0, "sürüklenen takım solda")
	await mouse.click(t, _center(m.teams[1]))
	t.ok(m.picked == m.teams[1], "tıklanan takım elde")
	await mouse.click(t, m.alan.to_ui(2, 0.0, m.ui.size))
	t.ok(m.war.teams[1] == 2 and m.picked == null, "meydana tıklayınca sağa kondu")
	await _drag(t, mouse, _center(m.teams[2]), _center(m.boards[1].panel))
	await t.frames(20)
	for turn in 3:
		if turn == 1:      # bir takım oynayınca öteki kilitlenir
			await _drag(t, mouse, _center(m.teams[2]), _center(m.boards[0].panel))
			t.ok(m.war.teams[2] == 0 and m.teams[0].locked and not m.teams[2].locked, "yer değiştirme hakkı bir takım")
		await mouse.click(t, _center(m.main_btn))
		t.ok(m.dice.size() == 4, "dört zar atıldı")
		var guard := 0
		while m.dice.any(func(d): return d.spin > 0.0 or d.position.distance_to(d.home) > 1.0) and guard < 900:
			guard += 1
			await t.frames(1)
		for i in 4:
			await _drag(t, mouse, _center(m.dice[i]), _center(m.boards[[0, 2, 2, 0][i]].panel))
		t.ok(m.war.dice_at == [0, 2, 2, 0], "zarlar kondu: %s" % [m.war.dice_at])
		await mouse.click(t, _center(m.main_btn))
		t.ok(m.charging, "hücum başladı")
		await mouse.click(t, Vector2(960, 420))
		t.ok(Engine.time_scale > 1.0, "tıklayınca hızlanır")
		guard = 0
		while m.charging and guard < 5000:
			guard += 1
			await t.frames(1)
		t.ok(not m.charging and Engine.time_scale == 1.0, "hücum bitti, hız geri geldi")
		t.ok(m.boards.all(func(b): return b.verdict.visible and b.verdict_l.text != ""), "her cephede sonuç yazıyor")
		await mouse.click(t, _center(m.main_btn))
		await t.frames(20)
	var again = m.overlay.find_child("again", true, false)
	t.ok(again != null and m.war.log_.size() == 3, "sonuç kartı açıldı")
	await t.frames(3)
	await mouse.click(t, _center(again))
	t.ok(m.war.round_no == 1 and m.war.flags == [0, 0, 0] and m.battle.visible, "Bir daha: yeni savaş")
	var save_after := FileAccess.get_file_as_string("user://economy_save_v1.json") if FileAccess.file_exists("user://economy_save_v1.json") else ""
	t.ok(save_before == save_after, "kayda dokunulmadı")
	t.root.size = size
