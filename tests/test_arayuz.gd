extends RefCounted
# Arayüz davranışı: onay, bildirim, ipucu, menü düzeni, yazılar (studio/tasarim/deneyim.md kabul ölçütleri)

func quiet(t) -> Node:
	var m = await t.open_game()
	m.world_map.process_mode = Node.PROCESS_MODE_DISABLED
	t.gm().order_cooldown = 1000.0
	return m

func clear_tips(m):
	m.tips.current = {}
	m.tips.queue.clear()

func shown(m) -> String: return m.tips.current.get("text", "")

func button(root: Node, text: String) -> Button:
	for b in root.find_children("*", "Button", true, false):
		if b.text == text: return b
	return null

func click(t, p: Vector2, btn := MOUSE_BUTTON_LEFT):
	for down in [true, false]:
		var e = InputEventMouseButton.new()
		e.button_index = btn; e.pressed = down
		e.position = p; e.global_position = p
		t.root.push_input(e, true)
	await t.frames(1)

func screen(t, m, local: Vector2) -> Vector2:
	return t.root.get_canvas_transform() * m.world_map.to_global(local)

func test_giris_ekrani(t):
	var m = await quiet(t)
	var g = t.gm()
	var ts = m.title_screen
	t.ok(not ts.visible and not ts.wanted(t), "testte kendiliğinden açılmaz")
	g.resources["gold"] = 777
	m.save_now()
	g.week_pending = true
	button(m, "Ana menü").pressed.emit()
	t.ok(not ts.visible, "hafta özeti varken açılmamalı")
	g.week_pending = false
	var cam = m.get_node("Camera2D")
	var at: Vector2 = cam.position
	button(m, "Ana menü").pressed.emit()
	await t.frames(3)
	t.ok(ts.visible and t.paused and not m.get_node("CanvasLayer").visible, "menü oyunu durdurur")
	t.ok(ts.go.text == "Devam et" and ts.state.text.contains("777"), "kayıt özeti: %s" % ts.state.text)
	for s in [Vector2i(1920, 1080), Vector2i(1280, 720), Vector2i(1024, 768)]:
		t.root.size = s
		await t.frames(3)
		t.ok(t.root.get_visible_rect().encloses(ts.box.get_parent().get_global_rect()), "%s sığar %s" % [s, ts.box.get_parent().get_global_rect()])
	t.root.size = Vector2i(1920, 1080)
	button(m, "Yeni oyun").pressed.emit()
	await t.frames(3)
	t.ok(m.new_game_panel.size.y < 320 and m.new_game_panel.size.x <= 645, "onay paneli %s" % m.new_game_panel.size)
	t.ok(m.new_game_panel.visible and g.has_save() and g.resources["gold"] == 777, "ilk düğme silmemeli")
	button(m, "Vazgeç").pressed.emit()
	t.ok(not m.new_game_panel.visible and ts.visible and t.paused and g.resources["gold"] == 777, "Vazgeç menüye döner")
	button(m, "Yeni oyun").pressed.emit()
	await key(t, KEY_ESCAPE)
	t.ok(not m.new_game_panel.visible and ts.visible, "Esc önce onayı kapatır")
	await key(t, KEY_ESCAPE)
	t.ok(not ts.visible and not t.paused and m.get_node("CanvasLayer").visible, "Esc = Devam et")
	await t.create_timer(0.9).timeout
	t.ok(cam.position.distance_to(at) < 1.0, "kamera yerine döner")
	await key(t, KEY_ESCAPE)
	t.ok(ts.visible, "oyunda Esc menüyü açar")
	ts.close()
	m.menu_board.toggle()
	await key(t, KEY_ESCAPE)
	t.ok(not ts.visible and not m.menu_board.visible, "Esc önce açık tahtayı kapatır")
	ts.open()
	button(m, "Yeni oyun").pressed.emit()
	button(m, "Sil ve yeniden başla").pressed.emit()
	await t.frames(4)
	t.ok(not t.paused and g.resources["gold"] == 500 and t.current_scene != m, "yeni oyun")

