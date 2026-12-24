# 0.7 Köyden şehre (ONAYLANDI, 22 Aralık 2026)

Yazan: seviye-genisleme, 22 Aralık 2026. Sürüm numarası 0.8 oldu. **Köy aşaması 0.8.0'da yapıldı** (24 Aralık); geçerli sayılar ve sapmalar `KARARLAR.md` içinde. **Kasaba 0.8.1'de yapıldı.** **Şehir 0.8.2'de yapıldı;** surlar ordu sürümünde.
**Görüntüler:** `art/sehir/asama_1.png` ... `asama_4.png`, surlu hali `asama_4_surlu.png`. Kaba taslak: mahalleler, iki katlı evler, kapı, sur ve taş zemin yalnız kütledir; ev, pazar ve yol gerçek modeldir.

## Kısa özet

**Fikir:** Yol kenarındaki tavernanın etrafında önce bir köy, sonra kasaba, en sonunda surlarla çevrilebilecek bir şehir büyür. Taverna hep ortada ve hep en yüksek yapı olarak kalır.

| Aşama | Gözle ne değişir | Sen ne seçersin |
|---|---|---|
| **1. Han** (bugün) | Taverna, üç işlik, çevrede sis | Bugünkü kararlar |
| **2. Köy** | Taş yol, bacası tüten ilk evler | Yol nereden geçsin, evler nereye? |
| **3. Kasaba** | Meydan, pazar, iki katlı evler, akşam yanan sokak fenerleri | Hangi iki mahalle kurulsun? |
| **4. Şehir** | Sık çatılar, taş döşeli sokaklar, şehir kapısı | Üçüncü mahalle ve ana kapının yönü |

**Nasıl büyür:** Ev kurarsın, nüfus artar. Nüfus yetince ve misafirlerin istediği köy işi (yol, pazar gibi) bitince tavernada bir **kuruluş şöleni** verirsin; birayı sen karşılarsın. O akşam ışıklar tek tek yanar ve yeni aşama başlar.

**Asıl seçim mahalleler:** Beş mahalleden yalnız üçü kurulabilir (Fırıncılar, Fıçıcılar, Marangozlar, Zarcılar, Çalgıcılar). Her oyunda başka bir şehir çıkar.

**Rahat kalır:** Kimse aç kalmaz, nüfus azalmaz, vergi yoktur, şehir geriye gitmez.

**Savaşa hazırlık:** Sur hücre kaplamaz, hücrelerin arasındaki çizgiye kurulur; kışla için üç hücrelik bir çayır boş tutulur. 0.8 gelince hiçbir şeyi yıkman gerekmez.

**Süre:** kabaca 8-14 hafta ekler, yani 20-35 dakika. Bu bir **tahmin**, ölçülmedi.

### Senden istenen kararlar
1. **Büyüme böyle mi olsun?** Evleri ve mahalleleri sen yerleştir (önerim), her binayı tek tek yönet, ya da şehir kendiliğinden büyüsün.
2. **Mahalle seçimi kalıcı olsun mu?** Beşten üçü, geri dönüşsüz (önerim: evet; evler ise bedava taşınabilir).
3. **Şehrin kapısı şimdi mi konsun?** 0.7'de yalnız kapı görünür (`asama_4.png`), surlar 0.8'de gelir (`asama_4_surlu.png`). Önerim: evet.

---

## Üç yön

| | A. Yol ve mahalleler (**öneri**) | B. Tam şehir kurucu | C. Kendiliğinden büyüyen şehir |
|---|---|---|---|
| Fikir | Az sayıda ev, 3 kalıcı mahalle, 4 aşama | Her yapının ihtiyacı var: ekmek, su, vergi, mutluluk | İtibar arttıkça evler kendisi belirir |
| Oyuncu ne seçer | Yol, ev yeri, 5 mahalleden 3'ü, kapı yönü | Çok şey, sürekli | Neredeyse hiçbir şey |
| Tavernaya bağı | Güçlü: şölen, bira, misafir | Zayıf: taverna sıradan bir bina olur | Orta: itibar tavernadan gelir |
| İş (tahmin) | Orta-büyük: 7 yeni model grubu, mahalle ve aşama kuralı | Çok büyük: yeni kaynaklar, yeni ekranlar | Küçük-orta: yalnız modeller |
| Risk | En iyi üçlü hep aynı çıkabilir | Sakin oyunu işe çevirir, kimlik değişir | Büyüdükçe karar azalır |

