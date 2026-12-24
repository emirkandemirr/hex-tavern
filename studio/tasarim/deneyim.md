# Oyuncu deneyimi: ilk 10 dakika

Yazan: tasarim-deneyim, 2026-12-22. Oyun oynanmadı ve çalıştırılmadı. Dayanak: kod ve iki önizleme görüntüsü. Satır numaraları bu tarihteki koda aittir.
**[V]** = varsayım, koddan veya görüntüden kesinleştirilemedi. Süreler işçi hızı (100 px/sn) ve sahne konumlarından hesaplandı, ölçülmedi.

## (a) İlk 10 dakikanın yürüyüşü

| Zaman | Ne oluyor, oyuncu ne görüyor | Ne anlamıyor |
|---|---|---|
| 0:00 | 500 altın, 3 işçi kendiliğinden çalışıyor, "Hedef 1/8: 5 işçi çalıştır (3/5)". Karşılama metni yok (`main.gd:154-186`). | Ne yaptığını, tavernanın buğdayı bira yapıp sattığını. Bu bilgi hiçbir metinde yok. |
| 0:02 | Zar kulesi 2-4 sn'de bir zar atıyor ve hep ses çıkarıyor (`dice_tower.gd:10`, `main.gd:56`). Jeton yokken atışın hiçbir etkisi yok. Sonuç yazısı kulenin altında, boş çimde duruyor (öğle görüntüsündeki "?"). | Ses ve sayı neyi anlatıyor? |
| 0:04 | İlk sipariş sessizce gelir (`GameManager.gd:125`, `159`). | İtibar ne, "sipariş yuvası" ne, süre dolunca ne olur? |
| 0:05 | Merakla haritaya tıklar. Boş zemine tıklarsa kırmızı oduncu işini bırakıp oraya yürür (`main.gd:259-263`). Sisli hex'e tıklarsa **100 altın onaysız gider** (`main.gd:242-243`). | Neden o işçi? Altınım nereye gitti? |
| 0:10 | "Çiftçi Al (1)" görür. Sayı mevcut işçi, ama fiyat gibi okunuyor; gerçek fiyat 50 altın hiçbir yerde yok (`main.gd:581`, `643-647`). | Fiyatı. |
| 0:12 | Satın alır. Ses yok, haritada bir şey yok: işçi (0, 50)'de, **başlangıç görüş alanının solunda, ekran dışında** doğar (`main.gd:589`). Kaynağa varması 6-10 sn. | "Aldım mı?" Tekrar basabilir. |
| 0:20 | İlk 4 buğday, ilk bira, +10 altın. İlk sipariş biraysa (%40) bira **satılmaz, ayrılır** (`tavern.gd:137`); altın gelmez, sebep yazmaz. | Bira birikiyor, neden para yok? |
| 0:15-0:45 | "Demirci kur": 10 taş + 10 odun gerekir. İşçi seferde 1 taşır, en yakın ağaç ve taş gidiş-dönüş 4 sn. **Yaklaşık 30 sn boş bekleme.** | Demirci nereden kurulur? Çekiç düğmesinin adı ve ipucu yok. Demirci ne işe yarar? Yazmıyor. |
| 0:45 | Demirci seçer, menü kapanır, hayalet belirir. İptalin sağ tık olduğu yazmaz (`main.gd:197-207`). Dolu yere tıklarsa sadece konsola "Yer dolu!" (`main.gd:227`). | Neden konmuyor, nasıl vazgeçerim? |
| 1:00-2:00 | Değirmen + kereste: 160 altın, 25 odun, 25 taş. Tek taş ocağı 10 birimde tükenip 5 sn'de yenilenir (`tree.gd:75`). **İkinci bekleme, yaklaşık 1 dk.** | Ocağın neden soluklaştığı, madencinin neden durduğu. |
| 2:30 | Hafta biter, oyun aniden durur, özet açılır (`week_ui.gd:78-107`). Ses yok. Seçenekler arasında, henüz hiç görmediği jetonları güçlendiren "Bereketli zarlar" olabilir. | Avantajın bir hafta sürdüğü, jetonun ne olduğu. |
| 2:30-4:00 | 3 jeton: 60+90+120 = 270 altın. Açıklama yalnız düğmenin ipucunda (`main.gd:280`). Sayı rastgele. | 8 iyi mi, 2 kötü mü? Noktalar ne? |
| ~4:00 | "10 bira sat" çoğunlukla zaten dolmuştur; hedef kendi kendine atlar, yalnız kısa çan çalar (`GameManager.gd:198-204`) [V]. | Neyi başardığı. |
| 4:00-10:00 | "5 bölge aç" toplam 1000 altın. Altın biriktirme dışında yeni bilgi veya karar gelmez. **En uzun boşluk** [V: süre gelire bağlı]. | Bölge açınca ne çıkacağı; %34 boş çıkabildiği (`main.gd:108-113`). |
| ≥10:00 | 3000 altından sonra "TEBRİKLER" paneli çıkar ve **kapatılamaz** (`main.gd:865`); her kaynak değişiminde yeniden açılır, haritanın ortasını ve oradaki tıklamaları kapatır. | Oyun bitti mi, sürüyor mu? |

