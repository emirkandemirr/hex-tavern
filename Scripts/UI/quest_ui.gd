extends Node
# Misafir görevleri: kapıdaki işaret, üç teklifli kart, takip fişi; hafta sonu ekranı için sonuç satırı ve
# "Yeniden çek". Kuralı bilmez: veriyi sözlük alır, seçimi sinyalle bildirir. Alanlar: studio/tasarim/gorev_arayuz_sozlesmesi.md

signal accepted(index: int, choice: int)   # choice: seçilen sayı, seçim yoksa 0
signal card_opened
signal card_closed

const UIStyle = preload("res://Scripts/UI/ui_style.gd")
const Art = preload("res://Scripts/UI/feast_art.gd")
const FAVOR_MAX := 3
const DAYS := 7
const MARK_UP := 25.0          # karakter düğümünden işaretin altına, dünya pikseli
const MARK := Vector2(58, 56)

var main: Node
var state := {}
var guests: Array = []         # kapıdaki üç düğüm, offers ile aynı sırada
var marks: Control
var card: CenterContainer
var card_time: Label
var tracker: PanelContainer
var t_title: Label
var t_time: Label
var t_icon: Control
var t_count: Label
var t_bar: ProgressBar
var t_throw: Button            # Zarın Sözü: iki zarı at
var door: Button               # soldaki "Misafirler bekliyor"
var built := ""                # kartın kurulduğu teklifler


func setup(p_main: Node):
	main = p_main


func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 101
	var layer: CanvasLayer = main.get_node("CanvasLayer")
	marks = Control.new()
	marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	marks.set_meta("floating", true)
	marks.z_index = -1      # konuşma balonunun altında
	layer.add_child(marks)
	layer.move_child(marks, 0)      # paneller üstte kalsın
	card = CenterContainer.new()
	card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.visible = false
	card.process_mode = Node.PROCESS_MODE_ALWAYS
	card.z_index = 15      # karartmanın üstünde
	card.visibility_changed.connect(func(): if main.has_method("read_time"): main.read_time(card, close))
	layer.add_child(card)
	_build_tracker()


func _exit_tree():
	if is_instance_valid(tracker) and tracker.get_parent() == null:
		tracker.queue_free()


# ---------- dışarıdan çağrılan ----------
# {"offers": [], "active": {}, "favors": 0, "time_left": sn, "week_length": sn}. Her değişimde çağrılır; ucuzdur.
func set_state(s: Dictionary):
	state = s
	var offers: Array = s.get("offers", [])
	if offers.is_empty():
		close()
		if marks.get_child_count() > 0:
			set_guests([])
	elif is_open() and built != str(offers):
		_build_card()
	refresh()


func set_guests(nodes: Array):
	guests = nodes
	for c in marks.get_children():
		c.hide()
		c.queue_free()
	for i in nodes.size():
		var b := Button.new()
		UIStyle.button(b, 18)
		b.size = MARK
		b.tooltip_text = "Misafirin bir isteği var"
		b.pressed.connect(open)
		UIStyle.inside(b, Request.new(), Rect2((MARK.x - 36.0) / 2.0, 6, 36, 36))
		marks.add_child(b)
		var body := Button.new()      # karakterin kendisine de tıklanır
		body.flat = true
		body.focus_mode = Control.FOCUS_NONE
		body.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		body.pressed.connect(open)
		marks.add_child(body)
	_place_marks()


# Takip fişi sipariş fişlerinin üstünde durur
func attach_tracker(orders_panel: Container):
	door = Button.new()
	door.text = "Misafirler bekliyor"
	UIStyle.button(door, 19, "btn_main")
	door.visible = false
	door.pressed.connect(open)
	orders_panel.add_door(door)
	orders_panel.add_child(tracker)
	orders_panel.move_child(tracker, orders_panel.list.get_index())


func is_open() -> bool:
	return card.visible


func open():
	if is_open() or state.get("offers", []).is_empty():
		return
	_build_card()
	card.visible = true
	refresh()
	UIStyle.sfx(main, "chime", -14.0)
	card_opened.emit()


func close():
	if not is_open():
		return
	card.visible = false
	card_closed.emit()


# ---------- hafta sonu ekranı ----------
# Özete eklenen tek satır. r: {"title", "ok", "reward", "penalty"}
static func result_line(r: Dictionary) -> Control:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	var text := "%s: görev tutmadı" % r["title"]
	if r["ok"]:
		text = "%s: görev tamam, +%d hatır" % [r["title"], r["reward"]] if r["reward"] > 0 else "%s: görev tamam. Hatır zaten dolu" % r["title"]
		row.add_child(UIStyle.ornament("seal", 36))
	elif r.get("penalty", "") != "":
		text += ", " + r["penalty"]
	row.add_child(UIStyle.text(text, 22, false, true))
	return row


