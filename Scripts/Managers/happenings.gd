extends RefCounted
# Mevsim olayları (studio/tasarim/mevsimler.md): mevsimin ikinci haftasında kapıya biri gelir, iki seçenek sunar.
# Seçmemek serbest. Bedeller oyuncunun geçen haftasına göre büyür. Görev misafirleri olay haftasında gelmez.

const FIRST := 4                  # ilk olay haftası: ilk ilkbahar yalnız öğrenmek için
const ARRIVE := 12.0              # haftanın bu saniyesinde gelir
const LEAVE := 95.0               # bu saniyede gider
const EVENTS := {
	"spring": {"name": "Çamura saplanan kervan", "who": "Kervancı", "model": "char_villager_b",
		"quote": "Kervanımız çamura saplandı, bu hafta buradayız. Bize yardım eder misin?",
		"a": "Tekerlekleri onar", "b": "İşe al"},
	"summer": {"name": "Yaz panayırı", "who": "Panayırcı", "model": "char_patron_b",
		"quote": "Bu akşam köyünde panayır kuruyoruz. Sen de katılmak ister misin?",
		"a": "Meydana bira fıçısı koy", "b": "Ozan tut"},
	"autumn": {"name": "Hasat şenliği", "who": "Muhtar", "model": "char_villager_a",
		"quote": "Hasat bitti, ambarlar doldu. Herkes için bir şenlik yapalım mı?",
		"a": "Şenliğe buğday ver", "b": "İşçilere izin ver"},
	"winter": {"name": "Karda kalan yolcular", "who": "Yolcu", "model": "char_patron_a",
		"quote": "Kar yolu kapattı, sekiz kişiyiz. Bizi bu gece misafir eder misin?",
		"a": "Sıcak bir akşam ver", "b": "Salonda yatır"},
}
const HELPERS := 1.2              # kervancılar odun ve taş toplar
const REST := [0.9, 1.3]          # izin haftası, sonraki hafta
const FAIR := 2.0                 # panayır akşamı gelen müşteri

signal changed
signal told(text: String)

var bank: Node                    # GameManager
var picked := ""                  # "" | "spring:a" ...; seçildiği haftayla birlikte yaşar
var week := 0                     # seçimin haftası
var due := 0                      # kış yolcularının sabah ödeyeceği altın


func _init(p_bank: Node):
	bank = p_bank


func is_week(w: int = bank.week) -> bool:
	return bank.seasons.on and w >= FIRST and w % bank.seasons.LENGTH == 0


func here() -> bool:
	return is_week() and week != bank.week and not bank.week_pending and bank.week_time >= ARRIVE and bank.week_time < LEAVE


func info() -> Dictionary:
	return EVENTS[bank.seasons.now()]


func _share(kind: String, least: int, part: float) -> int:      # geçen hafta toplananın payı, onluk
	return maxi(least, roundi(bank.made_last.get(kind, 0) * part / 10.0) * 10)


func cost(pick: String) -> Dictionary:
	match bank.seasons.now() + ":" + pick:
		"spring:a": return {"wood": _share("wood", 60, 0.2)}
		"summer:a": return {"beer": 20 + 4 * bank.tavern_level}
		"summer:b": return {"gold": 300 + 100 * bank.tavern_level}
		"autumn:a": return {"wheat": _share("wheat", 60, 0.2)}
		"winter:a": return {"beer": 15 + 2 * bank.tavern_level}
	return {}


func rooms_pay() -> int:
	return 80 * (bank.tavern_level + 1) + bank.interior.beds() * bank.interior.bed_pay()


func words(pick: String) -> String:
	match bank.seasons.now() + ":" + pick:
		"spring:a", "winter:a": return "1 hatır kazanırsın."
		"spring:b": return "Bu hafta %20 fazla odun ve taş gelir."
		"summer:a": return "Bu akşam iki kat müşteri gelir."
		"summer:b": return "Hemen 3 itibar kazanırsın."
		"autumn:a": return "Hemen 2 itibar kazanırsın."
		"autumn:b": return "Bu hafta %10 az, gelecek hafta %30 fazla toplarlar."
		"winter:b": return "Hafta sonuna dek bir masa dolu kalır. Sabah %d altın bırakırlar." % rooms_pay()
	return ""


# Boş metin: seçilebilir
func why(pick: String) -> String:
	if not here():
		return "Gittiler."
	if words(pick) == "1 hatır kazanırsın." and bank.favors >= bank.FAVOR_MAX:
		return "Hatırın dolu."
	for k in cost(pick):
		if bank.resources[k] - bank.reserved(k) < cost(pick)[k]:
			return "Ayıracak %s yetmiyor." % bank.RES_TR[k]
	return ""


func choose(pick: String) -> bool:
	if why(pick) != "":
		return false
	var pay := cost(pick)
	due = rooms_pay() if bank.seasons.now() + ":" + pick == "winter:b" else 0
	picked = bank.seasons.now() + ":" + pick
	week = bank.week
	for k in pay:
		bank.add_resource(k, -pay[k])
	match picked:
		"spring:a", "winter:a": bank.favors += 1
		"summer:b": bank.reputation += 3
		"autumn:a": bank.reputation += 2
	changed.emit()
	return true


func _on(what: String, after := 0) -> bool:
	return picked == what and bank.week == week + after


func harvest(kind: String) -> float:
	if _on("spring:b") and kind in ["wood", "stone"]:
		return HELPERS
	return REST[0] if _on("autumn:b") else (REST[1] if _on("autumn:b", 1) else 1.0)


func evening() -> float:
	return FAIR if _on("summer:a") else 1.0


func keeps_table() -> bool:
	return _on("winter:b")


# Süren etkinin sözü, tabelanın ipucunda
func now_words() -> String:
	if _on("spring:b"): return "Kervancılar çalışıyor: %20 fazla odun ve taş."
	if _on("summer:a"): return "Bu akşam panayır var: iki kat müşteri."
	if _on("autumn:b"): return "İşçiler izinli: %10 az toplarlar."
	if _on("autumn:b", 1): return "İşçiler dinlendi: %30 fazla toplarlar."
	if _on("winter:b"): return "Yolcular bir masada kalıyor, sabah %d altın bırakacaklar." % due
	return ""


func new_week():
	if due > 0:
		var n := due
		due = 0
		bank.add_resource("gold", n)
		told.emit("Yolcular yola çıktı, %d altın bıraktılar." % n)
	elif _on("autumn:b", 1):
		told.emit(now_words())


func to_save() -> Dictionary:
	return {"picked": picked, "week": week, "due": due}


func from_save(d: Dictionary):
	picked = str(d.get("picked", ""))
	week = int(d.get("week", 0))
	due = int(d.get("due", 0))
