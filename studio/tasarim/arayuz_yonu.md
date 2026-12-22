# Arayüz yönü: tavernanın eşyaları
Kullanıcı isteği (22 Aralık 2026): "ui görselleri ve butonları da dikkate al konseppte uygun görünsün ai slop olmasın"

## Bugünkü sorun
- Panel, kart, düğme ve bildirim hep aynı: yuvarlak köşeli koyu kutu + ince altın çizgi. Hangisine basılır, hangisi bilgi, belli değil.
- Altın her yerde, bu yüzden hiçbir yerde değerli durmuyor. Her ikon aynı parlak halkanın içinde.
- Dünya köşeli ve kalın low-poly; arayüz ince, bulanık gölgeli, düz.
- İhtiyaçlar düz yazı ("10 taş 10 odun"); ok, nokta ve tire işaretleriyle diziliyor.

## Tek kural
Ekrandaki her parça tavernada bulunabilecek bir eşya olmalı. Ne olduğunu söyleyemediğimiz parça eklenmez.

| Malzeme | Anlamı | Nerede |
|---|---|---|
| Koyu kalas | taşıyıcı, tıklanmaz | kaynak kirişi, yapı rafı, hafta sonu tabelası |
| Parşömen, koyu yazı, dış çizgisiz | okunacak bilgi | hedef, sipariş fişi, ipucu, şölen defteri sayfası |
| Açık ahşap takoz, kalın alt kenar | tıklanır | bütün düğmeler ve kartlar |
| Kiremit kırmızısı boyalı takoz | ekrandaki tek ana eylem | Teslim (hazırsa), Daveti kabul et, Devam |
| Demir | bağlantı: çivi, köşebent, zincir | seyrek; panel başına en çok 2-4 |
| Altın | yalnız para ve yıldız | başka yerde kullanılmaz |

## Biçim
- Köşeler yuvarlak değil, pahlı (kesik). Yüzeyler düz ve fasetli. Kenar çizgisi yerine açık üst pah + koyu alt pah.
- Gölge sert ve kısa, bulanık değil. Parlama, geçişli dolgu, cam efekti yok.
- Damar ve kusur elle yerleştirilmiş gibi: birkaç budak, bir çatlak; tekrar eden doku yok. Parşömenin bir köşesi kıvrık.
- Renk yalnız kit paletinden. Yeni renk yok.
- Altıgen bu oyunun şekli: yapı düğmesi ve işçi portre zemini altıgen. Yuvarlak yalnız zar jetonunda.

## Ekran ekran
1. **Kaynaklar:** üstten zincirle asılı tek kiriş, genişliği içeriğe göre. İkonlar halkasız, ahşabın üstünde.
2. **Hedef:** çiviyle tutturulmuş parşömen. İlerleme, kertikli ahşap çubuk.
3. **Siparişler:** her sipariş ayrı fiş: mal ikonu, 0/2, altın ikonu + 54, süre çubuğu, Teslim. Ok işareti yok.
4. **Hafta:** küçük ahşap cetvel, üstünde ilerleyen güneş.
5. **İşçi al:** ahşap takoz, altıgen zeminde portre, altın ikonu + 50, "1 çalışıyor".
6. **Yapı menüsü:** raf üstünde kartlar. Bedel ikon + sayı; yetmeyen sayı kırmızı.
7. **Yeni oyun / Ses:** küçük takozlar; ses yazı yerine ikon + ipucu metni.
8. **Hafta sonu:** tabela. Avantajlar üç ahşap plaka; şölen davetleri mühürlü üç davetiye, büyüğü daha geniş ve çift mühürlü.
9. **İpucu:** parşömen şerit; ağaçları ve panelleri örtmez.

Düğme hâlleri: normal; üstüne gelince 2 px kalkar ve açılır; basılınca alt kenarı kapanıp çöker; kapalıyken aynı takozun soluk ve çivisiz hâli (gri kutu değil). Büyüyerek zıplama yok.

## Parça sözleşmesi (`Assets/Art/UI/kit/parts/`)
9 dilim PNG, 2 kat çözünürlük, orta alan düz ve gerilebilir. Kenar payları `parts.json` içinde: `{"ad": {"margin": [sol, üst, sağ, alt], "content": [sol, üst, sağ, alt]}}`.
`plank, shelf, sign, parchment, slip, invite, invite_grand, btn_{normal,hover,pressed,disabled}, btn_main_{normal,hover,pressed,disabled}, card_{normal,hover,pressed,disabled}, hex_btn_{normal,hover,pressed}, hex_plate, bar_back, bar_fill, chain, nail, seal, icon_sound_on, icon_sound_off, icon_sun, icon_star`

## Kabul
- 1920x1080 ve 1280x720'de yazı en az 18 punto, parşömende yüksek karşıtlık.
- Yazıları kapatsan bile neyin düğme, neyin bilgi, hangisinin ana eylem olduğu anlaşılır.
- Yan yana duran iki panel aynı kutunun kopyası gibi görünmez.
- 3D sahnenin ekran görüntüsüne konunca aynı elden çıkmış durur.
