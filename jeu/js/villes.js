/* ===== Villes façon animé : guilde iconique, cerisiers arc-en-ciel, guirlandes, Crocéa fleurie, galion, guilde fantôme… ===== */
function findSpot(cx,cz,r0,r1,sz){for(let k=0;k<400;k++){const a=k*2.399,r=r0+(r1-r0)*((k*37)%100)/100,x=cx+Math.cos(a)*r,z=cz+Math.sin(a)*r;
  if(ground(x,z)<.4||blocked(x,z,sz)||roadD(x,z)<sz+2)continue;let ok=true,h0=ground(x,z);for(const[dx,dz]of[[sz,0],[-sz,0],[0,sz],[0,-sz]])if(Math.abs(ground(x+dx,z+dz)-h0)>2.5||ground(x+dx,z+dz)<.3)ok=false;if(ok)return[x,z]}return null}
function rainbowTree(x,z,s){const g=CG(x,z),y=gy(x,z),C=["#ffb3d1","#ffc8a0","#fff0a0","#b8f0b0","#a8d8ff","#d0b8ff"];cyl(g,T({x,y,z}),.45*s,.3*s,3.6*s,7,"#5a3a2a");cyl(g,T({x,y:y+2.6*s,z,rz:.6}),.2*s,.1*s,2*s,5,"#5a3a2a");cyl(g,T({x,y:y+2.8*s,z,rz:-.7,ry:1.4}),.2*s,.1*s,2*s,5,"#5a3a2a");
  for(let i=0;i<9;i++){const a=i*.7,r=(i%3)*.9*s;sph(g,T({x:x+Math.cos(a)*r,y:y+(4.2+(i%2)*.8)*s,z:z+Math.sin(a)*r,sy:.8,w:.45}),(1.5-(i%3)*.2)*s,C[i%6],7,4)}addC(x,z,.5*s);
  for(let i=0;i<14;i++){const a=i*1.7,r=1+(i%5)*.8;sph(g,T({x:x+Math.cos(a)*r*s,y:y+.03,z:z+Math.sin(a)*r*s,sy:.1}),.25,C[i%6],4,2)}}
function bunting(x0,z0,x1,z1,y,cols){const L=Math.hypot(x1-x0,z1-z0),n=Math.floor(L/.9),g=CG((x0+x1)/2,(z0+z1)/2);for(let i=0;i<=n;i++){const t=i/n,x=x0+(x1-x0)*t,z=z0+(z1-z0)*t,sag=Math.sin(t*Math.PI)*1.2,yy=y-sag;
  if(i<n)cyl(g,T({x,y:yy,z,rz:-Math.PI/2,ry:-Math.atan2(z1-z0,x1-x0)}),.02,.02,L/n+.02,3,"#f4f0e8");if(i%1===0)cyl(g,T({x,y:yy-.45,z,rx:Math.PI,w:.6}),.2,0,.45,3,cols[i%cols.length])}}
