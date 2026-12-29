extends RefCounted
# Misafir görevlerinin arayüzü (Scripts/UI/quest_ui.gd, speech_ui.gd). Sistem burada sahte veri: yalnız gösterim denenir.

class Fake extends RefCounted:
	var guests := []
	var lines := []
	func speech_guests() -> Array: return guests
	func speech_lines() -> Array: return lines

func offers() -> Array:
	return [
		{"id": "promise", "guest": "a", "name": "Nazmi", "title": "Söz Ağızdan Çıkar", "quote": "Servis yavaş, masa sallanıyor, çorba yok. Bu akşam yine geldim. Bir hafta kimseyi bekletmeyin, belki yarın da gelirim.", "condition": "Hafta sonuna kadar en az 3 sipariş teslim et, en çok 1 sipariş kaçabilir.", "reward": 1},
		{"id": "rival", "guest": "b", "name": "Kadir", "title": "Karşı Hancı", "quote": "Karşı hancıyı tanımam. Çok sevilen biriymiş. Bu hafta senden fazla bira satacakmış, öyle duydum.", "condition": "Bu hafta en az 138 bira sat, şölene verdiğin de sayılır. (Geçen hafta: 120)", "reward": 2, "penalty": "gelecek hafta 1 sipariş yuvası eksik (en az 1 kalır)"},
		{"id": "dice", "guest": "c", "name": "Rıza", "title": "Zarın Sözü", "quote": "Kuleye bir soru sordum, sekiz dedi. Soruyu hatırlamıyorum ama cevap iyi. Sen de bir sayı seç.", "condition": "Zar kulesi hafta sonuna kadar seçtiğin sayıyı 3 kez atmalı.", "choices": [{"value": 8, "reward": 1, "odds": "çok olası"}, {"value": 10, "reward": 2, "odds": "belirsiz"}, {"value": 12, "reward": 3, "odds": "zor"}]}]

func state(more := {}) -> Dictionary:
	var s := {"offers": [], "active": {}, "favors": 1, "time_left": 82.0, "week_length": 150.0}
	s.merge(more, true)
	return s

func quest(m) -> Node:
	var q = load("res://Scripts/UI/quest_ui.gd").new()
	q.setup(m)
	m.add_child(q)
	q.attach_tracker(m.orders_panel)
	return q

func speech(m) -> Node:
	var s = load("res://Scripts/UI/speech_ui.gd").new()
	s.setup(m)
	m.add_child(s)
	return s

func guest(m, screen: Vector2) -> Node2D:
	var g := Node2D.new()
	m.world_map.add_child(g)
	g.global_position = m.get_canvas_transform().affine_inverse() * screen
	return g

func buttons(root: Node, text: String) -> Array:
	return root.find_children("*", "Button", true, false).filter(func(b): return b.text.begins_with(text) and not b.is_queued_for_deletion())

func test_veri_yokken_sessiz(t):
	var m = await t.open_game()
	var before: float = m.orders_panel.size.y
	var q = quest(m)
	var s = speech(m)
	q.set_state(state())
	await t.frames(3)
	q.open()
	t.ok(not q.is_open() and not q.tracker.visible and q.marks.get_child_count() == 0 and not s.bubble.visible, "veri yokken hiçbir şey görünmemeli")
	t.ok(is_equal_approx(m.orders_panel.size.y, before), "boş takip fişi yer tutmamalı")

func test_kart(t):
	var m = await t.open_game()
	var q = quest(m)
	var got := []
	q.accepted.connect(func(i, c): got.append([i, c]))
	q.set_state(state({"offers": offers()}))
	q.set_guests([guest(m, Vector2(900, 600)), guest(m, Vector2(960, 600)), guest(m, Vector2(1020, 600))])
	await t.frames(2)
	q.marks.get_child(0).pressed.emit()
	for size in [Vector2i(1280, 720), Vector2i(1920, 1080)]:
		t.root.size = size
		await t.frames(3)
		q.close()
		q.open()
		await t.frames(4)
		var board: Rect2 = q.card.get_child(-1).get_global_rect()
		t.ok(Rect2(Vector2.ZERO, q.card.get_viewport_rect().size).encloses(board), "%s: kart ekrana sığmalı %s" % [size, board])
		t.ok(not board.intersects(m.goal_panel.get_global_rect()), "%s: kart hedef kâğıdını örtmemeli %s %s" % [size, board, m.goal_panel.get_global_rect()])
		var zoom: float = size.y / 1080.0
		var least := 99.0
		for l in q.card.find_children("*", "Label", true, false):
			least = minf(least, l.get_theme_font_size("font_size") * zoom)
		t.ok(least >= 15.9, "%s: en küçük yazı %.1f px" % [size, least])
	t.ok(m.get_tree().paused, "kart açıkken zaman durur")
	t.ok("4 gün" in q.card_time.text, "kalan süre: " + q.card_time.text)
	var wait_btn = buttons(q.card, "Önce sayı seç")
	t.ok(wait_btn.size() == 1 and wait_btn[0].disabled, "sayı seçmeden kabul edilmemeli")
	var pick = q.card.find_children("*", "Button", true, false).filter(func(b): return b.toggle_mode and not b.is_queued_for_deletion())
	pick[1].button_pressed = true
	pick[1].pressed.emit()
	t.ok(not wait_btn[0].disabled, "sayı seçilince kabul açılmalı")
	wait_btn[0].pressed.emit()
	t.ok(not m.get_tree().paused, "kart kapanınca zaman yürür")
	t.ok(got == [[2, 10]] and not q.is_open(), "seçim bildirilmeli: %s" % [got])
	q.open()
	q.set_state(state())
	t.ok(not q.is_open(), "teklif kalmayınca kart kapanmalı")
	await t.frames(2)
	t.ok(q.marks.get_child_count() == 0, "teklif kalmayınca işaretler kalkmalı")

