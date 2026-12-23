// sim.sh çıktılarını (birden çok tohum) özetler: ekonomi.md (c) bot ölçütleri
import fs from 'fs';
const R = {}, S = {};
for (const l of fs.readFileSync(0, 'utf8').split('\n')) {
  const c = l.trim().split(/\s+/);
  if (/^(usta|acemi|yigan) +\d/.test(l)) (R[c[0]] ??= []).push({ w: +c[1], inc: +c[2], gold: +c[4], after: +c[15], beer: +c[5], isci: +c[10], bolge: +c[11], star: +c[13], rate: +c[16], wait: +c[17], wood: +c[18], stone: +c[19], made: +c[20], ord: +c[6], fail: +c[7] });
  if (l.startsWith('FAIL')) console.log(l);
  if (l.startsWith('SIM')) for (const m of l.matchAll(/(usta|acemi|yigan) hedef (.*?), yigilan (-?\d+).*?efsane (yok|hafta (\d+)), yildiz (\d+), solen (\d+)\/(\d+)(?:, ilk bira [\d.]+ sn, gorev promise (\d+)\/(\d+), rival (\d+)\/(\d+), dice (\d+)\/(\d+), hatir \+(\d+) -(\d+))?/g))
    (S[m[1]] ??= []).push({ goal: m[2], legend: m[5] ? +m[5] : null, stars: +m[6], ok: +m[7], all: +m[8], q: m.slice(9, 17).map(Number) });
}
const sum = (s, i) => s.reduce((x, y) => x + (y.q[i] || 0), 0);
const avg = a => a.length ? a.reduce((x, y) => x + y, 0) / a.length : NaN, r = Math.round;
for (const k in R) {
  const s = S[k], L = s.filter(x => x.legend).map(x => x.legend), W = Math.max(...R[k].map(x => x.w));
  const wk = f => Array.from({ length: W }, (_, i) => r(avg(R[k].filter(x => x.w == i + 1).map(f))));
  const after = wk(x => x.after).slice(0, -1), before = wk(x => x.gold);   // son hafta davet alınmaz
  const late = f => avg(R[k].filter(x => x.w > W - 6).map(f));
  const grow = f => { const a = wk(x => x[f]); return r((a[W - 1] - a[W - 7]) / 6); };
  console.log(`${k}: 15 yıldız haftası ort ${avg(L).toFixed(1)} (${L.length}/${s.length}: ${s.map(x => x.legend ?? 'yok').join(' ')}) | şölen başarı %${r(100 * avg(s.map(x => x.ok / x.all)))} (ort ${avg(s.map(x => x.ok)).toFixed(1)} başarı, ${avg(s.map(x => x.all - x.ok)).toFixed(1)} kayıp) | hedefler ${s.map(x => x.goal).join(' ')}`);
  console.log(`  sipariş     teslim ${avg(R[k].map(x => x.ord)).toFixed(1)}/hafta, kaçan %${r(100 * avg(R[k].map(x => x.fail)) / avg(R[k].map(x => x.ord + x.fail)))}, bekleyen ort ${avg(R[k].map(x => x.wait)).toFixed(2)}, haftalık gelir ort ${r(avg(R[k].map(x => x.inc)))}\n  oturmuş     (son 6 hafta) haftada altın ${r(late(x => x.inc))}, artan odun ${grow('wood')}, artan taş ${grow('stone')}, bira ${r(late(x => x.made))} (satılan ${r(late(x => x.beer))})\n  görev       ${['söz', 'hancı', 'zar'].map((n, i) => `${n} ${sum(s, 2 * i)}/${sum(s, 2 * i + 1)}`).join(', ')}, hatır +${(sum(s, 6) / s.length).toFixed(1)} -${(sum(s, 7) / s.length).toFixed(1)}\n  üretim/işçi ${Array.from({ length: W }, (_, i) => avg(R[k].filter(x => x.w == i + 1).map(x => x.rate)).toFixed(1)).join(' ')}\n  işçi        ${wk(x => x.isci).join(' ')}\n  bira        ${wk(x => x.beer).join(' ')}\n  bölge       ${wk(x => x.bolge).join(' ')}\n  yıldız      ${wk(x => x.star).join(' ')}\n  gelir       ${wk(x => x.inc).join(' ')}\n  kasa önce   ${before.join(' ')}   (6. hafta ${before[5]}, en yüksek ${Math.max(...before)})\n  kasa sonra  ${after.join(' ')}   (davet ödendikten sonra; 6. hafta ${after[5]}, en yüksek ${Math.max(...after)})`);
}
