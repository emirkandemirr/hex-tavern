extends Control
# Hafta HUD'u (üst orta: hafta no, ilerleme, aktif avantaj) + hafta sonu özet/seçim paneli (oyunu duraklatır).

const UIStyle = preload("res://Scripts/UI/ui_style.gd")

var hud: PanelContainer
var week_label: Label
var week_bar: ProgressBar
var perk_label: Label
var summary: PanelContainer
var sum_box: VBoxContainer
var acc := 0.0
var last_week := -1
var last_perk := "?"

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud = PanelContainer.new()
	UIStyle.panel(hud)
	hud.position = Vector2(770, 140)
	hud.custom_minimum_size = Vector2(380, 0)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	hud.add_child(v)
	week_label = Label.new()
	UIStyle.label(week_label, 20)
	week_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(week_label)
	week_bar = ProgressBar.new()
	UIStyle.progress(week_bar)
	week_bar.max_value = GameManager.WEEK_LENGTH
	week_bar.show_percentage = false
	week_bar.custom_minimum_size = Vector2(0, 10)
	v.add_child(week_bar)
	perk_label = Label.new()
	UIStyle.label(perk_label, 18)
	perk_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(perk_label)
	add_child(hud)

	summary = PanelContainer.new()
	UIStyle.panel(summary, 0.96)
	summary.visible = false
	summary.set_anchors_preset(Control.PRESET_CENTER)
	summary.grow_horizontal = Control.GROW_DIRECTION_BOTH
	summary.grow_vertical = Control.GROW_DIRECTION_BOTH
	summary.custom_minimum_size = Vector2(800, 0)
	sum_box = VBoxContainer.new()
	sum_box.add_theme_constant_override("separation", 10)
	summary.add_child(sum_box)
	add_child(summary)

	GameManager.week_ended.connect(show_summary)
	refresh_hud()
	if GameManager.week_pending:
		show_summary()

func refresh_hud():
	var p = GameManager.PERKS.get(GameManager.perk)
	week_label.text = "Hafta %d" % GameManager.week + ("  —  " + p["name"] if p else "")
	var desc = p["desc"] if p else ""
	if perk_label.text != desc:
		perk_label.text = desc
		hud.reset_size()      # avantaj bitince panel eski boyuna dönsün
	perk_label.visible = desc != ""
	hud.tooltip_text = desc
	week_bar.value = GameManager.week_time

func _process(delta):
	acc += delta
	if acc < 0.25:
		return
	acc = 0.0
	refresh_hud()

func _lbl(text: String, size: int, color = null) -> Label:
	var l = Label.new()
	UIStyle.label(l, size)
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if color != null:
		l.add_theme_color_override("font_color", color)
	return l

func show_summary():
	for c in sum_box.get_children():
		c.queue_free()
	var ws = GameManager.week_stats
	sum_box.add_child(_lbl("Hafta %d tamamlandı" % GameManager.week, 32, UIStyle.GOLD_LIGHT))
	var rep_d = GameManager.reputation - ws["rep_start"]
	var lines = [
		"Kazanılan altın: %d" % ws["gold"],
		"Satılan bira: %d" % ws["beers"],
		"Teslim edilen sipariş: %d   (kaçırılan: %d)" % [ws["orders"], ws["failed"]],
		"İtibar: %d (%s%d)" % [GameManager.reputation, "+" if rep_d >= 0 else "", rep_d],
	]
	for t in lines:
		sum_box.add_child(_lbl(t, 22))
	sum_box.add_child(_lbl("Gelecek hafta için bir avantaj seç. Bir hafta sürer; hediyeler hemen gelir.", 20))
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	for id in GameManager.pick_perks():
		var b = Button.new()
		b.text = "%s\n%s" % [GameManager.PERKS[id]["name"], GameManager.PERKS[id]["desc"]]
		UIStyle.button(b, 20)
		b.custom_minimum_size = Vector2(240, 120)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		UIStyle.hover_pop(b)
		b.pressed.connect(_choose.bind(id))
		row.add_child(b)
	sum_box.add_child(row)
	summary.visible = true
	UIStyle.sfx(self, "chime")
	get_tree().paused = true

func _choose(id: String):
	summary.visible = false
	get_tree().paused = false
	GameManager.start_next_week(id)
	var main = get_tree().current_scene
	UIStyle.sfx(self, "chime")
	if main.has_method("save_now"):
		main.save_now.call_deferred()
	refresh_hud()