**Neden A:**
- `benzer_oyunlar.md`'deki en önemli ders "büyüdükçe karar azalmamalı". C bunu bozar.
- B, tavernayı unutturur. Yön süzgeci "tavernadan beslenmeli, tavernaya dönmeli" diyor.
- A, onaylı misafir görevlerinin üstüne kurulur: 8 (Taş Yol) ve 9 (Yerleşen Aileler) köyü, 10 (Pazar Yeri) kasabayı açar. Aynı iş iki kez yapılmaz.
- C'nin iyi yanı A'ya girer: süsler (bahçe, çit, çamaşır ipi, fener) evlerin çevresinde kendiliğinden belirir.

## 1-2. Aşamalar: ne açar, ne görünür, ne seçilir

Aşama düşmez. Her geçişte iki koşul ve bir kuruluş şöleni vardır. Sayılar ilk denemedir.

| Geçiş | Nüfus | Köy işi | Kuruluş şöleni | Gelen yeni seçim |
|---|---|---|---|---|
| Han → Köy | 9 (3 ev) | 8 Taş Yol, 9 Yerleşen Aileler | 60 bira | Yolun hattı, evlerin yeri; bundan sonra ev istediğin zaman kurulur |
| Köy → Kasaba | 21 (7 ev) | 10 Pazar Yeri | 150 bira | 2 mahalle, haftada en çok 1 tane |
| Kasaba → Şehir | 42 (14 ev) | 2 mahalle kurulu | 300 bira | 3. mahalle; ana kapının yönü (yolun ulaştığı yönlerden biri) |

- Kuruluş şöleni hafta sonu şöleninden ayrıdır: ekran açmaz, yıldız vermez, süresi yoktur. Bira kasadan "Ver" ile azar azar ödenir. Kullanıcının son haftası 369 biraydı; 300 bira bir haftayı gerçekten zorlar.
- **Kapı yönü** 0.8'de ordunun çıkışını ve sefer yolunu belirler; bunu seçim anında söyleriz. Yeni oyunda batı ve güney açıktır. Doğu, (7,7)'ye değirmen kurulunca işliklerle kapanır; yol oraya ulaşmıyorsa seçenek çıkmaz.

**Görünür fark, üç kanaldan:** zemin (toprak → taş yol → döşeli meydan ve sokak), çatı sıklığı (3 → 7 → 14 ev; kasabada evler iki kata çıkar), akşam ışığı (pencere → fener → kapı ateşi). Hafta tabelasında "Hafta 12 · Kasaba" yazar. Geçişte kamera kısaca geri çekilir; tıklayınca geçilir.
**Sınama:** aynı açıdan dört görüntü yan yana konunca yazısız ayırt edilmeli. Edilmiyorsa aşama tamam sayılmaz. Kaba taslakta dördü ayrılıyor; en küçük adım Han → Köy, orada farkı yol ve baca dumanı taşıyor.

### Mahalleler (5'ten 3'ü, kalıcı)
Mahalle = bir boş hücreye ana yapı; en az 2 eve komşu olmalı. Her açılışta kalanlardan 2'si önerilir (nişanlar gibi), biri seçilir. Teklif kaydedilir, kapat-aç değiştirmez.

| Mahalle | Tavernaya ne verir (yön; sayı ekonomiden) | Kimin işine yarar |
|---|---|---|
| **Fırıncılar** | Yeni sipariş türü: ekmek (buğdaydan) | Çiftçisi çok olan |
| **Fıçıcılar** | Haftada bir, 30 bira ayır; sonraki hafta daha pahalı satılır | Birasını bekletebilen |
| **Marangozlar** | Ev ve yapı bedelinde odun indirimi | Hızlı büyümek isteyen |
| **Zarcılar** | Haftada bir kez bir jetonun sayısını değiştir | Jetonlara oynayan |
| **Çalgıcılar** | Şölen ve görev ekranında haftada bir bedava yeniden çekme | Şölen kovalayan |

