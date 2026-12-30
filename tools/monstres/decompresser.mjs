// Décompresse des GLB optimisés (EXT_meshopt_compression) pour qu'ils s'importent dans Godot.
// node tools/monstres/decompresser.mjs <meshopt_decoder.mjs> <entrée.glb> <sortie.glb>
import fs from "node:fs";
import { pathToFileURL } from "node:url";
const [decPath, inPath, outPath] = process.argv.slice(2);
const { MeshoptDecoder } = await import(pathToFileURL(decPath).href);
await MeshoptDecoder.ready;
const b = fs.readFileSync(inPath);
const jsonLen = b.readUInt32LE(12);
const j = JSON.parse(b.subarray(20, 20 + jsonLen).toString("utf8"));
let bin = null;
let off = 20 + jsonLen;
while (off < b.length) {
  const len = b.readUInt32LE(off), type = b.readUInt32LE(off + 4);
  if (type === 0x004e4942) bin = b.subarray(off + 8, off + 8 + len);
  off += 8 + len;
}
const buffers = j.buffers.map((bf, i) => (i === 0 ? bin : null));
const parts = []; let total = 0;
const views = [];
for (const bv of j.bufferViews) {
  const e = bv.extensions && bv.extensions.EXT_meshopt_compression;
  let data;
  if (e) {
    const src = buffers[e.buffer].subarray(e.byteOffset || 0, (e.byteOffset || 0) + e.byteLength);
    data = new Uint8Array(e.count * e.byteStride);
    MeshoptDecoder.decodeGltfBuffer(data, e.count, e.byteStride, new Uint8Array(src), e.mode, e.filter || "NONE");
  } else {
    data = new Uint8Array(buffers[bv.buffer].subarray(bv.byteOffset || 0, (bv.byteOffset || 0) + bv.byteLength));
  }
  const pad = (4 - (total % 4)) % 4;
  if (pad) { parts.push(new Uint8Array(pad)); total += pad; }
  const nv = { buffer: 0, byteOffset: total, byteLength: data.length };
  if (bv.byteStride) nv.byteStride = bv.byteStride;
  if (bv.target) nv.target = bv.target;
  if (bv.name) nv.name = bv.name;
  views.push(nv); parts.push(data); total += data.length;
}
// KHR_mesh_quantization (non pris en charge par Godot) : les attributs entiers redeviennent des flottants
const NB = { SCALAR: 1, VEC2: 2, VEC3: 3, VEC4: 4, MAT4: 16 };
const TAILLE = { 5120: 1, 5121: 1, 5122: 2, 5123: 2, 5125: 4, 5126: 4 };
const vues = parts.filter((p, i) => true);
const donneesVue = (iv) => { // les octets d'une vue (après décompression)
  const v = views[iv]; return { v, data: Buffer.concat(parts.map((p) => Buffer.from(p))).subarray(v.byteOffset, v.byteOffset + v.byteLength) };
};
let toutBin = Buffer.concat(parts.map((p) => Buffer.from(p)));
const lire = (acc) => {
  const v = views[acc.bufferView]; const n = NB[acc.type]; const ct = acc.componentType; const t = TAILLE[ct];
  const stride = v.byteStride || n * t; const base = v.byteOffset + (acc.byteOffset || 0);
  const out = new Float32Array(acc.count * n);
  for (let i = 0; i < acc.count; i++) for (let k = 0; k < n; k++) {
    const o = base + i * stride + k * t; let x;
    switch (ct) {
      case 5120: x = toutBin.readInt8(o); if (acc.normalized) x = Math.max(x / 127, -1); break;
      case 5121: x = toutBin.readUInt8(o); if (acc.normalized) x = x / 255; break;
      case 5122: x = toutBin.readInt16LE(o); if (acc.normalized) x = Math.max(x / 32767, -1); break;
      case 5123: x = toutBin.readUInt16LE(o); if (acc.normalized) x = x / 65535; break;
      case 5125: x = toutBin.readUInt32LE(o); break;
      default: x = toutBin.readFloatLE(o);
    }
    out[i * n + k] = x;
  }
  return out;
};
const aConvertir = new Set();
for (const m of j.meshes || []) for (const pr of m.primitives) {
  for (const [nom, ia] of Object.entries(pr.attributes)) if (["POSITION", "NORMAL", "TANGENT"].includes(nom) || nom.startsWith("TEXCOORD")) aConvertir.add(ia);
  for (const tg of pr.targets || []) for (const ia of Object.values(tg)) aConvertir.add(ia);
}
for (const ia of aConvertir) {
  const acc = j.accessors[ia];
  if (acc.componentType === 5126 || acc.bufferView === undefined) continue;
  const f = lire(acc);
  const data = new Uint8Array(f.buffer.slice(0));
  const pad2 = (4 - (total % 4)) % 4; if (pad2) { parts.push(new Uint8Array(pad2)); total += pad2; }
  views.push({ buffer: 0, byteOffset: total, byteLength: data.length, target: 34962 });
  parts.push(data); total += data.length;
  acc.bufferView = views.length - 1; acc.byteOffset = 0; acc.componentType = 5126; delete acc.normalized;
  const n = NB[acc.type];
  const mn = new Array(n).fill(Infinity), mx = new Array(n).fill(-Infinity);
  for (let i = 0; i < acc.count; i++) for (let k = 0; k < n; k++) { mn[k] = Math.min(mn[k], f[i * n + k]); mx[k] = Math.max(mx[k], f[i * n + k]); }
  if (acc.min) acc.min = mn; if (acc.max) acc.max = mx;
  toutBin = Buffer.concat(parts.map((p) => Buffer.from(p)));
}
const pad = (4 - (total % 4)) % 4; if (pad) { parts.push(new Uint8Array(pad)); total += pad; }
j.bufferViews = views;
j.buffers = [{ byteLength: total }];
const strip = (a) => (a || []).filter((x) => x !== "EXT_meshopt_compression" && x !== "KHR_mesh_quantization");
j.extensionsUsed = strip(j.extensionsUsed); if (!j.extensionsUsed.length) delete j.extensionsUsed;
j.extensionsRequired = strip(j.extensionsRequired); if (!j.extensionsRequired.length) delete j.extensionsRequired;
let js = Buffer.from(JSON.stringify(j), "utf8");
const jp = (4 - (js.length % 4)) % 4; if (jp) js = Buffer.concat([js, Buffer.alloc(jp, 0x20)]);
const newBin = Buffer.concat(parts.map((p) => Buffer.from(p)));
const out = Buffer.alloc(12 + 8 + js.length + 8 + newBin.length);
out.writeUInt32LE(0x46546c67, 0); out.writeUInt32LE(2, 4); out.writeUInt32LE(out.length, 8);
out.writeUInt32LE(js.length, 12); out.writeUInt32LE(0x4e4f534a, 16); js.copy(out, 20);
const o2 = 20 + js.length;
out.writeUInt32LE(newBin.length, o2); out.writeUInt32LE(0x004e4942, o2 + 4); newBin.copy(out, o2 + 8);
fs.writeFileSync(outPath, out);
console.log(outPath, out.length);
