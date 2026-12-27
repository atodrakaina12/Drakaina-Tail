/* chevauchement exact des maisons (rectangles orientés) */
function obbPen(a,b){const C=o=>{const c=Math.cos(o.ry),s=Math.sin(o.ry);return[[-o.hw,-o.hd],[o.hw,-o.hd],[o.hw,o.hd],[-o.hw,o.hd]].map(([p,q])=>[o.x+p*c+q*s,o.z-p*s+q*c])},A=o=>{const c=Math.cos(o.ry),s=Math.sin(o.ry);return[[c,-s],[s,c]]};
  const ca=C(a),cb=C(b);let m=1e9;for(const ax of A(a).concat(A(b))){const pa=ca.map(p=>p[0]*ax[0]+p[1]*ax[1]),pb=cb.map(p=>p[0]*ax[0]+p[1]*ax[1]),o=Math.min(Math.max(...pa),Math.max(...pb))-Math.max(Math.min(...pa),Math.min(...pb));if(o<=0)return 0;m=Math.min(m,o)}return m}
const hObb=h=>{const d=HSH[h.sh]||[8,7],s=h.d/(d[1]||7);return{x:h.x,z:h.z,hw:d[0]/2*s,hd:d[1]/2*s,ry:h.ry||0}};
function obbHit(x,z,hw,hd,ry){const me={x,z,hw:hw+.35,hd:hd+.35,ry};for(const h of HOUSES){if(Math.abs(h.x-x)>18||Math.abs(h.z-z)>18)continue;if(obbPen(me,hObb(h))>0)return true}return false}
function obbBlk(x,z,hw,hd,ry){const c=Math.cos(ry),s=Math.sin(ry);for(const[p,q]of[[-1,-1],[1,-1],[1,1],[-1,1],[0,-1],[0,1],[-1,0],[1,0]]){const a=p*hw*.9,b=q*hd*.9;if(blocked(x+a*c+b*s,z-a*s+b*c,.15))return true}return false}
/* ===== Villes rebâties rue par rue (Magnélia, Crocéa, Hargane, Margarel) ===== */
const PLANS={};
function planCtx(t){const pts=[];CHESTS.forEach(c=>pts.push([c[0],c[1]]));SHARDS.forEach(s=>pts.push([s[0],s[1]]));(typeof SIGNPOSTS!=="undefined"?SIGNPOSTS:[]).forEach(s=>pts.push([s[0],s[1]]));for(const k in BOSS)pts.push([BOSS[k].x,BOSS[k].z]);
  for(const id in Q)Q[id].steps.forEach(s=>{if(s.k==="goto")pts.push([s.x,s.z])});
  const C={t,streets:[],water:[],clear:(x,z,r)=>{for(const p of pts)if(Math.abs(p[0]-x)<r&&Math.hypot(p[0]-x,p[1]-z)<r)return false;for(const n of NPCS)if(Math.abs(n.x-x)<r&&Math.hypot(n.x-x,n.z-z)<r)return false;return true}};
  C.segD=(x,z,list)=>{let m=1e9;for(const s of list){const dx=s[2]-s[0],dz=s[3]-s[1],L=dx*dx+dz*dz||1,u=Math.max(0,Math.min(1,((x-s[0])*dx+(z-s[1])*dz)/L));m=Math.min(m,Math.hypot(x-s[0]-dx*u,z-s[1]-dz*u)-(s[4]||6)/2)}return m};
  C.street=(pts2,w,quay)=>{for(let i=0;i<pts2.length-1;i++){const sg=[pts2[i][0],pts2[i][1],pts2[i+1][0],pts2[i+1][1],w||6];if(quay)sg.quay=1;C.streets.push(sg)}};
  C.ring=(r,n,w,a0)=>{n=Math.max(8,Math.min(n,Math.round(6.283*r/12)));const p=[];for(let i=0;i<=n;i++){const a=(a0||0)+i/n*6.283;p.push([t.x+Math.cos(a)*r,t.z+Math.sin(a)*r])}C.street(p,w)};
  C.house=(x,z,ry,sh)=>{if(!HSH[sh])sh="A";const dims=HSH[sh],sc=srand()*6|0,s=.96+srand()*.08,hw=dims[0]/2*s,hd=dims[1]/2*s,al=Math.abs(Math.sin(ry))>.99||Math.abs(Math.cos(ry))>.99,c=Math.abs(Math.cos(ry)),sn=Math.abs(Math.sin(ry));
    const ex=al?(Math.round(ry/(Math.PI/2))%2?hd:hw):hw*c+hd*sn,ez=al?(Math.round(ry/(Math.PI/2))%2?hw:hd):hw*sn+hd*c,R=Math.max(hw,hd);
    if(Math.hypot(x-t.x,z-t.z)+R>t.r+2||blocked(x,z,R*.85)||obbHit(x,z,hw,hd,ry)||obbBlk(x,z,hw,hd,ry)||!C.clear(x,z,R+2.5)||roadD(x,z)<R+2||C.segD(x,z,C.streets)<R*.8+.6||C.segD(x,z,C.water)<R+.8)return false;
    let y=1e9;for(const[a,b]of[[-ex,-ez],[ex,-ez],[ex,ez],[-ex,ez],[0,0]])y=Math.min(y,ground(x+a,z+b));if(y<.3)return false;
    inst("H"+sh+sc,x,y-.05,z,s,ry);HOUSES.push({x,z,ry,sh,d:dims[1]*s,town:t.id,role:"maison"});addB(x-ex*.8,z-ez*.8,x+ex*.8,z+ez*.8);return true};
  C.lineHouses=(gap,off,cen)=>{for(const s of C.streets.concat(C.water.filter(w=>w.front))){const L=Math.hypot(s[2]-s[0],s[3]-s[1]);if(L<5)continue;const ux=(s[2]-s[0])/L,uz=(s[3]-s[1])/L,nx=-uz,nz=ux,o=(s[4]||6)/2+(off||5.2);
    for(let d=L<gap?L/2:gap/2;d<L-(L<gap?0:3);d+=gap)for(const sd of[-1,1]){const x=s[0]+ux*d+nx*o*sd,z=s[1]+uz*d+nz*o*sd,ry=Math.atan2(-nx*sd,-nz*sd),dc=Math.hypot(x-t.x,z-t.z),q=srand(),sh=dc<(cen||40)&&q<.45?"E":q<.3?"A":q<.55?"B":q<.8?"D":"C";C.house(x,z,ry,sh)}}};
  C.paveAll=(col)=>{const cs=(col||["#a89e90","#9c9284","#b0a698"]).map(hex);for(const s of C.streets){const L=Math.hypot(s[2]-s[0],s[3]-s[1]);if(L<1)continue;const ux=(s[2]-s[0])/L,uz=(s[3]-s[1])/L,nx=-uz,nz=ux,w=(s[4]||6)/2;
    for(let d=0;d<L;d+=2.2){const e=Math.min(L,d+2.25),g=CG(s[0]+ux*d,s[1]+uz*d),P2=(dd,o)=>{const x=s[0]+ux*dd+nx*o,z=s[1]+uz*dd+nz*o;return[x,ground(x,z)+.04,z]};g.quad(P2(d,-w),P2(e,-w),P2(e,w),P2(d,w),cs[(d/2.2|0)%cs.length]);
      for(const sd of[-1,1])box(g,T({x:s[0]+ux*(d+1.1)+nx*sd*(w+.15),y:ground(s[0]+ux*(d+1.1),s[1]+uz*(d+1.1)),z:s[1]+uz*(d+1.1)+nz*sd*(w+.15),ry:Math.atan2(ux,uz)}),.3,.14,2.2,"#d8d0c2")}}};
  C.lamps=(step)=>{for(const s of C.streets){const L=Math.hypot(s[2]-s[0],s[3]-s[1]),ux=(s[2]-s[0])/L,uz=(s[3]-s[1])/L,nx=-uz,nz=ux,w=(s[4]||6)/2+.8;for(let d=step/2,k=0;d<L;d+=step,k++){const sd=k%2?1:-1,x=s[0]+ux*d+nx*w*sd,z=s[1]+uz*d+nz*w*sd;if(!blocked(x,z,.4)&&C.segD(x,z,C.water)>1)lamp(x,z)}}};
  return C}
