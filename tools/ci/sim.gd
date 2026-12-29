extends SceneTree
# Denge botu: oyunu pencere açmadan oynar, haftalık tablo yazar. Kullanım: bash tools/ci/sim.sh [hafta] [tohum] [bugday]
# Hız: --fixed-fps ile her kare tam 1/60 oyun saniyesi ilerler, gerçek saat beklenmez (fizik adımı bozulmaz).
# Hafta sonu ekranları kapatılır, seçimler GameManager'a doğrudan verilir (ekran akışını tests/ dener).
# Şölen: parası yeten en büyük davet alınır; bira ve mal eldeyse hemen verilir.
# Profil: usta = her 0,5 sn'de bir karar, her sipariş. acemi = kararlar arası 4-8 sn, siparişlerin %70'ini fark eder.
# yigan = gerçek oyuncu gibi (0.4.1 kaydı): parası oldukça işçi ve bölge alır, işçi sınırı yok. İzi buğday olan bölgeyi yeğler.
# Misafir görevi: usta hedefi tutturacağını (görev bira ise şölensiz haftada) seçer, diğerleri rastgele. GOREV=0: hiç kabul etmez, GOREV=karisik: usta da rastgele seçer.
# Hatır, sevdiği avantaj gelmeyince yeniden çekmeye harcanır; 3 hatır birikince davet de yeniden çekilir.
# DOSEME=sen: önce sahneyi ve zar masasını alır, masaları yanlarına koyar, her hafta elini atar.
# DOSEME=sicak | kuytu | karisik: tavernanın içini de döşer; masaları o türe taşır, para ve yer oldukça yenisini alır. Boş: masalara dokunmaz.
# HAN=borc | dag | liman: o hanla oynar. Borçta taksit için altın saklar, limanda tüccara daha çok satar.
# MEVSIM=0: mevsimler kapalı. STOK=1: sonbahar ve kışın buğday satmaz.
# ISCI=40: işçi sınırını değiştirir. AYRINTI=1: her hafta kaynak, iş dağılımı ve kasa da yazılır.
const PROFILES = {
	"usta": {"wait": [0.5, 0.5], "order_chance": 1.0, "workers": 12, "regions": 15, "perks": ["crowd", "bounty", "patient", "gift", "fame"]},
	"acemi": {"wait": [4.0, 8.0], "order_chance": 0.7, "workers": 9, "regions": 8, "perks": ["gift", "fame", "crowd", "patient", "bounty"]},
	"yigan": {"wait": [3.0, 7.0], "order_chance": 0.7, "workers": 100000, "regions": 34, "perks": ["crowd", "gift", "patient", "bounty", "fame"], "hoard": true},
}
# Geniş kabul aralığı: ince denge için değil, bozulmayı yakalamak için.
# goals_by: şölen altını "3000 altın" hedefiyle yarışır, hedefler bu yüzden geç bitebilir (10 tohumda 287-1334 sn).
const LIMITS = {
	"usta": {"goals_by": 2000.0, "goals_after": 120.0, "min_goals": 8, "income": [1000, 15000]},
	"acemi": {"goals_by": 0.0, "goals_after": 180.0, "min_goals": 6, "income": [400, 12000]},
	"yigan": {"goals_by": 2000.0, "goals_after": 120.0, "min_goals": 8, "income": [2000, 25000]},
}
const MEDAL_ORDER = ["seven", "lucky", "safety", "loyal"]
const JOBS = ["garson", "wheat", "wood", "fish", "game", "wheat", "wheat", "garson", "wheat", "fish", "game", "wheat", "stone", "garson", "wheat", "wood"]
const TABLES_WANTED = 11
# Yalnız gerçek kayıtla karşılaştırmak için: bu haftaya dek şölen alma. O oyuncu 9 haftada 4 şölen verdi (SOLENSIZ=5).
var no_feast := int(OS.get_environment("SOLENSIZ"))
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
var stage_week := 0       # köy işlerinin bittiği hafta
var made := {"wood": 0, "wheat": 0, "stone": 0, "fish": 0, "game": 0, "grape": 0}
var at_tables := 0        # bu hafta masalardan gelen altın (şölen, tüccar ve iade hariç)
var sold := {}            # bu hafta servis edilen porsiyon, tarife göre
var produced := 0         # bu hafta gelen odun + buğday + taş (zar jetonları dahil)
var worker_time := 0.0    # işçi x dakika
var first_beer := -1.0
var feast_log := {}       # yıldız -> [tutan, kaçan]
var feast_beer := 0       # şölene verilen bira
var waiting := 0.0        # bekleyen sipariş x sn
var picks_made := 0
var traded := 0           # tüccardan gelen altın, toplam
var no_quest := OS.get_environment("GOREV") == "0"
# Hedef yerler, sırayla; açık sipariş en çok 3 olduğundan 4 masa yeter
const TABLE_CELLS = {
	"sicak": [Vector2i(1, 1), Vector2i(1, 0), Vector2i(3, 0), Vector2i(2, 1)],
	"kuytu": [Vector2i(0, 2), Vector2i(0, 1), Vector2i(2, 2), Vector2i(3, 2)],
	"karisik": [Vector2i(1, 1), Vector2i(0, 2), Vector2i(1, 0), Vector2i(0, 1)],
	"sen": [Vector2i(0, 2), Vector2i(1, 1), Vector2i(3, 2), Vector2i(2, 3)],
}
var furnish := OS.get_environment("DOSEME")
var buys_rooms := OS.get_environment("ODA") != ""      # salon bitince oda ve oda eşyası alır
var tried := {"promise": 0, "rival": 0, "dice": 0, "cook": 0, "caravan": 0, "fallow": 0}
var earned := 0           # kazanılan hatır
var spent_favor := 0
var legend_week := 0      # 15 yıldıza ulaşılan hafta (0 = ulaşılmadı)
var rows: Array = []
var bad: Array = []

