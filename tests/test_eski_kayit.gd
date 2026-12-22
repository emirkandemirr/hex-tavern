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
