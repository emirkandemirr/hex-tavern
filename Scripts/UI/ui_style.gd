extends RefCounted
# Arayüzün ortak parçaları (studio/tasarim/arayuz_yonu.md): her parça tavernada bulunabilecek bir eşya.
# Dokular Assets/Art/UI/kit/parts/ altında, 9 dilim, 2 kat çözünürlük. Dosya yoksa pahlı düz kutu çizilir.

# Kit paleti; başka renk kullanılmaz
const INK := Color(0.12, 0.07, 0.03)  # parşömende ve takozda yazı
const CREAM := Color("fdecc5")        # koyu kalasta ve kırmızı düğmede yazı
const GOLD_LIGHT := Color("ffc850")   # yalnız para ve yıldız
const GOLD := Color("db9a3d")
const OUTLINE := INK
const RED := Color("904634")          # yetmeyen miktar, hata
const GREEN := Color("447740")        # tamam, yeter

const KIT := "res://Assets/Art/UI/kit/"
const PARTS := KIT + "parts/"
const TITLE_FONT := preload("res://Assets/Fonts/baslik.tres")
const TEXT_SCALE := 1.12              # Alegreya aynı puntoda küçük görünür
# Doku yokken: zemin, alt kenar, iç boşluk [sol, üst, sağ, alt]
const PLAIN := {
	"plank": ["5a3a26", "4d3221", [20, 10, 20, 12]],
	"shelf": ["65412b", "4d3221", [14, 12, 14, 16]],
	"sign": ["5a3a26", "4d3221", [32, 24, 32, 28]],
	"parchment": ["ead9b5", "c9bb9c", [20, 16, 20, 16]],
	"slip": ["fff3cb", "c9bb9c", [14, 10, 14, 12]],
	"invite": ["ead9b5", "c9bb9c", [20, 18, 20, 20]],
	"invite_grand": ["fff3cb", "c89e40", [24, 18, 24, 20]],
	"btn": ["9c6b3f", "65412b", [16, 8, 16, 12]],
	"btn_main": ["a8513c", "5c3b23", [16, 8, 16, 12]],
	"card": ["9c6b3f", "65412b", [12, 10, 12, 14]],
	"bar_back": ["5c3b23", "4d3221", [0, 0, 0, 0]],
	"bar_fill": ["e8b84a", "c89e40", [0, 0, 0, 0]],
}

static var _meta = null
static var small := 0.0             # 0: tam boy, 1: küçük pencere (1280x720 ve altı); yazı ve kutular buna göre büyür
static var _tex := {}
static var _box := {}
static var _art := {}


# ---------- küçük pencere ----------
# En küçük yazı (18, ekranda 20 px) pencere küçülünce de ekranda ~16 px kalsın diye büyür; 1280x720'den
# küçüğünde sınırda kalır. Büyük yazılar daha az büyür, düzen taşmaz.
static func fit_window(w: Window) -> void:
	var zoom := minf(w.size.x / 1920.0, w.size.y / 1080.0)
	var now := (clampf(16.0 / maxf(zoom, 0.1), 20.0, 24.0) - 20.0) / 4.0
	var tips := ThemeDB.get_default_theme()      # fareyle üstünde durunca çıkan yazı da kâğıt
	tips.set_stylebox("panel", "TooltipPanel", box("slip", "", Vector4(14, 18, 14, 12)))
	tips.set_color("font_color", "TooltipLabel", INK)
	tips.set_constant("outline_size", "TooltipLabel", 0)
	tips.set_font_size("font_size", "TooltipLabel", roundi(20 + 4 * now))
	if is_equal_approx(now, small):
		return
	small = now
	for c in w.get_tree().get_nodes_in_group("ui_font"):
		_apply_size(c)


static func _set_size(c: Control, font_size: int) -> void:
	c.set_meta("font_px", font_size * TEXT_SCALE)
	c.add_to_group("ui_font")
	_apply_size(c)


static func _apply_size(c: Control) -> void:
	var px: float = c.get_meta("font_px")
	c.add_theme_font_size_override("font_size", roundi(px + 4.0 * small * clampf(1.0 - (px - 20.2) / 16.0, 0.0, 1.0)))


