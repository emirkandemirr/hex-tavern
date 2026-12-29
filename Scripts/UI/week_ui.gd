extends Control
# Hafta cetveli (kaynak kirişinin altında asılı: hafta no, ilerleyen güneş, aktif avantaj) + hafta sonu
# tabelası (oyunu duraklatır).
# Sıra: özet -> (15 yıldız) -> (Dört Köy Sofrası) -> (Han tamam) -> nişan -> avantaj -> şölen davetleri. Adım GameManager'ın durumundan çıkar,
# bu yüzden kapat-aç kalınan yerden sürer.

const UIStyle = preload("res://Scripts/UI/ui_style.gd")
const Art = preload("res://Scripts/UI/feast_art.gd")
const QuestUI = preload("res://Scripts/UI/quest_ui.gd")

var hud: PanelContainer
var week_label: Label
var week_bar: ProgressBar
var sun: TextureRect
var perk_name: Label
var perk_label: Label
var overlay: Control          # karartma + ortadaki panel
var center_box: CenterContainer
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
	UIStyle.panel(hud, "plank")
	hud.custom_minimum_size = Vector2(430, 0)
	hud.set_anchors_preset(Control.PRESET_CENTER_TOP)
	hud.grow_horizontal = Control.GROW_DIRECTION_BOTH
	hud.offset_top = 122
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	hud.add_child(v)
	var line = HBoxContainer.new()
	line.add_theme_constant_override("separation", 14)
	v.add_child(line)
	week_label = UIStyle.text("", 20, false, true)
	line.add_child(week_label)
	week_bar = ProgressBar.new()
	UIStyle.progress(week_bar)
	week_bar.set_meta("steps", 7)
	week_bar.max_value = GameManager.WEEK_LENGTH
	week_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	week_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(week_bar)
	sun = UIStyle.ornament("icon_sun", 40)
	week_bar.add_child(sun)
	perk_name = UIStyle.text("", 18, false, true)
	perk_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(perk_name)
	perk_label = UIStyle.text("", 18)
	perk_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(perk_label)
	for x in [26, -46]:      # iki zincirle kirişten sarkar
		var c = UIStyle.chain(30)
		c.position = Vector2(x if x > 0 else 0, 0)
		add_child(c)
		hud.resized.connect(func(): c.position = Vector2(hud.position.x + (x if x > 0 else hud.size.x + x), hud.position.y - 22))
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
	center_box = center
	overlay.add_child(center)
	var panel = PanelContainer.new()
	UIStyle.panel(panel, "sign")
	center.add_child(panel)
	sum_box = VBoxContainer.new()
	sum_box.custom_minimum_size = Vector2(700, 0)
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
	week_label.text = "Hafta %d" % GameManager.week + " · " + GameManager.seasons.title()
	hud.tooltip_text = (GameManager.seasons.words() + "\n" + GameManager.happenings.now_words()).strip_edges()
	var desc = p["desc"] if p else ""
	if perk_label.text != desc:
		perk_label.text = desc
		perk_name.text = p["name"] if p else ""
		hud.reset_size()      # avantaj bitince cetvel eski boyuna dönsün
	# hafta sonu tabelası açıkken yalnız cetvel kalır, üst üste binmesinler
	var show_perk = desc != "" and not overlay.visible
	if perk_label.visible != show_perk:
		perk_label.visible = show_perk
		perk_name.visible = show_perk
		hud.reset_size()
	week_bar.value = GameManager.week_time
	sun.position = Vector2(lerpf(4.0, week_bar.size.x - 44.0, GameManager.week_progress()), (week_bar.size.y - 40.0) / 2.0)

func _process(delta):
	acc += delta
	if acc < 0.25:
		return
	acc = 0.0
	refresh_hud()

