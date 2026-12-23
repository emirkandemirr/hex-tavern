# 0.6 Tavernanın içi (ONAYLANDI, 22 Aralık 2026)

Yazan: tasarim-deneyim, 22 Aralık 2026. Kod yok, oyunda denenmedi. **0.6.0 bedelleri `taverna_ici_bedel.md` ve `v06_sozlesme.md` içindedir; çelişirse onlar geçerlidir. Buradaki bütün bedeller ve süreler ilk denemedir, hiçbiri ölçülmedi.**
Görüntüler: `art/interior/hal_1_baslangic.png`, `hal_2_orta.png`, `hal_3_ileri.png`.

## Kısa özet

**Fikir:** Tavernaya tıklarsın, çatı kalkar gibi içeri girersin. İçerisi de altıgenlerden oluşan bir harita. Boş hücreleri tek tek açar, masayı, ocağı, halıyı istediğin yere koyarsın.

**Yerleşim ne işe yarar?** Siparişleri masalarda oturanlar verir ve **masanın yeri, ne isteneceğini belirler:**

- **Ocağın yanındaki masa:** üşüyen gelir, bira ister.
- **Kuytu masa:** acelesi yok; odun, taş veya buğday ister ve uzun bekler.
- **Sahnenin veya zar masasının yanındaki masa:** neşeli ve sabırsız; az bekler, çok öder.

Kötü masa yoktur. Elinde odun birikmişse kuytuya, biran bolsa ocağın yanına masa çekersin. Taşımak bedava.

**Süs yalnız süstür.** Halı, saksı, flama puan vermez, eksikliği ceza getirmez. Karşılığı, misafirlerin onlar hakkında bir iki laf etmesidir.

**Taverna yükseltmesi içeri taşınır.** Bugünkü "Taverna yükselt" düğmesi kalkar. Salonda açtığın her hücre tavernayı bir seviye büyütür: bedel aynı, kazanç aynı, dışarıdaki görünüm yine değişir. Seviye 6 ise salonun tamamı açık başlar.

**Dışarısı durmaz:** işçiler çalışır, siparişler içeriden de teslim edilir. Zaman yalnız eşya yerleştirirken durur.

**Senden istenen kararlar**
1. Masanın yeri sipariş türünü belirlesin mi? (önerim: evet)
2. "Taverna yükselt" düğmesi kalksın, yerine içeride hücre açmak gelsin mi? (önerim: evet)
3. Eşya yerleştirirken zaman dursun mu? (önerim: evet; bu genel bir duraklatma düğmesi değildir, o karar ayrı duruyor)

---

## 1. Giriş, çıkış, dışarısı

- **Giriş:** tavernaya tıkla. Yapı menüsündeki Taverna kartı "Döşe ve büyüt" olur, içeriyi Döşe kipinde açar. Üstüne gelince ipucu: "İçeri gir".
- **Geçiş:** kamera kapıya yaklaşır, ekran kararır, içerisi açılır; toplam en çok 0,8 sn. Çıkış: sol alttaki "Dışarı çık" düğmesi, kapı veya Esc.
- **Kamera:** açılan bütün hücreler ekrana sığar; tekerlekle yakınlaşılır, kenarda durur.
- **Zaman akar.** Kaynak kirişi, sipariş fişleri, hafta cetveli, görev ve şölen fişi içeride de görünür ve çalışır. İşçi alma ve yapı rafı gizlenir.
- **Hafta içeride biterse** özet aynı şekilde açılır; kapanınca oyuncu içeride kalır.
- Elde yapı hayaleti veya jeton varken girilmez: "Önce elindekini yerleştir."
- **Bugünkü çakışma:** tavernaya tıklamak şu an boş zemin tıkı sayılıyor ve oduncuyu oraya yürütüyor (`main.gd:393-400`). Taverna tıkı ondan önce yakalanmalı.

## 2. Hücre açma ve döşeme

### Hücreler
| Bölüm | Hücre | Bedel | Ne verir |
|---|---|---|---|
| Başlangıç salonu | 8 | - | - |
| Salon | 6: sağda 3, önde 3 | Bugünkü yükseltme bedeli: n. hücre 120n altın, 48n odun, 12n taş | Her biri taverna +1 seviye |
| Misafir odası (sol) | 3 | Aşağıda | Yatak yeri |
| Kiler (sağ) | 3 | Aşağıda | Fıçı istifi yeri |

- Taslaktaki "hal 1"den "hal 2"ye tam 6 hücre eklenmesi, seviyenin 6 olmasıyla birebir örtüşüyor. Hangisini önce açacağını oyuncu seçer.
- Yan hücreler ancak yanındaki salon hücresi açıkken açılır. İlk bedel 800 altın, 200 odun, 100 taş; her yeni yan hücrede altın +400 (altısı 10 800 altın). Seviye 6'dan sonra altına gidecek yer olur.
- Giriş hücresi salonun önünde durur; ön orta hücre açılınca oraya kayar. Giriş ve tezgâh hücrelerine eşya konmaz.

