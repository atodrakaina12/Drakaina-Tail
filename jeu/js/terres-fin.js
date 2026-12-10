/* =====================================================================
   terres-fin.js : V1.0.0, végétation, monuments, Abysses de Cristal
   (chargé après monde.js et interiors2.js)
   ===================================================================== */
const NLREG=new Set(["givre","givremonts","lacgele","banquise","desert","canyon","cotesable","archipel","brasier"]);

/* --- cactus et arbres morts --- */
{const _vm=vegMesh;vegMesh=function(t){if(t!=="cactus"&&t!=="deadTree")return _vm(t);const g=new Geo();
  if(t==="cactus"){cyl(g,T(),.32,.28,3.2,7,"#4a8a3a",0);sph(g,T({y:3.2,sy:.6}),.3,"#5a9a48",6,3);
    for(const s of[-1,1]){cyl(g,T({x:s*.32,y:1.3,rz:-s*Math.PI/2}),.18,.18,.6,6,"#4a8a3a");cyl(g,T({x:s*.85,y:1.3}),.18,.16,1.2,6,"#4a8a3a");sph(g,T({x:s*.85,y:2.5,sy:.6}),.18,"#5a9a48",6,3)}
    for(let i=0;i<5;i++)sph(g,T({x:Math.cos(i)*.1,y:3.35,z:Math.sin(i)*.1}),.07,["#ff6a8a","#ffd04a"][i%2],5,3)}
  else{cyl(g,T(),.28,.2,2.4,5,"#3a2a22",0);for(let i=0;i<4;i++){const a=i*1.7;cyl(g,T({x:Math.cos(a)*.3,y:1.8+i*.2,z:Math.sin(a)*.3,rz:Math.cos(a)*.9,rx:Math.sin(a)*.9}),.1,.04,1.3,4,"#3a2a22")}}
  return upload(g)}}

/* --- végétation des Terres Lointaines (nouvel espace) --- */
function nlVeg(x0,z0){const cx=x0+CK/2,cz=z0+CK/2,near=[];
  for(const n of NPCS)if(Math.abs(n.x-cx)<60&&Math.abs(n.z-cz)<60)near.push([n.x,n.z,6]);for(const c of CHESTS)if(Math.abs(c[0]-cx)<60&&Math.abs(c[1]-cz)<60)near.push([c[0],c[1],3]);
  for(const s of SIGNS)if(Math.abs(s.x-cx)<60&&Math.abs(s.z-cz)<60)near.push([s.x,s.z,8]);for(const e of ENTR)if(Math.abs(e.x-cx)<60&&Math.abs(e.z-cz)<60)near.push([e.x,e.z,7]);
  const tw=TOWNS.filter(t=>Math.abs(t.x-cx)<t.r+70&&Math.abs(t.z-cz)<t.r+70);
  const busy=(x,z,m)=>{for(const t of tw)if(Math.hypot(x-t.x,z-t.z)<t.r+(m||6))return true;for(const p of near)if(Math.hypot(x-p[0],z-p[1])<p[2])return true;if(blocked(x,z,1.2))return true;if(roadD(x,z)<4.5)return true;return false};
  const dens=OPT.veg==null?1:OPT.veg,pin=(x,z,s)=>{inst("pineSnow",x,gy(x,z),z,s,srand()*6.28);addC(x,z,.55*s)},cac=(x,z,s)=>{inst("cactus",x,gy(x,z),z,s,srand()*6.28);addC(x,z,.35*s)},dead=(x,z,s)=>{inst("deadTree",x,gy(x,z),z,s,srand()*6.28);addC(x,z,.3*s)};
  const pond=WF(NLPOND.x,NLPOND.z);
  for(let k=0;k<Math.round(110*dens);k++){const x=x0+srand()*CK,z=z0+srand()*CK;if(busy(x,z))continue;const h=ground(x,z);if(h<.45)continue;const r=region(x,z),o=WI(x,z),n=nlF(o[0]*.006,o[1]*.006),q=srand();
    if(r==="givre"){if(n<.45&&q>.12)continue;if(q<.8)pin(x,z,1+srand()*.8);else rock(x,z,.7+srand()*1.4,"#c8d4dc")}
    else if(r==="givremonts"){if(h>48){if(q>.85)rock(x,z,1+srand()*2,"#c8d4dc");continue}if(n<.5&&q>.2)continue;if(q<.6)pin(x,z,1+srand()*.6);else rock(x,z,.9+srand()*1.8,"#c8d4dc")}
    else if(r==="banquise"||r==="lacgele"){if(q>.9)rock(x,z,.6+srand()*1.2,"#c8d4dc")}
    else if(r==="desert"){const po=Math.hypot(x-pond[0],z-pond[1]);if(po<190&&h>.6){if(q<.6)tree(x,z,1.1+srand()*.5,"palm");else bush(x,z,1);continue}
      if(q<.07)cac(x,z,.9+srand()*.6);else if(q<.1)rock(x,z,.7+srand()*1.6,"#7a6e66");else if(q<.115)dead(x,z,1)}
    else if(r==="canyon"){if(q<.06)cac(x,z,.9+srand()*.5);else if(q<.16)rock(x,z,.8+srand()*2,"#7a6e66")}
    else if(r==="cotesable"){if(h<3&&q<.25)tree(x,z,1+srand()*.4,"palm");else if(q<.3)cac(x,z,.9)}
    else if(r==="archipel"){if(q<.4)tree(x,z,1+srand()*.5,"palm");else if(q<.65)bush(x,z,.9+srand()*.6)}
    else if(r==="brasier"){if(h<5&&q<.2)dead(x,z,1+srand()*.4);else if(q<.35)rock(x,z,.8+srand()*1.6)}}
  for(let k=0;k<Math.round(360*dens);k++){const x=x0+srand()*CK,z=z0+srand()*CK;const h=ground(x,z);if(h<.5||h>26||roadD(x,z)<3)continue;let inT=false;for(const t of tw)if(Math.hypot(x-t.x,z-t.z)<t.r+1){inT=true;break}if(inT)continue;
    const r=region(x,z);if(r==="givre"){if(srand()<.5)tuft(null,x,z,hex("#d8e4ec"),.4+srand()*.3)}else if(r==="desert"||r==="canyon"){if(srand()<.18)tuft(null,x,z,hex("#c8b070"),.5+srand()*.4)}
    else if(r==="archipel"||r==="cotesable"){tuft(null,x,z,hex("#6ab84a"),.5+srand()*.5)}}}
{const _wv=wVeg;wVeg=function(x0,z0){const o=WI(x0+CK/2,z0+CK/2),d=nlBand(o[1]),r=region(x0+CK/2,z0+CK/2);
  if(d>120||NLREG.has(r))return nlVeg(x0,z0);return _wv(x0,z0)}}

