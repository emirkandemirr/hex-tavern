extends SceneTree
# Denge botu: oyunu pencere açmadan oynar, haftalık tablo yazar. Kullanım: bash tools/ci/sim.sh [hafta] [tohum] [bugday]
# Hız: --fixed-fps ile her kare tam 1/60 oyun saniyesi ilerler, gerçek saat beklenmez (fizik adımı bozulmaz).
# Hafta sonu ekranları kapatılır, seçimler GameManager'a doğrudan verilir (ekran akışını tests/ dener).
# Şölen: parası yeten en büyük davet alınır; bira ve mal eldeyse hemen verilir.
# Profil: usta = her 0,5 sn'de bir karar, her sipariş. acemi = kararlar arası 4-8 sn, siparişlerin %70'ini fark eder.
const PROFILES = {
	"usta": {"wait": [0.5, 0.5], "order_chance": 1.0, "workers": 12, "regions": 15, "perks": ["crowd", "bounty", "patient", "gift", "fame"]},
	"acemi": {"wait": [4.0, 8.0], "order_chance": 0.7, "workers": 9, "regions": 8, "perks": ["gift", "fame", "crowd", "patient", "bounty"]},
}
# Geniş kabul aralığı: ince denge için değil, bozulmayı yakalamak için.
# goals_by: şölen altını "3000 altın" hedefiyle yarışır, hedefler bu yüzden geç bitebilir (10 tohumda 287-1334 sn).
const LIMITS = {
	"usta": {"goals_by": 2000.0, "goals_after": 120.0, "min_goals": 8, "income": [1000, 15000]},
	"acemi": {"goals_by": 0.0, "goals_after": 180.0, "min_goals": 6, "income": [400, 12000]},
}
const MEDAL_ORDER = ["seven", "lucky", "safety", "loyal"]
const JOBS = ["wheat", "wood", "wheat", "stone", "wheat", "wood", "wheat", "stone", "wheat"]
var sd := 20
var only_wheat := false   # yalnız buğday izli bölgeleri açar (iz bilgisinin gelire etkisini ölçmek için)

var who := "usta"
var p: Dictionary
var weeks := 16
var g: Node
var m: Node
var rng := RandomNumberGenerator.new()   # botun kararları oyunun zarlarından ayrı
var ready_ := false
var clock := 0.0          # oyun saniyesi (özet paneli hariç)
var next_act := 0.0
var last_gold := 0
var income := 0
var spent := 0
var goals_at := -1.0
var legend_week := 0      # 15 yıldıza ulaşılan hafta (0 = ulaşılmadı)
var rows: Array = []
var bad: Array = []

func _initialize():
	var a := OS.get_cmdline_user_args()
	if a.size() > 0: who = a[0]
	if a.size() > 1: weeks = int(a[1])
	if a.size() > 2: sd = int(a[2])
	if a.size() > 3: only_wheat = a[3] == "bugday"
	p = PROFILES[who]
	if not OS.get_user_data_dir().contains("/ud_"):
		print("HATA gerçek kayıt klasörü; sim.sh ile çalıştır"); quit(2); return
	start.call_deferred()

func start():
	await process_frame
	g = root.get_node("GameManager")
	g.reset_game()
	change_scene_to_file("res://Scenes/UI/main.tscn")
	for i in 3: await process_frame
	m = current_scene
	m.get_node("View3D").process_mode = Node.PROCESS_MODE_DISABLED   # yalnız çizim; mantığa etkisi yok
	# zar kulesi açılışta randomize() çağırıyor: tohum sahneden sonra verilir
	seed(sd); rng.seed = sd; m.map_seed = sd
	var dice: Timer = m.get_node("WorldMap/DiceTower/Timer")
	dice.wait_time = 3.0; dice.start()
	for c in m.get_node("CanvasLayer").get_children():
		if c.get_script() != null and c.get_script().resource_path.get_file() in ["week_ui.gd", "feast_ui.gd"]: c.free()
	last_gold = g.resources["gold"]
	g.resource_changed.connect(_on_resource)
	print("%s hafta  gelir harcama  altin  bira siparis kacan itibar hedef isci bolge tav yildiz solen kalan" % who)
	ready_ = true

