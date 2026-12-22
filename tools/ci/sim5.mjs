// sim.sh çıktılarını (birden çok tohum) özetler: ekonomi.md (c) bot ölçütleri
import fs from 'fs';
const R = {}, S = {};
for (const l of fs.readFileSync(0, 'utf8').split('\n')) {
  const c = l.trim().split(/\s+/);
  if (/^(usta|acemi) +\d/.test(l)) (R[c[0]] ??= []).push({ w: +c[1], inc: +c[2], gold: +c[4], after: +c[15] });
  if (l.startsWith('FAIL')) console.log(l);
  if (l.startsWith('SIM')) for (const m of l.matchAll(/(usta|acemi) hedef (.*?), yigilan (-?\d+).*?efsane (yok|hafta (\d+)), yildiz (\d+), solen (\d+)\/(\d+)/g))
    (S[m[1]] ??= []).push({ goal: m[2], legend: m[5] ? +m[5] : null, stars: +m[6], ok: +m[7], all: +m[8] });
}
const avg = a => a.length ? a.reduce((x, y) => x + y, 0) / a.length : NaN, r = Math.round;
for (const k in R) {
  const s = S[k], L = s.filter(x => x.legend).map(x => x.legend), W = Math.max(...R[k].map(x => x.w));
  const wk = f => Array.from({ length: W }, (_, i) => r(avg(R[k].filter(x => x.w == i + 1).map(f))));
  const after = wk(x => x.after).slice(0, -1), before = wk(x => x.gold);   // son hafta davet alınmaz
  console.log(`${k}: 15 yıldız haftası ort ${avg(L).toFixed(1)} (${L.length}/${s.length}: ${s.map(x => x.legend ?? 'yok').join(' ')}) | şölen başarı %${r(100 * avg(s.map(x => x.ok / x.all)))} (ort ${avg(s.map(x => x.ok)).toFixed(1)} başarı, ${avg(s.map(x => x.all - x.ok)).toFixed(1)} kayıp) | hedefler ${s.map(x => x.goal).join(' ')}`);
  console.log(`  gelir       ${wk(x => x.inc).join(' ')}\n  kasa önce   ${before.join(' ')}   (6. hafta ${before[5]}, en yüksek ${Math.max(...before)})\n  kasa sonra  ${after.join(' ')}   (davet ödendikten sonra; 6. hafta ${after[5]}, en yüksek ${Math.max(...after)})`);
}
