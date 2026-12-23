# 0.6 Taverna içi: bedeller

Yazan: tasarim-ekonomi, 23 Aralık 2026. Temel: `taverna_ici.md`, `ic_parcalar.md`, 0.5.0'ın 10 tohumluk bot ölçümü. Bedeller hesapla seçildi, **oyunda denenmedi**.

## Özet

**İlke:** Altın büyümeye, odun ve taş döşemeye gider. Oyuncunun altını hep az, odunu ve taşı hep fazla.

1. **Salon hücresi = bugünkü taverna yükseltmesi.** Bedel, bira fiyatı ve turda işlenen bira aynen kalır. Eski kayıtta sv. N, salonda N açık hücre demektir (8 + N). Zorunlu bir harcama eklenmediği için ilk 15 dakika yavaşlamaz.
2. **Eşyalar odun ve taş ağırlıklı.** Bir masa 30 altın + 60 odun. Salonu ve odaları iyice döşemek yaklaşık 2950 altın, 3300 odun, 1050 taş.
3. **Odalar asıl harcama yeri.** Altı oda hücresi 9450 altın ile toplam 9450 odun ve taş. Misafir odası odun, kiler taş ister. Usta bot için bu 2 haftalık altın, 9 haftalık artan maldır.
4. **Sonuç:** her şey alınınca 13 800 odun ve taş harcanır. Usta botun 16. haftada elinde 13 875 birikmiş oluyor.
5. **400 bira tavanı 0.6.0'da kalsın**, ama oyuncu tavana vurduğunu görsün. İstenirse 0.6.2'de tamamlanan kiler tavanı 450'ye çıkarır.

**Kullanıcıya sorulacaklar**
- **A. (ONAYLANDI, 23 Aralık) Sıcak masa çok az kazandırıyor.** Geç oyunda kuytu masa haftada ~1280 altın, sıcak masa −50 altın getirir; "kötü masa yok" sözü tutmaz. Öneri: sıcak masadaki bira siparişi, biranın o günkü satış fiyatının iki katını ödesin (en az 27). sv.6'da 27 yerine 56 altın, yani %25 sınırının üstünde.
- **B. Kiler tamamlanınca bira tavanı 400'den 450'ye çıksın mı?** Onaylı "içerisi üretim artırmaz" kuralını bozar. Önerim: şimdilik hayır, 0.6.2'de yeniden bakılsın.

**Ekip liderinin kararı:** 0.6.0'da odalar yoksa çok işçi alan oyuncu 3. haftada sv.6'ya varır, odunu yine birikir. Oda hücreleri 0.6.2 yerine 0.6.1'e alınmalı.

---

## 1. Ölçüm

| Oturmuş hafta (son 6 haftanın ortalaması) | Usta | Acemi | Yığan |
|---|---|---|---|
| Altın geliri | 4913 | 2627 | 10 044 |
| Artan odun / taş | 540 / 553 | 338 / 370 | 1591 / 991 |
| Bira, şölen dahil (400 tavanına oranı) | 219 (%55) | 119 (%30) | 384 (**%96**) |

| Hafta sonu, 10 tohum ortalaması | 1 | 2 | 3 | 6 | 9 | 16 |
|---|---|---|---|---|---|---|
| Usta: sv. | 0 | 0,8 | 1,6 | 4,8 | 6 | 6 |
| Usta: odun / taş | 231 / 255 | 463 / 556 | 702 / 900 | 1473 / 1979 | 2916 / 3317 | 6756 / 7119 |
| Acemi: sv. | 0,6 | 1,4 | 2,1 | 3,7 | 4,3 | 6 |
| Acemi: odun / taş | 103 / 74 | 345 / 394 | 546 / 709 | 1144 / 1679 | 2067 / 2788 | 4434 / 5379 |
| Yığan: sv. | 0,7 | 4,8 | 6 | 6 | 6 | 6 |
| Yığan: odun / taş | 163 / 145 | **92** / 548 | 459 / 1184 | 3722 / 3562 | 7941 / 6007 | 19 020 / 12 856 |

