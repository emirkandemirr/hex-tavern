extends Node3D
# Savaş meydanı (studio/tasarim/ordu.md): giriş ekranından deneme, oyundan sefer. GameManager'a dokunmaz, kayıt okumaz ve yazmaz:
# sefer "sefer" meta'sıyla gelir, sonucu "sefer_sonuc" meta'sıyla döner (army_ui.gd). Kural savas.gd'de, 3D görünüm alan.gd'de; burası akış ve arayüz.
# Açılış: --screen 1 res://Scenes/Deneme/meydan.tscn

const Savas = preload("res://Scripts/Deneme/savas.gd")
const Alan = preload("res://Scripts/Deneme/alan.gd")
const Parca = preload("res://Scripts/Deneme/parca.gd")
const Kemik = preload("res://Scripts/Deneme/kemik.gd")
const UIStyle = preload("res://Scripts/UI/ui_style.gd")
const FX = preload("res://Scripts/FX/fx.gd")
const SFX := {
	"collect": preload("res://Assets/Audio/SFX/collect.wav"),
	"build": preload("res://Assets/Audio/SFX/build.wav"),
	"chime": preload("res://Assets/Audio/SFX/chime.wav"),
	"dice": preload("res://Assets/Audio/SFX/dice.wav"),
	"error": preload("res://Assets/Audio/SFX/error.wav"),
}
const FRONT_NAMES: Array[String] = ["Sol", "Orta", "Sağ"]
const TEAM_INFO := {
	"shield": ["char_shield", "Kalkanlılar", "Yenilince sancağı\nbir kez tutar"],
	"archer": ["char_archer", "Okçular", "Yandaki cepheye\nde 1 güç verir"],
}
const MORALE := [[2, "Kuru yola çıkış"], [3, "Bir tur bira"], [4, "İki tur bira"]]
const FOE_CARDS := [["kolay", "Kolay"], ["orta", "Orta"], ["zor", "Zor"]]
const BOARD := Vector2(536, 194)
const BONE_UP := Vector2(0, -118)   # sayılar başların üstünde çarpışır
const SHELF_H := 172.0
const SKIP := 7.0              # tıklayınca hücum bu kadar hızlanır

class Board:
	var panel: Panel
	var total: Label
	var state: Label
	var flag: Label
	var arrow: Control
	var seven: Control
	var wall: Control
	var tired: Control
	var foe: PanelContainer
	var foe_n: Label
	var verdict: PanelContainer
	var verdict_l: Label

var war := Savas.new()
var alan: Node3D
var ui: Control
var battle: Control            # savaş arayüzü
var overlay: Control           # başlangıç veya sonuç ekranı
var boards: Array[Board] = []
var teams: Array[Control] = []
var dice: Array[Control] = []
var labels: Array[Label] = []  # raftaki takım açıklamaları
var shelf: Panel
var note: PanelContainer
var hint: Label
var main_btn: Button
var round_sign: PanelContainer
var round_l: Label
var picked: Control
var charging := false
var fast := false
var morale := 3
var enemy := "orta"
var players: Array[AudioStreamPlayer] = []
var next_player := 0
var sefer := {}                # {dice, seed, strength, who, kinds, lesson}; boş = deneme
var fixed_seed := -1           # testte sabit zar için


func _ready():
	if get_tree().has_meta("sefer"):
		sefer = get_tree().get_meta("sefer")
		get_tree().remove_meta("sefer")
		war.kinds = sefer["kinds"]
		war.walls = sefer.get("walls", war.walls)
	for i in 5:
		var p := AudioStreamPlayer.new()
		add_child(p)
		players.append(p)
	alan = Alan.new()
	if sefer.has("walls"):
		alan.home = true
		alan.walls = war.walls
	add_child(alan)
	alan.clashed.connect(_on_clash)
	var layer := CanvasLayer.new()
	add_child(layer)
	ui = Control.new()
	ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(ui)
	UIStyle.fit_window(get_window())
	_build_battle()
	ui.resized.connect(_layout)
	get_window().size_changed.connect(func(): UIStyle.fit_window(get_window()))
	_layout.call_deferred()
	if sefer.is_empty():
		show_setup()
	else:
		morale = sefer["dice"]
		fixed_seed = sefer["seed"]
		for i in 3:      # portreler sahnenin ilk karesinde yanlış kadrajla çekiliyor
			await get_tree().process_frame
		begin()
	if get_tree().has_meta("from_title"):      # oyunun giriş ekranından gelindi
		get_tree().remove_meta("from_title")
		var top := CanvasLayer.new()
		top.layer = 5
		add_child(top)
		var back := Button.new()
		back.name = "ana_menu"
		back.text = "Ana menü"
		UIStyle.button(back, 20)
		back.position = Vector2(24, 20)
		back.pressed.connect(func(): get_tree().change_scene_to_file("res://Scenes/UI/main.tscn"))
		top.add_child(back)


