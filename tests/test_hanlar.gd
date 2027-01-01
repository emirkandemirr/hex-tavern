extends RefCounted
# 0.9.9 Hanlar: ayrı kayıtlar ve Borçlu Han (studio/tasarim/hanlar.md)

func clean(g):
	for id in g.inns.ALL:
		for end in ["", ".tmp"]:
			if FileAccess.file_exists(g.inns.path(id) + end): DirAccess.remove_absolute(g.inns.path(id) + end)
	if FileAccess.file_exists(g.inns.BOOK): DirAccess.remove_absolute(g.inns.BOOK)
	g.inns.now = "yol"; g.inns.opened = false; g.inns.done = {}

func debtor(t, id := "borc") -> Node:
	var g = t.gm()
	clean(g)
	var m = await t.open_game()
	g.inns.opened = true
	t.ok(g.inns.switch(id), id + " açılır")
	t.change_scene_to_file("res://Scenes/UI/main.tscn")
	await t.frames(6)
	m = t.current_scene
	m.world_map.process_mode = Node.PROCESS_MODE_DISABLED
	g.order_cooldown = 1000.0
	g.orders = []
	return m

func end(g, week: int, gold: int):
	g.week = week; g.week_pending = false; g.feast = {}
	g.resources["gold"] = gold
	g.week_time = g.WEEK_LENGTH - 0.01
	g.tick_week(0.1)

func test_ayri_kayit(t):
	var g = t.gm()
	clean(g)
	var m = await t.open_game()
	g.resources["gold"] = 4321; g.week = 7
	m.save_now()
	var before := FileAccess.get_file_as_string(g.inns.path("yol"))
	t.ok(not g.inns.can_open("borc") and not g.inns.switch("borc") and g.inns.now == "yol", "sekiz hedeften önce kilitli")
	g.goal_index = g.GOALS.size(); g.check_goals()
	t.ok(g.inns.can_open("borc"), "hedefler bitince açılır")
	m.title_screen.open()
	m.title_screen._toggle_inns()
	await t.frames(3)
	var r: Rect2 = m.title_screen.inn_sign.get_global_rect()
	t.ok(m.title_screen.inn_sign.visible and Rect2(0, 0, 1920, 1080).encloses(r), "kartlar sığar: %s" % r)
	before = FileAccess.get_file_as_string(g.inns.path("yol"))
	m.save_now.call_deferred()      # geciken kayıt yeni hanın dosyasına yazılmamalı
	m.title_screen.open_inn("borc")
	m.save_now()
	await t.frames(8)
	m = t.current_scene
	t.ok(g.inns.now == "borc" and g.week == 1 and g.resources["gold"] == 500 and g.inns.debt == 10000 and g.goal_index == 0, "Borçlu Han baştan başlar: %d altın" % g.resources["gold"])
	t.ok(FileAccess.get_file_as_string(g.inns.path("yol")) == before, "Yol Hanı'nın kaydına dokunulmadı")
	g.resources["gold"] = 77
	m.save_now()
	t.ok(g.inns.peek("borc") == {"week": 1, "stage": 0} and g.inns.peek("yol")["week"] == 7, "iki kayıt")
	t.ok(preload("res://Scripts/Managers/inns.gd").new(g).now == "borc", "seçim yeniden açılışta durur")
	m.start_new_game()
	await t.frames(8)
	t.ok(g.inns.debt == 10000 and g.resources["gold"] == 500 and FileAccess.get_file_as_string(g.inns.path("yol")) == before, "baştan başlamak yalnız bu hanı siler")
	m = t.current_scene
	m.title_screen.open()
	m.title_screen.open_inn("yol")
	await t.frames(8)
	t.ok(g.inns.now == "yol" and g.week == 7 and g.resources["gold"] == 4321 and g.inns.debt == 0, "Yol Hanı kaldığı yerden: hafta %d" % g.week)
	clean(g)

