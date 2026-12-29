# Mevsimler (ONAYLI, 29 Aralık 2026; 0.9.7 ve 0.9.8'de yapıldı)

**Amaç:** gelecek hafta bu haftadan farklı olsun; oyuncu merak etsin ve hazırlansın.
Bugünkü oyunda haftaları ayıran tek şey seçilen avantaj ve iki haftada bir gelen misafirler.

## Kural
- Bir mevsim 2 hafta, bir yıl 8 hafta (haftası 150 sn, yıl 20 dakika). Oyun ilkbaharda başlar, ilk kış 7. haftada gelir.
- Mevsim hafta sayısından hesaplanır: `((hafta - 1) / 2) % 4`. Kayda bir şey yazılmaz, eski kayıt açılır (11. hafta = yaz).
- Her mevsimin bir iyi, bir zor yanı var. Hiçbir iş tamamen durmaz, kimse bir şey kaybetmez.

| Mevsim | Haftalar | İyi | Zor | Oyuncunun kararı |
|---|---|---|---|---|
| İlkbahar | 1-2 | Yol ve ev %20 ucuz | Av eti %30 az | Şimdi büyü |
| Yaz | 3-4 | %15 fazla müşteri | Müşteri %15 az bekler | Garson al, masa koy |
| Sonbahar | 5-6 | Buğday ve üzüm %30 fazla | %10 az müşteri | Kışa buğday biriktir |
| Kış | 7-8 | Yahni ve ızgara %15 pahalı | Buğday ve üzüm %40 az | Birayla mı, sıcak yemekle mi? |

- Buğdayın yıl toplamı neredeyse aynı: 1 + 1 + 1,3 + 0,6 = 3,9. Taslaktaki 1,4 ve 0,4 ölçümde düştü: usta bot kışın hiç bira satamıyordu.
- Kışın şölen davetleri %40 az bira (ve buğday) ister; geçen haftanın birasına bakan karşı han işleri de kışa girerken iner.
- İlk yılın ilkbaharında "zor" işlemez: oyuncu daha öğreniyor.
- Masalar zaten ham buğday istemiyor (yalnız çok eski kayıttan kalan fişler); ayrıca kural gerekmedi.

## Mevsim olayı (2. dilim, 0.9.8'de yapıldı: `happenings.gd`, `happening_ui.gd`, `test_olay`)
Mevsimin ikinci haftasında (4. haftadan sonra çift haftalar) kapıya bir kişi gelir, 12-95. saniyeler arasında bekler. İki seçenek; seçmemek serbest, cezasız.
| Olay | A | B |
|---|---|---|
| İlkbahar: çamura saplanan kervan | odun ver (geçen haftanın %20'si, en az 60): 1 hatır | o hafta %20 fazla odun ve taş |
| Yaz: panayır | 20 + seviye x 4 bira: o akşam iki kat müşteri | 300 + seviye x 100 altın: 3 itibar |
| Sonbahar: hasat şenliği | buğday ver (geçen haftanın %20'si, en az 60): 2 itibar | bu hafta %10 az, gelecek hafta %30 fazla toplanır |
| Kış: karda kalan yolcular | 15 + seviye x 2 bira: 1 hatır | bir masa hafta sonuna dek dolu; sabah 80 x (seviye + 1) altın + yatak ücreti |

- Görev misafirleri olay haftasında gelmez, tek haftalara kayar. Taslaktan fark: yahni seçeneği yok (tek bedel daha okunur); yatağı olmayan da yolcu yatırabilir.
- Ölçüm (usta, 4 tohum, 16 hafta): hep B seçen 28 olayda da seçti, hep A seçen yalnız 7'sinde karşılayabildi; bira bedelleri bunun üzerine düşürüldü, sonrası ölçülmedi. Masa geliri 5051 / 4599 / 4869 (olaysız / A / B): fark sapmanın içinde, belirgin bir etki görünmüyor.

## Nerede görünür
- Hafta tabelası: "Hafta 7 · Kış". Üstüne gelince iki etki yazar.
- Hafta sonu özeti: mevsim değişecekse "Haftaya mevsim değişiyor. Kış: yahni ve ızgara %15 pahalı, buğday ve üzüm %40 az." Avantaj bunu bilerek seçilir.
- Sonbaharın ilk haftasında bir kez: "Kış iki hafta sonra. Buğday biriktir."

## Görünüm: kullanıcı karar verir ("görsel tasarımı değiştirmeyin")
- **A, önerilen:** yalnız havadan geçenler, paletteki renklerle. İlkbahar taç yaprağı, sonbahar yaprak, kış kar tanesi. Zemin ve binalar aynı kalır.
- **B:** A'ya ek kışın zemin ve çatılarda kar, sonbaharda sararan ağaçlar. Modellerin rengi değişir; ayrı onay, daha çok iş.

## Dilimler
1. Dört mevsimin etkisi, tabela, özet, A görünümü. Bot: usta ve yigan, 24 hafta, 3 tohum, mevsimli ve mevsimsiz.
2. Dört olay.
Sonra istenirse B görünümü.

**Kabul:** yıl geliri mevsimsiz oyundan en çok %10, tek mevsim en çok %25 sapar; kışın hiç kimse birasız kalıp takılmaz; sonbaharda biriktiren bot biriktirmeyenden kışın belirgin iyi kazanır (yoksa mevsim karar üretmiyordur).

## Ölçüm (29 Aralık, köysüz ve ordusuz, 9-16. haftalar, masalardan haftalık altın)
| Bot | Mevsimsiz | Mevsimli | Kış, mevsimsiz > mevsimli |
|---|---|---|---|
| usta, 4 tohum | 3957 | 4193 (+%6) | 5401 > 3744 |
| yigan, 3 tohum | 9355 | 10109 (+%8) | 11935 > 12551 |

Buğdayı sonbahar ve kışta tüccara satmayan bot kışın %13-15 fazla kazandı (usta 4212, yigan 14392). Tohum az, sapma büyük: usta kışı sınırı (%25) aştı, oynanınca bakılacak. Yaz payı küçük.

## Şimdilik yok
Kışın ocağa odun yakma, bozulan mal, mevsime özel yeni kaynak ve yemek, mevsime göre savaş kuralı.