### Döşeme adımları
1. "Döşe" düğmesi: zaman durur, altıgen çizgileri belirir, altta eşya rafı açılır (Masa, Ateş, Eğlence, Oda, Süs).
2. **Koy:** raftan eşya seç. Uygun yerler aydınlanır. Masada hayaletin üstünde türü yazar: "Sıcak: bira ister". Tıkla, konur.
3. **Taşı:** yerdeki eşyaya tıkla, eline al, yeni yere tıkla. Bedava. Dolu yere bırakılırsa ikisi yer değiştirir.
4. **Döndür:** R veya tekerlek, 60 derece. **Kaldır:** sağ tık; eşya **depoya** gider, kaybolmaz, yeniden koymak bedavadır.
5. **Hücre aç:** kapalı hücreye tıkla, bedel görünür, "Aç" ile onayla.
6. **Geri al:** Ctrl+Z ve düğme. "Döşe" açık kaldığı sürece bütün adımlar geri alınır, para tam döner; hücre açma da buna dahildir. "Bitti" denince kesinleşir. Zaman durduğu için geri almanın hilesi olmaz.

### Yer kuralı (sade)
- Hücre başına **1 büyük eşya + 1 halı + 2 küçük süs**. Masa tabureleriyle birlikte gelir. Duvarda yarım hücrede bir askı yeri vardır.
- Ocak ve yatak arka duvara bitişik hücreye konur.
- **Hiçbir yerleşim yolu kapatmaz.** Misafir masaya yürür; boş yol yoksa yerinde belirir. "Masaya ulaşılamıyor" hatası olmaz.

## 3. Eşyalar

### Masanın türü
Uzaklık hücre adımıyla sayılır. Oyuncu türü eşyayı koyarken görür; ocak taşınırsa tür de değişir.

| Tür | Ne zaman | Siparişi |
|---|---|---|
| **Sıcak** | Ocağa 1 hücre (büyük ocak: 2) | Bira; süre ve ödül bugünkü gibi |
| **Şen** | Sahneye veya zar masasına 1 hücre | Bugünkü karışım; süre 100 yerine 60 sn, ödül +%25 |
| **Kuytu** | İkisi de değil | Odun, taş veya buğday; süre 150 sn, ödül bugünkü gibi |
| Hem sıcak hem şen | İkisi birden | Her siparişte ikisinden biri rastgele |

- Yeni sipariş gelirken boş masalardan biri seçilir; siparişi o masa verir ve başında küçük fiş durur. Masa çoksa **çeşit** artar, sipariş **sayısı** artmaz.
- **Neden gerçek karar:** bira siparişi birim başına 27 altın öder (18 × 1,5). Biranın normal satışı sv.0'da 10, sv.6'da 28 altındır (`tavern.gd:143`). Yani sıcak masa başta çok kazandırır, geç oyunda satıştan altın olarak iyi değildir (itibar yine gelir); birikmiş odun ve taş ise kuytuda değer bulur. Doğru düzen oyun ilerledikçe değişir. **Güncel (23 Aralık, kullanıcı onayı):** sıcak masa birimi `max(27, 2 × satış fiyatı)`, geç oyunda da iyi öder.
- **Dışarıdaki bonusun kopyası değil:** orada komşu kaynak sayılır ve üretim artar, çoğu her zaman iyidir. Burada sayı ve toplam yoktur; yer, isteğin **türünü** seçer.
- **Ceza yok:** hiç masa yoksa siparişler bugünkü kuralla gelir.

### Liste
| Eşya | Bedel (deneme) | İşlevi | Adet |
|---|---|---|---|
| Altıgen masa, uzun masa, fıçı masa | 60 altın + 20 odun | Siparişin geldiği yer; üçü aynı işi görür, görünüşü farklı | sınırsız |
| Küçük ocak | başta var | Yanını sıcak yapar | 1 |
| Büyük ocak | 300 altın + 120 taş | Sıcaklık 2 hücreye ulaşır (küçüğün yerine geçer) | 1 |
| Sahne | 250 altın + 80 odun | Yanını şen yapar; akşam ozan çalar | 1 |
| Zar masası | 300 altın + 60 odun | Yanını şen yapar; **haftanın eli** (aşağıda) | 1 |
| Yatak | 200 altın + 60 odun | Bir görev misafirini bir hafta daha tutar | 2 |
| Fıçı istifi | 200 altın + 80 odun | 40 birayı satılmadan saklar; aç/kapa | 2 |
| Halı, saksı, flama, aplik, avize, raf, sandık, kazan, davul, çuval... | 20-100 altın veya odun | **Yok, süs** | sınırsız |
| Altın kupa, nişan flaması | bedava, kazanılır | Süs; efsane bitişi ve her nişan için bir tane | kazanılan kadar |

