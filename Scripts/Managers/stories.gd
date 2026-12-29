extends RefCounted
# Misafir hikâyeleri: üç kişi, üçer bölüm (studio/tasarim/gorev_hikayeleri.md). Süresi yoktur, haftalık işle birlikte yürür.
# Kişinin WINS işi tutunca sıradaki gelişinde 1. bölümü, sonra her gelişinde sıradakini getirir. Bir gelişte en çok bir hikâye.
# Teklif ve sözler haftalık işlerle aynı yoldan geçer (GameManager.quest_offers, guest_lines.gd STORIES); iş adı "s_<kişi>_<bölüm>".

const Lines = preload("res://Scripts/Managers/guest_lines.gd")
const WINS := 1
const CHAPTERS := 3
const DISHES := 2              # Nazmi 1: bu kadar ayrı yemekten
const PORTIONS := 8            #          bu kadar porsiyon
const CALM_TABLES := 3         # Nazmi 2: hiç masa kızmayan haftada en az bu kadar memnun masa
const KEEP_WEEKS := 2          # Nazmi 3: masanın boş duracağı hafta sonu sayısı
const RACES := 2               # Kadir 2: üst üste kazanılacak hafta
const RACE_SHARE := 0.9        #          geçen haftanın birasına oranı
const FAREWELL := 120          # Kadir 3: veda sofrasının birası
const KINDS := 3               # Rıza 1: jetonun duracağı ayrı kaynak
const HITS := 15               # Rıza 2: bir haftada jetonlara denk gelme
const REPAIR := {"stone": 300, "wood": 200}      # Rıza 3
const VIP_PAY := 2.0           # Nazmi haftada bir gelir, bu kat öder
const CALLS := 5               # onarılan kule haftada bir kez, üst üste bu kadar atış seçilen sayıyı söyler

signal changed
signal told(by: String, chapter: int)      # bölüm bitti (1-3)

var bank: Node
var state := {}                # kişi -> {done, on, n, goal, dishes, cell}
var vip_week := 0              # Nazmi'nin son oturduğu hafta
var call_week := 0             # kuleye son sayı söyletilen hafta
var called := {}               # {"n", "left"}


func _init(p_bank: Node):
	bank = p_bank
	reset()


func reset():
	state = {}
	for by in Lines.STORIES:
		state[by] = {"done": 0, "on": false, "n": 0, "goal": 0, "dishes": {}, "cell": []}
	vip_week = 0
	call_week = 0
	called = {}


func finished(by: String) -> bool:
	return state[by]["done"] >= CHAPTERS


func active() -> Array:
	return state.keys().filter(func(by): return state[by]["on"])


func wins(by: String) -> int:
	var n := 0
	for id in bank.quests_done:
		if Lines.who(id) == by:
			n += bank.quests_done[id]
	return n


# Sıradaki gelişinde anlatacağı var mı
func ready(by: String) -> bool:
	var s: Dictionary = state[by]
	return not s["on"] and not finished(by) and (s["done"] > 0 or wins(by) >= WINS)


# Bu gelişte hikâye getiren kişi; "" = kimse. En geride kalan önce.
func next_teller() -> String:
	var all: Array = state.keys().filter(ready)
	all.shuffle()
	all.sort_custom(func(a, b): return state[a]["done"] < state[b]["done"])
	return "" if all.is_empty() else all[0]


func offer_id(by: String) -> String:
	return "s_%s_%d" % [by, state[by]["done"]]