func _exit_tree():
	Engine.time_scale = 1.0


func play_sfx(id: String, volume_db := -6.0):
	var p := players[next_player]
	next_player = (next_player + 1) % players.size()
	p.stream = SFX[id]
	p.volume_db = volume_db
	p.play()


# ---------- savaş arayüzü ----------
func _build_battle():
	battle = Control.new()
	battle.set_anchors_preset(Control.PRESET_FULL_RECT)
	battle.mouse_filter = Control.MOUSE_FILTER_STOP      # boş yere tıklama: elindekini cepheye koyar
	battle.gui_input.connect(_on_field_input)
	ui.add_child(battle)
	for f in 3:
		boards.append(_build_board())
	shelf = Panel.new()
	UIStyle.panel(shelf, "shelf")
	battle.add_child(shelf)
	note = PanelContainer.new()
	UIStyle.panel(note, "parchment")
	hint = UIStyle.text("", 20, true)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	note.add_child(hint)
	shelf.add_child(note)
	for i in war.kinds.size():
		var info: Array = TEAM_INFO[war.kinds[i]]
		var guest: bool = not sefer.is_empty() and int(sefer["who"][i]) < 0
		var name_: String = "Kuruçay'ın\ngönüllüleri" if guest else info[1]
		var l := UIStyle.text(name_ + ("\n" + _trait(war.kinds[i]) if war.kinds.size() < 4 else ""), 18)      # dört takım sığsın: özellik ipucunda
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.add_theme_constant_override("line_spacing", -4)
		shelf.add_child(l)
		labels.append(l)
	main_btn = Button.new()
	UIStyle.button(main_btn, 28, "btn_main")
	main_btn.pressed.connect(_on_main)
	shelf.add_child(main_btn)
	round_sign = PanelContainer.new()
	UIStyle.panel(round_sign, "plank")
	round_l = UIStyle.text("", 24, false, true)
	round_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	round_sign.add_child(round_l)
	battle.add_child(round_sign)
	battle.visible = false


# Takımın özelliği
func _trait(kind: String) -> String:
	return TEAM_INFO[kind][2]


func _build_board() -> Board:
	var b := Board.new()
	b.panel = Panel.new()
	UIStyle.panel(b.panel, "plank")
	b.panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	battle.add_child(b.panel)
	b.total = UIStyle.text("0", 58, false, true)
	b.total.position = Vector2(34, 10)
	b.total.size = Vector2(100, 76)
	b.state = UIStyle.text("", 20)
	b.state.position = Vector2(28, 82)
	b.state.size = Vector2(112, 30)
	b.flag = UIStyle.text("", 18)
	b.flag.position = Vector2(28, 112)
	b.flag.size = Vector2(112, 50)
	b.flag.add_theme_constant_override("line_spacing", -6)
	for l in [b.total, b.state, b.flag]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.panel.add_child(l)
	b.arrow = _tag("Ok +1")
	b.seven = _tag("Yedi +1")
	b.wall = _tag("Sur +2")
	b.wall.position = Vector2(14, -30)
	b.panel.add_child(b.wall)
	b.tired = _tag("Kalkan yoruldu")
	b.panel.add_child(b.tired)
	b.panel.add_child(b.arrow)
	b.panel.add_child(b.seven)
	b.foe = PanelContainer.new()
	UIStyle.panel(b.foe, "plank")
	b.foe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(UIStyle.text(sefer.get("name", "Düşman"), 22))
	b.foe_n = UIStyle.text("", 40, false, true)
	row.add_child(b.foe_n)
	b.foe.add_child(row)
	battle.add_child(b.foe)
	b.verdict = PanelContainer.new()
	UIStyle.panel(b.verdict, "slip")
	b.verdict.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.verdict_l = UIStyle.text("", 22, true, true)
	b.verdict_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.verdict.add_child(b.verdict_l)
	b.verdict.visible = false
	battle.add_child(b.verdict)
	return b


