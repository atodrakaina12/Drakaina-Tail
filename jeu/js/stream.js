/* ===== Monde 10x : terrain chargé par morceaux autour du joueur + villes réalistes ===== */
let INSTT=null,NOCOL=false;
const VMESH={};function vmesh(t){return VMESH[t]||(VMESH[t]=vegMesh(t))}
const CORE=(x,z)=>x>X0&&x<X1&&z>Z0&&z<Z1;
const TCH=new Map(),TCOLD=new Set();let streamGen=0;

/* ---------- terrain d'un morceau de 80 m ---------- */
function genChunk(ci,cj){const A=AREAS[0],n=CK/CS,gi0=Math.round((ci*CK-A.x0)/CS),gj0=Math.round((cj*CK-A.z0)/CS);
  const V=new Float32Array((n+1)*(n+1)*10);let o=0;
  for(let j=0;j<=n;j++)for(let i=0;i<=n;i++){const gi=clamp(gi0+i,0,A.gw-1),gj=clamp(gj0+j,0,A.gh-1),x=A.x0+gi*CS,z=A.z0+gj*CS,h=hgi(A,gi,gj);
    const a=hgi(A,Math.max(0,gi-1),gj),b=hgi(A,Math.min(A.gw-1,gi+1),gj),c=hgi(A,gi,Math.max(0,gj-1)),d=hgi(A,gi,Math.min(A.gh-1,gj+1));
    let nx=a-b,nz=c-d,ny=2*CS;const l=Math.hypot(nx,ny,nz);nx/=l;ny/=l;nz/=l;const col=tcol(x,z,h,1-ny*ny>.25?1:(1-ny)*4);
    V[o++]=x;V[o++]=h;V[o++]=z;V[o++]=nx;V[o++]=ny;V[o++]=nz;V[o++]=col[0];V[o++]=col[1];V[o++]=col[2];V[o++]=0}
  const g=new Geo(),W=new Geo(),c1=hex("#5ac8d0"),c2=hex("#1f5a9a"),fo=hex("#e8f4f0");const d=g.d;
  const pv=k=>{for(let q=0;q<10;q++)d.push(V[k*10+q])};
  for(let j=0;j<n;j++)for(let i=0;i<n;i++){const k=[j*(n+1)+i,j*(n+1)+i+1,(j+1)*(n+1)+i+1,(j+1)*(n+1)+i];for(const q of[0,3,2,0,2,1])pv(k[q]);
    const hs4=k.map(q=>V[q*10+1]);if(Math.min(...hs4)<1.5){for(const q of[0,3,2,0,2,1]){const dep=-.55-hs4[q];let cc;if(dep<.25)cc=fo;else{const t=clamp(dep/7,0,1);cc=[c1[0]+(c2[0]-c1[0])*t,c1[1]+(c2[1]-c1[1])*t,c1[2]+(c2[2]-c1[2])*t]}W.vtx([V[k[q]*10],-.55,V[k[q]*10+2]],[0,1,0],cc,0)}}}
  const ch={ci,cj,x:(ci+.5)*CK,z:(cj+.5)*CK,m:upload(g),w:upload(W),veg:[]};
  const x0=ci*CK,z0=cj*CK;if(!(x0>=X0&&x0+CK<=X1&&z0>=Z0&&z0+CK<=Z1)){const key=ci+","+cj,ss=seed;seed=(Math.abs(ci*73856093^cj*19349663)%2147483646)+1;NOCOL=TCOLD.has(key);INSTT={};
    try{outerVeg(x0,z0)}finally{TCOLD.add(key);NOCOL=false;const G=INSTT;INSTT=null;seed=ss;
      for(const t in G){const b=gl.createBuffer();gl.bindBuffer(gl.ARRAY_BUFFER,b);gl.bufferData(gl.ARRAY_BUFFER,new Float32Array(G[t]),gl.STATIC_DRAW);ch.veg.push({t,m:vmesh(t),buf:b,arr:G[t],n:G[t].length/5,small:SMALL(t),tree:!SMALL(t)&&!t.startsWith("rock")&&!t.startsWith("bush")})}}}
  return ch}
function dropChunk(ch){if(ch.m)gl.deleteBuffer(ch.m.b);if(ch.w)gl.deleteBuffer(ch.w.b);for(const v of ch.veg)gl.deleteBuffer(v.buf)}

