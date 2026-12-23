# Misafir görevleri (ONAYLANDI, 22 Aralık 2026; önce A dilimi)

Yazan: tasarim-deneyim, 22 Aralık 2026. Kod yazılmadı, hiçbir sayı ölçülmedi.

## Kısa özet

**Sorun:** 8 hedef bitince oyun yeni bir şey istemiyor. Şölen sürüyor ama her hafta aynı işi yaptırıyor: öde, topla, ver.

**Öneri:** Her haftanın başında tavernanın kapısına üç misafir gelir, her birinin bir isteği vardır. Birini kabul edersin, öbürleri gider.

- **Tüylü şapkalı:** kolay iş. Örnek: bu hafta hiç sipariş kaçırma.
- **Kukuletalı:** riskli iş. Örnek: karşı handan çok bira sat; yenilirsen gelecek hafta bir müşterini kapar.
- **Kel, bira kupalı:** köyü değiştiren iş. Örnek: taş yol döşe, üç aileyi köye yerleştir.

**Yeni seçim ekranı açılmaz, oyun durmaz.** Hafta sonunda zaten avantaj ve şölen seçiliyor. Misafirler hafta başlayınca gelir, istediğin zaman tıklarsın. Tıklamazsan ceza yok.

**Ödül altın değil**, çünkü altın zaten artıyor. Köy işleri haritada kalıcı bir şey bırakır: yol, evler, pazar, gözcü kulesi, şövalye çadırı. Öbürleri **hatır** kazandırır; 1 hatırla hafta sonunda beğenmediğin avantajları veya davetleri yeniden çektirirsin.

**Sonrası:** Yol, ev ve pazar şehrin; kule ve şövalye ordunun ilk parçası olur.

**Sınırı:** 5 köy işi birer kez yapılır, kabaca 5-10 hafta sürer [tahmin]. Oyunu tek başına uzun yapmaz; şehir gelene kadar sebep verir.

**Senden istenen kararlar**
1. Görevleri misafirler versin mi? (önerim: evet)
2. Ödül olarak "hatır" eklensin mi? (önerim: evet)
3. Aşağıdaki 12 görevden istemediğin var mı?

---

## Nasıl işler

1. **Başlangıç:** 8 hedef bitince veya 4. haftada, hangisi önceyse. Önceki haftalar öğrenmeye kalır.
2. **Geliş:** hafta başladıktan ~15 sn sonra. Üçü kapının önünde bekler, üstlerinde küçük bir işaret durur. Birine tıklayınca parşömen kart açılır: üç istek, üç "Kabul et". Kart kapatılıp hafta içinde yeniden açılabilir; seçilmezse hafta sonunda giderler.
3. **Aynı anda bir görev.** Süreli işler o hafta sonunda biter. Bu yüzden geç kabul etmek işi zorlaştırır; kart kalan günü yazar.
4. **Köy işlerinin süresi yok.** Ertesi hafta yine üç misafir gelir; köy işini bırakıp başka iş alabilirsin, yaptığın kısım durur ve sonra kaldığın yerden sürer.
5. **Takip:** sipariş fişlerinin üstünde tek fiş: ad, ilerleme, kalan süre. Sonuç hafta özetine **bir satır** olarak eklenir, ekran eklenmez.
6. **Şölenden farkı:** hiçbir görev peşin altın + mal teslimi değildir. Görev, haftayı **farklı oynamanı** ister: yerleşim, sıra, kendini tutma, söz verme. Şölenle aynı haftada yapılabilir.

**Hatır:** en çok 3 birikir. Hafta sonu avantaj ve davet ekranlarında "Yeniden çek (1 hatır)" düğmesi. İtibar ödül olarak seçilmedi: sipariş yuvası 20 itibarda üst sınıra ulaşıyor (`GameManager.gd:293`), geç oyunda değeri azalıyor.

## Görevler

İş: **K** = bir rol, yalnız mevcut veriler · **O** = iki rol veya yeni kural · **B** = yeni model ve üç rol. Sayılar ilk denemedir.

### Kolay (tekrar gelebilir, ödül 1 hatır)

