extends Control
# Elle tutulan parça: takım takozu veya zar. Evine (home) kayar; tutulunca fareyi izler.
# Tıklama ve sürükleme ayrımı burada, ne anlama geldiği meydan.gd'de.

signal grabbed(piece)          # basıldı
signal dropped(piece, at: Vector2)   # sürüklenip bırakıldı
signal tapped(piece)           # yerinde tıklandı

const UIStyle = preload("res://Scripts/UI/ui_style.gd")
const FeastArt = preload("res://Scripts/UI/feast_art.gd")
const QuestUI = preload("res://Scripts/UI/quest_ui.gd")
const DRAG := 14.0             # bu kadar oynayınca sürükleme sayılır
const TEAM_SIZE := Vector2(116, 74)
const DIE_SIZE := Vector2(88, 54)

var kind := "team"             # team | die
var index := 0
var home := Vector2.ZERO
var held := false
var dragging := false
var from := Vector2.ZERO
var grip := Vector2.ZERO
var picked := false: set = _set_picked
var locked := false: set = _set_locked
var token: Control
var worth: Label
var spin := 0.0                # zar dönerken kalan süre
var number := 1


func setup_team(i: int, model: String, strength: int, tip: String):
	kind = "team"
	index = i
	size = TEAM_SIZE
	tooltip_text = tip
	var box := Panel.new()
	box.name = "box"
	box.size = size
	box.mouse_filter = MOUSE_FILTER_IGNORE
	box.add_theme_stylebox_override("panel", UIStyle.box("btn", "normal"))
	add_child(box)
	var face = QuestUI.Portrait.new(model, 58)
	face.position = Vector2(8, 4)
	face.size = Vector2(58, 58)
	box.add_child(face)
	var l := UIStyle.text(str(strength), 32, true, true)
	l.position = Vector2(70, 8)
	l.size = Vector2(34, 48)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	box.add_child(l)


func setup_die(i: int, n: int, strength: int, delay: float):
	kind = "die"
	index = i
	number = n
	size = DIE_SIZE
	token = FeastArt.Token.new(n, 50)
	token.position = Vector2(2, 2)
	add_child(token)
	worth = UIStyle.text("+%d" % strength, 24, false, true)
	worth.position = Vector2(54, 6)
	worth.visible = false
	add_child(worth)
	spin = 0.45 + delay


func _set_picked(v: bool):
	picked = v
	z_index = 5 if v else 0


func _set_locked(v: bool):
	locked = v
	mouse_default_cursor_shape = CURSOR_ARROW if v else CURSOR_POINTING_HAND
	var box := get_node_or_null("box")
	if box != null:
		box.add_theme_stylebox_override("panel", UIStyle.box("btn", "disabled" if v else "normal"))


func snap():
	position = home


func _gui_input(e: InputEvent):
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		if e.pressed and not locked and spin <= 0.0:
			held = true
			dragging = false
			from = e.global_position
			grip = e.position
			grabbed.emit(self)
		elif not e.pressed and held:
			held = false
			z_index = 5 if picked else 0
			if dragging:
				dragging = false
				dropped.emit(self, e.global_position)
			else:
				tapped.emit(self)
	elif e is InputEventMouseMotion and held:
		if not dragging and e.global_position.distance_to(from) > DRAG:
			dragging = true
			z_index = 10
		if dragging:
			position = e.global_position - grip


func _process(dt: float):
	if not dragging:
		var to := home + (Vector2(0, -8) if picked else Vector2.ZERO)
		position = position.lerp(to, 1.0 - exp(-18.0 * dt)) if position.distance_to(to) > 0.5 else to
	if spin > 0.0:
		var was := int(spin / 0.07)
		spin -= dt
		token.rotation = spin * 14.0
		if spin <= 0.0:
			token.rotation = 0.0
			token.number = number
			worth.visible = true
			token.queue_redraw()
		elif int(spin / 0.07) != was:
			token.number = randi_range(1, 6)
			token.queue_redraw()
