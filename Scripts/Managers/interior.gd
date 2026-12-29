extends RefCounted
# Taverna içinin kuralı ve kaydı: hücre, eşya, depo, bedel, masa türü, taslak ve geri al (studio/tasarim/v06_sozlesme.md).
# Düğüm bilmez. bank: GameManager ya da testte onun yerine geçen; kasa, tavern_level ve sinyaller oradadır.
#
# Yerler salon hücresi (q, r). Eşya: {no, id, c: Vector2i, slot, rot}. Kayıtta c yerine q ve r yazar.
# Değiştiren çağrılar yalnız taslak açıkken (begin) çalışır; why_* taslaksız da sorulabilir ("" = olur).

const START: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2)]
const GROW: Array[Vector2i] = [Vector2i(3, 0), Vector2i(2, 1), Vector2i(3, 2), Vector2i(1, 3), Vector2i(0, 3), Vector2i(2, 3)]   # eski kayıtta ve open_next'te açılış sırası
# Kanat: salon bitince kapının iki yanından avluya uzar. Yalnız yer açar; taverna seviyesini, yani fiyatı ve birayı değiştirmez.
const WING: Array[Vector2i] = [Vector2i(3, 3), Vector2i(-1, 3), Vector2i(3, 4), Vector2i(0, 4)]
const WING_COST := [{"gold": 4000, "wood": 1000, "stone": 600}, {"gold": 7000, "wood": 1800, "stone": 1000}, {"gold": 11000, "wood": 2800, "stone": 1600}, {"gold": 16000, "wood": 4000, "stone": 2400}]
const WING_PAY := 0.65              # avlu masası ocaktan uzak: müşteri bu kadarını öder (ölçüm studio/DEVAM.md 0.9.15)
# Odalar: salon büyüyünce açılır. Kapı hücresi odanın ilk hücresiyle bedava gelir, üstüne eşya konmaz, seviye vermez.
const GUEST: Array[Vector2i] = [Vector2i(-1, 0), Vector2i(-2, 1), Vector2i(-2, 0)]
const CELLAR: Array[Vector2i] = [Vector2i(4, 0), Vector2i(4, 1), Vector2i(5, 0)]
const GUEST_GATE := Vector2i(-1, 1)
const CELLAR_GATE := Vector2i(3, 1)
const CELLAR_MOUTH := Vector2i(2, 1)     # kiler kapısının açıldığı salon hücresi
const ROOM_LEVEL := 3
# Üst kat (studio/tasarim/katlar.md): aynı ızgarada, salondan uzakta ayrı bir ada. Ortada merdiven sahanlığı, çevresinde altı oda yeri.
const LOFT_GATE := Vector2i(21, 1)       # sahanlık: boş kalır
const LOFT_FIRST := Vector2i(21, 0)      # katla birlikte gelir
const LOFT: Array[Vector2i] = [Vector2i(20, 0), Vector2i(20, 1), Vector2i(22, 0), Vector2i(22, 1), Vector2i(23, 0)]      # satın alınanlar
# Ek katlar, zeminden kaç kat yukarıda: 1 üst kat, 2 çatı katı, -1 mahzen. gate sahanlık (boş kalır), first katla gelen yerler, plots satın alınanlar.
const FLOOR := {
	1: {"name": "Üst kat", "stage": 2, "gate": LOFT_GATE, "first": [LOFT_FIRST], "plots": LOFT, "raise": {"gold": 6000, "wood": 2500, "stone": 800},
		"cost": [{"gold": 3000, "wood": 800, "stone": 200}, {"gold": 4500, "wood": 1100, "stone": 300}, {"gold": 6000, "wood": 1400, "stone": 400}, {"gold": 7500, "wood": 1700, "stone": 500}, {"gold": 9000, "wood": 2000, "stone": 600}]},
	2: {"name": "Çatı katı", "stage": 3, "gate": Vector2i(31, 1), "first": [Vector2i(31, 0), Vector2i(32, 0)], "plots": [Vector2i(30, 1), Vector2i(32, 1)], "raise": {"gold": 18000, "wood": 4500, "stone": 800},
		"cost": [{"gold": 8000, "wood": 2200, "stone": 400}, {"gold": 11000, "wood": 2800, "stone": 500}]},
	-1: {"name": "Mahzen", "stage": 3, "gate": Vector2i(41, 1), "first": [Vector2i(41, 0)], "plots": [Vector2i(40, 0), Vector2i(40, 1), Vector2i(42, 0), Vector2i(42, 1), Vector2i(43, 0)], "raise": {"gold": 12000, "wood": 1200, "stone": 4000},
		"cost": [{"gold": 4000, "wood": 400, "stone": 1200}, {"gold": 5500, "wood": 500, "stone": 1600}, {"gold": 7000, "wood": 600, "stone": 2000}, {"gold": 8500, "wood": 700, "stone": 2400}, {"gold": 10000, "wood": 800, "stone": 2800}]},
}
# Mahzen fıçısı: üzümle dolar, bekledikçe değerlenir. VAT_PAY: 1, 2, ... hafta beklemişin parası; sonuncudan sonra artmaz.
const VAT := "mahzen_fici"
const VAT_GRAPES := 60
const VAT_WINE := 20                     # satmayıp sofraya açınca gelen şarap
const VAT_PAY := [500, 1200, 2000, 2700, 3100]
# Odalar her sabah öder. meal: sabah sofrasının isteği, extra: o mal varsa eklenen altın. Yatakhane bitişikteki konağın parasını yarıya indirir.
const LODGE := {
	"oda_yatakhane": {"cost": {"gold": 800, "wood": 900}, "pay": 450, "meal": {"wheat": 40}, "extra": 200, "folk": 4},
	"oda_yolcu": {"cost": {"gold": 700, "wood": 700}, "pay": 380, "meal": {"beer": 4}, "extra": 120, "folk": 1},
	"oda_konak": {"cost": {"gold": 2500, "wood": 1200, "stone": 300}, "pay": 500, "meal": {"wine": 2}, "extra": 200, "folk": 1},
}
const NOBLE_MAX := 2                     # kat başına: konak misafiri seyrektir
const NOBLE_DECOR := 0.25                # odasındaki her farklı süs, en çok NOBLE_DECORS tane
const NOBLE_DECORS := 3
const NOISE := 0.5
const COUNTER := Vector2i(0, 0)
const HEARTH := Vector2i(2, 0)          # ocağın ilk yeri
const HEARTH_NO := 0                    # ocak eşya listesinde durmaz ama eldeki eşya gibi bu numarayla taşınır
const BIG_HEARTH_COST := {"gold": 250, "stone": 350}
const TABLES: Array[String] = ["masa_altigen", "masa_uzun", "masa_fici"]      # 0.6.0'da bilinen eşyaların hepsi
const TABLE_COST := {"gold": 30, "wood": 60}
# Eğlence: yanındaki masaları şen yapar. Salona konur, birer tanedir. Zar masasında haftanın eli de atılır.
const FUN := {"sahne": {"gold": 250, "wood": 350}, "zar_masasi": {"gold": 300, "wood": 250, "stone": 100}}
const SEATED: Array[String] = ["masa_altigen", "masa_uzun", "masa_fici", "zar_masasi"]      # çevresinde oturulanlar: köşe süsü sınırlı
# Haftanın eli: iki zarın toplamı x HAND_UNIT mal; geçen hafta çok toplayana her zar noktası için toplananın %1'i
const HAND_UNIT := {"wheat": 5, "wood": 10, "stone": 10}
const HAND_TRIES := 2                   # Yedi Nişanı ve Rıza'nın hikâyesi birer atış ekler
# Süslerin işlevi yoktur. Yuva: "rug" zemin, "s0"-"s5" köşe (açısı 30 + 60k derece), "w0" ve "w1" arka duvar. Bedel: taverna_ici_bedel.md bölüm 4
const DECOR := {
	"hali": {"gold": 20, "wood": 40},
	"fici": {"gold": 10, "wood": 30}, "kasa": {"gold": 10, "wood": 30}, "sandik": {"gold": 10, "wood": 30}, "davul": {"gold": 10, "wood": 30},
	"saksi": {"gold": 10, "stone": 30}, "kazan": {"gold": 10, "stone": 30}, "cuval": {"gold": 10, "stone": 30}, "samdan": {"gold": 10, "stone": 30},
	"raf": {"gold": 20, "wood": 40}, "kiler_rafi": {"gold": 20, "wood": 40}, "aski_et": {"gold": 20, "wood": 40}, "aplik": {"gold": 20, "wood": 40}, "flama": {"gold": 20, "wood": 40},
	"avize": {"gold": 600, "wood": 300, "stone": 100},
}
const WALL: Array[String] = ["raf", "kiler_rafi", "aski_et", "aplik", "flama", "nisan_yedi", "nisan_ugurlu", "nisan_dost", "nisan_comert", "altin_kupa", "sapka_nazmi", "flama_taskale", "flama_kurucay", "flama_yedikuyu"]      # yuva: "w0" hücrenin sol, "w1" sağ arka duvarı
# Satılmaz, kazanılır: şölen nişanları (GameManager.medals) ve efsane bitişi. Her birinden bir tane.
const COMFORT := {"fici": 1, "kasa": 1, "sandik": 1, "davul": 1, "saksi": 1, "kazan": 1, "cuval": 1, "samdan": 1, "hali": 2,
	"raf": 2, "kiler_rafi": 2, "aski_et": 2, "aplik": 2, "flama": 2, "avize": 6,
	"nisan_yedi": 3, "nisan_ugurlu": 3, "nisan_dost": 3, "nisan_comert": 3, "altin_kupa": 5, "sapka_nazmi": 3, "flama_taskale": 3, "flama_kurucay": 3, "flama_yedikuyu": 3}
