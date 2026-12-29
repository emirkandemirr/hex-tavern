extends Control
# Bildirimler ve bir kerelik ipuçları (alt orta, haritanın ön kenarında; yapı menüsü açıkken menünün üstünde). Her yerden:
#   get_tree().call_group("tips", "notify", "metin", "hata")   tür: bilgi | iyi | hata
#   get_tree().call_group("tips", "tip", "siparis")            TIPS'teki ipucu; kayıt boyunca bir kez
# Oyun duraklayınca süreler de durur. Hafta sonu ekranları açıkken gizlenir.

const UIStyle = preload("res://Scripts/UI/ui_style.gd")
const NOTIFY_TIME = 3.0
const TIP_TIME = 12.0
const FADE = 0.2
const EDGE = 12.0          # ekran altına ve menüye boşluk
const MAX_ITEMS = 3        # ekrandaki dahil
const TIPS = {
	"gezinme": "Tavernanın içinde de W A S D ile gez, fare tekerleğiyle yaklaş ve uzaklaş.",
	"hosgeldin": "Hoş geldin! Çiftçi buğday getirir, taverna bira yapar, müşteri masada ister.",
	"kamera": "Haritayı W A S D ile gez, fare tekerleğiyle yakınlaş.",
	"siparis": "İlk masan sipariş verdi. Soldaki fişe bas ya da işçi menüsünden garson al, o götürsün. Geç kalırsan kalkar, itibarın düşer.",
	"masa": "Çok masa, çok müşteri. Tavernaya tıkla, Döşe ve büyüt düğmesinden yeni masa koy.",
	"yemek": "Haritanın kenarında göl ve av izi var. O bölgeyi aç, balıkçı ya da avcı al: menüye yemek eklenir.",
	"tukendi": "Bu kaynak tükendi. 3 saniyede yenilenir, işçin bekleyip geri döner.",
	"uzum": "Üzüm fıçıda bekleyip şarap olur. Taverna seviyesi 3 olunca Döşe ve büyüt, Odalar: kiler aç, fıçı istifi koy.",
	"koy": "Yolcular köy kurmak istiyor. Soldaki Köy düğmesine bas: yol döşe, üç ev kur, kuruluş şöleni ver.",
	"buyut": "Salonu büyütmek için sağ alttaki Döşe ve büyüt düğmesine bas.",
	"aksam": "Akşam oldu. İşçiler tavernaya döner, müşteri kalabalıklaşır.",
	"hafta": "Gün bitiyor. Akşam hesap görülecek ve gelecek hafta için bir avantaj seçeceksin.",
}

var panel: PanelContainer
var label: Label
var current := {}          # {text, kind, id, left}
var queue: Array = []
var last_goal := 0

func _ready():
	name = "Tips"
	add_to_group("tips")
	process_mode = Node.PROCESS_MODE_ALWAYS      # duraklayınca da gizlenebilsin
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel = PanelContainer.new()
	UIStyle.panel(panel, "parchment")
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.custom_minimum_size = Vector2(700, 70)
	panel.modulate.a = 0.0
	panel.visible = false
	label = Label.new()
	UIStyle.ink(label, 20)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.custom_minimum_size = Vector2(660, 0)
	panel.add_child(label)
	add_child(panel)
	last_goal = GameManager.goal_index
	GameManager.goal_changed.connect(_on_goal)
	GameManager.order_event.connect(_on_order)
	GameManager.resource_changed.connect(func(type, _n): if type == "grape" and GameManager.interior.stacks() == 0: tip("uzum"))

func notify(metin: String, tur := "bilgi"):
	# aynı metin görünürken veya sıradayken yinelenmez, yalnız süresi tazelenir
	if current.get("text", "") == metin:
		current["left"] = NOTIFY_TIME
		return
	if queue.any(func(q): return q["text"] == metin):
		return
	if tur == "hata":           # az önceki tıklamanın cevabı: beklemez, uzun söz uzun durur
		if not current.is_empty() and current["kind"] != "hata":
			queue.push_front(current)
		current = {}
		queue.push_front({"text": metin, "kind": tur, "id": "", "left": maxf(NOTIFY_TIME, metin.length() / 14.0)})
		_next()
		_trim()
		return
	var at := 0                 # bekleyen bildirimlerin arkasına, ipuçlarının önüne
	while at < queue.size() and queue[at]["id"] == "": at += 1
	queue.insert(at, {"text": metin, "kind": tur, "id": "", "left": NOTIFY_TIME})
	if current.get("id", "") != "":
		queue.insert(at + 1, current)   # ipucu bekler, bildirimden sonra kalan süresiyle döner
		current = {}
	_trim()
	if current.is_empty(): _next()

