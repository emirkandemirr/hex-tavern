# Oturma: bağlama notları (0.6)
- Poz: bacaklar 90 derece öne, kollar 0,75 rad. Tabure yüzeyi 0,143; masa altı 0,25 (ayak payı çok az, masa alçaltılmaz).
- Omuz yerleri kişiye göre farklı, kod modelden okur. `char_villager_a` otururken `tool` (baston) gizlenir.
- Kameraya sırtı dönük en ön taburede baş kupayı örtüyor: `char_villager_c` oraya oturmaz, kupa 0,10 yana konur.
- Oturmaz: `char_merchant` (etek), `char_villager_d` (çocuk, tavernada içmez). Uzaktan kabul: `char_guest_b`. Şövalyelerin kemer bezi uylukla kesişir.
- Yalnız ölçümle bilinen, görüntüsüne bakılmayan: üç işçi ve `char_guest_c`.

## Sıradan müşteriler (23 Aralık)
Aynı yol (bacak 90°, kol 0,75 rad). `char_patron_c` ön tabureye oturmaz (bere kupayı örter). `char_patron_b` ön tabureye uygun; sepeti arkaya 0,28 taşar, duvara yakın taburede denenmedi; `char_villager_b` ile yan yana oturmaz. Akşam ışığı ve `masa_fici` / `masa_uzun` denenmedi.