# ---------- parçalar ----------
static func part(id: String) -> Texture2D:
	if not _tex.has(id):
		_tex[id] = null
		if ResourceLoader.exists(PARTS + id + ".png"):
			var img: Image = load(PARTS + id + ".png").get_image()
			if img.is_compressed():
				img.decompress()
			var half := img.get_size() / 2
			img.generate_mipmaps()
			var t := ImageTexture.create_from_image(img)
			t.set_size_override(half)      # tam çözünürlük kalır, 1 kat boyda çizilir
			_tex[id] = t
	return _tex[id]


static func _margins(id: String) -> Dictionary:
	if _meta == null:
		var text := FileAccess.get_file_as_string(PARTS + "parts.json") if FileAccess.file_exists(PARTS + "parts.json") else ""
		var d = JSON.parse_string(text) if text != "" else null
		_meta = d if d is Dictionary else {}
	return _meta.get(id, {})


# state: "" (panel) | normal | hover | pressed | disabled. pad: iç boşluğu değiştirir (eksi değer = parçanınki)
static func box(kind: String, state := "", pad := Vector4(-1, -1, -1, -1)) -> StyleBox:
	var key := "%s|%s|%s" % [kind, state, pad]
	if _box.has(key):
		return _box[key]
	var id := kind if state == "" else kind + "_" + state
	var tex := part(id)
	var plain: Array = PLAIN[kind]
	var content: Array = plain[2]
	var s: StyleBox
	if tex != null:
		var m := _margins(id)
		var t := StyleBoxTexture.new()
		t.texture = tex
		var edge: Array = m.get("margin", [16, 16, 16, 16])
		content = m.get("content", content.map(func(v): return v * 2.0)).map(func(v): return v / 2.0)
		for i in 4:
			t.set_texture_margin(i, edge[i] / 2.0)
		if kind == "bar_fill":    # oluğun içine otur; en az ucu kadar görün
			var bed: Array = _margins("bar_back").get("content", [0, 0, 0, 0]).map(func(v): return v / 2.0)
			for i in 4:
				t.set_expand_margin(i, -bed[i])
			content = [bed[0] + edge[0] / 2.0, 0, bed[2] + edge[2] / 2.0, 0]
		s = t
	else:
		var f := StyleBoxFlat.new()
		f.bg_color = Color(plain[0])
		f.border_color = Color(plain[1])
		f.set_corner_radius_all(0 if kind.begins_with("bar") else 8)
		f.corner_detail = 1       # yuvarlak değil, pahlı köşe
		if not kind.begins_with("bar"):
			f.border_width_bottom = 5
		match state:
			"hover":
				f.bg_color = f.bg_color.lerp(CREAM, 0.15)
				f.expand_margin_top = 2.0
				f.expand_margin_bottom = -2.0
			"pressed":
				f.border_width_bottom = 1
				f.expand_margin_top = -4.0
			"disabled":
				f.bg_color = f.bg_color.lerp(Color("9a948c"), 0.5)
				f.border_width_bottom = 2
		s = f
	# dokulu parçanın kendi boşluğu hâle göre zaten kayar
	var own := tex != null and pad.x < 0.0
	var shift: float = 0.0 if own else SHIFT.get(state, 0.0)
	for i in 4:
		var v: float = pad[i] if pad[i] >= 0.0 else float(content[i])
		s.set_content_margin(i, maxf(0.0, v + (shift if i == SIDE_TOP else (-shift if i == SIDE_BOTTOM else 0.0))))
	_box[key] = s
	return s

const SHIFT := {"hover": -2.0, "pressed": 5.0}      # düğme içeriğinin dikey kayması


static func panel(p: Control, kind: String) -> void:
	p.add_theme_stylebox_override("panel", box(kind))


# kind: btn (takoz) | btn_main (ekrandaki ana eylem) | card
static func button(b: Button, font_size: int = 18, kind: String = "btn", pad := Vector4(-1, -1, -1, -1)) -> void:
	b.set_meta("pad", pad)
	b.set_meta("kind", "")
	set_kind(b, kind)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.add_theme_color_override("font_disabled_color", INK)
	b.add_theme_font_override("font", TITLE_FONT)
	_set_size(b, font_size)
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


# soft: basılabilir ama şu an karşılanamıyor; takozun soluk hâli görünür
static func set_kind(b: Button, kind: String, soft := false) -> void:
	var key := kind + ("~" if soft else "")
	if b.get_meta("kind", "") == key:
		return
	b.set_meta("kind", key)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(c, CREAM if kind == "btn_main" else INK)
	for st in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(st, box(kind, "disabled" if soft and st == "normal" else st, b.get_meta("pad")))


