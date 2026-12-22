extends PanelContainer
# Müşteri siparişleri paneli: sol üst, hedef panelinin altında. Kart = ürün x adet, ödül, kalan süre, Teslim butonu.

const UIStyle = preload("res://Scripts/UI/ui_style.gd")
const FXLib = preload("res://Scripts/FX/fx.gd")

var rep_label: Label
var list: VBoxContainer
var rows: Array = []   # {box, label, bar, btn}
var acc := 0.0
var last_rep := -1
var last_done := -1

func _ready():
	position = Vector2(24, 262)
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
	rebuild()

func rebuild():
	for c in list.get_children():
		c.queue_free()
	rows.clear()
	for i in GameManager.orders.size():
		var o = GameManager.orders[i]
		var box = VBoxContainer.new()
		var top = HBoxContainer.new()
		var l = Label.new()
		UIStyle.label(l, 18)
		l.text = "%s x%d  →  %d altın" % [GameManager.ORDER_NAMES[o["item"]], o["qty"], o["reward"]]
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top.add_child(l)
		var b = Button.new()
		b.text = "Teslim"
		UIStyle.button(b, 16)
		UIStyle.hover_pop(b)
		b.pressed.connect(_deliver.bind(i))
		top.add_child(b)
		box.add_child(top)
		var bar = ProgressBar.new()
		UIStyle.progress(bar)
		bar.max_value = GameManager.ORDER_TIME
		bar.custom_minimum_size = Vector2(0, 8)
		bar.show_percentage = false
		box.add_child(bar)
		list.add_child(box)
		rows.append({"label": l, "bar": bar, "btn": b})
	if GameManager.orders.is_empty():
		var l = Label.new()
		UIStyle.label(l, 16)
		l.text = "Müşteri bekleniyor…"
		l.modulate = Color(1, 1, 1, 0.6)
		list.add_child(l)
	refresh_buttons()
	update_rep()

func update_rep():
	rep_label.text = "İtibar: %d   (sipariş yuvası: %d)" % [GameManager.reputation, GameManager.order_slots()]

func refresh_buttons():
	for i in rows.size():
		var ok = GameManager.can_fulfill(i)
		rows[i]["btn"].disabled = not ok
		rows[i]["btn"].modulate = Color.WHITE if ok else Color(1, 1, 1, 0.5)

func _process(delta):
	acc += delta
	if acc < 0.25:
		return
	acc = 0.0
	for i in rows.size():
		if i < GameManager.orders.size():
			rows[i]["bar"].value = GameManager.orders[i]["left"]
	if last_rep != GameManager.reputation:
		last_rep = GameManager.reputation
		update_rep()

func _deliver(i: int):
	var main = get_tree().current_scene
	if GameManager.fulfill_order(i):
		if main.has_method("play_sfx"):
			main.play_sfx("chime")
		main.save_now.call_deferred()
	elif main.has_method("play_sfx"):
		main.play_sfx("error")
