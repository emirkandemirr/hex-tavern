# Başlangıç yerleşimi v3 (`layout = 3`)

Durum: uygulandı (çalışma ağacı); oyunda denetim en altta. Yalnız yeni oyun; layout 1 ve 2 kayıtları değişmez.
Doğrulama: komşular, boşluk ve konumlar Godot 4.8'de penceresiz betikle, gerçek sahnede `TileMapLayer.get_surrounding_cells` ve `is_tile_free` ile sayıldı. Örtme, modellerin izdüşüm siluetinden (dışbükey) hesaplandı. Görüntüye bakılmadı.

## Yerleşim
`O` kereste, `D` değirmen, `M` demirci; `3` ve `2` boş yerin bonusu (en iyi tür). `A` ağaç, `B` buğday, `S` taş, `Z` kule, `·` diğer boş hücre. Tek satırlar yarım hücre sağda.
```
hx     2   3   4   5   6   7   8   9   10
 2     .   .   ·   ·   ·   ·   ·   .   .
 3       .   ·   2o  ·   ·   ·   ·   .   .
 4     .   2o  A   A   ·   2m  S   ·   .
 5       ·   A   3o  ·   ·   S   Z   ·   .
 6     ·   ·   O   ·  TAV  M   ·   ·   ·
 7       ·   ·   ·   ·   ·   2d  D   ·   .
 8     .   ·   ·   ·   ·   B   B   ·   .
 9       .   ·   ·   ·   ·   2d  ·   .   .
```
(`o` kereste, `d` değirmen, `m` demirci için.)

Layout 2'ye göre **2 kaynak taşınır, 1 taş ocağı eklenir, 3 yapı gelir**. Taverna, kule, Tree2, Tree3, StoneMine, WheatFarm ve zemin karoları aynı.

| Nesne | Hücre | `position` (WorldMap-yerel) | Not |
|---|---|---|---|
| Tree | (4,5) → **(3,5)** | 429.7, 364 | layout 1'deki yeri |
| WheatFarm2 | (6,8) → **(8,8)** | 1024.1, 616.9 | taverna önü açılır |
| Yeni taş ocağı | **(8,4)** | 1024.1, 286.9 | `spawn_resource(Vector2i(8,4), "stone")` |
| Kereste | **(4,6)** | 589.5, 550 | yapıda köken = hücre merkezi |
| Değirmen | **(8,7)** | 1179, 632.5 | |
| Demirci | **(7,6)** | 982.5, 550 | |
| Yerinde kalanlar | Tree2 (5,4), Tree3 (4,4), StoneMine (7,5), WheatFarm (7,8), DiceTower (8,5), Tavern (6,6) | | |

12 dolu, 44 boş hücre.

**İkinci taş ocağı neden şart:** haritada tek ocak var; tek ocakla +2 taş yeri olamaz.

## Hazır yapıların bonusu
| Yapı | Komşu kaynak | Bonus |
|---|---|---|
| Kereste (4,6) | Tree (3,5) | **+1** |
| Değirmen (8,7) | WheatFarm2 (8,8) | **+1** |
| Demirci (7,6) | StoneMine (7,5) | **+1** |

## Boş iyi yerler
| Tür | Hücre | Bugün | Üst sınır | Not |
|---|---|---|---|---|
| Kereste | **(4,5)** | **+3** | +3 | orman açıklığı, üç ağacın ortası |
| Kereste | (4,3) | +2 | +2 | açık |
| Kereste | (3,4) | +2 | +3 | üçte ikisi sipariş panelinin arkasında, önerilmez. (2,3) veya (2,4) ağaç çıkarsa +3 |
| Değirmen | **(7,7)** | +2 | +2 | taverna ile değirmen arasında, örtmez |
| Değirmen | **(7,9)** | +2 | **+3** | (7,10) veya (8,10) buğday çıkarsa. Oyunların %34'ünde (4000 tohum, şans koruması hariç) |
| Demirci | **(7,4)** | +2 | +2 | iki ocağın arası |
| Demirci | (8,3) | +1 | +3 | (9,2) ve (9,3) taş çıkarsa |
| Demirci | (9,4) | +1 | +3 | (9,3) ve (10,4) taş çıkarsa; şölen paneli yarısını örter |

- Hazır +3 yalnız odunda. Buğday ve taşta +3 bölge açarak kazanılır; hücre izleri açmadan görünür, oyuncu planlayabilir.
- Bölge açınca yeni +3 yeri bulma şansı, (4,5) hariç (ilk halkanın 29 bölgesi / bütün bölgeler): buğday %39 / %78, odun %57 / %99, taş %8 / %68. Taş +3'ü bilerek nadirdir, garanti değildir.
- (7,9) seçimi gerçek karar: hemen açık (7,7) mi, yoksa ileride +3 olabilecek kenar mı?