/* canal avec quais, garde-corps, ponts et barques */
function canal(C,pts,w,bridgesAt){const t=C.t,segs=[];for(let i=0;i<pts.length-1;i++)segs.push([pts[i][0],pts[i][1],pts[i+1][0],pts[i+1][1],w]);segs.forEach(s=>{s.front=1;C.water.push(s)});
  const BR=(bridgesAt||[]).slice(),X=(a,b,c,d)=>{const r=[b[0]-a[0],b[1]-a[1]],q=[d[0]-c[0],d[1]-c[1]],den=r[0]*q[1]-r[1]*q[0];if(Math.abs(den)<1e-9)return null;const u=((c[0]-a[0])*q[1]-(c[1]-a[1])*q[0])/den,v=((c[0]-a[0])*r[1]-(c[1]-a[1])*r[0])/den;return u>=0&&u<=1&&v>=0&&v<=1?[a[0]+r[0]*u,a[1]+r[1]*u]:null};
  for(const s of segs)for(const st of C.streets){if(st.quay)continue;const p=X([s[0],s[1]],[s[2],s[3]],[st[0],st[1]],[st[2],st[3]]);if(p)BR.push(p)}
  const isBridge=(x,z)=>{if(roadD(x,z)<4.2)return true;for(const b of BR)if(Math.hypot(x-b[0],z-b[1])<4)return true;return false};
  for(const s of segs){const L=Math.hypot(s[2]-s[0],s[3]-s[1]),ux=(s[2]-s[0])/L,uz=(s[3]-s[1])/L,nx=-uz,nz=ux,hw=w/2;
    for(let d=0;d<L;d+=2){const e=Math.min(L,d+2.05),mx=s[0]+ux*(d+1),mz=s[1]+uz*(d+1),g=CG(mx,mz),y=t.h,P2=(dd,o,yy)=>[s[0]+ux*dd+nx*o,yy,s[1]+uz*dd+nz*o];
      g.quad(P2(d,-hw,y+.05),P2(e,-hw,y+.05),P2(e,hw,y+.05),P2(d,hw,y+.05),hex(((d/2|0)%2)?"#3f8fd0":"#4a9ad8"),0);
      for(const sd of[-1,1]){const bx=mx+nx*sd*(hw+.35),bz=mz+nz*sd*(hw+.35);box(g,T({x:bx,y:y-.2,z:bz,ry:Math.atan2(ux,uz)}),.7,.75,2.1,"#b8ae9c");
        if(!isBridge(bx,bz)){box(g,T({x:bx,y:y+.55,z:bz,ry:Math.atan2(ux,uz)}),.12,.5,2.1,"#5a4a3a");addC(bx,bz,.7);addC(mx+nx*sd*hw*.4,mz+nz*sd*hw*.4,.9)}}}}
  // ponts aux croisements des rues
  const done=[];for(const s of segs){const L=Math.hypot(s[2]-s[0],s[3]-s[1]),ux=(s[2]-s[0])/L,uz=(s[3]-s[1])/L;for(let d=0;d<L;d+=1.5){const x=s[0]+ux*d,z=s[1]+uz*d;if(!isBridge(x,z)||done.some(q=>Math.hypot(q[0]-x,q[1]-z)<9))continue;done.push([x,z]);
    const g=CG(x,z),y=t.h,ry=Math.atan2(ux,uz)+Math.PI/2;box(g,T({x,y:y+.25,z,ry}),w+2.4,.3,5,"#c8bca8");for(const sd of[-1,1]){const ox=x+Math.cos(ry)*0+Math.sin(ry+Math.PI/2)*sd*2.4,oz=z+Math.cos(ry+Math.PI/2)*sd*2.4;box(g,T({x:ox,y:y+.55,z:oz,ry}),w+2.4,.6,.3,"#d8cfbd");
      for(let k=-2;k<=2;k++)cyl(g,T({x:ox+Math.sin(ry)*k*(w+2)/4,y:y+.55,z:oz+Math.cos(ry)*k*(w+2)/4}),.12,.12,.9,5,"#b8ae9c")}
    for(let k=0;k<=6;k++){const a=k/6*Math.PI;box(g,T({x:x+Math.sin(ry)*(Math.cos(a)*(w/2)),y:y-.2+Math.sin(a)*.5,z:z+Math.cos(ry)*(Math.cos(a)*(w/2)),ry}),.9,.3,4.6,"#b8ae9c")}}}
  // barques
  for(const s of segs){const L=Math.hypot(s[2]-s[0],s[3]-s[1]);if(L<14)continue;const ux=(s[2]-s[0])/L,uz=(s[3]-s[1])/L,x=s[0]+ux*L*.5+(-uz)*1.6,z=s[1]+uz*L*.5+ux*1.6;if(roadD(x,z)<6)continue;const g=CG(x,z),ry=Math.atan2(ux,uz);
    box(g,T({x,y:t.h,z,ry}),1.4,.45,4.2,"#8a5a32");box(g,T({x,y:t.h+.4,z,ry}),1.5,.08,4.3,"#c9a24a");cyl(g,T({x:x+ux*1.6,y:t.h+.4,z:z+uz*1.6}),.04,.04,1.4,4,"#5a3a20")}}