const COMFORT_MAX := 40
const PRIZES := {"nisan_yedi": "seven", "nisan_ugurlu": "lucky", "nisan_dost": "loyal", "nisan_comert": "safety", "altin_kupa": "legend", "sapka_nazmi": "story", "flama_taskale": "taskale", "flama_kurucay": "kurucay", "flama_yedikuyu": "yedikuyu"}
# Avize masayla aynı hücrede, "top" yuvasında durur. Direğinin geldiği köşe ve duvar yarısı dönüşe bağlıdır.
const POLE := {0: ["s0", "w1"], 2: ["s2", "w0"], 3: ["s3"], 5: ["s5"]}
const FLOOR_SHELF := "kiler_rafi"        # yere basar: masayla ve o yandaki köşe süsüyle aynı yere sığmaz
# Oda eşyası: yalnız kendi odasına, en çok FURNITURE_MAX tane. Yatakta akşam bir misafir kalır, sabah oda parası bırakır (GameManager.start_next_week).
const FURNITURE := {"yatak": {"gold": 200, "wood": 250}, "fici_istifi": {"gold": 200, "wood": 250, "stone": 100}, "mahzen_fici": {"gold": 900, "wood": 700, "stone": 100}}
const FURNITURE_MAX := 2
const DEEP_STACKS := 4                   # mahzen açılınca kaç istif daha konabilir
const BED_PAY := [40, 20]                # bir gecelik oda parası: taban, taverna seviyesi başına
const STACK_BEER := 40                   # bir fıçı istifinin stok sınırına kattığı bira
const TIGHT := {"yatak": ["s1", "s4"], "oda_yatakhane": ["s0", "s1", "s2", "s3", "s4", "s5"], "oda_yolcu": ["s0", "s1", "s2", "s3", "s4"], "oda_konak": ["s1", "s4"], "fici_istifi": ["s0", "s2", "s3", "s5"], "mahzen_fici": ["s0", "s2", "s3", "s5"], "sahne": ["s0", "s1", "s2", "s3", "s4", "s5", "top"]}      # eşyanın gövdesinin değdiği köşeler
const POTS := {Vector2i(2, 2): [5]}      # yeri sabit saksının köşesi
const TABLE_CORNERS := 2                 # masalı hücrede en çok bu kadar köşe dolar: tabureye yer kalsın
const GIFTS: Array[Vector2i] = [Vector2i(1, 1), Vector2i(0, 2)]      # başlangıçtaki iki altıgen masa: sıcak ve kuytu