func test_giris_kayitsiz(t):
	var m = await quiet(t)
	var g = t.gm()
	for p in [g.SAVE_PATH, g.TMP_PATH]:
		if FileAccess.file_exists(p): DirAccess.remove_absolute(p)
	var ts = m.title_screen
	ts.fresh = true
	ts.open(true)
	t.ok(ts.go.text == "Oyuna başla" and not ts.new_btn.visible, "ilk açılış")
	ts._keep()
	m._notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	t.ok(not g.has_save(), "başlanmamış oyun kayıt bırakmaz")
	ts.go.pressed.emit()
	t.ok(not ts.visible and not t.paused, "oyun başlar")
	# açılışta taverna içi hazırlanırken zaman durur; bitince menünün arkasında oyun başlamasın
	m.hold_time(true)
	ts.open(true)
	m.hold_time(false)
	t.ok(ts.visible and t.paused, "hazırlık bitince menü açıkken oyun durur")
	ts.close()
	t.ok(not t.paused, "kapanınca oyun yürür")
	# savaş denemesine gidiş ve dönüş
	g.resources["gold"] = 640
	ts.open()
	button(m, "Savaş denemesi").pressed.emit()
	await t.frames(6)
	var back = t.current_scene.find_child("ana_menu", true, false)
	t.ok(back != null and not t.paused, "deneme meydanı açılır")
	if back == null: return
	back.pressed.emit()
	await t.frames(6)
	t.ok(t.current_scene.get("title_screen") != null and g.resources["gold"] == 640, "oyuna dönülür, kayıt durur")

func key(t, code: int):
	for down in [true, false]:
		var e = InputEventKey.new()
		e.keycode = code
		e.pressed = down
		t.root.push_input(e, true)
	await t.frames(1)

func test_bildirim_ve_ipucu(t):
	var m = await quiet(t)
	clear_tips(m)
	m.tips.tip("siparis")
	t.ok(shown(m) == m.tips.TIPS["siparis"], "ipucu görünmeli")
	m.tips.notify("Deneme", "hata")
	t.ok(shown(m) == "Deneme" and m.tips.label.text == "! Deneme", "bildirim öne geçmeli")
	m.tips.notify("Deneme", "hata")
	t.ok(m.tips.queue.size() == 1, "aynı bildirim yinelenmemeli")
	m.tips._process(3.1)
	t.ok(shown(m) == m.tips.TIPS["siparis"], "ipucu geri dönmeli")
	m.tips._process(12.1)
	m.tips.tip("siparis")
	t.ok(shown(m) == "", "ipucu ikinci kez görünmemeli")
	for i in 9: m.tips.notify("n%d" % i)
	t.ok(m.tips.queue.size() <= 2, "sıra en çok 3 öğe")
	clear_tips(m)
	m.save_now()
	t.gm().tips_seen = {}
	t.gm().load_game()
	t.ok(t.gm().tips_seen.has("siparis"), "görülen ipucu kaydedilmeli")
	clear_tips(m)
	m.tips.tip("hosgeldin")
	m.tips._process(12.1)
	t.ok(shown(m) == m.tips.TIPS["kamera"], "hoş geldinden sonra kamera")
	for id in m.tips.TIPS:
		clear_tips(m)
		t.gm().tips_seen = {}
		m.tips.tip(id)
		await t.frames(4)
		var r: Rect2 = m.tips.panel.get_global_rect()
		t.ok(m.tips.panel.visible and r.size.y < 200 and r.size.y > 30 and r.size.x <= 705, "ipucu paneli %s: %s" % [id, r])
	clear_tips(m)

func test_bitis_paneli(t):
	var m = await quiet(t)
	var g = t.gm()
	g.goal_index = g.GOALS.size() - 1
	g.add_resource("gold", 5000)
	await t.frames(3)
	t.ok(m.win_panel.visible and m.win_panel.size.y < 320, "bitiş paneli açılmalı %s" % m.win_panel.size)
	button(m, "Oynamaya devam et").pressed.emit()
	g.add_resource("gold", 5)
	t.ok(not m.win_panel.visible, "kapatılan panel geri açılmamalı")
	m.save_now()
	t.change_scene_to_file("res://Scenes/UI/main.tscn")
	await t.frames(6)
	t.current_scene.update_goal_ui()
	t.ok(not t.current_scene.win_panel.visible, "bitmiş kayıt açılışta panel göstermemeli")

