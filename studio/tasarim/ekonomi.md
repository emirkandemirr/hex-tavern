# Ekonomi: ölçüm, uzun oyun yönü, şartname

Durum: (c) bölümü **kullanıcı tarafından onaylandı** (22 Aralık 2026), uygulanıyor. (d) uygulandı; bölge maliyeti yerine genisleme.md C2 eğrisi kullanıldı.

**Özet:** Oyundaki bütün anlamlı harcamalar 3. haftada biter, sonra her hafta 5-7 bin altın boşa birikir. Küçük sayı ayarları bunu çözmez (6. hafta kasası 24,3 binden 22,7 bine iner). Öneri **Şölen Defteri**: hafta sonunda bir şölen daveti seçilir, altını peşin ödenir, malı hafta içinde toplanır. Modelde hafta sonu kasası ortalama 3,2 binin altında kalır; hedefin bitişi yaklaşık 7 dakikadan 27-31 dakikaya uzar.

## a) Kaynak akışı ve haftalık hesap

| Kaynak | Nereden gelir | Nereye gider |
|---|---|---|
| Buğday | çiftçi (1 + demirci, + değirmen), jeton (+6) | 4 buğday = 1 bira; sipariş |
| Bira | taverna, 3 sn'de en çok 2 + seviye | satış (10 + 3×seviye altın); sipariş |
| Odun | oduncu, jeton | binalar 80, taverna sv.1-6 toplam 840; sipariş |
| Taş | madenci, jeton | binalar 80, taverna toplam 210; sipariş |
| Altın | bira satışı, sipariş, "Cömert misafir" avantajı | işçi 50, bina, jeton, taverna, bölge |

Biten altın harcamaları: binalar 620, taverna 2100, 10 jeton 1950, 9 yeni işçi 450. Toplam **5120**. Bölge açma pahalanarak sürer: ilk 14 bölge 5950, açılabilir 100 bölgenin tamamı 257 500.

**Yöntem:** Node modeli. Başlangıç haritası, yürüme yolu, tükenme ve 5 sn'de yenilenme, zar, sipariş, avantaj ve taverna kuralları koddan alındı. Usta: 12 işçi, saniyede bir karar, 14 bölge. Yavaş: 8 işçi, 8 saniyede bir karar, teslim fırsatlarının yarısını kaçırır, 6 bölge. Yavaş profil gerçek bir insan ölçümü değildir.

| Hafta (12 koşu ortalaması) | 1 | 2 | 3 | 4 | 5 | 6 |
|---|---|---|---|---|---|---|
| Usta gelir | 1567 | 5556 | 7256 | 6799 | 7228 | 6949 |
| (bira / sipariş) | 834 / 733 | 4071 / 1485 | 5595 / 1661 | 5092 / 1707 | 5605 / 1623 | 5231 / 1717 |
| Usta harcama | 1978 | 5368 | 3725 | 0 | 0 | 0 |
| Usta kasa | 89 | 277 | 3808 | 10 607 | 17 835 | **24 784** |
| Usta odun stoku | 139 | 228 | 745 | 1396 | 2024 | 2670 |
| Yavaş gelir | 877 | 3833 | 5237 | 5757 | 5216 | 5634 |
| Yavaş kasa | 141 | 320 | 4177 | 9933 | 15 149 | 20 784 |

**Model tutuyor mu?** 20. turda Godot'da ölçülen: 6. haftada ~22 bin altın, haftada 8-10 sipariş, 20-45 jeton isabeti. Model: 24,8 bin, 9 sipariş, ~35 isabet. Hedefler modelde ~440 sn'de, ölçümde 338 sn'de bitti; bot sırası farklı. Haftalık gelir modelde daha yüksek, çünkü eski ölçüm taverna sv.3'te durmuştu.

