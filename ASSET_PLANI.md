# Asset planı: tek low-poly stile geçiş

1. aşama (envanter), 22 Aralık 2026. Oyunda hiçbir kod, sahne veya görsel değiştirilmedi.

## 0. Önce çözülmesi gereken: stil kiti eksik

`hextavern_style_kit/` projede yok; Masaüstü, Belgeler ve İndirilenler'de de bulunamadı. Projede bunun yerine `hextavern_test_set/` var.

| Brifte geçen | Durum |
|---|---|
| 6 model | **Var**, `hextavern_test_set/*.glb` |
| `kit.py` | **Yok.** 3. aşama buna bağlı (B sınıfı: box, beam, frustum, blob, gable) |
| `render.py` | **Yok** |
| `preview/scene.png`, `preview/sheet.png` | **Yok.** 2. aşamadaki karşılaştırma buna bağlı |

Modellerin brifteki modeller olduğu ölçülerden anlaşılıyor: buğday tam 3852 üçgen, hex yarıçapı 0.985, malzemeler `HT_Palette` ve `HT_Glow`, ayrı `mill_sails` node'u, 48 renkli palet (16 x 3), Blender 5.3 ile kaydedilmiş `.blend`. Hedef görünümü (`preview/`) göremediğim için bu plan, modellerden aldığım kendi test render'ıma dayanıyor.

### Modellerin ölçüsü (Blender ekseni, Z yukarı)

| Model | Üçgen | Bütçe | Genişlik x derinlik x tepe | Not |
|---|---|---|---|---|
| `tile_grass` | 396 | 1500 | 1.706 x 1.970 x 0.127 | uygun |
| `tile_wheat` | **3852** | 1500 | 1.706 x 1.970 x 0.350 | %61 azaltılmalı, başaklar inceltilecek |
| `tile_stone` | 328 | 1500 | 1.706 x 1.970 x 0.636 | uygun |
| `building_tavern` | 3252 | 3500 | 1.335 x 1.270 x 1.520 | uygun; tabela kupası büyüyünce yalnız 248 üçgen pay var |
| `building_mill` | 1268 | 3500 | 1.252 x 1.060 x 1.756 | uygun; kanat ayrı node |
| `prop_tree` | 400 | 500 | 0.719 x 0.570 x 1.007 | uygun; tek ağaç |

Hex plakalarının alt yüzü -0.42.

## 1. Projenin teknik durumu

| Soru | Cevap | Kaynak |
|---|---|---|
| 2D / 3D | **2D** (Godot 4.8, TileMapLayer + Sprite2D). Mevcut sprite'lar zaten Blender'dan render | `world_map.tscn` |
| Hex yönü | **Sivri uç yukarıda** | `tile_shape = 3`, varsayılan yatay ofset |
| Hex boyutu | Dünyada **131 x 110 px**; satır adımı 82.5 px. Doku 2 kat (262 x 220), katman ölçeği 0.5 | `world_map.tscn` |
| Blender karşılığı | Yarıçap 1.0, merkezler arası 1.732 x 1.5, 75.63 px/birim | `art-src/stylelock.py` |
| Render kamerası | Ortografik, yatay dönüş yok, ufuktan **46.65 derece** yukarıda | `stylelock.py` |
| Oyun kamerası | Camera2D, başlangıç zoom 1.5, aralık 0.5 - 3.0 | `main.tscn`, `CameraControl.gd` |
| Harita | 56 hücre (33 toprak, 23 çim) + açılabilir sis hücreleri | `tile_map_data` |

**Kit projeye ölçek değişmeden oturuyor.** Merkez aralıkları aynı. 0.985 yarıçap, komşular arasında yaklaşık 2 px derz bırakır. Ön yüz yönü de doğru: Godot'ta +Z, render kamerasına bakan yüz.

## 2. Envanter

Öncelik: **P1** = 2. aşama denemesi, **P2** = her an ekranda, **P3** = daha seyrek görünen dünya öğesi, **P4** = UI ve ikon (en son).
"Boyut", dosyanın pikseli; "ölçek", oyundaki toplam sprite ölçeği. Kısaltma: `Hi/` = `Assets/Art/Hi/`.

### 2.1 Zemin

| Mevcut dosya | Nerede | Boyut / ölçek | Yeni model | Durum | Öncelik |
|---|---|---|---|---|---|
| `Hi/tile_grass.png` | TileSet kaynak 1; ayrıca sis katmanı (aynı doku, koyu tonlu) | 640 / 0.5 | `tile_grass` | hazır | P1 |
| `Hi/tile_dirt.png`, `_b`, `_c`, `_d` | TileSet kaynak 0, 8, 9, 10; haritanın %59'u | 640 / 0.5 | `tile_dirt_a..d` | **üretilecek** | P2 |

