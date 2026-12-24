extends Node

# -- Sinyaller --
# Artık "Ne değişti?" ve "Kaç oldu?" bilgisini gönderiyoruz
signal resource_changed(type, amount)
signal zar_atildi(gelen_sayi)
signal goal_changed
signal orders_changed
signal order_event(kind, order)   # "new" | "done" | "failed"; failed'da order["rep_lost"] = kaybedilen itibar (0/1)
signal week_ended
signal feast_changed
signal legend_reached
signal quest_changed          # teklif, görev veya hatır değişti
signal interior_changed       # taverna içinin hücresi, eşyası veya deposu değişti
signal tavern_grew(level)     # yalnız taslak bitince
signal quest_told(result)     # yeni hafta başladı; geçen haftanın görev sonucu ({} = görev yoktu)

# -- Kasa (Dictionary) --
# Buraya istediğin kadar kaynak ekleyebilirsin
var resources = {
	"gold": 500,
	"wood": 0,
	"wheat": 0,
	"stone": 0,
	"beer": 0
}

const RES_TR = {"gold": "altın", "wood": "odun", "wheat": "buğday", "stone": "taş", "beer": "bira"}
# İşçinin girip çıktığı kapı önü (taverna kökenine göre) ve yapılarda aynı bağıl yer (yapı kökeni = hücre merkezi)
const DOOR = Vector2(3, 45)
const DEPOT_DOOR = Vector2(-80, -51)
# İşçi kaynağın başında bu kadar sn çalışır. Kısa yol ve komşu bonusu üretimi 3-4 kat artırıyordu; bu süre dengeler.
const HARVEST_TIME = {"wood": 4.6, "wheat": 3.5, "stone": 4.7}
# Demircinin aletleri toplamayı da hızlandırır (tool_level 0-3). Yoksa süre eklenince demirci eski değerini yitiriyordu.
const HARVEST_TOOL = [1.0, 0.65, 0.4, 0.3]

func harvest_time(kind: String) -> float:
	return DAY_HARVEST * HARVEST_TIME[kind] * HARVEST_TOOL[clampi(tool_level, 0, HARVEST_TOOL.size() - 1)]

# Demirci sayisi kadar isciler seferde fazla tasir (en fazla 3)
var tool_level: int = 0

# Taverna seviyesi = açık salon hücresi (interior.gd): her biri bira fiyatını 3, turda işlenen birayı 1 artırır
var tavern_level: int = 0
const MAX_TAVERN_LEVEL = 6
const Interior = preload("res://Scripts/Managers/interior.gd")
var interior := Interior.new(self)

func beer_base_price() -> int:      # avantajdan önce
	return 10 + 3 * tavern_level

func tavern_upgrade_cost() -> Dictionary:
	return tavern_cost(tavern_level + 1)

func tavern_cost(n: int) -> Dictionary:
	return {"gold": 120 * n, "wood": 48 * n, "stone": 12 * n}

# Kurulu yapı sayıları (main.gd yazar). Teslim bonusu yapının yerinden gelir: main.gd building_bonus.
var building_count = {"blacksmith": 0, "windmill": 0, "lumbermill": 0}
const MAX_BUILDINGS = 3      # tür başına
const MAX_PLACE_BONUS = 3    # komşu kaynaktan en çok

# -- HEDEFLER --
const GOALS = [
	{"id": "workers", "text": "5 işçi çalıştır", "target": 5,
		"how": "Sol alttaki işçi düğmesine bas, işçi al. Çiftçi buğday, oduncu odun, madenci taş getirir."},
	{"id": "blacksmith", "text": "İkinci demirciyi kur", "target": 2,
		"how": "Sağ alttaki çekiçten yapı menüsünü aç. Yeni demirciyle işçiler daha hızlı toplar, 1 fazla taşır."},
	{"id": "mills", "text": "İkinci değirmeni ve ikinci keresteyi kur", "target": 2,
		"how": "Değirmeni tarlaya, keresteyi ağaca bitişik kur. Komşu her kaynak teslimatı 1 artırır."},
	{"id": "tokens", "text": "3 zar jetonu yerleştir", "target": 3,
		"how": "Yapı menüsünden zar jetonu al, bir ağaca, tarlaya veya taş ocağına koy."},
	{"id": "beer", "text": "10 bira sat", "target": 10,
		"how": "Taverna 4 buğdaydan 1 bira yapar ve kendisi satar. Çiftçi sayısını artır."},
	{"id": "orders", "text": "3 müşteri siparişi teslim et", "target": 3,
		"how": "Soldaki siparişler süre dolmadan \"Teslim\" ister. Normal satıştan daha çok kazandırır."},
	{"id": "expand", "text": "5 bölge aç", "target": 5,
		"how": "Haritanın kenarındaki sisli hex'lere tıkla. Altından kaynak çıkabilir."},
	{"id": "gold", "text": "3000 altına ulaş", "target": 3000,
		"how": "Altınını biriktir. Taverna yükseltmesi her biranın fiyatını artırır."},
]
# -- ZAR JETONLARI --
const TOKEN_POOL = [2, 3, 3, 4, 4, 5, 5, 6, 6, 8, 8, 9, 9, 10, 10, 11, 11, 12]  # 7 yok (Catan gibi)
const TOKEN_BONUS = 6        # eşleşen zarda kaynak türünden kazanç
const MAX_TOKENS = 10
var token_hand: int = 0      # elde bekleyen jeton (0 = yok)
var tokens_bought: int = 0
var placed_tokens: int = 0

