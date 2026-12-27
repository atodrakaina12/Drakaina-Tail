/* ===== Animation naturelle (genoux, coudes, balancement) + nouveau créateur de personnage ===== */
{const _dc0=drawChar;drawChar=function(s,x,y,z,ry,sc,walk,tint,em,sp){if(!s||!s.shin)return _dc0(s,x,y,z,ry,sc,walk,tint,em,sp);if(!sp&&OPT.toon!==false)TOON=1;try{return drawChar2(s,x,y,z,ry,sc,walk,tint,em,sp)}finally{TOON=0}};function drawChar2(s,x,y,z,ry,sc,walk,tint,em,sp){
  const k=sc*(s.sc||1),t=now();let spd=0;if(!sp){const dt=Math.max(.001,t-(s._lt||t));spd=walk?Math.abs(walk-(s._lw||walk))/dt:0;s._lt=t;s._lw=walk;s._spd=(s._spd||0)+(spd-(s._spd||0))*.2}
  const v=walk?Math.min(1,(s._spd||8)/14):0,ph=walk||0,run=v>.75,amp=walk?.42+v*.45:0,d=shadow=>shadow?drawDepth:(m,MM)=>drawMesh(m,MM,tint,em),D=d(sp);
  const bob=walk?Math.abs(Math.cos(ph))*(.025+v*.045):Math.sin(t*1.8)*.006,lean=walk?.05+v*.16:0,M=mul(mdl(x,y+bob*k,z,ry,k),mul(rotX(-lean),rotY(walk?Math.sin(ph)*.06:0)));
  D(s.body,M);const ap=s.ap,lp=s.lp;
  for(const side of[-1,1]){const sw=Math.sin(ph)*amp*side,arm=side<0?s.arm:s.armR,fo=side<0?s.fore:s.foreR;
    const A=mul(M,mul(trans(side*ap[0],ap[1],0),mul(rotX(walk?-sw*.85:.02),rotZ(side*.06)))),Fm=mul(A,mul(trans(0,-.3,0),rotX(walk?.25+v*.55+Math.max(0,-sw)*.4:.12)));D(arm,A);D(fo,Fm);
    if(!sp){const h=mul(Fm,trans(0,-.36,0));(side<0?s:s)[side<0?"_hL":"_hR"]=[h[12],h[13],h[14]]}
    const lsw=-Math.sin(ph)*amp*side,Lm=mul(M,mul(trans(side*lp[0],lp[1],0),rotX(walk?lsw*1.05:0))),knee=walk?Math.max(0,Math.sin(ph*1+(side>0?0:Math.PI)+1.4))*(.55+v*.9)+.08:0,Sm=mul(Lm,mul(trans(0,-.46,0),rotX(-knee)));D(s.leg,Lm);D(s.shin,Sm)}
  s._M=M;s._sw=0}}
function rotY(a){const c=Math.cos(a),s=Math.sin(a);return new Float32Array([c,0,-s,0,0,1,0,0,s,0,c,0,0,0,0,1])}
{const _hp=handPos;handPos=function(s,right){const h=right?s._hR:s._hL;return h||_hp(s,right)}}

