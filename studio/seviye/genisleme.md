# Bölge açma: ölçüm, şartname, keşif fikirleri

Durum: öneri, uygulanmadı. (c) ve (e) onaysız yapılabilir, **(d) kullanıcı onayı ister**.
**Özet:** Bölge açma bugün gizli bir piyango: ne çıkacağı görünmüyor, sonuç tıklama sırasına göre değişiyor, üst üste boş çıkabiliyor. Öneri: tıklamadan önce hücrenin **izi** görünsün, iki boş arka arkaya gelmesin, ilk bölgeler biraz ucuzlasın. Onay için tek öneri: **Harabe**.

**Yöntem:** Node 22; harita `world_map.tscn`'den, `roll_resource` katsayıları ve eşikleri `main.gd`'den okunup aynı işlem 64 bit çalıştırıldı. Tablo satırı başına 10 000 oyun (100 hücrelik satırlarda 1500). Godot çalıştırılmadı.
"Rastgele" = sisten rastgele hücre. "Yakın" = tavernaya en yakın üç hücreden biri.

## (a) Bugünkü durum

**Harita:** 56 başlangıç hücresi, **100 açılabilir hücre**. İlk anda 29'u sisli. Adaya uzaklık halkaları: 29 / 35 / 20 / 12 / 4. Taverna merkezine ilk sis 330-655 px, en uzak hücre 946 px (başlangıç kaynakları 165-338 px).

**Maliyet:** `100 + 50 × açılan`. İlk 5 bölge 1000, ilk 10 3250, ilk 20 11 500, hepsi **257 500** altın; son hücre 5050.

**Dağılım:** bütün hücre × sıra birleşimlerinde ağaç %29,7, buğday %18,2, taş %17,8, boş %34,3. Hedeflenen 30/18/18/34 tutuyor; genel oranda hata yok.

| Bugün | Boş oranı | 2+ boş üst üste | 3+ | 4+ | Boşa giden altın | Hiç taş yok |
|---|---|---|---|---|---|---|
| Rastgele, ilk 5 | %31,9 | **%31,6** | %7,5 | %1,9 | 305 / 1000 | %36,9 |
| Rastgele, ilk 10 | %31,2 | %52,6 | %15,6 | %4,1 | 1015 / 3250 | %13,9 |
| Rastgele, ilk 20 | %33,4 | %83,6 | %38,0 | %13,3 | 3940 / 11 500 | %2,3 |
| Yakın, ilk 5 | **%40,7** | %34,8 | %10,6 | %4,2 | **473 / 1000** | %28,6 |
| Yakın, ilk 10 | %31,8 | %53,4 | %19,5 | %5,5 | 967 / 3250 | %6,6 |

Görülen en uzun boş serisi 10. Rastgele ilk 5 bölgede oyunların %18'inde en az üçü boş (yakın oyuncuda %28).

**Sıranın etkisi:** formülde `unlocked.size()` var; aynı hücre her açılışta başka sonuç verir (bir sonraki sırada %73 değişiyor).

| Hücre | 1. açılırsa | 2. | 3. | 4. | 5. | 6. |
|---|---|---|---|---|---|---|
| (6,10) | taş | boş | boş | ağaç | ağaç | buğday |
| (5,10) | ağaç | taş | buğday | buğday | boş | buğday |
| (6,1) | ağaç | boş | boş | buğday | buğday | ağaç |

Tavernaya en yakın 5 hücre 120 farklı sırayla açıldı: 0 / 1 / 2 / 3 boş çıkan sıra sayısı 28 / 48 / 36 / 8.
En iyisi (6,10) (5,10) (7,10) (5,1) (6,1): taş, taş, taş, buğday, buğday. En kötüsü (5,10) (6,10) (6,1) (7,10) (5,1): ağaç, boş, boş, buğday, boş.
Rastgelelik oyuna değil sıraya bağlı: **her yeni oyunda** ilk açılan (6,10) hep taştır.