func token_cost() -> int:
	return 60 + 36 * tokens_bought

# -- HAFTALIK RİTİM --
# Her hafta WEEK_LENGTH sn sürer; bitince oyun durur, özet çıkar ve 3 avantajdan biri seçilir (bir sonraki hafta geçerli).
const WEEK_LENGTH = 150.0
var week: int = 1
var week_time: float = 0.0
var week_pending: bool = false     # özet paneli açık, seçim bekleniyor
var perk: String = ""
var made_last = {}         # geçen hafta toplanan mal (haftanın eli buna bakar)
var week_stats = {"gold": 0, "wheat": 0, "wood": 0, "stone": 0, "beers": 0, "orders": 0, "failed": 0, "rep_start": 0, "beers_start": 0, "orders_start": 0, "feast_beers": 0}
const PERKS = {
	"crowd": {"name": "Kalabalık gece", "desc": "Bira fiyatı +%30"},
	"bounty": {"name": "Bereketli zarlar", "desc": "Zar jetonu bonusu iki katı"},
	"patient": {"name": "Sabırlı müşteriler", "desc": "Sipariş süresi x1,5, ödül +%25"},
	"gift": {"name": "Cömert bir misafir", "desc": "Hemen +200 altın"},
	"fame": {"name": "Ünlü bir ozan", "desc": "Hemen +2 itibar"},
}

# Gündüz işçiler toplar, müşteriler gelip gider. Akşam işçiler tavernaya döner, salon dolar ve bira daha hızlı satılır.
const EVENING = 0.7
const EVENING_PRICE = 1.15      # akşam müşterisi cömerttir
# Toplama günün %70'ine sığar: iş hızlanır ki haftalık üretim eskisi gibi kalsın (sim.sh ile ölçüldü)
const DAY_HARVEST = 0.45

func is_evening() -> bool:
	return week_progress() >= EVENING

# Tavernanın bir turda sattığı bira. Hafta boyu toplamı beer_batch() ile aynı kalır, yalnız akşama kayar.
func sale_batch() -> int:
	var day = maxi(1, beer_batch() / 2)
	return ceili((beer_batch() - EVENING * day) / (1.0 - EVENING)) if is_evening() else day

func sale_price() -> int:
	return int(beer_base_price() * perk_mult("beer_price") * (EVENING_PRICE if is_evening() else 1.0))

func week_progress() -> float:
	return clampf(week_time / WEEK_LENGTH, 0.0, 1.0)

func perk_mult(kind: String) -> float:
	match kind:
		"beer_price": return 1.3 if perk == "crowd" else 1.0
		"token": return 2.0 if perk == "bounty" else 1.0
		"order_time": return 1.5 if perk == "patient" else 1.0
		"order_reward": return 1.25 if perk == "patient" else 1.0
	return 1.0

func tick_week(delta: float):
	if week_pending:
		return
	week_time += delta
	if week_time >= WEEK_LENGTH:
		week_time = WEEK_LENGTH
		week_pending = true
		week_stats["beers"] = stats["beers_sold"] - week_stats["beers_start"]
		week_stats["orders"] = stats["orders_done"] - week_stats["orders_start"]
		resolve_quest()
		resolve_feast()      # sinyalden önce: özet sonucu göstersin, yeniden yüklemede ikinci kez işlenmesin
		week_ended.emit()
	elif quest_due and week_time >= QUEST_ARRIVE:
		draw_quests()

var perk_offer: Array = []   # özet açıkken önerilen üç avantaj; kapat-aç yenisini çektirmez

func pick_perks() -> Array:
	if perk_offer.is_empty():
		var ids = PERKS.keys()
		ids.shuffle()
		perk_offer = ids.slice(0, 3)
	return perk_offer

signal beds_paid(beds: int, gold: int)

func start_next_week(chosen: String):
	var told = quest_last
	quest_last = {}
	beers_last_week = beers_this_week()
	perk = chosen
	perk_offer = []
	feast_last = {}
	if week >= FEAST_FIRST_WEEK:
		draw_feast_offers()
	week += 1
	quest_due = quests_open()
	week_time = 0.0
	week_pending = false
	for id in interior.HAND_UNIT:
		made_last[id] = week_stats[id]
	reset_week_stats()
	# hediyeler yeni haftanın özetine yazılır
	if chosen == "gift":
		add_resource("gold", 200)
	elif chosen == "fame":
		reputation += 2
	var beds = interior.beds()      # gece kalanlar sabah öder
	if beds > 0:
		add_resource("gold", beds * interior.bed_pay())
		beds_paid.emit(beds, beds * interior.bed_pay())
	feast_changed.emit()
	quest_changed.emit()
	quest_told.emit(told)

