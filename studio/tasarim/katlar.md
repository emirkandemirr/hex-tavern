# Büyüyen misafirhane ve kiler (29 Aralık 2026; dilim 1 yapıldı, 0.10.0)

Kullanıcı: "kiler ve misafirhane de büyümeli, hatta loft katlar çıkılabilmeli. Oyunun büyüyebilmesi gerekli."

## Ölçüm
- Kullanıcının kaydı 31. haftada: 14 ev, şehir, Su Kemeri, üç dostluk, Dört Köy Sofrası bitmiş. 30,5 hafta x 150 sn = **76 dakika** oyun saati (durduğu ekranlar sayılmaz). İlk 8 hedef 529 sn. Sayaç (`stats.play_time`) hedefler bitince durur, gerçek süre bilinmez.
- Kasa 53.966 altın, 18.527 odun, 18.215 taş; haftalık gelir ~19.500 (0.9.15 ölçümü). Kalan işler: avlu (4 hücre, 38.000 altın), üçüncü mahalle, 4 ev, üç sur kolu. Avlunun tamamını bugün alabilir.
- Bot (`yigan`, 2 tohum, 32 hafta): son haftalarda gelir 18-22 bin, 34-46 bin altın harcanmadan birikiyor. Aynı tablo.
- Misafirhane 3 hücre, en çok 2 yatak; bir yatak en çok 224 altın/gece. İkisi haftalık gelirin ~%2'si. **Yalnız yatak eklemek hissedilmez.**

## Misafirhane: katlar
- Merdivenle çıkılan ayrı kat; ekranda "Zemin / Üst kat / Çatı katı" düğmesi. Salonun üstüne bindirilmez: kamera yukarıdan bakar, altını örter.
- Üst kat 6 hücre, çatı katı 4 hücre (eğik çatı, küçük pencere). Hücre hücre açılır.
- Hücreye yatak değil **oda** kurulur, üç tür: ucuz yatakhane (kalabalık, az para), yolcu odası, konak odası (tek misafir, çok para, yanında halı ve süs ister). Komşu oda etkisi: yatakhane gürültülüdür, yanındaki konağın parasını düşürür. Karar buradadır.
- Kalan misafir ertesi gün salonda yer: oda sofraya, sofra odaya bağlanır.

## Kiler: mahzen
- Aynı merdiven düzeniyle aşağı kat, 6 hücre. Fıçı istifi sınırı 2 -> 6.
- Şarap yıllanır: bekletilen parti her hafta değerlenir. Şimdi satmak ya da saklamak arasında karar.

## Büyüme eğrisi (öneri, botla ölçülecek)
- Üst kat şehirden önce de açılabilsin (kasaba), çatı katı ve mahzen şehirde.
- Toplam bedel ~150-200 bin altın: bugünkü gelirle 8-10 hafta, 20-25 dakika. Hedef: getiri gelirin %15-25'i; aşarsa bedel artar.
- Kat açmak yalnız para istemez: üst kat bir usta işi (Su Kemeri gibi işçi ve hafta).

## Dilimler
1. Üst kat, merdiven, üç oda türü, oda parası; gerçek süreyi ve dönüm haftalarını kaydeden sayaç.
2. Çatı katı ve mahzen, yıllanan şarap.
3. Katları hedef zincirine bağlamak.
Eski kayıt: iki yatak zeminde kalır, bir şey silinmez.

## Dilim 1'de tasarımdan sapmalar
- "Kalan misafir ertesi gün salonda yer" yerine **sabah sofrası**: yatakhane 40 buğday (+200), yolcu 4 bira (+120), konak 2 şarap (+200). Gelen masa sayısı (haftada ~278) salonu zaten doldurduğu için fazladan müşteri para getirmezdi.
- Yapım bir hafta sürer ama işçi bağlamaz.
- Oda parası: yatakhane 450, yolcu 380, konak 500 (+%25 her farklı süs, en çok 3; yatakhanenin yanında yarı). En çok 2 konak.
