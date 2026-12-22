extends PanelContainer
# Süren şölen paneli: sağ üst, ses düğmesinin altında. Şölen yoksa gizli.

const UIStyle = preload("res://Scripts/UI/ui_style.gd")
const Art = preload("res://Scripts/UI/feast_art.gd")

var box: VBoxContainer
var rows := {}            # "beer"/"goods" -> {label, bar, btn}
var hold_btn: Button
var note: Label
var token: Control
var shown = null          # panelin kurulduğu şölen
var last_goods := 0
var giving := false

func _ready():
	name = "Feast"
	position = Vector2(1516, 150)
	custom_minimum_size = Vector2(380, 0)
	UIStyle.panel(self)
	box = VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	add_child(box)
	GameManager.feast_changed.connect(refresh)
	GameManager.resource_changed.connect(func(_t, _a): refresh())
	refresh()

func build():
	for c in box.get_children():
		c.hide()
		c.queue_free()
	var f = GameManager.feast
	shown = f
	last_goods = f["goods_left"]
	var head = HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	var title = Label.new()
	UIStyle.label(title, 22)
	title.add_theme_color_override("font_color", UIStyle.GOLD_LIGHT)
	title.text = "Şölen"
	head.add_child(title)
	head.add_child(Art.Stars.new(f["stars"], 30))
	var gap = Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(gap)
	token = Art.Token.new(f["lucky"], 40)
	head.add_child(token)
	box.add_child(head)
	for kind in ["beer", "goods"]:
		box.add_child(make_row(kind, "beer" if kind == "beer" else f["goods"]))
	note = Label.new()
	UIStyle.label(note, 18)
	box.add_child(note)
	hold_btn = Button.new()
	UIStyle.button(hold_btn, 18)
	hold_btn.pressed.connect(func():
		GameManager.set_feast_hold(not GameManager.feast["hold"]))
	box.add_child(hold_btn)

func make_row(kind: String, res: String) -> Control:
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.add_child(Art.icon(res, 44))
	var v = VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var l = Label.new()
	UIStyle.label(l, 20)
	v.add_child(l)
	var bar = ProgressBar.new()
	UIStyle.progress(bar)
	v.add_child(bar)
	row.add_child(v)
	var b = Button.new()
	UIStyle.button(b, 18)
	UIStyle.hover_pop(b)
	b.custom_minimum_size = Vector2(98, 0)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(give.bind(kind))
	row.add_child(b)
	rows[kind] = {"label": l, "bar": bar, "btn": b}
	return row

func refresh():
	var f = GameManager.feast
	visible = not f.is_empty()
	if f.is_empty():
		shown = null
		return
	if not is_same(shown, f):
		build()
	for kind in rows:
		var res = "beer" if kind == "beer" else f["goods"]
		var total: int = f["beer"] if kind == "beer" else f["goods_total"]
		var left: int = f[kind + "_left"]
		var r = rows[kind]
		r["label"].text = "%s %d/%d" % [GameManager.ORDER_NAMES[res], total - left, total]
		r["label"].add_theme_color_override("font_color", UIStyle.CREAM if left > 0 else Art.OK)
		r["bar"].max_value = maxi(total, 1)
		r["bar"].value = total - left
		var n = mini(GameManager.resources[res], left)
		r["btn"].text = "Tamam" if left == 0 else ("Ver %d" % n if n > 0 else "Ver")
		r["btn"].disabled = n == 0
	if f["goods_left"] < last_goods and not giving:      # uğurlu sayı geldi
		UIStyle.sfx(self, "chime", -10.0)
		var tw = token.create_tween()
		tw.tween_property(token, "scale", Vector2(1.5, 1.5), 0.12)
		tw.tween_property(token, "scale", Vector2.ONE, 0.3)
	last_goods = f["goods_left"]
	token.visible = f["goods_left"] > 0
	hold_btn.visible = f["beer_left"] > 0
	hold_btn.text = "Birayı şölene ayır: %s" % ("Açık" if f["hold"] else "Kapalı")
	if f["beer_left"] == 0 and f["goods_left"] == 0:
		note.text = "Sofra hazır! Yıldızlar hafta sonunda."
	elif f["goods_left"] > 0:
		note.text = "Zar %d gelince %s ihtiyacı %d azalır." % [f["lucky"], GameManager.RES_TR[f["goods"]], 5 if "lucky" in GameManager.medals else GameManager.FEAST_LUCK_AMOUNT]
	else:
		note.text = "%s tamam, sıra birada." % GameManager.ORDER_NAMES[f["goods"]]
	reset_size.call_deferred()

func give(kind: String):
	giving = true
	var n = GameManager.give_feast(kind)
	giving = false
	UIStyle.sfx(self, "chime" if n > 0 else "error")