func test_taksit(t):
	var m = await debtor(t)
	var g = t.gm()
	var i = g.inns
	end(g, 1, 5000)
	t.ok(i.debt == 10000 and g.resources["gold"] == 5000 and i.last == "", "tek haftada taksit yok")
	end(g, 2, 1500)
	t.ok(i.debt == 9000 and g.resources["gold"] == 500 and i.due == 2000 and not i.keeps_table(), "ilk taksit: %s" % i.last)
	end(g, 4, 500)
	t.ok(i.debt == 9000 - 500 + 300 and i.due == 1800 + 3000 and g.resources["gold"] == 0, "eksik kalan %%20 büyür: borç %d taksit %d" % [i.debt, i.due])
	g.week = 5
	t.ok(i.keeps_table(), "alacaklı masada")
	g.week = 7
	t.ok(not i.keeps_table(), "iki hafta sonra kalkar")
	end(g, 6, 4800)
	t.ok(i.debt == 4000 and i.due == 4000, "yetişince düzelir: %d %d" % [i.debt, i.due])
	m.save_now()
	t.paused = false
	t.change_scene_to_file("res://Scenes/UI/main.tscn")
	await t.frames(6)
	t.paused = false
	t.ok(i.debt == 4000 and i.due == 4000, "kayıttan")
	g.week = 7; g.week_pending = false; g.resources["gold"] = 2500
	t.ok(i.pay(i.next_pay()) == 2500 and i.due == 1500, "erken ödeme taksitten düşer")
	end(g, 8, 9000)
	t.ok(i.debt == 0 and i.won == 8 and i.done["borc"] == 8 and g.resources["gold"] == 7500 and i.cheer_due(), "borç bitti: %s" % i.last)
	end(g, 10, 9000)
	t.ok(g.resources["gold"] == 9000 and i.won == 8, "bitince taksit yok")
	g.inns.start(); i.debt = 100; i.due = 100; g.week = 12
	i.pay(100)
	t.ok(i.done["borc"] == 8, "kötü sonuç rekoru bozmaz")
	t.paused = false
	clean(g)

func test_tabela_ve_kutlama(t):
	var m = await debtor(t)
	var g = t.gm()
	var sign = m.get_node("CanvasLayer").get_children().filter(func(c): return "total" in c and "when" in c)[0]
	for size in [Vector2i(1920, 1080), Vector2i(1280, 720)]:
		t.root.size = size
		m.fit_ui()
		g.inns.guard = 2
		sign.refresh()
		await t.frames(3)
		var r: Rect2 = sign.get_global_rect()
		t.ok(sign.visible and Rect2(0, 0, 1920, 1080).encloses(r) and r.position.y >= 78 and r.position.x > m.beam.get_global_rect().end.x, "%s borç tabelası: %s" % [size, r])
	t.root.size = Vector2i(1920, 1080); m.fit_ui()
	t.ok(sign.total.text == "Borç: 10.000 altın" and sign.btn.text == "500 öde", sign.total.text + " / " + sign.btn.text)
	sign.btn.pressed.emit()
	t.ok(g.inns.debt == 9500 and g.resources["gold"] == 0, "düğme eldekini öder")
	m.inside = true; sign.refresh()
	t.ok(not sign.visible, "içeride görünmez")
	m.inside = false
	g.inns.debt = 1000; g.inns.due = 1000
	end(g, 2, 3000)
	await t.frames(3)
	await t.click("Devam")
	t.ok(m.find_children("*", "Label", true, false).any(func(l): return l.is_visible_in_tree() and l.text == "Borç kapandı"), "kutlama ekranı")
	await t.click("Oynamaya devam et")
	t.ok(g.inns.cheered and not g.inns.cheer_due(), "bir kez")
	t.paused = false
	clean(g)

func sign_of(m) -> Node:
	return m.get_node("CanvasLayer").get_children().filter(func(c): return "total" in c and "when" in c)[0]

func count(m) -> Dictionary:
	var out := {}
	for s in 40:
		m.map_seed = s * 7919 + 3
		for x in range(-2, 14):
			for y in range(-2, 12):
				var k: String = m.cell_type(Vector2i(x, y))
				out[k] = out.get(k, 0) + 1
	return out

func test_dag(t):
	var m = await debtor(t, "dag")
	var g = t.gm()
	t.ok(m.wild.has("game") and not m.wild.has("fish") and m.cell_type(m.wild["game"]) == "game", "yakında av, göl yok: %s" % m.wild)
	m.wild = {}
	var n := count(m)
	t.ok(not n.has("fish") and n["stone"] > n["wheat"] * 2, "taş çok, göl yok: %s" % n)
	g.week = 5
	g.seasons.part = {}
	t.ok(g.seasons.yield_of("stone", 10) == 15 and g.seasons.yield_of("wood", 10) == 10, "taş bir buçuk kat")
	g.week = 1; g.seasons.part = {}
	t.ok(g.seasons.yield_of("wheat", 8) == 6, "buğday dörtte üç")
	var was: int = g.workers_total
	m.worker_al("fish")
	t.ok(g.workers_total == was, "göl yoksa balıkçı alınmaz")
	var sign := sign_of(m)
	sign.refresh()
	t.ok(sign.visible and not sign.btn.visible and sign.when.text == "Şehir ol: şimdi taverna\nSur kolu: 0/3", sign.when.text)
	g.stage = 3
	end(g, 20, 500)
	t.ok(g.inns.won == 0, "surlar eksik")
	for id in g.army.WALLS: g.army.walls[id] = false
	end(g, 21, 500)
	t.ok(g.inns.won == 21 and g.inns.done["dag"] == 21, "şehir ve üç kol")
	await t.frames(3)
	await t.click("Devam")
	t.ok(m.find_children("*", "Label", true, false).any(func(l): return l.is_visible_in_tree() and l.text == "Dağın şehri"), "kutlama ekranı")
	t.paused = false
	clean(g)