func test_isci_alma(t):
	var m = await quiet(t)
	var g = t.gm()
	var info = m.worker_info[m.farmer_button]      # düğmede altın ikonu + bedel ve çalışan sayısı
	t.ok(m.farmer_button.text == "Çiftçi" and info["cost"].nums["gold"].text == "50" and info["count"].text == "1 kişi", "işçi düğmesi: " + info["count"].text)
	m._on_farmer_button_pressed()
	var w = m.world_map.get_child(-1)
	t.ok("assigned_job" in w and w.position.distance_to(m.get_node("WorldMap/Tavern").position) < 60, "işçi kapıda doğmalı")
	t.ok(info["count"].text == "2 kişi" and g.resources["gold"] == 450, "sayı ve altın")
	clear_tips(m)
	g.resources["gold"] = 30
	m._on_miner_button_pressed()
	t.ok(shown(m) == "Yetersiz kaynak: 20 altın daha gerekli." and g.resources["gold"] == 30, shown(m))

func test_hata_nedenleri(t):
	var m = await quiet(t)
	var g = t.gm()
	g.resources.merge({"gold": 80, "wood": 10, "stone": 5}, true)
	clear_tips(m)
	m.try_start_building("blacksmith")
	t.ok(shown(m) == "Yetersiz kaynak: 20 altın ve 5 taş daha gerekli." and m.current_ghost == null, shown(m))
	clear_tips(m)
	g.resources["gold"] = m.unlock_cost() - 40
	var fog = m.fog_layer.get_used_cells()[0]
	m.try_unlock(fog)
	t.ok(shown(m) == "Bu bölge için 40 altın daha gerekli." and m.unlocked.is_empty(), shown(m))
	clear_tips(m)
	g.building_count["blacksmith"] = g.MAX_BUILDINGS
	m.try_start_building("blacksmith")
	m.refresh_build_buttons()
	t.ok(shown(m) == "Bu yapıdan daha fazla kurulamaz." and m.build_buttons["blacksmith"].get_meta("status").text == "En çok 3, tamam" and not m.build_buttons["blacksmith"].get_meta("cost").visible, shown(m))
	g.building_count["blacksmith"] = 1
	g.resources.merge({"gold": 900, "wood": 90, "stone": 90}, true)
	m.try_start_building("blacksmith")
	m._process(0.0)
	t.ok(m.hint_text(Vector2i.ZERO, null).contains("Esc: vazgeç"), "yapı ipucu")
	for c in [[m.world_to_cell(m.get_node("WorldMap/Tavern").position + Vector2(83, 96)), "Burası dolu. Boş bir hex seç."], [Vector2i(-4, 6), "Buraya yapı kurulamaz."], [fog, "Önce elindekini yerleştir."]]:
		clear_tips(m)
		m.current_ghost.position = m.cell_to_world(c[0])
		var e = InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT; e.pressed = true
		m._unhandled_input(e)
		t.ok(shown(m) == c[1] and g.resources["gold"] == 900 and m.current_ghost != null, "%s yerine %s" % [c[1], shown(m)])
	var esc = InputEventKey.new()
	esc.keycode = KEY_ESCAPE; esc.pressed = true
	t.root.push_input(esc, true)
	await t.frames(1)
	t.ok(m.current_ghost == null and g.resources["gold"] == 900, "Esc yapıyı iptal etmeli")

# Gerçek fare olayıyla: elde jeton varken sis altın harcamaz, yokken harcar
func test_sis_tiklamasi(t):
	var m = await quiet(t)
	var g = t.gm()
	var cam = m.get_node("Camera2D")
	var fog = m.fog_layer.get_used_cells()[0]
	cam.global_position = m.world_map.to_global(m.cell_to_world(fog))
	await t.frames(3)
	var p = screen(t, m, m.cell_to_world(fog))
	m.set_hand(6)
	clear_tips(m)
	await click(t, p)
	t.ok(g.resources["gold"] == 500 and m.unlocked.is_empty(), "elde jetonla sis altın harcadı")
	t.ok(shown(m) == "Önce elindekini yerleştir.", shown(m))
	m.set_hand(0)
	var cost = m.unlock_cost()
	await click(t, p)
	t.ok(g.resources["gold"] == 500 - cost and m.unlocked.size() == 1, "bölge açılmalı")
	var texts = []
	for l in m.world_map.find_children("*", "Label", false, false): texts.append(l.text)
	t.ok("-%d altın" % cost in texts, "yüzen maliyet yazısı")