# Sonuç balonunun alt satırı
static func done_text(r: Dictionary) -> String:
	if not r["ok"]:
		return "Görev tutmadı"
	return "Görev tamam: +%d hatır" % r["reward"] if r["reward"] > 0 else "Görev tamam. Hatır zaten dolu"


# Avantaj ve davet ekranının altına: düğme ve eldeki hatır. beside: aynı satıra alınacak düğme
# (davet ekranı ek satırı kaldırmaz, tabela pencereden taşar)
static func reroll_row(favors: int, on_press: Callable, beside: Button = null) -> Control:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	if beside != null:
		row.add_child(beside)
	var b := Button.new()
	var free := GameManager.free_reroll()
	b.text = "Yeniden çek (bedava)" if free else "Yeniden çek (1 hatır)"
	UIStyle.button(b, 20)
	b.custom_minimum_size = Vector2(290, 52)
	b.disabled = favors < 1 and not free
	b.pressed.connect(on_press)
	row.add_child(b)
	row.add_child(favor_seals(favors))
	return row


# Hatır = mum mühür; olmayanlar soluk
static func favor_seals(count: int, total := FAVOR_MAX, size := 36) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 2)
	row.tooltip_text = "Hatır: %d/%d" % [count, total]
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	for i in total:
		var s := UIStyle.ornament("seal", size)
		s.modulate.a = 1.0 if i < count else 0.3
		row.add_child(s)
	return row


# ---------- yenileme ----------
func _process(_delta):
	if is_open() and GameManager.week_flow_pending():
		close()
	if marks.get_child_count() > 0:
		_place_marks()


func _input(e):
	if is_open() and e.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


func _place_marks():
	marks.visible = main.get("inside") != true      # içeride işaretleri interior_ui koyar
	# yapı yerleştirirken tıklama haritaya gitsin
	var free: bool = main.get("current_ghost") == null
	var zoom: float = main.get_canvas_transform().get_scale().x
	for i in guests.size():
		var b: Button = marks.get_child(marks.get_child_count() - guests.size() * 2 + i * 2)
		var body: Button = marks.get_child(b.get_index() + 1)
		var ok := is_instance_valid(guests[i])
		b.visible = ok
		body.visible = ok and free
		if not ok:
			continue
		b.mouse_filter = Control.MOUSE_FILTER_STOP if free else Control.MOUSE_FILTER_IGNORE
		var at: Vector2 = main.get_canvas_transform() * guests[i].global_position
		b.position = (at - Vector2(MARK.x / 2.0, MARK.y + MARK_UP * zoom)).round()
		body.size = Vector2(32, 54) * zoom
		body.position = at - Vector2(16, 34) * zoom


func refresh():
	if door != null and door.visible == state.get("offers", []).is_empty():
		door.visible = not door.visible
	var time := time_text(state.get("time_left", 0.0), state.get("week_length", 1.0))
	if is_open():
		_put(card_time, "Birini seç, öbürleri gider. Hafta sonuna %s var. Kart açıkken zaman durur." % time)
	var a: Dictionary = state.get("active", {})
	tracker.visible = not a.is_empty()
	if a.is_empty():
		return
	_put(t_title, a["title"])
	# kısa not ("sipariş kaçtı") sürenin yerine yazılır; fiş uzamaz
	_put(t_time, a.get("note", time))
	t_time.add_theme_color_override("font_color", UIStyle.RED if a.get("failed", false) else UIStyle.INK)
	_put(t_count, "%d/%d" % [a["have"], a["need"]])
	t_count.add_theme_color_override("font_color", UIStyle.GREEN if a["have"] >= a["need"] else UIStyle.INK)
	t_throw.visible = a.get("throw", false)
	t_bar.max_value = a["need"]
	t_bar.value = a["have"]
	t_bar.set_meta("steps", a["need"] if a["need"] <= 6 else 4)
	var kind := "%s %s" % [a["icon"], a.get("number", 0)]
	if t_icon.get_meta("kind", "") != kind:
		t_icon.set_meta("kind", kind)
		for c in t_icon.get_children():
			c.hide()
			c.queue_free()
		t_icon.add_child(_picture(a["icon"], a.get("number", 0), 38))


func _on_throw():
	var d: Array = GameManager.throw_quest()
	if d.is_empty():
		return
	UIStyle.sfx(main, "dice", -8.0)
	var won: bool = GameManager.quest["hits"] > 0
	var left: int = GameManager.quest["throws"]
	get_tree().call_group("tips", "notify", "Zar: %d + %d = %d. %s" % [d[0], d[1], d[0] + d[1],
		"Tuttu! Rıza hatırını hafta sonunda verir." if won else ("%d atışın kaldı." % left if left > 0 else "Olmadı, atışın bitti.")], "iyi" if won else "bilgi")
	main.save_now.call_deferred()


