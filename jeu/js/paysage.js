let MERC=null,MGATE=null;
/* ===== Paysages stylisés (ambiance de l'illustration du menu) ===== */
if(OPT.style===undefined)OPT.style=true;
/* arbres plus touffus */
{const _vm=vegMesh;vegMesh=function(t){if(OPT.style===false)return _vm(t);const g=new Geo(),CC=[0,3.4,0],bl=(x,y,z,r,c,w)=>{const i0=g.d.length;sph(g,T({x,y,z,sy:.86,w:w||.5}),r,c,7,4);const d=g.d;
    for(let i=i0;i<d.length;i+=10){let ax=d[i]-x,ay=(d[i+1]-y)/.86,az=d[i+2]-z,l=Math.hypot(ax,ay,az)||1;let bx=d[i]-CC[0],by=d[i+1]-CC[1],bz=d[i+2]-CC[2],m=Math.hypot(bx,by,bz)||1;
      let nx=ax/l*.45+bx/m*.55,ny=ay/l*.45+by/m*.55+.15,nz=az/l*.45+bz/m*.55,k=Math.hypot(nx,ny,nz)||1;d[i+3]=nx/k;d[i+4]=ny/k;d[i+5]=nz/k}};
  const oak=(c)=>{const U=1.3;cyl(g,T(),.4,.24,2.3+U,7,"#6b4a2a",0);cyl(g,T({y:1.5+U,rz:.75}),.15,.07,1.5,5,"#6b4a2a",0);cyl(g,T({y:1.7+U,rz:-.7,ry:1.2}),.14,.07,1.4,5,"#5e4026",0);CC[1]=4.7;
    bl(0,4.3,0,1.85,c[0]);bl(1,4.65,.4,1.35,c[1]);bl(-1,4.6,-.4,1.4,c[1]);bl(-.2,5.45,.2,1.35,c[2],.6);bl(.55,5.5,-.5,1.05,c[3],.6)};
  if(t==="oakA")oak(["#2c7236","#3f8f3e","#62b64c","#7ecb58"]);else if(t==="oakB")oak(["#357f34","#4f9f42","#79c552","#9bd862"]);
  else if(t==="pine"||t==="pineSnow"){const sn=t==="pineSnow";cyl(g,T(),.32,.22,2.8,6,"#6b4a2a",0);const i0=g.d.length;cyl(g,T({y:2.3,w:.4}),2,0,3,9,sn?"#3f6f52":"#24603a");cyl(g,T({y:3.6,w:.5}),1.6,0,2.7,9,sn?"#e9f0f4":"#2e7442");cyl(g,T({y:4.8,w:.6}),1.1,0,2,8,sn?"#ffffff":"#3a8a4c");
    const d=g.d;for(let i=i0;i<d.length;i+=10){const l=Math.hypot(d[i],d[i+2])||1;let nx=d[i]/l,nz=d[i+2]/l,ny=.75,k=Math.hypot(nx,ny,nz);d[i+3]=nx/k;d[i+4]=ny/k;d[i+5]=nz/k}}
  else if(t==="birch"){CC[1]=4.3;cyl(g,T(),.2,.13,4,6,"#efebe4",0);for(let i=0;i<5;i++)box(g,T({y:.6+i*.7,z:.17,ry:i}),.16,.05,.04,"#3a3a3a");bl(0,4,0,1.3,"#6ab845",.6);bl(.6,4.5,.3,.95,"#8ad058",.6);bl(-.5,4.6,-.2,.9,"#a2dc66",.6)}
  else if(t==="dark"){CC[1]=4.8;cyl(g,T(),.38,.24,3.3,6,"#4a3a2a",0);bl(0,4.4,0,1.95,"#1f4a2a");bl(.9,4.9,.5,1.3,"#2a5c34");bl(-.8,4.8,-.4,1.3,"#285a30");bl(0,5.6,0,1.1,"#3a7040",.6)}
  else if(t.startsWith("bush")&&t.length===5){CC[1]=.5;const c={bushA:["#2f7a34","#4f9a45"],bushB:["#3c8a3a","#62ad4c"],bushC:["#3a8a3a","#5aa846"]}[t];bl(0,.45,0,.85,c[0],.25);bl(.5,.6,.3,.6,c[1],.3);bl(-.45,.6,-.2,.6,c[1],.3);
    if(t==="bushC")for(let i=0;i<6;i++)sph(g,T({x:Math.cos(i*1.1)*.6,y:.85+(i%2)*.15,z:Math.sin(i*1.1)*.6}),.11,i%2?"#ff6a8a":"#ffffff",4,2)}
  else if(VDEF[t]){const col=VDEF[t].tuft,dk=col.map(v=>v*.8),lt=col.map(v=>Math.min(1,v*1.3+.06)),N=[0,1,0];for(let i=0;i<4;i++){const a=i*2.4+srand()*.6,r=.05+srand()*.22,bx=Math.cos(a)*r,bz=Math.sin(a)*r,hw=.045,h=.55+srand()*.5,lx=Math.cos(a+1.57)*hw,lz=Math.sin(a+1.57)*hw,tx=bx+Math.cos(a)*.18,tz=bz+Math.sin(a)*.18;
      g.vtx([bx-lx,0,bz-lz],N,dk,0);g.vtx([bx+lx,0,bz+lz],N,dk,0);g.vtx([tx,h,tz],N,lt,1)}}
  else return _vm(t);return upload(g)}}