**Hesaptan çıkanlar**
1. Sorun gelirin fazlalığından çok, 3. haftadan sonra alınacak anlamlı bir şey kalmamasıdır.
2. **Yatırım geliri neredeyse artırmıyor.** 6. hafta geliri 6 işçiyle 6609, 12 işçiyle 6921, 40 işçiyle 6771. Sınırsız bölge açan usta 12. haftada 53 bölgeye varıyor, haftalık geliri ~7200'de kalıyor. Darboğaz tavernaya yakın buğday tarlalarıdır: işçiler en yakın dolu kaynağa yığılıyor. Godot botuyla doğrulanmalı.
3. Odunun 4. haftadan sonra siparişten başka kullanımı yok; haftada ~640 birikiyor.
4. Son hedef "3000 altına ulaş" para biriktirmeyi ödüllendiriyor, yani harcama kararının tersini öğretiyor.

## b) Üç uzun oyun yönü

| | 1. Şölen Defteri (**öneri**) | 2. Taverna Kanatları | 3. Mahzen: yıllanmış bira |
|---|---|---|---|
| Fikir | Hafta sonu 3 davetten biri seçilir; altın peşin, mal hafta içinde | 6 kanattan yalnız 3'ü kurulabilir (ör. Zar Odası, Han, Büyük Ocak) | Bira fıçıya konur, 2 hafta sonra iki kat fiyata satılır |
| İlginç karar | Birayı şimdi satmak mı, siparişe mi, şölene mi ayırmak? Büyük şölenin riskini almak mı? | Hangi üçü? Geri dönüşü yok | Bugünün parası mı, iki hafta sonrası mı? |
| Altın çeker mi | Sürekli: şölen başına 900-7550 | Kanat başına 2-6 bin, toplam ~12 bin (tahmin); yaklaşık iki haftalık gelir | **Hayır:** 60 biralık parti +1680 altın getirir |
| İş | Kod ve arayüz; yeni model gerekmez | Kod ve en az 6 yeni model | Kod, arayüz, 1 model |
| Risk | Kaçan şölen sakin havayı bozabilir; hafta sonu paneli uzar | Tek doğru üçlü oluşur, amaç yine biter | Para fazlasını büyütür |

**Neden 1:** Fazla altını her hafta geri alır, birikmiş odun ve taşa iş verir, zarı ve tavernayı merkeze koyar, haftalık ritme oturur. Kaçırmanın bedeli peşinat ve 1 itibardır; oyun kaybedilmez, yıldız geri alınmaz. Kanatlar sonraki sürümde yıldız ödülü olarak eklenebilir.

## c) Şartname: Şölen Defteri [KULLANICI ONAYI GEREKİR: yeni mekanik ve oyun süresi]

**Akış**
1. 2. haftanın sonundan itibaren her hafta sonunda, avantaj seçildikten sonra 3 davet çıkar: 1, 2 ve 3 yıldızlı birer tane. "Bu hafta şölen yok" da seçilebilir, bedeli yoktur.
2. Seçilince altın hemen ödenir. Altını yetmeyen davet pasif görünür.
3. Hafta içinde bira ve mal "Ver" düğmesiyle verilir: eldeki ile eksiğin küçüğü kadar. Geri alınmaz.
4. Zar toplamı davetin uğurlu sayısına eşitse kalan **mal** ihtiyacı 3 azalır (en az 0). Bira azalmaz.
5. Hafta bitince: ikisi de 0 ise başarı, yıldız ve yıldız kadar itibar. Değilse 1 itibar kaybı (en az 0); verilen altın ve mal geri gelmez.
6. 3, 6 ve 9 yıldızda sahip olunmayan 2 rastgele nişandan biri seçilir, kalıcıdır.
7. **15 yıldız:** "Tavernan efsane oldu" bitişi bir kez gösterilir, oyun sürer. Sonraki şölenler 15 yıldız bedelinde kalır.