/* végétation procédurale des nouvelles terres */
function outerVeg(x0,z0){const cx=x0+CK/2,cz=z0+CK/2,near=[];
  for(const n of NPCS)if(Math.abs(n.x-cx)<60&&Math.abs(n.z-cz)<60)near.push([n.x,n.z,6]);for(const c of CHESTS)if(Math.abs(c[0]-cx)<60&&Math.abs(c[1]-cz)<60)near.push([c[0],c[1],3]);
  for(const s of SHARDS)if(Math.abs(s[0]-cx)<60&&Math.abs(s[1]-cz)<60)near.push([s[0],s[1],3]);for(const k in BOSS){const b=BOSS[k];if(Math.abs(b.x-cx)<60&&Math.abs(b.z-cz)<60)near.push([b.x,b.z,12])}
  const tw=TOWNS.filter(t=>Math.abs(t.x-cx)<t.r+70&&Math.abs(t.z-cz)<t.r+70);
  const busy=(x,z,m)=>{if(CORE(x,z))return true;for(const t of tw)if(Math.hypot(x-t.x,z-t.z)<t.r+(m||6))return true;for(const p of near)if(Math.hypot(x-p[0],z-p[1])<p[2])return true;if(roadD(x,z)<4.5)return true;return false};
  const dens=OPT.veg==null?1:OPT.veg;
  for(let k=0;k<Math.round(120*dens);k++){const x=x0+srand()*CK,z=z0+srand()*CK;if(busy(x,z))continue;const h=ground(x,z);if(h<.4)continue;const r=region(x,z),n=Math.sin(x*.021)*Math.cos(z*.019)+.5*Math.sin(x*.07+z*.05),q=srand();
    if(h>30){if(q>.75)rock(x,z,1+srand()*1.8,"#c8d4dc");continue}
    if(r==="nordlointain"){if(n<-.3&&q>.25)continue;if(q<.78)tree(x,z,1+srand()*.7,"pine");else if(q<.9)tree(x,z,1,"birch");else rock(x,z,.7+srand()*1.4)}
    else if(r==="estlointain"){if(n<.15&&q>.2)continue;if(h<2.4){if(q>.5)tree(x,z,1,"palm");continue}if(q<.45)tree(x,z,.9+srand()*.8,srand()>.5?"oak":"birch");else if(q<.8)bush(x,z,.8+srand()*.6);else rock(x,z,.6+srand(),"#9a8a6a")}
    else if(r==="sudextreme"){if(n<-.45&&q>.3)continue;if(h<2.4){tree(x,z,1.1,"palm");continue}if(q<.3)tree(x,z,1.1+srand()*.8,"dark");else if(q<.55)tree(x,z,1.2+srand()*.6,"palm");else if(q<.75)tree(x,z,1+srand()*.6,"oak");else bush(x,z,1+srand()*.8)}
    else{if(n<-.1&&q>.3)continue;if(x>620||x<coastX(z)+20){if(q>.6)tree(x,z,1,"palm");continue}if(q<.55)tree(x,z,.9+srand()*.7,srand()>.7?"pine":srand()>.5?"birch":"oak");else if(q<.8)bush(x,z,.8+srand()*.6);else rock(x,z,.5+srand()*1.4)}}
  for(let k=0;k<Math.round(520*dens);k++){const x=x0+srand()*CK,z=z0+srand()*CK;if(CORE(x,z))continue;const h=ground(x,z);if(h<.4||h>22||roadD(x,z)<3)continue;let inT=false;for(const t of tw)if(Math.hypot(x-t.x,z-t.z)<t.r+1){inT=true;break}if(inT)continue;
    const r=region(x,z);const col=r==="nordlointain"?"#5a8a50":r==="estlointain"?"#b0b060":r==="sudextreme"?"#3a9a40":"#5aa848";if(r!=="nordlointain"&&srand()>.94)flower(null,x,z);else tuft(null,x,z,hex(col),.5+srand()*.6)}}

/* ---------- chargement autour du joueur ---------- */
function loadR(){return (OPT.dist||340)+70}
function streamTick(px,pz,budget){const A=AREAS[0],t0=performance.now(),R=loadR();
  if(areaAt(px)!==A){return}
  const ci0=Math.floor(A.x0/CK),ci1=Math.floor((A.x1-1)/CK),cj0=Math.floor(A.z0/CK),cj1=Math.floor((A.z1-1)/CK),pi=Math.floor(px/CK),pj=Math.floor(pz/CK),rr=Math.ceil(R/CK);
  const want=[];for(let i=Math.max(ci0,pi-rr);i<=Math.min(ci1,pi+rr);i++)for(let j=Math.max(cj0,pj-rr);j<=Math.min(cj1,pj+rr);j++){const k=i+","+j;if(TCH.has(k))continue;const d=Math.hypot((i+.5)*CK-px,(j+.5)*CK-pz);if(d<R)want.push([d,i,j,k])}
  want.sort((a,b)=>a[0]-b[0]);let done=0;for(const w of want){if(done&&performance.now()-t0>budget)break;TCH.set(w[3],genChunk(w[1],w[2]));done++}
  if(done)streamGen++;
  for(const[k,ch]of TCH)if(Math.hypot(ch.x-px,ch.z-pz)>R+160){dropChunk(ch);TCH.delete(k)}}
