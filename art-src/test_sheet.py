"""Test sheet: tum assetler 3x3 hex izgarasinda, oyun kamerasi/isigi, 1x piksel.
blender -b -P art-src/test_sheet.py  ->  onizleme/test_sheet.png"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import stylelock as S  # noqa: E402
import hex_cim, hex_toprak, bina_taverna, kaynak_agac, kaynak_tas_madeni, kaynak_bugday_tarlasi, bina_demirci, bina_zar_kulesi  # noqa: E402,E401

OUT = os.path.join(S.ROOT, "onizleme", "test_sheet.png")
W, H = 760, 620
LAYOUT = {  # (col,row): modul
    (0, 0): kaynak_agac, (1, 0): kaynak_tas_madeni, (2, 0): hex_cim,
    (0, 1): kaynak_bugday_tarlasi, (1, 1): bina_taverna, (2, 1): bina_zar_kulesi,
    (0, 2): bina_demirci, (1, 2): hex_toprak, (2, 2): hex_cim,
}


def run(live=False, out=OUT):
    S.begin(live, "Asset_test_sheet")
    mats = S.make_materials()
    c0 = S.hex_center(1, 1)
    for (col, row), mod in LAYOUT.items():
        x, y = S.hex_center(col, row)
        mod.build(mats, (x - c0[0], y - c0[1]), seed=3 + col + 2 * row)
    os.makedirs(os.path.dirname(out), exist_ok=True)
    S.render_to(out, W, H, center=(0.0, 0.0, 0.0))
    return out


if __name__ == "__main__":
    run(live=False)