# Kartın koşulu ve kazancı
func terms(id: String) -> Dictionary:
	var by := Lines.who(id)
	var c := int(id.get_slice("_", 2))
	var words: String = {
		"promise": ["Biradan başka %d ayrı yemekten %d'er porsiyon sun." % [DISHES, PORTIONS],
			"Bir hafta boyunca hiçbir masa kızıp kalkmasın, en az %d masa memnun ayrılsın." % CALM_TABLES,
			"Ona bir masa ayır: %d hafta sonu görene kadar o masaya kimse oturmaz." % KEEP_WEEKS],
		"rival": ["Sisin içinde işaretlediği kampı bul: o bölgeyi aç.",
			"%d hafta üst üste karşı handan çok bira sat. Haftalık hedef: %d." % [RACES, race_goal()],
			"Karşı hanın veda sofrasına %d bira ver. Azar azar olur." % FAREWELL],
		"dice": ["Zar jetonlarını %d ayrı kaynağa koy: tarla, ağaç, taş gibi." % KINDS,
			"Kule bir hafta içinde jetonlarına %d kez denk gelsin. Sık gelen sayıları kullan." % HITS,
			"Kuleyi onar: %d taş, %d odun." % [REPAIR["stone"], REPAIR["wood"]]],
	}[by][c]
	var gain := "Hikâyesi sürer: %d/%d" % [c + 1, CHAPTERS]
	if c == CHAPTERS - 1:
		gain = {"promise": "Şapkası duvarına gelir. Her hafta uğrar, iki kat öder.",
			"rival": "Karşı han kapanır. Garsonu sana bedava gelir.",
			"dice": "Haftada bir kuleye %d atış istediğin sayıyı söyletirsin." % CALLS}[by]
	return {"condition": words, "gain": gain}


func race_goal() -> int:
	return maxi(maxi(bank.RIVAL_MIN, ceili(bank.beers_last_week * RACE_SHARE * bank.seasons.beer_form())), ceili(bank.strength("beers", bank.week) * RACE_SHARE))


func accept(id: String):
	var s: Dictionary = state[Lines.who(id)]
	s.merge({"on": true, "n": 0, "goal": race_goal() if id == "s_rival_1" else 0, "dishes": {}, "cell": []}, true)
	changed.emit()


# ---------- ilerleme ----------
func need(by: String) -> int:
	return {"promise": [DISHES * PORTIONS, 1, KEEP_WEEKS], "rival": [1, RACES, FAREWELL], "dice": [KINDS, HITS, 1]}[by][state[by]["done"]]


func have(by: String) -> int:
	var s: Dictionary = state[by]
	match "%s_%d" % [by, s["done"]]:
		"promise_0":
			var best: Array = s["dishes"].values()
			best.sort()
			best.reverse()
			return best.slice(0, DISHES).reduce(func(a, b): return a + mini(b, PORTIONS), 0)
		"dice_0": return mini(KINDS, bank.token_kinds)
		"dice_1": return mini(HITS, bank.week_stats["hits"])
	return s["n"]


func on_dish(item: String, qty: int):
	var s: Dictionary = state["promise"]
	if s["on"] and s["done"] == 0 and item != "beer":
		s["dishes"][item] = s["dishes"].get(item, 0) + qty
		changed.emit()


func keeps_table() -> bool:
	return state["promise"]["on"] and state["promise"]["done"] == 2


# İşaretli bölge; Vector2i.MAX = yok
func camp() -> Vector2i:
	var s: Dictionary = state["rival"]
	return Vector2i(s["cell"][0], s["cell"][1]) if s["on"] and s["done"] == 0 and s["cell"].size() == 2 else Vector2i.MAX


func needs_camp() -> bool:
	var s: Dictionary = state["rival"]
	return s["on"] and s["done"] == 0 and s["cell"].is_empty() and s["n"] == 0


func set_camp(cells: Array):         # açılacak yer kalmadıysa bölüm kendiliğinden biter
	if cells.is_empty():
		state["rival"]["n"] = 1
	else:
		state["rival"]["cell"] = [cells[0].x, cells[0].y]
	changed.emit()


func opened(cell: Vector2i):
	if cell == camp():
		state["rival"]["n"] = 1


# Elden verilen bölümler (Kadir 3, Rıza 3): şimdi verilebilecek; {} = elden verilmez ya da yok
func payable(by: String) -> Dictionary:
	var s: Dictionary = state[by]
	if not s["on"] or s["done"] != 2:
		return {}
	if by == "rival":
		var n := mini(FAREWELL - s["n"], bank.resources["beer"] - bank.reserved("beer"))
		return {"beer": n} if n > 0 else {}
	return REPAIR.duplicate() if by == "dice" and s["n"] == 0 and bank.can_afford(REPAIR) else {}


func is_paid(by: String) -> bool:
	return state[by]["on"] and state[by]["done"] == 2 and by != "promise"


