extends PanelContainer
# Ordu tahtası: üç komşu köy, elçi ve verilen söz, kışladaki takımlar, sefere çıkış. Kural army.gd'de. Oyun durmaz.
# Sefer ağaç meta'sıyla gider gelir: "sefer" meydanı kurar, "sefer_sonuc" dönüşte burada işlenir.

const UIStyle = preload("res://Scripts/UI/ui_style.gd")
const Portrait = preload("res://Scripts/UI/quest_ui.gd").Portrait
const BATTLE := "res://Scenes/Deneme/meydan.tscn"
const WIDTH := 760.0
const MORALE_NAMES := {2: "Kuru yola çıkış", 3: "Bir tur bira", 4: "İki tur bira"}
const WORK := {"trade": "ticaret", "feast": "ziyafet"}
const ENVOY_SAYS := {"taskale": "“Sağlam köy sağlam komşu ister. Sen hangisisin, tüccar mı, savaşçı mı?”",
	"kurucay": "“Yardım istemeye gelmedik. Ödünç istiyoruz, bir de soğuk bir şey varsa.”",
	"yedikuyu": "“Gelip gelmemek için zar attık. Geldiğimize göre uğurlu günündesin.”"}
const DEAL_SAYS := {"taskale": "“Acelemiz yok. Taş bekler, biz de bekleriz.”",
	"kurucay": "“Hepsini geri öderiz. Yağmur yağınca.”",
	"yedikuyu": "“Listeyi zar yazdı, biz sadece okuduk.”"}
const PERK := {"taskale": "surlar, kışla ve kalkanlar %25 az taş ister", "kurucay": "seferlere bir takım gönüllü yollar", "yedikuyu": "iki haftada bir 1 hatır getirir"}
const RESULT := {1: "Meydan bizim! Dostluk +%d.", 0: "Berabere bitti ama saygı kazandın: dostluk +%d.", -1: "Bu sefer onlar güçlüydü."}

var main: Node
var btn: Button              # sipariş panelinin üstünde: elçi beklerken ya da söz sürerken
var col: VBoxContainer
var shown := []             # çizilen durum (_key); değişmedikçe tahta yeniden kurulmaz
var page := "army"          # "army" | "walls"
var title: Label
var page_btn: Button
var leaving := false         # ordu yola çıktı, meydan açılmak üzere


func setup(p_main: Node):
	main = p_main


