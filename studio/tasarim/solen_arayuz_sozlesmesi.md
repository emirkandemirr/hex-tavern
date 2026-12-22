# Şölen Defteri: kod sözleşmesi (iki kod rolü buna uyar)
Kurallar ve sayılar: `ekonomi.md` (c). Mantık `GameManager.gd` (kod-sistem), ekran `Scripts/UI/feast_ui.gd` + `week_ui.gd` (kod-gorunum).

Davet/şölen sözlüğü: `{stars:int, gold:int, beer:int, beer_left:int, goods:String, goods_total:int, goods_left:int, lucky:int, hold:bool}` (davette left = toplam).

GameManager:
- `signal feast_changed` : her değişimde. `signal legend_reached` : 15 yıldızda bir kez.
- alanlar: `feast, feast_offers, feast_stars, feasts_done, feasts_failed, medals, medal_offer, feast_last, legend_shown`
- `const FEAST_TARGET`, `const MEDALS = {id: {name, desc}}`
- `can_accept_feast(i) -> bool`, `accept_feast(i) -> bool`, `skip_feast()`
- `give_feast(kind) -> int` : kind "beer" veya "goods", verilen miktar
- `set_feast_hold(on)`, `pick_medal(id)`
- `week_flow_pending() -> bool` : özet, nişan, avantaj veya davet seçimi bekliyor; true iken oyun duraklı kalır, duraklatmayı `week_ui.gd` yönetir

Hafta sonu sırası: özet + şölen sonucu -> nişan (`medal_offer` doluysa) -> avantaj (`start_next_week`) -> davetler (`feast_offers` doluysa) -> oyun sürer. Kapat-aç hangi adımda kalındıysa oradan sürdürür.