function plaza(t,r,col){const g=CG(t.x,t.z),cs=(col||["#d8ccb8","#cbbfa8"]).map(hex);for(let k=0;k<5;k++){const r0=k*r/5,r1=(k+1)*r/5,n=12+k*8;for(let i=0;i<n;i++){const a0=i/n*6.283,a1=(i+1)/n*6.283,P2=(rr,a)=>[t.x+Math.cos(a)*rr,t.h+.035,t.z+Math.sin(a)*rr];g.quad(P2(r0,a0),P2(r1,a0),P2(r1,a1),P2(r0,a1),cs[(i+k)%2])}}}
function mosaic(x,z,r,y){const g=CG(x,z),C=["#e86a8a","#ffd84a","#8ae070","#6ac0e8","#ffffff","#c08aff"];for(let k=0;k<4;k++){const r0=k*r/4,r1=(k+1)*r/4,n=8+k*6;for(let i=0;i<n;i++){const a0=i/n*6.283,a1=(i+1)/n*6.283,P2=(rr,a)=>[x+Math.cos(a)*rr,y+.05,z+Math.sin(a)*rr];g.quad(P2(r0,a0),P2(r1,a0),P2(r1,a1),P2(r0,a1),hex(C[(i*(k+1))%6]))}}}
/* ---------- Magnélia : ville marchande traversée par son canal ---------- */
PLANS.magnolia=t=>{const C=planCtx(t),x0=t.x,z0=t.z;plaza(t,24);
  C.street([[x0-44,z0-92],[x0-35,z0-60],[x0-29,z0-28],[x0-27,z0+8],[x0-35,z0+44],[x0-48,z0+78]],6,1);
  C.street([[x0-77,z0-80],[x0-66,z0-36],[x0-62,z0+8],[x0-68,z0+42],[x0-82,z0+72]],5,1);
  C.ring(46,20,7,.1);C.ring(78,28,6,.05);
  for(const a of[.4,1.3,2.0,2.8,3.7,4.5,5.2,5.9]){const c=Math.cos(a),s2=Math.sin(a);C.street([[x0+c*28,z0+s2*28],[x0+c*100,z0+s2*100]],5)}
  canal(C,[[x0-64,z0-108],[x0-52,z0-66],[x0-44,z0-28],[x0-42,z0+8],[x0-50,z0+46],[x0-64,z0+80],[x0-82,z0+108]],8);
  C.paveAll();C.lineHouses(9.6,5.4,48);C.lamps(16);
  const sp=[];for(let i=0;i<8;i++){const a=i/8*6.283+.2;sp.push([x0+Math.cos(a)*30,z0+Math.sin(a)*30])}sp.forEach((p,i)=>{if(!blocked(p[0],p[1],1.8))stall(p[0],p[1],["#e8d070","#e86a5a","#6ac0e8","#8ae070"][i%4])});
  SIGNS.push({t:"Quai des Fraises",x:x0-30,y:t.h+6,z:z0-10,small:1});SIGNS.push({t:"Canal de Magnélia",x:x0-44,y:t.h+5,z:z0+20,small:1});return C};
