/* =====================================================================
   v13.js : V1.4 : dialogues remontés, nouvelle démarche, refonte visuelle
   (le relief des villes dessinées est corrigé dans plans.js / fiore.js / stream.js)
   ===================================================================== */
/* ---------- dialogues et boutiques : toujours au-dessus des bandes noires et un peu plus haut ---------- */
{const st=document.createElement("style");st.textContent=`
.dlg{bottom:28px!important}
body.talkcam .dlg,body.cine .dlg{bottom:calc(6vh + 18px)!important;z-index:62!important}
.panel{padding:20px 12px 34px!important}
body.talkcam .panel,body.cine .panel{padding-top:calc(6vh + 10px)!important;padding-bottom:calc(6vh + 18px)!important;z-index:62!important}
body.talkcam #gm,body.cine #gm{z-index:63}
`;document.head.appendChild(st)}
/* ---------- lumière : soleil doré, ombres bleutées, brume chaude (inspiré des images de référence) ---------- */
{const _l=lighting;lighting=function(){const L=_l.apply(this,arguments);if(!L||INSIDE||STUDIO||OPT.style===false)return L;const n=L.night||0,d=1-n;
  const w=(a,b,k)=>a.map((v,i)=>v*(1-k)+v*b[i]*k);
  L.sunC=w(L.sunC,[1.1,.98,.82],d*.9);L.amb=w(L.amb,[.95,1.,1.08],d*.7);L.gnd=w(L.gnd,[1.15,1.05,.85],d*.6);L.hor=w(L.hor,[1.04,.98,.9],d*.55);L.top=w(L.top,[.92,.97,1.04],d*.4);return L}}
/* ---------- arbres et buissons plus fournis : touffes de feuilles, branches, ombre interne ---------- */
// une touffe = sphère déformée ; la couleur s'assombrit dessous (ombre interne) et s'éclaircit au sommet
function v13clump(g,cx,cy,cz,r,col,w,seg,rg,sq){seg=seg||7;rg=rg||4;sq=sq||.82;const c=hex(col),V=[];
  for(let j=0;j<=rg;j++){const row=[],b=j/rg*Math.PI;for(let i=0;i<seg;i++){const a=i/seg*6.2832+j*.4,n=.82+.36*srand(),rr=Math.sin(b)*r*n;row.push([cx+Math.cos(a)*rr,cy+Math.cos(b)*r*sq*(j===0||j===rg?1:n),cz+Math.sin(a)*rr])}V.push(row)}
  const shade=(p)=>{const k=(p[1]-cy)/(r*sq);const m=.66+.42*(k*.5+.5);return jit([c[0]*m,c[1]*m*1.01,c[2]*m*(.96+.08*(1-m))],.1)};
  for(let j=0;j<rg;j++)for(let i=0;i<seg;i++){const i1=(i+1)%seg,a=V[j][i],b=V[j][i1],cc=V[j+1][i1],d=V[j+1][i];const col2=shade([(a[0]+cc[0])/2,(a[1]+cc[1])/2,(a[2]+cc[2])/2]);
    const N=q=>{const x=q[0]-cx,y=(q[1]-cy)/sq,z=q[2]-cz,l=Math.hypot(x,y,z)||1;return[x/l,y/l+.15,z/l]},tr=(p1,p2,p3)=>{g.vtx(p1,N(p1),col2,w);g.vtx(p2,N(p2),col2,w);g.vtx(p3,N(p3),col2,w)};
    if(j===0)tr(a,cc,d);else if(j===rg-1)tr(a,b,d);else{tr(a,b,cc);tr(a,cc,d)}}}
