extends PanelContainer
# Zar tablosu: kule hangi sayıyı ne sık atar, jetonlar nerede duruyor, haftada ne getiriyor. Kuleye tıklayınca açılır; oyun durmaz.

const UIStyle = preload("res://Scripts/UI/ui_style.gd")
const Art = preload("res://Scripts/UI/feast_art.gd")
const STEP := 17.0             # bir yolun (iki zarın bir gelişi) çubuktaki boyu

var main: Node
var cols := {}                 # sayı -> {bar, icons}
var note: Label


func setup(p_main: Node):
	main = p_main


func _ready():
	UIStyle.panel(self, "sign")
	visible = false
	z_index = 15
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	add_child(v)
	var head := HBoxContainer.new()
	v.add_child(head)
	var title := UIStyle.text("Zar kulesi", 30, false, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var close := Button.new()
	close.text = "Kapat"
	UIStyle.button(close, 19, "btn")
	close.pressed.connect(toggle)
	head.add_child(close)
	v.add_child(_para("Kule durmadan iki zar atar, toplamını söyler. Jetonun sayısı gelirse altındaki kaynaktan mal kazanırsın. Çubuk uzunsa o sayı sık gelir.", false))
	var paper := PanelContainer.new()
	UIStyle.panel(paper, "slip")
	v.add_child(paper)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 6)
	paper.add_child(row)
	for n in range(2, 13):
		row.add_child(_column(n))
	var slip := PanelContainer.new()
	UIStyle.panel(slip, "slip")
	v.add_child(slip)
	note = _para("", true)
	slip.add_child(note)
	GameManager.zar_atildi.connect(_on_roll)


func _para(t: String, paper: bool) -> Label:
	var l := UIStyle.text(t, 20, paper)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 640
	return l


static func ways(n: int) -> int:      # 36 atıştan kaçı
	return 6 - absi(7 - n)


func _column(n: int) -> Control:
	var v := VBoxContainer.new()
	v.custom_minimum_size.x = 52
	v.alignment = BoxContainer.ALIGNMENT_END
	v.add_theme_constant_override("separation", 3)
	var bar := ColorRect.new()
	bar.custom_minimum_size = Vector2(34, ways(n) * STEP)
	bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(bar)
	v.add_child(Art.Token.new(n, 46))
	var icons := HBoxContainer.new()      # bu sayıdaki jetonların durduğu kaynaklar
	icons.alignment = BoxContainer.ALIGNMENT_CENTER
	icons.add_theme_constant_override("separation", 0)
	icons.custom_minimum_size.y = 26
	v.add_child(icons)
	var b := Button.new()          # onarılan kuleye haftada bir sayı söyletilir
	b.text = "Seç"
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font", preload("res://Assets/Fonts/baslik.tres"))
	b.add_theme_font_size_override("font_size", 21)
	for state in ["font_color", "font_pressed_color"]: b.add_theme_color_override(state, UIStyle.RED)
	b.add_theme_color_override("font_hover_color", UIStyle.INK)
	b.visible = false
	b.pressed.connect(func():
		if GameManager.stories.call_number(n):
			UIStyle.sfx(self, "dice", -8.0)
			refresh()
			main.save_now.call_deferred())
	v.add_child(b)
	cols[n] = {"bar": bar, "icons": icons, "call": b}
	return v


func toggle():
	visible = not visible
	if visible:
		for b in [main.menu_board, main.village_board, main.trader_panel, main.army_board, main.event_panel]:
			if b.visible: b.toggle()
		refresh()
	UIStyle.sfx(self, "collect", -10.0)


func _on_roll(_n: int):
	if visible:
		refresh()


# Haftada beklenen getiri: jeton başına, mala göre
func weekly() -> Dictionary:
	var sum := {}
	var gain: float = GameManager.TOKEN_BONUS * GameManager.perk_mult("token")
	for r in get_tree().get_nodes_in_group("resources"):
		var t = main.token_of(r)
		if t != null:
			sum[r.resource_type] = sum.get(r.resource_type, 0.0) + ways(t.number) / 36.0 * gain * GameManager.WEEK_LENGTH / main.roll_time()
	return sum


func refresh():
	var at := {}
	for r in get_tree().get_nodes_in_group("resources"):
		var t = main.token_of(r)
		if t != null:
			at[t.number] = at.get(t.number, []) + [r.resource_type]
	for n in cols:
		var c: Dictionary = cols[n]
		c["bar"].color = UIStyle.RED if n == GameManager.last_roll else (UIStyle.GREEN if at.has(n) else Color("c2b597"))
		for i in c["icons"].get_children():
			c["icons"].remove_child(i)
			i.queue_free()
		c["call"].visible = GameManager.stories.can_call()
		var kinds: Array = at.get(n, [])
		for k in kinds.slice(0, 2):
			c["icons"].add_child(UIStyle.icon(k, 24))
		if kinds.size() > 2:
			c["icons"].add_child(UIStyle.text("+%d" % (kinds.size() - 2), 16, true))
	var w := weekly()
	var last := "Son atış: %d (kızıl çubuk). " % GameManager.last_roll if GameManager.last_roll > 0 else ""
	if w.is_empty():
		note.text = last + "Henüz jetonun yok. Yapı menüsünden al, bir ağaca, tarlaya ya da taş ocağına koy. En iyi sayılar 6 ve 8."
	else:
		note.text = last + "Jetonların haftada yaklaşık %s getirir. Bu hafta gelen: %d. Yeşil çubuklar senin sayıların; sık gelen sayıyı en çok lazım olan mala taşı (sağ tık: geri al)." % [
			", ".join(w.keys().map(func(k): return "%d %s" % [roundi(w[k]), GameManager.RES_TR[k]])), GameManager.week_stats["tokens"]]


	var st = GameManager.stories
	if st.can_call():
		note.text += " Bu hafta kuleye bir sayı söyletebilirsin: sonraki %d atış o sayı gelir." % st.CALLS
	elif st.called.get("left", 0) > 0:
		note.text += " Kule sözünü dinliyor: %d atış daha %d." % [st.called["left"], st.called["n"]]


func _process(_delta):
	if not visible:
		return
	if get_tree().paused or main.inside:
		visible = false
		return
	reset_size()
	position = ((get_viewport_rect().size - size) / 2.0).round()


func _unhandled_key_input(event: InputEvent):
	if visible and event.is_action_pressed("ui_cancel"):
		toggle()
		get_viewport().set_input_as_handled()
