/* ===== Bateau pilotable, quais, météo et tempêtes ===== */
const BOAT={on:false,x:0,z:0,ry:0,v:0,y:-.2,pitch:0,roll:0};let DOCKS=[],boatM=null,dockM=null,INSIDE=false;
const rotZ=a=>{const c=Math.cos(a),s=Math.sin(a);return new Float32Array([c,s,0,0,-s,c,0,0,0,0,1,0,0,0,0,1])};
function boatGeo(){const g=new Geo(),W="#7a4a26",D="#b8864e";
  box(g,T({y:-.5}),2.3,1.1,5,W);box(g,T({y:-.5,z:-2.5}),1.7,1.1,1.2,W);box(g,T({y:-.5,z:-3.2}),1,1.1,1,W);box(g,T({y:-.5,z:-3.75}),.45,1.05,.6,W);
  box(g,T({y:.58}),2.1,.1,5.4,D);box(g,T({y:.58,z:-3}),1.3,.1,1.4,D);for(const sx of[-1,1])box(g,T({x:sx*1.15,y:.6}),.12,.35,5.2,"#5a3418");
  box(g,T({y:-.62}),2.36,.1,5.06,"#f2efe8");box(g,T({y:-.62,z:-2.5}),1.76,.1,1.26,"#f2efe8");
  cyl(g,T({y:.6,z:-.4}),.12,.09,6.4,7,"#5a3418");box(g,T({y:1.4,z:-.25,w:.3}),.06,4.6,2.6,"#f4efe2");box(g,T({y:3.2,z:-.21,w:.3}),.07,1,2.64,"#c0303a");
  box(g,T({y:6.8,z:-.4,w:.6}),.05,.5,.8,"#c0303a");box(g,T({y:.6,z:1.6}),1.6,1.1,1.4,"#8a5a32");box(g,T({y:1.7,z:1.6}),1.8,.12,1.6,"#5a3418");
  box(g,T({y:1.0,z:.88,w:-1}),.5,.35,.05,"#ffd890");cyl(g,T({y:.6,z:2.55,rx:Math.PI/2}),.06,.06,.5,6,"#3a2a1a");return upload(g)}
function dockGeo(){const g=new Geo();for(const d of DOCKS){if(d.old)continue;const dx=d.wx-d.lx,dz=d.wz-d.lz,L2=Math.hypot(dx,dz),a=Math.atan2(dx,dz);
    for(let k=-1;k<=L2+1;k+=1.2){const x=d.lx+dx/L2*k,z=d.lz+dz/L2*k;box(g,T({x,y:.3,z,ry:a}),2.6,.18,1.1,k%2.4<1.2?"#9a6a3a":"#8a5a32")}
    for(let k=0;k<=L2;k+=3)for(const s of[-1.3,1.3]){const x=d.lx+dx/L2*k+Math.cos(a)*s,z=d.lz+dz/L2*k-Math.sin(a)*s;cyl(g,T({x,y:-3,z}),.16,.16,4.1,6,"#5a3a20")}}
  return upload(g)}
function findDock(t){let best=null;for(let i=0;i<32;i++){const a=i/32*6.2832,cx=Math.cos(a),cz=Math.sin(a);let land=null;
    for(let r=t.r*.6;r<t.r+170;r+=2){const x=t.x+cx*r,z=t.z+cz*r,h=Hbase(x,z);if(h>.6){land=[x,z];continue}if(land&&h<-1.4){const d=r;if(!best||d<best.d)best={d,lx:land[0],lz:land[1],wx:x+cx*6,wz:z+cz*6,bx:x+cx*13,bz:z+cz*13,n:t.n};break}if(land&&h<.6)continue;if(!land)continue}}
  return best}
