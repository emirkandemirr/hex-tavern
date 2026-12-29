extends PanelContainer
# Hikâye sayfası: oyunun altı bölümü, hangisinde olduğun, bu bölümde ne kaldığı ve misafirlerin kendi hikâyeleri.
# "Hikâye" düğmesi açar; yeni bölüm başlayınca bir kez kendiliğinden açılır. Açıkken zaman durur (main.read_time). Kural yok, yalnız gösterir.

const UIStyle = preload("res://Scripts/UI/ui_style.gd")
const Lines = preload("res://Scripts/Managers/guest_lines.gd")
# part: GameManager.PATH bölümü; ilki ilk hedefler (GOALS)
const CHAPTERS := [
	{"part": "Han", "name": "Yol kenarındaki taverna",
		"text": "Sisin ortasında küçük bir tavernan var. Yoldan geçen az, masalar boş. Önce işçi al, bira yap ve müşterilerini ağırla."},
	{"part": "Köy", "name": "İlk komşular",
		"text": "Tavernanın adı duyuldu. Yolcular artık geçip gitmek istemiyor, yanına yerleşmek istiyor. Onlara yol ve ev yap. Burası bir köy olsun."},
	{"part": "Kasaba", "name": "Pazar kuruluyor",
		"text": "Köyüne yeni aileler geliyor. Herkes alışveriş edecek bir yer arıyor. Pazarı kur, evleri çoğalt ve köyünü kasabaya dönüştür."},
	{"part": "Şehir", "name": "Komşular seni fark etti",
		"text": "Kasaban büyüdü. Çevredeki köyler seni merak ediyor ve elçi yolluyor. Mahalleler kur, evleri çoğalt ve kasabanı şehre dönüştür."},
	{"part": "Sofra", "name": "Dört köyün sofrası",
		"text": "Artık bir şehrin var. Önce onu kapı ve surlarla koru. Sonra üç komşu köyle dost ol. Sonunda dört köy aynı sofraya otursun."},
	{"part": "Katlar", "name": "Mahzenden çatıya",
		"text": "Dostların uzaktan seni görmeye geliyor. Hepsine yer gerek. Her şeyin başladığı tavernayı mahzenden çatıya kadar büyüt."},
]

var main: Node
var btn: Button              # sağ üstte, "Ana menü"nün altında
var box: VBoxContainer
var auto := false            # yeni bölüm kendiliğinden açılır; testte ve betikte kapalı


func setup(p_main: Node):
	main = p_main


func _ready():
	process_mode = PROCESS_MODE_ALWAYS
	auto = get_tree().get_script() == null and DisplayServer.get_name() != "headless"
	UIStyle.panel(self, "sign")
	visible = false
	z_index = 15
	visibility_changed.connect(func(): main.read_time(self, toggle))
	box = VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	add_child(box)
	btn = Button.new()
	btn.text = "Hikâye"
	UIStyle.button(btn, 20)
	btn.pressed.connect(func():
		if not get_tree().paused and not GameManager.week_flow_pending(): toggle())


static func goals(i: int) -> Array:
	return GameManager.GOALS if i == 0 else GameManager.PATH.filter(func(p): return p["part"] == CHAPTERS[i]["part"])


static func met(i: int, k: int) -> bool:
	return GameManager.goal_index > k if i == 0 else GameManager.path_met(goals(i)[k])


# Şimdiki bölüm; hepsi bittiyse CHAPTERS.size()
static func now() -> int:
	if not GameManager.goals_done():
		return 0
	var next: Dictionary = GameManager.path_next()
	for i in CHAPTERS.size():
		if CHAPTERS[i]["part"] == next.get("part", ""):
			return i
	return CHAPTERS.size()


func toggle():
	if not visible:
		for b in [main.menu_board, main.village_board, main.trader_panel, main.army_board, main.event_panel]:
			if b.visible: b.toggle()
		_build()
	visible = not visible
	UIStyle.sfx(self, "collect", -10.0)


