# Nerede kaldık (23 Aralık 2026)

Bu belge, işi başka bilgisayarda (Mac) sürdürmek için yazıldı. Claude'un belleği ve sohbet geçmişi bilgisayarda kalır, depoyla gelmez; gereken her şey burada ve `studio/` içindedir.

## Durum
- **Yayında: 0.5.1** (etiket `v0.5.1`). Misafir görevleri, hatır, konuşan müşteriler.
- **Sürüyor: 0.6.0, tavernanın içi.** Kod oyuna bağlı: gir/çık, salonu büyüt, üç masa, sıcak/kuytu, geri al, kayıt. Sözleşme `tasarim/v06_sozlesme.md`.
  - Kuytu masa ödülü ×0,75 yapıldı (`QUIET_PAY`). Tam ödülde usta bot hedefleri 793 yerine 281 sn'de bitiriyordu.
  - Sıcak masa ×2 (kullanıcı onayı). 24 haftalık ölçüm sonucu: oturmuş gelir döşemeyenle aynı (19-24. hafta −%2 ±4), kabul edildi. Hepsi sıcak düzende buğday bitebilir; çare buğdaya işçi.
  - Kalan: sürüm paketi, kullanıcının oynaması. Kullanıcı 24 Aralık'ta yorumladı, 0.6.1 başladı. **Oyun ~/Projects/hex-tavern içinden açılır; ~/Downloads/hex-tavern-main eski zip.**
  - 24 Aralık'ta eklendi: ses paketi ve içerinin canlılığı (`KARARLAR.md`). Sonra müzik ve gündüz/akşam düzeni (`GameManager.EVENING`, `tests/test_aksam.gd`). Kullanıcının müzik ve tempo yorumu bekleniyor.
