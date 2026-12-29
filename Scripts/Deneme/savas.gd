extends RefCounted
# Meydan savaşının kuralı (studio/tasarim/ordu.md, dilim 0). Görünümü bilmez; düşman niyeti dışında rastlantı
# yalnız roll() içindedir. Sıra: diziliş (place) -> roll -> zarlar (put) -> charge -> next_round.

const FRONTS := 3
const ROUNDS := 3
const TRAY := -1               # henüz bir cepheye konmadı
const TEAMS := ["shield", "shield", "archer"]      # denemede; seferde kışladakiler
const POWER := {"shield": 2, "archer": 1}
const ENEMIES := {"kolay": 12, "orta": 15, "zor": 18}   # her tur üç cepheye dağılan toplam güç
const LEAST := 2               # bir cephedeki en az düşman; ordu.md'deki tablo bu dağılımla tutuyor
const BEER := {2: 0, 3: 10, 4: 20}   # zar sayısı -> takım başına bira

enum Step { TEAMS, DICE, DONE, OVER }

var kinds: Array = TEAMS.duplicate()
var rng := RandomNumberGenerator.new()
var strength := 15             # düşmanın toplam gücü
var morale := 3                # zar sayısı
var round_no := 1
var step := Step.TEAMS
var intent: Array[int] = [0, 0, 0]
var teams: Array[int] = [TRAY, TRAY, TRAY]    # takım -> cephe
var before: Array[int] = [TRAY, TRAY, TRAY]   # turun başındaki diziliş
var dice: Array[int] = []
var dice_at: Array[int] = []   # zar -> cephe
var flags: Array[int] = [0, 0, 0]             # sancak: + bizde önde
const WALL := 2                # savunmada ayakta sur: o cepheye bu kadar güç, ilk turda sancak geri gitmez
var walls: Array = [false, false, false]
var spent: Array = [false, false, false]      # o cephede kalkan sancağı tuttu; bu savaşta bir daha tutamaz
var log_: Array = []           # her tur: üç cephenin charge() sonucu


func start(p_strength: int, p_morale: int, p_seed := -1):
	if p_seed < 0:
		rng.randomize()
	else:
		rng.seed = p_seed
	strength = p_strength
	morale = p_morale
	round_no = 1
	step = Step.TEAMS
	teams.resize(kinds.size())
	teams.fill(TRAY)
	before = teams.duplicate()
	flags = [0, 0, 0]
	spent = [false, false, false]
	log_.clear()
	_new_intent()


func _new_intent():
	dice.clear()
	dice_at.clear()
	intent = [LEAST, LEAST, LEAST]
	for i in strength - LEAST * FRONTS:
		intent[rng.randi() % FRONTS] += 1


# ---------- diziliş ----------
# 1. turda hepsi serbest; sonra en çok bir takım yerinden oynar (geri koymak hakkı geri verir)
func can_place(team: int, front: int) -> bool:
	if step != Step.TEAMS:
		return false
	if round_no == 1:
		return true
	return front != TRAY and (front == before[team] or moved_team() in [TRAY, team])


func place(team: int, front: int) -> bool:
	if not can_place(team, front):
		return false
	teams[team] = front
	return true


# Bu tur yerinden oynatılan takım; yoksa TRAY
func moved_team() -> int:
	for i in teams.size():
		if before[i] != TRAY and teams[i] != before[i]:
			return i
	return TRAY


func can_roll() -> bool:
	return step == Step.TEAMS and TRAY not in teams


func roll() -> bool:
	if not can_roll():
		return false
	for i in morale:
		dice.append(rng.randi_range(1, 6))
		dice_at.append(TRAY)
	step = Step.DICE
	return true


func put(die: int, front: int) -> bool:
	if step != Step.DICE:
		return false
	dice_at[die] = front
	return true


# ---------- güç ----------
static func die_power(n: int) -> int:
	return 2 if n >= 5 else 1


# Toplamı 7 eden ayrı çift sayısı; bir zar tek çifte girer
static func sevens(values: Array) -> int:
	return range(1, 4).reduce(func(sum, n): return sum + mini(values.count(n), values.count(7 - n)), 0)


# Bir cephenin gücü, parçalarıyla
func power(front: int) -> Dictionary:
	var own := 0
	var arrows := 0            # yandaki cepheden destek veren okçular
	for i in teams.size():
		if teams[i] == front:
			own += POWER[kinds[i]]
		elif kinds[i] == "archer" and teams[i] != TRAY and absi(teams[i] - front) == 1:
			arrows += 1
	var here := []
	var sum := 0
	for i in dice.size():
		if dice_at[i] == front:
			here.append(dice[i])
			sum += die_power(dice[i])
	var seven := sevens(here)
	return {"team": own, "arrows": arrows, "dice": sum, "seven": seven, "wall": WALL if walls[front] else 0, "total": own + arrows + sum + seven + (WALL if walls[front] else 0)}


func has_shield(front: int) -> bool:
	for i in teams.size():
		if teams[i] == front and kinds[i] == "shield":
			return true
	return false


# ---------- hücum ----------
# Eşit veya fazlaysa sancak ileri; değilse geri. İlk turda sur, sonra kalkanlı (cephede savaş boyunca bir kez) yerinde tutar.
func charge() -> Array:
	if step != Step.DICE:
		return []
	var out := []
	for f in FRONTS:
		var p := power(f)
		var won: bool = p["total"] >= intent[f]
		var by_wall: bool = not won and walls[f] and round_no == 1
		var by_shield: bool = not won and not by_wall and has_shield(f) and not spent[f]
		if by_shield:
			spent[f] = true
		var held := by_wall or by_shield
		var go := 1 if won else (0 if held else -1)
		flags[f] += go
		out.append({"front": f, "power": p, "enemy": intent[f], "won": won, "held": held, "by_wall": by_wall, "move": go, "flag": flags[f]})
	log_.append(out)
	step = Step.OVER if round_no == ROUNDS else Step.DONE
	return out


func next_round() -> bool:
	if step != Step.DONE:
		return false
	round_no += 1
	step = Step.TEAMS
	before = teams.duplicate()
	_new_intent()
	return true


# 1 kazandık, -1 kaybettik, 0 berabere
func result() -> int:
	var ahead := flags.filter(func(v): return v > 0).size()
	var behind := flags.filter(func(v): return v < 0).size()
	return 1 if ahead >= 2 else (-1 if behind >= 2 else 0)
