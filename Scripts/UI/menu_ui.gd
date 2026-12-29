extends PanelContainer
# Menü tahtası: hangi tarif asılı, malzemesi ne, kaça gidiyor, kaç porsiyon çıkar. Sipariş panelindeki "Menü" düğmesi açar; oyun durmaz.
# Kural GameManager'dadır (RECIPES, menu, toggle_menu); burası yalnız gösterir ve tıklamayı iletir.

const UIStyle = preload("res://Scripts/UI/ui_style.gd")

var main: Node
var rows := {}               # tarif -> {btn, price, left, needs}
var note: Label
var stale := true


func setup(p_main: Node):
	main = p_main


func _ready():
	UIStyle.panel(self, "sign")
	visible = false
	z_index = 15
	custom_minimum_size = Vector2(620, 0)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	add_child(v)
	var head := HBoxContainer.new()
	v.add_child(head)
	var title := UIStyle.text("Menü", 30, false, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var close := Button.new()
	close.text = "Kapat"
	UIStyle.button(close, 19, "btn")
	close.pressed.connect(toggle)
	head.add_child(close)
	for id in GameManager.RECIPES:
		v.add_child(_row(id))
	note = UIStyle.text("", 19)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size = Vector2(580, 0)
	v.add_child(note)
	GameManager.menu_changed.connect(func(): stale = true)
	GameManager.orders_changed.connect(func(): stale = true)
	GameManager.resource_changed.connect(func(_t, _a): stale = true)


func _row(id: String) -> Control:
	var slip := PanelContainer.new()
	UIStyle.panel(slip, "slip")
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	slip.add_child(row)
	row.add_child(UIStyle.icon(id, 58))
	var mid := VBoxContainer.new()
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid.add_theme_constant_override("separation", 0)
	row.add_child(mid)
	mid.add_child(UIStyle.text(GameManager.RECIPES[id]["name"], 22, true, true))
	var needs := HBoxContainer.new()
	needs.add_theme_constant_override("separation", 4)
	mid.add_child(needs)
	# bira stoktan verilir: oyuncunun bildiği bedel buğdaydır
	var cost: Dictionary = {"beer": {"wheat": 4}, "wine": {"grape": GameManager.WINE_GRAPES}}.get(id, GameManager.RECIPES[id]["needs"])
	for k in cost:
		needs.add_child(UIStyle.text(str(cost[k]), 19, true))
		needs.add_child(UIStyle.icon(k, 26))
	var left := UIStyle.text("", 18, true)
	mid.add_child(left)
	var pay := HBoxContainer.new()
	pay.add_theme_constant_override("separation", 4)
	pay.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(pay)
	pay.add_child(UIStyle.icon("gold", 28))
	var price := UIStyle.text("", 22, true, true)
	price.custom_minimum_size.x = 40
	pay.add_child(price)
	var b := Button.new()
	UIStyle.button(b, 19, "btn_main")
	b.custom_minimum_size = Vector2(112, 50)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(_press.bind(id))
	row.add_child(b)
	rows[id] = {"btn": b, "price": price, "left": left, "slip": slip}
	return slip


func toggle():
	visible = not visible
	stale = true
	UIStyle.sfx(self, "collect", -10.0)


func _press(id: String):
	var on: bool = id in GameManager.menu
	if GameManager.toggle_menu(id):
		UIStyle.sfx(self, "build", -8.0)
		main.save_now.call_deferred()
	elif on:
		main.error("Tahtada en az bir tarif kalmalı.")
	else:
		main.error("Tahtada yer yok. Önce birini indir.")


func refresh():
	for id in rows:
		var r: Dictionary = rows[id]
		r["slip"].visible = GameManager.knows(id)
		var on: bool = id in GameManager.menu
		r["btn"].text = "İndir" if on else "As"
		UIStyle.set_kind(r["btn"], "btn" if on else "btn_main", not on and not GameManager.can_hang(id))
		r["price"].text = str(roundi(GameManager.dish_price(id)))
		var n: int = GameManager.portions(id)
		r["left"].text = ("%d porsiyon hazır" % n if n >= GameManager.ORDER_QTY[0] else _missing(id)) + ("" if on else ", asılı değil")
	var free: int = GameManager.menu_slots() - GameManager.menu.size()
	note.text = "Müşteri yalnız asılı olanı ister; malzemesi biteni istemez."
	if free > 0:
		note.text += " Tahtada %d boş yer var." % free
	else:
		for l in GameManager.MENU_LEVELS:
			if l > GameManager.tavern_level:
				note.text += " Taverna seviyesi %d olunca bir yer daha açılır." % l
				break


func _missing(id: String) -> String:
	if GameManager.RECIPES[id]["needs"].has("fish") and not GameManager.inns.has_lake():
		return "bu dağda göl yok"
	for w in [["fish", "balıkçı ister"], ["game", "avcı ister"]]:
		if GameManager.RECIPES[id]["needs"].has(w[0]) and main.workers_of(w[0]).is_empty():
			return w[1]
	if id == "wine":
		if GameManager.interior.stacks() == 0:
			return "kilere fıçı istifi ister"
		if not GameManager.casks.is_empty():
			return "fıçıda, %d sn sonra" % ceili(GameManager.next_wine())
		if main.workers_of("grape").is_empty():
			return "bağcı ister"
	return "malzeme bitti"


func _process(_dt: float):
	if not visible:
		return
	if stale or not GameManager.casks.is_empty():      # sayaç işler
		stale = false
		refresh()
		reset_size()
	var s := get_viewport().get_visible_rect().size
	position = ((s - size) / 2.0).round()


func _unhandled_key_input(event: InputEvent):
	if visible and event.is_action_pressed("ui_cancel"):
		toggle()
		get_viewport().set_input_as_handled()