function buildDocks(){DOCKS=[];for(const t of TOWNS){if(!(t.isl||["hargeon","akane","galuna","camptenro","margaret","v11","v17"].includes(t.id)))continue;
    if(t.id==="hargeon"){DOCKS.push({lx:-344,lz:15,wx:-386,wz:15,bx:-386,bz:20.6,ry:Math.PI/2,n:t.n,old:1});continue}
    const d=findDock(t);if(!d)continue;const L=Math.hypot(d.wx-d.lx,d.wz-d.lz),cx=(d.wx-d.lx)/L,cz=(d.wz-d.lz)/L,px=-cz,pz=cx;d.ry=Math.atan2(-cx,-cz);
    for(const s of[1,-1]){const bx=d.wx-cx*2+px*2.9*s,bz=d.wz-cz*2+pz*2.9*s;if(Hbase(bx,bz)<-.5&&Hbase(bx+cx*3,bz+cz*3)<-.5&&Hbase(bx-cx*3,bz-cz*3)<-.5){d.bx=bx;d.bz=bz;break}}if(d.bx==null){d.bx=d.wx+cx*4;d.bz=d.wz+cz*4}
    WALKS.push([d.lx-cx*3,d.lz-cz*3,d.wx+cx*1.2,d.wz+cz*1.2,1.35,.5]);DOCKS.push(d)}
  if(!P.boat||P.boatv!==2){const h=DOCKS[0];P.boat={x:h.bx,z:h.bz,ry:h.ry};P.boatv=2}
  boatM=boatGeo();dockM=dockGeo()}
const water=(x,z)=>x<INX&&x>AREAS[0].x0+10&&x<AREAS[0].x1-10&&z>AREAS[0].z0+10&&z<AREAS[0].z1-10&&Hbase(x,z)<-.45;
function boardBoat(d){if(d){const far=Math.hypot(P.boat.x-d.bx,P.boat.z-d.bz)>40;if(far){P.boat={x:d.bx,z:d.bz,ry:d.ry};toast("Un passeur a ramené ton bateau à ce quai")}}
  fade(()=>{BOAT.on=true;BOAT.x=P.boat.x;BOAT.z=P.boat.z;BOAT.ry=P.boat.ry;BOAT.v=0;pl.x=BOAT.x;pl.z=BOAT.z;pl.ry=BOAT.ry;pl.air=false;pl.jy=0;cam.dist=Math.max(cam.dist,13);
    P.st.boards=(P.st.boards||0)+1;toast("À la barre ! "+keyName(BIND.avancer)+"/"+keyName(BIND.reculer)+" : vitesse · "+keyName(BIND.gauche)+"/"+keyName(BIND.droite)+" : barre · "+keyName(BIND.interagir)+" près d'une côte : débarquer");checkAch()})}
function landSpot(){for(let r=3;r<=9;r+=1.5)for(let i=0;i<16;i++){const a=i/16*6.2832,x=BOAT.x+Math.cos(a)*r,z=BOAT.z+Math.sin(a)*r;if(ground(x,z)>.15&&!blocked(x,z,.7))return[x,z]}return null}
function leaveBoat(p){fade(()=>{BOAT.on=false;P.boat={x:BOAT.x,z:BOAT.z,ry:BOAT.ry};pl.x=p[0];pl.z=p[1];placeFollowers();cam.dist=Math.min(cam.dist,10);save();
  if(Math.hypot(WI(pl.x,pl.z)[0]+1280,WI(pl.x,pl.z)[1])<240){P.st.tenroSea=1;checkAch()}})}
function boatUpdate(dt){if(!BOAT.on)return;const st=WX.c.storm;
  if(!busy()){const f=(kd("avancer")||keys.ArrowUp?1:0)-(kd("reculer")||keys.ArrowDown?1:0)+joy.f,s=(kd("droite")?1:0)-(kd("gauche")?1:0)+joy.s,boost=kd("courir")||keys.shift;
    const vmax=(boost?30:20)*(1-st*.35);const tv=f>.1?vmax*Math.min(1,f):f<-.1?-6:0;BOAT.v+=clamp(tv-BOAT.v,-dt*6,dt*(boost?7:5));
    BOAT.ry-=s*dt*(.5+Math.min(1,Math.abs(BOAT.v)/8))*(BOAT.v<0?-1:1);if(keys.ArrowLeft)cam.yaw-=dt*2.2*(OPT.krot||1);if(keys.ArrowRight)cam.yaw+=dt*2.2*(OPT.krot||1)}else BOAT.v*=Math.pow(.2,dt);
  const fx=-Math.sin(BOAT.ry),fz=-Math.cos(BOAT.ry),t=now(),drift=st*Math.sin(t*.3)*2.5;let nx=BOAT.x+fx*BOAT.v*dt+drift*fz*dt,nz=BOAT.z+fz*BOAT.v*dt-drift*fx*dt;
  if(water(nx+fx*3*Math.sign(BOAT.v||1),nz+fz*3*Math.sign(BOAT.v||1))&&water(nx,nz)){BOAT.x=nx;BOAT.z=nz}else{BOAT.v*=-.25}
  const amp=(.08+st*.5+WX.c.rain*.1)*(OPT.motion==null?1:OPT.motion);BOAT.y=-.2+Math.sin(t*1.3)*amp*.5;BOAT.pitch=Math.sin(t*1.1+1)*amp*.12+BOAT.v*.002;BOAT.roll=Math.sin(t*.9)*amp*.18;
  pl.x=BOAT.x;pl.z=BOAT.z;pl.ry=BOAT.ry;pl.mv=false;pl.y=BOAT.y+.62;
  P.st.sail=(P.st.sail||0)+dt;if(st>.6)P.st.storm=(P.st.storm||0)+dt;if(Math.random()<dt*.2)checkAch()}
