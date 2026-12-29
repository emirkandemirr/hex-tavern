extends PanelContainer
# Borçlu Han'ın borç tabelası, sağ üstte. Kural Scripts/Managers/inns.gd'de.

const UIStyle = preload("res://Scripts/UI/ui_style.gd")

var main: Node
var total: Label
var when: Label
var btn: Button
var acc := 1.0


func setup(p_main: Node):
	main = p_main


func _ready():
	UIStyle.panel(self, "plank")
	visible = false
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	add_child(v)
	total = UIStyle.text("", 23, false, true)
	v.add_child(total)
	when = UIStyle.text("", 18)
	v.add_child(when)
	btn = Button.new()
	UIStyle.button(btn, 19, "btn_main")
	btn.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	btn.pressed.connect(_pay)
	v.add_child(btn)


func _pay():
	var inns = GameManager.inns
	if inns.pay(inns.next_pay()) > 0:
		UIStyle.sfx(self, "coin", -8.0)
		if inns.debt == 0:
			main.tips.notify("Borç kapandı! Han artık senin.", "iyi")
		main.save_now.call_deferred()
	else:
		main.error("Ödeyecek altının yok.")
	refresh()


func refresh():
	var inns = GameManager.inns
	visible = inns.debt > 0 and not main.inside
	if not visible:
		return
	var wait: int = inns.due_week() - GameManager.week
	total.text = "Borç: %s altın" % inns.money(inns.debt)
	when.text = ("Taksit %s, %s" % [inns.money(inns.due), "bu hafta sonu" if wait == 0 else "gelecek hafta sonu"]) if inns.due > 0 else "Bu taksit tamam."
	if inns.keeps_table():
		when.text += "\nAlacaklı bir masanı tutuyor."
	var n: int = mini(inns.next_pay(), maxi(0, GameManager.resources["gold"]))
	btn.text = "%s öde" % inns.money(n if n > 0 else inns.next_pay())
	UIStyle.set_kind(btn, "btn_main", n == 0)
	reset_size()


func _process(dt: float):
	acc += dt
	if acc >= 0.25:
		acc = 0.0
		refresh()
	position = Vector2(get_viewport().get_visible_rect().size.x - size.x - 14.0, 96.0)