func reset_week_stats():
	week_stats = {"gold": 0, "wheat": 0, "wood": 0, "stone": 0, "beers": 0, "orders": 0, "failed": 0, "rep_start": reputation,
		"beers_start": stats["beers_sold"], "orders_start": stats["orders_done"], "feast_beers": 0}

# -- ŞÖLEN DEFTERİ -- (studio/tasarim/ekonomi.md c, API: solen_arayuz_sozlesmesi.md)
# Hafta sonunda bir davet seçilir: altın peşin, bira ve mal hafta içinde verilir. 15 yıldız = efsane.
const FEAST_FIRST_WEEK = 2      # bu haftanın sonunda ilk davet
const FEAST_TARGET = 15
const FEAST_GOLD = 900
const FEAST_GOLD_STEP = 0.12
const FEAST_BEER = 25
const FEAST_GOODS = 50
const FEAST_GOODS_STEP = 0.08   # bira ve mal için ortak
const FEAST_STONE = 0.7         # taş daha yavaş toplanır
const FEAST_LUCKY = [4, 5, 6, 8, 9, 10]
const FEAST_LUCK_AMOUNT = 3
const MEDAL_STARS = [3, 6, 9]
const MEDALS = {
	"seven": {"name": "Yedi Nişanı", "desc": "Zar 7 gelince her jeton kendi kaynağından +1 verir"},
	"lucky": {"name": "Uğurlu El", "desc": "Uğurlu sayı şölen malını 3 yerine 5 azaltır"},
	"loyal": {"name": "Sadık Dostlar", "desc": "Yeni siparişlerin süresi x1,25"},
	"safety": {"name": "Cömert Sofra", "desc": "Kaçan şölende altının yarısı geri gelir"},
}
var feast: Dictionary = {}        # süren şölen; {} = yok
var feast_offers: Array = []      # doluysa seçim bekleniyor
var feast_stars: int = 0
var feasts_done: int = 0
var feasts_failed: int = 0
var medals: Array = []
var medal_offer: Array = []       # doluysa seçim bekleniyor
var feast_last: Dictionary = {}   # biten haftanın sonucu {ok, stars}
var legend_shown := false

func make_feast(m: int, goods: String, lucky: int) -> Dictionary:
	var s = mini(feast_stars, FEAST_TARGET)
	var k = 1.0 + FEAST_GOODS_STEP * s
	var beer = roundi(FEAST_BEER * k * m)
	var total = roundi(FEAST_GOODS * k * m * (FEAST_STONE if goods == "stone" else 1.0))
	return {"stars": m, "gold": roundi(FEAST_GOLD * (1.0 + FEAST_GOLD_STEP * s) * m / 50.0) * 50,
		"beer": beer, "beer_left": beer, "goods": goods, "goods_total": total, "goods_left": total, "lucky": lucky, "hold": true}

func draw_feast_offers():
	feast_offers = []
	for m in [1, 2, 3]:
		feast_offers.append(make_feast(m, ["wood", "stone", "wheat"].pick_random(), FEAST_LUCKY.pick_random()))

func can_accept_feast(i: int) -> bool:
	return feast.is_empty() and i >= 0 and i < feast_offers.size() and resources["gold"] >= feast_offers[i]["gold"]

func accept_feast(i: int) -> bool:
	if not can_accept_feast(i):
		return false
	feast = feast_offers[i]
	feast_offers = []
	add_resource("gold", -feast["gold"])
	feast_changed.emit()
	return true

func skip_feast():
	feast_offers = []
	feast_changed.emit()

func give_feast(kind: String) -> int:
	if feast.is_empty() or not kind in ["beer", "goods"]:
		return 0
	var res = "beer" if kind == "beer" else feast["goods"]
	var n = clampi(resources[res], 0, feast[kind + "_left"])
	if n > 0:
		feast[kind + "_left"] -= n
		add_resource(res, -n)
		if kind == "beer":
			week_stats["feast_beers"] += n
		feast_changed.emit()
	return n

func set_feast_hold(on: bool):
	if not feast.is_empty():
		feast["hold"] = on
		feast_changed.emit()

func pick_medal(id: String):
	if not id in medal_offer:
		return
	medals.append(id)
	medal_offer = []
	draw_medal_offer()
	feast_changed.emit()

# Hak edilen ama seçilmemiş nişan varsa iki seçenek çek
func draw_medal_offer():
	var earned = MEDAL_STARS.filter(func(s): return feast_stars >= s).size()
	if medals.size() >= earned or not medal_offer.is_empty():
		return
	var ids = MEDALS.keys().filter(func(id): return not id in medals)
	ids.shuffle()
	medal_offer = ids.slice(0, 2)

func resolve_feast():
	if feast.is_empty():
		return
	var f = feast
	feast = {}
	var ok = f["beer_left"] == 0 and f["goods_left"] == 0
	feast_last = {"ok": ok, "stars": f["stars"]}
	if ok:
		feasts_done += 1
		feast_stars += f["stars"]
		reputation += f["stars"]
		draw_medal_offer()
	else:
		feasts_failed += 1
		reputation = maxi(0, reputation - 1)
		if "safety" in medals:
			add_resource("gold", f["gold"] / 2)
	feast_changed.emit()
	if feast_stars >= FEAST_TARGET and not legend_shown:
		legend_shown = true
		legend_reached.emit()

