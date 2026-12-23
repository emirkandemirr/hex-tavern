# 0.5 sözleşmesi (bütün roller uyar)
Onaylı kararlar: `studio/KARARLAR.md`. Kapsam dışı: duraklat/2x, oduncu yürütme, Harabe, hedef sırası, misafir sıklığını değiştirmek, yeni görev eklemek.

## Kaynak yolu
- wheat -> windmill, wood -> lumbermill, stone -> blacksmith. İşçi, topladığı kaynağa en yakın uygun yapıya gider. O tür yapı yoksa taverna.
- Buğday değirmene girince kasaya yazılır; taverna eskisi gibi kasadan işler (ikinci taşıma yok).

## Yerleşim bonusu
- `yapının bonusu = komşu 6 hücredeki kendi türünden kaynak sayısı, en çok 3`. O yapıya yapılan her teslimata eklenir. Taverna bonusu 0.
- Eski genel `delivery_bonus` kalkar. Demirci: her biri bütün işçilere +1 taşıma (bugünkü gibi, en çok 3) ve ayrıca taş teslimatına komşu bonusu.
- Tükenmiş kaynak komşu sayılır (yer değişmiyor). Sisli hücredeki kaynak, bölge açılınca sayılır; bonus yeniden hesaplanır.
- Tür başına en çok 3 yapı kalır.

## Başlangıç (yalnız yeni oyun, `layout = 3`)
- Birer değirmen, kereste, demirci hazır; her birinin bonusu tam +1. +2 ve +3 veren boş yerler oyuncuya kalır. Eski kayıtların haritası ve yapıları değişmez.
- Hedeflerin kimliği, sırası ve sayısı aynı. Yalnız iki hedef: demirci -> "İkinci demirciyi kur" (2), mills -> "İkinci değirmeni ve ikinci keresteyi kur". Bitmiş hedefler geri açılmaz.

## İşçi bedeli
- `worker_cost(n)`, n = toplam işçi. İlk alımlar 50'de kalır (5 işçi hedefi zorlaşmaz), sonra üstel artar. Başlangıç denemesi 1,07.

## API (`main.gd`)
- `placement_info(id: String, cell: Vector2i) -> Dictionary` : `{"bonus": int, "cells": Array[Vector2i]}` (bonusu veren hücreler)
- `building_bonus(node) -> int`
- `GameManager.worker_cost() -> int`

## Denge düzeltmesi (ekip lideri, baslangic_v3.md bulgusu üzerine)
Kısa yol + komşu bonusu + hazır demirci, işçi başına üretimi 4-5 katına çıkarıyor. Oyun zaten çabuk bitiyor.
- Hazır demirci taşıma artışı VERMEZ (yalnız taş için teslim yeri ve komşu bonusu). Yeni oyunda taşıma artışı 2. ve 3. demirciden gelir. Eski kayıtların `tool_level` değeri korunur.
- Hedef: işçi başına üretim, bugünkünün en çok 1,3 katı. Ayar kolu sırası: önce toplama süresi, sonra kaynak hücresinin miktarı/yenilenmesi. Bonus kuralı ve yollar değişmez.
- Geçme sınırı: hedeflerin bitişi hiçbir profilde bugünkünden erken değil; 15 yıldız 10. haftadan önce değil; ilk bira ve ilk 3 dakika bugünkünden yavaş değil.
