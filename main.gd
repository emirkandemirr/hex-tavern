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
	"blacksmith": {"name": "Demirci", "scene": "res://Scenes/Buildings/Blacksmith.tscn", "cost": {"gold": 100, "stone": 10, "wood": 10}},
	"windmill": {"name": "Değirmen", "scene": "res://Scenes/Buildings/Windmill.tscn", "cost": {"gold": 80, "wood": 15, "stone": 10}},
	"lumbermill": {"name": "Kereste", "scene": "res://Scenes/Buildings/Lumbermill.tscn", "cost": {"gold": 80, "stone": 15, "wood": 10}},
}
# ---- SES ----
const SFX = {
	"collect": preload("res://Assets/Audio/SFX/collect.wav"),
	"coin": preload("res://Assets/Audio/SFX/coin.wav"),
	"build": preload("res://Assets/Audio/SFX/build.wav"),
	"chime": preload("res://Assets/Audio/SFX/chime.wav"),
	"dice": preload("res://Assets/Audio/SFX/dice.wav"),
	"error": preload("res://Assets/Audio/SFX/error.wav"),
}
var sfx_players = []
var sfx_next = 0
var sfx_last_ms = {}
var last_amounts = {}

func setup_audio():
	for i in 6:
		var p = AudioStreamPlayer.new()
		add_child(p)
		sfx_players.append(p)
	last_amounts = GameManager.resources.duplicate()
	GameManager.goal_changed.connect(func(): play_sfx("chime"))
	GameManager.zar_atildi.connect(func(_n): play_sfx("dice", -14.0))

func play_sfx(name: String, volume_db: float = -6.0):
	var now = Time.get_ticks_msec()
	if now - sfx_last_ms.get(name, -1000) < 120:
		return
	sfx_last_ms[name] = now
	var p = sfx_players[sfx_next]
	sfx_next = (sfx_next + 1) % sfx_players.size()
	p.stream = SFX[name]
	p.volume_db = volume_db
	p.play()

# ---- HARITA GENISLEMESI ----
const RES_SCENES = {
	"wood": "res://Resources/Items/tree.tscn",
	"wheat": "res://Resources/Items/WheatFarm.tscn",
	"stone": "res://Resources/Items/StoneMine.tscn",
}
const RES_SCALE = {"wood": 1.15, "wheat": 1.09, "stone": 1.09}
const MAP_MIN = Vector2i(0, 0)
const MAP_MAX = Vector2i(12, 11)
var fog_layer: TileMapLayer
var hint_label: Label
var unlocked = []   # kayit: [x, y, kaynak_turu]

func unlock_cost() -> int:
	return 100 + 50 * unlocked.size()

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
	hint_label.add_theme_font_size_override("font_size", 22)
	hint_label.add_theme_color_override("font_outline_color", Color.BLACK)
	hint_label.add_theme_constant_override("outline_size", 8)
	hint_label.position = Vector2(20, 230)
	$CanvasLayer.add_child(hint_label)

func refresh_fog():
	fog_layer.clear()
	for c in tile_map.get_used_cells():
		for n in tile_map.get_surrounding_cells(c):
			if tile_map.get_cell_source_id(n) == -1 and n.x >= MAP_MIN.x and n.y >= MAP_MIN.y and n.x <= MAP_MAX.x and n.y <= MAP_MAX.y:
				fog_layer.set_cell(n, 1, Vector2i(0, 0))

func roll_resource(cell: Vector2i) -> String:
	var h = int(abs(cell.x * 73856093 ^ cell.y * 19349663 ^ unlocked.size() * 83492791)) % 100
	if h < 30: return "wood"
	if h < 48: return "wheat"
	if h < 66: return "stone"
	return ""

func spawn_resource(cell: Vector2i, type: String):
	if type == "":
		return
	var n = load(RES_SCENES[type]).instantiate()
	world_map.add_child(n)
	n.position = cell_to_world(cell) - Vector2(82, 90) * RES_SCALE[type]