- **Trailer eleştirisinden kalan:** yeni trailer (30-40 sn; buğday, bira, altın, büyüyen salon zinciri; savaş kararı çıkana dek savaşsız), kararların sonucunu daha görünür yapmak.
- **0.6.1 kodu bitti:** süsler, duvar süsleri, odalar, yatak (süs), fıçı istifi, büyük ve taşınır ocak, avize, nişan ve kupa. **Kalan:** kullanıcının oynaması, sürüm paketi.
- **0.6.2 kodu bitti:** sahne, ozan, zar masası, şen masa, haftanın eli (`test_eglence.gd`, bot `DOSEME=sen`), görev misafirleri ve sözler içeride (`test_ic_misafir.gd`). **Kalan:** kullanıcının oynaması, sürüm paketi. İçeride hız sınıra yakın (95, sınır 90): yeni ışık eklerken ölç.
- **24 Aralık, yeni yön onaylandı:** `tasarim/menu_ve_garson.md` (menü, yalnız siparişle satış, garson, balık/av). **0.6.3 kodu bitti:** işçi menüsü ve iş değiştirme, eşya açıklamaları, yatakta gece misafiri (`tests/test_isciler.gd`). Kullanıcı savaş denemesine henüz girmedi.
- **0.7.0 kodu bitti:** menü tahtası (`menu_ui.gd`), bira yalnız masa siparişiyle satılır, garson, göl ve av yeri, balıkçı ve avcı, konfor, haftalık tüccar (`trader_ui.gd`), masaların üstünde tıklanır fiş (`tests/test_menu.gd`). **Kalan:** kullanıcının oynaması, sürüm paketi.
- **0.7.1 kodu bitti:** bağ (haritada asma izi), bağcı, üzüm; kilerdeki fıçı istifi üzümü şaraba çevirir, menüde dördüncü yer sv.4 (`GameManager` ŞARAP bölümü, `tests/test_menu.gd`). Bot şarabı yalnız `ODA=1` ile dener, `SARAPSIZ=1` kapatır. **Kalan:** kullanıcının oynaması, sürüm paketi.
- **0.8.0 kodu bitti, şehrin ilk dilimi Köy:** ilk hedefler bitince itibar plakasında "Köy" düğmesi (`village_ui.gd`), yapı rafında ikinci sıra (taş yol, ev), kuruluş şöleni. Yer kuralı `village.gd`, sayılar `GameManager` KÖY bölümü, sınama `tests/test_koy.gd`; botta `KOYSUZ=1` kapatır. **Kalan:** kullanıcının oynaması, sürüm paketi.
- **0.8.1 kodu bitti, ikinci dilim Kasaba:** pazar (öne çıkan yemek), 150 biralık şölen, meydan, iki katlı evler, beş mahalleden ikisi, ekmek. Pazar ve şölen satırındaki "Biriktir" malı masalardan saklar. Sayılar `GameManager` KASABA bölümü, sınama `tests/test_kasaba.gd`; botta `KASABA=1 MAHALLE=bakers` bedava kasabayla mahalle ölçer. **Kalan:** kullanıcının oynaması, sürüm paketi.
- **0.8.2 kodu bitti, son dilim Şehir:** 14 ev, iki mahalle ve 300 biralık şölen; üçüncü mahalle, kapı, taş sokaklar, bir halka büyüyen harita. Sınama `tests/test_sehir.gd`; botta `KASABA=sehir` bedava şehir. **Kalan:** kullanıcının oynaması, sürüm paketi.
- **0.8.3 giriş ekranı** (`Scripts/UI/title_ui.gd`): açılışta gelir, oyunda "Ana menü" düğmesi ya da Esc açar. Testler ve `-s` betikleri görmez. Savaş denemesi de buradan açılır.
- **0.9.0 kodu bitti, ordunun ilk dilimi Taşkale:** kasabadan sonra elçi gelir (ticaret, meydan, yol parası), kışla, üç takım, bira = zar, meydan savaşı, yenilgi kuralı. Kural `Scripts/Managers/army.gd`, tahta `Scripts/UI/army_ui.gd`, sınama `tests/test_ordu.gd`; sefer meydana ağaç meta'sıyla gider gelir. Botta `ORDU=savas|baris|yok`. Kullanıcı 25 Aralık'ta denemeyi oynayıp "orduya geç" dedi. **Kalan:** kullanıcının oynaması, sürüm paketi.
- **0.9.1 kodu bitti, görevler ve zar:** misafirler iki haftada bir (`GameManager.QUEST_GAP`), üç yeni iş (`guest_lines.gd` TASKS), zar tablosu (`dice_ui.gd`). Sınama `tests/test_gorev_isleri.gd`. 
- **0.9.2 kodu bitti, misafir hikâyeleri:** üç kişi, üçer bölüm (`stories.gd`, `tests/test_hikaye.gd`; botta `HIKAYE=0` kapatır). Kalıcı kazançlar: Nazmi'nin haftalık ziyareti ve şapkası, bedava garson, kuleye sayı söyletme. **Kalan:** kullanıcının oynaması.
- **0.9.3 kodu bitti, üç komşu köy:** Kuruçay ve Yedikuyu, ziyafet, dostluk getirileri, köy flamaları, ikinci bitiş Dört Köy Sofrası (`week_ui.gd` `show_sofra`). Köyler `army.gd` VILLAGES; konuşulan köy `at`, dostluklar `bonds`. Botta `ORDU=ziyafet` hep ağırlar. **Kalan:** kullanıcının oynaması.
- **0.9.4 kodu bitti, surlar ve savunma:** kapıdan sonra ordu tahtasının "Surlar" sayfası (Şehir tahtasındaki kapı satırı da açar), üç kol, işçi geçitleri, elçiye "Gelin alın", yenilince mal ve çatlak kol. Yerler `village.gd` wall_edges, geçitler `world_view.gd` wall_openings, sınama `tests/test_ordu.gd`; botta `ORDU=savunma` (bot kapı kurmaz, sur ölçmez). **Kalan:** kullanıcının oynaması.
- **Sonra:** Windows denemesi, sürüm paketi, yeni trailer. **0.9.6:** hedef zinciri köyden sofraya sürer (`PATH`, `test_hedef_yolu`). **0.9.7:** mevsimler 1. dilim (`seasons.gd`, `weather.gd`, `test_mevsim`); **0.9.8:** dört mevsim olayı (`happenings.gd`). Mevsimler bitti; **0.9.9:** hanlar 1. dilim: ayrı kayıtlar, Hanlar ekranı, Borçlu Han (`inns.gd`, `inn_ui.gd`, `test_hanlar`; botta `HAN=borc`). `SAVE_PATH` artık seçili hana göre değişir. **0.9.10:** Dağ ve Liman (`tasarim/hanlar.md`); harita payları, çarpanlar ve tüccar fiyatı `inns.gd` LAND, HARVEST, prices; amaç tabelası `inn_ui.gd`. Hanlar bitti. **0.9.11:** şölen ve görev hedefleri 9. haftadan sonra son üç haftanın en iyisine bakar (`form`, `strength`), şölen malı o hafta toplanır (`feast_room`). Botta `DAVET=1|2|3`. Geç oyunu hep `yigan` ile ölç. **0.9.12:** Su Kemeri: `GameManager` BÜYÜK YAPILAR (WORKS, work), şantiye ekibi `main.assign_builders`, model aşaması meta "step"; `test_buyuk_yapi`, botta `KEMER=0` kapatır. 3. dilim (Kervansaray, Saat Kulesi) kullanıcı isteğiyle bekliyor: "şu an gerek yok fazlasına".

