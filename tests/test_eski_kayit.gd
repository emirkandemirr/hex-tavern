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
	t.ok(g.tool_level == 1 and g.delivery_bonus["wheat"] == 1 and g.goal_index >= 2, "seviyeler")
	t.ok(g.tavern_level == 0 and g.week == 1 and g.reputation == 0 and g.token_hand == 0, "yeni alanlar varsayılan")
	t.ok(g.workers_total == 5, "işçi %d" % g.workers_total)
	t.ok(m.placed_buildings.size() == 2, "tanınmayan bina atlanmalı, bilinenler kalmalı")
	t.ok(m.unlocked.size() == 2, "bölgeler")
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
