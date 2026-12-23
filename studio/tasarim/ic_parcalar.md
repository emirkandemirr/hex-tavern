# Taverna içi parçaları ve yerleştirme kuralları (0.6)

Yazan: grafik-bina, 22 Aralık 2026. `taverna_ici.md` tasarımının parça tarafı. Kaynak: `art-src/kit/interior.py`; tablolar oradan ölçülerek üretildi (`-- <klasör> tablo`). **Parçalar oyuna aktarılmadı.**
Görüntüler `art/interior/`: `hal_*`, `ornek_serbest_doseme`, `deneme_salon_en_zor_6`, `deneme_rastgele_odalar`, `deneme_donusler`, `parca_tablosu`.

Eksenler Blender'a göre: ön -Y, yukarı +Z. Godot'ta ön +Z olur; tablodaki "y öne/arkaya" değerleri işaret değiştirip z'ye geçer.

## Izgara
- Hücre: sivri ucu öne ve arkaya bakan altıgen, köşe yarıçapı 1. Merkez: x = 1.732 × (q + 0.5 × (r tek ise 1)), y = -1.5 × r. Zemin üstü z = 0.
- Duvar modülü yarım hücre enindedir (0.866).

## Duvarlar kendiliğinden kurulur (`shell()`)
Girdi yalnız açık hücre kümesidir. Oyuncu duvar koymaz.
1. **Üst eğik kenarı boş hücre:** o yarıya bir arka duvar modülü, y = hücre merkezi + 0.5. Zeminin arkada kalan ucunu duvar örter.
2. **Dik kenarı boş hücre:** üstünde arka duvar varsa `yan_inis`, yoksa `yan_alcak`. Altında çapraz komşu varsa araya `yan_ek`.
3. **Çentik** (bir yanında üç komşusu dolu, karşı yanı boş hücre): yarım zemin + `yan_yarim`. Hücre açılınca tam zemine döner.
4. **Yukarıda duvara bağlanmayan yan** (öne taşan hücre): alçak `korkuluk`.
5. **Alt eğik kenar:** açık ön, duvar yok.
6. Arka duvar dizisinin uçlarına `kose_direk`, alçak duvarın boşta kalan ucuna `uc_direk`.
7. **Oda geçidi:** bölme çizgisi ortasından geçen hücreye `gecit_kapi`. Bu geçit hücresi taş zeminlidir ve o yandaki ilk oda hücresiyle birlikte gelir; üstüne eşya konmaz. Misafir odası ve kiler için birer tane.

Böylece sağ sütun yarım açıkken de kenar duvarla kapanır; "sütun tamamlanınca duvar gelsin" kuralına gerek kalmaz.

## Eşya yerleştirme
- **hücre:** merkez merkeze. **köşe:** altıgenin köşelerindeki yuvalar, merkezden 0.6, açılar 30 + 60k. **duvar:** arka duvar modülünün ortası, y = duvar yüzü (merkez + 0.5). **duvar-hücre:** arka duvarı iki modül de kendisinin olan hücre. **üst:** masa, tezgâh veya ocak üstü. **zemin:** eşyanın altı.
- **Arka duvarı olan hücrede** (tek modül bile olsa):
  - Yalnız tabloda yazan dönüşler; "0.07 öne" yazıyorsa eşya o kadar öne kayar.
  - 60 ve 120 derecedeki tabureler kapalıdır (duvara girer).
  - 90 derecedeki yuva kapalıdır; duvarın bulunduğu yandaki yuva (30 veya 150) y = 0.2'ye iner.
- **Bir modülde tek askı.** Askı, ocak veya kiler rafı gelen modül düz `duvar` olur (pencere, kapı, payanda kalkar); eşya kalkınca geri gelir.
- Avize masayla aynı hücreyi paylaşır; bir köşe yuvasını doldurur.
- Tezgâh kolu yalnız başka tezgâh koluyla birleşir; iki kol 180 (düz) veya 120 (köşe) derece.
- Arkadan bakınca sade duranlar: sandık, komodin (çekmece görünmez), yatak (ayakucu öne gelir). Bozuk değil, serbest bırakıldı.

## Eşyalar