**Sayılar** (`GameManager.gd`; `S` = min(yıldız, 15), `m` = davetin yıldızı)
```gdscript
const FEAST_FIRST_WEEK = 2      # bu haftanın sonunda ilk davet
const FEAST_TARGET = 15
const FEAST_GOLD = 900          # altın = roundi(900 * (1 + 0.12*S) * m / 50.0) * 50
const FEAST_GOLD_STEP = 0.12
const FEAST_BEER = 25           # bira  = roundi(25 * (1 + 0.08*S) * m)
const FEAST_GOODS = 50          # mal   = roundi(50 * (1 + 0.08*S) * m * (0.7 if taş else 1.0))
const FEAST_GOODS_STEP = 0.08   # bira ve mal için ortak
const FEAST_LUCKY = [4, 5, 6, 8, 9, 10]
const FEAST_LUCK_AMOUNT = 3
const MEDAL_STARS = [3, 6, 9]
```
| Yıldız (S) | 1 yıldızlı: altın / bira / mal | 2 yıldızlı | 3 yıldızlı |
|---|---|---|---|
| 0 | 900 / 25 / 50 | 1800 / 50 / 100 | 2700 / 75 / 150 |
| 5 | 1450 / 35 / 70 | 2900 / 70 / 140 | 4300 / 105 / 210 |
| 10 | 2000 / 45 / 90 | 3950 / 90 / 180 | 5950 / 135 / 270 |
| 15 | 2500 / 55 / 110 | 5050 / 110 / 220 | 7550 / 165 / 330 |

Tablodaki mal odun ve buğday içindir, taş bunun 0,7 katıdır. Mal türü ve uğurlu sayı her davette ayrı ve rastgeledir; mal odun, taş veya buğdaydır.

| Nişan (`id`) | Etki |
|---|---|
| Yedi Nişanı (`seven`) | Zar 7 gelince yerleştirilmiş her jeton kendi kaynağından +1 verir |
| Uğurlu El (`lucky`) | Uğurlu sayı 3 yerine 5 mal düşürür |
| Sadık Dostlar (`loyal`) | Yeni siparişlerin süresi ×1,25 |
| Cömert Sofra (`safety`) | Kaçan şölende altının yarısı geri gelir |

**Veri ve kayıt** (hepsi `data.get(ad, varsayılan)` ile okunur; `reset_game` hepsini sıfırlar)
| Alan | Biçim | Eski kayıtta |
|---|---|---|
| `feast` | `{stars, gold, beer_left, goods, goods_left, lucky, hold}` veya `{}` | `{}` |
| `feast_offers` | en çok 3 davet; dolu olması "seçim bekleniyor" demektir | `[]` |
| `feast_stars`, `feasts_done`, `feasts_failed` | int | 0 |
| `medals` | id listesi | `[]` |
| `medal_offer` | seçim bekleyen 2 nişan | `[]` |
| `feast_last` | son sonuç `{ok, stars}`, özet paneli için | `{}` |
| `legend_shown` | bool | false |

- Sonuçlandırma `tick_week` içinde, `week_ended` sinyalinden **önce** yapılır ve `feast = {}` olur. Kayıt özet açıkken yüklenirse `week_ended` yeniden tetiklenir; `feast` boş olduğu için ödül ikinci kez verilmez.
- `start_next_week` avantajı uygular, sonra davetler üretilir. Oyun, davet seçilene kadar duraklı kalır. Açılışta `feast_offers` doluysa davet ekranı yeniden gösterilir, davetler yeniden çekilmez.
- `beer_reserve()`, `feast.hold` açıksa `beer_left` değerini de ekler. `hold` şölen kabul edilince açık başlar.
- `GOALS` değişmez, eski `goal_index` bozulmaz. Yeni sinyal: `feast_changed`.

**Arayüz**
- Hafta sonu sırası: özet ve şölen sonucu, varsa nişan, avantaj, davetler. Her adım ayrı ekrandır.
- Davet kartı: yıldız, altın, bira, mal, uğurlu sayı (jeton çizimiyle), kabul düğmesi. Altında "Eldeki: ..." satırı.
- Hafta içi paneli sağ üstte, ses düğmesinin altında (yaklaşık x 1516, y 150, genişlik 380): bira ve mal için ilerleme çubuğu ile "Ver" düğmesi, "Birayı şölene ayır" anahtarı. Şölen yoksa panel gizlidir.
- Hedefler bitince hedef satırı "Şöhret: 6/15 yıldız" olur. Şu an ekranda sürekli duran tebrik paneli kapatılabilir olmalı.