**0.13.1, sağ üst köşe:** Şölen kartı ve hanların tabelası "Hikâye" düğmesini, şölen kartı tabelanın "öde" düğmesini örtüyordu. Şimdi alt alta: Hikâye, şölen (`feast_ui.gd` `TOP`), tabela (`inn_ui.gd`). Test `test_sag_ust_kose`. 0.13.0 ilk kez Windows'ta denendi: testler, paket ve 11. hafta kaydı sorunsuz; tam ekran hızı ölçülmedi.

**0.13.0, Ezgi'nin ilk mesajından kalanlar:**
- Hikâye sayfası `Scripts/UI/chapters_ui.gd`: altı bölüm (Han + `PATH` bölümleri), şimdiki bölümün sözü, bitenler, kalanlar, misafir hikâyelerinin durumu. Sağ üstte "Hikâye" düğmesi; yeni bölümde bir kez kendiliğinden açılır (`stats.marks.bolum_N`), testte ve `-s` betiğinde açılmaz. Ödül ve kural yok.
- `guest_lines.gd` ve mevsim sözleri düz, tam cümle; teklif isteği söyler. `tasarim/misafir_metinleri.md` artık eski metin. Kayıtta bekleyen teklif eski sözüyle durur.
- Soldaki "Misafirler bekliyor" düğmesi kartı açar (`quest_ui.door`).
- Yapı eldeyken uygun yerdeki kaynağa iki tık: boşalt ve kur (`main.can_clear_for`, `clear_ask`).
- Köy tahtasında "Fazla yolları topla": sökülünce hiçbir yapıyı yolsuz bırakmayan yollar (`village.spare_roads`). Ezgi'nin kaydında 17 yolun 4'ü.
- **Kalan:** Ezgi'nin yeniden oynaması.

**0.12.4, ilk yeni oyuncunun takıldıkları (Ezgi, 17. hafta kaydı):**
- Düğmeler: köy tahtası her teslimatta satırlarını gizleyip gösteriyordu, basılı düğmenin tıklaması kayboluyordu (gerçek fareyle 31/60 -> 60/60). Satır artık gizlenmez; sipariş fişi basar basmaz çalışır. Kural: açık panelde düğmeyi gizleyip yeniden gösterme, silip kurma.
- Hata bildirimi sıra beklemez (`tips_ui.gd` notify).
- Misafir, yolcu ve tüccar kartı açıkken zaman durur, dışı kararır, dışına basınca kapanır (`main.read_time`, `is_reading`). Kart kapalıyken süreler ve hafta hızı aynı.
- Görev kartında önce koşul ve ödül, söz en altta. `PATH` ve köy tahtası düz cümleyle; tahtanın başında "Şehir olmak için: ..." satırı.
- Yer yoksa: `village.has_room`, `room_spots`, `no_room`; yer açma eline gelir, uygun kaynaklar çerçevelenir, açılınca yapı ele gelir (`main.room_for`).
- "Yeni oyun" eski kaydı `..._eski_haftaN_zaman.json` adıyla saklar; oyun içinden geri yükleme yok.