/* --- monuments : Pyramide du Roi Solaire, entrée des Abysses (ancien espace, avant l'agrandissement) --- */
{const _sp=specials;specials=function(){_sp.apply(this,arguments);try{nlMonuments()}catch(e){console.error(e)}}}
function nlMonuments(){
  // pyramide à degrés
  {const P0=NLPYR,y0=Math.min(ground(P0.x,P0.z),ground(P0.x-30,P0.z-30),ground(P0.x+30,P0.z+30))-.5;const g=CG(P0.x,P0.z);
    for(let i=0;i<9;i++){const w=P0.w-i*7,c=["#e8cf98","#dcc088","#d4b47a"][i%3];box(g,T({x:P0.x,y:y0+i*3.6,z:P0.z}),w,3.7,w,c)}
    box(g,T({x:P0.x,y:y0+9*3.6,z:P0.z}),5,4,5,"#ffd86b");sph(g,T({x:P0.x,y:y0+9*3.6+6,z:P0.z,w:-1.8}),1.6,"#fff2a8",8,5);
    for(let s=-1;s<=1;s+=2)for(let k=0;k<2;k++){const x=P0.x+s*14,z=P0.z+P0.w/2+12+k*16;box(g,T({x,y:y0,z}),2.4,9,2.4,"#d8bc84");box(g,T({x,y:y0+9,z}),3,.6,3,"#ffd86b")}
    // escalier frontal (décoratif) et sphinx
    for(let i=0;i<9;i++)box(g,T({x:P0.x,y:y0+i*3.6,z:P0.z+P0.w/2-i*3.5+1}),8,3.6,3,"#f0dca8");
    box(g,T({x:P0.x+28,y:y0,z:P0.z+P0.w/2+40}),6,5,14,"#dcc088");box(g,T({x:P0.x+28,y:y0+5,z:P0.z+P0.w/2+45}),5,5,5,"#e0c890");
    addB(P0.x-P0.w/2,P0.z-P0.w/2,P0.x+P0.w/2,P0.z+P0.w/2);addB(P0.x+25,P0.z+P0.w/2+33,P0.x+31,P0.z+P0.w/2+47);
    SIGNS.push({t:"Pyramide du Roi Solaire",x:P0.x,y:y0+9*3.6+11,z:P0.z})}
  // entrée des Abysses de Cristal
  {const C=NLCAVE,y=ground(C.x,C.z),g=CG(C.x,C.z),cz=C.z-6;
    for(let i=0;i<14;i++){const a=Math.PI*i/13,x=C.x+Math.cos(a)*7,yy=y+Math.sin(a)*8;sph(g,T({x,y:yy,z:cz,sy:1.2}),2.2,["#6a6a7a","#5a5a6a","#7a7a8a"][i%3],7,5)}
    box(g,T({x:C.x,y:y-.2,z:cz-2}),9,8.5,5,"#0a0a14");
    for(let i=0;i<10;i++){const a=i*.7,x=C.x+Math.cos(a)*(9+i%3*2),z=cz+2+Math.sin(a)*4;cyl(g,T({x,y,z,rz:.3*Math.sin(a),w:-1.4}),.5+i%3*.2,0,2.5+i%4,6,["#c08aff","#8a6aff","#7ae0ff"][i%3])}
    addC(C.x-8,cz,2.4);addC(C.x+8,cz,2.4);addB(C.x-5,cz-6,C.x+5,cz-3);
    ENTR.push({x:C.x,z:cz+2.2,ox:0,oz:1,k:"abysses",town:"",seed:4242,nm:"Abysses de Cristal"});
    SIGNS.push({t:"Abysses de Cristal",x:C.x,y:y+12,z:cz})}}

