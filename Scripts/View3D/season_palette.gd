extends RefCounted
# Zeminin ve ağaçların mevsimi: paletin yeşilleri (kışın toprağı da) mevsimin rengine kayar.
# Hedefler paletin kendi renkleri ya da onların karışımıdır; modele ve kurala dokunmaz.

const TIME := 5.0                 # mevsim dönerken geçiş (sn)
const STEP := 0.08                # doku bu aralıkla yazılır
# palet sütunları: çim 1-3, koyu çim 5-7, toprak 8-15, yaprak 48-51 ve 52-55
const LAWN := [1, 2, 3, 5, 6, 7]
const SOIL := [8, 9, 10, 11, 12, 13, 14, 15]
const LEAF := [48, 49, 50, 51]
const LEAF2 := [52, 53, 54, 55]
const SNOW := [Color("e9eae0"), Color("d3dad8"), Color("b9c3c6")]      # krem + göl mavisi + mor; satır: açık, orta, koyu
# mevsim -> [sütunlar, hedefin açık/orta/koyusu, ne kadar]
const LOOK := {
	"spring": [],
	"summer": [[LAWN, [Color("e8b84a"), Color("c89e40"), Color("ad7b28")], 0.24], [LEAF, [Color("447740"), Color("447740"), Color("447740")], 0.3]],
	"autumn": [[LAWN, [Color("e1a034"), Color("c98f2e"), Color("ad7b28")], 0.4], [LEAF, [Color("bc5b43"), Color("a8513c"), Color("904634")], 0.78],
		[LEAF2, [Color("ffb347"), Color("db9a3d"), Color("c98f2e")], 0.82]],
	"winter": [[LAWN, SNOW, 0.86], [SOIL, SNOW, 0.35], [LEAF, SNOW, 0.5], [LEAF2, SNOW, 0.72]],
}

var texture: ImageTexture
var base: Image
var shown: Image                  # ekrandaki
var from: Image
var to: Image
var season := ""
var t := 1.0
var wait := 0.0
var snow := 0.0                   # 0..1: kışa ne kadar geçildi (sis ve arka manzara da soğur)
var gold := 0.0                   # sonbahara


func setup(tex: Texture2D):
	base = tex.get_image().duplicate()
	if base.is_compressed():
		base.decompress()
	base.clear_mipmaps()
	base.convert(Image.FORMAT_RGBA8)
	shown = base.duplicate()
	texture = ImageTexture.create_from_image(shown)


func look(id: String) -> Image:
	var out: Image = base.duplicate()
	for part in LOOK[id]:
		for x in part[0]:
			for y in base.get_height():
				var row := mini(y * 3 / base.get_height(), 2)
				out.set_pixel(x, y, base.get_pixel(x, y).lerp(part[1][row], part[2]))
	return out


# İlk çağrı hemen boyar (kayıt kışın açılabilir), sonrakiler yavaşça geçer
func tick(id: String, dt: float):
	if id != season:
		from = shown.duplicate()
		to = look(id)
		t = 1.0 if season == "" else 0.0
		season = id
		wait = 0.0
		if t == 1.0:
			_write()
			snow = float(id == "winter")
			gold = float(id == "autumn")
	snow = move_toward(snow, float(id == "winter"), dt / TIME)
	gold = move_toward(gold, float(id == "autumn"), dt / TIME)
	if t >= 1.0:
		return
	t = minf(1.0, t + dt / TIME)
	wait -= dt
	if wait <= 0.0 or t >= 1.0:
		wait = STEP
		_write()


func _write():
	if t >= 1.0:
		shown = to.duplicate()
	else:
		for x in LAWN + SOIL + LEAF + LEAF2:
			for y in base.get_height():
				shown.set_pixel(x, y, from.get_pixel(x, y).lerp(to.get_pixel(x, y), smoothstep(0.0, 1.0, t)))
	texture.update(shown)
