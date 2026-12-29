# Geç oyun: denk şölenler ve büyük yapılar (ONAYLI, 29 Aralık 2026; A bölümü 0.9.11'de, Su Kemeri 0.9.12'de yapıldı)

**Neden:** kullanıcı 17. haftada 58.459 altın, 7.831 taş, 5.448 odun biriktirdi; "her görevi çat diye bitirebiliyorum, şölenleri de" dedi. Sayılar öneridir, ölçülmedi.

**Bulgu:** şölen yalnız yıldıza göre büyür ve 15 yıldızda durur (en çok 165 bira, 330 mal). Hanın gücüne bakmaz. Kullanıcı haftada 176 bira satıyor, malı depodan bir tıkta veriyor. Çok işçili bot da şölenlerin 50/51'ini tutturuyor. Damak Tadı 22 porsiyon istiyor, han haftada 250'den fazla servis yapıyor. Kadir'in hedefi (159) geçen haftanın satışından (176) az.

## A. Hanına denk şölen ve görev
Ölçü: **son üç haftanın en iyisi**. Bir hafta az üretip hedefi düşürmek işe yaramaz. Bugünkü sayılar alt sınırdır, küçük handa bir şey değişmez.

| Davet | Bira (en iyi haftanın payı) | Mal (en iyi haftada toplananın payı) |
|---|---|---|
| 1 yıldız | %35 | %50 |
| 2 yıldız | %70 | %85 |
| 3 yıldız | %100 | %120 |

- **Mal o hafta toplanır:** depodaki eski yığın şölene sayılmaz (Gece Kervanı'nın bugünkü kuralı). Bira depodan verilebilir.
- **Damak Tadı:** en iyi haftadaki servisin %25'i, en az bugünkü sayı. **Kadir:** en iyi haftanın %10 fazlası; kışın yine düşer.
- Zar ve söz görevleri aynı kalır, onlar güce bağlı değil.
- **Ölçümden sonra:** taslak paylarla (%30/55/80, %40/70/100) 2 yıldız %99, 3 yıldız %85 tutuyordu, yükseltildi. Güce bakma 9. haftada başlar: ilk yılda usta botu %22 yavaşlatıyordu. Kadir en iyi haftanın kendisini ister (%10 fazlası değil). Buğday payı %15/30/40, çünkü biraya da gider. Uğurlu sayı ihtiyacın %4'ünü siler (en az 3). Mal ve bira hafta sonunda kendiliğinden verilir ("Şölene ayır" açıksa).
- **Sonuç (`yigan`, 24 hafta, 6 tohum):** 3 yıldız %66, 2 yıldız %95 tutuyor. Usta ve acemi ilk 8 haftada +%1 ve +%2. Elde 24. haftada hâlâ 13-31 bin altın kalıyor (hep 3 yıldız alanda): B bölümü gerekli.
- Süren şölen ve görev eski sayısıyla biter.

## B. Büyük yapılar
Kasabadan sonra açılır. Aynı anda biri yapılır, her biri üç aşama, haftada en çok bir aşama. Her aşamada yapı haritada büyür. **Yapım haftasında 10 işçi inşaata gider, mal toplamaz.** Bedel ödenince geri alınmaz, zaman sınırı yok.

| Yapı | Altın (1 / 2 / 3) | Mal, toplam | Bitince |
|---|---|---|---|
| **Su Kemeri** | 5.000 / 8.000 / 12.000 | 3.000 taş | Buğday ve üzüm kışın azalmaz |
| **Kervansaray** | 6.000 / 10.000 / 14.000 | 3.000 odun, 1.000 taş | Köy elçileri bir hafta erken gelir |
| **Saat Kulesi** | 8.000 / 12.000 / 16.000 | 1.500 odun, 2.500 taş | Haftada bir kez akşamı 30 sn uzatırsın |

- Toplam 91.000 altın ve en az 9 hafta. Hiçbiri doğrudan altın vermez, yoksa yığın yeniden büyür.
- Üçü bitince Dört Köy Sofrası ekranında yapıların adı da geçer. Hedef zincirine zorunlu halka eklenmez.
- **Borçlu Han:** borç bitmeden büyük yapı başlamaz.
- **Görünüm:** üç yapının üçer aşaması için yeni model gerekir; Blender'da kendi paletimizle yapılır, yeni renk ve dış varlık yok.

- **Su Kemeri (0.9.12):** taş 600/1.000/1.400. Aşama ödendiği andan başlayarak bir hafta sürer. Bağlı yolun, evin ya da tarlanın yanına kurulur (yalnız yol denince botta yer kalmadı). Kemer varken kış şöleni de küçülmez.

## Dilimler
1. A bölümü (küçük, model istemez).
2. Su Kemeri ve yapı tahtası.
3. Kervansaray ve Saat Kulesi.

**Kabul:** çok işçili bot (kullanıcıya en benzeyen) 6 tohumda 24 hafta: 3 yıldızlı şölenlerin %60-80'ini tutturur, 1 yıldızı %95 ve üstü. Usta ve acemi botun ilk 8 haftası bugünkünden %5'ten çok sapmaz. Büyük yapılarla 24. haftada eldeki altın bir haftalık gelirin üç katını geçmez.