var bank: Object
var cells: Array[Vector2i] = []      # açılan salon hücreleri, açılış sırasıyla
var wing: Array[Vector2i] = []       # açılan kanat hücreleri
var rooms: Array[Vector2i] = []      # açılan oda hücreleri, açılış sırasıyla
var annex := {1: [], 2: [], -1: []}  # kat -> satın alınan yerler
var built := {1: 0, 2: 0, -1: 0}     # kat -> biteceği hafta; 0 = başlanmadı
var vats := {}                       # dolu mahzen fıçısının numarası -> dolduğu hafta
var hearth := HEARTH                 # ocağın hücresi
var big_hearth := false
var items: Array[Dictionary] = []
var store := {}                      # eşya -> depodaki adet
var arranged := false                # masa kuralı başladı
var drafting := false
var hand := {}                       # haftanın eli: {week, dice, tries, done}; boş = hiç atılmadı
var next := 1                        # sıradaki eşya numarası
var _steps: Array[Dictionary] = []   # taslağın adımları: {before, cost, table}
var _live_heat := [HEARTH, false]    # taslaktan önceki ocak: yeri, büyük mü
var _live: Array = []                # taslaktan önceki masalar: "Bitti"ye dek siparişler bunlardan gelir


func _init(p_bank: Object):
	bank = p_bank
	from_save({}, 0)


# ---------- salon ----------
static func entrance(opened: Array) -> Vector2i:
	return Vector2i(1, 3) if Vector2i(1, 3) in opened else Vector2i(1, 2)


# Tek satırlar yarım hücre kayıktır: yan komşu ±2, çapraz komşu ±1 yarım sütun
static func touching(a: Vector2i, b: Vector2i) -> bool:
	var d := Vector2i(absi(2 * a.x + (a.y & 1) - 2 * b.x - (b.y & 1)), absi(a.y - b.y))
	return d == Vector2i(2, 0) or d == Vector2i(1, 1)


func is_open(c: Vector2i) -> bool:
	return c in floor_cells()


# Bütün açık hücreler: salon, odalar ve odaların kapıları
func floor_cells() -> Array:
	var out: Array = START + cells + wing + rooms
	if rooms.any(func(c): return c in GUEST):
		out.append(GUEST_GATE)
	if rooms.any(func(c): return c in CELLAR):
		out.append(CELLAR_GATE)
	for n in FLOOR:
		out.append_array(floor_tiles(n))
	return out


# ---------- ek katlar ----------
const SAVED := {1: "loft", 2: "attic", -1: "deep"}      # kayıttaki adı

static func floor_of(c: Vector2i) -> int:
	if c.x < 15 or c.x >= 90:
		return 0
	return 1 if c.x < 27 else (2 if c.x < 37 else -1)


static func upstairs(c: Vector2i) -> bool:
	return floor_of(c) != 0


static func is_gate(c: Vector2i) -> bool:
	return FLOOR.values().any(func(f): return f["gate"] == c)


# Zemin hep hazır
func floor_ready(n: int) -> bool:
	return n == 0 or built.get(n, 0) > 0 and bank.week >= built[n]


func floor_tiles(n: int) -> Array:
	return [FLOOR[n]["gate"]] + FLOOR[n]["first"] + annex[n] if floor_ready(n) else []


# Bu kattan bir yukarısı ya da aşağısı (step ±1) hazır mı
func leads(n: int, step: int) -> bool:
	return n + step == 0 or FLOOR.has(n + step) and floor_ready(n + step)


# Yapılmamış ama hanın büyüklüğü yetiyor: kartı görünür
func floor_known(n: int) -> bool:
	return built[n] == 0 and bank.get("stage") != null and bank.stage >= FLOOR[n]["stage"]


# Katın dayandığı yer tamam mı
func _why_under(n: int) -> String:
	match n:
		1: return "" if GUEST.all(func(c): return c in rooms) else "Önce misafir odasını tamamla."
		2: return "" if floor_ready(1) and LOFT.all(func(c): return c in annex[1]) else "Önce üst katın bütün yerlerini aç."
	return "" if CELLAR.all(func(c): return c in rooms) else "Önce kileri tamamla."


# Katın parası dışındaki engeli
func why_raise(n: int) -> String:
	if built[n] > 0:
		return "%s hazır." % FLOOR[n]["name"] if floor_ready(n) else "Ustalar çalışıyor, gelecek hafta biter."
	if not floor_known(n):
		return "Önce hanın %s olsun." % ("kasaba" if FLOOR[n]["stage"] == 2 else "şehir")
	return _why_under(n)


func raise_cost(n: int) -> Dictionary:
	return bank.carved(FLOOR[n]["raise"])


# Ustalar gelecek haftanın başına bitirir. Taslağın bir adımıdır, geri alınır.
func raise(n: int) -> bool:
	if not drafting or why_raise(n) != "" or not bank.can_afford(raise_cost(n)):
		return false
	_step(raise_cost(n), false)
	built[n] = bank.week + 1
	bank.interior_changed.emit()
	return true


func annex_plots(n: int) -> Array:
	return FLOOR[n]["plots"].filter(func(c): return not c in annex[n] and why_room(c) == "") if floor_ready(n) else []


func annex_cost(n: int) -> Dictionary:
	var all: Array = FLOOR[n]["cost"]
	return bank.carved(all[mini(annex[n].size(), all.size() - 1)])


# Geceyi geçiren düzen: taslak sürerken eskisi
func _now() -> Array:
	return _live if drafting else items


func lodges() -> Array:
	return _now().filter(func(i): return i["id"] in LODGE)


# Konağın yanında yatakhane var mı
func noisy(c: Vector2i, from := _now()) -> bool:
	return from.any(func(i): return i["id"] == "oda_yatakhane" and touching(i["c"], c))


func noble_decor(c: Vector2i, from := _now()) -> int:
	var kinds := {}
	for i in from:
		if i["c"] == c and i["id"] in COMFORT:
			kinds[i["id"]] = true
	return mini(NOBLE_DECORS, kinds.size())


# Bir gecelik oda parası, sabah sofrası hariç
func lodge_pay(id: String, c: Vector2i, from := _now()) -> int:
	var n: float = LODGE[id]["pay"]
	if id == "oda_konak":
		n *= (1.0 + NOBLE_DECOR * noble_decor(c, from)) * (NOISE if noisy(c, from) else 1.0)
	return roundi(n)


# Kattaki düzenin bugünkü hâli bir sabah ne bırakır: [misafir, sofrasız altın]
func night(n: int) -> Array:
	var out := [0, 0]
	for i in items.filter(func(x): return x["id"] in LODGE and floor_of(x["c"]) == n):
		out[0] += LODGE[i["id"]]["folk"]
		out[1] += lodge_pay(i["id"], i["c"], items)
	return out


