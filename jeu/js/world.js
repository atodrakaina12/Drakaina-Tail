/* ===== Monde de Fiora : relief, régions, décor (monde 10x chargé par morceaux) ===== */
let WARP=false,INOLD=0,WF=(x,z)=>[x,z],WI=(x,z)=>[x,z];function NSC(f,x,z){INOLD++;try{const p=WI(x,z);return f(p[0],p[1])}finally{INOLD--}}
const X0=-480,X1=700,Z0=-620,Z1=620,CS=5;
const AREAS=[{id:"main",n:"Fiora",x0:-3600,x1:2240,z0:-1985,z1:1985},{id:"tenro",n:"Île Tenrya",x0:-1500,x1:-1060,z0:-220,z1:220},{id:"edolas",n:"Edoria",x0:1060+EDX,x1:1500+EDX,z0:-220,z1:220}];
AREAS.push({id:"int",n:"Intérieur",x0:19000,x1:21000,z0:-1000,z1:1000});
const INX=19000,areaAt=x=>x>INX?AREAS[3]:x>2600?AREAS[2]:AREAS[0];
const SEGS=[];ROADS.forEach(r=>{for(let i=0;i<r.length-1;i++)SEGS.push([r[i][0],r[i][1],r[i+1][0],r[i+1][1]])});
const SGR=new Map(),SGC=100;SEGS.forEach(s=>{for(let i=Math.floor((Math.min(s[0],s[2])-30)/SGC);i<=Math.floor((Math.max(s[0],s[2])+30)/SGC);i++)for(let j=Math.floor((Math.min(s[1],s[3])-30)/SGC);j<=Math.floor((Math.max(s[1],s[3])+30)/SGC);j++){const k=i+","+j;if(!SGR.has(k))SGR.set(k,[]);SGR.get(k).push(s)}});
function roadD(x,z){const L2=SGR.get(Math.floor(x/SGC)+","+Math.floor(z/SGC));if(!L2)return 999;let m=999;for(const s of L2){const dx=s[2]-s[0],dz=s[3]-s[1],t=clamp(((x-s[0])*dx+(z-s[1])*dz)/(dx*dx+dz*dz),0,1),q=Math.hypot(x-s[0]-dx*t,z-s[1]-dz*t);if(q<m)m=q}return m}
const riverX=z=>215+12*Math.sin(z*.018),coastF=z=>z<0?sst(clamp((-z-640)/120,0,1)):sst(clamp((z-630)/80,0,1)),coastX=z=>-362-278*coastF(z)+10*Math.sin(z*.03),eastX=z=>640+10*Math.sin(z*.025),straitW=z=>150*(1-coastF(z));
const HILLS=[[-352,-22,16,7],[-160,-172,24,6],[150,-300,34,9],[-250,110,44,8],[120,110,32,5],[430,90,60,11],[-120,-40,40,7],[255,-120,50,9],[-40,310,50,8],[340,300,44,6],[-250,-200,50,10],[60,-300,40,8],
  [-600,-1300,200,70],[420,-1350,170,55],[950,-1700,230,90],[-250,-1880,220,60],[1250,-1250,160,40],[1800,-900,200,60],[2000,500,180,45],[1300,1200,220,55],[-450,1650,200,50],[800,1750,180,40],[1700,1500,160,35]];
const LAKES=[[90,170,36],[-150,-1300,60],[800,-1350,70],[1300,150,55],[1800,-700,60],[300,1300,65],[-300,1250,50],[900,900,50]];
const TOWN=Object.fromEntries(TOWNS.map(t=>[t.id,t]));
function Hm(x,z){let h=2.5+1.6*Math.sin(x*.021+1)*Math.cos(z*.018)+.9*Math.sin(x*.047+z*.031)+.45*Math.sin(x*.11-z*.09);
  if(z<-760||z>740||x>800)h+=4+4*Math.sin(x*.006+1)*Math.cos(z*.005)+2.5*Math.sin(x*.017+z*.011);
  for(const k of HILLS){const d=Math.hypot(x-k[0],z-k[1]);if(d<k[2])h+=k[3]*sst(1-d/k[2])}
  const dm=Math.hypot(x+60,z+260);if(dm<130)h+=88*Math.pow(sst(1-dm/130),1.25);
  const de=Math.hypot(x-380,z+230);if(de<95)h+=9*sst(1-Math.max(0,de-30)/65);
  const cx=coastX(z);if(x<cx)h-=Math.min(10,(cx-x)*.5);
  const ex=eastX(z),sw=straitW(z);if(sw>2&&x>ex&&x<ex+sw)h-=Math.min(10,(x-ex)*.5,(ex+sw-x)*.5);if(x>2140)h-=Math.min(12,(x-2140)*.5);
  if(z>575&&z<715)h-=Math.min(10,(z-575)*.5,(715-z)*.5);if(z>1890)h-=Math.min(12,(z-1890)*.5);
  const dzr=Math.abs(z+650);if(dzr<120){const pass=1-sst(clamp(1-Math.abs(x-60)/60,0,1));h+=72*sst(1-dzr/120)*(.75+.25*Math.sin(x*.03))*pass}
  if(z<-1880)h+=(-1880-z)*1.4;
  for(const k of[[-250,-520,60,10],[330,-480,70,14],[560,-400,60,9],[-120,480,60,7],[420,420,70,8],[600,40,50,6]]){const d=Math.hypot(x-k[0],z-k[1]);if(d<k[2])h+=k[3]*sst(1-d/k[2])}
  const di=Math.hypot(x+430,z-292);if(di<52)h=Math.max(h,-8+14*sst(1-di/52));
  if(Math.abs(z-15)<2.2&&x<-340&&x>-385)h=Math.max(h,.7);
  const dr=Math.abs(x-riverX(z));if(dr<14&&z>-760&&z<575)h=Math.min(h,-2.6+Math.pow(dr/14,2)*4.2);
  for(const l of LAKES){const dl=Math.hypot(x-l[0],z-l[1]);if(dl<l[2])h=Math.min(h,-2.8+Math.pow(dl/l[2],2)*4)}
  return h}
function Ht(x,z){const dx=x+1280,dz=z,an=Math.atan2(dz,dx),R=165*(1+.1*Math.sin(an*3+1)+.06*Math.sin(an*7)),d=Math.hypot(dx,dz)/R;
  const cf=clamp((Math.cos(an)+.15)*1.7,0,1)*(.65+.35*Math.sin(an*5));let h=d<1?1.6+(9+cf*7)*(sst(clamp((1-d)*2.2,0,1))*(1-cf)+sst(clamp((1-d)*10,0,1))*cf)+1.4*Math.sin(x*.05)*Math.cos(z*.06):1.6-(d-1)*R*(.45+cf*.9);
  const dt=Math.hypot(x+1280,z+10);if(dt<95)h+=15*sst(1-dt/95);const dg=Math.hypot(x+1200,z+120);if(dg<40)h+=9*sst(1-dg/40);
  if(Math.abs(z-6)<2.2&&x<-1410&&x>-1460)h=Math.max(h,.7);return h}
function He(x,z){x-=EDX;let h=6+2.4*Math.sin(x*.03)*Math.cos(z*.025)+1.2*Math.sin(x*.07+z*.05);
  for(const k of[[1260,150,40,7],[1420,-40,45,9],[1120,-120,40,6],[1400,130,30,5]]){const d=Math.hypot(x-k[0],z-k[1]);if(d<k[2])h+=k[3]*sst(1-d/k[2])}
  const e=Math.min(x-1060,1500-x,z+220,220-z);if(e<36)h-=(36-e)*1.6;return h}
function Ho(x,z){let h=-14+2*Math.sin(x*.01)*Math.cos(z*.012);if(Math.hypot(x+1280,z)<420)h=Math.max(h,Ht(x,z));
  for(const s of ISL){const dx=x-s[1],dz=z-s[2],dd=Math.hypot(dx,dz);if(dd>s[3]*1.6)continue;const an=Math.atan2(dz,dx),R=s[3]*(1+.12*Math.sin(an*3+s[1])+.07*Math.sin(an*7)),d=dd/R;
    const hi=d<1?1.6+7*sst(clamp((1-d)*2,0,1))+1.2*Math.sin(x*.05)*Math.cos(z*.06):1.6-(d-1)*R*.3;h=Math.max(h,hi)}return Math.max(h,-16)}
const Hbase0=(x,z)=>x>INX?0:x<-900?Ho(x,z):x>2600?He(x,z):Math.max(-12,Hm(x,z));
const Hbase=(x,z)=>WARP&&!INOLD?NSC(Hbase0,x,z):Hbase0(x,z);
function H(x,z){if(x>INX)return 0;let h=Hbase(x,z);if(h<.8&&x>-900&&x<2600&&roadD(x,z)<5.5)h=.8;
  for(const t of TOWNS){const d=Math.hypot(x-t.x,z-t.z);if(d<t.r){if(h>-.5)h=t.h}else if(d<t.r+18){const s=sst((d-t.r)/18);h=t.h+(h-t.h)*s}}
  return h}
const isBridge0=(x,z)=>x>-900&&x<2600&&roadD(x,z)<5.5&&Hbase(x,z)<.6;
const isBridge=(x,z)=>WARP&&!INOLD?NSC(isBridge0,x,z):isBridge0(x,z);
CHESTS.forEach(c=>{for(let k=0;k<30&&Hbase(c[0],c[1])<1;k++){let b=null,bd=1e9;for(const t of TOWNS){const d=Math.hypot(t.x-c[0],t.z-c[1]);if(d<bd){bd=d;b=t}}c[0]+=(b.x-c[0])*.12;c[1]+=(b.z-c[1])*.12}});
TOWNS.forEach(t=>{if(!t.h){let s=0;for(let a=0;a<8;a++)s+=Hbase(t.x+Math.cos(a)*t.r*.6,t.z+Math.sin(a)*t.r*.6);t.h=Math.max(1.2,s/8)}});
function buildHeights(){for(const A of AREAS){if(A.id==="int")continue;A.gx0=A.x0;A.gz0=A.z0;A.gw=(A.x1-A.x0)/CS+1;A.gh=(A.z1-A.z0)/CS+1;A.g=new Float32Array(A.gw*A.gh).fill(NaN)}}
function hgi(A,i,j){const k=j*A.gw+i;let v=A.g[k];if(v!==v){const ox=A.gx0!=null?A.gx0:A.x0,oz=A.gz0!=null?A.gz0:A.z0;INOLD++;try{v=H(ox+i*CS,oz+j*CS)}finally{INOLD--}A.g[k]=v}return v}
const WALKS=[[604,238,640,238,2.3,.66],[-388,15,-342,15,2.2,.72]];
function ground(x,z){const h=ground0(x,z);if(h<.62&&WALKS.length)for(const w of WALKS){const dx=w[2]-w[0],dz=w[3]-w[1],L=dx*dx+dz*dz||1,t=clamp(((x-w[0])*dx+(z-w[1])*dz)/L,0,1);if(Math.hypot(x-w[0]-dx*t,z-w[1]-dz*t)<w[4])return Math.max(h,w[5])}return h}
function ground0(x,z){if(x>INX)return 0;const A=areaAt(x);if(!A.g)return H(x,z);let fx=(x-A.x0)/CS,fz=(z-A.z0)/CS;let i=Math.floor(fx),j=Math.floor(fz);if(i<0||j<0||i>=A.gw-1||j>=A.gh-1)return H(x,z);fx-=i;fz-=j;
  const a=hgi(A,i,j),b=hgi(A,i+1,j),c=hgi(A,i,j+1),d=hgi(A,i+1,j+1);return fx+fz<1?a+(b-a)*fx+(c-a)*fz:d+(c-d)*(1-fx)+(b-d)*(1-fz)}
