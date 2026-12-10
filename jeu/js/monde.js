/* ===== Grand monde : la carte de Fiora est agrandie (x1,7). Les villes restent intactes,
   seules les terres entre elles s'étirent. Ancien espace = coordonnées d'origine du jeu,
   nouvel espace = monde agrandi. Les fonctions de relief travaillent dans l'ancien espace. ===== */
const WK=1.7,WOX=-1280,WOZ=0,WLIM=2600;
const WANC=(function(){const A=[];
  for(const t of TOWNS){if(t.x>WLIM)continue;A.push({x:t.x,z:t.z,R:t.r+5,id:t.id})}
  for(const s of ISL)A.push({x:s[1],z:s[2],R:s[3]*1.6+10});
  A.push({x:-1280,z:0,R:430,id:'tenroI'},{x:-430,z:292,R:60,id:'galunaI'},{x:258,z:-100,R:42,id:'merc'});
  let ch=true;while(ch){ch=false;
    for(let i=0;i<A.length&&!ch;i++)for(let j=i+1;j<A.length&&!ch;j++){const a=A[i],b=A[j],d=Math.hypot(a.x-b.x,a.z-b.z);
      if(d-a.R-b.R<2){let c;if(d+b.R<=a.R)c={x:a.x,z:a.z,R:a.R};else if(d+a.R<=b.R)c={x:b.x,z:b.z,R:b.R};else{const R=(d+a.R+b.R)/2,t=(R-a.R)/d;c={x:a.x+(b.x-a.x)*t,z:a.z+(b.z-a.z)*t,R}}c.id=(a.id||'?')+'+'+(b.id||'?');
        A.splice(j,1);A.splice(i,1);A.push(c);ch=true}}}
  for(const a of A){let g=1e9;for(const b of A)if(b!==a)g=Math.min(g,Math.hypot(a.x-b.x,a.z-b.z)-a.R-b.R);a.f=clamp(g/2-1,4,150)}
  return A})();
{const G=new Map(),GN=new Map(),C=256,put=(M,x,z,r,a)=>{for(let i=Math.floor((x-r)/C);i<=Math.floor((x+r)/C);i++)for(let j=Math.floor((z-r)/C);j<=Math.floor((z+r)/C);j++){const k=i*100000+j;let L=M.get(k);if(!L)M.set(k,L=[]);L.push(a)}};
  for(const a of WANC){put(G,a.x,a.z,a.R+a.f,a);put(GN,WK*a.x,WK*a.z,WK*(a.R+a.f),a)}
  const phi=(a,r)=>r<=a.R?1:r>=a.R+a.f?0:1-sst((r-a.R)/a.f),sc=(a,r)=>WK-(WK-1)*phi(a,r);
  WF=function(x,z){if(x>WLIM)return[x,z];const L=G.get(Math.floor(x/C)*100000+Math.floor(z/C));if(L)for(const a of L){const dx=x-a.x,dz=z-a.z,r=Math.hypot(dx,dz);if(r<a.R+a.f){const s=sc(a,r);return[WK*a.x+WOX+dx*s,WK*a.z+WOZ+dz*s]}}return[WK*x+WOX,WK*z+WOZ]};
  WI=function(x,z){if(x>WLIM)return[x,z];const vx=x-WOX,vz=z-WOZ,L=GN.get(Math.floor(vx/C)*100000+Math.floor(vz/C));
    if(L)for(const a of L){const dx=vx-WK*a.x,dz=vz-WK*a.z,sg=Math.hypot(dx,dz);if(sg<WK*(a.R+a.f)){let r;if(sg<=a.R)r=sg;else{let lo=a.R,hi=a.R+a.f;for(let k=0;k<26;k++){const m=(lo+hi)/2;if(m*sc(a,m)<sg)lo=m;else hi=m}r=(lo+hi)/2}
      const u=sg>1e-9?r/sg:1;return[a.x+dx*u,a.z+dz*u]}}return[vx/WK,vz/WK]}}

/* fonctions de champ : appelées en nouvel espace, calculées en ancien espace */
{const NS=f=>function(x,z){if(!WARP||INOLD)return f.apply(this,arguments);INOLD++;try{const p=WI(x,z),a=Array.prototype.slice.call(arguments);a[0]=p[0];a[1]=p[1];return f.apply(this,a)}finally{INOLD--}};
  ground=NS(ground);ground0=NS(ground0);H=NS(H);region=NS(region);roadD=NS(roadD)}