static func _put(l: Label, text: String):
	if l.text != text:
		l.text = text


# Hafta çubuğundaki yedi kertik = yedi gün; son gün saniye
static func time_text(left: float, week: float) -> String:
	var day := week / DAYS
	return "%d gün" % mini(DAYS, ceili(left / day)) if left > day else "%d sn" % maxi(0, ceili(left))


static func _picture(icon: String, number: int, size: int) -> Control:
	match icon:
		"token":
			return Art.Token.new(number, size)
		"slip":
			return Art.Slip.new(false)
	return UIStyle.icon(icon, size)


# ---------- takip fişi ----------
func _build_tracker():
	tracker = PanelContainer.new()
	UIStyle.panel(tracker, "slip")
	tracker.visible = false
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	tracker.add_child(v)
	var top := HBoxContainer.new()
	v.add_child(top)
	t_title = UIStyle.text("", 20, true, true)
	t_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(t_title)
	t_time = UIStyle.text("", 18, true)
	top.add_child(t_time)
	var low := HBoxContainer.new()
	low.add_theme_constant_override("separation", 8)
	v.add_child(low)
	t_icon = CenterContainer.new()
	t_icon.custom_minimum_size = Vector2(38, 38)
	low.add_child(t_icon)
	t_bar = ProgressBar.new()
	UIStyle.progress(t_bar)
	t_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	low.add_child(t_bar)
	t_count = UIStyle.text("", 20, true, true)
	t_count.custom_minimum_size.x = 56
	t_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	low.add_child(t_count)
	t_throw = Button.new()
	t_throw.text = "Zar at"
	UIStyle.button(t_throw, 18, "btn_main")
	t_throw.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	t_throw.pressed.connect(_on_throw)
	v.add_child(t_throw)


# ---------- kart ----------
func _build_card():
	# hedef kâğıdını ve hafta çubuğunu örtmesin; küçük pencerede ikisi de büyür
	card.offset_left = 180 + 90 * UIStyle.small
	card.offset_top = 104 + 130 * UIStyle.small
	for c in card.get_children():
		c.hide()
		c.queue_free()
	var offers: Array = state["offers"]
	built = str(offers)
	var board := PanelContainer.new()
	UIStyle.panel(board, "sign")
	card.add_child(board)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	board.add_child(v)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 20)
	v.add_child(head)
	var names := VBoxContainer.new()
	names.add_theme_constant_override("separation", -2)
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(names)
	names.add_child(UIStyle.text("Misafirlerin bir isteği var", 32, false, true))
	card_time = UIStyle.text("", 20)
	names.add_child(card_time)
	var own := VBoxContainer.new()
	own.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	own.add_theme_constant_override("separation", -2)
	head.add_child(own)
	own.add_child(UIStyle.text("Hatırın", 18))
	own.add_child(favor_seals(state.get("favors", 0), FAVOR_MAX, 32))
	var later := Button.new()
	later.text = "Sonra bakarım"
	UIStyle.button(later, 20)
	later.custom_minimum_size = Vector2(210, 52)
	later.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	later.pressed.connect(close)
	head.add_child(later)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	v.add_child(row)
	for i in offers.size():
		row.add_child(_offer(i, offers[i]))


func _offer(i: int, o: Dictionary) -> Control:
	var width := 316.0 + 14.0 * UIStyle.small
	var paper := PanelContainer.new()
	UIStyle.panel(paper, "invite")
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 5)
	paper.add_child(v)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	v.add_child(top)
	top.add_child(Portrait.new("char_guest_%s" % o["guest"], 88))
	var names := VBoxContainer.new()
	names.add_theme_constant_override("separation", -4)
	names.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(names)
	names.add_child(UIStyle.text(o["title"], 24, true, true))
	names.add_child(UIStyle.text(o["name"], 20, true))
	v.add_child(_para(o["condition"], 20, width, true))      # önce ne istediği, sözü altta
	var b := Button.new()
	var choices: Array = o.get("choices", [])
	var pick := [0]
	if o.has("gain"):      # hikâye bölümü
		v.add_child(_para(o["gain"], 20, width))
	elif choices.is_empty():
		var gain := HBoxContainer.new()
		gain.add_theme_constant_override("separation", 8)
		gain.add_child(favor_seals(o["reward"], o["reward"], 34))
		gain.add_child(UIStyle.text("%d hatır kazanırsın" % o["reward"], 20, true))
		v.add_child(gain)
	else:
		var nums := HBoxContainer.new()
		nums.add_theme_constant_override("separation", 6)
		v.add_child(nums)
		var group := ButtonGroup.new()
		for c in choices:
			nums.add_child(_choice(c, group, (width - 12.0) / 3.0, func():
				pick[0] = c["value"]
				b.disabled = false
				b.text = "Kabul et: %d" % c["value"]))
	var bad: String = o.get("penalty", "")
	v.add_child(_para("Süresi yok, haftalık işle birlikte yürür." if o.has("gain") else "Tutmazsa ceza yok." if bad == "" else "Tutmazsa " + bad + ".", 18, width))
	v.add_child(_rule())
	var quote := _para("“%s”" % o["quote"], 18, width)
	quote.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(quote)
	b.text = "Kabul et" if choices.is_empty() else "Önce sayı seç" if not choices[0].has("icon") else "Önce miktar seç"
	b.disabled = not choices.is_empty()
	UIStyle.button(b, 20)
	b.custom_minimum_size = Vector2(210, 56)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(func():
		UIStyle.sfx(main, "chime")
		close()
		accepted.emit(i, pick[0]))
	v.add_child(b)
	return paper