function region(x,z){for(const t of TOWNS)if(Math.abs(x-t.x)<t.r+4&&Math.hypot(x-t.x,z-t.z)<t.r+4)return t.id;if(x>INX)return"interieur";if(x<-900){if(Math.hypot(x+1280,z)<200)return"tenro";for(const s of ISL)if(Math.hypot(x-s[1],z-s[2])<s[3]*1.15)return"iles";return"ocean"}if(x>2600)return"edolas";
  if(z<-720)return"nordlointain";if(x>eastX(z)+60)return"estlointain";if(z>700)return"sudextreme";
  if(Math.hypot(x+430,z-292)<56)return"galuna";if(Math.hypot(x+60,z+260)<128)return"hakobe";
  if(x<coastX(z)-70)return"ocean";if(x>55&&x<180&&z>-150&&z<115)return"foret";if(x>-135&&x<-35&&z>60&&z<150)return"worth";if(x<coastX(z)+28)return"cote";
  if(Math.hypot(x+318,z-228)<75)return"akane";if(Math.hypot(x+170,z+110)<80)return"onibus";if(Math.hypot(x-160,z+230)<80)return"shiro";
  if(Math.hypot(x-380,z+230)<100)return"era";if(Math.hypot(x+180,z-170)<75)return"oak";
  for(const k of NEWZ)if(Math.hypot(x-k[1],z-k[2])<k[3])return k[0];if(z<-400)return"nord";if(x>480)return"est";if(z>380)return"sudlointain";if(Math.hypot(x-320,z-200)<45)return"ruines";if(x>235)return"crocus_plaine";if(z>110)return"sud";return"plaine"}
const NEWZ=[["kunugi",-250,-430,85],["oshibana",60,-470,80],["hosenka",330,-470,80],["acalypha",560,-60,80],["margaret",560,240,85],["freesia",-220,450,85],["mildian",150,470,85]];
const RN=n=>TOWN[n]?TOWN[n].n:ZONES[n]?ZONES[n].n:({ocean:"Grand Océan de l'Ouest",interieur:(typeof INT!=="undefined"&&INT&&INT.name)||"Intérieur"})[n]||n;
const encOK=r=>!!ZONES[r];

/* couleur du sol */
const hs=(x,z)=>{const s=Math.sin(x*12.9898+z*78.233)*43758.5453;return s-Math.floor(s)};
function tcol(x,z,h,slope){
  if(x<-900){for(const t of TOWNS)if(Math.hypot(x-t.x,z-t.z)<t.r)return hex(t.id==="tombe"?"#9a9a8a":"#c8b07a");if(roadD(x,z)<2.6)return hex("#c8a870");if(h<-.35)return hex("#c8b47a");if(h<2.6)return hex("#ecd8a0");if(slope>.7)return hex("#8a8a7a");
    const n=Math.sin(x*.11)*Math.cos(z*.13);return hex(n>.3?"#4fb84a":n<-.3?"#3a9a40":"#44aa46")}
  if(x>2600){for(const t of TOWNS)if(Math.hypot(x-t.x,z-t.z)<t.r){const ck=(Math.floor(x/2)+Math.floor(z/2))&1;return hex(t.id==="edocite"?(ck?"#e0d8f0":"#d0c4e8"):(ck?"#c8b8a8":"#bca898"))}
    if(roadD(x,z)<2.8)return hex("#d8c0e8");if(h<-1)return hex("#6a5a8a");if(slope>.7)return hex("#7a6a9a");const n=Math.sin(x*.09)*Math.cos(z*.1)+Math.sin(x*.023+z*.02);
    return hex(n>.6?"#e8a0d8":n>.1?"#7ad8b8":n<-.6?"#a08ae0":"#6ac8b0")}
  if(isBridge(x,z))return hex(((Math.floor(x/1.5)+Math.floor(z/1.5))&1)?"#8a5a32":"#7a4a2a");
  if(h<-.35)return hex(x<coastX(z)||Math.hypot(x+430,z-292)<56?"#c8b47a":"#7a6a4a");
  for(const t of TOWNS){const d=Math.hypot(x-t.x,z-t.z);if(d<t.r){if(t.id==="ruines"||t.id==="oakruines"||t.id==="manoir")return hex(hs(x,z)>.5?"#7d6e66":"#6e625a");
    if(t.id==="akane"||t.id==="galuna")return hex(hs(x,z)>.5?"#e9d6a0":"#e2cc92");if(t.id==="refuge")return hex("#e8eef4");
    const G=24,lx=((x-t.x)%G+G)%G-G/2,lz=((z-t.z)%G+G)%G-G/2,st=Math.abs(lx)>G/2-3.6||Math.abs(lz)>G/2-3.6,ck=(Math.floor(x/1.4)+Math.floor(z/1.4))&1;
    if(d<16)return hex(ck?"#d8ccb8":"#cbbfa8");if(st)return hex(ck?"#9c948a":"#8e867c");if(t.vil&&hs(x,z)>.35)return hex(hs(x+1,z)>.5?"#6aa84c":"#5f9c46");return hex(t.id==="crocus"||t.id==="era"?(ck?"#ddd4c4":"#cfc4b2"):(ck?"#c9b69c":"#bda88e"))}}
  const rd=roadD(x,z);if(rd<3.2)return hex(rd<2.2?"#cfae78":"#b89d6a");
  if(x<coastX(z)+14||(Math.hypot(x+430,z-292)<56&&h<3))return hex("#e6d29a");
  const n=Math.sin(x*.13)*Math.cos(z*.11)+Math.sin(x*.031+z*.027)*.6,r=region(x,z);
  if(r==="nordlointain"){if(z<-1500||h>26)return hex(slope>.6?"#8a8f96":"#eef3f7");if(slope>.6)return hex("#7a7f78");return hex(n>.3?"#5a8a56":n<-.3?"#8a9a6a":"#4f7f4c")}
  if(r==="estlointain"&&x<eastX(z)+straitW(z)+14&&h<3)return hex("#e6d29a");if(r==="estlointain"){if(h<1.6)return hex("#e2cf98");if(slope>.6)return hex("#9a8a6a");return hex(n>.3?"#b8b870":n<-.3?"#98a850":"#a8b45a")}
  if(r==="sudextreme"){if(h<1.6)return hex("#e2cf98");if(slope>.6)return hex("#6a7a5a");return hex(n>.3?"#3a9a48":n<-.3?"#2f8a40":"#46a850")}
  if(h>30)return hex("#f4f7fa");if(h>20)return hex(slope>.6?"#8a8f96":"#e8eef3");if(h>13)return hex(slope>.5?"#7f8a7a":"#c8d4c8");
  if(slope>.75)return hex("#8a7a62");
  {const ex=eastX(z),sw=straitW(z);if(sw>2&&x>ex-12&&x<ex+sw+12)return hex("#e6d29a")}if(r==="nord"||r==="kunugi")return hex(n>0?"#5f9a5a":"#548f52");if(r==="hosenka")return hex(slope>.4?"#8a7a6a":n>0?"#7a9a5a":"#8aa064");if(r==="freesia")return hex(n>.2?"#78c060":"#66b052");if(r==="mildian"||r==="sudlointain")return hex(n>0?"#6cb854":"#60aa4c");if(r==="margaret"||r==="est"||r==="acalypha")return hex(n>0?"#74b85a":"#68ac50");
  if(r==="foret")return hex(n>0?"#3c8a3c":"#357f37");if(r==="worth")return hex(n>0?"#2f6a3a":"#285e34");
  if(r==="crocus_plaine"||r==="era")return hex(n>0?"#7aa85a":"#88b264");if(r==="oak")return hex(n>0?"#8a9a5a":"#7d8f52");if(r==="sud")return hex(n>0?"#76b456":"#6aa84c");
  if(Math.hypot(x+55,z-62)<16)return hex(hs(x,z)>.5?"#d86aa0":"#e8d060");
  return hex(n>.4?"#72bc5c":n<-.4?"#5aa84a":"#62b052")}

/* morceaux (chunks) */
const CK=80,CHUNKS=new Map();
function CG(x,z){const i=Math.floor(x/CK),j=Math.floor(z/CK),k=i*1000+j;let c=CHUNKS.get(k);if(!c){c={g:new Geo(),x:(i+.5)*CK,z:(j+.5)*CK};CHUNKS.set(k,c)}return c.g}
/* collisions */
const CGR=new Map(),BX=[];const ckk=(i,j)=>i*100000+j;
function addC(x,z,r){if(NOCOL)return;for(let i=Math.floor((x-r)/8);i<=Math.floor((x+r)/8);i++)for(let j=Math.floor((z-r)/8);j<=Math.floor((z+r)/8);j++){const k=ckk(i,j);if(!CGR.has(k))CGR.set(k,[]);CGR.get(k).push({x,z,r})}}
const BXG=new Map(),BXS=16,NOB=[];
function addB(x0,z0,x1,z1){const b=[Math.min(x0,x1),Math.min(z0,z1),Math.max(x0,x1),Math.max(z0,z1)];BX.push(b);for(let i=Math.floor((b[0]-3)/BXS);i<=Math.floor((b[2]+3)/BXS);i++)for(let j=Math.floor((b[1]-3)/BXS);j<=Math.floor((b[3]+3)/BXS);j++){const k=i*100000+j;let L=BXG.get(k);if(!L)BXG.set(k,L=[]);L.push(b)}}
const bxAt=(x,z)=>BXG.get(Math.floor(x/BXS)*100000+Math.floor(z/BXS))||NOB;
function collide(p,r){const i0=Math.floor(p.x/8),j0=Math.floor(p.z/8);
  for(let i=i0-1;i<=i0+1;i++)for(let j=j0-1;j<=j0+1;j++){const Lc=CGR.get(ckk(i,j));if(!Lc)continue;for(const c of Lc){const dx=p.x-c.x,dz=p.z-c.z,d=Math.hypot(dx,dz),m=r+c.r;if(d<m&&d>1e-4){p.x=c.x+dx/d*m;p.z=c.z+dz/d*m}}}
  for(const b of bxAt(p.x,p.z)){if(p.x>b[0]-r&&p.x<b[2]+r&&p.z>b[1]-r&&p.z<b[3]+r){const l=p.x-(b[0]-r),rr=b[2]+r-p.x,u=p.z-(b[1]-r),dd=b[3]+r-p.z,m=Math.min(l,rr,u,dd);if(m===l)p.x=b[0]-r;else if(m===rr)p.x=b[2]+r;else if(m===u)p.z=b[1]-r;else p.z=b[3]+r}}}
const blocked=(x,z,r)=>{for(let i=Math.floor((x-r)/BXS);i<=Math.floor((x+r)/BXS);i++)for(let j=Math.floor((z-r)/BXS);j<=Math.floor((z+r)/BXS);j++){const L=BXG.get(i*100000+j);if(L)for(const b of L)if(x>b[0]-r&&x<b[2]+r&&z>b[1]-r&&z<b[3]+r)return true}
  for(let i=Math.floor((x-r-3)/8);i<=Math.floor((x+r+3)/8);i++)for(let j=Math.floor((z-r-3)/8);j<=Math.floor((z+r+3)/8);j++){const Lc=CGR.get(ckk(i,j));if(Lc)for(const c of Lc)if(Math.hypot(x-c.x,z-c.z)<r+c.r)return true}return false};

