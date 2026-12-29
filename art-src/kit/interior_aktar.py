"""Taverna içi parçalarını oyuna aktarır: Assets/Models/ic_<ad>.glb. Şekiller interior.py'den aynen gelir.

    blender -b -P art-src/kit/interior_aktar.py                       bütün parçalar (elenen kemerli geçit hariç)
    blender -b -P art-src/kit/interior_aktar.py -- kabuk <dosya>      yalnız kabuk örnekleri: GDScript kabuğu bununla karşılaştırılır
Kabuk örneği satırı: [hücreler, [[parça, x, y, z, dönüş], ...]]; x W/2, y ve z 1/100, dönüş 60 derece birimiyle tam sayıdır.
"""
import json, math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import interior as I, kit

SKIP = {"gecit_kemer"}

def pack(out):
    return sorted([n, round(x / I.W * 2), round(y * 100), round(z * 100), round(r / (math.pi / 3)) % 6] for n, x, y, z, r in out)

def shells(path):
    rows = []
    for o in I.subsets(I.GROW): rows.append({"tur": "salon", "acik": o, "yan": [], "kabuk": pack(I.tavern_shell(o, locked=I.GROW)[0])})
    for s in I.subsets(I.GUEST + I.CELLAR): rows.append({"tur": "yan", "acik": I.GROW, "yan": s, "kabuk": pack(I.tavern_shell(I.GROW, s)[0])})
    for k in range(100): c = I.grow(k); rows.append({"tur": "rastgele", "acik": sorted(c), "yan": [], "kabuk": pack(I.shell(c)[0])})
    step = 1 if "hepsi" in sys.argv else 7      # projedeki örnek kısa: her yedincisi
    json.dump(rows[::step], open(path, "w", encoding="utf8"), separators=(",", ":")); print("KABUK", len(rows[::step]))

if __name__ == "__main__":
    a = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    if a[:1] == ["kabuk"]: shells(os.path.abspath(a[1]))
    else: kit.export({"ic_" + n: I.geo(n) for n in (a or I.NAMES) if n not in SKIP})
