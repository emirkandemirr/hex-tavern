# 0.6 sözleşmesi: taverna içini oyuna bağlamak

Yazan: kod-gorunum, 23 Aralık 2026. Kural `taverna_ici.md`, bedel `taverna_ici_bedel.md`, parça `ic_parcalar.md`. Onlarla çelişirse 0.6.0 için **bu belge geçerlidir**.
Yalnız belge: aşağıdaki API henüz yok, sayılar "ölçüldü" denmedikçe hedeftir. Kod, 0.5.1 bitince başlar.

## 1. Dilimler
| Sürüm | İçinde | İçinde değil |
|---|---|---|
| **0.6.0** | Gir/çık, 6 salon hücresi (eski "Taverna yükselt"in yerine), 3 masa türü eşyası (al, koy, taşı, döndür, depoya kaldır), sıcak ve kuytu kuralı, geri al, kayıt, eski kaydın çevrimi | Küçük ocak ve tezgâh yerinden oynamaz |
| **0.6.1** | Misafir odası, kiler, yatak, fıçı istifi, büyük ocak, taşınabilir ocak, süsler, nişan ve kupa | |
| **0.6.2** | Sahne, zar masası, şen masa, haftanın eli, yürüyen misafir, eşyaya bağlı sözler, görev misafiri içeride | |

Kullanıcı 0.6.0'ı oynamadan 0.6.1'e geçilmez. `taverna_ici.md` bölüm 8'e göre fark: odalar öne alındı (lider), büyük ocak ve süs 0.6.1'e kaydı. 0.6.0'da bu yüzden odun ve taş fazlası erimez.

## 2. Kurallar (0.6.0)
**Hücre.** Salon 8 + N hücre, N = `tavern_level`. Bedel `tavern_upgrade_cost()` ile aynı, hangi hücre açılırsa açılsın sıraya bağlı. Tezgâh (0,0), ocak (2,0) ve giriş hücresine eşya konmaz. Giriş (1,2)'dir; (1,3) açılınca oraya kayar. Boş yer: sv.0'da 5, sv.6'da 11 hücre.
**Masa.** 30 altın + 60 odun; para eşya **yere konunca** kesilir. Depodan koymak ve taşımak bedava. Dolu yere bırakılırsa yer değişir.
**Tür.** Ocağa 1 hücre = **sıcak**, değilse **kuytu**. Yeni sipariş açık siparişi olmayan bir masadan rastgele gelir; böyle masa yoksa bugünkü kural.

| Sipariş | Ürün | Süre | Birim ödül (avantaj çarpanından önce) |
|---|---|---|---|
| Sıcak | bira | 100 sn | **`max(27, 2 × (10 + 3 × tavern_level))`** |
| Kuytu | odun, taş, buğday (eşit) | 150 sn | bugünkünün %75'i: `ORDER_UNIT × 1,5 × 0,75` (`QUIET_PAY`; odun ve buğday 7,875, taş 10,125; karar, lider, 23 Aralık) |
| Masasız | bugünkü karışım | 100 sn | bugünkü (bira 27) |

- Sıcak masa ödülü kesin kuraldır (kullanıcı onayı, `KARARLAR.md` 23 Aralık). sv.0 ve sv.1'de 27 kalır; sv.2'de 32, sv.6'da 56. "Kalabalık gece" satış fiyatına katılmaz, "Sabırlı müşteriler" ödülü ×1,25 yapar. Sipariş doğarken yazılır, sonra değişmez.
- Miktar, yuva, itibar, bekleme süreleri ve süre çarpanları (avantaj, nişan) bugünkü gibi.

**Kural ne zaman başlar (karar, lider, 23 Aralık).** Başlangıçtaki iki masa (biri sıcak, biri kuytu) kuralı hemen uygularsa hiç döşemeyen oyuncunun siparişleri de değişir (bira payı %40 yerine %50, kuytuda 150 sn) ve "döşemeyen bot aynı" ölçütü tutmaz. Bu yüzden masa kuralı, oyuncu ilk kez masa koyup, taşıyıp veya kaldırıp "Bitti" deyince başlar (`arranged`). Hücre açmak saymaz. Masa türü yazısı da ilk kez eşya ele alınınca görünür.

