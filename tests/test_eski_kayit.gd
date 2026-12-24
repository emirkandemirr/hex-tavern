extends RefCounted
# Eski biçimli kayıtlar açılmalı. Bu test kırılıyorsa oyuncu kayıtları bozuluyor demektir: örnekleri değil, kodu düzelt.

func load_fixture(t, name: String) -> Node:
	var g = t.gm()
	g.reset_game()
	t.paused = false
	var f = FileAccess.open(g.SAVE_PATH, FileAccess.WRITE)
	f.store_string(FileAccess.get_file_as_string("res://tests/fixtures/" + name))
	f.close()
	t.change_scene_to_file("res://Scenes/UI/main.tscn")
	await t.frames(6)
	return t.current_scene

func test_v0(t):
	var m = await load_fixture(t, "save_eski_v0.json")
	var g = t.gm()
	t.ok(g.resources["gold"] == 742 and g.resources["stone"] == 18, "kaynaklar")
	t.ok(g.tool_level == 1 and g.building_count == {"blacksmith": 1, "windmill": 1, "lumbermill": 0} and g.goal_index >= 2, "seviyeler")
	t.ok(g.tavern_level == 0 and g.week == 1 and g.reputation == 0 and g.token_hand == 0, "yeni alanlar varsayılan")
	t.ok(g.workers_total == 5, "işçi %d" % g.workers_total)
	t.ok(m.placed_buildings.size() == 2, "tanınmayan bina atlanmalı, bilinenler kalmalı")
	t.ok(m.unlocked.size() == 4 and m.gift_cells == 2 and m.unlocked.any(func(u): return u[2] == "fish") and m.unlocked.any(func(u): return u[2] == "game"), "bölgeler, hediye göl ve av yeri")
	t.ok(g.menu == ["beer"] and g.waiters == 0, "menüde yalnız bira")
	m.save_now()
	var d = JSON.parse_string(FileAccess.get_file_as_string(g.SAVE_PATH))
	t.ok(d["week"] == 1 and d["workers"].size() == 5 and d["buildings"].size() == 2, "yeni biçimde yeniden kaydedilmeli")

func test_v0_1_0(t):
	var m = await load_fixture(t, "save_v0_1_0.json")
	var g = t.gm()
	t.ok(g.tavern_level == 3 and g.week == 3 and g.perk == "crowd" and g.reputation == 6, "hafta ve taverna")
	t.ok(g.orders.size() == 1 and g.orders[0]["qty"] == 3, "sipariş")
	t.ok(g.token_hand == 9 and m.hand_token_node != null, "eldeki jeton")
	t.ok(g.placed_tokens == 2, "haritadaki jeton %d (başlangıç kaynakları taşındıysa jetonlar kaybolur)" % g.placed_tokens)
	t.ok(g.week_pending and t.paused and g.week_stats["beers"] == 50, "yarım kalan hafta özeti yeniden açılmalı")
	t.paused = false

# 0.5.x'in kendi yazdığı kayıtlar (bot, 7. hafta): sipariş, şölen, görev ve hatır kaldığı yerden sürer
func test_v0_5(t):
	var m = await load_fixture(t, "save_v0_5_0.json")
	var g = t.gm()
	t.ok(g.tavern_level == 6 and g.interior.cells.size() == 6 and m.layout == 3 and g.week == 7 and g.workers_total == 45, "0.5.0: seviye, hafta, işçi %d" % g.workers_total)
	t.ok(g.orders.map(func(o): return [o["item"], o["qty"], o["reward"], o["total"], o["table"]]) == [["stone", 18, 303, 150.0, -1], ["stone", 15, 253, 150.0, -1]], "0.5.0: siparişler %s" % [g.orders])
	t.ok(g.feast["stars"] == 2 and g.feast["goods_total"] == 164 and g.quest.is_empty() and g.favors == 0 and g.week_stats["feast_beers"] == 0, "0.5.0: şölen var, görev alanları varsayılan")
	m = await load_fixture(t, "save_v0_5_1.json")
	t.ok(g.quest == {"id": "promise", "reward": 1, "need": 3, "orders": 49, "failed": 0, "beers": 0, "number": 10, "hits": 0}, "0.5.1: görev %s" % g.quest)
	t.ok(g.favors == 2 and g.quests_done == {"promise": 3} and g.beers_last_week == 84 and g.week_stats["feast_beers"] == 37, "0.5.1: hatır ve sayaçlar")
	t.ok(m.guests.quest_ui.tracker.visible and g.orders.size() == 2 and g.orders[0]["reward"] == 162 and g.feast["stars"] == 1, "0.5.1: takip fişi, sipariş, şölen")
	m.save_now()
	t.ok(g.load_game()["quest"]["need"] == 3 and g.quest["id"] == "promise" and g.favors == 2, "yeni biçimde yeniden")
	g.reset_game()

func write(path: String, text: String):
	var f = FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()