func _initialize():
	var a := OS.get_cmdline_user_args()
	if a.size() > 0: who = a[0]
	if a.size() > 1: weeks = int(a[1])
	if a.size() > 2: sd = int(a[2])
	if a.size() > 3: only_wheat = a[3] == "bugday"
	p = PROFILES[who].duplicate()
	if OS.get_environment("ISCI") != "": p["workers"] = int(OS.get_environment("ISCI"))
	if not OS.get_user_data_dir().contains("/ud_"):
		print("HATA gerçek kayıt klasörü; sim.sh ile çalıştır"); quit(2); return
	start.call_deferred()

func start():
	await process_frame
	g = root.get_node("GameManager")
	g.inns.now = OS.get_environment("HAN") if g.inns.ALL.has(OS.get_environment("HAN")) else "yol"
	g.reset_game()
	g.seasons.on = OS.get_environment("MEVSIM") != "0"
	change_scene_to_file("res://Scenes/UI/main.tscn")
	for i in 3: await process_frame
	m = current_scene
	m.get_node("View3D").process_mode = Node.PROCESS_MODE_DISABLED   # yalnız çizim; mantığa etkisi yok
	# yeni düğüm sinyali kapalı görünümü de çalıştırır, aynı tohumun zarlarını kaydırırdı
	for c in m.get_node("View3D").get_incoming_connections():
		if c["signal"].get_name() == "child_entered_tree": c["signal"].disconnect(c["callable"])
	# zar kulesi açılışta randomize() çağırıyor: tohum sahneden sonra verilir
	seed(sd); rng.seed = sd; m.map_seed = sd
	m.guests.speech_ui.wait = 25.0      # ilk sözün zamanı tohumdan önce çekildi; aynı tohum aynı oyunu vermeli
	var dice: Timer = m.get_node("WorldMap/DiceTower/Timer")
	dice.wait_time = 3.0; dice.start()
	for c in m.get_node("CanvasLayer").get_children():
		if c.get_script() != null and c.get_script().resource_path.get_file() in ["week_ui.gd", "feast_ui.gd"]: c.free()
	last_gold = g.resources["gold"]
	g.resource_changed.connect(_on_resource)
	g.order_event.connect(func(k, o): if k == "done":
		sold[o["item"]] = sold.get(o["item"], 0) + o["qty"]
		at_tables += o["reward"])
	print("%s hafta  gelir harcama  altin  bira siparis kacan itibar hedef isci bolge tav yildiz solen kalan uretim/isci/dk bekleyen odun tas bira+solen" % who)
	ready_ = true

func _on_resource(type: String, amount: int):
	if amount < 0: fail("%s eksiye düştü: %d (sn %d)" % [type, amount, clock])
	elif made.has(type):
		if amount > made[type]: produced += amount - made[type]
		made[type] = amount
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
	worker_time += g.workers_total * delta / 60.0
	waiting += g.orders.size() * delta
	if first_beer < 0.0 and g.resources["beer"] + g.stats["beers_sold"] > 0: first_beer = clock
	if goals_at < 0.0 and g.goals_done(): goals_at = clock
	if clock > weeks * g.WEEK_LENGTH + 30.0:
		fail("hafta sonu gelmedi"); finish()
	elif clock >= next_act:
		next_act = clock + rng.randf_range(p["wait"][0], p["wait"][1])
		act()
	return false

# Borçlu Han: taksit haftasının ikinci yarısında (acemi: son dörtte birinde) altını taksite saklar
func saving_for_debt() -> bool:
	return g.inns.debt > 0 and g.week == g.inns.due_week() and g.week_progress() > (0.75 if who == "acemi" else 0.5) and g.resources["gold"] < g.inns.due * 1.05

