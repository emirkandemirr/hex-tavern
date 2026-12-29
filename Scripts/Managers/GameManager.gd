extends Node

# -- Sinyaller --
# Artık "Ne değişti?" ve "Kaç oldu?" bilgisini gönderiyoruz
signal resource_changed(type, amount)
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
	"beer": 0,
	"fish": 0,
	"game": 0,
	"grape": 0,
	"wine": 0
}

const RES_TR = {"gold": "altın", "wood": "odun", "wheat": "buğday", "stone": "taş", "beer": "bira", "fish": "balık", "game": "av eti", "grape": "üzüm", "wine": "şarap"}
# İşçinin girip çıktığı kapı önü (taverna kökenine göre) ve yapılarda aynı bağıl yer (yapı kökeni = hücre merkezi)
const DOOR = Vector2(3, 45)
const DEPOT_DOOR = Vector2(-80, -51)
# İşçi kaynağın başında bu kadar sn çalışır. Kısa yol ve komşu bonusu üretimi 3-4 kat artırıyordu; bu süre dengeler.
const HARVEST_TIME = {"wood": 4.6, "wheat": 3.5, "stone": 4.7, "fish": 4.6, "game": 4.7, "grape": 4.2}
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
const Seasons = preload("res://Scripts/Managers/seasons.gd")   # mevsimler: hafta sayısından okunur
var seasons = Seasons.new(self)
var inns = preload("res://Scripts/Managers/inns.gd").new(self)      # hanlar: seçili han, borç, rekorlar
var save_locked := false      # han değişirken: eski sahnenin geciken kaydı yeni hanın dosyasına yazılmasın
var happenings = preload("res://Scripts/Managers/happenings.gd").new(self)      # mevsim olayları
const Army = preload("res://Scripts/Managers/army.gd")
var army := Army.new(self)      # kışla, takımlar ve komşu köyler

func tavern_upgrade_cost() -> Dictionary:
	return tavern_cost(tavern_level + 1)

func tavern_cost(n: int) -> Dictionary:
	return carved({"gold": 120 * n, "wood": 48 * n, "stone": 12 * n})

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
	{"id": "beer", "text": "10 bira sat", "target": 10,
		"how": "Taverna 4 buğdaydan 1 bira yapar, müşteriler masada ister. Çiftçi sayısını artır."},
	{"id": "orders", "text": "3 masaya servis yap", "target": 3,
		"how": "Soldaki siparişe bas ya da işçi menüsünden garson al, o götürsün."},
	{"id": "expand", "text": "5 bölge aç", "target": 5,
		"how": "Haritanın kenarındaki sisli hex'lere tıkla. Altından kaynak çıkabilir."},
	{"id": "gold", "text": "3000 altına ulaş", "target": 3000,
		"how": "Altınını biriktir. Taverna büyüdükçe fiyatlar artar, yeni masaya yer açılır."},
]
# 0.12.0'da zar kulesi ve jetonlar kalktı (studio/tasarim/kule_cikisi.md). Kayıttaki RULES bundan küçükse jeton altını geri ödenir, hedef sırası kayar.
const RULES = 12
var tokens_back: int = 0      # bu açılışta geri ödenen altın

# -- HAFTALIK RİTİM --
# Her hafta WEEK_LENGTH sn sürer; bitince oyun durur, özet çıkar ve 3 avantajdan biri seçilir (bir sonraki hafta geçerli).
const WEEK_LENGTH = 150.0
var week: int = 1
var week_time: float = 0.0
var week_pending: bool = false     # özet paneli açık, seçim bekleniyor
var perk: String = ""
var made_last = {}         # geçen hafta toplanan mal (haftanın eli buna bakar)
var week_stats = {"gold": 0, "wheat": 0, "wood": 0, "stone": 0, "beers": 0, "orders": 0, "failed": 0, "rep_start": 0, "served": 0, "beers_start": 0, "served_start": 0, "orders_start": 0, "feast_beers": 0, "fish": 0, "game": 0}
const GIFT_SHARE = 0.15        # Cömert bir misafir: biten haftanın kazancından
const PERKS = {
	"crowd": {"name": "Kalabalık gece", "desc": "Müşteriler %30 fazla öder"},
	"bounty": {"name": "Bereketli hafta", "desc": "İşçiler her teslimatta 1 fazla getirir"},
	"patient": {"name": "Sabırlı müşteriler", "desc": "Müşteriler x1,5 bekler, %15 fazla öder"},
	"gift": {"name": "Cömert bir misafir", "desc": "Hemen +%d altın"},
	"fame": {"name": "Ünlü bir ozan", "desc": "Hemen +%d itibar"},
}

# Gündüz işçiler toplar, müşteriler gelip gider. Akşam işçiler tavernaya döner, salon dolar ve bira daha hızlı satılır.
const EVENING = 0.7
const EVENING_PRICE = 1.15      # akşam müşterisi cömerttir
# Toplama günün %70'ine sığar: iş hızlanır ki haftalık üretim eskisi gibi kalsın (sim.sh ile ölçüldü)
const DAY_HARVEST = 0.45

func is_evening() -> bool:
	return week_progress() >= EVENING

func week_progress() -> float:
	return clampf(week_time / WEEK_LENGTH, 0.0, 1.0)

func perk_mult(kind: String) -> float:
	match kind:
		"price": return 1.3 if perk == "crowd" else 1.0
		"order_time": return 1.5 if perk == "patient" else 1.0
		"order_reward": return 1.15 if perk == "patient" else 1.0
	return 1.0

func tick_week(delta: float):
	if week_pending:
		return
	week_time += delta
	if week_time >= WEEK_LENGTH:
		week_time = WEEK_LENGTH
		week_pending = true
		minstrel_used = false
		week_stats["beers"] = stats["beers_sold"] - week_stats["beers_start"]
		week_stats["served"] = stats["served"] - week_stats["served_start"]
		week_stats["orders"] = stats["orders_done"] - week_stats["orders_start"]
		stories.week_end()
		resolve_quest()
		resolve_feast()      # sinyalden önce: özet sonucu göstersin, yeniden yüklemede ikinci kez işlenmesin
		inns.week_end()      # şölenin altını döndükten sonra
		week_ended.emit()
	else:
		if quest_due and week_time >= QUEST_ARRIVE:
			draw_quests()
		elif week_time >= QUEST_LEAVE and not quest_offers.is_empty():
			quest_offers = []
			quest_changed.emit()
		army.tick()
		stories.tick()
	tick_work(delta)

var perk_offer: Array = []   # özet açıkken önerilen üç avantaj; kapat-aç yenisini çektirmez

func pick_perks() -> Array:
	if perk_offer.is_empty():
		var ids = PERKS.keys()
		ids.shuffle()
		perk_offer = ids.slice(0, 3)
	return perk_offer

signal beds_paid(beds: int, gold: int)
signal loft_paid(got: Dictionary)          # üst katın sabahı: interior.morning()
signal floor_done(n: int)               # ek kat bitti: interior.FLOOR

# Hediye avantajı biten haftayla büyür. Önceki hediye sayılmaz: üst üste seçilince katlanmasın.
func perk_gift(id: String) -> int:
	match id:
		"gift": return maxi(200, roundi((week_stats["gold"] - (week_stats.get("gift", 0) if perk == "gift" else 0)) * GIFT_SHARE / 10.0) * 10)
		"fame": return maxi(2, reputation - week_stats["rep_start"] - (week_stats.get("gift", 0) if perk == "fame" else 0))
	return 0

# now: bu hafta süren avantaj, verilen miktarla
func perk_desc(id: String, now := false) -> String:
	var d: String = PERKS[id]["desc"]
	return d % (week_stats.get("gift", 0) if now else perk_gift(id)) if id in ["gift", "fame"] else d

func start_next_week(chosen: String):
	var given := perk_gift(chosen)
	var told = quest_last
	quest_last = {}
	beers_last_week = beers_this_week()
	keep_week()
	perk = chosen
	perk_offer = []
	feast_last = {}
	if week >= FEAST_FIRST_WEEK:
		draw_feast_offers()
	week += 1
	quest_due = quests_open() and week >= quest_next and not happenings.is_week()
	week_time = 0.0
	traded = {}
	week_pending = false
	for id in interior.HAND_UNIT:
		made_last[id] = week_stats[id]
	reset_week_stats()
	# hediyeler yeni haftanın özetine yazılır
	week_stats["gift"] = given
	if chosen == "gift":
		add_resource("gold", given)
	elif chosen == "fame":
		reputation += given
	aged = aged_next
	aged_next = 0
	if aged > 0:
		add_resource("beer", aged)
		aged_ready.emit(aged)
	var beds = interior.beds()      # gece kalanlar sabah öder
	if beds > 0:
		add_resource("gold", beds * interior.bed_pay())
		beds_paid.emit(beds, beds * interior.bed_pay())
	var up = interior.morning()
	if up["folk"] > 0:
		add_resource("gold", up["gold"])
		loft_paid.emit(up)
	if interior.nobles(1) + interior.nobles(2) >= 4:
		mark("konaklar")
	if up["folk"] > 0 or not interior.vats.is_empty():      # hedef paneli ve fıçı yazıları yenilensin
		interior_changed.emit()
	for n in interior.FLOOR:
		if interior.built[n] == week:
			mark({1: "ust_kat", 2: "cati_kati", -1: "mahzen"}[n])
			interior_changed.emit()
			floor_done.emit(n)
	army.new_week()
	happenings.new_week()
	feast_changed.emit()
	quest_changed.emit()
	quest_told.emit(told)