function v13branch(g,x0,y0,z0,x1,y1,z1,r0,r1,col){const dx=x1-x0,dy=y1-y0,dz=z1-z0,L=Math.hypot(dx,dy,dz);const ry=Math.atan2(dx,dz),rx=Math.acos(Math.max(-1,Math.min(1,dy/L)));
  cyl(g,T({x:x0,y:y0,z:z0,ry,rx}),r0,r1,L,5,col,0)}
{const _vm=vegMesh;vegMesh=function(t){if(OPT.low||!/^(oakA|oakB|dark|birch|pine|pineSnow|bushA|bushB|bushC)$/.test(t))return _vm.apply(this,arguments);
  const g=new Geo(),S=srand;
  if(t==="oakA"||t==="oakB"||t==="dark"){const dk=t==="dark",c1=dk?"#1f4a2a":t==="oakA"?"#2f6e34":"#3a7a30",c2=dk?"#2a5a32":t==="oakA"?"#4a8f3e":"#5a9a3a",c3=dk?"#35683a":t==="oakA"?"#62a848":"#78b04a",bark=dk?"#3e3024":"#5a4028";
    cyl(g,T(),.42,.26,2.4,6,bark,0);cyl(g,T({y:-.05}),.55,.42,.35,6,bark,0);
    const br=[[1.1,2.9,.3],[-.9,3.1,.7],[.2,3.2,-1.1],[-.4,3.4,-.2]];for(const b of br)v13branch(g,0,2.1,0,b[0],b[1],b[2],.16,.07,bark);
    v13clump(g,0,3.2,0,1.75,c1,.45,8,5,.78);
    for(const b of br)v13clump(g,b[0]*1.05,b[1]+.35,b[2]*1.05,1.05+S()*.35,c2,.6,7,4,.8);
    v13clump(g,.25,4.35,.1,1.0,c3,.7,7,4,.75);v13clump(g,-.6,4.0,-.5,.75,c3,.7,6,3,.8);v13clump(g,.8,3.9,.6,.7,c2,.7,6,3,.8)}
  else if(t==="birch"){cyl(g,T(),.2,.14,4.2,6,"#e8e4dc",0);for(let i=0;i<5;i++){const y=1.2+i*.7;box(g,T({y,ry:i*1.3}),.43,.06,.43,"#3a3430")}
    v13branch(g,0,3.2,0,.7,4.1,.2,.08,.04,"#d8d2c6");v13clump(g,0,4.3,0,1.15,"#6aa046",.55,7,4,1.15);v13clump(g,.6,4.4,.2,.75,"#86b850",.65,6,3,1.1);v13clump(g,-.4,4.9,-.3,.7,"#9ac85a",.7,6,3,1.1);v13clump(g,.1,3.7,.5,.65,"#5a9040",.5,6,3,1)}
  else if(t==="pine"||t==="pineSnow"){const sn=t==="pineSnow";cyl(g,T(),.3,.18,2.2,6,"#5a3e26",0);
    const tiers=6;for(let i=0;i<tiers;i++){const k=i/(tiers-1),r=1.95-1.55*k,y=1.0+i*.78,col=sn?(i%2?"#e8eef2":"#3a6a50"):jit(hex(["#1e4a2a","#24552e","#2a6033","#2f6a38","#357440","#3a7c44"][i]),.06);
      cyl(g,T({y,ry:i*.5,w:.25+k*.45}),r,0,1.5-k*.35,9,col);cyl(g,T({y:y-.02,ry:i*.5}),r*.96,r*.6,.12,9,sn?"#f4f8fa":"#1a3e24",0)}
    if(sn)cyl(g,T({y:5.0,w:.7}),.55,0,1,7,"#ffffff")}
  else{const c={bushA:"#2f6e30",bushB:"#3f8038",bushC:"#4a8a38"}[t];v13clump(g,0,.45,0,.85,c,.25,7,4,.7);v13clump(g,.45,.55,.2,.55,c,.3,6,3,.75);v13clump(g,-.35,.6,-.25,.5,c,.3,6,3,.75);v13clump(g,.05,.9,0,.45,c,.35,6,3,.8);
    if(t==="bushC")for(let i=0;i<6;i++)sph(g,T({x:Math.cos(i*1.1)*.6,y:.7+S()*.4,z:Math.sin(i*1.1)*.6}),.1,"#e84a6a",4,2)}
  return upload(g)}}
/* ---------- PNJ réalistes : vrais modèles 3D (VRoid) pour les personnages proches ---------- */
// les PNJ à moins de 38 m (12 au plus) utilisent un modèle VRoid homme ou femme, teinté avec leurs couleurs
// (cheveux, haut, bas) ; plus loin, l'ancien modèle léger est gardé pour la fluidité
const V13N={list:new Set(),t:0,max:12,R:38};
const v13rgb=h=>{const c=hex(h||"#888888");return[c[0],c[1],c[2]]};
function v13tint(rgb,k){const l=Math.max(.05,rgb[0]*.3+rgb[1]*.59+rgb[2]*.11),s=Math.min(1.9,.62/l);return[Math.min(1.6,1-k+rgb[0]*s*k),Math.min(1.6,1-k+rgb[1]*s*k),Math.min(1.6,1-k+rgb[2]*s*k),1]}
function v13npc(n){if(OPT.low||OPT.npcvrm===false||BT||INSIDE&&n.x<IX)return null;if(!V13N.list.has(n))return null;
  if(!n._vs){let L;try{L=npcLookFrom(Object.assign({seed:n.n,name:n.n},n.look||{}))}catch(e){L={sex:"homme"}}const fem=L.sex==="femme"||/^(Petite|Dame|Madame|Mère|Mamie|Sœur|Soeur|Mlle|Princesse|Reine)\b|(ière|euse|esse|ante|ienne|trice)\b/i.test(n.n||""),nm=fem?"fille":"homme";vrmLoad(nm);
    const h=hstr(n.n||n.id||"x");n._vs={vrm:nm,vh:(n.small?1:.94+((h>>>3)%12)/100),_L:L}}
  const s=n._vs,R=VRM[s.vrm];if(!R||!R.ready||R.fail)return null;
  if(!s._pc){const L=s._L,hc=v13rgb(L.hairC),c1=v13rgb(L.c1),c2=v13rgb(L.lc||L.c2);s._pc=R.m.prims.map(p=>{const nm=p.nm||"";if(/HAIR/.test(nm))return v13tint(hc,.85);if(/Tops|Onepiece/.test(nm))return v13tint(c1,.8);if(/Bottoms/.test(nm))return v13tint(c2,.75);if(/Shoes/.test(nm))return v13tint([.25,.18,.14],.6);return null})}
  return s}
setInterval(()=>{if(typeof pl==="undefined"||!P)return;const near=[];for(const n of NPCS){if(!n.parts||n.portal||n.hidden)continue;const d=Math.hypot(n.x-pl.x,n.z-pl.z);if(d<V13N.R)near.push([d,n])}
  near.sort((a,b)=>a[0]-b[0]);V13N.list=new Set(near.slice(0,V13N.max).map(a=>a[1]))},400);