# Kendiliğinden gelen güç: parşömen fiş, tutulmaz
func _tag(t: String) -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UIStyle.box("slip", "", Vector4(14, 14, 14, 8)))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(UIStyle.text(t, 20, true, true))
	p.visible = false
	return p


func _layout():
	var s := ui.size
	shelf.position = Vector2(20, s.y - SHELF_H - 8)
	shelf.size = Vector2(s.x - 40, SHELF_H)
	note.position = Vector2(28, 26)
	note.size = Vector2(420, 108)
	hint.custom_minimum_size = Vector2(376, 0)
	main_btn.size = Vector2(300, 92)
	main_btn.position = Vector2(shelf.size.x - 334, 30)
	round_sign.position = Vector2(16, 12)
	for f in 3:
		var b := boards[f]
		var x: float = alan.to_ui(f, 0.0, s).x
		b.panel.size = BOARD
		b.panel.position = Vector2(x - BOARD.x / 2.0, s.y - SHELF_H - 16 - BOARD.y)
		b.foe.custom_minimum_size = Vector2(230, 72)
		b.foe.reset_size()
		b.foe.position = Vector2(x - b.foe.size.x / 2.0, 12)
		b.verdict.position = Vector2(x - b.verdict.size.x / 2.0, 12 + b.foe.size.y - 4)
	for i in labels.size():
		labels[i].position = _team_slot(i) - shelf.position + Vector2(Parca.TEAM_SIZE.x + 8, -8)
		labels[i].size = Vector2(190, 92)
	_place_pieces()
	for p in teams + dice:
		p.snap()


func _team_slot(i: int) -> Vector2:
	var free := shelf.size.x - 450.0 - 344.0      # not ile düğme arası
	return shelf.position + Vector2(452.0 + free * i / maxf(3.0, war.kinds.size()) + 4.0, 38)


func _die_slot(i: int) -> Vector2:
	var free := shelf.size.x - 450.0 - 344.0
	var wide := Parca.DIE_SIZE.x + 36.0
	return shelf.position + Vector2(450.0 + free / 2.0 + (i - war.dice.size() / 2.0) * wide + 18.0, 50)


# Parçaların evi: raf veya cephenin tahtası
func _place_pieces():
	for list in [teams, dice]:
		var count := [0, 0, 0]
		for p in list:
			var at: int = war.teams[p.index] if p.kind == "team" else war.dice_at[p.index]
			if at == Savas.TRAY:
				p.home = _team_slot(p.index) if p.kind == "team" else _die_slot(p.index)
				continue
			var base: Vector2 = boards[at].panel.position + Vector2(148, 14)
			p.home = base + (Vector2(count[at] * 120, 0) if p.kind == "team" else Vector2(count[at] * 90, 92))
			count[at] += 1
		if list == teams:
			for f in 3:
				boards[f].arrow.position = Vector2(148 + count[f] * 120 + 6, 26)