function streamReset(){for(const ch of TCH.values())dropChunk(ch);TCH.clear()}
function drawTerrain(eye,vd,vl,far,depth,c){for(const ch of TCH.values()){const dx=ch.x-eye[0],dz=ch.z-eye[2],d=Math.hypot(dx,dz);
    if(depth){if(Math.hypot(ch.x-c[0],ch.z-c[2])>c[3]+60)continue;drawDepth(ch.m,ID);for(const v of ch.veg)if(v.tree&&INST)drawInst(v.m,v.buf,v.n,true);continue}
    if(d>far+60)continue;if(d>90&&(dx*vd[0]+dz*vd[1])/(d*vl)<.3)continue;drawMesh(ch.m,ID);
    if(INST)for(const v of ch.veg){if(v.small&&d>(OPT.low?70:120))continue;drawInst(v.m,v.buf,v.n,false)}}}
function drawTerrainWater(eye,far){for(const ch of TCH.values()){if(!ch.w)continue;if(Math.hypot(ch.x-eye[0],ch.z-eye[2])>far+60)continue;drawMesh(ch.w,ID,ONE,0,true)}}

/* ---------- maisons réalistes (instanciées) ---------- */
const HS=[["#efe3cf","#b8413a","#5a3a22","#3f6fb0","#a89c8c"],["#e6c890","#8a4a2a","#4a2e1a","#2f7a4a","#9a8e7e"],["#f2efe8","#3f5f8a","#6a4a2a","#b8413a","#a8a49c"],
  ["#ecc8bc","#6a4a5a","#5a3a2a","#f2efe8","#a8988c"],["#cbd6de","#4a4f5a","#3a3a42","#c89a3a","#9a9aa0"],["#d8a07a","#5a7a3a","#4a2e1a","#e8d8b0","#8a7e70"],
  ["#d8c8f0","#3ab0a0","#6a4a8a","#ff8ad8","#a898c8"],["#c8f0e8","#b04ac0","#4a6a8a","#ffd84a","#98b8c8"]];
