extends Node3D
# Taverna içi teknik denemesi (0.6, dilim 0). Oyuna bağlı değildir: GameManager'a dokunmaz, kayıt okumaz ve yazmaz.
# Açılış: --screen 1 res://Scenes/Deneme/taverna_ici.tscn
#   Sona eklenebilir:  -- hal1 | hal3 (içeride başla)   -- soguk (önceden ısıtmadan)   -- fps (kare hızını yaz)

const Sahne = preload("res://Scripts/Deneme/ic_sahne.gd")
const Dis = preload("res://Scripts/Deneme/dis_sahne.gd")
const Kabuk = preload("res://Scripts/Deneme/ic_kabuk.gd")
const UIStyle = preload("res://Scripts/UI/ui_style.gd")
const CLOSE := 0.28            # kapıya yaklaşma ve kararma (sn)
const OPEN := 0.34             # açılma
const HINT_OUT := "Tavernaya tıkla, içeri gir."
const HINT_IN := "Masaya tıkla, taşı. Boş arsaya tıkla, salonu büyüt. Tekerlek yaklaştırır."
const HINT_HOLD := "Koyacağın yere tıkla. R veya tekerlek döndürür, sağ tık vazgeçer."

var ic: Node3D
var dis: Node3D
var ui: Control
var veil: ColorRect
var veil_mat: ShaderMaterial
var note: PanelContainer
var hint: Label
var out_btn: Button
var stage_btns: Array[Button] = []
var fps_l: Label
var ring: MeshInstance3D       # fare altındaki hücre
var spots: MultiMeshInstance3D # eldekinin konabileceği hücreler
var inside := false
var busy := true
var held = null                # Sahne.Group
var held_turn := 0
var hover := Vector2i(99, 99)
var worst := 0.0               # geçişteki en uzun kare (sn)
var last_tick := 0
var took := 0.0                # son geçişin süresi (sn)
var build_ms := 0.0


func _ready():
	var args := OS.get_cmdline_user_args()
	ic = Sahne.new()
	add_child(ic)
	dis = Dis.new()
	add_child(dis)
	dis.setup(ic)
	_build_ui()
	_build_rings()
	var t := Time.get_ticks_usec()
	ic.build(1)
	build_ms = (Time.get_ticks_usec() - t) / 1000.0
	inside = "hal1" in args or "hal3" in args
	if "hal3" in args:
		ic.build(3)
	_curtain(0.0, Vector2(960, 540))
	if not "soguk" in args:
		# iki sahne de perde arkasında birer kez çizilsin: ilk geçişte takılmasın
		for on in [not inside, inside]:
			_show(on)
			for i in 3:
				await get_tree().process_frame
	_show(inside)
	await _open()
	busy = false


# ---------- arayüz ----------
func _build_ui():
	var layer := CanvasLayer.new()
	add_child(layer)
	ui = Control.new()
	ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(ui)
	UIStyle.fit_window(get_window())
	get_window().size_changed.connect(func(): UIStyle.fit_window(get_window()))
	note = PanelContainer.new()
	UIStyle.panel(note, "parchment")
	note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint = UIStyle.text("", 20, true)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.add_child(hint)
	ui.add_child(note)
	out_btn = _button("Dışarı çık", "btn_main", func(): leave())
	for n in [1, 3]:
		var b := _button("Hal %d" % n, "btn", _on_stage.bind(n))
		b.tooltip_text = "Başlangıç salonu" if n == 1 else "Bütün hücreler açık"
		stage_btns.append(b)
	fps_l = UIStyle.text("", 20)
	fps_l.position = Vector2(20, 16)
	fps_l.visible = "fps" in OS.get_cmdline_user_args()
	ui.add_child(fps_l)
	veil = ColorRect.new()
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	veil_mat = ShaderMaterial.new()
	veil_mat.shader = load("res://Scripts/Deneme/perde.gdshader")
	veil.material = veil_mat
	ui.add_child(veil)
	ui.resized.connect(_layout)
	_layout.call_deferred()


func _button(t: String, kind: String, on: Callable) -> Button:
	var b := Button.new()
	UIStyle.button(b, 24, kind)
	b.text = t
	b.pressed.connect(on)
	ui.add_child(b)
	return b


func _layout():
	var s := ui.size
	out_btn.size = Vector2(220, 76)
	out_btn.position = Vector2(24, s.y - 100)
	for i in stage_btns.size():
		stage_btns[i].size = Vector2(130, 68)
		stage_btns[i].position = Vector2(s.x - 24 - 142 * (stage_btns.size() - i), s.y - 96)
	hint.custom_minimum_size.x = hint.get_theme_font("font").get_string_size(hint.text, HORIZONTAL_ALIGNMENT_LEFT, -1, hint.get_theme_font_size("font_size")).x + 36.0
	note.reset_size()
	note.position = Vector2((s.x - note.size.x) / 2.0, 20)


func _say(t: String):
	if hint.text != t:
		hint.text = t
		_layout()


func _show(in_: bool):
	inside = in_
	ic.visible = in_
	dis.visible = not in_
	(ic if in_ else dis).cam.make_current()
	out_btn.visible = in_
	for b in stage_btns:
		b.visible = in_
	_say(HINT_IN if in_ else HINT_OUT)


func _on_stage(n: int):
	if not busy:
		_put_back()
		ic.build(n)


# ---------- geçiş ----------
func _curtain(open: float, at: Vector2):
	veil.visible = open < 1.0
	veil_mat.set_shader_parameter("screen", ui.size)
	veil_mat.set_shader_parameter("center", at)
	veil_mat.set_shader_parameter("open", open)
	veil_mat.set_shader_parameter("reach", ui.size.length() * 1.1)