Hiçbiri düz "+%10 altın" değildir; her biri başka bir oyun tarzına yarar. Botla ölçülecek: hiçbir üçlü, ortalama üçlüden %15'ten fazla gelir getirmemeli.

## 3. Nüfus, ev, iş: tek kural

> **1 ev = 3 kişi.** Nüfus, evlerin toplamıdır. Harcanmaz, azalmaz, yemek istemez.

Nüfusun yalnız üç etkisi vardır:
1. **Aşamayı açar** (9, 21, 42).
2. **İşçiyi ucuzlatır:** görev 9'daki gibi her ev, işçi bedeli hesabından 1 işçi düşer. **En çok 10 ev** sayılmalı: 30 işçide bedel 270'ten yaklaşık 140 altına iner. Sınırsız olursa onaylı üstel bedel boşa gider.
3. **Tavernaya döner:** Kasaba ve Şehir birer sipariş yuvası ekler (bugünkü en çok 3 → 5).

İşçi sayısı nüfusla **sınırlanmaz**. Kullanıcının kaydında 75 işçi var; "evin yok, işçin duruyor" demek eski kaydı cezalandırır. İş yerleri de adam istemez.

**Ev bedeli:** ilk 3 ev 150 odun + 60 taş, sonra her ev ×1,12. 7 ev toplam ~1250 odun ve ~500 taş; 14 ev ~3900 odun ve ~1570 taş. Birikmiş oduna sonunda iş çıkar. Ev yola veya başka bir eve komşu olmalıdır ki köy dağınık durmasın.

## 4. Harita, kamera, performans

Hesap `world_map.tscn`'den; 1920x1080 varsayıldı.

| Harita | Hücre | Tamamının sığdığı yakınlık |
|---|---|---|
| Bugün (13 x 12) | 156 | 1,06 |
| **Her yönde +1 (öneri, Şehir aşamasında)** | **210** | **0,91** |
| Her yönde +2 | 272 | 0,80 |
| +3 | 342 | 0,71 |

- **Öneri: +1 ve orada dur.** Başlangıç yakınlığı 1,5; 0,9'un altında işçi ve jeton okunması zorlaşır (tahmin, görüntüyle denenmeli). 0.8'in komşu köyleri bu haritaya sığdırılmaz, sefer ayrı sahnede geçer. Taslakta şehir bugünkü sınırın içine sığdı: +1 şehir için değil, surun dışında tarla ve yol kalsın diye gerekir.
- Büyüme dışa değil, **içe**: şehir tavernadan 4 hücre yarıçapa kurulur (61 hücre; 56'sı başlangıç adası, 5'i sis). Dışarısı tarla, orman, ocak kalır. Bölge açmanın anlamı böylece sürer.
- **Yer yeter ama bol değil:** yeni oyunda adada 44 boş hücre var, sisteki 5 ile 49. 14 ev + 3 mahalle + ~8 yol + 3 meydan + 3 kışla çayırı + 6 yeni işlik = 37. Geriye 12 kalır. Yer ilk kez gerçek bir karar olur. Taslak yerleşimi de aynı sayıyı verdi (12 boş hücre).
- **Kamera:** bugün gezinme sınırsız, boşluğa kaçılabiliyor. Harita kenarına sınır konmalı.
- **Performans:** son CI kayıtlarında sahne 80-114 bin üçgen, 154-271 çizim çağrısı, 134-431 fps; geçme sınırı 90. En düşük kayıt sınırın 1,5 katı, pay geniş değil. Tavan önerisi: **200 bin üçgen, 350 çizim, 75 işçiyle en az 90 fps.** Bunun için ev, yol, fener ve sur MultiMesh ile çizilmeli; hazır evler 1116-1283 üçgen, 14 ev ~17 bin eder.
- Asıl şüpheli evler değil, kalabalık: her işçi ~500 üçgen ve ayrı düğüm. Koda başlamadan 75 işçi + 34 bölge + 14 kutu evle ölçüm yapılmalı.

