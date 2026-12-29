extends Node2D

var worker_scene = preload("res://Scripts/WorkerScr/worker.tscn")
var blacksmith_scene = preload("res://Scenes/Buildings/Blacksmith.tscn")

@onready var world_map = $WorldMap
@onready var tile_map = $WorldMap/TileMapLayer
@onready var manual_worker = $WorldMap/Worker

@onready var gold_label: Label = $CanvasLayer/ResourcePanel/TextureRect4/GoldLabel
@onready var wood_label: Label = $CanvasLayer/ResourcePanel/TextureRect2/WoodLabel
@onready var wheat_label: Label = $CanvasLayer/ResourcePanel/TextureRect3/WheatLabel
@onready var stone_label: Label = $CanvasLayer/ResourcePanel/TextureRect/StoneLabel
@onready var beer_label: Label = $CanvasLayer/ResourcePanel/TextureRect5/BeerLabel

@onready var build_button = $CanvasLayer/BuildButton
@onready var farmer_button = $CanvasLayer/FarmerButton
@onready var miner_button = $CanvasLayer/MinerButton

@onready var build_menu = $CanvasLayer/BuildMenu
@onready var btn_toggle_menu = $CanvasLayer/BtnToggleMenu
@onready var btn_build_blacksmith = $CanvasLayer/BuildMenu/HBoxContainer/BtnBuildBlacksmith

var build_menu_start_pos = Vector2.ZERO
var is_menu_open = false
var current_ghost = null

# Bina tanimlari: ad, sahne, maliyet, etki (apply), kosul (can_build)
const UIStyle = preload("res://Scripts/UI/ui_style.gd")
const BUILDINGS = {
	"blacksmith": {"name": "Demirci", "res": "stone", "scene": "res://Scenes/Buildings/Blacksmith.tscn", "cost": {"gold": 100, "stone": 10, "wood": 10}},
	"windmill": {"name": "Değirmen", "res": "wheat", "scene": "res://Scenes/Buildings/Windmill.tscn", "cost": {"gold": 80, "wood": 15, "stone": 10}},
	"lumbermill": {"name": "Kereste", "res": "wood", "scene": "res://Scenes/Buildings/Lumbermill.tscn", "cost": {"gold": 80, "stone": 15, "wood": 10}},
}
# ---- SES ----
const Sfx = preload("res://Scripts/FX/sfx.gd")
var sound: Node      # ortam ve iş sesleri: Scripts/FX/sound.gd
var sfx_players = []
var sfx_next = 0
var sfx_last_ms = {}
var last_amounts = {}

func setup_audio():
	for i in 6:
		var p = AudioStreamPlayer.new()
		p.process_mode = Node.PROCESS_MODE_ALWAYS   # hafta özeti oyunu duraklatırken de çalsın
		add_child(p)
		sfx_players.append(p)
	sound = preload("res://Scripts/FX/sound.gd").new()
	sound.setup(self)
	add_child(sound)
	last_amounts = GameManager.resources.duplicate()
	GameManager.goal_changed.connect(func(): play_sfx("chime"))
	GameManager.zar_atildi.connect(_on_dice)

# Zar sesi yalnız jeton yerleştirildiyse; eşleşme belirgin
func _on_dice(n: int):
	if GameManager.placed_tokens == 0:
		return
	var hit = get_tree().get_nodes_in_group("resources").any(func(r): return token_of(r) != null and (token_of(r).number == n or n == 7 and "seven" in GameManager.medals))
	play_sfx("dice", -8.0 if hit else -20.0)

func play_sfx(name: String, volume_db: float = -6.0):
	var now = Time.get_ticks_msec()
	if now - sfx_last_ms.get(name, -1000) < (1000 if name == "coin" else 120):
		return
	sfx_last_ms[name] = now
	var p = sfx_players[sfx_next]
	sfx_next = (sfx_next + 1) % sfx_players.size()
	p.stream = Sfx.pick(name)
	p.volume_db = volume_db
	p.play()

# ---- HARITA GENISLEMESI ----
const RES_SCENES = {
	"wood": "res://Resources/Items/tree.tscn",
	"wheat": "res://Resources/Items/WheatFarm.tscn",
	"stone": "res://Resources/Items/StoneMine.tscn",
	"fish": "res://Resources/Items/Lake.tscn",
	"game": "res://Resources/Items/Hunt.tscn",
	"grape": "res://Resources/Items/Vineyard.tscn",
}
const RES_SCALE = {"wood": 1.15, "wheat": 1.09, "stone": 1.09, "fish": 1.09, "game": 1.09, "grape": 1.09}
const MAP_MIN = Vector2i(0, 0)
const MAP_MAX = Vector2i(12, 11)
var fog_layer: TileMapLayer
var hint_label: Label
var unlocked = []   # kayit: [x, y, kaynak_turu]

func unlock_cost() -> int:
	var n = unlocked.size() - gift_cells
	return maxi(80 + 50 * n, 40 + 60 * n)

func setup_fog():
	fog_layer = TileMapLayer.new()
	fog_layer.tile_set = tile_map.tile_set
	fog_layer.scale = tile_map.scale
	fog_layer.position = tile_map.position
	fog_layer.modulate = Color(0.55, 0.6, 0.72, 0.7)
	world_map.add_child(fog_layer)
	world_map.move_child(fog_layer, tile_map.get_index() + 1)
	refresh_fog()
	hint_label = Label.new()
	UIStyle.label(hint_label, 21)
	hint_label.add_theme_constant_override("outline_size", 8)
	hint_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint_label.z_index = 10
	$CanvasLayer.add_child(hint_label)

const ROOF = 92.0            # hücre merkezinden çatıya, dünya pikseli

func reveal_cell(cell: Vector2i):
	$Camera2D.reveal(world_map.to_global(cell_to_world(cell)).y - ROOF)

# Şehir olunca harita her yönde bir hücre büyür: yalnız sisin sınırı değişir, açılmış hiçbir hücre oynamaz
func map_grow() -> int:
	return 1 if GameManager.stage >= 3 else 0

func refresh_fog():
	fog_layer.clear()
	var low = MAP_MIN - Vector2i.ONE * map_grow()
	var high = MAP_MAX + Vector2i.ONE * map_grow()
	$Camera2D.room = Vector2(131.0, 82.5) * map_grow()
	for c in tile_map.get_used_cells():
		for n in tile_map.get_surrounding_cells(c):
			if tile_map.get_cell_source_id(n) == -1 and n.x >= low.x and n.y >= low.y and n.x <= high.x and n.y <= high.y:
				fog_layer.set_cell(n, 1, Vector2i(0, 0))

# Bölge içeriği oyun tohumundan gelir, açma sırasından bağımsızdır (studio/seviye/genisleme.md C1)
const TRACE_ON = true        # false: iz oyuncuya gösterilmez, kötü şans koruması yine çalışır
const TRACE_NAMES = {"wood": "ağaç", "wheat": "buğday", "stone": "taş", "fish": "göl", "game": "av", "grape": "asma"}
var map_seed: int = 0
var wild = {}                # "fish", "game", "grape" -> kesin göl, av yeri ve bağ çıkan hücre; her oyunda birer tane
var gift_cells = 0           # 0.7'den önceki kayda bedava açılan bölgeler: fiyatı artırmaz

func cell_hash(c: Vector2i) -> int:
	var h: int = ((c.x * 73856093) ^ (c.y * 19349663) ^ (map_seed * 83492791)) & 0x7fffffff
	h = ((h ^ (h >> 13)) * 1274126177) & 0x7fffffff
	return h ^ (h >> 16)

func cell_type(c: Vector2i) -> String:      # 22:16:12:8:8
	for k in wild:
		if wild[k] == c:
			return k.rstrip("23")      # limanda "fish2", "fish3"
	if (cell_hash(c) / 6600) % 100 < 9:          # bağ; öbür hücrelerin izi eski kayıttaki gibi kalır
		return "grape"
	var t = cell_hash(c) % 66
	if GameManager.inns.land(t) != "":
		return GameManager.inns.land(t)
	return "wood" if t < 22 else ("wheat" if t < 38 else ("stone" if t < 50 else ("fish" if t < 58 else "game")))

func sure_cell(c: Vector2i) -> bool:         # boş çıkmaz
	return luck_protected() or c in wild.values()

# Tavernaya yakın sisli hücrelerden ikisi. Eski kayıtta (gift) en yakın ikisi bedava açılır.
func setup_wild(save: Dictionary):
	for k in save.get("wild", {}):
		wild[str(k)] = Vector2i(int(save["wild"][k][0]), int(save["wild"][k][1]))
	gift_cells = int(save.get("gift_cells", 0))

func pick_wild(gift: bool):
	if wild.is_empty():
		pick_food(gift)
	if not wild.has("grape"):    # biraz daha uzakta: şarap sonra gelir
		var far = near_fog().filter(func(c): return not c in wild.values()).slice(5, 18)
		far.sort_custom(func(a, b): return cell_hash(a) < cell_hash(b))
		if not far.is_empty():
			wild["grape"] = far[0]

func near_fog() -> Array:
	var home = $WorldMap/Tavern.position
	var near = fog_layer.get_used_cells()
	near.sort_custom(func(a, b): return cell_to_world(a).distance_to(home) < cell_to_world(b).distance_to(home))
	return near

func pick_food(gift: bool):
	var near = near_fog()
	if not gift:                 # ilk sekizden, haritanın tohumuna göre
		near = near.slice(0, 8)
		near.sort_custom(func(a, b): return cell_hash(a) < cell_hash(b))
	for k in GameManager.inns.sure():
		if near.is_empty():
			return
		wild[k] = near.pop_front()
		if gift:
			do_unlock(wild[k], k)
			unlocked.push_front(unlocked.pop_back())      # hediye son bölge sayılmaz: boştan sonraki koruma bozulmasın
			gift_cells += 1

# Görünüm ve ipucu bunu kullanır: sisli hücrenin izi, gösterilecek bir şey yoksa ""
func cell_trace(c: Vector2i) -> String:
	return cell_type(c) if TRACE_ON and fog_layer.get_cell_source_id(c) != -1 else ""

func luck_protected() -> bool:               # ilk bölge ve boştan sonraki bölge boş çıkmaz
	return unlocked.is_empty() or str(unlocked.back()[2]) == ""

# Kadir'in kampı: sisin kıyısında, tavernanın sağında; göl, av ve bağ olmasın
func camp_cells() -> Array:
	var all = near_fog().filter(func(c): return not c in wild.values())
	var home: Vector2 = $WorldMap/Tavern.position
	var right = all.filter(func(c): return cell_to_world(c).x > home.x)
	if not right.is_empty(): all = right
	all.sort_custom(func(a, b): return absf(cell_to_world(a).y - home.y) < absf(cell_to_world(b).y - home.y))      # solda, üstte ve altta tabelaların arkasında kalıyor
	return all.slice(0, 1)

func roll_resource(c: Vector2i) -> String:
	if (cell_hash(c) / 66) % 100 < 34 and not sure_cell(c):
		return ""
	return cell_type(c)

func spawn_resource(cell: Vector2i, type: String):
	if type == "":
		return
	var n = load(RES_SCENES[type]).instantiate()
	world_map.add_child(n)
	n.position = cell_to_world(cell) - Vector2(82, 90) * RES_SCALE[type]

func do_unlock(cell: Vector2i, type: String):
	tile_map.set_cell(cell, 1, Vector2i(0, 0))
	unlocked.append([cell.x, cell.y, type])
	GameManager.stories.opened(cell)
	GameManager.stats["unlocked"] = unlocked.size()
	GameManager.check_goals()
	spawn_resource(cell, type)
	fit_beam()
	refresh_bonuses()
	refresh_fog()

# ---- arazi açma ---- Yapı rafındaki "Araziyi aç": kaynağa tıklayınca parasıyla kaldırılır, yol ve yapıya yer açılır
var clearing = false
var cleared = []             # [x, y]: kaldırılan kaynakların hücreleri, kayda yazılır