/* ===== Constructions ===== */
const SIGNS=[];let NPCS=[];
const gy=(x,z)=>ground(x,z)-.15;
function house(x,z,w,d,h,wall,rc,opt){opt=opt||{};const g=CG(x,z),y=Math.min(gy(x-w/2,z-d/2),gy(x+w/2,z+d/2),gy(x,z))-.3,rot=w<d;
  box(g,T({x,y,z}),w,h+.3,d,wall);box(g,T({x,y,z}),w+.25,.7,d+.25,"#8a7a6a");
  for(const sx of[-1,1])for(const sz of[-1,1])box(g,T({x:x+sx*(w/2-.15),y,z:z+sz*(d/2-.15)}),.35,h+.35,.35,"#6b4a2a");
  roof(g,T({x,y:y+h+.3,z,ry:rot?Math.PI/2:0}),(rot?d:w)+1,(rot?w:d)+1.1,Math.min(w,d)*.48,rc);
  const fz=z+d/2+.03;box(g,T({x,y,z:fz}),1.4,2.5,.2,"#5a3a20");box(g,T({x,y:y+2.5,z:fz+.05}),1.8,.2,.4,"#6b4a2a");
  const nw=Math.max(1,Math.floor(w/3.2));for(let i=0;i<nw;i++){const wx=x-w/2+(i+.5)*w/nw;if(Math.abs(wx-x)<1.2)continue;box(g,T({x:wx,y:y+h*.45,z:fz}),1.1,1.1,.12,"#ffe9a8",);box(g,T({x:wx,y:y+h*.45-.1,z:fz+.06}),1.3,.12,.3,"#6b4a2a")}
  if(h>6)for(let i=0;i<nw;i++){const wx=x-w/2+(i+.5)*w/nw;box(g,T({x:wx,y:y+h*.78,z:fz}),1,1,.12,"#9fd0f0")}
  if(opt.chimney)box(g,T({x:x+w/4,y:y+h,z:z-d/5}),.8,Math.min(w,d)*.48+1.4,.8,"#8a6a5a");
  addB(x-w/2,z-d/2,x+w/2,z+d/2);if(opt.sign)SIGNS.push({t:opt.sign,x,y:y+h+Math.min(w,d)*.48+1.2,z})}
const lampMeshes=[];
function lamp(x,z){const g=CG(x,z),y=gy(x,z);cyl(g,T({x,y,z}),.12,.09,3.4,5,"#2a2a2a");box(g,T({x,y:y+3.3,z,w:-1}),.5,.55,.5,"#ffd890");box(g,T({x,y:y+3.85,z}),.7,.12,.7,"#2a2a2a");addC(x,z,.25)}
/* végétation instanciée : chaque type = un modèle + une liste de positions */
const VEGT={},VDEF={},VI=160;
function inst(type,x,y,z,s,r){if(INSTT){(INSTT[type]||(INSTT[type]=[])).push(x,y,z,s,r);return}let m=VEGT[type];if(!m)m=VEGT[type]=new Map();const k=Math.floor(x/VI)+","+Math.floor(z/VI);let a=m.get(k);if(!a){a=[];m.set(k,a)}a.push(x,y,z,s,r)}
function tree(x,z,s,kind){const y=gy(x,z),r=srand()*6.28;let t;
  if(kind==="palm")t="palm";else if(kind==="pine")t=y>14?"pineSnow":"pine";else if(kind==="dark")t="dark";else if(kind==="birch")t="birch";else if(kind==="edo")t="edo"+(srand()*3|0);else if(kind==="edoMush")t="edoMush"+(srand()*3|0);else t=srand()>.5?"oakA":"oakB";
  inst(t,x,y,z,s,r);addC(x,z,(kind==="palm"?.45:.55)*s)}
function rock(x,z,s,col){const t=col==="#b8d0e0"||col==="#c8d4dc"?"rockSnow":col==="#8a7aa8"?"rockEdo":col==="#7a6e66"?"rockRuin":"rock";inst(t,x,gy(x,z)-.2*s,z,s,srand()*6.28);if(s>.8)addC(x,z,s*.9)}
function bush(x,z,s){inst(srand()>.5?"bushA":srand()>.5?"bushB":"bushC",x,gy(x,z),z,s,srand()*6.28)}
function tuft(g,x,z,col,hgt){const t="g"+col.map(v=>Math.round(v*255)).join("_");if(!VDEF[t])VDEF[t]={tuft:col};inst(t,x,ground(x,z)-.05,z,hgt,srand()*6.28)}
function flower(g,x,z){inst("flower"+(srand()*5|0),x,ground(x,z),z,.8+srand()*.5,srand()*6.28)}
const SMALL=t=>t[0]==="g"||t.startsWith("flower");
function vegMesh(t){if(t[0]==="H"||t[0]==="L"||t[0]==="P")return upload(cityGeo(t));const g=new Geo();
  const oak=(c1,c2)=>{cyl(g,T(),.34,.24,1.6,5,"#6b4a2a",0);sph(g,T({y:2.8,sy:.85,w:.5}),1.7,c1,6,3);sph(g,T({x:.5,y:3.5,z:-.3,w:.6}),1.1,c2,5,3)};
  if(t==="oakA")oak("#3f8a43","#58a84a");else if(t==="oakB")oak("#4a9a40","#6ab84a");
  else if(t==="pine"||t==="pineSnow"){const s=t==="pineSnow";cyl(g,T(),.34,.24,1.6,5,"#6b4a2a",0);cyl(g,T({y:1.1,w:.4}),1.9,0,3,7,s?"#3f6f52":"#2a6a35");cyl(g,T({y:2.5,w:.6}),1.45,0,2.6,7,s?"#e9f0f4":"#327a3c");if(s)cyl(g,T({y:3.6,w:.7}),.8,0,1.6,6,"#ffffff")}
  else if(t==="birch"){cyl(g,T(),.22,.16,3.5,5,"#e8e4dc",0);sph(g,T({y:3.8,sy:1.2,w:.6}),1.3,"#8ac050",6,3)}
  else if(t==="dark"){cyl(g,T(),.34,.24,1.6,5,"#4a3a2a",0);sph(g,T({y:3,sy:.9,w:.5}),1.9,"#24502e",6,3);sph(g,T({x:.8,y:3.6,z:.4,w:.6}),1.2,"#2c5e34",5,3)}
  else if(t==="palm"){for(let i=0;i<6;i++){const k=i/6;cyl(g,T({x:k*1.2,y:k*5.4}),.28,.24,.95,6,"#9a7a4a")}for(let i=0;i<7;i++){const a=i/7*6.28;box(g,T({x:1.2+Math.cos(a)*1.4,y:5.3,z:Math.sin(a)*1.4,ry:-a,rz:-.35,w:.8}),3,.08,.7,"#3f9a3f")}}
  else if(t.startsWith("edoMush")){const c=["#d86ae0","#4ad0c0","#ff6a8a"][+t.slice(7)];cyl(g,T(),.35,.45,2,7,"#f4e8ff");sph(g,T({y:2,sy:.5,w:.2}),1.4,c,8,4)}
  else if(t.startsWith("edo")){const c=["#ff8ad8","#6ad8ff","#b8ff8a"][+t.slice(3)];cyl(g,T(),.4,.3,3,6,"#e8e0f0",0);sph(g,T({y:3.6,sy:.75,w:.5}),2,c,7,4)}
  else if(t.startsWith("bush")){const c={bushA:"#3f8a3f",bushB:"#4f9a45",bushC:"#5aa040"}[t];sph(g,T({y:.4,sy:.7,w:.25}),.9,c,5,3);if(t==="bushC")for(let i=0;i<4;i++)sph(g,T({x:Math.cos(i*1.6)*.5,y:.75,z:Math.sin(i*1.6)*.5}),.12,"#e84a6a",4,2)}
  else if(t.startsWith("rock")){const c={rock:"#8a8f96",rockSnow:"#c8d4dc",rockEdo:"#8a7aa8",rockRuin:"#7a6e66"}[t];sph(g,T({sy:.62,sx:1.2}),1,c,6,4)}
  else if(t.startsWith("flower")){const c=["#ffe060","#ff6a8a","#ffffff","#a07aff","#ff9a3a"][+t.slice(6)];g.tri([-.05,0,0],[.05,0,0],[0,.45,0],hex("#3f8a3f"),1);sph(g,T({y:.45,w:1}),.12,c,4,2)}
  else if(VDEF[t]){const col=VDEF[t].tuft;for(let i=0;i<3;i++){const b=i*2.1,dx=Math.cos(b)*.28,dz=Math.sin(b)*.28;g.tri([-dx,0,-dz],[dx,0,dz],[dx*.2,1,dz*.2],jit(col,.15),1)}}
  return upload(g)}
let VEG=[];
function buildVeg(){VEG=[];for(const t in VEGT){const m=vmesh(t),chunks=[];for(const[k,a]of VEGT[t]){const b=gl.createBuffer();gl.bindBuffer(gl.ARRAY_BUFFER,b);gl.bufferData(gl.ARRAY_BUFFER,new Float32Array(a),gl.STATIC_DRAW);
    const[ci,cj]=k.split(",").map(Number);chunks.push({x:(ci+.5)*VI,z:(cj+.5)*VI,buf:b,n:a.length/5,arr:a})}
    VEG.push({t,m,lod:t[0]==="H"?vmesh("L"+t.slice(1)):null,prop:t[0]==="P",small:SMALL(t),tree:!SMALL(t)&&!t.startsWith("rock")&&!t.startsWith("bush"),chunks})}}
function fence(x0,z0,x1,z1){const L2=Math.hypot(x1-x0,z1-z0),n=Math.max(1,Math.floor(L2/2.5));const a=Math.atan2(z1-z0,x1-x0);
  for(let i=0;i<=n;i++){const x=x0+(x1-x0)*i/n,z=z0+(z1-z0)*i/n;box(CG(x,z),T({x,y:gy(x,z),z}),.18,1.1,.18,"#7a5a3a")}
  for(let i=0;i<n;i++){const x=x0+(x1-x0)*(i+.5)/n,z=z0+(z1-z0)*(i+.5)/n,y=gy(x,z);for(const hh of[.45,.85])box(CG(x,z),T({x,y:y+hh,z,ry:-a}),L2/n,.1,.08,"#8a6a44")}}
function stall(x,z,c){const g=CG(x,z),y=gy(x,z);box(g,T({x,y,z}),3,1,1.4,"#8a5a32");for(const sx of[-1.4,1.4])for(const sz of[-.6,.6])cyl(g,T({x:x+sx,y,z:z+sz}),.07,.07,2.5,4,"#5a3a20");
  box(g,T({x,y:y+2.5,z,rx:.18}),3.4,.1,2,c);for(let i=0;i<5;i++)sph(g,T({x:x-1+i*.5,y:y+1.15,z}),.18,["#e84a3a","#ffd040","#6ac040","#ff8a2a","#9a5ad0"][i],5,3);addB(x-1.6,z-.8,x+1.6,z+.8)}