### 2.2 Kaynak hücreleri

| Mevcut dosya | Nerede | Boyut / ölçek | Yeni model | Durum | Öncelik |
|---|---|---|---|---|---|
| `Hi/farmWheat.png` | `WheatFarm.tscn` | 640 / 0.5 | `tile_wheat` | hazır, sadeleşecek | P2 |
| `Hi/stoneCave.png` | `StoneMine.tscn` | 640 / 0.5 | `tile_stone` | hazır | P2 |
| `Hi/tree*_ground.png`, `Hi/tree*_top.png` (4 çeşit) | `tree.gd`; zemin sabit, taç rüzgârda sallanıyor | 640 / 0.5 | `tile_forest_a..d` | `prop_tree` kopyalarından dizilecek | P2 |

### 2.3 Binalar

| Mevcut dosya | Nerede | Boyut / ölçek | Yeni model | Durum | Öncelik |
|---|---|---|---|---|---|
| `Hi/tavern_ground.png`, `Hi/tavern_top.png` | `tavern.tscn` | 640 / 0.5 | `building_tavern` | hazır, kupa büyüyecek | P1 |
| `Hi/windmill/f00..f11.png` | `windmill.gd`, 12 kare, 7 fps | 640 / 0.5 | `building_mill` + `mill_sails` | hazır | P1 |
| `Hi/blacksmith.png` | `Blacksmith.tscn`, baca dumanı var | 640 / 0.5 | `building_blacksmith` | üretilecek | P2 |
| `Hi/lumbermill.png` | `Lumbermill.tscn` | 640 / 0.5 | `building_lumbermill` (testere ayrı node) | üretilecek | P2 |
| `Hi/diceTower_ground.png`, `Hi/diceTower_top.png` | `dice_tower.tscn` | 640 / 0.5 | `building_dice_tower` | üretilecek | P2 |

### 2.4 Bina seviyeleri

Bugün **hiçbir binanın seviye görseli yok.** Seviyesi olan tek bina taverna (0-6). Demirci (en fazla 3), değirmen ve kereste (en fazla 2) seviye atlamıyor, ayrı kopya olarak kuruluyor.

| Öneri | Seviye | Fark | Öncelik |
|---|---|---|---|
| `building_tavern` | 0-1 | mevcut model | P1 |
| `building_tavern_l2` | 2-3 | yan kanat, ikinci baca | P3 |
| `building_tavern_l3` | 4-6 | üçüncü kat veya kule, daha çok ışık | P3 |

Bunun için seviyeye göre görsel seçen birkaç satır gösterim kodu gerekir; oyun mantığı ve kayıt değişmez.

### 2.5 Karakterler

| Mevcut dosya | Nerede | Boyut / ölçek | Yeni model | Durum | Öncelik |
|---|---|---|---|---|---|
| `Hi/worker_wood.png`, `_wheat`, `_stone` | `worker.gd` | 192x256 / 0.5 | `char_lumberjack`, `char_farmer`, `char_miner` | üretilecek | P2 |
| `Hi/guest_a.png`, `_b`, `_c` | `tavern.gd`, müşteriler | 192x256 / 0.34 | `char_guest_a..c` | üretilecek | P3 |
| `UI/icon_wood.png` | `worker.tscn`, taşınan yük | 192 / 0.12 | `prop_carry_wood`, `_wheat`, `_stone` | üretilecek | P3 |

Yük görseli şu an çiftçi ve madencide de odun gösteriyor. Üç ayrı yük için küçük bir gösterim kodu gerekir.

### 2.6 Dekor ve arka plan

| Mevcut | Nerede | Boyut | Yeni | Öncelik |
|---|---|---|---|---|
| `Assets/Art/UI/bg.png` | `main.tscn` BackgroundLayer, tam ekran | 1792x980 | `bg_scene`: kit parçalarından kurulan manzara render'ı | P3 |
| Taverna çevresi (fıçı, kasa, çuval, kova) | `tavern_top.png` içinde gömülü | - | gerekirse `prop_barrel`, `prop_crate`, `prop_sack` | P3 |

### 2.7 Kodla çizilenler (dosyası yok)

| Öğe | Nerede | Öneri |
|---|---|---|
| Zar jetonu | `resource_token.gd` | kalsın, renkleri palete çekilsin (P4) |
| Duman, kıvılcım, ateş böceği, kuş | `Scripts/FX/` | kalsın; konumları yeni binalara göre ayarlansın |
| Taverna pencere ışığı ve müşteri kapısı | `tavern.gd` | **elle girilmiş koordinatlar**, yeni modele göre yeniden ayarlanmalı (P1) |
| Bulut gölgesi, renk derecelendirme | `Assets/Shaders/` | yeni renklerle yeniden değerlendirilmeli (P1) |
| Gün ışığı döngüsü | `main.gd` | kalsın |