**Ölçüldü (24 Aralık 2026, Apple M3, 1920x1080, bütün bölgeler açık, 75 işçi; `Scripts/Deneme/sehir_olcum.gd`, iki koşu):**

| Sahne | Kare/sn | En yavaş %1 | Üçgen | Çizim |
|---|---|---|---|---|
| Bugün | 141-148 | 8,8-11,4 ms | 293 bin | ~1000 |
| Şehir (74 parça), ayrı düğüm | 131-141 | 9,4-10,5 ms | 380 bin | ~1150 |
| Şehir, MultiMesh | 132-140 | 9,8-10,8 ms | 382 bin | ~1145 |
| Şehir + 54 kutu sur | 130-140 | 8,9-9,9 ms | 435 bin | ~1150 |

- Şehir hızı %5-7 düşürüyor, 90 sınırı rahat geçiliyor. **MultiMesh burada ölçülebilir kazanç vermedi:** evler ayrı düğüm olarak yazılabilir, daha basit.
- Yukarıdaki "200 bin üçgen, 350 çizim" tavanı bu yoğunlukta bugün bile aşılıyor; geçme ölçütü üçgen değil, 75 işçiyle en az 90 kare/sn olsun.
- Ölçülmeyen: zayıf ekran kartı, Windows makinesi, duman ve ışık gibi şehir efektleri, sur geçitleri.

## 5. Sur ve kışla için baştan ayrılacak yer

**Sur hücre kaplamaz.** 4. ve 5. halka arasındaki **kenar çizgisine** kurulur: tam çember 54 kenar parçası. Kazancı: hiçbir hücre rezerve edilmez, eski kayıtta o hatta ne varsa yerinde kalır. Bina yarıçapı ~0,68, hücre iç yarıçapı 0,87; aradaki ~0,18 birime ince sur sığar. Tam kaplayan buğday hex'iyle görüntüde denenmeli.

**Şimdiden konacak kurallar (0.7):**
1. **Kışla çayırı:** surun içinde birbirine komşu 3 boş hücre (1 kışla + 2 talim alanı). Önerilen yer güneybatıda **(3,8) (4,8) (3,9)**; yeni oyunda boş ve batı yoluna komşu. Kasabadan sonra çit ve samanlıkla işaretlenir. Oraya bina koymak serbesttir; 0.8'de yer yoksa evler bedava taşınır.
2. **Kapı:** seçilen yönde bir sur kenarı ve ona varan yol. Surdan çıkan öbür yollar 0.8'de küçük geçit ister (taslakta batı). O yol hücrelerine yapı kurulmaz.
3. **Sefer yolu:** kapının dışında harita kenarına uzanan bir hat, sisli bile olsa kapatılmaz.
4. **Sur yüksekliği en çok 0,45**, yoksa güney duvarı arkasındaki evleri kapatır.

**0.8 için açık sorun:** işçiler düz çizgide yürür, surun içinden geçer. Ya yol kapıdan geçirilmeli ya da sur üstünde küçük geçitler olmalı. 0.7'yi durdurmaz, ama sur tasarımının ilk sorusudur.

## 6. Taverna merkezde nasıl kalır

