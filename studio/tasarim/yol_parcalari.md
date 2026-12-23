# Taş yol parçaları: bağlama bilgisi
Modeller: `Assets/Models/prop_road_*.glb` (14), `prop_camp.glb`, `tile_plain.glb` (ayrıntısız çim). Üretim: `art-src/kit/env.py`.
- Addaki rakamlar kolların yönü: 0 doğu, 1 kuzeydoğu, 2 kuzeybatı, 3 batı, 4 güneybatı, 5 güneydoğu. `x` kolsuz tek hücre.
- Parçalar: x, 0, 01, 02, 03, 012, 013, 014, 024, 0123, 0124, 0134, 01234, 012345.
- Seçim: her parça ve `r = 0..5` için `{(rakam + r) % 6}` komşu yol yönlerine eşitse o parçayı `rotation.y = r * PI/3` ile koy. 64 birleşimin hepsi karşılanır, aynalama yok.
- Zemindeki `HEX_FIT` ölçeği x ve z'de yola da uygulanır; parça y = 0'a konur. Taş üstü ~0,05: yolda yürüyen figür o kadar kaldırılır.
- Yol veya kamp konan çim hücrenin zemini `tile_plain`, toprakta `tile_dirt_b` olur; öbür zeminlerin çiçek ve taşları yoldan çıkar.
- Denenmedi: Godot içinde görünüm, sis içinde kamp, öbür toprak zeminler.
