extends PanelContainer
# Hanın amaç tabelası, sağ üstte: borç, dağda şehir ve sur, limanda satış. Kural Scripts/Managers/inns.gd'de.

const UIStyle = preload("res://Scripts/UI/ui_style.gd")
const Feast = preload("res://Scripts/UI/feast_ui.gd")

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
	visible = inns.now != "yol" and (inns.debt > 0 or inns.won == 0) and not main.inside
	if not visible:
		return
	btn.visible = inns.now == "borc"
	if inns.now == "dag":
		total.text = "Dağ Hanı"
		when.text = "Şehir ol: %s\nSur kolu: %d/%d" % ["tamam" if GameManager.stage >= 3 else "şimdi " + ["taverna", "köy", "kasaba"][GameManager.stage], GameManager.army.walls.size(), inns.ARMS]
		reset_size()
		return
	if inns.now == "liman":
		total.text = "Satış: %s/%s" % [inns.money(inns.sold), inns.money(inns.SALES)]
		when.text = "Tüccar kapıda" if GameManager.trader_here() else ("Tüccar gelecek hafta gelir" if GameManager.week < GameManager.TRADER_WEEK or GameManager.week_time >= inns.HARBOR_VISIT[1] else "Tüccar yolda")
		reset_size()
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
	var feast: Control = get_parent().get_node_or_null("Feast")      # süren şölen varsa onun altına iner
	var top: float = feast.position.y + feast.size.y + 10.0 if feast != null and feast.visible else Feast.TOP
	position = Vector2(get_viewport().get_visible_rect().size.x - size.x - 14.0, top)