/* ===== Studio de création (fond doux, lumière claire) ===== */
let STUDIO=false,studioM=null;const SX=IX+400;
function studioGeo(){const g=new Geo();cyl(g,T({x:SX,y:-.05,z:0}),3.2,3.2,.05,40,"#e8eef8");cyl(g,T({x:SX,y:-.06,z:0}),3.5,3.5,.03,40,"#9ab8e8");
  for(let i=0;i<48;i++){const a0=i/48*6.2832,a1=(i+1)/48*6.2832,R=14;for(let j=0;j<6;j++){const y0=j*3,y1=y0+3,c=mixc("#cfe0ff","#f4f0ff",j/6);g.quad([SX+Math.cos(a0)*R,y0,Math.sin(a0)*R],[SX+Math.cos(a1)*R,y0,Math.sin(a1)*R],[SX+Math.cos(a1)*R,y1,Math.sin(a1)*R],[SX+Math.cos(a0)*R,y1,Math.sin(a0)*R],c)}}
  cyl(g,T({x:SX,y:-.08,z:0}),14,14,.03,48,"#dfe8f8");return upload(g)}
{const _l=lighting;lighting=function(){if(STUDIO)return{L:[.35,.85,-.4].map(v=>v/Math.hypot(.35,.85,.4)),sunD:[0,1,0],sunC:[1.05,1.0,.96],top:[.6,.72,.95],hor:[.85,.9,1],amb:[.62,.64,.72],gnd:[.45,.45,.5],night:0,moon:false};return _l()}}
{const _de=drawExtra;drawExtra=function(sp,t){_de(sp,t);if(STUDIO&&!sp){if(!studioM)studioM=studioGeo();drawMesh(studioM,ID)}}}
{const _wf=wxFog;wxFog=function(){return STUDIO?4:_wf()}}

/* ===== Éditeur d'apparence refait (création, tailleur, menu) ===== */
const ECAT=[["corps","🧍","Corps"],["visage","🙂","Visage"],["cheveux","💇","Cheveux"],["tenue","👘","Tenue"],["bas","👢","Bas & chaussures"],["acc","✨","Accessoires"]];
const SWN={skin:"Peau",hairC:"Couleur des cheveux",tipC:"Couleur des pointes",eyeC:"Couleur des yeux",c1:"Couleur principale",c2:"Couleur secondaire",c3:"Couleur des détails",lc:"Couleur des jambes"};
const ITN={face:"Forme du visage",eyes:"Yeux",brows:"Sourcils",nose:"Nez",mouth:"Bouche",mark:"Marques",hair:"Coiffure",tips:"Mèches colorées",outfit:"Tenue",arms:"Manches",legs:"Bas",shoes:"Chaussures",acc:"Accessoire",hat:"Chapeau",extra:"Extras",build:"Carrure"};
styleEditor=function(mode,n){if(!P.look)P.look=Object.assign({},LOOKDEF);P.own=P.own||[];STY={mode,n,cat:mode==="create"?"corps":"cheveux",step:mode==="create"?0:1,orig:JSON.stringify(P.look),ry0:pl.ry,zd:3.2,zy:1.0,pos:[pl.x,pl.z]};
  if(n)pl.ry=Math.atan2(-(pl.x-n.x),-(pl.z-n.z));if(mode==="create"){STUDIO=true;pl.x=SX;pl.z=0;pl.ry=0;cam.yaw=Math.PI}STY.camRy=pl.ry;eye=null;panel=true;clearInput();
  let ov=$("styv");if(!ov){ov=document.createElement("div");ov.id="styv";document.body.appendChild(ov)}ov.className="styv2 on";hideWorldUI(true);rSty()};