func _refresh():
	_place_pieces()
	var moved := war.moved_team()
	for p in teams:
		p.locked = charging or war.step != Savas.Step.TEAMS or (moved != Savas.TRAY and moved != p.index)
	for i in labels.size():
		labels[i].visible = war.step == Savas.Step.TEAMS and war.teams[i] == Savas.TRAY
	for p in dice:
		p.locked = charging or war.step != Savas.Step.DICE
	for f in 3:
		var b := boards[f]
		var w := war.power(f)
		var short: int = war.intent[f] - w["total"]
		b.total.text = str(w["total"])
		b.state.text = "yetiyor" if short <= 0 else "%d eksik" % short
		b.state.add_theme_color_override("font_color", Color("b6d678") if short <= 0 else UIStyle.CREAM)
		b.arrow.visible = w["arrows"] > 0
		b.seven.visible = w["seven"] > 0
		b.wall.visible = w["wall"] > 0
		b.tired.visible = war.spent[f] and war.has_shield(f) and war.step != Savas.Step.OVER
		b.tired.position = Vector2(110 if b.wall.visible else 14, -30)
		b.seven.get_child(0).text = "Yedi +%d" % w["seven"]
		b.seven.reset_size()
		b.seven.position = Vector2(BOARD.x - b.seven.size.x - 14, -30)
		b.flag.text = "Sancak\n" + _flag_text(war.flags[f])
		b.foe_n.text = str(war.intent[f])
	round_l.text = "Tur %d / %d" % [war.round_no, Savas.ROUNDS]
	round_sign.reset_size()
	match war.step:
		Savas.Step.TEAMS:
			main_btn.text = "Zarları at"
			main_btn.disabled = not war.can_roll()
			if war.round_no == 1:
				hint.text = "Takımlarını cephelere koy: sürükle ya da tıkla. Eksiği zarlar kapatır: 5-6 iki güç, ötekiler bir."
			elif moved == Savas.TRAY:
				hint.text = "Düşman yer değiştirdi. İstersen bir takımı oynat."
			else:
				hint.text = "Bu turun yer değişimi tamam. Vazgeçersen takımı geri koy."
		Savas.Step.DICE:
			main_btn.text = "Hücum"
			main_btn.disabled = Savas.TRAY in war.dice_at
			hint.text = "5 ve 6 iki güç, ötekiler bir. Toplamı yedi eden iki zar bir güç daha verir."
		Savas.Step.DONE:
			main_btn.text = "Sonraki tur"
			main_btn.disabled = false
			hint.text = "İki cephede sancağı önde bitiren kazanır."
		Savas.Step.OVER:
			main_btn.text = "Sonuç"
			main_btn.disabled = false
			hint.text = "Savaş bitti."
	if charging:
		main_btn.text = "Hücum"
		main_btn.disabled = true
		hint.text = "Hücum! Geçmek için tıkla."
	_show_targets()


func _flag_text(v: int) -> String:
	return "ortada" if v == 0 else ("%d önde" % v if v > 0 else "%d geride" % -v)


# Elde parça varken konabilecek tahtalar açılır, ötekiler söner
func _show_targets():
	for f in 3:
		var c := Color.WHITE
		if picked != null:
			c = Color(1.18, 1.18, 1.18) if _fits(picked, f) else Color(0.62, 0.62, 0.62)
		boards[f].panel.modulate = c


func _fits(p: Control, f: int) -> bool:
	return war.can_place(p.index, f) if p.kind == "team" else war.step == Savas.Step.DICE


# ---------- el ----------
func _front_at(at: Vector2) -> int:
	if at.y > shelf.position.y or at.y < 90.0:
		return Savas.TRAY
	for f in 3:
		var b := boards[f].panel
		if absf(at.x - b.position.x - BOARD.x / 2.0) < BOARD.x / 2.0 + 14.0:
			return f
	return Savas.TRAY


func _pick(p: Control):
	if picked != null and is_instance_valid(picked):
		picked.picked = false
	picked = p
	if p != null:
		p.picked = true
	_show_targets()


func _on_grab(p: Control):
	if p != picked:
		p.set_meta("fresh", true)      # bu basışta alındı; aynı yerde bırakılınca elde kalsın
		_pick(p)
		play_sfx("collect", -18.0)


func _on_tap(p: Control):
	if p.has_meta("fresh"):
		p.remove_meta("fresh")
	else:
		_pick(null)


func _on_drop(p: Control, at: Vector2):
	p.remove_meta("fresh")
	_put(p, _front_at(at))


func _on_field_input(e: InputEvent):
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and picked != null and not charging:
		_put(picked, _front_at(e.position))


func _put(p: Control, f: int):
	var ok: bool = war.place(p.index, f) if p.kind == "team" else war.put(p.index, f)
	_pick(null)
	if ok:
		play_sfx("build", -16.0)
		if p.kind == "team":
			alan.form(war.teams)
	else:
		play_sfx("error", -16.0)
	_refresh()