### 2.8 UI ve ikonlar (en son)

| Mevcut dosya | Nerede | Boyut | Yeni | Öncelik |
|---|---|---|---|---|
| `UI/icon_stone.png`, `icon_wood`, `icon_wheat`, `icon_beer` | `main.tscn` kaynak çubuğu | 192 | aynı modellerden render: `icon_*` | P4 |
| `Icons/icon_money_token.png` | kaynak çubuğu, altın | 192 | `icon_gold` | P4 |
| `UI/worker_*.png` (3) | işçi alma butonları | 96x128 | `char_*` render'ı | P4 |
| `Hi/tavern.png`, `Hi/diceTower.png` | taverna ve jeton butonu ikonu | 640 | yeni bina render'ları | P4 |
| Demirci, değirmen, kereste ikonları | sahnedeki `Sprite2D` dokusundan otomatik | - | kendiliğinden yenilenir (node adı korunmalı) | P4 |
| `UI/hammer.png` | inşa menüsü düğmesi | 360 | `icon_hammer` | P4 |
| `icon.svg` | uygulama ikonu (Godot varsayılanı) | - | `icon_app` | P4 |

### 2.9 Kullanılmayanlar (yeni model gerekmez)

- `HexTiles/asset_1130_*.png` (35 dosya, 1152x648). Biri TileSet'te tanımlı ama hiçbir hücrede yok.
- `HexTiles/icon_*.png`, `dirt_10`, `stone_09`, `tileDirt_full`; `Art/Buildings/` (3 dosya). TileSet kaynak 2, 3, 4, 5, 7 tanımlı ama kullanılmıyor.
- `Hi/tree.png`, `tree_b`, `tree_c`, `tree_d` ve `Hi/windmill.png` (katmanlı sürümleri kullanılıyor; `tree.png` yalnız sahnede yer tutucu).
- `UI/buildMenu.png` (açılışta gizleniyor), `UI/lumberjack.png` (yer tutucu), `UI/blacksmith.png`, `UI/icon_meat.png`.
- `Icons/icon_gold_token`, `icon_stone_token`, `icon_wood_token` (sonuncusu yalnız hiçbir yerde kullanılmayan `number_token.tscn` içinde).
- `Assets/_old/` (önceki arşiv).

Bunlar 3. aşamada silinmeden `Assets/_eski/` altına taşınabilir. Klasör adı projede büyük harfle `Assets`. Sahnelerde referansı olanların önce bağlantısı temizlenmeli.

## 3. Yol karşılaştırması

| | (a) Modelleri PNG sprite'a render | (b) Sahneyi 3D'ye geçirmek |
|---|---|---|
| Oyun mantığı | Dokunulmaz | Yürüme, tıklama, yerleştirme, sıralama ve kamera yeniden yazılır. 2D türleri 16 script'te, 140'tan fazla satırda geçiyor |
| Kayıt | Dokunulmaz | Bina ve jeton konumları 2D piksel olarak kayıtlı; dönüşüm gerekir |
| Hazır altyapı | Kamera, ölçek, katmanlı render zaten çalışıyor | Sıfırdan |
| Işık | Render'a gömülü. Pencere parlaması ayrı katman olarak akşam açılabilir | Gerçek zamanlı güneş ve gölge |
| Gölge | Bina gölgesi komşu hex'e ve işçilere düşmez | Doğal |
| Animasyon | Kare kare (kanat 12 kare) | Akıcı dönüş |
| Kamera | Açı sabit | Döndürülebilir |
| Netlik | En yakın zoom'da (3.0) 2 kat doku yaklaşık 1.5 kat büyür, hafif yumuşar | Her zoom'da net |
| Performans | Çok düşük yük; MultiMesh gerekmez | MultiMesh ve ölçüm gerekir |
| Risk | Düşük | Yüksek |

### Öneri: (a)

Brifin "oyun mantığına, dengeye ve kayıt sistemine dokunma" şartını yalnızca (a) karşılıyor. Kit de mevcut render kamerasına ölçek değişmeden oturuyor. İleride 3D'ye geçilirse aynı `.glb` dosyaları kullanılır, model emeği boşa gitmez.

