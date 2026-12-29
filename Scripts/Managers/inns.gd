extends RefCounted
# Hanlar: farklı başlangıçlar (studio/tasarim/hanlar.md). Her hanın kendi kaydı, kuralı ve amacı var.
# Seçili han, açılan kilit ve rekorlar kayıtların dışında, BOOK dosyasında durur: yeni oyun onları silmez.

const BOOK := "user://hanlar.cfg"
const ALL := {
	"yol": {"name": "Yol Hanı", "file": "user://economy_save_v1.json", "line": "Yol kenarında küçük bir taverna, önünde koca bir ova.",
		"rule": "Özel kural yok.", "aim": "Üç komşu köyle dost ol, Dört Köy Sofrası'nı kur."},
	"borc": {"name": "Borçlu Han", "file": "user://economy_save_borc.json", "line": "Dededen kalan han güzel, dededen kalan borç büyük.",
		"rule": "10.000 altın borcun var. İki haftada bir büyüyen bir taksit ödersin.", "aim": "Borcu ilk yılda, 8. hafta bitmeden kapat."},
	"dag": {"name": "Dağ Hanı", "file": "user://economy_save_dag.json", "line": "Yamaçta taş ve av bol, ekmek kıt.",
		"rule": "Göl yok, tarla az. Taş ve av eti %50 fazla, buğday %25 az gelir.", "aim": "Hanını şehir yap ve üç sur kolunu kur."},
	"liman": {"name": "Liman Hanı", "file": "user://economy_save_liman.json", "line": "Rıhtımda han, kapıda tüccar.",
		"rule": "Üç göl var. Tüccar haftada iki kez gelir, iki kat öder. Taş %30 az gelir.", "aim": "Tüccara 6.000 altınlık mal sat."},
}
const DEBT := 10000
const PLAN := [1000, 2000, 3000, 4000]      # taksitler; sonrası son taksit gibi sürer
const EVERY := 2                  # hafta
const LATE := 0.2                 # ödenmeyen kısım bu kadar büyür
const YEAR := 8                   # zamanında sayılan son hafta

# Toplanan malın çarpanı; yazmayan mal 1
const HARVEST := {"dag": {"wheat": 0.75, "stone": 1.5, "game": 1.5}, "liman": {"stone": 0.7}}
# Sisin altındaki bölgelerin payı, 66 üzerinden. Yalnız yeni hanlar: ötekilerin haritası değişmesin.
const LAND := {"dag": {"wood": 20, "wheat": 9, "stone": 21, "game": 16}, "liman": {"wood": 20, "wheat": 16, "stone": 6, "fish": 16, "game": 8}}
const SURE := {"dag": ["game"], "liman": ["fish", "game", "fish2", "fish3"]}      # tavernanın yanında kesin çıkanlar
const HARBOR_VISIT := [100.0, 140.0]      # limanda tüccarın haftadaki ikinci gelişi, sn
const SALES := 6000
const ARMS := 3

var bank: Node                    # GameManager
var now := "yol"
var opened := false               # ilk sekiz hedef bir kez bitti: bütün hanlar açık
var done := {}                    # han -> bitirdiği en erken hafta
var debt := 0
var due := 0                      # bu dönemin taksitinden kalan
var guard := 0                    # alacaklı bu haftanın sonuna dek bir masayı tutar
var sold := 0                     # Liman: tüccardan gelen altın
var won := 0                      # amacın tuttuğu hafta
var cheered := false              # kutlaması görüldü
var last := ""                    # biten haftanın taksit sözü, özet için


func _init(p_bank: Node):
	bank = p_bank
	var f := ConfigFile.new()
	if f.load(BOOK) == OK:
		opened = bool(f.get_value("han", "opened", false))
		done = f.get_value("han", "done", {})
		var id := str(f.get_value("han", "now", "yol"))
		now = id if ALL.has(id) else "yol"


func _write():
	var f := ConfigFile.new()
	f.set_value("han", "now", now)
	f.set_value("han", "opened", opened)
	f.set_value("han", "done", done)
	f.save(BOOK)


func path(id := now) -> String:
	return ALL[id]["file"]


func can_open(id: String) -> bool:
	return id == "yol" or opened


func open_all():
	if not opened:
		opened = true
		_write()