func pay(by: String) -> bool:
	var cost := payable(by)
	if cost.is_empty():
		return false
	bank.spend(cost)
	state[by]["n"] += cost.get("beer", 1)
	if cost.has("beer"):
		bank.week_stats["feast_beers"] += cost["beer"]
	changed.emit()
	return true


# Hafta sonunda, özetten önce
func week_end():
	var s: Dictionary = state["promise"]
	if s["on"]:
		if s["done"] == 1 and bank.week_stats["failed"] == 0 and bank.stats["orders_done"] - bank.week_stats["orders_start"] >= CALM_TABLES:
			s["n"] = 1
		elif s["done"] == 2:
			s["n"] += 1
	var r: Dictionary = state["rival"]
	if r["on"] and r["done"] == 1:
		r["n"] = r["n"] + 1 if bank.beers_this_week() >= r["goal"] else 0
	changed.emit()


func tick():
	for by in state:
		var s: Dictionary = state[by]
		if s["on"] and have(by) >= need(by):
			s.merge({"done": s["done"] + 1, "on": false, "n": 0, "goal": 0, "dishes": {}, "cell": []}, true)
			changed.emit()
			told.emit(by, s["done"])


# ---------- kalıcı kazançlar ----------
# Nazmi haftada bir, akşam ilk boşalan masaya oturur
func vip_comes() -> bool:
	return finished("promise") and bank.is_evening() and vip_week < bank.week


func can_call() -> bool:
	return finished("dice") and call_week < bank.week


func call_number(n: int) -> bool:
	if not can_call() or n < 2 or n > 12:
		return false
	call_week = bank.week
	called = {"n": n, "left": CALLS}
	changed.emit()
	return true


func take_call() -> int:             # sıradaki atış; 0 = kule kendi atar
	if called.get("left", 0) <= 0:
		return 0
	called["left"] -= 1
	return called["n"]


# ---------- gösterim ----------
func rows() -> Array:
	return active().map(func(by):
		var s: Dictionary = state[by]
		var note: String = {"promise": ["ayrı yemekten porsiyon", "", "masası boş duruyor"], "rival": ["sisteki kampı aç", "", "veda sofrasına bira"],
			"dice": ["ayrı kaynakta jeton", "bu hafta jeton isabeti", "%d taş, %d odun" % [REPAIR["stone"], REPAIR["wood"]]]}[by][s["done"]]
		if by == "rival" and s["done"] == 1:
			note = "bu hafta %d/%d bira" % [bank.beers_this_week(), s["goal"]]
		elif by == "promise" and s["done"] == 1:
			note = "bu hafta %s" % ("kızan yok" if bank.week_stats["failed"] == 0 else "olmadı, haftaya")
		return {"by": by, "title": "%s %d/%d" % [Lines.STORIES[by]["title"], s["done"] + 1, CHAPTERS], "note": note,
			"icon": [["stew", "slip", "tavern"], ["", "beer", "beer"], ["dice_tower", "dice_tower", "stone"]][["promise", "rival", "dice"].find(by)][s["done"]],
			"have": have(by), "need": need(by), "pay": is_paid(by), "can": not payable(by).is_empty()})


func to_save() -> Dictionary:
	return {"who": state, "vip_week": vip_week, "call_week": call_week, "called": called}


func from_save(d: Dictionary):
	reset()
	for by in state:
		var s: Dictionary = d.get("who", {}).get(by, {})
		var into: Dictionary = state[by]
		into["done"] = clampi(int(s.get("done", 0)), 0, CHAPTERS)
		into["on"] = bool(s.get("on", false)) and into["done"] < CHAPTERS
		into["n"] = int(s.get("n", 0))
		into["goal"] = int(s.get("goal", 0))
		for k in s.get("dishes", {}):
			into["dishes"][k] = int(s["dishes"][k])
		into["cell"] = s.get("cell", []).map(func(v): return int(v))
	vip_week = int(d.get("vip_week", 0))
	call_week = int(d.get("call_week", 0))
	var c: Dictionary = d.get("called", {})
	if int(c.get("left", 0)) > 0:
		called = {"n": clampi(int(c["n"]), 2, 12), "left": mini(int(c["left"]), CALLS)}
