extends Control
# Hafta HUD'u (üst orta: hafta no, ilerleme, aktif avantaj) + hafta sonu ekranları (oyunu duraklatır).
# Sıra: özet -> (15 yıldız) -> nişan -> avantaj -> şölen davetleri. Adım GameManager'ın durumundan çıkar,
# bu yüzden kapat-aç kalınan yerden sürer.

const UIStyle = preload("res://Scripts/UI/ui_style.gd")
const Art = preload("res://Scripts/UI/feast_art.gd")

var hud: PanelContainer
var week_label: Label
var week_bar: ProgressBar
var perk_label: Label
var overlay: Control          # karartma + ortadaki panel
var summary_seen := false
var legend_seen := false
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

	overlay = ColorRect.new()
	overlay.color = Color(0, 0, 0, 0.4)
	overlay.z_index = 10          # ipucu ve açık yapı menüsünün üstünde
	overlay.visible = false
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(overlay)
	var center = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.offset_left = 60       # davet ekranı hedef panelini ve hafta çubuğunu örtmesin
	center.offset_top = 104
	overlay.add_child(center)
	var panel = PanelContainer.new()
	UIStyle.panel(panel, 0.97)
	panel.get_theme_stylebox("panel").content_margin_bottom = 16
	center.add_child(panel)
	sum_box = VBoxContainer.new()
	sum_box.custom_minimum_size = Vector2(760, 0)
	sum_box.add_theme_constant_override("separation", 10)
	panel.add_child(sum_box)

	GameManager.week_ended.connect(_on_week_ended)
	refresh_hud()
	# özet açıkken kapatılmış kayıtta week_ended ilk karede yeniden gelir; akış oradan, özetle başlar
	var refires = not GameManager.week_pending and GameManager.week_time >= GameManager.WEEK_LENGTH
	if GameManager.week_flow_pending() and not refires:
		next_step.call_deferred()      # açılış bitmeden oyunu duraklatma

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

func _on_week_ended():
	summary_seen = false
	legend_seen = false
	GameManager.pick_perks()      # öneri özetle birlikte kayda girsin, kapat-aç yenisini çektirmesin
	next_step()

# Sıradaki ekranı kurar; bekleyen seçim kalmadıysa oyunu sürdürür
func next_step():
	for c in sum_box.get_children():
		c.hide()
		c.queue_free()
	refresh_hud()
	var gm = GameManager
	overlay.visible = true
	get_tree().paused = true
	if gm.week_pending and not summary_seen:
		show_summary()
	elif gm.week_pending and not legend_seen and crossed_target():
		show_legend()
	elif not gm.medal_offer.is_empty():
		show_medals()
	elif gm.week_pending:
		show_perks()
	elif not gm.feast_offers.is_empty():
		show_offers()
	else:
		overlay.visible = false
		get_tree().paused = false
		return
	UIStyle.sfx(self, "chime")

# 15 yıldız bu hafta mı aşıldı (özet açıkken kapatılırsa ekran yeniden gelsin)
func crossed_target() -> bool:
	var last = GameManager.feast_last
	var target = GameManager.FEAST_TARGET
	return last.get("ok", false) and GameManager.feast_stars >= target and GameManager.feast_stars - last["stars"] < target

func _btn(text: String, size: Vector2, on_press: Callable) -> Button:
	var b = Button.new()
	b.text = text
	UIStyle.button(b, 20)
	b.custom_minimum_size = size
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	UIStyle.hover_pop(b, 1.03)
	b.pressed.connect(on_press)
	return b

func _row(gap: int) -> HBoxContainer:
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", gap)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	sum_box.add_child(row)
	return row

func fame_text() -> String:
	return "Şöhret: %d/%d yıldız" % [mini(GameManager.feast_stars, GameManager.FEAST_TARGET), GameManager.FEAST_TARGET]

func show_summary():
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
	var last = GameManager.feast_last
	if not last.is_empty():
		if last["ok"]:
			var stars = Art.Stars.new(last["stars"], 64)
			sum_box.add_child(stars)
			sum_box.add_child(_lbl("Şölen dillere destan oldu! +%d yıldız, +%d itibar" % [last["stars"], last["stars"]], 24, UIStyle.GOLD_LIGHT))
		else:
			sum_box.add_child(_lbl("Şölen yetişmedi, bu kez yıldız gelmedi.", 24, UIStyle.GOLD_LIGHT))
			if "safety" in GameManager.medals:
				sum_box.add_child(_lbl("Cömert Sofra: altının yarısı geri geldi.", 20))
		sum_box.add_child(_lbl(fame_text(), 22))
	sum_box.add_child(_btn("Devam", Vector2(260, 60), func():
		summary_seen = true
		next_step()))

func show_legend():
	sum_box.add_child(Art.Stars.new(5, 72))
	sum_box.add_child(_lbl("Tavernan efsane oldu", 40, UIStyle.GOLD_LIGHT))
	sum_box.add_child(_lbl("%d yıldıza ulaştın. Artık herkes senin sofranı konuşuyor." % GameManager.FEAST_TARGET, 24))
	sum_box.add_child(_lbl("Hafta: %d   •   Verilen şölen: %d   •   Satılan bira: %d" % [GameManager.week, GameManager.feasts_done, GameManager.stats["beers_sold"]], 22))
	sum_box.add_child(_lbl("Tavernan açık kalıyor, istediğin kadar sürdürebilirsin.", 20))
	sum_box.add_child(_btn("Oynamaya devam et", Vector2(300, 64), func():
		legend_seen = true
		next_step()))

