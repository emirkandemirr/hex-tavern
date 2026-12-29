extends RefCounted
# Mevsimler (studio/tasarim/mevsimler.md). İkişer hafta sürer ve hafta sayısından okunur; kayda bir şey yazılmaz.
# mult() anahtarları: mal (toplanan), yemek (fiyat), crowd (gelen masa), wait (müşterinin sabrı), build (yol ve ev bedeli).

const LENGTH := 2                 # hafta
const ORDER := ["spring", "summer", "autumn", "winter"]
const ALL := {
	"spring": {"name": "İlkbahar", "good": {"build": 0.8}, "hard": {"game": 0.7},
		"good_text": "yol ve ev %20 ucuz", "hard_text": "av eti %30 az"},
	"summer": {"name": "Yaz", "good": {"crowd": 1.15}, "hard": {"wait": 0.85},
		"good_text": "%15 fazla müşteri", "hard_text": "müşteriler daha az bekler"},
	"autumn": {"name": "Sonbahar", "good": {"wheat": 1.3, "grape": 1.3}, "hard": {"crowd": 0.9},
		"good_text": "buğday ve üzüm %30 fazla", "hard_text": "%10 az müşteri"},
	"winter": {"name": "Kış", "good": {"stew": 1.15, "grill": 1.15}, "hard": {"wheat": 0.6, "grape": 0.6},
		"good_text": "yahni ve ızgara %15 pahalı", "hard_text": "buğday ve üzüm %40 az"},
}

var bank: Node                    # GameManager
var on := true                    # bot mevsimsiz oyunu ölçerken kapatır
var part := {}                    # mal -> sonraki yüke kalan kesir


func _init(p_bank: Node):
	bank = p_bank


func now(week: int = bank.week) -> String:
	return ORDER[maxi(0, week - 1) / LENGTH % ORDER.size()]


func title(week: int = bank.week) -> String:
	return ALL[now(week)]["name"]


# İlk yılın ilkbaharında oyuncu öğreniyor: zor yanı yok
func gentle(week: int = bank.week) -> bool:
	return week <= LENGTH


func mult(what: String, week: int = bank.week) -> float:
	if not on:
		return 1.0
	var s: Dictionary = ALL[now(week)]
	if what in ["wheat", "grape"] and s["hard"].has(what) and bank.work_built("aqueduct"):
		return 1.0
	return s["good"].get(what, 1.0 if gentle(week) else s["hard"].get(what, 1.0))


# Tavernaya gelen yük; kesir kaybolmaz, aynı malın sonraki yüküne eklenir
func yield_of(kind: String, n: int) -> int:
	var k: float = mult(kind) * bank.happenings.harvest(kind) * bank.inns.harvest(kind)
	if k == 1.0:
		return n
	var whole: float = n * k + part.get(kind, 0.0)
	part[kind] = whole - floorf(whole + 0.0001)
	return floori(whole + 0.0001)


# Geçen haftanın birasına bakan işlerin hedefi: buğday azaldıysa hedef de iner, çoğaldıysa yükselmez
func beer_form() -> float:
	return clampf(mult("wheat") / mult("wheat", bank.week - 1), 0.4, 1.0)


func words(week: int = bank.week) -> String:
	var s: Dictionary = ALL[now(week)]
	if now(week) == "winter" and bank.work_built("aqueduct"):
		return "%s: %s, su kemeri tarlaları koruyor." % [s["name"], s["good_text"]]
	return "%s: %s." % [s["name"], s["good_text"] if gentle(week) else s["good_text"] + ", " + s["hard_text"]]


# Hafta sonu özetinin son sözü; mevsim değişmiyorsa boş
func forecast() -> String:
	if now(bank.week + 1) != now():
		return "Haftaya mevsim değişiyor\n" + words(bank.week + 1)
	return "Kışa bir hafta kaldı. Buğday biriktir." if now() == "autumn" and not bank.work_built("aqueduct") else ""