- Odun ilk iki haftada **kıttır** (yığan 2. haftayı 92 odunla bitiriyor), 4. haftadan sonra fazladır. Bu yüzden erken bedele odun eklenmemeli.
- 15 dakika = 6 hafta.

## 2. Salon hücreleri: eski eğriyle aynı

| Açılan salon hücresi = sv. | Toplam hücre | Bu hücrenin bedeli: altın / odun / taş | Bira fiyatı | Turda bira | Haftalık tavan | Dış görünüm |
|---|---|---|---|---|---|---|
| 0 | 8 | - | 10 | 2 | 100 | 1 |
| 1 | 9 | 120 / 48 / 12 | 13 | 3 | 150 | 1 |
| 2 | 10 | 240 / 96 / 24 | 16 | 4 | 200 | 2 |
| 3 | 11 | 360 / 144 / 36 | 19 | 5 | 250 | 2 |
| 4 | 12 | 480 / 192 / 48 | 22 | 6 | 300 | 3 |
| 5 | 13 | 600 / 240 / 60 | 25 | 7 | 350 | 3 |
| 6 | 14 | 720 / 288 / 72 | 28 | 8 | 400 | 3 |
| **Toplam** | | **2520 / 1008 / 252** | | | | |

- `tavern_upgrade_cost()` değişmez. Bedel sıraya bağlıdır; hangi hücre önce açılırsa açılsın aynıdır.
- **Eski kayıt:** ilk N hücre bu sırayla açık gelir: (3,0), (2,1), (3,2), (1,3), (0,3), (2,3). Kullanıcının sv.6 kaydı salonun 14 hücresiyle açılır, para istenmez, oda hücreleri kapalıdır.
- Taşı artırmak düşünüldü ve bırakıldı: yükseltmenin payı küçük, fazlayı eritmez.

## 3. Oda hücreleri

`k` = kaçıncı oda hücresi (iki oda birlikte sayılır, 1-6).

| k | Altın 350×(k+1) | Ana mal 250×(k+1) | Yan mal 100×(k+1) | Altın, usta haftasının |
|---|---|---|---|---|
| 1 | 700 | 500 | 200 | %14'ü |
| 2 | 1050 | 750 | 300 | %21'i |
| 3 | 1400 | 1000 | 400 | %28'i |
| 4 | 1750 | 1250 | 500 | %36'sı |
| 5 | 2100 | 1500 | 600 | %43'ü |
| 6 | 2450 | 1750 | 700 | %50'si |
| **Toplam** | **9450** | 6750 | 2700 | |

**Misafir odası:** ana mal odun, yan mal taş. **Kiler:** ana mal taş, yan mal odun. Önce hangisi açılırsa o ucuza gelir: önce misafir odası biterse toplam 4050 odun + 5400 taş, önce kiler biterse 5400 odun + 4050 taş.

| | Usta | Acemi | Yığan |
|---|---|---|---|
| Altı hücrenin altını, haftalık gelir | 1,9 | 3,6 | 0,9 |
| Altı hücrenin malı, haftalık artan mal (stok hariç) | 8,6 | 13,3 | 3,7 |

**Kurallar**
- **Geçit bedavadır** ve o odanın ilk hücresiyle gelir; bedelde sayılmaz, seviye vermez, üstüne eşya konmaz. Bedel ekranı "Kapısıyla birlikte" yazar. Geri alınca ikisi birlikte gider.
- İlk hücre geçide değmeli: misafir odasında (-1,0) veya (-2,1), kilerde (4,0) veya (4,1). Uçtakiler (-2,0) ve (5,0) sonra açılır.
- Odalar **sv.3'te** açılabilir olsun, öncesinde "Önce salonu büyüt (3 hücre)" yazsın. Yoksa misafir odası oyunun başından açılabilir (geçidi başlangıç salonuna değiyor) ve yeni oyuncu 700 altını oraya bağlayabilir. Kiler için ayrıca (3,0), (2,1) veya (3,2) açık olmalı.
- Altın şölenle yarışır: altı hücre, 10 yıldızda 5950 altın tutan üç yıldızlı şölenin 1,6 katı. Bu istenen karardır; odaları hemen alan oyuncu 15 yıldıza geç varır (tahmin 1-2 hafta).
- **Zayıf yanı:** iki yatak ve iki istif yerleşince üçüncü hücreler yalnız süs içindir. Kiler için çare bölüm 6'daki B.