**0.12.3, tüccar büyür:** Sınır son üç haftanın en iyisinin %30'u, en az 100 (`GameManager.trader_limit`, `TRADER_SHARE`). Limanda sabit 100: o hanın amacı tüccara 6.000 altınlık satış. Kullanıcı kaydı: haftada ~400 yerine ~2.000 altın, toplam gelir +%4. Bot, 14 hafta, aynı üç koşu: gelir 166.005 -> 174.309 (+%5), tüccar 3.082 -> 6.814, tutan şölen 25/33 -> 25/32; gürültü büyük. Test `test_tuccar`, `test_hanlar`.

**Geç oyun taraması (0.12.2, kullanıcı kaydı, 33-35. hafta, hep aynı avantaj, her sipariş verilir):** haftalık altın kalabalık ~39.500, sabırlı ~35.000, misafir ~35.000, bereket ~30.700, ozan ~31.000 (itibar +38 yerine +76). Hediyeler katlanmıyor. Tüccar haftada en çok 100'er mal alıyor: ~400 altın, gelirin %1-2'si; oyuncuda 8.734 taş birikmiş. Çözüm 0.12.3. Fıçıcılar'ın fıçısı her hafta elle doluyor, oyuncu boş bırakmış; kendi dolması önerilebilir.

**0.12.2, hediyeler büyür:** Cömert bir misafir biten haftanın kazancının %15'i (en az 200), Ünlü bir ozan biten hafta kazanılan itibar kadar (en az 2) verir: `GameManager.perk_gift`, `perk_desc`. Önceki hediye `week_stats.gift` ile düşülür, katlanmaz. Bot, 14 hafta, aynı üç koşu (acemi 1-2, yigan 1), eski -> yeni: gelir 148.495 -> 166.005 (+%12; tek tek +%32, +%2, +%7), itibar toplamı 344 -> 353, tutan şölen 28/33 -> 25/33. Az koşu, gürültü büyük. Test `test_hediye_buyur`.

**0.12.1:** Açılıştaki "Yenilik" haberleri ipuçlarını bitirmiş oyuncuda görünmüyordu (`tips_ui.gd`: sıra kendi başlar, haber düşmez). Zarın Dili fişinde kule yerine zar.

**0.12.0, zar kulesi çıktı:** Kule, jetonlar, zar tablosu yok; zar yalnız oyuncu atınca (haftanın eli, Zarın Sözü, savaş). Karşılıklar ve ölçüm `tasarim/kule_cikisi.md`. Eski kayıt `GameManager.RULES` (12) ile tanınır: jeton altını bir kez geri ödenir, hedef sırası kayar, süren şölen küçülür. Rıza'nın atışı `throw_quest`, haftanın eli `interior.hand_tries`, hikâye `stories.on_hand`. Kule modeli ve `token_art.gd` duruyor (deneme sahnesi, görev resmi). Test `test_kule_cikisi`. Yukarıdaki eski notlarda geçen `dice_ui.gd` ve "kuleye sayı söyletme" artık yok. **Kalan:** kullanıcının oynaması.

**0.11.2, son kutlama:** Bütün hedefler bitince hafta sonunda bir kez "Mahzenden çatıya" ekranı gelir (`GameManager.house_due`, `week_ui.gd` `show_house`, `stats.marks.han_tamam`). Ödül yok. Ekran kartı yükü (gizli pencere, 3600x2074, kullanıcı kaydı): zemin 14,2 ms, üst kat 12,2, çatı 11,7, mahzen 11,0; gerçek tam ekran fps ölçülmedi. Test `test_han_tamam`.

**0.11.1, kat hedefleri:** `GameManager.PATH` sonunda "Katlar" bölümü, 8 hedef (misafir odası, üst kat, kiler, mahzen, 3 haftalık şarap, üst katın 5 yeri, çatı, 4 konak misafiri). Ödül yok. Paneldeki Aç düğmesi ilgili kata götürür (`interior_ui.gd` `visit`). Şarap ve konak hedefi `stats.marks` ile kalıcı. Test `test_hedef_yolu`. **Kalan:** kullanıcının oynaması; `tasarim/katlar.md` dilimleri bitti.

