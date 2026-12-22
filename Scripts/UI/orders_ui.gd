extends PanelContainer
# Müşteri siparişleri paneli: sol üst, hedef panelinin altında. Kart = ürün x adet, ödül, kalan süre, Teslim butonu.

const UIStyle = preload("res://Scripts/UI/ui_style.gd")
const FXLib = preload("res://Scripts/FX/fx.gd")

var rep_label: Label
var list: VBoxContainer
var rows: Array = []   # {order, box, label, bar, time, btn}
var acc := 0.0
var last_rep := -1
var fresh = null       # kartı henüz belirmemiş yeni sipariş

func _ready():
	position = Vector2(24, 300)
	custom_minimum_size = Vector2(380, 0)
	UIStyle.panel(self)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	add_child(v)
	rep_label = Label.new()
	UIStyle.label(rep_label, 20)
	rep_label.add_theme_color_override("font_color", UIStyle.GOLD_LIGHT)
	v.add_child(rep_label)
	list = VBoxContainer.new()
	list.add_theme_constant_override("separation", 6)
	v.add_child(list)
	GameManager.orders_changed.connect(rebuild)
	GameManager.resource_changed.connect(func(_t, _a): refresh_buttons())
	if GameManager.has_signal("order_event"):
		GameManager.connect("order_event", _on_order_event)
	rebuild()

func rebuild():
	for c in list.get_children():
		c.hide()      # silinene kadar panelde yer tutmasın
		c.queue_free()
	rows.clear()
	for i in GameManager.orders.size():
		var o = GameManager.orders[i]
		var box = VBoxContainer.new()
		var top = HBoxContainer.new()
		top.add_theme_constant_override("separation", 10)
		var l = Label.new()
		UIStyle.label(l, 20)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top.add_child(l)
		var b = Button.new()
		b.text = "Teslim"
		UIStyle.button(b, 18)
		UIStyle.hover_pop(b)
		b.pressed.connect(_deliver.bind(i))
		top.add_child(b)
		box.add_child(top)
		var bar = ProgressBar.new()
		UIStyle.progress(bar)
		# toplam süre: yeni siparişte "total"; eski kayıtta en az ORDER_TIME
		bar.max_value = o.get("total", maxf(GameManager.ORDER_TIME, o["left"]))
		bar.value = o["left"]
		bar.custom_minimum_size = Vector2(0, 8)
		bar.show_percentage = false
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var time = Label.new()
		UIStyle.label(time, 18)
		time.custom_minimum_size = Vector2(62, 0)
		time.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		var low = HBoxContainer.new()
		low.add_theme_constant_override("separation", 8)
		low.add_child(bar)
		low.add_child(time)
		box.add_child(low)
		list.add_child(box)
		rows.append({"order": o, "box": box, "label": l, "bar": bar, "time": time, "btn": b})
	if GameManager.orders.is_empty():
		var l = Label.new()
		UIStyle.label(l, 20)
		l.text = "Yeni müşteri yolda…"
		list.add_child(l)
	refresh_buttons()
	refresh_times()
	update_rep()
	show_fresh()
	reset_size.call_deferred()      # kart azalınca panel küçülsün

func update_rep():
	var rep = GameManager.reputation
	var next = ""
	if rep < 10:
		next = "   •   10 olunca ikinci müşteri"
	elif rep < 20:
		next = "   •   20 olunca üçüncü müşteri"
	rep_label.text = "İtibar %d%s" % [rep, next]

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
		r["time"].add_theme_color_override("font_color", UIStyle.GOLD_LIGHT if left <= 20.0 else UIStyle.CREAM)

func refresh_buttons():
	for i in rows.size():
		var ok = GameManager.can_fulfill(i)
		var o = rows[i]["order"]
		rows[i]["btn"].disabled = not ok
		var text = "%s %d/%d  →  %d altın" % [GameManager.ORDER_NAMES[o["item"]], GameManager.resources[o["item"]], o["qty"], o["reward"]]
		if rows[i]["label"].text != text:
			rows[i]["label"].text = text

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