/* ---------- Crocéa : capitale fleurie, grande avenue et mosaïques ---------- */
PLANS.crocus=t=>{const C=planCtx(t),x0=t.x,z0=t.z;plaza(t,22,["#e8dcc8","#d8c8b0"]);
  C.street([[x0,z0+t.r+6],[x0,z0+22]],10);C.street([[x0-22,z0],[x0-40,z0-20],[x0-50,z0-72]],9);C.street([[x0-t.r-6,z0],[x0-22,z0]],8);C.street([[x0+22,z0],[x0+t.r+6,z0]],8);
  C.ring(34,22,7,.07);C.ring(62,30,6,.03);for(const a of[.8,2.4,3.9,5.5]){const c=Math.cos(a),s=Math.sin(a);C.street([[x0+c*24,z0+s*24],[x0+c*(t.r+4),z0+s*(t.r+4)]],5)}
  C.paveAll(["#d8ccb8","#cfc2ac","#e0d6c4"]);for(const[dx,dz]of[[0,34],[0,-34],[34,0],[-34,0],[0,62],[44,44],[-44,44]])mosaic(x0+dx,z0+dz,4.2,ground(x0+dx,z0+dz));
  C.lineHouses(9.2,5.6,50);C.lamps(14);
  for(let i=0;i<600;i++){const a=srand()*6.283,r=10+srand()*(t.r-8),x=x0+Math.cos(a)*r,z=z0+Math.sin(a)*r;if(blocked(x,z,.6)||C.segD(x,z,C.streets)<.4||roadD(x,z)<3)continue;flower(null,x,z)}
  {const hb=HOUSES.filter(h=>h.town==="crocus").sort((a,b)=>Math.hypot(a.x-x0,a.z-z0-34)-Math.hypot(b.x-x0,b.z-z0-34))[0];if(hb){hb.role="auberge2";SIGNS.push({t:"Auberge Honey Bone",x:hb.x,y:ground(hb.x,hb.z)+11,z:hb.z,small:1})}}
  SIGNS.push({t:"Grande avenue des Fleurs",x:x0,y:t.h+7,z:z0+44,small:1});return C};