# Şimdiki oyun kaydedildikten sonra çağrılır; ardından sahne yeniden açılmalı. O ana dek kayıt yazılmaz.
func switch(id: String) -> bool:
	if not ALL.has(id) or not can_open(id):
		return false
	bank.save_locked = true
	now = id
	bank.clear()
	_write()
	return true


# Kart için: {} = başlanmamış
func peek(id: String) -> Dictionary:
	var d: Variant = bank.read_save(path(id))
	if d == null:
		d = bank.read_save(path(id) + ".tmp")
	return {} if d == null else {"week": int(d.get("week", 1)), "stage": int(d.get("stage", 0))}


static func money(n: int) -> String:
	var s := str(n)
	return s if n < 1000 else s.substr(0, s.length() - 3) + "." + s.substr(s.length() - 3)


# Yeni oyun
func start():
	debt = DEBT if now == "borc" else 0
	due = PLAN[0] if now == "borc" else 0
	guard = 0
	sold = 0
	won = 0
	cheered = false
	last = ""


# ---------- borç ----------
func due_week() -> int:           # taksit bu haftanın sonunda
	return ceili(bank.week / float(EVERY)) * EVERY


func next_pay() -> int:           # düğmenin ödeyeceği: önce taksit, sonra erken ödeme
	return mini(debt, due if due > 0 else 1000)


func pay(n: int) -> int:
	n = clampi(n, 0, mini(debt, maxi(0, bank.resources["gold"])))
	if n > 0:
		bank.add_resource("gold", -n)
		debt -= n
		due = maxi(0, due - n)
		if debt == 0:
			due = 0
			guard = 0
			_win()
	return n


func keeps_table() -> bool:
	return debt > 0 and bank.week <= guard


func week_end():
	last = ""
	if now == "dag" and bank.stage >= 3 and bank.army.walls.size() >= ARMS:
		_win()
	if debt == 0 or bank.week % EVERY != 0:
		return
	var paid := pay(due)
	if debt == 0:
		last = "Son taksit ödendi. Borç kapandı!"
		return
	var more := 0
	if due > 0:
		more = ceili(due * LATE)
		debt += more
		guard = bank.week + EVERY
		last = "Taksit yetişmedi: %s altın eksik kaldı, borca %s eklendi.\nAlacaklı iki hafta bir masanı tutacak." % [money(due), money(more)]
	else:
		last = "Taksit tamam%s. Kalan borç %s altın." % [": %s altın ödendi" % money(paid) if paid > 0 else "", money(debt)]
	due = mini(debt, due + more + PLAN[mini(bank.week / EVERY, PLAN.size() - 1)])


# ---------- dağ ve liman ----------
func harvest(kind: String) -> float:
	return HARVEST.get(now, {}).get(kind, 1.0)


func land(roll: int) -> String:   # roll 0-65; "" = hana özel pay yok
	for k in LAND.get(now, {}):
		roll -= LAND[now][k]
		if roll < 0:
			return k
	return ""


func sure() -> Array:
	return SURE.get(now, ["fish", "game"])


func has_lake() -> bool:
	return now != "dag"


func prices(base: Dictionary) -> Dictionary:
	if now != "liman":
		return base
	var out := {}
	for k in base:
		out[k] = base[k] * 2
	out["fish"] = 4
	return out


func second_visit() -> bool:
	return now == "liman" and bank.week_time >= HARBOR_VISIT[0] and bank.week_time < HARBOR_VISIT[1]


func sale(gold: int):
	if now == "liman":
		sold += gold
		if sold >= SALES:
			_win()


# ---------- amaç ----------
func _win():
	if won > 0:
		return
	won = bank.week
	if not done.has(now) or won < int(done[now]):
		done[now] = won
		_write()


func sofra_done():                # Yol Hanı'nın amacı
	if now == "yol" and won == 0:
		_win()
		cheered = true


func cheer_due() -> bool:         # Yol Hanı'nın kutlaması Dört Köy Sofrası ekranıdır
	return won > 0 and not cheered


func to_save() -> Dictionary:
	return {"debt": debt, "due": due, "guard": guard, "sold": sold, "won": won, "cheered": cheered, "last": last}


func from_save(d: Dictionary):
	debt = maxi(0, int(d.get("debt", 0)))
	due = clampi(int(d.get("due", 0)), 0, debt)
	guard = int(d.get("guard", 0))
	sold = int(d.get("sold", 0))
	won = int(d.get("won", 0))
	cheered = bool(d.get("cheered", false))
	last = str(d.get("last", ""))
