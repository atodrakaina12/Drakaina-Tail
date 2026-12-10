/* ===== Voilier élégant (coque galbée, pont en teck, voiles) ===== */
boatGeo=function(){const g=new Geo(),N=16,Z0=-4.4,Z1=3.2,NAVY=hex("#1c2a48"),GOLD=hex("#d8b04a"),WHITE=hex("#f4f0e6"),RED=hex("#7a2a24"),TEAK=["#c89a62","#b98b55"].map(hex);
  const st=[];for(let i=0;i<=N;i++){const t=i/N,z=Z0+(Z1-Z0)*t,hw=1.28*Math.pow(Math.sin(Math.min(1,t*1.7)*Math.PI/2),.85)*(1-.18*Math.max(0,(t-.72)/.28)),yd=.52+.42*Math.pow(1-t,2.2),yk=-.85*Math.pow(Math.sin(Math.min(1,t*1.05+.02)*Math.PI*.92),.55)-.05;
    st.push({z,hw:Math.max(.04,hw),yd,yk})}
  const sect=(s,sd)=>[[sd*s.hw,s.yd,s.z],[sd*s.hw*.995,s.yd-.13,s.z],[sd*s.hw*.97,.04,s.z],[sd*s.hw*.95,-.07,s.z],[sd*s.hw*.8,-.38,s.z],[0,s.yk,s.z]],cols=[GOLD,NAVY,WHITE,RED,RED];
  for(let i=0;i<N;i++)for(const sd of[-1,1]){const A=sect(st[i],sd),B=sect(st[i+1],sd);for(let k=0;k<5;k++){if(sd>0)g.quad(A[k],B[k],B[k+1],A[k+1],cols[k]);else g.quad(A[k],A[k+1],B[k+1],B[k],cols[k])}}
  {const s=st[N];const L=sect(s,-1),R=sect(s,1);for(let k=0;k<5;k++)g.quad(L[k],R[k],R[k+1],L[k+1],k<2?NAVY:k===2?WHITE:RED);box(g,T({y:s.yd-.5,z:s.z+.04}),s.hw*1.6,.32,.05,"#c9a24a");for(let k=0;k<3;k++)box(g,T({x:-.5+k*.5,y:s.yd-.3,z:s.z+.06,w:-1}),.26,.18,.03,"#ffd890")}
  // pont
  for(let i=0;i<N;i++){const a=st[i],b=st[i+1],y0=a.yd-.06,y1=b.yd-.06;for(let k=0;k<4;k++){const u0=-1+k*.5,u1=u0+.5;g.quad([a.hw*u0*.96,y0,a.z],[a.hw*u1*.96,y0,a.z],[b.hw*u1*.96,y1,b.z],[b.hw*u0*.96,y1,b.z],TEAK[(i+k)&1])}}
  // bastingage
  for(let i=1;i<N;i++)for(const sd of[-1,1]){const a=st[i],b=st[i+1];cyl(g,T({x:sd*a.hw*.96,y:a.yd,z:a.z}),.035,.035,.42,5,"#e8e0d0");const x1=sd*a.hw*.96,x2=sd*b.hw*.96,L=Math.hypot(x2-x1,b.z-a.z);box(g,T({x:(x1+x2)/2,y:(a.yd+b.yd)/2+.42,z:(a.z+b.z)/2,ry:-Math.atan2(b.z-a.z,x2-x1)}),L+.02,.06,.07,"#c9a24a")}
  // étrave, beaupré, figure de proue
  cyl(g,T({y:st[0].yd-.05,z:Z0,rx:-Math.PI/2+.12}),.07,.04,1.9,6,"#6a4a2a");sph(g,T({y:st[0].yd-.25,z:Z0-.18,w:-.3}),.16,"#d8b04a",6,4);
  // cabine arrière
  {const z=1.9,y=st[Math.round((z-Z0)/(Z1-Z0)*N)].yd-.06;box(g,T({y,z}),1.5,.75,1.5,"#e8e0d0");box(g,T({y:y+.75,z}),1.66,.1,1.66,"#7a5230");for(const sd of[-1,1])for(const dz of[-.35,.35])box(g,T({x:sd*.76,y:y+.35,z:z+dz,w:-1}),.03,.22,.3,"#ffd890");box(g,T({y:y+.2,z:z-.76}),.6,.5,.03,"#5a3418");
    cyl(g,T({y:y+.85,z:z+.35}),.04,.04,.35,5,"#3a2a1a");cyl(g,T({y:y+1.25,z:z+.35,rx:Math.PI/2}),.32,.32,.04,10,"#7a5230");for(let k=0;k<6;k++)box(g,T({y:y+1.25,z:z+.37,rx:0,rz:k*Math.PI/6}),.04,.8,.04,"#7a5230")}
  // mât, bôme, voiles
  const mz=-1.5,my=st[Math.round((mz-Z0)/(Z1-Z0)*N)].yd-.06;cyl(g,T({y:my,z:mz}),.09,.06,7.4,8,"#5a3a20");cyl(g,T({y:my+1.6,z:mz,rx:Math.PI/2}),.05,.05,3.9,6,"#5a3a20");
  const sail=(a,b,c,n,bel,col)=>{for(let i=0;i<n;i++){const t0=i/n,t1=(i+1)/n,P=(t,u)=>{const x=a.map((v,k)=>v+(b[k]-v)*t),y=a.map((v,k)=>v+(c[k]-v)*t);return x.map((v,k)=>v+(y[k]-v)*u)};
      const f=t=>Math.sin(t*Math.PI)*bel;const q=(t,u)=>{const p=P(t,u);p[0]+=f(t)*(1-u*.5);return p};g.tri(q(t0,0),q(t1,0),q(t1,1),hex(col),.55);g.tri(q(t0,0),q(t1,1),q(t0,1),hex(col),.55)}};
  sail([0,my+1.75,mz+.12],[0,my+7.1,mz+.1],[0,my+1.75,mz+3.85],8,.28,"#f6f1e4");
  sail([0,my+6.4,mz-.12],[0,st[0].yd+.35,Z0-1.5],[0,st[2].yd+.2,st[2].z+.2],6,.22,"#efe8d8");
  {const yA=my+7.2;for(const[yB,z2]of[[st[0].yd+.2,Z0-1.6],[st[N].yd+.3,Z1-.2]]){const L=Math.hypot(yB-yA,z2-mz);cyl(g,T({y:yA,z:mz,rx:Math.atan2(z2-mz,yB-yA)}),.012,.012,L,3,"#2a2a2a")}}
  box(g,T({y:my+7.4,z:mz+.4,w:.8}),.03,.4,.75,"#c0303a");box(g,T({x:.02,y:my+7.5,z:mz+.4,w:.8}),.035,.14,.18,"#ffd84a");
  // lanterne de poupe
  cyl(g,T({y:st[N].yd,z:Z1-.25}),.03,.03,1,4,"#2a2a2a");sph(g,T({y:st[N].yd+1.05,z:Z1-.25,w:-1.6}),.12,"#ffd890",6,4);
  return upload(g)};
/* le héros reste immobile (vacillant) sur le bateau */
{const _vg=vrmGait;vrmGait=function(s,x,z,t,k){if(BOAT.on&&s===heroParts){s._px=x;s._pz=z;s._pt=t;s._v=(s._v||0)*.8;s._gv=0;return}return _vg(s,x,z,t,k)}}