function villesAnime(){const R=rngS(2024);
  // --- Magnélia : guilde à toits superposés, bannières, parc des cerisiers arc-en-ciel
  {const x=0,z=-29,g=CG(x,z),y=gy(x,z)-.3,RD="#d8452e",OR="#f08a2a",WH="#f4ead8";
    box(g,T({x,y:y+10,z}),14,6,10,WH);cyl(g,T({x,y:y+16,z,ry:Math.PI/4}),9.5,6.2,3,4,RD);box(g,T({x,y:y+19,z}),8.4,5,7,WH);cyl(g,T({x,y:y+24,z,ry:Math.PI/4}),6.6,4,2.6,4,RD);box(g,T({x,y:y+26.6,z}),5,4.5,4.6,WH);cyl(g,T({x,y:y+31.1,z,ry:Math.PI/4}),4.4,0,4.6,4,RD);
    for(const yy of[17,24.4])for(let i=0;i<4;i++){const a=i*Math.PI/2+Math.PI/4,r=yy===17?7.8:5.6;sph(g,T({x:x+Math.cos(a)*r,y:y+yy+.6,z:z+Math.sin(a)*r,w:-1}),.35,"#ffd86b",5,3)}
    cyl(g,T({x,y:y+35.7,z}),.12,.12,6,5,"#3a2414");box(g,T({x:x+2.4,y:y+39.4,z,w:.7}),4.6,2.8,.08,OR);sph(g,T({x:x+2.4,y:y+40.8,z:z+.06,sy:.5,sz:.2,w:.7}),.7,WH,6,3);
    for(const sx of[-8,8]){box(g,T({x:x+sx,y:y+2,z:z+10.25,w:.4}),3,7.5,.1,OR);box(g,T({x:x+sx,y:y+5.4,z:z+10.3,w:.4}),1.6,1.6,.06,WH)}
    box(g,T({x,y:y+10.2,z:z+10.4}),12,1.4,.4,"#3a2a1a");SIGNS.push({t:"✦ Hall de la guilde ✦",x,y:y+46,z,small:1})}
  {const sp=findSpot(-5,62,6,40,9);if(sp){for(let i=0;i<6;i++){const a=i/6*6.283,r=i?6.5:0;rainbowTree(sp[0]+Math.cos(a)*r,sp[1]+Math.sin(a)*r,i?1:1.4)}for(let i=0;i<4;i++){const a=i/4*6.283+.4;bench(sp[0]+Math.cos(a)*10,sp[1]+Math.sin(a)*10,-a)}SIGNS.push({t:"Parc des cerisiers arc-en-ciel",x:sp[0],y:gy(sp[0],sp[1])+11,z:sp[1]})}}
  // --- guirlandes de fanions dans les rues des grandes villes
  const segs=new Set();for(const L of SGR.values())for(const sg of L)segs.add(sg);
  const fest={magnolia:["#ff6a4a","#ffd84a","#4ab0ff","#6ad86a","#ff8ad8"],crocus:["#ff8ad8","#ffd84a","#ffffff","#a07aff"],hargeon:["#ffffff","#3a7ad8","#ff4a4a"],akane:["#ff6a4a","#4ad8d8","#ffd84a"],onibus:["#c0303a","#ffd84a"],clover:["#6ad86a","#ffffff"]};
  for(const sg of segs){const mx=(sg[0]+sg[2])/2,mz=(sg[1]+sg[3])/2;for(const tid in fest){const t=TOWN[tid];if(!t||Math.hypot(mx-t.x,mz-t.z)>t.r*.75)continue;const L=Math.hypot(sg[2]-sg[0],sg[3]-sg[1]);if(L<6)continue;const ux=(sg[2]-sg[0])/L,uz=(sg[3]-sg[1])/L,nx=-uz,nz=ux;
      for(let d=4;d<L-2;d+=14){const cx=sg[0]+ux*d,cz=sg[1]+uz*d,ax=cx+nx*4.6,az=cz+nz*4.6,bx=cx-nx*4.6,bz=cz-nz*4.6;if(blocked(ax,az,.4)||blocked(bx,bz,.4))continue;
        for(const[px,pz]of[[ax,az],[bx,bz]]){cyl(CG(px,pz),T({x:px,y:gy(px,pz),z:pz}),.09,.07,5.6,5,"#5a3a20");addC(px,pz,.2)}bunting(ax,az,bx,bz,Math.min(gy(ax,az),gy(bx,bz))+5.4,fest[tid])}}}
  // --- Crocéa, la cité des fleurs
  {const t=TOWN.crocus;if(t){for(let i=0;i<900;i++){const a=R()*6.283,r=6+R()*t.r*.9,x=t.x+Math.cos(a)*r,z=t.z+Math.sin(a)*r;if(blocked(x,z,.6)||roadD(x,z)<3.2||ground(x,z)<.3)continue;flower(null,x,z)}
    for(let k=0;k<4;k++){const a=k/4*6.283+.3,x=t.x+Math.cos(a)*(t.r*.55),z=t.z+Math.sin(a)*(t.r*.55);if(roadD(x,z)>4)continue;const g=CG(x,z),y=gy(x,z);for(let i=0;i<=12;i++){const u=i/12*Math.PI,px=x+Math.cos(a+Math.PI/2)*Math.cos(u)*4.5,pz=z+Math.sin(a+Math.PI/2)*Math.cos(u)*4.5;
      sph(g,T({x:px,y:y+Math.sin(u)*6.5,z:pz,w:-.4}),.7,["#ff8ad8","#ffd84a","#ffffff","#a07aff"][i%4],6,3)}SIGNS.push({t:"Arche fleurie",x,y:y+8,z,small:1})}
    const sp=findSpot(t.x,t.z,20,t.r*.9,4);if(sp){const g=CG(sp[0],sp[1]),y=gy(sp[0],sp[1]);cyl(g,T({x:sp[0],y,z:sp[1]}),4,4.4,.5,24,"#6aa84a");for(let i=0;i<24;i++){const a=i/24*6.283;sph(g,T({x:sp[0]+Math.cos(a)*3.4,y:y+.6,z:sp[1]+Math.sin(a)*3.4}),.35,["#ff4a8a","#ffd84a","#ffffff","#a07aff"][i%4],5,3)}
      box(g,T({x:sp[0],y:y+.55,z:sp[1],ry:.4}),.18,.05,2.6,"#2a2a2a");box(g,T({x:sp[0],y:y+.56,z:sp[1],ry:1.9}),.18,.05,1.8,"#2a2a2a");addC(sp[0],sp[1],4.2);SIGNS.push({t:"Horloge florale",x:sp[0],y:y+4,z:sp[1],small:1})}}}
  // --- Hargane : galion à quai et marché du port
  {let bx=null;for(let k=0;k<300&&!bx;k++){const a=k*.37,r=24+k*.25,x=-372+Math.cos(a)*r,z=20+Math.sin(a)*r;if(ground(x,z)<-2.2&&ground(x+10,z)<-2&&ground(x-10,z)<-2&&ground(x,z+16)<-2&&ground(x,z-16)<-2)bx=[x,z]}
    if(bx){const[x,z]=bx,g=CG(x,z),y=-.6,H="#6a3e1e",ry=.4;box(g,T({x,y,z,ry}),7,3.4,26,H);box(g,T({x,y:y-1.6,z,ry}),5,1.8,22,"#4a2a14");box(g,T({x,y:y+3.4,z,ry}),7.4,.3,26.4,"#c9a24a");cyl(g,T({x:x-Math.sin(ry)*14.5,y:y+1.8,z:z-Math.cos(ry)*14.5,rx:-Math.PI/2,ry:-ry}),2.6,0,5,6,H);box(g,T({x:x+Math.sin(ry)*11,y:y+3.4,z:z+Math.cos(ry)*11,ry}),7,3.2,5,"#5a3418");
      for(const[dz,hh]of[[-7,17],[2,21],[9,14]]){const mx=x+Math.sin(ry)*dz,mz=z+Math.cos(ry)*dz;cyl(g,T({x:mx,y:y+3.4,z:mz}),.3,.22,hh,6,"#4a3a2a");for(let k=0;k<3;k++)box(g,T({x:mx,y:y+6+k*(hh/3.8),z:mz,ry,w:.15}),9-k*2,hh/4.6,.15,"#f2ece0")}
      box(g,T({x:x+Math.sin(ry)*2,y:y+3.4+21.5,z:z+Math.cos(ry)*2,ry,w:.6}),2,1.1,.05,"#3a7ad8");SIGNS.push({t:"Galion de Hargane",x,y:y+28,z,small:1})}
    const t=TOWN.hargeon;if(t)for(let i=0;i<5;i++){const sp=findSpot(t.x+8,t.z-6,6,t.r*.6,2.2);if(sp)stall(sp[0],sp[1],["#e8d070","#e86a5a","#6ac0e8","#8ae070","#d88ae8"][i])}}
  // --- Oaklen : guilde du Seigneur Fantôme
  {const t=TOWN.oak;const sp=t&&findSpot(t.x,t.z,t.r*.6,t.r+30,11);if(sp){const[x,z]=sp,g=CG(x,z),y=gy(x,z)-.3,S="#4a4a56",RF="#2a4a3a";box(g,T({x,y,z}),18,12,14,S);for(const[dx,dz,h]of[[-9,-7,22],[9,-7,22],[-9,7,18],[9,7,18],[0,0,30]]){cyl(g,T({x:x+dx,y,z:z+dz}),2.4,2.2,h,8,"#55556a");cyl(g,T({x:x+dx,y:y+h,z:z+dz}),3,0,7,8,RF)}
    for(let i=-2;i<=2;i++)box(g,T({x:x+i*3.4,y:y+6,z:z+7.05,w:-1}),1,2.4,.1,"#8aff8a");box(g,T({x,y,z:z+7.1}),4,6,.3,"#1a1a22");addB(x-10,z-8,x+10,z+8);SIGNS.push({t:"Guilde du Seigneur Fantôme",x,y:y+40,z})}}
  // --- Akaré : casino doré
  {const t=TOWN.akane;const sp=t&&findSpot(t.x+10,t.z+10,8,t.r*.8,8);if(sp){const[x,z]=sp,g=CG(x,z),y=gy(x,z)-.3;box(g,T({x,y,z}),16,9,12,"#f4ecd8");sph(g,T({x,y:y+9,z,sy:.6}),6,"#e8b830",12,6);for(let i=-3;i<=3;i++){cyl(g,T({x:x+i*2.2,y,z:z+6.4}),.35,.35,8,8,"#ffffff");box(g,T({x:x+i*2.2,y:y+8.3,z:z+6.4,w:-1}),.5,.5,.5,i%2?"#ff4a6a":"#4ad8ff")}
    box(g,T({x,y:y+7,z:z+6.6,w:-.8}),10,1.4,.2,"#c0303a");addB(x-8,z-6,x+8,z+6.6);SIGNS.push({t:"Casino d'Akaré",x,y:y+16,z})}}
  // --- Clovis : salle des maîtres de guilde
  {const t=TOWN.clover;const sp=t&&findSpot(t.x,t.z,8,t.r+20,8);if(sp){const[x,z]=sp,g=CG(x,z),y=gy(x,z)-.3;cyl(g,T({x,y,z}),8,8,7,16,"#efe6d4");sph(g,T({x,y:y+7,z,sy:.65}),8.2,"#3a8a5a",14,7);for(let i=0;i<12;i++){const a=i/12*6.283;cyl(g,T({x:x+Math.cos(a)*8.8,y,z:z+Math.sin(a)*8.8}),.45,.45,7,8,"#ffffff");addC(x+Math.cos(a)*8.8,z+Math.sin(a)*8.8,.5)}
    addC(x,z,8);SIGNS.push({t:"Salle des maîtres de guilde",x,y:y+16,z})}}}
{const _nt=newTowns;newTowns=function(){_nt.apply(this,arguments);try{villesAnime()}catch(e){console.error(e)}}}
/* ===== Arbres plus hauts (on passe dessous avec un grand personnage) ===== */
{const _vm=vegMesh;vegMesh=function(t){if(OPT.style===false||!/^(oakA|oakB|dark|birch|pine|pineSnow)$/.test(t))return _vm(t);const m=_vm(t);return m}}
/* ===== Boussole graduée en haut de l'écran ===== */
{const c=document.createElement("canvas");c.className="compass";c.width=520;c.height=46;$("vPlay").appendChild(c);
  document.head.insertAdjacentHTML("beforeend","<style>.compass{position:absolute;top:8px;left:50%;transform:translateX(-50%);width:420px;height:37px;z-index:6;pointer-events:none;border-radius:10px;background:linear-gradient(90deg,#0000,#140c22c8 15%,#140c22c8 85%,#0000)}.zonebar{top:52px!important}</style>");
  const x=c.getContext("2d"),D=["N","NE","E","SE","S","SO","O","NO"];
  setInterval(()=>{if(!P||!built||!$("vPlay").classList.contains("on")||INSIDE){c.style.display="none";return}c.style.display="";const yaw=BOAT.on?BOAT.ry+Math.PI:(cam.yaw||0);let hd=(yaw*180/Math.PI)%360;if(hd<0)hd+=360;
    x.clearRect(0,0,520,46);const pxd=520/150;x.textAlign="center";for(let d=Math.floor(hd-80);d<=hd+80;d++){const px=260+(d-hd)*pxd,dd=((d%360)+360)%360;if(px<0||px>520)continue;const fade=1-Math.abs(px-260)/260;x.globalAlpha=Math.max(0,fade);
      if(dd%45===0){x.fillStyle=dd===0?"#ff5a5a":"#ffe9a8";x.font="800 18px Inter,system-ui";x.fillText(D[dd/45],px,27);x.fillRect(px-1,33,2,11)}else if(dd%15===0){x.fillStyle="#d8ccf0";x.fillRect(px-.5,36,1,8);x.font="600 10px Inter,system-ui";x.fillText(dd,px,26)}else if(dd%5===0){x.fillStyle="#a898c8";x.fillRect(px-.5,39,1,5)}}
    x.globalAlpha=1;try{for(const id of actives()){const q=stepPos(id);if(!q||areaAt(q[0])!==areaAt(pl.x))continue;let b=Math.atan2(q[0]-pl.x,-(q[1]-pl.z))*180/Math.PI,df=((b-hd+540)%360)-180;const edge=Math.abs(df)>72,px=260+Math.max(-72,Math.min(72,df))*pxd,mn=!!Q[id].main;
      x.fillStyle=mn?"#ffd84a":"#e0e8f0";x.strokeStyle="#2a1a0a";x.lineWidth=1.5;x.beginPath();for(let k=0;k<10;k++){const rr=k%2?3.5:(mn?9:7),a=k*Math.PI/5-Math.PI/2;x.lineTo(px+Math.cos(a)*rr,12+Math.sin(a)*rr)}x.closePath();x.fill();x.stroke();if(edge){x.font="800 12px Inter";x.fillText(df<0?"◀":"▶",px+(df<0?-14:14),16)}}}catch(e){}
    x.fillStyle="#ffd84a";x.beginPath();x.moveTo(260,46);x.lineTo(253,36);x.lineTo(267,36);x.closePath();x.fill()},50)}
