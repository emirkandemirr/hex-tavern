# RAPOR_ASSET — AŞAMA 0 (Durum analizi)

Kod/dosya değiştirilmedi; yalnızca bu rapor yazıldı. Emin olunmayan yerler "bilinmiyor" diye işaretli.

## 1. 2D mi 3D mi?
**2D.** Kanıt:
- `main.gd` → `extends Node2D`; `Scenes/UI/main.tscn` kökü `Main` (Node2D), kamera `Camera2D`.
- `Scenes/World/world_map.tscn` → `TileMapLayer` (`tile_shape = 3` = hexagon, `y_sort_enabled`, `z_index = -1`).
- Binalar/kaynaklar/işçi: `Node2D` + `Sprite2D` (`tavern.tscn`, `Blacksmith.tscn`, `dice_tower.tscn`, `tree.tscn`, `StoneMine.tscn`, `WheatFarm.tscn`, `worker.tscn` = CharacterBody2D + Sprite2D).
- Projede `MeshInstance3D`, `Camera3D`, `.glb`, `.blend` yok. Görseller önceden çizilmiş PNG (3/4 görünüşlü, sahte-3D).
- `project.godot`: Godot 4.5, Forward Plus, viewport 1920x1080, stretch `canvas_items`/`expand`, `default_texture_filter=0` (nearest), `snap_2d_transforms_to_pixel=true`.

## 2. Hex geometrisi
- **Yön: sivri üst (pointy-top) — büyük olasılıkla.** TileSet'te `tile_offset_axis` yazılı değil (Godot varsayılanı yatay offset = pointy-top). Görsel olarak da `icon_grass.png`'de üstte/altta köşe, yanlarda dikey kenar görülüyor. Kesin doğrulama için editörde açmak gerekir.
- **TileSet:** `tile_size = Vector2i(131, 110)`, `tile_shape = 3` (hexagon). `tile_layout` yazılı değil (varsayılan: stacked).
- **Atlas kaynakları (her biri tek görsel, region = görsel boyutu):** dirt 151x133, grass 172x135, stoneCave 172x167, tavern 167x194, tree 167x180, farmWheat 151x151. Zemin görselleri tile_size'tan (131x110) büyük; fazlası kalınlık/kenar olarak taşıyor.
- **Eğik oran / izometrik açı: bilinmiyor** (ölçülmedi). Görsel "üstten ~3/4 bakış, kalın zemin bloğu" gibi; sayısal açıyı tahmin etmiyorum.
- **Kamera:** `Camera2D` (ortografik doğası gereği), konum (965, 542), `zoom = 1.5`; `CameraControl.gd` WASD ile gezinme (600 px/s), tekerlekle zoom 0.5–3.0. Dönüş/eğim yok. WorldMap node'u (-53, 134) ofsetli.
- **Hizalama:** Sprite pivotları elle ayarlı (binalarda Sprite2D `position ≈ (82..83, 90..96)`, sahneye göre ofsetler tutarsız; Blacksmith `scale 0.7`, kaynaklar 1.09–1.15 ölçekli). Tutarlı bir "hex merkezi pivotu" kuralı yok.
- Izgara mantığı `main.gd` içinde `tile_map.local_to_map/map_to_local` ile; `GridSystem.gd` boş (yalnızca yorum).

## 3. Mevcut görseller (kullanım yerine göre)
Hepsi gerçek (AI/çizim) görsel; renkli kutu/placeholder yok.

| Rol | Dosya | Boyut | Kullanıldığı yer | Not |
|---|---|---|---|---|
| Zemin: toprak | `Assets/Art/HexTiles/icon_dirt.png` | 151x133 | world_map atlas 0 | gerçek görsel |
| Zemin: çim | `Assets/Art/HexTiles/icon_grass.png` | 172x135 | world_map atlas 1 | gerçek görsel |
| Kaynak: taş madeni | `HexTiles/icon_stoneCave.png` | 172x167 | `StoneMine.tscn`; atlas 2 (kullanımı bilinmiyor) | |
| Bina: taverna | `HexTiles/icon_tavern.png` | 167x194 | `tavern.tscn`; atlas 3 | |
| Kaynak: ağaç | `HexTiles/icon_tree.png` | 167x180 | `tree.tscn`; atlas 4 | |
| Kaynak: buğday tarlası | `HexTiles/icon_farmWheat.png` | 151x151 | `WheatFarm.tscn`; atlas 5 | |
| Bina: demirci | `Assets/Art/UI/blacksmith.png` | 252x500 | `Blacksmith.tscn` (scale 0.7) | klasör UI altında, bina için |
| Bina: zar kulesi | `Assets/Art/Buildings/icon_diceTower.png` | 151x184 | `dice_tower.tscn` | ana sahnede örneği yok |
| İşçi | `Assets/Art/UI/lumberjack.png` | 677x369 | `worker.tscn` (scale 0.206x0.3, tüm meslekler aynı görsel) | meslek başına ayrı görsel yok |
| Taşınan kaynak | `UI/icon_wood.png` | 205x188 | `worker.tscn` CarriedItem | meslek başına değişiyor mu bilinmiyor |
| Kaynak ikonu (HUD) | `UI/icon_stone.png` 167x162, `UI/icon_wood.png`, `UI/icon_wheat.png` 172x191, `UI/icon_beer.png` 172x184, `Icons/icon_money_token.png` 170x186 | | `main.tscn` ResourcePanel | `icon_meat.png` 205x180 var, kullanılmıyor görünüyor |
| Token | `Icons/icon_wood_token.png` 208x208 (+ gold 195², stone 199x208) | | `number_token.tscn` | |
| Arayüz | `UI/buildMenu.png` 460x361, `UI/hammer.png` 365x361, `UI/bg.png` 2816x1536 | | build menü, toggle, arka plan | |