## (b) En önemli 10 sorun

1. **"Yeni oyun" onaysız kaydı siler** (`main.gd:873-875`) ve "Ses" düğmesinin hemen üstündedir. Tek yanlış tık bütün ilerlemeyi götürür.
2. **İşçi almak belirsiz ve tepkisiz:** fiyat yazmıyor, ses yok, işçi ekran dışında doğuyor. Oyunun ilk eylemi bu.
3. **Temel zincir anlatılmıyor:** buğday → bira → altın, bina etkileri, çekiç = yapı menüsü. Hedef "ne"yi söylüyor, "nasıl"ı söylemiyor.
4. **Bitiş paneli kapatılamıyor.**
5. **Başarısız eylemin nedeni ekrana yazılmıyor:** "Yer dolu", "Yetersiz kaynak", "sınıra ulaşıldı" yalnız `print` (`main.gd:227, 429, 436, 475, 595`). Sınıra ulaşan bina hâlâ maliyet gösteriyor.
6. **Sipariş ve itibar sessiz:** yeni sipariş, kaçan sipariş ve itibar kaybı bildirilmiyor; bira ayrıldığı yazmıyor.
7. **Yazılar küçük:** 16-18 punto, varsayılan 1280x720 pencerede (`project.godot`) yaklaşık 11-12 piksele iner. Pasif "Teslim" yazısının kontrastı yaklaşık **1,9:1** (hedef en az 4,5:1). Krem/ahşap 9,5:1, sorun yok.
8. **Çekiç düğmesinin görünmez alanı:** 365x361 px'lik kutunun yalnız ~198x201'i dolu. Menü açıkken Zar jetonu düğmesinin sağ ~83 px'i çekicin altında kalır; oraya tıklayan jeton almak yerine menüyü kapatır. Hesapla bulundu, tıklanarak denenmedi [V].
9. **Sayılar anlamsız veya İngilizce:** yüzen yazılar "+2 wood" (`worker.gd:121`, `resource_token.gd:52`), jeton olasılığı ve stok/istek oranı yok. Avantaj açıklaması `Label` ipucunda; Label fareyi yok saydığı için görünmez (`week_ui.gd:58`).
10. **Yanlış tık bedeli:** sis hex'i tek tıkla para harcar, elde jeton varken bile (`main.gd:242`, jeton kontrolünden önce). Yük taşıyan oduncu yönlendirilirse yükü kaybolur (`worker.gd:97-98` üzerine yazar).

## (c) Onay gerektirmeyen şartname

