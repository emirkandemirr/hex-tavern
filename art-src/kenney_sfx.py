"""Kenney ses paketlerinden (CC0) oyunun sesleri: python3 art-src/kenney_sfx.py <paketlerin klasörü>
Başındaki sessizlik atılır, tek kanala iner, düzeyi aynı adlı eski sese eşitlenir (kod içindeki dB'ler değişmesin). ffmpeg ister."""
import array, math, os, subprocess, sys, wave
SRC = os.path.expanduser(sys.argv[1]); ROOT = os.path.join(os.path.dirname(__file__), "..", "Assets", "Audio")
R, I, C = "kenney_rpg-audio/Audio/", "kenney_impact-sounds/Audio/", "kenney_casino-audio/Audio/"
SR = 44100
# ad: (kaynaklar, en çok süre sn)
PICK = {
    "chop": ([R + "chop"] + [I + "impactWood_heavy_00%d" % i for i in (0, 1, 2)], .45),
    "pick": ([I + "impactMining_00%d" % i for i in range(5)], .5),
    "scythe": ([R + "knifeSlice", R + "knifeSlice2"], .45),
    "build": ([I + "impactPlank_medium_00%d" % i for i in range(4)], .5),
    "coin": ([R + "handleCoins", R + "handleCoins2"], .7),
    "dice": ([C + "dice-throw-%d" % i for i in (1, 2, 3)], .9),
    "clink": ([I + "impactGlass_light_00%d" % i for i in range(4)], .5),
}
def load(p):
    b = subprocess.run(["ffmpeg", "-v", "error", "-i", p, "-ac", "1", "-ar", str(SR), "-f", "f32le", "-"], capture_output=True, check=True).stdout
    a = array.array("f"); a.frombytes(b); return a
def loud(a):      # en gür 80 ms
    n = int(.08 * SR); return max(math.sqrt(sum(x * x for x in a[i:i + n]) / n) for i in range(0, max(1, len(a) - n), n // 4))
os.makedirs(os.path.join(ROOT, "Kenney"), exist_ok=True)
for name, (files, cap) in PICK.items():
    want = loud(load(os.path.join(ROOT, "SFX", name + ".wav")))
    for k, f in enumerate(files):
        a = load(os.path.join(SRC, f + ".ogg")); top = max(map(abs, a))
        i0 = max(0, next(i for i, x in enumerate(a) if abs(x) > top * .04) - 60); a = a[i0:i0 + int(cap * SR)]
        g = want / loud(a); peak = max(map(abs, a)) * g
        if peak > .95: g *= .95 / peak
        fade = min(len(a), int(.06 * SR)); m = len(a)
        out = array.array("h", (int(x * g * (min(1, (m - i) / fade)) * 32767) for i, x in enumerate(a)))
        w = wave.open(os.path.join(ROOT, "Kenney", "%s_%d.wav" % (name, k + 1)), "wb"); w.setparams((1, 2, SR, 0, "NONE", "")); w.writeframes(out.tobytes()); w.close()
        print("%-7s %d  %.2f sn  düzey %.1f dB (hedef %.1f)%s" % (name, k + 1, m / SR, 20 * math.log10(loud(a) * g), 20 * math.log10(want), "  tepeye dayandı" if peak > .95 else ""))