/* double lecture des coordonnées (ancienne en mode relief, nouvelle sinon) */
function wDual(o,kx,kz,nx,nz){const ox=o[kx],oz=o[kz];let X=nx,Z=nz;
  Object.defineProperty(o,kx,{get(){return INOLD?ox:X},set(v){X=v},configurable:true,enumerable:true});
  Object.defineProperty(o,kz,{get(){return INOLD?oz:Z},set(v){Z=v},configurable:true,enumerable:true})}
const wPt=(o,kx,kz)=>{if(!o||typeof o[kx]!=="number"||typeof o[kz]!=="number")return;const p=WF(o[kx],o[kz]);o[kx]=p[0];o[kz]=p[1]};

/* chaque appel à CG ouvre un « groupe » (un objet) : déplacé d'un bloc ou étiré s'il est très grand */
{const _cg=CG;CG=function(x,z){const g=_cg(x,z);if(!WARP){(g.grp||(g.grp=[])).push(g.d.length,x,z)}return g}}

function warpWorld(){if(WARP)return;const t0=performance.now();
  /* géométrie statique */
  const NC=new Map(),cgN=(x,z)=>{const i=Math.floor(x/CK),j=Math.floor(z/CK),k=i*1000+j;let c=NC.get(k);if(!c){c={g:new Geo(),x:(i+.5)*CK,z:(j+.5)*CK};NC.set(k,c)}return c.g};
  for(const c of CHUNKS.values()){const d=c.g.d,gr=c.g.grp||[];const mk=[];if(!gr.length||gr[0]>0)mk.push(0,c.x,c.z);for(let i=0;i<gr.length;i+=3)mk.push(gr[i],gr[i+1],gr[i+2]);
    for(let m=0;m<mk.length;m+=3){const s=mk[m],e=m+3<mk.length?mk[m+3]:d.length;if(e<=s)continue;const ox=mk[m+1],oz=mk[m+2];
      let x0=1e9,x1=-1e9,z0=1e9,z1=-1e9;for(let i=s;i<e;i+=10){const x=d[i],z=d[i+2];if(x<x0)x0=x;if(x>x1)x1=x;if(z<z0)z0=z;if(z>z1)z1=z}
      const O=WF(ox,oz),g=cgN(O[0],O[1]).d,rig=Math.max(x1-x0,z1-z0)<=18,dx=O[0]-ox,dz=O[1]-oz;
      for(let i=s;i<e;i+=10){let x=d[i],z=d[i+2];if(rig){x+=dx;z+=dz}else{const q=WF(x,z);x=q[0];z=q[1]}g.push(x,d[i+1],z,d[i+3],d[i+4],d[i+5],d[i+6],d[i+7],d[i+8],d[i+9])}}}
  CHUNKS.clear();for(const[k,c]of NC)CHUNKS.set(k,c);
  /* instances (arbres, maisons, objets) */
  for(const t in VEGT){const M=VEGT[t],N=new Map();for(const a of M.values())for(let i=0;i<a.length;i+=5){const q=WF(a[i],a[i+2]),k=Math.floor(q[0]/VI)+","+Math.floor(q[1]/VI);let b=N.get(k);if(!b){b=[];N.set(k,b)}b.push(q[0],a[i+1],q[1],a[i+3],a[i+4])}VEGT[t]=N}
  /* collisions */
  {const S=new Set();for(const L of CGR.values())for(const o of L)S.add(o);CGR.clear();for(const o of S){if(o.x>INX)continue;wPt(o,"x","z");const r=o.r;for(let i=Math.floor((o.x-r)/8);i<=Math.floor((o.x+r)/8);i++)for(let j=Math.floor((o.z-r)/8);j<=Math.floor((o.z+r)/8);j++){const k=ckk(i,j);if(!CGR.has(k))CGR.set(k,[]);CGR.get(k).push(o)}}
    BXG.clear();for(const b of BX){if(b[0]<INX){const w=b[2]-b[0],h=b[3]-b[1];if(Math.max(w,h)<=18){const c=WF((b[0]+b[2])/2,(b[1]+b[3])/2);b[0]=c[0]-w/2;b[2]=c[0]+w/2;b[1]=c[1]-h/2;b[3]=c[1]+h/2}
        else{const p=[WF(b[0],b[1]),WF(b[2],b[1]),WF(b[2],b[3]),WF(b[0],b[3])];b[0]=Math.min(...p.map(q=>q[0]));b[2]=Math.max(...p.map(q=>q[0]));b[1]=Math.min(...p.map(q=>q[1]));b[3]=Math.max(...p.map(q=>q[1]))}}
      for(let i=Math.floor((b[0]-3)/BXS);i<=Math.floor((b[2]+3)/BXS);i++)for(let j=Math.floor((b[1]-3)/BXS);j<=Math.floor((b[3]+3)/BXS);j++){const k=i*100000+j;let L=BXG.get(k);if(!L)BXG.set(k,L=[]);L.push(b)}}}
  /* données du jeu */
  NPCS.forEach(n=>wPt(n,"x","z"));CHESTS.forEach(c=>wPt(c,0,1));SHARDS.forEach(c=>wPt(c,0,1));SIGNPOSTS.forEach(c=>wPt(c,0,1));
  for(const k in BOSS)wPt(BOSS[k],"x","z");for(const k in ZONES)wPt(ZONES[k],"cx","cz");
  SIGNS.forEach(s=>wPt(s,"x","z"));OUTS.forEach(o=>wPt(o,"x","z"));ENTR.forEach(e=>wPt(e,"x","z"));HOUSES.forEach(h=>wPt(h,"x","z"));ROUTES.forEach(r=>wPt(r,"x","z"));
  for(const id in Q)(Q[id].steps||[]).forEach(s=>{if(s.k==="goto")wPt(s,"x","z")});for(const k in DEST)wPt(DEST[k],0,1);if(MGATE)wPt(MGATE,0,1);
  /* coordonnées doubles : villes, régions, château */
  for(const t of TOWNS){const p=WF(t.x,t.z);wDual(t,"x","z",p[0],p[1])}
  for(const A of AREAS){if(A.id==="int"||A.id==="edolas")continue;const a=WF(A.x0,A.z0),b=WF(A.x1,A.z1);const o={x0:A.x0,z0:A.z0,x1:A.x1,z1:A.z1};wDual(A,"x0","z0",a[0],a[1]);wDual(A,"x1","z1",b[0],b[1])}
  if(MERC){const p=WF(MERC.cx,MERC.cz);wDual(MERC,"cx","cz",p[0],p[1])}
  WARP=true;
  /* océan autour du monde agrandi */
  {const g=new Geo(),c2=hex("#1f5a9a"),A=AREAS[0],E=4000;for(const r of[[A.x0-E,A.z0-E,A.x1+E,A.z0],[A.x0-E,A.z1,A.x1+E,A.z1+E],[A.x0-E,A.z0,A.x0,A.z1],[A.x1,A.z0,A.x1+E,A.z1]]){const ps=[[r[0],r[1]],[r[2],r[1]],[r[2],r[3]],[r[0],r[3]]];for(const k of[0,3,2,0,2,1])g.vtx([ps[k][0],-.55,ps[k][1]],[0,1,0],c2,0)}
    if(WATER)gl.deleteBuffer(WATER.b);WATER=upload(g)}
  try{wExtras()}catch(e){console.error(e)}
  wMigrate();console.log("monde agrandi en",Math.round(performance.now()-t0),"ms,",WANC.length,"ancrages")}
{const _bv=buildVeg;buildVeg=function(){try{warpWorld()}catch(e){console.error(e)}return _bv.apply(this,arguments)}}