# Özet, nişan, avantaj veya davet seçimi bekliyor
func week_flow_pending() -> bool:
	return week_pending or not medal_offer.is_empty() or not feast_offers.is_empty()

# Kayıttaki sayılar ondalık gelir; tanınmayan şölen yok sayılır
func feast_from_save(d) -> Dictionary:
	if not d is Dictionary or not d.get("goods", "") in ["wood", "stone", "wheat"]:
		return {}
	var f = {"goods": d["goods"], "hold": bool(d.get("hold", true))}
	for k in ["stars", "gold", "beer_left", "goods_left", "lucky"]:
		f[k] = int(d.get(k, 0))
	f["beer"] = int(d.get("beer", f["beer_left"]))
	f["goods_total"] = int(d.get("goods_total", f["goods_left"]))
	return f

func load_feast(data: Dictionary):
	feast = feast_from_save(data.get("feast", {}))
	feast_offers = data.get("feast_offers", []).map(feast_from_save).filter(func(f): return not f.is_empty())
	feast_stars = int(data.get("feast_stars", 0))
	feasts_done = int(data.get("feasts_done", 0))
	feasts_failed = int(data.get("feasts_failed", 0))
	medals = data.get("medals", []).filter(func(id): return MEDALS.has(id))
	medal_offer = data.get("medal_offer", []).filter(func(id): return MEDALS.has(id) and not id in medals)
	legend_shown = bool(data.get("legend_shown", false))
	var l = data.get("feast_last", {})
	feast_last = {} if l.is_empty() else {"ok": bool(l["ok"]), "stars": int(l["stars"])}

# -- MİSAFİR GÖREVLERİ (dilim A) -- (studio/tasarim/gorevler.md; arayüz: gorev_arayuz_sozlesmesi.md; kapıdaki kişiler: guests.gd)
# Hafta başında üç misafir gelir, biri seçilir, hafta sonunda sonuçlanır. Ödül hatır: avantajı veya davetleri yeniden çektirir.
const GuestLines = preload("res://Scripts/Managers/guest_lines.gd")
const QUEST_FIRST_WEEK = 4      # hedefler daha önce biterse o haftadan sonra
const QUEST_ARRIVE = 15.0       # hafta başından misafirlere (sn)
const FAVOR_MAX = 3
const PROMISE_ORDERS = 3
const PROMISE_MISSES = 1        # bu kadarı kaçabilir, bir fazlası sözü bozar
const DICE_HITS = 3
const DICE_CHOICES = [{"value": 8, "reward": 1, "odds": "çok olası"}, {"value": 10, "reward": 2, "odds": "belirsiz"}, {"value": 12, "reward": 3, "odds": "zor"}]
const RIVAL_GROWTH = 1.0       # geçen haftanın katı
const RIVAL_CAP = 1.05          # tavernanın bir haftada satabileceğinin en çok bu katı; stoktan şölene verilen de sayıldığı için 1'i aşar
const RIVAL_MIN = 20            # geçen hafta bira şölene gittiyse hedef sıfıra inmesin
const TAVERN_TURN = 3.0         # tavernanın üretim ve satış aralığı (sn)
var quest: Dictionary = {}          # süren görev; {} = yok
var quest_offers: Array = []        # kapıda bekleyen teklifler
var quest_due := false              # bu hafta misafirler henüz gelmedi
var quest_last: Dictionary = {}     # biten haftanın sonucu, özet için
var quests_done: Dictionary = {}    # id -> tutan sayısı
var favors: int = 0
var quest_penalty_week: int = 0     # karşı han kazandı: bu numaralı haftada 1 yuva eksik
var beers_last_week: int = 0

func quests_open() -> bool:
	return goals_done() or week >= QUEST_FIRST_WEEK

func beer_batch() -> int:           # tavernanın bir turda işlediği bira
	return 2 + tavern_level

func rival_target(last: int) -> int:
	return maxi(RIVAL_MIN, mini(ceili(last * RIVAL_GROWTH), floori(beer_batch() * WEEK_LENGTH / TAVERN_TURN * RIVAL_CAP)))

func beers_this_week() -> int:      # satılan + şölene verilen; Karşı Hancı'nın hedefi de aynı sayımla kurulur
	return stats["beers_sold"] - week_stats["beers_start"] + week_stats["feast_beers"]

# seen: misafirler gelmeden bu hafta satılan bira; o da sayılır. Bekleyip geç kabul etmek sayılmaz.
func make_quest(id: String, quote: String, target := 0, last := 0, seen := 0) -> Dictionary:
	var w = GuestLines.GUESTS[id]
	var q = {"id": id, "guest": w["guest"], "name": w["name"], "title": w["title"], "quote": quote, "target": target, "last": last, "seen": seen}
	match id:
		"promise": q.merge({"condition": "Hafta sonuna kadar en az %d sipariş teslim et, en çok %d sipariş kaçabilir." % [PROMISE_ORDERS, PROMISE_MISSES], "reward": 1})
		"rival": q.merge({"condition": "Bu hafta en az %d bira sat, şölene verdiğin de sayılır. (Geçen\u00a0hafta:\u00a0%d)" % [target, last], "reward": 2, "penalty": "gelecek hafta 1 sipariş yuvası eksik (en az 1 kalır)"})
		"dice": q.merge({"condition": "8, 10 veya 12 seç. Zar kulesi hafta sonuna kadar o sayıyı %d kez atmalı." % DICE_HITS, "choices": DICE_CHOICES})
	return q