## (b) Sorunlar
1. **Karar yok.** İpucu yalnız fiyatı söylüyor; 29 hücre birbirinin aynı.
2. **Boş hücre işe yaramıyor.** Başlangıçta 48 boş hücre var, kurulabilecek bina en çok 7. Tek faydası arkasındaki hücreye yol açmak.
3. **Kötü seri erken ve sert.** İlk 5 bölge bir hedef; her üç oyuncudan biri orada iki boşu üst üste görüyor.
4. **Sıra etkisi görünmez.** Oyuncu neyi yanlış yaptığını anlayamaz; bilen biri her oyunda aynı en iyi sırayı kullanır.
5. **Üretim getirisi az.** Yeni kaynaklar uzakta, işçi en yakın dolu kaynağa gider. `ekonomi.md` modelinde sınırsız açmak haftalık geliri ~7200'ün üstüne çıkarmıyor. Asıl değer jeton yeri: 10 jetona karşı başlangıçta 6 kaynak var.
6. Açılan bütün boş hücreler aynı çim; keşif hissi yok.

## (c) Onaysız şartname (`kod-sistem`, `main.gd`)

### C1. Kalıcı içerik + iz + kötü şans koruması
Her hücrenin **izi** (türü) ve **boşluğu** oyun tohumundan gelir, sıradan bağımsızdır. İz her zaman doğrudur; belirsiz olan yalnız boş çıkıp çıkmayacağıdır.
```gdscript
var map_seed: int = 0          # _ready başında: map_seed = int(save.get("map_seed", randi() & 0x7fffffff))
func cell_hash(c: Vector2i) -> int:
	var h: int = ((c.x * 73856093) ^ (c.y * 19349663) ^ (map_seed * 83492791)) & 0x7fffffff
	h = ((h ^ (h >> 13)) * 1274126177) & 0x7fffffff
	return h ^ (h >> 16)
func cell_trace(c: Vector2i) -> String:      # 30:18:18
	var t := cell_hash(c) % 66
	return "wood" if t < 30 else ("wheat" if t < 48 else "stone")
func luck_protected() -> bool:               # ilk bölge ve boştan sonraki bölge boş çıkmaz
	return unlocked.is_empty() or str(unlocked.back()[2]) == ""
func roll_resource(c: Vector2i) -> String:
	if (cell_hash(c) / 66) % 100 < 34 and not luck_protected(): return ""
	return cell_trace(c)
```
**İpucu** (`_process`; maliyetler örnektir): korumalıyken "Bölgeyi aç: 80 altın  •  Kesin: ağaç", değilken "Bölgeyi aç: 130 altın  •  İz: ağaç (boş çıkabilir)". Tür adları ağaç / buğday / taş. Yer ve yazı boyu `deneyim.md` C9'a uyar. Elde jeton veya hayalet varken sis tıklamasını engellemek de orada tanımlı.

**Kayıt:** `save_now` sözlüğüne `"map_seed": map_seed`. Eski kayıtta alan yoksa bir kez üretilir ve sonraki kayıtta yazılır. `unlocked` biçimi `[x, y, tür]` aynı; açılmış bölgeler kayıttaki türle gelir, değişmez. Koruma durumu `unlocked`'ın son öğesinden okunur, ek alan yok.

| Yeni (ölçüm) | Boş oranı | 2+ boş | Boşa giden altın (C2 ile) | Hiç taş yok |
|---|---|---|---|---|
| Rastgele, ilk 5 / 10 / 20 | %21,5 / 23,4 / 24,5 | **0 / 0 / 0** | 214 / 796 / 3121 | %30,0 / 9,4 / 0,9 |
| Yakın, ilk 5 | %21,7 | 0 | 216 / 900 | %29,6 |
| Yalnız taş izini seçen, ilk 5 | %21,4 | 0 | 214 / 900 | **0** |

- 100 bölgede ağaç / buğday / taş %34,2 / 20,5 / 20,2; tür başına artış yaklaşık %12-15.
- **Denge riski:** yalnız buğday izini seçen oyuncu ilk 10 bölgede %74 buğday alır (bugün ~%20). Gelire etkisi ölçülmedi. Denge botu "buğday izi" profiliyle koşmalı; haftalık gelir farkı %25'i geçerse bu parça kullanıcı onayına gider.

