extends Node
# Tavernanın içi: giriş ve çıkış, içerideki düzen, el (tut, koy, döndür), Döşe rafı, hücre fiyatı, masa fişleri.
# Kural interior.gd'de, çizim interior_view.gd'de. Sözleşme: studio/tasarim/v06_sozlesme.md

const UIStyle = preload("res://Scripts/UI/ui_style.gd")
const View = preload("res://Scripts/View3D/interior_view.gd")
const Shell = preload("res://Scripts/View3D/interior_shell.gd")
const Rules = preload("res://Scripts/Managers/interior.gd")
const Lines = preload("res://Scripts/Managers/guest_lines.gd")
const Quests = preload("res://Scripts/UI/quest_ui.gd")
const CLOSE := 0.28            # kapıya yaklaşma ve kararma (sn)
const OPEN := 0.34             # açılma
const EDGE := 24.0
const GAP := 10.0
const BTN := Vector2(220, 76)
const NONE := View.NONE
const OK_RING := Color("8ec355")      # haritadaki yerleştirme halkasıyla aynı
const BAD_RING := Color("bc5b43")
const NAMES := {"masa_altigen": "Altıgen masa", "masa_uzun": "Uzun masa", "masa_fici": "Fıçı masa",
	"hali": "Halı", "fici": "Fıçı", "kasa": "Kasa", "sandik": "Sandık", "davul": "Davul", "saksi": "Saksı", "kazan": "Kazan", "cuval": "Çuval", "samdan": "Şamdan",
	"raf": "Raf", "kiler_rafi": "Kiler rafı", "aski_et": "Et askısı", "aplik": "Aplik", "flama": "Flama",
	"oda_yatakhane": "Yatakhane", "oda_yolcu": "Yolcu odası", "oda_konak": "Konak odası",
	"mahzen_fici": "Mahzen fıçısı", "yatak": "Yatak", "fici_istifi": "Fıçı istifi", "ocak_kucuk": "Ocak", "ocak_buyuk": "Büyük ocak", "avize": "Avize", "sahne": "Sahne", "zar_masasi": "Zar masası",
	"nisan_yedi": "Yedi Nişanı", "nisan_ugurlu": "Uğurlu El", "nisan_dost": "Sadık Dostlar", "nisan_comert": "Cömert Sofra", "altin_kupa": "Altın kupa", "sapka_nazmi": "Nazmi'nin şapkası",
	"flama_taskale": "Taşkale flaması", "flama_kurucay": "Kuruçay flaması", "flama_yedikuyu": "Yedikuyu flaması"}
const PAGES := ["Masalar", "Süsler", "Duvar", "Odalar", "Özel"]
const ROOMS := [["Misafir odası", Rules.GUEST], ["Kiler", Rules.CELLAR]]
# Duvar süsünün tutulduğu alan: [yarım en, alt, üst]
const HANG := {"raf": [0.4, 0.45, 1.1], "kiler_rafi": [0.42, 0.0, 1.05], "aski_et": [0.38, 0.7, 1.15], "aplik": [0.12, 0.82, 1.12], "flama": [0.24, 0.5, 1.25],
	"nisan_yedi": [0.28, 0.5, 1.27], "nisan_ugurlu": [0.28, 0.5, 1.27], "nisan_dost": [0.28, 0.5, 1.27], "nisan_comert": [0.28, 0.5, 1.27], "altin_kupa": [0.27, 0.68, 1.22], "sapka_nazmi": [0.27, 0.68, 1.22],
	"flama_taskale": [0.28, 0.5, 1.27], "flama_kurucay": [0.28, 0.5, 1.27], "flama_yedikuyu": [0.28, 0.5, 1.27]}
const KINDS := {"hot": "Sıcak: bira ister", "quiet": "Kuytu: odun, taş, buğday ister",
	"merry": "Şen: az bekler, çok öder", "both": "Sıcak ve şen: bira ister ya da çok öder"}

const GAP_TIP := 8.0

var main: Node
var tip: PanelContainer        # üstüne gelinen kartın ya da eşyanın işi
var tip_title: Label
var tip_text: Label
var tip_card: Control = null   # farenin üstünde durduğu kart
var rules: Rules
var view: View                 # ilk girişte veya açılışta kurulur
var busy := false              # perde kapanıyor ya da açılıyor
var hold := {}                 # eldeki: {id, no, turn}; boş = el boş
var hover := NONE              # fare altındaki hücre
var corner := "s0"             # farenin o hücrede yakın olduğu köşe
var picked := NONE             # fiyatı gösterilen arsa
var shelf_open := false
var layer: CanvasLayer
var box: Control               # içerideki bütün arayüz
var veil: ColorRect
var veil_mat: ShaderMaterial
var out_btn: Button
var visits: Control            # görev misafirlerinin başındaki işaretler
var visit_btns := {}           # görev adı -> düğme
var fit_btn: Button            # Döşe / Bitti
var side_btn: Button           # Geri al / Depoya kaldır
var shelf: PanelContainer
var cards := {}                # eşya -> {btn, cost, stored}
var sign_box: PanelContainer   # eldekinin üstünde: masa türü ya da neden konamaz
var sign_text: Label
var help: PanelContainer       # el tuşları, çıkış düğmesinin üstünde
var near_corner := false
var wall := []                # fare altındaki arka duvar yarısı (view.wall_under)
var wall_slot := "w0"          # eldeki duvar süsünün yuvası
var page := 0                  # raftaki sekme (PAGES)
var comfort_label: Label         # toplam konfor ve bahşiş
var tabs: HBoxContainer
var tab_btns: Array = []
var help_text: Label
var grow_card: Button             # rafta "Salonu büyüt"
var grow_cost: Control
var room_cards: Array = []       # [düğme, bedel], ROOMS sırasıyla
var floor_cards := []            # [kart, ad, bedel]: kat çık ya da katı büyüt; zeminde üst kat ile mahzen birlikte görünür
var down_btn: Button
var vat_tags: Control          # mahzendeki fıçıların yazıları
var vat_box: PanelContainer    # seçilen fıçının kâğıdı
var vat_title: Label
var vat_note: Label
var vat_btns := []             # [doldur ya da sat, sofraya aç]
var vat_no := -1
var floor_btn: Button            # Üst kat / Zemin kat
var hearth_card: Button          # "Büyük ocak": yerine geçer, ele gelmez
var hearth_cost: Control
var hand_tag: Button             # zar masasının üstünde: bu haftanın eli bekliyor
var hand_box: PanelContainer     # haftanın eli
var hand_dice: Array = []        # iki Die
var hand_text: Label
var hand_throw: Button
var hand_take := {}              # mal -> düğme
var rolling := 0.0               # zarlar dönüyor (kalan sn)
var price_title: Label
var price: PanelContainer      # arsanın fiyatı
var price_cost: UIStyle.Cost
var price_note: Label
var price_btn: Button
var slips: Control             # masaların üstündeki sipariş fişleri
var ring: MeshInstance3D       # fare altındaki hücre
var spots: MultiMeshInstance3D # eldekinin konabileceği hücreler
var week: Control              # hafta cetveli ve sahibi (week_ui.gd)
var feast: Control             # şölen fişi
var hidden: Array = []         # içerideyken gizlenen dış arayüz
var stale := false             # kasa değişti: fiyatlar karede bir kez yenilenir
var took := 0.0                # son geçişin süresi (sn)
var worst := 0.0               # son geçişteki en uzun kare (sn)
var last_tick := 0


func setup(p_main: Node):
	main = p_main


func _ready():
	process_mode = PROCESS_MODE_ALWAYS
	process_priority = 300      # dış arayüz kendi yerini yazdıktan sonra
	rules = GameManager.interior
	layer = main.get_node("CanvasLayer")
	_build()
	GameManager.interior_changed.connect(_on_changed)
	GameManager.orders_changed.connect(_fill_slips)
	GameManager.order_event.connect(_on_order)
	GameManager.quest_told.connect(func(_r):
		_close_hand()
		if rules.hand_open(): UIStyle.notify(box, "Zar masası seni bekliyor: haftanın eli"))
	GameManager.tavern_grew.connect(func(n): UIStyle.notify(box, "Taverna büyüdü: seviye %d" % n, "iyi"))
	GameManager.resource_changed.connect(func(_t, _a): stale = true)
	if DisplayServer.get_name() != "headless":
		_warm()


# ---------- açılış ----------
# İki dünya perde ardında birer kez çizilir: ilk girişte ve ilk masa alışında takılma olmaz. Bu sırada zaman durur.
func _warm():
	busy = true
	_curtain(0.0)
	main.hold_time(true)
	_ensure_view()
	var extra: Array[Node3D] = []
	for id in Rules.TABLES:
		var m := view.model("ic_" + id)
		view.add_child(m)
		extra.append(m)
	for on in [true, false]:
		_swap(on)
		for i in 3:
			await get_tree().process_frame
			if not is_inside_tree():
				return
	for m in extra:
		m.queue_free()
	main.hold_time(false)
	await _open_curtain()
	busy = false


func _ensure_view():
	if view != null:
		return
	view = View.new()
	view.setup(rules)
	view.visible = false
	add_child(view)
	view.life.clinked.connect(main.sound.clink)
	ring = MeshInstance3D.new()
	ring.mesh = main.get_node("View3D").hex_ring(0.86 * Shell.AIR, 0.97 * Shell.AIR)
	ring.material_override = _flat(UIStyle.CREAM)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.visible = false
	view.add_child(ring)
	spots = MultiMeshInstance3D.new()
	spots.multimesh = MultiMesh.new()
	spots.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	spots.multimesh.mesh = main.get_node("View3D").hex_ring(0.86 * Shell.AIR, 0.92 * Shell.AIR)
	spots.material_override = _flat(UIStyle.CREAM)
	spots.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	view.add_child(spots)