func test_liman(t):
	var m = await debtor(t, "liman")
	var g = t.gm()
	var lakes: Array = m.wild.keys().filter(func(k): return m.cell_type(m.wild[k]) == "fish")
	t.ok(lakes.size() == 3 and m.wild.has("game") and m.wild.has("grape"), "üç göl: %s" % m.wild)
	m.try_unlock(m.wild["fish2"])
	g.resources["gold"] = 5000
	m.try_unlock(m.wild["fish3"])
	t.ok(m.unlocked.any(func(u): return u[2] == "fish"), "göl açılır")
	g.week = 2
	g.resources.merge({"wood": 400, "wheat": 0, "stone": 0, "fish": 30, "gold": 0}, true)
	g.week_time = 90.0
	t.ok(not g.trader_here(), "iki geliş arası yok")
	g.week_time = 50.0
	t.ok(g.trader_sell("wood", 999) == 200 and g.trader_room("wood") == 0, "ilk geliş 100 odun, iki kat")
	t.ok(g.trader_sell("fish", 30) == 120, "balık da alır")
	g.form = [{"week": 1, "wood": 5000, "stone": 0, "wheat": 0}]
	t.ok(g.trader_limit("wood") == 100, "limanda sınır büyümez")
	g.form = []
	g.week_time = 110.0
	await t.frames(2)
	t.ok(g.trader_here() and m.trader_panel.btn.visible and g.trader_sell("wood", 999) == 200, "ikinci geliş")
	t.ok(g.inns.sold == 520 and g.resources["gold"] == 520, "satış sayılır: %d" % g.inns.sold)
	sign_of(m).refresh()
	t.ok(sign_of(m).total.text == "Satış: 520/6.000", sign_of(m).total.text)
	m.save_now()
	var wild: Dictionary = m.wild.duplicate()
	t.change_scene_to_file("res://Scenes/UI/main.tscn")
	await t.frames(6)
	t.ok(g.inns.sold == 520 and t.current_scene.wild == wild, "kayıttan")
	g.inns.sale(5480)
	t.ok(g.inns.won == 2 and g.inns.cheer_due(), "amaç")
	g.inns.now = "yol"
	t.ok(g.trader_prices() == g.TRADER and g.inns.land(5) == "" and g.inns.harvest("stone") == 1.0, "Yol Hanı değişmedi")
	t.paused = false
	clean(g)

func test_sag_ust_kose(t):      # 0.13.1: Hikâye düğmesi, şölen kartı ve tabela üst üste binmez
	var g = t.gm()
	for id in ["borc", "dag", "liman"]:
		var m = await debtor(t, id)
		var btn: Control = m.chapters.btn
		var feast: Control = m.get_node("CanvasLayer/Feast")
		var sign_: Control = m.find_children("*", "PanelContainer", true, false).filter(func(c): return c.get_script() == preload("res://Scripts/UI/inn_ui.gd"))[0]
		for on in [false, true]:
			g.feast = g.make_feast(3, "stone") if on else {}
			g.feast_changed.emit()
			sign_.refresh()
			await t.frames(4)
			t.ok(btn.visible and sign_.visible and feast.visible == on, "%s: parçalar görünür" % id)
			var r: Array = [btn, sign_] + ([feast] if on else [])
			for a in r.size():
				t.ok(t.root.get_visible_rect().encloses(r[a].get_global_rect()), "%s: ekrana sığar %s" % [id, r[a].get_global_rect()])
				for b in a: t.ok(not r[a].get_global_rect().intersects(r[b].get_global_rect()), "%s: üst üste %s %s" % [id, r[a].get_global_rect(), r[b].get_global_rect()])
	clean(g)