## 4. Eşyalar

| Eşya | Eski deneme | Yeni: altın / odun / taş | Adet |
|---|---|---|---|
| Altıgen, uzun veya fıçı masa (oturakları dahil) | 60 / 20 / 0 | **30 / 60 / 0** | sınırsız; ilk 2'si hediye |
| Küçük ocak | başta var | başta var | 1 |
| Büyük ocak | 300 / 0 / 120 | **250 / 0 / 350** | 1 |
| Sahne | 250 / 80 / 0 | **250 / 350 / 0** | 1 |
| Zar masası | 300 / 60 / 0 | **300 / 250 / 100** | 1 |
| Yatak | 200 / 60 / 0 | **200 / 250 / 0** | 2 |
| Fıçı istifi | 200 / 80 / 0 | **200 / 250 / 100** | 2 |

| Süs (işlevi yok) | Altın / odun / taş |
|---|---|
| Zemin: halı, paspas | 20 / 40 / 0 |
| Ahşap köşe: fıçı, kasa, sandık, komodin, odun yığını, davul, bank | 10 / 30 / 0 |
| Taş ve demir köşe: saksı, kazan, şamdan, direk fener, çuval | 10 / 0 / 30 |
| Duvar: raf, kiler rafı, et askısı, aplik, flama | 20 / 40 / 0 |
| Üst: mum, kupa, tabak | 5 / 0 / 0 |
| Avize (gösterişli) | 600 / 300 / 100 |
| Nişan flamaları, altın kupa | bedava, kazanılır |

- Kaldırılan eşya depoya gider, geri satılmaz. "Bitti" denmeden geri alınırsa bedel tam döner.
- **Örnek tam döşeme:** 5 ek masa, işlevli eşyaların hepsi, 1 avize, 10 halı, 20 köşe süsü (yarısı ahşap, yarısı taş), 10 duvar süsü = 2950 altın, 3300 odun, 1050 taş.
- **İlk döşeme:** 2 masa + büyük ocak = 310 altın, 120 odun, 350 taş. Usta 2. haftada karşılar.
- **Haftanın eli:** toplam × 5 buğday veya × 10 odun ya da taş. Ortalama 40 buğday, sv.6'da ~280 altınlık bira eder. Odun ve taşı daha fazla vermek fazlayı büyütür.

## 5. Masa türleri: sıcak masa sorunu [KULLANICI KARARI A]

Haftada 8,5 sipariş, itibar 15 ve üstü. Net = sipariş ödülü eksi aynı biranın satış değeri; buğday da biraya çevrilmiş sayıldı. Odun ve taş artık mal olduğu için 0 değerde.

| Haftalık net altın | Bugünkü karışım | Hepsi sıcak, 27 altın | Hepsi sıcak, **öneri** | Hepsi kuytu | Hepsi şen (+%25) |
|---|---|---|---|---|---|
| sv.0 | 1214 | 795 | 795 | 1494 | 1579 |
| sv.2 | 1060 | 514 | 748 | 1424 | 1425 |
| sv.4 | 906 | 234 | 1029 | 1354 | 1270 |
| sv.6 | 751 | **-47** | **1309** | 1284 | 1116 |