function crate(x,z,s){box(CG(x,z),T({x,y:gy(x,z),z,ry:srand()}),s,s,s,"#9a7040");addC(x,z,s*.6)}
function barrel(x,z){cyl(CG(x,z),T({x,y:gy(x,z),z}),.45,.45,1.1,8,"#7a5030");addC(x,z,.5)}
function well(x,z){const g=CG(x,z),y=gy(x,z);cyl(g,T({x,y,z}),1.3,1.3,1,10,"#9a9690");cyl(g,T({x,y:y+.9,z}),1.05,1.05,.12,10,"#3a6aa8");for(const s of[-1,1])box(g,T({x:x+s*1.1,y,z}),.2,2.6,.2,"#6b4a2a");roof(g,T({x,y:y+2.6,z}),3,2.2,.9,"#8a3a2a");addC(x,z,1.4)}
function fountain(x,z){const g=CG(x,z),y=gy(x,z);cyl(g,T({x,y,z}),4,4,.8,16,"#b8b0a4");cyl(g,T({x,y:y+.6,z}),3.5,3.5,.12,16,"#4a9ad8");cyl(g,T({x,y,z}),.6,.5,2.4,8,"#c8c0b4");cyl(g,T({x,y:y+2.3,z}),1.5,1.5,.3,10,"#b8b0a4");sph(g,T({x,y:y+3,z,w:-.3}),.5,"#9fe0ff",6,4);addC(x,z,4.2)}
function bench(x,z,ry){const g=CG(x,z),y=gy(x,z);box(g,T({x,y:y+.5,z,ry}),2,.12,.6,"#8a6a44");box(g,T({x,y,z,ry}),1.8,.5,.4,"#5a4a3a")}
function signpost(x,z,t){const g=CG(x,z),y=gy(x,z);cyl(g,T({x,y,z}),.12,.1,2.6,5,"#6b4a2a");box(g,T({x,y:y+1.9,z}),1.8,.5,.12,"#a07a4a");SIGNS.push({t,x,y:y+3,z,small:1});addC(x,z,.3)}
function boat(x,z,ry,s){const g=CG(x,z);box(g,T({x,y:-.9,z,ry}),2*s,1*s,5*s,"#7a4a2a");box(g,T({x,y:.05*s-.1,z,ry}),1.6*s,.12,4.4*s,"#a07040");cyl(g,T({x,y:0,z}),.1,.1,4*s,4,"#5a3a20");box(g,T({x,y:1.2*s,z:z+.2,ry:ry+Math.PI/2}),.06,2.4*s,2*s,"#f4efe2")}
function column(x,z,h,broken){const g=CG(x,z),y=gy(x,z);box(g,T({x,y,z}),1.6,.4,1.6,"#a89a8a");cyl(g,T({x,y:y+.4,z}),.55,.5,h,8,"#c8bca8");if(!broken)box(g,T({x,y:y+.4+h,z}),1.4,.4,1.4,"#a89a8a");addC(x,z,.8)}
function wall(x0,z0,x1,z1,h,col){const L2=Math.hypot(x1-x0,z1-z0),a=Math.atan2(z1-z0,x1-x0),x=(x0+x1)/2,z=(z0+z1)/2;box(CG(x,z),T({x,y:gy(x,z)-.3,z,ry:-a}),L2,h,.8,col||"#8a7e76");const n=Math.ceil(L2/1.6);for(let i=0;i<=n;i++)addC(x0+(x1-x0)*i/n,z0+(z1-z0)*i/n,.6)}
function windmill(x,z){const g=CG(x,z),y=gy(x,z);cyl(g,T({x,y,z}),2.4,1.6,9,8,"#e8e0d0");cyl(g,T({x,y:y+9,z}),2,0,2.6,8,"#8a3a2a");for(let i=0;i<4;i++)box(g,T({x,y:y+7.6,z:z+2.1,rz:i*Math.PI/2+.4}),.5,5.5,.1,"#f4efe2");addC(x,z,2.4)}
function field(x,z,w,d,col){for(let i=-w/2;i<w/2;i+=1.6)for(let j=-d/2;j<d/2;j+=1.2){const px=x+i,pz=z+j;tuft(CG(px,pz),px+rf(-.3,.3),pz,hex(col),.9)}fence(x-w/2-1,z-d/2-1,x+w/2+1,z-d/2-1);fence(x-w/2-1,z+d/2+1,x+w/2+1,z+d/2+1)}

function specials(){
  // Magnélia : guilde, cathédrale, fontaine
  {const x=0,z=-26,g=CG(x,z),y=gy(x,z)-.3;box(g,T({x,y,z}),26,10,14,"#f0e2c8");box(g,T({x,y,z}),26.4,1,14.4,"#9a8a7a");roof(g,T({x,y:y+10,z}),27,15.4,5.4,"#c0392b");
    box(g,T({x,y:y+10,z:z+5}),8,10,6,"#f0e2c8");cyl(g,T({x,y:y+20,z:z+5,ry:Math.PI/4}),6,0,6,4,"#a52a20");cyl(g,T({x,y:y+25,z:z+5}),.15,.15,8,5,"#3a2414");box(g,T({x:x+2,y:y+30.5,z:z+5,w:.6}),3.6,2.2,.12,"#ff7a2a");
    box(g,T({x,y,z:z+7.05}),3.6,4.5,.3,"#5a3a20");for(let i=-2;i<=2;i++)if(i){box(g,T({x:x+i*5,y:y+4,z:z+7.05}),2.2,2.4,.2,"#ffe9a8");box(g,T({x:x+i*5,y:y+7.4,z:z+7.05}),2,1.6,.2,"#9fd0f0")}
    for(const sx of[-13,13])cyl(g,T({x:x+sx,y,z:z+7}),1.1,1.1,13,8,"#e8dcc0"),cyl(g,T({x:x+sx,y:y+13,z:z+7}),1.5,0,3,8,"#a52a20");addB(-13.6,-33,13.6,-18.5);SIGNS.push({t:"Guilde Drakaina Tail",x,y:y+35,z:z+5});
    const cx=30,cz=-24,cy=gy(cx,cz)-.3,g2=CG(cx,cz);box(g2,T({x:cx,y:cy,z:cz}),11,14,18,"#ddd6cc");roof(g2,T({x:cx,y:cy+14,z:cz,ry:Math.PI/2}),19,12,5,"#4a5a78");box(g2,T({x:cx,y:cy,z:cz+10}),5.5,22,4,"#d6cfc4");cyl(g2,T({x:cx,y:cy+22,z:cz+10,ry:Math.PI/4}),3.9,0,13,4,"#4a5a78");
    box(g2,T({x:cx,y:cy+34,z:cz+10}),.3,3,.3,"#ffd86b");box(g2,T({x:cx,y:cy+35.6,z:cz+10}),1.6,.3,.3,"#ffd86b");cyl(g2,T({x:cx,y:cy+8,z:cz+12.05,rx:Math.PI/2}),1.6,1.6,.1,12,"#c86ad8");addB(cx-5.6,cz-9,cx+5.6,cz+12);SIGNS.push({t:"Cathédrale Kardéa",x:cx,y:cy+26,z:cz+10});
    fountain(0,6);for(let a=0;a<12;a++){const r=21,x2=Math.cos(a/12*6.28)*r,z2=6+Math.sin(a/12*6.28)*r;if(roadD(x2,z2)>3&&Math.hypot(x2,z2+26)>16)lamp(x2,z2)}
    for(const[bx,bz,r]of[[-9,0,0],[9,0,0],[-6,13,1.57],[6,13,1.57]])bench(bx,bz,r);}
  // Hargane : phare, quais, bateaux
  {const x=-356,z=-22,g=CG(x,z),y=gy(x,z);cyl(g,T({x,y,z}),2.6,1.8,16,10,"#f4f0e8");for(const hh of[4,9,14])cyl(g,T({x,y:y+hh,z}),2.3,2.1,1.2,10,"#c0392b");cyl(g,T({x,y:y+16,z}),1.7,1.7,2,8,"#2a2a2a");sph(g,T({x,y:y+17,z,w:-1.2}),1.1,"#fff0a0",8,4);cyl(g,T({x,y:y+18.2,z}),2,0,1.6,8,"#c0392b");addC(x,z,2.8);SIGNS.push({t:"Phare de Hargane",x,y:y+21,z});
    for(let x2=-384;x2<=-344;x2+=4){for(const zz of[13,17])cyl(CG(x2,zz),T({x:x2,y:-4,z:zz}),.25,.25,4.6,5,"#5a3a20");box(CG(x2,15),T({x:x2,y:.4,z:15}),4.2,.25,4.6,"#9a6a3a")}
    boat(-370,6,.3,1);boat(-392,10,-.2,1.6);for(let i=0;i<6;i++){crate(-338+rf(-3,3),12+rf(-3,3),1);barrel(-334+rf(-3,3),26+rf(-2,2))}}
  // Akaré : hôtel, palmiers, parasols
  {const x=-318,z=204,g=CG(x,z),y=gy(x,z)-.3;box(g,T({x,y,z}),24,13,12,"#f4f4f0");box(g,T({x,y:y+13,z}),25,1,13,"#2a8ab0");for(let i=0;i<6;i++)for(const hh of[3,7,10.5])box(g,T({x:x-10+i*4,y:y+hh,z:z+6.05}),2,1.8,.2,"#9fd0f0");box(g,T({x,y,z:z+6.05}),3,3.4,.3,"#2a6a8a");addB(x-12,z-6,x+12,z+6);SIGNS.push({t:"Hôtel d'Akaré",x,y:y+16,z});
    for(let i=0;i<14;i++){const a=srand()*6.28,r=20+srand()*20;tree(-318+Math.cos(a)*r,228+Math.sin(a)*r,1+srand()*.3,"palm")}
    for(let i=0;i<7;i++){const ux=-338+i*3.5,uz=246+(i%2)*4,uy=gy(ux,uz);cyl(CG(ux,uz),T({x:ux,y:uy,z:uz}),.06,.06,2.4,4,"#eeeeee");cyl(CG(ux,uz),T({x:ux,y:uy+2.1,z:uz}),1.4,0,.6,8,i%2?"#ff6a4a":"#4ac0e0",0);box(CG(ux,uz),T({x:ux+.8,y:uy,z:uz+1.2}),.8,.25,1.8,"#f4f4f0")}}
  // Onibra : théâtre
  {const x=-170,z=-130,g=CG(x,z),y=gy(x,z)-.3;box(g,T({x,y,z}),20,11,12,"#c8a8a0");roof(g,T({x,y:y+11,z}),21,13,4,"#6a1a2a");for(const sx of[-7,-2.5,2.5,7])cyl(g,T({x:x+sx,y,z:z+6.6}),.6,.6,9,8,"#efe6da");box(g,T({x,y:y+9,z:z+6.6}),19,1.2,1.4,"#efe6da");box(g,T({x,y,z:z+6.05}),4,4.4,.3,"#6a1a2a");addB(x-10,z-6,x+10,z+7.2);SIGNS.push({t:"Théâtre d'Onibra",x,y:y+16,z})}
  // Shirotsuki : tour de l'horloge
  {const x=160,z=-252,g=CG(x,z),y=gy(x,z)-.3;box(g,T({x,y,z}),7,22,7,"#b8a890");cyl(g,T({x,y:y+22,z,ry:Math.PI/4}),5.3,0,7,4,"#3a3a5a");cyl(g,T({x,y:y+16,z:z+3.6,rx:Math.PI/2}),2,2,.1,14,"#f4efe2");box(g,T({x,y:y+16,z:z+3.7}),.15,1.6,.1,"#222222");addB(x-3.5,z-3.5,x+3.5,z+3.5);SIGNS.push({t:"Tour de l'horloge",x,y:y+31,z})}
  // Éras : siège du Conseil
  {const x=380,z=-262,g=CG(x,z),y=gy(x,z)-.3;box(g,T({x,y,z}),34,12,18,"#eceae4");sph(g,T({x,y:y+12,z,sy:.75}),9,"#5a7ab8",14,7);for(let i=-3;i<=3;i++)cyl(g,T({x:x+i*4.6,y,z:z+9.8}),.8,.7,11,8,"#f4f2ec");box(g,T({x,y:y+11,z:z+9.8}),33,1.2,2,"#e4e0d8");addB(x-17,z-9,x+17,z+10.6);SIGNS.push({t:"Conseil de la magie",x,y:y+22,z})}
  // Crocéa : château Mercuria et Domus Flora
  {const x=320,z=-34,g=CG(x,z),y=gy(x,z)-.3;box(g,T({x,y,z}),40,13,18,"#d8d0c4");box(g,T({x,y:y+13,z}),18,9,11,"#cfc6b6");cyl(g,T({x,y:y+22,z,ry:Math.PI/4}),9,0,9,4,"#3a5fa8");
    for(const[tx,tz]of[[-20,-9],[20,-9],[-20,9],[20,9]]){cyl(g,T({x:x+tx,y,z:z+tz}),3.4,3.4,21,10,"#cfc6b6");cyl(g,T({x:x+tx,y:y+21,z:z+tz}),4,0,7,10,"#3a5fa8")}
    box(g,T({x,y,z:z+9.1}),6,8,.4,"#5a3a20");for(let i=-4;i<=4;i++)if(i)box(g,T({x:x+i*4,y:y+8,z:z+9.05}),1.6,2.4,.2,"#ffe9a8");addB(x-23,z-12,x+23,z+12.5);SIGNS.push({t:"Château Mercuria",x,y:y+33,z});
    const ax=290,az=40,ay=gy(ax,az)-.3;for(let i=0;i<28;i++){const a=i/28*6.2832;if(i===7)continue;const px=ax+Math.cos(a)*16,pz=az+Math.sin(a)*16;box(CG(px,pz),T({x:px,y:ay,z:pz,ry:-a}),3.2,10,5,i%2?"#c9b28a":"#b89e72");addC(px,pz,2.6)}SIGNS.push({t:"Domus Flora",x:ax,y:ay+13,z:az});
    for(let i=0;i<16;i++){const a=i/16*6.28;if(roadD(320+Math.cos(a)*30,10+Math.sin(a)*30)>3)lamp(320+Math.cos(a)*30,10+Math.sin(a)*30)}fountain(320,10)}
  // Clovis : moulins et champs
  windmill(48,226);windmill(-8,262);field(40,262,16,10,"#d8b84a");field(-14,226,12,12,"#8ac040");well(20,240);
  // Refuge
  {const x=-40,z=-170,g=CG(x,z),y=gy(x,z)-.3;box(g,T({x,y,z}),9,4,6,"#7a5a3a");roof(g,T({x,y:y+4,z}),10,7.2,3,"#e8eef4");box(g,T({x,y,z:z+3.05}),1.4,2.4,.2,"#3a2a1a");addB(x-4.5,z-3,x+4.5,z+3);SIGNS.push({t:"Refuge",x,y:y+8,z});
    for(let i=0;i<5;i++)crate(-48+i*.9,-163,.9)}
  // grotte de glace et caverne du roi des Vulcains
  for(const[cx,cz,r]of[[-96,-206,7],[-104,-222,9]])for(let i=0;i<9;i++){const a=i/9*6.28+.3;if(i===2||i===3)continue;rock(cx+Math.cos(a)*r,cz+Math.sin(a)*r,2.2+srand(),"#b8d0e0")}
  // Galunéa : huttes et temple
  {for(let i=0;i<6;i++){const a=i/6*6.28+.4,x=-430+Math.cos(a)*11,z=300+Math.sin(a)*11;if(Math.hypot(x+416,z-304)<5)continue;const g=CG(x,z),y=gy(x,z);cyl(g,T({x,y,z}),2.2,2.2,2.4,8,"#9a7a5a");cyl(g,T({x,y:y+2.4,z}),3,0,2.6,8,"#c8b070");addC(x,z,2.4)}
    const tx=-430,tz=250,ty=gy(tx,tz)-.3,g=CG(tx,tz);box(g,T({x:tx,y:ty,z:tz}),16,1.2,12,"#8a7e8a");box(g,T({x:tx,y:ty+1.2,z:tz}),12,1.2,9,"#9a8e9a");for(const sx of[-5,5])for(const sz of[-3.5,3.5])column(tx+sx,tz+sz,6,false);sph(g,T({x:tx,y:ty+8,z:tz,w:-1}),1.2,"#d8b8ff",8,5);SIGNS.push({t:"Temple de la lune",x:tx,y:ty+11,z:tz})}
  // Manoir abandonné
  {const x=210,z=-300,g=CG(x,z),y=gy(x,z)-.3;box(g,T({x,y,z}),22,11,10,"#5a5048");roof(g,T({x,y:y+11,z}),23,11,5,"#2a2a3a");for(const sx of[-11,11]){cyl(g,T({x:x+sx,y,z}),3,3,15,8,"#4a4038");cyl(g,T({x:x+sx,y:y+15,z}),3.4,0,6,8,"#2a2a3a")}for(let i=-4;i<=4;i++)if(i)box(g,T({x:x+i*2.4,y:y+5,z:z+5.05}),1.2,2,.2,"#3a2a4a");addB(x-14,z-5,x+14,z+5);SIGNS.push({t:"Manoir abandonné",x,y:y+19,z});
    wall(196,-288,204,-280,3);wall(224,-288,216,-280,3);for(let i=0;i<6;i++)tree(195+srand()*30,-275+srand()*10,1,"dark")}
  // Ancienne guilde d'Oaklen (en ruines)
  {const x=-218,z=200;wall(x-12,z-8,x+12,z-8,7,"#7a6e66");wall(x-12,z-8,x-12,z+4,5,"#7a6e66");wall(x+12,z-8,x+12,z+2,4,"#7a6e66");for(let i=0;i<8;i++)rock(x+rf(-10,10),z+rf(-6,6),.8+srand(),"#7a6e66");column(x-6,z+8,5,true);column(x+6,z+8,3,true);SIGNS.push({t:"Ancienne guilde d'Oaklen",x,y:gy(x,z)+10,z})}
  // Ruines du sud
  {for(let i=0;i<14;i++){const a=i/14*6.28,x=320+Math.cos(a)*18,z=200+Math.sin(a)*18;if(Math.abs(x-320)<4&&z<200)continue;column(x,z,4+srand()*6,srand()>.6)}
    const ax=344,az=186,g=CG(ax,az),y=gy(ax,az);box(g,T({x:ax,y,z:az}),4,1.2,3,"#8a7e8a");sph(g,T({x:ax,y:y+1.8,z:az,w:-.6}),.5,"#9fe0ff",6,4);addB(ax-2,az-1.5,ax+2,az+1.5);
    const nx=322,nz=222,g2=CG(nx,nz),y2=gy(nx,nz);cyl(g2,T({x:nx,y:y2,z:nz}),6,6,.6,14,"#3a2a3a");cyl(g2,T({x:nx,y:y2+.6,z:nz,w:-.8}),4.5,4.5,.1,14,"#6a2a8a")}
  // ruines romantiques d'Onibra
  for(let i=0;i<6;i++)column(-160+Math.cos(i)*7,-172+Math.sin(i)*7,3+srand()*3,true);
  for(let i=0;i<30;i++)flower(CG(-160,-172),-160+rf(-6,6),-172+rf(-6,6));
  // presqu'île du lac
  sph(CG(118,172),T({x:118,y:gy(118,172)+.6,z:172,w:-.5}),.4,"#7fe0ff",6,4);
  // pont(s)
  for(const bz of[5,-232]){const bx=riverX(bz);for(const s of[-4.6,4.6])for(let k=-14;k<=14;k+=3.5){const x=bx+k,z=bz+s;box(CG(x,z),T({x,y:gy(x,z),z}),.4,1.3,.4,"#6b4424");box(CG(x,z),T({x,y:gy(x,z)+1.1,z}),3.6,.2,.25,"#8a5a32")}}}

