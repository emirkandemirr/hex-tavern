# Oyun döngüsü — tasarım notu (1. tur)

Hedef: topla → harca → büyü. Mevcut zincir: işçi al (altın) → kaynak topla → buğday → bira → altın.

## Bulunan eksikler
- **Taverna bira satmıyordu:** `stored_beer` hiç artmıyordu, bira `GameManager`'a gidiyordu; satış hep atlanıyordu → altın geliri yoktu. Düzeltildi: satış `GameManager.resources["beer"]`'dan.
- **Demirci işlevsizdi:** sadece 100 altına yerleşiyordu.
- Kaynak teslimi sessizdi (geri bildirim yok).

## Yapılanlar
| Bina | Maliyet | Etki |
|---|---|---|
| Demirci | 100 altın + 10 taş + 10 odun | Her demirci işçilerin bir seferde taşıdığını **+1** artırır (üst sınır 3 demirci). |
| Taverna (mevcut) | – | 5 buğday → 1 bira; her 3 sn 1 bira **10 altına** satılır. |
| Zar kulesi (mevcut) | – | Zar atar; sayı jetonları (number_token) eşleşince kaynak verir. |

- Teslimatta "+N kaynak" yüzen yazı çıkar.
- Bina butonlarında maliyet görünür, yetersizse kırmızı.

## Sonraki tur adayları
- Yeni bina: değirmen (buğday verimi), kereste atölyesi (odun verimi).
- Bitişik hücre bonusu, harita büyütme, kaydetme.

## 2. tur
| Bina | Maliyet | Etki |
|---|---|---|
| Değirmen | 80 altın + 15 odun + 10 taş | Her buğday teslimatına **+1** (en fazla 2 değirmen). |
| Kereste atölyesi | 80 altın + 15 taş + 10 odun | Her odun teslimatına **+1** (en fazla 2). |
- Sprite'lar KayKit windmill/lumbermill (`art-src/kaykit.py`), sahneler `Scenes/Buildings/Windmill.tscn`, `Lumbermill.tscn`.
- Bina tanımları `main.gd` içindeki `BUILDINGS` sözlüğünde; yeni bina eklemek için bir satır + `apply_building_effect` + `at_limit`.

## 3. tur — hedefler ve kayıt
- Hedefler (sırayla): 5 işçi → demirci → değirmen+kereste → 10 bira sat → 3000 altın. Sol üstte gösterilir, bitince tebrik yazısı. Tanımlar `GameManager.GOALS`.
- Kayıt: `user://economy_save_v1.json` (kaynaklar, bonuslar, hedef, istatistik, yerleştirilen binalar, işçi meslekleri). 10 sn'de bir, bina kurunca ve pencere kapanırken yazılır; açılışta yüklenir. "Yeni oyun" butonu kaydı siler.
- Not: aynı klasördeki eski `save.json` başka bir sürüme ait, dokunulmadı.
- Kaydedilmeyenler: kaynak düğümlerinin kalan miktarı, işçilerin konumu.

## 4. tur — denge
- Hızlandırılmış (10×) simülasyonda 3 çiftçi + 2 oduncu + 2 madenci ile deneme: işçiler kaynak tükenince **sonsuza kadar boşta kalıyordu** (bulunan hata) → artık 1,5 sn'de bir yeniden arıyor, yenilenen kaynağa dönüyor.
- Gelir düşüktü (ilk ölçümde ≈1 altın/sn): 5 buğday→1 bira ve 10 altın yerine **4 buğday → 1 bira, 15 altın**.
- Gözlem: odun hızla birikiyor (3 ağaç, tek kullanım yeri maliyetler) → ileride odun için yeni harcama gerekebilir.
- Ölçüm kaba: oyun süresini doğru ölçemedim (time_scale altında sayaç tutmadım), gerçek oyunda süreleri elle doğrulamak lazım.
- Sayaçlı simülasyon (8×, oyun saniyesi sayıldı; 15 işçiye kadar otomatik işe alma): ~22 oyun-sn'de altın +90 → **≈4 altın/sn**. 3000 hedefine ~1500 altın kalıyor → yaklaşık **6–8 dk** oyun süresi (bina harcamaları dahil ~10 dk). Hedef sayıları bu süre için makul bırakıldı; gerçek oyunla doğrulanmadı.

## 5. tur — taverna yükseltme (odun/taş harcaması)
- Menüde 4. buton: **Taverna sv.N**. Maliyet seviye × (100 altın + 40 odun + 10 taş); her seviye bira fiyatını +5 artırır (15 → 30, en fazla sv.3). `GameManager.tavern_level`, kayda dahil.