func _input(e: InputEvent):
	if charging and not fast and e is InputEventMouseButton and e.pressed:
		fast = true
		Engine.time_scale = SKIP
		get_viewport().set_input_as_handled()


# ---------- akış ----------
func begin():
	_clear_overlay()
	war.start(Savas.ENEMIES[enemy] if sefer.is_empty() else sefer["strength"], morale, fixed_seed)
	alan.clear()
	for p in teams + dice:
		p.queue_free()
	teams.clear()
	dice.clear()
	picked = null
	for i in war.kinds.size():
		var kind: String = war.kinds[i]
		var info: Array = TEAM_INFO[kind]
		alan.add_team(i, kind)
		var p := Parca.new()
		p.setup_team(i, info[0], Savas.POWER[kind], "%s: %s" % [info[1], _trait(kind).replace("\n", " ")])
		_add_piece(p)
		teams.append(p)
	battle.visible = true
	_new_round()
	_layout()


func _add_piece(p: Control):
	p.grabbed.connect(_on_grab)
	p.tapped.connect(_on_tap)
	p.dropped.connect(_on_drop)
	battle.add_child(p)


func _new_round():
	for p in dice:
		p.queue_free()
	dice.clear()
	for b in boards:
		b.verdict.visible = false
	alan.stand_all()
	alan.set_foes(war.intent)
	alan.form(war.teams)
	_refresh()


func _on_main():
	_pick(null)
	match war.step:
		Savas.Step.TEAMS:
			if war.roll():
				play_sfx("dice", -8.0)
				for i in war.dice.size():
					var p := Parca.new()
					p.setup_die(i, war.dice[i], Savas.die_power(war.dice[i]), i * 0.12)
					_add_piece(p)
					dice.append(p)
				_refresh()
				for i in dice.size():
					dice[i].position = dice[i].home + Vector2(260 - i * 40, -120)
		Savas.Step.DICE:
			if not Savas.TRAY in war.dice_at:
				_charge()
		Savas.Step.DONE:
			war.next_round()
			_new_round()
		Savas.Step.OVER:
			show_result()


func _charge():
	charging = true
	fast = false
	var res := war.charge()
	var archers: Array = range(war.kinds.size()).filter(func(i): return war.kinds[i] == "archer").map(func(i): return war.teams[i])
	# tahtadaki sancak yazısı canlandırmayla birlikte değişsin
	var after := war.flags.duplicate()
	for f in 3:
		war.flags[f] = after[f] - res[f]["move"]
	_refresh()
	for r in res:
		var f: int = r["front"]
		_throw_bones(r)
		await alan.charge(r, archers.filter(func(at): return absi(at - f) <= 1))
		war.flags[f] = after[f]
		_verdict(r)
		await get_tree().create_timer(0.35).timeout
	Engine.time_scale = 1.0
	charging = false
	_refresh()


# Gücümüz aşağıdan, düşmanınki yukarıdan gelir; çarpışınca küçük olan çatlayıp düşer
func _throw_bones(r: Dictionary):
	var f: int = r["front"]
	var mid: Vector2 = alan.to_ui(f, war.flags[f], ui.size) + BONE_UP
	var half := Vector2(Kemik.SIDE, Kemik.SIDE) / 2.0
	var mine := Kemik.new(r["power"]["total"], false)
	var foe := Kemik.new(r["enemy"], true)
	mine.position = boards[f].panel.position + Vector2(20, 0)
	foe.position = boards[f].foe.position + Vector2(70, 0)
	var spots := {mine: mid + Vector2(-Kemik.SIDE * 0.5 - 2, 0) - half, foe: mid + Vector2(Kemik.SIDE * 0.5 + 2, 0) - half}
	for k in spots:
		k.z_index = 8
		battle.add_child(k)
		var out := -110.0 if k == mine else 110.0
		var tw: Tween = k.create_tween()
		tw.tween_property(k, "position", spots[k] + Vector2(out, 0), 0.24).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(k, "position", spots[k], 0.14).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
		tw.tween_property(k, "position", spots[k] + Vector2(out * 0.16, 0), 0.08)
		tw.tween_property(k, "position", spots[k], 0.12)
		tw.tween_interval(0.5)
		var lost: bool = (k == mine) != r["won"]
		if lost:
			tw.tween_callback(k.break_up)
			tw.tween_property(k, "rotation", 0.5 * signf(out), 0.3)
			tw.parallel().tween_property(k, "position", spots[k] + Vector2(out * 0.5, 90), 0.3).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
			tw.parallel().tween_property(k, "modulate:a", 0.0, 0.3)
		else:
			tw.tween_interval(0.75)
			tw.tween_property(k, "modulate:a", 0.0, 0.2)
		tw.tween_callback(k.queue_free)