## Yollar
Teslim noktası her yapıda tavernanın kapısıyla aynı bağıl yerde: **yapı `position` + (-80, -51)**. İşçi resmi kökeninden (70,65) kayık olduğu için `position` doğrudan kullanılırsa işçi yapının sağ altında durur.

| Kaynak → yapı | Tek yön px | Gidiş-dönüş sn |
|---|---|---|
| Ağaç (3,5) / (4,4) / (5,4) → (4,6) | 117 / 168 / 204 | 2,3 / 3,4 / 4,1 |
| Buğday (8,8) / (7,8) → (8,7) | 114 / 223 | 2,3 / 4,5 |
| Taş (7,5) / (8,4) → (7,6) | 97 / 203 | 1,9 / 4,1 |

Farklı türlerin yolları hiç kesişmez. Orman solda, taş sağ üstte, buğday sağ altta; tavernanın önü ve solu müşterilere kalır.
Oyuna başlarken kapıdan ilk kaynağa en uzak yol 222 px (2,2 sn).

## Örtme ve paneller (1920x1080, zoom 1.5, 3 sipariş ve şölen paneli dahil)
- Üç yapının ve tavernanın (sv. 0 ve 4+) önünde hiçbir şey yok; hiçbiri panel altında değil.
- Demirci (7,5) ocağının %18'ini, kule (8,4) ocağının %17'sini örter. Kabul edilebilir.
- Ağaç (3,5)'in %4'ü, yalnız üç sipariş varken panelin altına girer.
- Önerilen boş yerlerden (4,5), (7,7), (7,4), (7,9) panelsiz; (4,3) üst kirişe %3 değer. İnşa menüsü açıkken (7,9) menü arkasındadır, yapı seçilince menü kapanır.

## Uygulama (`kod-sistem`)
1. Sahne layout 2 olarak **kalsın**; layout 3 kodla kurulsun. Eski kayıtlar böylece riske girmez.
2. Boş kayıtta `layout = 3`, dolu kayıtta `int(save.get("layout", 1))`.
3. `layout == 3` ise **her açılışta** Tree ve WheatFarm2 taşınır, (8,4) ocağı eklenir. Bu, `restore_from_save`'den önce olmalı; yoksa ocaktaki jeton kaybolur. Ocak `unlocked` listesine yazılmaz. Sonra başlangıç işçileri hedefini yeniden seçer.
4. Üç yapı **yalnız kayıt boşken** kurulur ve `placed_buildings`'e yazılır; sonraki açılışta kayıttan gelir. Her açılışta kurulursa çiftlenir.
5. `test_yerlesim.gd`: hücreler, 44 boş hücre ve `layout` 3 beklentisi güncellenir.

**Kabul ölçütleri**
1. Yeni oyunda `placement_info`: hazır üç yapı +1; (4,5) kereste 3; (7,7) ve (7,9) değirmen 2; (7,4) demirci 2.
2. Kaydet-aç iki kez: yapı sayısı 3, ocak sayısı 2, (8,4) ocağındaki jeton durur.
3. Layout 1 ve 2 kayıtlarında kaynak yerleri ve yapı sayısı değişmez.
4. `shots.sh` görüntüsüne lider bakar: üç yapı ve taverna ayrı okunuyor.

## Denge uyarısı (`tasarim-ekonomi`)
Kısa yol + komşu bonusu + hazır demircinin taşıma artışı üst üste biner. Oyun dışı basit modelde, türünde tek işçinin dakikalık üretimi:

| | Bugün (layout 2, yapısız) | v3, demirci +1 taşıma verirse | v3, vermezse |
|---|---|---|---|
| Odun | 14 | 70 | 50 |
| Buğday | 18 | 71 | 50 |
| Taş | 14 | 74 | 55 |

Yaklaşık **4-5 kat** (taşıma artışı olmadan 3-4 kat). Bu yerleşimden çok sözleşmenin kendisinden geliyor: bonus komşuluk istediği için yapı kaynağa bitişik olmak zorunda. Oyun zaten çabuk bittiği için sayılar denge botuyla ölçülmeden kesinleşmemeli.

## Oyunda denetim (1920x1080 ve 1280x720)
Kaynak: `shots.sh` koşusu (237 fps) ve `b_*.png` görüntüleri; oranlar penceresiz betikle, gerçek siluet ve panel dikdörtgenlerinden.