# Düğmenin içindeki ek parçalar yazıyla birlikte kalkıp çöker
static func inside(b: BaseButton, content: Control, at: Rect2) -> void:
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c in content.find_children("*", "Control", true, false):
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(content)
	place_inside(content, at)
	b.draw.connect(func():
		var st := {BaseButton.DRAW_HOVER: "hover", BaseButton.DRAW_PRESSED: "pressed", BaseButton.DRAW_HOVER_PRESSED: "pressed"}
		content.position.y = content.get_meta("at").position.y + SHIFT.get(st.get(b.get_draw_mode(), ""), 0.0))


static func place_inside(content: Control, at: Rect2) -> void:
	content.set_meta("at", at)
	content.position = at.position
	content.size = at.size


# ---------- yazı ----------
# Ahşap üstünde: krem, koyu çevreli
static func label(l: Label, font_size: int = 22) -> void:
	_set_size(l, font_size)
	l.add_theme_color_override("font_color", CREAM)
	l.add_theme_color_override("font_outline_color", INK)
	l.add_theme_constant_override("outline_size", 5)


# Parşömen üstünde: koyu, çevresiz
static func ink(l: Label, font_size: int = 20) -> void:
	label(l, font_size)
	l.add_theme_color_override("font_color", INK)
	l.add_theme_constant_override("outline_size", 0)


static func title(l: Label) -> void:
	l.add_theme_font_override("font", TITLE_FONT)


static func text(t: String, font_size: int, on_paper := false, bold := false) -> Label:
	var l := Label.new()
	if on_paper:
		ink(l, font_size)
	else:
		label(l, font_size)
	if bold:
		title(l)
	l.text = t
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


# ---------- çubuk, resim, bedel ----------
static func progress(p: ProgressBar, height := 26.0) -> void:
	p.add_theme_stylebox_override("background", box("bar_back"))
	p.add_theme_stylebox_override("fill", box("bar_fill"))
	p.show_percentage = false
	p.custom_minimum_size = Vector2(0, height)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.draw.connect(func():      # çubuğu bölen kertikler; "steps": bölme sayısı
		var bed: Array = _margins("bar_back").get("content", [0, 0, 0, 0]).map(func(v): return v / 2.0)
		var steps: int = p.get_meta("steps", 4)
		var w: float = p.size.x - bed[0] - bed[2]
		for i in range(1, steps):
			p.draw_rect(Rect2(roundf(bed[0] + w * i / steps) - 1.0, bed[1], 2.0, p.size.y - bed[1] - bed[3]), Color("4d3221")))


# Resmin dolu bölgesi, kare tuvale ortalanmış (halkasız ikon)
static func art(path: String, size: int) -> Texture2D:
	var key := "%s|%d" % [path, size]
	if not _art.has(key):
		var img: Image = load(path).get_image()
		if img.is_compressed():
			img.decompress()
		img.convert(Image.FORMAT_RGBA8)
		img = img.get_region(img.get_used_rect())
		var side := size * 2
		var k := float(side) / maxi(img.get_width(), img.get_height())
		img.resize(maxi(1, roundi(img.get_width() * k)), maxi(1, roundi(img.get_height() * k)), Image.INTERPOLATE_LANCZOS)
		var out := Image.create(side, side, false, Image.FORMAT_RGBA8)
		out.blit_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), (Vector2i(side, side) - img.get_size()) / 2)
		out.generate_mipmaps()
		_art[key] = ImageTexture.create_from_image(out)
	return _art[key]


static func picture(tex: Texture2D, size: float) -> TextureRect:
	var t := TextureRect.new()
	t.texture = tex
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	t.custom_minimum_size = Vector2(size, size)
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	t.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


static func icon(id: String, size: int) -> TextureRect:
	return picture(art(KIT + "icon_%s.png" % id, size), size)


# Süs parçası (çivi, mühür, güneş, yıldız); dosya yoksa boş kalır. size 0: kendi boyu
static func ornament(id: String, size := 0.0) -> TextureRect:
	var tex := part(id)
	return picture(tex, size if size > 0.0 or tex == null else float(tex.get_width()))