func _lbl(text: String, size: int, bold := false) -> Label:
	var l = UIStyle.text(text, size, false, bold)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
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
	var gm = GameManager
	overlay.visible = true
	center_box.offset_top = 104 + 46 * UIStyle.small
	refresh_hud()
	get_tree().paused = true
	if gm.week_pending and not summary_seen:
		show_summary()
	elif gm.week_pending and not legend_seen and crossed_target():
		show_legend()
	elif gm.week_pending and gm.army.all_friends() and not gm.army.sofra:
		show_sofra()
	elif gm.week_pending and gm.inns.cheer_due():
		show_inn_done()
	elif gm.week_pending and gm.house_due():
		show_house()
	elif not gm.medal_offer.is_empty():
		show_medals()
	elif gm.week_pending:
		show_perks()
	elif not gm.feast_offers.is_empty():
		show_offers()
	else:
		overlay.visible = false
		refresh_hud()
		get_tree().paused = false
		return
	UIStyle.sfx(self, "chime")

# 15 yıldız bu hafta mı aşıldı (özet açıkken kapatılırsa ekran yeniden gelsin)
func crossed_target() -> bool:
	var last = GameManager.feast_last
	var target = GameManager.FEAST_TARGET
	return last.get("ok", false) and GameManager.feast_stars >= target and GameManager.feast_stars - last["stars"] < target

func _btn(text: String, size: Vector2, on_press: Callable, kind := "btn") -> Button:
	var b = Button.new()
	b.text = text
	UIStyle.button(b, 20, kind)
	b.custom_minimum_size = size
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(on_press)
	return b

# Ahşap plaka: üstte resim, altında ad, en altta açıklama
func _plaque(name_: String, desc: String, pic: Control, width: float, on_press: Callable) -> Button:
	var b = Button.new()
	b.text = name_
	UIStyle.button(b, 21, "card", Vector4(16, 92, 18, 78 + 12 * UIStyle.small))
	b.custom_minimum_size = Vector2(width, 208 + 18 * UIStyle.small)
	b.pressed.connect(on_press)
	pic.set_anchors_preset(Control.PRESET_TOP_LEFT)
	UIStyle.inside(b, pic, Rect2(width / 2.0 - 36, 18, 72, 72))
	var l = UIStyle.text("", 18, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.text = desc.replace(", ", ",\n")
	UIStyle.inside(b, l, Rect2(18, 128 + 6 * UIStyle.small, width - 38, 60))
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
	sum_box.add_child(_lbl("Hafta %d tamamlandı" % GameManager.week, 34, true))
	var rep_d = GameManager.reputation - ws["rep_start"]
	var grid = GridContainer.new()
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 4)
	sum_box.add_child(grid)
	for r in [["gold", "Kazanılan altın", str(ws["gold"])], ["grill", "Sunulan porsiyon", str(ws["served"])],
			["slip", "Memnun masa", str(ws["orders"])], ["lost", "Kalkıp giden masa", str(ws["failed"])],
			["tavern", "İtibar", "%d (%s%d)" % [GameManager.reputation, "+" if rep_d >= 0 else "", rep_d]]] \
			+ ([["dice_tower", "Zar jetonlarının getirdiği", str(ws["tokens"])]] if GameManager.placed_tokens > 0 else []):
		grid.add_child(Art.Slip.new(r[0] == "lost") if r[0] in ["slip", "lost"] else UIStyle.icon(r[0], 36))
		var l = UIStyle.text(r[1], 22)
		l.custom_minimum_size.x = 260
		grid.add_child(l)
		var n = UIStyle.text(r[2], 22, false, true)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		n.custom_minimum_size.x = 90
		grid.add_child(n)
	var last = GameManager.feast_last
	if not last.is_empty():
		if last["ok"]:
			sum_box.add_child(Art.stars(last["stars"], 66))
			sum_box.add_child(_lbl("Şölen dillere destan oldu! +%d yıldız, +%d itibar" % [last["stars"], last["stars"]], 24, true))
		else:
			sum_box.add_child(_lbl("Şölen yetişmedi, bu kez yıldız gelmedi.", 24, true))
			if "safety" in GameManager.medals:
				sum_box.add_child(_lbl("Cömert Sofra: altının yarısı geri geldi.", 20))
		sum_box.add_child(_lbl(fame_text(), 22))
	if not GameManager.quest_last.is_empty():
		sum_box.add_child(QuestUI.result_line(GameManager.quest_last))
	if GameManager.inns.last != "":
		sum_box.add_child(_lbl(GameManager.inns.last, 22, true))
	var ahead: String = GameManager.seasons.forecast()
	if ahead != "":
		sum_box.add_child(_lbl(ahead, 22, true))
	var teller: Array = GameManager.stories.state.keys().filter(GameManager.stories.ready)
	if not teller.is_empty():      # merak: sıradaki hikâye ne zaman
		var n: int = GameManager.quest_next - GameManager.week
		sum_box.add_child(_lbl("%s %s bir haberle gelecek." % [GameManager.GuestLines.GUESTS[teller[0]]["name"], "gelecek hafta" if n <= 1 else "%d hafta sonra" % n], 20))
	sum_box.add_child(_btn("Devam", Vector2(260, 64), func():
		summary_seen = true
		next_step(), "btn_main"))

