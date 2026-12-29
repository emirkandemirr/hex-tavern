# Farklı başlangıçlar: hanlar (ONAYLI, 29 Aralık 2026; 0.9.9 ve 0.9.10'da yapıldı)

**Amaç:** oyunu bir kez oynayan yeniden başlasın. Bugün her oyun aynı açılıyor, amaç hep aynı, yeni oyun eskisini siliyor.
Usta ve acemi botla, 16 hafta ve 6 tohum, köysüz: gelir Yol Hanı'na göre Dağ −%13/−%15, Liman +%2/+%15. Liman satışını usta 6-8., acemi 13-16. haftada tamamlıyor. Borçlu Han ölçüldü (16 hafta, 6 tohum, köysüz): usta bot 6/6 tohumda 8. haftada, acemi 10-16. haftada kapatıyor.

## Ortak kural
- Yeni oyunda han seçilir. Her hanın **bir kuralı, bir amacı ve kendi kaydı** var: yenisine başlamak öbürünü silmez.
- Amaç tutunca kutlama çıkar, oyun sürer. Han kartında "Tamamlandı, 23. hafta" yazar; daha erken bitirmek rekoru yeniler.
- İlk sekiz hedefi bir kez bitirene kadar yalnız Yol Hanı açıktır. Sonra üçü birden açılır.
- Hedef zinciri, köy, ordu, mevsimler her handa aynı işler.

| Han | Başlangıç | Kural | Amaç |
|---|---|---|---|
| **Yol Hanı** | bugünkü oyun | yok | Dört Köy Sofrası |
| **Borçlu Han** | 500 altın ve 10.000 altın borç | Her mevsim sonunda taksit: 1.000, 2.000, 3.000, 4.000 | Borcu ilk yılda (8. hafta sonu) kapat |
| **Dağ Hanı** | taş ve av bol, tarla az, göl yok | Buğday %25 az; taş ve av eti %50 fazla | Şehir ol, üç sur kolunu kur |
| **Liman Hanı** | üç göl, taş az | Tüccar haftada iki kez gelir, iki kat öder, balık da alır; taş %30 az | Tüccara toplam 6.000 altınlık mal sat |

## Hanlar ne farklı oynatır
- **Borçlu:** büyümek ile biriktirmek arasında sıkışırsın. Taksit yetişmezse kalan %20 büyür, sonraki mevsime eklenir ve alacaklı o mevsim bir masayı tutar. Oyun bitmez, yalnız amaç gecikir. Borç kapanınca yine tamamlanır, kartta "geç kapandı" yazar.
- **Dağ:** bira az, yahni ve taş çok. Menü ve sur oyunu; kış asıl sınav.
- **Liman:** masa değil ticaret oyunu. Hangi malı masaya, hangisini tüccara?

## Harita ve görünüm
Ada, yapılar ve modeller aynı. Dağ ve limanda yalnız sisin altından çıkan bölgelerin türü değişir (taş, av, göl karoları zaten var). Yeni model ve renk yok.

## Ekran
Ana menüde "Hanlar" düğmesi. Dört kart: adı, bir cümle, kuralı, amacı, durumu ("Hafta 11, sürüyor" / "Tamamlandı" / "Kilitli"). Sürende "Devam et", yanında küçük "Baştan başla" (onay sorar).

## Kayıt
Yol Hanı bugünkü dosyayı kullanır, kullanıcının oyunu olduğu gibi açılır. Öbürleri yanına ayrı dosya. Tamamlananlar tercih dosyasında durur.

## Dilimler
1. Han seçme ekranı, ayrı kayıtlar, Borçlu Han (haritaya dokunmaz, en ucuz ve en farklı olan).
2. Dağ Hanı ve Liman Hanı.

**Kabul:** botla her han 6 tohumda takılmadan 16 hafta oynanır. Borcu usta bot çoğu tohumda zamanında, acemi bot geç kapatır; ikisi de aynı sonucu veriyorsa taksitler ayarlanır. Dağ ve liman geliri Yol Hanı'ndan en çok %25 sapar.

## Şimdilik yok
Zorluk seviyesi, rastgele kurallar, hanlar arası para ya da ödül taşıma, çevrimiçi sıralama.
