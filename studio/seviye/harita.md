# Başlangıç haritası: inceleme ve yeni yerleşim

Durum: öneri, uygulanmadı. Sayılar sahne dosyaları ve koddan hesaplandı; oyun çalıştırılmadı.
Kısa sonuç: **asıl sorun yerleşim değil, kamera.** Ada zaten tavernaya göre simetrik, ama kamera sağ üste bakıyor: 7 hücre ekran dışında. Öneri: kamerayı kaydır, 3 düğüm taşı, 21 hücreyi toprak yerine çim yap.

Hücre merkezi (WorldMap-yerel): `x = 65.5 + 131*hx + (hy tek ise 65.5)`, `y = 55 + 82.5*hy`.
Ekran: `(yerel + (-53,134) - kamera) * 1.5 + (960,540)`.

## (a) Mevcut harita
56 hücre: 33 toprak, 23 çim. `T` toprak, `g` çim, `.` hücre yok. Tek satırlar yarım hücre sağda.
`TAV` taverna, `A` ağaç, `B` buğday, `S` taş, `Z` zar kulesi.
```
hx     2   3   4   5   6   7   8   9   10
 2     .   .   g   g   g   g   g   .   .
 3       .   g   T   T   T   T   g   .   .
 4     .   g   A   A   T   T   T   g   .
 5       g   A   T   T   T   S   T   Z   .
 6     g   T   T   T  TAV  T   T   T   g
 7       g   T   B   T   T   T   T   g   .
 8     .   g   T   T   B   T   T   g   .
 9       .   g   g   g   g   g   g   .   .
```
| Düğüm | Hücre | Konum (yerel) | Sprite merkezi - köken |
|---|---|---|---|
| Tavern | (6,6) | 768.5, 454 | 83, 96 |
| Tree / Tree2 / Tree3 | (3,5) / (5,4) / (4,4) | 429.7,364 / 626.2,281.5 / 495.2,281.5 | 94.3, 103.5 (82,90 x 1.15) |
| StoneMine | (7,5) | 958.6, 369.4 | 89.38, 98.1 (82,90 x 1.09) |
| WheatFarm / WheatFarm2 | (4,7) / (6,8) | 565.6,534.4 / 762.1,616.9 | 89.38, 98.1 |
| DiceTower | (9,5) | 1235, 476.5 | 75, -9 |

## (b) Ölçümler
**Yürüme** (hız 100 px/sn; kapı = taverna kökeni + (0,20), hedef = kaynak kökeni + (0,50)):

| Kaynak | Tek yön px | Gidiş-dönüş sn |
|---|---|---|
| Ağaç (5,4) / (4,4) / (3,5) | 201 / 308 / 344 | 4.0 / 6.2 / 6.9 |
| Buğday (6,8) / (4,7) | 193 / 231 | 3.9 / 4.6 |
| Taş (7,5) | 198 | 4.0 |

- İşçi en yakın dolu kaynağa gider; uzak ağaçlar yalnız yakındaki tükenince (10 birim, 5 sn yenilenme) kullanılır.
- **Yeni işçi (0,50)'de doğuyor:** ekran dışı. İlk kaynağa varış: odun 5.6, buğday 7.8, taş 10.3 sn. Oyuncu 50 altın verip kimseyi görmüyor. Kapıda doğsa yaklaşık 2 sn.

**Boş inşa hücresi:** 48 (26 toprak + 22 çim). Sınırlar en çok 7 bina veriyor (3 demirci, 2 değirmen, 2 kereste). Yer sıkıntısı yok, yön gösteren yok.

**Toprak/çim ayrımının oyunda anlamı yok.** `is_tile_free` yalnız "hücre var mı, dolu mu" diye bakar; çime de bina konur. Yapı konan toprak 3D'de çime döner. Oyuncu kahverengiyi "arsa", yeşili "yasak" sanabilir; 26 kahverengi çukur da görüntüye hâkim.

**Arayüz ve ekran** (1920x1080, zoom 1.5, kamera 965,542; 3 siparişli panel yüksekliği 223 px tahmin):

| | Hücreler |
|---|---|
| En az yarısı ekran dışında (7) | (2,6) (3,9) (4,9) (5,9) (6,9) (7,9) (8,9) |
| En az yarısı arayüz altında (5) | (3,3) (4,2): hedef/sipariş; (2,7) (3,7) (3,8): işçi butonları |
| İnşa menüsü açıkken ek (5) | (5,8) **(6,8) buğday, %89 kapalı** (7,8) (8,8) (9,8) |
| Tamamen açık | 35 / 56 |