| Ad | Boyut (x, y, z) | Yer | Dönüş | Arka duvarlı hücrede | Oturma noktası / not | Üçgen |
|---|---|---|---|---|---|---|
| `masa_altigen` | 0.74 x 0.85 x 0.31 | hücre | 6 yön | hepsi | 6 tabure: 60 derecede bir, merkezden 0.56, yüzü merkeze | 116 |
| `masa_uzun` | 1.12 x 0.43 x 0.32 | hücre | 6 yön | 0, 180 | 2 bank: yerel y ±0.36; oturma x ±0.24, y ±0.38, yüzü masaya (4 kişi) | 120 |
| `masa_fici` | 0.60 x 0.57 x 0.37 | hücre | 6 yön | hepsi | ayakta 6 nokta: 60 derecede bir, merkezden 0.52 | 180 |
| `zar_masasi` | 0.98 x 1.12 x 0.40 | hücre | 6 yön | hepsi; 0.06 öne | 6 tabure: 60 derecede bir, merkezden 0.66 | 256 |
| `tezgah` | 0.87 x 0.38 x 0.37 | hücre | 6 yön | 0, 180, 240, 300 | merkezden kenara kol; 1-3 kol birleşir. Tezgâhtar yerel y +0.33 | 168 |
| `tezgah_gobek` | 0.39 x 0.45 x 0.37 | hücre | 6 yön | hepsi | kolların birleştiği yer | 40 |
| `sahne` | 1.44 x 1.65 x 0.14 | hücre | 6 yön | hepsi | üstünde 1-2 müzisyen, z 0.135 | 96 |
| `yatak` | 0.68 x 1.12 x 0.49 | hücre | 6 yön | hepsi; 0.07 öne | yatan 1 kişi; başucu yerel +y. Tasarım kuralı: arka duvarlı hücre, 0 dönüş | 120 |
| `avize` | 1.11 x 0.76 x 1.51 | hücre | 0, 120, 180, 300 | hepsi | masayla aynı hücrede durur; direği taburelerin arasındaki köşeye gelir. 60 ve 240 yok: direk halkanın önüne veya arkasına düşer | 284 |
| `fici_istifi` | 0.86 x 0.52 x 0.73 | hücre | 6 yön | hepsi | - | 396 |
| `ocak_kucuk` | 1.02 x 0.67 x 1.60 | duvar-hücre | yalnız 0 | - | köken duvar yüzü | 276 |
| `ocak_buyuk` | 1.70 x 0.88 x 1.92 | duvar-hücre | yalnız 0 | - | köken duvar yüzü | 360 |
| `raf` | 0.76 x 0.17 x 0.57 | duvar | yalnız 0 | - | altına tezgâh veya köşe eşyası girer | 396 |
| `kiler_rafi` | 0.81 x 0.27 x 1.00 | duvar | yalnız 0 | - | yere basar | 364 |
| `aski_et` | 0.74 x 0.16 x 0.37 | duvar | yalnız 0 | - | - | 152 |
| `aplik` | 0.08 x 0.16 x 0.16 | duvar | yalnız 0 | - | modül ortası veya iki modülün direği | 54 |
| `flama` | 0.44 x 0.04 x 0.70 | duvar | yalnız 0 | - | - | 64 |
| `nisan_yedi` | 0.54 x 0.09 x 0.74 | duvar | yalnız 0 | - | Yedi Nişanı (`seven`) | 208 |
| `nisan_ugurlu` | 0.54 x 0.08 x 0.74 | duvar | yalnız 0 | - | Uğurlu El (`lucky`) | 212 |
| `nisan_dost` | 0.54 x 0.09 x 0.74 | duvar | yalnız 0 | - | Sadık Dostlar (`loyal`) | 196 |
| `nisan_comert` | 0.54 x 0.10 x 0.74 | duvar | yalnız 0 | - | Cömert Sofra (`safety`) | 192 |
| `altin_kupa` | 0.50 x 0.18 x 0.50 | duvar | yalnız 0 | - | büyük ocağın davlumbazına da asılır: y -0.41, z +0.22 | 236 |
| `tabure` | 0.25 x 0.25 x 0.15 | köşe | 6 yön | yuva y 0.2 | 1 kişi, oturma z 0.145 | 64 |
| `bank` | 0.95 x 0.16 x 0.14 | hücre | 6 yön | hepsi | 2 kişi: x ±0.24 | 36 |
| `fici` | 0.34 x 0.32 x 0.38 | köşe | 6 yön | yuva y 0.2 | - | 144 |
| `kasa` | 0.34 x 0.34 x 0.34 | köşe | 6 yön | yuva y 0.2 | - | 256 |
| `cuval` | 0.31 x 0.28 x 0.32 | köşe | 6 yön | yuva y 0.2 | - | 120 |
| `komodin` | 0.33 x 0.30 x 0.26 | köşe | 6 yön | yuva y 0.2 | - | 48 |
| `sandik` | 0.45 x 0.32 x 0.35 | köşe | 6 yön | yuva y 0.2 | - | 132 |
| `odun_yigini` | 0.41 x 0.35 x 0.33 | köşe | 6 yön | yuva y 0.2 | - | 120 |
| `kazan` | 0.27 x 0.26 x 0.35 | köşe | 6 yön | yuva y 0.2 | - | 104 |
| `davul` | 0.27 x 0.27 x 0.17 | köşe | 6 yön | yuva y 0.2 | kürsü üstüne de konur | 112 |
| `samdan` | 0.35 x 0.23 x 0.85 | köşe | 6 yön | yuva y 0.2 | - | 98 |
| `direk_fener` | 0.17 x 0.09 x 0.62 | köşe | 6 yön | yuva y 0.2 | - | 66 |
| `saksi` | 0.36 x 0.28 x 0.49 | köşe | 6 yön | yuva y 0.2 | - | 116 |
| `hali` | 1.32 x 1.52 x 0.03 | zemin | 6 yön | - | üstüne her eşya konur | 100 |
| `paspas` | 0.70 x 0.40 x 0.02 | zemin | 6 yön | - | giriş hücresi | 24 |
| `tezgah_musluk` | 0.26 x 0.37 x 0.29 | üst | 6 yön | - | tezgâh üstü, z 0.37 | 160 |
| `mum` | 0.10 x 0.09 x 0.16 | üst | 6 yön | - | - | 38 |
| `kupa` | 0.10 x 0.08 x 0.10 | üst | 6 yön | - | - | 56 |
| `tabak` | 0.17 x 0.17 x 0.06 | üst | 6 yön | - | - | 60 |
| `zar` | 1.05 x 1.05 x 1.05 | üst | 6 yön | - | ölçek 0.15 | 296 |
| `lavta` | 0.21 x 0.11 x 0.52 | üst | 6 yön | - | ozanın elinde | 124 |

