// Model denetimi: üçgen bütçesi, izinli malzemeler, tutarlı yüzey yönü, hex ayak izi.
import fs from "fs"; import path from "path";
const dirs = process.argv.slice(2).length ? process.argv.slice(2) : ["Assets/Models"];
const budget = n => n.startsWith("tile_") ? 1500 : n.startsWith("building_") ? 3500 : n.startsWith("char_") ? 800 : 500;
const KNOWN = ["tile_wheat"];   // bilinen borç: düzelince listeden çıkar
let bad = 0, count = 0;
for (const d of dirs) for (const f of fs.existsSync(d) ? fs.readdirSync(d).filter(f => f.endsWith(".glb")) : []) {
  count++; const n = f.slice(0, -4), b = fs.readFileSync(path.join(d, f)), err = [];
  const jl = b.readUInt32LE(12), g = JSON.parse(b.subarray(20, 20 + jl)), bin = b.subarray(28 + jl);
  const acc = i => { const a = g.accessors[i], v = g.bufferViews[a.bufferView], o = (v.byteOffset || 0) + (a.byteOffset || 0);
    const c = { SCALAR: 1, VEC2: 2, VEC3: 3 }[a.type], sz = { 5121: 1, 5123: 2, 5125: 4, 5126: 4 }[a.componentType], st = v.byteStride || c * sz, r = [];
    for (let k = 0; k < a.count; k++) { const e = []; for (let j = 0; j < c; j++) { const p = o + k * st + j * sz; e.push(a.componentType === 5126 ? bin.readFloatLE(p) : sz === 4 ? bin.readUInt32LE(p) : sz === 2 ? bin.readUInt16LE(p) : bin[p]); } r.push(c === 1 ? e[0] : e); } return r; };
  let tris = 0, flips = 0; const box = [[9, 9, 9], [-9, -9, -9]];
  for (const m of g.meshes) { const edges = new Map();
    for (const p of m.primitives) { const P = acc(p.attributes.POSITION), I = p.indices != null ? acc(p.indices) : P.map((_, i) => i); tris += I.length / 3;
      for (const v of P) for (let k = 0; k < 3; k++) { box[0][k] = Math.min(box[0][k], v[k]); box[1][k] = Math.max(box[1][k], v[k]); }
      const key = i => P[i].map(x => Math.round(x * 1e4)).join();
      for (let i = 0; i < I.length; i += 3) { const k = [key(I[i]), key(I[i + 1]), key(I[i + 2])]; for (let j = 0; j < 3; j++) { const e = k[j] + ">" + k[(j + 1) % 3]; edges.set(e, (edges.get(e) || 0) + 1); } } }
    for (const [e, c] of edges) { const [a, z] = e.split(">"); if (c > 1 && c === 2 && !edges.has(z + ">" + a)) flips++; } }
  for (const m of g.materials || []) if (!/^HT_(Palette|Glow)(\.\d+)?$/.test(m.name)) err.push("izinsiz malzeme " + m.name);
  if (tris > budget(n)) err.push(`üçgen ${tris} > ${budget(n)}`);
  if (flips) err.push(`ters yüzey kenarı ${flips}`);
  if (n.startsWith("tile_") && (box[1][0] > 0.87 || box[1][2] > 1.0)) err.push("hex dışına taşıyor");
  const known = KNOWN.includes(n) && err.length; if (err.length && !known) bad++;
  console.log(known ? "BORC " : err.length ? "HATA " : "ok   ", n.padEnd(26), String(tris).padStart(5), "üçgen  ", err.join("; "));
}
console.log(`ASSETS ${count} model, ${bad} hatalı`); process.exit(bad ? 1 : 0);