function boatNear(){if(INSIDE)return;if(BOAT.on){const p=landSpot();if(p)near={act:()=>leaveBoat(p),lbl:"Débarquer",n:"Débarquer"};return}
  if(P.boat&&Math.hypot(P.boat.x-pl.x,P.boat.z-pl.z)<7.5){near={act:()=>boardBoat(null),lbl:"Monter dans ton bateau",n:"Bateau"};return}
  for(const d of DOCKS){const dx=d.wx-d.lx,dz=d.wz-d.lz,L=dx*dx+dz*dz||1,t=clamp(((pl.x-d.lx)*dx+(pl.z-d.lz)*dz)/L,-.15,1);if(Math.hypot(pl.x-d.lx-dx*t,pl.z-d.lz-dz*t)<4){near={act:()=>boardBoat(d),lbl:"Prendre ton bateau (quai de "+d.n.split(",")[0]+")",n:"Bateau"};return}}}
function drawBoat(sp){if(!boatM)return;const b=BOAT.on?BOAT:P.boat?{x:P.boat.x,z:P.boat.z,ry:P.boat.ry,y:-.2+Math.sin(now()*1.3)*.04,pitch:0,roll:0}:null;
  if(b&&Math.hypot(b.x-pl.x,b.z-pl.z)<(sp?80:400)){const M=mul(mdl(b.x,b.y,b.z,b.ry,1),mul(rotX(b.pitch||0),rotZ(b.roll||0)));sp?drawDepth(boatM,M):drawMesh(boatM,M)}
  if(dockM&&!sp)drawMesh(dockM,ID)}

/* --- météo --- */
const WX={c:{cloud:0,rain:0,storm:0,fog:0,snow:0},g:{cloud:0,rain:0,storm:0,fog:0,snow:0},t:40,name:"Ciel dégagé",flash:0,nextFl:5};
const WXT={clair:["Ciel dégagé",{}],nuageux:["Nuageux",{cloud:.6}],pluie:["Pluie",{cloud:.85,rain:.8,fog:.25}],orage:["Orage",{cloud:1,rain:1,storm:1,fog:.35}],brume:["Brume",{cloud:.4,fog:.8}],neige:["Neige",{cloud:.75,snow:.9,fog:.3}],tempete:["Tempête en mer",{cloud:1,rain:1,storm:1,fog:.45}]};
function pickWeather(){const r=region(pl.x,pl.z),sea=r==="ocean"||BOAT.on,north=r==="nordlointain"||WI(pl.x,pl.z)[1]<-760,ed=areaAt(pl.x).id==="edolas",q=Math.random();let k;
  if(ed)k=q<.8?"clair":"brume";else if(sea)k=q<.3?"tempete":q<.45?"pluie":q<.65?"nuageux":"clair";else if(north)k=q<.4?"neige":q<.55?"nuageux":q<.65?"brume":"clair";
  else{const tm=P.time;k=q<.12?"pluie":q<.2?"orage":q<.42?"nuageux":(tm>.2&&tm<.33&&q<.6)?"brume":"clair"}
  if(OPT.weather===false)k="clair";const d=WXT[k];WX.name=d[0];WX.k=k;for(const key in WX.g)WX.g[key]=d[1][key]||0;WX.t=rf(90,220);if(k!=="clair")toast("Météo : "+d[0].toLowerCase())}