Koordinatlar 1920x1080 arayüz birimidir. Yalnız mevcut `UIStyle` renkleri kullanılır. Mekanik, fiyat ve denge değişmez. `kod-sistem` = `main.gd`, `Scripts/Managers`, `Scripts/WorkerScr`, `Scenes`; `kod-gorunum` = `Scripts/UI`.

### Ortak arayüz (önce bu, iki rol buna bağlanır)
`Scripts/UI/tips_ui.gd` (yeni, kod-gorunum), `extends Control`, düğüm adı `Tips`, `CanvasLayer` altında, fareyi yok sayar:
- `notify(metin: String, tur := "bilgi")`: kısa bildirim. `tur`: `bilgi`, `iyi` (GOLD_LIGHT yazı), `hata` (CREAM yazı, başında "! ").
- `tip(id: String)`: C2 tablosundaki ipucunu, `GameManager.tips_seen` içinde yoksa bir kez gösterir.
- Panel: x 610, y 232, genişlik 700, yazı 22, satır kaydırma açık. Bildirim 3 sn, ipucu 12 sn. 0,2 sn belirme/kaybolma. Sırada en çok 3 öğe; aynı metin arka arkaya eklenmez. Bildirim ipucunun önüne geçer.

`GameManager.gd` (kod-sistem): `var tips_seen := {}`; `save_game`'e eklenir, `data.get("tips_seen", {})` ile okunur, `reset_game`'de boşalır. Eski kayıtta (`has_save()` ve anahtar yok) bütün ipuçları görülmüş sayılır.
**Kabul:** testte aynı `tip(id)` iki kez çağrılınca bir kez görünür; anahtarı olmayan eski kayıt hatasız açılır.

### C1. "Yeni oyun" onayı (kod-sistem, `main.gd`)
Düğme doğrudan silmez; ortada 640 px genişlikte panel açar ve oyunu duraklatır (panel `PROCESS_MODE_ALWAYS`).
- Başlık (28): "Yeni oyuna başlansın mı?" Metin (22): "Şu anki tavernan ve bütün ilerlemen silinir. Bu geri alınamaz."
- Düğmeler (20, 260x64): "Vazgeç" (solda), "Sil ve yeniden başla" (sağda). Esc = Vazgeç.
- Devam eden bir onay veya hafta özeti varken ikinci panel açılmaz; kapanışta önceki duraklatma durumu geri gelir.

**Kabul:** düğmeye basınca kayıt dosyası durur; yalnız ikinci düğme siler; Vazgeç'ten sonra kaynaklar aynıdır.

### C2. Hedefin "nasıl"ı ve ipuçları
**Hedef paneli** (kod-sistem; `GOALS`'a `how` alanı, `setup_goal_ui`'da ikinci etiket, 20 punto, genişlik 500, kaydırmalı). Sıra ve hedef sayıları aynı kalır.

| id | how |
|---|---|
| workers | Sol alttaki düğmelerden işçi al. Çiftçi buğday, oduncu odun, madenci taş getirir. |
| blacksmith | Sağ alttaki çekiçten yapı menüsünü aç. Demirci, işçilerin seferde taşıdığı yükü 1 artırır. |
| mills | Değirmen her buğday, kereste atölyesi her odun teslimatına 1 ekler. |
| tokens | Yapı menüsünden zar jetonu al, bir ağaca, tarlaya veya taş ocağına koy. |
| beer | Taverna 4 buğdaydan 1 bira yapar ve kendisi satar. Çiftçi sayısını artır. |
| orders | Soldaki siparişler süre dolmadan "Teslim" ister. Normal satıştan daha çok kazandırır. |
| expand | Haritanın kenarındaki sisli hex'lere tıkla. Altından kaynak çıkabilir. |
| gold | Altınını biriktir. Taverna yükseltmesi her biranın fiyatını artırır. |

**İpuçları** (metinler `tips_ui.gd`; tetikleyen çağrı parantezdeki rolde):