func _flat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = c
	return m


# ---------- kurulum ----------
func _build():
	box = Control.new()
	box.name = "Interior"
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.visible = false
	layer.add_child(box)
	layer.move_child(box, main.goal_panel.get_index())      # hafta sonu ekranları ve kartlar üstte kalır
	slips = Control.new()
	slips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(slips)
	visits = Control.new()
	visits.mouse_filter = Control.MOUSE_FILTER_IGNORE
	visits.set_meta("floating", true)      # konuşma balonu bunlardan kaçmaz
	box.add_child(visits)
	_build_shelf()
	out_btn = _button(box, "Dışarı çık", "btn", leave)
	fit_btn = _button(box, "Döşe ve büyüt", "btn_main", func():
		if shelf_open: finish()
		else: furnish())
	side_btn = _button(box, "Geri al", "btn", _on_side)
	floor_btn = _button(box, "Üst kat", "btn", func(): climb(view.level + 1))
	down_btn = _button(box, "Mahzen", "btn", func(): climb(view.level - 1))
	floor_btn.visible = false
	down_btn.visible = false
	_build_vat()
	_build_price()
	_build_hand()
	sign_box = _paper()
	sign_text = UIStyle.text("", 22, true, true)
	sign_box.add_child(sign_text)
	tip = _paper()
	var lines := _column(tip, 0)
	tip_title = UIStyle.text("", 19, true, true)
	tip_text = UIStyle.text("", 18, true)
	lines.add_child(tip_title)
	lines.add_child(tip_text)
	for id in cards:
		_tip_on(cards[id]["btn"], id)
	_tip_on(grow_card, "salon")
	_tip_on(room_cards[0][0], "misafir")
	_tip_on(room_cards[1][0], "kiler")
	_tip_on(floor_cards[0][0], "kat")
	_tip_on(floor_cards[1][0], "mahzen")
	_tip_on(hearth_card, "ocak_buyuk")
	help = _paper()
	help_text = UIStyle.text("", 18, true)
	help.add_child(help_text)
	var top := CanvasLayer.new()
	top.layer = 90
	add_child(top)
	veil = ColorRect.new()
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.visible = false
	veil_mat = ShaderMaterial.new()
	veil_mat.shader = preload("res://Assets/Shaders/curtain.gdshader")
	veil.material = veil_mat
	top.add_child(veil)      # görünürken tıkları da tutar


func _build_shelf():
	shelf = PanelContainer.new()
	UIStyle.panel(shelf, "shelf")
	shelf.visible = false
	box.add_child(shelf)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", roundi(GAP))
	shelf.add_child(row)
	grow_card = _button(row, "", "card", _on_grow)
	UIStyle.inside(grow_card, UIStyle.text("Salonu büyüt", 19, true, true), Rect2(16, 14, 190, 30))
	grow_cost = UIStyle.Cost.new([["gold", "wood", "stone"]], 22, 16)
	UIStyle.inside(grow_card, grow_cost, Rect2(12, 50, 190, 32))
	for i in ROOMS.size():
		var b := _button(row, "", "card", _on_room.bind(i))
		UIStyle.inside(b, UIStyle.text(ROOMS[i][0], 19, true, true), Rect2(16, 8, 190, 28))
		var cost := UIStyle.Cost.new([["gold"], ["wood", "stone"]], 20, 16)
		UIStyle.inside(b, cost, Rect2(16, 33, 190, 52))
		room_cards.append([b, cost])
	for i in 2:
		var b := _button(row, "", "card", _on_floor_card.bind(i))
		var called := UIStyle.text("Üst kat çık", 19, true, true)
		UIStyle.inside(b, called, Rect2(34, 10, 172, 28))      # köşe demirine değmesin
		var cost := UIStyle.Cost.new([["gold"], ["wood", "stone"]], 20, 16)
		UIStyle.inside(b, cost, Rect2(16, 33, 190, 52))
		floor_cards.append([b, called, cost])
	hearth_card = _button(row, "", "card", _on_hearth)
	UIStyle.inside(hearth_card, Picture.new("ic_ocak_buyuk", 92.0, 2.4, 0.9), Rect2(8, 4, 92, 92))
	UIStyle.inside(hearth_card, UIStyle.text("Büyük ocak", 19, true, true), Rect2(106, 14, 130, 30))
	hearth_cost = UIStyle.Cost.new([["gold", "stone"]], 22, 16)
	UIStyle.inside(hearth_card, hearth_cost, Rect2(106, 50, 130, 32))
	for id in Rules.TABLES + Rules.FURNITURE.keys() + Rules.LODGE.keys() + Rules.FUN.keys() + ["avize"]:
		var b := _button(row, "", "card", _on_card.bind(id))
		var name_ := UIStyle.text(NAMES[id], 19, true, true)
		var frame: Array = {"yatak": [1.6, 0.17], "oda_yatakhane": [1.9, 0.4], "oda_yolcu": [1.7, 0.2], "oda_konak": [1.8, 0.5], "mahzen_fici": [1.5, 0.45], "avize": [1.9, 0.75], "sahne": [1.9, 0.0]}.get(id, [1.4, 0.17])
		UIStyle.inside(b, Picture.new("ic_" + id, 92.0, frame[0], frame[1]), Rect2(12, 4, 92, 92))
		UIStyle.inside(b, name_, Rect2(110, 8 if rules.item_cost(id).size() == 3 else 14, 150, 30))
		var big: bool = rules.item_cost(id).size() == 3
		var cost := UIStyle.Cost.new([["gold", "wood"], ["stone"]] if big else [["gold", "wood"]], 20 if big else 26, 16 if big else 18)
		UIStyle.inside(b, cost, Rect2(110, 34 if big else 50, 150, 50 if big else 32))
		var stored := UIStyle.text("", 18, true)
		UIStyle.inside(b, stored, Rect2(110, 50, 150, 32))
		cards[id] = {"btn": b, "cost": cost, "stored": stored}
	for id in Rules.DECOR.keys().filter(func(d): return d != "avize"):
		var b := _button(row, "", "card", _on_card.bind(id))
		UIStyle.inside(b, Picture.new("ic_" + id, 50.0, {"hali": 1.7, "kiler_rafi": 1.15, "aplik": 0.4}.get(id, 0.95), (HANG[id][1] + HANG[id][2]) / 2.0 if id in Rules.WALL else 0.17), Rect2(4, 42, 46, 46))
		UIStyle.inside(b, UIStyle.text(NAMES[id], 17, true, true), Rect2(10, 7, 92, 26))
		var kinds: Array = Rules.DECOR[id].keys()
		var cost := UIStyle.Cost.new([[kinds[0]], [kinds[1]]], 20, 16)
		UIStyle.inside(b, cost, Rect2(50, 32, 54, 52))
		var stored := UIStyle.text("", 16, true)
		UIStyle.inside(b, stored, Rect2(50, 50, 54, 26))
		cards[id] = {"btn": b, "cost": cost, "stored": stored}
	for id in Rules.PRIZES:      # yalnız kazanılınca görünür; birden çoksa sırayla
		var b := _button(row, "", "card", _on_card.bind(id))
		UIStyle.inside(b, Picture.new("ic_" + id, 64.0, 0.95, (HANG[id][1] + HANG[id][2]) / 2.0), Rect2(8, 30, 64, 64))
		UIStyle.inside(b, UIStyle.text(NAMES[id], 17, true, true), Rect2(12, 8, 170, 26))
		var left := UIStyle.text("", 16, true)
		UIStyle.inside(b, left, Rect2(76, 46, 112, 28))
		cards[id] = {"btn": b, "left": left}
	tabs = HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 6)
	box.add_child(tabs)
	for i in PAGES.size():
		var tab := _button(tabs, PAGES[i], "btn", func():
			put_back()
			page = i
			_refresh())
		tab.custom_minimum_size = Vector2(126, 48)
		tab_btns.append(tab)
	var plate := PanelContainer.new()
	UIStyle.panel(plate, "slip")
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tabs.add_child(plate)
	comfort_label = UIStyle.text("", 18, true)
	plate.add_child(comfort_label)


func _build_vat():
	vat_tags = Control.new()
	vat_tags.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(vat_tags)
	vat_box = _paper()
	vat_box.mouse_filter = Control.MOUSE_FILTER_STOP
	var v := _column(vat_box, 4)
	vat_title = UIStyle.text("", 20, true, true)
	vat_note = UIStyle.text("", 18, true)
	v.add_child(vat_title)
	v.add_child(vat_note)
	for i in 2:
		var b := _button(v, "", "btn", _on_vat.bind(i))
		b.custom_minimum_size = Vector2(230, 52)
		vat_btns.append(b)
	vat_box.visible = false


# Seçilen fıçı: boşsa doldur, doluysa sat ya da sofraya aç
func _pick_vat(no: int):
	vat_no = no if no != vat_no else -1
	_refresh()


func _show_vats():
	for c in vat_tags.get_children():
		vat_tags.remove_child(c)
		c.queue_free()
	if view == null or view.level != -1 or shelf_open or rules.item(vat_no).is_empty():
		vat_no = -1
	vat_box.visible = vat_no > 0
	if view == null or view.level != -1 or shelf_open:
		return
	for i in rules.items.filter(func(x): return x["id"] == Rules.VAT and x["no"] != vat_no):
		var age := rules.vat_age(i["no"])
		var b := _button(vat_tags, "Boş" if age < 0 else ("Yeni doldu" if age == 0 else "%d hafta: %d" % [age, Rules.vat_pay(age)]), "btn", _pick_vat.bind(i["no"]))
		b.set_meta("no", i["no"])
		b.custom_minimum_size = Vector2(150, 44)
		b.size = b.get_combined_minimum_size()
	if vat_no < 0:
		return
	var n := rules.vat_age(vat_no)
	vat_title.text = "Mahzen fıçısı"
	if n < 0:
		vat_note.text = "%d üzüm alır. Her hafta değerlenir,
