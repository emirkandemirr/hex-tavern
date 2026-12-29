extends RefCounted
# Taverna salonunun kabuğu: açık hücre kümesinden zemin ve duvarlar (studio/tasarim/ic_parcalar.md).
# art-src/kit/interior.py içindeki shell() ile aynı sonucu verir; test ikisini karşılaştırır.
# Hangi hücrelerin olduğu ve girişin yeri kuraldır, interior.gd'de durur.
#
# Hücre (q, r) içeride J = (2q + r tek mi, r) olur: yan komşu ±2, çapraz komşu ±1 sütun.
# Parça: [ad, x, z, y, dönüş]; x yarım modül (W/2), z çeyrek birim (arkaya eksi), y yüzde bir, dönüş 60 derece.

const Rules = preload("res://Scripts/Managers/interior.gd")
const AIR := 1.25                 # yerler modelden bu kadar geniş: eşya aynı boyda kalır, aralarında yürünecek yol açılır
const W := 0.8660254 * AIR
const ROW := 1.5 * AIR           # sıra adımı
const BACK := 0.5 * AIR          # hücre ortasından arka duvara


static func j(c: Vector2i) -> Vector2i:
	return Vector2i(2 * c.x + (c.y & 1), c.y)


static func cell(k: Vector2i) -> Vector2i:
	return Vector2i(floori((k.x - (k.y & 1)) / 2.0), k.y)


static func at(c: Vector2i) -> Vector3:
	return Vector3(j(c).x * W, 0.0, ROW * c.y)


# Parçanın sahnedeki yeri
static func place(p: Array) -> Transform3D:
	var n: String = p[0]
	var size := Vector3(AIR, 1, AIR)            # zemin iki yöne, duvar yalnız boyuna uzar; direk aynı kalır
	if n.begins_with("duvar"):
		size.z = 1.0
	elif n.ends_with("direk"):
		size = Vector3.ONE
	elif not n.begins_with("zemin") and n != "arsa":
		size.x = 1.0
	return Transform3D(Basis.from_scale(size) * Basis(Vector3.UP, p[4] * PI / 3.0), Vector3(p[1] * W / 2.0, p[3] / 100.0, p[2] / 4.0 * AIR))


# Oyundaki taverna. opened: açılan salon hücreleri, locked: arsa görünenler, rooms: açılan oda hücreleri, hearth: ocağın hücresi
static func tavern(opened: Array, locked: Array = [], rooms: Array = [], hearth := Rules.HEARTH, loft: Array = []) -> Dictionary:
	var cells: Array = Rules.START + opened + rooms + loft
	var stone: Array = [hearth, Rules.entrance(opened)]
	var mods := {}
	var row := ["duvar", "duvar", "duvar_pencere", "duvar_kapi", "duvar", "duvar", "duvar_pencere", "duvar_payanda"]
	for i in row.size():
		mods[Vector2i(i - 1, 0)] = row[i]
	row = ["duvar_payanda", "duvar_pencere", "duvar", "duvar_pencere"]
	for i in 4:
		mods[Vector2i(i - 5, 0)] = row[i]
		for r in 2:
			mods[Vector2i(7 + i, r)] = "duvar_tas"
	row = ["duvar_payanda", "duvar_pencere", "duvar", "duvar_pencere", "duvar_pencere", "duvar", "duvar_pencere", "duvar_payanda"]
	for i in row.size():      # üst kat
		mods[Vector2i(39 + i, 0)] = row[i]
	for i in 9:      # mahzen
		for r in 2:
			mods[Vector2i(79 + i, r)] = "duvar_tas"
	stone.append_array(loft.filter(func(c): return Rules.floor_of(c) < 0))
	var walls := []
	var halves := {}
	if Rules.GUEST.any(func(c): return c in rooms):
		cells.append(Rules.GUEST_GATE)
		stone.append(Rules.GUEST_GATE)
		walls.append([Rules.GUEST_GATE, "gecit_kapi"])
		if Vector2i(-1, 0) in rooms:
			walls.append([Vector2i(0, 0), "kenar"])
		if Vector2i(-2, 0) in rooms and Vector2i(-2, 1) in rooms:
			halves[Vector2i(-3, 1)] = 1
	if Rules.CELLAR.any(func(c): return c in rooms):
		cells.append(Rules.CELLAR_GATE)
		stone.append(Rules.CELLAR_GATE)
		stone.append_array(Rules.CELLAR.filter(func(c): return c in rooms))
		walls.append([Rules.CELLAR_GATE, "gecit_kapi"])
		if Vector2i(4, 0) in rooms and Vector2i(3, 0) in opened:      # salonun köşesi kapalıysa duvar kendiliğinden gelir
			walls.append([Vector2i(4, 0), "kenar"])
		if Vector2i(5, 0) in rooms and Vector2i(4, 1) in rooms:
			halves[Vector2i(5, 1)] = -1
	return shell(cells, stone, mods, locked, halves, walls)