| id | Tetik | Metin |
|---|---|---|
| hosgeldin | Kayıtsız açılıştan 1 sn sonra (kod-sistem) | Tavernana hoş geldin! Çiftçiler buğday getirir, taverna biraya çevirip satar. |
| kamera | hosgeldin bitince (kod-gorunum) | Haritayı W A S D ile gez, fare tekerleğiyle yakınlaş. |
| siparis | İlk sipariş (kod-gorunum) | İlk müşterin sipariş verdi. Süresi dolmadan teslim et; kaçırırsan itibarın 1 düşer. |
| bira_ayrildi | İlk bira siparişi (kod-gorunum) | Siparişteki kadar bira satılmaz, müşteri için ayrılır. Fazlası satılmaya devam eder. |
| tukendi | İlk tükenen kaynak (kod-sistem: `tree.gd`) | Bu kaynak tükendi. 3 saniyede yenilenir, işçin bekleyip geri döner. |
| jeton | İlk jeton ele geçince (kod-sistem) | Jetonu bir kaynağa koy. Kule o sayıyı atınca bonus kazanırsın. Nokta ne kadar çoksa o kadar sık gelir. |
| hafta | `week_progress() >= 0.8`, 1. hafta (kod-gorunum) | Gün bitiyor. Akşam hesap görülecek ve gelecek hafta için bir avantaj seçeceksin. |

Hedef bitince `notify("Hedef tamam: " + metin, "iyi")`; birden çok hedef atlanırsa hepsi tek bildirimde (kod-gorunum, `goal_changed` ve önceki `goal_index` ile).
**Kabul:** 8 hedefin `how` metni panelden taşmaz (1280x720 görüntüde de); ipuçları panel üst üste bindirmez.

### C3. İşçi alma tepkisi (kod-sistem, `main.gd`)
- Düğme metni iki satır, 20 punto: "Çiftçi al · 50 altın" / "Çalışan: 2". Altın yetmezse öbür menü düğmeleri gibi soluk.
- `main.gd:589` ve `935`: doğma yeri taverna kapısı, `$WorldMap/Tavern.position + Vector2(0, 20)`. İşe varış süresi 6-10 sn'den 2-3,5 sn'ye iner; fiyat ve üretim hızı aynıdır.
- Satın alınca `play_sfx("build", -8.0)`, altın sayısı 0,25 sn'de 1,0 → 1,2 → 1,0 büyür. Yüklemede ses ve efekt yok.

**Kabul:** testte yeni işçi tavernanın 60 px yakınında; metin "50 altın" içerir; başlangıç kamerasında görünür (görüntü).

### C4. Hata nedenleri (kod-sistem, `main.gd`)
`print` yerine `play_sfx("error")` + `notify(..., "hata")`. Aynı metin 1 sn içinde yinelenmez.
- Dolu hex: "Burası dolu. Boş bir hex seç." Harita dışı: "Buraya yapı kurulamaz."
- Kaynak eksik: "Yetersiz kaynak: 20 altın ve 5 taş daha gerekli." (yalnız eksikler). Sis: "Bu bölge için 40 altın daha gerekli."
- Sınır: düğmede maliyet yerine "En çok 3 · tamam" (sayı ilgili sabitten); tıklanırsa "Bu yapıdan daha fazla kurulamaz."
- Yapı koyarken ipucu satırı: "Sol tık: kur   •   Sağ tık veya Esc: vazgeç". Esc `cancel_building()` çağırır.

**Kabul:** her durum için testte bildirim metni doğrulanır; kaynak değişmez.

### C5. Bitiş paneli (kod-sistem, `main.gd:804-816`, `856-871`)
Düğme (20, 260x56): "Oynamaya devam et". Panel oturumda bir kez açılır; kayıt zaten bitmişse açılışta hiç açılmaz. Metne eklenir: "Tavernan açık kalıyor, istediğin kadar sürdürebilirsin."
**Kabul:** kapattıktan sonra `add_resource` paneli yeniden açmaz.

