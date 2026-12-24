# Menü, garson ve işe yarayan taverna (taslak, 24 Aralık 2026)

Durum: **onaylandı** (24 Aralık 2026, "Başla"). Dilim 1 (0.6.3), 2 (0.7.0) ve 3 (0.7.1) yapıldı. Geçerli sayılar ve ölçüm `KARARLAR.md` içinde. Tasarımdan ayrılan: müşteri yalnız malzemesi olan yemeği ister (tarif tahtadan düşmez).

## Kullanıcının istediği
- Müşterinin buğday istemesi birayı aksatıyor, tersi de oluyor. Denge ya da **bizim kuracağımız menü** (bira, şarap, yahni).
- Bira kendi kendine satılmasın; **yalnız siparişle**. **Garson** olsun.
- Yahni, balık gibi yemekler için haritaya **yeni kaynaklar**.
- Döşemenin neye yaradığı **üstüne gelince yazsın** (ör. süs itibar +1).
- Misafir odası gerçekten kullanılsın, **geceleri biri yatsın**.
- İşçiler için yapı menüsü gibi bir **işçi menüsü**: balıkçı, avcı da oradan.

## Oyuncunun kaydından (10. hafta, 0.6.2)
- 30 işçi, tam 10/10/10. 9 masa. Son hafta 224 bira; 6. haftadan beri 31 sipariş (haftada ~7).
- Yani satışın neredeyse hepsi kimsenin görmediği otomatik satış; masalar gelirin küçük kısmı. Döşemenin boş gelmesinin sebebi bu.
- İtibar 73, ama yuva 20'de doluyor (`order_slots`): sonrası hiçbir işe yaramıyor. Süse "+1 itibar" vermek bugünkü kuralla boş ödül olur.
- 2838 taş; alacak bir şey kalmamış.

## Çekirdek döngü
Müşteri gelir, oturur, **masa menüden sipariş verir**, garson mutfaktan getirir, masa öder, kalkar. Başka satış yok.
- Sipariş kişi başı değil **masa başı** (2-4 porsiyon). Hesap: 9 masa × haftada ~6 oturuş × 3 porsiyon ≈ 160 porsiyon, bugünkü 224 biranın düzeyi. Garson bunu görünür hızda taşıyabilir.
- Açık sipariş sınırı 3 değil, dolu masa sayısı. **Masa sayısı = kazanç.** Üçlü fiş paneli yerine masaların üstündeki balonlar.
- Teslim: oyuncu masaya tıklar **ya da** garson götürür. Garson işçi gibi alınır, aynı anda bir masaya bakar. Garsonsuz oynanır ama kalabalıkta yetişilmez.
- Beklemekten bıkan masa kalkar: itibar -1.
- Dışarıdayken de işler; içeri girmek zorunlu değil.

## Menü
Tahtada başta 2, salon büyüdükçe 4 yer. Oyuncu tarifleri kendisi asar; masa yalnız asılı olandan ister. Malzemesi biten yemek menüden kendiliğinden düşer (ceza yok), gelince döner.

| Tarif | Malzeme | Ne zaman |
|---|---|---|
| Bira | 4 buğday | baştan |
| Izgara balık | 2 balık + 1 odun | balıkçı |
| Yahni | 2 av eti + 2 buğday | avcı, ocak |
| Şarap | 3 üzüm, kilerde bekler | bağ, kiler (ikinci dilim) |

- Karar: buğday biraya mı yahniye mi; yer sınırlıyken hangi yemek. Çok çeşit = daha çok masa memnun, ama daha çok kaynak.
- Müşteri **ham mal istemez.** Odun, taş ve buğday fazlası haftada bir gelen **tüccara** satılır. Kuytu masanın bugünkü ham mal siparişi kalkar.

## Masa türleri (yer yine karar)
| Tür | Yeni davranış |
|---|---|
| Sıcak | Yemek ister, iyi öder |
| Şen | İçki ister, çabuk kalkar: çok oturuş |
| Kuytu | Uzun oturur, iki kez sipariş verir; şarabı sever |

## İtibar ve konfor
- **İtibar = kaç müşteri gelir.** 20'de durmaz.
- **Konfor = ne kadar bahşiş bırakır.** Süslerden gelir; aynı süsün ikincisi yarım, üçüncüsü sıfır sayılır: 20 fıçı dizmek yerine çeşit.
- Kartın ve konmuş eşyanın üstüne gelince tek satır: "Halı: konfor +2", "Büyük ocak: 2 hücre öteyi ısıtır, aynı anda 2 yemek pişer". Rafta toplam konfor ve bahşiş yüzdesi.

## Odalar
- **Yatak:** gece bir misafir yatar (görünür), sabah oda parası bırakır; konfor parayı artırır. Yataksız oda boş.
- **Fıçı istifi:** otomatik satış kalkınca "birayı saklama" işi anlamsızlaşır; yeni işi şarap bekletmek ve depo.

## Haritada
- **Göl** (balık) ve **av ormanı** (geyik/tavşan izi). Yeni bölge açınca çıkar; eski kayıtta bir göl ve bir av yeri bedava açılır.
- Balık ve av haritayı keşfe sebep verir; bugün yeni bölge yalnız "daha çok aynısı".

## İşçi menüsü
Yapı rafı gibi ikinci raf: Çiftçi, Oduncu, Madenci, Balıkçı, Avcı, Garson. Kartta sayı, bedel ve **- / +**: işçi başka işe geçebilir (bugün geçemiyor, fazla madenci fazla kalıyor).

## Dilimler
1. **0.6.3 Görünür olsun:** üstüne gelince ne işe yaradığı, işçi menüsü ve iş değiştirme, yatakta gece kalan misafir.
2. **0.7.0 Menü ve garson:** masa siparişi, otomatik satışın kalkması, garson, balık ve av, bira + ızgara balık + yahni, konfor, tüccar.
3. **0.7.1:** şarap, bağ, kiler.
4. Şehir 0.8'e, ordu 0.9'a kayar.

## Riskler
- Otomatik satış gelirin büyük kısmı (kaba hesap ~%80: haftada 224 bira × 28 altın, ~7 siparişe karşı; ölçülmedi): kalkınca bütün denge yeniden kurulur; şölen, "rival" görevi ve hedefler bira sayısına bakıyor. Üç bot profili yeni kuralı öğrenmeli.
- Eski kayıt: elde bira, işçi, masa kalır; açık ham mal siparişleri bitene dek geçerli.
- Hızlı oyuncu tıklamaktan yorulabilir: garson erken ve ucuz olmalı.
- İçeride kare hızı 95 (sınır 90): garson ve yeni müşteri ışık eklemeden gelmeli.