func show_legend():
	sum_box.add_child(Art.stars(5, 78))
	sum_box.add_child(_lbl("Tavernan efsane oldu", 42, true))
	sum_box.add_child(_lbl("%d yıldıza ulaştın. Artık herkes senin sofranı konuşuyor." % GameManager.FEAST_TARGET, 24))
	sum_box.add_child(_lbl("%d haftada %d şölen verdin, %d porsiyon sundun." % [GameManager.week, GameManager.feasts_done, GameManager.stats["served"]], 22))
	sum_box.add_child(_lbl("Tavernan açık kalıyor, istediğin kadar sürdürebilirsin.", 20))
	sum_box.add_child(_btn("Oynamaya devam et", Vector2(300, 64), func():
		legend_seen = true
		next_step(), "btn_main"))

# İkinci bitiş: üç köy de dost. Düğmeye basılana dek kayıtta bekler.
func show_sofra():
	var gm = GameManager
	var row = _row(20)
	for id in gm.army.VILLAGES:
		row.add_child(QuestUI.Portrait.new(gm.army.info(id)["model"], 120))
	sum_box.add_child(_lbl("Dört Köy Sofrası", 42, true))
	sum_box.add_child(_lbl("Taşkale, Kuruçay ve Yedikuyu bu akşam senin tavernanda, aynı masada.", 24))
	sum_box.add_child(_lbl("Kuruçay hesabı ödünç yazdırdı, Yedikuyu zarla ödemek istedi, Taşkale masanın sağlamlığını övdü.", 22))
	sum_box.add_child(_lbl("%d haftada üç komşuyu dost ettin. Flamaları tavernanın içinde, duvar eşyalarında seni bekliyor." % gm.week, 20))
	sum_box.add_child(_btn("Oynamaya devam et", Vector2(300, 64), func():
		gm.army.sofra = true
		gm.mark("sofra")
		gm.inns.sofra_done()
		gm.army.changed.emit()
		next_step(), "btn_main"))

# Son bitiş: hedef zinciri de katlar da tamam. Sofra gibi, düğmeye basılana dek bekler.
func show_house():
	var gm = GameManager
	var i = gm.interior
	var row = _row(20)
	for id in ["a", "b", "c"]:
		row.add_child(QuestUI.Portrait.new("char_guest_%s" % id, 120))
	sum_box.add_child(_lbl("Mahzenden çatıya", 42, true))
	sum_box.add_child(_lbl("Altta şarap yıllanıyor, üstte konaklar uyuyor, arada koca bir salon gülüyor.", 24))
	sum_box.add_child(_lbl("Bir zamanlar yol kenarında birkaç masan vardı. Şimdi yolcular şehri senin hanınla tarif ediyor.", 22))
	var count := func(ids): return i.items.filter(func(x): return x["id"] in ids).size()
	sum_box.add_child(_lbl("%d haftada kurdun: %d masa, %d misafir odası, %d mahzen fıçısı." % [gm.week, count.call(i.TABLES), i.lodges().size(), count.call([i.VAT])], 20))
	sum_box.add_child(_lbl("Bütün hedefler tamam. Tavernan açık kalıyor, istediğin kadar sürdürebilirsin.", 20))
	sum_box.add_child(_btn("Oynamaya devam et", Vector2(300, 64), func():
		gm.mark("han_tamam")
		next_step(), "btn_main"))