func res_cell(res: Node2D) -> Vector2i:
	return global_to_cell(res.get_node("Sprite2D").global_position)

func why_clear(res) -> String:
	if res == null:
		return "Kaldırmak için bir kaynağa tıkla."
	if token_of(res) != null:
		return "Önce üstündeki zar jetonunu sağ tıkla geri al."
	var left = get_tree().get_nodes_in_group("resources").filter(func(r): return r.resource_type == res.resource_type and not r.is_queued_for_deletion()).size()
	var keep = GameManager.CLEAR_KEEP.get(res.resource_type, 1)
	if left <= keep:
		return "Son %s kaldırılamaz." % GameManager.ORDER_NAMES[res.resource_type].to_lower() if keep == 1 else "En az %d %s kalmalı." % [keep, GameManager.ORDER_NAMES[res.resource_type].to_lower()]
	return "" if GameManager.can_afford(GameManager.clear_cost(cleared.size())) else missing_text(GameManager.clear_cost(cleared.size()))

func start_clearing():
	if not GameManager.can_afford(GameManager.clear_cost(cleared.size())):
		error(missing_text(GameManager.clear_cost(cleared.size())))
		return
	if GameManager.token_hand != 0:
		error("Önce elindekini yerleştir.")
		return
	clearing = true
	if is_menu_open:
		toggle_build_menu()

func clear_resource(res):
	var no = why_clear(res)
	if no != "":
		error(no)
		return
	var cost = GameManager.clear_cost(cleared.size())
	GameManager.spend(cost)
	var cell = res_cell(res)
	FloatText.show(world_map, cell_to_world(cell), "-%d altın" % cost["gold"], UIStyle.GOLD_LIGHT)
	preload("res://Scripts/FX/fx.gd").burst(world_map, cell_to_world(cell), UIStyle.CREAM, 16, 90.0, 0.3)
	remove_resource(res)
	cleared.append([cell.x, cell.y])
	play_sfx("build", -4.0)
	refresh_bonuses()
	refresh_build_buttons()
	clearing = GameManager.can_afford(GameManager.clear_cost(cleared.size()))      # elde kalır: arka arkaya açılır
	save_now.call_deferred()

func remove_resource(res: Node2D):
	for w in world_map.get_children():
		if not "target_tree" in w:
			continue
		if w.bekleyen_kaynak == res:
			w.bekleyen_kaynak = null
		if w.target_tree == res:
			if w.current_state == w.State.HARVESTING:
				w.yuku_al()      # ayrılan yük kaybolmasın
			w.target_tree = null
	res.free()

func resource_at(cell: Vector2i):
	for r in get_tree().get_nodes_in_group("resources"):
		if res_cell(r) == cell:
			return r
	return null

func try_unlock(cell: Vector2i):
	var cost = unlock_cost()
	if GameManager.resources["gold"] >= cost:
		GameManager.add_resource("gold", -cost)
		do_unlock(cell, roll_resource(cell))
		reveal_cell(cell)      # do_unlock'ta değil: kayıt açılırken kamera kaymasın
		play_sfx("build", -3.0)
		var at = cell_to_world(cell)
		FloatText.show(world_map, at, "-%d altın" % cost, UIStyle.GOLD_LIGHT)
		if unlocked.back()[2] == "":
			FloatText.show(world_map, at, "Boş arazi: yapı kurabilirsin", UIStyle.CREAM, 0.9)
		save_now.call_deferred()
	else:
		error("Bu bölge için %d altın daha gerekli." % (cost - GameManager.resources["gold"]))

const FloatText = preload("res://Scripts/WorkerScr/float_text.gd")
var tips: Control            # Scripts/UI/tips_ui.gd: notify(metin, tür), tip(id)

func error(metin: String):
	play_sfx("error")
	tips.notify(metin, "hata")

func missing_text(cost: Dictionary) -> String:
	return GameManager.missing_text(cost)

var placing_id = ""
var placed_buildings = []   # kayit icin: {id, x, y}
var goal_label: Label
var win_label: Label
var win_text: Label
var win_panel: PanelContainer
var sound_button: Button
var trader_panel: Control
var event_panel: Control     # Scripts/UI/happening_ui.gd: mevsim olayı
var dice_board: Control      # Scripts/UI/dice_ui.gd: zar tablosu
var army_board: Control      # Scripts/UI/army_ui.gd: kışla ve Taşkale
var title_screen: CanvasLayer    # Scripts/UI/title_ui.gd
var sound_icon: TextureRect
var build_buttons = {}
var tavern_button: Button
var token_button: Button
var hand_token_node: Node2D
const TokenScript = preload("res://Scenes/Components/resource_token.gd")
var goal_bar: ProgressBar
var goal_how: Label
var goal_step: Label         # "Hedef 3/8"
var goal_count: Label        # "0/2"
var goal_panel: PanelContainer
var goal_open: Button        # büyüme hedefinin panosunu açar
var path_seen := []          # bittiği söylenmiş büyüme hedefleri
var orders_panel: Control
var village: Node           # Scripts/Managers/village.gd: taş yol ve evler
var village_board: Control   # Scripts/UI/village_ui.gd
var road_button: Button
var house_button: Button
var menu_board: Control      # Scripts/UI/menu_ui.gd: tahtadaki tarifler
var guests: Node             # Scripts/Managers/guests.gd: görev misafirleri ve sözler
var win_seen := false        # tebrik paneli oturumda bir kez açılır
var new_game_panel: PanelContainer

# Başlangıç yerleşimi: 1 ve 2 = eski kayıtlar (2 = sahnedeki hali), 3 = yeni oyunlar. Jeton ve binalar konumla kayıtlı olduğundan
# eski kayıt kendi yerleşiminde açılır (studio/seviye/harita.md, baslangic_v3.md).
const LEGACY_POS = {"Tree": Vector2(429.7, 364), "WheatFarm": Vector2(565.6, 534.4), "DiceTower": Vector2(1235, 476.5)}
const V3_POS = {"Tree": Vector2(429.7, 364), "WheatFarm2": Vector2(1024.1, 616.9)}
const V3_MINE = Vector2i(8, 4)
const V3_BUILDINGS = {"lumbermill": Vector2i(4, 6), "windmill": Vector2i(8, 7), "blacksmith": Vector2i(8, 6)}
var layout = 3

func apply_layout(save: Dictionary):
	layout = 3 if save.is_empty() else int(save.get("layout", 1))
	var moved = {1: LEGACY_POS, 3: V3_POS}.get(layout, {})
	if moved.is_empty():
		return
	for n in moved:
		world_map.get_node(n).position = moved[n]
	if layout == 3:
		spawn_resource(V3_MINE, "stone")
	for w in world_map.get_children():   # işçiler hedefini _ready'de, yeni yere göre seçti
		if "assigned_job" in w and w.assigned_job != "none":
			w.find_and_go_to_resource()

func _ready():
	get_window().size_changed.connect(fit_ui)
	UIStyle.fit_window(get_window())
	var save = GameManager.load_game()
	map_seed = int(save.get("map_seed", randi() & 0x7fffffff))
	apply_layout(save)
	GameManager.resource_changed.connect(_on_resource_changed)
	GameManager.goal_changed.connect(update_goal_ui)
	
	update_ui_all()
	update_worker_counts()
	setup_food_labels()
	for l in [gold_label, wood_label, wheat_label, stone_label, beer_label]:
		if l:
			l.add_theme_color_override("font_outline_color", Color(0.12, 0.07, 0.03))
			l.add_theme_constant_override("outline_size", 10)
			l.add_theme_color_override("font_color", Color.WHITE)
	setup_build_buttons()
	setup_fog()
	setup_wild(save)
	tips = preload("res://Scripts/UI/tips_ui.gd").new()
	village = preload("res://Scripts/Managers/village.gd").new()
	village.setup(self)
	add_child(village)
	restore_from_save(save)
	village.from_save(save.get("village", {}))
	GameManager.founded.connect(village.found)
	GameManager.work_done.connect(village.work_finished)
	GameManager.aged_ready.connect(func(n): tips.notify("Fıçıcıların %d birası hazır, bu hafta %%60 pahalı gider." % n, "iyi"))
	pick_wild(not save.is_empty())
	if not save.is_empty() and not save.has("wild"):
		tips.news("Yenilik: bira artık kendi kendine satılmıyor. Müşteri masada ister; soldaki fişe basar ya da garson alırsın. Tarifleri Menü düğmesinden seç.")
		if gift_cells > 0:
			tips.news("Haritanın kenarında bir göl ve bir av yeri açıldı. İşçi menüsünden balıkçı ve avcı al.")
	if not save.is_empty() and not save.get("wild", {}).has("grape") and wild.has("grape"):
		tips.news("Yenilik: şarap. Haritada asma izini bul, bölgeyi aç, bağcı al. Üzüm kilerdeki fıçı istifinde şarap olur.")
	if GameManager.stage >= 3 and not save.get("interior", {}).has("deep_week"):
		tips.news("Yenilik: çatı katı ve mahzen. Döşe ve büyüt, Odalar: kiler tamamsa mahzen kazdır, üst kat dolunca çatıya çık.")
	if GameManager.stage >= 2 and not save.get("interior", {}).has("loft_week"):
		tips.news("Yenilik: üst kat. Misafir odan tamamsa Döşe ve büyüt, Odalar sekmesinden kat çık; yatakhane, yolcu ve konak odası kur.")
	if GameManager.goals_done():
		GameManager.inns.open_all()
	win_seen = GameManager.goals_done()   # kayıt zaten bitmişse tebrik paneli açılmaz
	setup_audio()
	setup_goal_ui()
	setup_ui_theme()
	var ou = preload("res://Scripts/UI/orders_ui.gd").new()
	$CanvasLayer.add_child(ou)
	orders_panel = ou
	menu_board = preload("res://Scripts/UI/menu_ui.gd").new()
	menu_board.setup(self)
	$CanvasLayer.add_child(menu_board)
	ou.menu_btn.pressed.connect(func():
		if village_board.visible: village_board.toggle()
		if army_board.visible: army_board.toggle()
		if dice_board.visible: dice_board.toggle()
		if event_panel.visible: event_panel.toggle()
		menu_board.toggle())
	village_board = preload("res://Scripts/UI/village_ui.gd").new()
	village_board.setup(self)
	$CanvasLayer.add_child(village_board)
	ou.village_btn.pressed.connect(village_board.toggle)
	var trader = preload("res://Scripts/UI/trader_ui.gd").new()
	trader_panel = trader
	trader.setup(self)
	$CanvasLayer.add_child(trader)
	event_panel = preload("res://Scripts/UI/happening_ui.gd").new()
	event_panel.setup(self)
	$CanvasLayer.add_child(event_panel)
	dice_board = preload("res://Scripts/UI/dice_ui.gd").new()
	dice_board.setup(self)
	$CanvasLayer.add_child(dice_board)
	var debt = preload("res://Scripts/UI/inn_ui.gd").new()
	debt.setup(self)
	$CanvasLayer.add_child(debt)
	army_board = preload("res://Scripts/UI/army_ui.gd").new()
	army_board.setup(self)
	$CanvasLayer.add_child(army_board)
	path_seen = GameManager.PATH.filter(GameManager.path_met)
	GameManager.village_changed.connect(_path_changed)
	GameManager.army.changed.connect(_path_changed)
	GameManager.interior_changed.connect(_path_changed)
	place_orders_panel()
	$CanvasLayer.add_child(preload("res://Scripts/UI/feast_ui.gd").new())
	$CanvasLayer.add_child(preload("res://Scripts/UI/week_ui.gd").new())
	$CanvasLayer.add_child(tips)
	guests = preload("res://Scripts/Managers/guests.gd").new()
	guests.setup(self)
	add_child(guests)
	if save.is_empty():
		get_tree().create_timer(1.0, false).timeout.connect(tips.tip.bind("hosgeldin"))
		if GameManager.inns.debt > 0:
			tips.news("Borçlu Han: ilk taksit 2. haftanın sonunda, 1.000 altın. Sağ üstteki tabeladan erken de ödeyebilirsin.")
		elif GameManager.inns.now != "yol":
			var inn = GameManager.inns.ALL[GameManager.inns.now]
			tips.news("%s: %s %s" % [inn["name"], inn["line"], inn["rule"]])
	if GameManager.save_was_corrupt:
		tips.notify("Kayıt dosyası bozuk olduğu için açılamadı. Bir kopyası saklandı.", "hata")
	setup_clouds()
	setup_grade()
	add_child(preload("res://Scripts/FX/ambient.gd").new())
	setup_daylight()
	setup_autosave()
	GameManager.week_ended.connect(func(): save_now.call_deferred())   # önerilen avantajlar kayda girsin
	GameManager.feast_changed.connect(func():
		update_goal_ui()
		save_now.call_deferred())
	GameManager.quest_changed.connect(func(): save_now.call_deferred())
	GameManager.dish_learned.connect(func(id): tips.notify("Menüye asıldı: %s. Artık masalar isteyebilir." % GameManager.dish_lower(id), "iyi"))
	GameManager.loft_paid.connect(func(got):
		var dry := "" if got["missed"] == 0 else " %d odanın sabah sofrası boş kaldı." % got["missed"]
		tips.notify("Odalar: %d misafir %d altın bıraktı.%s" % [got["folk"], got["gold"], dry], "iyi"))
	GameManager.floor_done.connect(func(n): tips.notify({1: "Üst kat bitti. Tavernaya gir, merdivenden çık.", 2: "Çatı katı bitti. Üst kattaki merdivenden çık.", -1: "Mahzen bitti. Kilerin kapağından in, büyük fıçı koy."}[n], "iyi"))
	var watch := Timer.new()      # başında geçen gerçek süre: duran ekranlar dahil, giriş ekranı hariç
	watch.process_mode = Node.PROCESS_MODE_ALWAYS
	watch.autostart = true
	add_child(watch)
	watch.timeout.connect(func():
		if title_screen == null or not title_screen.visible: GameManager.stats["real_time"] += 1.0)
	GameManager.beds_paid.connect(func(n, gold): tips.notify("Misafir odası: gece kalan %d kişi %d altın bıraktı." % [n, gold], "iyi"))
	setup_view3d()
	setup_interior()
	title_screen = preload("res://Scripts/UI/title_ui.gd").new()
	title_screen.setup(self, save.is_empty())
	add_child(title_screen)
	if title_screen.wanted(get_tree()):
		if bool(get_pref("video", "full", false)):
			get_window().mode = Window.MODE_FULLSCREEN
		title_screen.open.call_deferred(true)      # hafta özeti kendi duraklatmasını kurduktan sonra
	
	if build_menu:
		build_menu.position.y += MENU_RISE - 210.0
		build_menu_start_pos = build_menu.position
	
	if btn_toggle_menu:
		btn_toggle_menu.pressed.connect(toggle_build_menu)
		