**Kabul ölçütleri**
1. Alanları olmayan eski kayıt hatasız açılır; altın, hafta, hedef ve binalar aynı kalır.
2. Altını yetmeyen davet kabul edilemez; kabulde altın tam bir kez düşer.
3. "Ver" eldekinden veya eksikten fazlasını almaz; kaynak eksiye inmez.
4. Uğurlu sayı yalnız mal ihtiyacını düşürür, 0'ın altına inmez.
5. Başarı ve kayıp birer kez işlenir; özet açıkken kaydet-yükle yıldızı veya itibarı değiştirmez.
6. `hold` açıkken taverna şölen birasını satmaz, kapalıyken satar.
7. Her nişan en çok bir kez alınır; 15 yıldız bitişi bir kez görünür.
8. Maliyetler S = 0, 5, 10, 15 için tabloyla aynıdır.

**Bot ölçütü** (`tools/ci/sim.sh` hazır olunca; profil başına en az 5 tohum, 16 hafta; bot parası yeten en büyük daveti alır)
| Ölçüt | Model, (d) paketiyle, 40 koşu | Geçme sınırı |
|---|---|---|
| Usta 15 yıldız haftası | ort. 10,8 (39/40 bitirdi) | 9-13 |
| Yavaş 15 yıldız haftası | ort. 12,4 (36/40 bitirdi) | 10-16 |
| Usta ortalama kasa, 6. hafta | 2074 | en çok 5000 |
| Hafta sonu ortalama kasa, en yüksek | 3137 | en çok 6000 |
| Başarı / kayıp, usta | 11,3 / 0,8 | başarı en az %80 |
| Başarı / kayıp, yavaş | 10,2 / 2,2 | başarı en az %65 |

**Bilinen zayıflık:** Hep 1 yıldızlı şölen seçen usta 16 haftada bitiremez (13 yıldız) ve ~56 bin altın biriktirir (paketsiz koşu). Süre sınırı olmadığı için bu bir kayıp değil, yavaş yoldur; davet kartı büyük şöleni özendirmelidir. Modelde Yedi Nişanı 3. yıldızda alınmış sayıldı (en çok gelir getiren durum); bot birayı hep şölene ayırdı ve malı bekletmeden verdi; Sadık Dostlar ile Cömert Sofra hesaba katılmadı. Uğurlu El'in 5'lik değeri ayrıca denendi, usta sonucunu değiştirmedi, yavaşta bitireni 36'dan 39'a çıkardı.

## d) Onaysız küçük ayarlar (her biri en çok %20)

| Dosya | Sabit | Eski | Yeni | Gerekçe |
|---|---|---|---|---|
| `main.gd` `unlock_cost()` | bölge başına artış | 50 | 60 | Ucu açık tek harcama; ilk bölge 100'de kalır |
| `GameManager.gd` `tavern_upgrade_cost()` | altın | 100×n | 120×n | Bira fiyatını kalıcı artıran tek yatırım; toplam 2100 yerine 2520 |
| aynı | odun | 40×n | 48×n | Odun fazlası; toplam 840 yerine 1008 |
| aynı | taş | 10×n | 12×n | Taş fazlası; toplam 210 yerine 252 |
| `GameManager.gd` `token_cost()` | jeton başına artış | 30 | 36 | İlk jeton 60'ta kalır; toplam 1950 yerine 2220 |

Beşi birlikte, 40 koşu: 6. hafta kasası usta 24 346'dan 22 671'e, yavaş 21 843'ten 20 524'e; hedeflerin bitişi usta 440'tan 484 sn'ye, yavaş 417'den 447 sn'ye. **Sorunu çözmez**, şölene kadar biraz yer açar. Eski kayıtlarda yalnız sonraki alımlar etkilenir.

**Denendi, önerilmiyor**
- Kaynak yenilenmesi 5'ten 6 sn'ye: usta kasası 17 443'e iner, tek başına en etkili ayar. Ama boş zaman yaratır, karar eklemez; 2. hafta gelirini de %13 düşürür. Şölenden sonra gerekirse ele alınır.
- Bira 10'dan 9'a, sipariş çarpanı 1,5'ten 1,35'e, işçi 50'den 60'a: usta profilde 6. hafta kasasını %2'den az değiştirir, ilk haftayı %7-14 yavaşlatır.

