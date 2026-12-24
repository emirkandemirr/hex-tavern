extends PanelContainer
# Köy tahtası: kuruluşun üç işi, nüfus ve kuruluş şöleninin birası. İtibar plakasındaki "Köy" düğmesi açar; oyun durmaz.

const UIStyle = preload("res://Scripts/UI/ui_style.gd")

var main: Node
var title: Label
var rows := {}               # iş -> {state, btn}
var note: Label
var stale := true


func setup(p_main: Node):
	main = p_main


func _ready():
	UIStyle.panel(self, "sign")
	visible = false
	z_index = 15
	custom_minimum_size = Vector2(700, 0)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	add_child(v)
	var head := HBoxContainer.new()
	v.add_child(head)
	title = UIStyle.text("Köy", 30, false, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var close := Button.new()
	close.text = "Kapat"
	UIStyle.button(close, 19, "btn")
	close.pressed.connect(toggle)
	head.add_child(close)
	v.add_child(_row("road", "road", "Taş yol", "“Çamurdan bıktım. Kapına kadar bir yol olsa her hafta gelirim.”"))
	v.add_child(_row("house", "house", "Yerleşen aileler", "“Üç aileyiz, yan yana ev arıyoruz.”"))
	v.add_child(_row("feast", "beer", "Kuruluş şöleni", "Bütün köy tavernanda içer, bira senden."))
	note = UIStyle.text("", 19)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size = Vector2(660, 0)
	v.add_child(note)
	GameManager.village_changed.connect(func(): stale = true)
	GameManager.resource_changed.connect(func(_t, _a): stale = true)


func _row(id: String, icon: String, name_: String, quote: String) -> Control:
	var slip := PanelContainer.new()
	UIStyle.panel(slip, "slip")
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	slip.add_child(row)
	row.add_child(UIStyle.icon(icon, 64))
	var mid := VBoxContainer.new()
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid.add_theme_constant_override("separation", 0)
	row.add_child(mid)
	mid.add_child(UIStyle.text(name_, 22, true, true))
	var q := UIStyle.text(quote, 18, true)
	q.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mid.add_child(q)
	var state := UIStyle.text("", 19, true, true)
	mid.add_child(state)
	var b := Button.new()
	UIStyle.button(b, 19, "btn_main")
	b.custom_minimum_size = Vector2(112, 50)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(_press.bind(id))
	row.add_child(b)
	rows[id] = {"state": state, "btn": b}
	return slip


func toggle():
	visible = not visible
	if visible and main.menu_board.visible:
		main.menu_board.toggle()
	stale = true
	UIStyle.sfx(self, "collect", -10.0)


func _press(id: String):
	if id == "feast":
		if GameManager.give_founding() > 0:
			UIStyle.sfx(self, "coin", -8.0)
			if GameManager.stage > 0:
				visible = false
			main.save_now.call_deferred()
		elif not GameManager.can_found():
			main.error("Önce yolu ve üç evi bitir.")
		else:
			main.error("Verecek bira yok.")
		return
	main.village.start(id)
	if main.current_ghost != null:
		visible = false


func refresh():
	var g := GameManager
	var done: bool = g.stage > 0
	title.text = "Köy" if done else "Köy kuruluyor"
	var n: int = main.village.linked.size()
	var road := "Tamam" if done or g.road_ready else "Bağlı yol: %d/%d hücre" % [n, g.ROAD_NEED]
	if not done and not g.road_ready and n >= g.ROAD_NEED:
		road = "Yol bir işliğe de değmeli: demirci, değirmen ya da kereste"
	rows["road"]["state"].text = road
	rows["road"]["btn"].text = "Döşe"
	UIStyle.set_kind(rows["road"]["btn"], "btn_main", not g.can_afford(g.ROAD_COST))
	rows["house"]["state"].text = "Ev: %d/%d" % [g.houses, g.house_limit()]
	rows["house"]["btn"].text = "Kur"
	rows["house"]["btn"].visible = g.houses < g.house_limit()
	UIStyle.set_kind(rows["house"]["btn"], "btn_main", not g.can_afford(g.house_cost()))
	rows["feast"]["state"].text = "Verildi" if done else "Verilen bira: %d/%d" % [g.founding, g.FOUND_BEER]
	rows["feast"]["btn"].text = "Bira ver"
	rows["feast"]["btn"].visible = not done
	UIStyle.set_kind(rows["feast"]["btn"], "btn_main", not g.can_found() or g.resources["beer"] <= 0)
	note.text = "Nüfus %d. Her ev yeni işçinin bedelini düşürür" % g.population()
	note.text += ": şimdi %d altın, evsiz %d olurdu." % [g.worker_cost(), g.worker_cost(0)] if g.worker_cost() < g.worker_cost(0) else "."
	if done:
		note.text += " Eve tıklarsan bedava taşırsın."


func _process(_dt: float):
	if not visible:
		return
	if main.inside:
		visible = false
		return
	if stale:
		stale = false
		refresh()
		reset_size()
	var s := get_viewport().get_visible_rect().size
	position = ((s - size) / 2.0).round()


func _unhandled_key_input(event: InputEvent):
	if visible and event.is_action_pressed("ui_cancel"):
		toggle()
		get_viewport().set_input_as_handled()