**Tasarıma uyanlar:** üç hazır yapı doğru hücrede; taverna, kereste ve değirmen ayrı okunuyor. Tavernanın önü açık, misafirler orada görünüyor. Üç türün işçileri birbirine karışmıyor. (7,7)'ye ikinci değirmen konunca da taverna örtülmüyor.

**Uymayanlar**
1. **Madenci demircinin bacası arkasında kayboluyor.** (7,5) ocağında çalışırken gövdesinin yaklaşık %34'ü örtülü (gövde kutusu tahmini), görüntüde neredeyse seçilmiyor. Çözüm: demirci (7,6) → **(8,6)**. Örtme %0, bonus yine +1, yol 97/203 yerine 109/162 px, ocağın örtülmesi %18 yerine %14, kule ve taverna örtülmez. `main.gd:219`; testler: `test_bonus_gorunumu.gd:110`, `test_yapi_yolu.gd:33`.
2. **1280x720'de 3 sipariş varken** sipariş paneli 442 px'e genişliyor ve (3,5) ağacının sol yarısına yakınını kapatıyor. 1080'de kenarına değiyor. Üç sipariş yüksek itibar istediği için beklesin; panel genişliği `kod-gorunum` işi.

## Üst sıra: yapı kirişin arkasında
| Boş hücre, siluetin gizlenen kısmı | 1920x1080 | 1280x720 |
|---|---|---|
| Kiriş/hafta çubuğu, %50 ve üstü | **3:** (5,2) (6,2) (7,2), %78-80 | aynı 3 hücre |
| Kiriş/hafta çubuğu, %39-47 | 4: (4,2) (8,2) (5,3) (6,3) | aynı 4 hücre |
| Hedef paneli, %25-47 | 1: (3,3) | 2: (3,3) (3,4) |
| 3 siparişte ek, %50 ve üstü | 3: (3,4) (2,5) (2,6) | 4: ve (3,6) |

Sisli 0. ve 1. sıra da aynı yerde: oradan çıkan **kaynak** da kirişin arkasında kalır. Bu yüzden hücre yasaklamak sorunu çözmez.

**Oyuncu görebiliyor mu?** Evet, ama bilmiyor. Kamera WASD ve ok tuşlarıyla, yapı yerleştirirken de kayıyor; hiçbir yerde yazmıyor. Kaydırma sınırı hiç yok, oyuncu haritayı tamamen kaybedebilir. Başlangıç kamerasını kalıcı yukarı almak olmaz: 2. sırayı açmak için gereken 155 px, alttaki 6 hücreyi ekrandan çıkarır.

**Öneri: yapı kurulunca veya bölge açılınca, çatı üst arayüzün arkasındaysa kamera yalnız gerektiği kadar kaysın.** Kurmadan önce kaydırmak yanlış olur: farenin altındaki hücre değişir.
1. `Scenes/Components/CameraControl.gd:12` ve dosya sonu:
   ```gdscript
   position = (position + input_dir * move_speed * delta).clamp(MIN_POS, MAX_POS)
   # ...
   const MIN_POS := Vector2(12, 330)      # harita hücre merkezleri + üstte arayüz payı
   const MAX_POS := Vector2(1650, 1096)
   const TOP_UI := 190.0                  # kiriş + hafta çubuğu
   func reveal(top_y: float):             # top_y: çatının dünya y'si
   	var y := top_y + (get_viewport_rect().size.y / 2.0 - TOP_UI) / zoom.y
   	if y < position.y:
   		create_tween().tween_property(self, "position:y", maxf(y, MIN_POS.y), 0.5).set_trans(Tween.TRANS_SINE)
   ```
2. `main.gd:782` (`son_y`) sonrası: `$Camera2D.reveal(world_map.to_global(Vector2(0, son_y)).y - 92)`
3. `main.gd:163` (`do_unlock`) sonrası: `$Camera2D.reveal(world_map.to_global(cell_to_world(cell)).y - 92)`
4. `main.gd:325` ipucuna üçüncü satır: `WASD: haritayı kaydır`

**Denendi** (yama yalnız bellekte, iki boyutta da): 0.-3. sıra hücrelerinde çatı ekranda y=190'a geliyor, 5. sırada kamera oynamıyor; yukarı tuşu basılı tutulunca 330'da duruyor. `main.gd` çağrıları ve görüntü denenmedi.
**Kalan kusur:** hayalet kurulana kadar kirişin arkasında; kamera kendiliğinden geri dönmez, oyuncu WASD ile döner.
**Test:** (6,2)'ye yapı kur, 0,7 sn bekle: çatı y ≥ 189 olmalı. (6,5)'te kamera yerinde kalmalı.