function newAreas(lowQ){const K2=lowQ?.5:1;
  // --- île Tenrya : arbre sacré géant, camp, tombe
  {const x=-1280,z=-10,y=ground(x,z)-1.5,G=(px,pz)=>CG(px,pz),B="#6b4a2c",BD="#53351c",tilt=(a,t,L)=>[Math.sin(t)*Math.cos(a)*L,Math.cos(t)*L,Math.sin(t)*Math.sin(a)*L];
    for(let k=0;k<6;k++){const rb=16-k*1.6,rt=16-(k+1)*1.6;cyl(G(x,z),T({x,y:y+k*15,z,ry:k*.35}),rb,rt,15.4,16,k%2?B:"#64432a")}
    for(let i=0;i<14;i++){const a=i/14*6.2832;cyl(G(x,z),T({x:x+Math.cos(a)*14.6,y,z:z+Math.sin(a)*14.6,rz:.08,ry:-a}),2,1,80,5,BD)}
    for(let i=0;i<11;i++){const a=i/11*6.2832+.2;if(Math.sin(a)>.7)continue;const bx=x+Math.cos(a)*9,bz=z+Math.sin(a)*9;cyl(G(bx,bz),T({x:bx,y:y+9,z:bz,rz:-1.95,ry:-a}),4.6,1.3,26,8,BD);
      for(let r=16;r<32;r+=5)addC(x+Math.cos(a)*r,z+Math.sin(a)*r,2.6-(r-16)*.08)}
    const ends=[];for(let i=0;i<10;i++){const a=i/10*6.2832+.4,t=.75+(i%3)*.18,yy=y+66+(i%3)*9,L=46+(i%4)*5,d=tilt(a,t,L);cyl(G(x,z),T({x:x+Math.cos(a)*5,y:yy,z:z+Math.sin(a)*5,rz:-t,ry:-a}),4.4,1.6,L,9,B);ends.push([x+Math.cos(a)*5+d[0],yy+d[1],z+Math.sin(a)*5+d[2]])}
    const GR=["#2f8a3a","#3a9a3a","#4aaa44","#2a7a34","#45a04a"];let q=0;
    for(const e of ends)sph(G(e[0],e[2]),T({x:e[0],y:e[1]+4,z:e[2],sy:.72,w:.12}),24,GR[q++%5],12,7);
    for(let i=0;i<16;i++){const a=i/16*6.2832,r=40+(i%2)*10;sph(G(x+Math.cos(a)*r,z+Math.sin(a)*r),T({x:x+Math.cos(a)*r,y:y+108+(i%3)*6,z:z+Math.sin(a)*r,sy:.7,w:.12}),22,GR[q++%5],12,7)}
    for(let i=0;i<8;i++){const a=i/8*6.2832+.3;sph(G(x,z),T({x:x+Math.cos(a)*20,y:y+126,z:z+Math.sin(a)*20,sy:.75,w:.1}),24,GR[q++%5],12,7)}sph(G(x,z),T({x,y:y+138,z,sy:.7,w:.1}),28,"#3fa044",12,7);
    for(let i=0;i<40;i++){const a=i*2.4,r=20+(i*7)%45,px=x+Math.cos(a)*r,pz=z+Math.sin(a)*r;sph(G(px,pz),T({x:px,y:y+20+(i*13)%70,z:pz,w:-1.5}),.35,i%3?"#d8ffb0":"#ffe88a",5,3)}
    for(let i=0;i<24;i++){const a=i*1.7,r=22+(i*5)%30,px=x+Math.cos(a)*r,pz=z+Math.sin(a)*r;cyl(G(px,pz),T({x:px,y:y+60+(i*7)%30,z:pz}),.12,.12,20+(i%4)*6,4,"#3a7a30")}
    addC(x,z,15.5);SIGNS.push({t:"Arbre sacré de Tenrya",x,y:y+165,z})}
  for(let i=0;i<90;i++){const an=i/90*6.2832,cf=clamp((Math.cos(an)+.15)*1.7,0,1);if(cf<.35)continue;const R=165*(1+.1*Math.sin(an*3+1)+.06*Math.sin(an*7))*(.97+srand()*.06),px=-1280+Math.cos(an)*R,pz=Math.sin(an)*R;rock(px,pz,2.5+srand()*3,"#8a8a7a")}
  for(let i=0;i<5;i++){const a=i/5*6.28,x=-1392+Math.cos(a)*9,z=18+Math.sin(a)*9;if(Math.hypot(x+1384,z-8)<4||Math.hypot(x+1390,z-28)<4)continue;const g=CG(x,z),y=gy(x,z);cyl(g,T({x,y,z}),2.2,0,3,4,["#c04040","#e8d070","#4a8ad8"][i%3]);addC(x,z,2)}
  {const g=CG(-1392,18),y=gy(-1392,18);cyl(g,T({x:-1392,y,z:18}),.9,.9,.3,8,"#5a4a3a");sph(g,T({x:-1392,y:y+.6,z:18,w:-1.6}),.5,"#ff8a2a",6,3)}
  {const x=-1200,z=-122,g=CG(x,z),y=gy(x,z);box(g,T({x,y,z}),2,3,.6,"#b8b4a8");box(g,T({x,y:y+3,z}),2.4,.4,.8,"#a8a498");for(let i=0;i<30;i++)flower(g,x+rf(-4,4),z+rf(1,5));SIGNS.push({t:"Tombe du premier maître",x,y:y+5,z})}
  for(let i=0;i<2200*K2;i++){const x=rf(-1490,-1070),z=rf(-210,210),h=ground(x,z);if(h<1)continue;let bad=false;for(const t of TOWNS)if(Math.hypot(x-t.x,z-t.z)<t.r+5)bad=true;if(bad||roadD(x,z)<4||Math.hypot(x+1280,z+10)<16||Math.hypot(x+1280,z-22)<10)continue;
    if(h<3){if(srand()>.6)tree(x,z,1.1,"palm");continue}const k=srand();if(k<.45)tree(x,z,1.1+srand()*.6,"oak");else if(k<.65)tree(x,z,1.2,"palm");else if(k<.85)bush(x,z,1+srand()*.5);else rock(x,z,.8+srand(),"#8a8a7a")}
  // --- Edoria : îles flottantes, arbres et champignons géants, cité royale
  for(let i=0;i<34;i++){const x=rf(1040,1520)+EDX,z=rf(-240,240),y=40+srand()*55,s=5+srand()*10,g=CG(x,z);cyl(g,T({x,y:y-s*1.6,z}),.1,s,s*1.6,8,"#8a6a9a");cyl(g,T({x,y,z}),s,s*.95,s*.25,10,"#7ad8b8");if(srand()>.3){cyl(g,T({x,y:y+s*.25,z}),.4,.3,3,5,"#6a4a7a");sph(g,T({x,y:y+s*.25+4,z,sy:.9}),2.4,["#ff8ad8","#6ad8ff","#ffd84a"][i%3],7,4)}}
  for(let i=0;i<1600*K2;i++){const x=rf(1070,1490)+EDX,z=rf(-210,210),h=ground(x,z);if(h<2)continue;let bad=false;for(const t of TOWNS)if(Math.hypot(x-t.x,z-t.z)<t.r+5)bad=true;if(bad||roadD(x,z)<4||Math.hypot(x-1182-EDX,z-114)<8)continue;const g=CG(x,z),y=gy(x,z),k=srand();
    if(k<.4)tree(x,z,1+srand()*.8,"edo");else if(k<.65)tree(x,z,1+srand()*1.5,"edoMush");else if(k<.85)bush(x,z,1);else rock(x,z,.8+srand(),"#8a7aa8")}
  {const x=1320+EDX,z=-92,g=CG(x,z),y=gy(x,z)-.3;box(g,T({x,y,z}),34,14,16,"#e8e0f4");for(const[dx,dz,hh]of[[-16,-7,30],[16,-7,30],[-16,7,24],[16,7,24],[0,-2,42]]){cyl(g,T({x:x+dx,y,z:z+dz}),3,2.6,hh,10,"#f0ecf8");cyl(g,T({x:x+dx,y:y+hh,z:z+dz}),3.6,0,9,10,"#4a6ad8")}
    for(let i=-3;i<=3;i++)box(g,T({x:x+i*4.5,y:y+7,z:z+8.05}),1.8,3,.2,"#ffd84a");box(g,T({x,y,z:z+8.1}),6,8,.3,"#3a2a5a");addB(x-19,z-10,x+19,z+10);SIGNS.push({t:"Château royal d'Edoria",x,y:y+56,z})}
  signpost(1188+EDX,108,"Faille d'Anima (retour)");
  for(const[A,col]of[[AREAS[1],"#4aa848"],[AREAS[2],"#6ad0b0"]])for(let i=0;i<(lowQ?2500:7000);i++){const x=rf(A.x0+8,A.x1-8),z=rf(A.z0+8,A.z1-8),hh=ground(x,z);if(hh<2.4||roadD(x,z)<3)continue;let inT=false;for(const t of TOWNS)if(Math.hypot(x-t.x,z-t.z)<t.r+1)inT=true;if(inT)continue;
    if(srand()>.92)flower(CG(x,z),x,z);else tuft(CG(x,z),x,z,A.id==="edolas"&&srand()>.6?hex("#e8a0d8"):hex(col),.5+srand()*.5)}
  for(let x=-1460;x<=-1424;x+=4){for(const zz of[4,8])cyl(CG(x,zz),T({x,y:-4,z:zz}),.25,.25,4.6,5,"#5a3a20");box(CG(x,6),T({x,y:.4,z:6}),4.2,.25,4.6,"#9a6a3a")}boat(-1452,14,0,1.4);}
