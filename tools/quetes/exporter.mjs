// Exporte les quêtes de la version 1.5 (jeu web, js/data.js) pour la Refonte : quêtes, personnages, gardiens, zones,
// villes. Usage : node tools/quetes/exporter.mjs <data.js de la 1.5> <lieux.json de la Refonte> <sortie.json>
import fs from "node:fs";
import vm from "node:vm";
const [src, lieuxP, out] = process.argv.slice(2);
const code = fs.readFileSync(src, "utf8") + "\n;globalThis.__out = {NPCDEF, Q, BOSS, ZONES, TOWNS, SHARDS, CHESTS, K, ITEMS};";
const ctx = { console, Math, JSON, document: { getElementById: () => null }, localStorage: null, window: {}, navigator: {} };
vm.createContext(ctx);
vm.runInContext(code, ctx, { filename: "data.js" });
const D = ctx.__out;
const lieux = JSON.parse(fs.readFileSync(lieuxP, "utf8"));
const parId = Object.fromEntries(lieux.lieux.map((l) => [l.id, l]));
const regions = lieux.regions;
// échelle locale autour d'une ville : distance à la ville la plus proche dans les deux cartes
const villes15 = Object.fromEntries(D.TOWNS.map((t) => [t.id, t]));
function echelle(t) {
  let best = null, bd = 1e18;
  for (const u of D.TOWNS) {
    if (u.id === t.id || !parId[u.id] || !parId[t.id]) continue;
    const d = Math.hypot(u.x - t.x, u.z - t.z);
    if (d < bd && d > 1) { bd = d; best = u; }
  }
  if (!best) return 10;
  const a = parId[t.id], b = parId[best.id];
  return Math.hypot(b.x - a.x, b.z - a.z) / bd;
}
// un point de la 1.5 dans la Refonte : relatif à la ville la plus proche (qui existe dans la Refonte)
function placer(x, z) {
  let best = null, bd = 1e18;
  for (const t of D.TOWNS) {
    if (!parId[t.id]) continue;
    const d = Math.hypot(t.x - x, t.z - z);
    if (d < bd) { bd = d; best = t; }
  }
  if (!best) return null;
  const k = Math.min(echelle(best), 12);
  const L = parId[best.id];
  return { x: +(L.x + (x - best.x) * k).toFixed(1), z: +(L.z + (z - best.z) * k).toFixed(1), pres: best.id };
}
const pnj = D.NPCDEF.map((n) => {
  const [id, ville, x, z, nom, look, extra] = n;
  const o = { id, ville, dx: x, dz: z, n: nom, look: look || null, extra: extra || {} };
  if (!ville) { const p = placer(x, z); if (p) Object.assign(o, p); }
  return o;
});
const quetes = {};
for (const [id, q] of Object.entries(D.Q)) {
  const c = { ...q };
  if (typeof q.offer === "function") { try { c.offer = q.offer("{nom}"); } catch (e) { c.offer = ["…"]; } }
  for (const s of c.steps || []) {
    if (s.k === "goto" && s.x !== undefined) { const p = placer(s.x, s.z); if (p) { s.rx = p.x; s.rz = p.z; } }
  }
  quetes[id] = c;
}
const gardiens = {};
for (const [id, b] of Object.entries(D.BOSS)) { const p = placer(b.x, b.z); gardiens[id] = { ...b, ...(p || {}) }; }
const zones = {};
for (const [id, z] of Object.entries(D.ZONES)) {
  const r = regions.find((r) => r.n === z.n) || regions.find((r) => r.n.toLowerCase().includes(z.n.toLowerCase().split(" ").pop()));
  zones[id] = { ...z, region: r ? r.n : null, rx: r ? r.x : null, rz: r ? r.z : null };
}
const eclats = D.SHARDS.map(([x, z]) => placer(x, z));
fs.writeFileSync(out, JSON.stringify({ quetes, pnj, gardiens, zones, eclats, monstres15: Object.keys(D.K) }, null, 1));
const sans = Object.entries(zones).filter(([, z]) => !z.region).map(([k]) => k);
console.log(Object.keys(quetes).length, "quêtes,", pnj.length, "personnages,", Object.keys(gardiens).length, "gardiens,", Object.keys(zones).length, "zones (sans région :", sans.join(", ") + ")");
