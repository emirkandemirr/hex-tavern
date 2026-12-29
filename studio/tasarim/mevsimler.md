# Mevsimler (TASLAK, 29 Aralık 2026, kullanıcı onayı bekliyor)

**Amaç:** gelecek hafta bu haftadan farklı olsun; oyuncu merak etsin ve hazırlansın.
Sayılar öneridir, ölçülmedi. Bugünkü oyunda haftaları ayıran tek şey seçilen avantaj ve iki haftada bir gelen misafirler.

## Kural
- Bir mevsim 2 hafta, bir yıl 8 hafta (haftası 150 sn, yıl 20 dakika). Oyun ilkbaharda başlar, ilk kış 7. haftada gelir.
- Mevsim hafta sayısından hesaplanır: `((hafta - 1) / 2) % 4`. Kayda bir şey yazılmaz, eski kayıt açılır (11. hafta = yaz).
- Her mevsimin bir iyi, bir zor yanı var. Hiçbir iş tamamen durmaz, kimse bir şey kaybetmez.

| Mevsim | Haftalar | İyi | Zor | Oyuncunun kararı |
|---|---|---|---|---|
| İlkbahar | 1-2 | Yol ve ev %20 ucuz | Av eti %30 az | Şimdi büyü |
| Yaz | 3-4 | %15 fazla müşteri | Müşteri %15 az bekler | Garson al, masa koy |
| Sonbahar | 5-6 | Buğday ve üzüm %40 fazla | %10 az müşteri | Kışa buğday biriktir |
| Kış | 7-8 | Yahni ve ızgara %30 pahalı | Buğday ve üzüm %60 az | Birayla mı, sıcak yemekle mi? |

- Buğdayın yıl toplamı değişmez: 1 + 1 + 1,4 + 0,6 = 4.
- İlk yılın ilkbaharında "zor" işlemez: oyuncu daha öğreniyor.
- Kışın masalar buğday sipariş etmez. Kullanıcının eski şikâyeti (buğday siparişi birayı aksatıyor) kışın büyürdü.

## Mevsim olayı (ikinci dilim)
Her mevsimin ikinci haftasında kapıda bir olay, iki seçenek. Seçmemek serbest, cezasız.
| Olay | Seçenekler |
|---|---|
| İlkbahar: çamura saplanan kervan | 40 odun ver, 1 hatır al / geçici işçi olarak çalıştır, o hafta %20 fazla odun ve taş |
| Yaz: panayır | Meydana masa kur: 60 bira ver, akşam iki kat müşteri / ozan tut: 300 altın, 3 itibar |
| Sonbahar: hasat şenliği | 100 buğday ver, 2 itibar / işçilere izin ver, gelecek hafta %20 hızlı çalışırlar |
| Kış: karda kalan yolcular | 15 yahni ya da 30 bira ver, 1 hatır / odaları aç, gece ücreti iki kat |

Misafir haftasıyla çakışırsa olay önce gelir, misafirler bir hafta kayar: kapıda iki iş birden olmasın.

## Nerede görünür
- Hafta tabelası: "Hafta 7 · Kış". Üstüne gelince iki etki yazar.
- Hafta sonu özeti: mevsim değişecekse "Haftaya kış: buğday %60 az, yahni %30 pahalı." Avantaj bunu bilerek seçilir.
- Sonbaharın ilk haftasında bir kez: "Kış iki hafta sonra. Buğday biriktir."

## Görünüm: kullanıcı karar verir ("görsel tasarımı değiştirmeyin")
- **A, önerilen:** yalnız havadan geçenler, paletteki renklerle. İlkbahar taç yaprağı, sonbahar yaprak, kış kar tanesi. Zemin ve binalar aynı kalır.
- **B:** A'ya ek kışın zemin ve çatılarda kar, sonbaharda sararan ağaçlar. Modellerin rengi değişir; ayrı onay, daha çok iş.

## Dilimler
1. Dört mevsimin etkisi, tabela, özet, A görünümü. Bot: usta ve yigan, 24 hafta, 3 tohum, mevsimli ve mevsimsiz.
2. Dört olay.
Sonra istenirse B görünümü.

**Kabul:** yıl geliri mevsimsiz oyundan en çok %10, tek mevsim en çok %25 sapar; kışın hiç kimse birasız kalıp takılmaz; sonbaharda biriktiren bot biriktirmeyenden kışın belirgin iyi kazanır (yoksa mevsim karar üretmiyordur).

## Şimdilik yok
Kışın ocağa odun yakma, bozulan mal, mevsime özel yeni kaynak ve yemek, mevsime göre savaş kuralı.
