# Zar kulesinin çıkışı (0.12.0, YAPILDI; kullanıcı onayı 29 Aralık 2026)

**Neden:** kullanıcı "zar kulesine gerek yok", sonra "Kaldır" dedi. Kaydında 32. haftada jetonlar 60 mal getirdi, toplam buğday, odun ve taş 4.445 (%1,3).

**İlke:** zar oyunda kalır ama yalnız oyuncu atınca: zar masası ve savaş. Kendi kendine atan zar yok.

| Bugün | Yerine |
|---|---|
| Kule, jetonlar, zar tablosu | Çıkar. Jetona verilen altın kayıt açılınca bir kez geri ödenir |
| Hedef 4 "3 zar jetonu yerleştir" | Çıkar, yedi hedef kalır. Kayıttaki sıra kaydırılır |
| Şölenin uğurlu sayısı | Çıkar. İstenen mal, eski ortalama yardım kadar, %23 azaltıldı (`FEAST_GOODS`, `FEAST_SHARE`) |
| Uğurlu El nişanı | Şölen malı %20 az istenir. Taslakta %10 yazıyordu; eski nişanın ölçülen payı %20 çıktı |
| Yedi Nişanı | Haftanın elinde bir atış fazla |
| Bereketli zarlar avantajı | "Bereketli hafta": işçiler her teslimatta 1 fazla getirir: kullanıcı kaydında +%23 odun, taş, buğday |
| Zarcılar mahallesi | Haftanın eli iki kat mal getirir |
| Görev "Zarın Sözü" | Rıza'yla karşılıklı: 8, 10 ya da 12 seç, iki zarı üç kez at; seçtiğin ya da üstü gelirse kazanırsın (%80, %42, %8) |
| Hikâye "Zarın Dili" | Zar masasında geçer: üç ayrı hafta el at; bir elde 9 ya da üstü at; Rıza'nın yeni zar takımı için taş ve odun ver (bugünkü onarım bedeli). Ödül: haftanın elinde bir atış fazla |

- Kulenin yeri haritada boş arazi olur.
- Eski kayıt açılır: biten Zarın Dili ve seçilmiş mahalle ile nişan yeni karşılığıyla sürer, süren zar görevi cezasız kapanır.
- Testler ve bot jeton yerine yeni kuralları sınar.

## Ölçüm
- Eski uğurlu sayının ortalama yardımı (4000 tekrar): büyük şölende %17-29, küçükte ~%28, Uğurlu El ile ~%38.
- Bot, 16 hafta, aynı üç koşu (yigan 1-2, usta 1; `DOSEME=sen`), eski -> yeni: toplam gelir 276.363 -> 280.360; tutan şölen 35/40 -> 32/38. Üç koşu azdır, fark gürültü payında.
- Kullanıcı kaydı: 288 altın geri geldi, hedefler ve nişanlar durdu.
