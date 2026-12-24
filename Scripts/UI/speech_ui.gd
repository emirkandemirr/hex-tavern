extends Node
# Misafirin başındaki konuşma balonu. Aynı anda tek balon; karakteri izler, ekrandan taşmaz, panelin
# altında kalacaksa görünmez. Alan ve sinyaller: studio/tasarim/gorev_arayuz_sozlesmesi.md

const UIStyle = preload("res://Scripts/UI/ui_style.gd")
const HOLD := 3.5              # sözün ekranda kalma süresi (sn)
const FADE := 0.15
const GAP := Vector2(20.0, 35.0)   # sıradan iki söz arası (sn)
const MEMORY := 8              # son bu kadar sıradan söz yinelenmez
const HEAD := 22.0             # karakter düğümünden başının üstüne, dünya pikseli
const WRAP := 330.0
const EDGE := 12.0
const TAIL := 18.0             # balonun ucu, karaktere doğru

var main: Node
var source: Object = null      # speech_lines() ve speech_guests() sahibi; yoksa sıradan söz çıkmaz
var quest_ui: Node = null      # kartı açıkken sıradan söz çıkmaz
var bubble: PanelContainer
var line: Label
var note: Label
var tail: Control
var who: Node = null           # dışarıda Node2D; içeride müşterinin Node3D gövdesi ya da görev misafirinin düğümü
var talking := false           # who silinince null görünür, bu yüzden ayrı tutulur
var urgent := false            # görev misafirinin sözü
var left := 0.0
var shown := false             # balon şu an görünür yerde mi
var settled := Vector2.ZERO    # yazının boyu bir kare sonra kesinleşir
var shift := 0.0               # panelden kaçmak için yana kayma, balon eninin katı
var wait := 0.0
var queue: Array[Dictionary] = []
var recent: Array[String] = []
var last_of := {}              # anahtar -> o anahtarın son sözü


func setup(p_main: Node):
	main = p_main


func _ready():
	process_priority = 101      # karakter yürüdükten sonra
	wait = randf_range(GAP.x, GAP.y)
	bubble = PanelContainer.new()
	UIStyle.panel(bubble, "slip")
	bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bubble.visible = false
	bubble.set_meta("floating", true)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bubble.add_child(v)
	line = UIStyle.text("", 20, true)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(line)
	note = UIStyle.text("", 20, true, true)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(note)
	tail = Control.new()
	tail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tail.draw.connect(_draw_tail)
	var layer: CanvasLayer = main.get_node("CanvasLayer")
	layer.add_child(bubble)
	layer.move_child(bubble, 0)      # paneller üstte kalsın
	layer.add_child(tail)
	layer.move_child(tail, 1)
	tail.visible = false


# ---------- dışarıdan çağrılan ----------
# Görev misafirinin sözü: sıradan sözün yerine geçer, başka görev sözü sürüyorsa sıraya girer.
# result: {"text": "Görev tamam: +1 hatır", "ok": true} veya boş
func say(guest: Node, text: String, result := {}):
	var item := {"guest": guest, "text": text, "result": result}
	if talking and urgent:
		queue.append(item)
	else:
		_open(item, true)


# Sözlerden rastgele biri; aynı anahtarın bir önceki sözü gelmez
func say_any(guest: Node, key: String, lines: Array, result := {}):
	if lines.is_empty():
		return
	var pool := lines.filter(func(l): return l != last_of.get(key, ""))
	var text: String = (lines if pool.is_empty() else pool).pick_random()
	last_of[key] = text
	say(guest, text, result)


func is_talking() -> bool:
	return talking


func stop():
	queue.clear()
	_close()


# ---------- akış ----------
# Oyun durunca (hafta sonu ekranları) balon panelin arkasından taşmasın; söz devam edince kaldığı yerden sürer
func _notification(what):
	if bubble != null and what in [NOTIFICATION_PAUSED, NOTIFICATION_UNPAUSED]:
		bubble.visible = talking and what == NOTIFICATION_UNPAUSED
		tail.visible = bubble.visible


func _process(delta):
	var ui: Node = main.get("interior_ui")
	if ui != null and ui.busy:      # kapı perdesi: sıradan söz biter, görev sözü bekler
		if talking and not urgent:
			_close()
		bubble.visible = false
		tail.visible = false
		return
	if talking and not bubble.visible:
		bubble.visible = true
		tail.visible = true
	if not talking:
		_next()
		if not talking:
			_chatter(delta)
			return
	if not is_instance_valid(who) or not who.is_inside_tree() or (not urgent and _quiet()):
		_close()
		return
	left -= delta
	if left <= 0.0:
		_close()
		return
	_place()
	bubble.modulate.a = clampf(minf(HOLD - left, left) / FADE, 0.0, 1.0) if shown else 0.0
	tail.modulate.a = bubble.modulate.a