func _open():
	var tw := create_tween()
	tw.tween_method(func(v: float): _curtain(v * v, ui.size / 2.0), 0.0, 1.0, OPEN)
	await tw.finished


func enter():
	if busy or inside:
		return
	await _pass(true)


func leave():
	if busy or not inside:
		return
	_put_back()
	await _pass(false)


# Kapıya yaklaş ve karar, sahneyi değiştir, aç. Çıkışta tersi: karar, kapının önünde aç, uzaklaş
func _pass(to_inside: bool):
	busy = true
	worst = 0.0
	var start := Time.get_ticks_usec()
	var tw := create_tween()
	tw.tween_method(func(v: float):
		if to_inside:
			dis.close = v * v
		_curtain(pow(1.0 - v, 2.0), ui.size / 2.0), 0.0, 1.0, CLOSE)
	await tw.finished
	_show(to_inside)
	ic.snap_cam = true
	if to_inside:
		ic.zoom = 1.0
	else:
		dis.close = 1.0
		var back := create_tween()
		back.tween_property(dis, "close", 0.0, OPEN + 0.1).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	await _open()
	took = (Time.get_ticks_usec() - start) / 1e6
	busy = false


# ---------- el ----------
func _build_rings():
	ring = MeshInstance3D.new()
	ring.mesh = _hex_ring(0.86, 0.97)
	ring.visible = false
	ic.add_child(ring)
	spots = MultiMeshInstance3D.new()
	spots.multimesh = MultiMesh.new()
	spots.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	spots.multimesh.mesh = _hex_ring(0.86, 0.92)
	spots.multimesh.mesh.surface_get_material(0).albedo_color = UIStyle.CREAM
	spots.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	spots.visible = false
	ic.add_child(spots)


func _hex_ring(inner: float, outer: float) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 6:
		var a := Vector3(0, 0, -1).rotated(Vector3.UP, -i * PI / 3)
		var b := Vector3(0, 0, -1).rotated(Vector3.UP, -(i + 1) * PI / 3)
		for v in [a * inner, a * outer, b * outer, a * inner, b * outer, b * inner]:
			st.add_vertex(v)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	st.set_material(m)
	return st.commit()


func _unhandled_input(e: InputEvent):
	if busy:
		return
	if e is InputEventMouse:
		var at: Vector2 = e.position
		if not inside:
			if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and dis.over_tavern(at):
				enter()
			return
		_point(ic.cell_under(at))
		if e is InputEventMouseButton and e.pressed:
			match e.button_index:
				MOUSE_BUTTON_LEFT: _click()
				MOUSE_BUTTON_RIGHT: _put_back()
				MOUSE_BUTTON_WHEEL_UP: _wheel(1, at)
				MOUSE_BUTTON_WHEEL_DOWN: _wheel(-1, at)
	elif e is InputEventKey and e.pressed and not e.echo and inside:
		if e.keycode == KEY_R and held != null:
			_turn(1)
		elif e.keycode == KEY_ESCAPE:
			if held != null:
				_put_back()
			else:
				leave()


func _wheel(d: int, at: Vector2):
	if held != null:
		_turn(d)
	else:
		ic.zoom_at(at, 1.15 if d > 0 else 1.0 / 1.15)


func _turn(d: int):
	ic.rotate_group(held, d, hover if ic.can_move(held, hover) else held.cell)
	held.node.position = _held_at()


func _point(c: Vector2i):
	hover = c
	var color := UIStyle.CREAM
	var on: bool = c in ic.plots()
	if held != null:
		on = ic.plan["cells"].has(Kabuk.j(c))
		color = Color("b6d678") if ic.can_move(held, c) else Color("bc5b43")
	elif ic.group_at(c) != null:
		on = true
	ring.visible = on
	if on:
		ring.position = Kabuk.at(c) + Vector3(0, -0.24 if c in ic.plots() else 0.035, 0)
		ring.mesh.surface_get_material(0).albedo_color = color


func _click():
	if held != null:
		if ic.move(held, hover):
			held.lift = 0.0
			held = null
			_after_hold()
	elif ic.group_at(hover) != null:
		held = ic.group_at(hover)
		held_turn = held.turn
		held.lift = 0.22
		_say(HINT_HOLD)
		_show_spots()
	elif hover in ic.plots():
		ic.open_cell(hover)


func _put_back():
	if held == null:
		return
	held.lift = 0.0
	held.turn = held_turn
	ic.layout(held)
	held = null
	_after_hold()


func _after_hold():
	spots.visible = false
	ring.visible = false
	_say(HINT_IN)


func _show_spots():
	var ok: Array = ic.plan["cells"].keys().map(func(k): return Kabuk.cell(k)).filter(func(c): return ic.can_move(held, c))
	spots.multimesh.instance_count = ok.size()
	for i in ok.size():
		spots.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, Kabuk.at(ok[i]) + Vector3(0, 0.03, 0)))
	spots.visible = true


func _held_at() -> Vector3:
	return Kabuk.at(hover) if ic.plan["cells"].has(Kabuk.j(hover)) else Kabuk.at(held.cell)


func _process(dt: float):
	var now := Time.get_ticks_usec()
	if busy:      # dt vsync ile yumuşatılıyor, takılmayı gizler
		worst = maxf(worst, (now - last_tick) / 1e6)
	last_tick = now
	if held != null:
		var y: float = held.node.position.y
		held.node.position = held.node.position.lerp(_held_at(), 1.0 - exp(-20.0 * dt))
		held.node.position.y = y
	if fps_l.visible:
		fps_l.text = "%d kare/sn, %d kişi" % [Engine.get_frames_per_second(), ic.count_people()]