%d hafta sonra %d altın eder." % [Rules.VAT_GRAPES, Rules.VAT_PAY.size(), Rules.VAT_PAY[-1]]
		vat_btns[0].text = "%d üzümle doldur" % Rules.VAT_GRAPES
	else:
		vat_note.text = "%s
%s" % ["Yeni doldu." if n == 0 else "%d haftalık şarap." % n, "Artık değerlenmez." if n >= Rules.VAT_PAY.size() else "Gelecek hafta %d altın eder." % Rules.vat_pay(n + 1)]
		vat_btns[0].text = "%d altına sat" % Rules.vat_pay(n)
		vat_btns[1].text = "Sofraya aç: %d şarap" % Rules.VAT_WINE
	vat_btns[0].visible = n != 0
	vat_btns[1].visible = n > 0
	vat_box.reset_size()


func _on_vat(i: int):
	var no := vat_no
	if rules.vat_age(no) < 0:
		var why := rules.why_fill(no)
		if why != "":
			main.error(why)
			return
		rules.fill_vat(no)
		UIStyle.sfx(self, "collect")
		return
	vat_no = -1
	var got := rules.open_vat(no, i == 0)
	if got > 0:
		UIStyle.sfx(self, "build")
		UIStyle.notify(box, "Fıçı %d altına satıldı" % got if i == 0 else "%d şarap sofraya indi" % got, "iyi")


func _build_price():
	price = _paper()
	price.mouse_filter = Control.MOUSE_FILTER_STOP
	var v := _column(price, 4)
	price_title = UIStyle.text("", 20, true, true)
	v.add_child(price_title)
	price_cost = UIStyle.Cost.new([["gold"], ["wood", "stone"]], 28, 20)
	v.add_child(price_cost)
	price_note = UIStyle.text("", 18, true)
	v.add_child(price_note)
	price_btn = _button(v, "Aç", "btn", _on_open_cell)
	price_btn.custom_minimum_size = Vector2(150, 56)


func _build_hand():
	hand_tag = _button(box, "Haftanın eli", "btn_main", _open_hand)
	hand_tag.custom_minimum_size = Vector2(150, 46)
	hand_tag.add_theme_font_size_override("font_size", 20)
	hand_tag.visible = false
	hand_box = _paper()
	hand_box.mouse_filter = Control.MOUSE_FILTER_STOP
	var v := _column(hand_box, 8)
	var head := UIStyle.text("Haftanın eli", 22, true, true)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(head)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	v.add_child(row)
	for n in 2:
		var d := Die.new()
		row.add_child(d)
		hand_dice.append(d)
	hand_text = UIStyle.text("", 18, true)
	hand_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(hand_text)
	var takes := HBoxContainer.new()
	takes.add_theme_constant_override("separation", 6)
	v.add_child(takes)
	for id in Rules.HAND_UNIT:
		var b := _button(takes, "", "btn", _on_take.bind(id))
		b.custom_minimum_size = Vector2(116, 56)
		b.icon = UIStyle.icon(id, 30).texture
		b.add_theme_constant_override("icon_max_width", 30)
		hand_take[id] = b
	hand_throw = _button(v, "Zar at", "btn_main", _on_throw)
	hand_throw.custom_minimum_size = Vector2(150, 56)


func _open_hand():
	_pick(NONE)
	hand_box.visible = true
	_show_hand()
	if view.group_of(_dice_no()) != null:
		_put_above(hand_box, view.above(view.group_of(_dice_no())))


func _close_hand():
	if hand_box != null:
		hand_box.visible = false


func _dice_no() -> int:
	for i in rules.items:
		if i["id"] == "zar_masasi":
			return i["no"]
	return -1


func _show_hand():
	var d := rules.hand_dice()
	var ready_ := not d.is_empty() and rolling <= 0.0
	if ready_:
		for n in 2:
			hand_dice[n].show_face(d[n])
	hand_text.text = "İki zar at, malını seç" if d.is_empty() else ("Toplam %d. Hangisini alırsın?" % (d[0] + d[1]) if ready_ else "...")
	for id in hand_take:
		hand_take[id].visible = ready_
		hand_take[id].text = "+%d" % rules.hand_prize(id)
	hand_throw.visible = rolling <= 0.0 and rules.hand_left() > 0
	hand_throw.text = "Zar at" if d.is_empty() else ("Bir daha at (son)" if rules.hand_left() == 1 else "Bir daha at (%d)" % rules.hand_left())
	hand_box.reset_size()


func _on_throw():
	if rolling > 0.0 or not rules.throw_hand():
		return
	rolling = 0.6
	UIStyle.sfx(self, "dice", -8.0)
	_show_hand()


func _on_take(id: String):
	var n := rules.take_hand(id)
	if n == 0:
		return
	_close_hand()
	UIStyle.sfx(self, "chime")
	UIStyle.notify(box, "Haftanın eli: +%d %s" % [n, GameManager.ORDER_NAMES[id].to_lower()], "iyi")


func _column(p: Control, gap: int) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", gap)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(v)
	return v


func _paper() -> PanelContainer:
	var p := PanelContainer.new()
	UIStyle.panel(p, "slip")
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.visible = false
	box.add_child(p)
	return p


func _button(parent: Node, t: String, kind: String, on: Callable) -> Button:
	var b := Button.new()
	UIStyle.button(b, 24, kind)
	b.text = t
	b.pressed.connect(func():
		if not busy and not _locked():
			if main.guests.quest_ui.is_open(): main.guests.quest_ui.close()
			on.call())
	parent.add_child(b)
	return b


# Oyun başka nedenle duruyor (hafta özeti, yeni oyun paneli): içerisi girdi almaz
func _locked() -> bool:
	return main.new_game_panel.visible or (get_tree().paused and hold.is_empty())


# ---------- geçiş ----------
func _curtain(open: float):
	var s := get_viewport().get_visible_rect().size
	veil.visible = open < 1.0
	veil_mat.set_shader_parameter("screen", s)
	veil_mat.set_shader_parameter("center", s / 2.0)
	veil_mat.set_shader_parameter("open", open)
	veil_mat.set_shader_parameter("reach", s.length() * 1.1)


func _open_curtain():
	var tw := create_tween()
	tw.tween_method(func(v: float): _curtain(v * v), 0.0, 1.0, OPEN)
	await tw.finished


# with_shelf: Taverna kartından gelindi, Döşe açık karşılar
# Hedef panelinden: ilgili kata girer, işi raftaysa rafı açar
func visit(goal: Dictionary):
	page = 3
	await enter()
	if not main.inside or _locked():
		return
	climb(goal["floor"])
	page = 3
	if goal["shelf"]:
		furnish()


func enter(with_shelf := false):
	if busy or main.inside:
		return
	var why: String = main.why_enter()
	if why != "":
		main.error(why)
		return
	if main.is_menu_open:
		main.toggle_build_menu()
	if main.is_worker_open:
		main.toggle_worker_menu()
	_ensure_view()
	main.inside = true
	await _pass(true)
	main.tips.tip("gezinme")
	if with_shelf and not _locked():
		furnish()


func leave():
	if busy or not main.inside:
		return
	_close_hand()
	finish()
	await _pass(false)


# Kapıya yaklaş ve karar, dünyayı değiştir, aç. Çıkışta tersi: karar, kapının önünde aç, uzaklaş.
func _pass(to_inside: bool):
	busy = true
	worst = 0.0
	last_tick = Time.get_ticks_usec()
	var start := last_tick
	var out: Node3D = main.get_node("View3D")
	UIStyle.sfx(self, "collect", -16.0)
	var tw := create_tween()
	tw.tween_method(func(v: float):
		if to_inside:
			out.approach = v * v
		_curtain(pow(1.0 - v, 2.0)), 0.0, 1.0, CLOSE)
	await tw.finished
	_swap(to_inside)
	main.inside = to_inside
	if to_inside:
		out.approach = 0.0
		view.level = 0
		view.home()
		_enter_layout()
	else:
		_leave_layout()
		out.approach = 1.0
		var back := create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		back.tween_property(out, "approach", 0.0, OPEN)
	await _open_curtain()
	took = (Time.get_ticks_usec() - start) / 1e6
	busy = false


func _swap(to_inside: bool):
	main.hide_outside(to_inside)
	view.visible = to_inside
	if to_inside:
		_host()      # dışarıda bekleyenler içeride yerlerinde karşılar, yürümez
	view.snap_cam = true
	(view.cam if to_inside else main.get_node("View3D").cam).make_current()


# ---------- düzen ----------
# Solda bütün fişler tek sütun, üstte kiriş ve hafta cetveli, altta çıkış ve Döşe; kalan boşluk tavernanın
func _outside_parts() -> Array:
	var i: int = main.goal_panel.get_index()
	return [main.goal_panel, layer.get_child(i + 1), layer.get_child(i + 2), main.worker_btn, main.worker_menu,
			main.btn_toggle_menu, main.build_menu, main.menu_shelf, main.hint_label]


func _enter_layout():
	box.visible = true
	feast = layer.get_node("Feast")
	for c in layer.get_children():
		if "week_bar" in c:
			week = c
	_fill_slips()
	_refresh()
	_place()
	if GameManager.tavern_level == 0:
		get_tree().call_group("tips", "tip", "buyut")


func _leave_layout():
	box.visible = false
	for c in hidden:
		if c != main.hint_label:
			c.visible = true
	hidden.clear()
	main.orders_panel.set_inside(false)
	main.place_orders_panel()
	feast.position = Vector2(1900 - feast.size.x, feast.TOP)
	week.hud.tooltip_text = ""
	week.refresh_hud()
	var tips: Control = layer.get_node_or_null("Tips")
	if tips != null:
		tips.offset_bottom = 0.0


