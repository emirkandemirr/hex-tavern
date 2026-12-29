extends RefCounted
# Ordu ve üç komşu köy (studio/tasarim/ordu.md, dilim 1 ve 2). Yer village.gd'de, tahta army_ui.gd'de, savaşın kuralı savas.gd'de.
# Akış: bir köyden elçi gelir -> ticaret, ziyafet, meydan ya da yol parası -> iş bitince sıradaki köyün elçisi. Savaşı hep oyuncu başlatır.

const STAGE := 2                       # kasabada açılır
const BARRACKS_COST := {"wood": 300, "stone": 200}
const TEAMS := {
	"shield": {"name": "Kalkanlılar", "model": "char_shield", "cost": {"gold": 400, "stone": 60}, "text": "Güç 2. Yenilince her cephede bir kez sancağı tutarlar."},
	"archer": {"name": "Okçular", "model": "char_archer", "cost": {"gold": 400, "wood": 100}, "text": "Güç 1. Yandaki cephelere de 1 güç verir."},
}
const MAX_TEAMS := 3
const LEAST_TEAMS := 2                 # daha azıyla iki cephe tutulmaz
const MORALE := {2: 0, 3: 10, 4: 20}   # zar sayısı -> takım başına bira
const FRIEND := 3                      # dost sayılan adım
const STRENGTH := [12, 15, 18]         # adıma göre köyün tur gücü
const GAIN := {1: 2, 0: 1, -1: 0}      # savaş sonucu -> adım
const FEAST := {"beer": 60}             # ziyafet: heyet, bira tamamlanana dek bir masa tutar
# best: köyün en sevdiği yol. Ticaret ve ziyafette bir adım fazla; meydan Taşkale'de zaten en hızlısı.
# İlk elçi Taşkale'den gelir, sonra sırayla. Türkçe ekler: gen -nin, with -yle, from -den.
const VILLAGES := {
	"taskale": {"name": "Taşkale", "gen": "Taşkale'nin", "with": "Taşkale'yle", "from": "Taşkale'den", "best": "war", "model": "char_envoy",
		"goods": {"wood": 150, "wheat": 100, "beer": 60}},
	"kurucay": {"name": "Kuruçay", "gen": "Kuruçay'ın", "with": "Kuruçay'la", "from": "Kuruçay'dan", "best": "feast", "model": "char_envoy_kurucay",
		"goods": {"wheat": 150, "beer": 40}},
	"yedikuyu": {"name": "Yedikuyu", "gen": "Yedikuyu'nun", "with": "Yedikuyu'yla", "from": "Yedikuyu'dan", "best": "trade", "model": "char_envoy_yedikuyu",
		"goods": {"gold": 300}},      # yanına zarla iki mal daha
}
const DICE_GOODS := {"wood": 150, "stone": 100, "wheat": 100, "beer": 40}
const FAVOR_WEEKS := 2                 # dost Yedikuyu: bu kadar haftada bir 1 hatır
# Surlar kapının iki yanına göre üç kol; sıraları meydandaki cepheler (sol, orta, sağ). Yerleri village.gd wall_edges'de.
const WALLS := {"left": "Sol kol", "middle": "Kapı kolu", "right": "Sağ kol"}
const WALL_COST := {"stone": 720}
const WALL_REPAIR := 0.25              # çatlayan kolun onarımı, bedelin bu kadarı
const RAID_EXTRA := 4                  # bize gelen köy bu kadar güçlü gelir; tam sur üç cephede 6 güç verir
const LOOT := 0.1                      # savunmada yenilirsek: istedikleri mal, elimizdekinin en çok bu kadarı
const HELPERS := "shield"              # dost Kuruçay'ın gönüllüleri
const TOLL := 500
const TOLL_GROWTH := 1.5
const ENVOY_TIME := 90.0               # haftanın bu saniyesinde gelir, ertesi hafta aynı saatte gider
const ENVOY_GAP := 2                   # iş bittikten kaç hafta sonra yenisi gelir
const MASONS := 0.75                   # dost Taşkale: kışla, kapı ve kalkanlı takımın taşı

signal changed
signal told(what: String, info: Dictionary)   # "envoy" | "cut" | "joined" | "traded" | "friend" | "favor" | "raid" | "war"

var bank: Node                         # GameManager
var barracks := false                  # village.gd yazar
var teams: Array = []                  # {type, rest}: rest numaralı hafta bitene dek dinlenir
var recruit := ""                      # masada toplanan takım, hafta sonunda katılır
var bonds := {}                        # köy -> {steps, lesson, tolls}
var at := "taskale"                    # elçisi ya da sözü olan köy; iş bitince de son konuşulan
var coming := "taskale"                # sıradaki elçinin köyü
var steps: int:                        # konuşulan köyle dostluk
	get: return bonds[at]["steps"]
	set(v): bonds[at]["steps"] = v