func test_menu_duzeni(t):
	var m = await quiet(t)
	var g = t.gm()
	m.toggle_build_menu()
	await t.create_timer(0.4).timeout
	for b in m.build_buttons.values() + [m.tavern_button, m.token_button]:
		t.ok(b.get_meta("pic").size.x >= 76, "bina rozeti küçük")
	var ham: Rect2 = m.btn_toggle_menu.get_global_rect()
	var all = m.build_buttons.values() + [m.tavern_button, m.token_button]
	for lv in [0, g.MAX_TAVERN_LEVEL - 1, g.MAX_TAVERN_LEVEL]:
		g.tavern_level = lv
		m.refresh_build_buttons()
		await t.frames(2)
		for b in all:
			t.ok(b.size.x <= 264.5 and not b.get_global_rect().intersects(ham), "düğme taşıyor: %s %s" % [b.text, b.size])
			t.ok(b.get_global_rect().end.y <= 1080 and b.get_global_rect().position.x >= 312 - 1, "düğme ekran dışında: %s" % b.get_global_rect())
	t.ok(m.menu_info.is_visible_in_tree() and m.menu_info.get_global_rect().end.y <= 1080 and all.all(func(b): return not b.get_global_rect().intersects(m.menu_info.get_global_rect())), "bilgi şeridi %s" % m.menu_info.get_global_rect())
	for id in ["", "blacksmith", "windmill", "lumbermill", "tavern", "token"]:
		m.set_menu_info(id)
		t.ok(m.menu_info_label.text != "" and m.menu_info_label.get_minimum_size().x < 1340, "bilgi metni: " + id)
	g.tavern_level = 0
	t.ok(m.info_text("tavern") == "Yeni masaya yer açar. Bütün fiyatlar %10 artar, turda işlenen bira 2 yerine 3", m.info_text("tavern"))
	var r: Rect2 = m.token_button.get_global_rect()
	await click(t, Vector2(r.end.x - 5, r.get_center().y))
	t.ok(g.token_hand != 0 and g.tokens_bought == 1, "jeton düğmesinin sağ kenarı jeton almalı")
	t.ok(not m.is_menu_open, "jeton alınca menü kapanmalı")
	await t.create_timer(0.4).timeout
	await click(t, ham.get_center())
	t.ok(m.is_menu_open, "çekiç menüyü açmalı")

func test_yazilar_sigar(t):
	var m = await quiet(t)
	var g = t.gm()
	for k in g.resources: g.add_resource(k, 9999 - g.resources[k])
	await t.frames(3)
	var labels = [m.stone_label, m.wood_label, m.wheat_label, m.gold_label, m.beer_label]
	for i in 5:
		var l: Label = labels[i]
		var r: Rect2 = l.get_global_transform() * Rect2(Vector2.ZERO, l.get_minimum_size())
		# rozetin görünen kısmı resmin ortadaki %78'i
		var limit: float = 1e9
		if i < 4:
			var nx: Rect2 = labels[i + 1].get_parent().get_global_rect()
			limit = nx.position.x + nx.size.x * 0.11
		t.ok(r.end.x < limit, "%s sayısı sonraki ikona değiyor (%d > %d)" % [l.name, r.end.x, limit])
		t.ok(absf(l.global_position.y - labels[0].global_position.y) < 0.5, "taban çizgisi " + l.name)
	# hedef paneli 460 px; altındaki 3 siparişle birlikte işçi düğmelerine (y 822) değmez
	var gp: Control = m.goal_panel
	g.orders = []
	for i in 3: g.orders.append({"item": "wheat", "qty": 18, "reward": 236, "left": 150.0, "total": 150.0})
	g.orders_changed.emit()
	for i in g.GOALS.size() + 1:      # sonuncusu: Şöhret satırı
		g.goal_index = i
		if i < g.GOALS.size() and g.GOALS[i]["id"] == "gold": g.resources["gold"] = 2999
		m.win_seen = true
		m.update_goal_ui()
		await t.frames(3)
		t.ok(gp.size.x <= 461 and gp.size.y < 200, "hedef %d paneli taşıyor: %s" % [i, gp.get_global_rect()])
		for l in [m.goal_label, m.goal_how, m.goal_count]:
			t.ok(gp.get_global_rect().encloses(l.get_global_rect()), "hedef %d yazısı taşıyor: %s" % [i, l.text])
		var op: Rect2 = m.orders_panel.get_global_rect()
		t.ok(op.position.y >= gp.get_global_rect().end.y and op.end.y < 822, "hedef %d: sipariş paneli %s" % [i, op])