| # | Ad ve metin | Koşul | Ek ödül | Dayandığı sistem | İş |
|---|---|---|---|---|---|
| 1 | **Söz Ağızdan Çıkar** · "Şu handa siparişim hiç unutulmasın, bir hafta yeter." | Hafta sonuna kadar en az 4 sipariş teslim, 0 kaçan | yok | `orders_done`, `order_event` | K |
| 2 | **Zarın Sözü** · "Bir sayı söyle. Kule bu hafta onu üç kez derse bir içki benden." | Oyuncu 8, 10 veya 12 seçer; kabulden sonra 3 kez gelmeli | 8: 1, 10: 2, 12: 3 hatır. Tutmazsa ceza yok | `zar_atildi` | K |
| 3 | **Kayıp Gezgin** · "Kardeşim sisin içinde bir yerde kamp kurmuştu. Bulur musun?" | İşaretli sisli hücreyi aç (adadan 2 hücre uzak; hangi yoldan gidileceği oyuncunun) | O hücrede küçük kamp kalır | bölge açma, iz | O |
| 4 | **Üç Komşu** · "Dedem derdi ki iyi değirmen tarlasını görür." | Bir yapının komşu bonusunu 3'e çıkar | Köyde "usta işi" tabela; bir kez yapılır | 0.5 yerleşim bonusu, `placement_info` | K |

Tam bir haftada tutma olasılığı (kule hızına göre en düşük / orta / en yüksek): 8 için %90 / 98 / 100, 10 için %61 / 80 / 95, 12 için %8 / 16 / 35. Kart bunu "çok olası / belirsiz / zor" diye yazar.

3 yalnız uygun sisli hücre varken, 4 yalnız tür sınırı dolmamış ve +3 veren boş yer varken sunulur. 34 bölge açmış oyuncuda bir bölge 2080 altın tutar; kart tahmini bedeli göstermeli.

### Riskli (tekrar gelebilir, ödül 2 hatır)

| # | Ad ve metin | Koşul | Tutmazsa | Dayandığı sistem | İş |
|---|---|---|---|---|---|
| 5 | **Karşı Hancı** · "Yolun karşısına bir han açtım. Bakalım bu hafta kim daha çok bira satacak." | Geçen haftadan %15 çok bira sat; üst sınır tavernanın satabileceğinin %85'i | Gelecek hafta 1 sipariş yuvası eksik (en az 1 kalır) | `week_stats.beers`, `batch_size()` | O |
| 6 | **Gece Kervanı** · "Akşam geçeceğiz, durmayız. Kaç çuval hazır edersin?" | Oyuncu miktarı baştan söyler (az / orta / çok). Mal yalnız haftanın son 45 sn'sinde, bir kerede verilir | O akşam kervan boş geçer, gelecek hafta sipariş ödülleri %15 düşük | kaynak kasası, `week_progress()` | O |
| 7 | **Nadas Haftası** · "Toprak da yorulur, adam da. Birine bir hafta izin ver." | Misafirin söylediği meslek (stoğu en az olan) hafta sonuna kadar çalışmaz | Vazgeçersen hatır yok; asıl bedel o haftanın üretimi | işçi `assigned_job` | O |

- 5: bira şölene veya siparişe mi, satışa mı? Üst sınır şart: kullanıcının 369 biralık haftası, sv.6 tavernanın kabaca 400 biralık sınırına zaten yakın.
- 6: "çok" seçeneği 3 hatır verir. Mal türü baştan bellidir, bu yüzden hafta boyunca harcamamak gerekir.
- 7: tutarsa ayrıca o türden **bir kaynak hücresi kalıcı eklenir** (boş çime). Tek riskli iş ki haritayı da değiştirir; en çok 3 kez sunulur.

### Köyü değiştiren (birer kez, süresiz)

| # | Ad ve metin | Koşul | Köyde ne kalır | Küçük kalıcı etki | Sonra neye bağlanır | İş |
|---|---|---|---|---|---|---|
| 8 | **Taş Yol** · "Çamurdan bıktım. Kapına kadar bir yol olsa her hafta gelirim." | Tavernadan seçilen bir yapıya kesintisiz yol; hücre başına 20 taş. Yol hücresine yapı kurulmaz | Oyuncunun çizdiği taş yol; misafirler oradan yürür | yok, görünüş | Şehir sokakları | B |
| 9 | **Yerleşen Aileler** · "Üç aileyiz, yan yana ev arıyoruz." | Birbirine komşu 3 boş hücreye 3 ev; ev başına 150 odun, 60 taş | Bacası tüten üç ev | Her ev işçi bedeli hesabından 1 işçi düşer | Mahalle, nüfus | B |
| 10 | **Pazar Yeri** · "Dört malın dördünü de bulsam tezgâhı buraya kurarım." | Bira, buğday, odun ve taş siparişlerinden en az birer tane teslim; sonra yer seç | Tezgâh, tente, bekleyen satıcı | Pazar kurulunca bir ürünü öne çıkar: o ürünün siparişi daha sık gelir | Şehir meydanı, ticaret | B |
| 11 | **Gözcü Kulesi** · "Sisin ardında ışıklar gördüm. Birinin bakması lazım." | Sise komşu boş hücreye kule: 200 odun, 80 taş; sonra çevresinden 2 bölge aç | Akşam ateşi yanan kule | Kulenin 2 hücre çevresindeki izler görünür | Komşu köyler, duvar | B |
| 12 | **Yaralı Şövalye** · "Kılıcımı satmam ama bir yatağa ve sıcak biraya ihtiyacım var." | Üç hafta sonunda da kasada 30 bira ayır; kaçan hafta sayacı sıfırlamaz | Taverna yanında çadır ve sancak; iyileşince dolaşan şövalye | yok, görünüş | Ordunun ilk komutanı | B |

