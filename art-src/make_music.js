// Taverna ezgisi (CC0, kendi üretimimiz): node art-src/make_music.js -> Assets/Audio/Music/{gunduz,aksam}.wav
// İki katman aynı uzunlukta ve aynı anda çalar: gündüz lavta; akşam üstüne flüt ve çerçeve davul biner (Scripts/FX/sound.gd).
const fs = require("fs"), path = require("path");
const SR = 22050, OUT = path.join(__dirname, "..", "Assets", "Audio", "Music"), BEAT = 0.6, BARS = 32, N = Math.round(BARS * 3 * BEAT * SR);
fs.mkdirSync(OUT, { recursive: true });
let seed = 7; const rnd = () => (seed = (seed * 16807) % 2147483647) / 2147483647 * 2 - 1;
const hz = m => 440 * Math.pow(2, (m - 69) / 12);
const add = (out, a, at, g) => { const o = Math.floor(at * SR); for (let i = 0; i < a.length; i++) out[(o + i) % N] += a[i] * g; };      // sonu başa sarar
function wav(name, s) {
  const b = Buffer.alloc(44 + N * 2 + 68), c = 44 + N * 2;
  b.write("RIFF", 0); b.writeUInt32LE(36 + N * 2 + 68, 4); b.write("WAVEfmt ", 8); b.writeUInt32LE(16, 16); b.writeUInt16LE(1, 20); b.writeUInt16LE(1, 22);
  b.writeUInt32LE(SR, 24); b.writeUInt32LE(SR * 2, 28); b.writeUInt16LE(2, 32); b.writeUInt16LE(16, 34); b.write("data", 36); b.writeUInt32LE(N * 2, 40);
  for (let i = 0; i < N; i++) b.writeInt16LE(Math.round(Math.max(-1, Math.min(1, s[i])) * 32000), 44 + i * 2);
  // döngü bilgisi (smpl): Godot içe aktarırken kendisi okur
  b.write("smpl", c); b.writeUInt32LE(60, c + 4); b.writeUInt32LE(Math.round(1e9 / SR), c + 16); b.writeUInt32LE(60, c + 20); b.writeUInt32LE(1, c + 36); b.writeUInt32LE(N - 1, c + 56);
  fs.writeFileSync(path.join(OUT, name + ".wav"), b);
}
function norm(a, peak) { let m = 0; for (const x of a) m = Math.max(m, Math.abs(x)); return a.map(x => x * peak / m); }
// Çekilen tel (Karplus-Strong); soft: tırnak yerine parmak
function pluck(m, dur, soft = 0.5) {
  const p = SR / hz(m) - 0.5, L = Math.floor(p), fr = p - L, k = (1 - fr) / (1 + fr), d = new Float32Array(L), n = Math.floor(dur * SR), out = new Float32Array(n);
  let y = 0; for (let i = 0; i < L; i++) d[i] = y += (1 - soft) * (rnd() - y);
  const mean = d.reduce((s, x) => s + x, 0) / L; for (let i = 0; i < L; i++) d[i] -= mean;
  const loss = Math.pow(0.001, L / SR / (m < 55 ? 3.2 : 2.2)); let at = 0, last = 0, ax = 0, ay = 0;
  for (let i = 0; i < n; i++) {
    const x = d[at], lp = loss * 0.5 * (x + last); last = x;
    ay = k * (lp - ay) + ax; ax = lp; d[at] = ay; at = (at + 1) % L;
    out[i] = x * Math.min(1, (n - i) / (0.06 * SR));
  }
  return norm(out, 1);
}
// Flüt: yumuşak başlar, uzun notada titrer, hafif soluk
function flute(m, dur) {
  const n = Math.floor((dur + 0.12) * SR), out = new Float32Array(n); let ph = 0, air = 0;
  for (let i = 0; i < n; i++) {
    const t = i / SR, vib = Math.min(1, Math.max(0, (t - 0.35) * 2)) * Math.sin(2 * Math.PI * 4.8 * t);
    ph += 2 * Math.PI * hz(m) * (1 + 0.004 * vib) / SR; air += 0.25 * (rnd() - air);
    out[i] = (Math.sin(ph) + 0.22 * Math.sin(2 * ph) + 0.07 * Math.sin(3 * ph) + 0.05 * air) * Math.min(1, t / 0.07) * Math.min(1, (n - i) / (0.13 * SR)) * (1 + 0.08 * vib);
  }
  return out;
}
const drum = (f, d) => { let y = 0; return Float32Array.from({ length: Math.floor(0.45 * SR) }, (_, i) => { const t = i / SR; y += 0.2 * (rnd() - y); return (Math.sin(2 * Math.PI * f * t * (1 + 0.25 * Math.exp(-t * 40))) * Math.exp(-t * d) + y * Math.exp(-t * 60)) * Math.min(1, t * 500); }); };
const shake = () => { let l = 0; return Float32Array.from({ length: Math.floor(0.09 * SR) }, (_, i) => { const x = rnd(), h = x - l; l = x; return h * Math.exp(-i / SR * 55) * Math.min(1, i / SR * 200); }); };