Referanssız/belirsiz dosyalar: `HexTiles/dirt_10.png` 120x140, `stone_09.png` 120x140, `tileDirt_full.png` 65x89 (hiçbir sahnede referans bulunmadı); `world_map.tscn` atlas 7 olarak `asset_1130_222919.png` (1152x648, 30x30 region; kullanımı bilinmiyor).
TileMap verisinde (base64, elle bakıldı, kesin değil) yalnız kaynak 0 (dirt) ve 1 (grass) görünüyor.

## 4. İhtiyaç listesi (koddan çıkarıldı; ayrı data dosyası yok — hepsi kod/sahnede gömülü)
- **Zemin tipleri:** dirt ve grass var. Taş/kaya veya su vb. zemin tanımı yok. Taş madeni ve tarla "kaynak" olarak sprite'lı, zemin değil.
- **Kaynaklar (`GameManager.resources`):** gold, wood, wheat, stone, beer → hepsinin HUD ikonu var. (`icon_meat` kodda yok.)
- **Kaynak noktaları (`resource_type`):** wood (Tree), stone (StoneMine), wheat (WheatFarm) → görselleri var. Tükenmiş/büyüme/çeşitli hâller (`max_amount`, "büyüyünce" yorumu) için görsel yok.
- **Binalar:** Tavern (base), Blacksmith (inşa menüsünde, 100 altın), DiceTower. Görselleri var. İnşa halleri (inşaat aşaması) görseli yok. Demirci dışında inşa menüsünde bina yok.
- **İşçi meslekleri (`assigned_job`):** none, wood, stone, wheat → tek görsel (`lumberjack.png`); meslek ayrımı görsel olarak yok. Menü butonu etiketleri Oduncu/Çiftçi/Madenci.
- **Eksik/olası:** çiftçi, madenci görselleri; zar kulesinin ana sahnede kullanımı bilinmiyor; kaynak ikon seti tutarsız boyutlarda (167–208 px).
- Veri odaklı (`.tres/.json`) tanım yok; yeni içerik listesini gerçek tasarım belgesi olmadan genişletmiyorum.

## 5. Araçlar
- **Blender:** çalışıyor. `Blender 5.2.2 LTS` (build 2026-09-15). Yol: `C:\Program Files\Blender Foundation\Blender 5.2\blender.exe` (PATH'te).
- **Godot (güncelleme):** Bulundu: `C:\Users\User\OneDrive\Desktop\DF\Godot_v4.5-stable_mono_win64\Godot_v4.5-stable_mono_win64\Godot_v4.5-stable_mono_win64_console.exe` → `--version` = `4.5.stable.mono.official.876b29033` (proje 4.5 ile uyumlu, Mono sürümü). PATH'te değil; tam yolla çağrılacak.
- **Godot (ilk arama, eski not):** `godot --version` çalışmıyor (komut bulunamadı). Proje içinde veya `Program Files`, `LocalAppData`, Desktop, Downloads, scoop, `C:\Godot`, `C:\Tools` altında (derinlik 4) Godot*.exe bulunamadı → **yol bilinmiyor**. Proje `config/features` = 4.5, `.godot/mono` klasörü var ve `[dotnet]` bölümü mevcut → .NET (Mono) sürüm kullanılmış olabilir (kesin değil). Aşama 2'deki headless import kontrolü için kullanıcıdan Godot yürütülebilir dosya yolu gerekir.
- **Python:** sistem PATH'inde yok (Bash çıktısı "Python bulunamadı"); Blender kendi Python'unu getirir, `blender -b -P` için yeterli.
- **Git:** klasör git deposu değil (geri dönüş için yedek yok; `assets/_old` taşımasından önce yedek düşünülmeli).

## 6. Eski asset denemelerinden kalan dosya/klasörler (yalnızca liste, yorum yok)
- `Assets/Art/HexTiles/asset_1130_*.png` — 36 adet, hepsi 1152x648 (222819 … 224138). Biri (`asset_1130_222919.png`) world_map TileSet'inde kaynak 7 olarak geçiyor. Örnek incelenen `222819`: beyaz zeminde küçük bir yeşil/kahverengi hex blok.
- `Assets/Art/HexTiles/dirt_10.png`, `stone_09.png` (120x140), `tileDirt_full.png` (65x89).
- `Scenes/UI/main.tscn.depren`, `main.tscn1421132483.tmp`, `main.tscn1430076631.tmp`, `main.tscn1449413632.tmp`, `main.tscn5497762333.tmp`, `main.tscn6948143461.tmp`.
- `README.txt` ("Hex Tavern Proje Klasörü Hazır!"), `icon.svg`.
- `art/`, `art-src/`, `onizleme/`, `assets/_old/`, `.blend`, `.glb`, `.py` dosyası: **yok**.
- Not: klasör adları `Assets` (büyük A) — görevdeki `assets/_old/` yolu bu yazımla eşleşmiyor; Windows'ta fark etmez ama `res://` yolları büyük/küçük harfe duyarlı.

## Aşama 1 için açık sorular
1. Godot yürütülebilir dosyası nerede?
2. Oyun 2D kalacak ve çıktı şeffaf PNG mi olacak (mevcut yapı buna uygun)? Hex ölçüsü olarak `tile_size 131x110` mı baz alınacak, yoksa mevcut sprite'lardaki gerçek yüz genişliği mi?
3. Mevcut sprite'lar kalın "blok" tipinde (üst yüz + yan duvar); yeni render aynı blok kalınlığı/eğimle mi üretilecek? Sayısal eğim açısı şu an bilinmiyor, referans görselden ölçülecek.
