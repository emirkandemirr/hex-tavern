extends VBoxContainer
# Masaların siparişleri: hedefin altında, vakti en az kalan SHOWN tanesi. Fişe basınca servis edilir. Üstte itibar plakası.

const UIStyle = preload("res://Scripts/UI/ui_style.gd")

var rep_label: Label
var rep_next: Label
var list: VBoxContainer
const SHOWN := 5
var menu_btn: Button
var last_tables := -1
var doors: HBoxContainer     # kapıdakilerin düğmeleri yan yana: tüccar, mevsim olayı
var village_btn: Button      # köy işleri başlayınca görünür
var inside := false      # içeride siparişler masaların üstünde görünür (interior_ui.gd), burada yalnız özeti kalır
var more: Label         # kaç masa daha bekliyor ya da neden kimse istemiyor
var rows: Array = []   # {order, box, bar, time, btn}
var acc := 0.0
var last_rep := -1
var fresh = null       # kartı henüz belirmemiş yeni sipariş

func _ready():
	position = Vector2(24, 300)
	custom_minimum_size = Vector2(376, 0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 8)
	var plate = PanelContainer.new()
	UIStyle.panel(plate, "plank")
	plate.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var head = HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	plate.add_child(head)
	rep_label = UIStyle.text("", 20, false, true)
	head.add_child(rep_label)
	rep_next = UIStyle.text("", 18)
	head.add_child(rep_next)
	menu_btn = Button.new()
	menu_btn.text = "Menü"
	UIStyle.button(menu_btn, 19, "btn_main", Vector4(14, 4, 14, 6))
	head.add_child(menu_btn)
	village_btn = Button.new()
	village_btn.text = "Köy"
	village_btn.visible = false
	UIStyle.button(village_btn, 19, "btn_main", Vector4(14, 4, 14, 6))
	head.add_child(village_btn)
	GameManager.founded.connect(func():
		update_rep()
		name_village())
	add_child(plate)
	list = VBoxContainer.new()
	list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	list.add_theme_constant_override("separation", 8)
	add_child(list)
	GameManager.orders_changed.connect(rebuild)
	GameManager.resource_changed.connect(func(_t, _a): refresh_buttons())
	if GameManager.has_signal("order_event"):
		GameManager.connect("order_event", _on_order_event)
	rebuild()

func set_inside(on: bool):
	if inside != on:
		inside = on
		rebuild()

func rebuild():
	for c in list.get_children():
		c.hide()      # silinene kadar yer tutmasın
		c.queue_free()
	rows.clear()
	var open = GameManager.orders.duplicate()
	open.sort_custom(func(a, b): return a["left"] < b["left"])
	var shown = 0 if inside else SHOWN
	for o in open.slice(0, shown):
		list.add_child(make_slip(o))
	if open.size() > shown or open.is_empty():
		var slip = PanelContainer.new()
		UIStyle.panel(slip, "slip")
		slip.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		more = UIStyle.text("", 19, true)
		slip.add_child(more)
		list.add_child(slip)
	else:
		more = null
	refresh_buttons()
	refresh_times()
	update_rep()
	show_fresh()
	reset_size.call_deferred()

# Fiş: yemek ve porsiyon, kalan süre çubuğu, kazanç. Bütün fişe tıklanır.
func make_slip(o: Dictionary) -> Control:
	var b = Button.new()
	UIStyle.button(b, 20, "card")
	b.custom_minimum_size = Vector2(400 if o.has("vip") else 330, 58)
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS      # liste sık yenilenir: bırakmayı beklerse tıklama kaybolur
	b.pressed.connect(_deliver.bind(o))
	var row = HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 8)
	b.add_child(row)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 10)
	row.add_child(UIStyle.icon(o["item"], 36))
	var qty = UIStyle.text(("Nazmi " if o.has("vip") else "") + str(o["qty"]), 20, true, true)
	qty.custom_minimum_size.x = 24
	row.add_child(qty)
	var bar = ProgressBar.new()
	UIStyle.progress(bar)
	bar.max_value = o.get("total", maxf(GameManager.ORDER_TIME, o["left"]))
	bar.value = o["left"]
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(bar)
	var time = UIStyle.text("", 18, true)
	time.custom_minimum_size.x = 62
	time.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(time)
	row.add_child(UIStyle.icon("gold", 26))
	var gold = UIStyle.text(str(o["reward"]), 20, true, true)
	gold.custom_minimum_size.x = 38
	row.add_child(gold)
	rows.append({"order": o, "box": b, "bar": bar, "time": time, "btn": b})
	return b