# Yukarıdan inen zincir; hedefin üst kenarına asar gibi durur
static func chain(height: float) -> TextureRect:
	var t := TextureRect.new()
	t.texture = part("chain")
	t.stretch_mode = TextureRect.STRETCH_TILE
	t.size = Vector2(20, height)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


# İkon + sayı dizisi. rows: [["gold"], ["stone", "wood"]]
class Cost extends VBoxContainer:
	var nums := {}

	func _init(rows: Array, px: int, font_size: int):
		add_theme_constant_override("separation", 0)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var style = load("res://Scripts/UI/ui_style.gd")
		for r in rows:
			var line := HBoxContainer.new()
			line.add_theme_constant_override("separation", 4)
			for id in r:
				line.add_child(style.icon(id, px))
				var l: Label = style.text("", font_size, true, true)
				l.custom_minimum_size.x = px * 1.3
				line.add_child(l)
				nums[id] = l
			add_child(line)

	# Yetmeyen sayı kırmızı
	func show_cost(cost: Dictionary, have: Dictionary) -> void:
		for id in nums:
			var l: Label = nums[id]
			if l.text != str(cost[id]):
				l.text = str(cost[id])
			var short: bool = have[id] < cost[id]
			if l.get_meta("short", false) != short:
				l.set_meta("short", short)
				l.add_theme_color_override("font_color", RED if short else INK)
				l.add_theme_color_override("font_outline_color", CREAM)
				l.add_theme_constant_override("outline_size", 6 if short else 0)


# Altıgen yüz: işçi portresinin zemini ve yapı düğmesi. Düğmenin içindeyse onun hâlini izler.
class Hex extends Control:
	var id := "hex_plate"

	func _init(part_id: String):
		id = part_id
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _ready():
		if get_parent() is BaseButton and id == "hex_btn":
			get_parent().draw.connect(queue_redraw)

	func _draw():
		var style = load("res://Scripts/UI/ui_style.gd")
		var state := ""
		if id == "hex_btn":
			var mode: int = get_parent().get_draw_mode()
			state = {BaseButton.DRAW_HOVER: "_hover", BaseButton.DRAW_PRESSED: "_pressed", BaseButton.DRAW_HOVER_PRESSED: "_pressed"}.get(mode, "_normal")
		var tex: Texture2D = style.part(id + state)
		var dy: float = SHIFT.get(state.trim_prefix("_"), 0.0)
		if tex != null:
			var k := minf(size.x / tex.get_width(), size.y / tex.get_height())
			var s := tex.get_size() * k
			draw_texture_rect(tex, Rect2((size - s) / 2.0, s), false)
			return
		var r := size.y / 2.0 - 4.0
		_hex(size / 2.0 + Vector2(0, 5), r, Color("65412b"))
		_hex(size / 2.0 + Vector2(0, dy), r, Color("af7847") if state == "_hover" else Color("9c6b3f"))
		_hex(size / 2.0 + Vector2(0, dy), r * 0.84, Color("865c36"))

	func _hex(at: Vector2, r: float, col: Color):
		var pts := PackedVector2Array()
		for i in 6:
			pts.append(at + Vector2.UP.rotated(i * PI / 3.0) * r)
		draw_colored_polygon(pts, col)


# Haritanın üstünde gezen parçalar (balon, bonus tabelası) sabit panellerin altında veya üstünde kalmasın diye:
# yer bir panele değiyor mu? "floating" işaretli parçalar sayılmaz.
static func covered(at: Rect2, node: Node) -> bool:
	for c in node.get_children():
		if not c is Control or not c.visible or c.has_meta("floating"):
			continue
		if c is PanelContainer or c is Panel or c is BaseButton or c is TextureRect or c is ProgressBar:
			if c.get_global_rect().intersects(at):
				return true
		elif covered(at, c):
			return true
	return false


# ---- main ve bildirim köprüsü: düğüm yoksa (test, henüz eklenmemiş) sessizce geçer ----
static func sfx(from: Node, id: String, volume_db: float = -6.0) -> void:
	var main := from.get_tree().current_scene
	if main != null and main.has_method("play_sfx"):
		main.play_sfx(id, volume_db)

static func notify(from: Node, text_: String, kind: String = "bilgi") -> void:
	var t := from.get_parent().get_node_or_null("Tips")
	if t != null and t.has_method("notify"):
		t.notify(text_, kind)
