extends PanelContainer
# Tüccar: haftada bir uğrar, fazla odunu, buğdayı ve taşı alır. Kural GameManager'da (TRADER, trader_*). Kart açıkken zaman durur (main.read_time).

const UIStyle = preload("res://Scripts/UI/ui_style.gd")
const STEP := 25

var main: Node
var btn: Button              # sipariş panelinin üstünde, yalnız tüccar kapıdayken
var rows := {}               # mal -> {left, btn, all}
var stale := true


func setup(p_main: Node):
	main = p_main


func _ready():
	process_mode = PROCESS_MODE_ALWAYS
	visibility_changed.connect(func(): main.read_time(self, toggle))
	UIStyle.panel(self, "sign")
	visible = false
	z_index = 15
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	add_child(v)
	var head := HBoxContainer.new()
	v.add_child(head)
	var title := UIStyle.text("Tüccar", 30, false, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var close := Button.new()
	close.text = "Kapat"
	UIStyle.button(close, 19, "btn")
	close.pressed.connect(toggle)
	head.add_child(close)
	v.add_child(UIStyle.text("Fazla malını altına çevirir. İstemezsen satma.", 20))
	for id in GameManager.trader_prices():
		v.add_child(_row(id))
	v.add_child(UIStyle.text("Her gelişinde her maldan en çok %d alır." % GameManager.TRADER_LIMIT if GameManager.inns.now == "liman" else "En iyi haftanda topladığının %%%d'unu alır, en az %d." % [roundi(GameManager.TRADER_SHARE * 100), GameManager.TRADER_LIMIT], 19))
	btn = Button.new()
	btn.text = "Tüccar kapıda: mal sat"
	UIStyle.button(btn, 19, "btn_main")
	btn.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	btn.pressed.connect(toggle)
	btn.visible = false
	main.orders_panel.add_door(btn)
	GameManager.resource_changed.connect(func(_t, _a): stale = true)


func _row(id: String) -> Control:
	var slip := PanelContainer.new()
	UIStyle.panel(slip, "slip")
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	slip.add_child(row)
	row.add_child(UIStyle.icon(id, 48))
	var mid := VBoxContainer.new()
	mid.custom_minimum_size.x = 230
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid.add_theme_constant_override("separation", 0)
	row.add_child(mid)
	mid.add_child(UIStyle.text("%s, tanesi %d altın" % [GameManager.ORDER_NAMES[id], GameManager.trader_prices()[id]], 20, true, true))
	var left := UIStyle.text("", 18, true)
	mid.add_child(left)
	var out := {"left": left}
	for k in ["one", "all"]:
		var b := Button.new()
		UIStyle.button(b, 19, "btn" if k == "one" else "btn_main")
		b.custom_minimum_size = Vector2(120, 50)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.pressed.connect(_sell.bind(id, k == "all"))
		row.add_child(b)
		out[k] = b
	rows[id] = out
	return slip


func toggle():
	visible = not visible and GameManager.trader_here()
	if visible and main.event_panel.visible: main.event_panel.toggle()
	stale = true
	UIStyle.sfx(self, "collect", -10.0)


func _sell(id: String, all: bool):
	var gold := GameManager.trader_sell(id, GameManager.trader_room(id) if all else STEP)
	if gold > 0:
		main.save_now.call_deferred()
	else:
		main.error("Satacak mal kalmadı.")


func _process(_dt: float):
	var here := GameManager.trader_here()
	btn.visible = here
	if not here:
		visible = false
	if not visible:
		return
	if stale:
		stale = false
		for id in rows:
			var n := GameManager.trader_room(id)
			rows[id]["left"].text = "%d tane daha alır" % GameManager.trader_left(id) if n > 0 else ("şimdilik doldu" if GameManager.trader_left(id) == 0 else "elde fazla yok")
			for k in ["one", "all"]:
				var m := mini(n, STEP) if k == "one" else n
				rows[id][k].text = "%d sat" % (m if m > 0 else STEP)
				rows[id][k].visible = k == "one" or n > STEP
				UIStyle.set_kind(rows[id][k], "btn" if k == "one" else "btn_main", n == 0)
		reset_size()
	position = ((get_viewport().get_visible_rect().size - size) / 2.0).round()


func _unhandled_key_input(event: InputEvent):
	if visible and event.is_action_pressed("ui_cancel"):
		toggle()
		get_viewport().set_input_as_handled()
