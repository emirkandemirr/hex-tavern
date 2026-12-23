extends RefCounted
# Taverna içinin kabuğu: açık hücre kümesinden zemin ve duvarlar (studio/tasarim/ic_parcalar.md).
# art-src/kit/interior.py içindeki shell() ve tavern_shell() ile aynı sonucu verir; test ikisini karşılaştırır.
#
# Hücre (q, r) içeride J = (2q + r tek mi, r) olur: yan komşu ±2, çapraz komşu ±1 sütun.
# Parça: [ad, x, z, y, dönüş]; x yarım modül (W/2), z çeyrek birim (arkaya eksi), y yüzde bir, dönüş 60 derece.

const W := 0.8660254
const START: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2)]
const GROW: Array[Vector2i] = [Vector2i(3, 0), Vector2i(2, 1), Vector2i(3, 2), Vector2i(1, 3), Vector2i(0, 3), Vector2i(2, 3)]   # açılış sırası
const GUEST: Array[Vector2i] = [Vector2i(-1, 0), Vector2i(-2, 0), Vector2i(-2, 1)]
const CELLAR: Array[Vector2i] = [Vector2i(4, 0), Vector2i(5, 0), Vector2i(4, 1)]
const GUEST_GATE := Vector2i(-1, 1)
const CELLAR_GATE := Vector2i(3, 1)


static func j(c: Vector2i) -> Vector2i:
	return Vector2i(2 * c.x + (c.y & 1), c.y)


static func cell(k: Vector2i) -> Vector2i:
	return Vector2i(floori((k.x - (k.y & 1)) / 2.0), k.y)


static func at(c: Vector2i) -> Vector3:
	return Vector3(j(c).x * W, 0.0, 1.5 * c.y)


# Parçanın sahnedeki yeri
static func place(p: Array) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, p[4] * PI / 3.0), Vector3(p[1] * W / 2.0, p[3] / 100.0, p[2] / 4.0))


static func entrance(opened: Array) -> Vector2i:
	return Vector2i(1, 3) if Vector2i(1, 3) in opened else Vector2i(1, 2)


# Oyundaki salon. opened: açılan salon hücreleri, sides: açılan oda hücreleri, locked: arsa görünenler
static func tavern(opened: Array, sides: Array = [], locked: Array = []) -> Dictionary:
	var cells := START.duplicate()
	cells.append_array(opened)
	cells.append_array(sides)
	var stone: Array[Vector2i] = [Vector2i(2, 0), entrance(opened)]
	var mods := {}
	var row := ["duvar", "duvar", "duvar_pencere", "duvar_kapi", "duvar", "duvar", "duvar_pencere", "duvar_payanda"]
	for i in row.size():
		mods[Vector2i(i - 1, 0)] = row[i]
	row = ["duvar_payanda", "duvar_pencere", "duvar", "duvar_pencere"]
	for i in 4:
		mods[Vector2i(i - 5, 0)] = row[i]
		for r in 2:
			mods[Vector2i(7 + i, r)] = "duvar_tas"
	var walls := []
	var halves := {}
	if GUEST.any(func(c): return c in sides):
		cells.append(GUEST_GATE)
		stone.append(GUEST_GATE)
		walls.append([GUEST_GATE, "gecit_kapi"])
		if GUEST[0] in sides:
			walls.append([Vector2i(0, 0), "kenar"])
		if GUEST[1] in sides and GUEST[2] in sides:
			halves[Vector2i(-3, 1)] = 1
	if CELLAR.any(func(c): return c in sides):
		cells.append(CELLAR_GATE)
		stone.append(CELLAR_GATE)
		stone.append_array(CELLAR.filter(func(c): return c in sides))
		walls.append([CELLAR_GATE, "gecit_kapi"])
		if CELLAR[0] in sides:
			walls.append([Vector2i(4, 0), "kenar"])
		if CELLAR[1] in sides and CELLAR[2] in sides:
			halves[Vector2i(5, 1)] = -1
	return shell(cells, stone, halves, mods, walls, locked)


# Döner: {parts, cells: {J: true}, half: {J: zemin yönü ±1}, backs: {(modül, r): true}}
static func shell(cells: Array, stone: Array = [], halves := {}, mods := {}, walls: Array = [], locked: Array = []) -> Dictionary:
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
