extends Node
# Yerleşim bonusunun görünümü (studio/tasarim/v05_sozlesme.md). Hesap main.gd'de: placement_info, building_bonus.
# Hayalet: bonus veren hücrelerde halka ve "+1", yapının üstünde kaynak ikonu + sayı.
# Kurulu yapının üstüne gelince aynı bilgi, farenin yanında kâğıt ipucu.

const UIStyle = preload("res://Scripts/UI/ui_style.gd")
const RES := {"windmill": "wheat", "lumbermill": "wood", "blacksmith": "stone"}
const RING := Color("8ec355")
const SIGN_UP := 92.0          # yapının ortasından tabelanın altına, dünya pikseli
const SIGN_DOWN := 52.0        # üstte panel varsa tabela yapının altına iner

var main: Node
var view: Node3D               # world_view.gd
var source: Object             # placement_info ve building_bonus'un sahibi
var sign_box: PanelContainer
var sign_icon: TextureRect
var sign_num: Label
var sign_note: Label
var tags: Array[Label] = []    # bonus veren hücrelerin "+1" yazıları
var tag_at: Array[Vector2] = []
var rings: MultiMeshInstance3D
var tip: PanelContainer
var tip_name: Label
var tip_icon: TextureRect
var tip_num: Label
var tip_note: Label
var seen_cell := Vector2i(-999, -999)
var seen_ghost: Node = null
var hovered: Node2D = null
var mouse := Vector2(-1, -1)   # son fare olayının yeri


func setup(p_view: Node3D):
	view = p_view
	main = view.main
	source = main


func _ready():
	process_priority = 101      # görünüm eşitlendikten sonra
	var layer: CanvasLayer = main.get_node("CanvasLayer")
	for i in 6:
		var l := UIStyle.text("+1", 30, false, true)
		l.add_theme_constant_override("outline_size", 9)
		l.visible = false
		layer.add_child(l)
		layer.move_child(l, 0)
		tags.append(l)
	sign_box = _paper()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", -4)
	sign_box.add_child(rows)
	rows.add_child(row)
	sign_icon = UIStyle.picture(null, 38)
	row.add_child(sign_icon)
	sign_num = UIStyle.text("", 26, true, true)
	row.add_child(sign_num)
	sign_note = UIStyle.text("", 18, true)
	rows.add_child(sign_note)
	layer.add_child(sign_box)
	sign_box.z_index = 5      # haritanın kenarında panelin altında kalmasın

	tip = _paper()
	tip.z_index = 10
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	tip.add_child(v)
	tip_name = UIStyle.text("", 20, true, true)
	v.add_child(tip_name)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 6)
	v.add_child(line)
	tip_icon = UIStyle.picture(null, 32)
	line.add_child(tip_icon)
	tip_num = UIStyle.text("", 22, true, true)
	line.add_child(tip_num)
	tip_note = UIStyle.text("", 18, true)
	line.add_child(tip_note)
	layer.add_child(tip)

	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = RING
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	rings = view.new_multi(view.hex_ring(0.8, 0.97), mat)


func _paper() -> PanelContainer:
	var p := PanelContainer.new()
	UIStyle.panel(p, "slip")
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.visible = false
	p.set_meta("floating", true)
	return p


func _input(e):
	if e is InputEventMouseMotion:
		mouse = e.position


func _process(_delta):
	if main.get("inside") == true:      # tavernanın içindeyken harita görünmez
		tip.visible = false
		return
	_ghost()
	_hover()