func _on_clash(f: int):
	play_sfx("build", -6.0)
	var mid: Vector2 = alan.to_ui(f, war.flags[f], ui.size) + BONE_UP
	FX.burst(battle, mid, Color("fdecc5"), 12, 190.0, 0.22)


func _verdict(r: Dictionary):
	var b := boards[r["front"]]
	var gap := absi(r["power"]["total"] - r["enemy"])
	var how := "%d fazla" % gap if gap > 0 else "başa baş"
	if r["won"]:
		b.verdict_l.text = "Öne geçtik, %s" % how if r["flag"] == 1 else "İlerledik, %s" % how
	elif r["held"]:
		b.verdict_l.text = ("Sur tuttu, %d eksik" if r["by_wall"] else "Kalkan tuttu, %d eksik") % gap
	else:
		b.verdict_l.text = "Geri itildik, %d eksik" % gap
	b.verdict_l.add_theme_color_override("font_color", UIStyle.GREEN if r["won"] else (UIStyle.INK if r["held"] else UIStyle.RED))
	b.verdict.visible = true
	b.verdict.reset_size()
	b.verdict.position.x = b.panel.position.x + (BOARD.x - b.verdict.size.x) / 2.0
	b.flag.text = "Sancak\n" + _flag_text(r["flag"])
	play_sfx("chime" if r["won"] else "error", -14.0)


# ---------- başlangıç ve sonuç ----------
func _clear_overlay():
	if overlay != null:
		overlay.queue_free()
		overlay = null


func _open_overlay(kind: String) -> VBoxContainer:
	_clear_overlay()
	overlay = CenterContainer.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	ui.add_child(overlay)
	var p := PanelContainer.new()
	UIStyle.panel(p, kind)
	overlay.add_child(p)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	p.add_child(col)
	return col


func _centered(l: Label) -> Label:
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


func show_setup():
	battle.visible = false
	alan.clear()
	var col := _open_overlay("sign")
	col.add_child(_centered(UIStyle.text("Deneme meydanı", 40, false, true)))
	var sheet := PanelContainer.new()
	UIStyle.panel(sheet, "parchment")
	sheet.add_child(_centered(UIStyle.text("Üç cephe, üç tur. Düşmanın nereye yüklendiğini görürsün.\nGücün onunkine yeterse sancak ilerler. İki cephede önde bitiren kazanır.", 22, true)))
	col.add_child(sheet)
	_choices(col, "Yola çıkmadan ne içelim?", MORALE.map(func(m): return [m[0], m[1], "%d zar" % m[0]]), func(): return morale, func(v): morale = v)
	_choices(col, "Karşımıza kim çıksın?", FOE_CARDS.map(func(c): return [c[0], c[1], "her tur %d güç" % Savas.ENEMIES[c[0]]]), func(): return enemy, func(v): enemy = v)
	var go := Button.new()
	go.name = "go"
	UIStyle.button(go, 30, "btn_main")
	go.text = "Meydana çık"
	go.custom_minimum_size = Vector2(340, 84)
	go.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	go.pressed.connect(begin)
	col.add_child(go)


