# Görev arayüzü sözleşmesi (A dilimi)

Yazan: kod-gorunum, 22 Aralık 2026. Kural: `gorevler.md`, metin: `misafir_metinleri.md`.
Kod: `Scripts/UI/quest_ui.gd`, `Scripts/UI/speech_ui.gd`. **Şu an oyuna bağlı değil**; yalnız sahte veriyle denendi (`tests/test_gorev_arayuzu.gd`).
Arayüz hiçbir kuralı hesaplamaz: hatır, ilerleme, koşul ve süre sistemden gelir.

## Bağlama (main.gd, `_ready`, week_ui ve tips'ten sonra)

```gdscript
var quest_ui = preload("res://Scripts/UI/quest_ui.gd").new()
quest_ui.setup(self)
add_child(quest_ui)
quest_ui.attach_tracker(orders_panel)      # takip fişi sipariş fişlerinin üstüne girer
quest_ui.accepted.connect(...)             # (index: int, choice: int)
var speech_ui = preload("res://Scripts/UI/speech_ui.gd").new()
speech_ui.setup(self)
speech_ui.quest_ui = quest_ui              # kart açıkken sıradan söz çıkmasın
speech_ui.source = ...                     # sıradan sözlerin sahibi; verilmezse sıradan söz yok
add_child(speech_ui)
```

İkisi de main'in çocuğudur, parçalarını `$CanvasLayer` içine kendileri koyar. main'de okunanlar: `current_ghost`, `play_sfx`, `$CanvasLayer`.

## quest_ui

### `set_state(s: Dictionary)`
Teklif, ilerleme veya hatır değişince ve saniyede birkaç kez süre için çağrılır. Kart yalnız teklifler değişince yeniden kurulur.

| Alan | Tür | Not |
|---|---|---|
| `offers` | Array[Dictionary] | Boşsa kart kapanır, işaretler kalkar. Görev kabul edilince boşaltılmalı |
| `active` | Dictionary | Boşsa takip fişi yok |
| `favors` | int | 0-3 |
| `time_left` | float | Hafta sonuna kalan saniye |
| `week_length` | float | `WEEK_LENGTH`. Yedide biri bir gün; son gün saniye yazılır |

**Teklif** (`offers[i]`, hepsi kaydedilebilir düz veri):

| Alan | Tür | Not |
|---|---|---|
| `id` | String | Arayüz kullanmaz, sistemin anahtarı |
| `guest` | String | `a`, `b`, `c`: portre `char_guest_*` modelinden çizilir |
| `name`, `title` | String | Nazmi, Söz Ağızdan Çıkar |
| `quote` | String | En çok 140 karakter |
| `condition` | String | Düz koşul cümlesi, sayılar yazılmış hâlde |
| `reward` | int | Hatır. `choices` varsa gerekmez |
| `penalty` | String | Boş: "Tutmazsa ceza yok." Dolu: "Tutmazsa " + metin + "."; küçük harfle başlar, noktasız |
| `choices` | Array | Yalnız Zarın Sözü: `[{"value": 8, "reward": 1, "odds": "çok olası"}, ...]`, üç tane |

**Etkin görev** (`active`):

| Alan | Tür | Not |
|---|---|---|
| `title` | String | |
| `icon` | String | `slip` (sipariş), `token` (zar), veya kaynak adı: `beer`, `wheat`, `wood`, `stone` |
| `number` | int | Yalnız `token`: seçilen sayı |
| `have`, `need` | int | "12/40" ve çubuk. `need` en az 1 |
| `note` | String | İsteğe bağlı, en çok 14 karakter; sürenin **yerine** yazılır ("sipariş kaçtı") |
| `failed` | bool | Notu kızıl yazar |

### `set_guests(nodes: Array)`
Kapıda bekleyen `Node2D`'ler. İşaret ve tıklama alanı bunları izler; karakterin kendisine tıklamak da kartı açar. Teklifler bitince arayüz kendisi boşaltır.
Düğüm `guest_a/b/c.png` dokulu bir `Sprite2D` olup tavernanın çocuğuysa 3D modeli kendiliğinden gelir (`world_view.sync_guests`). `spawn_guest` sayımına (`guests_alive`) katılmamalı.
Denemede yerleri `DOOR + (-46, 6)`, `(-4, 10)`, `(38, 6)`, ayaktan merkeze `(0, -18)`; ölçek 0.34. İşaretler birbirine değmiyor.

### Sinyaller
- `accepted(index, choice)`: `offers` içindeki sıra ve seçilen sayı (seçim yoksa 0). Kart kendini kapatmıştır.
- `card_opened`, `card_closed`: bağlamak zorunlu değil.

Kart oyunu durdurmaz. Oyun durunca (hafta sonu) ve Esc ile kendisi kapanır. Yapı yerleştirirken işaretler tıklanmaz.

### Hafta sonu ekranı (week_ui.gd içinden, `const QuestUI = preload(...)`)
- `QuestUI.result_line(r)`: özetteki tek satır, "Devam" düğmesinden önce `sum_box`'a eklenir.
  `r = {"title", "ok": bool, "reward": int, "penalty": String}`. `reward` yalnız `ok` iken okunur. Görev yoksa hiç çağrılmaz.
- `QuestUI.reroll_row(favors, on_press, beside = null)`: avantaj ekranında `sum_box`'ın sonuna. **Davet ekranında ayrı satır olarak ekleme**, tabela pencerenin altından taşıyor (ölçüldü); "Bu hafta şölen yok" düğmesini `beside` olarak ver, ikisi aynı satıra girer. 0 hatırda pasif. `on_press` hatırı düşer, yeni üçlüyü çeker, ekranı yeniden kurar.

## speech_ui

- `say(guest: Node2D, text, result := {})`: görev misafirinin sözü. Sıradan sözün yerine geçer; başka görev sözü sürüyorsa sıraya girer.
  `result = {"text": "Görev tamam: +1 hatır", "ok": true}` verilirse sözün altına yazılır.
- `say_any(guest, key, lines, result := {})`: listeden rastgele söz. `key` (örnek: `"rival_win"`) aynıysa bir önceki söz gelmez.
- `stop()`: balonu ve sırayı boşaltır.
- `source` nesnesinde iki işlev beklenir:
  - `speech_lines() -> Array`: **şu an koşulu tutan** sıradan sözler (köşeli parantezleri sistem eler)
  - `speech_guests() -> Array`: konuşabilecek `Node2D`'ler; yarı saydam olanlar atlanır

Süre 3,5 sn, sıradan sözler arası 20-35 sn, son 8 söz yinelenmez, yapı yerleştirirken ve kart açıkken sıradan söz çıkmaz: bunlar arayüzde hazır.

**Dikkat**
- Hafta sonunda oyun dururken balon da durur. Sonuç sözü `start_next_week`'ten **sonra** söylenmeli ve misafir o an sahnede olmalı; düğüm silinirse söz atlanır.
- Balon bir panelin altında kalacaksa veya misafir ekran dışındaysa görünmez, süresi yine işler. Bu yüzden sonuç yalnız balonla bildirilmemeli; özet satırı asıl yerdir.