func _place():
	for c in _outside_parts():
		if c != null and c.visible:
			c.visible = false
			if not c in hidden:
				hidden.append(c)
	var s := get_viewport().get_visible_rect().size
	var orders: Control = main.orders_panel
	orders.set_inside(true)
	orders.position = Vector2(EDGE, 16)
	feast.position = Vector2(EDGE, 16 + orders.size.y + GAP)
	var hud: Control = week.hud      # haftanın avantajı üstüne gelince okunur
	var perk: Label = week.perk_name
	perk.visible = false
	week.perk_label.visible = false
	hud.reset_size()
	hud.tooltip_text = "%s: %s" % [perk.text, week.perk_label.text] if perk.text != "" else ""
	var low := s.y - EDGE - BTN.y
	out_btn.size = BTN
	out_btn.position = Vector2(EDGE, low)
	fit_btn.size = BTN
	fit_btn.position = Vector2(s.x - EDGE - BTN.x, low)
	side_btn.size = Vector2(BTN.x if not hold.is_empty() else 150.0, BTN.y)
	side_btn.position = Vector2(fit_btn.position.x - GAP - side_btn.size.x, low)
	help_text.text = ("Bu eşya dönmez" if hold.get("id", "") in Rules.WALL or hold.get("id", "") in Rules.FURNITURE or hold.get("id", "") in Rules.LODGE or hold.get("no", -1) == Rules.HEARTH_NO else "R veya tekerlek döndürür") + "\nSağ tık vazgeçer"
	help.reset_size()
	help.position = Vector2(EDGE, (minf(low, shelf.position.y - 60.0) if shelf_open else low) - help.size.y - 14)
	var column := (feast if feast.visible else orders).get_global_rect().end.y
	help.visible = not hold.is_empty() and column < help.position.y
	var card := Vector2(268, 100) + Vector2(24, 0) * UIStyle.small
	var dear: bool = rules.grow_cost()["gold"] >= 1000 and grow_card.visible      # kanadın bedeli dört, beş haneli: o kart genişler, masalar daralır
	if dear:
		card.x -= 20.0
	for id in cards:
		cards[id]["btn"].custom_minimum_size = (Vector2(118, 100) if id in Rules.WALL else Vector2(106, 100)) if id in Rules.DECOR and id != "avize" else card
	floor_btn.size = Vector2(BTN.x, 60)
	down_btn.size = floor_btn.size
	down_btn.position = Vector2(s.x - EDGE - BTN.x, low - GAP - 60)
	floor_btn.position = down_btn.position - Vector2(0, GAP + 60 if down_btn.visible else 0.0)      # yukarı çıkan üstte
	for b in [grow_card, room_cards[0][0], room_cards[1][0], floor_cards[0][0], floor_cards[1][0]]:
		b.custom_minimum_size = Vector2(212, 100)
	if dear:
		grow_card.custom_minimum_size.x = 272
		grow_cost.size.x = 250
	hearth_card.custom_minimum_size = Vector2(244, 100)
	for id in Rules.PRIZES:
		cards[id]["btn"].custom_minimum_size = Vector2(200, 100)
	shelf.reset_size()
	# ortada dursun, sağdaki düğmelere değmesin
	var right := fit_btn.position.x - GAP * 2 - BTN.x
	shelf.position = Vector2(minf((s.x - shelf.size.x) / 2.0, right - GAP - shelf.size.x), s.y - EDGE - shelf.size.y).round()
	tabs.reset_size()
	tabs.position = shelf.position + Vector2(8, -tabs.size.y - 2)
	var foot := EDGE + (shelf.size.y + tabs.size.y + 2 if shelf_open else BTN.y) + 12      # sekmeleri ne salon ne ipucu örter
	# solda yalnız "kaç masa bekliyor" kâğıdı durur; üstteki itibar tahtası salonun hizasına inmez
	view.margin = Vector4(EDGE + maxf(orders.more.get_combined_minimum_size().x + 40.0 if orders.more.visible else 0.0, feast.size.x if feast.visible else 0.0) + EDGE, hud.position.y + hud.size.y + 12, EDGE, foot)
	var tips: Control = layer.get_node_or_null("Tips")
	if tips != null:
		tips.offset_bottom = -foot + 12 if shelf_open else 0.0      # raf kapalıyken iki düğmenin arasına iner, salonu örtmez


func _process(dt: float):
	var now := Time.get_ticks_usec()
	if busy:      # dt vsync ile yumuşatılıyor, takılmayı gizler
		worst = maxf(worst, (now - last_tick) / 1e6)
	last_tick = now
	if view == null or not view.visible or not box.visible:
		return
	if stale:
		stale = false
		_refresh()
	if not busy and not _locked() and not main.guests.quest_ui.is_open():
		var dir := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
		if dir != Vector2.ZERO:
			view.walk(dir, dt)
	_place()
	view.set_night(clampf((GameManager.week_progress() - 0.5) / 0.3, 0.0, 1.0))
	_place_visits()
	if view.held != null:
		var n: Node3D = view.held.node
		var to := Shell.at(view.held.cell) + view.slot_at(view.held.cell, view.held.slot)
		var k := 1.0 - exp(-20.0 * dt)
		n.position = Vector3(lerpf(n.position.x, to.x, k), n.position.y, lerpf(n.position.z, to.z, k))
		_put_above(sign_box, view.above(view.held))
	if hand_box.visible and view.group_of(_dice_no()) == null:
		_close_hand()
	if rolling > 0.0:
		rolling -= dt
		for d in hand_dice:
			d.spin(dt)
		if rolling <= 0.0:
			_show_hand()
	hand_tag.visible = rules.hand_open() and not hand_box.visible and not shelf_open and hold.is_empty() and not busy and view.level == 0
	if hand_box.visible or hand_tag.visible:
		_put_above(hand_box if hand_box.visible else hand_tag, view.above(view.group_of(_dice_no())))
	for b in vat_tags.get_children():
		var barrel: View.Group = view.group_of(b.get_meta("no"))
		if barrel != null:
			_put_above(b, view.above(barrel) + Vector3(0, 0.1, 0))
	if vat_box.visible and view.group_of(vat_no) != null:
		_put_above(vat_box, view.above(view.group_of(vat_no)) + Vector3(0, 0.1, 0))
	if price.visible:
		_put_above(price, Shell.at(picked) + Vector3(0, 0.15, 0))
	for p in slips.get_children():
		var no: int = p.get_meta("table")
		var g: View.Group = view.group_of(no) if no >= 0 else null
		p.visible = (g != null or no < 0) and hold.is_empty() and view.level == 0      # eldeyken hücreler açık görünsün
		if p.visible:
			var o: Dictionary = p.get_meta("order")
			var part: float = clampf(o["left"] / o["total"], 0.0, 1.0)
			p.get_meta("bar").size = Vector2(54.0 * part, 6)
			p.get_meta("bar").color = UIStyle.GREEN if part > 0.35 else UIStyle.RED
			_put_above(p, view.above(g) if g != null else Shell.at(Rules.COUNTER) + Vector3(0, 0.95, 0))
	_place_tip()


# Kâğıdı dünyadaki noktanın üstüne ortalar, ekrandan ve üst kirişten taşırmaz
func _put_above(p: Control, at: Vector3):
	var s := get_viewport().get_visible_rect().size
	var pos := view.cam.unproject_position(at) - Vector2(p.size.x / 2.0, p.size.y)
	p.position = pos.clamp(Vector2(view.margin.x, view.margin.y), Vector2(s.x - EDGE - p.size.x, s.y - view.margin.w - p.size.y)).round()


# ---------- ne işe yarar ----------
func _tip_on(b: Button, id: String):
	b.set_meta("tip", id)
	b.mouse_entered.connect(func(): tip_card = b)
	b.mouse_exited.connect(func(): if tip_card == b: tip_card = null)