const HSH={A:[8,7,2,3.2],B:[6,7.2,3,4.4],C:[8,6.4,1,3.8],D:[7.4,7.2,2,3.4],E:[8,7.2,2,2.8]};
const FLC=["#e84a6a","#ffd84a","#ff8ad8","#ffffff","#ff7a3a"];
function cityGeo(t){const g=new Geo();if(t[0]==="P")return propGeo(g,t.slice(2)),g;
  const lod=t[0]==="L",sh=t[1],S=HS[+t.slice(2)],[w,d,fl,rh]=HSH[sh],FH=3.1,wh=fl*FH+.7,X=w/2,Z=d/2,[wc,rc,tc,shc,bc]=S,GL="#d8b070",stone=sh==="A"||sh==="D";
  const fe=(k,u,v)=>{const a=k*Math.PI/2,c=Math.cos(a),s=Math.sin(a),off=(k%2?X:Z)+v;return{x:u*c+off*s,z:-u*s+off*c,ry:a}};
  box(g,T({y:-1.6}),w+.3,2.3,d+.3,bc);
  if(stone&&!lod){box(g,T({y:.7}),w,FH,d,bc);box(g,T({y:.7+FH}),w,wh-.7-FH,d,wc)}else box(g,T({y:.7}),w,wh-.7,d,wc);
  // toit à deux pans avec débord, rangées de tuiles et pignons
  const ov=.55,y0=wh,zt=Z+ov,sl=rh/Z,ye=y0-ov*sl,c=hex(rc),dk=c.map(v=>v*.72);
  for(const s of[1,-1]){const a=[-X-ov,ye,s*zt],b=[X+ov,ye,s*zt],r2=[X+ov,y0+rh,0],r1=[-X-ov,y0+rh,0];g.quad(a,b,r2,r1,jit(c,.05));
    g.quad(a,b,[b[0],b[1]-.22,b[2]],[a[0],a[1]-.22,a[2]],dk);
    if(!lod){const L=Math.hypot(rh+ov*sl,zt),ny=zt/L,nz=s*(rh+ov*sl)/L;for(let r=1;r<8;r++){const f=r/8,f2=f+.03,P=(ff,lift,xx)=>[xx,ye+(y0+rh-ye)*ff+ny*lift,s*zt*(1-ff)+nz*lift];
      g.quad(P(f,.035,-X-ov),P(f,.035,X+ov),P(f2,.035,X+ov),P(f2,.035,-X-ov),dk)}}}
  for(const sx of[-1,1]){g.tri([sx*X,y0,-Z],[sx*X,y0,Z],[sx*X,y0+rh,0],hex(wc));if(!lod){g.tri([sx*(X+ov),ye,-zt],[sx*(X+ov),ye,zt],[sx*(X+ov),y0+rh+.05,0],dk)}}
  box(g,T({y:y0+rh-.12}),w+2*ov+.1,.24,.34,dk);
  if(sh!=="E"){box(g,T({x:X*.45,y:y0+rh*.25,z:-Z*.4}),.85,rh*.85+.9,.85,bc);box(g,T({x:X*.45,y:y0+rh*1.1+.9,z:-Z*.4}),1.05,.18,1.05,"#5a5a5a")}
  if(lod){for(let f=0;f<fl;f++)for(const k of[0,1,2,3]){const span=k%2?d:w,nb=Math.max(1,Math.floor(span/2.6));for(let i=0;i<nb;i++){const u=-span/2+(i+.5)*span/nb;box(g,T({...fe(k,u,.03),y:.7+f*FH+1,w:-1}),1.1,1.3,.1,GL)}}
    if(sh==="D")cyl(g,T({x:X-.2,y:.7,z:Z-.2}),1.7,1.7,wh+1.5,8,wc),cyl(g,T({x:X-.2,y:wh+2.2,z:Z-.2}),2.1,0,3.6,8,rc);return g}
  // colombages
  for(const sx of[-1,1])for(const sz of[-1,1])box(g,T({x:sx*(X-.12),y:.7,z:sz*(Z-.12)}),.3,wh-.7,.3,stone?bc:tc);
  for(let f=1;f<=fl;f++)box(g,T({y:.7+f*FH-.2}),w+.08,.22,d+.08,tc);
  for(let f=stone?1:0;f<fl;f++)for(const k of[1,3])for(const sg of[-1,1])box(g,T({...fe(k,sg*Z*.55,.03),y:.7+f*FH+.15,rx:0,rz:0}),.16,FH-.35,.08,tc);
  // fenêtres
  const win=(k,u,y,ww,hh,sh2,fl2)=>{box(g,T({...fe(k,u,.02),y:y-.08}),ww+.26,hh+.16,.12,tc);box(g,T({...fe(k,u,.05),y,w:-1}),ww,hh,.1,GL);
    box(g,T({...fe(k,u,.11),y}),.07,hh,.05,tc);box(g,T({...fe(k,u,.11),y:y+hh*.58}),ww,.07,.05,tc);box(g,T({...fe(k,u,.08),y:y-.22}),ww+.4,.12,.32,bc);
    if(sh2)for(const s of[-1,1]){box(g,T({...fe(k,u+s*(ww/2+.32),.08),y}),.54,hh,.06,shc);box(g,T({...fe(k,u+s*(ww/2+.32),.12),y:y+hh*.3}),.48,.05,.04,tc);box(g,T({...fe(k,u+s*(ww/2+.32),.12),y:y+hh*.7}),.48,.05,.04,tc)}
    if(fl2){box(g,T({...fe(k,u,.28),y:y-.12}),ww+.1,.3,.32,"#6a4a2a");for(let i=0;i<4;i++)sph(g,T({...fe(k,u-ww/2+.2+i*(ww-.4)/3,.3),y:y+.28,sy:.8}),.18,FLC[(i+k)%5],4,2)}};
  const nb=Math.max(2,Math.floor(w/2.6)),du=sh==="E"?0:-X+(Math.floor(nb/2)+.5)*w/nb;
  for(let f=0;f<fl;f++){const y=.7+f*FH+.85;
    for(let i=0;i<nb;i++){const u=-X+(i+.5)*w/nb;if(f===0&&Math.abs(u-du)<.8)continue;if(f===0&&sh==="E"){continue}win(0,u,y,1.05,1.35,true,f>0||sh==="C")}
    for(let i=0;i<nb;i++){const u=-X+(i+.5)*w/nb;win(2,u,y,1,1.3,false,false)}
    const ns=Math.max(1,Math.floor(d/3.2));for(const k of[1,3])for(let i=0;i<ns;i++){const u=-Z+(i+.5)*d/ns;win(k,u,y,.95,1.3,f>0,false)}}
  // porte
  {const D0=fe(0,du,0);box(g,T({...fe(0,du,.03),y:.62}),1.6,2.75,.14,tc);box(g,T({...fe(0,du,.08),y:.7}),1.2,2.45,.1,"#5a3a20");box(g,T({...fe(0,du+.38,.16),y:1.9,w:-1}),.1,.1,.08,"#ffd84a");
    box(g,T({...fe(0,du,.4),y:-.2}),1.9,.85,.8,bc);box(g,T({...fe(0,du,.3),y:3.25,w:-1.5}),.32,.42,.32,"#ffd890");box(g,T({...fe(0,du,.18),y:3.1}),.08,.08,.36,"#2a2a2a");void D0}
  if(sh==="E"){for(const u of[-X*.55,X*.55])win(0,u,1.15,2.2,1.75,false,false);const n=8;for(let i=0;i<n;i++)box(g,T({x:-X+(i+.5)*w/n,y:.7+FH-.55,z:Z+.75,rx:.38}),w/n+.01,.06,1.7,i%2?shc:"#f4f0e8");
    box(g,T({x:0,y:.7+FH+.15,z:Z+.07}),3.4,.7,.12,tc);box(g,T({x:0,y:.7+FH+.25,z:Z+.14}),3,.5,.04,"#e8d8a8")}
  if(sh==="B"){const y=.7+FH;box(g,T({x:0,y:y-.12,z:Z+.6}),3.6,.18,1.2,bc);for(let i=0;i<=9;i++)box(g,T({x:-1.7+i*.378,y,z:Z+1.14}),.06,.9,.06,"#2a2a2a");box(g,T({x:0,y:y+.88,z:Z+1.14}),3.5,.08,.1,"#2a2a2a");
    for(const sx of[-1,1])box(g,T({x:sx*1.75,y:y+.88,z:Z+.6}),.08,.08,1.1,"#2a2a2a");for(let i=0;i<5;i++)sph(g,T({x:-1.4+i*.7,y:y+1.05,z:Z+1.14,sy:.8}),.2,FLC[i%5],4,2);box(g,T({...fe(0,0,.05),y:y+.05}),1.2,2.3,.1,"#5a3a20")}
  if(sh==="C"){const zd=Z*.42,yb=y0+rh*.05;box(g,T({x:0,y:yb,z:zd}),2.2,rh*.72,1.8,wc);roof(g,T({x:0,y:yb+rh*.72,z:zd,ry:Math.PI/2}),2.4,2.7,.9,rc);box(g,T({x:0,y:yb+.35,z:zd+.92,w:-1}),.9,1,.08,GL);box(g,T({x:0,y:yb+.3,z:zd+.96}),1.1,.1,.1,tc)}
  if(sh==="D"){const cx=X-.2,cz=Z-.2,th=wh+1.5;cyl(g,T({x:cx,y:-1.4,z:cz}),1.85,1.85,2.1,10,bc);cyl(g,T({x:cx,y:.7,z:cz}),1.7,1.7,th-.7,10,wc);cyl(g,T({x:cx,y:th,z:cz}),1.95,1.95,.25,10,tc);cyl(g,T({x:cx,y:th+.2,z:cz}),2.15,0,3.8,10,rc);
    for(let f=0;f<fl;f++)for(const a of[Math.PI/4,Math.PI*.75,-Math.PI/4]){const dx=Math.sin(a),dz=Math.cos(a);box(g,T({x:cx+dx*1.68,y:.7+f*FH+1,z:cz+dz*1.68,ry:a,w:-1}),.7,1.1,.12,GL);box(g,T({x:cx+dx*1.7,y:.7+f*FH+.92,z:cz+dz*1.7,ry:a}),.9,.1,.2,bc)}
    sph(g,T({x:cx,y:th+4.1,z:cz}),.14,"#ffd84a",4,2)}
  return g}