# Döner: {parts, cells: {J: true}, half: {J: zemin yönü ±1}, backs: {(modül, r): true}}
static func shell(cells: Array, stone: Array = [], mods := {}, locked: Array = [], halves := {}, walls: Array = []) -> Dictionary:
	var open := {}
	for c in cells:
		open[j(c)] = true
	var rock := {}
	for c in stone:
		rock[j(c)] = true
	var half := {}
	for c in halves:
		if not open.has(j(c)):
			half[j(c)] = halves[c]
	# çentik: bir yanda üç komşu dolu, karşı yan boş -> yarım hücre
	for k in open:
		for d in [-2, 2]:
			var n: Vector2i = k + Vector2i(d, 0)
			if open.has(n):
				continue
			for s in [1, -1]:
				if open.has(n + Vector2i(2 * s, 0)) and open.has(n + Vector2i(s, -1)) and open.has(n + Vector2i(s, 1)) and not open.has(n - Vector2i(2 * s, 0)):
					half[n] = s
	var out := []
	for k in open:
		var st: bool = rock.has(k)
		out.append(["zemin_tas" if st else "zemin_ahsap", 2 * k.x, 6 * k.y, 0, 0 if st else posmod(floori((k.x + k.y) / 2.0), 3)])
	for k in half:
		var s: int = half[k]
		out.append(["zemin_tas_yarim" if rock.has(k + Vector2i(2 * s, 0)) else "zemin_ahsap_yarim", 2 * k.x, 6 * k.y, 0, 0 if s > 0 else 3])
	for c in locked:
		if not open.has(j(c)):
			out.append(["arsa", 2 * j(c).x, 6 * c.y, -28, 0])

	var up := func(k: Vector2i, s: int) -> bool:      # üst eğik kenar boş mu
		var n := k + Vector2i(s, -1)
		return not open.has(n) and half.get(n, 0) != -s
	var backs := {}
	var segs := []      # yan duvarlar: [x, arka uç, ön uç]
	for k in open:
		for s in [-1, 1]:
			if up.call(k, s):
				var m := Vector2i(k.x + (s - 1) / 2, k.y)
				backs[m] = true
				out.append([mods.get(m, "duvar"), 2 * m.x + 1, 6 * k.y - 2, 0, 0])
			var side: Vector2i = k + Vector2i(2 * s, 0)
			if not open.has(side) and half.get(side, 0) != -s:
				var x: int = k.x + s
				out.append(["yan_inis" if up.call(k, s) else "yan_alcak", 2 * x, 6 * k.y, 0, 0])
				segs.append([x, 6 * k.y - 2, 6 * k.y + 2])
				if open.has(k + Vector2i(s, 1)):
					out.append(["yan_ek", 2 * x, 6 * k.y + 3, 0, 0])
					segs.append([x, 6 * k.y + 2, 6 * k.y + 4])
	for k in half:
		out.append(["yan_yarim", 2 * k.x, 6 * k.y, 0, 0])
		segs.append([k.x, 6 * k.y - 4, 6 * k.y + 4])
	for w in walls:
		var k := j(w[0])
		if w[1] == "kenar":
			out.append(["yan_inis" if up.call(k, -1) else "yan_alcak", 2 * k.x - 2, 6 * k.y, 0, 0])
			segs.append([k.x - 1, 6 * k.y - 2, 6 * k.y + 2])
		else:
			out.append([w[1], 2 * k.x, 6 * k.y, 0, 0])
			segs.append([k.x, 6 * k.y - 4, 6 * k.y + 4])

	var posts := {}
	for m in backs:
		for e in [0, 1]:
			if not backs.has(m + Vector2i(1 if e == 1 else -1, 0)):
				posts[Vector2i(m.x + e, 6 * m.y - 2)] = true
	for p in posts:
		out.append(["kose_direk", 2 * p.x, p.y, 0, 0])
	# arkası duvara bağlanmayan yan: korkuluk
	var rails := {}
	for n in segs.size():
		var g: Array = segs[n]
		var long: int = g[2] - g[1]
		var e := ["yan_alcak" if long == 4 else "yan_yarim", 2 * g[0], (g[1] + g[2]) / 2, 0, 0]
		if long == 2 or _tied(g[0], g[1], segs, backs):
			continue
		var i := out.find(e)
		if i < 0:
			continue
		out.remove_at(i)
		rails[n] = true
		for d in ([0] if long == 4 else [-2, 2]):
			out.append(["korkuluk", 2 * g[0], e[2] + d, 0, 0])
	var ends := {}
	for n in segs.size():
		if rails.has(n):
			continue
		var g: Array = segs[n]
		for z in [g[1], g[2]]:
			var joined := _on_back(g[0], z, backs)
			for m in segs.size():
				joined = joined or (m != n and segs[m][0] == g[0] and z in [segs[m][1], segs[m][2]])
			if not joined:
				ends[Vector2i(g[0], z)] = true
	for p in ends:
		out.append(["uc_direk", 2 * p.x, p.y, 0, 0])
	return {"parts": out, "cells": open, "half": half, "backs": backs}


static func _on_back(x: int, z: int, backs: Dictionary) -> bool:
	if posmod(z + 2, 6) != 0:
		return false
	var r := (z + 2) / 6
	return backs.has(Vector2i(x, r)) or backs.has(Vector2i(x - 1, r))


static func _tied(x: int, z: int, segs: Array, backs: Dictionary) -> bool:
	if _on_back(x, z, backs):
		return true
	for g in segs:
		if g[0] == x and g[2] == z and _tied(x, g[1], segs, backs):
			return true
	return false