# [ad, etki]. Etki yalnız oyunun bugün gerçekten yaptığını söyler; sayılar kuraldan okunur.
func effect(id: String, no := -1) -> Array:
	var n: String = NAMES.get(id, "")
	if id in Rules.TABLES:
		var kind: String = rules.table_kind(rules.item(no)["c"]) if no > 0 else ""
		return [n, {"": "Her masadan sipariş gelir.\nNe isteyeceği yerine bağlı: ocağın yanı, sahnenin yanı, kuytu.",
			"hot": "Sıcak masa: önce yemek ister,\n%%%d fazla öder." % _more("hot"),
			"quiet": "Kuytu masa: şarabı sever, iki kez sipariş verir.\n%d saniye bekler." % GameManager.SEATS["quiet"]["wait"],
			"merry": "Şen masa: önce içki ister, çabuk kalkar.\n%d saniye bekler, %%%d fazla öder." % [GameManager.SEATS["merry"]["wait"], _more("merry")],
			"both": "Sıcak ve şen masa: bir yemek ister\nbir içki. İkisinde de fazla öder."}[kind]]
	var bed := "Akşam bir misafir burada yatar.\nSabah %d altın bırakır." % rules.bed_pay()
	match id:
		"salon" when rules.grow_cost()["gold"] >= 1000:
			return ["Salonu büyüt", "Avluya bir masa yeri açar.\nAvlu masası %%%d az öder." % roundi((1.0 - Rules.WING_PAY) * 100)]
		"salon": return ["Salonu büyüt", "Bir hücre açar. Bütün fiyatlar %%%d artar,\ntaverna turda 1 bira fazla işler." % roundi(GameManager.PRICE_LEVEL * 100)]
		"misafir": return ["Misafir odası", "Yatak yalnız buraya konur.\nYatakta kalan her gece para bırakır."]
		"kiler": return ["Kiler", "Fıçı istifi yalnız buraya konur."]
		"yatak": return [n, bed]
		"kat", "mahzen":
			var to := _card_floor(0 if id == "kat" else 1)
			if to.is_empty():
				return []
			if to[1]:
				return [floor_cards[0 if id == "kat" else 1][1].text, "Bir yer daha açar."]
			return [Rules.FLOOR[to[0]]["name"], "Ustalar gelecek haftaya bitirir.\n" + {1: "Çok kişilik ve pahalı odalar yalnız buraya kurulur.",
				2: "Sessizdir: ranza sığmaz, iki konak odası daha alır.", -1: "Büyük fıçıda şarap yıllanır, %d fıçı istifi daha konur." % Rules.DEEP_STACKS}[to[0]]]
		"mahzen_fici":
			return [n, "%d üzümle dolar, bekledikçe değerlenir:\n%s altın.\nSatarsın ya da %d şarap olarak sofraya açarsın." % [Rules.VAT_GRAPES, ", ".join(Rules.VAT_PAY.map(func(v): return str(v))), Rules.VAT_WINE]]
		"oda_yatakhane": return [n, "4 misafir her sabah %d altın bırakır.\n%s\nGürültülüdür: bitişikteki konak yarı öder." % [Rules.LODGE[id]["pay"], _meal(id)]]
		"oda_yolcu": return [n, "Bir yolcu her sabah %d altın bırakır.\n%s" % [Rules.LODGE[id]["pay"], _meal(id)]]
		"oda_konak": return [n, _noble(no)]
		"fici_istifi": return [n, "%d üzümü %d saniyede %d şarap yapar.%s\nTaverna %d bira da fazla biriktirir." % [GameManager.CASK * GameManager.WINE_GRAPES, GameManager.WINE_TIME, GameManager.CASK, _aging(), Rules.STACK_BEER]]
		"ocak_kucuk": return [n, "Bitişik masalar sıcak olur:\nyemek ister, %%%d fazla öder." % _more("hot")]
		"ocak_buyuk": return [n, "2 hücre öteye kadar masalar sıcak olur:\nyemek ister, %%%d fazla öder." % _more("hot")]
		"sahne": return [n, "Bitişik masalar şen olur: içki ister, %%%d fazla öder.\nAkşam ozan çalar." % _more("merry")]
		"zar_masasi": return [n, "Bitişik masalar şen olur: içki ister, %%%d fazla öder.\nHaftada bir zar atar, mal kazanırsın." % _more("merry")]
		"altin_kupa": return [n, "Efsane tavernanın ödülü.\n" + _comfort(id, no)]
	if id == "sapka_nazmi":
		return [n, "Artık buradan gidemez, başı üşür.\nAsmasan da her hafta gelir.\n" + _comfort(id, no)]
	if id.begins_with("flama_"):
		return [n, "Dost köyün armağanı.\n" + _comfort(id, no)]
	if id in Rules.PRIZES:
		return [n, "%s. Asmasan da geçerli.\n%s" % [GameManager.MEDALS[Rules.PRIZES[id]]["desc"], _comfort(id, no)]]
	if id in Rules.DECOR:
		return [n, _comfort(id, no)]
	return []


func _meal(id: String) -> String:
	var l: Dictionary = Rules.LODGE[id]
	var k: String = l["meal"].keys()[0]
	return "Sabah sofrası: %d %s varsa +%d altın." % [l["meal"][k], GameManager.ORDER_NAMES.get(k, k).to_lower(), l["extra"]]


func _noble(no: int) -> String:
	var more := "Odasındaki her farklı süs %%%d kazandırır, en çok %d." % [roundi(Rules.NOBLE_DECOR * 100), Rules.NOBLE_DECORS]
	if no <= 0:
		return "Bir konak misafiri her sabah %d altın bırakır.\n%s\n%s\nYatakhanenin yanında yarısını öder." % [Rules.LODGE["oda_konak"]["pay"], more, _meal("oda_konak")]
	var c: Vector2i = rules.item(no)["c"]
	return "Her sabah %d altın bırakır. Süs: %d/%d\n%s\n%s%s" % [rules.lodge_pay("oda_konak", c, rules.items), rules.noble_decor(c, rules.items), Rules.NOBLE_DECORS, more, _meal("oda_konak"),
		"\nYanı gürültülü: yarısını ödüyor." if rules.noisy(c, rules.items) else ""]


func _aging() -> String:
	return "" if GameManager.casks.is_empty() else "\nŞu an %d şarap bekliyor, ilki %d saniye sonra." % [GameManager.casks.reduce(func(a, c): return a + c["qty"], 0), ceili(GameManager.next_wine())]


func _more(kind: String) -> int:
	return roundi((GameManager.SEATS[kind]["pay"] - 1.0) * 100)


# Süsün konforu: konmuşsa kendi sırası, raftaysa konunca katacağı
func _comfort(id: String, no: int) -> String:
	var same: Array = rules.items.filter(func(i): return i["id"] == id).map(func(i): return i["no"])
	var add: float = Rules.comfort_step(id, same.find(no) if no in same else same.size())
	if add == 0.0:
		return "Bundan iki tane var: konforu artmaz."
	return "Konfor +%s: müşteri %%%s fazla bırakır.\nToplam konfor %d." % [_num(add), _num(add), rules.comfort()]


static func _num(v: float) -> String:
	return str(int(v)) if v == int(v) else str(v).replace(".", ",")


func _place_tip():
	var over := get_viewport().gui_get_hovered_control()
	var g: View.Group = null
	if tip_card != null and not tip_card.is_visible_in_tree():
		tip_card = null
	var say := []
	if hold.is_empty() and not busy and not _locked() and not price.visible and not hand_box.visible and not main.guests.quest_ui.is_open():
		if tip_card != null:
			say = effect(tip_card.get_meta("tip"))
		elif over == null and hover != NONE:
			g = _under()
			if g != null:
				say = effect(g.id, g.no)
			elif hover == rules.hearth:
				g = view.group_of(Rules.HEARTH_NO)
				say = effect(g.id)
	tip.visible = not say.is_empty()
	if say.is_empty():
		return
	if tip_title.text != say[0] or tip_text.text != say[1]:
		tip_title.text = say[0]
		tip_text.text = say[1]
		tip.reset_size()
	if g == null:
		var c := tip_card.get_global_rect()
		tip.position = Vector2(clampf(c.get_center().x - tip.size.x / 2.0, EDGE, get_viewport().get_visible_rect().size.x - EDGE - tip.size.x), tabs.position.y - GAP_TIP - tip.size.y).round()
		var note: Control = layer.get_node_or_null("Tips")      # bildirim de rafın üstünde durur: onun da üstüne çık
		if note != null and note.panel.visible:
			tip.position.y = minf(tip.position.y, note.panel.global_position.y - GAP_TIP - tip.size.y)
		return
	_put_above(tip, view.above(g))
	for p in slips.get_children() + [hand_tag]:      # masanın fişini örtmesin
		if p.visible and p.get_global_rect().intersects(tip.get_global_rect()):
			tip.position.y = maxf(view.margin.y, p.position.y - GAP_TIP - tip.size.y)


# ---------- görev misafirleri ----------
func _host():
	var who := {}
	if main.guests != null:
		for id in main.guests.present:
			who[id] = Lines.GUESTS[id]["guest"]
	view.host(who)


func _place_visits():
	_host()
	var talk: Node = main.guests.speech_ui
	var card: bool = main.guests.quest_ui.is_open()
	out_btn.visible = not card      # küçük pencerede kart düğmelerin üstüne biner
	fit_btn.visible = not card
	for id in Lines.GUESTS:
		var at := _visit_head(id) if main.guests.waiting.has(id) and hold.is_empty() else Vector2.INF
		if at != Vector2.INF and talk.is_talking() and (talk.who == main.guests.waiting[id] or talk.shown and Rect2(at - Vector2(Quests.MARK.x / 2.0, Quests.MARK.y), Quests.MARK).intersects(talk.bubble.get_global_rect())):
			at = Vector2.INF      # balonun yazısını örtmesin
		if not visit_btns.has(id):
			if at == Vector2.INF:
				continue
			var b := _button(visits, "", "btn", _open_quests)
			b.tooltip_text = "Misafirin bir isteği var"
			b.size = Quests.MARK
			UIStyle.inside(b, Quests.Request.new(), Rect2((Quests.MARK.x - 36.0) / 2.0, 6, 36, 36))
			visit_btns[id] = b
		visit_btns[id].visible = at != Vector2.INF
		if at != Vector2.INF:
			visit_btns[id].position = (at - Vector2(Quests.MARK.x / 2.0, Quests.MARK.y + 2.0)).round()


func _visit_head(id: String) -> Vector2:
	return view.head_of(view.visitors[id]["sitter"].body) if view.visitors.has(id) else Vector2.INF


# Konuşma balonu için: who müşterinin gövdesi ya da görev misafirinin dışarıdaki düğümü
func head_of(who: Node) -> Vector2:
	if who is Node3D:
		return view.head_of(who)
	return _visit_head(who.get_meta("quest", ""))


# Fare misafirin gövdesinde mi
func _visitor_under(mouse: Vector2) -> bool:
	for id in main.guests.waiting:
		var at := _visit_head(id)
		var tall: float = 0.6 * get_viewport().get_visible_rect().size.y / view.view_size
		if at != Vector2.INF and absf(mouse.x - at.x) < tall * 0.32 and mouse.y > at.y and mouse.y < at.y + tall:
			return true
	return false


func _open_quests():
	_pick(NONE)
	_close_hand()
	main.guests.quest_ui.open()