func test_yuzen_yazi_turkce(t):
	var m = await quiet(t)
	var g = t.gm()
	for k in ["wood", "wheat", "stone"]:
		var w = m.manual_worker
		w.tasinan_kaynak_turu = k; w.tasinan_miktar = 1
		w.on_arrival("base")
		var l = m.world_map.get_child(-1)
		t.ok(l is Label and l.text.ends_with(" " + g.RES_TR[k]), "yüzen yazı")
		var c = l.position + l.get_minimum_size() / 2.0
		var yapi = t.get_first_node_in_group("depot_" + k)
		t.ok(yapi != null and c.distance_to(yapi.position + Vector2(0, -40)) < 2.0, "yazı yapının üstünde olmalı")
	var res = m.get_node("WorldMap/Tree2")
	m.attach_token(res, 8)
	m.get_node("WorldMap/DiceTower/Timer").wait_time = 3.0
	t.ok(m.hint_text(Vector2i(6, 6), res) == "Odun: 10/10\nJeton 8: yaklaşık 22 saniyede bir +6 odun. Sağ tık: geri al", m.hint_text(Vector2i(6, 6), res))
	g.zar_sonucu_islesin(8)
	for l in m.world_map.find_children("*", "Label", false, false):
		t.ok(not (l.text.contains("wood") or l.text.contains("wheat") or l.text.contains("stone")), "İngilizce yazı: " + l.text)

func test_siparis_olayi(t):
	var m = await quiet(t)
	var g = t.gm()
	var got = []
	var on = func(k, o): got.append([k, o.get("rep_lost", -1), o.get("total", 0)])
	g.order_event.connect(on)
	g.resources["beer"] = 20
	g.order_cooldown = 0.0
	g.tick_orders(0.01)
	t.ok(got.size() == 1 and got[0][0] == "new" and got[0][2] in [50.0, 70.0, 110.0], "yeni sipariş olayı")
	g.order_cooldown = 1000.0
	g.reputation = 1
	g.tick_orders(200.0)
	t.ok(got.size() == 2 and got[1][0] == "failed" and got[1][1] == 1, "kaçan sipariş olayı")
	g.order_event.disconnect(on)

# 1280x720: en küçük yazı ekranda ~16 px, hiçbir şey taşmaz; pencere büyüyünce tam boy geri gelir
func test_kucuk_pencere(t):
	var m = await quiet(t)
	var g = t.gm()
	var shelf_top: float = m.menu_shelf.offset_top
	t.root.size = Vector2i(1280, 720)
	g.orders = []
	for i in 3: g.orders.append({"item": "wheat", "qty": 18, "reward": 236, "left": 150.0, "total": 150.0})
	g.orders_changed.emit()
	g.feast = g.make_feast(3, "wheat", 6)
	g.feast_changed.emit()
	g.building_count["blacksmith"] = g.MAX_BUILDINGS
	m.toggle_build_menu()
	await t.create_timer(0.5).timeout
	for c in m.get_node("CanvasLayer").find_children("*", "Control", true, false):
		if (c is Label or (c is Button and c.text != "")) and c.is_visible_in_tree():
			t.ok(c.get_theme_font_size("font_size") * 720.0 / 1080.0 >= 15.9, "küçük yazı: " + c.text)
	var screen := Rect2(0, 0, 1920, 1080)
	var cards = m.build_buttons.values() + [m.tavern_button, m.token_button]
	t.ok(screen.encloses(m.worker_btn.get_global_rect()), "işçi düğmesi taşıyor")
	for b in cards:
		t.ok(screen.encloses(b.get_global_rect()) and not b.get_global_rect().intersects(m.btn_toggle_menu.get_global_rect()), "düğme taşıyor: " + b.text)
	for b in cards:
		t.ok(m.menu_shelf.get_global_rect().encloses(b.get_global_rect()) and not b.get_global_rect().intersects(m.menu_info.get_global_rect()), "kart rafa sığmıyor: " + b.text)
	var feast: Control = m.get_node("CanvasLayer/Feast")
	t.ok(screen.encloses(feast.get_global_rect()), "şölen paneli %s" % feast.get_global_rect())
	for i in g.GOALS.size() + 1:
		g.goal_index = i
		m.win_seen = true
		m.update_goal_ui()
		await t.frames(3)
		var op: Rect2 = m.orders_panel.get_global_rect()
		t.ok(m.goal_panel.get_global_rect().end.x < m.beam.position.x and op.end.y < 822 and op.position.y >= m.goal_panel.get_global_rect().end.y, "hedef %d: %s" % [i, op])
	t.root.size = Vector2i(1920, 1080)
	await t.frames(2)
	t.ok(m.goal_how.get_theme_font_size("font_size") == 20 and m.menu_shelf.offset_top == shelf_top, "tam boy geri gelmeli")