function closeSty(keep){const ov=$("styv");ov.className="styv2";const wasC=STY.mode==="create";if(!keep){P.look=JSON.parse(STY.orig);pl.ry=STY.ry0}if(wasC){STUDIO=false;pl.x=TOWN.magnolia.x-3;pl.z=TOWN.magnolia.z-11.2;pl.ry=0;cam.yaw=0;cam.dist=OPT.camd||9;placeFollowers();streamTick(pl.x,pl.z,300)}STY=null;panel=false;hideWorldUI(false);rebuildHero();save();hud();eye=null}
rSty=function(){const ov=$("styv"),L=P.look,shop=STY.mode==="shop",cr=STY.mode==="create",fem=(L.sex||P.g)==="femme";
  const price=(k,id)=>{const c=CAT.find(c=>c[0]===k);return c&&c[2][id]?c[2][id][1]:0};
  const chips=(k,ids)=>{const c=CAT.find(c=>c[0]===k);if(!c)return"";const list=ids||Object.keys(c[2]);return'<div class="esec"><h5>'+(ITN[k]||c[1])+'</h5><div class="egrid">'+list.filter(id=>c[2][id]).map(id=>{const own=owns(k,id),cur=L[k]===id,p=c[2][id][1];
    return'<button class="ecard'+(cur?" on":"")+(own?"":" lock")+'" data-k="'+k+'" data-v="'+id+'"><b>'+esc(c[2][id][0])+"</b><small>"+(cur?"✓ Choisi":own?(cr?"Gratuit":"Possédé"):shop?fmt(p)+" J":"🔒 Chez un tailleur")+"</small></button>"}).join("")+"</div></div>"};
  const sw=(k,pal)=>'<div class="esec"><h5>'+SWN[k]+'</h5><div class="eswat">'+PAL[pal].map(v=>'<i data-k="'+k+'" data-v="'+v+'" style="background:'+v+'" class="'+(L[k]===v?"on":"")+'"></i>').join("")+'<label class="epick" title="Couleur libre"><input type="color" data-kc="'+k+'" value="'+(L[k]||"#888888")+'">＋</label></div></div>';
  const sl=(k,lab,mn,mx,st,v,f)=>'<div class="eslide"><span>'+lab+'</span><input type="range" min="'+mn+'" max="'+mx+'" step="'+st+'" value="'+v+'" data-s="'+k+'"><output>'+f(v)+"</output></div>";
  const cs=L.chestS>=0?L.chestS:({plate:0,legere:.35,marquee:.6,genereuse:.85}[L.chest]??(fem?.5:0)),hs=L.hipsS>=0?L.hipsS:(fem?.55:.2),pc=v=>Math.round(v*100)+" %";
  let body="";const c=STY.cat;
  if(STY.step===0)body='<div class="esec"><h5>Comment t\'appelles-tu ?</h5><input id="eName" maxlength="12" value="'+esc(P.name||"")+'" placeholder="Ton nom" autocomplete="off"></div><div class="esec"><h5>Genre</h5><div class="echips"><button class="'+(!fem?"on":"")+'" data-sex="homme">♂ Homme</button><button class="'+(fem?"on":"")+'" data-sex="femme">♀ Femme</button></div></div>'+
    '<div class="esec"><h5>Point de départ</h5><div class="egrid">'+PRE.map((p,i)=>'<button class="ecard" data-pre="'+i+'"><b>'+p[0]+"</b><small>"+p[1]+"</small></button>").join("")+'</div><p class="muted">Choisis un modèle puis modifie chaque détail à l\'étape suivante.</p></div>';
  else if(STY.step===2)body='<div class="esec"><h5>Classe</h5><div class="egrid g2">'+Object.entries(CLS).map(([k,cl])=>'<button class="ecard big'+(P.cls===k?" on":"")+'" data-cls="'+k+'"><b>'+cl.ic+" "+cl.n+"</b><small>"+cl.d+'</small><small class="sk">Technique : '+cl.sk[1]+"</small></button>").join("")+"</div></div>"+
    '<div class="esec"><h5>Élément magique</h5><div class="egrid">'+Object.entries(E).map(([k,e])=>'<button class="ecard'+(P.elem===k?" on":"")+'" data-el="'+k+'"><b><i class="edot" style="background:'+e.a+'"></i>'+e.name+"</b><small>"+esc(e.info||"")+"</small></button>").join("")+"</div></div>";
  else if(c==="corps")body='<div class="esec"><h5>Genre</h5><div class="echips"><button class="'+(!fem?"on":"")+'" data-sex="homme">♂ Homme</button><button class="'+(fem?"on":"")+'" data-sex="femme">♀ Femme</button></div></div><div class="esec"><h5>Silhouette</h5>'+
    sl("h","Taille",.88,1.12,.01,L.h||1,v=>Math.round(170*v)+" cm")+(fem?sl("chestS","Poitrine",0,1,.02,cs,pc):"")+sl("hipsS","Hanches",0,1,.02,hs,pc)+"</div>"+chips("build")+sw("skin","skin");
  else if(c==="visage")body=chips("face")+chips("eyes")+sw("eyeC","eye")+chips("brows")+chips("nose")+chips("mouth")+chips("mark");
  else if(c==="cheveux")body=chips("hair")+sw("hairC","hair")+chips("tips")+(L.tips&&L.tips!=="aucune"?sw("tipC","hair"):"");
  else if(c==="tenue")body=chips("outfit")+sw("c1","cloth")+sw("c2","cloth")+sw("c3","cloth")+chips("arms");
  else if(c==="bas")body=chips("legs")+sw("lc","cloth")+chips("shoes");
  else body=chips("extra")+chips("hat")+chips("acc");
  const cost=styleCost(),title=cr?["Ton identité","Ton apparence","Ta classe"][STY.step]:shop?"Boutique du tailleur":"Apparence";
  ov.innerHTML='<div class="etop"><div class="etitle"><small>'+(cr?"Création du personnage · étape "+(STY.step+1)+" / 3":shop?"Tu as "+fmt(P.jw)+" Joyaux":"Ce que tu possèdes")+"</small><b>"+title+'</b></div>'+(cr?'<div class="esteps">'+["Identité","Apparence","Classe"].map((s,i)=>'<span class="'+(i===STY.step?"on":i<STY.step?"done":"")+'">'+(i+1)+" · "+s+"</span>").join("")+"</div>":"")+'</div>'+
    (STY.step===1?'<nav class="erail">'+ECAT.map(e=>'<button class="'+(c===e[0]?"on":"")+'" data-c="'+e[0]+'"><i>'+e[1]+"</i><span>"+e[2]+"</span></button>").join("")+"</nav>":"")+
    '<aside class="epanel">'+body+'</aside><div class="ebar"><button class="ghost" data-z="v">🙂 Visage</button><button class="ghost" data-z="b">🧍 Corps</button><button class="ghost" data-r="-1">⟲</button><button class="ghost" data-r="1">⟳</button>'+(STY.step===1?'<button class="ghost" id="eRand">🎲 Aléatoire</button>':"")+'<span class="esp"></span>'+
    (cr?(STY.step>0?'<button class="ghost" id="ePrev">◂ Retour</button>':'<button class="ghost" id="eQuit">Annuler</button>')+'<button class="cta" id="eNext">'+(STY.step<2?"Suivant ▸":"Commencer l'aventure ▸")+"</button>":'<button class="ghost" id="eNo">Annuler</button><button class="cta" id="eOk">'+(shop&&cost?"Acheter ("+fmt(cost)+" J)":"Valider")+"</button>")+"</div>";
  ov.insertAdjacentHTML("beforeend",'<div class="ehint">🖱️ Glisse pour tourner le personnage · molette pour zoomer</div>');
  const q=s=>ov.querySelectorAll(s),re=()=>{rebuildHero();rSty()};
  q("[data-c]").forEach(e=>e.onclick=()=>{STY.cat=e.dataset.c;click();rSty();if(e.dataset.c==="visage"){STY.zd=1.15;STY.zy=1.66}else if(e.dataset.c==="cheveux"){STY.zd=1.6;STY.zy=1.6}else{STY.zd=3.2;STY.zy=1.0}});
  q("[data-k]").forEach(e=>e.onclick=()=>{const k=e.dataset.k,v=e.dataset.v;if(!SWN[k]&&!shop&&!owns(k,v)){toast("Disponible chez les tailleurs des villes");return}L[k]=v;click();re()});
  q("[data-kc]").forEach(e=>e.oninput=()=>{L[e.dataset.kc]=e.value;styRe()});
  q("[data-s]").forEach(e=>e.oninput=()=>{L[e.dataset.s]=+e.value;e.nextElementSibling.textContent=e.dataset.s==="h"?Math.round(170*e.value)+" cm":pc(+e.value);styRe()});
  q("[data-sex]").forEach(e=>e.onclick=()=>{L.sex=e.dataset.sex;P.g=L.sex;if(L.sex==="homme"){L.chestS=0;if(["long","bob","pony2","queue","couettes","chignon","tresses"].includes(L.hair))L.hair="anime"}else{if(!(L.chestS>0))L.chestS=.5;if(["pics","rase","crete","court","sauvage"].includes(L.hair))L.hair="long"}click();re()});
  q("[data-pre]").forEach(e=>e.onclick=()=>{const pr=PRE[+e.dataset.pre];Object.assign(L,pr[2]);L.sex=pr[2].sex;P.g=L.sex;click();re()});
  q("[data-cls]").forEach(e=>e.onclick=()=>{P.cls=e.dataset.cls;click();rSty()});q("[data-el]").forEach(e=>e.onclick=()=>{P.elem=e.dataset.el;click();rSty()});
  q("[data-z]").forEach(e=>e.onclick=()=>{STY.zd=e.dataset.z==="v"?1.15:3.2;STY.zy=e.dataset.z==="v"?1.66:1.0});q("[data-r]").forEach(e=>e.onclick=()=>{pl.ry+=+e.dataset.r*.6});
  const nm=$("eName");if(nm)nm.oninput=()=>{P.name=nm.value.slice(0,12)};
  const on=(id,f)=>{const e=$(id);if(e)e.onclick=f};
  on("eRand",()=>{const r=a=>a[Math.random()*a.length|0],ok=k=>{const c=CAT.find(c=>c[0]===k);return Object.keys(c[2]).filter(id=>cr||owns(k,id))};for(const k of["hair","tips","outfit","legs","shoes","eyes","extra"])L[k]=r(ok(k));for(const k of["hairC","tipC","c1","c2","c3","lc"])L[k]=r(PAL[k==="hairC"||k==="tipC"?"hair":"cloth"]);L.eyeC=r(PAL.eye);click();re()});
  on("ePrev",()=>{STY.step--;click();rSty()});on("eQuit",()=>{click();closeSty(true)});
  on("eNext",()=>{if(STY.step===0&&!(P.name||"").trim()){P.name=fem?"Lyra":"Kael"}if(STY.step<2){STY.step++;click();rSty();return}
    for(const x of CAT){const id=L[x[0]];if(x[2][id]&&x[2][id][1]&&!P.own.includes(x[0]+":"+id))P.own.push(x[0]+":"+id)}applyClass();teamFull();sfx.spell();closeSty(true);toast("Bienvenue, "+P.name+" !","gold")});
  on("eNo",()=>{click();closeSty(false)});on("eOk",()=>{const c2=styleCost();if(c2){if(P.jw<c2){toast("Pas assez de Joyaux ("+fmt(c2)+" J)");return}P.jw-=c2;for(const x of CAT)if(!owns(x[0],L[x[0]])){P.own.push(x[0]+":"+L[x[0]]);P.st.buys=(P.st.buys||0)+1}sfx.gem();toast("Nouveau style acheté !","gold")}else click();closeSty(true)})};
{const _cost=styleCost;styleCost=function(){return STY&&STY.mode==="create"?0:_cost()}}
const PRE=[["Héroïne aux cheveux de neige","Longs cheveux, tenue de soigneuse",{sex:"femme",hair:"long",hairC:"#eef0f8",tips:"pointes",tipC:"#8fc8f0",eyeC:"#3a8ae8",outfit:"infirmiere",c1:"#f6f6fa",c2:"#2a7ad8",c3:"#cfe4ff",legs:"chaussettes",lc:"#1a1a22",shoes:"bottes",extra:"chat_casque",chestS:.55,hipsS:.55,build:"mince",arms:"manches",acc:"aucun",hat:"aucun",eyes:"grands",mouth:"sourire",skin:"#fde0c8"}],
  ["Agente tactique","Carré noir et rouge, tenue de combat",{sex:"femme",hair:"bob",hairC:"#141018",tips:"pointes",tipC:"#c0303a",eyeC:"#c0303a",outfit:"tactique",c1:"#17131b",c2:"#c0392b",c3:"#d8d8e0",legs:"collants",lc:"#17131b",shoes:"plateformes",extra:"aucun",chestS:.5,hipsS:.6,build:"mince",arms:"gants",acc:"jarretieres",hat:"aucun",eyes:"grands",mouth:"aucun",skin:"#f0c8a8"}],
  ["Mage de la guilde","Mèches en couches, long manteau",{sex:"homme",hair:"anime",hairC:"#2a2a3a",tips:"aucune",eyeC:"#8a4ad8",outfit:"manteau",c1:"#17131b",c2:"#9a1a2a",c3:"#c9a24a",legs:"pantalon",lc:"#1c1820",shoes:"bottes",extra:"aucun",chestS:0,hipsS:.2,build:"normale",arms:"manches",acc:"aucun",hat:"aucun",eyes:"percants",mouth:"neutre",skin:"#f0c8a8"}],
  ["Aventurier urbain","Sweat, cargo et baskets",{sex:"homme",hair:"meche2",hairC:"#e0d8f0",tips:"pointes",tipC:"#3ab0e8",eyeC:"#d8a020",outfit:"sweat",c1:"#3a8a4a",c2:"#1a3a1a",c3:"#8ae070",legs:"cargo",lc:"#2a2a2a",shoes:"baskets",extra:"aucun",chestS:0,hipsS:.2,build:"normale",arms:"manches",acc:"aucun",hat:"bonnet",eyes:"normaux",mouth:"neutre",skin:"#e0b088"}]];