function propGeo(g,t){
  if(t==="lamp"){cyl(g,T(),.22,.16,.5,6,"#2a2a2a");cyl(g,T(),.09,.07,3.7,6,"#2a2a2a");box(g,T({y:3.2,w:-1.6}),.42,.55,.42,"#ffd890");box(g,T({y:3.15}),.5,.08,.5,"#2a2a2a");cyl(g,T({y:3.75}),.38,0,.35,6,"#2a2a2a")}
  else if(t==="lamp2"){cyl(g,T(),.22,.16,.5,6,"#2a2a2a");cyl(g,T(),.09,.07,4.2,6,"#2a2a2a");box(g,T({y:3.9}),1.8,.08,.08,"#2a2a2a");for(const s of[-1,1]){box(g,T({x:s*.85,y:3.2,w:-1.6}),.38,.5,.38,"#ffd890");cyl(g,T({x:s*.85,y:3.7}),.33,0,.3,6,"#2a2a2a")}}
  else if(t==="barrel"){cyl(g,T(),.4,.44,.5,10,"#8a5a32");cyl(g,T({y:.5}),.44,.4,.5,10,"#8a5a32");for(const y of[.15,.85])cyl(g,T({y}),.45,.45,.06,10,"#3a3a3a",0)}
  else if(t==="crate"){box(g,T(),.9,.9,.9,"#a8804a");for(const y of[.1,.75])box(g,T({y}),.94,.08,.94,"#7a5a32")}
  else if(t==="bench"){box(g,T({y:.45}),1.8,.08,.5,"#8a6a44");box(g,T({y:.55,z:-.24,rx:-.15}),1.8,.5,.06,"#8a6a44");for(const s of[-1,1])box(g,T({x:s*.8,y:0}),.08,.5,.5,"#2a2a2a")}
  else if(t==="planter"){box(g,T(),1.3,.55,.7,"#a89c8c");box(g,T({y:.5}),1.2,.08,.6,"#5a3a20");for(let i=0;i<5;i++)sph(g,T({x:-.48+i*.24,y:.62,sy:.9}),.2,i%2?"#4a9a40":FLC[i%5],5,3)}
  else if(t==="cart"){box(g,T({y:.7}),2.4,.6,1.3,"#8a6a44");box(g,T({y:1.3,x:.3}),.6,.5,.6,"#c8a060");box(g,T({y:1.3,x:-.5}),.7,.5,.6,"#4a9a40");for(const sx of[-.8,.8])for(const sz of[-.7,.7])cyl(g,T({x:sx,y:.45,z:sz,rx:Math.PI/2}),.45,.45,.1,10,"#5a3a20");box(g,T({x:1.8,y:.6}),1.4,.08,.08,"#5a3a20")}
  else if(t==="flag"){cyl(g,T(),.06,.05,6,5,"#d8d8d8");box(g,T({x:.6,y:4.6,w:.8}),1.2,1,.04,"#b8413a");box(g,T({x:.6,y:4.95,w:.8}),.4,.3,.05,"#ffd84a")}
  else if(t==="tree"){cyl(g,T(),.22,.15,2.2,6,"#6b4a2a",0);sph(g,T({y:2.9,sy:1.05,w:.5}),1.3,"#4a9a40",7,4);cyl(g,T({y:-.05}),.9,.9,.12,8,"#7a6a5a",0)}}