/* fleurs, rochers et le château de Mercuria près de Magnélia */
function mercuria(){const cx=258,cz=-100;let lo=1e9,hi=-1e9;for(let i=0;i<24;i++){const a=i/24*6.283;for(const r of[30,36]){const h=ground(cx+Math.cos(a)*r,cz+Math.sin(a)*r);lo=Math.min(lo,h);hi=Math.max(hi,h)}}
  const B=lo-2,TP=Math.max(hi,ground(cx,cz))+15,g=CG(cx,cz),RR=a=>31+2.6*Math.sin(3*a+1)+1.8*Math.sin(7*a)+1.2*Math.sin(13*a+2);
  // falaise en strates
  const N=40,lev=[[B,1.06],[B+(TP-B)*.35,1.02],[B+(TP-B)*.38,.97],[B+(TP-B)*.72,.95],[B+(TP-B)*.75,.91],[TP,.9]],cols=["#b8ab90","#c9bda2","#d4c8ac","#dcd1b6","#c2b59a"];
  for(let i=0;i<N;i++){const a0=i/N*6.283,a1=(i+1)/N*6.283;for(let k=0;k<lev.length-1;k++){const[y0,s0]=lev[k],[y1,s1]=lev[k+1],P=(a,y,s)=>[cx+Math.cos(a)*RR(a)*s,y,cz+Math.sin(a)*RR(a)*s];g.quad(P(a0,y0,s0),P(a1,y0,s0),P(a1,y1,s1),P(a0,y1,s1),jit(hex(cols[(k+i)%5]),.12))}
    const p0=[cx+Math.cos(a0)*RR(a0)*.9,TP,cz+Math.sin(a0)*RR(a0)*.9],p1=[cx+Math.cos(a1)*RR(a1)*.9,TP,cz+Math.sin(a1)*RR(a1)*.9];g.tri(p1,p0,[cx,TP,cz],jit(hex("#6aac4a"),.08));
    if(i%3===0)sph(g,T({x:p0[0],y:TP+.2,z:p0[2],sy:.6,w:.3}),1.6,"#4f9a40",6,3)}
  {const d=g.d;for(let i=0;i<d.length;i+=10){let nx=d[i+3],ny=d[i+4]+.55,nz=d[i+5],k=Math.hypot(nx,ny,nz)||1;d[i+3]=nx/k;d[i+4]=ny/k;d[i+5]=nz/k}}
  for(let i=0;i<80;i++){const a=i/80*6.283,ri=RR(a)*.9+1.25,ro=RR(a)*1.06+.9;addC(cx+Math.cos(a)*ri,cz+Math.sin(a)*ri,1.05);addC(cx+Math.cos(a)*ro,cz+Math.sin(a)*ro,1.3);
    if(i%2===0){const rb=RR(a)*.9-.25;cyl(g,T({x:cx+Math.cos(a)*rb,y:TP,z:cz+Math.sin(a)*rb}),.12,.12,1.05,5,"#e8e2d4")}
    const a2=(i+1)/80*6.283,rb1=RR(a)*.9-.25,rb2=RR(a2)*.9-.25,x1=cx+Math.cos(a)*rb1,z1=cz+Math.sin(a)*rb1,x2=cx+Math.cos(a2)*rb2,z2=cz+Math.sin(a2)*rb2;box(g,T({x:(x1+x2)/2,y:TP+1,z:(z1+z2)/2,ry:-Math.atan2(z2-z1,x2-x1)}),Math.hypot(x2-x1,z2-z1)+.05,.14,.22,"#f2ece0")}
  const i1=g.d.length;
  // cascade côté Magnélia
  const wa=Math.PI*.97,wx=cx+Math.cos(wa)*RR(wa)*.92,wz=cz+Math.sin(wa)*RR(wa)*.92,nx=Math.cos(wa),nz=Math.sin(wa),tx=-nz,tz=nx;
  for(let j=-5;j<5;j++){const c=[[1.8,1.85,1.9],[1.45,1.65,1.85],[1.25,1.5,1.75],[1.65,1.8,1.9]][(j+8)%4];for(let k=0;k<8;k++){const y0=B+(TP-B)*k/8,y1=B+(TP-B)*(k+1)/8,o0=1.2+(1-k/8)*1.5,o1=1.2+(1-(k+1)/8)*1.5;
    const P=(jj,y,o)=>[wx+nx*o+tx*jj*.75,y,wz+nz*o+tz*jj*.75];g.quad(P(j,y0,o0),P(j+1,y0,o0),P(j+1,y1,o1),P(j,y1,o1),c,.18)}}
  {const d=g.d;for(let i=i1;i<d.length;i+=10){d[i+3]=0;d[i+4]=1;d[i+5]=0}}
  box(g,T({x:wx+nx*-4,y:TP-.3,z:wz+nz*-4,ry:-wa}),9,.5,7.5,"#8fd0f0");
  {const px=wx+nx*6,pz=wz+nz*6,py=ground(px,pz)+.12,i2=g.d.length;cyl(g,T({x:px,y:py,z:pz}),8,8,.2,20,"#9ad8f4");for(let i=0;i<16;i++)sph(g,T({x:wx+nx*(2+rf(0,5))+tx*rf(-6,6),y:py+rf(.3,3.5),z:wz+nz*(2+rf(0,5))+tz*rf(-6,6),w:.2}),rf(1.2,2.6),[1.6,1.65,1.7],7,4);
    const d=g.d;for(let i=i2;i<d.length;i+=10){d[i+3]=0;d[i+4]=1;d[i+5]=0}}
  // château
  const Y=TP,W="#ece7dd",RF="#4c58a0",RF2="#c0563a",ring=24,NT=8;
  for(let i=0;i<NT;i++){const a=i/NT*6.283+.2,x=cx+Math.cos(a)*ring,z=cz+Math.sin(a)*ring,a2=(i+1)/NT*6.283+.2,x2=cx+Math.cos(a2)*ring,z2=cz+Math.sin(a2)*ring,mx=(x+x2)/2,mz=(z+z2)/2,L=Math.hypot(x2-x,z2-z);
    {const ux=(x2-x)/L,uz=(z2-z)/L,ry0=-Math.atan2(z2-z,x2-x);if(i===3){MGATE=[mx,mz];const hl=(L-5)/2;for(const sd of[-1,1]){const ox=mx+ux*sd*(2.5+hl/2),oz=mz+uz*sd*(2.5+hl/2);box(g,T({x:ox,y:Y,z:oz,ry:ry0}),hl,7,1.6,W)}box(g,T({x:mx,y:Y+4.6,z:mz,ry:ry0}),5.2,2.4,1.7,W);box(g,T({x:mx,y:Y+4.2,z:mz,ry:ry0}),4.4,.4,1.8,"#c9a24a")}
      else box(g,T({x:mx,y:Y,z:mz,ry:ry0}),L,7,1.6,W);for(let f=0;f<=L;f+=1.3){if(i===3&&Math.abs(f-L/2)<2.8)continue;addC(x+ux*f,z+uz*f,.95)}}for(let k=0;k<Math.floor(L/1.6);k+=2){const f=(k+.5)/(L/1.6);box(g,T({x:x+(x2-x)*f,y:Y+7,z:z+(z2-z)*f,ry:-Math.atan2(z2-z,x2-x)}),.9,.9,1.7,W)}
    cyl(g,T({x,y:Y,z}),2.7,2.5,12,10,"#f2eee6");cyl(g,T({x,y:Y+12,z}),3.2,0,6.5,10,RF);box(g,T({x:x+Math.cos(a)*2.6,y:Y+8,z:z+Math.sin(a)*2.6,ry:-a,w:-1}),.15,1.4,.8,"#ffd88a");
    cyl(g,T({x,y:Y+18.5,z}),.06,.06,1.6,4,"#d8b04a");box(g,T({x:x+.45,y:Y+19.4,z,w:.6}),.9,.5,.04,"#c0303a")}
  const hall=(x,z,w,d,h,ry,rc)=>{box(g,T({x,y:Y,z,ry}),w,h,d,W);roof(g,T({x,y:Y+h,z,ry}),w+.6,d+.6,Math.min(w,d)*.7,rc);for(let i=0;i<Math.floor(w/2.6);i++){const o=-w/2+1.6+i*2.6,c=Math.cos(ry),s=Math.sin(ry);box(g,T({x:x+o*c+(d/2+.05)*s,y:Y+h*.45,z:z-o*s+(d/2+.05)*c,ry,w:-1}),.7,1.6,.1,"#ffd88a")}};
  hall(cx-6,cz+8,16,8,8,.2,RF2);hall(cx+8,cz+10,12,7,7,-.3,RF2);hall(cx-12,cz-6,10,7,7,1.2,RF);hall(cx+12,cz-8,11,8,9,.9,RF2);hall(cx,cz-2,18,13,15,0,RF);
  for(const[hx,hz,hw,hd,hry]of[[cx-6,cz+8,16,8,.2],[cx+8,cz+10,12,7,-.3],[cx-12,cz-6,10,7,1.2],[cx+12,cz-8,11,8,.9],[cx,cz-2,18,13,0]]){const c=Math.cos(hry),sn=Math.sin(hry);for(let u=-hw/2+.8;u<=hw/2-.7;u+=1.4)for(let v=-hd/2+.8;v<=hd/2-.7;v+=1.4)addC(hx+u*c+v*sn,hz-u*sn+v*c,1)}
  for(let i=0;i<NT;i++){const a=i/NT*6.283+.2;addC(cx+Math.cos(a)*ring,cz+Math.sin(a)*ring,2.8)}
  {const dx=cx+3.6,dz=cz-8.55;box(g,T({x:dx,y:Y,z:dz-.05}),3,4.6,.2,"#3a2418");box(g,T({x:dx,y:Y+4.6,z:dz-.1}),3.6,.5,.3,"#c9a24a")}
  MERC={cx,cz,TP,RR,ring};
  cyl(g,T({x:cx,y:Y+15,z:cz-4}),3.6,3.2,20,12,"#f4f0e8");cyl(g,T({x:cx,y:Y+35,z:cz-4}),4.2,0,17,12,RF);cyl(g,T({x:cx,y:Y+52,z:cz-4}),.1,.1,3,4,"#d8b04a");
  for(const[dx,dz,h]of[[-7,-8,26],[7,-8,26],[-8,4,21],[8,4,21],[0,-11,23]]){cyl(g,T({x:cx+dx,y:Y+8,z:cz+dz}),1.7,1.5,h-8,9,"#f2eee6");cyl(g,T({x:cx+dx,y:Y+h,z:cz+dz}),2,0,8,9,RF);
    for(let k=0;k<3;k++)box(g,T({x:cx+dx+1.6,y:Y+10+k*4,z:cz+dz,w:-1}),.1,1.2,.6,"#ffd88a")}
  // viaduc vers Crocéa
  const da=Math.atan2(110,62),ux=Math.cos(da),uz=Math.sin(da),sx=cx+ux*30,sz=cz+uz*30,dk=TP-3;
  for(let i=0;i<9;i++){const x=sx+ux*i*7,z=sz+uz*i*7,gh=ground(x,z)-.5;if(dk-gh<2)break;box(CG(x,z),T({x,y:gh,z,ry:-da}),1.8,dk-gh,3.2,"#d8d2c4");addC(x,z,1.4);
    for(let k=0;k<8;k++){const a0=k/8*Math.PI,xa=x+ux*(3.5-Math.cos(a0)*3.5+.9),za=z+uz*(3.5-Math.cos(a0)*3.5+.9);box(CG(x,z),T({x:xa,y:dk-1.8+Math.sin(a0)*1.4,z:za,ry:-da}),1.2,1.8-Math.sin(a0)*1.2,3.2,"#e2dccd")}
    box(CG(x,z),T({x:x+ux*3.5,y:dk,z:z+uz*3.5,ry:-da}),7.2,.6,3.6,"#cfc8b8");for(const sd of[-1,1])box(CG(x,z),T({x:x+ux*3.5-uz*sd*1.7,y:dk+.6,z:z+uz*3.5+ux*sd*1.7,ry:-da}),7.2,.8,.3,"#e8e2d4")}
  SIGNS.push({t:"Château de Mercuria",x:cx,y:TP+58,z:cz})}