**Geri al ve akan zaman.** Zaman yalnız eşya eldeyken durduğu için, "Bitti"ye kadar tam iade açık kapı bırakır: hücreyi aç, hafta boyu daha pahalı bira sat, geri al. Çözüm **taslak**tır:
- "Döşe" açılınca taslak başlar. Hücre ve masanın parası hemen kesilir, ama seviye artışı ve masa türleri "Bitti" denince işler. Dışarı çıkmak da "Bitti" sayılır.
- Geri al (Ctrl+Z) taslağın adımlarını sondan başa tam döndürür: para, depo, hücre, yer, dönüş. İade haftanın altın gelirine yazılmaz.
- Hücre açılınca "Bitti deyince taverna büyür" yazar; "Bitti"de çan çalar ve yeni seviye görünür.

## 3. Kayıt
`economy_save_v1.json` içine tek alan; dosya adı ve `tavern_level` değişmez.
```
"interior": {"v": 1, "cells": [[3,0]], "arranged": false, "next": 3, "store": {"masa_uzun": 1},
  "items": [{"no": 1, "id": "masa_altigen", "q": 1, "r": 1, "slot": "big", "rot": 0}]}
```
- `cells` yalnız açılan salon hücreleri, açılış sırasıyla. `no` eşyanın kalıcı numarası, `next` sıradaki numara. `slot` 0.6.0'da hep `big`; `rug`, `s0`-`s5`, `w0`, `w1` 0.6.1'e ayrıldı. `rot` 0-5. JSON sayıları float gelir, hepsi `int()` ile okunur.
- Siparişe `"table": no` eklenir, yoksa -1. `load_game()` siparişleri alan alan kurduğu için oraya da yazılmalı; yoksa her açılışta kaybolur. Masa taşınırsa sipariş onunla gider, depoya kalkarsa -1 olur; süre ve ödül değişmez.