/* --- intérieur : les Abysses de Cristal (immense caverne) --- */
IKIND.abysses={n:"Abysses de Cristal",w:440,d:440,h:55};
function nlClearInt(){for(let i=Math.floor((IX-260)/BXS);i<=Math.floor((IX+260)/BXS);i++)for(let j=Math.floor(-260/BXS);j<=Math.floor(260/BXS);j++)BXG.delete(i*100000+j);
  for(let i=Math.floor((IX-260)/8);i<=Math.floor((IX+260)/8);i++)for(let j=-34;j<=34;j++)CGR.delete(ckk(i,j))}
{const _ci=clearIntCollisions;clearIntCollisions=function(){_ci();nlClearInt()}}
function buildAbysses(e,g,H){const w=440,d=440,h=55,X=220,Z=220,R=rngS(4242),B=H.B,rockC=["#2e2a3e","#36304a","#282438","#3c3652"],cry=["#c08aff","#8a6aff","#7ae0ff","#e0b0ff","#6ad8ff"];
  B(0,0,w,d,.2,"#1c1a26",-.2);B(0,0,w,d,.6,"#14121c",h);
  for(const[a,b,c2,d2]of[[0,-Z,w,1],[0,Z,w,1],[-X,0,1,d],[X,0,1,d]])B(a,b,c2,d2,h,"#1e1a2a",0,true);
  for(let i=0;i<700;i++){const x=-X+R()*w,z=-Z+R()*d;H.S(x,0,z,1.5+R()*4,["#24202e","#2a2636","#201c2a"][i%3],{sy:.1},5,3)}
  const wallLine=(pts,r0,r1)=>{for(let k=0;k<pts.length-1;k++){const a=pts[k],b=pts[k+1],L=Math.hypot(b[0]-a[0],b[1]-a[1]),n=Math.ceil(L/4.5);for(let i=0;i<=n;i++){const t=i/n,x=a[0]+(b[0]-a[0])*t,z=a[1]+(b[1]-a[1])*t,r=r0+R()*(r1-r0);
    H.S(x,r*.3,z,r,rockC[(i+k)%4],{sy:2.2},7,5);addC(IX+x,z,r*.9)}}};
  const crystal=(x,z,s,c)=>{H.C(x,z,.9*s,0,4.5*s,6,c,0,{w:-1.5,rz:(R()-.5)*.5,rx:(R()-.5)*.5});H.C(x+.8*s,z+.4*s,.5*s,0,2.6*s,6,c,0,{w:-1.5,rz:.4});addC(IX+x,z,.9*s)};
  const pillar=(x,z,r)=>{H.C(x,z,r,r*.7,h,9,rockC[R()*4|0],0);H.C(x,z,r*1.5,r,4,9,rockC[R()*4|0],0);H.C(x,z,r*.8,r*1.4,6,9,rockC[R()*4|0],h-6);addC(IX+x,z,r)};
  // tunnel d'entrée
  wallLine([[-10,Z],[-10,170],[-40,150]],4,6);wallLine([[10,Z],[10,170],[40,150]],4,6);for(let z=Z-6;z>172;z-=14){H.torch(-8,z,2.2);H.torch(8,z,2.2)}
  // grand hall
  for(let i=0;i<8;i++){const a=i/8*6.283+.3;pillar(Math.cos(a)*70,90+Math.sin(a)*55,4+R()*2)}
  for(let i=0;i<40;i++){const a=R()*6.283,r=20+R()*75;crystal(Math.cos(a)*r,90+Math.sin(a)*r*.7,.6+R()*1.2,cry[i%5])}
  wallLine([[-40,150],[-120,140],[-170,100],[-185,30]],5,9);wallLine([[40,150],[120,140],[175,100],[190,30]],5,9);
  // lac souterrain
  {const lx=-115,lz=40;H.C(lx,lz,48,48,.15,32,"#1a4a8a",.02,{w:-.3});H.C(lx,lz,44,44,.16,32,"#2a6ab0",.04,{w:-.55});addC(IX+lx,lz,45);
    for(let i=0;i<22;i++){const a=i/22*6.283;H.S(lx+Math.cos(a)*50,.6,lz+Math.sin(a)*50,1.6+R()*1.4,rockC[i%4],{sy:.7})}
    for(let i=0;i<8;i++)crystal(lx+Math.cos(i)*30,lz+Math.sin(i*1.3)*30,.5,cry[(i+2)%5])}
  // forêt de cristaux
  for(let i=0;i<120;i++){const x=60+R()*120,z=-40+R()*120;if(Math.hypot(x-120,z-20)<8)continue;crystal(x,z,.5+R()*1.6,cry[i%5])}
  // gouffre et pont
  {for(let x=-200;x<200;x+=8){if(Math.abs(x)<7)continue;B(x+4,-40,8,14,.05,"#000000",.02);addB(IX+x,-47,IX+x+8,-33)}
    for(let i=-7;i<7;i++){B(i+.5,-40,1,16,.3,i%2?"#6a4a2a":"#7a5a3a",.1)}for(const s of[-1,1]){B(s*6.5,-40,.3,16,1.1,"#4a2e1a",.3);H.torch(s*6.5,-31,1.8);H.torch(s*6.5,-49,1.8)}}
  // grotte aux champignons
  for(let i=0;i<34;i++){const x=-170+R()*110,z=-150+R()*90,s=1+R()*3;H.C(x,z,.35*s,.25*s,2.2*s,7,"#d8d0e8",0);H.S(x,2.3*s,z,1.3*s,["#6ad8ff","#c08aff","#7affd0"][i%3],{sy:.45,w:-1.4},8,4);addC(IX+x,z,.5*s)}
  wallLine([[-185,30],[-200,-60],[-190,-170],[-120,-200]],5,9);
  // salle de lave
  {const lx=120,lz=-120;H.C(lx,lz,34,34,.15,28,"#ff5a1a",.03,{w:-2});H.C(lx,lz,26,26,.16,28,"#ffb04a",.05,{w:-2.4});addC(IX+lx,lz,32);
    for(let i=0;i<18;i++){const a=i/18*6.283;H.S(lx+Math.cos(a)*36,.8,lz+Math.sin(a)*36,2+R()*1.5,"#2a1a18",{sy:.8})}}
  wallLine([[190,30],[200,-70],[190,-170],[120,-200]],5,9);
  // cœur de cristal
  {const cx=0,cz=-180;H.C(cx,cz,7,0,30,8,"#e0b0ff",0,{w:-2.2});H.C(cx,cz,4,0,22,8,"#ffffff",0,{w:-2.6});addC(IX+cx,cz,7.5);
    for(let i=0;i<12;i++){const a=i/12*6.283;crystal(cx+Math.cos(a)*16,cz+Math.sin(a)*16,1.2+R(),cry[i%5])}
    for(let i=0;i<6;i++){const a=i/6*6.283;H.torch(cx+Math.cos(a)*24,cz+Math.sin(a)*24,2.4)}}
  // piliers épars et cristaux au plafond
  for(let i=0;i<26;i++){const x=-180+R()*360,z=-190+R()*360;if(Math.hypot(x,z+180)<30||Math.hypot(x+115,z-40)<55||Math.hypot(x-120,z+120)<42||Math.abs(z+40)<12||Math.abs(x)<14&&z>150)continue;pillar(x,z,2.5+R()*2.5)}
  for(let i=0;i<160;i++){const x=-X+R()*w,z=-Z+R()*d;H.C(x,z,.6+R(),0,3+R()*5,6,cry[i%5],h-.2,{rx:Math.PI,w:-1.6})}
  const fight=(x,z,lbl,list,id)=>({x,z,r:3,lbl,f:()=>{P.abyss=P.abyss||{};if(P.abyss[id]&&id!=="nid")return toast("Il n'y a plus personne ici.");startBattle(list.map(([k,l])=>({k,l})),{});P.abyss[id]=1}});
  const acts=[fight(-60,95,"Réveiller les chauves-souris",[["chauveAbysse",46],["chauveAbysse",47],["chauveAbysse",48]],"nid"),
    fight(120,30,"Approcher du golem endormi",[["golemCristal",48],["chauveAbysse",46]],"golem1"),
    fight(-115,-105,"Fouiller les champignons",[["spectreG",47],["spectreG",48],["chauveAbysse",47]],"champi"),
    fight(120,-82,"Défier la salamandre",[["salamandre",50],["golemLave",50]],"lave"),
    fight(0,-150,"Affronter le Gardien de cristal",[["golemCristal",56],["golemCristal",52],["chauveAbysse",50]],"gardien"),
    {x:0,z:-170,r:3.2,lbl:"Toucher le Cœur de Cristal",f:()=>{P.abyss=P.abyss||{};if(!P.abyss.gardien)return toast("Le gardien de cristal veille encore sur le cœur…");if(P.abyss.coeur)return toast("Le cœur pulse doucement. Tu te sens plein d'énergie.");P.abyss.coeur=1;P.jw+=12000;P.items.hiether=(P.items.hiether||0)+3;
      try{secretFound&&secretFound("abysses_coeur")}catch(e){}toast("Le Cœur de Cristal t'offre sa lumière : 12 000 J et 3 hyper-éthers !","gold");save()}}];
  const chests=[{id:"ab_lac",x:-115,z:-12,ry:0},{id:"ab_foret",x:170,z:60,ry:0},{id:"ab_champi",x:-160,z:-165,ry:0},{id:"ab_lave",x:160,z:-150,ry:0},{id:"ab_pont",x:0,z:-60,ry:0}];
  const npcs=[{id:"ab_explo",x:IX+6,z:Z-24,n:"Explorateur Morvan",look:{robe:"#8a6a3a",robe2:"#4a3a1a",hair:"#3a2418",hat:"#6a4a2a"},ry:Math.PI,say:["Bienvenue dans les Abysses de Cristal ! Cette caverne est plus grande que Magnélia tout entière.","Le Cœur de Cristal se trouve tout au fond, après le pont du gouffre. Mais un gardien veille dessus…","Le lac souterrain est à l'ouest, la forêt de cristaux à l'est. Méfie-toi de la salle de lave au sud-est !"]}];
  for(const n of npcs){n.parts=charParts(Object.assign({seed:n.n,name:n.n},n.look));addC(n.x,n.z,.6)}
  return{w,d,h,npcs,acts,chests,dark:"grotte",name:"Abysses de Cristal"}}
{const _bi=buildInterior;buildInterior=function(e){if(e.k!=="abysses")return _bi(e);
  clearIntCollisions();const g=new Geo(),H=IBld(g),ss=seed;seed=e.seed%2147483646+1;let r;
  try{r=buildAbysses(e,g,H)}catch(err){console.error(err);seed=ss;e.k="refuge";return _bi(e)}
  seed=ss;if(intM)gl.deleteBuffer(intM.b);intM=upload(g);INT=Object.assign({k:e.k,npcs:[],acts:[],chests:[],name:"Abysses de Cristal"},r)}}
{const _rn=roleName;roleName=function(e){return e.k==="abysses"?"Abysses de Cristal":_rn(e)}}

/* --- météo : pas de pluie au désert, neige fréquente au nord --- */
{const _pw=pickWeather;pickWeather=function(){_pw.apply(this,arguments);const r=region(pl.x,pl.z);
  if(r==="desert"||r==="canyon"||r==="cotesable"){for(const k in WX.g)WX.g[k]=0;WX.g.cloud=Math.random()*.2;WX.name="Soleil brûlant"}
  else if((r==="givre"||r==="givremonts"||r==="lacgele"||r==="banquise")&&Math.random()<.55){for(const k in WX.g)WX.g[k]=0;WX.g.snow=.6+Math.random()*.4;WX.g.cloud=.6;WX.name="Neige"}}}
