// Proseduel SFX (CC0, kendi uretimimiz): node art-src/make_sfx.js -> Assets/Audio/SFX/*.wav
const fs = require("fs"), path = require("path");
const SR = 22050, OUT = path.join(__dirname, "..", "Assets", "Audio", "SFX");
fs.mkdirSync(OUT, { recursive: true });
function wav(name, samples, loop = false) {
  const n = samples.length, b = Buffer.alloc(44 + n * 2);
  b.write("RIFF", 0); b.writeUInt32LE(36 + n * 2, 4); b.write("WAVEfmt ", 8);
  b.writeUInt32LE(16, 16); b.writeUInt16LE(1, 20); b.writeUInt16LE(1, 22);
  b.writeUInt32LE(SR, 24); b.writeUInt32LE(SR * 2, 28); b.writeUInt16LE(2, 32); b.writeUInt16LE(16, 34);
  b.write("data", 36); b.writeUInt32LE(n * 2, 40);
  for (let i = 0; i < n; i++) b.writeInt16LE(Math.max(-1, Math.min(1, samples[i])) * 32000 | 0, 44 + i * 2);
  // döngü bilgisi (smpl): Godot içe aktarırken kendisi okur, elle ayar gerekmez
  const c = Buffer.alloc(loop ? 68 : 0);
  if (loop) {
    c.write("smpl", 0); c.writeUInt32LE(60, 4); c.writeUInt32LE(Math.round(1e9 / SR), 16); c.writeUInt32LE(60, 20);
    c.writeUInt32LE(1, 36); c.writeUInt32LE(n - 1, 56); b.writeUInt32LE(36 + n * 2 + 68, 4);
  }
  fs.writeFileSync(path.join(OUT, name + ".wav"), Buffer.concat([b, c]));
}
const tone = (f, t, dur, decay, amp = 1) => (t < 0 || t > dur) ? 0 : amp * Math.sin(2 * Math.PI * f * t) * Math.exp(-t * decay) * Math.min(1, t * 400);
function render(dur, fn) { const n = Math.floor(dur * SR), a = new Float32Array(n); for (let i = 0; i < n; i++) a[i] = fn(i / SR); return a; }
let seed = 1; const rnd = () => (seed = (seed * 16807) % 2147483647) / 2147483647 * 2 - 1;

wav("collect", render(0.18, t => 0.35 * (tone(660, t, 0.18, 18) + tone(990, t - 0.05, 0.13, 20))));
wav("coin", render(0.3, t => 0.3 * (tone(1760, t, 0.3, 14) + 0.6 * tone(2637, t - 0.06, 0.24, 14))));
wav("build", render(0.35, t => 0.6 * tone(85, t, 0.35, 9) + 0.25 * rnd() * Math.exp(-t * 40)));
wav("chime", render(0.9, t => 0.3 * [523, 659, 784, 1047].reduce((s, f, i) => s + tone(f, t - i * 0.12, 0.7, 5), 0)));
wav("error", render(0.2, t => 0.3 * (tone(200, t, 0.2, 14) + tone(150, t - 0.07, 0.13, 14))));

// ---------- işler, zar ve taverna içi ----------
// Vurulan cisim: [frekans, sönme, güç] çınlamaları + kısa çarpma gürültüsü. Her ses kendi tohumuyla başlar.
const start = n => { seed = n; };
function lowpass(a, f) { const k = 1 - Math.exp(-2 * Math.PI * f / SR); let y = 0; return a.map(x => y += k * (x - y)); }
function highpass(a, f) { const l = lowpass(a, f); return a.map((x, i) => x - l[i]); }
function norm(a, peak) { let m = 0; for (const x of a) m = Math.max(m, Math.abs(x)); return a.map(x => x * peak / m); }
function mix(out, a, at, g) { const o = Math.floor(at * SR); for (let i = 0; i < a.length; i++) out[(o + i) % out.length] += a[i] * g; }
function hit(dur, modes, noise, noiseDecay, cut) {
  const n = lowpass(render(dur, t => rnd() * Math.exp(-t * noiseDecay)), cut);
  return render(dur, t => modes.reduce((s, [f, d, g]) => s + g * Math.sin(2 * Math.PI * f * t) * Math.exp(-t * d), 0) * Math.min(1, t * 900)).map((x, i) => x + noise * n[i]);
}
const fadeOut = a => a.map((x, i) => x * Math.min(1, (a.length - i) / (0.02 * SR)));