# ---------- sipariş fişleri ----------
# Teslimde masa sevinir, kaçınca üzülür; yalnız içerideyken görülür
func _on_order(kind: String, order: Dictionary):
	if not kind in ["done", "failed"] or view == null or not main.inside or busy:
		return
	var g := view.react(int(order.get("table", -1)), kind == "done")
	if g == null or kind != "done":
		return
	if view.level != 0:
		return
	var l := UIStyle.text("+%d" % order["reward"], 34, true)
	l.add_theme_color_override("font_color", Color("fff1cf"))
	l.add_theme_color_override("font_outline_color", Color("1b0f08"))
	l.add_theme_constant_override("outline_size", 8)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(l)
	l.size = l.get_minimum_size()
	_put_above(l, view.above(g))
	var tw := l.create_tween()
	tw.tween_property(l, "position:y", l.position.y - 60.0, 1.2).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.5).set_delay(0.7)
	tw.tween_callback(l.queue_free)


func _fill_slips():
	if not box.visible:
		return
	for c in slips.get_children():
		slips.remove_child(c)
		c.queue_free()
	for o in GameManager.orders:
		var p := Button.new()
		UIStyle.button(p, 20)
		for st in ["normal", "hover", "pressed", "disabled"]:
			p.add_theme_stylebox_override(st, UIStyle.box("slip"))
		p.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		p.pressed.connect(main.orders_panel._deliver.bind(o))
		p.tooltip_text = "%d %s, %d altın" % [o["qty"], GameManager.dish_lower(o["item"]), o["reward"]]
		p.set_meta("table", int(o.get("table", -1)))
		p.set_meta("order", o)
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 4)
		row.add_child(UIStyle.icon(o["item"], 30))
		row.add_child(UIStyle.text(str(o["qty"]), 20, true, true))
		var col := VBoxContainer.new()
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_theme_constant_override("separation", 2)
		col.add_child(row)
		var bed := ColorRect.new()      # sabır çubuğu: süslü çubuk bu boya sığmıyor
		bed.color = UIStyle.INK
		bed.custom_minimum_size = Vector2(56, 8)
		bed.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var bar := ColorRect.new()
		bar.position = Vector2(1, 1)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bed.add_child(bar)
		col.add_child(bed)
		p.add_child(col)
		p.set_meta("bar", bar)
		p.size = col.get_combined_minimum_size() + Vector2(24, 20)
		p.custom_minimum_size = p.size
		col.position = Vector2(12, 9)
		row.modulate.a = 1.0 if o.has("serve") or GameManager.can_fulfill(GameManager.orders.find(o)) else 0.5      # malzeme yetmiyor
		slips.add_child(p)


# ---------- döşeme ----------
# Kat değiştir: perde yok, kamera öbür kata geçer
func climb(to: int):
	if view.level == to or to != 0 and not (Rules.FLOOR.has(to) and rules.floor_ready(to)):
		return
	put_back()
	_pick(NONE)
	_close_hand()
	vat_no = -1
	view.level = to
	view.home()
	hover = NONE
	if to != 0 and page in [0, 4]:
		page = 3
	UIStyle.sfx(self, "collect", -12.0)
	_refresh()


func furnish():
	if shelf_open or not main.inside:
		return
	if rules.grant_prizes():
		UIStyle.notify(box, "Kazandığın nişan depoda: Duvar sekmesinden as")
	_close_hand()
	rules.begin()
	shelf_open = true
	if is_equal_approx(view.zoom, View.HOME):      # döşerken bütün yerler görünür; oyuncunun seçtiği yakınlığa dokunma
		view.zoom = 1.0
	_refresh()


# Bitti: taslak işler. Dışarı çıkmak da bunu çağırır.
func finish():
	put_back()
	_pick(NONE)
	if not shelf_open:
		return
	shelf_open = false
	if view.zoom == 1.0 and view.level == 0:
		view.zoom = View.HOME
	if rules.commit():
		UIStyle.notify(box, "Masanın yeri, ne isteyeceğini belirler", "iyi")
	_refresh()


func _on_side():
	if not hold.is_empty() and hold["no"] >= 0:
		var no: int = hold["no"]
		if rules.vats.has(no):
			main.error("Fıçı dolu. Önce sat ya da sofraya aç.")
			return
		_let_go()
		rules.put_away(no)
	elif hold.is_empty():
		undo()


func undo():
	if not shelf_open or not hold.is_empty() or busy or _locked():
		return
	_pick(NONE)
	if rules.undo():
		UIStyle.sfx(self, "collect", -10.0)


func _on_changed():
	if view != null:
		view.sync(view.visible)
	_fill_slips()
	_refresh()


func _refresh():
	if box == null or not box.visible:
		return
	shelf.visible = shelf_open
	tabs.visible = shelf_open
	if view != null and not rules.floor_ready(view.level):      # geri al katı kaldırdı
		climb(0)
	var at: int = view.level if view != null else 0
	floor_btn.visible = rules.leads(at, 1)
	floor_btn.text = _floor_name(at + 1)
	down_btn.visible = rules.leads(at, -1)
	down_btn.text = _floor_name(at - 1)
	_show_vats()
	for i in PAGES.size():
		tab_btns[i].visible = not _up() or not i in [0, 4]
		UIStyle.set_kind(tab_btns[i], "btn_main" if page == i else "btn", false)
	comfort_label.text = "Konfor %d: müşteri %%%d fazla bırakır" % [rules.comfort(), rules.comfort()] if at == 0 else ("Her sabah %d misafir, %d altın" % rules.night(at) if at > 0 else "Fıçılarda %d altınlık şarap" % rules.vats.keys().reduce(func(sum, no): return sum + Rules.vat_pay(rules.vat_age(no)), 0))
	fit_btn.text = "Bitti" if shelf_open else "Döşe ve büyüt"
	var moving: bool = not hold.is_empty() and hold["no"] > Rules.HEARTH_NO      # ocak depoya kalkmaz
	side_btn.visible = shelf_open and (moving or (hold.is_empty() and rules.can_undo()))
	side_btn.text = "Depoya kaldır" if moving else "Geri al"
	grow_card.visible = page == 0 and not view_plots().is_empty()
	if grow_card.visible:
		grow_cost.show_cost(rules.grow_cost(), GameManager.resources)
		UIStyle.set_kind(grow_card, "card", not GameManager.can_afford(rules.grow_cost()))
	for i in ROOMS.size():
		var b: Button = room_cards[i][0]
		b.visible = page == 3 and not _up() and not _room_left(i).is_empty()
		if b.visible:
			var cost := rules.room_cost(_room_left(i)[0])
			room_cards[i][1].show_cost(cost, GameManager.resources)
			UIStyle.set_kind(b, "card", _room_open(i).is_empty() or not GameManager.can_afford(cost))
	for i in 2:
		var to := _card_floor(i)
		var c: Array = floor_cards[i]
		c[0].visible = page == 3 and not to.is_empty()
		if not to.is_empty():
			var due: Dictionary = rules.annex_cost(to[0]) if to[1] else rules.raise_cost(to[0])
			c[1].text = {1: "Üst katı büyüt", 2: "Çatı katını büyüt", -1: "Mahzeni büyüt"}[to[0]] if to[1] else {1: "Üst kat çık", 2: "Çatı katı çık", -1: "Mahzen kazdır"}[to[0]]
			c[2].show_cost(due, GameManager.resources)
			UIStyle.set_kind(c[0], "card", not to[1] and rules.why_raise(to[0]) != "" or not GameManager.can_afford(due))
	if view != null and view.room_plots != shelf_open:
		view.room_plots = shelf_open
		view.rebuild_shell(false)
	var waiting := Rules.PRIZES.keys().filter(func(p): return rules.store.get(p, 0) > 0)
	hearth_card.visible = page == 4 and not rules.big_hearth
	hearth_cost.show_cost(Rules.BIG_HEARTH_COST, GameManager.resources)
	UIStyle.set_kind(hearth_card, "card", not GameManager.can_afford(Rules.BIG_HEARTH_COST))
	for id in cards:
		var c: Dictionary = cards[id]
		if id in Rules.PRIZES:
			c["btn"].visible = page == 2 and not waiting.is_empty() and waiting[0] == id
			c["left"].text = "Asılmayı bekler" if waiting.size() == 1 else "%d ödül bekler" % waiting.size()
			continue
		var n: int = rules.store.get(id, 0)
		c["btn"].visible = page == _page_of(id) and (page != 3 or id in {0: ["yatak", "fici_istifi"], 1: Rules.LODGE.keys(), 2: ["oda_yolcu", "oda_konak"], -1: ["fici_istifi", Rules.VAT]}[at]) and not (id in Rules.FUN and n == 0 and rules.items.any(func(x): return x["id"] == id))
		c["cost"].visible = n == 0
		c["stored"].visible = n > 0
		c["stored"].text = ("%d tane" if id in Rules.DECOR else "Depoda %d tane") % n
		c["cost"].show_cost(rules.item_cost(id), GameManager.resources)
		UIStyle.set_kind(c["btn"], "card", n == 0 and not GameManager.can_afford(rules.item_cost(id)))
	if picked != NONE:
		var why := rules.why_open(picked)
		price_cost.show_cost(rules.cell_cost(picked), GameManager.resources)
		var room := ROOMS.filter(func(r): return picked in r[1])
		price_title.text = "Salonu büyüt" if room.is_empty() else room[0][0]
		price_note.text = "Seviye %d olur" % (rules.cells.size() + 1) if picked in Rules.GROW else "Avlu masası %%%d az öder" % roundi((1.0 - Rules.WING_PAY) * 100)
		if Rules.upstairs(picked):
			price_title.text = _floor_name(Rules.floor_of(picked)) + ": yeni yer"
			price_note.text = "Bir fıçı yeri açar" if Rules.floor_of(picked) < 0 else "Bir oda yeri açar"
		if not room.is_empty():
			price_note.text = "Odayı genişletir" if room[0][1].any(func(c): return c in rules.rooms) else "Kapısıyla birlikte"
		UIStyle.set_kind(price_btn, "btn", why != "")
		price.reset_size()