# Sabah: bütün odalar öder, malı yeten sofra kurulur. Döner: {folk, gold, meals, missed}
func morning() -> Dictionary:
	var out := {"folk": 0, "gold": 0, "meals": 0, "missed": 0}
	for i in lodges():
		var l: Dictionary = LODGE[i["id"]]
		out["folk"] += l["folk"]
		out["gold"] += lodge_pay(i["id"], i["c"])
		if bank.can_afford(l["meal"]):
			bank.spend(l["meal"])
			out["gold"] += l["extra"]
			out["meals"] += 1
		else:
			out["missed"] += 1
	return out


# ---------- mahzen fıçısı ----------
# Kaç hafta bekledi; -1 = boş
func vat_age(no: int) -> int:
	return maxi(0, bank.week - vats[no]) if vats.has(no) else -1


func oldest_vat() -> int:
	return vats.keys().reduce(func(a, no): return maxi(a, vat_age(no)), 0)


static func vat_pay(age: int) -> int:
	return VAT_PAY[mini(age, VAT_PAY.size()) - 1] if age > 0 else 0


func why_fill(no: int) -> String:
	if drafting or item(no).get("id", "") != VAT or vats.has(no):
		return "Bu fıçı şimdi dolmaz."
	return "" if bank.can_afford({"grape": VAT_GRAPES}) else bank.missing_text({"grape": VAT_GRAPES})


func fill_vat(no: int) -> bool:
	if why_fill(no) != "":
		return false
	bank.spend({"grape": VAT_GRAPES})
	vats[no] = bank.week
	bank.interior_changed.emit()
	return true


# sell: altına satılır; değilse şarap olarak sofraya iner. Döner: gelen miktar
func open_vat(no: int, sell: bool) -> int:
	if drafting or vat_age(no) < 1:
		return 0
	var n: int = vat_pay(vat_age(no)) if sell else VAT_WINE
	if vat_age(no) >= 3:
		bank.mark("yillanmis")
	vats.erase(no)
	bank.add_resource("gold" if sell else "wine", n)
	bank.interior_changed.emit()
	return n


func item_at(c: Vector2i, slot := "big") -> Dictionary:
	for i in items:
		if i["c"] == c and i["slot"] == slot:
			return i
	return {}


func has_table(c: Vector2i) -> bool:
	return item_at(c).get("id", "") in SEATED


# Hücrenin dolu köşeleri, sabit saksı dahil; no: sayılmayacak eşya
func corners(c: Vector2i, no := -1) -> Array:
	var out: Array = POTS.get(c, []).duplicate()
	for i in items:
		if i["c"] == c and i["no"] != no and (i["slot"] as String).begins_with("s"):
			out.append(int((i["slot"] as String).substr(1)))
	return out


static func slots_of(id: String) -> Array:
	if id in TABLES or id in FURNITURE or id in FUN or id in LODGE:
		return ["big"]
	if id == "avize":
		return ["top"]
	if id == "hali":
		return ["rug"]
	if id in WALL:
		return ["w0", "w1"]
	return ["s0", "s1", "s2", "s3", "s4", "s5"] if id in DECOR else []


# Hücrenin sol ("w0") ya da sağ ("w1") yarısında arka duvar var mı. interior_shell.gd'deki backs ile aynı sonucu verir (test_sus.gd).
func has_wall(c: Vector2i, slot: String) -> bool:
	var open := {}
	for o in floor_cells():
		open[Vector2i(2 * o.x + (o.y & 1), o.y)] = true
	var s := 1 if slot == "w1" else -1
	var k := Vector2i(2 * c.x + (c.y & 1), c.y)
	var n := k + Vector2i(s, -1)
	if not open.has(k) or open.has(n):
		return false
	# çentikteki yarım hücre duvarın yerini tutar
	return not (open.has(n + Vector2i(-2 * s, 0)) and open.has(n + Vector2i(-s, -1)) and not open.has(n + Vector2i(2 * s, 0)))


# Hamle yapılsa iki eşya birbirine girer mi (kiler rafı, yatak, fıçı istifi). no: taşınan eşya
func _shelf_clash(id: String, c: Vector2i, no: int, slot: String) -> bool:
	var from := item(no)
	var by := {c: {slot: id}}
	if not from.is_empty() and from["c"] != c:
		by[from["c"]] = {}
	for i in items:
		if i["no"] == no or not by.has(i["c"]):
			continue
		if i["c"] == c and i["slot"] == slot:
			if not from.is_empty():      # yer değişir
				by[from["c"]][from["slot"]] = i["id"]
		else:
			by[i["c"]][i["slot"]] = i["id"]
	return by.keys().any(func(k): return _shelf_blocked(by[k]) or by[k].get("big") == "sahne" and POTS.has(k))


# in_cell: hücredeki eşyalar, yuva -> ad
static func _shelf_blocked(in_cell: Dictionary) -> bool:
	if TIGHT.get(in_cell.get("big"), []).any(func(s): return in_cell.has(s)):
		return true
	return in_cell.get("w0") == FLOOR_SHELF and (in_cell.has("big") or in_cell.has("s2")) \
			or in_cell.get("w1") == FLOOR_SHELF and (in_cell.has("big") or in_cell.has("s0"))


func item(no: int) -> Dictionary:
	if no == HEARTH_NO:
		return {"no": HEARTH_NO, "id": "ocak_buyuk" if big_hearth else "ocak_kucuk", "c": hearth, "slot": "big", "rot": 0}
	for i in items:
		if i["no"] == no:
			return i
	return {}


# Küçük ocak yanındaki hücreyi, büyük ocak iki hücre öteyi ısıtır; eğlencenin yanı şendir. "both": hem sıcak hem şen
func table_kind(c: Vector2i, heat := [hearth, big_hearth], from: Array = items) -> String:
	var d := steps(c, heat[0])
	var hot: bool = d > 0 and d <= (2 if heat[1] else 1)
	if from.any(func(i): return i["id"] in FUN and touching(i["c"], c)):
		return "both" if hot else "merry"
	return "hot" if hot else "quiet"


static func steps(a: Vector2i, b: Vector2i) -> int:
	var d := Vector2i(absi(2 * a.x + (a.y & 1) - 2 * b.x - (b.y & 1)), absi(a.y - b.y))
	return d.y + maxi(0, (d.x - d.y) / 2)