### C6. Sipariş ve hafta (kod-gorunum: `orders_ui.gd`, `week_ui.gd`; sinyaller kod-sistem)
- `GameManager`'a `signal order_event(kind, order)`: `"new"`, `"failed"`. Yeni: `chime` -14 dB + kart 0,3 sn belirir. Kaçan: `error` -12 dB + `notify("Sipariş kaçtı: Bira x2. İtibar -1", "hata")`; itibar zaten 0 ise "İtibar -1" yazılmaz.
- Panel konumu (24, 300), kart yazısı 20: "Bira 1/2  →  54 altın" (elde/istenen; elde kısmı `resource_changed` ile güncellenir). Çubuğun sağında kalan süre "42 sn", 18 punto. Son 20 sn'de süre yazısı GOLD_LIGHT.
- Başlık: "İtibar 2   •   10 olunca ikinci müşteri" (10-19: "20 olunca üçüncü müşteri"; 20+: yalnız "İtibar 23"). Boş durum: "Yeni müşteri yolda…", 20 punto, saydamlık yok.
- Pasif "Teslim": modulate 0,5 kalkar, `font_disabled_color` CREAM, %80; zemin gri kalır (`ui_style.gd`).
- `orders_ui.gd:54`: üst sınır sabit 100; "Sabırlı müşteriler"de süre 150 olduğundan çubuk 50 sn dolu görünür. Siparişe `total` eklenir (kod-sistem; eski kayıtta `maxf(100, left)`).
- Avantaj ipucu Label yerine `hud` paneline; HUD ikinci satırda 18 punto açıklama gösterir. Özet metni: "Gelecek hafta için bir avantaj seç. Bir hafta sürer; hediyeler hemen gelir." Avantaj düğmeleri 20 punto, 240x120, panel 800.
- Özet açılırken `chime`. Duraklatmada çalması için `setup_audio` oynatıcıları `PROCESS_MODE_ALWAYS` olur (kod-sistem).

**Kabul:** itibar 0'da kaçan sipariş "-1" yazmaz; 3 kart işçi düğmelerine (y 822) değmez; "Teslim" kontrastı ≥ 4,5:1.

### C7. Yapı menüsü düzeni (kod-sistem, `main.gd:447-526`, `739-785`)
- Çekiç: `cropped_texture(..., 200)`; sağ alt köşeye göre sol -224, üst -232, sağ -24, alt -32. İpucu: "Yapı menüsü".
- 5 düğme 264x98, 18 punto; satırlar ad / altın / öbür maliyetler. Kutu x 312-1672, panel x 304-1680, y aynı (açıkken 954-1080).
- Menü açıkken üstünde bilgi şeridi: x 304, y 892, 1376x54, 22 punto. Fare düğmedeyken etkiyi yazar, boşken "Bir yapının üstüne gel, ne işe yaradığını gör."
  - Demirci: "İşçiler seferde 1 fazla yük taşır. Kurulu: 1/3" · Değirmen: "Her buğday teslimatına +1. Kurulu: 0/2" · Kereste: "Her odun teslimatına +1. Kurulu: 0/2"
  - Taverna: "Bira fiyatı 10 → 13 altın, turda işlenen bira 2 → 3" (değerler koddan) · Jeton: "Rastgele sayılı jeton. Kule o sayıyı atınca kaynaktan +6. Alınan: 0/10"

**Kabul:** jeton düğmesinin sağ kenarına (5 px içeri) yapılan benzetilmiş tık jeton alır; düğme ve çekiç kutuları kesişmez; metin taşmaz.

### C8. Kaynak çubuğu ve yazı boyu (kod-sistem, `main.gd:739-785`)
- 5 sayı aynı ölçek, taban çizgisi ve 40 px görünen boyda; ikonun sağından başlar. Şu an her etiketin sahne ölçeği farklı ve bira sayısı çerçeveye değiyor. Dört basamak sığmalı.
- İkon ipuçları: "Taş", "Odun", "Buğday: 4 tanesi 1 bira eder", "Altın", "Bira: siparişe ayrılmayanı kendiliğinden satılır".
- Genel kural: okunması gereken hiçbir yazı 18 puntonun altında olmaz; açıklama metni en az 20.