start(11);      // zar: iki zar tahta masada seker, aralık ve güç azalır
{
  const a = new Float32Array(Math.floor(0.62 * SR)); let t = 0, gap = 0.105, g = 1;
  for (let k = 0; k < 9; k++) {
    const f = 1 + 0.18 * rnd();
    mix(a, hit(0.09, [[420 * f, 70, 0.5], [1150 * f, 95, 0.5], [2350 * f, 130, 0.35]], 0.7, 260, 5000), t, g);
    t += gap * (0.75 + 0.25 * rnd()); gap *= 0.84; g *= 0.8;
  }
  wav("dice", fadeOut(norm(a, 0.5)));
}
start(21);      // balta: tok gövde + odun çatırtısı
wav("chop", fadeOut(norm(hit(0.26, [[155, 26, 0.9], [330, 38, 0.6], [710, 60, 0.35]], 1.3, 75, 2600), 0.6)));
start(31);      // kazma: taşta kısa çınlama
wav("pick", fadeOut(norm(hit(0.3, [[240, 50, 0.4], [1870, 24, 0.3], [2790, 30, 0.22], [4130, 42, 0.12]], 1.1, 110, 4200), 0.5)));
start(41);      // orak: kuru sap hışırtısı
wav("scythe", norm(highpass(lowpass(render(0.3, t => rnd() * Math.pow(Math.sin(Math.PI * Math.min(1, t / 0.3)), 2) * (0.6 + 0.4 * Math.sin(2 * Math.PI * 31 * t))), 4200), 900), 0.35));
start(51);      // kadeh tokuşturma: iki toprak kupa
{
  const a = new Float32Array(Math.floor(0.4 * SR));
  mix(a, hit(0.38, [[1240, 17, 0.5], [1985, 22, 0.35], [3320, 30, 0.2], [330, 45, 0.5]], 0.5, 200, 3500), 0, 1);
  mix(a, hit(0.3, [[1390, 19, 0.5], [2210, 25, 0.3], [350, 45, 0.4]], 0.4, 200, 3500), 0.028, 0.6);
  wav("clink", fadeOut(norm(a, 0.4)));
}

// İnsan sesi: ses teli darbesi iki ünlü süzgecinden geçer. sing(t) -> [ses yüksekliği Hz, güç, ünlü 0-4, soluk]
const VOWELS = [[730, 1150], [530, 1750], [330, 2100], [560, 900], [350, 800]];      // a e i o u
function voice(dur, sing) {
  const n = Math.floor(dur * SR), out = new Float32Array(n), z = [0, 0, 0, 0]; let ph = 0, f1 = 500, f2 = 1200, last = 0;
  for (let i = 0; i < n; i++) {
    const [f0, g, v, air] = sing(i / SR);
    ph = (ph + f0 / SR) % 1;
    const pulse = ph < 0.6 ? Math.pow(Math.sin(Math.PI * ph / 0.6), 2) : 0;
    const x = ((pulse - last) * 6 * (1 - air) + rnd() * 0.25 * (air + 0.08)) * g; last = pulse;
    f1 += (VOWELS[v][0] - f1) * 0.0012; f2 += (VOWELS[v][1] - f2) * 0.0012;
    let y = 0;
    for (let k = 0; k < 2; k++) {
      const f = k ? f2 : f1, r = Math.exp(-Math.PI * (k ? 130 : 90) / SR);
      const w = x + 2 * r * Math.cos(2 * Math.PI * f / SR) * z[k * 2] - r * r * z[k * 2 + 1];
      z[k * 2 + 1] = z[k * 2]; z[k * 2] = w; y += w * (1 - r) * (k ? 0.55 : 1);
    }
    out[i] = y;
  }
  return out;
}
// Küçük ahşap oda: kısa yankılar döngünün başına sarar, ek yeri duyulmaz
function room(a, g) { const o = Float32Array.from(a); for (const [d, k] of [[0.019, 0.5], [0.031, 0.42], [0.047, 0.34], [0.071, 0.25], [0.103, 0.16]]) mix(o, a, d, g * k); return o; }
const pick = k => Math.min(k - 1, Math.floor((rnd() + 1) / 2 * k));
const between = (a, b) => a + (b - a) * (rnd() + 1) / 2;