- **Haftanın eli:** haftada bir kez zar masasına tıkla, iki zar at. Beğenmezsen bir kez daha atarsın ama ikinciyi almak zorundasın. Toplam × 5 kadar odun, taş veya buğday, türünü sen seçersin. Kaybetmek yok. Dışarıdaki kule ve jetonlardan bağımsızdır.
- **Fıçı istifi** gelir artırmaz, para fazlasını büyütmez; şölen, kuruluş şöleni ve Yaralı Şövalye için bira biriktirmeyi kolaylaştırır. `sehir.md`'deki Fıçıcılar mahallesiyle birlikte okunmalı.

## 4. Taverna seviyesi, sipariş yuvası, bira tavanı

| Konu | Bugün | 0.6'da |
|---|---|---|
| Seviye (0-6) | Yapı rafında düğme | Açılan salon hücresi sayısı. `tavern_level` kalır; bedel, fiyat +3 ve turda +1 bira aynı |
| Dış görünüm | Seviyeye göre 3 model | Aynı |
| Sipariş yuvası | İtibar (en çok 3) | Aynı. Masa sayısı yuva **vermez**; şehir aşamaları verecek (`sehir.md`) |
| Bira tavanı | Haftada kabaca 50 tur × (2 + seviye) = sv.6'da 400 | Aynı. Hiçbir eşya artırmaz |

Kural: **içerisi türü ve görünüşü, dışarısı miktarı belirler.** Salon büyümesi dışında içeride üretim artıran şey yoktur. Tavan ileride kaldırılacaksa bu ayrı bir ekonomi kararıdır.

## 5. Eski kayıt

- `interior` alanı yoksa seviyeden kurulur: sv. N ise ilk N salon hücresi açık. Sıra: sağ üst, sağ orta, sağ alt, ön orta, ön sol, ön sağ.
- Başlangıç eşyası herkeste aynı: tezgâh, küçük ocak, 2 masa, 1 saksı. Biri ocağın yanında (sıcak), biri uzakta (kuytu); iki tür ilk bakışta görülür.
- Alınmış nişanlar ve efsane kupası depoda hazır bekler. Altın, seviye ve siparişler değişmez; kayıttan gelen açık siparişlere masa atanmaz.
- Kullanıcının sv.6 kaydı 14 hücreli boş bir salonla açılır: döşenecek yer çok, birikmiş odun da var.
- Biçim: `{"cells": [[q, r]], "items": [{"id", "q", "r", "slot", "rot"}], "store": {id: adet}, "hand_week": int, "hold": bool}`. Tanınmayan eşya atılmaz, depoda korunur.

## 6. Oyuncu niçin yeniden girer

1. **Sipariş düzenini değiştirmek:** "Bu hafta şölene bira lazım, sıcak masayı kuytuya çekeyim."
2. **Haftanın eli:** haftada bir, 10 saniyelik iş.
3. **Yeni gelen:** görev misafiri masada oturur; kazanılan nişan ve kupa asılmayı bekler.
4. **Yeni hücre ve eşya:** biriken altın ve odunun görünür karşılığı.
5. **Keyif:** kendi döşediği yerde insanların oturduğunu görmek.

Dışarıda tavernanın üstünde küçük işaret yalnız 2 ve 3 için çıkar. **İçeri girmek hiç zorunlu değildir;** girmeyen oyuncu bugünkü oyunu oynar. Dürüst not: 1 ve 5 tutmazsa 2 ve 3 tek başına yetmez; ilk dilim bunu sınamalı.

## 7. Misafirler ve sözler

- **Görev misafirleri** (Nazmi, Kadir, Rıza) içeride masaya oturur; kart aynı karttır. Dışarıda kapıdaki işaret kalır ve oradan da açılır, içeri girmek şart olmaz.
- **Yatak:** seçilmeyen bir misafiri "Bu gece kal" ile tutar; isteği gelecek hafta üç isteğin biri olarak yeniden gelir. Yaralı Şövalye (görev 12) çadır yerine yatakta da kalabilir; bu, B dilimi yapılırken karara bağlanır.
- **Sıradan misafirler:** masadaki tabure sayısı kadar oturur. Bira satıldıkça gelir, içer, kalkar. İşçiler gündüz dışarıda çalıştığı için içeride gösterilmez; aynı kişi iki yerde görünmemeli.
- **Model sorunu:** bugün 3 misafir modeli var ve üçü de adı olan kişiler. İçeride yan yana iki Nazmi oturmasın diye en az 3 sıradan müşteri gerekir.
- `misafir_metinleri.md` içeride de geçerli; dışarıyı anlatan sözler (demirci, değirmen, sis) pencereden bakan biri gibi kalır. Eşyaya bağlı yeni sözler (hepsi 60 karakter altında, eşya varsa çıkar):
  - Sıcak masa: "Ocağa yakın oturdum. Önüm yaz, arkam kış."
  - Kuytu masa: "Köşeye oturdum. Beni bulana selam söyleyin."
  - Sahne: "Ozan tek şarkı biliyor. Ama uzun biliyor."
  - Halı: "Halıya basmadım, etrafından geldim. Uzun sürdü."
  - Saksı: "Saksıyla bakıştık. O daha sabırlı çıktı."
  - Flama (Nazmi): "Flama güzel. Başkentte rüzgârı da var."
  - Yatak (Kadir): "Yataklar yumuşak. Bizimkiler sert. Onlarınkiler."
  - Zar masası (Rıza): "Bu masa kulenin küçüğü. Yeni yetişiyor."