func serve_all():
	for i in g.orders.size():
		var o: Dictionary = g.orders[i]
		if not o.has("bot"): o["bot"] = rng.randf() < p["order_chance"]
		if o["bot"] and g.fulfill_order(i): return

func end_week():
	if g.inns.last != "": print("  BORC hafta %d kalan %d: %s" % [g.week, g.inns.debt, g.inns.last.replace("\n", " ")])
	if not g.quest_last.is_empty(): tried[g.quest_last["id"]] += 1; earned += g.quest_last["reward"]
	var s: Dictionary = g.week_stats
	rows.append({"income": income, "spent": spent, "gold": g.resources["gold"], "goal": g.goal_index, "orders": s["orders"]})
	if g.legend_shown and legend_week == 0: legend_week = g.week
	var line := "%s %5d %6d %7d %6d %5d %7d %5d %6d %5d %4d %5d %3d %6d" % [who, g.week, income, spent, g.resources["gold"], s["beers"], s["orders"], s["failed"],
		g.reputation, mini(g.goal_index + 1, g.GOALS.size()), g.workers_total, m.unlocked.size(), g.tavern_level, g.feast_stars]
	if not g.feast_last.is_empty():
		var fl: Array = feast_log.get_or_add(g.feast_last["stars"], [0, 0])
		fl[int(not g.feast_last["ok"])] += 1
	line += " %5s" % ("-" if g.feast_last.is_empty() else ("+%d" % g.feast_last["stars"] if g.feast_last["ok"] else "kaçtı"))
	if OS.get_environment("AYRINTI") != "":
		var f := {"wheat": 0, "wood": 0, "stone": 0, "fish": 0, "game": 0, "grape": 0}; var j := f.duplicate(); j["garson"] = 0; var bos := 0
		for r in get_nodes_in_group("resources"): f[r.resource_type] += 1
		for w in m.world_map.get_children():
			if "assigned_job" in w and j.has(w.assigned_job):
				j[w.assigned_job] += 1
				if w.current_state == 0: bos += 1
		print("  ordu dostluk %s ticaret %s savas %s takim %d elci %d" % [",".join(g.army.bonds.values().map(func(b): return str(b["steps"]))), g.army.given, ",".join(wars), g.army.teams.size(), g.army.envoy_week])
		print("  koy asama %d ev %d yol %d isler bitti hafta %d bira %d yol_tamam %s pazar %s mahalle %s" % [g.stage, g.houses, m.village.roads.size(), stage_week, g.founding, g.road_ready, g.market, ",".join(g.districts)])
		print("  masalar hafta %d altin %d solen %s" % [g.week, at_tables, "-" if g.feast_last.is_empty() else str(int(g.feast_last["ok"]))])
		at_tables = 0
		print("  kaynak %s isci %s bosta %d kasa %s avantaj %s masa %d porsiyon %s" % [f, j, bos, g.resources, g.perk, g.interior.order_tables().size(), sold])
		sold = {}
	# şölen haftasında bütün bira sofraya gidebilir; o hafta gelirsiz geçmesi arıza değildir
	if income <= 0 and g.week_stats["feast_beers"] == 0: fail("hafta %d: hiç gelir yok" % g.week)
	if s["beers"] <= 0 and g.feast_last.is_empty(): fail("hafta %d: hiç bira satılmadı" % g.week)
	var rate := " %5.1f %5.2f" % [produced / worker_time, waiting / g.WEEK_LENGTH] + " %6d %6d %6d" % [g.resources["wood"], g.resources["stone"], s["beers"] + feast_beer]
	income = 0; spent = 0; produced = 0; worker_time = 0.0; waiting = 0.0; feast_beer = 0
	if rows.size() >= weeks:
		print(line, " %6d" % g.resources["gold"], rate)
		finish(); return
	for id in MEDAL_ORDER:
		if id in g.medal_offer: g.pick_medal(id); break
	while g.favors > 0 and not p["perks"][0] in g.pick_perks(): g.reroll(); spent_favor += 1
	var offer: Array = g.pick_perks()
	for id in p["perks"]:
		if id in offer: g.start_next_week(id); break
	if g.favors == g.FAVOR_MAX and not g.feast_offers.is_empty() and g.feast_offers[-1]["goods"] == "stone": g.reroll(); spent_favor += 1
	for i in range(g.feast_offers.size() - 1, -1, -1):
		if g.week <= no_feast: break
		if OS.get_environment("DAVET") != "" and i != int(OS.get_environment("DAVET")) - 1: continue      # DAVET=1|2|3: hep o yıldız
		if g.accept_feast(i): break
	if g.week_flow_pending(): g.skip_feast()
	if g.week_flow_pending(): fail("hafta sonu akışı takıldı"); finish(); return
	rows[-1]["after"] = g.resources["gold"]      # davet ödendikten sonra kasada kalan
	print(line, " %6d" % g.resources["gold"], rate)

