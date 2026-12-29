extends PanelContainer
# Mevsim olayının kartı: kapıdaki kişi, sözü ve iki seçenek. Kural Scripts/Managers/happenings.gd'de. Kart açıkken zaman durur (main.read_time).

const UIStyle = preload("res://Scripts/UI/ui_style.gd")
const QuestUI = preload("res://Scripts/UI/quest_ui.gd")

var main: Node
var btn: Button              # sipariş panelinin üstünde, yalnız biri kapıdayken
var box: VBoxContainer
var picks := {}              # "a"/"b" -> {btn, state}
var shown := ""              # kartı kurulu mevsim
var acc := 0.0


func setup(p_main: Node):
	main = p_main


func _ready():
	process_mode = PROCESS_MODE_ALWAYS
	visibility_changed.connect(func(): main.read_time(self, toggle))
	UIStyle.panel(self, "sign")
	visible = false
	z_index = 15
	box = VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	add_child(box)
	btn = Button.new()
	UIStyle.button(btn, 19, "btn_main")
	btn.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	btn.pressed.connect(toggle)
	btn.visible = false
	main.orders_panel.add_door(btn)
	GameManager.happenings.told.connect(func(text): main.tips.notify(text, "iyi"))


func _build():
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()
	var h = GameManager.happenings
	var e: Dictionary = h.info()
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 16)
	box.add_child(head)
	head.add_child(QuestUI.Portrait.new(e["model"], 104))
	var mid := VBoxContainer.new()
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(mid)
	mid.add_child(UIStyle.text(e["name"], 30, false, true))
	var quote := UIStyle.text("“%s”" % e["quote"], 20)
	quote.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	quote.custom_minimum_size.x = 430
	mid.add_child(quote)
	var close := Button.new()
	close.text = "Kapat"
	UIStyle.button(close, 19, "btn")
	close.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	close.pressed.connect(toggle)
	head.add_child(close)
	for k in ["a", "b"]:
		box.add_child(_choice(k, e[k]))
	box.add_child(UIStyle.text("Birini seçebilirsin. İstemezsen kapat, ceza yok. Bu kart açıkken zaman durur.", 18))


func _choice(k: String, title: String) -> Control:
	var h = GameManager.happenings
	var slip := PanelContainer.new()
	UIStyle.panel(slip, "slip")
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	slip.add_child(row)
	var mid := VBoxContainer.new()
	mid.custom_minimum_size.x = 440
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid.add_theme_constant_override("separation", 0)
	row.add_child(mid)
	mid.add_child(UIStyle.text(title, 22, true, true))
	var gain := UIStyle.text(h.words(k) + (" Hatırla hafta sonundaki kartları değiştirirsin." if "hatır" in h.words(k) else ""), 19, true)
	gain.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	gain.custom_minimum_size.x = 440
	mid.add_child(gain)
	var pay: Dictionary = h.cost(k)
	var state := UIStyle.text("", 18, true, true)
	mid.add_child(state)
	var b := Button.new()
	b.text = "Seç" if pay.is_empty() else ", ".join(pay.keys().map(func(r): return "%d %s" % [pay[r], GameManager.RES_TR[r]])) + " ver"
	UIStyle.button(b, 19, "btn_main")
	b.custom_minimum_size = Vector2(170, 52)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(_pick.bind(k))
	row.add_child(b)
	picks[k] = {"btn": b, "state": state}
	return slip


func toggle():
	visible = not visible and GameManager.happenings.here()
	if visible:
		for b in [main.menu_board, main.village_board, main.trader_panel, main.army_board]:
			if b.visible: b.toggle()
		_build()
		_refresh()
	UIStyle.sfx(self, "collect", -10.0)


func _pick(k: String):
	var h = GameManager.happenings
	var no: String = h.why(k)
	if no != "":
		main.error(no)
		return
	var gain: String = h.words(k)
	h.choose(k)
	visible = false
	main.tips.notify(gain, "iyi")
	main.play_sfx("chime", -8.0)
	main.save_now.call_deferred()


func _refresh():
	for k in picks:
		var no: String = GameManager.happenings.why(k)
		picks[k]["state"].text = no
		picks[k]["state"].visible = no != ""
		UIStyle.set_kind(picks[k]["btn"], "btn_main", no != "")
	reset_size()


func _process(dt: float):
	var h = GameManager.happenings
	var here: bool = h.here()
	if here:
		btn.text = h.info()["who"] + " kapıda"
	if here != btn.visible:
		btn.visible = here
		if here:
			if GameManager.week_time < h.ARRIVE + 2.0:
				main.tips.notify("%s: %s kapıda seni bekliyor." % [h.info()["name"], h.info()["who"].to_lower()])
	if not here:
		visible = false
	if not visible:
		return
	acc += dt
	if acc >= 0.25:
		acc = 0.0
		_refresh()
	position = ((get_viewport().get_visible_rect().size - size) / 2.0).round()


func _unhandled_key_input(event: InputEvent):
	if visible and event.is_action_pressed("ui_cancel"):
		toggle()
		get_viewport().set_input_as_handled()