# İşçi rafı: kartlar rafa, yazılar karta sığar; eksi düğmesi ne bedele ne sayaca değer. Bedel 5 haneye çıksa da.
func test_isci_rafi(t):
	var m = await t.open_game()
	var g = t.root.get_node("GameManager")
	m.toggle_worker_menu()
	await t.create_timer(0.4).timeout
	for size in [Vector2i(1920, 1080), Vector2i(1280, 720)]:
		t.root.size = size
		m.fit_ui()
		for idle in [0, 3]:
			for workers in [5, 90]:
				g.workers_total = workers
				m.workers_idle = idle
				for b in m.worker_info: m.worker_info[b]["n"] = 30
				m.refresh_build_buttons()
				await t.frames(2)
				for b in m.worker_info:
					var info = m.worker_info[b]
					var card: Rect2 = b.get_global_rect()
					var less: Rect2 = info["less"].get_global_rect()
					t.ok(m.worker_shelf.get_global_rect().encloses(card) and card.encloses(less) and not card.intersects(m.worker_hint.get_global_rect()), "%s rafa sığmıyor %s" % [b.text, card])
					t.ok(not card.intersects(m.worker_btn.get_global_rect()) and not card.intersects(m.btn_toggle_menu.get_global_rect()), "kart düğmeye biniyor")
					var top = info["free"] if idle > 0 else info["cost"]
					t.ok(top.visible and info["free"].visible != info["cost"].visible, "ya bedel ya boştan geçer")
					var wide: float = top.get_combined_minimum_size().x
					t.ok(top.global_position.x + wide <= card.end.x - 12 and info["count"].global_position.x + info["count"].get_combined_minimum_size().x < less.position.x, "%s %s: yazı taşıyor" % [size, b.text])
				for job in ["", "wheat", "stone", "wood"]:
					m.set_worker_hint(job)
					t.ok(m.worker_hint.get_minimum_size().x < m.worker_shelf.size.x, "ipucu sığmalı: " + m.worker_hint.text)
	t.root.size = Vector2i(1920, 1080)
	await t.frames(2)
	m.toggle_build_menu()
	t.ok(m.is_menu_open and not m.is_worker_open, "iki raf birlikte açılmaz")
	await t.create_timer(0.4).timeout
	t.ok(not m.worker_menu.visible, "kapalı raf görünmez")
	await click(t, m.worker_btn.get_global_rect().get_center())
	t.ok(m.is_worker_open and not m.is_menu_open, "işçi düğmesi rafı açar")
	await t.create_timer(0.4).timeout
	var less: Button = m.worker_info[m.miner_button]["less"]
	var gold: int = g.resources["gold"]
	var before: int = m.workers_of("stone").size()
	await click(t, less.get_global_rect().get_center())
	t.ok(m.workers_of("stone").size() == before - 1 and m.workers_idle == 1 and g.resources["gold"] >= gold, "eksi işçi almaz, boşa alır")
# Hedef açıklamasında son satıra tek kelime düşmez: her genişlikte satırlar etiketin kendi kırmasıyla okunur
func test_hedef_metni_tek_kelime_dusurmez(t):
	var m = await t.open_game()
	var texts: Array = t.gm().GOALS.map(func(g): return g["how"])
	texts.append("Hafta sonunda bir şölen daveti seç. İstenen birayı ve malı hafta bitmeden ver.")
	var l: Label = m.goal_how
	var wrapped := 0
	var bad := []
	for how in texts:
		m.set_goal_text("Hedef", how, "", "", 0.0)
		for w in range(260, 400, 10):
			var p := TextParagraph.new()
			p.width = w
			p.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
			p.add_string(l.text, l.get_theme_font("font"), l.get_theme_font_size("font_size"))
			if p.get_line_count() < 2: continue
			wrapped += 1
			var r := p.get_line_range(p.get_line_count() - 1)
			var last := l.text.substr(r.x, r.y - r.x).strip_edges()
			if not "\u00a0" in last and not " " in last: bad.append("%s (%d)" % [last, w])
	t.ok(wrapped > 50, "metinler gerçekten satıra bölündü: %d" % wrapped)
	t.ok(bad.is_empty(), "son satırda tek kelime: %s" % [bad])