- Jeton alınca menü kapanmıyor (`buy_token`); (6,8) buğdayına jeton koymak için menüyü elle kapatmak gerekiyor.
- Çekiç butonunun tıklama alanı 365x361 px, görünen daire yaklaşık 196 px. Saydam kenar da tıklamayı yutar.
- Kaynak tıklama çemberi 85-90 px, hex iç yarıçapı 65.5 px: çember komşu hex'e yaklaşık 20-25 px taşar. Bitişik kaynaklarda jeton yanlış kaynağa gidebilir.

**Kompozisyon** (`asama2_ogle.png`): taverna sol altta, sağ üçte bir boş manzara. Buğdaylar ayrık, zar kulesi uzakta tek başına; bölge hissi yalnız ormanda var.

## (c) Yeni yerleşim
`d` toprak = önerilen arsa, `g` çim. Kaynak ve yapı hücrelerinin zemini de çim.
```
hx     2   3   4   5   6   7   8   9   10
 2     .   .   g   g   g   g   g   .   .
 3       .   g   g   g   g   g   g   .   .
 4     .   g   A   A   g   g   g   g   .        KB: orman
 5       g   g   A   d   d   S   Z   g   .      KD: taş ocağı + zar kulesi
 6     g   g   d   d  TAV  d   d   g   g        orta: avlu
 7       g   g   d   d   d   d   g   g   .      GB: zanaat mahallesi (boş arsalar)
 8     .   g   d   d   B   B   g   g   .        G-GD: buğday tarlası
 9       .   g   g   g   g   g   g   .   .
```
Gerekçe: her bölge tek küme ve tavernadan ayrı yönde. Avlu halkası (6 hücre) oyuncuya kalır. GB açık kalır, çünkü müşteriler soldan gelir. Kule taş ocağının yanında; arkasında kaynak yok, hiçbirini örtmez.

**Kamera (herkeste, kayda yazılmaz):** `Camera2D.position` (965,542) → **(798.5, 650)**, zoom 1.5 aynı. Taverna ekranda (960,591).

| Düğüm | Hücre | Eski konum | **Yeni konum** | Sprite merkezi | Ekran |
|---|---|---|---|---|---|
| Tree | (3,5)→(4,5) | 429.7, 364 | **560.7, 364** | 655, 467.5 | 665, 467 |
| WheatFarm | (4,7)→(7,8) | 565.6, 534.4 | **893.1, 616.9** | 982.5, 715 | 1157, 839 |
| DiceTower | (9,5)→(8,5) | 1235, 476.5 | **1104, 476.5** | 1179, 467.5 | 1451, 467 |
| Worker (odun) | - | 1181, 626 | **690, 474** | köken + (70,65) | 823, 575 |
| Worker2 (taş) | - | 1229, 384 | **860, 474** | aynı | 1078, 575 |
| Worker3 (buğday) | - | 908, 124 | **790, 520** | aynı | 973, 644 |

Tavern, Tree2, Tree3, StoneMine, WheatFarm2 **yerinde kalır**.

**Zemin:** şu 21 hücrenin kaynağı 0/8/9/10 yerine **1** (atlas 0,0): (4,3) (5,3) (6,3) (7,3) (4,4) (5,4) (6,4) (7,4) (8,4) (3,5) (4,5) (7,5) (8,5) (3,6) (6,6) (9,6) (3,7) (8,7) (6,8) (7,8) (8,8).
Toprak kalan 12 arsa: (5,5) (6,5) (4,6) (5,6) (7,6) (8,6) (4,7) (5,7) (6,7) (7,7) (4,8) (5,8). Hücre kümesi (56) ve sis (29) değişmez, `genisleme.md` etkilenmez. Çime inşa serbest kalır; toprak yalnız öneridir.

**Yeni ölçümler**

| | Eski | Yeni |
|---|---|---|
| Ekran dışı hücre / tamamen açık hücre | 7 / 35 | 0 / 40 |
| Arayüz altındaki kaynak, yapı veya arsa (menü açıkken dahil) | (6,8) | yok |
| Ağaç tek yön px | 201 / 308 / 344 | 201 / 216 / 308 |
| Buğday tek yön px | 193 / 231 | 193 / 230 |
| Taş tek yön px | 198 | 198 |

Yeni kamerada en az yarısı kapalı 9 hücre, hepsi boş çim: (4..8,2), (3,3), (3,4), (2,5), (9,8). Menü açıkken 9. satır da kapanır.