**Kabul:** bütün kaynaklar 9999 iken sayılar ikona ve çerçeveye değmez (görüntü).

### C9. Zar, jeton ve yüzen yazılar (kod-sistem: `Scenes/`, `worker.gd`, `main.gd`)
- Yüzen yazılar Türkçe: "+2 odun", "+1 buğday", "+1 taş"; 22 punto. `worker.gd:179` konumu ağaca eklemeden önce atıyor; WorldMap kayması (-53, 134) yüzünden yazı işçinin uzağında çıkıyor olabilir [V]. Önce `add_child`, sonra işçi Sprite2D'sinin 60 px üstü.
- Zar sonucu etiketi kulenin üstüne (Sprite2D merkezinin ~95 px üstü, yatayda ortalı), 28 punto, CREAM + kontur.
- Zar sesi: yerleşik jeton yoksa çalmaz; varsa -20 dB, eşleşmede -8 dB. Altın sesi en sık 1 sn'de bir çalar.
- Kaynağın üstünde ipucu: "Odun: 7/10". Jetonluysa "Jeton 8: yaklaşık 22 saniyede bir +6 odun. Sağ tık: geri al". Süre = 36 / nokta × `Timer.wait_time`; kazanç avantaj çarpanını içerir.
- İpucu satırı fareye yaklaşır: fare + (28, 28), 22 punto, ekran içinde kalır, arayüz üstündeyken gizli.
- Elde jeton veya yapı hayaleti varken sis tıklaması altın harcamaz; "Önce elindekini yerleştir." Bölge açılınca hex üstünde "-100 altın" yüzer; boş çıkarsa "Boş arazi: yapı kurabilirsin".
- Yük taşıyan işçi yönlendirilince hedefe varır, yeni hasattan önce yükünü tavernaya bırakır.

**Kabul:** testte yüzen yazıda "wood/wheat/stone" yok; elde jetonla sis tıklaması altını değiştirmez; yönlendirilen işçinin yükü kasaya girer.

### Uygulama sırası
1. C1, C5, C3 (veri kaybı ve ilk eylem). 2. Ortak arayüz, C4, C2. 3. C6, C7. 4. C8, C9.
`main.gd`'ye yalnız kod-sistem dokunur. Bütün işlerden sonra lider `tools/ci/ci.sh --full` koşar; `shots.gd`'ye açık menü ve 3 siparişli bir kare ile 1280x720 çekim eklenmesi önerilir.

## (d) Kullanıcı onayı isteyen büyük fikirler

1. **Hedef sırasını akışa göre yeniden kurmak:** önce "3 bira sat", sonra işçi, sipariş, demirci; "5 bölge" yerine kademeli "1 bölge", "3 bölge". İlk dakikada ilk kazancı kutlar, 4-10. dakika boşluğunu böler. Onay nedeni: oyun süresi değişir ve kayıttaki `goal_index` başka hedefe denk gelir; dönüşüm gerekir. **Önerim: evet, en değerlisi bu.**
2. **Duraklatma ve 2x hız düğmesi:** bekleme anlarını oyuncuya bırakır. Yeni kontrol ve ritim değişikliğidir; duraklatırken yapı kurulup kurulamayacağı da karardır.
3. **Tıklayınca yürüyen oduncuyu kaldırmak veya anlamlandırmak:** bugün tek bir işçi, işaretlenmeden, her boş tıkta işini bırakıyor. Seçenek A: boş zemin tıkı hiçbir şey yapmaz. Seçenek B: herhangi bir işçi seçilip yönlendirilir. Mekanik kaldırma veya ekleme olduğu için onay gerekir. Önerim: A.