func test_hafta_sonu_karti_kapatir(t):
	var m = await t.open_game()
	var q = quest(m)
	q.set_state(state({"offers": offers()}))
	q.open()
	t.gm().week_pending = true
	await t.frames(2)
	t.gm().week_pending = false
	m.get_tree().paused = false
	t.ok(not q.is_open(), "hafta özeti gelince kart kapanmalı")

func test_takip_fisi(t):
	var m = await t.open_game()
	var q = quest(m)
	q.set_state(state({"active": {"title": "Zarın Sözü", "icon": "token", "number": 10, "have": 1, "need": 3}}))
	await t.frames(2)
	t.ok(q.tracker.visible and q.t_count.text == "1/3" and q.t_time.text == "4 gün", "fiş: %s %s" % [q.t_count.text, q.t_time.text])
	t.ok(q.tracker.get_index() < m.orders_panel.list.get_index(), "takip fişi siparişlerin üstünde durmalı")
	q.set_state(state({"active": {"title": "Söz Ağızdan Çıkar", "icon": "slip", "have": 2, "need": 4, "note": "sipariş kaçtı", "failed": true}}))
	t.ok(q.t_time.text == "sipariş kaçtı", "not sürenin yerine geçmeli")
	t.ok(q.time_text(12.2, 150.0) == "13 sn", "son gün saniye yazmalı")

func test_hafta_sonu_parcalari(t):
	var Q = load("res://Scripts/UI/quest_ui.gd")
	var good = Q.result_line({"title": "Karşı Hancı", "ok": true, "reward": 2})
	t.ok(good.get_child(-1).text == "Karşı Hancı: görev tamam, +2 hatır", good.get_child(-1).text)
	var bad = Q.result_line({"title": "Karşı Hancı", "ok": false, "penalty": "gelecek hafta 1 sipariş yuvası eksik"})
	t.ok(bad.get_child(-1).text == "Karşı Hancı: görev tutmadı, gelecek hafta 1 sipariş yuvası eksik", bad.get_child(-1).text)
	var none = Q.reroll_row(0, func(): pass)
	var some = Q.reroll_row(1, func(): pass)
	t.ok(none.get_child(0).disabled and not some.get_child(0).disabled, "0 hatırda düğme pasif olmalı")
	for c in [good, bad, none, some]:
		c.free()

func test_balon(t):
	var m = await t.open_game()
	var s = speech(m)
	var area: Vector2 = s.bubble.get_viewport_rect().size
	for at in [Vector2(960, 620), Vector2(area.x - 30, 560), Vector2(960, 230)]:
		s.say(guest(m, at), "Kutlama karşı handa. Yerini bilmemem lazım.", {"text": "Görev tutmadı", "ok": false})
		await t.frames(4)
		var r: Rect2 = s.bubble.get_rect()
		if s.shown:
			t.ok(Rect2(Vector2.ZERO, area).encloses(r), "%s: balon taşmamalı %s" % [at, r])
			t.ok(not s.UIStyle.covered(r, m.get_node("CanvasLayer")), "%s: balon panelin altında kalmamalı" % at)
		t.ok(s.shown or at.y < 300, "%s: balon görünmeli" % at)
		s.stop()
	s.say(guest(m, Vector2(150, 120)), "Beklemiyorum. Duruyorum.")
	await t.frames(4)
	t.ok(not s.shown and s.bubble.modulate.a == 0.0, "panelin arkasında balon görünmemeli")
	s.stop()