**Sıra:** önce 8, sonra 9; ardından 10, 11, 12 rastgele. Yol en ucuz ve en görünür olandır, evler ona bağlanır.
**Boş hücreler:** başlangıçta 48 boş hücrenin çok azı kullanılıyor (`genisleme.md`). 8-11 bu alana iş verir.
**12:** hafta özetinden önce 30 bira otomatik düşer; şölen birasından sonra gelir, kart bunu yazar.

## Yön süzgeci

"Tavernadan beslenmeli ve tavernaya dönmeli": bütün istekleri tavernanın misafiri verir; 1, 5, 6, 10 ve 12 bira, sipariş veya kasadan beslenir. 11 en zayıf bağdır; ordu gelene kadar beklemesi düşünülebilir.
Taverna içi (0.6) gelince üç misafir kapıda değil masalarda oturur; kural aynı kalır.

## Yapım notları (onaydan sonra)

- **0.5 kapsamında değil** (`v05_sozlesme.md`). Misafir sıklığı ayrı konudur; görev misafirleri `spawn_guest` sayımına girmez.
- **Kayıt:** `quest`, `quest_offers`, `quest_progress`, `quests_done`, `favors`, `village` (`[{id, x, y}]`), hepsi `data.get(ad, varsayılan)`. Hedefleri bitmiş eski kayıtta görevler ilk yeni hafta başında başlar. Teklifler kaydedilir; kapat-aç yenisini çektirmez.
- **Yer kontrolü:** `is_tile_free()` yalnız kaynak, yapı ve tavernaya bakıyor; `village` nesneleri de eklenmeli.
- **Modeller:** yeni gerekenler ev, tezgâh, gözcü kulesi, çadır, şövalye, kamp. `tile_path.glb` var ama düz bir parça; dönüş ve kavşak parçaları gerekir. Üç misafir modeli hazır.
- **Önerilen dilimler:** (A) misafir kartı, hatır, 1, 2, 5: yeni model istemez, fikrin tutup tutmadığı burada denenir. (B) 8 ve 9: köy ilk kez değişir. (C) 3, 4, 6, 7, 10. (D) 11 ve 12, ordu tasarımıyla birlikte.
- **Ölçülecekler:** üç bot profilinde 1, 5 ve 6'nın tutma oranı; evlerin işçi bedeline etkisi; pazarın sipariş gelirine etkisi. 9 ve 10 dengeyi %25'ten çok oynatırsa yeniden kullanıcıya sorulur.

## Kabul ölçütleri (A dilimi)

1. Misafirler oyunu durdurmaz; hiç tıklamayan oyuncu hiçbir şey kaybetmez.
2. Hafta sonunda eskisine göre fazladan ekran çıkmaz.
3. Görev sonucu bir kez işlenir; özet açıkken kaydet-yükle hatırı değiştirmez.
4. Hatır 3'ü aşmaz, 0 iken "Yeniden çek" pasiftir.
5. Alanları olmayan eski kayıt hatasız açılır.

## Zayıf yanlar

- 2'de oyuncu yalnız riski seçer, sonra bekler. Kolay ve kısa olduğu için duruyor; ilk çıkarılacak görev budur.
- Şölen, avantaj ve görev aynı haftada fazla gelebilir. A dilimi gerçek oyunda denenmeden B'ye geçilmemeli.
- Hatır yeni bir sayaçtır. İstenmezse kolay ve riskli işlerin ödülü "sonraki şölen bedeli %10 / %20 düşük" olabilir.