/* ---------- Hargane : port marchand ---------- */
PLANS.hargeon=t=>{const C=planCtx(t),x0=t.x,z0=t.z;plaza(t,16,["#c8c0b0","#b8b0a0"]);C.ring(26,16,6,.1);C.ring(48,22,5,.1);
  for(const a of[0,1.05,2.1,3.14,4.2,5.25]){const c=Math.cos(a),s=Math.sin(a);C.street([[x0+c*16,z0+s*16],[x0+c*(t.r+4),z0+s*(t.r+4)]],5)}
  C.paveAll(["#b8b0a2","#aaa294","#c2baac"]);C.lineHouses(9.4,5.2,30);C.lamps(15);
  for(let i=0;i<10;i++){const a=i/10*6.283,x=x0+Math.cos(a)*20,z=z0+Math.sin(a)*20;if(!blocked(x,z,1.8))stall(x,z,["#e8d070","#6ac0e8","#ffffff","#e86a5a"][i%4])}
  for(let i=0;i<8;i++){const a=srand()*6.28,r=30+srand()*20;crate(x0+Math.cos(a)*r,z0+Math.sin(a)*r,1)}SIGNS.push({t:"Marché du port",x:x0,y:t.h+7,z:z0+20,small:1});return C};
/* ---------- Margarel : ville coupée en deux par sa rivière ---------- */
PLANS.margaret=t=>{const C=planCtx(t),x0=t.x,z0=t.z;C.street([[x0,z0-t.r-4],[x0,z0+t.r+4]],7);C.ring(22,14,5,.1);canal(C,[[x0-t.r-6,z0-6],[x0-10,z0-2],[x0+10,z0+3],[x0+t.r+6,z0+8]],10,[[x0,z0]]);
  C.paveAll();C.lineHouses(9.4,5.2,24);C.lamps(15);SIGNS.push({t:"Grand pont de Margarel",x:x0,y:t.h+6,z:z0,small:1});return C};
