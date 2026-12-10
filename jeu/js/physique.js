/* ===== Monter sur les bancs, fontaines, puits… en sautant + bateau élégant ===== */
let PLY=-1e9;
function addPlat(x,z,r,top){for(let i=Math.floor((x-r)/8);i<=Math.floor((x+r)/8);i++)for(let j=Math.floor((z-r)/8);j<=Math.floor((z+r)/8);j++){const k=ckk(i,j);if(!CGR.has(k))CGR.set(k,[]);CGR.get(k).push({x,z,r,top})}}
function markTop(x,z,r,top){for(let i=Math.floor((x-r)/8);i<=Math.floor((x+r)/8);i++)for(let j=Math.floor((z-r)/8);j<=Math.floor((z+r)/8);j++){const L=CGR.get(ckk(i,j));if(L)for(const c of L)if(c.x===x&&c.z===z&&c.r===r)c.top=top}}
collide=function(p,r){const i0=Math.floor(p.x/8),j0=Math.floor(p.z/8);
  for(let i=i0-1;i<=i0+1;i++)for(let j=j0-1;j<=j0+1;j++){const Lc=CGR.get(ckk(i,j));if(!Lc)continue;for(const c of Lc){if(c.top!=null&&PLY>=c.top-.12)continue;const dx=p.x-c.x,dz=p.z-c.z,d=Math.hypot(dx,dz),m=r+c.r;if(d<m&&d>1e-4){p.x=c.x+dx/d*m;p.z=c.z+dz/d*m}}}
  for(const b of bxAt(p.x,p.z)){if(b.top!=null&&PLY>=b.top-.12)continue;if(p.x>b[0]-r&&p.x<b[2]+r&&p.z>b[1]-r&&p.z<b[3]+r){const l=p.x-(b[0]-r),rr=b[2]+r-p.x,u=p.z-(b[1]-r),dd=b[3]+r-p.z,m=Math.min(l,rr,u,dd);if(m===l)p.x=b[0]-r;else if(m===rr)p.x=b[2]+r;else if(m===u)p.z=b[1]-r;else p.z=b[3]+r}}};
function pground(x,z,cur){let g=ground(x,z);if(INSIDE)return g;const i0=Math.floor(x/8),j0=Math.floor(z/8);
  for(let i=i0-1;i<=i0+1;i++)for(let j=j0-1;j<=j0+1;j++){const Lc=CGR.get(ckk(i,j));if(!Lc)continue;for(const c of Lc){if(c.top==null||c.top<=g)continue;if(Math.hypot(x-c.x,z-c.z)<c.r-.05&&cur>=c.top-.35)g=c.top}}return g}
