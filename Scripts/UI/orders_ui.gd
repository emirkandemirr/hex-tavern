extends VBoxContainer
# Müşteri siparişleri: hedefin altında, her sipariş ayrı fiş. Üstte itibar plakası.

const UIStyle = preload("res://Scripts/UI/ui_style.gd")

var rep_label: Label
var rep_next: Label
var list: VBoxContainer
var rows: Array = []   # {order, box, have, bar, time, btn}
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

func rebuild():
	for c in list.get_children():
		c.hide()      # silinene kadar yer tutmasın
		c.queue_free()
	rows.clear()
	for i in GameManager.orders.size():
		list.add_child(make_slip(i))
	if GameManager.orders.is_empty():
		var slip = PanelContainer.new()
		UIStyle.panel(slip, "slip")
		slip.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		slip.add_child(UIStyle.text("Yeni müşteri yolda", 20, true))
		list.add_child(slip)
	refresh_buttons()
	refresh_times()
	update_rep()
	show_fresh()
	reset_size.call_deferred()

# Fiş: mal ikonu ve 0/2, altın ikonu ve ödül, Teslim; altında kalan süre
func make_slip(i: int) -> Control:
	var o = GameManager.orders[i]
	var slip = PanelContainer.new()
	UIStyle.panel(slip, "slip")
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	slip.add_child(row)
	var left = VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 2)
	row.add_child(left)
	var top = HBoxContainer.new()
	top.add_theme_constant_override("separation", 6)
	left.add_child(top)
	var goods = UIStyle.icon(o["item"], 38)
	goods.tooltip_text = GameManager.ORDER_NAMES[o["item"]]
	goods.mouse_filter = Control.MOUSE_FILTER_PASS
	top.add_child(goods)
	var have = UIStyle.text("", 20, true, true)
	have.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(have)
	top.add_child(UIStyle.icon("gold", 30))
	var gold = UIStyle.text(str(o["reward"]), 20, true, true)
	gold.custom_minimum_size.x = 38
	top.add_child(gold)
	var low = HBoxContainer.new()
	low.add_theme_constant_override("separation", 8)
	left.add_child(low)
	var bar = ProgressBar.new()
	UIStyle.progress(bar)
	# toplam süre: yeni siparişte "total"; eski kayıtta en az ORDER_TIME
	bar.max_value = o.get("total", maxf(GameManager.ORDER_TIME, o["left"]))
	bar.value = o["left"]
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	low.add_child(bar)
	var time = UIStyle.text("", 18, true)
	time.custom_minimum_size.x = 56
	time.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	low.add_child(time)
	var b = Button.new()
	b.text = "Teslim"
	UIStyle.button(b, 20, "btn_main")
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(_deliver.bind(i))
	row.add_child(b)
	rows.append({"order": o, "box": slip, "have": have, "bar": bar, "time": time, "btn": b})
	return slip

func update_rep():
	var rep = GameManager.reputation
	rep_label.text = "İtibar %d" % rep
	rep_next.visible = rep < 20
	rep_next.text = "10 olunca ikinci müşteri" if rep < 10 else "20 olunca üçüncü müşteri"

# "new": kart belirir, "failed": kaçan sipariş bildirilir
func _on_order_event(kind: String, order: Dictionary):
	if kind == "new":
		UIStyle.sfx(self, "chime", -14.0)
		fresh = order
		show_fresh()
	elif kind == "failed":
		UIStyle.sfx(self, "error", -12.0)
		var text = "Sipariş kaçtı: %s x%d." % [GameManager.ORDER_NAMES[order["item"]], order["qty"]]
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
		r["time"].text = "%d sn" % maxi(0, ceili(left))
		var hurry = left <= 20.0
		if r.get("hurry", false) != hurry:
			r["hurry"] = hurry
			r["time"].add_theme_color_override("font_color", UIStyle.RED if hurry else UIStyle.INK)

func refresh_buttons():
	for i in rows.size():
		var ok = GameManager.can_fulfill(i)
		var o = rows[i]["order"]
		var b: Button = rows[i]["btn"]
		b.disabled = not ok
		UIStyle.set_kind(b, "btn_main" if ok else "btn")      # kırmızı yalnız hazır siparişte
		var text = "%d/%d" % [mini(GameManager.resources[o["item"]], o["qty"]), o["qty"]]
		if rows[i]["have"].text != text:
			rows[i]["have"].text = text

func _process(delta):
	acc += delta
	if acc < 0.25:
		return
	acc = 0.0
	refresh_times()
	if last_rep != GameManager.reputation:
		last_rep = GameManager.reputation
		update_rep()

func _deliver(i: int):
	var main = get_tree().current_scene
	if GameManager.fulfill_order(i):
		UIStyle.sfx(self, "chime")
		main.save_now.call_deferred()
	else:
		UIStyle.sfx(self, "error")