func draw_quests():
	quest_due = false
	quest_offers = []
	for id in GuestLines.GUESTS:
		quest_offers.append(make_quest(id, GuestLines.GUESTS[id]["offer"].pick_random(), rival_target(beers_last_week), beers_last_week, beers_this_week()))
	quest_changed.emit()

# choice: yalnız Zarın Sözü'nde seçilen sayı
func accept_quest(i: int, choice := 0) -> bool:
	if not quest.is_empty() or i < 0 or i >= quest_offers.size():
		return false
	var o = quest_offers[i]
	var reward = o.get("reward", 0)
	if o["id"] == "dice":
		var picked = DICE_CHOICES.filter(func(c): return c["value"] == choice)
		if picked.is_empty():
			return false
		reward = picked[0]["reward"]
	quest = {"id": o["id"], "reward": reward, "need": {"promise": PROMISE_ORDERS, "rival": o["target"], "dice": DICE_HITS}[o["id"]],
		"orders": stats["orders_done"], "failed": week_stats["failed"], "beers": beers_this_week() - o["seen"], "number": choice, "hits": 0}
	quest_offers = []
	quest_changed.emit()
	return true

func quest_have() -> int:
	match quest["id"]:
		"promise": return stats["orders_done"] - quest["orders"]
		"rival": return beers_this_week() - quest["beers"]
	return quest["hits"]

func quest_misses() -> int:         # söz verildikten sonra kaçan sipariş
	return week_stats["failed"] - quest["failed"] if quest["id"] == "promise" else 0

func quest_broken() -> bool:
	return quest_misses() > PROMISE_MISSES

func resolve_quest():
	quest_due = false
	quest_offers = []
	if not quest.is_empty():
		var id = quest["id"]
		var ok = quest_have() >= quest["need"] and not quest_broken()
		var gain = mini(quest["reward"], FAVOR_MAX - favors) if ok else 0
		quest_last = {"id": id, "title": GuestLines.GUESTS[id]["title"], "ok": ok, "reward": gain, "missed": quest_misses() > 0,
			"penalty": "gelecek hafta 1 sipariş yuvası eksik" if id == "rival" and not ok else ""}
		favors += gain
		if ok:
			quests_done[id] = quests_done.get(id, 0) + 1
		elif id == "rival":
			quest_penalty_week = week + 1
		quest = {}
	quest_changed.emit()

func can_reroll() -> bool:
	return favors > 0 and (week_pending or not feast_offers.is_empty())

# Özetteyken avantajları, sonrasında şölen davetlerini değiştirir. Aynısı yeniden gelmez.
func reroll() -> bool:
	if not can_reroll():
		return false
	favors -= 1
	if week_pending:
		var old = pick_perks().duplicate()
		old.sort()
		while true:
			perk_offer = []
			var fresh = pick_perks().duplicate()
			fresh.sort()
			if fresh != old: break
	else:
		var old = feast_offers.map(func(f): return [f["goods"], f["lucky"]])
		while feast_offers.map(func(f): return [f["goods"], f["lucky"]]) == old:
			draw_feast_offers()
	quest_changed.emit()
	return true

# quest_ui.set_state için
func quest_state() -> Dictionary:
	var active = {}
	if not quest.is_empty():
		var id = quest["id"]
		active = {"title": GuestLines.GUESTS[id]["title"], "icon": {"promise": "slip", "rival": "beer", "dice": "token"}[id],
			"number": quest["number"], "have": quest_have(), "need": quest["need"]}
		if quest_broken():
			active.merge({"note": "söz bozuldu", "failed": true})
		elif quest_misses() == PROMISE_MISSES:
			active["note"] = "son hakkın"
	return {"offers": quest_offers, "active": active, "favors": favors, "time_left": WEEK_LENGTH - week_time, "week_length": WEEK_LENGTH}

# Kayıttaki sayılar ondalık gelir; tanınmayan görev yok sayılır
func load_quests(data: Dictionary):
	quest = {}
	var q = data.get("quest", {})
	if q is Dictionary and GuestLines.GUESTS.has(q.get("id", "")):
		quest = {"id": q["id"]}
		for k in ["reward", "need", "orders", "failed", "beers", "number", "hits"]:
			quest[k] = int(q.get(k, 0))
	quest_offers = data.get("quest_offers", []).filter(func(o): return GuestLines.GUESTS.has(o.get("id", ""))).map(func(o):
		return make_quest(o["id"], str(o.get("quote", "")), int(o.get("target", RIVAL_MIN)), int(o.get("last", 0)), int(o.get("seen", 0))))
	quest_due = bool(data.get("quest_due", false))
	quest_last = data.get("quest_last", {}).duplicate()
	if not quest_last.is_empty():
		quest_last["reward"] = int(quest_last.get("reward", 0))
	quests_done = {}
	for id in data.get("quests_done", {}):
		quests_done[id] = int(data["quests_done"][id])
	favors = clampi(int(data.get("favors", 0)), 0, FAVOR_MAX)
	quest_penalty_week = int(data.get("quest_penalty_week", 0))
	beers_last_week = int(data.get("beers_last_week", 0))

