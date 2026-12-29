# Misafir hikâyeleri (ONAYLANDI 28 Aralık 2026, 0.9.2'de yapıldı)

**Kod:** `Scripts/Managers/stories.gd`, sözler `guest_lines.gd` STORIES, fiş `Scripts/UI/story_ui.gd`, sınama `tests/test_hikaye.gd`. Geçerli sayılar kodda, sapmalar `KARARLAR.md` içinde.

**İstek (kullanıcı):** "Görevlerin içini genişletmek lazım, biraz daha oyuncuyu tutmak lazım."

**Sorun:** 0.9.1'de altı iş var ama hepsi bir haftada bitiyor ve hepsi hatır veriyor. Gelecek gelişi merak ettiren bir şey yok.

**Öneri:** Üç misafirin de üç bölümlük bir hikâyesi olur. Aynı kişinin iki işini tutturunca sıradaki gelişinde hikâye bölümü getirir. Bölüm bir haftada bitmez, süresi yoktur, haftalık işle birlikte yürür. Üçüncü bölüm haritada ya da tavernada kalıcı bir şey bırakır.

| Kişi | 1. bölüm | 2. bölüm | 3. bölüm | Kalan |
|---|---|---|---|---|
| **Nazmi**, "Başkentteki Han" | Üç ayrı yemekten beşer porsiyon sun | Bir hafta hiç masa kızdırma | Ona hep aynı masayı ayır, iki hafta boş kalmasın | Tavernada adı yazılı masası; her hafta oturur, iki kat öder |
| **Kadir**, "Karşı Han" | Kayıp Gezgin: sisteki işaretli bölgeyi aç, karşı hanın yerini bul | İki hafta üst üste karşı handan çok bira sat | Karşı han kapanır: 200 bira ver, çalışanlarını yanına al | Bir garson bedava gelir; "bira yarışı" biter, yerine Kadir tezgâhta durur |
| **Rıza**, "Zarın Dili" | Jetonları üç ayrı kaynağa koy | Kule bir haftada jetonlarına 15 kez denk gelsin | Kuleyi onar: 300 taş, 200 odun | Haftada bir kez kuleye sayı söyletirsin |

Rıza'nın hikâyesi zarı oynatarak öğretir: önce yerleştir, sonra olasılığı kullan, sonra zara hükmet.

**Merak:** bölüm bitince misafir bir sonraki geliş için tek cümle bırakır. Hafta özetine "Nazmi iki hafta sonra bir haberle gelecek" satırı eklenir.

**Dokunmadığımız:** geliş aralığı (iki hafta), hatır sınırı (3), haftada tek iş. Bölüm teklifi üç karttan birinin yerine geçer, yeni ekran açılmaz.

**Önceden onaylı, burada kullanılan ya da bekleyen:** Kayıp Gezgin (Kadir 1. bölüm). Gözcü Kulesi ve Yaralı Şövalye surlarla (ordu dilim 3) gelir. Üç Komşu bekler.

**Ölçülecek:** Nazmi'nin masası, bedava garson ve haftalık seçilen zarın gelire etkisi; toplamı %10'u geçerse küçültülür. Sayıların hiçbiri ölçülmedi.

**Riskler:** Rıza'nın ödülü jetonu çok güçlendirebilir. Kadir'in sonu "Karşı Hancı" işini bitirir; yerine kervan kalır.
