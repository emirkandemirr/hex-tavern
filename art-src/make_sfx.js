// Proseduel SFX (CC0, kendi uretimimiz): node art-src/make_sfx.js -> Assets/Audio/SFX/*.wav
const fs = require("fs"), path = require("path");
const SR = 22050, OUT = path.join(__dirname, "..", "Assets", "Audio", "SFX");
fs.mkdirSync(OUT, { recursive: true });
function wav(name, samples) {
  const n = samples.length, b = Buffer.alloc(44 + n * 2);
  b.write("RIFF", 0); b.writeUInt32LE(36 + n * 2, 4); b.write("WAVEfmt ", 8);
  b.writeUInt32LE(16, 16); b.writeUInt16LE(1, 20); b.writeUInt16LE(1, 22);
  b.writeUInt32LE(SR, 24); b.writeUInt32LE(SR * 2, 28); b.writeUInt16LE(2, 32); b.writeUInt16LE(16, 34);
  b.write("data", 36); b.writeUInt32LE(n * 2, 40);
  for (let i = 0; i < n; i++) b.writeInt16LE(Math.max(-1, Math.min(1, samples[i])) * 32000 | 0, 44 + i * 2);
  fs.writeFileSync(path.join(OUT, name + ".wav"), b);
}
const tone = (f, t, dur, decay, amp = 1) => (t < 0 || t > dur) ? 0 : amp * Math.sin(2 * Math.PI * f * t) * Math.exp(-t * decay) * Math.min(1, t * 400);
function render(dur, fn) { const n = Math.floor(dur * SR), a = new Float32Array(n); for (let i = 0; i < n; i++) a[i] = fn(i / SR); return a; }
let seed = 1; const rnd = () => (seed = (seed * 16807) % 2147483647) / 2147483647 * 2 - 1;

wav("collect", render(0.18, t => 0.35 * (tone(660, t, 0.18, 18) + tone(990, t - 0.05, 0.13, 20))));
wav("coin", render(0.3, t => 0.3 * (tone(1760, t, 0.3, 14) + 0.6 * tone(2637, t - 0.06, 0.24, 14))));
wav("build", render(0.35, t => 0.6 * tone(85, t, 0.35, 9) + 0.25 * rnd() * Math.exp(-t * 40)));
wav("chime", render(0.9, t => 0.3 * [523, 659, 784, 1047].reduce((s, f, i) => s + tone(f, t - i * 0.12, 0.7, 5), 0)));
wav("dice", render(0.4, t => { let s = 0; for (const k of [0, 0.07, 0.15, 0.24]) if (t >= k && t < k + 0.04) s += 0.35 * rnd() * Math.exp(-(t - k) * 90); return s; }));
wav("error", render(0.2, t => 0.3 * (tone(200, t, 0.2, 14) + tone(150, t - 0.07, 0.13, 14))));
console.log("ok");