**Bulunan küçük hatalar (kod rollerine)**
- `orders_ui.gd`: çubuğun üst sınırı `ORDER_TIME` (100); "Sabırlı müşteriler" haftasında süre 150 olduğundan çubuk ilk 50 sn dolu görünür. Sadık Dostlar da bundan etkilenir. Siparişe toplam süre yazılmalı, eski kayıtta varsayılan 100.
- `tree.gd` `harvest()`: kalandan fazlasını verir (10'luk kaynaktan 4'er alınca 12 çıkar). Düzeltmek geliri düşürür, denge ölçümüyle birlikte yapılmalı.
- `OYUN_TASARIM_NOTU.md` 14. tur sipariş ödülünü "%60 fazla" diyor; kod birim değerin 1,5 katını kullanıyor.

## 0.5.1 / 0.6 notları

**Düzeltme:** (a) bölümündeki "40 işçi geliri artırmıyor" bulgusu gerçek oyunda tutmadı: kullanıcı 75 işçi ve 34 bölgeyle haftada 15 038 altın kazandı. O bulguya dayanarak karar verilmesin.

### 1. Bira siparişi geç oyunda satıştan az ödüyor (koddan doğrulandı)

Satış: `int((10 + 3×seviye) × 1,3 [Kalabalık gece])`, `tavern.gd:143`. Sipariş: `int(adet × 18 × 1,5 × 1,25 [Sabırlı müşteriler])`, `GameManager.gd:316`; seviyeye bakmaz. İki avantaj aynı hafta olamaz. Birim başına altın (aşağı yuvarlama sipariş toplamındadır):

| Taverna | Satış | Satış, Kalabalık gece | Sipariş bugün | Sipariş bugün, Sabırlı | Sipariş öneri (22) | Öneri, Sabırlı |
|---|---|---|---|---|---|---|
| 0 | 10 | 13 | 27 | 33,75 | 33 | 41,25 |
| 1 | 13 | 16 | 27 | 33,75 | 33 | 41,25 |
| 2 | 16 | 20 | 27 | 33,75 | 33 | 41,25 |
| 3 | 19 | 24 | 27 | 33,75 | 33 | 41,25 |
| 4 | 22 | **28** | 27 | 33,75 | 33 | 41,25 |
| 5 | 25 | **32** | 27 | 33,75 | 33 | 41,25 |
| 6 | **28** | **36** | 27 | 33,75 | 33 | 41,25 |

Kalın: bugünkü 27 altından fazla ödeyen satış. Sipariş, avantajsız haftada yalnız sv.6'da, Kalabalık gecede sv.4'ten itibaren zarar ettirir. Teslim +1 itibar verir, ama yuva 20 itibarda tavana ulaştığı için geç oyunda bunun değeri azdır.