func do_unlock(cell: Vector2i, type: String):
	tile_map.set_cell(cell, 1, Vector2i(0, 0))
	unlocked.append([cell.x, cell.y, type])
	GameManager.stats["unlocked"] = unlocked.size()
	GameManager.check_goals()
	spawn_resource(cell, type)
	refresh_fog()

func try_unlock(cell: Vector2i):
	var cost = unlock_cost()
	if GameManager.resources["gold"] >= cost:
		GameManager.add_resource("gold", -cost)
		do_unlock(cell, roll_resource(cell))
		play_sfx("build", -3.0)
		save_now.call_deferred()
	else:
		play_sfx("error")

var placing_id = ""
var placed_buildings = []   # kayit icin: {id, x, y}
var goal_label: Label
var win_label: Label
var win_panel: PanelContainer
var sound_button: Button
var build_buttons = {}
var tavern_button: Button
var token_button: Button
var hand_token_node: Node2D
const TokenScript = preload("res://Scenes/Components/resource_token.gd")
var goal_bar: ProgressBar
const COST_NAMES = {"gold": "altın", "stone": "taş", "wood": "odun"}

func _ready():
	var save = GameManager.load_game()
	GameManager.resource_changed.connect(_on_resource_changed)
	GameManager.goal_changed.connect(update_goal_ui)
	
	update_ui_all()
	update_worker_counts()
	for l in [gold_label, wood_label, wheat_label, stone_label, beer_label]:
		if l:
			l.add_theme_color_override("font_outline_color", Color(0.12, 0.07, 0.03))
			l.add_theme_constant_override("outline_size", 10)
			l.add_theme_color_override("font_color", Color.WHITE)
	setup_build_buttons()
	setup_fog()
	restore_from_save(save)
	setup_audio()
	setup_goal_ui()
	setup_ui_theme()
	var ou = preload("res://Scripts/UI/orders_ui.gd").new()
	$CanvasLayer.add_child(ou)
	$CanvasLayer.add_child(preload("res://Scripts/UI/week_ui.gd").new())
	setup_clouds()
	setup_grade()
	add_child(preload("res://Scripts/FX/ambient.gd").new())
	setup_daylight()
	setup_autosave()
	setup_view3d()
	
	if build_menu:
		build_menu_start_pos = build_menu.position
	
	if btn_toggle_menu:
		btn_toggle_menu.pressed.connect(toggle_build_menu)
		

func _process(delta):
	GameManager.tick_week(delta)
	GameManager.tick_orders(delta)
	if day_gradient != null:
		day_t = 0.12 + 0.78 * GameManager.week_progress()  # hafta = şafaktan akşama bir gün
		apply_daylight()
	if not GameManager.goals_done():
		GameManager.stats["play_time"] += delta
	if hint_label != null:
		var hc = tile_map.local_to_map(tile_map.to_local(get_global_mouse_position()))
		var hr = hovered_resource()
		if GameManager.token_hand != 0:
			hint_label.text = "Elindeki jeton [%d]: bir kaynağa tıkla" % GameManager.token_hand
		elif current_ghost == null and fog_layer.get_cell_source_id(hc) != -1:
			hint_label.text = "Bölgeyi aç: " + str(unlock_cost()) + " altın"
		elif hr != null and token_of(hr) != null:
			hint_label.text = "Jeton [%d] — sağ tık: geri al" % token_of(hr).number
		else:
			hint_label.text = ""
	if current_ghost != null:
		var mouse_pos = get_global_mouse_position()
		var grid_pos = global_to_cell(mouse_pos)
		var world_pos = cell_to_world(grid_pos)
		
		current_ghost.position = world_pos
		
		if is_tile_free(world_pos):
			current_ghost.modulate = Color(0.5, 1, 0.5, 0.6)
		else:
			current_ghost.modulate = Color(1, 0.3, 0.3, 0.6)