func update_rep():
	var rep = GameManager.reputation
	rep_label.text = "İtibar %d" % rep
	rep_next.text = "haftada ~%d masa" % roundi(GameManager.crowd())

# "new": kart belirir, "failed": kaçan sipariş bildirilir
func _on_order_event(kind: String, order: Dictionary):
	if kind == "new":
		UIStyle.sfx(self, "chime", -14.0)
		fresh = order
		show_fresh()
	elif kind == "failed":
		UIStyle.sfx(self, "error", -12.0)
		var text = "Bir masa beklemekten kalktı: %d %s." % [order["qty"], GameManager.dish_lower(order["item"])]
		if int(order.get("rep_lost", 0)) > 0:
			text += " İtibar -1"
		UIStyle.notify(self, text, "hata")

# Sinyal, liste yenilenmeden önce de sonra da gelebilir: kart hangisinde hazırsa o zaman belirir
func show_fresh():
	if fresh == null:
		return
	for r in rows:
		if is_same(r["order"], fresh):
			fresh = null
			r["box"].modulate.a = 0.0
			r["box"].create_tween().tween_property(r["box"], "modulate:a", 1.0, 0.3)
			return

func refresh_times():
	for r in rows:
		var left = r["order"]["left"]
		r["bar"].value = left
		r["time"].text = "geliyor" if r["order"].has("serve") else "%d sn" % maxi(0, ceili(left))
		var hurry = left <= 20.0
		if r.get("hurry", false) != hurry:
			r["hurry"] = hurry
			r["time"].add_theme_color_override("font_color", UIStyle.RED if hurry else UIStyle.INK)

func refresh_buttons():
	for r in rows:
		var o = r["order"]
		var ok = GameManager.can_fulfill(GameManager.orders.find(o))
		UIStyle.set_kind(r["btn"], "card", not ok)
		r["btn"].tooltip_text = "%d %s: servis et" % [o["qty"], GameManager.dish_lower(o["item"])] if ok else GameManager.missing_text(GameManager.order_needs(o))
	if more != null:
		var rest = GameManager.orders.size() - rows.size()
		more.text = why_empty() if rest == 0 else "%d masa %sbekliyor" % [rest, "" if rows.is_empty() else "daha "]

func why_empty() -> String:
	if GameManager.menu.all(func(id): return GameManager.portions(id) < GameManager.ORDER_QTY[0]):
		return "Mutfak boş, müşteri dönüyor"
	return "Yeni müşteri yolda"

func _process(delta):
	acc += delta
	if acc < 0.25:
		return
	acc = 0.0
	refresh_times()
	if more != null:
		refresh_buttons()
	var show_village: bool = GameManager.village_open() and not inside
	name_village()
	if village_btn.visible != show_village:
		village_btn.visible = show_village
		if show_village and GameManager.stage == 0:
			get_tree().call_group("tips", "tip", "koy")
	var tables := roundi(GameManager.crowd())      # mevsim de değiştirir
	if last_rep != GameManager.reputation or last_tables != tables:
		last_rep = GameManager.reputation
		last_tables = tables
		update_rep()

func _deliver(o: Dictionary):
	var main = get_tree().current_scene
	if GameManager.fulfill_order(GameManager.orders.find(o)):
		UIStyle.sfx(self, "chime")
		main.save_now.call_deferred()
	elif o in GameManager.orders:
		main.error(GameManager.missing_text(GameManager.order_needs(o)))

func name_village():
	village_btn.text = GameManager.STAGE_NAMES[maxi(1, GameManager.stage)]


func add_door(b: Button):
	if doors == null:
		doors = HBoxContainer.new()
		doors.mouse_filter = Control.MOUSE_FILTER_IGNORE
		doors.add_theme_constant_override("separation", 6)
		add_child(doors)
		move_child(doors, 1)
	doors.add_child(b)
	b.visibility_changed.connect(_fit_doors)
	_fit_doors()


func _fit_doors():      # boş satır yer kaplamasın
	doors.visible = doors.get_children().any(func(b): return b.visible)
