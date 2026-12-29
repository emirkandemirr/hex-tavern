extends RefCounted
# Tek vuruşluk sesler, tek yerden. Kenney (CC0) kayıtlarının her birinden birkaç çeşit var, art arda aynısı çalmaz;
# listede olmayanlar kendi ürettiğimiz sesler (art-src/make_sfx.js). Bir sesi eskisine döndürmek: NEW'den satırını sil.

const OLD := {
	"collect": preload("res://Assets/Audio/SFX/collect.wav"),
	"coin": preload("res://Assets/Audio/SFX/coin.wav"),
	"build": preload("res://Assets/Audio/SFX/build.wav"),
	"chime": preload("res://Assets/Audio/SFX/chime.wav"),
	"dice": preload("res://Assets/Audio/SFX/dice.wav"),
	"error": preload("res://Assets/Audio/SFX/error.wav"),
	"chop": preload("res://Assets/Audio/SFX/chop.wav"),
	"pick": preload("res://Assets/Audio/SFX/pick.wav"),
	"scythe": preload("res://Assets/Audio/SFX/scythe.wav"),
	"clink": preload("res://Assets/Audio/SFX/clink.wav"),
}
const K := "res://Assets/Audio/Kenney/"
const NEW := {
	"chop": [preload(K + "chop_1.wav"), preload(K + "chop_2.wav"), preload(K + "chop_3.wav"), preload(K + "chop_4.wav")],
	"pick": [preload(K + "pick_1.wav"), preload(K + "pick_2.wav"), preload(K + "pick_3.wav"), preload(K + "pick_4.wav"), preload(K + "pick_5.wav")],
	"scythe": [preload(K + "scythe_1.wav"), preload(K + "scythe_2.wav")],
	"build": [preload(K + "build_1.wav"), preload(K + "build_2.wav"), preload(K + "build_3.wav"), preload(K + "build_4.wav")],
	"coin": [preload(K + "coin_1.wav"), preload(K + "coin_2.wav")],
	"dice": [preload(K + "dice_1.wav"), preload(K + "dice_2.wav"), preload(K + "dice_3.wav")],
	"clink": [preload(K + "clink_1.wav"), preload(K + "clink_2.wav"), preload(K + "clink_3.wav"), preload(K + "clink_4.wav")],
}

static var rng := RandomNumberGenerator.new()      # genel rastgeleliğe dokunma: aynı tohum aynı oyunu versin
static var last := {}
static var use_old := OS.get_environment("ESKI_SES") == "1"      # karşılaştırmak için


static func pick(id: String) -> AudioStream:
	if use_old or not NEW.has(id):
		return OLD[id]
	var list: Array = NEW[id]
	var i: int = (last.get(id, rng.randi() % list.size()) + 1 + rng.randi() % maxi(1, list.size() - 1)) % list.size()
	last[id] = i
	return list[i]