# -- MÜŞTERİ SİPARİŞLERİ / İTİBAR --
# Müşteri bir ürün ister; süre dolmadan teslim edersen piyasadan %60 fazla altın + itibar kazanırsın.
# Teslim edilmezse itibar düşer. İtibar: eş zamanlı sipariş sayısını (1-3) ve sipariş büyüklüğünü artırır.
const ORDER_UNIT = {"beer": 18, "wheat": 7, "wood": 7, "stone": 9}
const ORDER_NAMES = {"beer": "Bira", "wheat": "Buğday", "wood": "Odun", "stone": "Taş"}
const ORDER_TIME = 100.0
const ORDER_PAY = 1.5
# Masa kuralı (interior.arranged): sıcak masa bira ister ve satış fiyatının katını öder, kuytu masa mal ister ve daha uzun bekler
const HOT_PAY = 2.0
const QUIET_PAY = 0.75                # bugünkü ödülün katı: uzun süre, bol mal ve boş kalmayan bira zaten kazandırır
const QUIET_TIME = 150.0
const MERRY_PAY = 1.25                # şen masa (sahne ya da zar masası yanında): bugünkü karışım, az bekler çok öder
const MERRY_TIME = 60.0
const QUIET_ITEMS = ["wheat", "wood", "stone"]
const ORDER_GAP = [14.0, 24.0]        # yeni siparişten sonra bekleme (sn)
const ORDER_GAP_DONE = [10.0, 18.0]   # teslimden sonra
var reputation: int = 0
var orders: Array = []
var order_cooldown: float = 4.0

func order_slots() -> int:
	var n = clampi(1 + reputation / 10, 1, 3)
	return maxi(1, n - 1) if quest_penalty_week == week else n

func beer_reserve() -> int:
	var n = 0
	for o in orders:
		if o["item"] == "beer":
			n += o["qty"]
	if feast.get("hold", false):
		n += feast["beer_left"]
	return n + interior.beer_kept()

func hot_unit() -> float:           # sıcak masada bir biranın ödülü, sipariş avantajından önce
	return maxf(ORDER_UNIT["beer"] * ORDER_PAY, HOT_PAY * beer_base_price())

# Masa kuralı açıksa sipariş, açık siparişi olmayan bir masadan gelir; öyle masa yoksa masasızdır (table = -1)
func new_order() -> Dictionary:
	var items = ["beer", "beer", "wheat", "wood", "stone"]
	var wait = ORDER_TIME
	var pay = {}
	var table = -1
	var free = interior.order_tables().filter(func(t): return not orders.any(func(o): return o.get("table", -1) == t["no"]))
	if not free.is_empty():
		var t = free[randi() % free.size()]
		table = t["no"]
		var kind: String = t["kind"]
		if kind == "both":
			kind = ["hot", "merry"][randi() % 2]
		if kind == "merry":
			for id in ORDER_UNIT: pay[id] = ORDER_UNIT[id] * ORDER_PAY * MERRY_PAY
			wait = MERRY_TIME
		elif kind == "hot":
			items = ["beer"]
			pay["beer"] = hot_unit()
		else:
			items = QUIET_ITEMS
			for id in items: pay[id] = ORDER_UNIT[id] * ORDER_PAY * QUIET_PAY
			wait = QUIET_TIME
	var item = items[randi() % items.size()]
	var qty = randi_range(2, 3) + mini(reputation / 5, 3)
	if item != "beer":
		qty *= 3
	var reward = int(qty * pay.get(item, ORDER_UNIT[item] * ORDER_PAY) * perk_mult("order_reward"))
	var time = wait * perk_mult("order_time") * (1.25 if "loyal" in medals else 1.0)
	return {"item": item, "qty": qty, "reward": reward, "left": time, "total": time, "table": table}

func tick_orders(delta: float):
	var changed = false
	for o in orders:
		o["left"] -= delta
	for i in range(orders.size() - 1, -1, -1):
		if orders[i]["left"] <= 0.0:
			var o = orders[i]
			orders.remove_at(i)
			o["rep_lost"] = mini(reputation, 1)
			reputation -= o["rep_lost"]
			week_stats["failed"] += 1
			changed = true
			order_event.emit("failed", o)
	if orders.size() < order_slots():
		order_cooldown -= delta
		if order_cooldown <= 0.0:
			orders.append(new_order())
			order_cooldown = randf_range(ORDER_GAP[0], ORDER_GAP[1])
			changed = true
			order_event.emit("new", orders.back())
	if changed:
		orders_changed.emit()

func can_fulfill(i: int) -> bool:
	return i < orders.size() and resources[orders[i]["item"]] >= orders[i]["qty"]