# Hanın amacı tuttu. Yol Hanı'nınki Dört Köy Sofrası.
func show_inn_done():
	var inns = GameManager.inns
	var words: Array = {
		"borc": ["Borç kapandı", "Alacaklı defteri kapattı, bir bira içti, parasını da ödedi. Han artık senin.",
			"%d haftada kapattın%s." % [inns.won, ", ilk yıl bitmeden" if inns.won <= inns.YEAR else ". Geç oldu ama temiz oldu"]],
		"dag": ["Dağın şehri", "Yamaçta tek bir han vardı. Şimdi üç kol surun arkasında koca bir şehir duruyor.", "%d haftada kurdun." % inns.won],
		"liman": ["Limanın hanı", "Tüccar artık önce senin kapını çalıyor, sonra rıhtıma uğruyor.", "%d haftada %s altınlık mal sattın." % [inns.won, inns.money(inns.sold)]],
	}[inns.now]
	sum_box.add_child(_lbl(words[0], 42, true))
	sum_box.add_child(_lbl(words[1], 24))
	sum_box.add_child(_lbl(words[2], 22))
	sum_box.add_child(_lbl("En iyi sonucun: %d hafta. Tavernan açık kalıyor, istediğin kadar sürdürebilirsin." % int(inns.done[inns.now]), 20))
	sum_box.add_child(_btn("Oynamaya devam et", Vector2(300, 64), func():
		inns.cheered = true
		next_step(), "btn_main"))

func show_medals():
	sum_box.add_child(_lbl("Bir nişan kazandın", 34, true))
	sum_box.add_child(_lbl(fame_text() + ". Birini seç, etkisi hep sürer.", 22))
	var row = _row(16)
	for id in GameManager.medal_offer:
		var medal = GameManager.MEDALS[id]
		var pic = {"seven": func(): return Art.Token.new(7, 72), "lucky": func(): return Art.Token.new(6, 72),
			"loyal": func(): return UIStyle.icon("beer", 72)}.get(id, func(): return UIStyle.icon("gold", 72)).call()
		row.add_child(_plaque(medal["name"], medal["desc"], pic, 320, func():
			GameManager.pick_medal(id)
			next_step()))

func show_perks():
	sum_box.add_child(_lbl("Gelecek hafta için bir avantaj seç", 34, true))
	sum_box.add_child(_lbl("Bir hafta sürer; hediyeler hemen gelir.", 20))
	var row = _row(12)
	for id in GameManager.pick_perks():
		var perk = GameManager.PERKS[id]
		var pic = UIStyle.icon({"crowd": "beer", "bounty": "dice_tower", "gift": "gold", "fame": "tavern"}.get(id, "wheat"), 72)
		if id == "patient" and UIStyle.part("icon_sun") != null:
			pic = UIStyle.ornament("icon_sun", 72)
		row.add_child(_plaque(perk["name"], perk["desc"], pic, 252, func():
			GameManager.start_next_week(id)
			next_step()))

	if GameManager.quests_open():
		sum_box.add_child(QuestUI.reroll_row(GameManager.favors, _reroll))

func _reroll():
	GameManager.reroll()
	next_step()

# ---------- şölen davetleri ----------
const FEAST_NAMES := {1: "Küçük şölen", 2: "Büyük şölen", 3: "Görkemli şölen"}

