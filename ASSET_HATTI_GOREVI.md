# GÖREV: HexTavern — Asset Üretim Hattı

> Üç aşama var. Her aşamanın sonunda DUR, rapor ver, onay bekle.
> Oyun mantığına (kaynaklar, işçiler, üretim, kayıt) DOKUNMA.

---

## AŞAMA 0 — Durum analizi (kod değiştirme yok)

Projeyi oku ve `RAPOR_ASSET.md` dosyasına yaz:

1. **2D mi 3D mi?** Hex'ler TileMap/Sprite2D ile mi çiziliyor, yoksa
   MeshInstance3D ile mi? Kanıtıyla yaz (hangi sahne, hangi node).
2. **Hex geometrisi:** sivri üst mü düz üst mü, tile/hex boyutu (piksel ya da
   birim), izometrik oran, kamera tipi ve açısı.
3. **Mevcut görseller:** bina, zemin, kaynak, işçi, arayüz için şu an ne
   kullanılıyor (dosya yolu, boyut, renkli kutu/placeholder mı gerçek görsel mi).
   Tablo halinde.
4. **İhtiyaç listesi:** oyunda tanımlı ama görseli olmayan her şey
   (zemin tipleri, binalar, kaynak ikonları). Data dosyalarından çıkar.
5. **Araçlar:** `blender --version` çalışıyor mu, Blender'ın yolu ne;
   `godot --version` (ya da projedeki Godot yürütülebilir dosyası).
6. Eski asset denemelerinden kalan dosya/klasör varsa listele, ne olduklarını
   tahmin etme, sadece yaz.

Bitince DUR.

---

## AŞAMA 1 — Stil kilidi (onaydan sonra)

1. `art/palette` — tek palet dosyası. Hiçbir script ya da materyal kendi rengini
   yazmaz, hep buradan alır. Blender tarafında `pal_*` adlı materyaller,
   renkler sRGB düzeltmesiyle.
2. `art/CONVENTIONS.md` — sabitler:
   - hex boyutu ve yönü (Aşama 0'daki oyundakiyle birebir aynı),
   - kamera: ortografik, sabit izometrik açı (oyundaki görünüşe eşit),
   - ışık: tek yön, sabit, yumuşak gölge,
   - çıktı: 2D ise şeffaf PNG, sabit çözünürlük, pivot hex merkezinde;
     3D ise `.glb`, orijin hex merkezinde, zemin y=0.
3. Blender'da inceleme sahnesi: oyunun kamerası ve ışığıyla aynı. Bütün
   değerlendirmeler bu sahneden yapılır.

Bitince DUR.

---

## AŞAMA 2 — Test üretimi (onaydan sonra)

Sadece iki asset: **çim hex zemini** ve **taverna**.

- Her asset'in üretim scripti `art-src/` altında (ör. `art-src/hex_cim.py`,
  `art-src/bina_taverna.py`). Blender'ı arka planda çalıştırarak üretilir:
  `blender -b -P art-src/....py`
- Ortak parçalar tek yardımcı dosyada: hex taban, duvar, çatı, pencere, kapı.
  Bütün binalar bu parçalardan toplanır, böylece aynı aileden görünürler.
- Low-poly, düz renk bloklar. Oyun kamerasından görünmeyecek detay ekleme;
  silüet ve büyük renk alanları öncelikli.
- Çıktıyı oyuna bağla (mevcut placeholder'ın yerine), dosya adını ve pivotu
  koru, eskisini `assets/_old/` altına taşı.
- `onizleme/test_sheet.png`: iki asset'i 3x3 hex ızgarasında yan yana, oyun
  kamerasından render et.
- Godot'yu arka planda açıp import hatası olmadığını kontrol et.

Rapor: ne üretildi, dosya yolları, önizleme yolu, kendi eleştirin (neyi
beğenmedin, neyi düzelttin). Bitince DUR.

---

## YAPMA
Karakter/işçi animasyonu, arayüz ikonları, yeni oyun sistemi, toplu üretim
(onaydan önce ikiden fazla asset), palet dışı renk.