**Öneri:** `ORDER_UNIT["beer"]` **18 → 22** (+%22, onay gerekmez). Tek sayı değişir. sv.6'da sipariş satıştan %18 fazla öder. Açık siparişler eski ödülüyle kalır.
- Kalan istisna: sv.6 + Kalabalık gece (36'ya karşı 33). Bırakılmalı; o hafta satışın öne çıkması avantajın anlamı.
- Etki tahmini: haftada 9 siparişin 2/5'i bira ve adet 5-6 ise ~20 bira, yani ~+120 altın. Bugünkü bot gelirinin %2'si kadar. Botla ölçülmedi.
- Onu da kapatmak için birim en az 25 olmalı (+%39): **kullanıcıya sorulur**, önermiyorum.
- `taverna_ici.md` "Masanın türü" bölümündeki "27 altın" ve "geç oyunda satıştan iyi değildir" cümlesi buna göre değişmeli.

### 2. 0.6 ve 0.7 bedelleri gerçek oyuncunun yanında

Ölçü: kasada 6512 altın, 7831 odun, 3658 taş; son hafta 15 038 altın ve 369 bira.

| Bedel (taslak) | Gerçek oyuncuya göre | Sonuç |
|---|---|---|
| Salon hücreleri, toplam 2520 altın, 1008 odun, 252 taş | Haftalık gelirin %17'si; sv.6 kaydında zaten açık | Kalsın, erken oyun içindir |
| Masa 60 altın + 20 odun | Gelirin %0,4'ü | Anlamsız ama doğru: karar bedelde değil, yerde |
| Büyük ocak, sahne, zar masası, 2 yatak, 2 fıçı istifi: toplam 1650 altın, 420 odun, 120 taş | Gelirin %11'i, odunun %5'i, taşın %3'ü | **Anlamsız:** hepsi ilk girişte alınır |
| 6 yan hücre: 10 800 altın, 1200 odun, 600 taş | Gelirin %72'si; odunun %15'i, taşın %16'sı | Altını iyi, odun ve taşı **zayıf** (her hücrede aynı varsayıldı) |
| Süs 20-100 | %1'in altı | Kalsın; ama altını eritmez |
| Haftanın eli: zar × 5, ortalama ~40 mal | Odun stokunun %0,5'i | **Anlamsız ödül** |
| 14 ev: ~3920 odun, ~1570 taş | Stokun %50'si ve %43'ü; ilk 3 ev %6 ve %5 | Bu kayıtta **süreyi belirlemez**; altın hiç istemez |
| Mahalle | Bedeli yazılmamış | **Eksik** |
| Kuruluş şöleni 60 / 150 / 300 bira | Haftalık biranın %16 / %41 / %81'i | **En sağlam bedel**, birikmiyor |
| Marangozlar: odun indirimi | 7831 odunu olana bir şey vermez | Seçenek olarak ölü kalır |

**Oran önerisi.** 0.5 ölçülünce şu dört sayı usta botun oturmuş haftasından alınsın: **H** haftalık altın, **O** ve **T** haftada artan odun ve taş, **B** haftalık bira. Koda sabit sayı yazılsın; bedel oyuncunun o anki gelirine bağlanırsa büyümek cezalandırılır.

| Kalem | Öneri |
|---|---|
| Masa | ~%1 H |
| İşlevli eşya (ocak, sahne, zar masası, yatak, istif) | tanesi %5-10 H |
| Yan hücre | ilki %15 H, sonuncusu %50 H, toplam ~2 H; odun %25'ten %75 O'ya, taş aynı oranda T'ye çıksın |
| 2-3 gösterişli süs (avize gibi) | %20-30 H; işlevi yine yok, isteyene altın harcatır |
| Haftanın eli | gelen toplam kadar yüzde: 8 atan, seçtiği malın haftalık üretiminin %8'ini alır |
| Evler | odun 14 evde ~5 O, taş ~5 T; ayrıca her eve %3'ten %10 H'ye çıkan altın |
| Mahalle | sırayla %50, %75, %100 H; ayrıca 1 O ve 1 T |
| Kuruluş şöleni | %40, %90, %180 B (usta bot haftada ~165 satarken bugünkü 60/150/300 buna denk) |
| Marangozlar | indirim altını da kapsasın; oranı üçlü karşılaştırmasıyla botla seçilsin |

**Süreler**
- Şehrin 8-14 haftası, malzemesi hazır olan bu kayıtta bira, misafir işi ve "haftada 1 mahalle" sınırına kalır. Süreyi bunlar taşımalı.
- Bedeller **birikmiş stoka göre şişirilmesin**: 7831 odun 9 haftada, ucuz işçi döneminde birikti. Yeni oyuncu bunu ödeyemez. Eski kayıt odunu bir kez hızlı harcar, altın ve bira onu yine yavaşlatır.
- 75 işçi artan bedelle zor tekrarlanır; H büyük olasılıkla 15 binin altında çıkar. Ölçüm gelmeden kesin sayı yazılmasın.

0.6 ve 0.7 bedelleri henüz oyunda olmadığı için %25 kuralına girmez; ilgili taslağın kullanıcı onayıyla birlikte geçer.