func test_balon_izler(t):
	var m = await t.open_game()
	var s = speech(m)
	var g = guest(m, Vector2(900, 620))
	s.say(g, "Beklemiyorum. Duruyorum.")
	await t.frames(4)
	var x: float = s.bubble.position.x
	g.global_position.x += 40.0
	await t.frames(2)
	t.ok(s.bubble.position.x > x + 20.0, "balon karakteri izlemeli")
	t.paused = true       # hafta sonu ekranı açılınca balon arkadan taşmamalı
	var hidden: bool = not s.bubble.visible and not s.tail.visible
	t.paused = false
	t.ok(hidden and s.bubble.visible and s.is_talking(), "duraklayınca balon gizlenmeli, sonra sürmeli")
	g.free()
	await t.frames(2)
	t.ok(not s.is_talking() and not s.bubble.visible, "karakter gidince balon kapanmalı")

func test_siradan_sozler(t):
	var m = await t.open_game()
	var s = speech(m)
	var fake = Fake.new()
	var g = guest(m, Vector2(960, 620))
	fake.guests = [g]
	for i in 9:
		fake.lines.append("söz %d" % i)
	s.source = fake
	var heard := []
	for i in 9:
		s.wait = 0.0
		s._process(0.01)
		heard.append(s.line.text)
		t.ok(s.is_talking() and s.wait >= 20.0 and s.wait <= 35.0, "sonraki söz 20-35 sn sonra")
		s._close()
	heard.sort()
	t.ok(heard == fake.lines, "son 8 söz yinelenmemeli: %s" % [heard])
	s.wait = 0.0
	s._process(0.01)
	s.say(g, "Görev sözü")
	t.ok(s.line.text == "Görev sözü" and s.urgent, "görev sözü sıradanın önüne geçmeli")
	s.say(g, "İkinci görev sözü")
	t.ok(s.line.text == "Görev sözü", "görev sözleri sıraya girmeli")
	s._close()
	s._process(0.01)
	t.ok(s.line.text == "İkinci görev sözü", "sıradaki söz gelmeli")
	s.stop()
	s.quest_ui = quest(m)
	s.quest_ui.set_state(state({"offers": offers()}))
	s.quest_ui.open()
	s.wait = 0.0
	s._process(0.01)
	t.ok(not s.is_talking(), "kart açıkken sıradan söz çıkmamalı")
	var last := ""
	for i in 12:
		s.say_any(g, "rival", ["a", "b", "c"])
		t.ok(s.line.text != last, "aynı görevde bir önceki söz gelmemeli")
		last = s.line.text
		s.stop()

const Mouse = preload("res://tests/test_bonus_gorunumu.gd")

func test_fareyle_kabul(t):
	var hand = Mouse.new()
	for size in [Vector2i(1920, 1080), Vector2i(1280, 720)]:
		t.root.size = size
		var m = await t.open_game()
		var q = quest(m)
		var got := []
		q.accepted.connect(func(i, c): got.append([i, c]))
		var tavern = m.get_node("WorldMap/Tavern")
		var crowd := []
		for i in 3:
			var g := Node2D.new()
			tavern.add_child(g)
			g.position = tavern.DOOR + Vector2(-46 + 42 * i, 6 + 4 * (i % 2)) + Vector2(0, -18)
			crowd.append(g)
		q.set_state(state({"offers": offers()}))
		q.set_guests(crowd)
		await t.frames(2)
		# işarete, sonra karakterin kendisine
		await hand.click(t, q.marks.get_child(2).get_global_rect().get_center())
		t.ok(q.is_open(), "%s: işarete tıklayınca kart açılmalı" % size)
		await t.frames(3)
		await hand.click(t, buttons(q.card, "Sonra")[0].get_global_rect().get_center())
		t.ok(not q.is_open(), "%s: kart kapanmalı" % size)
		await hand.click(t, m.get_canvas_transform() * crowd[0].global_position)
		t.ok(q.is_open(), "%s: misafire tıklayınca kart açılmalı" % size)
		await t.frames(3)
		await hand.click(t, buttons(q.card, "Önce sayı")[0].get_global_rect().get_center())
		t.ok(got.is_empty() and q.is_open(), "%s: sayısız kabul olmamalı" % size)
		var pick = q.card.find_children("*", "Button", true, false).filter(func(b): return b.toggle_mode and not b.is_queued_for_deletion())
		await hand.click(t, pick[2].get_global_rect().get_center())
		await hand.click(t, buttons(q.card, "Kabul et: 12")[0].get_global_rect().get_center())
		t.ok(got == [[2, 12]] and not q.is_open(), "%s: kabul %s" % [size, got])
	t.root.size = Vector2i(1920, 1080)