**0.11.0, çatı katı ve mahzen:** Kural `interior.gd` `FLOOR` (1 üst kat, 2 çatı, -1 mahzen; `built`, `annex`, `raise(n)`, `annex_plots(n)`), yıllanan fıçı `VAT`, `vats`, `fill_vat`, `open_vat`. Görünüm `interior_view.gd` `level`, `_stairs`; arayüz `climb(kat)`, `_card_floor`, `_show_vats`. Test `test_cati_mahzen`, botta `KATSIZ=2` yalnız üst katı bırakır. Bot 40 haftada bu katlara yetişmiyor; denge kullanıcı kaydında ölçüldü (`tasarim/katlar.md`). 

**0.10.1, geniş salon:** Yerler her katta ve odada %25 genişledi, eşya aynı boyda: masalar arasında yol var. Tek ayar `interior_shell.gd` `AIR`; kural ve kayıt değişmedi. İçeride WASD/oklar gezdirir (`interior_view.gd` `walk`), giriş yakınlığı `HOME`; Döşe açılınca hepsi sığar. Test `test_genis_salon`. Tam ekran 78 fps, gezerken 72.

**0.10.0, üst kat:** Kasabada, misafir odası tamamsa Odalar sekmesinden çıkılır (6.000 altın, bir hafta). Kural `interior.gd` "üst kat" bölümü (`LOFT`, `LODGE`, `morning`), aynı ızgarada x >= 15 olan ayrı ada; çizim `interior_view.gd` (`upper`, `_stairs`), kat düğmesi `interior_ui.gd` `climb`. Test `test_kat`; botta `KATSIZ=1` kapatır. Ölçüm (kullanıcı kaydı, 2 tohum): dolu kat 4.600 altın/hafta, haftalık ~19.000 gelirin %24'ü; toplam bedel ~44.000. Bot 34 haftada kata yalnız bir tohumda (31. hafta) çıktı. Tam ekran 74 fps zemin, 80 fps üst kat. Süre: `stats.real_time` ve `stats.marks` (dönüm -> hafta, sn). **Kalan:** kullanıcının oynaması; sonra dilim 2, çatı katı ve mahzen (`tasarim/katlar.md`).

**Tanıtım videosu (29 Aralık):** `art-src/tanitim/cek.sh <kayıt klasörü> <çalışma> <çıktı.mp4> [sahneler | kurgu]` dokuz sahneyi oyundan çeker, birleştirir (Mac, ~2 dk, ffmpeg). Yazılar ve sahneler `cekim.gd`. Çıktı `art/tanitim/` içinde, git'e girmez. Eleştirideki üç bağ sırayla görünür: buğday, bira, altın, büyüme; zar kararı; dostun sancağı.

**0.9.17:** Balta, kazma, orak, inşaat, para, zar ve kadeh sesleri Kenney kayıtları (CC0, `Assets/Audio/Kenney/`, `art-src/kenney_sfx.py`). Seçim `Scripts/FX/sfx.gd` içinde; bir sesi eskisine döndürmek için `NEW`'den satırını sil, hepsini eski dinlemek için `ESKI_SES=1`. Eski dosyalar duruyor. Oyuncu oynayıp onayladı. Tanıtım videosu hâlâ eski seslerle (0.9.16); yenilemeyi şimdilik istemedi. Uğultu, gülme, ocak ve müzik bizim.