func tip(id: String):
	if not TIPS.has(id) or GameManager.tips_seen.has("*") or GameManager.tips_seen.has(id): return
	if queue.any(func(q): return q["id"] == id): return
	queue.append({"text": TIPS[id], "kind": "bilgi", "id": id, "left": TIP_TIME})
	_trim()
	if current.is_empty(): _next()

# Sürüm değişince bir kez, eski kayda: ipuçları kapalı olsa da görünür
func news(metin: String):
	queue.append({"text": metin, "kind": "bilgi", "id": "news", "left": TIP_TIME})
	if current.is_empty() and label != null: _next()

# Fazlası: önce en eski bekleyen bildirim, yoksa en son gelen ipucu düşer (ipucu görülmüş sayılmaz)
func _trim():
	while queue.size() + (0 if current.is_empty() else 1) > MAX_ITEMS:
		if queue[0]["id"] == "" and queue.size() > 1 and queue[1]["id"] == "": queue.pop_front()
		else:
			var at := queue.size() - 1      # haber düşmez: bir kez söylenir, bir daha gelmez
			while at >= 0 and queue[at]["id"] == "news": at -= 1
			if at < 0: return
			queue.remove_at(at)

func _next():
	if queue.is_empty():
		current = {}
		return
	current = queue.pop_front()
	if TIPS.has(current["id"]): GameManager.tips_seen[current["id"]] = true
	label.text = ("! " if current["kind"] == "hata" else "") + current["text"]
	if current["kind"] == "bilgi": label.remove_theme_font_override("font")
	else: UIStyle.title(label)      # renkli yazı kalın, parşömende okunsun
	label.add_theme_color_override("font_color", {"iyi": UIStyle.GREEN, "hata": UIStyle.RED}.get(current["kind"], UIStyle.INK))
	label.custom_minimum_size.x = 660 + 110 * UIStyle.small
	panel.custom_minimum_size.x = 700 + 110 * UIStyle.small
	panel.reset_size()

func _process(delta: float):
	if get_tree().paused and not get_tree().current_scene.get("reader"):
		if GameManager.week_flow_pending(): panel.visible = false
		return
	if GameManager.is_evening(): tip("aksam")
	if GameManager.week == 1 and GameManager.week_progress() >= 0.8: tip("hafta")
	if not current.is_empty():
		current["left"] -= delta
		# arkada bildirim bekliyorsa öndeki en çok 1,2 sn durur
		var hurry: bool = current["id"] == "" and current["kind"] != "hata" and not queue.is_empty() and queue[0]["id"] == ""
		if current["left"] <= (NOTIFY_TIME - 1.2 if hurry else 0.0):
			var ended: String = current["id"]
			current = {}
			if ended == "hosgeldin": tip("kamera")
			if current.is_empty(): _next()
	elif not queue.is_empty(): _next()      # açılışta, etiket kurulmadan gelen haber
	var show_ := 0.0 if current.is_empty() else 1.0
	panel.modulate.a = move_toward(panel.modulate.a, show_, delta / FADE)
	panel.visible = panel.modulate.a > 0.0
	# kaydırmalı etiket yüksekliğini ancak genişliğini alınca bilir: panel her karede içeriğine iner
	if panel.visible:
		if panel.size.y > panel.get_combined_minimum_size().y: panel.reset_size()
		var bottom := size.y
		for shelf in ["menu_shelf", "worker_shelf"]:
			var menu = get_tree().current_scene.get(shelf)
			if menu != null and menu.is_visible_in_tree(): bottom = minf(bottom, menu.global_position.y)
		panel.position = Vector2((size.x - panel.size.x) / 2.0, bottom - EDGE - panel.size.y).round()

func _on_goal():
	var names := []
	for i in range(last_goal, GameManager.goal_index): names.append(GameManager.GOALS[i]["text"])
	last_goal = GameManager.goal_index
	if not names.is_empty(): notify("Hedef tamam: " + ", ".join(names), "iyi")

func _on_order(kind: String, order: Dictionary):
	if kind == "new": tip("siparis")
	if kind == "done" and GameManager.stats["orders_done"] >= 4 and GameManager.interior.order_tables().size() <= 2: tip("masa")
	if kind == "done" and GameManager.stats["orders_done"] >= 12 and GameManager.menu == ["beer"]: tip("yemek")