var lesson: bool:                      # yenildikten sonra o köyle savaşta bir zar fazla
	get: return bonds[at]["lesson"]
	set(v): bonds[at]["lesson"] = v
var tolls: int:
	get: return bonds[at]["tolls"]
	set(v): bonds[at]["tolls"] = v
var envoy := false                     # elçi tavernada
var envoy_week := 0                    # elçi bu hafta gelir ya da geldi
var cut_week := 0                      # bu hafta yol kesik: bir müşteri yeri eksik
var deal := ""                         # "" | "trade" | "feast" | "war" | "raid"
var raid_week := 0                     # "raid": bu haftadan sonra kapıda bizi beklerler
var walls := {}                        # kurulu kol -> çatlak mı
var wants := {}                        # köyün ticarette istediği mal
var given := {}                        # verilen mal
var sofra := false                     # Dört Köy Sofrası kuruldu (ikinci bitiş, week_ui.gd)
var dice := 3                          # seçilen moral: MORALE'daki zar sayısı
var hold := false                      # bira sefere ya da ticarete kalsın, masalara gitmesin
var sortie := {}                       # süren sefer {dice, seed, strength, who, kinds, lesson}; birası ödendi


func _init(p_bank: Node):
	bank = p_bank
	_forget()


func _forget():
	bonds = {}
	for id in VILLAGES:
		bonds[id] = {"steps": 0, "lesson": false, "tolls": 0}
	at = "taskale"
	coming = at
	wants = VILLAGES[at]["goods"].duplicate()


func open() -> bool:
	return bank.stage >= STAGE


func friend(id := at) -> bool:
	return bonds[id]["steps"] >= FRIEND


func all_friends() -> bool:
	return VILLAGES.keys().all(friend)


func info(id := at) -> Dictionary:
	return VILLAGES[id]


func _after(id: String) -> String:     # sırada dost olmayan köy
	var ids := VILLAGES.keys()
	for i in ids.size():
		var next: String = ids[(ids.find(id) + 1 + i) % ids.size()]
		if not friend(next):
			return next
	return id


# Elçiler iki haftada bir gelir; söz uzun sürdüyse biter bitmez, gelecek hafta
func _next_envoy():
	envoy_week = maxi(bank.week + 1, envoy_week + ENVOY_GAP)
	coming = _after(at)


func _arrive():
	at = coming if not friend(coming) else _after(coming)
	given = {}
	wants = info()["goods"].duplicate()
	if at == "yedikuyu":
		var ids := DICE_GOODS.keys()
		ids.shuffle()
		for k in ids.slice(0, 2):
			wants[k] = DICE_GOODS[k]


# ---------- hafta ----------
func tick():
	if not open() or all_friends() or bank.week_pending:
		return
	if envoy and (bank.week > envoy_week + 1 or bank.week == envoy_week + 1 and bank.week_time >= ENVOY_TIME):
		envoy = false                  # cevap alamadan döndü
		if not walled():               # surlar tamamsa yol kesilemez
			cut_week = bank.week + 1
		envoy_week = bank.week + ENVOY_GAP
		coming = _after(at)
		told.emit("cut", {})
		changed.emit()
	elif not envoy and deal == "" and bank.week >= envoy_week and bank.week_time >= ENVOY_TIME:
		envoy = true
		envoy_week = bank.week
		_arrive()
		told.emit("envoy", {})
		changed.emit()


func new_week():
	if recruit != "":
		teams.append({"type": recruit, "rest": 0})
		told.emit("joined", {"type": recruit})
		recruit = ""
	if deal == "raid" and bank.week == raid_week:
		told.emit("raid", {})
	if friend("yedikuyu") and bank.week % FAVOR_WEEKS == 0 and bank.favors < bank.FAVOR_MAX:
		bank.favors += 1
		told.emit("favor", {})
	changed.emit()


func road_will_cut() -> bool:
	return cut_week > bank.week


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
	_next_envoy()
	changed.emit()
	return true


# Elçiye söz ver ya da sözü değiştir; verilen mal durur
func set_deal(kind: String) -> bool:
	if not (envoy or deal != "") or not kind in ["trade", "feast", "war", "raid"] or not sortie.is_empty() or kind == "feast" and why_feast() != "" or kind == "raid" and why_raid() != "":
		return false
	if kind == "raid":
		raid_week = bank.week + 1
	envoy = false
	deal = kind
	_settle()
	changed.emit()
	return true


