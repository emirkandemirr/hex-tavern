extends PanelContainer
# Süren misafir hikâyeleri: sipariş fişlerinin üstünde, kişi başına bir satır. Elden verilen bölümde "Ver" düğmesi. Kural stories.gd'de.

const UIStyle = preload("res://Scripts/UI/ui_style.gd")
const Die = preload("res://Scripts/UI/interior_ui.gd").Die
const Art = preload("res://Scripts/UI/feast_art.gd")

var main: Node
var box: VBoxContainer
var shown := ""
var acc := 1.0


func setup(p_main: Node):
	main = p_main


func _ready():
	UIStyle.panel(self, "slip")
	visible = false
	size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	box = VBoxContainer.new()
	box.custom_minimum_size.x = 340
	box.add_theme_constant_override("separation", 4)
	add_child(box)


func _process(delta: float):
	acc += delta
	if acc < 0.25:
		return
	acc = 0.0
	refresh()


func refresh():
	var rows: Array = GameManager.stories.rows()
	visible = not rows.is_empty()
	if str(rows) == shown or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):      # basılan düğme altından çekilmesin
		return
	shown = str(rows)
	for c in box.get_children():
		c.hide()
		c.queue_free()
	for r in rows:
		box.add_child(_row(r))
	reset_size.call_deferred()


func _row(r: Dictionary) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	if r["icon"] == "slip":
		row.add_child(Art.Slip.new(false))
	elif r["icon"] == "dice":
		var d := Die.new()
		d.custom_minimum_size = Vector2(30, 30)
		d.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		d.show_face(5)
		row.add_child(d)
	else:
		row.add_child(UIStyle.icon(r["icon"], 30) if r["icon"] != "" else UIStyle.ornament("seal", 28))
	var mid := VBoxContainer.new()
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mid.add_theme_constant_override("separation", -4)
	mid.add_child(UIStyle.text(r["title"], 18, true, true))
	if r["note"] != "":
		mid.add_child(UIStyle.text(r["note"], 16, true))
	row.add_child(mid)
	if r["need"] > 1:
		row.add_child(UIStyle.text("%d/%d" % [r["have"], r["need"]], 18, true, true))
	if r["pay"]:
		var b := Button.new()
		b.text = "Ver"
		UIStyle.button(b, 18, "btn_main", Vector4(12, 3, 12, 5))
		UIStyle.set_kind(b, "btn_main", not r["can"])
		b.pressed.connect(_pay.bind(r["by"]))
		row.add_child(b)
	return row


func _pay(by: String):
	var s = GameManager.stories
	if s.pay(by):
		UIStyle.sfx(self, "coin", -8.0)
		main.save_now.call_deferred()
	else:
		main.error("Ayrılmamış bira yok." if by == "rival" else GameManager.missing_text(s.REPAIR))