func finish():
	ready_ = false
	var l: Dictionary = LIMITS[who]
	var last: Dictionary = rows[-1] if rows.size() > 0 else {"income": 0, "gold": 0, "goal": 0}
	if last["goal"] < l["min_goals"]: fail("ilerleme durdu: %d/%d hedef bitti (en az %d)" % [last["goal"], g.GOALS.size(), l["min_goals"]])
	if goals_at >= 0.0 and goals_at < l["goals_after"]: fail("hedefler çok erken bitti: %d sn" % goals_at)
	if l["goals_by"] > 0.0 and goals_at > l["goals_by"]: fail("hedefler çok geç bitti: %d sn" % goals_at)
	if last["income"] < l["income"][0] or last["income"] > l["income"][1]: fail("son hafta geliri aralık dışı: %d" % last["income"])
	for t in bad: print("FAIL ", who, ": ", t)
	var quests := ", ".join(tried.keys().map(func(k): return "%s %d/%d" % [k, g.quests_done.get(k, 0), tried[k]]))
	print("HIKAYE %s" % ", ".join(g.stories.state.keys().map(func(k): return "%s %d%s" % [k, g.stories.state[k]["done"], "+" if g.stories.state[k]["on"] else ""])))
	if g.inns.now == "borc": print("BORC %s bitti hafta %d kalan %d" % [who, g.inns.won, g.inns.debt])
	if g.inns.now == "liman": print("LIMAN %s satis %d bitti hafta %d" % [who, g.inns.sold, g.inns.won])
	print("SOLEN %s" % [feast_log])
	print("OLAY %d" % picks_made)
	print("TUCCAR %d altın" % traded)
	print("SONUC %s hedef %s, yigilan %d, son hafta gelir %d, efsane %s, yildiz %d, solen %d/%d, ilk bira %.1f sn, gorev %s, hatir +%d -%d" % [who, ("%d sn" % goals_at) if goals_at >= 0.0 else "%d/%d" % [last["goal"], g.GOALS.size()], last["gold"], last["income"],
		("hafta %d" % legend_week) if legend_week > 0 else "yok", g.feast_stars, g.feasts_done, g.feasts_done + g.feasts_failed, first_beer, quests, earned, spent_favor])
	paused = false
	quit(1 if bad.size() > 0 else 0)

# ---------- kararlar: her çağrıda en fazla bir harcama ----------
func act():
	if g.happenings.here() and OS.get_environment("OLAY") != "0":      # OLAY=a | b hep o seçenek, 0 hiç, boş rastgele
		var pick := OS.get_environment("OLAY")
		if pick == "": pick = "ab"[rng.randi() % 2]
		if g.happenings.choose(pick): picks_made += 1
	if not g.quest_offers.is_empty() and not no_quest:
		var pick: int = rng.randi() % g.quest_offers.size()
		if who == "usta" and OS.get_environment("GOREV") != "karisik": pick = 1 if g.feast.is_empty() else 0
		for i in g.quest_offers.size():      # HIKAYE=0: hikâye almaz
			if g.quest_offers[i]["id"].begins_with("s_"): pick = i if OS.get_environment("HIKAYE") != "0" else (i + 1) % g.quest_offers.size()
		g.accept_quest(pick, g.quest_offers[pick].get("choices", g.DICE_CHOICES)[rng.randi() % 3]["value"])
	tales()
	if saving_for_debt() and g.token_hand == 0 and g.workers_total >= 5: g.give_feast("goods"); feast_beer += g.give_feast("beer"); serve_all(); return
	g.give_feast("goods"); feast_beer += g.give_feast("beer")
	for i in g.orders.size():
		var o: Dictionary = g.orders[i]
		if not o.has("bot"): o["bot"] = rng.randf() < p["order_chance"]
		if o["bot"] and g.fulfill_order(i): return
	if g.token_hand != 0:
		m.place_token_on(best_resource()); return
	if furnish != "" and arrange(): return
	if buys_rooms and room(): return
	# son hedef "altına ulaş": biriktir (yığan biriktirmez)
	if not p.has("hoard") and not g.goals_done() and g.GOALS[g.goal_index]["id"] == "gold": return
	if g.workers_total < 5: hire(); return
	hang()
	trade()
	if wine(): return
	if OS.get_environment("ORDU") == "yok": g.army.envoy_week = 9999
	if OS.get_environment("ORDU") != "yok" and army(): return
	if OS.get_environment("KOYSUZ") == "" and village(): return
	if m.unlocked.size() < 2 and g.resources["gold"] >= m.unlock_cost(): unlock(); return      # göl ve av yeri
	if table(): return
	for id in ["blacksmith", "windmill", "lumbermill"]:
		if g.building_count[id] >= 2: continue
		var cost: Dictionary = m.BUILDINGS[id]["cost"]
		if g.can_afford(cost): build(id)
		elif g.workers_total < p["workers"] and g.resources["gold"] >= cost["gold"] + g.worker_cost(): hire()   # taş/odun beklerken işçi al
		return
	if g.placed_tokens < 3: m.buy_token(); return
	if p.has("hoard"): hoard(); return
	if g.workers_total < p["workers"] and g.resources["gold"] >= g.worker_cost(): hire(); return
	if m.unlocked.size() < 5 and g.stats["orders_done"] >= 3: unlock(); return
	if g.tavern_level < g.MAX_TAVERN_LEVEL and g.can_afford(g.tavern_upgrade_cost()): m.upgrade_tavern(); return
	for id in ["windmill", "blacksmith", "lumbermill"]:
		if not m.at_limit(id) and g.can_afford(m.BUILDINGS[id]["cost"]): build(id); return
	if g.tokens_bought < g.MAX_TOKENS and g.resources["gold"] >= g.token_cost() and best_resource(true) != null: m.buy_token(); return
	if m.unlocked.size() < p["regions"]: unlock()