**Denge:** işçi döngüsü 10 dk simüle edildi (1, 2, 4, 8 işçi; alet 0 ve 3). Üretim farkı odun -%2..+%20, buğday -%1..+%21, taş %0. %25 eşiğinin altında; büyük farklar kaynağın sık tükendiği kalabalıkta. Simülasyon oyunun dışında, basitleştirilmiş kopya; denge botu doğrulamalı.

## (d) Eski kayıtlar
Kayıt; binaları ve jetonları piksel konumla, açılan bölgeleri hücreyle tutar. Kaynakların ve kulenin yeri kayıtta yok, sahneden gelir. Yeni yerleşim herkese uygulansaydı:
- **Jeton kaybı:** jeton 4 px içinde kaynak arar. Tree ve WheatFarm'daki jetonlar sessizce kaybolur, 10 sn sonraki otomatik kayıtla kalıcı silinir.
- **Çakışma:** (4,5), (7,8) veya (8,5)'e kurulmuş bina kaynakla ya da kuleyle üst üste biner; yükleme dolu hücre kontrolü yapmaz.
- Açılan bölgeler ve işçiler bozulmaz.

**Koruma: yeni yerleşim yalnız yeni oyunda.** Kayda `"layout": 2` eklenir. Dolu kayıtta alan yoksa 1 sayılır ve üç düğüm eski yerine alınır; sonraki kayıtlar 1 yazmayı sürdürür. Kamera ve zemin rengi iki yerleşimde de yeni olur. Mevcut kayıtla oynayan kişi yeni yerleşimi "Yeni oyun" deyince görür.

## (e) Uygulama
1. `kod-sistem`, `main.tscn` + `world_map.tscn`: (c)'deki kamera, 6 düğüm, 21 hücre.
2. `kod-sistem`, `main.gd`: `_ready` içinde `restore_from_save`'den **önce**:
   ```gdscript
   const LEGACY_POS = {"Tree": Vector2(429.7, 364), "WheatFarm": Vector2(565.6, 534.4), "DiceTower": Vector2(1235, 476.5)}
   var layout := 2
   # _ready:
   layout = 2 if save.is_empty() else int(save.get("layout", 1))
   if layout == 1:
       for n in LEGACY_POS: world_map.get_node(n).position = LEGACY_POS[n]
       for w in world_map.get_children():   # işçiler hedefi kendi _ready'lerinde, eski yere göre seçti
           if "assigned_job" in w and w.assigned_job != "none": w.find_and_go_to_resource()
   ```
   `save_now` sözlüğüne `"layout": layout`.
3. `kod-sistem`: yeni işçi (0,50) yerine `Tavern.position + Vector2(0, 20)`'de doğsun (`worker_al` ve `restore_from_save`). Tıklama yarıçapı: ağaç 57, buğday/taş 60 (yerel). `buy_token` menüyü kapatsın.
4. `kod-sistem`, `tools/ci/shots.gd` 39. satır: kamera (798.5, 650).
5. `kod-gorunum`: `ambient.gd` kuşları y 40-260'ta uçuruyor, yeni kamera y 290'dan başlıyor: **kuşlar görünmez olur**, yüksekliği kameraya göre ver. Çekice tıklama maskesi. İnşa modunda boş hücreleri (çim dahil) hafif parlat.

**Kabul ölçütleri** (`tests/` altında)
1. Yeni oyunda her kaynak, taverna ve kulenin sprite merkezi (c)'deki hücrede, merkeze 1 px'ten yakın; hiçbir hücrede iki nesne yok.
2. 56 hücre: 12 toprak, 44 çim. `is_tile_free` 48 hücrede doğru (36 çim + 12 toprak).
3. 1920x1080'de 8 nesne ve 12 arsanın merkezi ekran içinde; hiçbir arayüz dikdörtgeninde değil (açık menü, 3 sipariş dahil).
4. `layout` alanı olmayan kayıt (jetonlar üç ağaç ve iki buğdayda, bina (4,5) ve (7,8)'de): 5 jeton ve 2 bina korunur, çakışma yok; kaydedip yeniden açınca sonuç aynı.
5. Yeni oyunun kaydı `layout: 2` yazar; (7,8) buğdayındaki jeton kapat-aç sonrası durur.
6. İşçi alınınca ilk karede ekran içinde; ilk kaynağa 3 sn'de varır (kaynak doluyken).
7. Denge botunda aynı tohumlarla haftalık altın farkı %25'in altında.
8. `shots.sh` görüntüsünde lider bakar: taverna ortada, dört bölge ayrı okunuyor, kuşlar gündüz görünüyor. Arka plan manzarasının yeni kadrajdaki hali henüz görülmedi.