function wxUpdate(dt){WX.t-=dt;if(WX.t<=0)pickWeather();const k2=1-Math.exp(-dt*.12);for(const k in WX.c)WX.c[k]+=(WX.g[k]-WX.c[k])*k2;
  if(WX.c.storm>.55&&!INSIDE){WX.nextFl-=dt;if(WX.nextFl<=0){WX.flash=OPT.flash==null?1:OPT.flash;WX.nextFl=rf(3,11);if(OPT.thunder!==false){const dd=Math.random();setTimeout(()=>{if(typeof thunder==="function")thunder(dd)},250+dd*2600)}}}WX.flash=Math.max(0,WX.flash-dt*3);
  if(P.lvl&&WX.c.storm>.6&&!BOAT.on&&!INSIDE&&Math.random()<dt*.02)toast("L'orage gronde… abrite-toi dans un bâtiment !")}
function wxFog(){if(INSIDE)return 4;const c=WX.c;return Math.max(.32,1-.5*c.fog-.25*c.rain-.25*c.storm-.25*c.snow)*(OPT.fogm||1)}
function wxLight(L){if(INSIDE)return{L:[.3,.9,.3].map(v=>v/Math.hypot(.3,.9,.3)),sunD:[0,1,0],sunC:[.75,.66,.52],top:[.15,.1,.08],hor:[.2,.14,.1],amb:[.62,.52,.42],gnd:[.3,.24,.18],night:.35,moon:false};
  const c=WX.c,cl=c.cloud,gray=[.52,.56,.6].map(v=>v*(.25+.75*(1-L.night)));L.sunC=L.sunC.map(v=>v*(1-.65*cl)*(1+WX.flash*2));L.top=mixv(L.top,gray.map(v=>v*.8),cl*.85);L.hor=mixv(L.hor,gray,cl*.8);
  L.amb=mixv(L.amb,[.4,.42,.46].map(v=>v*(.3+.7*(1-L.night))),cl*.5).map(v=>v*(1+WX.flash*1.5));if(c.snow>.1)L.hor=mixv(L.hor,[.85,.88,.92].map(v=>v*(.3+.7*(1-L.night))),c.snow*.5);return L}
const DROPS=[];let wxc=null;
function wxDraw(){if(!wxc){wxc=document.createElement("canvas");wxc.id="wx";wxc.className="wxc";$("cv3").after(wxc)}const w=wxc.clientWidth,h=wxc.clientHeight;if(wxc.width!==w||wxc.height!==h){wxc.width=w;wxc.height=h}
  const x=wxc.getContext("2d");x.clearRect(0,0,w,h);if(INSIDE||BT)return;const r=WX.c.rain,s=WX.c.snow,n=Math.round(r*380+WX.c.storm*320+s*260);
  while(DROPS.length<n)DROPS.push({x:Math.random()*w,y:Math.random()*h,v:.7+Math.random()*.6});DROPS.length=Math.min(DROPS.length,n);const wind=WX.c.storm*6+1.5;
  if(OPT.rainfx===false)return;if(r>.05){x.strokeStyle="rgba(190,205,225,"+(.25+r*.3)+")";x.lineWidth=1.2;x.beginPath();for(const d of DROPS){d.y+=22*d.v;d.x+=wind;if(d.y>h){d.y=-20;d.x=Math.random()*w}if(d.x>w)d.x-=w;x.moveTo(d.x,d.y);x.lineTo(d.x-wind*1.6,d.y-18*d.v)}x.stroke()}
  else if(s>.05){x.fillStyle="rgba(255,255,255,.85)";for(const d of DROPS){d.y+=1.6*d.v;d.x+=Math.sin(d.y*.02+d.v*9)*.8;if(d.y>h){d.y=-5;d.x=Math.random()*w}x.fillRect(d.x,d.y,2.4*d.v,2.4*d.v)}}
  if(WX.flash>0){x.fillStyle="rgba(235,240,255,"+WX.flash*.55+")";x.fillRect(0,0,w,h)}}
