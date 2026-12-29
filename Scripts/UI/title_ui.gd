extends CanvasLayer
# Giriş ekranı: arkada oyuncunun kendi tavernası durur, zaman işlemez. Açılışta bir kez, sonra "Ana menü" düğmesi ya da Esc ile gelir.
# Testler, ölçüm betikleri ve başsız koşu bu ekranı görmez (wanted).

const UIStyle = preload("res://Scripts/UI/ui_style.gd")
const BATTLE := "res://Scenes/Deneme/meydan.tscn"
const SEEN := "title_seen"           # ağaçta durur: "Yeni oyun" sahneyi yeniden açınca ekran tekrar gelmesin
const CAM_ZOOM := 1.45
const SHIFT := 330.0                 # taverna tabelanın sağında kalsın (ekran pikseli)

var main: Node
var fresh := false                   # kayıt yokken açıldı: sürdürülecek oyun yok
var box: VBoxContainer
var go: Button
var state: Label
var new_btn: Button
var inn_btn: Button
var inn_sign: PanelContainer         # han kartları, tabelanın sağında
var inn_box: VBoxContainer
var sound_btn: Button
var full_btn: Button
var cam_was := []                    # [konum, yakınlık]


static func wanted(tree: SceneTree) -> bool:
	return tree.get_script() == null and DisplayServer.get_name() != "headless" and not tree.has_meta(SEEN)


func setup(p_main: Node, p_fresh: bool):
	main = p_main
	fresh = p_fresh


func _ready():
	layer = 50
	process_mode = PROCESS_MODE_ALWAYS
	visible = false
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP      # tıklama haritaya geçmesin
	add_child(root)
	for x in [170.0, 550.0]:
		var c := UIStyle.chain(130)
		c.position = Vector2(x, 0)
		root.add_child(c)
	var sign := PanelContainer.new()
	UIStyle.panel(sign, "sign")
	sign.position = Vector2(110, 118)
	sign.custom_minimum_size = Vector2(520, 0)
	root.add_child(sign)
	box = VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	sign.add_child(box)
	var name_ := UIStyle.text("HexTavern", 76, false, true)
	name_.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(name_)
	state = UIStyle.text("", 21)
	state.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(state)
	go = _button("", "btn_main", close, 28)
	inn_btn = _button("Hanlar", "btn", _toggle_inns)
	new_btn = _button("Yeni oyun", "btn", func(): main.ask_new_game())
	_button("Savaş denemesi", "btn", _battle)
	sound_btn = _button("", "btn", func():
		main.toggle_sound()
		_refresh())
	full_btn = _button("", "btn", _toggle_full)
	_button("Oyundan çık", "btn", _quit)
	inn_sign = PanelContainer.new()
	UIStyle.panel(inn_sign, "sign")
	inn_sign.position = Vector2(680, 118)
	inn_sign.visible = false
	root.add_child(inn_sign)
	inn_box = VBoxContainer.new()
	inn_box.add_theme_constant_override("separation", 12)
	inn_sign.add_child(inn_box)


func _toggle_inns():
	inn_sign.visible = not inn_sign.visible
	if not inn_sign.visible:
		return
	_keep()      # kartlardaki hafta güncel olsun
	for c in inn_box.get_children():
		inn_box.remove_child(c)
		c.queue_free()
	inn_box.add_child(UIStyle.text("Hanlar", 34, false, true))
	inn_box.add_child(UIStyle.text("Her hanın kaydı ayrıdır. Birini açmak öbürünü silmez.", 19))
	for id in GameManager.inns.ALL:
		inn_box.add_child(_inn_card(id))
	inn_sign.reset_size()


func _inn_card(id: String) -> Control:
	var inns = GameManager.inns
	var i: Dictionary = inns.ALL[id]
	var slip := PanelContainer.new()
	UIStyle.panel(slip, "slip")
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	slip.add_child(row)
	var mid := VBoxContainer.new()
	mid.add_theme_constant_override("separation", 0)
	row.add_child(mid)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 18)
	mid.add_child(top)
	top.add_child(UIStyle.text(i["name"], 27, true, true))
	for t in ["Kural: " + i["rule"], "Amaç: " + i["aim"]]:
		var l := UIStyle.text(t, 19, true)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 800
		mid.add_child(l)
	var saved: Dictionary = inns.peek(id)
	var notes := []
	if not inns.can_open(id):
		notes.append("Kilitli: önce Yol Hanı'nda ilk sekiz hedefi bitir.")
	elif not saved.is_empty():
		notes.append("Sürüyor: hafta %d%s" % [saved["week"], ", " + GameManager.STAGE_NAMES[saved["stage"]] if saved["stage"] > 0 else ""])
	if inns.done.has(id):
		notes.append("Tamamlandı, %d. hafta" % int(inns.done[id]))
	if not notes.is_empty():
		var note := UIStyle.text(" · ".join(notes), 19, true)
		note.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		top.add_child(note)
	var b := Button.new()
	b.text = "Oynuyorsun" if id == inns.now and not saved.is_empty() else ("Başla" if saved.is_empty() else "Devam et")
	UIStyle.button(b, 21, "btn_main")
	UIStyle.set_kind(b, "btn_main", not inns.can_open(id))
	b.custom_minimum_size = Vector2(170, 58)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(open_inn.bind(id))
	row.add_child(b)
	return slip