/* ---------- générateur de villes : rues, pâtés de maisons, places, parcs ---------- */
function cityGen(){seed=99;const skip=new Set(["ruines","oakruines","manoir","refuge","galuna","camptenro","tombe"]),pts=[];
  CHESTS.forEach(c=>pts.push([c[0],c[1]]));SHARDS.forEach(s=>pts.push([s[0],s[1]]));SIGNPOSTS.forEach(s=>pts.push([s[0],s[1]]));for(const k in BOSS)pts.push([BOSS[k].x,BOSS[k].z]);
  for(const id in Q)Q[id].steps.forEach(s=>{if(s.k==="goto")pts.push([s.x,s.z])});
  const clear=(x,z,r)=>{for(const p of pts)if(Math.abs(p[0]-x)<r&&Math.hypot(p[0]-x,p[1]-z)<r)return false;for(const n of NPCS)if(Math.abs(n.x-x)<r&&Math.hypot(n.x-x,n.z-z)<r)return false;return true};
  const P=(t,x,z,r,col)=>{if(!blocked(x,z,(col||.5)+.2)&&clear(x,z,1.6)&&ground(x,z)>.2){inst("P_"+t,x,gy(x,z)+.1,z,1,r||0);if(col)addC(x,z,col);return true}return false};
  const house=(t,x,z,ry,sh,ed)=>{const dims=HSH[sh],sc=ed?6+(srand()*2|0):t.nl?NLSTY(t):(srand()*6|0),s=.96+srand()*.08,hw=dims[0]/2*s+(sh==="D"?.4:0),hd=dims[1]/2*s+(sh==="D"?.4:0),q=Math.round(ry/(Math.PI/2)),al=Math.abs(Math.sin(ry))>.99||Math.abs(Math.cos(ry))>.99;
    let ex=hw,ez=hd;if(al){if(q%2){ex=hd;ez=hw}}else{const c=Math.abs(Math.cos(ry)),sn=Math.abs(Math.sin(ry));ex=hw*c+hd*sn;ez=hw*sn+hd*c}
    if(blocked(x,z,Math.max(ex,ez)+.6)||!clear(x,z,Math.max(ex,ez)+3)||roadD(x,z)<Math.max(ex,ez)+2.5)return false;
    let y=1e9;for(const[a,b]of[[-ex,-ez],[ex,-ez],[ex,ez],[-ex,ez],[0,0]])y=Math.min(y,ground(x+a,z+b));if(y<.3)return false;
    inst("H"+sh+sc,x,y-.05,z,s,ry);HOUSES.push({x,z,ry,sh,d:dims[1]*s,town:t.id,role:"maison"});if(al)addB(x-ex,z-ez,x+ex,z+ez);else{addB(x-ex*.8,z-ez*.8,x+ex*.8,z+ez*.8)}return true};
  for(const t of TOWNS){if(skip.has(t.id)||(window.CGSKIP&&CGSKIP.has(t)))continue;const ed=t.x>2600;
    if(t.vil){const rings=[t.r*.55,t.r*.85];for(const rr of rings){if(rr<13)continue;const n=Math.floor(2*Math.PI*rr/13);for(let i=0;i<n;i++){const a=i/n*6.2832+rr,x=t.x+Math.cos(a)*rr,z=t.z+Math.sin(a)*rr;
        if(Math.hypot(x-t.x,z-t.z)+5>t.r)continue;const q=srand(),sh=q<.45?"C":q<.75?"A":q<.9?"D":"B";house(t,x,z,Math.atan2(t.x-x,t.z-z),sh,ed)}}
      for(let i=0;i<(t.nl&&t.nl!=="corail"?0:3);i++){const a=srand()*6.28,r=t.r+18+srand()*14,x=t.x+Math.cos(a)*r,z=t.z+Math.sin(a)*r;if(roadD(x,z)>12&&ground(x,z)>1&&!blocked(x,z,9))field(x,z,12,9,["#c8b050","#7ab04a","#d8c060"][i])}
      if(!(t.nl&&t.nl!=="corail")&&srand()>.6){const a=srand()*6.28,x=t.x+Math.cos(a)*(t.r+10),z=t.z+Math.sin(a)*(t.r+10);if(roadD(x,z)>6&&ground(x,z)>1&&!blocked(x,z,4))windmill(x,z)}}
    else{const G=24,N=Math.ceil(t.r/G)+1;
      for(let a=-N;a<N;a++)for(let b=-N;b<N;b++){const bx=t.x+G/2+a*G,bz=t.z+G/2+b*G,dc=Math.hypot(bx-t.x,bz-t.z);if(dc>t.r+8||dc<12)continue;
        if(srand()<.1&&dc+8<t.r){for(let i=0;i<5;i++)P("tree",bx+rf(-6,6),bz+rf(-6,6),srand()*6,.5);P("bench",bx-3,bz+5,Math.PI);P("bench",bx+3,bz-5,0);P("lamp",bx,bz,0,.25);for(let i=0;i<4;i++)P("planter",bx+rf(-7,7),bz+rf(-7,7),srand()*6,.6);for(let i=0;i<40;i++)flower(null,bx+rf(-7.5,7.5),bz+rf(-7.5,7.5));continue}
        const rot=((a*7+b*3)&3)===0;
        for(const sx of[-1,1])for(const sz of[-1,1]){const x=bx+sx*(rot?4.3:4.2),z=bz+sz*(rot?4.2:4.3),d=Math.hypot(x-t.x,z-t.z);if(d+5.5>t.r||d<21)continue;
          const q=srand(),sh=d<44&&q<.4?"E":q<.35?"A":q<.6?"B":q<.82?"D":"C",ry=rot?(sx>0?Math.PI/2:-Math.PI/2):(sz>0?0:Math.PI);
          if(house(t,x,z,ry,sh,ed)){const fx=Math.sin(ry),fz=Math.cos(ry);if(srand()<.35)P("planter",x+fx*4.4+fz*2,z+fz*4.4-fx*2,ry,.6);if(srand()<.18)P(srand()>.5?"barrel":"crate",bx+(rot?sx*2:sx*9),bz+(rot?sz*9:sz*2),srand()*6,.5)}}}
      for(let a=-N;a<=N;a++)for(let b=-N;b<=N;b++){const ix=t.x+a*G,iz=t.z+b*G,d=Math.hypot(ix-t.x,iz-t.z);if(d<18||d>t.r-4)continue;P("lamp",ix+3,iz+3,0,.25);if(srand()<.12)P("cart",ix+rf(-2,2),iz+G/2,Math.PI/2,1.2)}}
    {const mine=HOUSES.filter(q=>q.town===t.id).sort((a,b)=>Math.hypot(a.x-t.x,a.z-t.z)-Math.hypot(b.x-t.x,b.z-t.z)),roles=t.vil?["epicerie","taverne","tailleur"]:["epicerie","tailleur","armurerie","taverne","taverne"];
      const pref=mine.filter(q=>q.sh==="E").concat(mine.filter(q=>q.sh!=="E"));for(const r of roles){const q=pref.find(q=>q.role==="maison");if(q)q.role=r}}
    pave(t);
    // place centrale
    const big=t.r>=80;if(!t.vil&&!blocked(t.x,t.z,4.4)&&clear(t.x,t.z,5))fountain(t.x,t.z);else if(t.vil&&!blocked(t.x+5,t.z+5,1.8)&&clear(t.x+5,t.z+5,3))well(t.x+5,t.z+5);
    for(let i=0;i<6;i++){const a=i/6*6.28+.5,r=t.vil?10:13;P("bench",t.x+Math.cos(a)*r,t.z+Math.sin(a)*r,Math.atan2(-Math.cos(a),-Math.sin(a))+Math.PI)}
    for(let i=0;i<8;i++){const a=i/8*6.28,r=t.vil?13:16;P(i%2?"planter":"lamp"+(big?"2":""),t.x+Math.cos(a)*r,t.z+Math.sin(a)*r,a,i%2?.6:.25)}
    if(big)for(let i=0;i<4;i++){const a=i/4*6.28+.78;P("flag",t.x+Math.cos(a)*19,t.z+Math.sin(a)*19,a,.2)}}
  NPCS.forEach(n=>{if(n.shop||n.gear){const sx=n.x,sz=n.z-2.6;if(!blocked(sx,sz,1.6))stall(sx,sz,n.gear?"#8a3a2a":"#e8d070")}})}