func _next():
	while not talking and not queue.is_empty():
		var item: Dictionary = queue.pop_front()
		if is_instance_valid(item["guest"]):
			_open(item, true)


func _chatter(delta: float):
	if source == null or _quiet():
		return
	wait -= delta
	if wait > 0.0:
		return
	wait = randf_range(GAP.x, GAP.y)
	if main.get("inside") == true:
		_indoor_chatter()
		return
	var guests: Array = source.speech_guests().filter(func(g): return is_instance_valid(g) and g.modulate.a > 0.99)   # kapıda belirip kaybolan konuşmaz
	var lines: Array = source.speech_lines().filter(func(l): return l not in recent)
	if guests.is_empty() or lines.is_empty():
		return
	var text: String = lines.pick_random()
	_open({"guest": guests.pick_random(), "text": text, "result": {}}, false)
	recent.append(text)
	if recent.size() > MEMORY:
		recent.pop_front()


# Masada oturan biri: çoğu kez önündeki eşyadan, yoksa her zamanki sözlerden
func _indoor_chatter():
	var some: Array = main.interior_ui.view.talkers()
	if some.is_empty():
		return
	var by: Array = some.pick_random()
	var fresh := func(l): return l not in recent
	var own: Array = source.indoor_lines(by[1]).filter(fresh)
	var lines: Array = own if not own.is_empty() and randf() < 0.6 else source.speech_lines().filter(fresh)
	if lines.is_empty():
		return
	var text: String = lines.pick_random()
	_open({"guest": by[0], "text": text, "result": {}}, false)
	recent.append(text)
	if recent.size() > MEMORY:
		recent.pop_front()


# Yapı yerleştirirken ve görev kartı açıkken sıradan söz çıkmaz (hafta sonunda oyun zaten duruyor)
func _quiet() -> bool:
	return main.get("current_ghost") != null or (quest_ui != null and quest_ui.is_open())


func _open(item: Dictionary, p_urgent: bool):
	if not is_instance_valid(item["guest"]):
		return
	who = item["guest"]
	talking = true
	urgent = p_urgent
	left = HOLD
	shift = 0.0
	var font := line.get_theme_font("font")
	var px := line.get_theme_font_size("font_size")
	line.text = item["text"]
	# iki satıra dengeli böl; son satırda tek kelime kalmasın
	var full := font.get_string_size(line.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var wrap := WRAP + 60.0 * UIStyle.small
	line.custom_minimum_size.x = ceilf(full + 2.0 if full <= wrap else minf(wrap, full / ceilf(full / wrap) + 40.0))
	var result: Dictionary = item["result"]
	note.visible = not result.is_empty()
	if note.visible:
		note.text = result["text"]
		note.add_theme_color_override("font_color", UIStyle.GREEN if result["ok"] else UIStyle.RED)
	bubble.modulate.a = 0.0
	tail.modulate.a = 0.0
	settled = Vector2.ZERO
	bubble.visible = true      # gizli kutu boyunu hesaplamaz; saydam bekler
	tail.visible = true
	bubble.reset_size()


func _close():
	who = null
	talking = false
	shown = false
	bubble.visible = false
	tail.visible = false


# ---------- yer ----------
func _place():
	var head: Vector2 = main.interior_ui.head_of(who) if main.get("inside") == true else main.get_canvas_transform() * (who.global_position - Vector2(0, HEAD))
	bubble.reset_size()
	var size := bubble.size
	shown = false
	if size != settled:
		settled = size
		return
	var area := bubble.get_viewport_rect().size
	var seen := Rect2(Vector2.ZERO, area).has_point(head)
	if not seen:
		return
	for s in [shift, 0.0, 0.36, -0.36]:
		var at := _rect(head, size, area, s)
		if at.has_point(Vector2(head.x, at.position.y + 1.0)) and not UIStyle.covered(at, main.get_node("CanvasLayer")):
			shift = s
			shown = true
			bubble.position = at.position
			tail.position = Vector2(clampf(head.x, at.position.x + 24.0, at.end.x - 24.0), at.end.y - 7.0).round()
			return


func _rect(head: Vector2, size: Vector2, area: Vector2, s: float) -> Rect2:
	var pos := head - Vector2(size.x * (0.5 - s), size.y + TAIL)
	return Rect2(pos.clamp(Vector2(EDGE, EDGE), area - size - Vector2(EDGE, EDGE + TAIL)).round(), size)


# Fişin alt kenarıyla aynı kâğıt; pahlı uç
func _draw_tail():
	tail.draw_colored_polygon(PackedVector2Array([Vector2(-13, -7), Vector2(13, -7), Vector2(3, TAIL), Vector2(-3, TAIL)]), Color("c9bb9c"))
	tail.draw_colored_polygon(PackedVector2Array([Vector2(-11, -9), Vector2(11, -9), Vector2(2, TAIL - 4), Vector2(-2, TAIL - 4)]), Color("fff3cb"))