func _process(delta):
	GameManager.tick_week(delta)
	GameManager.tick_orders(delta)
	GameManager.tick_wine(delta)
	if day_gradient != null:
		day_t = 0.12 + 0.78 * GameManager.week_progress()  # hafta = şafaktan akşama bir gün
		apply_daylight()
	if not GameManager.goals_done():
		GameManager.stats["play_time"] += delta
	if hint_label != null:
		update_hint()
	if current_ghost != null:
		var mouse_pos = get_global_mouse_position()
		var grid_pos = global_to_cell(mouse_pos)
		var world_pos = cell_to_world(grid_pos)
		
		current_ghost.position = world_pos
		
		if can_place(world_pos):
			current_ghost.modulate = Color(0.5, 1, 0.5, 0.6)
		else:
			current_ghost.modulate = Color(1, 0.3, 0.3, 0.6)

# Farenin yanındaki ipucu satırı; arayüz üstündeyken gizli
func update_hint():
	if inside:
		return
	var over = get_viewport().gui_get_hovered_control()
	hint_label.visible = over == null or not $CanvasLayer.is_ancestor_of(over)
	if not hint_label.visible:
		return
	var cell = tile_map.local_to_map(tile_map.to_local(get_global_mouse_position()))
	var t = hint_text(cell, hovered_resource())
	if current_ghost == null and GameManager.token_hand == 0 and fog_layer.get_cell_source_id(cell) == -1 and over_tavern(get_viewport().get_mouse_position()):
		t = "İçeri gir"
	if hint_label.text != t:
		hint_label.text = t
		hint_label.reset_size()
	var area = get_viewport().get_visible_rect().size
	hint_label.position = (get_viewport().get_mouse_position() + Vector2(28, 28)).min(area - hint_label.size - Vector2(8, 8)).max(Vector2(8, 8))

func accusative(type: String) -> String:
	return {"wood": "Ağaçları", "wheat": "Tarlayı", "stone": "Taş ocağını", "fish": "Gölü", "game": "Av yerini", "grape": "Bağı"}[type]

func hint_text(cell: Vector2i, res) -> String:
	if current_ghost != null and placing_id == "road":
		if village.roads.has(cell):
			return "Sol tık: yolu sök, taşı geri al"
		return "Sol tık: %d taşa yol döşe\nDöşeli yola tık: sök\nSağ tık veya Esc: bitir" % GameManager.road_cost()["stone"]
	if current_ghost != null:
		return "Sol tık: kur\nSağ tık veya Esc: vazgeç\nWASD: haritayı kaydır"
	if clearing:
		var no = why_clear(res)
		return ("%s\nSağ tık veya Esc: bitir" % no) if no != "" else "%s kaldır: %d altın, geri alınmaz\nSağ tık veya Esc: bitir" % [accusative(res.resource_type), GameManager.clear_cost(cleared.size())["gold"]]
	if turning_dice:
		return "Bir jetona tıkla: sayısı 6 ya da 8 olur\nSağ tık veya Esc: vazgeç"
	if GameManager.token_hand != 0:
		return "Elindeki jeton [%d]: bir kaynağa tıkla" % GameManager.token_hand
	if fog_layer.get_cell_source_id(cell) != -1:
		var h = "Bölgeyi aç: %d altın" % unlock_cost()
		if cell == GameManager.stories.camp():
			h += "\nKadir'in işaretlediği kamp"
		var tr_ = cell_trace(cell)
		if tr_ != "":
			h += ("\nKesin: %s" if sure_cell(cell) else "\nİz: %s (boş çıkabilir)") % TRACE_NAMES[tr_]
		return h
	if res == null and cell == tower_cell():
		return "Zar kulesi, son atış: %s\nSol tık: zar tablosu" % (str(GameManager.last_roll) if GameManager.last_roll > 0 else "yok")
	if res == null:
		return village.describe(cell)
	var s = "%s: %d/%d" % [GameManager.ORDER_NAMES[res.resource_type], maxi(res.amount_left, 0), res.max_amount]
	var tk = token_of(res)
	if tk != null:
		var dots = 6 - absi(7 - tk.number)
		s += "\nJeton %d: yaklaşık %d saniyede bir +%d %s. Sağ tık: geri al" % [tk.number,
			roundi(36.0 / dots * roll_time()),
			int(GameManager.TOKEN_BONUS * GameManager.perk_mult("token")), GameManager.RES_TR[res.resource_type]]
	return s

func _unhandled_input(event):
	if inside:
		return
	if current_ghost != null:
		if event.is_action_pressed("ui_cancel"):
			cancel_building()
			get_viewport().set_input_as_handled()
			return
		if event is InputEventMouseButton and event.pressed:
			if event.button_index == MOUSE_BUTTON_LEFT:
				var gc = world_to_cell(current_ghost.position)
				if placing_id == "road" and village.roads.has(gc):
					village.lift_road(gc)
				elif is_tile_free(current_ghost.position) or placing_id == "gate":
					place_building()
				elif fog_layer.get_cell_source_id(gc) != -1:
					error("Önce elindekini yerleştir.")
				elif tile_map.get_cell_source_id(gc) == -1:
					error("Buraya yapı kurulamaz.")
				else:
					error(full_text(gc))
			elif event.button_index == MOUSE_BUTTON_RIGHT:
				cancel_building()
		return

	if clearing:
		if event.is_action_pressed("ui_cancel") or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT):
			clearing = false
			get_viewport().set_input_as_handled()
		elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			clear_resource(resource_at(global_to_cell(get_canvas_transform().affine_inverse() * event.position)))
		return

	if turning_dice:
		if event.is_action_pressed("ui_cancel") or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT):
			turning_dice = false
			get_viewport().set_input_as_handled()
			return
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			turn_dice(hovered_resource())
			return

	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		if GameManager.token_hand == 0:
			var hr = hovered_resource()
			if hr != null and token_of(hr) != null:
				pick_token(hr)
		return

	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var mouse_pos = get_canvas_transform().affine_inverse() * event.position
		var tc = tile_map.local_to_map(tile_map.to_local(mouse_pos))
		if fog_layer.get_cell_source_id(tc) != -1:
			if GameManager.token_hand != 0:
				error("Önce elindekini yerleştir.")
			else:
				try_unlock(tc)
			return
		if over_tavern(event.position):      # kaynak aramasından önce: oduncu tavernaya yürümesin
			interior_ui.enter()
			return
		if tc == tower_cell() and GameManager.token_hand == 0:
			dice_board.toggle()
			return
		var ev = village.thing_at(tc)
		if not ev.is_empty() and GameManager.token_hand == 0:
			village.pick(ev)
			return
		var tiklanan_kaynak = null
		var kaynaklar = get_tree().get_nodes_in_group("resources")
		
		for kaynak in kaynaklar:
			if kaynak.fare_uzerimde_mi:
				tiklanan_kaynak = kaynak
				break
		
		if tiklanan_kaynak != null and GameManager.token_hand != 0:
			place_token_on(tiklanan_kaynak)
			return
		if tiklanan_kaynak != null:
			if GameManager.is_evening():
				get_tree().call_group("tips", "notify", "Akşam oldu, işçiler tavernada. Sabah iş sürer.")
			elif is_instance_valid(manual_worker):
				manual_worker.go_harvest(tiklanan_kaynak)
		else:
			if is_instance_valid(manual_worker):
				var grid_pos = global_to_cell(mouse_pos)
				var target_pos = cell_to_world(grid_pos)
				manual_worker.move_to(target_pos)

# ---------------- ZAR JETONLARI ----------------
func refresh_token_button():
	var status = ""
	if GameManager.token_hand != 0:
		status = "Elinde: %d" % GameManager.token_hand
	elif GameManager.tokens_bought >= GameManager.MAX_TOKENS:
		status = limit_text(GameManager.MAX_TOKENS)
	refresh_card(token_button, {"gold": GameManager.token_cost()}, status)

func tower_cell() -> Vector2i:
	return global_to_cell($WorldMap/DiceTower.global_position)

func roll_time() -> float:      # kulenin iki atışı arası (sn)
	return $WorldMap/DiceTower/Timer.wait_time

func token_of(res: Node) -> Node2D:
	return res.get_node_or_null("Token")

func update_token_count():
	var n = 0
	for r in get_tree().get_nodes_in_group("resources"):
		if token_of(r) != null:
			n += 1
	GameManager.placed_tokens = n
	var kinds = {}
	for r in get_tree().get_nodes_in_group("resources"):
		if token_of(r) != null:
			kinds[r.resource_type] = true
	GameManager.token_kinds = kinds.size()
	GameManager.check_goals()
	update_goal_ui()

func attach_token(res: Node2D, n: int):
	var old = token_of(res)
	if old != null:
		res.remove_child(old)
		old.free()
	var t = Node2D.new()
	t.set_script(TokenScript)
	t.name = "Token"
	t.number = n
	t.position = Vector2(82, 134)
	t.scale = Vector2(0.9, 0.9)
	res.add_child(t)
	update_token_count()

