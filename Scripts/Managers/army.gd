extends RefCounted
# Ordu ve komşu köy Taşkale (studio/tasarim/ordu.md, dilim 1). Yer village.gd'de, tahta army_ui.gd'de, savaşın kuralı savas.gd'de.
# Akış: elçi gelir -> ticaret, meydan ya da yol parası -> iş bitince bir sonraki elçi. Savaşı hep oyuncu başlatır.

const STAGE := 2                       # kasabada açılır
const BARRACKS_COST := {"wood": 300, "stone": 200}
const TEAMS := {
	"shield": {"name": "Kalkanlılar", "model": "char_shield", "cost": {"gold": 400, "stone": 60}, "text": "Güç 2. Yenilseler de sancak geri gitmez."},
	"archer": {"name": "Okçular", "model": "char_archer", "cost": {"gold": 400, "wood": 100}, "text": "Güç 1. Yandaki cephelere de 1 güç verir."},
}
const MAX_TEAMS := 3
const LEAST_TEAMS := 2                 # daha azıyla iki cephe tutulmaz
const MORALE := {2: 0, 3: 10, 4: 20}   # zar sayısı -> takım başına bira
const FRIEND := 3                      # dost sayılan adım
const STRENGTH := [12, 15, 18]         # adıma göre Taşkale'nin tur gücü
const GAIN := {1: 2, 0: 1, -1: 0}      # savaş sonucu -> adım
const GOODS := {"wood": 150, "wheat": 100, "beer": 60}
const TOLL := 500
const TOLL_GROWTH := 1.5
const ENVOY_TIME := 90.0               # haftanın bu saniyesinde gelir, ertesi hafta aynı saatte gider
const ENVOY_GAP := 2                   # iş bittikten kaç hafta sonra yenisi gelir
const MASONS := 0.75                   # dost Taşkale: kışla, kapı ve kalkanlı takımın taşı

signal changed
signal told(what: String, info: Dictionary)   # "envoy" | "cut" | "joined" | "traded" | "friend" | "war"

var bank: Node                         # GameManager
var barracks := false                  # village.gd yazar
var teams: Array = []                  # {type, rest}: rest numaralı hafta bitene dek dinlenir
var recruit := ""                      # masada toplanan takım, hafta sonunda katılır
var steps := 0                         # Taşkale'yle dostluk
var lesson := false                    # yenildikten sonraki savaşta bir zar fazla
var tolls := 0
var envoy := false                     # elçi tavernada
var envoy_week := 0                    # elçi bu hafta gelir ya da geldi
var cut_week := 0                      # bu hafta yol kesik: bir müşteri yeri eksik
var deal := ""                         # "" | "trade" | "war"
var given := {}                        # ticarette verilen mal
var dice := 3                          # seçilen moral: MORALE'daki zar sayısı
var hold := false                      # bira sefere ya da ticarete kalsın, masalara gitmesin
var sortie := {}                       # süren sefer {dice, seed, strength, who, kinds, lesson}; birası ödendi


func _init(p_bank: Node):
	bank = p_bank


func open() -> bool:
	return bank.stage >= STAGE


func friend() -> bool:
	return steps >= FRIEND


# ---------- hafta ----------
func tick():
	if not open() or friend() or bank.week_pending:
		return
	if envoy and (bank.week > envoy_week + 1 or bank.week == envoy_week + 1 and bank.week_time >= ENVOY_TIME):
		envoy = false                  # cevap alamadan döndü
		cut_week = bank.week + 1
		envoy_week = bank.week + ENVOY_GAP
		told.emit("cut", {})
		changed.emit()
	elif not envoy and deal == "" and bank.week >= envoy_week and bank.week_time >= ENVOY_TIME:
		envoy = true
		envoy_week = bank.week
		told.emit("envoy", {})
		changed.emit()


func new_week():
	if recruit != "":
		teams.append({"type": recruit, "rest": 0})
		told.emit("joined", {"type": recruit})
		recruit = ""
	changed.emit()


func road_cut() -> bool:
	return cut_week == bank.week


# ---------- elçi ----------
func toll() -> int:
	return roundi(TOLL * pow(TOLL_GROWTH, tolls))


func pay_toll() -> bool:
	if not envoy or bank.resources["gold"] < toll():
		return false
	bank.add_resource("gold", -toll())
	tolls += 1
	envoy = false
	envoy_week = bank.week + ENVOY_GAP
	changed.emit()
	return true


# Elçiye söz ver ya da sözü değiştir; verilen mal durur
func set_deal(kind: String) -> bool:
	if not (envoy or deal != "") or not kind in ["trade", "war"] or not sortie.is_empty():
		return false
	envoy = false
	deal = kind
	changed.emit()
	return true


func _step(n: int):
	var was := friend()
	steps = mini(FRIEND, steps + n)
	if friend() and not was:
		told.emit("friend", {})


# Masalardan saklanan bira; GameManager.reserved sayar
func held() -> int:
	if not hold or not sortie.is_empty():
		return 0
	if deal == "war":
		return beer_for(dice) if ready_teams().size() >= LEAST_TEAMS else 0
	return trade_left("beer") if deal == "trade" else 0


func _close_deal():
	deal = ""
	hold = false
	envoy_week = bank.week + ENVOY_GAP


# ---------- ticaret ----------
func trade_left(k: String) -> int:
	return GOODS[k] - given.get(k, 0)


func trade_room(k: String) -> int:     # siparişe ve şölene ayrılan verilmez
	return clampi(bank.resources[k] - bank.reserved(k) + (held() if k == "beer" else 0), 0, trade_left(k))