/* remplacement du générateur pour ces villes */
{const _cg=cityGen;cityGen=function(){/* les villes dessinées à la main sont sautées par la génération, mais restent dans TOWNS pour que le relief (place aplanie) reste juste */const S=window.CGSKIP||(window.CGSKIP=new Set()),pl=TOWNS.filter(t=>PLANS[t.id]);pl.forEach(t=>S.add(t));try{_cg()}finally{pl.forEach(t=>S.delete(t))}
  seed=4242;for(const t of pl){try{PLANS[t.id](t);const mine=HOUSES.filter(q=>q.town===t.id).sort((a,b)=>Math.hypot(a.x-t.x,a.z-t.z)-Math.hypot(b.x-t.x,b.z-t.z));for(const r of["epicerie","tailleur","armurerie","taverne","taverne"]){const q=mine.find(q=>q.role==="maison"&&q.sh==="E")||mine.find(q=>q.role==="maison");if(q)q.role=r}
      for(const q of mine)if(q.role==="auberge2")q.role="taverne";if(!blocked(t.x,t.z,4.4)&&!/magnolia|crocus/.test(t.id))fountain(t.x,t.z)}catch(e){console.error("plan "+t.id,e)}}}}
/* ---------- toutes les autres villes, rue par rue ---------- */
function genericPlan(t,theme){const C=planCtx(t),x0=t.x,z0=t.z,r=t.r,a0=(t.x*.013+t.z*.007)%1;plaza(t,Math.max(10,r*.22));C.ring(r*.42,18,6,a0);C.ring(r*.76,24,5,a0+.1);
  const nR=r>55?8:6;for(let i=0;i<nR;i++){const a=a0+i/nR*6.283+.2,c=Math.cos(a),s=Math.sin(a);C.street([[x0+c*r*.22,z0+s*r*.22],[x0+c*(r+4),z0+s*(r+4)]],5)}
  C.paveAll(theme.pave);C.lineHouses(9.4,5.2,r*.45);C.lamps(16);if(theme.extra)theme.extra(C,t);return C}
const TH={akane:{pave:["#e8dcc0","#dccfae","#f0e6cc"],extra:(C,t)=>{for(const s of C.streets){const L=Math.hypot(s[2]-s[0],s[3]-s[1]),ux=(s[2]-s[0])/L,uz=(s[3]-s[1])/L;for(let d=5;d<L;d+=11){const x=s[0]+ux*d-uz*4.2,z=s[1]+uz*d+ux*4.2;if(!blocked(x,z,1))tree(x,z,.9,"palm")}}SIGNS.push({t:"Promenade d'Akaré",x:t.x,y:t.h+7,z:t.z+14,small:1})}},
  hosenka:{pave:["#b8aca0","#aca092","#c4b8aa"],extra:(C,t)=>{for(let i=0;i<3;i++){const sp=findSpot(t.x,t.z,10,t.r*.8,4);if(!sp)continue;const g=CG(sp[0],sp[1]),y=gy(sp[0],sp[1]);cyl(g,T({x:sp[0],y,z:sp[1]}),3.6,3.6,.5,14,"#8a8a8a");cyl(g,T({x:sp[0],y:y+.42,z:sp[1],w:-.6}),3.1,3.1,.1,14,"#7ae8e0");for(let k=0;k<3;k++)sph(g,T({x:sp[0],y:y+1.2+k*.9,z:sp[1],w:.6}),.7+k*.3,"#f4f8fa",6,3);addC(sp[0],sp[1],3.8)}SIGNS.push({t:"Bains de Hosenkaï",x:t.x,y:t.h+8,z:t.z,small:1})}},
  freesia:{pave:["#d8ccb8","#e0d4c0"],extra:(C,t)=>{for(let i=0;i<700;i++){const a=srand()*6.283,rr=8+srand()*(t.r-6),x=t.x+Math.cos(a)*rr,z=t.z+Math.sin(a)*rr;if(blocked(x,z,.5)||C.segD(x,z,C.streets)<.3||roadD(x,z)<3)continue;flower(null,x,z)}}},
  mildian:{extra:(C,t)=>{for(let i=0;i<60;i++){const a=srand()*6.283,rr=t.r*.85+srand()*20,x=t.x+Math.cos(a)*rr,z=t.z+Math.sin(a)*rr;if(blocked(x,z,1.5)||roadD(x,z)<4)continue;inst("oakB",x,gy(x,z),z,.6,srand()*6);inst("bushC",x+1,gy(x,z)+1.2,z,.6,0);addC(x,z,.4)}}},
  era:{pave:["#e8e4dc","#dcd8d0","#f0ece4"]},shirotsume:{pave:["#a8a094","#9c9488"]},oak:{pave:["#9a9488","#8e887c"]},onibus:{},clover:{},kunugi:{},oshibana:{},acalypha:{pave:["#d8ccb4","#ccc0a8"]}};