# Yığan: taverna, sonra işçi ve bölge (yarı yarıya). Haftanın son üçte birinde en büyük davetin altını kasada kalır.
func hoard():
	if g.tavern_level < g.MAX_TAVERN_LEVEL and g.can_afford(g.tavern_upgrade_cost()): m.upgrade_tavern(); return
	for id in ["windmill", "blacksmith", "lumbermill"]:
		if not m.at_limit(id) and g.can_afford(m.BUILDINGS[id]["cost"]): build(id); return
	var keep: int = g.make_feast(3, "wood", 6)["gold"] if g.week >= g.FEAST_FIRST_WEEK and g.week_progress() > 0.66 else 0
	if g.tokens_bought < g.MAX_TOKENS and rng.randf() < 0.2 and best_resource(true) != null and g.resources["gold"] >= keep + g.token_cost(): m.buy_token(); return
	if m.unlocked.size() < p["regions"] and rng.randf() < 0.45:
		if g.resources["gold"] >= keep + m.unlock_cost(): unlock()
		return
	if g.workers_total < p["workers"] and g.resources["gold"] >= keep + g.worker_cost(): hire()

# Salon bitince: sıradaki oda hücresi, sonra yatak ve istif. Haftanın son üçte birinde şölenin altını kasada bırakır.
func room() -> bool:
	if g.tavern_level < g.MAX_TAVERN_LEVEL: return false
	if OS.get_environment("KANAT") != "0" and g.stage >= 1 and g.interior.wing.size() < 4 and g.can_afford(g.interior.wing_cost()) and g.resources["gold"] > g.interior.wing_cost()["gold"] + 3000:
		g.interior.begin(); g.interior.open_cell(g.interior.hall_plots()[0]); g.interior.commit()
		print("  KANAT %d hafta %d" % [g.interior.wing.size(), g.week]); return true
	var keep: int = g.make_feast(3, "wood", 6)["gold"] if g.week >= g.FEAST_FIRST_WEEK and g.week_progress() > 0.66 else 0
	var i = g.interior
	var rich := func(cost: Dictionary): return g.can_afford(cost) and g.resources["gold"] >= keep + cost["gold"]
	var plots: Array = i.room_plots(); plots.reverse()      # önce kiler: şarap kazandırır
	for c in plots:
		if not rich.call(i.cell_cost(c)): break
		i.begin(); i.open_cell(c); i.commit()
		return true
	if OS.get_environment("KATSIZ") != "1" and loft(rich): return true
	for id in ["fici_istifi", "yatak"]:
		if not rich.call(i.item_cost(id)): continue
		for c in i.rooms:
			if i.why_place(id, c) == "":
				i.begin(); i.place(id, c, 0); i.commit()
				return true
	return false

