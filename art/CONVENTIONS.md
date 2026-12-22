# Asset sabitleri (stil kilidi)

Tek doğruluk kaynağı kod olarak: `art-src/stylelock.py`. Renkler: `art/palette.json`.
Bu dosya aynı değerlerin okunur hâli. Değiştirilecekse önce bu dosya + `stylelock.py` birlikte değişir.

## Hex (oyundaki ile birebir)
- Kaynak: `Scenes/World/world_map.tscn` → TileSet `tile_size = 131x110`, `tile_shape = hexagon`, ofset ekseni varsayılan (yatay ofset = **sivri üst**).
- Izgara adımı: yatay **131 px**, satır **82,5 px** (= 110 × 0,75). Tek numaralı satırlar sağa yarım hex kayık.
- Blender'da: hex yarıçapı R = 1 birim, köşe açıları 90° + 60°k (sivri uç +Y'de).
- **PPU = 131 / √3 = 75,633 px/birim** (zemin düzleminde x).
- Hex üst yüzü ekranda 131 px geniş, 151,26 × cos(eğim) = 110 px yüksek olacak şekilde kurulu.
- Zemin bloğu kalınlığı 0,35 birim (≈18 px), üst yüz z = 0, alt z = −0,35.

## Kamera
- **Ortografik**, sabit. Dünya +Y'ye bakar, X ekseninde dikeyden **43,348°** yatık (ufuktan yükseklik **46,652°**). Z dönüşü 0.
- Eğim `acos(110 / (2·R·PPU))` ile oyunun 131×110 hücre oranından türetilmiştir (sprite'lardan ölçülmedi).
- Dikey 1 birim = 51,92 px. Yani 1 birim yüksek duvar ekranda ≈ 52 px.
- Doğrulama (`review_scene.py` çıktısı): komşu merkez farkı dx = 131,0 px, dy = 82,5 px; merkez hücre tam ekran merkezinde.
- Not: Godot'daki `Camera2D` zoom'u 1,5. Asset piksel boyutu zoom'dan bağımsız, 1× olarak üretilir.

## Işık
- Tek **sun** ışığı, sabit: rotasyon (50°, 0°, −35°) → sol-ön-üstten gelir.
- Açı 10° (yumuşak gölge), güç 2,6. Ortam: beyaz dünya, güç 0,49. (Aşama 2'de gölgeyi açmak için 3,0/0,35 → 2,6/0,49 yapıldı.)
- Renk yönetimi: view transform **Standard**, look None (palet renkleri bozulmasın).
- Ölçüm: üst yüz render'ı palet rengine ±1/255 yakın (çim: palet `#8DB535`, render `#8EB635`). Sol yan yüz palet rengine yakın, sağ yan yüz daha koyu.

## Çıktı (2D, şeffaf PNG)
- Cycles CPU, 64 örnek, denoise açık, `film_transparent`.
- Tek asset **320×320 RGBA** (Aşama 2.1: duman/çatı detayı için 256 → 320). **Pivot = görüntü merkezi (160,160) = hex merkezi, z = 0 (üst yüz).**
  Zemin bloğu pivotun altına, bina pivotun üstüne taşar. Daha uzun yapı gerekirse tuvale yükseklik eklenir, pivot merkezde kalacak şekilde (üstten ve alttan eşit eklenir) ve burada not düşülür.
- Godot tarafı: Sprite2D merkezde (varsayılan), `offset` = 0. Mevcut sahnelerdeki elle verilmiş ofset/ölçekler Aşama 2'de yeni PNG'ye göre sıfırlanacak.
- Piksel filtresi projede *Nearest*; render 1× ölçekte olduğundan sorun yok.

## Palet
- `art/palette.json` → Blender'da `pal_<ad>` materyali (sRGB → lineer dönüşümü `stylelock.py` yapar, Roughness 1, Specular 0).
- Script ya da materyal kendi rengini yazmaz; yeni renk gerekirse önce palete eklenir.

## İnceleme sahnesi
- `blender -b -P art-src/review_scene.py` → `art/review_scene.blend` + `onizleme/review_grid.png` (3×3 hex, oyun kamerası ve ışığı, 1× piksel).
- Tüm değerlendirmeler bu sahnedeki render üzerinden yapılır.

## Aşama 2 ekleri
- Palete `roof_tile` (#9A3F2B) eklendi: kahverengi duvar ile kahverengi çatı ayırt edilmiyordu.
- Bina yönü: hex kenarına paralel, 30° yaw → kamera iki yüz görür (ön + sol uç; sol uç ışık alır).
- Ortak parçalar `art-src/parts.py`: hex_base, wall, foundation, corner_posts, beam, window, door, gable_roof, chimney, barrel, hanging_sign, stone_path.
- Her binanın kendi hex tabanı vardır (taban çim; üst yüz komşu zemin ile aynı seviyede, dikişsiz).
- Godot: Sprite2D merkezde; `tavern.tscn` Sprite2D konumu (24,32) = node origininin düştüğü hücre (5,5) merkezi. Eski sprite'lar `Assets/_old/` altında (`.gdignore` ile import dışı).
- Bilinen not: dirt (toprak) zemini hâlâ eski sprite; yeni çim 131 px ızgaraya tam oturur, eski zeminler daha büyük.

## Aşama 2.2 — toprak zemini
- `art-src/hex_toprak.py` → `icon_dirt.png` (320×320). Palete `dirt_light` eklendi.
- `world_map.tscn`: toprak kaynağının doku bölgesi 320×320; hiçbir hücrede kullanılmayan 60 geçersiz atlas girdisi silindi (TileMap verisi yalnız (0,0) kullanıyor; doğrulandı). Silmeden önceki dosya scratchpad'de yedekli.
- Bilinen sınır: toprak hücrelerinin hepsi aynı sprite → leke deseni tekrar ediyor. Çözüm (ayrı onay): 3-4 varyant + alternatif tile, ama TileMap verisine dokunmayı gerektirir.

## Aşama 2.3 — kalan asset'ler
- Üretilenler: ağaç (`kaynak_agac.py` → icon_tree), taş madeni (`kaynak_tas_madeni.py` → icon_stoneCave), buğday tarlası (`kaynak_bugday_tarlasi.py` → icon_farmWheat), demirci (`bina_demirci.py` → UI/blacksmith.png), zar kulesi (`bina_zar_kulesi.py` → Buildings/icon_diceTower.png). Hepsi 320×320, kendi hex tabanıyla.
- Palete `crystal`, `crystal_light` eklendi.
- Hizalama bulgusu: eski sprite'ların görüntü merkezi, düğüm origininden değil, (82..83, 90..96)×ölçek uzaklığında bir **hücre merkezine** denk geliyordu (tavernada 19 px, taş madeni 22, buğdayda 13–17; ağaçlarda ~42 px sapma). Yeni sprite'lar eski konumda bırakıldı (ters ölçekle 1:1), **düğümler en yakın hücre merkezine oturtuldu** (`main.tscn`, ≤ 42 px). Blacksmith origini hücre merkezidir (hayalet bina `map_to_local` ile konumlanıyor) → sprite (0,0), ölçek 1.
- Dokunulmayan, önceden var olan hata: `main.gd:41` `pressed` sinyali hem sahnede hem kodda bağlı ("already connected") → oyun başlarken 1 hata günlüğe düşüyor.

## Aşama 3 — KayKit Medieval Hexagon (CC0) ile render
- Paket `art/vendor/kaykit_medieval_hexagon/` (LICENSE.txt orada; `.gdignore` var). Hex pointy-top, R=1.1547, üst yüz z=0 → ölçek 1/1.1547, plaka z 0.35, bina ×1.3.
- `art-src/kaykit.py` (`blender -b -P art-src/kaykit.py`) → `art/out/kk_*.png`; oyundaki icon_* dosyalarının üstüne kopyalandı (eski kendi üretimlerimiz `art/out/icon_*.png` olarak duruyor, `Assets/_old/` ilk sürümler).
- Işık bu hat için: güneş 1.7, ortam 0.75.
- Toprak varyantları: icon_dirt_b/c/d (yaw 60/180/300), world_map.tscn kaynak 8–10; toprak hücrelerinin ~%75'i koordinat hash'iyle dağıtıldı. Yedek: scratchpad world_map.before_variants.tscn.
- Doğrulandı: demirci ve zar kulesi yeni sprite'larla hücre merkezine oturuyor.

## İşçiler
- `art-src/worker.py` → `art/out/worker_{wood,wheat,stone}.png` (96×128, merkez = (0,0,0.6), yaw 145°, ×1.25). Oyunda `Assets/Art/UI/worker_*.png`; `worker.gd` mesleğe göre doku seçer, Sprite2D (70,65) ölçek 1.
- Palete eklendi: skin, cloth_blue, cloth_red, cloth_cream, metal. Eski lumberjack.png yerinde duruyor, kullanılmıyor.

## UI ve çevre (7–8)
- `art-src/ui_icons.py` → `art/out/ui_{stone,wood,wheat,gold,beer,hammer}.png`; oyundaki icon_* / hammer.png üstüne yazıldı (eskileri `Assets/_old/*_ui_old.png`). Palete gold, gold_dark, beer_amber eklendi.
- `art-src/background.py` → `art/out/bg_lowpoly.png` (1792×980, DOF'lu low-poly dağ + gün batımı) → `Assets/Art/UI/bg.png` (eski: `Assets/_old/bg_old.png`).
- Ağaç çeşitleri: `kaykit.py` tree_b/c/d → `icon_tree_b/c/d.png`; `tree.gd` konuma göre seçer (yalnız odun kaynakları).
- `art/.gdignore` eklendi (Godot art/ altını içe aktarmasın); oradaki `.import` dosyaları silindi.