**Eski kayıt (`interior` yok), sv. N:** ilk N hücre şu sırayla açık: (3,0), (2,1), (3,2), (1,3), (0,3), (2,3). Eşya herkeste aynı ve hediye: altıgen masa (1,1) sıcak, altıgen masa (0,2) kuytu, saksı (2,2) (sabit süs, `items`'a yazılmaz). `arranged = false`. Altın, seviye, sipariş ve hafta aynen kalır. Yeni oyun N = 0 ile aynı yoldan kurulur; `reset_game()` de bunu çağırır.

**Onarım (her yüklemede):** hücre sayısı ile seviye tutmazsa **seviye doğrudur**: eksik hücre sırayla açılır, fazlası sondan kapanır. Kapalı, yasak veya dolu yerdeki eşya depoya gider. Tanınmayan eşya silinmez, depoda adıyla durur ve rafta görünmez.
**Taslak açıkken kayıt** (10 sn'lik otomatik kayıt, pencereyi kapatma): bitmiş gibi yazılır, `tavern_level` = hücre sayısı. Böylece ödenen para kaybolmaz; yalnız geri alma hakkı düşer. Eldeki eşya eski yerinde yazılır.

## 4. Kim neyi yazar
| Dosya | Sahibi | İş |
|---|---|---|
| `Scripts/Managers/interior.gd` (yeni) | kod-sistem | Hücre, eşya, depo, bedel, tür, taslak, geri al, kayıt, onarım. Düğüm bilmez, tek başına sınanır |
| `GameManager.gd` | kod-sistem | `var interior`, `beer_base_price()` (`tavern.gd` de bunu kullanır), `new_order()`, kayıt |
| `main.gd` | kod-sistem | Taverna tıkı, `inside`, `hold_time()`, `hide_outside()`, karttan giriş |
| `tests/test_ic_kural.gd`, `tools/ci/sim.gd` | kod-sistem | Kural testleri, döşeyen bot |
| `Scripts/View3D/interior_view.gd`, `interior_shell.gd` | kod-gorunum | `Deneme/ic_sahne.gd` ve `ic_kabuk.gd`'den; eşyayı veriden kurar, kural hesaplamaz |
| `Scripts/UI/interior_ui.gd`, `Assets/Shaders/curtain.gdshader` | kod-gorunum | Geçiş, el, raf, düğmeler, masa fişi |
| `world_view.gd`, `placement_ui.gd`, `speech_ui.gd`, `quest_ui.gd` | kod-gorunum | `over_tavern()`, ön çizim, içerideyken susma |
| `tests/test_ic_gorunum.gd` | kod-sistem dosyayı açar, kod-gorunum yazar | Görünüm testleri |

Hücre listeleri ve giriş kuralı (`START`, `GROW`, `entrance()`) tek yerde, `interior.gd`'de durur; kabuk oradan okur. `Scripts/Deneme` yerinde kalır, silmek kullanıcı kararıdır.

### API
`GameManager.interior` (kod-sistem yazar, arayüz çağırır). `why_*` boş metin dönerse olur, doluysa oyuncuya gösterilecek nedendir.
| Çağrı | Not |
|---|---|
| `cells`, `items`, `store`, `arranged`, `drafting` | Yalnız okunur |
| `begin()`, `commit()`, `undo() -> bool`, `can_undo()` | Taslak. `commit` seviyeyi yazar |
| `next_cost()`, `item_cost(id) -> Dictionary` | Taslakta açılan hücreleri sayar |
| `why_open(c)`, `open_cell(c) -> bool`, `open_next() -> bool` | |
| `why_place(id, c, no := -1)`, `place(id, c, rot) -> bool` | Önce depodan, yoksa parayla |
| `move(no, c, rot) -> bool`, `put_away(no)` | `move` yer değiştirmeyi içerir |
| `table_kind(c) -> String` | `"hot"` veya `"quiet"`; koymadan önce de sorulur |
| `to_save()`, `from_save(d, level)` | |

- **Sinyaller** (`GameManager`): `interior_changed` (veri değişti, görünüm farkı kendisi bulur), `tavern_grew(level)` (yalnız `commit`'te; kart, dış model, çan). Sipariş için bugünkü `orders_changed` ve `order_event` yeter.
- **Arka duvardaki dönüş kuralı** (`WALL_TURNS`) görünümde kalır: yalnız çizimi etkiler, `rot` izinli en yakın dönüşe çevrilip verilir.
- **`main`:** `inside: bool` (arayüz yazar, ötekiler okur), `hold_time(on)`, `hide_outside(on)`, `why_enter() -> String`.
- **`main.upgrade_tavern()` kalır:** içi `begin(); open_next(); commit()` olur. Bot ve `test_sistem.gd` bunu çağırıyor. Taverna kartı artık bunu değil `interior_ui.enter(true)`'yu çağırır.

## 5. İçerideyken dışarısı
| Parça | Davranış |
|---|---|
| 2D mantık (işçi, taverna turu, zar, hafta, sipariş) | Aynı hızda çalışır. Dışarısı gizlenir, durdurulmaz |
| Zaman | **Yalnız eşya elindeyken** `get_tree().paused = true`. Döşe rafı açıkken ve hücre onayında akar. Eşya bırakılınca, kaldırılınca veya vazgeçilince sürer |
| Durdurmanın sahibi | `hold_time()` tek kapıdır, önceki durumu saklar. İçerinin arayüzü ve görünümü `PROCESS_MODE_ALWAYS`; oyun başka nedenle duruyorsa (özet, yeni oyun paneli) girdi almaz |
| Sipariş paneli, kaynak kirişi, hafta cetveli, görev ve şölen fişi | Görünür ve çalışır. Eşya eldeyken "Teslim" basılmaz, süre de akmaz |
| İşçi düğmeleri, yapı rafı, `hint_label` | Gizli |
| Hafta sonu | Özet, avantaj, nişan ve davet aynı ekranla açılır; kapanınca oyuncu içeride kalır, taslak bozulmaz. Eşya eldeyken hafta bitemez |
| Sis, kaynak, oduncu tıkı | `main._unhandled_input` ve `update_hint` içerideyken hemen döner |
| Harita kamerası | `CameraControl._process` WASD ve tekerleği doğrudan `Input`'tan okuyor; olayı yutmak yetmez, `main.inside` iken dönmeli. Harita bıraktığı yerde kalır |
| 2D katmanlar | `world_map`, kuşlar, bulut gölgesi ve renk katmanı 3D'nin **üstüne** çizilir; `hide_outside(true)` hepsini gizler |
| Misafir balonu, kapı işareti | İçeride çizilmez. Kapıda teklif varken "Dışarı çık" düğmesinde mühür durur; teklif hafta sonuna kadar beklediği için kayıp yok |
| Dış ışık ve ortam | `Environment` kameraya takılır, iki dünya çakışmaz (denemede doğrulandı). Akşam: `set_night(0-1)`, güneş çekilir, mum ve ocak güçlenir |
| İçerideki düzen (öneri, `Scripts/Deneme/ic_duzen.gd`) | Solda bütün fişler tek sütun: itibar, görev, siparişler, şölen (şölen sağdan buraya iner). Üstte kiriş ve hafta cetveli; avantaj satırları içeride ipucu olur. Altta "Dışarı çık" ve "Döşe". Hedef kartı gizli |
| Kamera payı | `ic.margin` = arayüzün kenarları; salon kalan boşluğa sığar. Odalar gelene dek `rooms = false`: oda arsası yok, kamera yer ayırmaz |

- **Giriş:** tavernaya tıkla (kendi hücresi; çatısı yalnız arkasındaki hücrede sis veya kaynak yoksa) veya karta bas (Döşe açık gelir). Tık, `main.gd`'de sis denetiminden sonra, kaynak aramasından **önce** yakalanır; bugün oduncuyu yürütüyor.
- **Girilmez:** elde yapı veya jeton varken ("Önce elindekini yerleştir."), oyun duruyorken, görev kartı açıkken, geçiş sürerken.
- **Çıkış:** "Dışarı çık", kapı hücresi veya Esc. Esc sırası: eldeki, sonra Döşe rafı, sonra çıkış.

## 6. Ön çizim ve ölçüm
**Gerçek haritayla ölçüldü** (23 Aralık, 75 işçi, bütün bölgeler açık, sv.6, 17 kişilik dolu salon, RTX 2060, 1920x1080; `Scripts/Deneme/gecis_olcum.gd`): geçiş 0,62-0,63 sn; en uzun kare ön çizimle 14,4 ms, ön çizimsiz ilk girişte 40,2 ms (haritanın kendisi geçişsiz de 11-13 ms yapıyor); içeride 243-245, dışarıda 205-207 kare/sn; dış harita kapatılmazsa içeride 199-207. Açılışa ek ~105-140 ms, ekran kartına ek 54 MB.
1. Açılışta ekran perdeyle kapalıyken `main` kurulur, içerisi kayıttan kurulur, iki dünya perde ardında 3'er kare çizilir, perde açılır. Bu sırada zaman durur; kayıttan gelen hafta sonu duraklaması bozulmaz. Pencere yoksa (test, bot) bu adım ve görünümün kurulması atlanır.
2. Satın alınabilen üç masa modeli de o karelerde çizilir; ilk alışta takılma olmaz.
3. **Ölçüm yapıldı**, sınırların hepsi geçti. Bağlama bitince aynı betikle bir kez daha koşulur; zayıf ekran kartı hâlâ denenmedi.

| Ölçü | Geçme sınırı |
|---|---|
| Geçiş, baştan sona | en çok 0,8 sn |
| Geçişte en kötü kare | en çok 16,7 ms |
| İçeride kare hızı, dışarısı çalışırken | en az 90 |
| Açılışa eklenen süre | en çok 1 sn |

Sınır aşılırsa sırayla: içerideyken `world_view` eşitlemesi seyrekleştirilir, içerinin gölge veren ışığı azaltılır, içerisi parça parça kurulur.

## 7. Testler ve kabul
**Kural testleri (kod-sistem)**
1. sv. 0-6 eski kayıtların her biri 8 + N hücreyle açılır; altın, bira fiyatı, turda bira, açık siparişler aynı. `tests/fixtures` içindeki dört kayıt da açılır.
2. Kaydet-yükle iki kez: `interior` ve siparişlerin `table` alanı birebir aynı. Bozuk alanlar onarım kuralına uyar.
3. Altı hücre her sırada 2520 altın, 1008 odun, 252 taş tutar.
4. Rastgele 200 taslak adımı, sonra hepsini geri al: para, depo, hücre, eşya birebir ilk hâl. Taslakta seviye ve sipariş kuralı değişmez; taslaktayken alınan kayıtta para veya hücre kaybı olmaz.
5. Sıcak birim: sv.0-6'da 27, 27, 32, 38, 44, 50, 56. Kalabalık gece değiştirmez, Sabırlı müşteriler ×1,25. Kuytu yalnız odun, taş, buğday ister ve 150 sn bekler. `arranged = false` iken `new_order()` aynı tohumda 0.5.x ile aynı siparişi verir.

**Görünüm testleri (kod-gorunum)**
6. Eşya eldeyken hafta, sipariş ve işçi durur; bırakınca sürer. Raf açıkken akar. Hafta sonu içeride: seçim sonrası oyuncu içeride, zaman akıyor.
7. İçeride WASD, tekerlek, sol ve sağ tık haritada hiçbir şeyi değiştirmez (kamera, sis, jeton, oduncu). Dışarıda taverna tıkı oduncuyu yürütmez.
8. Koymadan önce yazan tür, konunca `table_kind()` ile aynı. Sipariş fişi doğru masanın üstünde.
9. Ekran görüntüsü: sv.0, 3, 6; el dolu; hafta sonu içeride; küçük pencere. Mevcut bütün testler yeşil.

**Bot ölçümü (10 tohum, 16 hafta, üç profil)**
| Bot | Geçme sınırı |
|---|---|
| Döşemeyen (hücre açar, masaya dokunmaz) | Aynı tohumda 0.5.x ile **aynı sonuç** |
| Hepsi sıcak / hepsi kuytu | 24 haftalık koşuda 19-24. haftanın geliri döşemeyenden **en çok %11 fazla** |
| Hepsi sıcak, hepsi kuytu, karışık arasında | Haftalık gelir farkı en çok %15 |
| Üçü de | Hedefler ve 15 yıldız döşemeyenden erken bitmez |

Aşılırsa tek ayar kolu sıcak masanın 2 katsayısıdır (`KARARLAR.md`: gelir fazla artarsa kısılır). %11 kâğıt hesabıdır, henüz botla ölçülmedi.

## 8. Riskler ve iş sırası
- **Rastgelelik:** kişiler ve süs genel `randi()` kullanırsa aynı tohum aynı oyunu vermez. Görünüm kendi `RandomNumberGenerator`'ını kullanır.
- **Oturma:** `char_patron_b` sırtı başka masaya bakan tabureye oturmaz (sepeti oradakine değer).
- **Eski sürüme dönüş:** 0.5.x, `interior` alanını tanımaz ve ilk kayıtta siler; seviye kalır, masalar gider. İlk 0.6 açılışında eski dosyanın bir kopyası saklansın.
- **Gizlenen haritada fare:** kaynak "fare üstümde" diye takılı kalabilir. Girişte `fare_uzerimde_mi` kapatılır.
- **Etki az hissedilebilir:** 1-3 yuva var; `arranged` anında "Siparişler artık masalardan geliyor" yazısı şart.
- **Zayıf ekran kartı:** hiç denenmedi.

**Sıra:** 1) kod-sistem `interior.gd` + testler, aynı anda kod-gorunum gerçek harita ölçümü. 2) `main.gd` kapıları. 3) Gir/çık ve hücre açma. 4) Masa, tür, geri al. 5) Bot. 6) Görüntüler ve kullanıcıya paket.