func reset_week_stats():
	week_stats = {"gold": 0, "wheat": 0, "wood": 0, "stone": 0, "beers": 0, "orders": 0, "failed": 0, "rep_start": reputation,
		"served": 0, "fish": 0, "game": 0, "grape": 0, "beers_start": stats["beers_sold"], "served_start": stats["served"], "orders_start": stats["orders_done"], "feast_beers": 0, "gift": 0}

# -- ŞÖLEN DEFTERİ -- (studio/tasarim/ekonomi.md c, API: solen_arayuz_sozlesmesi.md)
# Hafta sonunda bir davet seçilir: altın peşin, bira ve mal hafta içinde verilir. 15 yıldız = efsane.
const FEAST_FIRST_WEEK = 2      # bu haftanın sonunda ilk davet
const FEAST_TARGET = 15
const FEAST_GOLD = 900
const FEAST_GOLD_STEP = 0.12
const FEAST_BEER = 25
const FEAST_GOODS = 38           # 50 idi: kulenin uğurlu sayısı ihtiyacın ortalama %23'ünü siliyordu
const FEAST_GOODS_STEP = 0.08   # bira ve mal için ortak
const FEAST_STONE = 0.7         # taş daha yavaş toplanır
const LUCKY_GOODS = 0.8          # Uğurlu El
const TOWER_GOODS = 0.77         # eski kaydın şöleni: kulenin sileceği pay baştan düşülür
const MEDAL_STARS = [3, 6, 9]
const MEDALS = {
	"seven": {"name": "Yedi Nişanı", "desc": "Zar masasında haftanın eline bir atış daha"},
	"lucky": {"name": "Uğurlu El", "desc": "Şölenler %20 az odun, taş ya da buğday ister"},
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

# Hanın gücü: son üç haftanın kaydı. Şölen ve görev hedefleri en iyisine bakar, bir hafta az üretmek hedefi düşürmez.
# (studio/tasarim/buyuk_isler.md A) Eski sayılar alt sınırdır.
const FORM_WEEKS = 3
const FEAST_SHARE = {"beer": [0.35, 0.7, 1.0], "goods": [0.38, 0.65, 0.92], "wheat": [0.12, 0.23, 0.31]}      # buğday biraya da gider
const COOK_SHARE = 0.25
const RIVAL_SHARE = 1.0
const FORM_FROM = 9                 # ilk yıl (8 hafta) eski sayılarla: han daha kuruluyor
var form: Array = []                # [{week, beers, served, wood, stone, wheat}], en yenisi sonda

func keep_week():
	var w = {"week": week, "beers": beers_this_week(), "served": stats["served"] - week_stats["served_start"]}
	for k in ["wood", "stone", "wheat"]:
		w[k] = week_stats[k]
	form.append(w)
	form = form.slice(-FORM_WEEKS)

# En iyi hafta, for_week'in mevsimine çevrilmiş: kışın sonbahardaki kadar istenmez
func strength(kind: String, for_week: int) -> float:
	if for_week < FORM_FROM:
		return 0.0
	var grows = {"beers": "wheat", "served": "wheat"}.get(kind, kind)
	var best = 0.0
	for w in form:
		best = maxf(best, w[kind] * minf(1.0, seasons.mult(grows, for_week) / seasons.mult(grows, w["week"])))
	return best

func form_from_save(data: Dictionary):
	form = []
	for w in data.get("form", []):
		var clean = {}
		for k in ["week", "beers", "served", "wood", "stone", "wheat"]:
			clean[k] = int(w.get(k, 0))
		form.append(clean)
	if form.is_empty() and int(data.get("beers_last_week", 0)) > 0:      # 0.9.11'den önceki kayıt: elde yalnız geçen hafta var
		var made = data.get("made_last", {})
		form.append({"week": week - 1, "beers": int(data["beers_last_week"]), "served": int(data["beers_last_week"]),
			"wood": int(made.get("wood", 0)), "stone": int(made.get("stone", 0)), "wheat": int(made.get("wheat", 0))})

# Şölene şimdi verilebilecek mal. fresh: yalnız bu hafta toplanan sayılır, depodaki eski yığın değil.
func feast_room(kind: String) -> int:
	if feast.is_empty():
		return 0
	var res = "beer" if kind == "beer" else feast["goods"]
	var n = mini(resources[res], feast[kind + "_left"])
	if kind == "goods" and feast["fresh"]:
		n = mini(n, week_stats[res] - feast["given"])
	return maxi(0, n)

func make_feast(m: int, goods: String) -> Dictionary:
	var s = mini(feast_stars, FEAST_TARGET)
	var k = 1.0 + FEAST_GOODS_STEP * s
	var beer = roundi(FEAST_BEER * k * m)
	var total = roundi(FEAST_GOODS * k * m * (FEAST_STONE if goods == "stone" else 1.0))
	return {"stars": m, "gold": roundi(FEAST_GOLD * (1.0 + FEAST_GOLD_STEP * s) * m / 50.0) * 50,
		"beer": beer, "beer_left": beer, "goods": goods, "goods_total": total, "goods_left": total, "hold": true, "fresh": true, "given": 0}

func draw_feast_offers():
	feast_offers = []
	for m in [1, 2, 3]:
		feast_offers.append(make_feast(m, ["wood", "stone", "wheat"].pick_random()))
	var k = seasons.mult("wheat", week + 1 if week_pending else week)      # kışın sofra küçülür, bereketli mevsimde büyümez
	for f in feast_offers if k < 1.0 else []:
		for part in ["beer"] + (["goods"] if f["goods"] == "wheat" else []):
			var n = roundi(f["beer" if part == "beer" else "goods_total"] * k)
			f["beer" if part == "beer" else "goods_total"] = n
			f[part + "_left"] = n
	for f in feast_offers:      # hanın gücüne denk
		var i = f["stars"] - 1
		var next = week + 1 if week_pending else week
		var share = FEAST_SHARE["wheat" if f["goods"] == "wheat" else "goods"][i]
		f["beer"] = maxi(f["beer"], roundi(strength("beers", next) * FEAST_SHARE["beer"][i]))
		f["goods_total"] = maxi(f["goods_total"], roundi(strength(f["goods"], next) * share / 5.0) * 5)
		if "lucky" in medals:
			f["goods_total"] = roundi(f["goods_total"] * LUCKY_GOODS)
		f["beer_left"] = f["beer"]
		f["goods_left"] = f["goods_total"]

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
	var n = feast_room(kind)
	if n > 0:
		if kind == "goods":
			feast["given"] += n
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
	if feast["hold"]:      # hafta sonunda eldeki kendiliğinden sofraya gider
		for kind in ["goods", "beer"]:
			give_feast(kind)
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
		mark("efsane")
		legend_reached.emit()

# Özet, nişan, avantaj veya davet seçimi bekliyor
func week_flow_pending() -> bool:
	return week_pending or not medal_offer.is_empty() or not feast_offers.is_empty()

# Kayıttaki sayılar ondalık gelir; tanınmayan şölen yok sayılır
func feast_from_save(d, eased := false) -> Dictionary:
	if not d is Dictionary or not d.get("goods", "") in ["wood", "stone", "wheat"]:
		return {}
	var f = {"goods": d["goods"], "hold": bool(d.get("hold", true)), "fresh": bool(d.get("fresh", false)), "given": int(d.get("given", 0))}
	for k in ["stars", "gold", "beer_left", "goods_left"]:
		f[k] = int(d.get(k, 0))
	f["beer"] = int(d.get("beer", f["beer_left"]))
	f["goods_total"] = int(d.get("goods_total", f["goods_left"]))
	if d.has("lucky"):      # kuleli kayıt
		for k in ["goods_total", "goods_left"]:
			f[k] = roundi(f[k] * TOWER_GOODS * (LUCKY_GOODS if eased else 1.0))
	return f

func load_feast(data: Dictionary):
	var eased = "lucky" in data.get("medals", [])
	feast = feast_from_save(data.get("feast", {}), eased)
	feast_offers = data.get("feast_offers", []).map(func(f): return feast_from_save(f, eased)).filter(func(f): return not f.is_empty())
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
const QUEST_LEAVE = 90.0        # seçilmezse giderler (sn); elçi de bu saatten sonra gelir
const QUEST_GAP = 2             # iki haftada bir gelirler (kullanıcı: hep kapıda olmasın)
const COOK_QTY = [6, 24]        # Damak Tadı'nda porsiyon sınırları
const CARAVAN = [[0.4, 1, "rahat"], [0.8, 2, "sıkı"], [1.1, 3, "zor"]]      # geçen hafta toplananın katı, hatır
const CARAVAN_MIN = 60
const FAVOR_MAX = 3
const PROMISE_ORDERS = 3
const PROMISE_MISSES = 1        # bu kadarı kaçabilir, bir fazlası sözü bozar
const DICE_THROWS = 3
const DICE_CHOICES = [{"value": 8, "reward": 1, "odds": "çok olası"}, {"value": 10, "reward": 2, "odds": "belirsiz"}, {"value": 12, "reward": 3, "odds": "zor"}]
const RIVAL_GROWTH = 1.0       # geçen haftanın katı
const RIVAL_MIN = 20            # geçen hafta bira şölene gittiyse hedef sıfıra inmesin
const TAVERN_TURN = 3.0         # tavernanın üretim ve satış aralığı (sn)
var stories = preload("res://Scripts/Managers/stories.gd").new(self)
var quest: Dictionary = {}          # süren görev; {} = yok
var quest_offers: Array = []        # kapıda bekleyen teklifler
var quest_due := false              # bu hafta misafirler henüz gelmedi
var quest_next: int = 0             # misafirler bu haftadan önce gelmez
var quest_shown: Dictionary = {}    # kişi -> son getirdiği iş
var quest_last: Dictionary = {}     # biten haftanın sonucu, özet için
var quests_done: Dictionary = {}    # id -> tutan sayısı
var favors: int = 0
var quest_penalty_week: int = 0     # karşı han kazandı: bu numaralı haftada müşteri az (CROWD_PENALTY)
var beers_last_week: int = 0

func quests_open() -> bool:
	return goals_done() or week >= QUEST_FIRST_WEEK

func beer_batch() -> int:           # tavernanın bir turda işlediği bira
	return 2 + tavern_level

func rival_target(last: int) -> int:
	return maxi(RIVAL_MIN, ceili(last * RIVAL_GROWTH * seasons.beer_form()))

func beers_this_week() -> int:      # satılan + şölene verilen; Karşı Hancı'nın hedefi de aynı sayımla kurulur
	return stats["beers_sold"] - week_stats["beers_start"] + week_stats["feast_beers"]

# seen: misafirler gelmeden bu hafta satılan; o da sayılır. Bekleyip geç kabul etmek sayılmaz.
func make_quest(id: String, quote: String, target := 0, last := 0, seen := 0, item := "") -> Dictionary:
	var w = GuestLines.task(id)
	if id.begins_with("s_"):
		return {"id": id, "guest": w["guest"], "name": w["name"], "title": w["title"], "quote": quote}.merged(stories.terms(id))
	var q = {"id": id, "guest": w["guest"], "name": w["name"], "title": w["title"], "quote": quote, "target": target, "last": last, "seen": seen}
	if item != "":
		q["item"] = item
	match id:
		"promise": q.merge({"condition": "Hafta sonuna kadar en az %d masaya servis yap, en çok %d masa kızıp kalkabilir." % [PROMISE_ORDERS, PROMISE_MISSES], "reward": 1})
		"rival": q.merge({"condition": "Bu hafta en az %d bira sat, şölene verdiğin de sayılır. (En\u00a0iyi\u00a0haftan:\u00a0%d)" % [target, last], "reward": 2, "penalty": "gelecek hafta müşterinin dörtte biri ona gider"})
		"dice": q.merge({"condition": "8, 10 ya da 12 seç, iki zarı %d kez at. Biri seçtiğin sayı ya da üstü gelsin." % DICE_THROWS, "choices": DICE_CHOICES})
		"cook": q.merge({"condition": "Hafta sonuna kadar en az %d porsiyon %s sun. Menüde asılı kalsın." % [target, RECIPES[item]["name"]], "reward": 1})
		"caravan": q.merge({"condition": "Bu hafta topladığın %s kervana ver, miktarı seç. (Geçen\u00a0hafta:\u00a0%d)" % [{"wood": "odunu", "stone": "taşı"}[item], last],
			"choices": CARAVAN.map(func(c): return {"value": caravan_need(last, c[0]), "reward": c[1], "odds": c[2], "icon": item})})
		"fallow": q.merge({"condition": "%s hafta sonuna kadar çalışmaz. İstersen başka işe verirsin." % {"wood": "Oduncular", "stone": "Taşçılar"}[item], "reward": 2})
	return q

func caravan_need(last: int, share: float) -> int:
	return maxi(roundi(CARAVAN_MIN * share), roundi(last * share / 10.0) * 10)

# Bu hafta verilebilecek işin ayrıntısı; {} = şimdi olmaz
func task_terms(id: String) -> Dictionary:
	match id:
		"cook":
			var food = menu.filter(func(r): return not RECIPES[r].get("drink", false))
			return {} if food.is_empty() else {"item": food.pick_random(), "target": maxi(clampi(ceili(beers_last_week * 0.12), COOK_QTY[0], COOK_QTY[1]), roundi(strength("served", week) * COOK_SHARE))}
		"caravan", "fallow":
			var item = "wood" if resources["wood"] < resources["stone"] else "stone"
			var last = int(made_last.get(item, 0))
			return {} if last < CARAVAN_MIN else {"item": item, "last": last, "seen": week_stats[item]}
	var best = beers_last_week
	for w in form:
		best = maxi(best, w["beers"])
	return {"target": maxi(rival_target(beers_last_week), ceili(strength("beers", week) * RIVAL_SHARE)), "last": best, "seen": beers_this_week()}

func _quest_week(w: int) -> int:       # olay haftasında gelmezler: kapıda iki iş birden olmasın
	return w + int(happenings.is_week(w))

# Üç kişi gelir. İlk gelişte bilinen işlerini, sonra her seferinde bir öncekinden başka bir iş getirirler.
func draw_quests():
	quest_due = false
	quest_next = _quest_week(week + QUEST_GAP)
	quest_offers = []
	var teller = stories.next_teller()
	for by in GuestLines.GUESTS:
		if by == teller:
			var chapter = stories.offer_id(by)
			quest_offers.append(make_quest(chapter, GuestLines.task(chapter)["offer"].pick_random()))
			continue
		var id = by
		if quest_shown.has(by):
			var fresh = ([by] + GuestLines.TASKS.keys()).filter(func(t): return GuestLines.who(t) == by and (t != quest_shown[by] or stories.finished("rival") and t == "caravan") and not task_terms(t).is_empty())
			if not fresh.is_empty():
				id = fresh.pick_random()
		if id == "rival" and stories.finished("rival"):      # karşı han kapandı: yalnız kervan getirir
			if task_terms("caravan").is_empty():
				continue
			id = "caravan"
		quest_shown[by] = id
		var d = task_terms(id)
		quest_offers.append(make_quest(id, GuestLines.task(id)["offer"].pick_random(), d.get("target", 0), d.get("last", 0), d.get("seen", 0), d.get("item", "")))
	quest_changed.emit()

# choice: seçenekli işlerde (Zarın Sözü, Gece Kervanı) seçilen sayı
func accept_quest(i: int, choice := 0) -> bool:
	if not quest.is_empty() or i < 0 or i >= quest_offers.size():
		return false
	var o = quest_offers[i]
	if o["id"].begins_with("s_"):      # hikâye haftalık işin yerini tutmaz, onunla birlikte yürür
		stories.accept(o["id"])
		quest_offers = []
		quest_changed.emit()
		return true
	var reward = o.get("reward", 0)
	if o.has("choices"):
		var picked = o["choices"].filter(func(c): return c["value"] == choice)
		if picked.is_empty():
			return false
		reward = picked[0]["reward"]
	var need = o["target"]
	match o["id"]:
		"promise": need = PROMISE_ORDERS
		"dice": need = 1
		"caravan": need = choice
		"fallow": need = quest_days()
	quest = {"id": o["id"], "reward": reward, "need": need,
		"orders": stats["orders_done"], "failed": week_stats["failed"], "beers": beers_this_week() - o["seen"], "number": choice, "hits": 0, "throws": DICE_THROWS if o["id"] == "dice" else 0}
	if o.has("item"):
		quest["item"] = o["item"]
	if o["id"] == "caravan":
		quest["beers"] = week_stats[o["item"]] - o["seen"]
	quest_offers = []
	quest_changed.emit()
	return true

func quest_days() -> int:           # hafta sonuna kalan gün (haftada yedi)
	return ceili((WEEK_LENGTH - week_time) / (WEEK_LENGTH / 7.0))

func quest_have() -> int:
	match quest["id"]:
		"promise": return stats["orders_done"] - quest["orders"]
		"rival": return beers_this_week() - quest["beers"]
		"caravan": return mini(week_stats[quest["item"]] - quest["beers"], resources[quest["item"]])      # harcanan verilemez
		"fallow": return quest["need"] - quest_days()
	return quest["hits"]

func on_break(job: String) -> bool:      # Mola Haftası: bu iş durur
	return quest.get("id", "") == "fallow" and quest["item"] == job

func quest_misses() -> int:         # söz verildikten sonra kaçan sipariş
	return week_stats["failed"] - quest["failed"] if quest["id"] == "promise" else 0

func quest_broken() -> bool:
	return quest_misses() > PROMISE_MISSES or quest["id"] == "dice" and quest["hits"] == 0 and quest["throws"] == 0

# Zarın Sözü: Rıza'nın masasında bir atış. Döner: iki zar; [] = atılamaz
func can_throw() -> bool:
	return quest.get("id", "") == "dice" and quest["hits"] == 0 and quest["throws"] > 0

func throw_quest() -> Array:
	if not can_throw():
		return []
	var d = [randi_range(1, 6), randi_range(1, 6)]
	quest["throws"] -= 1
	quest["roll"] = d[0] + d[1]      # fişe yazılır, kayda girmesi gerekmez
	quest["hits"] = int(quest["roll"] >= quest["number"])
	quest_changed.emit()
	return d

func resolve_quest():
	quest_due = false
	quest_offers = []
	if not quest.is_empty():
		var id = quest["id"]
		var ok = quest_have() >= quest["need"] and not quest_broken()
		var gain = mini(quest["reward"], FAVOR_MAX - favors) if ok else 0
		quest_last = {"id": id, "title": GuestLines.task(id)["title"], "ok": ok, "reward": gain, "missed": quest_misses() > 0,
			"penalty": "gelecek hafta müşterinin dörtte biri ona gider" if id == "rival" and not ok else ""}
		favors += gain
		if ok and id == "caravan":
			spend({quest["item"]: quest["need"]})
		if ok:
			quests_done[id] = quests_done.get(id, 0) + 1
		elif id == "rival":
			quest_penalty_week = week + 1
		quest = {}
	quest_changed.emit()

func can_reroll() -> bool:
	return (favors > 0 or free_reroll()) and (week_pending or not feast_offers.is_empty())

# Özetteyken avantajları, sonrasında şölen davetlerini değiştirir. Aynısı yeniden gelmez.
func reroll() -> bool:
	if not can_reroll():
		return false
	if free_reroll():
		minstrel_used = true
	else:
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
		var old = feast_offers.map(func(f): return f["goods"])
		while feast_offers.map(func(f): return f["goods"]) == old:
			draw_feast_offers()
	quest_changed.emit()
	return true

# quest_ui.set_state için
func quest_state() -> Dictionary:
	var active = {}
	if not quest.is_empty():
		var id = quest["id"]
		active = {"title": GuestLines.task(id)["title"], "icon": quest.get("item", {"promise": "slip", "rival": "beer", "dice": "token"}.get(id, "")),
			"number": quest["number"], "have": quest_have(), "need": quest["need"]}
		if quest_broken():
			active.merge({"note": "tutmadı" if id == "dice" else "söz bozuldu", "failed": true})
		elif can_throw():
			active.merge({"note": "%d atış kaldı" % quest["throws"], "throw": true})
		elif quest_misses() == PROMISE_MISSES:
			active["note"] = "son hakkın"
		elif id == "fallow":
			active["note"] = "mola"
		if quest.get("roll", 0) > 0:
			active["note"] = "%d geldi%s" % [quest["roll"], ", " + active["note"] if active.has("note") else ""]
	return {"offers": quest_offers, "active": active, "favors": favors, "time_left": WEEK_LENGTH - week_time, "week_length": WEEK_LENGTH, "stay": QUEST_LEAVE - week_time}

func _known_quest(q: Dictionary) -> bool:
	match q.get("id", ""):
		"cook": return RECIPES.has(q.get("item", ""))
		var id when str(id).begins_with("s_"): return not GuestLines.task(id).is_empty()
		"caravan", "fallow": return q.get("item", "") in ["wood", "stone"]
	return GuestLines.GUESTS.has(q.get("id", ""))

# Kayıttaki sayılar ondalık gelir; tanınmayan görev yok sayılır
func load_quests(data: Dictionary):
	quest = {}
	var q = data.get("quest", {})
	if q is Dictionary and _known_quest(q) and (q["id"] != "dice" or q.has("throws")):      # kuleye bakan eski iş cezasız kapanır
		quest = {"id": q["id"]}
		for k in ["reward", "need", "orders", "failed", "beers", "number", "hits", "throws"]:
			quest[k] = int(q.get(k, 0))
		if q.has("item"):
			quest["item"] = q["item"]
	quest_offers = data.get("quest_offers", []).filter(_known_quest).map(func(o):
		var said = str(o.get("quote", ""))
		if o["id"] in ["dice", "s_dice_0", "s_dice_1", "s_dice_2"] and not said in GuestLines.task(o["id"])["offer"]:      # kuleden söz eden eski teklif
			said = GuestLines.task(o["id"])["offer"][0]
		return make_quest(o["id"], said, int(o.get("target", RIVAL_MIN)), int(o.get("last", 0)), int(o.get("seen", 0)), str(o.get("item", ""))))
	quest_next = _quest_week(int(data.get("quest_next", 0)))
	quest_shown = data.get("quest_shown", {}).duplicate()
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

# -- MENÜ, MASALAR, GARSON -- (studio/tasarim/menu_ve_garson.md)
# Müşteri boş masaya oturur, tahtada asılı ve malzemesi olan bir tarif ister, yer, öder, kalkar. Başka satış yok.
# Oyuncu masaya tıklayıp hemen verir ya da garson götürür. Bıkan masa kalkar, itibar düşer. İtibar = ne kadar müşteri gelir.
const RECIPES = {
	"beer": {"name": "Bira", "needs": {"beer": 1}, "price": 18, "drink": true},
	"grill": {"name": "Izgara balık", "needs": {"fish": 2, "wood": 1}, "price": 21},
	"stew": {"name": "Yahni", "needs": {"game": 2, "wheat": 2}, "price": 26},
	"wine": {"name": "Şarap", "needs": {"wine": 1}, "price": 28, "drink": true},
	"bread": {"name": "Ekmek", "needs": {"wheat": 4}, "price": 14},      # yalnız fırıncılarla
}
const PRICE_LEVEL = 0.1               # taverna seviyesi başına fiyat artışı
const MENU_LEVELS = [0, 0, 2, 4]         # tahtadaki k. yer bu taverna seviyesinde açılır
# Masa türü: ödeme katı, bekleme (sn), yemek süresi (sn), kaç kez sipariş verir. bar: tezgâh (table = -1)
const SEATS = {
	"bar": {"pay": 1.0, "wait": 70.0, "eat": 9.0, "rounds": 1},
	"hot": {"pay": 1.35, "wait": 70.0, "eat": 10.0, "rounds": 1},
	"merry": {"pay": 1.15, "wait": 50.0, "eat": 5.0, "rounds": 1},
	"quiet": {"pay": 1.0, "wait": 110.0, "eat": 10.0, "rounds": 2},
}
const ORDER_NAMES = {"beer": "Bira", "wheat": "Buğday", "wood": "Odun", "stone": "Taş", "fish": "Balık", "game": "Av eti", "grape": "Üzüm", "wine": "Şarap"}
const ORDER_TIME = 100.0               # eski kayıttaki siparişin süresi
const ORDER_QTY = [2, 4]
const CROWD = [34.0, 0.45]             # haftada gelen masa: taban, itibar başına
const CROWD_EVENING = 1.6             # akşam gelişinin gündüze oranı
const CROWD_PENALTY = 0.75            # karşı han kazandıysa
const REP_TABLES = 5                  # bu kadar memnun masa = +1 itibar
const SERVE_TIME = 6.0                # garson bir masaya bu sürede götürür
const BEER_STOCK = [16, 6]            # taverna bu kadar bira biriktirir: taban, seviye başına
var reputation: int = 0
var menu: Array = ["beer"]
var orders: Array = []                # {item, qty, reward, left, total, table, kind, round}; garson taşıyorsa "serve": kalan sn
var eating: Array = []                # {table, kind, round, left}: yiyen masalar
var happy: int = 0                    # son itibar puanından beri memnun masa
var waiters: int = 0                  # main.gd yazar
var order_cooldown: float = 4.0

signal menu_changed

func dish_name(item: String) -> String:       # eski kayıttaki ham mal siparişleri de geçer
	return RECIPES[item]["name"] if RECIPES.has(item) else ORDER_NAMES.get(item, item)

func dish_lower(item: String) -> String:      # cümle içinde; to_lower() Türkçe I'yı bilmez
	return dish_name(item).replace("I", "ı").replace("İ", "i").to_lower()

# -- TÜCCAR -- haftada bir uğrar, fazla ham malı alır
const TRADER = {"wood": 1, "wheat": 1, "stone": 2}
const TRADER_LIMIT = 100                # her maldan, haftada en az
const TRADER_SHARE = 0.3                # son üç haftanın en iyisinin bu kadarı
const TRADER_WEEK = 2                   # ilk geldiği hafta
const TRADER_TIME = [40.0, 85.0]        # hafta içinde kapıda durduğu saniyeler
var traded := {}                        # mal -> bu hafta satılan

func trader_here() -> bool:
	return week >= TRADER_WEEK and not week_pending and (week_time >= TRADER_TIME[0] and week_time < TRADER_TIME[1] or inns.second_visit())

func trader_prices() -> Dictionary:
	return inns.prices(TRADER)

# Limanda sınır sabit: o hanın amacı tüccara satış
func trader_limit(id: String) -> int:
	var best := 0.0
	if inns.now != "liman":
		for w in form: best = maxf(best, w.get(id, 0))
	return maxi(TRADER_LIMIT, roundi(best * TRADER_SHARE / 10.0) * 10)

func trader_left(id: String) -> int:
	return trader_limit(id) * (2 if inns.second_visit() else 1) - int(traded.get(id, 0))

func trader_room(id: String) -> int:    # siparişe ayrılan satılmaz
	return clampi(resources[id] - reserved(id), 0, trader_left(id))

func trader_sell(id: String, n: int) -> int:
	n = mini(n, trader_room(id)) if trader_here() and trader_prices().has(id) else 0
	if n > 0:
		traded[id] = int(traded.get(id, 0)) + n
		spend({id: n})
		add_resource("gold", n * trader_prices()[id])
		inns.sale(n * trader_prices()[id])
	return n * trader_prices().get(id, 0)

func order_needs(o: Dictionary) -> Dictionary:
	if not RECIPES.has(o["item"]):
		return {o["item"]: o["qty"]}
	var out = {}
	for k in RECIPES[o["item"]]["needs"]:
		out[k] = RECIPES[o["item"]]["needs"][k] * o["qty"]
	return out

func menu_slots() -> int:
	return MENU_LEVELS.filter(func(l): return tavern_level >= l).size() + int("bakers" in districts)

func knows(id: String) -> bool:
	return RECIPES.has(id) and (id != "bread" or "bakers" in districts)

func can_hang(id: String) -> bool:
	return knows(id) and (id in menu or menu.size() < menu_slots())

# Tahtaya asar ya da indirir; son tarif inmez
func toggle_menu(id: String) -> bool:
	if id in menu:
		if menu.size() <= 1:
			return false
		menu.erase(id)
	elif can_hang(id):
		menu.append(id)
	else:
		return false
	menu_changed.emit()
	return true

# İlk balık ya da av eti gelince boş yer varsa tarif kendiliğinden asılır
func hang_first(type: String):
	for id in RECIPES:
		if RECIPES[id]["needs"].has(type) and type in ["fish", "game", "wine"] and not id in menu and menu.size() < menu_slots():
			toggle_menu(id)
			dish_learned.emit(id)

signal dish_learned(id)

# Açık siparişlere ve saklanan şölen birasına ayrılan mal
func reserved(res: String) -> int:
	var n = 0
	for o in orders:
		n += order_needs(o).get(res, 0)
	if res == "beer" and feast.get("hold", false):
		n += feast["beer_left"]
	if res == "beer":
		n += founding_held() + army.held()
	if market_hold and not market:      # pazarın malı biriksin
		n += MARKET_COST.get(res, 0)
	return n

# Şölene bira ayrılıyor ve daha yetmiyor: buğday ekmeğe değil biraya gider
func saving_beer() -> bool:
	return (feast.get("hold", false) and feast["beer_left"] > 0 or founding_held() + army.held() > 0) and resources["beer"] < reserved("beer")

func portions(id: String) -> int:             # ayrılmamış malzemeyle kaç porsiyon çıkar
	if id == "bread" and saving_beer():
		return 0
	var n = 1000000
	for k in RECIPES[id]["needs"]:
		n = mini(n, maxi(0, resources[k] - reserved(k)) / RECIPES[id]["needs"][k])
	return n

# Tavernanın birikmesine izin verdiği bira; dolunca buğday kalır (yahni, tüccar)
func beer_goal() -> int:
	return (BEER_STOCK[0] + BEER_STOCK[1] * tavern_level + interior.beer_kept() if "beer" in menu else 0) + reserved("beer") \
			+ (0 if feast.get("hold", true) else feast["beer_left"])

func can_brew(wheat: int) -> bool:
	return resources["wheat"] - reserved("wheat") - (BREAD_WHEAT if "bread" in menu and not saving_beer() else 0) >= wheat and resources["beer"] < beer_goal()

func dish_price(id: String) -> float:         # avantaj, bahşiş ve masa türünden önce
	return RECIPES[id]["price"] * (1.0 + PRICE_LEVEL * tavern_level) * seasons.mult(id)

func tip_mult() -> float:
	return 1.0 + interior.comfort() / 100.0

# Boş yerler: tezgâh ve siparişi olmayan, yemeyen masalar. Bir köy yolu kestiyse bir yer hep boş kalır.
func free_seats() -> Array:
	var all = [{"no": -1, "kind": "bar"}] + interior.order_tables()
	var shut = int(army.road_cut()) + int(stories.keeps_table()) + int(army.keeps_table()) + int(happenings.keeps_table()) + int(inns.keeps_table())      # Nazmi'ye ve ziyafet heyetine ayrılan masa da
	if shut > 0 and orders.size() + eating.size() >= maxi(1, all.size() - shut):
		return []
	return all.filter(func(t): return not (orders + eating).any(func(o): return o.get("table", -1) == t["no"]))

func crowd() -> float:
	return (CROWD[0] + CROWD[1] * reputation + TOWN_CROWD[stage]) * (CROWD_PENALTY if quest_penalty_week == week else 1.0) * seasons.mult("crowd")

func crowd_gap() -> float:                    # iki müşteri arası, sn
	var day = 1.0 / (EVENING + CROWD_EVENING * (1.0 - EVENING))
	return WEEK_LENGTH / (crowd() * day * (CROWD_EVENING * happenings.evening() if is_evening() else 1.0))

# -- ŞARAP -- üzüm kilerdeki fıçı istifinde bekler. Her istif bir parti alır; süre dolunca şarap olur.
const WINE_GRAPES = 3                   # bir şaraba giden üzüm
const WINE_TIME = 60.0                  # bir partinin beklemesi (sn)
const CASK = 10                         # bir partide en çok şarap
var casks: Array = []                   # {qty, left}

func tick_wine(delta: float):
	for i in range(casks.size() - 1, -1, -1):
		casks[i]["left"] -= delta
		if casks[i]["left"] <= 0.0:
			var n = casks[i]["qty"]
			casks.remove_at(i)
			add_resource("wine", n)
	while casks.size() < interior.stacks():
		var n = mini(CASK, resources["grape"] / WINE_GRAPES)
		if n < ORDER_QTY[0]:            # bir masaya yetmeyen parti kurulmaz
			break
		casks.append({"qty": n, "left": WINE_TIME})
		add_resource("grape", -n * WINE_GRAPES)

func next_wine() -> float:              # sıradaki partiye kalan sn; -1 = fıçılar boş
	return -1.0 if casks.is_empty() else float(casks.map(func(c): return c["left"]).min())

# Masanın isteyeceği yemek: tahtadakilerden en az 2 porsiyonu çıkan. Sıcak yemek, şen içki, kuytu şarap seçer; yoksa ne varsa.
func pick_dish(kind: String) -> String:
	var can = menu.filter(func(id): return portions(id) >= ORDER_QTY[0])
	if market and featured in can and randf() < MARKET_PULL:
		return featured
	var like = can
	if kind in ["hot", "merry"]:
		like = can.filter(func(id): return RECIPES[id].get("drink", false) == (kind == "merry"))
	elif kind == "quiet":
		like = can.filter(func(id): return id == "wine")
	var from = can if like.is_empty() else like
	return "" if from.is_empty() else from[randi() % from.size()]

# {} = mutfakta verecek bir şey yok
func new_order(seat: Dictionary, round := 1) -> Dictionary:
	var kind: String = seat["kind"]
	if kind == "both":
		kind = ["hot", "merry"][randi() % 2]
	var item = pick_dish(kind)
	if item == "":
		return {}
	var s = SEATS[kind]
	var qty = mini(randi_range(ORDER_QTY[0], ORDER_QTY[1]), portions(item))
	var old = mini(qty, aged) if item == "beer" else 0      # fıçıda dinlenmiş bira önce gider
	aged -= old
	var reward = roundi((qty + old * (AGED_PRICE - 1.0)) * dish_price(item) * s["pay"] * tip_mult() * perk_mult("price") * perk_mult("order_reward") * (EVENING_PRICE if is_evening() else 1.0) * interior.seat_pay(seat["no"]))
	var time = s["wait"] * perk_mult("order_time") * (1.25 if "loyal" in medals else 1.0) * seasons.mult("wait")
	var o = {"item": item, "qty": qty, "reward": reward, "left": time, "total": time, "table": seat["no"], "kind": kind, "round": round, "aged": old}
	if round == 1 and seat["no"] >= 0 and stories.vip_comes():
		stories.vip_week = week
		o["reward"] = roundi(reward * stories.VIP_PAY)
		o["vip"] = true
	return o

func add_order(o: Dictionary):
	orders.append(o)
	order_event.emit("new", o)

func tick_orders(delta: float):
	var changed = false
	for o in orders:
		if not o.has("serve"):         # yolda olan yemeği bekler
			o["left"] -= delta
	for i in range(orders.size() - 1, -1, -1):
		if orders[i]["left"] <= 0.0:
			var o = orders[i]
			orders.remove_at(i)
			o["rep_lost"] = mini(reputation, 1)
			reputation -= o["rep_lost"]
			aged += o.get("aged", 0)
			week_stats["failed"] += 1
			changed = true
			order_event.emit("failed", o)
	changed = tick_waiters(delta) or changed
	for i in range(eating.size() - 1, -1, -1):
		eating[i]["left"] -= delta
		if eating[i]["left"] <= 0.0:
			var e = eating[i]
			eating.remove_at(i)
			var o = new_order({"no": e["table"], "kind": e["kind"]}, e["round"] + 1) if e["round"] < SEATS[e["kind"]]["rounds"] else {}
			if not o.is_empty():
				add_order(o)
			changed = true
	order_cooldown = maxf(0.0, order_cooldown - delta)
	if order_cooldown <= 0.0:
		var free = free_seats()
		if not free.is_empty():
			var o = new_order(free[randi() % free.size()])
			if o.is_empty():
				order_cooldown = 1.0   # mutfak boş: mal gelince sorar
			else:
				add_order(o)
				order_cooldown = crowd_gap() * randf_range(0.7, 1.3)
				changed = true
	if changed:
		orders_changed.emit()

# Boş garson, malzemesi hazır siparişlerden en az vakti kalanı alır
func tick_waiters(delta: float) -> bool:
	var busy = 0
	var changed = false
	for o in orders.duplicate():
		if o.has("serve"):
			o["serve"] -= delta
			if o["serve"] > 0.0:
				busy += 1
			elif not fulfill_order(orders.find(o)):
				o.erase("serve")
				changed = true
	while busy < waiters:
		var next = null
		for i in orders.size():
			if not orders[i].has("serve") and can_fulfill(i) and (next == null or orders[i]["left"] < next["left"]):
				next = orders[i]
		if next == null:
			break
		next["serve"] = SERVE_TIME
		order_event.emit("serve", next)
		busy += 1
		changed = true
	return changed

func can_fulfill(i: int) -> bool:
	return i >= 0 and i < orders.size() and can_afford(order_needs(orders[i]))

func fulfill_order(i: int) -> bool:
	if not can_fulfill(i):
		return false
	var o = orders[i]
	orders.remove_at(i)
	spend(order_needs(o))
	add_resource("gold", o["reward"])
	if o["item"] == "beer":
		stats["beers_sold"] += o["qty"]
	stats["served"] += o["qty"]
	stories.on_dish(o["item"], o["qty"])
	if quest.get("id", "") == "cook" and quest["item"] == o["item"]:
		quest["hits"] += o["qty"]
		quest_changed.emit()
	stats["orders_done"] += 1
	happy += 1
	if happy >= REP_TABLES:
		happy = 0
		reputation += 1
	if o.has("kind"):
		eating.append({"table": o["table"], "kind": o["kind"], "round": o.get("round", 1), "left": SEATS[o["kind"]]["eat"]})
	order_event.emit("done", o)
	orders_changed.emit()
	check_goals()
	return true

var goal_index: int = 0
var stats = {"beers_sold": 0, "served": 0, "unlocked": 0, "play_time": 0.0, "orders_done": 0, "real_time": 0.0, "marks": {}}
# play_time ilk hedeflerin süresidir ve orada durur; real_time başında geçen bütün süre (main.gd).
# marks: dönüm -> [hafta, real_time]. Süreyi ölçer; "yillanmis" ve "konaklar" biten hedefi de tutar (path_progress).
func mark(id: String):
	if not stats["marks"].has(id):
		stats["marks"][id] = [week, roundi(stats["real_time"])]

var workers_total: int = 0

# İşçi bedeli toplam işçi sayısıyla artar; ilk WORKER_FLAT işçiye dek sabit ("5 işçi çalıştır" hedefi zorlaşmasın)
const WORKER_COST = 50
const WORKER_FLAT = 5
const WORKER_GROWTH = 1.07

func worker_cost(homes := houses) -> int:
	return roundi(WORKER_COST * pow(WORKER_GROWTH, maxi(0, workers_total - WORKER_FLAT - mini(homes, HOUSE_HELP))) / 5.0) * 5

# -- KÖY -- (studio/seviye/sehir.md) yol + üç ev + kuruluş şöleni = köy. Yerleri Scripts/Managers/village.gd bilir.
const ROAD_COST = {"stone": 20}
const ROAD_NEED = 3                     # tavernaya bağlı en az bu kadar yol hücresi, biri işliğe değer
const HOUSE_COST = {"wood": 150, "stone": 60}
const HOUSE_FLAT = 3                    # ilk evler aynı fiyat
const HOUSE_GROWTH = 1.12
const HOUSE_FOLK = 3                    # bir evdeki kişi
const HOUSE_HELP = 10                   # işçi bedelini en çok bu kadar ev düşürür
const HOUSE_LIMIT = [3, 10, 14, 18]         # aşamaya göre
const FOUND_BEER = [60, 150, 300]            # sıradaki aşamanın şöleni
const FOUND_HOUSES = [3, 7, 14]             # ve istediği ev
const FOUND_DISTRICTS = 2               # şehrin istediği mahalle
const STAGE_NAMES = ["", "Köy", "Kasaba", "Şehir"]
var road_length: int = 0                # tavernaya bağlı yol hücresi (village.gd yazar)
var stage: int = 0                      # 0 = han, 1 = köy, 2 = kasaba, 3 = şehir
var houses: int = 0                     # village.gd yazar
var road_ready := false                 # village.gd yazar
var founding: int = 0                   # şölene verilen bira
var founding_hold := false              # çıkan bira masaya gitmesin, şölene kalsın
signal village_changed
signal founded

func village_open() -> bool:
	return stage > 0 or quests_open()

func population() -> int:
	return houses * HOUSE_FOLK

func house_limit() -> int:
	return HOUSE_LIMIT[stage]

func house_cost() -> Dictionary:
	var k = pow(HOUSE_GROWTH, maxi(0, houses - HOUSE_FLAT + 1))
	k *= seasons.mult("build")
	return carved({"wood": roundi(HOUSE_COST["wood"] * k), "stone": roundi(HOUSE_COST["stone"] * k)})

func road_cost() -> Dictionary:
	return {"stone": roundi(ROAD_COST["stone"] * seasons.mult("build"))}

func found_beer() -> int:
	return FOUND_BEER[mini(stage, FOUND_BEER.size() - 1)]

func founding_room() -> int:           # şimdi verilebilecek bira
	return resources["beer"] - reserved("beer") + founding_held()

func can_found() -> bool:
	if stage >= FOUND_BEER.size() or houses < FOUND_HOUSES[stage]:
		return false
	return [road_ready, market, districts.size() >= FOUND_DISTRICTS][stage]

# Kuruluş şöleni için masalardan saklanan bira
func founding_held() -> int:
	return found_beer() - founding if founding_hold and can_found() else 0

# Eldeki birayı şölene verir; masaların beklediği bira kalır
func give_founding() -> int:
	if not can_found():
		return 0
	var n = clampi(founding_room(), 0, found_beer() - founding)
	if n > 0:
		founding += n
		add_resource("beer", -n)
		week_stats["feast_beers"] += n
		if founding >= found_beer():
			stage += 1
			founding = 0
			founding_hold = false
			mark("asama_%d" % stage)
			draw_districts()
			founded.emit()
		village_changed.emit()
	return n

# -- KASABA VE ŞEHİR -- pazar bir yemeği öne çıkarır; beş mahalleden ikisi, şehirde üçü kurulur, haftada en çok biri, dönüşü yok (sehir.md).
const MARKET_COST = {"beer": 20, "wheat": 60, "wood": 120, "stone": 80}
const MARKET_PULL = 0.4                 # masaların bu kadarı öne çıkan yemeği ister
const BREAD_WHEAT = 10                  # ekmek asılıyken bira bu kadar buğdaya dokunmaz
const TOWN_CROWD = [0.0, 0.0, 5.0, 10.0]      # aşamaya göre haftada gelen fazladan masa
const DISTRICTS = {
	"bakers": {"name": "Fırıncılar", "text": "Menüye ekmek eklenir ve menüde bir yer daha açılır."},
	"coopers": {"name": "Fıçıcılar", "text": "Her hafta 30 bira ayırabilirsin. Ayırdığın bira gelecek hafta %60 pahalıya satılır."},
	"carpenters": {"name": "Marangozlar", "text": "Ev, işlik ve taverna için ödediğin altın ve odun %25 azalır."},
	"dicers": {"name": "Zarcılar", "text": "Zar masasında haftanın eli iki kat mal getirir."},
	"minstrels": {"name": "Çalgıcılar", "text": "Hafta sonunda çıkan avantaj ya da şölen kartlarını bir kez bedava değiştirirsin."},
}
const DISTRICT_COST = [{"gold": 2500, "wood": 400, "stone": 200}, {"gold": 3750, "wood": 600, "stone": 300}, {"gold": 5000, "wood": 800, "stone": 400}]
const GATE_COST = {"wood": 200, "stone": 300}
const DISTRICT_MAX = [0, 0, 2, 3]          # aşamaya göre
const CARVED = 0.75                     # marangozların altın ve odun bedeli
const AGED_BEER = 30
const AGED_PRICE = 1.6
var market := false                     # village.gd yazar
var market_hold := false                # pazar için buğday ve bira ayrılıyor
var gate := false                       # şehir kapısı duruyor; village.gd yazar
var featured := ""                      # pazarın öne çıkardığı yemek
var districts: Array = []               # kurulan mahalleler, sırayla
var district_offer: Array = []          # kalanlardan önerilen ikisi; kapat-aç yenisini çektirmez
var district_week: int = 0              # son mahallenin kurulduğu hafta
var aged_next: int = 0                  # fıçıda bekleyen bira
var aged: int = 0                       # bu hafta pahalı satılacak bira
var minstrel_used := false              # bu hafta sonunun bedava çekmesi
signal aged_ready(n: int)

func gate_cost() -> Dictionary:
	return army.masons(GATE_COST)

func carved(cost: Dictionary) -> Dictionary:
	if not "carpenters" in districts:
		return cost
	var out = cost.duplicate()
	for k in ["gold", "wood"]:
		if out.has(k):
			out[k] = roundi(out[k] * CARVED)
	return out

func draw_districts():
	district_offer = []
	if districts.size() < DISTRICT_MAX[stage]:
		var left = DISTRICTS.keys().filter(func(id): return not id in districts)
		left.shuffle()
		district_offer = left.slice(0, 2)

func district_cost() -> Dictionary:
	return carved(DISTRICT_COST[mini(districts.size(), DISTRICT_COST.size() - 1)])

# Bu mahalle neden şimdi kurulamaz; "" = kurulur. Bedel ve yer ayrıca sorulur.
func why_district(id: String) -> String:
	if not id in district_offer:
		return "Bu mahalle şimdi kurulamaz."
	return "Haftada bir mahalle kurulur. Gelecek haftayı bekle." if week <= district_week else ""

func build_district(id: String):
	districts.append(id)
	district_week = week
	draw_districts()
	if id == "bakers" and can_hang("bread") and not "bread" in menu:
		toggle_menu("bread")

func next_featured():
	var at = menu.find(featured)
	featured = menu[(at + 1) % menu.size()]
	village_changed.emit()

func can_age() -> bool:
	return "coopers" in districts and aged_next == 0 and resources["beer"] - reserved("beer") >= AGED_BEER

func age_beer() -> bool:
	if not can_age():
		return false
	add_resource("beer", -AGED_BEER)
	aged_next = AGED_BEER
	village_changed.emit()
	return true

func free_reroll() -> bool:
	return "minstrels" in districts and not minstrel_used

# -- ARAZİ AÇMA -- kaynağı altınla kaldırır, hex boş araziye döner. Her seferinde pahalanır; geri alınmaz.
const CLEAR_COST = [250, 50]        # taban, kaldırılan başına
const CLEAR_KEEP = {"wood": 2, "wheat": 2, "stone": 2}      # oyun tıkanmasın; öbür türlerden en az 1 kalır

func clear_cost(done: int) -> Dictionary:
	return {"gold": CLEAR_COST[0] + CLEAR_COST[1] * done}

# -- BÜYÜK YAPILAR -- (studio/tasarim/buyuk_isler.md B) kasabadan sonra. Üç aşama, aynı anda bir iş, her aşama bir hafta.
# Yapım sürerken WORK_CREW işçi şantiyededir, mal toplamaz (main.assign_builders).
const WORKS = {
	"aqueduct": {"name": "Su Kemeri", "text": "Bitince buğday ve üzüm kışın azalmaz.",
		"cost": [{"gold": 5000, "stone": 600}, {"gold": 8000, "stone": 1000}, {"gold": 12000, "stone": 1400}]},
}
const WORK_CREW = 10
const WORK_TIME = WEEK_LENGTH
var works := {}                     # id -> biten aşama
var work := {}                      # süren iş: {id, left (sn)}; {} = yok
signal work_done(id: String, step: int)

func work_built(id: String) -> bool:
	return works.get(id, 0) >= WORKS[id]["cost"].size()

func work_cost(id: String) -> Dictionary:
	return WORKS[id]["cost"][mini(works.get(id, 0), WORKS[id]["cost"].size() - 1)]

# Sıradaki aşama neden başlamaz; "" = başlar. Bedel ayrıca sorulur.
func why_work(id: String) -> String:
	if stage < 2:
		return "Önce hanın kasaba olsun."
	if work_built(id):
		return "Bu yapı bitti."
	if not work.is_empty():
		return "Ustalar meşgul. Önce süren aşama bitsin."
	if inns.debt > 0:
		return "Önce borcu kapat."
	if workers_total - waiters < WORK_CREW:
		return "Şantiyeye %d işçi gerek, garson sayılmaz." % WORK_CREW
	return ""

func start_work(id: String) -> bool:      # bedeli çağıran öder
	if why_work(id) != "":
		return false
	works[id] = works.get(id, 0)
	work = {"id": id, "left": WORK_TIME}
	village_changed.emit()
	return true

func tick_work(delta: float):
	if work.is_empty():
		return
	work["left"] -= delta
	if work["left"] <= 0.0:
		var id: String = work["id"]
		works[id] += 1
		work = {}
		village_changed.emit()
		work_done.emit(id, works[id])

func load_works(d: Dictionary):
	works = {}
	for id in d.get("works", {}):
		if WORKS.has(id):
			works[id] = clampi(int(d["works"][id]), 0, WORKS[id]["cost"].size())
	var w: Dictionary = d.get("work", {})
	work = {"id": w["id"], "left": float(w["left"])} if works.has(w.get("id", "")) and not work_built(w["id"]) else {}

func town_state() -> Dictionary:
	return {"market_hold": market_hold, "founding_hold": founding_hold, "featured": featured, "districts": districts, "offer": district_offer, "week": district_week,
		"aged_next": aged_next, "aged": aged, "minstrel_used": minstrel_used, "works": works, "work": work}

func load_town(d: Dictionary):
	load_works(d)
	market = false
	gate = false
	founding_hold = bool(d.get("founding_hold", false))
	market_hold = bool(d.get("market_hold", false))
	featured = str(d.get("featured", ""))
	districts = d.get("districts", []).filter(func(id): return DISTRICTS.has(id))
	district_offer = d.get("offer", []).filter(func(id): return DISTRICTS.has(id))
	district_week = int(d.get("week", 0))
	aged_next = int(d.get("aged_next", 0))
	aged = int(d.get("aged", 0))
	minstrel_used = bool(d.get("minstrel_used", false))

func goal_progress(id: String) -> int:
	match id:
		"workers": return workers_total
		"blacksmith": return building_count["blacksmith"]
		"mills": return int(building_count["windmill"] >= 2) + int(building_count["lumbermill"] >= 2)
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
	if goals_done():
		inns.open_all()
		if changed: mark("hedefler")
	if changed:
		goal_changed.emit()

func goals_done() -> bool:
	return goal_index >= GOALS.size()

# -- BÜYÜME HEDEFLERİ -- sekiz hedeften sonra köyden sofraya giden yol. İlerleme oyunun durumundan okunur, kayda yazılmaz:
# eski kayıt da kaldığı yerden görür. Biten hedef, sırası gelmemiş olsa da biter. opens: paneldeki düğmenin açtığı pano.
const PATH = [
	{"id": "road", "part": "Köy", "text": "Yolu bir işliğe bağla", "target": ROAD_NEED, "opens": "village",
		"how": "Tavernadan 3 yol döşe. Ucu demirci, değirmen ya da keresteye değsin."},
	{"id": "house3", "part": "Köy", "text": "3 ev kur", "target": 3, "opens": "village",
		"how": "Evi bir yolun ya da evin yanına kur. Her ev yeni işçiyi ucuzlatır."},
	{"id": "found1", "part": "Köy", "text": "Köyün kuruluş şölenini ver", "target": 60, "opens": "village",
		"how": "“Aç”a bas, 60 bira ver. Bira tamamlanınca burası köy olur."},
	{"id": "market", "part": "Kasaba", "text": "Pazar kur", "target": 1, "opens": "village",
		"how": "Kasaba için 1. şart. Tavernanın ya da bir yolun yanına kur."},
	{"id": "house7", "part": "Kasaba", "text": "7 ev kur", "target": 7, "opens": "village",
		"how": "Kasaba için 2. şart. Yer yoksa yolu uzat ya da “Araziyi aç”ı kullan."},
	{"id": "found2", "part": "Kasaba", "text": "Kasabanın kuruluş şölenini ver", "target": 150, "opens": "village",
		"how": "Kasaba için son şart. “Aç”a bas, azar azar 150 bira ver."},
	{"id": "envoy", "part": "Şehir", "text": "Elçiyle anlaş", "target": 1, "opens": "army",
		"how": "Elçi bir hafta bekler. Ticaret, ziyafet ya da savaş: başarırsan dostluk ilerler."},
	{"id": "district", "part": "Şehir", "text": "2 mahalle kur", "target": 2, "opens": "village",
		"how": "Şehir için 1. şart. Mahalleyi iki eve birden bitişik boş yere kur."},
	{"id": "house14", "part": "Şehir", "text": "14 ev kur", "target": 14, "opens": "village",
		"how": "Şehir için 2. şart. Yer yoksa yolu uzat ya da “Araziyi aç”ı kullan."},
	{"id": "found3", "part": "Şehir", "text": "Şehrin kuruluş şölenini ver", "target": 300, "opens": "village",
		"how": "Şehir için son şart. “Aç”a bas, azar azar 300 bira ver."},
	{"id": "gate", "part": "Sofra", "text": "Şehir kapısını kur", "target": 1, "opens": "village",
		"how": "Kapıyı, tavernadan 4 adım uzaktaki bağlı yolun üstüne kur."},
	{"id": "walls", "part": "Sofra", "text": "3 sur kolu kur", "target": 3, "opens": "walls",
		"how": "Biriken taşın yeri burası. Üç kol tamamsa kimse yolunu kesemez."},
	{"id": "friends", "part": "Sofra", "text": "3 köyle dost ol", "target": 3, "opens": "army",
		"how": "Elçilerle anlaş. Üçü de dost olunca Dört Köy Sofrası kurulur."},
	# floor: düğmenin götürdüğü kat; shelf: raf açılsın mı
	{"id": "guest3", "part": "Katlar", "text": "Misafir odasını tamamla", "target": 3, "opens": "inside", "floor": 0, "shelf": true,
		"how": "Odanın üç yerini de aç. Üst katın merdiveni buraya kurulur."},
	{"id": "loft", "part": "Katlar", "text": "Üst kat çık", "target": 1, "opens": "inside", "floor": 0, "shelf": true,
		"how": "Ustalar bir haftada bitirir. Her oda sabahları para bırakır."},
	{"id": "cellar3", "part": "Katlar", "text": "Kileri tamamla", "target": 3, "opens": "inside", "floor": 0, "shelf": true,
		"how": "Kilerin üç yerini de aç. Mahzenin kapağı buradadır."},
	{"id": "deep", "part": "Katlar", "text": "Mahzen kazdır", "target": 1, "opens": "inside", "floor": 0, "shelf": true,
		"how": "Aşağıda büyük fıçılar durur, şarap onlarda yıllanır."},
	{"id": "aged", "part": "Katlar", "text": "3 haftalık şarap aç", "target": 3, "opens": "inside", "floor": -1, "shelf": false,
		"how": "Mahzen fıçısını üzümle doldur, üç hafta bekle, sonra sat ya da sofraya aç."},
	{"id": "loft5", "part": "Katlar", "text": "Üst katı büyüt", "target": 5, "opens": "inside", "floor": 1, "shelf": true,
		"how": "Beş yerin hepsini aç. Çatıya ancak o zaman çıkılır."},
	{"id": "attic", "part": "Katlar", "text": "Çatı katı çık", "target": 1, "opens": "inside", "floor": 1, "shelf": true,
		"how": "Sessiz kattır: ranza sığmaz, konak misafiri rahat uyur."},
	{"id": "nobles", "part": "Katlar", "text": "4 konak misafiri ağırla", "target": 4, "opens": "inside", "floor": 2, "shelf": true,
		"how": "Üst kata ve çatıya ikişer konak odası kur. Sabah olunca sayılır."},
]

func path_progress(id: String) -> int:
	match id:
		"road": return ROAD_NEED if stage > 0 else mini(road_length, ROAD_NEED)
		"house3": return 3 if stage > 0 else houses
		"house7": return 7 if stage > 1 else houses
		"house14": return 14 if stage > 2 else houses
		"found1": return FOUND_BEER[0] if stage > 0 else founding
		"found2": return FOUND_BEER[1] if stage > 1 else (founding if stage == 1 else 0)
		"found3": return FOUND_BEER[2] if stage > 2 else (founding if stage == 2 else 0)
		"market": return int(market or stage > 1)
		"district": return districts.size()
		"envoy": return int(army.bonds.values().any(func(b): return b["steps"] > 0))
		"gate": return int(gate)
		"walls": return army.walls.size()
		"guest3": return interior.GUEST.filter(func(c): return c in interior.rooms).size()
		"cellar3": return interior.CELLAR.filter(func(c): return c in interior.rooms).size()
		"loft", "deep", "attic":
			var n: int = {"loft": 1, "deep": -1, "attic": 2}[id]
			return int(interior.built[n] > 0 and interior.floor_ready(n))
		"loft5": return interior.annex[1].size()
		"aged": return 3 if stats["marks"].has("yillanmis") else mini(2, interior.oldest_vat())      # üçüncüsü açılınca tamam
		"nobles": return 4 if stats["marks"].has("konaklar") else mini(3, interior.nobles(1) + interior.nobles(2))      # dördüncüsü sabah
		"friends": return army.VILLAGES.keys().filter(func(v): return army.friend(v)).size()
	return 0

func path_met(p: Dictionary) -> bool:
	if p["id"] == "road":          # uzunluk yetmez, yol bir işliğe de değmeli
		return stage > 0 or road_ready
	return path_progress(p["id"]) >= p["target"]

# Sıradaki büyüme hedefi, {} = hepsi tamam. Elçi hedefi yalnız elçi tavernadayken ya da iş sürerken gösterilir.
func path_next() -> Dictionary:
	for p in PATH:
		if not path_met(p) and (p["id"] != "envoy" or army.envoy or army.deal != ""):
			return p
	return {}

# Bütün hedefler bitti, kutlaması henüz görülmedi (week_ui.gd show_house)
func house_due() -> bool:
	return goals_done() and not stats["marks"].has("han_tamam") and PATH.all(path_met)

# -- KAYIT --
var SAVE_PATH: String:            # her hanın kendi dosyası
	get: return inns.path()
var TMP_PATH: String:
	get: return SAVE_PATH + ".tmp"
var save_was_corrupt := false      # açılışta bozuk kayıt bulundu (.bak olarak saklandı)
# Görülen ipuçları: id -> true. "*" = hepsi (ipuçlarından önceki kayıtlar)
var tips_seen := {}

func save_game(extra: Dictionary):
	if save_locked:
		return
	var data = {
		"resources": resources, "tool_level": tool_level, "tavern_level": interior.save_level(), "interior": interior.to_save(),
		"goal_index": goal_index, "stats": stats,
		"rules": RULES,
		"reputation": reputation, "orders": orders, "eating": eating, "happy": happy, "menu": menu, "traded": traded, "casks": casks, "stage": stage, "founding": founding, "town": town_state(), "army": army.to_save(), "stories": stories.to_save(), "happening": happenings.to_save(), "inn": inns.to_save(),
		"week": week, "week_time": week_time, "perk": perk, "week_stats": week_stats, "made_last": made_last, "form": form,
		"tips_seen": tips_seen, "order_cooldown": order_cooldown, "perk_offer": perk_offer,
		"feast": feast, "feast_offers": feast_offers, "feast_stars": feast_stars, "feasts_done": feasts_done,
		"feasts_failed": feasts_failed, "medals": medals, "medal_offer": medal_offer, "feast_last": feast_last, "legend_shown": legend_shown,
		"quest": quest, "quest_offers": quest_offers, "quest_due": quest_due, "quest_next": quest_next, "quest_shown": quest_shown, "quest_last": quest_last, "quests_done": quests_done,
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
var OLD_PATH: String:
	get: return SAVE_PATH + ".v05"

func keep_old_save(data: Dictionary):
	if not data.has("interior") and FileAccess.file_exists(SAVE_PATH) and not FileAccess.file_exists(OLD_PATH):
		DirAccess.copy_absolute(SAVE_PATH, OLD_PATH)

# Kayit varsa durumu yukler ve tum veriyi dondurur (yoksa bos sozluk)
func load_game() -> Dictionary:
	save_locked = false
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
	tokens_back = 0
	if int(data.get("rules", 0)) < RULES:
		if goal_index > 3:      # dördüncü hedef jetondu
			goal_index -= 1
		var n = int(data.get("tokens_bought", 0))
		tokens_back = 60 * n + 18 * n * (n - 1)
		resources["gold"] += tokens_back
	reputation = int(data.get("reputation", 0))
	week = int(data.get("week", 1))
	week_time = float(data.get("week_time", 0.0))
	perk = str(data.get("perk", ""))
	tips_seen = data.get("tips_seen", {"*": true})
	order_cooldown = float(data.get("order_cooldown", 4.0))
	load_feast(data)
	stories.from_save(data.get("stories", {}))
	happenings.from_save(data.get("happening", {}))
	inns.from_save(data.get("inn", {}))
	load_quests(data)
	perk_offer = data.get("perk_offer", []).filter(func(id): return PERKS.has(id))
	reset_week_stats()
	for k in data.get("week_stats", {}):
		if k in week_stats:
			week_stats[k] = int(data["week_stats"][k])
	form_from_save(data)
	made_last = {}
	for k in data.get("made_last", {}):
		made_last[k] = int(data["made_last"][k])
	orders.clear()
	for o in data.get("orders", []):
		orders.append({"item": str(o["item"]), "qty": int(o["qty"]), "reward": int(o["reward"]), "left": float(o["left"]), "total": float(o.get("total", maxf(ORDER_TIME, float(o["left"])))), "table": int(o.get("table", -1))})
		if SEATS.has(o.get("kind", "")):
			orders[-1].merge({"kind": o["kind"], "round": int(o.get("round", 1)), "aged": int(o.get("aged", 0))})
		if o.get("vip", false):
			orders[-1]["vip"] = true
	eating = []
	for e in data.get("eating", []):
		if SEATS.has(e.get("kind", "")):
			eating.append({"table": int(e["table"]), "kind": e["kind"], "round": int(e["round"]), "left": float(e["left"])})
	happy = int(data.get("happy", 0))
	traded = data.get("traded", {})
	casks = []
	for c in data.get("casks", []):
		casks.append({"qty": int(c["qty"]), "left": float(c["left"])})
	stage = clampi(int(data.get("stage", 0)), 0, HOUSE_LIMIT.size() - 1)
	founding = int(data.get("founding", 0))
	if stage > 0 and not data.has("town"):      # 0.8.0: verilmiş köy şöleni kasabanınkine sayılmasın
		founding = 0
	load_town(data.get("town", {}))
	army.from_save(data.get("army", {}))
	menu = data.get("menu", ["beer"]).filter(func(id): return RECIPES.has(id))
	if menu.is_empty():
		menu = ["beer"]
	interior.from_save(data.get("interior", {}), tavern_level)
	for o in orders:
		if interior.item(o["table"]).is_empty():
			o["table"] = -1
	if not data.get("week_stats", {}).has("gift"):      # 0.12.2'den önce hediyeler sabitti
		week_stats["gift"] = {"gift": 200, "fame": 2}.get(perk, 0)
	if not data.get("week_stats", {}).has("served_start"):      # 0.7'den önceki kayıt
		week_stats["served_start"] = int(data.get("stats", {}).get("beers_sold", 0))
	stats["orders_done"] = int(data.get("stats", {}).get("orders_done", 0))
	stats["beers_sold"] = int(data.get("stats", {}).get("beers_sold", 0))
	stats["served"] = int(data.get("stats", {}).get("served", stats["beers_sold"]))
	stats["unlocked"] = int(data.get("stats", {}).get("unlocked", 0))
	stats["play_time"] = float(data.get("stats", {}).get("play_time", 0.0))
	stats["real_time"] = float(data.get("stats", {}).get("real_time", 0.0))
	var marks = data.get("stats", {}).get("marks", {})
	stats["marks"] = marks if marks is Dictionary else {}
	return data

# "Yeni oyun" öncekini silmez: kaydın kopyası haftasıyla yanında durur
func archive_save():
	if week > 1 and FileAccess.file_exists(SAVE_PATH):
		DirAccess.copy_absolute(SAVE_PATH, SAVE_PATH.trim_suffix(".json") + "_eski_hafta%d_%d.json" % [week, int(Time.get_unix_time_from_system())])

func reset_game():
	for p in [SAVE_PATH, TMP_PATH]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)
	clear()

# Bellekteki oyunu sıfırlar, dosyaya dokunmaz
func clear():
	tips_seen = {}
	resources = {"gold": 500, "wood": 0, "wheat": 0, "stone": 0, "beer": 0, "fish": 0, "game": 0, "grape": 0, "wine": 0}
	tool_level = 0
	tavern_level = 0
	interior.from_save({}, 0)
	building_count = {"blacksmith": 0, "windmill": 0, "lumbermill": 0}
	goal_index = 0
	tokens_back = 0
	reputation = 0
	week = 1
	week_time = 0.0
	week_pending = false
	perk = ""
	orders = []
	eating = []
	happy = 0
	casks = []
	stage = 0
	houses = 0
	road_ready = false
	founding = 0
	load_town({})
	army.from_save({})
	traded = {}
	menu = ["beer"]
	waiters = 0
	order_cooldown = 4.0
	perk_offer = []
	load_feast({})
	stories.reset()
	happenings.from_save({})
	inns.start()
	load_quests({})
	stats = {"beers_sold": 0, "served": 0, "unlocked": 0, "play_time": 0.0, "orders_done": 0, "real_time": 0.0, "marks": {}}
	reset_week_stats()
	form = []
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
		if amount > 0 and resources[type] == 0:
			hang_first(type)
		resources[type] += amount
		if amount > 0 and type in week_stats:
			week_stats[type] += amount
		
		# Radyo yayını yap: "wood değişti, yeni miktar: 15"
		emit_signal("resource_changed", type, resources[type])
		
		#print("Kazanıldı: ", amount, " ", type)
		check_goals()

