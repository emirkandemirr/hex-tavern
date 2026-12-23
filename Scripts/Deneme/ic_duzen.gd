extends Node
# İçerideki arayüz düzeni (0.6 önerisi). Kural: solda bütün fişler tek sütun, üstte kiriş ve hafta cetveli,
# altta çıkış ve döşeme; kalan boşluk tavernanın. main'e yazmaz, kurulu arayüzün yerini ve görünürlüğünü değiştirir.

const UIStyle = preload("res://Scripts/UI/ui_style.gd")
const EDGE := 24.0
const GAP := 10.0

var main: Node
var ic: Node3D
var ui: CanvasLayer
var week: Control
var feast: Control
var out_btn: Button
var fit_btn: Button
var hidden: Array = []


func setup(p_main: Node, p_ic: Node3D):
	main = p_main
	ic = p_ic
	ui = main.get_node("CanvasLayer")
	feast = ui.get_node("Feast")
	for c in ui.get_children():
		if "week_bar" in c:
			week = c
	process_priority = 300      # arayüz kendi yerini yazdıktan sonra


func _ready():
	# dışarının işi: hedef kartı ve çivileri, işçi alma, yapı rafı
	var i: int = main.goal_panel.get_index()
	for c in [main.goal_panel, ui.get_child(i + 1), ui.get_child(i + 2), main.build_button, main.farmer_button, main.miner_button,
			main.btn_toggle_menu, main.build_menu, main.hint_label]:
		if c.visible:
			c.visible = false
			hidden.append(c)
	out_btn = _button("Dışarı çık", "btn")
	fit_btn = _button("Döşe", "btn_main")
	place()


func _exit_tree():
	for c in hidden:
		c.visible = true
	out_btn.queue_free()
	fit_btn.queue_free()


func _button(t: String, kind: String) -> Button:
	var b := Button.new()
	UIStyle.button(b, 24, kind)
	b.text = t
	b.size = Vector2(220, 76)
	ui.add_child(b)
	return b


func _process(_dt):
	place()


func place():
	var s := get_viewport().get_visible_rect().size
	main.orders_panel.position = Vector2(EDGE, 16)
	# şölen fişi sağdan sol sütunun altına iner: kilerin üstünü örtmesin
	feast.position = Vector2(EDGE, 16 + main.orders_panel.size.y + GAP)
	# hafta cetveli kalır; haftanın avantajı üstüne gelince okunur
	week.perk_name.visible = false
	week.perk_label.visible = false
	week.hud.reset_size()
	week.hud.tooltip_text = "%s: %s" % [week.perk_name.text, week.perk_label.text] if week.perk_name.text != "" else ""
	out_btn.position = Vector2(EDGE, s.y - 76 - EDGE)
	fit_btn.position = Vector2(s.x - 220 - EDGE, s.y - 76 - EDGE)
	ic.margin = Vector4(
		EDGE + maxf(main.orders_panel.size.x, feast.size.x if feast.visible else 0.0) + EDGE,
		week.hud.position.y + week.hud.size.y + 12,
		EDGE,
		76 + EDGE + 12)