/* sauvegardes de l'ancien monde */
function wMigrate(){if(!P||P.wv===2)return;const cv=o=>{if(o&&typeof o.x==="number"&&o.x<WLIM){const p=WF(o.x,o.z);o.x=p[0];o.z=p[1]}};
  if(P.pos)cv(P.pos);cv(P.lastInn);if(lastInn&&lastInn!==P.lastInn)cv(lastInn);P.boatv=0;P.onBoat=0;P.wv=2}
{const _b=begin;begin=function(fresh){if(fresh&&P){if(P.pos&&P.wv!==2){const q=WF(P.pos.x,P.pos.z);P.pos={x:q[0],z:q[1]}}P.wv=2}if(WARP)wMigrate();return _b.apply(this,arguments)}}

/* quais : calculés dans l'ancien espace puis replacés */
{const _bd=buildDocks;buildDocks=function(){const pb=P&&P.boat;INOLD++;try{_bd.apply(this,arguments)}finally{INOLD--}
  for(const d of DOCKS){wPt(d,"lx","lz");wPt(d,"wx","wz");wPt(d,"bx","bz")}if(P&&P.boat&&P.boat!==pb)wPt(P.boat,"x","z")}}

/* terrain chargé par morceaux, dans le nouvel espace */
genChunk=function(ci,cj){const n=CK/CS,N=n+3,x0=ci*CK,z0=cj*CK,Hs=new Float32Array(N*N),PO=new Float32Array(N*N*2);
  INOLD++;try{for(let j=0;j<N;j++)for(let i=0;i<N;i++){const p=WI(x0+(i-1)*CS,z0+(j-1)*CS),k=j*N+i;PO[k*2]=p[0];PO[k*2+1]=p[1];Hs[k]=ground0(p[0],p[1])}
    const V=new Float32Array((n+1)*(n+1)*10);let o=0;
    for(let j=0;j<=n;j++)for(let i=0;i<=n;i++){const k=(j+1)*N+(i+1),h=Hs[k];let nx=Hs[k-1]-Hs[k+1],nz=Hs[k-N]-Hs[k+N],ny=2*CS;const l=Math.hypot(nx,ny,nz);nx/=l;ny/=l;nz/=l;
      const col=tcol(PO[k*2],PO[k*2+1],h,1-ny*ny>.25?1:(1-ny)*4);V[o++]=x0+i*CS;V[o++]=h;V[o++]=z0+j*CS;V[o++]=nx;V[o++]=ny;V[o++]=nz;V[o++]=col[0];V[o++]=col[1];V[o++]=col[2];V[o++]=0}
    var VV=V}finally{INOLD--}
  const V=VV,g=new Geo(),W=new Geo(),c1=hex("#5ac8d0"),c2=hex("#1f5a9a"),fo=hex("#e8f4f0");const d=g.d;const pv=k=>{for(let q=0;q<10;q++)d.push(V[k*10+q])};
  for(let j=0;j<n;j++)for(let i=0;i<n;i++){const k=[j*(n+1)+i,j*(n+1)+i+1,(j+1)*(n+1)+i+1,(j+1)*(n+1)+i];for(const q of[0,3,2,0,2,1])pv(k[q]);
    const hs4=k.map(q=>V[q*10+1]);if(Math.min(...hs4)<1.5){for(const q of[0,3,2,0,2,1]){const dep=-.55-hs4[q];let cc;if(dep<.25)cc=fo;else{const t=clamp(dep/7,0,1);cc=[c1[0]+(c2[0]-c1[0])*t,c1[1]+(c2[1]-c1[1])*t,c1[2]+(c2[2]-c1[2])*t]}W.vtx([V[k[q]*10],-.55,V[k[q]*10+2]],[0,1,0],cc,0)}}}
  const ch={ci,cj,x:(ci+.5)*CK,z:(cj+.5)*CK,m:upload(g),w:upload(W),veg:[]};
  const key=ci+","+cj,ss=seed;seed=(Math.abs(ci*73856093^cj*19349663)%2147483646)+1;NOCOL=TCOLD.has(key);INSTT={};
  try{wVeg(x0,z0)}catch(e){console.error(e)}finally{TCOLD.add(key);NOCOL=false;const G=INSTT;INSTT=null;seed=ss;
    for(const t in G){const b=gl.createBuffer();gl.bindBuffer(gl.ARRAY_BUFFER,b);gl.bufferData(gl.ARRAY_BUFFER,new Float32Array(G[t]),gl.STATIC_DRAW);ch.veg.push({t,m:vmesh(t),buf:b,n:G[t].length/5,small:SMALL(t),tree:!SMALL(t)&&!t.startsWith("rock")&&!t.startsWith("bush")})}}
  return ch};