func _ready():
	UIStyle.panel(self, "sign")
	visible = false
	z_index = 15
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	add_child(v)
	var head := HBoxContainer.new()
	v.add_child(head)
	title = UIStyle.text("Kışla ve komşu köyler", 30, false, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	page_btn = Button.new()
	page_btn.name = "sayfa"
	UIStyle.button(page_btn, 19, "btn")
	page_btn.pressed.connect(func(): show_page("army" if page == "walls" else "walls"))
	head.add_child(page_btn)
	var close := Button.new()
	close.text = "Kapat"
	UIStyle.button(close, 19, "btn")
	close.pressed.connect(toggle)
	head.add_child(close)
	col = VBoxContainer.new()
	col.custom_minimum_size.x = WIDTH
	col.add_theme_constant_override("separation", 10)
	v.add_child(col)
	btn = Button.new()
	UIStyle.button(btn, 19, "btn_main")
	btn.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	btn.pressed.connect(toggle)
	btn.visible = false
	main.orders_panel.add_child(btn)
	main.orders_panel.move_child(btn, 1)
	var g := GameManager
	g.army.changed.connect(func(): main.save_now.call_deferred())
	g.army.told.connect(_on_told)
	g.week_ended.connect(func(): visible = false)
	if get_tree().has_meta("sefer_sonuc"):
		var out: Dictionary = get_tree().get_meta("sefer_sonuc")
		get_tree().remove_meta("sefer_sonuc")
		g.army.come_back.call_deferred(out)


func toggle():
	visible = not visible and GameManager.army.open() and not leaving
	if visible:
		for b in [main.menu_board, main.village_board, main.trader_panel, main.dice_board, main.event_panel]:
			if b.visible: b.toggle()
	UIStyle.sfx(self, "collect", -10.0)


func show_page(p: String):
	page = p
	shown = []
	if not visible:
		toggle()


func _on_told(what: String, info: Dictionary):
	var a = GameManager.army
	match what:
		"envoy":
			main.tips.notify(a.info()["from"] + " elçi geldi. Bir hafta cevabını bekler.", "iyi")
			main.play_sfx("chime", -8.0)
		"cut":
			main.tips.notify("Elçi cevapsız döndü. %s gelecek hafta yolu kesecek: bir müşteri yeri boş kalır." % a.info()["name"] if a.road_will_cut() else "Elçi cevapsız döndü. Surlar tamam, kimse yolunu kesemez.", "hata" if a.road_will_cut() else "iyi")
		"joined":
			main.tips.notify("%s kışlaya katıldı." % a.TEAMS[info["type"]]["name"], "iyi")
		"traded":
			main.tips.notify(("%s malını aldı: dostluk +%d." if info["kind"] == "trade" else "%s heyeti kadeh kaldırdı: dostluk +%d.") % [a.info()["name"], info["steps"]], "iyi")
		"friend":
			main.tips.notify("%s artık dostun: %s. Flaması tavernanın içinde.%s" % [a.info()["name"], PERK[a.at], " Hafta sonunda Dört Köy Sofrası kuruluyor!" if a.all_friends() else ""], "iyi")
			main.play_sfx("chime")
		"favor":
			main.tips.notify("Yedikuyu'dan selam var: +1 hatır.", "iyi")
		"raid":
			main.tips.notify("%s kapıda bekliyor. Hazır olunca savunmaya çık." % a.info()["name"], "iyi")
			main.play_sfx("chime", -8.0)
		"war":
			var t: String = RESULT[info["result"]]
			if "%d" in t:
				t = t % info["steps"]
			elif not info["taken"].is_empty() or info["broken"] != "":
				t += (" Giderken %s aldılar." % _cost(info["taken"]) if not info["taken"].is_empty() else "") + (" %s çatladı." % a.WALLS[info["broken"]] if info["broken"] != "" else "") + " Gelecek savaşta bir zar fazla atarsın."
			elif info["hurt"].is_empty():
				t += " Kimse yaralanmadı. Gelecek savaşta bir zar fazla atarsın."
			else:
				t += " %d takım gelecek haftanın sonuna dek dinlenir. Gelecek savaşta bir zar fazla atarsın." % info["hurt"].size()
			main.tips.notify(t, "iyi" if info["result"] >= 0 else "hata")


# ---------- parçalar ----------
func _slip() -> HBoxContainer:
	var slip := PanelContainer.new()
	UIStyle.panel(slip, "slip")
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	slip.add_child(row)
	col.add_child(slip)
	return row


func _words(row: Control, title: String, text: String, strong := "", wide := 470.0) -> void:
	var mid := VBoxContainer.new()
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mid.add_theme_constant_override("separation", 0)
	row.add_child(mid)
	if title != "":
		mid.add_child(UIStyle.text(title, 22, true, true))
	for d in [[text, false], [strong, true]]:
		if d[0] != "":
			var l := UIStyle.text(d[0], 19, true, d[1])
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.custom_minimum_size.x = wide
			l.size.x = wide      # yüksekliği ilk karede doğru çıksın
			mid.add_child(l)


# off: şimdi yapılamaz görünür, basınca nedenini söyler
func _btn(row: Control, id: String, text: String, act: Callable, off := false, kind := "btn_main") -> Button:
	var b := Button.new()
	b.name = id
	b.text = text
	UIStyle.button(b, 19, kind)
	UIStyle.set_kind(b, kind, off)
	b.custom_minimum_size = Vector2(136, 50)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(act)
	row.add_child(b)
	return b


func _cost(cost: Dictionary) -> String:
	return ", ".join(cost.keys().map(func(k): return "%d %s" % [cost[k], GameManager.RES_TR[k]]))


func _try(ok: bool, why: String):
	if ok:
		UIStyle.sfx(self, "build", -8.0)
	else:
		main.error(why)


# ---------- içerik ----------
func _wait_left() -> int:      # elçinin beklediği süre, onar onar
	var g := GameManager
	return ceili(((g.WEEK_LENGTH if g.week == g.army.envoy_week else 0.0) + g.army.ENVOY_TIME - g.week_time) / 10.0) * 10


func _key() -> Array:
	var g := GameManager
	var a = g.army
	var costs: Array = [main.village.cost("barracks"), {"gold": a.toll()}] + a.TEAMS.keys().map(func(t): return a.team_cost(t))
	return [a.to_save().duplicate(true), a.barracks, g.week, _wait_left() if a.envoy else 0, a.beer_room() if a.hold else 0, costs.map(func(c): return g.can_afford(c)),
		g.gate, page, a.WALLS.keys().map(func(w): return g.can_afford(a.wall_cost(w))), a.loot() if a.deal == "raid" else {},
		a.goods().keys().any(func(k): return a.trade_room(k) > 0), a.why_march() == "", a.why_feast() == ""]


func refresh():
	for c in col.get_children():
		col.remove_child(c)
		c.queue_free()
	var g := GameManager
	var a = g.army
	var v: Dictionary = a.info()
	if not g.gate:
		page = "army"
	title.text = "Surlar" if page == "walls" else "Kışla ve komşu köyler"
	page_btn.visible = g.gate
	page_btn.text = "Ordu" if page == "walls" else "Surlar"
	if page == "walls":
		_walls()
		return
	if not a.envoy:      # elçi varken tahta uzun; dostluk onun satırında
		_neighbours()
	if a.envoy or a.deal != "":
		var row := _slip()
		row.add_child(Portrait.new(v["model"], 84))
		if a.envoy:
			_words(row, v["name"] + " elçisi tavernada", ENVOY_SAYS[a.at], "Dostluk %d/%d. Cevabını yaklaşık %d sn daha bekler." % [a.steps, a.FRIEND, _wait_left()])
			_offers()
		elif a.deal == "raid":
			var gone: Dictionary = a.sortie.get("loot", {}) if not a.sortie.is_empty() else a.loot()
			_words(row, v["name"] + (" kapıda" if g.week >= a.raid_week else " gelecek hafta geliyor"), "“Sen çağırdın, biz geldik. Surların sağlam mıymış, görelim.”" if g.week >= a.raid_week else "“Gelin alın demişsin. Haftaya kapındayız.”",
				"Kazanırsan dostluk +%d, berabere +%d. Yenilirsen %s." % [a.GAIN[1], a.GAIN[0], " ve ".join(([] if gone.is_empty() else ["en çok %s giderler" % (_cost(gone) + " alıp")]) \
				+ (["geri itilen cephedeki sur çatlar"] if a.WALLS.keys().any(a.whole) else []) + (["bir şey kaybetmezsin"] if gone.is_empty() and not a.WALLS.keys().any(a.whole) else []))])
			_war()
		elif a.deal == "war":
			_words(row, v["name"] + " meydanda bekliyor", "“Gücünü göster, gerisini sonra konuşuruz.”", "Kazanırsan dostluk +%d, berabere +%d." % [a.GAIN[1], a.GAIN[0]])
			_war()
		else:
			_words(row, "%s %s" % [v["with"], WORK[a.deal]], DEAL_SAYS[a.at] if a.deal == "trade" else "“Heyet yola çıktı bile. Sofra hazır mı?”",
				"%s dostluk +%d.%s" % ["Mal tamamlanınca" if a.deal == "trade" else "60 bira tamamlanınca", a.gain(a.deal), " O zamana dek bir müşteri yeri heyetin." if a.deal == "feast" else ""])
			_trade()
	if not a.envoy:      # önce elçiye cevap; tahta kısa kalır
		_barracks()
	if a.road_cut():
		col.add_child(UIStyle.text(v["name"] + " bu hafta yolu kesti: bir müşteri yeri boş kalıyor.", 19))


# Üç köy yan yana: dostluk, dostun getirisi, sıradaki elçi
func _neighbours():
	var a = GameManager.army
	var row := _slip()
	for id in a.VILLAGES:
		var line: String = ("Artık " if a.friend(id) else "Dost olursa: ") + PERK[id]
		if not a.friend(id) and id == a.coming and not a.envoy and a.deal == "":
			line += ".\nElçisi %s gelir" % ("bu hafta" if a.envoy_week <= GameManager.week else ("gelecek hafta" if a.envoy_week == GameManager.week + 1 else "%d. haftada" % a.envoy_week))
		_words(row, "%s: %s" % [a.info(id)["name"], "dost" if a.friend(id) else "%d/%d" % [a.bonds[id]["steps"], a.FRIEND]], line, "", 214.0)


func _offers():
	var a = GameManager.army
	var love := " En sevdiği yol."
	var row := _slip()
	row.add_child(UIStyle.icon("wood", 48))
	_words(row, "Ticaret", "%s%s. Azar azar verirsin, süresi yok. Dostluk +%d.%s" % ["Zar attılar: " if a.at == "yedikuyu" else "", _cost(a.wants), a.gain("trade"), love if a.gain("trade") > 1 else ""])
	_btn(row, "ticaret", "Anlaş", func(): _try(a.set_deal("trade"), ""))
	row = _slip()
	row.add_child(UIStyle.icon("beer", 48))
	_words(row, "Ziyafet", "%s. Bitene dek heyet bir müşteri yerini tutar. Dostluk +%d.%s" % [_cost(a.FEAST), a.gain("feast"), love if a.gain("feast") > 1 else ""])
	_btn(row, "ziyafet", "Ağırla", func(): _try(a.set_deal("feast"), a.why_feast()), a.why_feast() != "")
	row = _slip()
	row.add_child(UIStyle.icon("barracks", 48))
	_words(row, "Meydan savaşı", "Sen gidersen %d güç. Onlar gelirse %d güç ama surların korur. Kazanırsan dostluk +%d.%s" % [a.strength_for("war"), a.strength_for("raid"), a.GAIN[1], "" if a.barracks else " Önce kışla gerekir."], "", 320.0)
	_btn(row, "meydan", "Sefere git", func(): _try(a.set_deal("war"), ""))
	_btn(row, "savun", "Gelin alın", func(): _try(a.set_deal("raid"), a.why_raid()), a.why_raid() != "", "btn")
	row = _slip()
	row.add_child(UIStyle.icon("gold", 48))
	_words(row, "Yol parası", "%d altın ver, elçi gitsin. Dostluk artmaz, her seferinde pahalanır." % a.toll())
	_btn(row, "para", "Öde", func(): _try(a.pay_toll(), GameManager.missing_text({"gold": a.toll()})), GameManager.resources["gold"] < a.toll(), "btn")


func _trade():
	var a = GameManager.army
	var row := _slip()
	for k in a.goods():
		row.add_child(UIStyle.icon(k, 44))
		var l := UIStyle.text("%d/%d" % [mini(a.given.get(k, 0), a.goods()[k]), a.goods()[k]], 21, true, true)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
	if a.goods().keys().any(func(k): return a.trade_room(k) > 0):
		_btn(row, "ver", "Eldekini ver", func(): _try(a.give() > 0, ""))
	elif a.trade_left("beer") > 0:
		_hold_btn(row)
	_btn(row, "cevir", "Meydana çevir", func(): _try(a.set_deal("war"), ""), false, "btn")


func _hold_btn(row: Control):
	var a = GameManager.army
	_btn(row, "biriktir", "Bırak" if a.hold else "Bira biriktir", func():
		a.hold = not a.hold
		a.changed.emit()
		UIStyle.sfx(self, "collect", -10.0)).tooltip_text = "Bira masalara gitmez, %s işine kalır" % GameManager.army.info()["name"]


func _war():
	var a = GameManager.army
	var n: int = a.ready_teams().size()
	if a.sortie.is_empty():
		var row := _slip()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		for d in a.MORALE:
			var b := _btn(row, "zar_%d" % d, "%s\n%d zar%s" % [MORALE_NAMES[d], d + int(a.lesson), ", %d bira" % a.beer_for(d) if a.beer_for(d) > 0 else ""], func():
				a.dice = d
				UIStyle.sfx(self, "collect", -12.0), false, "btn_main" if d == a.dice else "btn")
			b.custom_minimum_size = Vector2(226, 74)
	var row := _slip()
	if a.sortie.is_empty():
		_words(row, "", "Karşı güç her tur %d.%s Dinlenmiş %d takım%s çıkar, zar 5-6 gelirse 2, yoksa 1 güç eder. Toplamı 7 olan iki zar +1.%s" % [a.strength(), " Ayakta %d sur kolu, her biri cephesine +2." % a.WALLS.keys().filter(a.whole).size() if a.deal == "raid" else "", n, " ve Kuruçay'ın gönüllüleri" if a.friend("kurucay") else "", " Bira masaya gitmiyor, birikiyor: %d/%d." % [a.beer_room(), a.beer_for(a.dice)] if a.hold and a.beer_room() < a.beer_for(a.dice) else ""], "", 400.0)
	else:
		_words(row, "", "Ordu meydanda seni bekliyor. Birası ödendi.")
	if a.sortie.is_empty() and n >= a.LEAST_TEAMS and a.beer_room() < a.beer_for(a.dice):
		_hold_btn(row)
	else:
		_btn(row, "yola", ("Karşıla" if a.deal == "raid" else "Yola çık") if a.sortie.is_empty() else "Meydana dön", _march, a.why_march() != "")
	if a.sortie.is_empty():
		_btn(row, "cevir", "Ticarete çevir", func(): _try(a.set_deal("trade"), ""), false, "btn")


func _walls():
	var g := GameManager
	var a = g.army
	var row := _slip()
	row.add_child(UIStyle.icon("gate", 64))
	_words(row, "Üç kol, üç cephe", "Köyler savaşa gelirse her sağlam kol kendi cephesine +2 güç verir ve ilk turda sancağı tutar. İşçilerin geçtiği yerde geçit açılır, yolları uzamaz.",
		"Surlar tamam: cevapsız elçi yolunu kesemez." if a.walled() else "Üçü de tamamlanınca cevapsız elçi yolunu kesemez.")
	for id in a.WALLS:
		row = _slip()
		row.add_child(UIStyle.icon("stone", 48))
		var text: String = {"left": "Kapıdan dışarı bakınca solda kalan surlar.", "middle": "Kapının iki yanı.", "right": "Kapıdan dışarı bakınca sağda kalan surlar."}[id]
		if a.whole(id):
			_words(row, a.WALLS[id], text, "Ayakta.")
			continue
		var c: Dictionary = a.wall_cost(id)
		_words(row, a.WALLS[id], text, ("Çatlak, güç vermez. Onarım: " if a.walls.has(id) else "Bedel: ") + _cost(c))
		_btn(row, "sur_" + id, "Onar" if a.walls.has(id) else "Kur", func(): _try(a.build_wall(id), g.missing_text(c)), not g.can_afford(c))


func _barracks():
	var g := GameManager
	var a = g.army
	if not a.barracks:
		var row := _slip()
		row.add_child(UIStyle.icon("barracks", 64))
		_words(row, "Kışla", "Takımlar burada kalır. Yolun ya da bir evin yanına kurulur.", "Bedel: " + _cost(main.village.cost("barracks")))
		_btn(row, "kisla", "Kur", func():
			main.village.start("barracks")
			if main.current_ghost != null: visible = false, not g.can_afford(main.village.cost("barracks")))
		return
	if not a.teams.is_empty() or a.recruit != "":
		var row := _slip()
		for t in a.teams + ([{"type": a.recruit, "rest": -1}] if a.recruit != "" else []):
			var info: Dictionary = a.TEAMS[t["type"]]
			row.add_child(Portrait.new(info["model"], 60))
			_words(row, info["name"], "hafta sonu katılır" if t["rest"] < 0 else ("%d. haftada hazır" % (t["rest"] + 1) if t["rest"] >= g.week else "hazır"), "", 140.0)
	if a.teams.size() + int(a.recruit != "") >= a.MAX_TEAMS:
		return
	for type in a.TEAMS:
		var info: Dictionary = a.TEAMS[type]
		var row := _slip()
		row.add_child(Portrait.new(info["model"], 60))
		_words(row, info["name"], info["text"], "Bedel: " + _cost(a.team_cost(type)))
		_btn(row, "topla_" + type, "Topla", func():
			_try(a.hire(type), a.why_recruit() if a.why_recruit() != "" else GameManager.missing_text(a.team_cost(type))), a.why_recruit() != "" or not g.can_afford(a.team_cost(type)))


# ---------- sefer ----------
func _march():
	var a = GameManager.army
	var why: String = a.why_march()
	if why != "" or not a.march():
		main.error(why)
		return
	visible = false
	leaving = true
	main.play_sfx("dice", -8.0)
	main.save_now()      # bira ödendi, sefer kayıtta: burada kapanırsa kaldığı yerden sürer
	await main.guests.march_out(a.sortie["kinds"])
	if not is_inside_tree():
		return
	main.save_now()
	get_tree().set_meta("title_seen", true)      # dönüşte giriş ekranı açılmasın
	get_tree().set_meta("sefer", a.sortie.duplicate(true))
	get_tree().change_scene_to_file(BATTLE)


func _process(_dt: float):
	var a = GameManager.army
	btn.visible = a.open() and (a.envoy or a.deal != "") and not main.inside and not leaving
	if btn.visible:
		btn.text = a.info()["name"] + " elçisi bekliyor" if a.envoy else (a.info()["name"] + (" seferi" if a.deal == "war" else (" kapıda" if GameManager.week >= a.raid_week else " geliyor")) if a.fighting() else "%s %s" % [a.info()["with"], WORK[a.deal]])
	if not visible:
		return
	if main.inside:
		visible = false
		return
	if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):      # basılan düğme altından çekilmesin
		var now := _key()
		if now != shown:
			shown = now
			refresh()
	reset_size()
	position = ((get_viewport().get_visible_rect().size - size) / 2.0).round()


func _unhandled_key_input(event: InputEvent):
	if visible and event.is_action_pressed("ui_cancel"):
		toggle()
		get_viewport().set_input_as_handled()