# Üst kat: konaklar solda, yatakhaneler sağda, aradaki yer yolcunun. Konağın odasına üç süs.
func loft(rich: Callable) -> bool:
	var i = g.interior
	for v in i.items.filter(func(x): return x["id"] == i.VAT):      # üç hafta bekletip satar
		if i.vat_age(v["no"]) >= 3: i.open_vat(v["no"], true)
		i.fill_vat(v["no"])
	for n in [1, -1, 2]:
		if (n == 1 or OS.get_environment("KATSIZ") != "2") and i.why_raise(n) == "" and rich.call(i.raise_cost(n)):
			i.begin(); i.raise(n); i.commit()
			print("  KAT %d hafta %d" % [n, g.week]); return true
	if not i.floor_ready(1): return false
	for w in [[Vector2i(20, 0), "oda_konak"], [Vector2i(20, 1), "oda_konak"], [Vector2i(21, 0), "oda_yolcu"], [Vector2i(22, 0), "oda_yatakhane"], [Vector2i(22, 1), "oda_yatakhane"], [Vector2i(23, 0), "oda_yatakhane"], [Vector2i(31, 0), "oda_konak"], [Vector2i(32, 0), "oda_konak"], [Vector2i(30, 1), "oda_yolcu"], [Vector2i(32, 1), "oda_yolcu"],
			[Vector2i(41, 0), "mahzen_fici"], [Vector2i(40, 0), "mahzen_fici"], [Vector2i(40, 1), "mahzen_fici"], [Vector2i(42, 0), "mahzen_fici"], [Vector2i(42, 1), "fici_istifi"], [Vector2i(43, 0), "fici_istifi"]]:
		if i.why_place(w[1], w[0]) == "" and rich.call(i.item_cost(w[1])):
			i.begin(); i.place(w[1], w[0], 0); i.commit()
			if w[1] == "oda_konak":
				i.begin()
				for d in [["hali", "rug"], ["samdan", "s0"], ["saksi", "s2"]]: i.place(d[0], w[0], 0, d[1])
				i.commit()
			return true
	for n in [1, -1, 2]:
		if not i.annex_plots(n).is_empty() and rich.call(i.annex_cost(n)):
			i.begin(); i.open_cell(i.annex_plots(n)[0]); i.commit()
			print("  KATYERI %d/%d hafta %d" % [n, i.annex[n].size(), g.week]); return true
	return false

# 7'nin altını bir kez daha atar; en az olan malı alır
func play_hand():
	var i = g.interior
	while i.hand_open() and i.hand_left() > 0 and (i.hand_dice().is_empty() or i.hand_dice()[0] + i.hand_dice()[1] < 7):
		i.throw_hand()
	if i.hand_open():
		var ids: Array = i.HAND_UNIT.keys()
		ids.sort_custom(func(a, b): return g.resources[a] < g.resources[b])
		i.take_hand(ids[0])

# Bedava taşıma hemen; yeni masa 5 işçiden sonra. Döner: para harcadı mı
func arrange() -> bool:
	var i = g.interior
	if furnish == "sen":
		play_hand()
		for f in [["sahne", Vector2i(0, 1)], ["zar_masasi", Vector2i(2, 2)]]:
			if g.workers_total >= 5 and i.items.all(func(x): return x["id"] != f[0]) and i.why_place(f[0], f[1]) == "":
				i.begin(); i.place(f[0], f[1], 0); i.commit()
				return true
	var want: Array = TABLE_CELLS[furnish].filter(func(c): return i.is_open(c))
	var free: Array = want.filter(func(c): return i.item_at(c).is_empty())
	if free.is_empty(): return false
	var out: Array = i.items.filter(func(x): return not x["c"] in want)
	if out.is_empty() and (g.workers_total < 5 or not g.can_afford(i.item_cost("masa_altigen"))): return false
	i.begin()
	var paid := false
	if not out.is_empty(): i.move(out[0]["no"], free[0], 0)
	else: paid = i.place("masa_altigen", free[0], 0)
	i.commit()
	return paid

func hang():
	for id in ["wine", "stew", "grill", "beer", "bread"]:
		if g.knows(id) and not id in g.menu and g.menu.size() < g.menu_slots() and g.portions(id) >= 2: g.toggle_menu(id)

# Komşu köyler: ORDU=savas kışla kurup savaşır, "ziyafet" hep ağırlar, boşsa ticaret yapar (Kuruçay'da ziyafet), "yok" elçiyi hiç getirmez
var wars := []
func army() -> bool:
	var a = g.army
	if not a.open() or a.all_friends(): return false
	if not OS.get_environment("ORDU") in ["savas", "savunma"]:
		if a.envoy: a.set_deal("feast" if OS.get_environment("ORDU") == "ziyafet" or a.gain("feast") > 1 else "trade")
		a.hold = true
		return a.give() > 0
	var guard := OS.get_environment("ORDU") == "savunma"
	if a.envoy and not (guard and a.set_deal("raid")): a.set_deal("war")
	if guard and g.gate and not a.walled():
		for id in a.WALLS:
			if a.build_wall(id): return true
	a.hold = true
	if not a.barracks: return put_village("barracks", a.BARRACKS_COST)
	if a.why_recruit() == "" and a.hire("archer" if a.teams.size() == 2 else "shield"): return true
	if a.teams.size() < a.MAX_TEAMS or a.ready_teams().size() < a.MAX_TEAMS or not a.march(): return false
	var out := fight(a.sortie)
	wars.append("%d:%d" % [g.week, out["result"]])
	a.come_back(out)
	return true