# Kesilen yazma ve bozuk dosya oyuncunun ilerlemesini silmemeli
func test_bozuk_kayit(t):
	var g = t.gm()
	for p in DirAccess.get_files_at("user://"):
		if ".bak" in p: DirAccess.remove_absolute("user://" + p)
	await t.open_game()
	g.resources["gold"] = 321
	t.current_scene.save_now()
	t.ok(not FileAccess.file_exists(g.TMP_PATH), "geçici dosya geride kaldı")
	# yazma yarıda kesildi: asıl kayıt sağlam, geçici dosya bozuk
	write(g.TMP_PATH, "{\"resources\": {\"go")
	g.resources["gold"] = 0
	t.ok(not g.load_game().is_empty() and g.resources["gold"] == 321 and not g.save_was_corrupt, "yarım geçici dosya kaydı bozdu")
	# ad değişimi yarıda kaldı: yalnız geçici dosya var
	DirAccess.rename_absolute(g.SAVE_PATH, g.TMP_PATH)
	g.resources["gold"] = 0
	t.ok(not g.load_game().is_empty() and g.resources["gold"] == 321, "geçici dosyadan kurtarma")
	DirAccess.remove_absolute(g.TMP_PATH)
	# asıl kayıt bozuk: saklanır, sonraki bozuk kayıt ilk yedeğin üstüne yazmaz
	for i in 2:
		write(g.SAVE_PATH, "bozuk%d" % i)
		t.ok(g.load_game().is_empty() and g.save_was_corrupt, "bozuk kayıt fark edilmedi")
		g.save_game({})
	t.ok(FileAccess.get_file_as_string(g.SAVE_PATH + ".bak") == "bozuk0", ".bak")
	t.ok(FileAccess.get_file_as_string(g.SAVE_PATH + ".bak2") == "bozuk1", ".bak2")
	g.reset_game()
	t.ok(not g.has_save(), "yeni oyun kaydı silmeli")

func reopen(t) -> Node:
	t.paused = false
	t.current_scene.save_now()
	t.gm().week_pending = false
	t.change_scene_to_file("res://Scenes/UI/main.tscn")
	await t.frames(6)
	return t.current_scene

func test_yuk_ve_bekleme_kaydi(t):
	var m = await t.open_game()
	var g = t.gm()
	m.worker_al("wheat")
	var ws = m.world_map.get_children().filter(func(n): return "assigned_job" in n)
	for w in ws: w.tasinan_miktar = 0; w.tasinan_kaynak_turu = ""
	m.manual_worker.yuk_ver("wood", 3)
	ws[-1].yuk_ver("wheat", 2)      # sonradan alınan işçi
	g.orders = []; g.order_cooldown = 17.5; g.resources["wheat"] = 0
	m.world_map.process_mode = Node.PROCESS_MODE_DISABLED
	m = await reopen(t)
	m.world_map.process_mode = Node.PROCESS_MODE_DISABLED
	t.ok(absf(g.order_cooldown - 17.5) < 1.0, "sipariş beklemesi %f" % g.order_cooldown)
	var loads := {}
	for w in m.world_map.get_children():
		if "assigned_job" in w and w.tasinan_miktar > 0:
			loads[w.tasinan_kaynak_turu] = w.tasinan_miktar
			t.ok(w.current_state == w.State.RETURNING and w.get_node("CarriedItem").visible and w.assigned_job == w.tasinan_kaynak_turu, "yüklü işçi eve dönmeli")
	# kapıda yeniden doğan işçi yükünü ilk karelerde teslim etmiş olabilir
	loads["wheat"] = loads.get("wheat", 0) + g.resources["wheat"]
	t.ok(loads == {"wood": 3, "wheat": 2} and g.workers_total == 4, "yük %s, işçi %d" % [loads, g.workers_total])
	var wood = g.resources["wood"]
	m.manual_worker.on_arrival("base")
	t.ok(g.resources["wood"] == wood + 4, "3 odun + kerestenin 1 bonusu: kayıttan dönen yük teslim edilmeli")

func test_avantaj_onerisi_kaydi(t):
	await t.open_game()
	var g = t.gm()
	g.week_time = g.WEEK_LENGTH - 0.001
	await t.frames(3)
	var offer = g.perk_offer.duplicate()
	t.ok(offer.size() == 3 and JSON.parse_string(FileAccess.get_file_as_string(g.SAVE_PATH))["perk_offer"] == offer, "öneri özet açılınca kaydedilmeli")
	for i in 4:
		var m = await reopen(t)
		await t.click("Devam")
		var names := []
		for b in m.find_children("*", "Button", true, false):
			for id in g.PERKS:
				if b.is_visible_in_tree() and b.text.begins_with(g.PERKS[id]["name"]): names.append(id)
		t.ok(t.paused and names == offer, "kapat-aç %d: %s yerine %s" % [i, offer, names])
	g.start_next_week(offer[0])
	t.ok(g.perk_offer.is_empty(), "sonraki hafta yeni öneri çekilmeli")
	t.paused = false