**0.9.16:** Kışın yapıların, surların ve kayaların üstü karlı (`snowy.gdshader`; `mat_built`, `mat_rock`; zar kulesi bilerek hariç). İşçi geçidi saçaklı kapı oldu (`sur_gecit`), sur çizgisi kopmuyor. Değirmenin altı şehirde taş (0.9.14'te tür adı yanlıştı: `building_mill`).

**0.9.15:** Avlu masası %35 az öder (`interior.WING_PAY`, `seat_pay`). Ölçüm (kullanıcı kaydı, 1 hafta, 3 tohum): 10 masa ort. +19.482, 14 masa +22.910 altın; artış %29'dan %18'e indi.

**0.9.14:** Mevsimli zemin (`season_palette.gd`: paletin yeşilleri kayar, `mat_land`; arka manzara `season_back.gdshader`). Arazi açma (`main.clearing`, `cleared` kayıtta, 250 + 50/adet altın, tür başına en az 1-2 kalır). Salonun avlu kanadı (`interior.WING`, 4 hücre, 4.000-16.000 altın; seviye vermez). Şehirde sokak taşı sıcak, işlikler de döşeli. Test: `test_buyume`. Ölçüm (kullanıcı kaydı, 1 hafta, 2 tohum): 10 masa 318 servis, 14 masa 443; altın +%29. Bot (`yigan`) kanadı almadı. Tam ekran 67-74 fps.

**0.9.13:** Hız. M3, tam ekran 3600x2260, kullanıcı kaydı: 42 -> 73 fps. 3D en çok 1440 satır (`world_view.fit_scale`), saydam 2D zemin çizilmez (`visibility_layer = 0`), `grade.gdshader` mipmap üretmez. Darboğaz piksel sayısı; betikler kare başına 1 ms altında. Kalan yük: 2D ~8 ms, gölge ~3 ms. **0.9.5:** kalkan bir cephede sancağı savaş boyunca bir kez tutar (kullanıcı kararı); 18 gücündeki sefer sert gelirse sayı düşürülür. Dilim 1'den ertelenen: şövalye, "meydan daveti gelmesin" ayarı, içeride oturan elçi, heyet ve gönüllüler, köylere özel meydan arkası.
- **Yanıtsız, yapma:** duraklat/2x hız, boş tıkta yürüyen oduncu, Harabe.

## Kullanıcının tercihleri
- Büyük kararlar dışında sormadan ilerle. Boş uzmana onaylı yol haritasından iş ver, iş uydurma.
- Görselleri kendin render al, kendin incele; tek tek onaylatma. Low-poly ve detaylı.
- Arayüz tavernadan eşya gibi dursun, hazır yapay zekâ görünümü olmasın (`tasarim/arayuz_yonu.md`).
- Oyun denemeleri sessiz ve ikinci ekranda açılır. Mac tek ekranlıysa `EKRAN=0`; hangisini istediğini sor.
- Godot dışa aktarma paketi istenmedi, yeniden sorma.
- Yeni renk, dış varlık, indirme, silme, %25'i aşan denge değişikliği: önce sor.

## Mac kurulumu
1. Godot **4.8** → `/Applications/Godot-4.8.app` (yoksa `Godot.app`'e bakılır), Blender **5.2** → `/Applications/Blender.app`. Başka yerdeyse `GODOT` ve `BLENDER` değişkenleriyle göster. Projede `.blend` olduğu için Blender olmadan komut satırından içe aktarma çalışmaz.
2. `brew install bash coreutils node` (Mac'in kendi bash'i bu betikler için eski).
3. Depoyu klonla, Godot'da `project.godot`'u aç, ilk içe aktarmayı bekle. Oynamak: F5.
4. `git config core.hooksPath tools/hooks` : her kayıttan önce testleri koşar.
5. Sınama: `bash tools/ci/ci.sh`. 24 Aralık 2026'da Mac'te (M3) yeşil: hızlı CI, denge botu, görüntüler (`EKRAN=0`). `release.sh` Mac'te denenmedi.

- `.mcp.json` içindeki Blender yolu Windows'undur; dosyayı değiştirme. Mac'te yerel kapsamda ekle: `claude mcp add --scope local blender -- <blender-mcp yolu>`.
- Oyun kaydı depoda değildir. Windows: `%APPDATA%/Godot/app_userdata/`, Mac: `~/Library/Application Support/Godot/app_userdata/`. Oradaki `economy_save_v1.json` taşınırsa oyun kaldığı yerden sürer.
- Tanıtım videosu (25 MB) ve sürüm paketleri depoda yok; videonun betikleri `studio/tanitim/` içinde.

## İki bilgisayar
Başlarken `git pull`, bırakırken kaydet ve `git push`. İki yerde aynı anda çalışma. Windows'taki klasör OneDrive'dadır, git verisi `C:/Users/User/hextavern-repo.git` içindedir: klasörü OneDrive üzerinden Mac'te açma, klonla.
