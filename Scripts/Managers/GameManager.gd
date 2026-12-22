extends Node

# -- Sinyaller --
# Artık "Ne değişti?" ve "Kaç oldu?" bilgisini gönderiyoruz
signal resource_changed(type, amount)
signal zar_atildi(gelen_sayi)
signal goal_changed
signal orders_changed
signal order_event(kind, order)   # "new" | "failed"; failed'da order["rep_lost"] = kaybedilen itibar (0/1)
signal week_ended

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
# İşçinin girip çıktığı kapı önü (taverna kökenine göre)
const DOOR = Vector2(3, 45)

# Demirci sayisi kadar isciler seferde fazla tasir (en fazla 3)
var tool_level: int = 0

# Taverna yukseltme: her seviye bira fiyatini +5 artirir (en fazla 3)
var tavern_level: int = 0
const MAX_TAVERN_LEVEL = 6

func tavern_upgrade_cost() -> Dictionary:
	var n = tavern_level + 1
	return {"gold": 120 * n, "wood": 48 * n, "stone": 12 * n}
const MAX_TOOL_LEVEL = 3

# Degirmen (wheat) ve kereste atolyesi (wood): her teslimatta kaynak basina ekstra
var delivery_bonus = {"wheat": 0, "wood": 0}
const MAX_DELIVERY_BONUS = 2