func set_hand(n: int):
	GameManager.token_hand = n
	if hand_token_node != null:
		hand_token_node.queue_free()
		hand_token_node = null
	if n != 0:
		hand_token_node = Node2D.new()
		hand_token_node.set_script(TokenScript)
		hand_token_node.number = n
		hand_token_node.hand_mode = true
		hand_token_node.scale = Vector2(1.3, 1.3)
		$CanvasLayer.add_child(hand_token_node)
	refresh_build_buttons()

func buy_token():
	if GameManager.token_hand != 0:
		error("Önce elindekini yerleştir.")
		return
	if GameManager.tokens_bought >= GameManager.MAX_TOKENS:
		error("Daha fazla zar jetonu alınamaz.")
		return
	var cost = {"gold": GameManager.token_cost()}
	if GameManager.can_afford(cost):
		GameManager.spend(cost)
		GameManager.tokens_bought += 1
		set_hand(GameManager.TOKEN_POOL[randi() % GameManager.TOKEN_POOL.size()])
		play_sfx("chime")
		if is_menu_open:
			toggle_build_menu()   # menü alttaki kaynakları örtüyor
		tips.tip("jeton")
		save_now.call_deferred()
	else:
		error(missing_text(cost))

# Zarcılar: haftada bir jetonun sayısı 6 ya da 8 olur
var turning_dice := false

func turn_dice(res: Node2D):
	var t = token_of(res) if res != null else null
	if t == null:
		error("Üstünde jeton olan bir kaynağa tıkla.")
	elif t.number in [6, 8]:
		error("Bu jeton zaten en sık gelen sayılardan.")
	else:
		attach_token(res, [6, 8][randi() % 2])
		turning_dice = false
		GameManager.dice_week = GameManager.week
		GameManager.village_changed.emit()
		play_sfx("chime")
		save_now.call_deferred()

func place_token_on(res: Node2D):
	var old = token_of(res)
	var old_n = old.number if old != null else 0
	attach_token(res, GameManager.token_hand)
	set_hand(old_n)   # doluysa eski jeton ele geçer (takas)
	play_sfx("build", -8.0)
	save_now.call_deferred()

func pick_token(res: Node2D):
	var t = token_of(res)
	if t == null:
		return
	var n = t.number
	res.remove_child(t)
	t.free()
	update_token_count()
	set_hand(n)
	save_now.call_deferred()

func hovered_resource() -> Node2D:
	for r in get_tree().get_nodes_in_group("resources"):
		if r.fare_uzerimde_mi:
			return r
	return null

# TileMapLayer 0.5 ölçekli (2x doku): hücre <-> WorldMap-yerel dönüşümleri
func cell_to_world(c: Vector2i) -> Vector2:
	return tile_map.position + tile_map.map_to_local(c) * tile_map.scale

func world_to_cell(p: Vector2) -> Vector2i:
	return tile_map.local_to_map((p - tile_map.position) / tile_map.scale)

func global_to_cell(g: Vector2) -> Vector2i:
	return tile_map.local_to_map(tile_map.to_local(g))

func is_tile_free(target_pos: Vector2) -> bool:
	# 1. Hedeflediğimiz yerin Grid Adresini (Örn: 3, 5) bulalım
	var target_grid_pos = world_to_cell(target_pos)  # target_pos WorldMap-yerel
	
	# Haritanın dışına (boş hücreye) bina konmasın
	if tile_map.get_cell_source_id(target_grid_pos) == -1:
		return false

	if village != null and village.roads.has(target_grid_pos):
		return false

	# 2. Haritadaki tüm engelleri toplayalım
	var obstacles = []
	obstacles.append_array(get_tree().get_nodes_in_group("resources")) # Ağaçlar, Taşlar
	obstacles.append_array(get_tree().get_nodes_in_group("buildings")) # Diğer Binalar
	obstacles.append_array(get_tree().get_nodes_in_group("base"))      # Taverna
	
	# 3. Dedektif gibi hepsini kontrol et
	for obj in obstacles:
		# Bu objenin Grid Adresi nedir?
		# Sprite merkezi hex merkezidir; node origini bazi sahnelerde kaymis olabilir
		var obj_pos = obj.get_node("Sprite2D").global_position if obj.has_node("Sprite2D") else obj.global_position
		var obj_grid_pos = tile_map.local_to_map(tile_map.to_local(obj_pos))
		
		# Adresler aynı mı?
		if target_grid_pos == obj_grid_pos:
			# Çakışma var! (Ama kendisiyle çakışmasın, hayalet bina hariç)
			if obj != current_ghost:
				# DEBUG İÇİN: Konsola neyle çarpıştığını yazdıralım
				# print("Çarpışma algılandı: " + obj.name) 
				return false # YER DOLU!
	
	return true # YER BOŞ

# Boş ve elindeki yapının kuralına uygun
func full_text(c: Vector2i) -> String:
	return "Burası dolu. Boş bir hex seç." if resource_at(c) == null else "Burada kaynak var. Yapı rafındaki “Araziyi aç” ile kaldırabilirsin."

func can_place(pos: Vector2) -> bool:
	return (is_tile_free(pos) or placing_id == "gate") and (village == null or village.why(placing_id, world_to_cell(pos)) == "")

const MENU_RISE = 330.0      # menünün ekrana çıktığı yol: iki sıra kart

func toggle_build_menu():
	if not is_menu_open and is_worker_open:      # iki raf üst üste binmesin
		toggle_worker_menu()
	var tween = create_tween()
	is_menu_open = !is_menu_open
	if menu_info:
		menu_info.visible = is_menu_open
	
	if is_menu_open:
		var target_pos = build_menu_start_pos + Vector2(0, -MENU_RISE)
		tween.tween_property(build_menu, "position", target_pos, 0.3).set_trans(Tween.TRANS_CUBIC)
	else:
		tween.tween_property(build_menu, "position", build_menu_start_pos, 0.3).set_trans(Tween.TRANS_CUBIC)

func _on_btn_build_blacksmith_pressed():
	try_start_building("blacksmith")

func at_limit(id: String) -> bool:
	return GameManager.building_count.get(id, 0) >= GameManager.MAX_BUILDINGS

# ---- yerleşim bonusu (studio/tasarim/v05_sozlesme.md) ----
# Yapının komşu 6 hücresindeki kendi kaynağı kadar, en çok 3; tükenmiş kaynak da sayılır
func placement_info(id: String, cell: Vector2i) -> Dictionary:
	var around = tile_map.get_surrounding_cells(cell)
	var cells: Array[Vector2i] = []
	for r in get_tree().get_nodes_in_group("resources"):
		var c = global_to_cell(r.get_node("Sprite2D").global_position)
		if r.resource_type == BUILDINGS[id]["res"] and c in around:
			cells.append(c)
	return {"bonus": mini(cells.size(), GameManager.MAX_PLACE_BONUS), "cells": cells}

func building_bonus(node) -> int:
	return placement_info(node.get_meta("id"), node.get_meta("cell"))["bonus"] if node.has_meta("id") else 0

# İşçiler bonusu yapının üstünden okur; kaynak veya yapı eklenince yenilenir
func refresh_bonuses():
	for b in get_tree().get_nodes_in_group("buildings"):
		if b.has_meta("id"):
			b.set_meta("bonus", building_bonus(b))

# Kurulu yapıyı kayda, sayaca ve teslim yerlerine ekler
func register_building(id: String, bina: Node2D):
	bina.set_meta("id", id)
	bina.set_meta("cell", world_to_cell(bina.position))
	bina.add_to_group("depot_" + BUILDINGS[id]["res"])
	placed_buildings.append({"id": id, "x": bina.position.x, "y": bina.position.y})
	GameManager.building_count[id] += 1
	refresh_bonuses()
	if village != null:
		village.refresh()

func add_building(id: String, pos: Vector2):
	var bina = load(BUILDINGS[id]["scene"]).instantiate()
	world_map.add_child(bina)
	bina.position = pos
	register_building(id, bina)

func try_start_building(id: String):
	if current_ghost != null:
		return
	if at_limit(id):
		error("Bu yapıdan daha fazla kurulamaz.")
	elif GameManager.can_afford(building_cost(id)):
		placing_id = id
		start_placing_building(load(BUILDINGS[id]["scene"]))
		if is_menu_open:
			toggle_build_menu()
	else:
		error(missing_text(building_cost(id)))

func building_cost(id: String) -> Dictionary:
	return GameManager.carved(BUILDINGS[id]["cost"])

func limit_text(n: int) -> String:
	return "En çok %d, tamam" % n

# ---- yapı menüsü bilgi şeridi ----
var menu_info: PanelContainer
var menu_info_label: Label
var menu_shelf: Panel
var info_id = ""

func setup_menu_info():
	menu_info = PanelContainer.new()
	menu_info.add_theme_stylebox_override("panel", StyleBoxEmpty.new())      # rafın ön tahtasına yazılı
	menu_info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu_info.set_anchors_preset(Control.PRESET_CENTER)
	menu_info.offset_left = -600
	menu_info.offset_right = 666
	menu_info.offset_top = 446
	menu_info.offset_bottom = 480
	menu_info.visible = false
	menu_info_label = Label.new()
	UIStyle.label(menu_info_label, 19)
	menu_info_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	menu_info_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	menu_info.add_child(menu_info_label)
	build_menu.add_child(menu_info)
	var all = build_buttons.duplicate()
	all["tavern"] = tavern_button
	all["token"] = token_button
	all["road"] = road_button
	all["house"] = house_button
	all["clear"] = clear_button
	for id in all:
		all[id].mouse_entered.connect(set_menu_info.bind(id))
		all[id].mouse_exited.connect(set_menu_info.bind(""))
	set_menu_info("")

func set_menu_info(id: String):
	info_id = id
	if menu_info_label:
		menu_info_label.text = info_text(id)

func info_text(id: String) -> String:
	var lv = GameManager.tavern_level
	match id:
		"blacksmith": return "Taş buraya gelir, bitişik her ocak +1. İşçiler daha hızlı toplar, 1 fazla taşır. Kurulu: %d/%d" % [GameManager.building_count[id], GameManager.MAX_BUILDINGS]
		"windmill": return "Buğday buraya gelir. Bitişik her tarla, her teslimata +1. Kurulu: %d/%d" % [GameManager.building_count[id], GameManager.MAX_BUILDINGS]
		"lumbermill": return "Odun buraya gelir. Bitişik her ağaç, her teslimata +1. Kurulu: %d/%d" % [GameManager.building_count[id], GameManager.MAX_BUILDINGS]
		"tavern":
			var tav = $WorldMap/Tavern
			var price = roundi(GameManager.PRICE_LEVEL * 100)
			if lv >= GameManager.MAX_TAVERN_LEVEL:
				return "Bütün fiyatlar %%%d yüksek, turda işlenen bira %d. %s" % [price * lv, tav.batch_size(), "Salon avluya uzar, yeni masaya yer açılır." if not GameManager.interior.hall_plots().is_empty() else "Taverna en üst seviyede."]
			return "Yeni masaya yer açar. Bütün fiyatlar %%%d artar, turda işlenen bira %d yerine %d" % [price, tav.batch_size(), tav.batch_size() + 1]
		"token": return "Rastgele sayılı jeton. Kule o sayıyı atınca kaynaktan +%d. Hangi sayı sık gelir: kuleye tıkla. Alınan: %d/%d" % [GameManager.TOKEN_BONUS, GameManager.tokens_bought, GameManager.MAX_TOKENS]
	match id:
		"road": return "Tavernadan başlar, istediğin yere uzar. Yol hücresine yapı kurulmaz. Döşeliye tıklarsan taşın geri gelir."
		"clear": return "Seçtiğin kaynağı kaldırır, yerine yol ya da yapı kurarsın. Geri alınmaz, her seferinde pahalanır. Kaldırılan: %d" % cleared.size()
		"house": return "3 kişi yerleşir, işçi alma bedeli düşer. Yola ya da başka eve komşu olur. Kurulu: %d/%d" % [GameManager.houses, GameManager.house_limit()]
	return "Bir yapının üstüne gel, ne işe yaradığını gör."