// ---------- ezgi: re dor, 3/4 ----------
const CHORD = { Dm: [50, 57, 62, 65], C: [48, 55, 60, 64], F: [53, 57, 60, 65], G: [43, 55, 59, 62], Am: [45, 57, 60, 64] };
const A1 = ["Dm C Dm Am F C Dm Dm", [[69, 2], [74, 1], [72, 1.5], [71, .5], [67, 1], [69, 2], [65, 1], [64, 3], [65, 1], [67, 1], [69, 1], [67, 1.5], [65, .5], [64, 1], [62, 1], [64, 1], [65, 1], [62, 3]]];
const A2 = ["Dm C Dm Am F C Am Dm", [[69, 2], [74, 1], [72, 1.5], [71, .5], [67, 1], [69, 2], [65, 1], [64, 3], [72, 1], [69, 1], [65, 1], [67, 1.5], [69, .5], [67, 1], [64, 1], [67, 1], [64, 1], [62, 3]]];
const B = ["F C G Dm F C Am Dm", [[72, 2], [69, 1], [67, 1], [72, 1], [76, 1], [74, 1.5], [72, .5], [71, 1], [69, 3], [69, 1], [72, 1], [77, 1], [76, 1.5], [74, .5], [72, 1], [76, 1], [72, 1], [69, 1], [74, 3]]];
const SONG = [A1, A2, B, A2];

const day = new Float32Array(N), eve = new Float32Array(N), human = () => 0.012 * (rnd() + 1);
SONG.forEach(([chords, tune], part) => {
  const t0 = part * 24 * BEAT;
  chords.split(" ").forEach((c, bar) => {
    const t = t0 + bar * 3 * BEAT, n = CHORD[c];
    add(day, pluck(n[0], 2.4, 0.75), t + human(), 0.5);
    [1, 2, 3, 2].forEach((k, i) => { if (bar % 2 === 0 || i !== 3) add(day, pluck(n[k], 1.6, 0.7), t + (1 + i * 0.5) * BEAT + human(), 0.2 + 0.04 * (i === 0)); });
    // akşam: pes davul, iki kenar vuruşu, çıngırak
    add(eve, drum(82, 11), t, 0.55);
    for (const b of bar % 4 === 3 ? [1, 2, 2.5] : [1, 2]) add(eve, drum(165, 24), t + b * BEAT + human(), 0.2);
    for (let b = 0; b < 6; b++) add(eve, shake(), t + b * 0.5 * BEAT + human(), b % 2 ? 0.05 : 0.09);
    add(eve, pluck(n[0] + 12, 0.5, 0.6), t + BEAT, 0.12); add(eve, pluck(n[2], 0.5, 0.6), t + 2 * BEAT, 0.12);
  });
  let t = t0;
  for (const [m, len] of tune) {
    add(day, pluck(m, Math.min(2.2, len * BEAT + 0.7), 0.45), t + human(), part === 2 ? 0.26 : 0.42);
    if (part > 0) add(eve, flute(m + (part === 2 ? 0 : 12), len * BEAT * 0.94), t + human(), part === 2 ? 0.22 : 0.15);
    t += len * BEAT;
  }
});
// küçük ahşap oda
function room(a) { const o = Float32Array.from(a); for (const [d, g] of [[0.023, 0.3], [0.041, 0.24], [0.067, 0.18], [0.109, 0.12], [0.173, 0.07]]) { const k = Math.floor(d * SR); for (let i = 0; i < N; i++) o[(i + k) % N] += a[i] * g; } return o; }
wav("gunduz", norm(room(day), 0.7)); wav("aksam", norm(room(eve), 0.6));
console.log("ok", (N / SR).toFixed(1), "sn");