# Ortalama oyuncu: takımları sırayla dizer, zarı en az eksiği kalan cepheye koyar
func fight(s: Dictionary) -> Dictionary:
	var w := preload("res://Scripts/Deneme/savas.gd").new()
	w.kinds = s["kinds"]
	w.walls = s.get("walls", w.walls)
	w.start(s["strength"], s["dice"], s["seed"])
	for i in w.kinds.size(): w.place(i, [0, 2, 1][i % 3])
	for turn in w.ROUNDS:
		w.roll()
		for i in w.dice.size():
			var gap := func(f): return w.intent[f] - w.power(f)["total"]
			var open_ := range(3).filter(func(f): return gap.call(f) > 0)
			w.put(i, open_.reduce(func(x, y): return y if gap.call(y) < gap.call(x) else x) if not open_.is_empty() else 0)
		w.charge()
		w.next_round()
	return {"result": w.result(), "fronts": range(3).filter(func(f): return w.flags[f] < 0), "lost": range(w.teams.size()).filter(func(i): return w.flags[w.teams[i]] < 0)}

# Köy: en yakın işliğe değen yol, üç ev, kuruluş şöleni; sonra odun ve taş arttıkça ev
func village() -> bool:
	var v = m.village
	if not g.village_open(): return false
	if OS.get_environment("KASABA") != "" and g.stage < 2:      # mahalle ölçümü: kasaba bedava ve hemen; MAHALLE hepsini kurar
		var had: Dictionary = g.resources.duplicate()
		var rich := {"gold": 99999, "wood": 99999, "stone": 99999, "wheat": 99999, "beer": 999}
		while not g.road_ready:
			g.resources.merge(rich, true)
			if not put_village("road", g.road_cost()): break
		g.stage = 1
		g.resources.merge(rich, true); put_village("market", g.MARKET_COST)
		while g.houses < 7:
			g.resources.merge(rich, true)
			if not put_village("house", g.house_cost()): break
		g.stage = 2
		for id in OS.get_environment("MAHALLE").split(",", false):
			if id == "yok": continue
			g.resources.merge(rich, true); g.district_offer = [id]; g.district_week = 0
			put_village(id, g.district_cost())
		if OS.get_environment("KASABA") == "sehir":      # bedava şehir
			while g.houses < 14:
				g.resources.merge(rich, true)
				if not put_village("house", g.house_cost()): break
			g.stage = 3
			m.refresh_fog()
		g.resources = had
		g.district_offer = []
		v.refresh()
		return true
	g.founding_hold = true
	if g.can_found() and g.give_founding() > 0: return true
	if g.stage > 0:
		if g.market and g.featured != g.menu[-1]: g.next_featured()
		if not g.market:
			g.market_hold = true
			return put_village("market", g.MARKET_COST)      # evlerden önce: yanında yer kalsın
		g.age_beer()
		if g.can_turn_dice():
			for r in get_nodes_in_group("resources"):
				if m.token_of(r) != null and not m.token_of(r).number in [6, 8]:
					m.turn_dice(r); break
		var want := OS.get_environment("MAHALLE")      # "bakers,coopers": sınanan ikili; boşsa öneriden ilki
		if want != "" and not g.district_offer.is_empty():
			var list := want.split(",")
			g.district_offer = [] if want == "yok" or list.size() <= g.districts.size() else [list[g.districts.size()]]
		if not g.district_offer.is_empty() and g.why_district(g.district_offer[0]) == "" and put_village(g.district_offer[0], g.district_cost()): return true
		if g.stage >= 2 and not g.district_offer.is_empty() and g.week > g.district_week and g.resources["gold"] > g.district_cost()["gold"] * 0.5 and g.week_progress() < 0.5: return true      # biriktir
	if OS.get_environment("KEMER") != "0" and works(): return true
	if OS.get_environment("ORDU") in ["savas", "savunma"] and g.army.open() and not g.army.barracks: return false      # kışlaya biriktir
	if g.stage == 0 and not g.road_ready: return put_village("road", g.road_cost())
	if g.houses >= g.house_limit() or (g.stage > 0 and g.resources["wood"] < 300 + g.house_cost()["wood"]): return false
	return put_village("house", g.house_cost())

# Büyük yapı: şölen altını kalıyorsa sıradaki aşama. KEMER=0 kapatır
func works() -> bool:
	for id in g.WORKS:
		if g.why_work(id) != "" or not g.can_afford(g.work_cost(id)) or g.resources["gold"] < g.work_cost(id)["gold"] + 4000: continue
		if g.works.has(id): m.village.start(id); print("  YAPI %s hafta %d" % [id, g.week]); return true
		if put_village(id, g.work_cost(id)): print("  YAPI %s hafta %d" % [id, g.week]); return true
	return false