func show_medals():
	sum_box.add_child(_lbl("Bir nişan kazandın", 32, UIStyle.GOLD_LIGHT))
	sum_box.add_child(_lbl(fame_text() + ". Birini seç, etkisi hep sürer.", 22))
	var row = _row(16)
	for id in GameManager.medal_offer:
		var medal = GameManager.MEDALS[id]
		row.add_child(_btn("%s\n%s" % [medal["name"], medal["desc"]], Vector2(340, 150), func():
			GameManager.pick_medal(id)
			next_step()))

func show_perks():
	sum_box.add_child(_lbl("Gelecek hafta için bir avantaj seç", 32, UIStyle.GOLD_LIGHT))
	sum_box.add_child(_lbl("Bir hafta sürer; hediyeler hemen gelir.", 20))
	var row = _row(10)
	for id in GameManager.pick_perks():
		var perk = GameManager.PERKS[id]
		row.add_child(_btn("%s\n%s" % [perk["name"], perk["desc"]], Vector2(240, 120), func():
			GameManager.start_next_week(id)
			next_step()))

# ---------- şölen davetleri ----------
const FEAST_NAMES := {1: "Küçük şölen", 2: "Büyük şölen", 3: "Görkemli şölen"}

func show_offers():
	sum_box.add_child(_lbl("Şölen davetleri", 32, UIStyle.GOLD_LIGHT))
	sum_box.add_child(_lbl(fame_text() + ". Altını şimdi öde, bira ve malı hafta içinde ver.", 20))
	var row = _row(14)
	for i in GameManager.feast_offers.size():
		row.add_child(offer_card(i))
	var back = "altının yarısı geri gelir" if "safety" in GameManager.medals else "verdiklerin geri gelmez"
	sum_box.add_child(_lbl("Sofra hafta sonuna yetişmezse 1 itibar kaybedersin, %s." % back, 18))
	sum_box.add_child(_btn("Bu hafta şölen yok", Vector2(300, 52), func():
		GameManager.skip_feast()
		next_step()))

func offer_card(i: int) -> Control:
	var f = GameManager.feast_offers[i]
	var grand: bool = f["stars"] == 3
	var card = PanelContainer.new()
	card.custom_minimum_size = Vector2(312, 0)
	var style = UIStyle.box(UIStyle.WOOD_MID if grand else UIStyle.WOOD_DARK, UIStyle.GOLD_LIGHT if grand else UIStyle.GOLD, 16, 5 if grand else 2)
	if grand:      # altın parıltı
		style.shadow_color = Color(UIStyle.GOLD_LIGHT, 0.4)
		style.shadow_size = 12
		style.shadow_offset = Vector2.ZERO
	card.add_theme_stylebox_override("panel", style)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	card.add_child(v)
	v.add_child(Art.Stars.new(f["stars"], 64))
	v.add_child(_lbl(FEAST_NAMES.get(f["stars"], "Şölen"), 26, UIStyle.GOLD_LIGHT if grand else null))
	v.add_child(need_row("gold", f["gold"]))
	v.add_child(need_row("beer", f["beer"]))
	v.add_child(need_row(f["goods"], f["goods_total"]))
	var luck = HBoxContainer.new()
	luck.add_theme_constant_override("separation", 12)
	luck.add_child(Art.Token.new(f["lucky"], 52))
	var amount = 5 if "lucky" in GameManager.medals else GameManager.FEAST_LUCK_AMOUNT
	var l = _lbl("Uğurlu sayı: her gelişinde\n%d %s eksilir" % [amount, GameManager.RES_TR[f["goods"]]], 18)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	luck.add_child(l)
	v.add_child(luck)
	v.add_child(_lbl("Ödül: %d yıldız, %d itibar" % [f["stars"], f["stars"]], 20, UIStyle.GOLD_LIGHT))
	var b = _btn("Daveti kabul et", Vector2(270, 56), func():
		if GameManager.accept_feast(i):
			next_step())
	b.disabled = not GameManager.can_accept_feast(i)
	if b.disabled:
		b.text = "Altının yetmiyor"
	v.add_child(b)
	return card

# İkon + ihtiyaç; altında eldeki miktar ve yetip yetmediği. Altın hemen gerekir, ötekiler hafta içinde toplanır.
func need_row(res: String, need: int) -> Control:
	var have: int = GameManager.resources[res]
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.add_child(Art.icon(res, 52))
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	row.add_child(v)
	var top = Label.new()
	UIStyle.label(top, 24)
	top.text = "%d %s" % [need, GameManager.RES_TR[res]]
	v.add_child(top)
	var low = Label.new()
	UIStyle.label(low, 18)
	low.text = "Eldeki %d, " % have + ("yeter" if have >= need else "%d eksik" % (need - have))
	low.add_theme_color_override("font_color", Art.OK if have >= need else (Art.SHORT if res == "gold" else UIStyle.CREAM))
	v.add_child(low)
	return row
