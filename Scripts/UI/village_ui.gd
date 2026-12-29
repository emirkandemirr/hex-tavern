extends PanelContainer
# Köy tahtası: sıradaki aşamanın işleri ve şöleni, pazar, mahalleler, nüfus. İtibar plakasındaki "Köy" düğmesi açar; oyun durmaz.

const UIStyle = preload("res://Scripts/UI/ui_style.gd")

var main: Node
var title: Label
var list: GridContainer      # dörtten çok satır iki sütuna dizilir
var rows := {}               # iş -> {state, btn}
var note: Label
var tidy: Button             # yalnız fazla yol varken görünür
var path: Label              # sıradaki aşama için ne gerekiyor, ne tamam
var stale := true
var used := {}               # bu yenilemede görünen satırlar


func setup(p_main: Node):
	main = p_main


func _ready():
	UIStyle.panel(self, "sign")
	visible = false
	z_index = 15
	custom_minimum_size = Vector2(700, 0)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	add_child(v)
	var head := HBoxContainer.new()
	v.add_child(head)
	title = UIStyle.text("Köy", 30, false, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	tidy = Button.new()
	UIStyle.button(tidy, 19)
	tidy.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	tidy.tooltip_text = "Gereksiz yolları söker, taşını geri verir. Bütün yapılar yola bağlı kalır."
	tidy.pressed.connect(func():
		var n: int = main.village.tidy_roads()
		main.tips.notify("%d fazla yol söküldü, taşı geri geldi. Boşalan yere yapı kurabilirsin." % n, "iyi"))
	head.add_child(tidy)
	var close := Button.new()
	close.text = "Kapat"
	UIStyle.button(close, 19, "btn")
	close.pressed.connect(toggle)
	head.add_child(close)
	path = UIStyle.text("", 21, false, true)
	path.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(path)
	list = GridContainer.new()
	list.add_theme_constant_override("h_separation", 12)
	list.add_theme_constant_override("v_separation", 10)
	v.add_child(list)
	list.add_child(_row("road", "road", "Taş yol", "Taverna kapısından başla, yan yana 3 yol döşe. Ucu demirciye, değirmene ya da keresteye değsin."))
	list.add_child(_row("house", "house", "Evler", "Evi bir yolun ya da başka bir evin yanına kur."))
	list.add_child(_row("market", "market", "Pazar yeri", "Tavernanın yanına ya da bir yolun yanına kur. Seçtiğin yemeği müşteriler daha çok ister."))
	list.add_child(_row("barracks", "barracks", "Kışla", "Asker toplamanı sağlar. Bir yolun ya da evin yanına kur."))
	list.add_child(_row("gate", "gate", "Şehir kapısı", "Tavernaya bağlı yolun 4 adım uzaktaki parçasına kur. Sonra sur yapabilirsin."))
	for id in GameManager.WORKS:
		list.add_child(_row(id, id, GameManager.WORKS[id]["name"], GameManager.WORKS[id]["text"]))
	list.add_child(_row("feast", "beer", "Kuruluş şöleni", "Son adım budur. Birayı azar azar verebilirsin."))
	for id in GameManager.DISTRICTS:
		list.add_child(_row(id, id, GameManager.DISTRICTS[id]["name"], GameManager.DISTRICTS[id]["text"]))
	note = UIStyle.text("", 19)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size = Vector2(660, 0)
	v.add_child(note)
	GameManager.village_changed.connect(func(): stale = true)
	GameManager.resource_changed.connect(func(_t, _a): stale = true)
	GameManager.orders_changed.connect(func(): stale = true)
	GameManager.week_ended.connect(func(): visible = false)


func _row(id: String, icon: String, name_: String, quote: String) -> Control:
	var slip := PanelContainer.new()
	UIStyle.panel(slip, "slip")
	slip.custom_minimum_size.x = 660
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	slip.add_child(row)
	row.add_child(UIStyle.icon(icon, 64))
	var mid := VBoxContainer.new()
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid.add_theme_constant_override("separation", 0)
	row.add_child(mid)
	mid.add_child(UIStyle.text(name_, 22, true, true))
	var q := UIStyle.text(quote, 18, true)
	q.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mid.add_child(q)
	var state := UIStyle.text("", 19, true, true)
	mid.add_child(state)
	var b := Button.new()
	UIStyle.button(b, 19, "btn_main")
	b.custom_minimum_size = Vector2(112, 50)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(_press.bind(id))
	row.add_child(b)
	rows[id] = {"quote": q, "slip": slip, "state": state, "btn": b}
	return slip


func toggle():
	visible = not visible
	if visible:
		for b in [main.menu_board, main.army_board, main.event_panel]:
			if b.visible: b.toggle()
	stale = true
	UIStyle.sfx(self, "collect", -10.0)


func _press(id: String):
	var g := GameManager
	match id:
		"gate" when g.gate:
			main.army_board.show_page("walls")
		"barracks" when g.army.barracks:
			visible = false
			main.army_board.toggle()
			return
		"feast":
			var was: int = g.stage
			if g.give_founding() > 0:
				UIStyle.sfx(self, "coin", -8.0)
				if g.stage > was:
					visible = false
				main.save_now.call_deferred()
			elif not g.can_found():
				main.error("Önce %s Sonra bira verirsin." % path_text().get_slice(": ", 1))
			else:
				g.founding_hold = not g.founding_hold
				UIStyle.sfx(self, "collect", -10.0)
				g.village_changed.emit()
				main.save_now.call_deferred()
			return
		"market" when g.market:
			g.next_featured()
			UIStyle.sfx(self, "collect", -10.0)
			main.save_now.call_deferred()
			return
		"market" when not g.can_afford(g.MARKET_COST):
			g.market_hold = not g.market_hold
			UIStyle.sfx(self, "collect", -10.0)
			g.village_changed.emit()
			main.save_now.call_deferred()
			return
		"coopers" when id in g.districts:
			if g.age_beer():
				UIStyle.sfx(self, "build", -8.0)
				main.save_now.call_deferred()
			else:
				main.error("Fıçıda bira var, haftayı bekle." if g.aged_next > 0 else "Ayıracak %d bira yok." % g.AGED_BEER)
			return
	main.village.start(id)
	if main.current_ghost != null or main.clearing:
		visible = false


func _cost(cost: Dictionary) -> String:
	return "Bedel: " + ", ".join(cost.keys().map(func(k): return "%d %s" % [cost[k], GameManager.RES_TR[k]]))


# state: satırın son sözü, btn: düğme yazısı ("" = düğme yok), off: şimdi basılamaz görünür
func _show(id: String, state: String, btn := "", off := false):
	var r: Dictionary = rows[id]
	used[id] = true
	r["slip"].visible = true
	r["state"].text = state
	r["state"].visible = state != ""
	r["btn"].visible = btn != ""
	r["btn"].text = btn
	UIStyle.set_kind(r["btn"], "btn_main", off)


func path_text() -> String:
	var g := GameManager
	if g.stage >= g.FOUND_BEER.size():
		return ""
	var done := func(now: int, need: int) -> String: return "tamam" if now >= need else "%d/%d" % [now, need]
	var first: String = ["yol " + ("tamam" if g.road_ready else "eksik"), "pazar " + ("tamam" if g.market else "eksik"), "mahalle " + done.call(g.districts.size(), g.FOUND_DISTRICTS)][g.stage]
	return "%s olmak için: %s, ev %s, bira %s." % [["Köy", "Kasaba", "Şehir"][g.stage], first, done.call(g.houses, g.FOUND_HOUSES[g.stage]), done.call(g.founding, g.found_beer())]


func refresh():
	var g := GameManager
	used.clear()
	title.text = ["Köy kuruluyor", "Köy", "Kasaba", "Şehir"][g.stage]
	if g.stage == 0:
		var n: int = main.village.linked.size()
		var road := "Tamam" if g.road_ready else "Bağlı yol: %d/%d hücre" % [n, g.ROAD_NEED]
		if not g.road_ready and n >= g.ROAD_NEED:
			road = "Yol bir işliğe de değmeli: demirci, değirmen ya da kereste"
		_show("road", road, "Döşe", not g.can_afford(g.road_cost()))
	# kasabada sıradaki aşamanın işleri mahalleler bitince görünür
	var next: bool = g.stage < 2 or g.stage == 2 and g.districts.size() >= g.FOUND_DISTRICTS
	if next:
		var need: int = g.FOUND_HOUSES[g.stage]
		_show("house", "Ev: %d/%d" % [g.houses, need], "Kur" if g.houses < g.house_limit() else "", not g.can_afford(g.house_cost()))
	rows["market"]["quote"].visible = not g.market
	if g.market:
		_show("market", "Öne çıkan: %s. Masaların %%%d'ı onu ister." % [g.dish_name(g.featured), roundi(g.MARKET_PULL * 100)], "Değiştir", g.menu.size() < 2)
	elif g.stage > 0:
		var ready: bool = g.can_afford(g.MARKET_COST)
		var have := ", ".join(g.MARKET_COST.keys().map(func(k): return "%d/%d %s" % [mini(g.resources[k], g.MARKET_COST[k]), g.MARKET_COST[k], g.RES_TR[k]]))
		_show("market", ("Buğday ve bira ayrılıyor: " if g.market_hold and not ready else "Bedel: ") + have, "Kur" if ready else ("Bırak" if g.market_hold else "Biriktir"))
	if g.army.open():
		var a = g.army
		rows["barracks"]["quote"].visible = not a.barracks
		_show("barracks", "Takım: %d/%d" % [a.teams.size(), a.MAX_TEAMS] if a.barracks else _cost(main.village.cost("barracks")), "Ordu" if a.barracks else "Kur", not a.barracks and not g.can_afford(main.village.cost("barracks")))
	if g.stage >= 3:
		rows["gate"]["quote"].visible = not g.gate
		_show("gate", "Surlar: %d/3 kol. Kapıya tıklarsan bedava taşırsın." % g.army.walls.size() if g.gate else _cost(g.gate_cost()), "Surlar" if g.gate else "Kur", not g.gate and not g.can_afford(g.gate_cost()))
	if g.stage >= 2:
		for id in g.WORKS:
			var step: int = g.works.get(id, 0)
			var all: int = g.WORKS[id]["cost"].size()
			if g.work_built(id):
				_show(id, "Tamam")
			elif g.work.get("id", "") == id:
				_show(id, "%d/%d. aşama: %d gün kaldı, %d işçi şantiyede" % [step + 1, all, ceili(g.work["left"] * 7.0 / g.WORK_TIME), g.WORK_CREW])
			else:
				_show(id, "%d/%d. %s, %d işçi bir hafta" % [step + 1, all, _cost(g.work_cost(id)), g.WORK_CREW], "Kur" if step == 0 else "Sürdür", g.why_work(id) != "" or not g.can_afford(g.work_cost(id)))
	if next:
		var give: bool = not g.can_found() or g.founding_room() > 0
		_show("feast", (("Ekmek bekliyor, bira şölene kalıyor: %d/%d" if "bread" in g.menu else "Bira masaya gitmiyor, şölene kalıyor: %d/%d") if g.founding_hold else "Verilen bira: %d/%d") % [g.founding, g.found_beer()],
			"Bira ver" if give else ("Bırak" if g.founding_hold else "Biriktir"), not g.can_found())
	for id in g.DISTRICTS:
		rows[id]["quote"].visible = not id in g.districts
	for id in g.districts:
		match id:
			"coopers":
				_show(id, "Fıçıda %d bira, gelecek hafta çıkar" % g.aged_next if g.aged_next > 0 else ("Bu hafta %d pahalı bira kaldı" % g.aged if g.aged > 0 else "Fıçı boş"), "30 ayır", not g.can_age())
			"dicers":
				_show(id, "Haftanın eli iki kat mal getirir")
			"bakers":
				_show(id, "Tahtada bir yer fazla, ekmek asılabilir")
			"carpenters":
				_show(id, "Altın ve odun bedelleri %25 düşük")
			"minstrels":
				_show(id, "Hafta sonunda bir çekme bedava")
	for id in g.district_offer:
		var wait: bool = g.week <= g.district_week
		_show(id, "Gelecek hafta kurulabilir" if wait else _cost(g.district_cost()), "Kur", wait or not g.can_afford(g.district_cost()))
	note.text = "Nüfus %d. Her ev yeni işçinin bedelini düşürür" % g.population()
	note.text += ": şimdi %d altın, evsiz %d olurdu." % [g.worker_cost(), g.worker_cost(0)] if g.worker_cost() < g.worker_cost(0) else "."
	path.text = path_text()
	path.visible = path.text != ""
	if not g.district_offer.is_empty():
		note.text += " Mahalle, iki eve birden bitişik boş yere kurulur. En çok %d mahalle kurabilirsin, seçimin geri alınmaz." % g.DISTRICT_MAX[g.stage]
	elif g.stage > 0:
		note.text += " Yapıya tıklarsan bedava taşırsın."
	for id in rows:      # satır gizlenip yeniden gösterilmez: o an basılı düğmenin tıklaması kaybolurdu
		if not used.has(id):
			rows[id]["slip"].visible = false
	var spare: int = main.village.spare_roads().size() if g.stage > 0 else 0
	tidy.visible = spare > 0
	tidy.text = "Fazla yolları topla (%d)" % spare
	var count := rows.values().filter(func(r): return r["slip"].visible).size()
	list.columns = 2 if count > 4 else 1
	note.custom_minimum_size.x = 660 * list.columns


func _process(_dt: float):
	if not visible:
		return
	if main.inside:
		visible = false
		return
	if stale or not GameManager.work.is_empty():      # kalan gün işlesin
		stale = false
		refresh()
		reset_size()
	var s := get_viewport().get_visible_rect().size
	position = ((s - size) / 2.0).round()


func _unhandled_key_input(event: InputEvent):
	if visible and event.is_action_pressed("ui_cancel"):
		toggle()
		get_viewport().set_input_as_handled()