# Sayı takozu: jeton, ihtimal, ödül. Seçili olan basılı kalır.
func _choice(c: Dictionary, group: ButtonGroup, width: float, on_pick: Callable) -> Button:
	var b := Button.new()
	b.toggle_mode = true
	b.button_group = group
	UIStyle.button(b, 18, "card")
	var tall := 122.0 + 14.0 * UIStyle.small
	b.custom_minimum_size = Vector2(width, tall)
	b.pressed.connect(on_pick)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", -2)
	if c.has("icon"):      # miktar: malın resmi ve sayısı
		v.add_child(_centered(UIStyle.icon(c["icon"], 40)))
	else:
		v.add_child(Art.Token.new(c["value"], 48))
	for t in [str(c["value"]) if c.has("icon") else c["odds"], "%d hatır" % c["reward"]]:
		var l := UIStyle.text(t, 18, true, t != c["odds"])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
	b.tooltip_text = c["odds"]
	UIStyle.inside(b, v, Rect2(4, 8, width - 8.0, tall - 20.0))
	return b


func _centered(c: Control) -> Control:
	var box := CenterContainer.new()
	box.custom_minimum_size.y = 48
	box.add_child(c)
	return box


func _para(text: String, size: int, width: float, bold := false) -> Label:
	var l := UIStyle.text(text, size, true, bold)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = width
	return l


# Sözle koşulu ayıran mürekkep çizgisi
func _rule() -> Control:
	var c := ColorRect.new()
	c.color = Color("c9bb9c")
	c.custom_minimum_size.y = 2
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


# İşaretin üstündeki kâğıt: mühürlü istek
class Request extends Control:
	func _init():
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var s := UIStyle.ornament("seal", 24)
		s.position = Vector2(15, 15)
		add_child(s)

	func _draw():
		draw_rect(Rect2(6, 3, 26, 32), Color(UIStyle.INK, 0.5))
		draw_rect(Rect2(4, 1, 26, 32), Color("fdecc5"))
		for y in [8, 14]:
			draw_line(Vector2(9, y), Vector2(25, y), Color("c2b597"), 2.0)


# Misafirin haritadaki modelinden portre; bir kez çizilir
class Portrait extends TextureRect:
	func _init(model: String, px: float):
		custom_minimum_size = Vector2(px, px)
		expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var path := "res://Assets/Models/%s.glb" % model
		if not ResourceLoader.exists(path):
			return
		var port := SubViewport.new()
		port.size = Vector2i(roundi(px * 2.0), roundi(px * 2.0))
		port.own_world_3d = true
		port.transparent_bg = true
		port.msaa_3d = Viewport.MSAA_4X
		port.render_target_update_mode = SubViewport.UPDATE_ONCE
		add_child(port)
		var body: Node3D = load(path).instantiate()
		body.rotation.y = 0.35
		port.add_child(body)
		var sun := DirectionalLight3D.new()
		sun.rotation = Vector3(-0.7, 0.5, 0.0)
		sun.light_energy = 0.7
		port.add_child(sun)
		var cam := Camera3D.new()
		cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		cam.size = 0.46
		cam.position = Vector3(0.0, 0.62, 2.0)
		cam.rotation.x = -0.09
		var env := Environment.new()
		env.background_mode = Environment.BG_COLOR
		env.background_color = Color(0, 0, 0, 0)
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = Color(0.8, 0.78, 0.86)
		env.ambient_light_energy = 0.75
		cam.environment = env
		port.add_child(cam)
		texture = port.get_texture()