func fulfill_order(i: int) -> bool:
	if not can_fulfill(i):
		return false
	var o = orders[i]
	add_resource(o["item"], -o["qty"])
	add_resource("gold", o["reward"])
	orders.remove_at(i)
	reputation += 1
	stats["orders_done"] += 1
	order_cooldown = randf_range(ORDER_GAP_DONE[0], ORDER_GAP_DONE[1])
	order_event.emit("done", o)
	orders_changed.emit()
	check_goals()
	return true

var goal_index: int = 0
var stats = {"beers_sold": 0, "unlocked": 0, "play_time": 0.0, "orders_done": 0}
var workers_total: int = 0

# İşçi bedeli toplam işçi sayısıyla artar; ilk WORKER_FLAT işçiye dek sabit ("5 işçi çalıştır" hedefi zorlaşmasın)
const WORKER_COST = 50
const WORKER_FLAT = 5
const WORKER_GROWTH = 1.07

func worker_cost() -> int:
	return roundi(WORKER_COST * pow(WORKER_GROWTH, maxi(0, workers_total - WORKER_FLAT)) / 5.0) * 5

func goal_progress(id: String) -> int:
	match id:
		"workers": return workers_total
		"blacksmith": return building_count["blacksmith"]
		"mills": return int(building_count["windmill"] >= 2) + int(building_count["lumbermill"] >= 2)
		"tokens": return placed_tokens
		"beer": return stats["beers_sold"]
		"orders": return stats["orders_done"]
		"expand": return stats["unlocked"]
		"gold": return resources["gold"]
	return 0

func check_goals():
	var changed = false
	while goal_index < GOALS.size() and goal_progress(GOALS[goal_index]["id"]) >= GOALS[goal_index]["target"]:
		goal_index += 1
		changed = true
	if changed:
		goal_changed.emit()

func goals_done() -> bool:
	return goal_index >= GOALS.size()

# -- KAYIT --
const SAVE_PATH = "user://economy_save_v1.json"
const TMP_PATH = SAVE_PATH + ".tmp"
var save_was_corrupt := false      # açılışta bozuk kayıt bulundu (.bak olarak saklandı)
# Görülen ipuçları: id -> true. "*" = hepsi (ipuçlarından önceki kayıtlar)
var tips_seen := {}

func save_game(extra: Dictionary):
	var data = {
		"resources": resources, "tool_level": tool_level, "tavern_level": interior.save_level(), "interior": interior.to_save(),
		"goal_index": goal_index, "stats": stats,
		"token_hand": token_hand, "tokens_bought": tokens_bought,
		"reputation": reputation, "orders": orders,
		"week": week, "week_time": week_time, "perk": perk, "week_stats": week_stats, "made_last": made_last,
		"tips_seen": tips_seen, "order_cooldown": order_cooldown, "perk_offer": perk_offer,
		"feast": feast, "feast_offers": feast_offers, "feast_stars": feast_stars, "feasts_done": feasts_done,
		"feasts_failed": feasts_failed, "medals": medals, "medal_offer": medal_offer, "feast_last": feast_last, "legend_shown": legend_shown,
		"quest": quest, "quest_offers": quest_offers, "quest_due": quest_due, "quest_last": quest_last, "quests_done": quests_done,
		"favors": favors, "quest_penalty_week": quest_penalty_week, "beers_last_week": beers_last_week,
	}
	data.merge(extra)
	# Önce geçici dosya, sonra ad değişimi: yazarken çökerse eski kayıt sağlam kalır
	var f = FileAccess.open(TMP_PATH, FileAccess.WRITE)
	if f == null:
		return
	var ok = f.store_string(JSON.stringify(data))
	f.close()
	if ok:
		DirAccess.rename_absolute(TMP_PATH, SAVE_PATH)

func read_save(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var j = JSON.new()
	if j.parse(FileAccess.get_file_as_string(path)) == OK and j.data is Dictionary:
		return j.data
	return null

func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH) or FileAccess.file_exists(TMP_PATH)

# 0.5.x, taverna içini tanımaz ve ilk kaydında siler: 0.6'nın açtığı ilk eski kaydın bir kopyası kalır
const OLD_PATH = SAVE_PATH + ".v05"

func keep_old_save(data: Dictionary):
	if not data.has("interior") and FileAccess.file_exists(SAVE_PATH) and not FileAccess.file_exists(OLD_PATH):
		DirAccess.copy_absolute(SAVE_PATH, OLD_PATH)