for(const id in TH)PLANS[id]=t=>genericPlan(t,TH[id]);
/* ---------- épicerie / boutique séparées, enseignes sur les bâtiments ---------- */
IKIND.boutique={n:"Boutique",w:15,d:12,h:4.8};
{const _cg=cityGen;cityGen=function(){_cg();const label={epicerie:"Épicerie",boutique:"Boutique",tailleur:"Tailleur",armurerie:"Armurerie",taverne:"Taverne"};
  for(const t of TOWNS){const mine=HOUSES.filter(q=>q.town===t.id);if(!mine.length)continue;if(!mine.some(q=>q.role==="boutique")){const q=mine.filter(q=>q.role==="maison").sort((a,b)=>Math.hypot(a.x-t.x,a.z-t.z)-Math.hypot(b.x-t.x,b.z-t.z))[0];if(q)q.role="boutique"}
    for(const q of mine){const lb=label[q.role];if(!lb)continue;const fx=Math.sin(q.ry),fz=Math.cos(q.ry);SIGNS.push({t:lb,x:q.x+fx*(q.d/2+.4),y:ground(q.x,q.z)+4.6,z:q.z+fz*(q.d/2+.4),small:1,shop:1});
      const g=CG(q.x,q.z),bx=q.x+fx*(q.d/2+.25),bz=q.z+fz*(q.d/2+.25),by=ground(q.x,q.z)+3.3;box(g,T({x:bx,y:by,z:bz,ry:q.ry}),2.6,.8,.12,{epicerie:"#3f8a43",boutique:"#6a3a9a",tailleur:"#c04a8a",armurerie:"#5a5a6a",taverne:"#8a4a2a"}[q.role]);box(g,T({x:bx+fx*.02,y:by+.15,z:bz+fz*.02,ry:q.ry,w:-.8}),2.2,.5,.12,"#ffe9a8")}}}}
{const _bi=buildInterior;buildInterior=function(e){if(e.k!=="boutique")return _bi(e);_bi(Object.assign({},e,{k:"epicerie"}));INT.k="boutique";INT.name=roleName(e);
  for(const n of INT.npcs)if(n.shop){n.shop="items";n.n="Marchande de potions";n.look={robe:"#6a3a9a",robe2:"#3a1a5a",hair:"#e8c070"};n.parts=charParts(Object.assign({seed:n.n,name:n.n},n.look))}}}