function station(x,z,name,rx0,rx1){const g=CG(x,z),y=gy(x,z)-.3;box(g,T({x,y,z}),20,6,8,"#c8a888");roof(g,T({x,y:y+6,z}),21,9.4,3,"#5a3a2a");box(g,T({x,y,z:z+8}),28,.9,5,"#9a9690");for(let i=-3;i<=3;i++)cyl(g,T({x:x+i*4,y:y+.9,z:z+9.6}),.15,.15,3.6,5,"#3a3a3a");box(g,T({x,y:y+4.5,z:z+8}),28,.2,5.4,"#5a3a2a");addB(x-10,z-4,x+10,z+4);addB(x-14,z+5.5,x+14,z+10.5);SIGNS.push({t:name,x,y:y+11,z});
  for(let k=rx0;k<rx1;k+=2){const rz=z+13.5,ry=gy(k,rz);for(const o of[-.75,.75])box(CG(k,rz),T({x:k,y:ry+.15,z:rz+o}),2.05,.14,.12,"#6a6a72");box(CG(k,rz),T({x:k,y:ry,z:rz}),.4,.16,2.2,"#5a3a20")}}
function newTowns(){station(-250,-466,"Gare de Kunagi",-330,-170);station(60,-506,"Gare d'Oshibara",-20,140);
  {const x=330,z=-470;for(const[dx,dz,r]of[[-14,-14,4],[14,-14,3.5],[-16,12,3],[16,14,4]]){const px=x+dx,pz=z+dz,g=CG(px,pz),y=gy(px,pz);cyl(g,T({x:px,y:y-.2,z:pz}),r+.8,r+.8,.6,12,"#8a8a8a");cyl(g,T({x:px,y:y+.25,z:pz,w:-.6}),r,r,.12,12,"#7ae8e0");for(let i=0;i<4;i++)sph(g,T({x:px+rf(-1,1),y:y+1.2+i*.9,z:pz+rf(-1,1),w:.6}),.6+i*.25,"#f4f8fa",6,3);addC(px,pz,r+.6)}SIGNS.push({t:"Sources chaudes de Hosenkaï",x,y:gy(x,z)+9,z})}
  {const x=560,z=-60;for(const[dx,dz,c]of[[-10,10,"#e8d070"],[10,10,"#e86a5a"],[-10,-12,"#6ac0e8"],[10,-12,"#8ae070"],[0,14,"#d88ae8"]])stall(x+dx,z+dz,c);SIGNS.push({t:"Marché d'Acalyne",x,y:gy(x,z)+7,z})}
  {for(let x2=604;x2<=640;x2+=4){for(const zz of[236,240])cyl(CG(x2,zz),T({x:x2,y:-4,z:zz}),.25,.25,4.6,5,"#5a3a20");box(CG(x2,238),T({x:x2,y:.4,z:238}),4.2,.25,4.6,"#9a6a3a")}boat(646,248,0,1.3);boat(650,226,.4,1);
    const bx=628,bz=300,g=CG(bx,bz),y=gy(bx,bz);cyl(g,T({x:bx,y,z:bz}),1.2,.8,7,8,"#f4f0e8");sph(g,T({x:bx,y:y+7.5,z:bz,w:-1.2}),.7,"#ffe08a",6,3);addC(bx,bz,1.4);SIGNS.push({t:"Port de Margarel",x:560,y:gy(560,240)+8,z:240})}
  {windmill(-250,470);for(let i=0;i<500;i++){const a=srand()*6.28,r=34+srand()*40,x=-220+Math.cos(a)*r,z=450+Math.sin(a)*r;if(roadD(x,z)>4&&ground(x,z)>1)flower(null,x,z)}SIGNS.push({t:"Prairies fleuries de Freesiane",x:-220,y:gy(-220,450)+8,z:450})}
  {for(let i=-4;i<=4;i++)for(let j=0;j<4;j++){const x=110+i*5,z=505+j*6;if(roadD(x,z)<4)continue;inst("oakB",x,gy(x,z),z,.6,srand()*6);inst("bushC",x+1,gy(x,z)+1.2,z,.6,0);addC(x,z,.4)}SIGNS.push({t:"Vergers de Mildane",x:150,y:gy(150,470)+8,z:470})}}
/* génération des villes (maisons en anneau) */
function placeNPCs(){NPCS=NPCDEF.map(d=>{const t=d[1]?TOWN[d[1]]:{x:0,z:0},o=Object.assign({id:d[0],town:d[1],x:t.x+d[2],z:t.z+d[3],n:d[4],look:d[5],ry:0},d[6]||{});return o})}

