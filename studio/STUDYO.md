# HexTavern Stüdyosu

Kullanıcı stüdyonun sahibi. Ekip lideri (ana Claude oturumu) işi dağıtır, birleştirir, CI'dan geçirir, commit eder ve yalnızca büyük kararlarda kullanıcıya gider.

## Ekip
| Rol | Görev tanımı | Yazdığı yer |
|---|---|---|
| `grafik-cevre` | Grafik sanatçısı 1: zemin, doğa ve karakter modelleri. Low-poly hex, kaynak ve figür üretimi için. | `art-src/kit/env.py`, `art-src/kit/chars.py`, `Assets/Models/{tile,prop,char}_*` |
| `grafik-bina` | Grafik sanatçısı 2: bina modelleri ve seviye görünümleri. Low-poly yapı üretimi için. | `art-src/kit/buildings.py`, `Assets/Models/building_*` |
| `kod-gorunum` | Kod yazıcı 1: 3D görünüm katmanı, animasyon, ışık, efekt ve arayüz kodu. | `Scripts/View3D/`, `Scripts/FX/`, `Scripts/UI/`, `Assets/Shaders/` |
| `kod-sistem` | Kod yazıcı 2: oyun sistemleri, testler, bot simülasyonu ve CI/CD. | `main.gd`, `Scripts/Managers/`, `Scripts/WorkerScr/`, `Scenes/`, `Resources/`, `tests/`, `tools/` |
| `tasarim-ekonomi` | Oyun tasarımcısı 1: ekonomi, denge ve ilerleme sistemleri. | `studio/tasarim/ekonomi.md` |
| `tasarim-deneyim` | Oyun tasarımcısı 2: oyuncu deneyimi, öğretici akış, metin ve geri bildirim. | `studio/tasarim/deneyim.md` |
| `seviye-harita` | Seviye tasarımcısı 1: başlangıç haritası, yerleşim ve okunabilirlik. | `studio/seviye/harita.md` |
| `seviye-genisleme` | Seviye tasarımcısı 2: bölge açma, keşif ve genişleme ritmi. | `studio/seviye/genisleme.md` |

Ekip lideri: `studio/ISLER.md`, `studio/KARARLAR.md`, git ve sürümler.

## Oyunun kimliği
Sakin yönetim + zar stratejisi. Sıcak, mum ışıklı low-poly diorama. Merkezde taverna, etrafında hex'ler; hafta = bir gün. Geçmiş kararlar: `OYUN_TASARIM_NOTU.md`. Görsel plan: `ASSET_PLANI.md`.

## Akış
1. Lider `ISLER.md`'den sprint seçer, işleri çakışmayan dosyalara böler.
2. Uzmanlar aynı anda çalışır. Tasarımcılar yazılı şartname üretir; kodu kod rolleri yazar.
3. Lider farkı okur, görüntülere bakar, `tools/ci/ci.sh --full` koşar, commit eder.
4. Sprint sonunda `tools/cd/release.sh` sürüm çıkarır.
5. Boşa çıkan uzmana lider, kullanıcıya sormadan, onaylı yol haritasından çakışmayan sıradaki işi verir. Gerçek iş yoksa uydurmaz.

## Yalnız kullanıcının verdiği kararlar
- Yeni oyun mekaniği, bir mekaniğin kaldırılması, oyunun türünün veya kimliğinin değişmesi
- Dengede büyük değişim (bir sayının %25'ten fazla oynaması veya oyun süresini belirgin değiştiren)
- Eski kayıtları bozan her şey
- Yeni palet rengi, yeni stil, dışarıdan asset, internetten indirme, para
- Silme (taşıma serbest: `Assets/_eski/`), oyunu yayınlama, uzak depoya gönderme

Diğer her şeyde ekip kendi karar verir ve `KARARLAR.md`'ye yazar.

## Teknik kurallar
- Mantık 2D'dedir; `world_view.gd` onu izleyip 3D çizer. 2D konum ve kayıt biçimi korunur.
- Kayıt alanı eklerken eski kayıt da açılmalı (`data.get(ad, varsayılan)`).
- Her karede çalışan yola `print()` koyma.
- Oyunu yalnızca **ikinci ekranda** aç; hazır yol `bash tools/ci/shots.sh <klasör>`. Godot'yu elle açma, ad ile süreç kapatma.
- Godot'yu her zaman `tools/ci/env.sh` içindeki `gd` ile çalıştır: gerçek kayda dokunmaz. Kullanıcının kaydına asla dokunma.
- Git'e yalnız lider yazar. `hex-tavern-(4.5)` klasörüne dokunma.
- Geçici dosyaları proje dışında, sistem geçici klasöründe tut.
- Ölçmediğini "çalışıyor" diye yazma.

## Görsel kurallar
- `art-src/kit/kit.py`: `box, beam, frustum, blob, gable, hexslab`; dışa aktarma `export`. 16 renk x 3 ton, ayrıca `water` ve `grape` (24 Aralık), yalnız HT_Palette ve HT_Glow. Düz gölgeleme, doku yok.
- Bütçe (üçgen): tile 1500, building 3500, char 800, prop 500. Denetim: `node tools/ci/check_assets.mjs`
- Bina kökeni taban ortasında, ön yüz Blender'da -Y. Bina zemini olmadan ayrı dosya; yarıçapı yaklaşık 0.68'i, hex içini aşmaz.
- Taş zemin kat, sıva + ahşap üst kat, kiremit çatı, sıcak pencere. Binalar renkle değil **siluetle** ayrışır.
- Dönen parça ayrı düğüm (örnek `mill_sails`).
- Önizleme: `blender -b -P art-src/kit/preview.py -- <çıktı.png> <model...>`. Render'ı aç, kendin eleştir, en az bir kez düzelt. Onaylı 6 modelle yan yana koyup aynı elden çıkmış mı diye bak.
- Blender: `"/c/Program Files/Blender Foundation/Blender 5.2/blender.exe"`

**Sessiz çalışma (kullanıcı isteği):** Godot denemeleri hep sessiz koşar. `env.sh` içindeki `gd` bunu yapar; Godot doğrudan çağrılırsa `--audio-driver Dummy` ekle.