var village_row: HBoxContainer
var clear_button: Button

func setup_build_buttons():
	var box = btn_build_blacksmith.get_parent()
	build_buttons["blacksmith"] = btn_build_blacksmith
	for id in ["windmill", "lumbermill"]:
		var b = Button.new()
		box.add_child(b)
		b.pressed.connect(try_start_building.bind(id))
		build_buttons[id] = b
	tavern_button = Button.new()
	box.add_child(tavern_button)
	tavern_button.pressed.connect(func():
		if interior_ui != null: interior_ui.enter(true)      # Döşe açık gelir
		else: upgrade_tavern())
	token_button = Button.new()
	box.add_child(token_button)
	token_button.pressed.connect(buy_token)
	village_row = HBoxContainer.new()      # yol ve ev: köy işleri başlayınca rafa ikinci sıra eklenir
	village_row.add_theme_constant_override("separation", 3)
	village_row.set_anchors_preset(Control.PRESET_CENTER)
	build_menu.add_child(village_row)
	road_button = Button.new()
	house_button = Button.new()
	for d in [[road_button, "road", [["stone"]]], [house_button, "house", [["wood", "stone"]]]]:
		village_row.add_child(d[0])
		d[0].pressed.connect(func(): village.start(d[1]))
		setup_card(d[0], {"road": "Taş yol", "house": "Ev"}[d[1]], d[1], d[2])
	clear_button = Button.new()
	village_row.add_child(clear_button)
	clear_button.pressed.connect(start_clearing)
	setup_card(clear_button, "Araziyi aç", "clear", [["gold"]])
	for id in build_buttons:
		setup_card(build_buttons[id], BUILDINGS[id]["name"], id, [["gold"], ["wood", "stone"]])
	setup_card(tavern_button, "Taverna", "tavern", [["gold"], ["wood", "stone"]])
	setup_card(token_button, "Zar jetonu", "dice_tower", [["gold"]])
	setup_menu_info()
	refresh_build_buttons()

# İçeri girmeden sıradaki hücreyi açar (bot ve testler kullanır)
func upgrade_tavern():
	if GameManager.tavern_level >= GameManager.MAX_TAVERN_LEVEL:
		error("Taverna en üst seviyede.")
		return
	var cost = GameManager.tavern_upgrade_cost()
	if GameManager.can_afford(cost):
		GameManager.interior.begin()
		GameManager.interior.open_next()
		GameManager.interior.commit()
	else:
		error(missing_text(cost))

# ---------------- TAVERNANIN İÇİ ---------------- (studio/tasarim/v06_sozlesme.md; arayüz: interior_ui.gd, kural: interior.gd)
var inside := false          # oyuncu içeride; interior_ui yazar
var interior_ui: Node
var holding := false         # içeride eşya elde, zaman duruyor
var hold_before := false
var hidden_outside := []

func setup_interior():
	GameManager.interior_changed.connect(func():
		if not GameManager.interior.drafting: save_now.call_deferred())
	GameManager.tavern_grew.connect(func(_level):
		play_sfx("chime")
		refresh_build_buttons())
	if ResourceLoader.exists("res://Scripts/UI/interior_ui.gd"):
		interior_ui = load("res://Scripts/UI/interior_ui.gd").new()
		interior_ui.setup(self)
		add_child(interior_ui)
		refresh_build_buttons()

func over_tavern(screen: Vector2) -> bool:
	var view = get_node_or_null("View3D")
	return interior_ui != null and view != null and view.has_method("over_tavern") and view.over_tavern(screen)

# İçeride zamanı durduran tek yer: eşya eldeyken durur, bırakınca önceki hâline döner
func hold_time(on: bool):
	if on == holding:
		return
	holding = on
	if on:
		hold_before = get_tree().paused
	get_tree().paused = on or hold_before or (title_screen != null and title_screen.visible)      # açılış hazırlığı biterken giriş ekranı durabilir

# İçerideyken harita, kuşlar, bulutlar ve renk katmanı çizilmez; hepsi çalışmayı sürdürür
func hide_outside(on: bool):
	if on:
		for r in get_tree().get_nodes_in_group("resources"):
			r.fare_uzerimde_mi = false
		for c in get_children():
			if c != $CanvasLayer and c != interior_ui and c.get("visible") == true:
				c.visible = false
				hidden_outside.append(c)
	else:
		for c in hidden_outside:
			if is_instance_valid(c): c.visible = true
		hidden_outside = []

# Boş metin: girilebilir
func why_enter() -> String:
	if current_ghost != null or GameManager.token_hand != 0:
		return "Önce elindekini yerleştir."
	if guests.quest_ui.is_open():
		return "Önce görev kartını kapat."
	if new_game_panel.visible or get_tree().paused:
		return "Önce açık pencereyi kapat."
	return ""

const KIT_UI = "res://Assets/Art/UI/kit/"

const CARD_PIC = 78

# Taverna portresi 3D'de görünen seviyeyi izler: building_tavern_l2 -> icon_tavern_l2 (dosya yoksa ilk portre)
func tavern_portrait() -> String:
	var view = get_node_or_null("View3D")
	if view != null:
		var id = view.tavern_model().trim_prefix("building_")
		if ResourceLoader.exists(KIT_UI + "icon_%s.png" % id):
			return id
	return "tavern"

# Yapı kartı: solda resim, sağda ad ve ikonlu bedel (ya da "tamam" yazısı)
func setup_card(b: Button, title: String, icon_id: String, cost_rows: Array):
	b.custom_minimum_size = Vector2(264, 108)
	UIStyle.button(b, 19, "card", Vector4(102, 10, 8, 68))
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.text = title
	var pic = UIStyle.icon(icon_id, CARD_PIC)
	UIStyle.inside(b, pic, Rect2(17, 11, CARD_PIC, CARD_PIC))
	var cost = UIStyle.Cost.new(cost_rows, 24, 18)
	UIStyle.inside(b, cost, Rect2(102, 38, 150, 50))
	var status = UIStyle.text("", 18, true)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.add_theme_constant_override("line_spacing", -6)
	UIStyle.inside(b, status, Rect2(102, 44, 150, 30))
	b.set_meta("pic", pic)
	b.set_meta("cost", cost)
	b.set_meta("status", status)

# status boş değilse satın alınacak bir şey yoktur, bedel yerine o yazar
func refresh_card(b: Button, cost: Dictionary, status: String):
	var l: Label = b.get_meta("status")
	if l.text != status:
		l.text = status
	b.get_meta("cost").visible = status == ""
	if status == "":
		b.get_meta("cost").show_cost(cost, GameManager.resources)
	UIStyle.set_kind(b, "card", status != "" or not GameManager.can_afford(cost))

func refresh_build_buttons():
	if token_button == null:
		return
	refresh_token_button()
	var maxed = GameManager.tavern_level >= GameManager.MAX_TAVERN_LEVEL
	var title = "Döşe ve büyüt" if interior_ui != null else "Taverna sv. %d" % GameManager.tavern_level
	if tavern_button.text != title:
		tavern_button.text = title
	var portrait = tavern_portrait()
	if tavern_button.get_meta("portrait", "tavern") != portrait:
		tavern_button.set_meta("portrait", portrait)
		tavern_button.get_meta("pic").texture = UIStyle.art(KIT_UI + "icon_%s.png" % portrait, CARD_PIC)
	refresh_card(tavern_button, GameManager.tavern_upgrade_cost(), ("Salonu avluya uzat" if not GameManager.interior.hall_plots().is_empty() else limit_text(GameManager.MAX_TAVERN_LEVEL)) if maxed else "")
	if interior_ui != null:
		UIStyle.set_kind(tavern_button, "card", false)      # para yetmese de içeri girilir
	for id in build_buttons:
		refresh_card(build_buttons[id], building_cost(id), limit_text(GameManager.MAX_BUILDINGS) if at_limit(id) else "")
	refresh_card(road_button, GameManager.road_cost(), "")
	refresh_card(clear_button, GameManager.clear_cost(cleared.size()), "")
	refresh_card(house_button, GameManager.house_cost(), limit_text(GameManager.house_limit()) if GameManager.houses >= GameManager.house_limit() else "")
	if village_row.visible != GameManager.village_open():
		village_row.visible = GameManager.village_open()
		if menu_shelf != null and is_inside_tree(): fit_ui()
	var fee = GameManager.worker_cost()
	for b in worker_info:
		var info = worker_info[b]
		info["cost"].show_cost({"gold": fee}, GameManager.resources)
		info["cost"].visible = workers_idle == 0
		info["free"].visible = workers_idle > 0
		info["count"].text = "%d kişi" % info["n"]
		UIStyle.set_kind(info["less"], "btn", info["n"] == 0)
		UIStyle.set_kind(b, "card", workers_idle == 0 and GameManager.resources["gold"] < fee)
	if worker_total != null:
		worker_total.text = str(GameManager.workers_total) if workers_idle == 0 else "%d boşta" % workers_idle
	if worker_hint_job == "":
		set_worker_hint("")
	set_menu_info(info_id)

func start_placing_building(building_scene):
	if current_ghost != null:
		current_ghost.queue_free()
	
	current_ghost = building_scene.instantiate()
	current_ghost.modulate = Color(1, 1, 1, 0.5)
	world_map.add_child(current_ghost)

func place_building():
	if village.owns(placing_id):
		village.place()
		refresh_build_buttons()
		return
	# Hayalet açıkken para başka yere harcanmış olabilir: kaynak eksiye düşmesin
	if not GameManager.can_afford(building_cost(placing_id)):
		error(missing_text(building_cost(placing_id)))
		cancel_building()
		return
	GameManager.spend(building_cost(placing_id))
	if placing_id == "blacksmith":
		GameManager.tool_level += 1      # başta hazır gelen demirci taşımayı artırmaz
	register_building(placing_id, current_ghost)
	placing_id = ""
	refresh_build_buttons()
	GameManager.check_goals()
	update_goal_ui()
	save_now.call_deferred()
	current_ghost.modulate = Color(1, 1, 1, 1)
	var bina = current_ghost
	current_ghost = null
	# Yerlesme animasyonu: yukaridan dusup hafif ezilir
	var son_y = bina.position.y
	reveal_cell(bina.get_meta("cell"))
	bina.position.y = son_y - 40
	bina.modulate.a = 0.0
	var tw = create_tween()
	tw.set_parallel(true)
	tw.tween_property(bina, "position:y", son_y, 0.25).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.tween_property(bina, "modulate:a", 1.0, 0.15)
	play_sfx("build", -3.0)

func cancel_building():
	if village.owns(placing_id):
		village.cancel()
		return
	if current_ghost:
		current_ghost.queue_free()
		current_ghost = null
	placing_id = ""

# ---- İŞÇİ MENÜSÜ ---- yapı rafının eşi: kart işçi alır (boşta varsa o geçer), eksi işten çıkarıp boşa alır
const JOBS = {
	"wheat": ["Çiftçi", "Buğday toplar, değirmene taşır. 4 buğday 1 bira eder."],
	"stone": ["Madenci", "Taş toplar, demirciye taşır. Yapıya, odalara ve büyük ocağa gider."],
	"wood": ["Oduncu", "Odun toplar, keresteye taşır. Yapıya, masalara ve süslere gider."],
	"fish": ["Balıkçı", "Gölden balık tutar, tavernaya taşır. 2 balık ve 1 odun bir ızgara eder."],
	"game": ["Avcı", "Av yerinden et getirir, tavernaya taşır. 2 av eti ve 2 buğday bir yahni eder."],
	"grape": ["Bağcı", "Üzüm toplar, tavernaya taşır. 3 üzüm kilerdeki fıçı istifinde 1 şarap olur."],
	"garson": ["Garson", "Siparişi masaya kendisi götürür. Aynı anda bir masaya bakar."],
}
const WORKER_BTN = Vector2(166, 190)
var worker_btn: TextureButton
var worker_total: Label
var worker_menu: Control
var worker_shelf: Panel
var worker_hint: Label
var worker_hint_job = ""
var is_worker_open = false
var workers_idle = 0