/* ===== Montée de niveau visible ===== */
{const _g=gainXP;gainXP=function(n){const lv=P.lvl,oh=mhp("hero"),om=mmp("hero"),r=_g(n);if(P.lvl>lv){const el=document.createElement("div");el.className="lvlup";el.innerHTML="<b>NIVEAU "+P.lvl+" !</b><span>PV max +"+(mhp("hero")-oh)+" · PM max +"+(mmp("hero")-om)+"</span>";document.body.appendChild(el);setTimeout(()=>el.remove(),3600);sfx.win&&sfx.win()}return r}
  document.head.insertAdjacentHTML("beforeend","<style>.lvlup{position:fixed;left:50%;top:28%;transform:translate(-50%,-50%);z-index:9500;text-align:center;pointer-events:none;animation:lvl 3.6s ease forwards}.lvlup b{display:block;font:900 54px Georgia,serif;color:#ffe28a;text-shadow:0 0 24px #ffb020,0 4px 0 #8a4a10}.lvlup span{display:inline-block;margin-top:6px;padding:6px 16px;border-radius:999px;background:#1a1030dd;color:#bff0c8;font:700 16px Inter,system-ui}@keyframes lvl{0%{opacity:0;transform:translate(-50%,-30%) scale(.6)}12%{opacity:1;transform:translate(-50%,-50%) scale(1.08)}20%{transform:translate(-50%,-50%) scale(1)}80%{opacity:1}100%{opacity:0;transform:translate(-50%,-70%)}}</style>")}
/* ===== Équilibrage : les quêtes principales demandent le niveau conseillé ===== */
{const _a=accept;accept=function(id){const d=Q[id];if(d&&d.rl&&P.lvl<d.rl-(d.main?1:2)){const need=d.rl-(d.main?1:2);say("Pas encore…",["Cette mission est trop dangereuse pour ton équipe.","Reviens quand tu seras au moins niveau "+need+" (tu es niveau "+P.lvl+"). Bats des monstres pour progresser !"]);return}return _a(id)}}