## 6. tur — ses efektleri
- `art-src/make_sfx.js` (node) 6 kısa WAV üretir → `Assets/Audio/sfx/`: collect (kaynak teslimi), coin (altın artışı), build (bina), chime (hedef/yükseltme), dice (zar, kısık), error (yetersiz kaynak). Hepsi kendi sentezimiz, lisans sorunu yok.
- `main.gd`: 6 oyunculu havuz, ses başına 120 ms sınır; ses artışları `resource_changed` üzerinden tespit edilir.
- Henüz yok: müzik, ses seviyesi ayarı / kapatma.

## 7. tur — harita genişlemesi
- Haritanın çevresindeki boş hücreler yarı saydam "sis" olarak gösterilir (`fog_layer`, aynı TileSet, 0..12 × 0..11 sınırı içinde). Sise tıklayınca **100 + 50×(açılan sayısı) altına** açılır; üzerine hover'da maliyet yazısı çıkar.
- Açılan hücre çim olur; hücre koordinatından deterministik olarak %30 ağaç, %15 buğday, %15 taş madeni, %40 boş çıkar (`roll_resource`).
- Kayıt: `unlocked` listesi ([x, y, tür]); yüklemede tekrar uygulanır (denendi: 6 hücre + 4 kaynak geri geldi).
- Bilinen: açılan hücrede kaynak kalmayabilir (sadece genişleme maliyeti); kaynak noktaları artık gelirin tavanı değil, altın sinki.
- Hedefler artık 6: … → 10 bira sat → **5 bölge aç** → 3000 altın. Boş hücre şansı %40'tan %34'e indi (ağaç %30, buğday %18, taş %18).
- Denge turu: simülasyonda taverna darboğazı vardı (bira üretimi turda 1 ile sınırlı, 6 dk'da bira hedefi bile bitmedi). Taverna artık turda **2 + seviye** bira işliyor (`batch_size`). Aynı bot simülasyonu (12 işçi, 8× hız) 6 hedefi **~346 oyun saniyesinde (≈5,8 dk)** bitirdi.
- Ses klasörü adı `Assets/Audio/SFX` (büyük harf; küçük harf yol uyarı veriyordu, düzeltildi).

## 8. tur — UI cilası
- `Scripts/UI/ui_style.gd`: ortak tema (koyu ahşap panel, altın çerçeve, hover/pressed/disabled hâlleri, hover'da büyüme). Hepsi koddan, sahne dosyaları değişmedi.
- Kaynak şeridi panel içinde; hedef paneli ilerleme çubuklu; "Yeni oyun" sağ üstte; işçi butonları sol altta ikonlu (çarpışan hammer ile çakışma kalktı); yapı menüsü eski dokusu yerine panel + bina ikonları (sprite'tan kırpılıp küçültülür).
- Ekran görüntüsü: `godot --path . --screen 1 --resolution 1920x1080 --write-movie art/out/_mov/x.png --quit-after 120` (oyunu ikinci ekranda açar). `art/out/_mov/` geçici kareler, silinebilir.

## 9. tur — kasma düzeltmesi
- Ölçüm (1920×1080 tam ekran, 12 işçi, 40 sn): ortalama ~215 FPS ama `print` çağrıları 100–150 ms'lik takılmalar yapıyordu (40 sn'de ~60 kare >25 ms). Çıktı yakalanırken (editör / MCP) `print` pahalı. Sık çalışan `print`'ler (işçi, taverna, kaynak kazanımı, ağaç) yoruma alındı → p99 4,5 ms, takılma yok.
- Kaynak her değiştiğinde yapı butonlarına metin yeniden yazılıyordu; artık yalnızca değişince yazılıyor, stil bir kez kuruluyor.
- Kural: oyun döngüsünde sık tetiklenen yere `print` koyma.
- Ses açma/kapama butonu (sağ üst, tercih `user://prefs.cfg`), bitiş mesajı artık panelde.
- Bitiş panelinde istatistik: süre (`stats.play_time`, kayda dahil), satılan bira, açılan bölge. `reset_game` `unlocked` anahtarını sıfırlamadığı için 'Yeni oyun' sonrası hata riski vardı, düzeltildi.

## 10. tur — tam ekran kalitesi
- Neden: Camera2D zoom 1.5 + 320 px sprite ≈ 1.65× büyütme → tam ekranda (1920×1080) yumuşak; pencerede (1280×720) küçülme bunu gizliyordu.
- Çözüm: nesne sprite'ları 2× (640 px) yeniden render edildi (`HI=2 blender -b -P art-src/kaykit.py -- <adlar>` ve `worker.py`; `stylelock.py`'de `HI` env'i, kadraj aynı kalır) → `Assets/Art/Hi/`. İlgili Sprite2D ölçekleri 0.5 ile çarpıldı (bina, ağaç, taş, buğday, işçi). `tree.gd` yeniden büyümede ve `tavern.gd` zıplamada artık taban ölçeği kullanıyor.
- Proje ayarı: varsayılan doku filtresi Nearest → Linear; `snap_2d_transforms_to_pixel` kapalı (hareket titremesi).
- Yeni nesne eklerken 640 px render + Sprite2D scale 0.5 kullan. Zemin karoları da 2× (640 px, `Assets/Art/Hi/tile_*.png`): TileSet `tile_size` 262×220, kaynak bölgeleri 640, `TileMapLayer.scale = 0.5`, `y_sort_origin -50`. Kod tarafında hücre↔WorldMap dönüşümü için `cell_to_world / world_to_cell / global_to_cell` yardımcıları kullanılır (doğrudan `map_to_local` kullanma). Sis katmanı aynı ölçeği alır.

## 11. tur — küçük efektler
- `Scripts/FX/fx.gd` (CPUParticles2D, tek yumuşak daire dokusu): demirci bacasında sürekli duman (`blacksmith.gd`), işçi hasat edince kaynak rengine göre toz/talaş patlaması (`worker.gd`), taverna satışında altın kıvılcımı (`tavern.gd`).
- Ağaç sallanması denendi/atlandı: sprite zemin karosunu da içerdiği için sallanınca zemin de oynardı.
- Bulut gölgeleri: `Assets/Shaders/cloud_shadow.gdshader` (çarpma karışımı, seamless gürültü dokusu, yavaş kayar), `main.gd setup_clouds()`. Şiddet: shader `strength` (0.22), hız: `drift`. UI katmanının altında kalır.

## 12. tur — canlandırma
- **Değirmen kanatları:** `art-src/windmill_anim.py` (HI=2) kanat düğümünü yerel Y ekseninde döndürüp 12 kare render eder (90° simetri) → `Assets/Art/Hi/windmill/f00..f11.png`; `windmill.gd` 7 fps ile kareleri değiştirir, her değirmen rastgele fazda başlar.
- **Ağaç sallanması:** Ağaçlar iki katman: `tree*_ground.png` (zemin+gölge, sabit) ve `tree*_top.png` (taç, `Sprite2D/Crown`). Katmanlı render: `LAYER=ground|top HI=2 blender -b -P art-src/kaykit.py -- <ad>` (diğer katman `visible_camera=False` ile gizlenir, gölge/ışık korunur). Taç `skew` ile yatay eğilir (taban sabit); hasatta yalnız taç sarsılır. Taş/buğday aynı betiği taçsız kullanır.
- **Gün ışığı:** `main.gd setup_daylight()`: `CanvasModulate` + arka plan tonu, 360 sn'lik döngü (şafak pembe → sabah serin → öğle nötr → öğleden sonra altın → akşam turuncu → şafak). Arayüz etkilenmez. Hız: `DAY_LENGTH`.

## 13. tur — zar jetonları
- Zar kulesi artık **2 zar** atar (2–12, 7 en sık). Kuledeki sayı atışta büyür.
- Menüde **Zar jetonu** butonu: maliyet 60 + 30×(alınan sayı) altın, en fazla 10. Havuz Catan benzeri (2–12, 7 yok); jeton rastgele gelir, elde fareyi izler. Bir kaynağa (ağaç/buğday/taş) tıkla → yerleşir; dolu kaynağa tıklarsan takas; sağ tık: geri al.
- Zar toplamı jetondaki sayıya eşitse o kaynak türünden **+4** (`GameManager.TOKEN_BONUS`) + kıvılcım ve yüzen yazı. 6 ve 8 kırmızı, altında olasılık noktaları.
- Yeni hedef (3.): "3 zar jetonu yerleştir" (toplam 7 hedef). Kayıt: `tokens` (konum+sayı), `token_hand`, `tokens_bought`.
- Doğrulama: kod testi (satın al→yerleştir→eşleşen zar +4, 7'de değişmez, kayıt yazıldı) ve ekran görüntüsü (jeton ağaç altında okunuyor). Gerçek fare tıklaması ve denge ölçümü yapılmadı.

## 14. tur — müşteri siparişleri ve itibar
- Sol üstte **sipariş paneli** (`Scripts/UI/orders_ui.gd`): kart = ürün x adet → ödül, 100 sn'lik süre çubuğu, **Teslim** butonu (kaynak yetmiyorsa pasif).
- Ürünler: bira (çoğunlukla), buğday, odun, taş. Ödül piyasanın %60 fazlası (`ORDER_UNIT`). Bira dışı siparişlerde adet ×3.
- **Bira rezervi:** aktif bira siparişi varken taverna o kadar birayı satmaz (`beer_reserve`) — erken altın mı, sipariş mi kararı.
- **İtibar:** teslim +1, süre aşımı −1 (min 0). Eş zamanlı sipariş yuvası = 1 + itibar/8 (en fazla 3), sipariş adedi itibar/4 kadar büyür.
- Yeni hedef (5.): "3 müşteri siparişi teslim et" (toplam 8). Kayıt: `reputation`, `orders` (kalan süre dahil), `stats.orders_done`.
- Doğrulama: kod testi (rezerv, teslim +ödül/+itibar, süre aşımında −itibar ve kart silinmesi, kayıt) + panel ekran görüntüsü. Gerçek tıklama ve denge ölçümü yok.

## 15. tur — zar kulesi sıralama düzeltmesi
- Sorun: kule sprite'ı zemin karosunu da içerdiğinden işçileri kapatıyordu; ayrıca sıralama anahtarı (düğüm başlangıcı) kulenin tepesindeydi.
- Çözüm: `diceTower_ground.png` (zemin, `z_index=-1`, altta) + `diceTower_top.png` (yalnız kule); düğüm başlangıcı kulenin tabanına indirildi (sprite -101, düğüm +101; `main.tscn` konumu 375.5 → 476.5).
- Aynı sorun diğer binalarda (taverna, demirci, değirmen, kereste, maden, tarla) da olabilir; gerekirse aynı `LAYER=ground|top` yöntemiyle ayrılır.

## 16. tur — haftalık ritim (oyunun kimliği: sakin yönetim + zar stratejisi)
- Hafta = 150 sn (`GameManager.WEEK_LENGTH`) = şafaktan akşama bir gün (gün ışığı haftanın ilerlemesine bağlı, `main.gd`).
- Hafta sonu oyun **durur**; özet paneli: kazanılan altın, satılan bira, teslim/kaçırılan sipariş, itibar değişimi. Ardından 3 rastgele avantajdan biri seçilir (`PERKS`, 5 havuz): Kalabalık gece (bira +%30), Bereketli zarlar (jeton bonusu ×2), Sabırlı müşteriler (süre ×1,5, ödül +%25), Cömert misafir (+200 altın), Ünlü ozan (+2 itibar). Avantaj yalnız bir hafta sürer.
- HUD: üst ortada "Hafta N — avantaj adı" + ilerleme çubuğu. Kayıt: week, week_time, perk, week_stats (özet açıkken kapatılırsa açılışta yeniden çıkar).
- Doğrulama: kod testi (hafta sonu → duraklama → seçim → hafta 2, avantaj uygulandı, kayıt) + özet paneli ekran görüntüsü. Gerçek tıklama, denge ve avantajların bira/jeton/sipariş üzerindeki gerçek etkisi ölçülmedi.
- Bilinen: özet açıkken oyun durduğundan jetonlar o anda dizilemez (hafta başında serbest).

## 17. tur — görsel kimlik: palet kilidi + yaşayan taverna
- **Palet kilidi:** `Assets/Shaders/grade.gdshader` — tüm sahneye (bulutların üstü, arayüzün altı) tek renk dili: gölgeler sıcak mor-kahveye, ışıklar krem-altına çekilir, hafif doygunluk/kontrast + köşe karartması. Parametreler shader'da; `main.gd setup_grade()`.
- **Müşteriler:** `worker.py` artık 3 misafir figürü de üretiyor (tüylü şapka, kukuleta, kel + bira kupası; `Assets/Art/Hi/guest_a/b/c.png`). Her bira satışında %70 olasılıkla biri taverna kapısına yürür (içeri girer) ya da kapıdan çıkıp gider; sırayla gelir/gider, en fazla 3 kişi (`tavern.gd spawn_guest`).
- **Pencere ışığı:** kapının iki yanında ADD karışımlı mum ışığı; hafta ilerledikçe (akşama doğru) güçlenir ve titrer.
- **Ortam:** `Scripts/FX/ambient.gd` akşamları ateş böcekleri, gündüz ara sıra geçen kuş sürüsü (`bird.gd`, çizgiyle çizilen V kuşlar).
- Doğrulama: gündüz/akşam ekran görüntüleri, misafirlerin yürüyüşü kare karşılaştırmasıyla. Kuş sürüsünü ve gerçek akıştaki müşteri yoğunluğunu görmedim; pencere ışığının konumu tahmini (akşam görüntüde kapı yanında parlıyor).

## 18. tur — taverna merkez yapı
- `kaykit.py` ASSETS `tavernRich`: taverna + 2 fıçı, kasa, çuval, su kovası (KayKit props); `LAYER=ground|top HI=2 blender -b -P art-src/kaykit.py -- tavernRich` → `Assets/Art/Hi/tavern_ground.png` / `tavern_top.png`. `compose` artık her öğe için `center` alabiliyor.
- Zemin ayrı sprite (`Ground`, z=-1): işçileri kapatmıyor. Bunun için `world_map.tscn` TileMapLayer `z_index` -1 → **-2** yapıldı (karo her zaman en altta; bina zeminleri onun üstünde).
- Pencere ışığı ve misafir kapısı yeni görünüme göre yeniden konumlandı (`WINDOWS`, `DOOR`). Taverna önceki sürümden ~%13 küçük (aksesuarlara yer açmak için); büyütmek hex zeminini de büyüteceğinden yapılmadı.
- Eski `tavern.png` taverna butonu ikonu için duruyor.

## 19. tur — arayüz ikonları tek dil
- Tüm ikonlar (kaynak çubuğu: taş/odun/buğday/altın/bira; işçi butonları; bina, taverna ve zar jetonu butonları) aynı **yuvarlak ahşap + altın halka rozet** üzerine oturuyor: `UIStyle.badge(tex, size, fill, inset)` — rozet radyal gradyan dokusundan native üretilir, ikon kırpılıp ortalanır (çalışma anında, bir kez).
- Menü düzeni: buton 236 px, yazı 16 pt, maliyet 2 kalemden sonra alt satıra kırılır; panel ±640 (işçi butonları ve çekiç düğmesiyle çakışmıyor).
- Kapsam dışı: kaynak ikonlarının kendisi (Blender'da üretilmiş, zaten tek hat) ve çekiç (zaten rozet) aynen kaldı; özel çizim (elle) ikon yok — kimliği rozet ve renk tutarlılığı veriyor.

## 20. tur — denge ölçümü (bot simülasyonu)
- Yöntem: geçici headless bot (12 işçi, otomatik bina/jeton/sipariş/bölge/avantaj; kusursuz oyuncu), 8× zaman, 6 hafta. (Bot kaldırıldı. Not: duraklatan özet panelinde botun `process_mode`'u ALWAYS olmalıydı; 20× hız fizik adım sınırı yüzünden güvenilmez.)
- İlk ölçüm sorunları: başlangıç altını 2000 → oyun ilk dakikada çöküyordu; haftalık gelir ~9–10 bin altın (sipariş ödülü itibarla sınırsız büyüyordu: adet itibar/4); 3000 altın hedefi 3,3 dk'da bitti; siparişler haftada 13 teslim.
- Yapılan ayarlar: başlangıç altını **500**; sipariş adedi itibar katkısı **en fazla +3**, ödül çarpanı 1,5, bira birim değeri 18; yuva eşiği itibar/10; sipariş bekleme süresi 14–24 sn (teslimden sonra 10–18); **bira fiyatı 10 + 3×seviye** (eskiden 15+5×); jeton bonusu 4 → **6**; taverna seviye sınırı 3 → **6** (altın/odun sinki).
- Son ölçüm (kusursuz bot): haftalık gelir ~5000, hedefler 338 sn'de (5,6 dk) bitti; insan oyuncuda ~2× süre beklenir (≈10+ dk). Jeton isabeti haftada 20–45 (dünyada 1 zar kulesi), siparişler haftada 8–10.
- Bilinen: gelir hâlâ harcama alanlarını aşıyor (hafta 6'da ~22 bin altın birikti); uzun oyun için ek sink gerekli (yeni bina seviyeleri, 2. ürün). Tavern sv.4–6 ve yeni sayılar ölçülmedi (son koşu sv.3 sınırıyla yapıldı). İnsan oyuncu ve gerçek tıklama ölçülmedi.