func setup_worker_menu():
	var layer = $CanvasLayer
	worker_menu = Control.new()
	worker_menu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	worker_menu.visible = false
	worker_menu.position.y = MENU_RISE + 30
	layer.add_child(worker_menu)
	layer.move_child(worker_menu, build_menu.get_index() + 1)
	worker_shelf = Panel.new()
	UIStyle.panel(worker_shelf, "shelf")
	worker_menu.add_child(worker_shelf)
	worker_hint = Label.new()
	UIStyle.label(worker_hint, 19)
	worker_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	worker_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	worker_menu.add_child(worker_hint)
	for d in [["wheat", farmer_button], ["stone", miner_button], ["wood", build_button], ["grape", null], ["fish", null], ["game", null], ["garson", null]]:
		var b: Button = d[1]
		if b == null:
			b = Button.new()
			b.pressed.connect(worker_al.bind(d[0]))
			worker_menu.add_child(b)
		else:
			b.reparent(worker_menu, false)
		UIStyle.button(b, 19, "card", Vector4(102, 10, 8, 68))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.text = JOBS[d[0]][0]
		UIStyle.inside(b, UIStyle.picture(UIStyle.art(KIT_UI + "worker_%s.png" % d[0], 84), 84), Rect2(14, 8, 84, 84))
		var cost = UIStyle.Cost.new([["gold"]], 24, 18)
		UIStyle.inside(b, cost, Rect2(102, 38, 100, 28))
		var free = UIStyle.text("Boştan geçer", 18, true)
		UIStyle.inside(b, free, Rect2(102, 38, 150, 28))
		var count = UIStyle.text("", 18, true)
		UIStyle.inside(b, count, Rect2(102, 66, 110, 28))
		var less = Button.new()
		UIStyle.button(less, 26, "btn", Vector4(4, 0, 4, 4))
		less.text = "−"
		less.tooltip_text = "Birini boşa al"
		less.pressed.connect(isten_al.bind(d[0]))
		b.add_child(less)
		for x in [b, less]:
			x.mouse_entered.connect(set_worker_hint.bind(d[0]))
			x.mouse_exited.connect(set_worker_hint.bind(""))
		worker_info[b] = {"cost": cost, "free": free, "count": count, "less": less, "n": 0, "job": d[0]}
	worker_btn = TextureButton.new()
	worker_btn.ignore_texture_size = true
	worker_btn.tooltip_text = "İşçi menüsü"
	worker_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	worker_btn.position = Vector2(24, 1080 - 210)
	worker_btn.size = WORKER_BTN
	worker_btn.pressed.connect(toggle_worker_menu)
	layer.add_child(worker_btn)
	layer.move_child(worker_btn, worker_menu.get_index() + 1)
	var hex = UIStyle.Hex.new("hex_btn")
	worker_btn.add_child(hex)
	hex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	UIStyle.inside(worker_btn, UIStyle.picture(UIStyle.art(KIT_UI + "worker_wheat.png", 104), 104), Rect2(31, 22, 104, 104))
	worker_total = UIStyle.text("", 19, true, true)
	worker_total.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIStyle.inside(worker_btn, worker_total, Rect2(23, 118, 120, 30))
	set_worker_hint("")

func toggle_worker_menu():
	if not is_worker_open and is_menu_open:
		toggle_build_menu()
	is_worker_open = not is_worker_open
	var tween = create_tween()
	if is_worker_open:
		worker_menu.visible = true
	tween.tween_property(worker_menu, "position:y", 0.0 if is_worker_open else MENU_RISE + 30, 0.3).set_trans(Tween.TRANS_CUBIC)
	if not is_worker_open:
		tween.tween_callback(func(): worker_menu.visible = is_worker_open)

func set_worker_hint(job: String):
	worker_hint_job = job
	if worker_hint == null:
		return
	if job != "":
		worker_hint.text = JOBS[job][1]
	elif workers_idle > 0:
		worker_hint.text = "%d işçi boşta, tavernada bekliyor. Bir karta bas, bedavaya işe başlasın." % workers_idle
	else:
		worker_hint.text = "Karta basınca işçi alırsın. Eksi, işçiyi boşa alır; sonra başka işe geçer."

func workers_of(job: String) -> Array:
	return world_map.get_children().filter(func(n): return "assigned_job" in n and n.assigned_job == job and not n.is_queued_for_deletion())

# Birini boşa alır; haritadan yönetilen işçi en sona kalır
func isten_al(job: String):
	var from = workers_of(job)
	if from.is_empty():
		error("Bu işte kimse yok.")
		return
	var w = from[-1]
	if w == manual_worker and from.size() > 1:
		w = from[-2]
	w.is_ver(w.BOSTA)
	update_worker_counts()
	set_worker_hint(worker_hint_job)
	play_sfx("collect")
	save_now.call_deferred()

func _on_build_button_pressed():
	worker_al("wood")

func _on_farmer_button_pressed():
	worker_al("wheat")

func _on_miner_button_pressed():
	worker_al("stone")

func worker_al(meslek: String):
	var idle = workers_of("bos")
	if not idle.is_empty():
		idle[0].is_ver(meslek)
		update_worker_counts()
		play_sfx("build", -8.0)
		save_now.call_deferred()
		return
	if meslek in ["fish", "game", "grape"] and get_tree().get_nodes_in_group("resources").all(func(r): return r.resource_type != meslek):
		if meslek == "fish" and not GameManager.inns.has_lake():
			error("Bu dağda göl yok, balıkçıya iş çıkmaz.")
			return
		error("Önce %s bul: haritanın kenarındaki izlere bak." % {"fish": "bir göl", "game": "bir av yeri", "grape": "bir bağ"}[meslek])
		return
	var fiyat = GameManager.worker_cost()
	var current_gold = GameManager.resources["gold"]
	
	if current_gold >= fiyat:
		GameManager.add_resource("gold", -fiyat)
		
		var new_worker = worker_scene.instantiate()
		new_worker.assigned_job = meslek
		new_worker.position = $WorldMap/Tavern.position + GameManager.DOOR
		
		world_map.add_child(new_worker)
		update_worker_counts()
		play_sfx("build", -8.0)
		pulse_gold()
	else:
		error(missing_text({"gold": fiyat}))

func free_waiter():         # karşı handan gelen garson
	var w = worker_scene.instantiate()
	w.assigned_job = "garson"
	w.position = $WorldMap/Tavern.position + GameManager.DOOR
	world_map.add_child(w)
	update_worker_counts()

func pulse_gold():
	gold_label.pivot_offset = Vector2(0, gold_label.size.y / 2.0)
	var tw = gold_label.create_tween()
	tw.tween_property(gold_label, "scale", Vector2(1.2, 1.2), 0.1)
	tw.tween_property(gold_label, "scale", Vector2.ONE, 0.15)

func _on_resource_changed(type, amount):
	if amount > last_amounts.get(type, 0) and not sfx_players.is_empty():
		if type == "gold":
			play_sfx("coin")
		elif type != "beer":
			play_sfx("collect")
	last_amounts[type] = amount
	if not ui_stale:
		ui_stale = true
		refresh_after_resources.call_deferred()
	if type == "gold":
		if gold_label: gold_label.text = str(amount)
	elif type == "wood":
		if wood_label: wood_label.text = str(amount)
	elif type == "wheat":
		if wheat_label: wheat_label.text = str(amount)
	elif type == "stone":
		if stone_label: stone_label.text = str(amount)
	elif type == "beer":
		if beer_label: beer_label.text = str(amount)
	elif food_labels.has(type):
		food_labels[type].text = str(amount)

# Taverna ve zar turunda kaynak bir karede onlarca kez değişir; kart, hedef ve kiriş kare başına bir kez yenilenir
var ui_stale = false

func refresh_after_resources():
	ui_stale = false
	refresh_build_buttons()
	update_goal_ui()
	fit_beam()

func update_ui_all():
	if gold_label: gold_label.text = str(GameManager.resources["gold"])
	if wood_label: wood_label.text = str(GameManager.resources["wood"])
	if wheat_label: wheat_label.text = str(GameManager.resources["wheat"])
	if stone_label: stone_label.text = str(GameManager.resources["stone"])
	if beer_label: beer_label.text = str(GameManager.resources["beer"])
	for type in food_labels: food_labels[type].text = str(GameManager.resources[type])

# Şantiye ekibi: önce boştakiler, sonra en kalabalık işlerden birer birer. Ekip iş bitene dek değişmez.
func assign_builders():
	if village == null:
		return
	var at: Vector2 = village.site()
	var all = world_map.get_children().filter(func(n): return "assigned_job" in n and not n.assigned_job in ["none", "garson"] and not n.is_queued_for_deletion())
	for w in world_map.get_children():
		if "santiye" in w and (at == Vector2.INF or not w in all):
			w.santiyeye(Vector2.INF)
	if at == Vector2.INF:
		return
	var crew = all.filter(func(w): return w.santiye != Vector2.INF)
	var rest = all.filter(func(w): return w.santiye == Vector2.INF)
	while crew.size() < GameManager.WORK_CREW and not rest.is_empty():
		var n = {}
		for w in rest:
			n[w.assigned_job] = n.get(w.assigned_job, 0) + 1
		var job = "bos" if n.has("bos") else n.keys().reduce(func(a, b): return b if n[b] > n[a] else a)
		var w = rest.filter(func(x): return x.assigned_job == job)[-1]
		rest.erase(w)
		crew.append(w)
	for w in crew:
		w.santiyeye(at)

func update_worker_counts():
	assign_builders()
	var count = {}
	for job in JOBS:
		count[job] = workers_of(job).size()
	workers_idle = workers_of("bos").size()
	GameManager.workers_total = workers_idle + count.values().reduce(func(a, b): return a + b)
	GameManager.waiters = count["garson"]
	GameManager.check_goals()
	update_goal_ui()

	for b in worker_info:
		worker_info[b]["n"] = count[worker_info[b]["job"]]
	refresh_build_buttons()      # sıradaki işçinin bedeli


# ---------------- GÜN IŞIĞI DÖNGÜSÜ ----------------
const DAY_LENGTH = 360.0   # saniye: şafak -> sabah -> öğle -> öğleden sonra -> akşam
var day_t = 0.22
var day_gradient: Gradient
var day_modulate: CanvasModulate

func setup_daylight():
	day_gradient = Gradient.new()
	day_gradient.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_LINEAR
	var stops = [
		[0.00, Color(1.00, 0.86, 0.80)],  # şafak
		[0.18, Color(0.93, 0.97, 1.00)],  # sabah (serin)
		[0.42, Color(1.00, 1.00, 1.00)],  # öğle
		[0.68, Color(1.00, 0.93, 0.80)],  # öğleden sonra (altın)
		[0.86, Color(1.00, 0.76, 0.60)],  # akşam
		[1.00, Color(1.00, 0.86, 0.80)],  # yeniden şafak
	]
	var offs = PackedFloat32Array()
	var cols = PackedColorArray()
	for s in stops:
		offs.append(s[0])
		cols.append(s[1])
	day_gradient.offsets = offs
	day_gradient.colors = cols
	day_modulate = CanvasModulate.new()
	add_child(day_modulate)
	apply_daylight()

func apply_daylight():
	var c = day_gradient.sample(day_t)
	day_modulate.color = c
	var bg = get_node_or_null("BackgroundLayer/TextureRect")
	if bg:
		bg.modulate = c

# ---------------- BULUT GÖLGELERİ ----------------
func setup_clouds():
	var layer = CanvasLayer.new()
	layer.layer = 0
	add_child(layer)
	var n = FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = 0.0045
	n.fractal_octaves = 2
	var tex = NoiseTexture2D.new()
	tex.width = 512
	tex.height = 512
	tex.seamless = true
	tex.noise = n
	var mat = ShaderMaterial.new()
	mat.shader = load("res://Assets/Shaders/cloud_shadow.gdshader")
	mat.set_shader_parameter("noise_tex", tex)
	var rect = ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.material = mat
	layer.add_child(rect)