/* végétation des terres (anciennes et nouvelles) */
function wVeg(x0,z0){const cx=x0+CK/2,cz=z0+CK/2,near=[];
  for(const n of NPCS)if(Math.abs(n.x-cx)<60&&Math.abs(n.z-cz)<60)near.push([n.x,n.z,6]);for(const c of CHESTS)if(Math.abs(c[0]-cx)<60&&Math.abs(c[1]-cz)<60)near.push([c[0],c[1],3]);
  for(const s of SHARDS)if(Math.abs(s[0]-cx)<60&&Math.abs(s[1]-cz)<60)near.push([s[0],s[1],3]);for(const k in BOSS){const b=BOSS[k];if(Math.abs(b.x-cx)<60&&Math.abs(b.z-cz)<60)near.push([b.x,b.z,12])}
  for(const s of SIGNS)if(Math.abs(s.x-cx)<60&&Math.abs(s.z-cz)<60)near.push([s.x,s.z,8]);
  const tw=TOWNS.filter(t=>Math.abs(t.x-cx)<t.r+70&&Math.abs(t.z-cz)<t.r+70);
  const busy=(x,z,m)=>{for(const t of tw)if(Math.hypot(x-t.x,z-t.z)<t.r+(m||6))return true;for(const p of near)if(Math.hypot(x-p[0],z-p[1])<p[2])return true;if(blocked(x,z,1.2))return true;if(roadD(x,z)<4.5)return true;return false};
  const dens=OPT.veg==null?1:OPT.veg;
  for(let k=0;k<Math.round(120*dens);k++){const x=x0+srand()*CK,z=z0+srand()*CK,o=WI(x,z),core=CORE(o[0],o[1]);if(core&&srand()<.45)continue;if(busy(x,z))continue;const h=ground(x,z);if(h<.4)continue;const r=region(x,z),n=Math.sin(x*.021)*Math.cos(z*.019)+.5*Math.sin(x*.07+z*.05),q=srand();
    if(h>30){if(q>.75)rock(x,z,1+srand()*1.8,"#c8d4dc");continue}
    if(r==="nordlointain"||r==="nord"||r==="kunugi"){if(n<-.3&&q>.25)continue;if(q<.72)tree(x,z,1+srand()*.7,"pine");else if(q<.88)tree(x,z,1,"birch");else rock(x,z,.7+srand()*1.4)}
    else if(r==="estlointain"){if(n<.15&&q>.2)continue;if(h<2.4){if(q>.5)tree(x,z,1,"palm");continue}if(q<.45)tree(x,z,.9+srand()*.8,srand()>.5?"oak":"birch");else if(q<.8)bush(x,z,.8+srand()*.6);else rock(x,z,.6+srand(),"#9a8a6a")}
    else if(r==="sudextreme"){if(n<-.45&&q>.3)continue;if(h<2.4){tree(x,z,1.1,"palm");continue}if(q<.3)tree(x,z,1.1+srand()*.8,"dark");else if(q<.55)tree(x,z,1.2+srand()*.6,"palm");else if(q<.75)tree(x,z,1+srand()*.6,"oak");else bush(x,z,1+srand()*.8)}
    else if(r==="worth"){if(q<.7)tree(x,z,1+srand()*.7,"dark");else bush(x,z,1+srand()*.6)}
    else if(r==="foret"||r==="shiro"){if(q<.75)tree(x,z,1+srand()*.8,srand()>.6?"pine":"oak");else bush(x,z,.9+srand()*.6)}
    else{if(n<-.1&&q>.3)continue;if(o[0]>620||o[0]<coastX(o[1])+20){if(q>.6)tree(x,z,1,"palm");continue}if(q<.55)tree(x,z,.9+srand()*.7,srand()>.7?"pine":srand()>.5?"birch":"oak");else if(q<.8)bush(x,z,.8+srand()*.6);else rock(x,z,.5+srand()*1.4)}}
  for(let k=0;k<Math.round(520*dens);k++){const x=x0+srand()*CK,z=z0+srand()*CK;if(k%2&&CORE(...WI(x,z)))continue;const h=ground(x,z);if(h<.4||h>22||roadD(x,z)<3)continue;let inT=false;for(const t of tw)if(Math.hypot(x-t.x,z-t.z)<t.r+1){inT=true;break}if(inT)continue;
    const r=region(x,z);const col=r==="nordlointain"?"#5a8a50":r==="estlointain"?"#b0b060":r==="sudextreme"?"#3a9a40":r==="worth"?"#3a7a44":"#5aa848";if(r!=="nordlointain"&&srand()>.94)flower(null,x,z);else tuft(null,x,z,hex(col),.5+srand()*.6)}}