# ---------- hücre ----------
func _pick(c: Vector2i):
	picked = c
	price.visible = c != NONE
	_refresh()


func view_plots() -> Array:
	return rules.hall_plots()


# Raftaki kart: sıradaki arsayı gösterir, her basışta bir sonrakini. Yerini görmeden para harcanmaz.
func _on_grow():
	put_back()
	var free := view_plots().filter(func(c): return rules.why_open(c) == "" or not GameManager.can_afford(rules.grow_cost()))
	if free.is_empty():
		return
	_pick(free[(free.find(picked) + 1) % free.size()])


func _room_left(i: int) -> Array:
	return ROOMS[i][1].filter(func(c): return not c in rules.rooms)


func _room_open(i: int) -> Array:
	return _room_left(i).filter(func(c): return rules.why_room(c) == "")


# Oda kartı: salon kartı gibi sıradaki yeri gösterir; açılamıyorsa nedenini söyler
func _on_room(i: int):
	put_back()
	var free := _room_open(i)
	if free.is_empty():
		main.error(rules.why_room(_room_left(i)[0]))
		return
	_pick(free[(free.find(picked) + 1) % free.size()])


func _up() -> bool:
	return view != null and view.level != 0


# Bakılan katın hücreleri
func _here() -> Array:
	return rules.floor_cells().filter(func(c): return Rules.floor_of(c) == view.level)


func _floor_name(n: int) -> String:
	return "Zemin kat" if n == 0 else Rules.FLOOR.get(n, {}).get("name", "")


# Tıklanan sahanlık nereye çıkar; çıkmıyorsa bakılan kat. Üst katta merdivenin sağı çatıya, solu aşağıya.
func _stair_to(c: Vector2i) -> int:
	var to: int = view.level
	match view.level:
		0: to = {Rules.GUEST_GATE: 1, Rules.CELLAR_GATE: -1}.get(c, 0)
		1 when c == Rules.LOFT_GATE: to = 2 if rules.floor_ready(2) and corner in ["s0", "s5"] else 0
		2 when c == Rules.FLOOR[2]["gate"]: to = 1
		-1 when c == Rules.FLOOR[-1]["gate"]: to = 0
	return to if rules.floor_ready(to) else view.level


# Kat kartının işi: [kat, büyütme mi]; kart görünmeyecekse boş. 0: üst katlar, 1: mahzen
func _card_floor(i: int) -> Array:
	var at: int = view.level if view != null else 0
	if i == 1:
		if at == 0 and rules.floor_known(-1): return [-1, false]
		return [-1, true] if at == -1 and not rules.annex_plots(-1).is_empty() else []
	if at < 0: return []
	if at > 0 and not rules.annex_plots(at).is_empty(): return [at, true]
	return [at + 1, false] if at < 2 and rules.floor_known(at + 1) else []


func _on_floor_card(i: int):
	put_back()
	var to := _card_floor(i)
	if to[1]:
		var free: Array = rules.annex_plots(to[0])
		_pick(free[(free.find(picked) + 1) % free.size()])
		return
	var n: int = to[0]
	var why := rules.why_raise(n)
	if why == "" and not GameManager.can_afford(rules.raise_cost(n)):
		why = GameManager.missing_text(rules.raise_cost(n))
	if why != "":
		main.error(why)
		return
	furnish()
	if rules.raise(n):
		UIStyle.sfx(self, "build")
		UIStyle.notify(box, "Ustalar başladı: %s gelecek haftaya hazır" % Rules.FLOOR[n]["name"].to_lower())


func _on_hearth():
	put_back()
	_pick(NONE)
	if not GameManager.can_afford(Rules.BIG_HEARTH_COST):
		main.error(GameManager.missing_text(Rules.BIG_HEARTH_COST))
		return
	furnish()
	if rules.buy_hearth():
		UIStyle.sfx(self, "build")
		UIStyle.notify(box, "Büyük ocak iki hücre öteyi ısıtır")


func _on_open_cell():
	var why := rules.why_open(picked)
	if why != "":
		main.error(why)
		return
	furnish()
	var c := picked
	_pick(NONE)
	var kept: int = rules.items.size()
	if rules.open_cell(c):
		if rules.items.size() < kept:
			UIStyle.notify(box, "Duvar kalktı, üstündeki süs depoda")
		UIStyle.sfx(self, "build")
		if c in Rules.GROW:
			UIStyle.notify(box, "Bitti deyince taverna büyür")
		elif c in Rules.WING:
			UIStyle.notify(box, "Salon avluya uzadı. Masanı koy, sonra Bitti de")
		else:
			page = 3      # sıradaki iş: odanın eşyası
			_refresh()


# ---------- el ----------
func _on_card(id: String):
	var same: bool = hold.get("id", "") == id and hold["no"] < 0
	put_back()
	if same:
		return
	if rules.store.get(id, 0) == 0 and not GameManager.can_afford(rules.item_cost(id)):
		main.error(GameManager.missing_text(rules.item_cost(id)))
		return
	for c in _here():
		for slot in Rules.slots_of(id):
			if _why(id, c, -1, slot) == "":
				_take(id, -1, 0, c, slot)
				return
	if id in Rules.FURNITURE:
		var room: Array = ROOMS[0 if id == "yatak" else 1]
		var opened: bool = room[1].any(func(c): return c in rules.rooms)
		if not opened:
			main.error("Önce şu odayı aç: %s." % room[0])
		elif rules.items.filter(func(x): return x["id"] == id).size() >= rules.furniture_max(id):
			main.error("En çok %d tane konur." % rules.furniture_max(id))
		else:
			main.error("Odada boş yer yok.")
		return
	if id in Rules.LODGE:
		main.error("Bir katta en çok %d konak odası olur." % Rules.NOBLE_MAX if id == "oda_konak" and rules.nobles(view.level) >= Rules.NOBLE_MAX else "Bu katta boş yer yok. Yeni yer aç.")
		return
	main.error("Boş duvar yok. Duvar süsü kaldır veya salonu büyüt." if id in Rules.WALL else "Salonda boş yer yok. Eşya kaldır veya salonu büyüt.")


func _page_of(id: String) -> int:
	if id in Rules.FURNITURE or id in Rules.LODGE:
		return 3
	if id in Rules.FUN or id == "avize" or id.begins_with("ocak"):
		return 4
	return 2 if id in Rules.WALL else (1 if id in Rules.DECOR else 0)


func _why(id: String, c: Vector2i, no: int, slot: String) -> String:
	if view.slot_walled(c, slot):
		return "Burası duvar dibi."
	# duvar dibindeki masada taburelerin bir kısmı zaten kapalı: ikinci süs hepsini kapatırdı
	if not slot in ["rug", "top"] and no != Rules.HEARTH_NO and not slot.begins_with("w") and true in view.walls_of(c):
		var full: bool = rules.corners(c, no).size() >= (2 if slot == "big" else 1)
		if full and (id in Rules.SEATED or rules.has_table(c) and rules.item_at(c, slot).is_empty()):
			return "Duvar dibindeki masada bir süs durur."
	return rules.why_place(id, c, no, slot)


# Eldekinin bırakılacağı yuva
func _slot(id: String) -> String:
	if id in Rules.WALL:
		return wall_slot
	if id.begins_with("ocak"):
		return "big"
	return corner if id in Rules.DECOR and not id in ["hali", "avize"] else Rules.slots_of(id)[0]


func _take(id: String, no: int, turn: int, at: Vector2i, slot := "big"):
	_pick(NONE)
	furnish()
	hold = {"id": id, "no": no, "turn": turn}
	hover = at
	page = _page_of(id)
	if slot.begins_with("s"):
		corner = slot
	elif slot.begins_with("w"):
		wall_slot = slot
	main.hold_time(true)      # zaman yalnız eşya eldeyken durur
	view.take(id, no, view.fit_turn(id, at, turn), at, slot)
	UIStyle.sfx(self, "collect", -10.0)
	var ok := []
	for c in _here():
		if (["big"] if no == Rules.HEARTH_NO else Rules.slots_of(id)).any(func(s): return _why(id, c, no, s) == ""):
			ok.append(c)
	spots.multimesh.instance_count = ok.size()
	for i in ok.size():
		spots.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, Shell.at(ok[i]) + Vector3(0, 0.03, 0)))
	_show_hold()


# Eldekinin altındaki hücre: halka, dönüş ve yazı
func _show_hold():
	var why := _why(hold["id"], hover, hold["no"], _slot(hold["id"]))
	view.hover_held(hover, view.fit_turn(hold["id"], hover, hold["turn"]), _slot(hold["id"]))
	_ring_at(hover, OK_RING if why == "" else BAD_RING)
	sign_text.text = why if why != "" else (KINDS[rules.table_kind(hover)] + ("\nAvlu: %%%d az öder" % roundi((1.0 - Rules.WING_PAY) * 100) if hover in Rules.WING else "") if hold["id"] in Rules.TABLES else ("Yanındaki masalar şen olur" if hold["id"] in Rules.FUN else _lodge_sign()))
	sign_text.add_theme_color_override("font_color", UIStyle.INK if why == "" else UIStyle.RED)
	sign_box.visible = true
	sign_box.reset_size()
	_refresh()