func why_feast() -> String:
	return "" if bank.interior.order_tables().size() > 0 else "Heyet için tavernada en az bir masa gerekir."


# "Gelin alın" ne zaman denebilir
func why_raid() -> String:
	return "" if teams.size() >= LEAST_TEAMS else "Önce kışlada en az %d takım topla." % LEAST_TEAMS


func fighting() -> bool:
	return deal in ["war", "raid"]


func keeps_table() -> bool:
	return deal == "feast"


# Ticaret ya da ziyafetin kazandıracağı adım
func gain(kind: String) -> int:
	return 2 if info()["best"] == kind else 1


func _step(n: int):
	var was := friend()
	steps = mini(FRIEND, steps + n)
	if friend() and not was:
		told.emit("friend", {})


# Masalardan saklanan bira; GameManager.reserved sayar
func held() -> int:
	if not hold or not sortie.is_empty():
		return 0
	if fighting():
		return beer_for(dice) if ready_teams().size() >= LEAST_TEAMS else 0
	return trade_left("beer")


func _close_deal():
	deal = ""
	hold = false
	_next_envoy()


# ---------- ticaret ve ziyafet ----------
func goods() -> Dictionary:
	return {"trade": wants, "feast": FEAST}.get(deal, {})


func trade_left(k: String) -> int:
	return maxi(0, goods().get(k, 0) - given.get(k, 0))


func trade_room(k: String) -> int:     # siparişe ve şölene ayrılan verilmez
	return clampi(bank.resources[k] - bank.reserved(k) + (held() if k == "beer" else 0), 0, trade_left(k))


func give() -> int:
	var sum := 0
	for k in goods():
		var n := trade_room(k)
		if n > 0:
			given[k] = given.get(k, 0) + n
			bank.add_resource(k, -n)
			sum += n
	_settle()
	if sum > 0:
		changed.emit()
	return sum


# Mal tamamsa söz biter
func _settle():
	if goods().is_empty() or not goods().keys().all(func(k): return trade_left(k) == 0):
		return
	var kind := deal
	given = {}
	_close_deal()
	told.emit("traded", {"kind": kind, "steps": gain(kind)})
	_step(gain(kind))
	if friend():      # sıra dost olan köye kalmasın
		coming = _after(at)


# ---------- surlar ----------
func whole(id: String) -> bool:
	return walls.has(id) and not walls[id]


func walled() -> bool:
	return WALLS.keys().all(whole)


func wall_cost(id: String) -> Dictionary:
	var c := masons(WALL_COST)
	return {"stone": roundi(c["stone"] * WALL_REPAIR)} if walls.has(id) else c


# Kolu kurar ya da çatlağını onarır. Kapı şehirde kurulur; surlar ona göre dizilir.
func build_wall(id: String) -> bool:
	if not bank.gate or whole(id) or not bank.can_afford(wall_cost(id)):
		return false
	bank.spend(wall_cost(id))
	walls[id] = false
	bank.village_changed.emit()
	changed.emit()
	return true


# ---------- kışla ----------
func masons(cost: Dictionary) -> Dictionary:
	if not friend("taskale") or not cost.has("stone"):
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
	return strength_for(deal)


func strength_for(kind: String) -> int:
	return STRENGTH[mini(steps, STRENGTH.size() - 1)] + (RAID_EXTRA if kind == "raid" else 0)


# Savunmada yenilirsek gidecek mal
func loot() -> Dictionary:
	var out := {}
	for k in wants:
		var n := mini(wants[k], floori(bank.resources[k] * LOOT))
		if n > 0:
			out[k] = n
	return out


func beer_for(n: int) -> int:
	return MORALE[n] * ready_teams().size()


func beer_room() -> int:
	return maxi(0, bank.resources["beer"] - bank.reserved("beer") + held())


func why_march() -> String:
	if not fighting():
		return "Önce %s davetini kabul et." % info()["gen"]
	if not sortie.is_empty():
		return ""
	if deal == "raid" and bank.week < raid_week:
		return "Gelecek hafta kapıda olacaklar."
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
		var kinds := who.map(func(i): return teams[i]["type"])
		if friend("kurucay"):          # gönüllülerin takım numarası yok (-1): bira istemez, yaralanınca kışlada yatmazlar
			who.append(-1)
			kinds.append(HELPERS)
		sortie = {"dice": dice + int(lesson), "seed": randi() & 0x7fffffff, "strength": strength(), "who": who, "kinds": kinds, "lesson": lesson, "name": info()["name"]}
		if deal == "raid":
			sortie["loot"] = loot()
			sortie["walls"] = WALLS.keys().map(whole)
		hold = false
		changed.emit()
	return true