/* prix revus à la hausse */
for(const k in ITEMS){const it=ITEMS[k];if(it.cat==="food"||it.cat==="drink")it.p=Math.round(it.p*2.5);else if(["potion","ether","hipot","hiether","plume"].includes(k))it.p=Math.round(it.p*1.8)}
/* ---------- dômes magiques visibles sur les zones verrouillées ---------- */
let DOMEM=null;const DOMES={};function domeGeo(){if(DOMEM)return DOMEM;const g=new Geo();const N=36,M=14;for(let j=0;j<M;j++)for(let i=0;i<N;i++){const a0=i/N*6.283,a1=(i+1)/N*6.283,b0=j/M*Math.PI/2,b1=(j+1)/M*Math.PI/2,P2=(a,b)=>[Math.cos(a)*Math.cos(b),Math.sin(b),Math.sin(a)*Math.cos(b)],line=(i%3===0||j%3===0);
  g.quad(P2(a0,b0),P2(a1,b0),P2(a1,b1),P2(a0,b1),line?[.55,.35,1]:[.22,.12,.45])}return DOMEM=upload(g)}
function domeOf(r){if(DOMES[r])return DOMES[r];const Z=ZONES[r];if(!Z||Z.cx==null)return null;let cx=Z.cx,cz=Z.cz;if(region(cx,cz)!==r){for(let k=0;k<400;k++){const a=k*2.4,rr=k*2.5,x=Z.cx+Math.cos(a)*rr,z=Z.cz+Math.sin(a)*rr;if(region(x,z)===r){cx=x;cz=z;break}}}
  const N=48,ray=(x0,z0,a)=>{let d=0,last=0;while(d<1600){d+=6;const g=region(x0+Math.cos(a)*d,z0+Math.sin(a)*d);if(g===r)last=d;else if(d-last>70)break}return last};
  let sx=0,sz=0;for(let i=0;i<N;i++){const a=i/N*6.283,d=ray(cx,cz,a);sx+=cx+Math.cos(a)*d/2;sz+=cz+Math.sin(a)*d/2}cx=sx/N;cz=sz/N;
  const D=[],GE=[];let R=0,gm=ground(cx,cz);for(let i=0;i<N;i++){const a=i/N*6.283;let d=ray(cx,cz,a)+5;D.push(d);R=Math.max(R,d);const ex=cx+Math.cos(a)*d,ez=cz+Math.sin(a)*d;GE.push(ground(ex,ez)-3);for(let k=1;k<4;k++)gm=Math.max(gm,ground(cx+Math.cos(a)*d*k/4,cz+Math.sin(a)*d*k/4))}
  for(let i=0;i<N;i++)D[i]=(D[(i+N-1)%N]+2*D[i]+D[(i+1)%N])/4;
  const top=gm+Math.min(150,Math.max(40,R*.35)),M=14,g=new Geo(),P2=(i,j)=>{const a=i/N*6.283,b=j/M*Math.PI/2,k=i%N,d=D[k]*Math.cos(b),y=GE[k]+(top-GE[k])*Math.sin(b);return[Math.cos(a)*d,y,Math.sin(a)*d]};
  for(let j=0;j<M;j++)for(let i=0;i<N;i++){const line=(i%3===0||j%3===0);g.quad(P2(i,j),P2(i+1,j),P2(i+1,j+1),P2(i,j+1),line?[.55,.35,1]:[.22,.12,.45])}
  return DOMES[r]={x:cx,z:cz,R,m:upload(g)}}
{const _de=drawExtra;drawExtra=function(sp,t){_de(sp,t);if(OPT.domes!==true||sp||INSIDE||!P||typeof zoneLocked!=="function")return;const lst=Object.keys(ZONES).filter(r=>(ZONES[r].area||"main")==="main"&&zoneLocked(r));if(!lst.length)return;const m=domeGeo();
  gl.enable(gl.BLEND);gl.blendFunc(gl.ONE,gl.ONE);gl.depthMask(false);for(const r of lst){const d=domeOf(r);if(!d)continue;const dist=Math.hypot(d.x-pl.x,d.z-pl.z)-d.R;if(dist>2600)continue;const pu=.85+Math.sin(t*1.5)*.15;
    drawMesh(d.m,new Float32Array([1,0,0,0,0,1,0,0,0,0,1,0,d.x,0,d.z,1]),[1.3*pu,.75*pu,1.9*pu],.9)}gl.depthMask(true);gl.disable(gl.BLEND)}}