func give() -> int:
	if deal != "trade":
		return 0
	var sum := 0
	for k in GOODS:
		var n := trade_room(k)
		if n > 0:
			given[k] = given.get(k, 0) + n
			bank.add_resource(k, -n)
			sum += n
	if GOODS.keys().all(func(k): return trade_left(k) == 0):
		given = {}
		_close_deal()
		told.emit("traded", {})
		_step(1)
	if sum > 0:
		changed.emit()
	return sum


# ---------- kışla ----------
func masons(cost: Dictionary) -> Dictionary:
	if not friend() or not cost.has("stone"):
		return cost
	var out := cost.duplicate()
	out["stone"] = roundi(out["stone"] * MASONS)
	return out


func team_cost(type: String) -> Dictionary:
	return masons(TEAMS[type]["cost"])


# Neden şimdi takım toplanmaz; "" = toplanır. Bedel ayrıca sorulur.
func why_recruit() -> String:
	if not barracks:
		return "Önce kışlayı kur."
	if recruit != "":
		return "Haftada bir takım toplanır. Gönüllüler masada, hafta sonunda katılırlar."
	return "Kışla dolu." if teams.size() >= MAX_TEAMS else ""


func hire(type: String) -> bool:
	if why_recruit() != "" or not bank.can_afford(team_cost(type)):
		return false
	bank.spend(team_cost(type))
	recruit = type
	changed.emit()
	return true


func ready_teams() -> Array:           # takım numaraları
	return range(teams.size()).filter(func(i): return teams[i]["rest"] < bank.week)


# ---------- sefer ----------
func strength() -> int:
	return STRENGTH[mini(steps, STRENGTH.size() - 1)]


func beer_for(n: int) -> int:
	return MORALE[n] * ready_teams().size()


func beer_room() -> int:
	return maxi(0, bank.resources["beer"] - bank.reserved("beer") + held())


func why_march() -> String:
	if deal != "war":
		return "Önce Taşkale'nin davetini kabul et."
	if not sortie.is_empty():
		return ""
	if ready_teams().size() < LEAST_TEAMS:
		return "En az %d dinlenmiş takım gerekir." % LEAST_TEAMS
	if beer_room() < beer_for(dice):
		return "Bu kadar bira yok: %d gerekir, ayrılmamış %d var." % [beer_for(dice), beer_room()]
	return ""


# Birayı öder, seferi kurar. Oyun savaşın ortasında kapanırsa aynı sefer bira ödenmeden yeniden başlar.
func march() -> bool:
	if why_march() != "":
		return false
	if sortie.is_empty():
		var who := ready_teams()
		bank.add_resource("beer", -beer_for(dice))
		sortie = {"dice": dice + int(lesson), "seed": randi() & 0x7fffffff, "strength": strength(), "who": who,
			"kinds": who.map(func(i): return teams[i]["type"]), "lesson": lesson}
		hold = false
		changed.emit()
	return true


# out: {result: 1 | 0 | -1, lost: geri itilen cephelerdeki takımların seferdeki sıraları}
func come_back(out: Dictionary) -> Dictionary:
	if sortie.is_empty():
		return {}
	var res := int(out["result"])
	var hurt := []
	if res < 0:                        # yenilince davet açık kalır: dinlen, bir zar fazlayla yine çık
		for i in out["lost"]:
			var t: Dictionary = teams[sortie["who"][int(i)]]
			t["rest"] = bank.week + 1
			hurt.append(t["type"])
	else:
		_close_deal()
	lesson = res < 0
	sortie = {}
	var was := steps
	_step(GAIN[res])
	var info := {"result": res, "steps": steps - was, "hurt": hurt}
	told.emit("war", info)
	changed.emit()
	return info


# ---------- kayıt ----------
func to_save() -> Dictionary:
	return {"teams": teams, "recruit": recruit, "steps": steps, "lesson": lesson, "tolls": tolls, "envoy": envoy, "envoy_week": envoy_week,
		"cut_week": cut_week, "deal": deal, "dice": dice, "hold": hold, "given": given, "sortie": sortie}


func from_save(d: Dictionary):
	barracks = false
	teams = []
	for t in d.get("teams", []):
		if TEAMS.has(t.get("type", "")) and teams.size() < MAX_TEAMS:
			teams.append({"type": t["type"], "rest": int(t.get("rest", 0))})
	recruit = str(d.get("recruit", "")) if TEAMS.has(d.get("recruit", "")) else ""
	steps = clampi(int(d.get("steps", 0)), 0, FRIEND)
	lesson = bool(d.get("lesson", false))
	tolls = int(d.get("tolls", 0))
	envoy = bool(d.get("envoy", false))
	envoy_week = int(d.get("envoy_week", 0))
	cut_week = int(d.get("cut_week", 0))
	deal = str(d.get("deal", ""))
	dice = int(d.get("dice", 3))
	if not MORALE.has(dice):
		dice = 3
	hold = bool(d.get("hold", false))
	given = {}
	for k in d.get("given", {}):
		if GOODS.has(k):
			given[k] = int(d["given"][k])
	sortie = {}
	var s: Dictionary = d.get("sortie", {})
	if not s.is_empty() and s["who"].all(func(i): return int(i) < teams.size()):
		sortie = {"dice": int(s["dice"]), "seed": int(s["seed"]), "strength": int(s["strength"]), "who": s["who"].map(func(i): return int(i)),
			"kinds": s["kinds"], "lesson": bool(s["lesson"])}