func _on_resource(type: String, amount: int):
	if amount < 0: fail("%s eksiye düştü: %d (sn %d)" % [type, amount, clock])
	if type == "gold":
		var d := amount - last_gold
		if d > 0: income += d
		else: spent -= d
		last_gold = amount

func fail(t: String):
	if bad.size() < 10 and not bad.has(t): bad.append(t)

func _process(delta: float) -> bool:
	if not ready_: return false
	if paused: fail("oyun beklenmedik şekilde duraklı"); finish(); return false
	if g.week_pending: end_week(); return false
	clock += delta
	if goals_at < 0.0 and g.goals_done(): goals_at = clock
	if clock > weeks * g.WEEK_LENGTH + 30.0:
		fail("hafta sonu gelmedi"); finish()
	elif clock >= next_act:
		next_act = clock + rng.randf_range(p["wait"][0], p["wait"][1])
		act()
	return false

func end_week():
	var s: Dictionary = g.week_stats
	rows.append({"income": income, "spent": spent, "gold": g.resources["gold"], "goal": g.goal_index, "orders": s["orders"]})
	if g.legend_shown and legend_week == 0: legend_week = g.week
	var line := "%s %5d %6d %7d %6d %5d %7d %5d %6d %5d %4d %5d %3d %6d" % [who, g.week, income, spent, g.resources["gold"], s["beers"], s["orders"], s["failed"],
		g.reputation, mini(g.goal_index + 1, g.GOALS.size()), g.workers_total, m.unlocked.size(), g.tavern_level, g.feast_stars]
	line += " %5s" % ("-" if g.feast_last.is_empty() else ("+%d" % g.feast_last["stars"] if g.feast_last["ok"] else "kaçtı"))
	if income <= 0: fail("hafta %d: hiç gelir yok" % g.week)
	if s["beers"] <= 0 and g.feast_last.is_empty(): fail("hafta %d: hiç bira satılmadı" % g.week)
	income = 0; spent = 0
	if rows.size() >= weeks:
		print(line, " %6d" % g.resources["gold"])
		finish(); return
	for id in MEDAL_ORDER:
		if id in g.medal_offer: g.pick_medal(id); break
	var offer: Array = g.pick_perks()
	for id in p["perks"]:
		if id in offer: g.start_next_week(id); break
	for i in range(g.feast_offers.size() - 1, -1, -1):
		if g.accept_feast(i): break
	if g.week_flow_pending(): g.skip_feast()
	if g.week_flow_pending(): fail("hafta sonu akışı takıldı"); finish(); return
	rows[-1]["after"] = g.resources["gold"]      # davet ödendikten sonra kasada kalan
	print(line, " %6d" % g.resources["gold"])

func finish():
	ready_ = false
	var l: Dictionary = LIMITS[who]
	var last: Dictionary = rows[-1] if rows.size() > 0 else {"income": 0, "gold": 0, "goal": 0}
	if last["goal"] < l["min_goals"]: fail("ilerleme durdu: %d/%d hedef bitti (en az %d)" % [last["goal"], g.GOALS.size(), l["min_goals"]])
	if goals_at >= 0.0 and goals_at < l["goals_after"]: fail("hedefler çok erken bitti: %d sn" % goals_at)
	if l["goals_by"] > 0.0 and goals_at > l["goals_by"]: fail("hedefler çok geç bitti: %d sn" % goals_at)
	if last["income"] < l["income"][0] or last["income"] > l["income"][1]: fail("son hafta geliri aralık dışı: %d" % last["income"])
	for t in bad: print("FAIL ", who, ": ", t)
	print("SONUC %s hedef %s, yigilan %d, son hafta gelir %d, efsane %s, yildiz %d, solen %d/%d" % [who, ("%d sn" % goals_at) if goals_at >= 0.0 else "%d/%d" % [last["goal"], g.GOALS.size()], last["gold"], last["income"],
		("hafta %d" % legend_week) if legend_week > 0 else "yok", g.feast_stars, g.feasts_done, g.feasts_done + g.feasts_failed])
	paused = false
	quit(1 if bad.size() > 0 else 0)