func open_inn(id: String):
	if not GameManager.inns.can_open(id):
		return
	if id == GameManager.inns.now:
		close()
		return
	_keep()
	if GameManager.inns.switch(id):
		get_tree().paused = false
		get_tree().reload_current_scene()


func _button(text_: String, kind: String, act: Callable, size := 23) -> Button:
	var b := Button.new()
	b.text = text_
	UIStyle.button(b, size, kind)
	b.custom_minimum_size = Vector2(400, 66 if kind == "btn" else 84)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(func():
		UIStyle.sfx(self, "collect", -10.0)
		act.call())
	box.add_child(b)
	return b


func _refresh():
	go.text = "Oyuna başla" if fresh else "Devam et"
	new_btn.visible = not fresh
	inn_sign.visible = false
	var g := GameManager
	state.text = "Tarlanı işlet, biranı yap, misafirini ağırla." if fresh else "%s · Hafta %d%s · %d altın" % [g.inns.ALL[g.inns.now]["name"], g.week, " · " + g.STAGE_NAMES[g.stage] if g.stage > 0 else "", g.resources["gold"]]
	sound_btn.text = "Ses: Kapalı" if AudioServer.is_bus_mute(0) else "Ses: Açık"
	full_btn.text = "Tam ekran: Açık" if _is_full() else "Tam ekran: Kapalı"


func open(at_start := false):
	if visible:
		return
	fresh = fresh and at_start
	get_tree().set_meta(SEEN, true)
	get_tree().paused = true
	main.get_node("CanvasLayer").visible = false
	visible = true
	_refresh()
	var view := main.get_node_or_null("View3D")
	if view != null:
		view.process_mode = PROCESS_MODE_ALWAYS      # duman ve ışık sürsün
	var cam: Camera2D = main.get_node("Camera2D")
	cam_was = [cam.position, cam.zoom]
	cam.zoom = Vector2.ONE * CAM_ZOOM
	cam.position += main.get_node("WorldMap/Tavern/Sprite2D").global_position - Vector2(SHIFT / CAM_ZOOM, 0) - cam.global_position
	cam.force_update_scroll()


func close():
	if not visible:
		return
	visible = false
	fresh = false
	main.get_node("CanvasLayer").visible = true
	var view := main.get_node_or_null("View3D")
	if view != null:
		view.process_mode = PROCESS_MODE_INHERIT
	# hafta özeti bekliyorsa ya da taverna içi daha hazırlanıyorsa oyun durmuş kalır
	get_tree().paused = GameManager.week_flow_pending() or main.holding
	var cam: Camera2D = main.get_node("Camera2D")
	if get_tree().paused:
		cam.position = cam_was[0]
		cam.zoom = cam_was[1]
		cam.force_update_scroll()
		return
	var tw := cam.create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	tw.tween_property(cam, "position", cam_was[0], 0.7)
	tw.tween_property(cam, "zoom", cam_was[1], 0.7)


# Esc: menüyü açar ve kapatır. Elde ya da ekranda başka bir şey varsa Esc önce onundur.
func _unhandled_key_input(e: InputEvent):
	if not e.is_action_pressed("ui_cancel") or main.new_game_panel.visible:
		return
	if visible:
		if not fresh:
			close()
		get_viewport().set_input_as_handled()
	elif not busy():
		open()
		get_viewport().set_input_as_handled()


func busy() -> bool:
	return get_tree().paused or main.inside or main.current_ghost != null or main.turning_dice or main.clearing or main.is_menu_open \
			or GameManager.token_hand > 0 or GameManager.week_flow_pending() \
			or main.menu_board.visible or main.village_board.visible or main.trader_panel.visible or main.event_panel.visible or main.army_board.visible or main.dice_board.visible or main.army_board.leaving


func _is_full() -> bool:
	return get_window().mode in [Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN]


func _toggle_full():
	get_window().mode = Window.MODE_WINDOWED if _is_full() else Window.MODE_FULLSCREEN
	main.set_pref("video", "full", _is_full())
	_refresh()


func _keep():
	if not fresh:      # hiç başlanmamış oyun kayıt bırakmaz
		main.save_now()


func _battle():
	_keep()
	get_tree().paused = false
	get_tree().remove_meta(SEEN)      # dönünce yine bu ekran
	get_tree().set_meta("from_title", true)
	get_tree().change_scene_to_file(BATTLE)


func _quit():
	_keep()
	get_tree().quit()