start(61);      // taverna uğultusu: 13 kişi, sözler seçilmez
{
  const LEN = 22, a = new Float32Array(LEN * SR);
  for (let p = 0; p < 13; p++) {
    const base = p % 3 ? between(92, 140) : between(170, 225), far = between(0.35, 1);
    let t = between(0, 3);
    while (t < LEN - 1) {
      const syl = [], n = 4 + pick(9); let d = 0;
      for (let k = 0; k < n; k++) { const l = between(0.12, 0.25); syl.push([d, l, pick(5), between(0.55, 1), between(0.9, 1.14)]); d += l; }
      const say = voice(d + 0.05, u => {
        const s = syl.find(x => u < x[0] + x[1]); if (!s) return [base, 0, 0, 0];
        const q = (u - s[0]) / s[1];
        return [base * s[4] * (1.08 - 0.16 * u / d), s[3] * Math.pow(Math.sin(Math.PI * q), 0.7), s[2], 0.12];
      });
      mix(a, say, t, far); t += d + between(0.3, 2.2);
    }
  }
  wav("murmur", norm(highpass(highpass(lowpass(lowpass(room(a, 0.8), 2000), 3000), 260), 260), 0.5), true);
}
// gülme: "ha ha ha", her hece biraz alçalır
for (const [name, sd, f, n, v] of [["laugh1", 71, 150, 6, 0], ["laugh2", 81, 245, 7, 1], ["laugh3", 91, 118, 4, 3]]) {
  start(sd); const step = 0.17, pad = new Float32Array(Math.floor((n * step + 0.4) * SR));
  mix(pad, voice(n * step, t => {
    const k = Math.floor(t / step), q = (t / step) % 1;
    return [f * (1.28 - 0.07 * k) * (1.05 - 0.12 * q), (1 - 0.1 * k) * (q < 0.68 ? Math.sin(Math.PI * q / 0.68) : 0), v, q < 0.2 ? 0.85 : 0.18];
  }), 0, 1);
  wav(name, fadeOut(norm(highpass(lowpass(room(pad, 0.8), 2800), 240), 0.4)));
}
start(101);      // ocak: alçak soluk + seyrek çıtırtı
{
  const LEN = 13, N = LEN * SR, F = SR, raw = new Float32Array(N + F);
  for (let i = 0; i < raw.length; i++) raw[i] = rnd();
  const low = lowpass(lowpass(raw, 190), 420), a = new Float32Array(N);
  for (let i = 0; i < N; i++) {      // baş ve son 1 sn iç içe geçer
    const x = i < F ? low[i] * Math.sqrt(i / F) + low[N + i] * Math.sqrt(1 - i / F) : low[i];
    a[i] = x * 1.5 * (1 + 0.3 * Math.sin(2 * Math.PI * 3 * i / N) + 0.2 * Math.sin(2 * Math.PI * 11 * i / N));
  }
  for (let t = 0; t < LEN; t += -Math.log((rnd() + 1) / 2 + 1e-6) * 0.16) {
    const g = Math.pow((rnd() + 1) / 2, 3), f = between(900, 3400);
    mix(a, hit(0.035, [[f, 190, 0.5]], 1, 330, 6000), t, 0.05 + 0.55 * g);
  }
  wav("hearth", norm(highpass(a, 140), 0.5), true);
}
console.log("ok");