/* nouvelle aventure : on construit le monde puis on ouvre le créateur dans le studio */
$("bNew").onclick=()=>{click();const f=true;P={v:4,name:"",elem:"feu",cls:"mage",g:"femme",lvl:1,xp:0,jw:200,items:{potion:5,ether:2,plume:1},q:{},boss:{},team:[{id:"hero",hp:0,mp:0}],gear:{hero:{a:0,t:0}},shards:[],chests:[],disc:["magnolia"],time:.32,pos:{x:-3,z:-11.2},
  look:Object.assign({},LOOKDEF,PRE[0][2]),own:[],needCreate2:1};void f;teamFull();begin(true)};
let CRD=null;{const _u4=update;update=function(dt){_u4(dt);if(P&&P.needCreate2&&LI&&!BT){P.needCreate2=0;if(D){CRD=D;D=null;rDlg()}P.needCreate=0;styleEditor("create")}if(CRD&&!STY&&!panel){D=CRD;CRD=null;D.name="Magnélia";D.ls[0]="Bienvenue à Magnélia, "+P.name+" ! Tu arrives devant la guilde la plus bruyante de Fiora.";rDlg()}}}

{const _wd=wxDraw;wxDraw=function(){if(STUDIO){const c=$("wx");if(c)c.getContext("2d").clearRect(0,0,c.width,c.height);return}_wd()}}
{const _pw=pickWeather;pickWeather=function(){if(STUDIO){WX.t=30;return}_pw()}}

/* ===== Zoom à la molette et rotation libre à la souris (création, tailleur, apparence) ===== */
{let drg=null;const inUI=e=>e.target.closest&&e.target.closest(".epanel,.erail,.ebar,.etop,input,button");
  window.addEventListener("pointerdown",e=>{if(!STY||inUI(e))return;drg={x:e.clientX,y:e.clientY};e.preventDefault()},true);
  window.addEventListener("pointermove",e=>{if(!STY||!drg)return;const dx=e.clientX-drg.x,dy=e.clientY-drg.y;drg={x:e.clientX,y:e.clientY};pl.ry+=dx*.012;STY.zy=clamp((STY.zy||1)-dy*.004,.25,1.9)},true);
  window.addEventListener("pointerup",()=>{drg=null},true);
  window.addEventListener("wheel",e=>{if(!STY||inUI(e))return;e.preventDefault();e.stopPropagation();STY.zd=clamp((STY.zd||3.2)*(e.deltaY>0?1.12:1/1.12),.7,6);if(STY.zd<1.6)STY.zy=Math.max(STY.zy||1,1.35+(1.6-STY.zd)*.35)},{capture:true,passive:false})}