# Kayit varsa durumu yukler ve tum veriyi dondurur (yoksa bos sozluk)
func load_game() -> Dictionary:
	save_was_corrupt = false
	if not has_save():
		return {}
	var data: Variant = read_save(SAVE_PATH)
	if data == null:
		if FileAccess.file_exists(SAVE_PATH):
			# Bozuk kaydı sakla; önceki yedeğin de üstüne yazma
			save_was_corrupt = true
			var bak = SAVE_PATH + ".bak"
			var n = 2
			while FileAccess.file_exists(bak):
				bak = SAVE_PATH + ".bak%d" % n
				n += 1
			DirAccess.rename_absolute(SAVE_PATH, bak)
		data = read_save(TMP_PATH)   # ad değişimi yarıda kaldıysa son kayıt burada
		if data == null:
			return {}
	keep_old_save(data)
	for k in data.get("resources", {}):
		if k in resources:
			resources[k] = int(data["resources"][k])
	tool_level = int(data.get("tool_level", 0))
	tavern_level = int(data.get("tavern_level", 0))
	goal_index = int(data.get("goal_index", 0))
	token_hand = int(data.get("token_hand", 0))
	tokens_bought = int(data.get("tokens_bought", 0))
	reputation = int(data.get("reputation", 0))
	week = int(data.get("week", 1))
	week_time = float(data.get("week_time", 0.0))
	perk = str(data.get("perk", ""))
	tips_seen = data.get("tips_seen", {"*": true})
	order_cooldown = float(data.get("order_cooldown", 4.0))
	load_feast(data)
	load_quests(data)
	perk_offer = data.get("perk_offer", []).filter(func(id): return PERKS.has(id))
	reset_week_stats()
	for k in data.get("week_stats", {}):
		if k in week_stats:
			week_stats[k] = int(data["week_stats"][k])
	made_last = {}
	for k in data.get("made_last", {}):
		made_last[k] = int(data["made_last"][k])
	orders.clear()
	for o in data.get("orders", []):
		orders.append({"item": str(o["item"]), "qty": int(o["qty"]), "reward": int(o["reward"]), "left": float(o["left"]), "total": float(o.get("total", maxf(ORDER_TIME, float(o["left"])))), "table": int(o.get("table", -1))})
	interior.from_save(data.get("interior", {}), tavern_level)
	for o in orders:
		if interior.item(o["table"]).is_empty():
			o["table"] = -1
	stats["orders_done"] = int(data.get("stats", {}).get("orders_done", 0))
	stats["beers_sold"] = int(data.get("stats", {}).get("beers_sold", 0))
	stats["unlocked"] = int(data.get("stats", {}).get("unlocked", 0))
	stats["play_time"] = float(data.get("stats", {}).get("play_time", 0.0))
	return data

func reset_game():
	for p in [SAVE_PATH, TMP_PATH]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)
	tips_seen = {}
	resources = {"gold": 500, "wood": 0, "wheat": 0, "stone": 0, "beer": 0}
	tool_level = 0
	tavern_level = 0
	interior.from_save({}, 0)
	building_count = {"blacksmith": 0, "windmill": 0, "lumbermill": 0}
	goal_index = 0
	token_hand = 0
	tokens_bought = 0
	placed_tokens = 0
	reputation = 0
	week = 1
	week_time = 0.0
	week_pending = false
	perk = ""
	orders = []
	order_cooldown = 4.0
	perk_offer = []
	load_feast({})
	load_quests({})
	last_roll = 0
	stats = {"beers_sold": 0, "unlocked": 0, "play_time": 0.0, "orders_done": 0}
	reset_week_stats()
	made_last = {}
	workers_total = 0

func can_afford(cost: Dictionary) -> bool:
	for k in cost:
		if resources.get(k, 0) < cost[k]:
			return false
	return true

func spend(cost: Dictionary):
	for k in cost:
		add_resource(k, -cost[k])

# Geri alınan harcama: kasaya döner, haftanın gelirine yazılmaz
func refund(cost: Dictionary):
	for k in cost:
		resources[k] += cost[k]
		resource_changed.emit(k, resources[k])
	check_goals()

# Yalnız eksik kaynaklar: "Yetersiz kaynak: 20 altın ve 5 taş daha gerekli."
func missing_text(cost: Dictionary) -> String:
	var parts = []
	for k in cost:
		var d = cost[k] - resources.get(k, 0)
		if d > 0:
			parts.append("%d %s" % [d, RES_TR[k]])
	var s = parts[-1] if parts.size() > 0 else ""
	if parts.size() > 1:
		s = ", ".join(parts.slice(0, -1)) + " ve " + s
	return "Yetersiz kaynak: %s daha gerekli." % s

# -- Fonksiyonlar --
func add_resource(type: String, amount: int):
	# Eğer gelen tip (örn: "wood") listemizde varsa...
	if type in resources:
		resources[type] += amount
		if amount > 0 and type in week_stats:
			week_stats[type] += amount
		
		# Radyo yayını yap: "wood değişti, yeni miktar: 15"
		emit_signal("resource_changed", type, resources[type])
		
		#print("Kazanıldı: ", amount, " ", type)
		check_goals()

func is_feast_luck(sayi: int) -> bool:
	return not feast.is_empty() and feast["lucky"] == sayi and feast["goods_left"] > 0

# Zar sonucunu tüm oyuna duyur
var last_roll: int = 0

func zar_sonucu_islesin(sayi: int):
	last_roll = sayi
	if quest.get("id", "") == "dice" and quest["number"] == sayi:
		quest["hits"] += 1
		quest_changed.emit()
	if is_feast_luck(sayi):
		feast["goods_left"] = maxi(0, feast["goods_left"] - (5 if "lucky" in medals else FEAST_LUCK_AMOUNT))
		feast_changed.emit()
	emit_signal("zar_atildi", sayi)