# Konfor: süslerin toplamı, %1 bahşiş her puan (GameManager.tip_mult). Aynı süsün ikincisi yarım, sonrası sıfır. Taslakta eski düzen geçer.
func comfort() -> int:
	var n := {}
	var sum := 0.0
	for i in (_live if drafting else items).filter(func(x): return floor_of(x["c"]) < 1):      # üst katların süsü odanın parasına sayılır
		sum += comfort_step(i["id"], n.get(i["id"], 0))
		n[i["id"]] = n.get(i["id"], 0) + 1
	return mini(COMFORT_MAX, int(sum))


# have: aynısından zaten kaç tane var
static func comfort_step(id: String, have: int) -> float:
	return COMFORT.get(id, 0) * [1.0, 0.5, 0.0][mini(have, 2)]


# Siparişin gelebileceği masalar: [{no, kind}]
func seat_pay(no: int) -> float:
	var at: Dictionary = item(no) if no > HEARTH_NO else {}
	return WING_PAY if not at.is_empty() and at["c"] in WING else 1.0


func order_tables() -> Array:
	var from: Array = _live if drafting else items
	return from.filter(func(i): return i["id"] in TABLES).map(func(i): return {"no": i["no"], "kind": table_kind(i["c"], _live_heat if drafting else [hearth, big_hearth], from)})


# ---------- haftanın eli ----------
func hand_open() -> bool:
	return not drafting and items.any(func(i): return i["id"] == "zar_masasi") and not (_hand_now() and hand["done"])


func _hand_now() -> bool:
	return hand.get("week", -1) == bank.week


# Bu hafta atılmış ve alınmamış zarlar; yoksa boş
func hand_dice() -> Array:
	return hand["dice"] if _hand_now() and not hand["done"] else []


func hand_tries() -> int:
	return HAND_TRIES + int("seven" in bank.medals) + int(bank.stories.finished("dice"))


func hand_left() -> int:
	return maxi(0, hand_tries() - hand["tries"]) if _hand_now() else hand_tries()


func throw_hand() -> bool:
	if not hand_open() or hand_left() <= 0:
		return false
	hand = {"week": bank.week, "dice": [randi_range(1, 6), randi_range(1, 6)], "tries": hand_tries() - hand_left() + 1, "done": false}
	bank.stories.on_hand(hand["dice"][0] + hand["dice"][1])
	return true


func hand_prize(id: String) -> int:
	var d := hand_dice()
	if d.is_empty():
		return 0
	var total: int = d[0] + d[1]
	return maxi(total * HAND_UNIT[id], roundi(bank.made_last.get(id, 0) * total / 100.0)) * (2 if "dicers" in bank.districts else 1)


# Döner: alınan miktar
func take_hand(id: String) -> int:
	var n := hand_prize(id) if hand_open() and HAND_UNIT.has(id) else 0
	if n > 0:
		hand["done"] = true
		bank.refund({id: n})      # toplanan mal sayılmaz: gelecek haftanın elini büyütmesin
		bank.interior_changed.emit()
	return n


# ---------- bedel ----------
func next_cost() -> Dictionary:
	return bank.tavern_cost(cells.size() + 1)


# k. oda hücresi (iki oda birlikte sayılır). Misafir odası odun, kiler taş ister. taverna_ici_bedel.md bölüm 3
func room_cost(c: Vector2i) -> Dictionary:
	var k := rooms.size() + 2
	var cellar := c in CELLAR
	return bank.carved({"gold": 350 * k, "wood": (100 if cellar else 250) * k, "stone": (250 if cellar else 100) * k})


func cell_cost(c: Vector2i) -> Dictionary:
	if upstairs(c):
		return annex_cost(floor_of(c))
	return next_cost() if c in GROW else (wing_cost() if c in WING else room_cost(c))


func wing_cost() -> Dictionary:
	return bank.carved(WING_COST[mini(wing.size(), WING.size() - 1)])


# Salonun açılmamış yerleri: önce ilk altı hücre, onlar bitince kanat
func hall_plots() -> Array:
	var left := GROW.filter(func(c): return not c in cells)
	return left if not left.is_empty() else WING.filter(func(c): return not c in wing)


func grow_cost() -> Dictionary:
	return next_cost() if cells.size() < GROW.size() else wing_cost()


# Fıçı istiflerinin stok sınırına kattığı bira (GameManager.beer_goal). Taslakta eski düzen geçer.
func beer_kept() -> int:
	return STACK_BEER * stacks()


func stacks() -> int:
	return (_live if drafting else items).filter(func(i): return i["id"] == "fici_istifi").size()


# Bu gece dolu yataklar ve birinin bıraktığı para. Taslakta eski düzen geçer.
func beds() -> int:
	return (_live if drafting else items).filter(func(i): return i["id"] == "yatak").size()


func bed_pay() -> int:
	return roundi((BED_PAY[0] + BED_PAY[1] * bank.tavern_level) * (1.0 + comfort() / 100.0))


# Satın alma bedeli; depoda varsa (store) ödenmez
func item_cost(id: String) -> Dictionary:
	return bank.carved(TABLE_COST if id in TABLES else DECOR.get(id, FURNITURE.get(id, FUN.get(id, LODGE.get(id, {}).get("cost", {})))))


# ---------- taslak ----------
func begin():
	if drafting:
		return
	_match_level(bank.tavern_level)
	grant_prizes()
	drafting = true
	_live_heat = [hearth, big_hearth]
	_steps = []
	_live = items.duplicate(true)


func _won(id: String) -> bool:
	match id:
		"altin_kupa": return bank.get("legend_shown") == true
		"sapka_nazmi": return bank.get("stories") != null and bank.stories.finished("promise")
		"flama_taskale", "flama_kurucay", "flama_yedikuyu": return bank.get("army") != null and bank.army.friend(PRIZES[id])
	var medals: Variant = bank.get("medals")
	return medals is Array and PRIZES[id] in medals


# Kazanılıp henüz ne asılı ne depoda olan nişan ve kupa depoya konur. Döner: yeni bir şey geldi mi
func grant_prizes() -> bool:
	var out := false
	for id in PRIZES:
		if _won(id) and store.get(id, 0) == 0 and not items.any(func(i): return i["id"] == id):
			_store(id, 1)
			out = true
	return out


# Döner: masa kuralı şimdi mi başladı
func commit() -> bool:
	if not drafting:
		return false
	var started := not arranged and _touched()
	arranged = arranged or started
	drafting = false
	_steps = []
	_live = []
	for o in bank.orders:      # depoya kalkan masanın siparişi masasız kalır
		if item(o.get("table", -1)).is_empty():
			o["table"] = -1
	var grew: bool = cells.size() > bank.tavern_level
	bank.tavern_level = cells.size()
	bank.interior_changed.emit()
	if grew:
		bank.tavern_grew.emit(cells.size())
	return started