## Duvar ve zemin parçaları

| Ad | Boyut (x, y, z) | Ne zaman | Üçgen |
|---|---|---|---|
| `duvar` | 0.91 x 0.21 x 1.65 | arka duvar, düz | 120 |
| `duvar_payanda` | 0.91 x 0.21 x 1.65 | arka duvar, çapraz payandalı | 132 |
| `duvar_pencere` | 0.91 x 0.29 x 1.65 | arka duvar, pencere | 272 |
| `duvar_kapi` | 0.91 x 0.36 x 1.65 | arka duvar, kapı | 216 |
| `duvar_tas` | 0.91 x 0.21 x 1.65 | arka duvar, taş (kiler) | 324 |
| `duvar_alcak` | 0.87 x 0.19 x 0.45 | önlü arkalı oda bölmesi; geçit için bir modül boş bırakılır | 96 |
| `yan_inis` | 0.19 x 1.05 x 1.68 | hücrenin dik kenarı, üstünde arka duvar varken | 36 |
| `yan_alcak` | 0.19 x 1.00 x 0.76 | hücrenin dik kenarı, üstünde arka duvar yokken | 24 |
| `yan_yarim` | 0.19 x 2.00 x 0.76 | yarım hücrenin veya ortadan bölünen hücrenin duvarı | 24 |
| `korkuluk` | 0.10 x 1.00 x 0.26 | arkası duvara bağlı olmayan, öne taşan hücrenin yanı | 60 |
| `yan_ek` | 0.19 x 0.50 x 0.76 | girintide yan duvarı alttaki arka duvara bağlar | 24 |
| `kose_direk` | 0.26 x 0.26 x 1.79 | arka duvar dizisinin iki ucu | 24 |
| `uc_direk` | 0.24 x 0.16 x 0.83 | alçak duvarın boşta kalan ucu | 24 |
| `gecit_kapi` | 1.62 x 2.00 x 1.46 | oda geçidi: ortadan bölünen hücrenin merkezine | 270 |
| `gecit_kemer` | 1.62 x 2.00 x 1.45 | geçidin elenen seçeneği | 264 |
| `zemin_ahsap` | 1.73 x 2.00 x 0.42 | zemin | 200 |
| `zemin_ahsap_yarim` | 0.86 x 2.00 x 0.42 | zemin | 104 |
| `zemin_tas` | 1.73 x 2.00 x 0.42 | zemin | 204 |
| `zemin_tas_yarim` | 0.86 x 2.00 x 0.42 | zemin | 108 |
| `arsa` | 1.61 x 1.86 x 0.28 | zemin | 112 |