## 8. Dilimler

| Dilim | İçinde | Neyi sınar |
|---|---|---|
| **0. Teknik deneme** | Sabit "hal 1", gir ve çık | Geçiş, kamera, ışık, fps. Oyuncuya verilmez |
| **1. İlk oynanabilir (0.6.0)** | Giriş/çıkış, salonun 14 hücresi, seviye buraya taşınır, Döşe kipi, geri al, eski kayıt. Eşya: 3 masa, küçük ve büyük ocak, halı, saksı, flama, aplik. Türler: **sıcak ve kuytu**. Misafirler yalnız oturur | Döşemek hoş mu, masanın yeri düşündürüyor mu? |
| **2. Eğlence (0.6.1)** | Sahne, zar masası, şen masa, haftanın eli, yürüyen misafirler, sözler, görev misafirleri içeride | Yeniden girme sebebi |
| **3. Odalar (0.6.2)** | Misafir odası, kiler, yatak, fıçı istifi, nişan ve kupa | Geç oyunda altın harcama |
| **Sonra** | 0.7: mahallelerden müşteri, ekmek siparişi kuytuya. 0.8: asker masadan toplanır | Şehir ve ordu bağı |

1. dilim kullanıcıya oynatılmadan 2'ye geçilmesin. 2. karara hayır denirse salon hücreleri ayrı bedelle açılır, seviyeye dokunulmaz; geri kalan aynıdır.

### Rollere notlar
- **grafik:** taslakta sağ duvar bütün sütun açılınca kayıyor, ama hücreler tek tek açılacak. Öneri: sağ kenar, ön kenar gibi duvarsız kalsın; sütun tamamlanınca duvar gelsin. Arka duvar modülleri zaten yarım hücrelik. En az 3 sıradan müşteri modeli gerekir. Parçalar oyuna aktarılmadı, yalnız Blender taslağıdır.
- **kod-gorunum:** içerisi ayrı bir `Node3D`; dışarısı gizlenir ama çalışır. Döşe rafı yapı rafıyla aynı parçalardan kurulmalı.
- **kod-sistem:** `new_order()` masayı girdi almalı; siparişe isteğe bağlı `table` alanı. Döşe kipi zamanı durdururken arayüz ve geri alma çalışmalı.
- **tasarim-ekonomi:** botla ölçülecek: bütün masalar sıcak, bütün masalar kuytu, karışık. Haftalık gelir farkı %15'i aşarsa ödüller ayarlanır. Eşya bedelleri ve haftanın eli de ölçülmeli.

### Kabul ölçütleri (1. dilim)
1. Eski kayıt sv. N ile N salon hücresi açık gelir; altın, bira fiyatı ve turda işlenen bira aynıdır.
2. İçerideyken dışarıda üretim ve sipariş süresi aynı hızda sürer; Döşe kipinde ikisi de durur.
3. Geri al her adımda parayı, depoyu, hücreyi ve seviyeyi tam eski hâline getirir.
4. Masa türü yerleştirmeden önce okunur ve gelen siparişlerle tutar.
5. Süslerin hiçbiri gelir, sipariş veya itibarı değiştirmez.
6. İçeri hiç girmeyen oyuncu bir şey kaybetmez; yükseltmek isterse Taverna kartı doğrudan Döşe kipini açar.

## Zayıf yanlar
- Sipariş oyunun küçük bir parçasıdır; yuva 1-3 iken masa türünün etkisi az hissedilebilir. Asıl risk budur.
- "Hepsi kuytu" geç oyunda en iyi düzen çıkabilir. Botla bakılacak; çıkarsa şen masa ödülü ayarlanır.
- Taverna yükseltmesi bugün tek tık; içeri taşınınca birkaç tık olur. Karttan doğrudan Döşe kipinde açılması bunu azaltır.
- Döşerken zamanın durması, onaylanmamış "duraklat" kararına benzer. Kullanıcıya 3. soruda açıkça soruluyor.