/* nature */
function nature(lowQ){seed=5;const busy=(x,z,m)=>{for(const t of TOWNS)if(Math.hypot(x-t.x,z-t.z)<t.r+(m||5))return true;if(roadD(x,z)<4.5)return true;if(ground(x,z)<.3)return true;if(isBridge(x,z))return true;
    for(const k in BOSS)if(Math.hypot(x-BOSS[k].x,z-BOSS[k].z)<12)return true;for(const n of NPCS)if(Math.hypot(x-n.x,z-n.z)<6)return true;for(const s of SHARDS)if(Math.hypot(x-s[0],z-s[1])<3)return true;for(const c of CHESTS)if(Math.hypot(x-c[0],z-c[1])<3)return true;return false};
  const K2=lowQ?.5:1;
  for(let i=0;i<3200*K2;i++){const x=rf(55,180),z=rf(-150,115);if(busy(x,z)||Math.abs(z-4)<9||Math.hypot(x-120,z+75)<14)continue;const r=srand();tree(x,z,.9+srand()*.7,r<.35?"pine":r<.5?"birch":"oak");if(srand()>.7)bush(x+2,z+1,1)}
  for(let i=0;i<2000*K2;i++){const x=rf(-135,-35),z=rf(60,150);if(busy(x,z)||Math.hypot(x+98,z-122)<12)continue;tree(x,z,1+srand()*.6,"dark");if(srand()>.6)sph(CG(x,z),T({x:x+1,y:gy(x+1,z),z,sy:.5}),.3,"#e0d0ff",5,3)}
  for(let i=0;i<2600*K2;i++){const a=srand()*6.28,r=20+srand()*110,x=-60+Math.cos(a)*r,z=-260+Math.sin(a)*r;if(z<Z0+4||busy(x,z,4)||roadD(x,z)<6)continue;const h=ground(x,z);if(h>40)continue;
    if(Math.hypot(x+96,z+206)<12||Math.hypot(x+104,z+222)<14||Math.hypot(x+60,z+226)<14)continue;if(srand()>.45)tree(x,z,1+srand()*.5,"pine");else if(srand()>.5)rock(x,z,.8+srand()*1.6,h>18?"#c8d4dc":"#8a8f96")}
  for(let i=0;i<8000*K2;i++){const x=rf(X0+10,X1-10),z=rf(Z0+10,Z1-10),r=region(x,z);if(r==="tenro"||r==="edolas")continue;if(busy(x,z)||["foret","worth","hakobe"].includes(r))continue;const n=Math.sin(x*.05)*Math.cos(z*.045);if(n<-.1&&srand()>.25)continue;
    if(r==="cote"||r==="akane"||x>620){if(srand()>.6)tree(x,z,1,"palm");continue}if(r==="nord"&&srand()>.3){tree(x,z,1+srand()*.5,"pine");continue}if(r==="galuna"){tree(x,z,1,srand()>.5?"palm":"dark");continue}
    const k=srand();if(k<.55)tree(x,z,.9+srand()*.7,srand()>.7?"pine":srand()>.5?"birch":"oak");else if(k<.8)bush(x,z,.8+srand()*.6);else rock(x,z,.5+srand()*1.4)}
  for(const[x,z]of[[-55,62]])for(let i=0;i<120;i++)flower(CG(x,z),x+rf(-14,14),z+rf(-14,14));
  for(let i=0;i<(lowQ?20000:60000);i++){const x=rf(X0+5,X1-5),z=rf(Z0+5,Z1-5),h=ground(x,z);if(h<.4||h>16||roadD(x,z)<3)continue;let inT=false;for(const t of TOWNS)if(Math.hypot(x-t.x,z-t.z)<t.r+1)inT=true;if(inT)continue;
    const r=region(x,z);const col=r==="foret"||r==="worth"?"#3a8a3a":r==="crocus_plaine"||r==="oak"||r==="hosenka"?"#8ab05a":r==="cote"||r==="akane"?"#a8a45a":r==="nord"||r==="kunugi"?"#5a9050":"#5aa848";
    if(srand()>.93)flower(CG(x,z),x,z);else tuft(CG(x,z),x,z,hex(col),.5+srand()*.5)}
  for(let i=0;i<260;i++){const a=srand()*6.28,x=90+Math.cos(a)*(33+srand()*5),z=170+Math.sin(a)*(33+srand()*5);tuft(CG(x,z),x,z,hex("#6a8a3a"),1.4)}
  for(const s of SIGNPOSTS)signpost(s[0],s[1],s[2]);
  for(const t of TOWNS){if(!t.coach)continue;for(const s of SEGS){for(let k=0;k<=1;k+=.12){const x=s[0]+(s[2]-s[0])*k,z=s[1]+(s[3]-s[1])*k,d=Math.hypot(x-t.x,z-t.z);if(d>t.r+6&&d<t.r+40&&!blocked(x+4,z+4,1)&&ground(x+4,z+4)>.4&&srand()>.55){const dx=s[3]-s[1],dz=-(s[2]-s[0]),l=Math.hypot(dx,dz),ox=dx/l*4,oz=dz/l*4;fence(x+ox,z+oz,x+ox+(s[2]-s[0])*.04,z+oz+(s[3]-s[1])*.04)}}}}}

/* sol, eau */
let WATER=null;
function terrain(){seed=11;for(const A of [AREAS[2]]){const GW=A.gw,GH=A.gh,X0=A.x0,Z0=A.z0,HG=(ii,jj)=>hgi(A,ii,jj);for(let j=0;j<GH-1;j++)for(let i=0;i<GW-1;i++){const x=X0+i*CS,z=Z0+j*CS;const P=(ii,jj)=>[X0+ii*CS,HG(ii,jj),Z0+jj*CS];
    const N=(ii,jj)=>{const a=HG(Math.max(0,ii-1),jj),b=HG(Math.min(GW-1,ii+1),jj),c=HG(ii,Math.max(0,jj-1)),d=HG(ii,Math.min(GH-1,jj+1));const nx=a-b,nz=c-d,ny=2*CS,l=Math.hypot(nx,ny,nz);return[nx/l,ny/l,nz/l]};
    const ps=[P(i,j),P(i+1,j),P(i+1,j+1),P(i,j+1)],ns=[N(i,j),N(i+1,j),N(i+1,j+1),N(i,j+1)];const cs=ps.map((p,k)=>tcol(p[0],p[2],p[1],1-ns[k][1]*ns[k][1]>.25?1:(1-ns[k][1])*4));
    const g=CG(x+2,z+2);for(const k of[0,3,2,0,2,1])g.vtx(ps[k],ns[k],cs[k],0)}}
  const g=new Geo(),WS=8,c1=hex("#5ac8d0"),c2=hex("#1f5a9a"),fo=hex("#e8f4f0");
  const A=AREAS[0],E=2500;for(const r of[[A.x0-E,A.z0-E,A.x1+E,A.z0],[A.x0-E,A.z1,A.x1+E,A.z1+E],[A.x0-E,A.z0,A.x0,A.z1],[A.x1,A.z0,A.x1+E,A.z1]]){const ps=[[r[0],r[1]],[r[2],r[1]],[r[2],r[3]],[r[0],r[3]]];for(const k of[0,3,2,0,2,1])g.vtx([ps[k][0],-.55,ps[k][1]],[0,1,0],c2,0)}
  WATER=upload(g)}
let STATIC=[];
function buildWorld3D(lowQ){buildHeights();placeNPCs();NPCS.forEach(n=>addC(n.x,n.z,n.portal?2:.6));specials();newTowns();newAreas(lowQ);cityGen();nature(lowQ);terrain();buildVeg();
  for(const k in BOSS)if(!BOSS[k].hidden)addC(BOSS[k].x,BOSS[k].z,2.4);
  STATIC=[];for(const c of CHUNKS.values()){const m=upload(c.g);if(m)STATIC.push({m,x:c.x,z:c.z})}CHUNKS.clear()}

/* ===== Géométrie des personnages (pièces animées) ===== */
function charParts(o){const sk=o.skin||"#f2c9a8",s={};const b=new Geo();
  cyl(b,T({y:.42}),.5,.24,.95,9,o.robe);cyl(b,T({y:.38}),.54,.46,.22,9,o.robe2);cyl(b,T({y:1.15}),.27,.3,.32,8,o.robe2);sph(b,T({y:1.62}),.27,sk,9,6);
  if(o.hood){cyl(b,T({y:1.42}),.38,0,.8,9,o.robe);sph(b,T({y:1.58,z:-.17,sx:.86,sy:.78,sz:.5}),.22,"#1a0610",6,4);box(b,T({x:-.08,y:1.6,z:-.29}),.06,.06,.05,"#ffffff");box(b,T({x:.08,y:1.6,z:-.29}),.06,.06,.05,"#ffffff");cyl(b,T({y:.5,z:.18,rx:-.12}),.5,.36,1.05,8,o.robe2)}
  else{sph(b,T({y:1.74,sy:.62}),.29,o.hair,9,5);sph(b,T({y:1.62,z:.08,sy:.9}),.27,o.hair,7,4);box(b,T({x:-.09,y:1.64,z:-.255}),.06,.07,.04,"#2a1a1a");box(b,T({x:.09,y:1.64,z:-.255}),.06,.07,.04,"#2a1a1a")}
  if(o.hat)cyl(b,T({y:1.86}),.52,.0,.55,9,o.hat),cyl(b,T({y:1.82}),.58,.58,.06,10,o.hat);
  if(o.staff){cyl(b,T({x:.56,y:0,z:-.2}),.045,.045,2,5,"#6b4a2a");sph(b,T({x:.56,y:2.05,z:-.2,w:-.4}),.15,o.staff,6,4)}
  if(o.helm){sph(b,T({y:1.66,sy:.9}),.32,o.helm,8,5);box(b,T({y:1.58,z:-.28}),.34,.08,.06,"#1a1a1a")}
  if(o.orb)sph(b,T({x:.46,y:.88,z:-.42,w:-.7}),.16,o.orb,6,4);
  s.body=upload(b);
  const arm=new Geo();cyl(arm,T({y:-.6}),.09,.11,.6,6,o.robe2);sph(arm,T({y:-.66}),.1,sk,6,4);s.arm=upload(arm);
  const leg=new Geo();cyl(leg,T({y:-.42}),.1,.11,.42,6,o.pants||"#3a2a2a");box(leg,T({y:-.5,z:-.05}),.2,.14,.32,"#2a1a10");s.leg=upload(leg);return s}
function drawChar(s,x,y,z,ry,sc,walk,tint,em,shadowPass){const M=mdl(x,y,z,ry,sc),sw=Math.sin(walk)*.55*(walk?1:0),ap=s.ap||[.38,1.22],lp=s.lp||[.15,.5];const d=shadowPass?drawDepth:(m,MM)=>drawMesh(m,MM,tint,em);
  d(s.body,M);d(s.arm,mul(M,mul(trans(-ap[0],ap[1],0),rotX(sw))));d(s.armR||s.arm,mul(M,mul(trans(ap[0],ap[1],0),rotX(-sw))));d(s.leg,mul(M,mul(trans(-lp[0],lp[1],0),rotX(-sw))));d(s.leg,mul(M,mul(trans(lp[0],lp[1],0),rotX(sw))));s._M=M;s._sw=sw}
/* le héros : manteau noir à bordures dorées, ceinture rouge, cheveux noirs en pics */
function heroModel(){const HAIR="#141018",COAT="#17131b",GOLD="#c9a24a",RED="#9a1a2a",SKIN="#f0c8a8",s={ap:[.42,1.42],lp:[.16,.95]};const b=new Geo();
  cyl(b,T({y:.33}),.54,.34,.7,10,COAT);cyl(b,T({y:.31}),.56,.55,.07,10,GOLD);for(const sx of[-1,1]){box(b,T({x:sx*.1,y:.35,z:-.44,rx:-.22}),.06,.68,.03,GOLD);box(b,T({x:sx*.36,y:.36,z:-.28,ry:sx*.6,rx:-.2}),.05,.6,.03,GOLD)}
  box(b,T({y:.94}),.74,.18,.56,RED);box(b,T({x:.34,y:.38,z:-.08,rz:.12}),.14,.58,.34,RED);cyl(b,T({y:1.02}),.37,.37,.09,10,"#3a2418");cyl(b,T({y:1.06,z:-.37,rx:Math.PI/2}),.09,.09,.04,8,GOLD);
  cyl(b,T({y:1.1}),.34,.39,.42,10,COAT);box(b,T({y:1.2,z:-.37}),.05,.3,.03,GOLD);for(const sx of[-1,1]){box(b,T({x:sx*.16,y:1.15,z:-.35,rz:sx*.35}),.04,.36,.03,GOLD);sph(b,T({x:sx*.36,y:1.45}),.14,COAT,7,4)}
  for(let i=0;i<7;i++){const a=Math.PI*(.12+i*.127),x=Math.cos(a)*.27,z=Math.sin(a)*.24+.02;box(b,T({x:x*1.15,y:1.5,z:z*1.1,ry:-a+Math.PI/2,rx:.25}),.15,.22,.05,COAT);box(b,T({x:x*1.18,y:1.71,z:z*1.14,ry:-a+Math.PI/2}),.16,.035,.06,GOLD)}box(b,T({y:1.5,z:.12}),.4,.3,.03,RED);
  box(b,T({y:.22,z:.33}),.86,1.32,.05,COAT);box(b,T({y:.26,z:.3}),.8,1.26,.03,RED);for(let i=0;i<5;i++)box(b,T({x:-.34+i*.17,y:.1-(i%2)*.1,z:.33,rz:(i%2?.2:-.2)}),.12,.24,.04,i%2?RED:COAT);
  cyl(b,T({y:1.52}),.1,.1,.14,6,SKIN);sph(b,T({y:1.76}),.24,SKIN,9,6);box(b,T({x:-.08,y:1.76,z:-.215}),.075,.035,.03,"#1a1018");box(b,T({x:.08,y:1.76,z:-.215}),.075,.035,.03,"#1a1018");box(b,T({x:-.08,y:1.81,z:-.215,rz:.25}),.09,.022,.03,"#1a1018");box(b,T({x:.08,y:1.81,z:-.215,rz:-.25}),.09,.022,.03,"#1a1018");
  box(b,T({y:1.44,z:-.3}),.08,.08,.03,GOLD);sph(b,T({y:1.86,z:.03,sy:.78}),.27,HAIR,9,5);
  for(let i=0;i<11;i++){const a=i/11*6.2832+.3,back=Math.max(0,Math.sin(a));const x=Math.cos(a)*.17,z=Math.sin(a)*.17+.04;cyl(b,T({x,y:1.88,z,rz:-Math.cos(a)*(.9+back*.4),rx:Math.sin(a)*(.8+back*.6)}),.09,0,.42+back*.18,5,HAIR)}
  for(const[x,r]of[[-.12,.25],[0,0],[.12,-.25],[-.06,.1],[.07,-.1]])cyl(b,T({x,y:1.98,z:-.16,rx:-2.5,rz:r}),.065,0,.24,5,HAIR);cyl(b,T({y:2,z:.02,rx:.3}),.1,0,.5,5,HAIR);
  s.body=upload(b);
  const arm=red=>{const g=new Geo();cyl(g,T({y:-.3}),.075,.085,.3,7,SKIN);cyl(g,T({y:-.59}),.09,.1,.3,7,COAT);cyl(g,T({y:-.34}),.105,.105,.05,7,GOLD);sph(g,T({y:-.65}),.085,SKIN,6,4);
    if(red){box(g,T({x:.08,y:-.2,z:0}),.02,.13,.1,"#b01a2a");box(g,T({x:.08,y:-.11,z:.02,rx:.6}),.02,.07,.05,"#b01a2a")}return upload(g)};s.arm=arm(false);s.armR=arm(true);
  const leg=new Geo();cyl(leg,T({y:-.62}),.17,.14,.62,8,"#1c1820");cyl(leg,T({y:-.95}),.14,.15,.36,8,"#2a1c16");box(leg,T({y:-.95,z:-.1}),.22,.13,.36,"#2a1c16");cyl(leg,T({y:-.74}),.155,.155,.04,8,GOLD);cyl(leg,T({y:-.86}),.152,.152,.03,8,GOLD);s.leg=upload(leg);return s}
