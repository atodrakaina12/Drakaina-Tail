/* ===== Correctifs du monde : collisions des maisons en biais, arbres dans les murs, portes dégagées, boss au sec ===== */
function rmBox(b){const i=BX.indexOf(b);if(i>=0)BX.splice(i,1);for(const L of BXG.values()){const j=L.indexOf(b);if(j>=0)L.splice(j,1)}}
function rmCirc(o){for(const L of CGR.values()){const j=L.indexOf(o);if(j>=0)L.splice(j,1)}}
function circsNear(x,z,r){const out=new Set();for(let i=Math.floor((x-r-4)/8);i<=Math.floor((x+r+4)/8);i++)for(let j=Math.floor((z-r-4)/8);j<=Math.floor((z+r+4)/8);j++){const L=CGR.get(ckk(i,j));if(L)for(const c of L)if(Math.hypot(c.x-x,c.z-z)<c.r+r)out.add(c)}return[...out]}
function fixWorld(){const t0=performance.now(),st={rot:0,tree:0,door:0,boss:0,ent:0};const H=HOUSES.filter(h=>h.x<IX);
  /* 1. maisons en biais : la boîte carrée bloquait leur propre porte → chaîne de cercles qui suit le vrai rectangle */
  for(const h of H){const ry=h.ry||0;if(Math.abs(Math.sin(2*ry))<.08)continue;const o=hObb(h),b=BX.find(b=>b[0]<IX&&Math.abs((b[0]+b[2])/2-h.x)<.35&&Math.abs((b[1]+b[3])/2-h.z)<.35);if(!b)continue;rmBox(b);
    const long=o.hw>=o.hd,rr=Math.min(o.hw,o.hd)*.95,L=Math.max(o.hw,o.hd),n=Math.max(1,Math.ceil((L-rr)*2/(rr*1.1))+1),c=Math.cos(ry),s=Math.sin(ry);
    for(let k=0;k<n;k++){const u=n===1?0:-(L-rr)+k*(2*(L-rr)/(n-1)),a=long?u:0,q=long?0:u;addC(h.x+a*c+q*s,h.z-a*s+q*c,rr)}st.rot++}
  /* 2. arbres plantés dans une maison */
  const inH=(x,z,m)=>{for(const h of H){if(Math.abs(h.x-x)>8||Math.abs(h.z-z)>8)continue;const o=hObb(h),cr=Math.cos(o.ry),sr=Math.sin(o.ry),dx=x-o.x,dz=z-o.z,lx=dx*cr-dz*sr,lz=dx*sr+dz*cr;if(Math.abs(lx)<o.hw+m&&Math.abs(lz)<o.hd+m)return true}return false};
  for(const t in VEGT){if(!/^(oak|pine|birch|palm|dark|P_tree|bush|rock)/.test(t))continue;for(const a of VEGT[t].values()){for(let k=a.length-5;k>=0;k-=5){if(inH(a[k],a[k+2],.4)){for(const c of circsNear(a[k],a[k+2],.1))if(c.r<1.6&&Math.hypot(c.x-a[k],c.z-a[k+2])<.05)rmCirc(c);a.splice(k,5);st.tree++}}}}
  /* 3. portes : on retire les petits obstacles (lampes, bancs, tonneaux) juste devant */
  const houseBox=new Set(BX.filter(b=>H.some(h=>Math.abs((b[0]+b[2])/2-h.x)<.35&&Math.abs((b[1]+b[3])/2-h.z)<.35)));
  for(const e of ENTR.slice()){if(e.x>IX)continue;const ox=e.ox||0,oz=e.oz||0;for(const d of[.3,1,1.8,2.6]){const x=e.x+ox*d,z=e.z+oz*d;for(const c of circsNear(x,z,.45))if(c.r<1.4){rmCirc(c);st.door++}}
    const x=e.x+ox*1.2,z=e.z+oz*1.2;if(blocked(x,z,.3)&&BX.some(b=>!houseBox.has(b)&&x>b[0]&&x<b[2]&&z>b[1]&&z<b[3]&&(b[2]-b[0])*(b[3]-b[1])>60)){ENTR.splice(ENTR.indexOf(e),1);st.ent++}}
  /* 4. boss tombés à l'eau */
  for(const k in BOSS){const b=BOSS[k];if(b.hidden||b.x>IX||ground(b.x,b.z)>.2)continue;let best=null;for(let i=0;i<900&&!best;i++){const a=i*2.39996,r=2+Math.sqrt(i)*2.2,x=b.x+Math.cos(a)*r,z=b.z+Math.sin(a)*r;
      if(ground(x,z)>.6&&!blocked(x,z,2.5)&&!ENTR.some(e=>Math.hypot(e.x-x,e.z-z)<9))best=[x,z]}if(best){b.x=best[0];b.z=best[1];st.boss++}}
  console.log("correctifs du monde",JSON.stringify(st),Math.round(performance.now()-t0)+" ms")}
{const _ww=warpWorld;warpWorld=function(){const r=_ww.apply(this,arguments);try{fixWorld()}catch(e){console.error(e)}return r}}
/* les portes enregistrées plus tard (maisons, intérieurs) : même nettoyage devant la porte */
{const _il=initLife;initLife=function(){const r=_il.apply(this,arguments);try{let n=0;for(const e of ENTR){if(e.x>IX)continue;const ox=e.ox||0,oz=e.oz||0;for(const d of[.3,1,1.8,2.6])for(const c of circsNear(e.x+ox*d,e.z+oz*d,.45))if(c.r<1.4&&!NPCS.some(q=>Math.abs(q.x-c.x)<.01&&Math.abs(q.z-c.z)<.01)){rmCirc(c);n++}}const hb=BX.filter(b=>HOUSES.some(h=>Math.abs((b[0]+b[2])/2-h.x)<.35&&Math.abs((b[1]+b[3])/2-h.z)<.35));for(const e of ENTR.slice()){if(e.x>IX)continue;const x=e.x+(e.ox||0)*1.2,z=e.z+(e.oz||0)*1.2;if(!blocked(x,z,.3))continue;
    const big=BX.find(b=>!hb.includes(b)&&x>b[0]-.3&&x<b[2]+.3&&z>b[1]-.3&&z<b[3]+.3);if(big&&(big[2]-big[0])*(big[3]-big[1])>60){ENTR.splice(ENTR.indexOf(e),1);n++;continue}
    const own=hb.find(b=>x>b[0]-.3&&x<b[2]+.3&&z>b[1]-.3&&z<b[3]+.3);if(own){const cx=(own[0]+own[2])/2,cz=(own[1]+own[3])/2;if(Math.hypot(cx-e.x,cz-e.z)<.5)continue;const k=.82;own[0]=cx+(own[0]-cx)*k;own[2]=cx+(own[2]-cx)*k;own[1]=cz+(own[1]-cz)*k;own[3]=cz+(own[3]-cz)*k;n++}}
  for(const e of ENTR.slice()){if(e.x>IX)continue;const x=e.x+(e.ox||0)*1.2,z=e.z+(e.oz||0)*1.2;if(!blocked(x,z,.3))continue;if(ENTR.some(f=>f!==e&&f.town===e.town&&f.k===e.k&&!blocked(f.x+(f.ox||0)*1.2,f.z+(f.oz||0)*1.2,.3))){ENTR.splice(ENTR.indexOf(e),1);n++}}
  if(n)console.log("portes dégagées",n)}catch(e){console.error(e)}return r}}