function platPhys(dt){if(BOAT.on){pl.y=BOAT.y+.62;pl.jy=0;pl.air=false;pl._gy=null;return}
  const cur=pl._gy==null?ground(pl.x,pl.z):pl._gy+pl.jy,ny=pground(pl.x,pl.z,cur),tele=pl._gx==null||Math.hypot(pl.x-pl._gx,pl.z-pl._gz)>3;
  if(!tele&&pl._gy!=null){if(!pl.air&&ny<pl._gy-.3){pl.air=true;pl.vy=0;pl.jy=pl._gy-ny}else if(pl.air)pl.jy-=ny-pl._gy}
  pl.y=ny;pl._gy=ny;pl._gx=pl.x;pl._gz=pl.z;if(pl.air){pl.vy-=24*dt;pl.jy+=pl.vy*dt;if(pl.jy<=0){pl.jy=0;pl.vy=0;pl.air=false}}}
{const _u=update;update=function(dt){PLY=(pl._gy==null?pl.y:pl._gy)+(pl.jy||0);try{return _u(dt)}finally{PLY=-1e9}}}
/* plateformes : fontaines, puits, bancs, étals */
{const _f=fountain;fountain=function(x,z){_f(x,z);const y=gy(x,z);markTop(x,z,4.2,y+.8);addPlat(x,z,.75,y+2.6)}}
{const _w=well;well=function(x,z){_w(x,z);markTop(x,z,1.4,gy(x,z)+1.02)}}
{const _b=bench;bench=function(x,z,ry){_b(x,z,ry);addPlat(x,z,.95,gy(x,z)+.62)}}
{const _s=stall;stall=function(x,z,c){_s(x,z,c);addPlat(x,z,1.45,gy(x,z)+1.02)}}
{const _i=inst;inst=function(t,x,y,z,s,r){_i(t,x,y,z,s,r);if(t==="P_bench")addPlat(x,z,.95,y+.55);else if(t==="P_planter")addPlat(x,z,.7*(s||1),y+.55*(s||1));else if(t==="P_cart")addPlat(x,z,1.3,y+1)}}
/* tonnerre moins fort */
{const _t=thunder;thunder=function(d){const v=OPT.vol;OPT.vol=(v==null?.8:v)*.3;try{_t(d)}finally{OPT.vol=v}}}
/* ===== Voilier élégant ===== */
boatGeo=function(){const g=new Geo(),N=26,K=7;const L0=-5.8,L1=4.0;
  const hw=z=>{const t=(z-L0)/(L1-L0);return 1.45*Math.pow(Math.sin(Math.min(1,t*1.25)*Math.PI/2),.75)*(t>.8?1-(t-.8)*1.1:1)},sheer=z=>.55+Math.pow(Math.max(0,(-z-1)/4.8),2)*.55+Math.max(0,(z-2.5))*.08,keel=z=>-.95+Math.pow(Math.abs(z+1)/4.8,2)*.55;
  const col=y=>y>.35?[.95,.93,.88]:y>.25?[.85,.66,.25]:y>-.35?[.1,.2,.36]:[.52,.14,.14];
  const sec=[];for(let i=0;i<=N;i++){const z=L0+(L1-L0)*i/N,w=hw(z),y0=sheer(z),yk=keel(z),pts=[];for(let k=0;k<=K;k++){const u=k/K;pts.push([w*(1-Math.pow(u,2.2)),y0-(y0-yk)*Math.pow(u,.85),z])}sec.push(pts)}
  for(const sd of[-1,1])for(let i=0;i<N;i++)for(let k=0;k<K;k++){const a=sec[i][k],b=sec[i+1][k],c=sec[i+1][k+1],d=sec[i][k+1],P2=p=>[p[0]*sd,p[1],p[2]],cy=(a[1]+c[1])/2;if(sd>0)g.quad(P2(a),P2(d),P2(c),P2(b),col(cy));else g.quad(P2(a),P2(b),P2(c),P2(d),col(cy))}
  {const i=N;const pts=sec[i];for(let k=0;k<K;k++){const a=pts[k],b=pts[k+1];g.quad([-a[0],a[1],a[2]],[a[0],a[1],a[2]],[b[0],b[1],b[2]],[-b[0],b[1],b[2]],[.1,.2,.36])}}
  for(let i=0;i<N;i++){const a=sec[i][0],b=sec[i+1][0],dk=[.78,.56,.33];g.quad([-a[0],a[1]+.02,a[2]],[a[0],a[1]+.02,a[2]],[b[0],b[1]+.02,b[2]],[-b[0],b[1]+.02,b[2]],dk);
    for(const sd of[-1,1]){const p=[a[0]*sd,a[1],a[2]],q=[b[0]*sd,b[1],b[2]],mz=(p[2]+q[2])/2,mx=(p[0]+q[0])/2,my=(p[1]+q[1])/2,len=Math.hypot(q[0]-p[0],q[1]-p[1],q[2]-p[2]);box(g,T({x:mx*.97,y:my+.02,z:mz,ry:Math.atan2(q[0]-p[0],q[2]-p[2])+Math.PI/2,rz:0}),len+.02,.14,.16,"#6a3e1e");
      if(i%3===0&&i>1&&i<N-1){cyl(g,T({x:p[0]*.93,y:p[1]+.1,z:p[2]}),.025,.025,.6,4,"#c9a24a")}}}
  for(const sd of[-1,1])for(let i=3;i<N-1;i++){const a=sec[i][0],b=sec[i+1][0];cyl(g,T({x:(a[0]+b[0])/2*sd*.93,y:(a[1]+b[1])/2+.68,z:(a[2]+b[2])/2,rx:Math.PI/2}),.012,.012,Math.abs(b[2]-a[2])+.02,3,"#d8d0c0")}
  for(let i=1;i<N;i++){const a=sec[i][0];box(g,T({y:a[1]+.035,z:a[2]}),a[0]*1.9,.01,.03,"#5a3a1e")}
  // cabine
  box(g,T({y:.6,z:-1.7}),1.7,.7,2.4,"#f2ece0");box(g,T({y:1.3,z:-1.7}),1.8,.1,2.5,"#8a5a32");box(g,T({y:1.38,z:-1.7}),1.5,.08,2.1,"#a87244");for(const sd of[-1,1])for(const z of[-2.4,-1.7,-1])cyl(g,T({x:sd*.86,y:.95,z,rz:Math.PI/2,w:-1}),.12,.12,.04,10,"#ffd890");
  box(g,T({y:.6,z:-.48}),.7,.6,.05,"#5a3a1e");
  // barre
  cyl(g,T({y:.6,z:-.75}),.07,.06,.75,6,"#6a3e1e");for(let i=0;i<10;i++){const a=i/10*6.283;box(g,T({x:Math.cos(a)*.38,y:1.4+Math.sin(a)*.38,z:-.78,rz:a}),.05,.14,.05,"#8a5a32");box(g,T({x:Math.cos(a)*.27,y:1.4+Math.sin(a)*.27,z:-.78,rz:a+Math.PI/2}),.03,.5,.03,"#8a5a32")}cyl(g,T({y:1.4,z:-.82,rx:Math.PI/2}),.07,.07,.12,8,"#c9a24a");
  // mât, bôme, beaupré
  cyl(g,T({y:.6,z:-2.3}),.11,.07,10.5,8,"#d8cbb0");cyl(g,T({y:11.1,z:-2.3}),.13,.13,.2,8,"#c9a24a");cyl(g,T({y:2.9,z:-2.3,rx:Math.PI/2}),.07,.06,5.2,6,"#a87244");cyl(g,T({y:.95,z:-5.8,rx:-Math.PI/2+.12}),.07,.04,2.2,6,"#a87244");
  for(const sd of[-1,1]){cyl(g,T({x:sd*1.2,y:.75,z:-2.3,rz:sd*.12}),.01,.01,10.2,3,"#3a3a3a")}cyl(g,T({y:.95,z:-7.9,rx:.36}),.01,.01,10.6,3,"#3a3a3a");
  // voiles
  const sail=(pts,c)=>{const[a,b,cc]=pts;for(let k=0;k<8;k++){const u0=k/8,u1=(k+1)/8,L=(p,q,u)=>[p[0]+(q[0]-p[0])*u,p[1]+(q[1]-p[1])*u,p[2]+(q[2]-p[2])*u],bel=u=>Math.sin(u*Math.PI)*.35;
    const p0=L(a,b,u0),p1=L(a,b,u1),q0=L(a,cc,u0),q1=L(a,cc,u1);p0[0]+=bel(u0)*.4;p1[0]+=bel(u1)*.4;q0[0]+=bel(u0);q1[0]+=bel(u1);g.quad(p0,p1,q1,q0,k%2?c:c.map(v=>v*.96),.12)}};
  sail([[0,10.9,-2.25],[0,3.05,-2.2],[0,3.05,2.75]],[.97,.95,.9]);sail([[0,10.2,-2.45],[0,1.1,-4.3],[0,1.1,-7.6]],[.95,.92,.86]);
  box(g,T({y:7.2,z:.2,w:.12}),.03,.9,.9,"#c0303a");box(g,T({x:.3,y:11.4,z:-2.3,w:.7}),.6,.35,.02,"#c0303a");
  // lanternes, figure de proue, rame de poupe
  sph(g,T({y:1.6,z:3.6,w:-1.5}),.14,"#ffd890",6,3);cyl(g,T({y:.7,z:3.6}),.03,.03,.9,4,"#2a2a2a");sph(g,T({y:5.2,z:-2.15,w:-1.5}),.1,"#ffd890",6,3);
  sph(g,T({y:.95,z:-6.0,sz:1.6,w:.3}),.18,"#c9a24a",6,4);box(g,T({y:.1,z:4.05,rx:.3}),.08,1.4,.5,"#6a3e1e");
  return upload(g)};
{const _bn=typeof buildDocks==="function"?null:null;void _bn}
/* ===== Tenrya façon animé : racines géantes, portes des épreuves, cascade de falaise ===== */
function tenroAnime(){const TX=-1280,TZ=-10,R=rngS(31337);
  for(let k=0;k<11;k++){const a0=k/11*6.283+.15;if(Math.abs(Math.atan2(Math.sin(a0-Math.PI),Math.cos(a0-Math.PI)))<.35||Math.abs(a0-.61)<.22)continue;let x=TX+Math.cos(a0)*14,z=TZ+Math.sin(a0)*14,a=a0,r=2.6;const L=40+R()*30;
    for(let d=0;d<L;d+=5){const nx=x+Math.cos(a)*5,nz=z+Math.sin(a)*5,mx=(x+nx)/2,mz=(z+nz)/2,y=ground(mx,mz);if(y<1)break;const g=CG(mx,mz);
      cyl(g,T({x:x,y:ground(x,z)+r*.35,z:z,rz:-Math.PI/2,ry:-a}),r,r*.92,5.3,9,k%2?"#6b4a2c":"#5e3f24");addPlat(mx,mz,r*.95,y+r*1.2);x=nx;z=nz;a+=(R()-.5)*.35;r=Math.max(.6,r*.9)}}
  {const cx=-1365,cz=14;for(let i=0;i<8;i++){const a=-.9+i*(1.8/7),x=cx+Math.cos(a)*16,z=cz+Math.sin(a)*16,g=CG(x,z),y=ground(x,z),ry=-a+Math.PI/2;if(y<.5)continue;
    for(const sd of[-1,1]){const px=x-Math.sin(a)*sd*1.6,pz=z+Math.cos(a)*sd*1.6;box(g,T({x:px,y,z:pz,ry}),.7,4,.7,"#8a867a");addC(px,pz,.5)}box(g,T({x,y:y+4,z,ry}),4.4,.6,.9,"#7a766a");box(g,T({x,y:y+3.2,z,ry}),3,.25,.6,"#8a867a");
    SIGNS.push({t:"Épreuve "+"ABCDEFGH"[i],x,y:y+5.6,z,small:1})}SIGNS.push({t:"Départ de l'examen de rang S",x:cx+4,y:ground(cx,cz)+7,z:cz})}
  {const a=-.35,rr=158,x=TX+Math.cos(a)*rr,z=TZ+Math.sin(a)*rr,g=CG(x,z),top=Math.max(4,ground(x,z)),nx=Math.cos(a),nz=Math.sin(a),tx=-nz,tz=nx;
    for(let j=-4;j<4;j++){const c=[[1.8,1.85,1.9],[1.45,1.65,1.85],[1.25,1.5,1.75],[1.65,1.8,1.9]][(j+8)%4];for(let k=0;k<6;k++){const y0=-1+(top+1)*k/6,y1=-1+(top+1)*(k+1)/6,o0=2+(1-k/6)*4,o1=2+(1-(k+1)/6)*4,P=(jj,y,o)=>[x+nx*o+tx*jj*.8,y,z+nz*o+tz*jj*.8];g.quad(P(j,y0,o0),P(j+1,y0,o0),P(j+1,y1,o1),P(j,y1,o1),c,.18)}}
    for(let i=0;i<10;i++)sph(g,T({x:x+nx*(6+R()*5)+tx*(R()*8-4),y:-.4+R()*1.5,z:z+nz*(6+R()*5)+tz*(R()*8-4),w:.2}),1.4+R()*1.4,[1.5,1.55,1.6],7,4);SIGNS.push({t:"Chutes de Tenrya",x,y:top+8,z,small:1})}}
{const _nt=newTowns;newTowns=function(){_nt.apply(this,arguments);try{tenroAnime()}catch(e){console.error(e)}}}