function meadows(){for(let i=0;i<5200;i++){const a=srand()*6.283,r=104+srand()*140,x=Math.cos(a)*r,z=Math.sin(a)*r,h=ground(x,z);if(h<.5||h>16)continue;let inT=false;for(const t of TOWNS)if(Math.hypot(x-t.x,z-t.z)<t.r+3){inT=true;break}if(inT)continue;
    const rd=roadD(x,z);if(rd<3.5||Math.hypot(x-258,z+100)<40)continue;const n=Math.sin(x*.09)*Math.cos(z*.07)+Math.sin(x*.031+z*.027)*.8;
    if(rd<6.5&&srand()<.25){if(srand()<.3)rock(x,z,.35+srand()*.4);else flower(null,x,z)}else if(n>.55)flower(null,x,z)}}
{const _gr=ground;ground=function(x,z){if(MERC&&Math.abs(x-MERC.cx)<38&&Math.abs(z-MERC.cz)<38){const a=Math.atan2(z-MERC.cz,x-MERC.cx);if(Math.hypot(x-MERC.cx,z-MERC.cz)<MERC.RR(a)*.9+1.6)return MERC.TP}return _gr(x,z)}}
{const _nt=newTowns;newTowns=function(){_nt.apply(this,arguments);if(OPT.style===false)return;try{mercuria();meadows()}catch(e){console.error(e)}}}
{const clr=(x,z)=>OPT.style!==false&&(Math.hypot(x-258,z+100)<44||(x>150&&x<232&&Math.abs(z+97)<20));
  const _t=tree;tree=function(x,z){if(clr(x,z))return;return _t.apply(this,arguments)};const _b=bush;bush=function(x,z){if(clr(x,z))return;return _b.apply(this,arguments)};const _r=rock;rock=function(x,z){if(clr(x,z))return;return _r.apply(this,arguments)}}