# ---------- yerleştirme ----------
func _ghost():
	var g = main.current_ghost
	if not is_instance_valid(g) or not RES.has(main.placing_id) or not source.has_method("placement_info"):
		if seen_ghost != null or sign_box.visible:
			seen_ghost = null
			_clear()
		return
	var cell: Vector2i = main.world_to_cell(g.position)
	if cell != seen_cell or not is_same(g, seen_ghost):
		seen_cell = cell
		seen_ghost = g
		_clear()
		if main.is_tile_free(g.position):
			_show(main.placing_id, source.placement_info(main.placing_id, cell))
	if sign_box.visible:
		var mid: Vector2 = main.world_map.to_global(g.position)
		var half := Vector2(sign_box.size.x / 2.0, 0)
		var at := _screen(mid - Vector2(0, SIGN_UP)) - half - Vector2(0, sign_box.size.y)
		if at.y < 8.0 or UIStyle.covered(Rect2(at, sign_box.size), main.get_node("CanvasLayer")):
			at = _screen(mid + Vector2(0, SIGN_DOWN)) - half
		sign_box.position = at.max(Vector2(8, 8)).round()
		for i in tag_at.size():
			tags[i].position = (_screen(tag_at[i]) - tags[i].size / 2.0).round()


func _clear():
	sign_box.visible = false
	rings.multimesh.instance_count = 0
	tag_at.clear()
	for l in tags:
		l.visible = false


func _show(id: String, info: Dictionary):
	var bonus: int = info.get("bonus", 0)
	_fill(sign_icon, sign_num, RES[id], bonus)
	sign_note.visible = bonus == 0
	sign_note.text = "yanında %s yok" % GameManager.RES_TR[RES[id]]
	sign_box.visible = true
	sign_box.reset_size()
	var cells: Array = info.get("cells", [])
	rings.multimesh.instance_count = cells.size()
	for i in cells.size():
		rings.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, view.cell_pos(cells[i]) + Vector3(0, 0.05, 0)))
		if i < tags.size():
			tag_at.append(main.world_map.to_global(main.cell_to_world(cells[i])))
			tags[i].visible = true
			tags[i].reset_size()


# +0: soluk ikon, kızıl sayı
func _fill(icon: TextureRect, num: Label, res: String, bonus: int):
	icon.texture = UIStyle.art(UIStyle.KIT + "icon_%s.png" % res, 38)
	icon.modulate.a = 1.0 if bonus > 0 else 0.4
	num.text = "+%d" % bonus
	num.add_theme_color_override("font_color", UIStyle.GREEN if bonus > 0 else UIStyle.RED)


# ---------- kurulu yapı ----------
func _hover():
	var b := _building_under_mouse() if source.has_method("building_bonus") else null
	if b == null:
		hovered = null
		tip.visible = false
		return
	if b != hovered:
		hovered = b
		var id := _id_of(b)
		var bonus: int = source.building_bonus(b)
		var res: String = GameManager.RES_TR[RES[id]]
		tip_name.text = main.BUILDINGS[id]["name"]
		_fill(tip_icon, tip_num, RES[id], bonus)
		tip_note.text = "her %s teslimatına" % res if bonus > 0 else "yanında %s yok" % res
		tip.visible = true
		tip.reset_size()
	var area := get_viewport().get_visible_rect().size
	tip.position = (mouse + Vector2(28, 28)).min(area - tip.size - Vector2(8, 8)).max(Vector2(8, 8)).round()


func _building_under_mouse() -> Node2D:
	if main.current_ghost != null or GameManager.token_hand != 0 or get_tree().paused:
		return null
	var over := get_viewport().gui_get_hovered_control()
	if over != null and main.get_node("CanvasLayer").is_ancestor_of(over):
		return null
	var cell: Vector2i = main.global_to_cell(main.get_canvas_transform().affine_inverse() * mouse)
	for b in get_tree().get_nodes_in_group("buildings"):
		if _id_of(b) != "" and main.global_to_cell(b.get_node("Sprite2D").global_position) == cell:
			return b
	return null


func _id_of(b: Node) -> String:
	for id in RES:
		if b.scene_file_path == main.BUILDINGS[id]["scene"]:
			return id
	return ""


func _screen(world: Vector2) -> Vector2:
	return main.get_canvas_transform() * world
