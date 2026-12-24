# Yol haritası (kullanıcı notları, 22 Aralık 2026, 0.4.1 sonrası)

Usage bittiği için iş başlatılmadı. Devam edince buradan başla.

## Kullanıcının söyledikleri
1. Oyun çok hızlı bitiyor. Uzatılacak; şu an sıkıntı değil.
2. İşçiler başta her kaynağı tavernaya götürüyor. Başlangıçta hepsinden birer tane olsun, kaynağı oraya götürsünler.
3. Misafirler daha sık gelebilir "gibi sanki". Konuşulacak, test edilecek, dengelenecek.
4. Farklı görevler de olmalı.
5. Köy büyüsün, sonunda döneme uygun bir şehir olsun.
6. Sonra yavaş yavaş ordu: kışla, duvar; botların yönettiği başka köylerle küçük savaşlar. Tek oyunculu. Aynı low-poly karakterlerle simülasyon, ordu oraya gönderilir.
7. Tavernanın içine girilebilsin; içerisi de harita gibi görünsün.

## Ekip liderinin yorumu (kullanıcı onaylamadı)
- 2: "hepsinden birer tane" = değirmen, kereste, demirci. Buğday değirmene, odun keresteye, taş demirciye. En yakın uygun yapıya; o yapı yoksa (eski kayıt) tavernaya.
  Dikkat: bu yapılar bugün +1 taşıma veriyor ve hedeflerde geçiyor. Başta bedava verilince bonus ve hedefler yeniden ayarlanmalı.

## Önerilen sıra
| Sürüm | İçerik | Başlamadan gereken |
|---|---|---|
| 0.5 | Kaynak kendi yapısına; misafir sıklığı için 2-3 ayarı botla ölç, sonucu kullanıcıya göster; görev çeşitleri taslağı | yok, başla. Sıklık ve görev listesi uygulanmadan önce kullanıcıya göster |
| 0.6 | Tavernanın içi | kısa taslak: içeride ne yapılıyor? |
| 0.7 | Köyden şehre büyüme, yeni yapılar | tasarım onayı |
| 0.8+ | Kışla, duvar, ordu, komşu köylerle savaş | tasarım onayı; oyunun kimliğini en çok değiştiren parça |

## Hâlâ cevapsız
Duraklat/2x düğmesi, boş yere yürüyen oduncu, Harabe.

## Onay (kullanıcı, 22 Aralık 2026: "önerilerin bana uygun")
Sıra 0.5 > 0.6 > 0.7 > 0.8; kaynaklar değirmen/kereste/demirciye; taverna içi geliştirilebilir (masa, ocak, oda); ordu tavernadan toplanır, bira moral verir. Tasarımlar yapılmadan önce gösterilecek. Duraklat/2x, oduncu ve Harabe bu onaya dahil sayılmadı.

## Yön süzgeci (ekip liderinin önerisi)
"Yol kenarındaki bir tavernanın etrafında şehir büyür." Yeni her sistem tavernadan beslenmeli ve tavernaya geri dönmeli; dönmüyorsa eklenmez.

## İlk gerçek oyuncu verisi (kullanıcı, 22 Aralık 2026, kayıttan okundu)
"15 dakikada bitirdim." Kayıt: 9. hafta sonu, 8/8 hedef, 10/15 yıldız, şölen 4/4 başarılı, 75 işçi, 34 bölge, taverna sv.6, 10 jeton, son hafta 15.038 altın ve 369 bira; elde 6.512 altın, 7.831 odun, 3.658 taş.
- Bot 12 işçide duruyor ve haftada 4,5-7 bin kazanıyor; gerçek oyuncu iki katından fazlasını kazandı. Ekonomi.md'deki "40 işçi geliri artırmaz" sonucu bu oyunda tutmadı.
- Muhtemel sebep: işçi bedeli hep 50 altın, sınır yok. 0.5'te ilk ele alınacak denge sorunu; %25'i aşan değişiklik kullanıcıya sorulur.
- Bota "çok işçi alan oyuncu" profili eklenmeli.

## 0.5 iş sırası ("devam" gelince buradan)
1. kod-sistem: bota "çok işçi alan" profil (sınırsız işçi, 34+ bölge). Önce bugünkü oyunda koş: kullanıcının ~15 bin/hafta sonucuna yaklaşmıyorsa bot düzelmeden denge kararı verme.
2. kod-sistem: artan işçi bedeli (ONAYLI). 2-3 eğriyi üç profille ölç. İlk 5 işçi ucuz kalsın, "5 işçi çalıştır" hedefi zorlaşmasın. Bedel toplam işçi sayısından hesaplansın, eski kayıtlar açılsın, düğmede güncel bedel yazsın.
3. kod-sistem + seviye-harita: değirmen, kereste, demirci başta hazır; kaynak kendi yapısına. Bonus ve yapı hedefleri buna göre ayarlansın.
4. Misafir sıklığı: 2-3 ayarı ölç, uygulamadan kullanıcıya göster.
5. tasarim-deneyim: hedefler bitince gelen yeni görevlerin taslağı, uygulamadan kullanıcıya göster.
6. Yerleşim bonusu (ONAYLI; 3. maddeden hemen sonra yap): değirmen tarlaya, kereste ormana, demirci taşa komşuysa verimi artar.
   - tasarim-ekonomi: bugünkü sabit +1 yerine mi, üstüne mi; tavan kaç komşu; üç bot profiliyle ölç. Tükenen kaynak komşu sayılsın mı, karar ver.
   - kod-gorunum: yapı yerleştirirken hayalet üstünde kazanılacak bonus ikon + sayı görünsün, bonus veren hücreler belli olsun. Bonus yerleştirmeden önce okunmuyorsa mekanik işe yaramaz.
   - seviye-harita: başta verilen üç yapı bonusu öğretecek yerde dursun, ama en iyi yerler oyuncuya kalsın. Eski kayıtta yapılar yerinde kalır, bonusu yeniden hesaplanır.
7. Misafir görevleri A dilimi (ONAYLI): 0.5.0 çıktıktan sonra 0.5.1. Aynı dosyalara (main.gd, GameManager.gd) dokunduğu için 0.5.0 kaydedilmeden başlatma. **YAPILDI: v0.5.1, 23 Aralık.**
8. 0.6.0 taverna içi (ONAYLI): önce yalnız gir-çık teknik denemesi (ışık ve fps ölçülür), sonra ilk dilim. Kullanıcı oynamadan ikinci dilime geçilmez. 0.5.1'den sonra oyuna bağlanır. **SÜRÜYOR: kod-sistem kural, kod-gorunum görünüm (`tasarim/v06_sozlesme.md`).**
9. 0.7 şehir (ONAYLI): ilk iş performans ölçümü (75 işçi + şehir yoğunluğu, en az 90 fps), makine boşken. **ÖLÇÜLDÜ, 24 Aralık: M3'te 130-140 fps** (`seviye/sehir.md` bölüm 4). Modeller önden üretiliyor. Kod 0.6'dan sonra.
10. 0.8 ordu (ONAYLI): dilim 0 = tek başına açılan deneme meydanı, kullanıcı oynar. Beğenilmezse durulur. Geri kalanı 0.7 sonrası.