func put_village(id: String, cost: Dictionary) -> bool:
	if not g.can_afford(cost): return false
	var v = m.village
	var best = null; var score := INF
	for c in m.tile_map.get_used_cells():
		if not m.is_tile_free(m.cell_to_world(c)) or v.why(id, c) != "": continue
		var s: float = m.cell_to_world(c).distance_to(m.cell_to_world(v.home()))
		if id == "road":      # uçtan uzasın, işliğe yönelsin
			s = -float(v.near(c).map(func(n): return v.linked.get(n, 0)).max()) * 1000.0
			for b in get_nodes_in_group("buildings"):
				if b.has_meta("cell"): s += m.cell_to_world(c).distance_to(b.position) * 0.1
		if s < score: score = s; best = c
	if best == null: return false
	v.start(id)
	if m.current_ghost == null: return false
	m.current_ghost.position = m.cell_to_world(best)
	m.place_building()
	if m.current_ghost != null: m.cancel_building()
	if stage_week == 0 and g.houses >= 3 and g.road_ready: stage_week = g.week
	return true

# Kilerde istif olunca: bağı aç, istif başına bir çiftçi bağcı olsun
func wine() -> bool:
	if g.interior.stacks() == 0 or OS.get_environment("SARAPSIZ") != "": return false
	if m.wild["grape"] in m.fog_layer.get_used_cells():
		if g.resources["gold"] < m.unlock_cost(): return false
		m.try_unlock(m.wild["grape"]); return true
	if m.workers_of("grape").size() >= g.interior.stacks() or m.workers_of("wheat").size() < 3: return false
	m.isten_al("wheat"); m.worker_al("grape")
	return true

# Tüccara fazlası: elde 150 kalır (yapı, masa, mutfak)
func trade():
	for id in g.trader_prices():
		if id == "wheat" and OS.get_environment("STOK") != "" and g.seasons.now() in ["autumn", "winter"]: continue
		traded += g.trader_sell(id, maxi(0, g.resources[id] - (20 if id == "fish" else (60 if g.inns.now == "liman" else 150))))

# Yeni masa: yeri olan ilk hücreye
func table() -> bool:
	var i = g.interior
	if not g.can_afford(i.item_cost("masa_altigen")) or i.order_tables().size() >= TABLES_WANTED: return false
	for c in i.START + i.cells + i.wing:
		if i.why_place("masa_altigen", c) == "":
			i.begin(); i.place("masa_altigen", c, 0); i.commit()
			return true
	return false

func hire():
	if g.resources["gold"] < g.worker_cost(): return
	var job: String = JOBS[(g.workers_total - 3) % JOBS.size()]
	if job in ["fish", "game"] and get_nodes_in_group("resources").all(func(r): return r.resource_type != job): job = "wheat"
	m.worker_al(job)

func build(id: String):
	if not g.can_afford(m.BUILDINGS[id]["cost"]): return
	var cell = null
	var home: Vector2 = m.get_node("WorldMap/Tavern").position
	var best := -INF
	for c in m.tile_map.get_used_cells():
		var w: Vector2 = m.cell_to_world(c)
		if not m.is_tile_free(w): continue
		var bonus: int = m.placement_info(id, c)["bonus"]
		if who == "acemi": bonus = mini(bonus, 1)      # kaynağın yanına kurar, en iyi yeri aramaz
		var score := bonus * 10000.0 - w.distance_to(home)
		if score > best: best = score; cell = c
	if cell == null: unlock(); return
	m.try_start_building(id)
	if m.current_ghost == null: fail("bina başlamadı: " + id); return
	m.current_ghost.position = m.cell_to_world(cell)
	m.place_building()

# Misafir hikâyeleri: elden verileni verir, kampı açar, kuleye en çok jetonu olan sayıyı söyletir
func tales():
	var s = g.stories
	for by in s.state: s.pay(by)
	if s.camp() != Vector2i.MAX and g.resources["gold"] >= m.unlock_cost() and g.week_progress() < 0.5: m.try_unlock(s.camp())
	if s.can_call():
		var n := 8; var most := 0; var at := {}
		for r in get_nodes_in_group("resources"):
			var t = m.token_of(r)
			if t != null:
				at[t.number] = at.get(t.number, 0) + 1
				if at[t.number] > most: most = at[t.number]; n = t.number
		s.call_number(n)

func unlock():
	if g.resources["gold"] < m.unlock_cost(): return
	var home: Vector2 = m.get_node("WorldMap/Tavern").position
	var cells: Array = m.fog_layer.get_used_cells()
	if cells.is_empty(): return
	cells.sort_custom(func(a, b): return m.cell_to_world(a).distance_to(home) < m.cell_to_world(b).distance_to(home))
	for k in ["fish", "game"]:
		if m.wild.has(k) and m.wild[k] in cells: m.try_unlock(m.wild[k]); return
	if only_wheat or p.has("hoard") and rng.randf() < 0.7:   # izi buğday olan en yakın bölge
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
