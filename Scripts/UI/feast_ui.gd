extends PanelContainer
# Süren şölen: defterin mühürlü sayfası, sağ üstte. Şölen yoksa gizli.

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
	position = Vector2(1520, 92)
	custom_minimum_size = Vector2(380, 0)
	UIStyle.panel(self, "parchment")
	box = VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	add_child(box)
	resized.connect(func(): position.x = 1900 - size.x)      # sağ kenarı sabit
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
	head.add_child(UIStyle.text("Şölen", 24, true, true))
	head.add_child(Art.stars(f["stars"], 34))
	var gap = Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(gap)
	head.add_child(UIStyle.ornament("seal", 52))
	box.add_child(head)
	for kind in ["beer", "goods"]:
		box.add_child(make_row(kind, "beer" if kind == "beer" else f["goods"]))
	var luck = HBoxContainer.new()
	luck.add_theme_constant_override("separation", 10)
	token = Art.Token.new(f["lucky"], 46 + 8 * UIStyle.small)
	luck.add_child(token)
	note = UIStyle.text("", 18, true)
	luck.add_child(note)
	box.add_child(luck)
	hold_btn = Button.new()
	UIStyle.button(hold_btn, 18)
	hold_btn.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN      # sağ alt köşe kıvrık
	hold_btn.pressed.connect(func():
		GameManager.set_feast_hold(not GameManager.feast["hold"]))
	box.add_child(hold_btn)

func make_row(kind: String, res: String) -> Control:
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.add_child(UIStyle.icon(res, 46))
	var v = VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	v.add_theme_constant_override("separation", 0)
	var l = UIStyle.text("", 20, true, true)
	v.add_child(l)
	var bar = ProgressBar.new()
	UIStyle.progress(bar)
	v.add_child(bar)
	row.add_child(v)
	var b = Button.new()
	UIStyle.button(b, 18)
	b.custom_minimum_size = Vector2(108, 0)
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
		r["label"].add_theme_color_override("font_color", UIStyle.INK if left > 0 else UIStyle.GREEN)
		r["bar"].max_value = maxi(total, 1)
		r["bar"].value = total - left
		var n = GameManager.feast_room(kind)
		r["btn"].visible = left > 0
		r["btn"].text = "Ver %d" % n if n > 0 else "Ver"
		r["btn"].disabled = n == 0
	if f["goods_left"] < last_goods and not giving:      # uğurlu sayı geldi
		UIStyle.sfx(self, "chime", -10.0)
		var tw = token.create_tween()
		tw.tween_property(token, "scale", Vector2(1.5, 1.5), 0.12)
		tw.tween_property(token, "scale", Vector2.ONE, 0.3)
	last_goods = f["goods_left"]
	token.visible = f["goods_left"] > 0
	hold_btn.visible = f["beer_left"] > 0
	hold_btn.text = "Şölene ayır: %s" % ("Açık" if f["hold"] else "Kapalı")
	if f["beer_left"] == 0 and f["goods_left"] == 0:
		note.text = "Sofra hazır! Yıldızlar hafta sonunda."
	elif f["goods_left"] > 0:
		note.text = "gelince %s ihtiyacı %d azalır" % [GameManager.RES_TR[f["goods"]], GameManager.feast_luck()]
		if f["fresh"]:
			note.text += "\nBu hafta toplanan sayılır."
	else:
		note.text = "%s tamam, sıra birada." % GameManager.ORDER_NAMES[f["goods"]]
	reset_size.call_deferred()

func give(kind: String):
	giving = true
	var n = GameManager.give_feast(kind)
	giving = false
	UIStyle.sfx(self, "chime" if n > 0 else "error")