# out: {result: 1 | 0 | -1, lost: geri itilen cephelerdeki takımların seferdeki sıraları, fronts: geri itilen cepheler}
func come_back(out: Dictionary) -> Dictionary:
	if sortie.is_empty():
		return {}
	var res := int(out["result"])
	var hurt := []
	var taken := {}
	var broken := ""
	if res < 0 and deal == "raid":     # malı alıp giderler, takımlar evinde: kimse dinlenmez
		for k in sortie.get("loot", {}):
			taken[k] = mini(sortie["loot"][k], bank.resources[k])
			bank.add_resource(k, -taken[k])
		for f in out.get("fronts", []):
			if broken == "" and whole(WALLS.keys()[int(f)]):
				broken = WALLS.keys()[int(f)]
				walls[broken] = true
		_close_deal()
	elif res < 0:                      # yenilince davet açık kalır: dinlen, bir zar fazlayla yine çık
		for i in out["lost"]:
			if sortie["who"][int(i)] < 0:
				continue
			var t: Dictionary = teams[sortie["who"][int(i)]]
			t["rest"] = bank.week + 1
			hurt.append(t["type"])
	else:
		_close_deal()
	lesson = res < 0
	sortie = {}
	var was := steps
	_step(GAIN[res])
	if friend():
		coming = _after(at)
	var news := {"result": res, "steps": steps - was, "hurt": hurt, "taken": taken, "broken": broken}
	if broken != "":
		bank.village_changed.emit()
	told.emit("war", news)
	changed.emit()
	return news


# ---------- kayıt ----------
func to_save() -> Dictionary:
	return {"teams": teams, "recruit": recruit, "bonds": bonds, "at": at, "coming": coming, "wants": wants, "sofra": sofra, "envoy": envoy, "envoy_week": envoy_week,
		"cut_week": cut_week, "deal": deal, "raid_week": raid_week, "walls": walls, "dice": dice, "hold": hold, "given": given, "sortie": sortie}


func from_save(d: Dictionary):
	barracks = false
	teams = []
	for t in d.get("teams", []):
		if TEAMS.has(t.get("type", "")) and teams.size() < MAX_TEAMS:
			teams.append({"type": t["type"], "rest": int(t.get("rest", 0))})
	recruit = str(d.get("recruit", "")) if TEAMS.has(d.get("recruit", "")) else ""
	_forget()
	var old: Dictionary = d.get("bonds", {"taskale": d})      # 0.9.2 ve öncesi: yalnız Taşkale, sayıları kökte
	for id in bonds:
		var b: Dictionary = old.get(id, {})
		bonds[id] = {"steps": clampi(int(b.get("steps", 0)), 0, FRIEND), "lesson": bool(b.get("lesson", false)), "tolls": int(b.get("tolls", 0))}
	if VILLAGES.has(d.get("at", "")):
		at = d["at"]
	coming = d["coming"] if VILLAGES.has(d.get("coming", "")) else (_after(at) if int(d.get("envoy_week", 0)) > 0 else at)
	wants = info()["goods"].duplicate()
	for k in d.get("wants", {}):
		if DICE_GOODS.has(k) or wants.has(k):
			wants[k] = int(d["wants"][k])
	sofra = bool(d.get("sofra", false))
	envoy = bool(d.get("envoy", false))
	envoy_week = int(d.get("envoy_week", 0))
	cut_week = int(d.get("cut_week", 0))
	deal = str(d.get("deal", ""))
	raid_week = int(d.get("raid_week", 0))
	walls = {}
	for id in d.get("walls", {}):
		if WALLS.has(id):
			walls[id] = bool(d["walls"][id])
	dice = int(d.get("dice", 3))
	if not MORALE.has(dice):
		dice = 3
	hold = bool(d.get("hold", false))
	given = {}
	for k in d.get("given", {}):
		if wants.has(k) or FEAST.has(k):
			given[k] = int(d["given"][k])
	sortie = {}
	var s: Dictionary = d.get("sortie", {})
	if not s.is_empty() and s["who"].all(func(i): return int(i) < teams.size()):
		sortie = {"dice": int(s["dice"]), "seed": int(s["seed"]), "strength": int(s["strength"]), "who": s["who"].map(func(i): return int(i)),
			"kinds": s["kinds"], "lesson": bool(s["lesson"]), "name": info()["name"]}
		if s.has("walls"):
			sortie["walls"] = s["walls"]
			sortie["loot"] = {}
			for k in s.get("loot", {}):
				sortie["loot"][k] = int(s["loot"][k])