# ---------- kararlar: her çağrıda en fazla bir harcama ----------
func act():
	g.give_feast("goods"); g.give_feast("beer")
	for i in g.orders.size():
		var o: Dictionary = g.orders[i]
		if not o.has("bot"): o["bot"] = rng.randf() < p["order_chance"]
		if o["bot"] and g.fulfill_order(i): return
	if g.token_hand != 0:
		m.place_token_on(best_resource()); return
	# son hedef "altına ulaş": biriktir
	if not g.goals_done() and g.GOALS[g.goal_index]["id"] == "gold": return
	if g.workers_total < 5: hire(); return
	for id in ["blacksmith", "windmill", "lumbermill"]:
		var level: int = {"blacksmith": g.tool_level, "windmill": g.delivery_bonus["wheat"], "lumbermill": g.delivery_bonus["wood"]}[id]
		if level > 0: continue
		var cost: Dictionary = m.BUILDINGS[id]["cost"]
		if g.can_afford(cost): build(id)
		elif g.workers_total < p["workers"] and g.resources["gold"] >= cost["gold"] + 50: hire()   # taş/odun beklerken işçi al
		return
	if g.placed_tokens < 3: m.buy_token(); return
	if g.workers_total < p["workers"] and g.resources["gold"] >= 50: hire(); return
	if m.unlocked.size() < 5 and g.stats["orders_done"] >= 3: unlock(); return
	if g.tavern_level < g.MAX_TAVERN_LEVEL and g.can_afford(g.tavern_upgrade_cost()): m.upgrade_tavern(); return
	for id in ["windmill", "blacksmith", "lumbermill"]:
		if not m.at_limit(id) and g.can_afford(m.BUILDINGS[id]["cost"]): build(id); return
	if g.tokens_bought < g.MAX_TOKENS and g.resources["gold"] >= g.token_cost() and best_resource(true) != null: m.buy_token(); return
	if m.unlocked.size() < p["regions"]: unlock()

func hire():
	if g.resources["gold"] < 50: return
	m.worker_al(JOBS[(g.workers_total - 3) % JOBS.size()], 50)

func build(id: String):
	if not g.can_afford(m.BUILDINGS[id]["cost"]): return
	var cell = null
	var home: Vector2 = m.get_node("WorldMap/Tavern").position
	var bd := INF
	for c in m.tile_map.get_used_cells():
		var w: Vector2 = m.cell_to_world(c)
		if w.distance_to(home) < bd and m.is_tile_free(w): bd = w.distance_to(home); cell = c
	if cell == null: unlock(); return
	m.try_start_building(id)
	if m.current_ghost == null: fail("bina başlamadı: " + id); return
	m.current_ghost.position = m.cell_to_world(cell)
	m.place_building()

func unlock():
	if g.resources["gold"] < m.unlock_cost(): return
	var home: Vector2 = m.get_node("WorldMap/Tavern").position
	var cells: Array = m.fog_layer.get_used_cells()
	if cells.is_empty(): return
	cells.sort_custom(func(a, b): return m.cell_to_world(a).distance_to(home) < m.cell_to_world(b).distance_to(home))
	if only_wheat:
		for c in cells:
			if m.cell_type(c) == "wheat": m.try_unlock(c); return
	m.try_unlock(cells[0])

# Jetonsuz kaynak; önce buğday (bira), sonra taş, odun. only_free: hepsi doluysa null
func best_resource(only_free := false) -> Node2D:
	var all := get_nodes_in_group("resources")
	for t in ["wheat", "stone", "wood"]:
		for r in all:
			if r.resource_type == t and m.token_of(r) == null: return r
	return null if only_free else all[0]
