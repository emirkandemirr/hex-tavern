// Her varlık gerçekten içe aktarılmış mı? Godot bozuk dosyada yalnız ilk seferde hata yazar, sonra susar; bu denetim susmaz.
import fs from 'fs';
import path from 'path';
import crypto from 'crypto';
const bad = []; let n = 0;
function walk(dir) {
  const es = fs.readdirSync(dir, { withFileTypes: true });
  if (es.some(e => e.name === '.gdignore')) return;
  for (const e of es) {
    const p = path.posix.join(dir, e.name);
    if (e.isDirectory()) { if (!e.name.startsWith('.')) walk(p); }
    else if (e.name.endsWith('.import')) check(p);
  }
}
function check(p) {
  const src = p.slice(0, -7), t = fs.readFileSync(p, 'utf8');
  if (!fs.existsSync(src) || /^importer="(keep|skip)"/m.test(t)) return;   // kaynağı silinmiş ya da bilerek aktarılmayan
  n++;
  if (/^valid=false/m.test(t)) return bad.push(src + ': içe aktarılamadı (valid=false)');
  const dest = [...(t.match(/^dest_files=\[(.*)\]/m)?.[1] ?? '').matchAll(/"res:\/\/([^"]+)"/g)].map(m => m[1]);
  if (!dest.length) return bad.push(src + ': çıktısı yok');
  const miss = dest.find(d => !fs.existsSync(d));
  if (miss) return bad.push(`${src}: eksik ${miss}`);
  const sum = dest[0].replace(/(-[0-9a-f]{32})\..*$/, '$1.md5');
  const was = fs.existsSync(sum) && fs.readFileSync(sum, 'utf8').match(/source_md5="(\w+)"/)?.[1];
  if (was !== crypto.createHash('md5').update(fs.readFileSync(src)).digest('hex')) bad.push(src + ': çıktı eski, dosyanın son hali içe aktarılamadı');
}
walk('.');
for (const b of bad) console.log('BOZUK', b);
console.log(`IMPORT ${n} varlık, ${bad.length} hatalı`);
process.exit(bad.length || !n ? 1 : 0);