# Palet kilidi: bulut katmanının üstünde, arayüzün altında tam ekran renk derecelendirme
func setup_grade():
	var layer = CanvasLayer.new()
	layer.layer = 0
	add_child(layer)
	var rect = ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat = ShaderMaterial.new()
	mat.shader = load("res://Assets/Shaders/grade.gdshader")
	rect.material = mat
	layer.add_child(rect)

# ---------------- UI TEMASI ----------------
var beam: Panel              # kaynak kirişi
var worker_info = {}         # işçi düğmesi -> {cost, count}
const BEAM_ICON = 48.0
var food_labels = {}         # "fish", "game" -> Label

# Balık ve av eti: sahnedeki beş ikonun eşi, buğdaydan sonra
func setup_food_labels():
	for type in ["grape", "game", "fish", "wine"]:
		var icon = TextureRect.new()
		icon.texture = load(KIT_UI + "icon_%s.png" % type)
		var l = Label.new()
		l.text = str(GameManager.resources[type])
		icon.add_child(l)
		var row = $CanvasLayer/ResourcePanel
		row.add_child(icon)
		if type != "wine":      # şarap biranın yanında, en sonda
			row.move_child(icon, wheat_label.get_parent().get_index() + 1)
		food_labels[type] = l

func setup_ui_theme():
	var layer = $CanvasLayer
	setup_beam()
	setup_worker_menu()
	update_worker_counts()
	var mp = Panel.new()
	menu_shelf = mp
	mp.set_anchors_preset(Control.PRESET_CENTER)
	mp.offset_left = -656
	mp.offset_right = 722
	mp.offset_top = 314
	mp.offset_bottom = 492
	mp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIStyle.panel(mp, "shelf")
	build_menu.add_child(mp)
	build_menu.move_child(mp, 0)
	var row = btn_build_blacksmith.get_parent()
	row.add_theme_constant_override("separation", 3)
	row.offset_left = -633
	row.offset_right = 699
	row.offset_top = 336
	row.offset_bottom = 444
	if btn_toggle_menu:
		# düğme altıgen kadar: görünmez kenar tıklamayı yutmasın
		btn_toggle_menu.texture_normal = null
		btn_toggle_menu.ignore_texture_size = true
		btn_toggle_menu.offset_left = -190
		btn_toggle_menu.offset_top = -210
		btn_toggle_menu.offset_right = -24
		btn_toggle_menu.offset_bottom = -20
		btn_toggle_menu.tooltip_text = "Yapı menüsü"
		btn_toggle_menu.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var hex = UIStyle.Hex.new("hex_btn")
		btn_toggle_menu.add_child(hex)
		hex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		UIStyle.inside(btn_toggle_menu, UIStyle.icon("hammer", 92), Rect2(35, 40, 92, 92))
	refresh_build_buttons()
	fit_ui()

# Pencere küçülünce yazılar büyür (ui_style.gd); sabit ölçülü raf ve kartlar da yer açar
func fit_ui():
	UIStyle.fit_window(get_window())
	var t = UIStyle.small
	var up = 118 + 14 * t if village_row.visible else 0.0
	menu_shelf.offset_top = 314 - 14 * t - up
	village_row.offset_left = -633
	village_row.offset_right = 699
	village_row.offset_top = 336 - 14 * t - up
	village_row.offset_bottom = 444 - up
	btn_build_blacksmith.get_parent().offset_top = 336 - 14 * t
	for b in build_buttons.values() + [tavern_button, token_button, road_button, house_button]:
		b.custom_minimum_size.y = 108 + 14 * t
		UIStyle.place_inside(b.get_meta("cost"), Rect2(102, 38 + 9 * t, 150, 50))
		b.get_meta("cost").add_theme_constant_override("separation", roundi(-6 * t))
		UIStyle.place_inside(b.get_meta("status"), Rect2(102, 44 + 2 * t, 142, 30))
	var row = 118 + 14 * t            # iki sıra kart
	worker_shelf.position = Vector2(212, 854 - 14 * t - row)
	worker_shelf.size = Vector2(1139, 178 + 14 * t + row)
	worker_hint.position = Vector2(230, 986)
	worker_hint.size = Vector2(1103, 34)
	var i = 0
	for b in worker_info:
		b.position = Vector2(237 + 275 * (i % 4), 876 - 14 * t - (row if i < 4 else 0.0))
		b.size = Vector2(264, 108 + 14 * t)
		i += 1
		UIStyle.place_inside(worker_info[b]["cost"], Rect2(102, 38 + 3 * t, 100, 28))
		UIStyle.place_inside(worker_info[b]["free"], Rect2(102, 38 + 3 * t, 150, 28))
		UIStyle.place_inside(worker_info[b]["count"], Rect2(102, 65 + 10 * t, 110, 28))
		worker_info[b]["less"].position = Vector2(206, 54 + 10 * t)
		worker_info[b]["less"].size = Vector2(44, 42)

# Kaynak kirişi: tavana zincirle asılı, içindeki sayılar kadar geniş
func setup_beam():
	var layer = $CanvasLayer
	beam = Panel.new()
	beam.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIStyle.panel(beam, "plank")
	layer.add_child(beam)
	layer.move_child(beam, 0)
	for i in 2:
		var c = UIStyle.chain(22)
		layer.add_child(c)
		layer.move_child(c, 0)
		beam.resized.connect(func(): c.position = Vector2(beam.position.x + (16 if i == 0 else beam.size.x - 40), -4))
	var row = $CanvasLayer/ResourcePanel
	row.scale = Vector2.ONE
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	row.custom_minimum_size = Vector2.ZERO
	var tip_texts = {stone_label: "Taş", wood_label: "Odun", wheat_label: "Buğday: 4 tanesi 1 bira eder", gold_label: "Altın",
		beer_label: "Bira: müşteri masada ister", food_labels["fish"]: "Balık: 2 tanesi ve 1 odun bir ızgara eder",
		food_labels["game"]: "Av eti: 2 tanesi ve 2 buğday bir yahni eder",
		food_labels["grape"]: "Üzüm: 3 tanesi fıçıda 1 şarap olur", food_labels["wine"]: "Şarap: kuytu masalar sever"}
	for l in tip_texts:
		var icon: TextureRect = l.get_parent()
		icon.texture = UIStyle.art(icon.texture.resource_path, int(BEAM_ICON))
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		icon.tooltip_text = tip_texts[l]
		UIStyle.title(l)
		l.add_theme_constant_override("outline_size", 8)
		l.scale = Vector2.ONE
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fit_beam()

func fit_beam():
	if beam == null:
		return
	# üzüm ve şarap, ilk bağ açılınca görünür; dokuz ikon sığsın diye hepsi küçülür
	var wine = unlocked.any(func(u): return u[2] == "grape") or GameManager.resources["grape"] + GameManager.resources["wine"] > 0
	var labels = [stone_label, wood_label, wheat_label, gold_label, beer_label] + food_labels.values().slice(0 if wine else 1, 4 if wine else 3)
	var icon_px = 42.0 if wine else BEAM_ICON
	if beam.get_meta("icon", 0.0) != icon_px:
		beam.set_meta("icon", icon_px)
		beam.set_meta("widest", 0.0)
		for k in ["grape", "wine"]: food_labels[k].get_parent().visible = wine
		for l in labels:
			UIStyle.label(l, 27 if wine else 30)
			UIStyle.title(l)
			l.add_theme_constant_override("outline_size", 8)
			l.get_parent().custom_minimum_size = Vector2(icon_px, icon_px)
			l.position = Vector2(icon_px + 6, 0)
			l.size = Vector2(0, icon_px)
	var widest = 50.0            # üç basamak; kiriş her sayıda oynamasın
	for l in labels:
		widest = maxf(widest, l.get_minimum_size().x)
	if beam.get_meta("widest", 0.0) == widest:
		return
	beam.set_meta("widest", widest)
	var gap = 12 if wine else 16
	var step = icon_px + 6 + widest + gap
	var w = step * labels.size() - gap + 84
	beam.position = Vector2(maxf(roundf((1920 - w) / 2.0), 476.0), 12)      # soldaki hedef panosuna değmesin
	var fit = minf(1.0, (1672.0 - beam.position.x) / w)      # sağdaki zile de değmesin
	beam.size = Vector2(w * fit, 80)
	var row = $CanvasLayer/ResourcePanel
	row.add_theme_constant_override("separation", roundi(step - icon_px))
	row.scale = Vector2.ONE * fit
	row.position = beam.position + Vector2(42 * fit, 15 + (BEAM_ICON - icon_px * fit) / 2.0)
	row.reset_size()

# ---------------- HEDEF UI ----------------
func setup_goal_ui():
	var layer = $CanvasLayer
	var gp = PanelContainer.new()
	goal_panel = gp
	gp.resized.connect(place_orders_panel)
	gp.position = Vector2(20, 16)
	gp.add_theme_stylebox_override("panel", UIStyle.box("parchment", "", Vector4(34, 14, 26, 18)))
	var gv = VBoxContainer.new()
	gv.add_theme_constant_override("separation", 4)
	gp.add_child(gv)
	goal_label = Label.new()
	UIStyle.ink(goal_label, 23)
	UIStyle.title(goal_label)
	goal_label.custom_minimum_size = Vector2(390, 0)
	goal_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	goal_label.add_theme_constant_override("line_spacing", -6)
	gv.add_child(goal_label)
	goal_how = Label.new()
	UIStyle.ink(goal_how, 18)
	goal_how.custom_minimum_size = Vector2(390, 0)   # panel 450 px
	goal_how.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	gv.add_child(goal_how)
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	goal_step = Label.new()
	UIStyle.ink(goal_step, 18)
	row.add_child(goal_step)
	goal_bar = ProgressBar.new()
	UIStyle.progress(goal_bar)
	goal_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	goal_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(goal_bar)
	goal_count = Label.new()
	UIStyle.ink(goal_count, 20)
	UIStyle.title(goal_count)
	row.add_child(goal_count)
	goal_open = Button.new()
	goal_open.text = "Aç"
	UIStyle.button(goal_open, 18, "btn_main", Vector4(14, 2, 14, 4))
	goal_open.visible = false
	goal_open.pressed.connect(_open_goal)
	row.add_child(goal_open)
	var curl = Control.new()      # parşömenin kıvrık köşesi boş kalsın
	curl.custom_minimum_size.x = 4
	row.add_child(curl)
	gv.add_child(row)
	layer.add_child(gp)
	for x in [0.0, 1.0]:      # iki çiviyle asılı
		var n = UIStyle.ornament("nail")
		layer.add_child(n)
		gp.resized.connect(func(): n.position = gp.position + Vector2(10 if x == 0.0 else gp.size.x - 34, 9))

	win_label = UIStyle.text("Hanın ayakta!", 32, false, true)
	win_panel = PanelContainer.new()
	UIStyle.panel(win_panel, "sign")
	win_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	win_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	win_panel.offset_top = 300
	win_panel.visible = false
	win_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var wv = VBoxContainer.new()
	wv.add_theme_constant_override("separation", 6)
	wv.add_child(win_label)
	win_text = UIStyle.text("", 21)
	win_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	wv.add_child(win_text)
	var go_on = Button.new()
	go_on.text = "Oynamaya devam et"
	UIStyle.button(go_on, 20, "btn_main")
	go_on.custom_minimum_size = Vector2(260, 62)
	go_on.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	go_on.pressed.connect(win_panel.hide)
	wv.add_child(go_on)
	win_panel.add_child(wv)
	layer.add_child(win_panel)

	var reset = Button.new()
	reset.text = "Ana menü"
	UIStyle.button(reset, 18)
	reset.size = Vector2(150, 62)
	reset.position = Vector2(1756, 16)
	sound_button = Button.new()
	UIStyle.button(sound_button, 18)
	sound_button.size = Vector2(72, 62)
	sound_button.position = Vector2(1680, 16)
	sound_icon = UIStyle.ornament("icon_sound_on", 40)
	UIStyle.inside(sound_button, sound_icon, Rect2(15, 6, 40, 40))
	sound_button.pressed.connect(toggle_sound)
	layer.add_child(sound_button)
	apply_sound_pref(load_sound_pref())
	reset.pressed.connect(func():
		if not get_tree().paused and not GameManager.week_flow_pending(): title_screen.open())
	layer.add_child(reset)
	setup_new_game_panel()
	update_goal_ui()