# Elde oda varken: buraya konursa ne öder
func _lodge_sign() -> String:
	var id: String = hold["id"]
	if not id in Rules.LODGE:
		return NAMES[id]
	if id == "oda_yatakhane":
		return "Yanındaki konak yarı öder" if rules.items.any(func(i): return i["id"] == "oda_konak" and Rules.touching(i["c"], hover)) else "Her sabah %d altın" % Rules.LODGE[id]["pay"]
	return "Yanı gürültülü: yarı öder" if id == "oda_konak" and rules.items.any(func(i): return i["id"] == "oda_yatakhane" and i["no"] != hold["no"] and Rules.touching(i["c"], hover)) else "Her sabah %d altın" % Rules.LODGE[id]["pay"]


func turn(step: int):
	hold["turn"] = view.fit_turn(hold["id"], hover, posmod(hold["turn"] + step, 6), step)
	_show_hold()


func drop():
	var h := hold
	var slot := _slot(h["id"])
	if _why(h["id"], hover, h["no"], slot) != "":
		UIStyle.sfx(self, "error")
		return
	var t := view.fit_turn(h["id"], hover, h["turn"])
	_let_go()
	if h["no"] < 0:
		rules.place(h["id"], hover, t, slot)
	else:
		rules.move(h["no"], hover, t, slot)
	UIStyle.sfx(self, "build")


func put_back():
	if hold.is_empty():
		return
	_let_go()
	view.sync(true)
	_refresh()


func _let_go():
	hold = {}
	view.release()
	main.hold_time(false)
	spots.multimesh.instance_count = 0
	ring.visible = false
	sign_box.visible = false
	help.visible = false


func _ring_at(c: Vector2i, color: Color):
	ring.visible = true
	ring.position = Shell.at(c) + Vector3(0, -0.24 if c in view.plots() else 0.035, 0)
	ring.material_override.albedo_color = color


# ---------- girdi ----------
func _unhandled_input(e: InputEvent):
	if not main.inside:
		return
	if e is InputEventMouse or e is InputEventKey:
		get_viewport().set_input_as_handled()      # harita hiçbirini görmesin
	if busy or _locked():
		return
	if main.guests.quest_ui.is_open():      # kart açık: dışına tıklamak kapatır
		if e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
			main.guests.quest_ui.close()
		return
	if e is InputEventMouse:
		_point(view.cell_under(e.position), e.position)
		if e is InputEventMouseButton and e.pressed:
			match e.button_index:
				MOUSE_BUTTON_LEFT:
					if hold.is_empty() and not hand_box.visible and _visitor_under(e.position): _open_quests()
					else: _click()
				MOUSE_BUTTON_RIGHT:
					put_back()
					_pick(NONE)
					_close_hand()
				MOUSE_BUTTON_WHEEL_UP: _wheel(1, e.position)
				MOUSE_BUTTON_WHEEL_DOWN: _wheel(-1, e.position)
	elif e is InputEventKey and e.pressed and not e.echo:
		if e.keycode == KEY_R and not hold.is_empty():
			turn(1)
		elif e.keycode == KEY_Z and (e.ctrl_pressed or e.is_command_or_control_pressed()):      # Mac: Cmd+Z
			undo()
		elif e.keycode == KEY_ESCAPE:      # sırayla: eldeki, fiyat, raf, çıkış
			if hand_box.visible: _close_hand()
			elif not hold.is_empty(): put_back()
			elif picked != NONE: _pick(NONE)
			elif shelf_open: finish()
			else: leave()


func _wheel(d: int, at: Vector2):
	if hold.is_empty():
		view.zoom_at(at, 1.15 if d > 0 else 1.0 / 1.15)
	else:
		turn(d)


func _point(c: Vector2i, mouse := Vector2.INF):
	wall = view.wall_under(mouse) if mouse != Vector2.INF else []
	if not hold.is_empty() and hold["id"] in Rules.WALL:
		_point_wall(c, mouse)
		return
	var was := corner
	if mouse != Vector2.INF and c != NONE and (hold.is_empty() or rules.is_open(c)):
		corner = view.corner_under(mouse, c)
		near_corner = view.near_slot(mouse, c, corner)
	if not hold.is_empty():
		if rules.is_open(c) and (c != hover or corner != was):
			hover = c
			_show_hold()
		return
	hover = c
	ring.visible = false
	var g := _under()
	if g != null or c in view.plots() or c == Rules.entrance(rules.cells) or _stair_to(c) != view.level:
		_ring_at(g.cell if g != null else c, UIStyle.CREAM)


# Elde duvar süsü: fare duvardaysa o yarı, yerdeyse hücrenin fareye yakın duvarı
func _point_wall(c: Vector2i, mouse: Vector2):
	var to := [c, wall_slot]
	if not wall.is_empty():
		to = wall
	elif rules.is_open(c):
		var left: bool = mouse.x < view.cam.unproject_position(Shell.at(c)).x
		to[1] = "w0" if left else "w1"
		if not rules.has_wall(c, to[1]) and rules.has_wall(c, "w1" if left else "w0"):
			to[1] = "w1" if left else "w0"
	if rules.is_open(to[0]) and (to[0] != hover or to[1] != wall_slot):
		hover = to[0]
		wall_slot = to[1]
		_show_hold()


# Tıklanınca ele gelecek eşya: önce duvardaki, sonra köşedeki süs, sonra masa. Halı yalnız raf açıkken, yanlışlıkla kalkmasın.
func _under() -> View.Group:
	if not wall.is_empty():
		var w := view.group_at(wall[0], wall[1])
		if w != null and absf(wall[2].x) <= HANG[w.id][0] and wall[2].y >= HANG[w.id][1] and wall[2].y <= HANG[w.id][2]:
			return w
	var g := view.group_at(hover, corner) if near_corner else null
	if g == null and near_corner:      # avize direğinden tutulur, masayı örtmesin
		g = view.group_at(hover, "top")
		if g != null and corner != "s%d" % g.turn:
			g = null
	if g == null:
		g = view.group_at(hover)
		if g != null and g.no == Rules.HEARTH_NO and not shelf_open:
			g = null
	if g == null and shelf_open:
		g = view.group_at(hover, "rug")
	return g


func _click():
	if vat_no > 0 and (_under() == null or _under().id != Rules.VAT):
		_pick_vat(vat_no)
		return
	if hand_box.visible:
		_close_hand()
	elif not hold.is_empty():
		drop()
	elif _under() != null:
		var g := _under()
		if g.id == "zar_masasi" and not shelf_open and rules.hand_open():
			_open_hand()
			return
		if g.id == Rules.VAT and not shelf_open:
			_pick_vat(g.no)
			return
		_take(g.id, g.no, g.turn, g.cell, g.slot)
	elif hover in view.plots():
		_pick(NONE if picked == hover else hover)
	elif picked == NONE and _stair_to(hover) != view.level:
		climb(_stair_to(hover))
	elif hover == Rules.entrance(rules.cells) and picked == NONE:
		leave()
	else:
		_pick(NONE)


# Haftanın eli için zar yüzü; 0 = henüz atılmadı
class Die extends Control:
	const AT := {1: [4], 2: [2, 6], 3: [2, 4, 6], 4: [0, 2, 6, 8], 5: [0, 2, 4, 6, 8], 6: [0, 2, 3, 5, 6, 8]}
	var face := 0
	var tilt := 0.0
	var wait := 0.0
	var rng := RandomNumberGenerator.new()      # yalnız görüntü: gerçek zar interior.gd'de atılır
	var body := StyleBoxFlat.new()

	func _init():
		custom_minimum_size = Vector2(64, 64)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		body.bg_color = Color("fdecc5")
		body.border_color = Color("65412b")
		body.set_border_width_all(3)
		body.border_width_bottom = 7
		body.set_corner_radius_all(10)

	func show_face(n: int):
		face = n
		tilt = 0.0
		queue_redraw()

	func spin(dt: float):
		wait -= dt
		if wait <= 0.0:
			wait = 0.07
			face = rng.randi_range(1, 6)
			tilt = rng.randf_range(-0.3, 0.3)
			queue_redraw()

	func _draw():
		draw_set_transform(size / 2.0, tilt, Vector2.ONE * custom_minimum_size.x / 64.0)
		draw_style_box(body, Rect2(-28, -28, 56, 58))
		for k in AT.get(face, []):
			draw_circle(Vector2(k % 3 - 1, k / 3 - 1) * 15.0 + Vector2(0, -1), 5.0, Color("4d3221"), true, -1.0, true)


# Eşyanın kendi modelinden resim; bir kez çizilir
class Picture extends TextureRect:
	func _init(model: String, px: float, wide := 1.4, mid := 0.17):
		custom_minimum_size = Vector2(px, px)
		expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		if DisplayServer.get_name() == "headless":
			return
		var port := SubViewport.new()
		port.size = Vector2i.ONE * roundi(px * 2.0)
		port.own_world_3d = true
		port.transparent_bg = true
		port.msaa_3d = Viewport.MSAA_4X
		port.render_target_update_mode = SubViewport.UPDATE_ONCE
		add_child(port)
		var body: Node3D = load("res://Assets/Models/%s.glb" % model).instantiate()
		body.rotation.y = 0.4
		port.add_child(body)
		var sun := DirectionalLight3D.new()
		sun.rotation = Vector3(-0.9, 0.6, 0.0)
		sun.light_energy = 0.8
		port.add_child(sun)
		var cam := Camera3D.new()
		cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		cam.size = wide
		cam.rotation.x = -0.6
		cam.position = Vector3(0, mid, 0) + Basis(Vector3.RIGHT, -0.6).z * 4.0
		var env := Environment.new()
		env.background_mode = Environment.BG_COLOR
		env.background_color = Color(0, 0, 0, 0)
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = Color(0.8, 0.78, 0.86)
		env.ambient_light_energy = 0.75
		cam.environment = env
		port.add_child(cam)
		texture = port.get_texture()