func can_undo() -> bool:
	return not _steps.is_empty()


func undo() -> bool:
	if not can_undo():
		return false
	var step: Dictionary = _steps.pop_back()
	var b: Dictionary = step["before"]
	cells.assign(b["cells"])
	wing.assign(b["wing"])
	rooms.assign(b["rooms"])
	annex = b["annex"]
	built = b["built"]
	hearth = b["hearth"]
	big_hearth = b["big_hearth"]
	items.assign(b["items"])
	store = b["store"]
	next = b["next"]
	bank.refund(step["cost"])
	bank.interior_changed.emit()
	return true


func _touched() -> bool:
	return _steps.any(func(s): return s["table"])


# Adımı yazar ve bedeli keser; değişiklik bundan sonra yapılır
func _step(cost: Dictionary, table: bool):
	_steps.append({"before": {"cells": cells.duplicate(), "wing": wing.duplicate(), "rooms": rooms.duplicate(), "annex": annex.duplicate(true), "built": built.duplicate(), "hearth": hearth, "big_hearth": big_hearth, "items": items.duplicate(true), "store": store.duplicate(), "next": next}, "cost": cost, "table": table})
	bank.spend(cost)


# ---------- hücre ----------
func why_open(c: Vector2i) -> String:
	if is_open(c):
		return "Burası zaten açık."
	if not c in GROW:
		var why := why_room(c)
		if why != "":
			return why
	return "" if bank.can_afford(cell_cost(c)) else bank.missing_text(cell_cost(c))


# Oda hücresinin parası dışındaki engeli
func why_room(c: Vector2i) -> String:
	if c in WING:
		return "" if cells.size() == GROW.size() else "Önce salonu bitir."
	var n := floor_of(c)
	if n != 0 and c in FLOOR.get(n, {}).get("plots", []):
		if not floor_ready(n):
			return "Önce mahzeni kazdır." if n < 0 else "Önce %s çık." % ("üst katı" if n == 1 else "çatı katını")
		return "" if floor_tiles(n).any(func(o): return touching(o, c)) else "Önce yanındaki yeri aç."
	if not c in GUEST + CELLAR:
		return "Burası açılamaz."
	if cells.size() < ROOM_LEVEL:
		return "Önce salonu büyüt (%d hücre)." % ROOM_LEVEL
	var room := GUEST if c in GUEST else CELLAR
	if c in CELLAR and not CELLAR_MOUTH in cells:
		return "Önce salonun sağ ortadaki hücresini aç."
	if c == room[2] and not (room[0] in rooms or room[1] in rooms):      # uçtaki hücre kapıya değmez
		return "Önce kapının yanındaki hücreyi aç."
	return ""


# Bugün satın alınabilecek oda hücreleri (parası sayılmaz)
func room_plots() -> Array:
	return (GUEST + CELLAR).filter(func(c): return not c in rooms and why_room(c) == "")


func open_cell(c: Vector2i) -> bool:
	if not drafting or why_open(c) != "":
		return false
	_step(cell_cost(c), false)
	(cells if c in GROW else (wing if c in WING else (annex[floor_of(c)] if upstairs(c) else rooms))).append(c)
	for i in items.duplicate():      # duvarı kalkan süs depoya döner; geri al yerine asar
		if i["id"] in WALL and not has_wall(i["c"], i["slot"]):
			items.erase(i)
			_store(i["id"], 1)
	bank.interior_changed.emit()
	return true


func open_next() -> bool:
	for c in GROW:
		if not c in cells:
			return open_cell(c)
	return false


# ---------- eşya ----------
func _can_hold(c: Vector2i) -> bool:
	return is_open(c) and not c in [COUNTER, hearth, GUEST_GATE, CELLAR_GATE, entrance(cells)] and not is_gate(c)


# Küçük ocağın yerine büyüğü geçer. Isınan masaların siparişi değişeceği için masa kuralını başlatır.
func buy_hearth() -> bool:
	if not drafting or big_hearth or not bank.can_afford(BIG_HEARTH_COST):
		return false
	_step(BIG_HEARTH_COST, true)
	big_hearth = true
	bank.interior_changed.emit()
	return true


# Ocak bacası için salonun arka duvarında bütün bir hücre ister
func _why_hearth(c: Vector2i) -> String:
	if c == hearth:
		return ""
	if not is_open(c):
		return "Önce burayı aç."
	if c.y != 0 or c in rooms or upstairs(c):
		return "Ocak salonun arka duvarına konur."
	if c == COUNTER:
		return "Burası dolu."
	return "Önce burayı boşalt." if items.any(func(i): return i["c"] == c) else ""


# Avizenin o hücrede durabileceği dönüşler: direğin yeri boş olmalı
func avize_turns(c: Vector2i) -> Array:
	return POLE.keys().filter(func(r): return not int(r) in POTS.get(c, []) and POLE[r].all(func(s): return item_at(c, s).is_empty()))