# Yan yana üç takoz; seçilenin köşesinde mühür
func _choices(col: Control, title: String, options: Array, now: Callable, choose: Callable):
	col.add_child(_centered(UIStyle.text(title, 26, false, true)))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 22)
	col.add_child(row)
	var seals := []
	for o in options:
		var b := Button.new()
		UIStyle.button(b, 24, "card")
		b.name = "secim_%s" % o[0]
		b.custom_minimum_size = Vector2(290, 116)
		var in_ := VBoxContainer.new()
		in_.alignment = BoxContainer.ALIGNMENT_CENTER
		in_.add_theme_constant_override("separation", -2)
		in_.add_child(_centered(UIStyle.text(o[1], 26, true, true)))
		in_.add_child(_centered(UIStyle.text(o[2], 20, true)))
		UIStyle.inside(b, in_, Rect2(16, 10, 258, 90))
		var seal := UIStyle.ornament("seal", 54)
		b.add_child(seal)
		seal.position = Vector2(238, -14)
		seal.size = Vector2(54, 54)
		seal.visible = o[0] == now.call()
		seals.append(seal)
		b.pressed.connect(func():
			choose.call(o[0])
			play_sfx("collect", -14.0)
			for s in seals:
				s.visible = s == seal)
		row.add_child(b)


func show_result():
	battle.visible = false
	var res := war.result()
	var col := _open_overlay("invite_grand" if res > 0 else "invite")
	col.add_child(_centered(UIStyle.text({1: "Meydan bizim!", 0: "Berabere", -1: "Bu sefer onlar güçlüydü"}[res], 44, true, true)))
	col.add_child(_centered(UIStyle.text({1: "İki cephede sancağımız önde. Bira bizden.", 0: "Kimse iki cephede öne geçemedi. Herkes evine döner.", -1: "İki cephede geri itildik. Kimse yaralanmadı, tekrar deneriz." if sefer.is_empty() else ("İki cephede geri itildik. Alacaklarını alıp evlerine dönüyorlar." if sefer.has("walls") else "İki cephede geri itildik. Oradaki takımlar dinlenecek, sonra yine deneriz.")}[res], 22, true)))
	var grid := GridContainer.new()
	grid.columns = 5
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grid.add_theme_constant_override("h_separation", 40)
	grid.add_theme_constant_override("v_separation", 8)
	col.add_child(grid)
	for t in ["Cephe", "1. tur", "2. tur", "3. tur", "Sancak"]:
		grid.add_child(_centered(UIStyle.text(t, 20, true, true)))
	for f in 3:
		grid.add_child(UIStyle.text(FRONT_NAMES[f], 24, true, true))
		for r in war.log_:
			var l := _centered(UIStyle.text("", 22, true))
			l.text = "%d / %d" % [r[f]["power"]["total"], r[f]["enemy"]]
			l.add_theme_color_override("font_color", UIStyle.GREEN if r[f]["won"] else (UIStyle.INK if r[f]["held"] else UIStyle.RED))
			grid.add_child(l)
		var end := _centered(UIStyle.text(_flag_text(war.flags[f]), 24, true, true))
		end.add_theme_color_override("font_color", UIStyle.GREEN if war.flags[f] > 0 else (UIStyle.RED if war.flags[f] < 0 else UIStyle.INK))
		grid.add_child(end)
	col.add_child(_centered(UIStyle.text("Bizim güç / düşman gücü. Yeşil: ilerledik. Kırmızı: geri gittik. Siyah: kalkan%s tuttu." % (" ya da sur" if sefer.has("walls") else ""), 18, true)))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 24)
	col.add_child(row)
	var ends := [["eve", "Eve dön", "btn_main", go_home]] if not sefer.is_empty() else [["ayar", "Başka düşman", "btn", show_setup], ["again", "Bir daha", "btn_main", begin]]
	for d in ends:
		var b := Button.new()
		b.name = d[0]
		UIStyle.button(b, 26, d[2])
		b.text = d[1]
		b.custom_minimum_size = Vector2(270, 80)
		b.pressed.connect(d[3])
		row.add_child(b)
	play_sfx("chime" if res > 0 else "collect", -8.0)
	if res > 0:
		alan.cheer()


# Sefer bitti: sonuç ağaçta oyuna döner
func go_home():
	get_tree().set_meta("sefer_sonuc", {"result": war.result(), "fronts": range(3).filter(func(f): return war.flags[f] < 0), "lost": range(war.teams.size()).filter(func(i): return war.flags[war.teams[i]] < 0)})
	get_tree().change_scene_to_file("res://Scenes/UI/main.tscn")