func _unhandled_input(event):
	if current_ghost != null:
		if event is InputEventMouseButton and event.pressed:
			if event.button_index == MOUSE_BUTTON_LEFT:
				if is_tile_free(current_ghost.position):
					place_building()
				else:
					play_sfx("error")
			elif event.button_index == MOUSE_BUTTON_RIGHT:
				cancel_building()
		return

	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		if GameManager.token_hand == 0:
			var hr = hovered_resource()
			if hr != null and token_of(hr) != null:
				pick_token(hr)
		return

	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var mouse_pos = get_global_mouse_position()
		var tc = tile_map.local_to_map(tile_map.to_local(mouse_pos))
		if fog_layer.get_cell_source_id(tc) != -1:
			try_unlock(tc)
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
			if is_instance_valid(manual_worker):
				manual_worker.go_harvest(tiklanan_kaynak)
		else:
			if is_instance_valid(manual_worker):
				var grid_pos = global_to_cell(mouse_pos)
				var target_pos = cell_to_world(grid_pos)
				manual_worker.move_to(target_pos)

# ---------------- ZAR JETONLARI ----------------
func refresh_token_button():
	var n = GameManager.token_hand
	var ok = false
	if n != 0:
		set_text_if_changed(token_button, "Zar jetonu
elinde: [%d]" % n)
	elif GameManager.tokens_bought >= GameManager.MAX_TOKENS:
		set_text_if_changed(token_button, "Zar jetonu
(maks)")
	else:
		var c = GameManager.token_cost()
		set_text_if_changed(token_button, "Zar jetonu
%d altın" % c)
		ok = GameManager.resources["gold"] >= c
	token_button.tooltip_text = "2 zarın toplamı jetondaki sayıya eşit olunca o kaynak bonus verir (6 ve 8 en sık). Satın al, sonra bir kaynağa tıkla; sağ tık: jetonu geri al."
	if token_button.icon == null:
		token_button.icon = UIStyle.badge(load("res://Assets/Art/Hi/diceTower.png"), 66, 0.76)
	token_button.modulate = Color.WHITE if ok else Color(1, 0.45, 0.45)

func token_of(res: Node) -> Node2D:
	return res.get_node_or_null("Token")

func update_token_count():
	var n = 0
	for r in get_tree().get_nodes_in_group("resources"):
		if token_of(r) != null:
			n += 1
	GameManager.placed_tokens = n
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
	if GameManager.token_hand != 0 or GameManager.tokens_bought >= GameManager.MAX_TOKENS:
		play_sfx("error")
		return
	var cost = {"gold": GameManager.token_cost()}
	if GameManager.can_afford(cost):
		GameManager.spend(cost)
		GameManager.tokens_bought += 1
		set_hand(GameManager.TOKEN_POOL[randi() % GameManager.TOKEN_POOL.size()])
		play_sfx("chime")
		save_now.call_deferred()
	else:
		play_sfx("error")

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

func toggle_build_menu():
	var tween = create_tween()
	is_menu_open = !is_menu_open
	
	if is_menu_open:
		var target_pos = build_menu_start_pos + Vector2(0, -150) 
		tween.tween_property(build_menu, "position", target_pos, 0.3).set_trans(Tween.TRANS_CUBIC)
	else:
		tween.tween_property(build_menu, "position", build_menu_start_pos, 0.3).set_trans(Tween.TRANS_CUBIC)

func _on_btn_build_blacksmith_pressed():
	try_start_building("blacksmith")

func at_limit(id: String) -> bool:
	match id:
		"blacksmith": return GameManager.tool_level >= GameManager.MAX_TOOL_LEVEL
		"windmill": return GameManager.delivery_bonus["wheat"] >= GameManager.MAX_DELIVERY_BONUS
		"lumbermill": return GameManager.delivery_bonus["wood"] >= GameManager.MAX_DELIVERY_BONUS
	return false

func try_start_building(id: String):
	if current_ghost != null:
		return
	if at_limit(id):
		print("Bu bina sınırına ulaşıldı!")
	elif GameManager.can_afford(BUILDINGS[id]["cost"]):
		placing_id = id
		start_placing_building(load(BUILDINGS[id]["scene"]))
		toggle_build_menu()
	else:
		play_sfx("error")
		print("Yetersiz Kaynak!")

func cost_text(cost: Dictionary) -> String:
	var parts = []
	for k in cost:
		parts.append(str(cost[k]) + " " + COST_NAMES.get(k, k))
	if parts.size() > 2:
		return "  ".join(parts.slice(0, 2)) + "
" + "  ".join(parts.slice(2))
	return "  ".join(parts)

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
	tavern_button.pressed.connect(upgrade_tavern)
	token_button = Button.new()
	box.add_child(token_button)
	token_button.pressed.connect(buy_token)
	refresh_build_buttons()

func upgrade_tavern():
	if GameManager.tavern_level >= GameManager.MAX_TAVERN_LEVEL:
		return
	var cost = GameManager.tavern_upgrade_cost()
	if GameManager.can_afford(cost):
		GameManager.spend(cost)
		GameManager.tavern_level += 1
		play_sfx("chime")
		refresh_build_buttons()
		save_now.call_deferred()
	else:
		play_sfx("error")
		print("Yetersiz Kaynak!")

var building_icons = {}

func building_icon(id: String) -> Texture2D:
	if not building_icons.has(id):
		var inst = load(BUILDINGS[id]["scene"]).instantiate()
		var sp = inst.get_node_or_null("Sprite2D")
		building_icons[id] = UIStyle.badge(sp.texture, 66, 0.76) if sp else null
		inst.free()
	return building_icons[id]

func style_menu_button(b: Button):
	if b.has_meta("styled"):
		return  # her kaynak değişiminde yeniden stil kurmak ~10 ms kasma yapıyordu
	b.set_meta("styled", true)
	b.custom_minimum_size = Vector2(236, 98)
	UIStyle.button(b, 16)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT


# Metin atamak (gölge/kontur yeniden şekillendirme) pahalı: yalnızca değişince yaz
func set_text_if_changed(b: Button, t: String):
	if b.get_meta("last_text", "") != t:
		b.set_meta("last_text", t)
		b.text = t

func refresh_build_buttons():
	for b in build_buttons.values():
		style_menu_button(b)
	if tavern_button:
		style_menu_button(tavern_button)
	if token_button:
		style_menu_button(token_button)
		refresh_token_button()
	if tavern_button:
		var maxed = GameManager.tavern_level >= GameManager.MAX_TAVERN_LEVEL
		var c = GameManager.tavern_upgrade_cost()
		set_text_if_changed(tavern_button, "Taverna sv." + str(GameManager.tavern_level) + (" (maks)" if maxed else "
" + cost_text(c)))
		tavern_button.tooltip_text = "Bira fiyatı: " + str(10 + 3 * GameManager.tavern_level) + " altın"
		if tavern_button.icon == null:
			tavern_button.icon = tavern_icon()
		tavern_button.modulate = Color.WHITE if (not maxed and GameManager.can_afford(c)) else Color(1, 0.45, 0.45)
	for id in build_buttons:
		var b = build_buttons[id]
		set_text_if_changed(b, BUILDINGS[id]["name"] + "
" + cost_text(BUILDINGS[id]["cost"]))
		if b.icon == null:
			b.icon = building_icon(id)
		var ok = (not at_limit(id)) and GameManager.can_afford(BUILDINGS[id]["cost"])
		b.modulate = Color.WHITE if ok else Color(1, 0.45, 0.45)

func apply_building_effect(id: String):
	match id:
		"blacksmith": GameManager.tool_level += 1
		"windmill": GameManager.delivery_bonus["wheat"] += 1
		"lumbermill": GameManager.delivery_bonus["wood"] += 1

func start_placing_building(building_scene):
	if current_ghost != null:
		current_ghost.queue_free()
	
	current_ghost = building_scene.instantiate()
	current_ghost.modulate = Color(1, 1, 1, 0.5)
	world_map.add_child(current_ghost)

func place_building():
	# Hayalet açıkken para başka yere harcanmış olabilir: kaynak eksiye düşmesin
	if not GameManager.can_afford(BUILDINGS[placing_id]["cost"]):
		play_sfx("error")
		cancel_building()
		return
	GameManager.spend(BUILDINGS[placing_id]["cost"])
	apply_building_effect(placing_id)
	var placing_id_saved = placing_id
	placing_id = ""
	refresh_build_buttons()
	GameManager.check_goals()
	update_goal_ui()
	save_now.call_deferred()
	current_ghost.modulate = Color(1, 1, 1, 1)
	var bina = current_ghost
	placed_buildings.append({"id": placing_id_saved, "x": bina.position.x, "y": bina.position.y})
	current_ghost = null
	# Yerlesme animasyonu: yukaridan dusup hafif ezilir
	var son_y = bina.position.y
	bina.position.y = son_y - 40
	bina.modulate.a = 0.0
	var tw = create_tween()
	tw.set_parallel(true)
	tw.tween_property(bina, "position:y", son_y, 0.25).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.tween_property(bina, "modulate:a", 1.0, 0.15)
	play_sfx("build", -3.0)
	print("Bina inşa edildi!")

func cancel_building():
	if current_ghost:
		current_ghost.queue_free()
		current_ghost = null
	placing_id = ""

func _on_build_button_pressed():
	worker_al("wood", 50)

func _on_farmer_button_pressed():
	worker_al("wheat", 50)

func _on_miner_button_pressed():
	worker_al("stone", 50)

func worker_al(meslek: String, fiyat: int):
	var current_gold = GameManager.resources["gold"]
	
	if current_gold >= fiyat:
		GameManager.add_resource("gold", -fiyat)
		
		var new_worker = worker_scene.instantiate()
		new_worker.assigned_job = meslek
		new_worker.position = Vector2(0, 50)
		
		world_map.add_child(new_worker)
		update_worker_counts()
	else:
		play_sfx("error")
		print("Yetersiz Altın")

func _on_resource_changed(type, amount):
	if amount > last_amounts.get(type, 0) and not sfx_players.is_empty():
		if type == "gold":
			play_sfx("coin")
		elif type != "beer":
			play_sfx("collect")
	last_amounts[type] = amount
	refresh_build_buttons()
	update_goal_ui()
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

func update_ui_all():
	if gold_label: gold_label.text = str(GameManager.resources["gold"])
	if wood_label: wood_label.text = str(GameManager.resources["wood"])
	if wheat_label: wheat_label.text = str(GameManager.resources["wheat"])
	if stone_label: stone_label.text = str(GameManager.resources["stone"])
	if beer_label: beer_label.text = str(GameManager.resources["beer"])

func update_worker_counts():
	var wood_count = 0
	var wheat_count = 0
	var stone_count = 0
	
	for child in world_map.get_children():
		if "assigned_job" in child:
			if child.assigned_job == "wood":
				wood_count += 1
			elif child.assigned_job == "wheat":
				wheat_count += 1
			elif child.assigned_job == "stone":
				stone_count += 1
	
	GameManager.workers_total = wood_count + wheat_count + stone_count
	GameManager.check_goals()
	update_goal_ui()

	if build_button:
		build_button.text = "Oduncu Al (" + str(wood_count) + ")"
	if farmer_button:
		farmer_button.text = "Çiftçi Al (" + str(wheat_count) + ")"
	if miner_button:
		miner_button.text = "Madenci Al (" + str(stone_count) + ")"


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
# Saydam kenarları kırp (320x320 sprite içindeki küçük yapıyı ikon yap)
func cropped_texture(tex: Texture2D, target_h: int = 76) -> Texture2D:
	var img = tex.get_image()
	if img.is_compressed():
		img.decompress()
	var r = img.get_used_rect()
	img = img.get_region(r)
	var w = int(round(img.get_width() * float(target_h) / img.get_height()))
	img.resize(w, target_h, Image.INTERPOLATE_LANCZOS)
	return ImageTexture.create_from_image(img)

var tavern_icon_cache: Texture2D
func tavern_icon() -> Texture2D:
	if tavern_icon_cache == null:
		tavern_icon_cache = UIStyle.badge(load("res://Assets/Art/Hi/tavern.png"), 66, 0.76)
	return tavern_icon_cache

func setup_ui_theme():
	var layer = $CanvasLayer
	var rp = Panel.new()
	rp.position = Vector2(286, 8)
	rp.size = Vector2(1184, 126)
	rp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIStyle.panel(rp, 0.55)
	layer.add_child(rp)
	layer.move_child(rp, 0)
	var defs = [[farmer_button, "res://Assets/Art/UI/worker_wheat.png"], [miner_button, "res://Assets/Art/UI/worker_stone.png"], [build_button, "res://Assets/Art/UI/worker_wood.png"]]
	var y = 822
	for d in defs:
		var b: Button = d[0]
		UIStyle.button(b, 20)
		b.icon = UIStyle.badge(load(d[1]), 60, 0.78)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.size = Vector2(270, 72)
		b.position = Vector2(24, y)
		y += 82
		UIStyle.hover_pop(b, 1.04)
	for tr in $CanvasLayer/ResourcePanel.get_children():
		if tr is TextureRect and tr.texture != null:
			tr.texture = UIStyle.badge(tr.texture, 192, 0.66, 0.22)
	var old_bg = build_menu.get_node_or_null("TextureRect")
	if old_bg:
		old_bg.visible = false
	var mp = Panel.new()
	mp.set_anchors_preset(Control.PRESET_CENTER)
	mp.offset_left = -640
	mp.offset_right = 640
	mp.offset_top = 312
	mp.offset_bottom = 438
	mp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIStyle.panel(mp, 0.9)
	build_menu.add_child(mp)
	build_menu.move_child(mp, 0)
	if btn_toggle_menu:
		UIStyle.hover_pop(btn_toggle_menu, 1.07)
		btn_toggle_menu.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for l in [gold_label, wood_label, wheat_label, stone_label, beer_label]:
		if l:
			l.add_theme_font_size_override("font_size", 26)
	await get_tree().process_frame
	for l in [gold_label, wood_label, wheat_label, stone_label, beer_label]:
		if l:
			var icon = l.get_parent() as Control
			l.position = Vector2(icon.size.x * (0.95 if l == beer_label else 0.86), icon.size.y * 0.5 - 20)

# ---------------- HEDEF UI ----------------
func setup_goal_ui():
	var layer = $CanvasLayer
	var gp = PanelContainer.new()
	gp.position = Vector2(24, 150)
	UIStyle.panel(gp)
	var gv = VBoxContainer.new()
	gv.add_theme_constant_override("separation", 8)
	gp.add_child(gv)
	goal_label = Label.new()
	UIStyle.label(goal_label, 22)
	gv.add_child(goal_label)
	goal_bar = ProgressBar.new()
	UIStyle.progress(goal_bar)
	gv.add_child(goal_bar)
	layer.add_child(gp)

	win_label = Label.new()
	win_label.text = "TEBRİKLER! Tüm hedefler tamamlandı."
	UIStyle.label(win_label, 30)
	win_label.add_theme_color_override("font_color", UIStyle.GOLD_LIGHT)
	win_panel = PanelContainer.new()
	UIStyle.panel(win_panel, 0.92)
	win_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	win_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	win_panel.offset_top = 300
	win_panel.visible = false
	win_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	win_panel.add_child(win_label)
	layer.add_child(win_panel)

	var reset = Button.new()
	reset.text = "Yeni oyun"
	UIStyle.button(reset, 18)
	reset.size = Vector2(190, 52)
	reset.position = Vector2(1706, 24)
	UIStyle.hover_pop(reset)
	sound_button = Button.new()
	UIStyle.button(sound_button, 18)
	sound_button.size = Vector2(190, 52)
	sound_button.position = Vector2(1706, 86)
	UIStyle.hover_pop(sound_button)
	sound_button.pressed.connect(toggle_sound)
	layer.add_child(sound_button)
	apply_sound_pref(load_sound_pref())
	reset.pressed.connect(_on_new_game_pressed)
	layer.add_child(reset)
	update_goal_ui()

const PREFS_PATH = "user://prefs.cfg"

func load_sound_pref() -> bool:
	var cf = ConfigFile.new()
	if cf.load(PREFS_PATH) == OK:
		return bool(cf.get_value("audio", "on", true))
	return true

func apply_sound_pref(on: bool):
	AudioServer.set_bus_mute(0, not on)
	sound_button.text = "Ses: Açık" if on else "Ses: Kapalı"
	sound_button.modulate = Color.WHITE if on else Color(1, 1, 1, 0.65)

func toggle_sound():
	var on = AudioServer.is_bus_mute(0)  # şu an kapalıysa aç
	apply_sound_pref(on)
	var cf = ConfigFile.new()
	cf.set_value("audio", "on", on)
	cf.save(PREFS_PATH)

func update_goal_ui():
	if goal_label == null:
		return
	if GameManager.goals_done():
		goal_label.text = "Hedef: hepsi tamam!"
		goal_bar.value = 100
		var secs = int(GameManager.stats["play_time"])
		win_label.text = "TEBRİKLER! Tüm hedefler tamamlandı.
Süre: %d dk %02d sn   •   Satılan bira: %d   •   Açılan bölge: %d" % [secs / 60, secs % 60, GameManager.stats["beers_sold"], GameManager.stats["unlocked"]]
		win_panel.visible = true
	else:
		var g = GameManager.GOALS[GameManager.goal_index]
		var cur = min(GameManager.goal_progress(g["id"]), g["target"])
		goal_label.text = "Hedef %d/%d: %s (%d/%d)" % [GameManager.goal_index + 1, GameManager.GOALS.size(), g["text"], cur, g["target"]]
		goal_bar.value = 100.0 * cur / g["target"]
		win_panel.visible = false

func _on_new_game_pressed():
	GameManager.reset_game()
	get_tree().reload_current_scene()

# ---------------- KAYIT ----------------
# 3D görünüm: 2D dünyayı izleyip modellerle çizer, oyun mantığına karışmaz
func setup_view3d():
	var v = preload("res://Scripts/View3D/world_view.gd").new()
	v.name = "View3D"
	v.setup(self)
	add_child(v)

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
	for child in world_map.get_children():
		if "assigned_job" in child and child.assigned_job != "none":
			jobs.append(child.assigned_job)
	var toks = []
	for r in get_tree().get_nodes_in_group("resources"):
		var tk = token_of(r)
		if tk != null:
			toks.append([r.position.x, r.position.y, tk.number])
	GameManager.save_game({"buildings": placed_buildings, "workers": jobs, "unlocked": unlocked, "tokens": toks})

func _notification(what):
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_now()

func restore_from_save(save: Dictionary):
	for u in save.get("unlocked", []):
		do_unlock(Vector2i(int(u[0]), int(u[1])), str(u[2]))
	for tk in save.get("tokens", []):
		for r in get_tree().get_nodes_in_group("resources"):
			if r.position.distance_to(Vector2(tk[0], tk[1])) < 4.0:
				attach_token(r, int(tk[2]))
				break
	set_hand(GameManager.token_hand)
	for b in save.get("buildings", []):
		if not BUILDINGS.has(b.get("id", "")):
			continue
		var inst = load(BUILDINGS[b["id"]]["scene"]).instantiate()
		world_map.add_child(inst)
		inst.position = Vector2(b["x"], b["y"])
		placed_buildings.append(b)
	# Sahnede zaten olan isciler sayilir; kayittaki fazlasi uretilir
	var mevcut = {}
	for child in world_map.get_children():
		if "assigned_job" in child and child.assigned_job != "none":
			mevcut[child.assigned_job] = mevcut.get(child.assigned_job, 0) + 1
	for job in save.get("workers", []):
		if mevcut.get(job, 0) > 0:
			mevcut[job] -= 1
			continue
		var w = worker_scene.instantiate()
		w.assigned_job = job
		w.position = Vector2(0, 50)
		world_map.add_child(w)
	update_ui_all()
	update_worker_counts()
	GameManager.check_goals()