# no: taşınan eşyanın numarası; -1 = depodan ya da yeni
func why_place(id: String, c: Vector2i, no := -1, slot := "big") -> String:
	if no == HEARTH_NO:
		return _why_hearth(c)
	if not slot in slots_of(id):
		return "Bu eşya konamaz."
	if not is_open(c):
		return "Önce burayı aç."
	if c in [entrance(cells), GUEST_GATE, CELLAR_GATE]:
		return "Kapının önü boş kalmalı."
	if is_gate(c):
		return "Merdivenin başı boş kalmalı."
	if id in LODGE and floor_of(c) < 1:
		return "Bu oda üst kata kurulur."
	if id == "oda_yatakhane" and floor_of(c) == 2:
		return "Çatı basık, ranza sığmaz."
	if id == "avize" and upstairs(c):
		return "Avize salona asılır."
	if not _can_hold(c):
		return "Burası dolu."
	if (id in TABLES or id in FUN) and (c in rooms or upstairs(c)):
		return "%s salona konur." % ("Masa" if id in SEATED else "Sahne")
	if id == "sahne" and POTS.has(c):
		return "Saksı yer bırakmıyor."
	if id == "yatak" and not c in GUEST:
		return "Yatak misafir odasına konur."
	if id == "fici_istifi" and not _homely(id, c):
		return "Fıçı istifi kilere konur."
	if id == VAT and not _homely(id, c):
		return "Büyük fıçı mahzene konur."
	var lamp := item_at(c, "top")
	if id == "avize":
		if not lamp.is_empty() and lamp["no"] != no:
			return "Burada avize var."
		if avize_turns(c).is_empty():
			return "Avizenin direğine yer yok."
	elif not lamp.is_empty() and slot in POLE[lamp["rot"]]:
		return "Avizenin direği burada."
	if id in PRIZES and no < 0 and store.get(id, 0) == 0:
		return "Bu satılmaz, kazanılır."
	if slot.begins_with("w") and not has_wall(c, slot):
		return "Burada arka duvar yok."
	if _shelf_clash(id, c, no, slot):
		return "Kiler rafı buraya sığmaz." if id == FLOOR_SHELF else "Yanındaki eşya yer bırakmıyor."
	var from := item(no)
	if id in SEATED and corners(c).size() > TABLE_CORNERS:
		return "Süsler masaya yer bırakmıyor."
	if slot.begins_with("s"):
		if int(slot.substr(1)) in POTS.get(c, []):
			return "Burası dolu."
		if item_at(c, slot).is_empty() and has_table(c) and corners(c, no).size() >= TABLE_CORNERS:
			return "Masanın yanında en çok %d süs durur." % TABLE_CORNERS
	if id in SEATED and not from.is_empty() and not item_at(c).is_empty() and corners(from["c"]).size() > TABLE_CORNERS:
		return "Süsler masaya yer bırakmıyor."
	if no >= 0:
		return ""      # doluysa yer değişir
	if not item_at(c, slot).is_empty():
		return "Burası dolu."
	if id in FUN and items.any(func(i): return i["id"] == id):
		return "Bundan bir tane konur."
	if store.get(id, 0) == 0 and id in FURNITURE and items.filter(func(i): return i["id"] == id).size() >= furniture_max(id):
		return "En çok %d tane konur." % furniture_max(id)
	if id == "oda_konak" and nobles(floor_of(c)) >= NOBLE_MAX:
		return "Bir katta en çok %d konak odası olur." % NOBLE_MAX
	if store.get(id, 0) > 0 or bank.can_afford(item_cost(id)):
		return ""
	return bank.missing_text(item_cost(id))


# Oda eşyası kendi yerinde mi
static func _homely(id: String, c: Vector2i) -> bool:
	match id:
		"yatak": return c in GUEST
		"fici_istifi": return c in CELLAR or floor_of(c) == -1
	return floor_of(c) == -1


func furniture_max(id: String) -> int:
	if id == VAT:
		return FLOOR[-1]["plots"].size() + FLOOR[-1]["first"].size()
	return FURNITURE_MAX + (DEEP_STACKS if id == "fici_istifi" and floor_ready(-1) else 0)


func nobles(n: int) -> int:
	return items.filter(func(i): return i["id"] == "oda_konak" and floor_of(i["c"]) == n).size()


func place(id: String, c: Vector2i, rot: int, slot := "big") -> bool:
	if not drafting or why_place(id, c, -1, slot) != "":
		return false
	rot = _fit_rot(id, c, rot)
	var stored: bool = store.get(id, 0) > 0
	_step({} if stored else item_cost(id), id in TABLES or id in FUN)
	if stored:
		_store(id, -1)
	items.append({"no": next, "id": id, "c": c, "slot": slot, "rot": posmod(rot, 6)})
	next += 1
	bank.interior_changed.emit()
	return true


func _fit_rot(id: String, c: Vector2i, rot: int) -> int:
	rot = posmod(rot, 6)
	return rot if id != "avize" or rot in avize_turns(c) else avize_turns(c)[0]


# Yalnız dönüş değişirse masa kuralı başlamaz
func move(no: int, c: Vector2i, rot: int, slot := "big") -> bool:
	var i := item(no)
	if not drafting or i.is_empty() or why_place(i["id"], c, no, slot) != "":
		return false
	if no == HEARTH_NO:
		if c != hearth:
			_step({}, true)
			hearth = c
			bank.interior_changed.emit()
		return true
	rot = _fit_rot(i["id"], c, rot)
	if i["c"] == c and i["rot"] == rot and i["slot"] == slot:
		return true
	var other := item_at(c, slot)
	_step({}, i["c"] != c and (i["id"] in TABLES or i["id"] in FUN or other.get("id", "") in TABLES or other.get("id", "") in FUN))
	if not other.is_empty() and other != i:
		other["c"] = i["c"]
		other["slot"] = i["slot"]
	i["c"] = c
	i["slot"] = slot
	i["rot"] = rot
	bank.interior_changed.emit()
	return true


func put_away(no: int) -> bool:
	var i := item(no)
	if not drafting or i.is_empty() or no == HEARTH_NO or vats.has(no):      # dolu fıçı kalkmaz
		return false
	_step({}, i["id"] in TABLES or i["id"] in FUN)
	items.erase(i)
	_store(i["id"], 1)
	bank.interior_changed.emit()
	return true


func _store(id: String, n: int):
	store[id] = store.get(id, 0) + n
	if store[id] <= 0:
		store.erase(id)


# ---------- kayıt ----------
# Taslak açıkken bitmiş gibi yazılır (save_level ile birlikte): ödenen para kaybolmaz, yalnız geri alma hakkı düşer
func to_save() -> Dictionary:
	return {"v": 1, "cells": cells.map(func(c): return [c.x, c.y]), "wing": wing.map(func(c): return [c.x, c.y]), "rooms": rooms.map(func(c): return [c.x, c.y]), "loft": annex[1].map(func(c): return [c.x, c.y]), "loft_week": built[1], "attic": annex[2].map(func(c): return [c.x, c.y]), "attic_week": built[2], "deep": annex[-1].map(func(c): return [c.x, c.y]), "deep_week": built[-1], "vats": vats.keys().map(func(no): return [no, vats[no]]), "hearth": [hearth.x, hearth.y], "big_hearth": big_hearth, "hand": hand.duplicate(true), "arranged": arranged or _touched(), "next": next, "store": store.duplicate(),
		"items": items.map(func(i): return {"no": i["no"], "id": i["id"], "q": i["c"].x, "r": i["c"].y, "slot": i["slot"], "rot": i["rot"]})}


func save_level() -> int:
	return cells.size() if drafting else bank.tavern_level