- **En yüksek yapı odur.** Son görünümü 2,40 birim; zar kulesi 1,69, değirmen 1,57. Kural: yeni yapı en çok 1,7, ev en çok 1,25 (hazır evlerin en yükseği).
- **Kiremit kırmızısı onun işareti.** İlk denemede bütün çatılar kırmızıydı, taverna şehirde kayboldu. Kasabanın iki katlı evleri kayrak grisi ve ahşap çatılı olmalı (kit renkleri).
- **Kasabadan sonra taverna %12 büyür;** bu, hücresini aşmaz. Çevresindeki meydan açık renk taşla döşenir.
- **Meydan önünde açılır:** (5,7), (6,7) ve (6,8). Üçü de yeni oyunda boş ve birbirine komşu. Tavernanın hemen önündeki (5,7) ve (6,7)'ye yalnız kuyu ve fener gibi alçak şeyler konur. **Pazar bir sıra geride, (6,8)'dedir;** ön hücreye gelirse tentesi taverna tabelasını kapatır. Oyuncu pazarı başka yere kurabilir, ama bu iki hücreye kuramaz. Eski haritalarda (6,8) buğdaydır; orada meydan iki hücre kalır, pazar tavernanın iki yanına veya daha geriye konur.
- **Bütün yollar oradan başlar;** yol zinciri tavernaya bağlı değilse sayılmaz.
- **Her aşama tavernada, birayla kutlanır.** Belediye, kale veya kilise yapılmaz: şehrin kararları tavernada alınır.
- Mahallelerin beşi de siparişe, biraya, zara, şölene ya da kuruluşa çalışır.
- 0.6 gelince aşama içeride de görünür: daha çok masa, mahallelerden gelen müşteriler.

## 7. Süre (TAHMİN, ölçülmedi)

| Aşama | Hafta | Neye dayanıyor |
|---|---|---|
| Köy | 2-4 | Yol ve 3 ev; ayrı haftalarda gelen iki misafir işi |
| Kasaba | 4-6 | 4 ev daha, pazar, haftada en çok 1 mahalle |
| Şehir | 5-8 | 7 pahalı ev, 300 bira |
| **Toplam** | **11-18** | Bir kısmı şölenlerle aynı haftalara denk gelir |
| **Net ek** | **8-14 hafta ≈ 20-35 dk** | Hafta = 150 sn; hafta sonu ekranları hariç |

**Zayıf nokta:** kullanıcının kaydında 7.831 odun ve 3.658 taş duruyordu; 14 evin tamamına yeter. Böyle bir kayıtta süre malzemeden değil bira, misafir işi ve haftalık mahalle sınırından gelir, tahminin altına inebilir. 0.5'in yeni üretim hızı oturmadan ev bedeli kesinleşmemeli.

## Yapım sırası ve sınırlar (onaydan sonra)

1. **Ölçüm:** 75 işçi + kutu evlerle fps; 4 aşamanın kaba görüntüsü. Görüntü ayırt edilmiyorsa kod yazılmaz.
2. **Köy:** görev 8 ve 9 (misafir görevlerinin B dilimi), nüfus, aşama tabelası. Tek başına sürüm olabilir.
3. **Kasaba:** meydan, pazar, mahalleler. 4. **Şehir:** harita +1, kapı, sokak döşemesi.

- **Modeller:** ev (2 çeşit, 2 kat seviyesi), yol parçaları (düz, dönüş, kavşak), meydan ve tezgâh, 5 mahalle yapısı, fener, kapı, çit. Yalnız kit paleti.
- **Kayıt:** `village` (`[{id, x, y}]`, `gorevler.md` ile ortak), `stage`, `districts`, `district_offer`, `gate_side`, `founding_beer`; hepsi varsayılanlı. Eski kayıt "Han" olarak açılır, hiçbir şeyi silinmez. Harita eksi koordinata büyür; hücre, iz ve sis için test gerekir.
- **Kapsam dışı:** vergi, açlık, mutluluk, yangın, göç, yeni ham kaynak, savaş.

## Zayıf yanlar
- Hafta sonu zaten kalabalık. Aşama ve mahalle seçimi bu yüzden hafta içinde, oyuncu isteyince açılır.
- Fıçıcılar, ekonomide elenen "yıllanmış bira" fikrine benziyor (para fazlasını büyütüyordu); 30 bira sınırı bu yüzden var.
- Sipariş yuvası 5 olunca fiş paneli uzar, haritayı örtebilir; arayüzde denenmeli.
- Şehirden sonra yine "şimdi ne yapacağım" sorusu gelir. Bunun cevabı 0.8'dir; 0.7 tek başına oyunu sonsuz yapmaz.

**Model notu (23 Aralık):** şehir aşamasında taverna hücresinin zemini de `tile_plaza` olsun; çim kalınca taverna taşların ortasında yeşil ada gibi duruyor. Çit aynı kenara iki hücreden birden konmaz; fener yolun kenarına konur.