- Bugünkü sayılarla sv.6'da kuytu ile sıcak arasında ~1330 altın var, usta gelirinin %27'si. `taverna_ici.md`'nin %15 sınırı aşılıyor. "Sıcak masa başta çok kazandırır" da tutmuyor: kuytu her seviyede önde.
- **Öneri:** sıcak masada bira siparişinin birimi `max(27, 2 × (10 + 3 × sv))`. Kalabalık gece bu hesaba katılmaz, Sabırlı müşteriler ×1,25 uygulanır. Sipariş doğarken yazılır. Masasız siparişler bugünkü gibi 27 öder.
- sv.6'da üç tür birbirine yaklaşır (en büyük fark ~190 altın, gelirin %4'ü). sv.0-2'de sıcak masa geride kalır, ama o dönemde odun kıttır ve kuytunun gerçek değeri tablodakinden düşüktür.
- **Yan etki:** tek türe yüklenen oyuncu bugünkü karışımdan haftada ~550 altın fazla kazanır (usta gelirinin %11'i). `ORDER_UNIT` 22 denemesi hedefleri erken bitirdiği için geri alınmıştı; bu öneri sv.0-1'de hiçbir şey değiştirmez, yine de botla ölçülmeli.
- **Onaylanmazsa:** sıcak masa yalnız itibar ve şenlik için seçilir; metindeki "kötü masa yoktur" cümlesi kalkmalı.

## 6. Haftada 400 bira tavanı [KULLANICI KARARI B]

Tavan 50 tur × (2 + sv.). Yığan 6. haftadan sonra tavanın %92-97'sinde; kullanıcının 0.4.1 kaydında da 369 biraydı. O noktadan sonra yeni çiftçi neredeyse hiçbir şey kazandırmaz ve oyun bunu söylemez.

| Seçenek | Etki | Görüş |
|---|---|---|
| **1. Tavan kalır, görünür olur** | Denge değişmez | **0.6.0 için öneri** |
| 2. Kiler tamamlanınca turda +1 bira | Tavan 450; en çok +50 bira = +1400 altın, yığan gelirinin %14'ü. Usta ve acemi etkilenmez | 0.6.2 için aday. Üçüncü kiler hücresine sebep verir; kullanıcı onayı şart |
| 3. Tavanı kaldırmak | Gelir işçiyle sınırsız büyür | Önerilmez: 0.5'te kapatılan açığı yeniden açar |

**Seçenek 1:** son 20 turun en az 18'inde taverna tam dolu çalıştıysa içeride tezgâhta ve bira ipucunda: "Tezgâh tam dolu: haftada en çok 400 bira. Fazla buğdayı siparişe ver." Sayı seviyeden hesaplanır, sv.6'dan önce "Salonu büyüt" eklenir.

## 7. Kabul ve bot ölçütleri

1. sv. N eski kaydı 8 + N hücreyle açılır; altın, bira fiyatı ve turda işlenen bira aynıdır.
2. Salon hücresi bedeli her sırada bölüm 2 tablosuyla, oda hücresi bölüm 3 tablosuyla aynıdır. Geçit ücretsizdir ve tek başına açılamaz.
3. Geri al; altını, odunu, taşı, hücreyi, geçidi ve seviyeyi tam geri getirir.
4. **Döşemeyen bot 0.5.0 ile aynı sonucu verir** (aynı 10 tohum; hedef süresi, 15 yıldız haftası, gelir).
5. **Döşeyen bot** (salon bitince fırsat buldukça eşya ve oda alır, şölen altını için kasada pay bırakır):

| Ölçüt | Geçme sınırı |
|---|---|
| İlk 6 haftanın toplam geliri, döşemeyen bota göre | en çok %5 düşük |
| Hedeflerin bitişi | en çok %5 geç |
| 15 yıldız haftası, usta | en çok 2 hafta geç, hiç erken değil |
| Usta, 16. hafta odun + taş stoku | 13 875 yerine en çok 7000 |
| Yığan, 16. hafta odun + taş stoku | 31 876 yerine en çok 20 000 |
| Üç masa düzeni arasında haftalık gelir farkı | en çok %15 |

**Bilinen sınır:** Yığan 16 haftada içerinin istediğinin iki katından fazla mal biriktiriyor. Taverna içi ona yaklaşık 9. haftaya kadar yeter; gerisi 0.7'nin evlerine kalır. Bu bedeller yığana göre şişirilirse acemi hiç ödeyemez.

**Ölçülmeyenler:** eşya alan bot henüz yok, 5. bölümün tablosu kâğıt üstü hesaptır, oyuncunun süs almak isteyip istemeyeceği bilinmiyor.