/* pavés des rues et de la place (géométrie fine, posée sur le sol plat de la ville) */
function pave(t){const y=t.h+.035,G=24,S=2.4,cs=[hex("#9c948a"),hex("#8e867c"),hex("#a39a8e"),hex("#968c80")],cu=hex("#cfc6b8"),pl=[hex("#d8ccb8"),hex("#cbbfa8"),hex("#d2c4ac")],ed=t.x>2600;
  const ok=(x,z)=>Math.hypot(x-t.x,z-t.z)<t.r-1&&ground(x,z)>t.h-.6&&ground(x,z)<t.h+.6;
  const tile=(x0,z0,x1,z1,yy,c)=>{const g=CG((x0+x1)/2,(z0+z1)/2);g.quad([x0,yy,z0],[x1,yy,z0],[x1,yy,z1],[x0,yy,z1],c)};
  if(!t.vil){const N=Math.ceil(t.r/G);for(let k=-N;k<=N;k++){const o=k*G;if(Math.abs(o)>t.r-4)continue;const L=Math.sqrt(t.r*t.r-o*o)-1;
    for(let s=-L;s<L;s+=S){for(let q=0;q<3;q++){const a0=o-3.6+q*S,cx=t.x+a0+S/2,cz=t.z+s+S/2;if(!ok(cx,cz)||Math.hypot(cx-t.x,cz-t.z)<16.5)continue;const c=ed?hex(q%2?"#b8a8d8":"#a898c8"):cs[(Math.floor(s/S)+q*2+k)&3];
        tile(t.x+a0,t.z+s,t.x+a0+S,t.z+s+S,y,c);const cz2=t.z+o-3.6+q*S;if(ok(t.x+s+S/2,cz2+S/2)&&Math.hypot(t.x+s+S/2-t.x,cz2+S/2-t.z)>=16.5)tile(t.x+s,cz2,t.x+s+S,cz2+S,y+.008,c)}
      for(const e of[-3.9,3.6]){const cx=t.x+o+e+.15,cz=t.z+s+S/2;if(ok(cx,cz)&&Math.hypot(cx-t.x,cz-t.z)>=16.5){tile(t.x+o+e,t.z+s,t.x+o+e+.3,t.z+s+S,y+.12,cu)}const cz3=t.z+o+e;if(ok(t.x+s+S/2,cz3)&&Math.hypot(t.x+s+S/2-t.x,cz3-t.z)>=16.5)tile(t.x+s,cz3,t.x+s+S,cz3+.3,y+.12,cu)}}}}
  const R=t.vil?11:16.5,rings=Math.ceil(R/1.6);for(let i=0;i<rings;i++){const r0=i*1.6,r1=Math.min(R,r0+1.6),n=Math.max(6,Math.round(2*Math.PI*r1/1.8));for(let j=0;j<n;j++){const a0=j/n*6.2832,a1=(j+1)/n*6.2832,c=ed?hex((i+j)%2?"#e0d8f0":"#d0c4e8"):pl[(i+j*2)%3];
      const P=(r,a)=>[t.x+Math.cos(a)*r,y+.02,t.z+Math.sin(a)*r];const g=CG(t.x+Math.cos(a0)*r1,t.z+Math.sin(a0)*r1);g.quad(P(r0,a0),P(r1,a0),P(r1,a1),P(r0,a1),c)}}
  {const n=48;for(let j=0;j<n;j++){const a0=j/n*6.2832,a1=(j+1)/n*6.2832,P=(r,a,yy)=>[t.x+Math.cos(a)*r,yy,t.z+Math.sin(a)*r],g=CG(t.x+Math.cos(a0)*R,t.z+Math.sin(a0)*R);g.quad(P(R,a0,y+.02),P(R+.35,a0,y+.02),P(R+.35,a1,y+.02),P(R,a1,y+.02),hex("#7a6e62"))}}}