# -- HEDEFLER --
const GOALS = [
	{"id": "workers", "text": "5 işçi çalıştır", "target": 5,
		"how": "Sol alttaki düğmelerden işçi al. Çiftçi buğday, oduncu odun, madenci taş getirir."},
	{"id": "blacksmith", "text": "Demirci kur", "target": 1,
		"how": "Sağ alttaki çekiçten yapı menüsünü aç. Demirci, işçilerin seferde taşıdığı yükü 1 artırır."},
	{"id": "mills", "text": "Değirmen ve kereste atölyesi kur", "target": 2,
		"how": "Değirmen her buğday, kereste atölyesi her odun teslimatına 1 ekler."},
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
var week_stats = {"gold": 0, "beers": 0, "orders": 0, "failed": 0, "rep_start": 0, "beers_start": 0, "orders_start": 0}
const PERKS = {
	"crowd": {"name": "Kalabalık gece", "desc": "Bira fiyatı +%30"},
	"bounty": {"name": "Bereketli zarlar", "desc": "Zar jetonu bonusu iki katı"},
	"patient": {"name": "Sabırlı müşteriler", "desc": "Sipariş süresi x1,5, ödül +%25"},
	"gift": {"name": "Cömert bir misafir", "desc": "Hemen +200 altın"},
	"fame": {"name": "Ünlü bir ozan", "desc": "Hemen +2 itibar"},
}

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
		week_ended.emit()

var perk_offer: Array = []   # özet açıkken önerilen üç avantaj; kapat-aç yenisini çektirmez

func pick_perks() -> Array:
	if perk_offer.is_empty():
		var ids = PERKS.keys()
		ids.shuffle()
		perk_offer = ids.slice(0, 3)
	return perk_offer

func start_next_week(chosen: String):
	perk = chosen
	perk_offer = []
	if chosen == "fame":
		reputation += 2
	week += 1
	week_time = 0.0
	week_pending = false
	reset_week_stats()
	if chosen == "gift":
		add_resource("gold", 200)   # yeni haftanın gelirine yazılır

func reset_week_stats():
	week_stats = {"gold": 0, "beers": 0, "orders": 0, "failed": 0, "rep_start": reputation,
		"beers_start": stats["beers_sold"], "orders_start": stats["orders_done"]}

# -- MÜŞTERİ SİPARİŞLERİ / İTİBAR --
# Müşteri bir ürün ister; süre dolmadan teslim edersen piyasadan %60 fazla altın + itibar kazanırsın.
# Teslim edilmezse itibar düşer. İtibar: eş zamanlı sipariş sayısını (1-3) ve sipariş büyüklüğünü artırır.
const ORDER_UNIT = {"beer": 18, "wheat": 7, "wood": 7, "stone": 9}
const ORDER_NAMES = {"beer": "Bira", "wheat": "Buğday", "wood": "Odun", "stone": "Taş"}
const ORDER_TIME = 100.0
var reputation: int = 0
var orders: Array = []
var order_cooldown: float = 4.0

func order_slots() -> int:
	return clampi(1 + reputation / 10, 1, 3)

func beer_reserve() -> int:
	var n = 0
	for o in orders:
		if o["item"] == "beer":
			n += o["qty"]
	return n

func new_order() -> Dictionary:
	var items = ["beer", "beer", "wheat", "wood", "stone"]
	var item = items[randi() % items.size()]
	var qty = randi_range(2, 3) + mini(reputation / 5, 3)
	if item != "beer":
		qty *= 3
	var reward = int(qty * ORDER_UNIT[item] * 1.5 * perk_mult("order_reward"))
	var time = ORDER_TIME * perk_mult("order_time")
	return {"item": item, "qty": qty, "reward": reward, "left": time, "total": time}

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
			order_cooldown = randf_range(14.0, 24.0)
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
	order_cooldown = randf_range(10.0, 18.0)
	orders_changed.emit()
	check_goals()
	return true

var goal_index: int = 0
var stats = {"beers_sold": 0, "unlocked": 0, "play_time": 0.0, "orders_done": 0}
var workers_total: int = 0

func goal_progress(id: String) -> int:
	match id:
		"workers": return workers_total
		"blacksmith": return tool_level
		"mills": return min(delivery_bonus["wheat"], 1) + min(delivery_bonus["wood"], 1)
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
		"resources": resources, "tool_level": tool_level, "tavern_level": tavern_level, "delivery_bonus": delivery_bonus,
		"goal_index": goal_index, "stats": stats,
		"token_hand": token_hand, "tokens_bought": tokens_bought,
		"reputation": reputation, "orders": orders,
		"week": week, "week_time": week_time, "perk": perk, "week_stats": week_stats,
		"tips_seen": tips_seen, "order_cooldown": order_cooldown, "perk_offer": perk_offer,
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
	for k in data.get("resources", {}):
		if k in resources:
			resources[k] = int(data["resources"][k])
	tool_level = int(data.get("tool_level", 0))
	tavern_level = int(data.get("tavern_level", 0))
	for k in data.get("delivery_bonus", {}):
		if k in delivery_bonus:
			delivery_bonus[k] = int(data["delivery_bonus"][k])
	goal_index = int(data.get("goal_index", 0))
	token_hand = int(data.get("token_hand", 0))
	tokens_bought = int(data.get("tokens_bought", 0))
	reputation = int(data.get("reputation", 0))
	week = int(data.get("week", 1))
	week_time = float(data.get("week_time", 0.0))
	perk = str(data.get("perk", ""))
	tips_seen = data.get("tips_seen", {"*": true})
	order_cooldown = float(data.get("order_cooldown", 4.0))
	perk_offer = data.get("perk_offer", []).filter(func(id): return PERKS.has(id))
	reset_week_stats()
	for k in data.get("week_stats", {}):
		if k in week_stats:
			week_stats[k] = int(data["week_stats"][k])
	orders.clear()
	for o in data.get("orders", []):
		orders.append({"item": str(o["item"]), "qty": int(o["qty"]), "reward": int(o["reward"]), "left": float(o["left"]), "total": float(o.get("total", maxf(ORDER_TIME, float(o["left"]))))})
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
	delivery_bonus = {"wheat": 0, "wood": 0}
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
	stats = {"beers_sold": 0, "unlocked": 0, "play_time": 0.0, "orders_done": 0}
	reset_week_stats()
	workers_total = 0

func can_afford(cost: Dictionary) -> bool:
	for k in cost:
		if resources.get(k, 0) < cost[k]:
			return false
	return true

func spend(cost: Dictionary):
	for k in cost:
		add_resource(k, -cost[k])

# -- Fonksiyonlar --
func add_resource(type: String, amount: int):
	# Eğer gelen tip (örn: "wood") listemizde varsa...
	if type in resources:
		resources[type] += amount
		if type == "gold" and amount > 0:
			week_stats["gold"] += amount
		
		# Radyo yayını yap: "wood değişti, yeni miktar: 15"
		emit_signal("resource_changed", type, resources[type])
		
		#print("Kazanıldı: ", amount, " ", type)
		check_goals()

# Zar sonucunu tüm oyuna duyur
func zar_sonucu_islesin(sayi: int):
	emit_signal("zar_atildi", sayi)