(a) seçilirse brifin **IŞIK bölümü şöyle uyarlanır:**
- Alçak turuncu güneş, mor-mavi ortam ışığı ve yumuşak gölge Blender render ayarına girer.
- `HT_Glow` yüzeyleri ayrı katman olarak render edilir ve akşam güçlenir; taverna önündeki sıcak ışık da böyle yapılır.
- MultiMesh maddesi düşer. Performans yine ölçülür.

## 4. Riskler

1. **Işık çift sayılabilir.** Turuncu güneş render'a gömülürse, oyundaki gün döngüsü ve renk derecelendirme üstüne bir kat daha turuncu ekler. 2. aşamada bu ikisi zayıflatılarak denenmeli.
2. **Palette mavi yok.** Madenci şu an mavi tunikli. Paletle gri tunik ve kask öneriyorum; oduncu kırmızı, çiftçi krem kalabilir.
3. **Plaka kalınlığı farklı** (kit 0.42, mevcut 0.35). Haritanın ön kenarı yaklaşık 4 px aşağı uzar. Eski ve yeni plakalar yan yana geldiğinde fark görünür, bu yüzden zeminler birlikte değişmeli.
4. **Tıklama alanı hex'ten büyük.** Kaynakların dairesi yaklaşık 85 px yarıçaplı, hex'in iç yarıçapı 65.5 px; komşu hücreye taşıyor. Mevcut bir durum, 2. aşamada kontrol edilecek.
5. **Blender sürümü.** Kit 5.3 ile üretilmiş, bu bilgisayarda 5.2 var. `.glb` ve `.blend` dosyaları 5.2'de açıldı; `kit.py` denenemedi.
6. **Bina siluetleri.** Taverna ve değirmen aynı kırmızı çatıyı kullanıyor. Yeni binalar renkle değil biçimle ayrışmalı: demirci geniş baca ve ocak, kereste açık sundurma ve testere, zar kulesi ince uzun kule.

## 5. Üretim sırası (3. aşama)

| Grup | Parçalar |
|---|---|
| 1. Zemin | `tile_dirt_a..d`, sadeleşmiş `tile_wheat` |
| 2. Kaynak | `tile_forest_a..d`, `tile_stone` uyarlaması |
| 3. Binalar | `building_blacksmith`, `building_lumbermill`, `building_dice_tower`, taverna kupası |
| 4. Karakterler | 3 işçi, 3 müşteri |
| 5. Seviye ve yük | `building_tavern_l2`, `_l3`, 3 taşınan yük |
| 6. Arka plan | `bg_scene` ve dekorlar |
| 7. UI | kaynak, işçi ve buton ikonları |

## 6. Onay bekleyen kararlar

1. **Kit:** `hextavern_style_kit/` klasörü (`kit.py`, `render.py`, `preview/`) projeye eklenmeli.
2. **Yol:** (a) sprite render önerisi uygun mu?
3. **Taverna:** 7 seviye için 3 görünüm yeterli mi?
4. **Madenci:** gri tunik uygun mu, yoksa palete mavi mi eklensin?

## 7. Karar ve 2. aşama durumu (22 Aralık 2026)

**Seçilen yol: (b) 3D.** Bölüm 3'teki (a) önerisi geçersiz.

Oyun mantığı 2D'de aynen kaldı. `Scripts/View3D/world_view.gd` 2D dünyayı her karede izleyip 3D modellerle çiziyor; `main.gd`'ye yalnızca bunu başlatan `setup_view3d()` eklendi. Böylece yürüme, tıklama, yerleştirme ve kayıt yeniden yazılmadı.

| Kontrol | Sonuç |
|---|---|
| Hizalama | 56 hücrede, 3 zoom'da 2D/3D farkı 0.001 pikselden az |
| Hex | sivri uç yukarıda; kit 0.985 yarıçapı projedeki 1.0'a büyütüldü (derz kapandı) |
| Tıklama | değirmen yerleştirme, bölge açma ve kaynak seçme denendi, doğru hücrede |
| Performans (RTX 2060, ~1080p, vsync kapalı) | 3D ile ~235 fps, GPU 3.6 ms; 3D kapalıyken ~443 fps, GPU 1.7 ms |

**Kitte düzeltilecek:** yuvarlak parçalarda (kaya, çuval, ağaç tacı) bazı üçgenler ters yöne bakıyor. Oyunda çift yüzlü malzemeyle giderildi; asıl düzeltme `kit.py` içinde yüzey yönlerini yeniden hesaplamak.

**Geçici olanlar (3. aşamada değişecek):** düz toprak hex'i (kodla üretiliyor), demirci, kereste ve zar kulesi (eski resim, ayakta duran düzlem), işçiler ve müşteriler (aynı şekilde), arka plan resmi.