# d boşsa (yeni oyun ve 0.6 öncesi kayıt) ilk level hücre açık, iki masa hediye. Bozuk alan atlanır, sinyal çıkmaz.
func from_save(d: Variant, level: int):
	cells = []
	wing = []
	rooms = []
	annex = {1: [], 2: [], -1: []}
	built = {1: 0, 2: 0, -1: 0}
	vats = {}
	hearth = HEARTH
	big_hearth = false
	hand = {}
	items = []
	store = {}
	arranged = false
	drafting = false
	next = 1
	_steps = []
	_live = []
	if not d is Dictionary or d.is_empty():
		for c in GIFTS:
			items.append({"no": next, "id": "masa_altigen", "c": c, "slot": "big", "rot": 0})
			next += 1
		_match_level(level)
		return
	arranged = d.get("arranged") is bool and d["arranged"]
	for c in _list(d.get("cells")):
		if c is Array and c.size() == 2:
			var at := Vector2i(_int(c[0], -99), _int(c[1], -99))
			if at in GROW and not at in cells:
				cells.append(at)
	for c in _list(d.get("wing")):
		if c is Array and c.size() == 2:
			var at := Vector2i(_int(c[0], -99), _int(c[1], -99))
			if at in WING and not at in wing:
				wing.append(at)
	for c in _list(d.get("rooms")):
		if c is Array and c.size() == 2 and not Vector2i(_int(c[0], -99), _int(c[1], -99)) in rooms:
			rooms.append(Vector2i(_int(c[0], -99), _int(c[1], -99)))
	for n in SAVED:
		built[n] = maxi(0, _int(d.get(SAVED[n] + "_week"), 0))
		for c in _list(d.get(SAVED[n])):
			if c is Array and c.size() == 2:
				annex[n].append(Vector2i(_int(c[0], -99), _int(c[1], -99)))
	for v in _list(d.get("vats")):
		if v is Array and v.size() == 2:
			vats[_int(v[0], -1)] = _int(v[1], bank.week)
	var at_h: Variant = d.get("hearth")
	if at_h is Array and at_h.size() == 2:
		hearth = Vector2i(_int(at_h[0], -99), _int(at_h[1], -99))
	big_hearth = d.get("big_hearth") is bool and d["big_hearth"]
	var h: Variant = d.get("hand")
	if h is Dictionary and h.get("dice") is Array and h["dice"].size() == 2:
		hand = {"week": _int(h.get("week"), -1), "dice": h["dice"].map(func(n): return clampi(_int(n, 1), 1, 6)), "tries": clampi(_int(h.get("tries"), HAND_TRIES), 1, HAND_TRIES + 2), "done": h.get("done") is bool and h["done"]}
	var kept: Variant = d.get("store")
	if kept is Dictionary:
		for id in kept:
			if _int(kept[id], 0) > 0:
				store[str(id)] = _int(kept[id], 0)
	next = maxi(1, _int(d.get("next"), 1))
	var used := {}
	for i in _list(d.get("items")):
		if not i is Dictionary or not i.get("id") is String:
			continue
		var no := _int(i.get("no"), -1)
		if no < 1 or used.has(no):
			no = -1      # numarası aşağıda verilir
		else:
			used[no] = true
			next = maxi(next, no + 1)
		items.append({"no": no, "id": i["id"], "c": Vector2i(_int(i.get("q"), -99), _int(i.get("r"), -99)), "slot": str(i.get("slot", "big")), "rot": posmod(_int(i.get("rot"), 0), 6)})
	for i in items:
		if i["no"] < 0:
			i["no"] = next
			next += 1
	_match_level(level)


# Onarım: hücre sayısı seviyeye uyar; yeri kapalı, yasak veya dolu olan ya da tanınmayan eşya depoya gider
func _match_level(level: int):
	level = clampi(level, 0, GROW.size())
	while cells.size() > level:
		cells.pop_back()
	for c in GROW:
		if cells.size() < level and not c in cells:
			cells.append(c)
	if cells.size() < GROW.size():
		wing.clear()
	var had := rooms.duplicate()      # açılamayacak oda hücresi atılır
	rooms.clear()
	for c in had:
		if why_room(c) == "":
			rooms.append(c)
	for n in FLOOR:
		if built[n] > 0 and _why_under(n) != "":      # merdivensiz kat olmaz
			built[n] = 0
		var up: Array = annex[n]
		annex[n] = []
		for c in up:
			if c in FLOOR[n]["plots"] and not c in annex[n] and why_room(c) == "":
				annex[n].append(c)
	if hearth.y != 0 or hearth == COUNTER or not hearth in START + cells:
		hearth = HEARTH
	var seen := {}
	for i in items.duplicate():
		var spot := [i["c"], i["slot"]]
		var corner: bool = (i["slot"] as String).begins_with("s")
		var bad: bool = not i["slot"] in slots_of(i["id"]) or not _can_hold(i["c"]) or seen.has(spot)
		if not bad and corner:      # masası olan hücrede fazla köşe, sabit saksının köşesi
			bad = int((i["slot"] as String).substr(1)) in POTS.get(i["c"], []) or has_table(i["c"]) and corners(i["c"]).size() > TABLE_CORNERS
		if not bad and (i["id"] in TABLES or i["id"] in FUN):
			bad = i["c"] in rooms or upstairs(i["c"]) or i["id"] == "sahne" and _shelf_clash(i["id"], i["c"], i["no"], i["slot"])
		if not bad and i["id"] in FURNITURE:
			bad = not _homely(i["id"], i["c"]) or _shelf_clash(i["id"], i["c"], i["no"], i["slot"])
		if not bad and i["id"] == "avize":
			bad = upstairs(i["c"]) or not i["rot"] in avize_turns(i["c"])
		if not bad and i["id"] in LODGE:
			bad = floor_of(i["c"]) < 1 or i["id"] == "oda_yatakhane" and floor_of(i["c"]) == 2
		if not bad and i["id"] in WALL:
			bad = not has_wall(i["c"], i["slot"]) or _shelf_clash(i["id"], i["c"], i["no"], i["slot"])
		if bad:
			items.erase(i)
			_store(i["id"], 1)
		else:
			seen[spot] = true
	for no in vats.keys():
		if item(no).get("id", "") != VAT:
			vats.erase(no)


static func _int(v: Variant, other: int) -> int:
	return int(v) if v is float or v is int else other


static func _list(v: Variant) -> Array:
	return v if v is Array else []