/* ===== Vie le long des routes : fermes, hameaux, haltes dans les nouvelles terres ===== */
const WFARMS=["Ferme des Bruyères","Ferme du Vieux Chêne","Moulin de la Colline","Ferme des Tournesols","Hameau des Saules","Ferme Bellerive","Moulin du Vent-Doux","Hameau de la Source","Ferme des Pommiers","Ferme du Ruisseau","Hameau des Bergers","Moulin des Prés","Ferme des Lavandes","Hameau du Gué","Ferme des Blés d'Or","Hameau des Lanternes"];
function wExtras(){const ss=seed;seed=31337;const done=[];let nf=0;const WC=["#efe3cf","#e6c890","#f2efe8","#ecc8bc","#d8c8b0"],RC=["#b8413a","#8a4a2a","#3f5f8a","#6a4a5a","#5a7a3a"];
  const flat=(x,z,R)=>{let lo=1e9,hi=-1e9;for(let a=0;a<6;a++){const h=ground(x+Math.cos(a)*R,z+Math.sin(a)*R);lo=Math.min(lo,h);hi=Math.max(hi,h)}return lo>1.2&&hi-lo<2.6};
  const ok=(x,z,R)=>{const r=region(x,z);if(["ocean","tenro","iles","edolas","galuna","hakobe","givre","givremonts","lacgele","banquise","desert","canyon","cotesable","archipel","brasier"].includes(r)||TOWN[r])return false;for(const t of TOWNS)if(Math.hypot(x-t.x,z-t.z)<t.r+R+30)return false;
    for(const d of done)if(Math.hypot(d[0]-x,d[1]-z)<170)return false;if(roadD(x,z)<R*.6+3)return false;if(blocked(x,z,R))return false;return flat(x,z,R)};
  const farm=(x,z,k)=>{const wc=WC[k%5],rc=RC[(k*3)%5];house(x,z,7,6,3.4,wc,rc,{chimney:1});house(x-11,z-4,5,4,2.8,"#c8a878",rc);
    field(x+13,z+1,12,9,k%2?"#d8c058":"#7ab048");if(k%3===0)windmill(x-4,z+12);else{well(x-6,z+9);barrel(x+4.6,z+4)}
    fence(x-17,z-9,x+21,z-9);crate(x+5,z-4,.9);SIGNS.push({t:WFARMS[nf++%WFARMS.length],x,y:ground(x,z)+6.2,z,small:1})};
  const halte=(x,z,ry)=>{bench(x,z,ry);bench(x+3,z,ry);lamp(x-2,z+1.5);barrel(x+5,z+1);crate(x+5.8,z-.8,.8)};
  const hameau=(x,z,k)=>{well(x,z);for(let i=0;i<4;i++){const a=i/4*6.283+.4;house(x+Math.cos(a)*13,z+Math.sin(a)*13,6,5,3.2,WC[(k+i)%5],RC[(k+i*2)%5],{chimney:i%2})}lamp(x+4,z-4);lamp(x-4,z+4);bench(x+3,z+3,.6);
    SIGNS.push({t:WFARMS[nf++%WFARMS.length],x,y:ground(x,z)+4.5,z,small:1})};
  let k=0;for(const rd of ROADS){if(rd[0][0]>WLIM)continue;let acc=120+srand()*80;
    for(let i=0;i<rd.length-1;i++){const a=rd[i],b=rd[i+1],L=Math.hypot(b[0]-a[0],b[1]-a[1]),n=Math.max(1,Math.ceil(L/8));let pv=WF(a[0],a[1]);
      for(let s=1;s<=n;s++){const o=[a[0]+(b[0]-a[0])*s/n,a[1]+(b[1]-a[1])*s/n],q=WF(o[0],o[1]),dl=Math.hypot(q[0]-pv[0],q[1]-pv[1]);acc-=dl;
        if(acc<=0&&dl>.01){const ux=(q[0]-pv[0])/dl,uz=(q[1]-pv[1])/dl,sd=srand()<.5?-1:1,kind=k%4,R=kind===1?22:kind===3?6:18;
          for(const off of[R+10,R+22,R+36]){const x=q[0]-uz*sd*off,z=q[1]+ux*sd*off;if(!ok(x,z,R))continue;
            if(kind===3)halte(x,z,Math.atan2(ux,uz));else if(kind===1)hameau(x,z,k);else farm(x,z,k);done.push([x,z]);k++;acc=200+srand()*140;break}
          if(acc<=0)acc=40}
        pv=q}}}
  seed=ss;console.log("nouvelles fermes et hameaux :",k)}
