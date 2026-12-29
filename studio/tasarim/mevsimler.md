# Mevsimler (ONAYLI, 29 Aralık 2026; 1. dilim 0.9.7'de yapıldı)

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