func _build():
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()
	var at := now()
	var head := HBoxContainer.new()
	box.add_child(head)
	var title := UIStyle.text("Tavernanın hikâyesi", 30, false, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var close := Button.new()
	close.text = "Devam et"
	UIStyle.button(close, 20, "btn_main")
	close.pressed.connect(toggle)
	head.add_child(close)
	for i in CHAPTERS.size():
		box.add_child(_chapter(i, at))
	if at >= CHAPTERS.size():
		box.add_child(UIStyle.text("Hikâyenin sonuna geldin. Tavernan istediğin kadar açık kalabilir.", 20))
	box.add_child(UIStyle.text("Misafirlerin hikâyeleri", 22, false, true))
	for by in Lines.STORIES:
		var s = GameManager.stories
		var done: int = s.state[by]["done"]
		var word := "%d/%d bölüm bitti" % [done, s.CHAPTERS]
		if s.finished(by):
			word = "tamamlandı"
		elif s.state[by]["on"]:
			word = "%d. bölüm sürüyor. %s" % [done + 1, s.terms(s.offer_id(by))["condition"]]
		elif done == 0 and not s.ready(by):
			word = "%s bir isteğini yerine getirince başlar" % {"promise": "Nazmi'nin", "rival": "Kadir'in", "dice": "Rıza'nın"}[by]
		else:
			word += ". Bir sonraki gelişinde devam eder"
		box.add_child(_wide("%s, %s: %s." % [Lines.GUESTS[by]["name"], Lines.STORIES[by]["title"], word.trim_suffix(".")], 18, false))
	reset_size()


func _wide(text: String, size_: int, ink := true, bold := false) -> Label:
	var l := UIStyle.text(text, size_, ink, bold)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 860
	return l


func _chapter(i: int, at: int) -> Control:
	var c: Dictionary = CHAPTERS[i]
	var list := goals(i)
	var left := range(list.size()).filter(func(k): return not met(i, k))
	var slip := PanelContainer.new()
	UIStyle.panel(slip, "slip")
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	slip.add_child(v)
	var row := HBoxContainer.new()
	v.add_child(row)
	var name_ := UIStyle.text("%d. %s" % [i + 1, c["name"]], 22 if i == at else 20, true, true)
	name_.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name_)
	var state := UIStyle.text("Tamam" if left.is_empty() else ("Şimdi buradasın" if i == at else ("Sırada" if i > at else "Kaldı: " + list[left[0]]["text"])), 18, true, true)
	if left.is_empty(): state.add_theme_color_override("font_color", UIStyle.GREEN)
	elif i == at: state.add_theme_color_override("font_color", UIStyle.RED)
	row.add_child(state)
	if i == at:
		v.add_child(_wide(c["text"], 20))
		var done := range(list.size()).filter(func(k): return met(i, k)).map(func(k): return list[k]["text"])
		if not done.is_empty():
			v.add_child(_wide("Bitti: " + ", ".join(done) + ".", 18))
		if not left.is_empty():
			v.add_child(_wide("Kaldı: " + ", ".join(left.map(func(k): return list[k]["text"])) + ".", 18, true, true))
	elif i > at and not left.is_empty():
		slip.modulate.a = 0.6
	return slip


func _process(_dt: float):
	btn.visible = not main.inside
	if visible:
		position = ((get_viewport().get_visible_rect().size - size) / 2.0).round()
		return
	if not auto or main.title_screen == null or main.title_screen.visible or main.win_panel.visible or main.title_screen.busy():
		return
	var at := now()
	if at < CHAPTERS.size() and not GameManager.stats["marks"].has("bolum_%d" % at):
		GameManager.mark("bolum_%d" % at)
		toggle()


func _unhandled_key_input(event: InputEvent):
	if visible and event.is_action_pressed("ui_cancel"):
		toggle()
		get_viewport().set_input_as_handled()