const PREFS_PATH = "user://prefs.cfg"

func get_pref(section: String, key: String, other):
	var cf = ConfigFile.new()
	return cf.get_value(section, key, other) if cf.load(PREFS_PATH) == OK else other

func set_pref(section: String, key: String, value):
	var cf = ConfigFile.new()
	cf.load(PREFS_PATH)      # öbür tercihler kalsın
	cf.set_value(section, key, value)
	cf.save(PREFS_PATH)

func load_sound_pref() -> bool:
	return bool(get_pref("audio", "on", true))

func apply_sound_pref(on: bool):
	AudioServer.set_bus_mute(0, not on)
	sound_button.tooltip_text = "Ses: Açık" if on else "Ses: Kapalı"
	sound_icon.texture = UIStyle.part("icon_sound_on" if on else "icon_sound_off")

func toggle_sound():
	var on = AudioServer.is_bus_mute(0)  # şu an kapalıysa aç
	apply_sound_pref(on)
	set_pref("audio", "on", on)

# Sipariş paneli hedef panelinin altında başlar (açıklama iki veya üç satır olabilir)
func place_orders_panel():
	if orders_panel != null:
		orders_panel.position.y = goal_panel.position.y + goal_panel.size.y + 10.0

var path_stale := false

func _path_changed():
	if not path_stale:
		path_stale = true
		_check_path.call_deferred()

# Biten büyüme hedefini bir kez söyler, paneli yeniler
func _check_path():
	path_stale = false
	var names := []
	for p in GameManager.PATH:
		if not p in path_seen and GameManager.path_met(p):
			path_seen.append(p)
			names.append(p["text"])
	if not names.is_empty() and GameManager.goals_done():
		tips.notify("Hedef tamam: " + ", ".join(names), "iyi")
		play_sfx("chime")
	update_goal_ui()

func _open_goal():
	if get_tree().paused or GameManager.week_flow_pending():
		return
	match GameManager.path_next().get("opens", ""):
		"village":
			if not village_board.visible: village_board.toggle()
		"army":
			if not army_board.visible: army_board.toggle()
		"walls": army_board.show_page("walls")
		"inside": interior_ui.visit(GameManager.path_next())

func set_goal_text(title: String, how: String, step: String, count: String, ratio: float):
	var cut = how.rfind(" ")      # son iki kelime ayrılmasın: tek kelime alt satıra düşmesin
	if cut > 0:
		how = how.substr(0, cut) + "\u00a0" + how.substr(cut + 1)
	if goal_label.text != title or goal_how.text != how:
		goal_label.text = title
		goal_how.text = how
		goal_panel.reset_size.call_deferred()
	goal_step.text = step
	goal_count.text = count
	goal_step.visible = step != ""
	goal_count.visible = count != ""
	goal_bar.value = 100.0 * ratio
	goal_bar.queue_redraw()

func update_goal_ui():
	if goal_label == null:
		return
	var next: Dictionary = GameManager.path_next() if GameManager.goals_done() else {}
	goal_open.visible = not next.is_empty()
	if GameManager.goals_done():
		var fame = mini(GameManager.feast_stars, GameManager.FEAST_TARGET)
		if not next.is_empty():
			var part = GameManager.PATH.filter(func(p): return p["part"] == next["part"])
			var now = mini(GameManager.path_progress(next["id"]), next["target"])
			goal_bar.set_meta("steps", next["target"] if next["target"] <= 14 else 5)
			set_goal_text(next["text"], next["how"], "%s %d/%d" % [next["part"], part.filter(GameManager.path_met).size() + 1, part.size()],
				"%d/%d" % [now, next["target"]], float(now) / next["target"])
		else:
			goal_bar.set_meta("steps", GameManager.FEAST_TARGET)
			set_goal_text("Şöhret: %d/%d yıldız" % [fame, GameManager.FEAST_TARGET],
				"Hafta sonunda bir şölen daveti seç. İstenen birayı ve malı hafta bitmeden ver.", "", "", float(fame) / GameManager.FEAST_TARGET)
		if win_seen:
			return
		win_seen = true
		var secs = int(GameManager.stats["play_time"])
		win_text.text = "%d dakika %d saniyede %d bira sattın, %d bölge açtın.\nŞimdi sıra köyde: yol döşe, ev kur, hanın bir şehre dönüşsün." % [secs / 60, secs % 60, GameManager.stats["beers_sold"], GameManager.stats["unlocked"]]
		win_panel.visible = true
	else:
		var g = GameManager.GOALS[GameManager.goal_index]
		var cur = min(GameManager.goal_progress(g["id"]), g["target"])
		goal_bar.set_meta("steps", g["target"] if g["target"] <= 10 else 5)
		set_goal_text(g["text"], g["how"], "Hedef %d/%d" % [GameManager.goal_index + 1, GameManager.GOALS.size()], "%d/%d" % [cur, g["target"]], float(cur) / g["target"])
		win_panel.visible = false

# Onay paneli: oyunu duraklatır, kapanınca önceki duraklatma durumu geri gelir
var paused_before := false

func setup_new_game_panel():
	new_game_panel = PanelContainer.new()
	new_game_panel.process_mode = Node.PROCESS_MODE_ALWAYS
	new_game_panel.z_index = 20
	UIStyle.panel(new_game_panel, "sign")
	new_game_panel.custom_minimum_size = Vector2(640, 0)
	new_game_panel.set_anchors_preset(Control.PRESET_CENTER)
	new_game_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	new_game_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	new_game_panel.visible = false
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	new_game_panel.add_child(v)
	for t in [["Yeni oyuna başlansın mı?", 28], [{"yol": "Yol Hanı'ndaki", "borc": "Borçlu Han'daki", "dag": "Dağ Hanı'ndaki", "liman": "Liman Hanı'ndaki"}[GameManager.inns.now] + " ilerlemen silinir. Öbür hanlar kalır.\nBu geri alınamaz.", 22]]:
		var l = UIStyle.text(t[0], t[1], false, t[1] == 28)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
	var row = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 20)
	v.add_child(row)
	for t in [["Vazgeç", close_new_game_panel], ["Sil ve yeniden başla", start_new_game]]:
		var b = Button.new()
		b.text = t[0]
		UIStyle.button(b, 20, "btn" if t[0] == "Vazgeç" else "btn_main")
		b.custom_minimum_size = Vector2(240, 62)
		b.pressed.connect(t[1])
		row.add_child(b)
	var esc = InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	var sc = Shortcut.new()
	sc.events = [esc]
	row.get_child(0).shortcut = sc
	row.get_child(0).shortcut_in_tooltip = false
	var top = CanvasLayer.new()      # giriş ekranının da üstünde
	top.layer = 60
	add_child(top)
	top.add_child(new_game_panel)

func ask_new_game():
	if new_game_panel.visible:
		return
	paused_before = get_tree().paused
	get_tree().paused = true
	new_game_panel.visible = true

func close_new_game_panel():
	new_game_panel.visible = false
	get_tree().paused = paused_before

func start_new_game():
	get_tree().paused = false
	GameManager.reset_game()
	GameManager.save_locked = true      # yeni sahne açılana dek
	get_tree().reload_current_scene()

# ---------------- KAYIT ----------------
# 3D görünüm: 2D dünyayı izleyip modellerle çizer, oyun mantığına karışmaz
func setup_view3d():
	var v = preload("res://Scripts/View3D/world_view.gd").new()
	v.name = "View3D"
	v.setup(self)
	add_child(v)
	refresh_build_buttons()      # kayıttaki taverna seviyesinin portresi

func setup_autosave():
	var t = Timer.new()
	t.wait_time = 10.0
	t.autostart = true
	t.timeout.connect(save_now)
	add_child(t)

func save_now():
	if not is_inside_tree():
		return  # ertelenmiş kayıt, sahne değiştikten sonra çalıştı
	var jobs = []
	var loads = []   # jobs ile aynı sırada: [tür, miktar], eli boşsa []
	for child in world_map.get_children():
		if "assigned_job" in child and child.assigned_job != "none":
			jobs.append(child.assigned_job)
			loads.append([child.tasinan_kaynak_turu, child.tasinan_miktar] if child.tasinan_miktar > 0 else [])
	var toks = []
	for r in get_tree().get_nodes_in_group("resources"):
		var tk = token_of(r)
		if tk != null:
			toks.append([r.position.x, r.position.y, tk.number])
	var wild_save = {}
	for k in wild:
		wild_save[k] = [wild[k].x, wild[k].y]
	GameManager.save_game({"buildings": placed_buildings, "workers": jobs, "worker_loads": loads, "unlocked": unlocked, "tokens": toks, "layout": layout, "map_seed": map_seed,
		"wild": wild_save, "gift_cells": gift_cells, "cleared": cleared, "village": village.to_save()})

func _notification(what):
	if what == NOTIFICATION_WM_CLOSE_REQUEST and not (title_screen != null and title_screen.visible and title_screen.fresh):
		save_now()

func restore_from_save(save: Dictionary):
	for id in BUILDINGS:
		GameManager.building_count[id] = 0      # yapılar kurulurken yeniden sayılır
	for u in save.get("unlocked", []):
		do_unlock(Vector2i(int(u[0]), int(u[1])), str(u[2]))
	for c in save.get("cleared", []):
		var gone = resource_at(Vector2i(int(c[0]), int(c[1])))
		if gone != null:
			gone.free()
			cleared.append([int(c[0]), int(c[1])])
	for tk in save.get("tokens", []):
		for r in get_tree().get_nodes_in_group("resources"):
			if r.position.distance_to(Vector2(tk[0], tk[1])) < 4.0:
				attach_token(r, int(tk[2]))
				break
	set_hand(GameManager.token_hand)
	for b in save.get("buildings", []):
		if not BUILDINGS.has(b.get("id", "")):
			continue
		add_building(b["id"], Vector2(b["x"], b["y"]))
	if save.is_empty():
		for id in V3_BUILDINGS:
			add_building(id, cell_to_world(V3_BUILDINGS[id]))
	# Sahnede zaten olan isciler sayilir; kayittaki fazlasi uretilir
	var mevcut = {}
	for child in world_map.get_children():
		if "assigned_job" in child and child.assigned_job != "none":
			mevcut.get_or_add(child.assigned_job, []).append(child)
	var eksik = {}      # sahnedeki işçi başka işe geçmişse kayıtta mesleği yoktur: yenisi doğmaz, o iş değiştirir
	for j in save.get("workers", []):
		eksik[j] = eksik.get(j, 0) + 1
	var artan = []
	for j in mevcut:
		while not save.is_empty() and mevcut[j].size() > eksik.get(j, 0):
			artan.append(mevcut[j].pop_back())
	var jobs = save.get("workers", [])
	var loads = save.get("worker_loads", [])
	for i in jobs.size():
		var w = mevcut.get(jobs[i], []).pop_front()
		if w == null and not artan.is_empty():
			w = artan.pop_back()
			w.is_ver(jobs[i])
		elif w == null:
			w = worker_scene.instantiate()
			w.assigned_job = jobs[i]
			w.position = $WorldMap/Tavern.position + GameManager.DOOR
			world_map.add_child(w)
		if i < loads.size() and loads[i].size() == 2:
			w.yuk_ver(str(loads[i][0]), int(loads[i][1]))
	update_ui_all()
	update_worker_counts()
	GameManager.check_goals()
