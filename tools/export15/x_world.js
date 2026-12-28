(()=>{const R=v=>Math.round(v*100)/100;
const fnv=(f,arg)=>{try{const r=f(arg);return r}catch(e){return null}};
const ser=(v,depth)=>{if(depth>6)return null;if(v==null)return v;if(typeof v==='function'){const r=fnv(v,"{nom}");return (Array.isArray(r)||typeof r==='string')?r:null}
 if(typeof v==='number')return Number.isFinite(v)?R(v):null;if(typeof v!=='object')return v;if(Array.isArray(v))return v.map(x=>ser(x,depth+1));
 const o={};for(const k of Object.keys(v)){if(k.startsWith('_'))continue;const s=ser(v[k],depth+1);if(s!==undefined)o[k]=s}return o};
const o={};
o.towns=TOWNS.map(t=>({id:t.id,n:t.n,x:R(t.x),z:R(t.z),r:t.r,h:R(t.h||0),vil:!!t.vil,nl:t.nl||"",isl:!!t.isl,coach:!!t.coach}));
const roles=HOUSES.map(h=>[h.x,h.z,h.role,h.town]);
o.houses=[];for(const k in VEGT){if(!/^H[A-E]\d$/.test(k))continue;for(const a of VEGT[k].values())for(let i=0;i<a.length;i+=5){const x=a[i],z=a[i+2];let best=null,bd=9;for(const r of roles){const d=Math.abs(r[0]-x)+Math.abs(r[1]-z);if(d<bd){bd=d;best=r}}o.houses.push([R(x),R(a[i+1]),R(z),R(a[i+3]),R(a[i+4]),k[1],+k[2],best?best[2]:"maison",best?best[3]:""])}}
o.hs=HS;o.hsh=HSH;
o.npcs=NPCS.map(n=>{const r={};for(const k of Object.keys(n)){if(k==='_vs'){r.vrm=n._vs&&n._vs.vrm;r.vh=n._vs&&n._vs.vh;r.L=ser(n._vs&&n._vs._L,1);continue}if(k.startsWith('_'))continue;r[k]=ser(n[k],1)}return r});
o.segs=SEGS.map(s=>s.map(R));o.roads=ROADS.map(p=>p.map(q=>q.map(R)));o.walks=(typeof WALKS!=='undefined'?WALKS:[]).map(s=>s.map(R));
o.signs=SIGNS.map(s=>({t:s.t,x:R(s.x),y:R(s.y),z:R(s.z),small:!!s.small}));
o.signposts=(typeof SIGNPOSTS!=='undefined'?SIGNPOSTS:[]).map(s=>ser(s,1));o.chests=CHESTS.map(c=>ser(c,1));o.shards=SHARDS.map(s=>ser(s,1));
o.boss=ser(BOSS,0);o.docks=DOCKS.map(d=>ser(d,1));o.isl=ser(ISL,0);o.lakes=ser(LAKES,0);o.zones=ser(ZONES,0);o.K=ser(K,0);
o.items=ser(ITEMS,0);o.E=ser(E,0);o.mounts=ser(typeof MOUNTS!=='undefined'?MOUNTS:{},0);o.gear=ser(typeof GEAR!=='undefined'?GEAR:{},0);
o.Q={};for(const id in Q){const q=Q[id];const r=ser(q,0);if(q.offer){let a=q.g==="erudit"?fnv(q.offer,0):fnv(q.offer,"{nom}");r.offer=Array.isArray(a)?a:[]}o.Q[id]=r}
o.entr=(typeof ENTR!=='undefined'?ENTR:[]).filter(e=>e.x<INX).map(e=>({x:R(e.x),z:R(e.z),ox:R(e.ox),oz:R(e.oz),k:e.k,town:e.town,nm:e.nm,th:e.th}));
o.hallt=ser(typeof HALLT!=='undefined'?HALLT:{},0);o.P=ser(P,0);o.inx=INX;
o.water_level=0;
return JSON.stringify(o)})()