### C2. Maliyet eğrisi
`func unlock_cost() -> int: var n := unlocked.size(); return maxi(80 + 50 * n, 40 + 60 * n)`

| Sıra | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 10 | 20 | 40 | 100 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| Bugün | 100 | 150 | 200 | 250 | 300 | 350 | 400 | 550 | 1050 | 2050 | 5050 |
| Yeni | 80 | 130 | 180 | 230 | 280 | 340 | 400 | 580 | 1180 | 2380 | 5980 |

Toplam: ilk 5 900 (-%10), ilk 14 6120 (+%3), ilk 20 12 300 (+%7), hepsi 301 100 (+%17). Tek hücrede fark -%20 ile +%18 arasında.
Gerekçe: hedefteki 5 bölge hızlanır, fazla altın biriken geç oyunda sınırsız harcama büyür.
**Çakışma:** `ekonomi.md` (d) aynı fonksiyona `100 + 60n` öneriyor. **Yalnız biri uygulanmalı.** Uzun vadede artış ikisinde de 60; bu eğri ilk 14 bölgede 740 altın daha az çeker. Önerim bu eğri; ekonomi paketi onunla yeniden koşulmalı.

### C3. Kabul testleri (`tests/`)
1. `cell_hash` vektörleri (hücre, tohum → sonuç): (6,10),1 → 164618246; (5,10),1 → 858096776; (2,3),12345 → 1323029027; (12,11),2147483647 → 1434537588; (0,0),0 → 0.
2. Aynı tohumda 5 hücre iki farklı sırayla açılınca her hücrenin `cell_trace` değeri aynı; boş çıkmayan her hücrenin türü izine eşit.
3. 200 tohumda 20'şer bölge: ilk bölge hiç boş değil, iki boş hiç üst üste gelmiyor.
4. `map_seed` alanı olmayan, `unlocked` = `[[2,2,"wood"],[3,2,""]]` içeren kayıt hatasız açılır, türler aynı kalır, sonraki bölge boş çıkmaz. Kaydet-yükle sonrası tohum ve izler aynıdır.
5. `unlock_cost()` 0, 4, 5, 6 ve 99 açılmışken 80, 280, 340, 400, 5980; altın tam bu kadar düşer.
6. İpucundaki tür, tıklama anında açılan türle aynıdır ("Kesin" yazarken her zaman).

## (d) Özel hücreler [KULLANICI ONAYI GEREKİR: yeni mekanik]

| | 1. Harabe (**öneri**) | 2. Gezgin tüccar kampı | 3. Sıcak kaynak |
|---|---|---|---|
| Oyuncu kararı | Şimdi söküp malzeme mi, sonra onarıp kalıcı gelir mi? | Zayıf jetonumu iyileştirmeye değer mi, hangisini? | Hangi komşu hücreleri açayım? |
| Sayılar | Sök: +60 odun +60 taş. Onar: 600 altın + 120 odun + 40 taş; bira fiyatı kalıcı +1 | 2 haftada bir gelir, bir jeton sayısını 7'ye 1 yaklaştırır (5→6, 9→8): 100 altın + 30 odun, ziyarette 1 kez | Bitişik 6 hücredeki kaynaklar 5 yerine 3 sn'de yenilenir |
| Haritada | 2 adet, 2. halka | 1 adet, 2. halka | 1 adet, 1.-2. halka |
| Model (üçgen) | `building_ruin` (1500), `building_inn` (2500) | `prop_wagon` (500), `char_merchant` (800) | `tile_spring` (1500) |
| Büyüklük | Orta: panel, 2 model, 1 kayıt alanı | Büyük: takvim, jeton seçme, panel, 2 model | Küçük: 1 model, `tree.gd` yenilenme süresi |
| Zayıflık | İki kullanımlık; uzun oyunu tek başına taşımaz | Arayüz işi çok | Palette mavi yok: su krem buhar ve gri taşla anlatılmalı. Kaynaklar uzakta, etkisi küçük olabilir |