func show_offers():
	sum_box.add_child(_lbl("Şölen davetleri", 34, true))
	sum_box.add_child(_lbl(fame_text() + ". Altını şimdi öde. Malı o hafta topla, depodaki eski mal sayılmaz.", 20))
	var row = _row(14)
	var best := -1      # kırmızı düğme yalnız parası yeten en büyük davette
	for i in GameManager.feast_offers.size():
		if GameManager.can_accept_feast(i):
			best = i
	for i in GameManager.feast_offers.size():
		row.add_child(offer_card(i, i == best))
	var back = "altının yarısı geri gelir" if "safety" in GameManager.medals else "verdiklerin geri gelmez"
	sum_box.add_child(_lbl("Sofra hafta sonuna yetişmezse 1 itibar kaybedersin, %s." % back, 18))
	var none = _btn("Bu hafta şölen yok", Vector2(300, 52), func():
		GameManager.skip_feast()
		next_step())
	sum_box.add_child(QuestUI.reroll_row(GameManager.favors, _reroll, none) if GameManager.quests_open() else none)

func offer_card(i: int, main_choice: bool) -> Control:
	var f = GameManager.feast_offers[i]
	var grand: bool = f["stars"] == 3
	var card = PanelContainer.new()
	card.custom_minimum_size = Vector2(364 if grand else 296, 0)
	UIStyle.panel(card, "invite_grand" if grand else "invite")
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	card.add_child(v)
	v.add_child(Art.stars(f["stars"], 60 if grand else 58))
	var t = UIStyle.text(FEAST_NAMES.get(f["stars"], "Şölen"), 30 if grand else 25, true, true)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var needs = VBoxContainer.new()
	needs.add_theme_constant_override("separation", 6)
	needs.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(needs)
	needs.add_child(need_row("gold", f["gold"]))
	needs.add_child(need_row("beer", f["beer"]))
	needs.add_child(need_row(f["goods"], f["goods_total"], true))
	var luck = HBoxContainer.new()
	luck.add_theme_constant_override("separation", 12)
	luck.add_child(Art.Token.new(f["lucky"], 54 + 6 * UIStyle.small))
	var amount = GameManager.luck_of(f)
	luck.add_child(UIStyle.text("gelince ihtiyaç\n%d %s azalır" % [amount, GameManager.RES_TR[f["goods"]]], 18, true))
	needs.add_child(luck)
	var foot = HBoxContainer.new()
	foot.alignment = BoxContainer.ALIGNMENT_CENTER
	foot.size_flags_vertical = Control.SIZE_EXPAND | Control.SIZE_SHRINK_END
	v.add_child(foot)
	var b = _btn("Daveti kabul et", Vector2(196 + 26 * UIStyle.small, 60), func():
		if GameManager.accept_feast(i):
			next_step(), "btn_main" if main_choice else "btn")
	b.disabled = not GameManager.can_accept_feast(i)
	if b.disabled:
		b.text = "Altının yetmiyor"
	foot.add_child(b)
	# mühür davetiyenin üst köşesine basılı; büyüğünde iki tane
	for side in ([0, 1] if grand else [1]):
		var s = UIStyle.ornament("seal", 56)
		card.add_child(s)
		s.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN if side == 0 else Control.SIZE_SHRINK_END
		s.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	return card

# İkon + ihtiyaç; altında eldeki miktar ve yetip yetmediği. Altın hemen gerekir, ötekiler hafta içinde toplanır.
func need_row(res: String, need: int, fresh := false) -> Control:      # fresh: depodaki sayılmaz
	var have: int = GameManager.resources[res]
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.add_child(UIStyle.icon(res, 50))
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", -4)
	row.add_child(v)
	v.add_child(UIStyle.text("%d %s" % [need, GameManager.RES_TR[res]], 24, true, true))
	var low = UIStyle.text("Eldeki %d, " % have + ("yeter" if have >= need else "%d eksik" % (need - have)), 18, true)
	if fresh:
		var best := 0
		for w in GameManager.form:
			best = maxi(best, w[res])
		low.text = "En iyi haftan: %d" % best if best > 0 else "bu hafta toplanacak"
		have = 0
	low.add_theme_color_override("font_color", UIStyle.GREEN if have >= need else (UIStyle.RED if res == "gold" else UIStyle.INK))
	v.add_child(low)
	return row