function handPos(s,right){const M=s._M,sw=s._sw||0,ap=s.ap,H=mul(M,mul(trans(right?ap[0]:-ap[0],ap[1],0),rotX(right?-sw:sw)));return[H[4]*-.68+H[12],H[5]*-.68+H[13],H[6]*-.68+H[14]]}
function monGeo(k){const g=new Geo(),m=K[k],[a,b]=m.c,s=m.s;
  if(s==="beast"){box(g,T({y:.42}),.6,.55,1.4,a);box(g,T({y:.68,z:-.85}),.48,.45,.5,a);box(g,T({y:.62,z:-1.18}),.26,.2,.3,b);cyl(g,T({x:-.14,y:1.1,z:-.8}),.1,0,.28,4,b);cyl(g,T({x:.14,y:1.1,z:-.8}),.1,0,.28,4,b);
    for(const[x,z]of[[-.2,-.5],[.2,-.5],[-.2,.5],[.2,.5]])box(g,T({x,z}),.14,.45,.14,b);cyl(g,T({y:.8,z:.7,rx:1.1}),.1,.03,.7,4,b);box(g,T({x:-.13,y:.8,z:-1.1,w:-.5}),.07,.07,.05,"#ffdd33");box(g,T({x:.13,y:.8,z:-1.1,w:-.5}),.07,.07,.05,"#ffdd33")}
  if(s==="mush"){cyl(g,T(),.35,.3,.75,8,b);sph(g,T({y:.85,sy:.6}),.8,a,9,5);for(const[x,z]of[[.3,-.4],[-.4,-.1],[.1,.45],[-.2,-.55]])sph(g,T({x,y:1.22,z}),.13,"#ffffff",5,3);box(g,T({x:-.13,y:.45,z:-.33}),.08,.1,.05,"#222222");box(g,T({x:.13,y:.45,z:-.33}),.08,.1,.05,"#222222")}
  if(s==="crab"){sph(g,T({y:.45,sy:.5}),.75,a,9,5);for(const sx of[-1,1]){sph(g,T({x:sx*.95,y:.5,z:-.55}),.3,a,6,4);cyl(g,T({x:sx*.2,y:.6,z:-.35}),.05,.05,.35,4,b);sph(g,T({x:sx*.2,y:1,z:-.35}),.1,"#ffffff",5,3);for(const z of[-.2,.2,.5])box(g,T({x:sx*.75,y:.1,z,rz:sx*.6}),.5,.08,.08,b)}}
  if(s==="ape"){sph(g,T({y:1,sy:1.1}),.8,a,9,5);sph(g,T({y:2.05}),.48,a,8,5);sph(g,T({y:2,z:-.3,sz:.5}),.32,"#f2c9b0",7,4);for(const sx of[-1,1])cyl(g,T({x:sx*.85,y:1.6,rz:sx*2.8}),.2,.16,1.1,6,b);box(g,T({x:-.12,y:2.1,z:-.45}),.08,.08,.05,"#222222");box(g,T({x:.12,y:2.1,z:-.45}),.08,.08,.05,"#222222")}
  if(s==="ghost"){sph(g,T({y:1.5}),.7,a,9,5);cyl(g,T({y:.4}),.12,.62,1.1,9,b,0);sph(g,T({x:-.22,y:1.6,z:-.58,sz:.4}),.14,"#1a1030",5,3);sph(g,T({x:.22,y:1.6,z:-.58,sz:.4}),.14,"#1a1030",5,3)}
  if(s==="golem"){box(g,T({y:.9}),1.6,1.4,1,a);box(g,T({y:2.3}),.9,.8,.8,a);box(g,T({y:3.1}),.95,.15,.85,b);box(g,T({y:2.3}),1.65,.18,1.05,b);for(const sx of[-1,1]){box(g,T({x:sx*1.1,y:.6}),.5,1.5,.5,a);box(g,T({x:sx*.45}),.5,.9,.5,"#5f645c")}
    box(g,T({x:-.2,y:2.65,z:-.41,w:-1}),.15,.12,.05,"#9cff7a");box(g,T({x:.2,y:2.65,z:-.41,w:-1}),.15,.12,.05,"#9cff7a")}
  if(s==="wyvern"){sph(g,T({y:2.2,sx:.8,sz:1.4}),1,a,9,5);sph(g,T({y:3.1,z:-1.4}),.45,a,7,4);cyl(g,T({y:2.4,z:-.8,rx:-.7}),.3,.25,1,6,a);for(const sx of[-1,1]){box(g,T({x:sx*1.9,y:2.6,rz:sx*.3}),3,.08,1.6,b);cyl(g,T({x:sx*.2,y:3.4,z:-1.5,rx:.5}),.08,0,.5,4,b);sph(g,T({x:sx*.17,y:3.2,z:-1.8,w:-.8}),.07,"#ffdd33",4,3)}cyl(g,T({y:2.1,z:1.2,rx:1.4}),.3,0,2,6,a)}
  if(s==="demon"){sph(g,T({y:1.6,sy:1.25}),1.2,a,10,6);sph(g,T({x:.4,y:1.6,sy:1.2,sz:1.05}),1,b,8,5);for(const sx of[-1,1]){cyl(g,T({x:sx*.55,y:2.8,rz:-sx*.45}),.22,0,.9,6,b);sph(g,T({x:sx*.35,y:2.1,z:-1.05,w:-.6}),.16,"#ffffff",6,4);cyl(g,T({x:sx*1.2,y:1.8,rz:sx*2.5}),.3,.18,1.3,6,b)}}
  if(s==="bandit"||s==="knight"){const o=s==="bandit"?{robe:a,robe2:b,hood:1,staff:"#ffcc33"}:{robe:a,robe2:b,hair:"#333",helm:a};const p=charParts(o);return{parts:p}}
  return{m:upload(g)}}
function chestGeo(open){const g=new Geo();box(g,T(),1.2,.6,.8,"#8a5a2a");box(g,T({y:-.01}),1.26,.12,.86,"#d8a83a");if(open){box(g,T({y:.6,z:.4,rx:-1.2}),1.2,.25,.8,"#8a5a2a");sph(g,T({y:.55,w:-.6}),.3,"#ffd84a",6,3)}else{box(g,T({y:.6}),1.2,.3,.8,"#9a6a3a");box(g,T({y:.5,z:-.41}),.2,.25,.05,"#ffd84a")}return upload(g)}
function portalGeo(){const g=new Geo();for(let i=0;i<18;i++){const a=i/18*6.2832;sph(g,T({x:Math.cos(a)*2.6,y:3+Math.sin(a)*2.6,w:-1.2}),.35,i%2?"#c07bff":"#6ad8ff",5,3)}cyl(g,T({y:3,rx:Math.PI/2,z:-.05}),2.3,2.3,.1,18,"#5a2a9a");return upload(g)}
function shardGeo(){const g=new Geo();cyl(g,T(),.35,0,.7,6,"#7fe8ff");cyl(g,T({rx:Math.PI}),.35,0,.7,6,"#4ab8e8");return upload(g)}

/* ===== Mini-carte ===== */
const MMS=4;
function buildMapImage(){for(const A of AREAS){if(A.id==="int"||A.id==="tenro")continue;const MS=A.mms=A.id==="main"?(WARP?24:10):4,MMW=Math.round((A.x1-A.x0)/MS),MMH=Math.round((A.z1-A.z0)/MS);const c=document.createElement("canvas");c.width=MMW;c.height=MMH;const x2=c.getContext("2d"),img=x2.createImageData(MMW,MMH);
  for(let j=0;j<MMH;j++)for(let i=0;i<MMW;i++){const x=A.x0+i*MS,z=A.z0+j*MS,h=A.id==="main"?H(x,z):ground(x,z);let col;
    if(A.id!=="main"){if(h<-.4)col=A.id==="edolas"?[40,20,70]:[50,120,190];else{const cc=tcol(x,z,h,0);col=cc.map(v=>v*255|0)}const o=(j*MMW+i)*4;img.data[o]=col[0];img.data[o+1]=col[1];img.data[o+2]=col[2];img.data[o+3]=255;continue}
    if(h<-.4)col=h<-4?[40,100,170]:[70,150,200];else{let t=null;for(const q of TOWNS)if(Math.hypot(x-q.x,z-q.z)<q.r)t=q;
      if(t)col=["ruines","oakruines","manoir"].includes(t.id)?[125,110,102]:[236,208,160];else if(roadD(x,z)<(MS>4?5:3.5))col=[212,178,124];else if(h>28)col=[246,248,250];else if(h>14)col=[200,210,210];else if(h>8)col=[130,160,120];else if(WI(x,z)[0]<coastX(WI(x,z)[1])+14)col=[230,210,154];
      else{const r=region(x,z);col=r==="nordlointain"?[82,128,80]:r==="estlointain"?[170,168,92]:r==="sudextreme"?[52,140,62]:r==="foret"?[50,120,55]:r==="worth"?[40,90,55]:r==="crocus_plaine"||r==="era"?[130,170,95]:r==="oak"?[140,155,95]:[100,176,82]}}
    const o=(j*MMW+i)*4;img.data[o]=col[0];img.data[o+1]=col[1];img.data[o+2]=col[2];img.data[o+3]=255}x2.putImageData(img,0,0);A.img=c}}