**Neden Harabe:** iki seçenek de farklı anda doğru. Erken oyunda taş ve odun darboğazdır, geç oyunda altın ve odun fazladır. Yeni sistem gerektirmez ve haritaya hedef koyar.
**Hesap (tahmin):** `ekonomi.md`'deki 6. hafta bira geliri 5231, sv.6 fiyatı 28: haftada ~187 bira, yani onarım başına ~187 altın/hafta. 600 altın yaklaşık 3,2 haftada döner. Uygulanmadan önce botla ölçülmeli.

**Harabe taslağı (onaylanırsa)**
- **Yer:** adaya komşu olmayan 2. halkadaki 35 hücre `cell_hash`'e göre sıralanır; ilki 1. harabe, ondan en az 655 px uzaktaki ilk hücre 2. harabe. Model denemesinde ilk harabe rastgele oyuncuya ortanca 6. açılıştan sonra (%10-90 aralığı 1-18), ikisi birden 21. açılıştan sonra görünür.
- **Keşif:** sise girince ipucu "Eski duvarlar görünüyor" der. Açma maliyeti normaldir. Açılınca panel: "Sök", "Onar", "Sonra karar ver". Hücreye tıklayınca panel yeniden açılır.
- **Etki:** satış fiyatına onarılan harabe sayısı eklenir, avantaj çarpanından önce. Sökülen hücre boş çim olur, bina kurulabilir; diğer durumlarda dolu sayılır.
- **Kayıt:** `ruins: [[x, y, durum]]`; durum 0 kapalı, 1 bulundu, 2 söküldü, 3 onarıldı. Eski kayıtta alan yoksa yalnız **açılmamış** 2. halka hücrelerinden seçilir. `unlocked` türü `"ruin"` olur; `spawn_resource` bu türü ayrıca işlemeli. Boş sayılmaz, korumayı tetiklemez.
- **Kabul:** kaydet-yükle durumu korur; sök ve onar birer kez çalışır; parası yetmeyen "Onar" pasiftir; eski kaydın açık bölgeleri değişmez.

## (e) Yeni bölgelerin görsel çeşitliliği (`grafik-cevre` + `kod-gorunum`)
Yalnız boş çıkan bölgelerde ve üstünde bina yokken görünür; bina kurulunca `tile_grass`'a döner. Oyuna etkisi ve kaydı yoktur. Çeşit hücre koordinatından seçilir: `absi(x * 5 + y * 11) % 7`.
Kurallar: bütçe 1500 üçgen, yükseklik en çok 0.30, orta alan açık (kurulabilir görünsün), kaynak siluetine benzemesin (altın başak, büyük kaya, tam ağaç yok).

| No | Model | Görünüm | Kit renkleri |
|---|---|---|---|
| 0 | `tile_grass` (var) | sade çim | grass, grass2, dirt |
| 1 | `tile_meadow` | kenarlarda krem ve sarı çiçek öbekleri | grass+, leaf2, cream, wheat |
| 2 | `tile_stumps` | 3-4 kütük, bir devrik gövde | grass2, wood, timber, dirt |
| 3 | `tile_heath` | alçak koyu çalılar, tek kiremit rengi çiçek öbeği | grass2-, leaf, leaf-, roof |
| 4 | `tile_path` | kenardan kenara patika, iki kilometre taşı | grass, dirt+, dirt, stone+ |
| 5 | `tile_pebbles` | seyrek yassı çakıl, kuru ot | grass-, stone, stone2+, wheat2- |
| 6 | `tile_mushroom` | kenarda mantar halkası, yosunlu taş | grass2, cream, roof+, leaf |

- **Bağlama:** `world_view.gd` `rebuild_ground()` her çeşit için ayrı MultiMesh kullanır; dosya yoksa `tile_grass`. En çok 6 ek çizim çağrısı ve gölge geçişi; performans ölçülmeli.
- **Kabul:** her model `check_assets.mjs`'den geçer; `shots.sh` görüntüsünde lider boş hücreyi kaynaktan ayırt eder; kaynak ve bina altındaki zemin değişmez.
- **Öncelik:** 1, 2 ve 4. Siluet farkı en çok bunlarda; ilk sürüm bu üçüyle çıkabilir.
