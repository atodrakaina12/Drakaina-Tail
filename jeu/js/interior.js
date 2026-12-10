/* ===== Intérieurs des bâtiments (avec petit chargement) ===== */
const HOUSES=[],ENTR=[];let INT=null,intM=null;const IX=20000;
const IKIND={maison:{n:"Maison",w:12,d:10,h:4.4},epicerie:{n:"Épicerie",w:15,d:12,h:4.8},tailleur:{n:"Boutique du tailleur",w:15,d:12,h:4.8},armurerie:{n:"Armurerie",w:15,d:12,h:5},
  taverne:{n:"Taverne",w:20,d:15,h:5.4},guilde:{n:"Hall de la guilde",w:34,d:26,h:10},cathedrale:{n:"Cathédrale",w:22,d:36,h:15},auberge:{n:"Hôtel",w:22,d:17,h:6},
  theatre:{n:"Théâtre",w:26,d:22,h:9},conseil:{n:"Salle du Conseil",w:28,d:20,h:9},chateau:{n:"Salle du trône",w:38,d:28,h:13},refuge:{n:"Refuge",w:11,d:9,h:4}};
function registerEntrances(){
  for(const hs of HOUSES){const fx=Math.sin(hs.ry),fz=Math.cos(hs.ry);ENTR.push({x:hs.x+fx*(hs.d/2+1.1),z:hs.z+fz*(hs.d/2+1.1),ox:fx,oz:fz,k:hs.role,town:hs.town,seed:Math.abs(Math.round(hs.x*7+hs.z*13))})}
  const sp={"Guilde Drakaina Tail":"guilde","Cathédrale Kardéa":"cathedrale","Hôtel d'Akaré":"auberge","Théâtre d'Onibra":"theatre","Conseil de la magie":"conseil","Château Mercuria":"chateau","Château royal d'Edoria":"chateau","Refuge":"refuge"};
  for(const s of SIGNS){const k=sp[s.t];if(!k)continue;let b=null,bd=1e9;for(const q of BX){const cx=(q[0]+q[2])/2,cz=(q[1]+q[3])/2,d=Math.hypot(cx-s.x,cz-s.z);if(d<bd){bd=d;b=q}}if(!b||bd>30)continue;
    const cx=(b[0]+b[2])/2,cz=(b[1]+b[3])/2;for(const[x,z,ox,oz]of[[cx,b[3]+1.3,0,1],[cx,b[1]-1.3,0,-1],[b[2]+1.3,cz,1,0],[b[0]-1.3,cz,-1,0]])if(!blocked(x,z,.6)&&ground(x,z)>0){ENTR.push({x,z,ox,oz,k,town:region(cx,cz),seed:Math.round(cx*3+cz),nm:s.t});break}}}
function roleName(e){return e.nm||IKIND[e.k].n+(e.k==="maison"?"":" · "+(TOWN[e.town]?TOWN[e.town].n.split(",")[0]:""))}
function doorNear(){if(INSIDE){const I=INT;if(Math.abs(pl.x-IX)<1.8&&pl.z>I.d/2-2.4){near={act:exitBuilding,lbl:"Sortir",n:"Sortir"};return true}
    let nd=2.6;for(const n of I.npcs){const d=Math.hypot(n.x-pl.x,n.z-pl.z);if(d<nd&&!n.mute){nd=d;near=n}}return true}
  let nd=2.2,b=null;for(const e of ENTR){if(Math.abs(e.x-pl.x)>3||Math.abs(e.z-pl.z)>3)continue;const d=Math.hypot(e.x-pl.x,e.z-pl.z);if(d<nd){nd=d;b=e}}
  if(b&&!near)near={act:()=>enterBuilding(b),lbl:"Entrer · "+roleName(b),n:"Porte"};return false}
function loadingFade(txt,mid){const f=$("fade");f.innerHTML='<div class="ldin"><b>'+esc(txt)+'</b><i></i></div>';f.classList.add("on");panel=true;setTimeout(()=>{mid();setTimeout(()=>{f.classList.remove("on");panel=false;setTimeout(()=>f.innerHTML="",400)},350)},650)}
function enterBuilding(e){if(BOAT.on)return;loadingFade("Chargement · "+roleName(e),()=>{buildInterior(e);INSIDE=true;INT.back={x:e.x+e.ox*.8,z:e.z+e.oz*.8,ry:Math.atan2(-e.ox,-e.oz)+Math.PI};
    pl.x=IX;pl.z=INT.d/2-2.2;placeFollowers();$("mm").style.visibility="hidden";lastReg="";pl.ry=0;cam.yaw=0;cam.pitch=.28;INT.cd=cam.dist;cam.dist=Math.min(cam.dist,6.5);eye=null;P.st.ints=(P.st.ints||0)+1;checkAch();
})}
function exitBuilding(){loadingFade("Retour à l'extérieur",()=>{const b=INT.back;INSIDE=false;$("mm").style.visibility="";pl.x=b.x;pl.z=b.z;pl.ry=b.ry;cam.yaw=b.ry;cam.dist=INT.cd||9;eye=null;placeFollowers();if(intM)gl.deleteBuffer(intM.b);intM=null;INT.npcs=[];streamTick(pl.x,pl.z,300)})}
function clearIntCollisions(){for(let i=Math.floor((IX-120)/BXS);i<=Math.floor((IX+120)/BXS);i++)for(let j=Math.floor(-120/BXS);j<=Math.floor(120/BXS);j++)BXG.delete(i*100000+j);
  for(let i=Math.floor((IX-120)/8);i<=Math.floor((IX+120)/8);i++)for(let j=-16;j<=16;j++)CGR.delete(ckk(i,j))}
function buildInterior(e){clearIntCollisions();const K=IKIND[e.k],w=K.w,d=K.d,h=K.h,g=new Geo(),X=w/2,Z=d/2,ss=seed;seed=e.seed%2147483646+1;
  const ed=e.town&&TOWN[e.town]&&TOWN[e.town].x>2600,grand=["guilde","cathedrale","chateau","conseil","theatre","auberge"].includes(e.k);
  const wall=ed?"#d8c8f0":grand?"#e8dcc8":["#efe3cf","#e8d8c0","#f2ece0","#e6cfb8"][srand()*4|0],wood="#7a4f2c",dark="#4a2e1a",floorC=grand?["#b8b0a4","#a8a094"]:["#9a6a3e","#8a5c34"];
  const B=(x,z,ww,dd,hh,c,y,coll,o)=>{box(g,T(Object.assign({x:IX+x,y:y||0,z},o||{})),ww,hh,dd,c);if(coll)addB(IX+x-ww/2,z-dd/2,IX+x+ww/2,z+dd/2)};
  // sol
  if(grand)for(let i=-X;i<X;i+=2)for(let j=-Z;j<Z;j+=2)box(g,T({x:IX+i+1,y:-.1,z:j+1}),2,.1,2,floorC[((i+j)/2&1)]);else for(let i=-X;i<X;i+=.9)box(g,T({x:IX+i+.45,y:-.1,z:0}),.88,.1,d,floorC[(Math.round(i/.9))&1]);
  // murs, lambris, plafond, poutres
  for(const[x,z,ww,dd]of[[0,-Z,w,.3],[-X,0,.3,d],[X,0,.3,d]])B(x,z,ww,dd,h,wall,0,true);B(-X/2-1.1,Z,X-1.1+.3,.3,h,wall,0,true);B(X/2+1.1,Z,X-1.1+.3,.3,h,wall,0,true);B(0,Z,2.4,.3,h-2.8,wall,2.8);
  for(const[x,z,ww,dd]of[[0,-Z+.17,w,.06],[-X+.17,0,.06,d],[X-.17,0,.06,d]])B(x,z,ww,dd,1.1,dark);
  B(0,0,w,d,.2,grand?"#d8ccb8":"#8a6a4a",h);if(!grand)for(let i=-X+1;i<X;i+=2.2)B(i,0,.3,d,.35,dark,h-.35);
  // porte et fenêtres
  B(0,Z-.05,2.6,.2,.25,dark,2.8);for(const sx of[-1.3,1.3])B(sx,Z-.05,.2,.2,2.8,dark);box(g,T({x:IX,y:0,z:Z+.1}),2.2,2.7,.1,"#2a1a10");
  for(let i=-X+2.5;i<X-1.5;i+=4.5){B(i,-Z+.2,1.6,.1,1.8,"#a8c8e0",h*.38,false,{w:-.9});B(i,-Z+.24,1.8,.08,.12,dark,h*.38+.85)}
  for(let j=-Z+2.5;j<Z-2.5;j+=5)for(const sx of[-1,1])B(sx*(X-.2),j,.1,1.6,1.8,"#a8c8e0",h*.38,false,{w:-.9});
  // éclairage
  const lamp=(x,z,y)=>{cyl(g,T({x:IX+x,y:y||h-1.2,z}),.04,.04,1.2,4,"#2a2a2a");sph(g,T({x:IX+x,y:(y||h-1.2)-.25,z,w:-1.8}),.28,"#ffd890",6,4)};
  for(let i=-X+3;i<X-1;i+=Math.max(5,w/4))for(let j=-Z+3;j<Z-1;j+=Math.max(5,d/3))lamp(i,j);
  const npcs=[];const NPC=(x,z,n,lk,o)=>{const q=Object.assign({id:"int_"+npcs.length,x:IX+x,z,n,look:lk,ry:0,parts:charParts(Object.assign({seed:n,name:n},lk))},o||{});npcs.push(q);addC(q.x,q.z,.6);return q};
  const table=(x,z,ww,dd)=>{B(x,z,ww,dd,.12,wood,.78,true);for(const sx of[-1,1])for(const sz of[-1,1])B(x+sx*(ww/2-.15),z+sz*(dd/2-.15),.12,.12,.78,dark)};
  const chair=(x,z)=>{B(x,z,.5,.5,.08,wood,.45);B(x,z+.22,.5,.06,.6,wood,.45);for(const sx of[-.2,.2])for(const sz of[-.2,.2])B(x+sx,z+sz,.06,.06,.45,dark)};
  const shelf=(x,z,ww,rot)=>{const o=rot?{ry:Math.PI/2}:{};B(x,z,rot?.5:ww,rot?ww:.5,2.6,dark,0,true,o);for(let k=0;k<4;k++){B(x,z,rot?.55:ww+.05,rot?ww+.05:.55,.06,wood,.4+k*.6);for(let q=0;q<5;q++){const u=-ww/2+.3+q*(ww-.6)/4;box(g,T({x:IX+x+(rot?0:u),y:.46+k*.6,z:z+(rot?u:0)}),.22,.3,.22,["#c0392b","#e8d070","#3f8a43","#3a6ad8","#d8a070"][(q+k)%5])}}};
  const fire=(x,z)=>{B(x,z,2.6,1,2.6,"#8a7e70",0,true);B(x,z+.45,1.4,.1,1.1,"#2a1a10",.2);sph(g,T({x:IX+x,y:.45,z:z+.4,w:-2}),.4,"#ff8a2a",6,3);B(x,z,3,1.2,.2,dark,2.6)};
  const rug=(x,z,ww,dd,c)=>B(x,z,ww,dd,.03,c,0);const plant=(x,z)=>{cyl(g,T({x:IX+x,y:0,z}),.3,.25,.5,8,"#a85a3a");sph(g,T({x:IX+x,y:.9,z,w:.2}),.45,"#3f8a43",6,4);addC(IX+x,z,.4)};
  const counter=(z,ww)=>{B(0,z,ww,.9,1.05,wood,0,true);B(0,z,ww+.2,1.05,.08,"#c8a070",1.05)};
  const keeper=(z,n,lk,o)=>NPC(0,z,n,lk,o);
  const look=(a,b,c,o)=>Object.assign({robe:a,robe2:b,hair:c},o||{}),tn=TOWN[e.town]?TOWN[e.town].n.split(",")[0]:"la ville";
  if(e.k==="maison"){B(-X+1.4,-Z+1.2,2.2,2.4,.55,"#e8e0d0",0,true);B(-X+1.4,-Z+.25,2.2,.2,1.1,wood);B(-X+1.4,-Z+1.7,2,1.2,.15,["#c0392b","#3a6ad8","#3f8a43"][srand()*3|0],.55);
    table(1,-.5,2,1.2);chair(1,.6);chair(1,-1.6);fire(X-2,-Z+.7);rug(0,1,4,2.6,"#8a3a3a");plant(-X+.6,Z-1);shelf(-X+.4,0,2.4,true);B(X-.5,2,1,1.6,2.2,dark,0,true);
    NPC(-1.5,1.5,["Habitante","Habitant"][srand()*2|0]+" de "+tn,look(["#3a6a9a","#9a4a3a","#4a7a4a","#8a6a9a"][srand()*4|0],"#3a2a1a",["#3a2418","#d8a050","#e8e8e8"][srand()*3|0]),{say:["Bienvenue chez moi ! Fais comme chez toi, mais essuie tes pieds.","On dit qu'il y a des lacrimas cachées un peu partout dans le royaume… Certaines brillent même la nuit.","Quand l'orage gronde, rien de tel qu'un bon feu de cheminée."]})}
  else if(e.k==="epicerie"){counter(-Z+2.6,6);shelf(-X+.4,-1,5,true);shelf(X-.4,-1,5,true);shelf(0,-Z+.5,7);for(let i=0;i<4;i++){const x=-4+i*2.6;B(x,2.5,1.4,1,.6,"#a8804a",0,true);for(let q=0;q<6;q++)sph(g,T({x:IX+x-.45+(q%3)*.45,y:.72,z:2.25+(q/3|0)*.45}),.18,["#c0392b","#e8a030","#8ac040","#e8d040"][i],5,3)}
    keeper(-Z+1.7,"Épicier",look("#e0a040","#8a5a20","#5a3a1a"),{shop:"food"})}
  else if(e.k==="tailleur"){counter(-Z+2.6,5);for(let i=0;i<5;i++){const x=-5+i*2.5,c=PAL.cloth[(i*3)%16];cyl(g,T({x:IX+x,y:0,z:1.5}),.25,.25,.1,8,dark);cyl(g,T({x:IX+x,y:.1,z:1.5}),.04,.04,1,4,dark);cyl(g,T({x:IX+x,y:1,z:1.5}),.3,.36,.7,8,c);sph(g,T({x:IX+x,y:1.85,z:1.5}),.14,"#e8dcc8",6,4);addC(IX+x,1.5,.4)}
    for(let i=0;i<6;i++)cyl(g,T({x:IX-X+.6,y:.2+i*.5,z:-3+i*.3,rx:Math.PI/2}),.18,.18,1.4,8,PAL.cloth[i*2+1]);B(X-.25,0,.1,2,2.4,"#c8e0f0",.3,false,{w:-.4});rug(0,1,6,3,"#6a3a8a");
    keeper(-Z+1.7,"Tailleur",look("#c04a8a","#7a2a5a","#e8c070"),{style:1})}
  else if(e.k==="armurerie"){counter(-Z+2.6,6);B(X-1.6,-Z+1.4,2.4,2,1.2,"#4a4a4a",0,true);sph(g,T({x:IX+X-1.6,y:1.25,z:-Z+1.4,w:-2}),.5,"#ff6a1a",6,3);B(-2,1.5,1,.6,.7,"#3a3a3a",0,true);
    for(let i=0;i<3;i++){const x=-X+.4,z=-3+i*2.5;B(x,z,.3,2,2,wood,0,true);for(let q=0;q<4;q++)box(g,T({x:IX+x+.2,y:.6,z:z-.7+q*.45,rz:.1}),.06,1.6,.12,"#b8c0c8")}
    for(let i=0;i<3;i++){const x=1+i*2.2;cyl(g,T({x:IX+x,y:0,z:2.5}),.06,.06,1.5,4,dark);box(g,T({x:IX+x,y:1,z:2.5}),.7,.8,.4,"#9aa0a8");sph(g,T({x:IX+x,y:1.75,z:2.5}),.2,"#9aa0a8",6,4);addC(IX+x,2.5,.45)}
    const tier=clamp(1+Math.floor(Math.hypot(e.x,e.z)/450),1,6);keeper(-Z+1.7,"Armurier",look("#6a4a3a","#3a2a1a","#222222"),{gear:tier})}
  else if(e.k==="taverne"||e.k==="auberge"){counter(-Z+2.6,8);for(let q=0;q<14;q++)box(g,T({x:IX-3.5+q*.5,y:1.13,z:-Z+2.6,w:q%3?0:-.5}),.12,.35,.12,["#3a8a4a","#8a3a2a","#d8a030"][q%3]);shelf(0,-Z+.5,8);fire(-X+.9,0+0,{});
    for(let i=0;i<3;i++)for(let j=0;j<2;j++){const x=-3+i*3.5,z=1+j*3.2;cyl(g,T({x:IX+x,y:0,z}),.12,.12,.75,6,dark);cyl(g,T({x:IX+x,y:.75,z}),.75,.75,.08,10,wood);addC(IX+x,z,.8);for(const a of[0,2.1,4.2]){cyl(g,T({x:IX+x+Math.cos(a)*1.1,y:0,z:z+Math.sin(a)*1.1}),.22,.22,.45,8,wood)}}
    for(let i=0;i<4;i++)cyl(g,T({x:IX+X-.8,y:0,z:-Z+1.5+i*1.1}),.45,.45,1.1,10,"#8a5a32");keeper(-Z+1.7,e.k==="auberge"?"Réceptionniste de l'hôtel":"Tavernier",look("#8a4fb0","#5a2f80","#5a3a1a"),{inn:1});
    NPC(-3,1.9,"Client fatigué",look("#4a6a4a","#2a3a2a","#3a2418"),{say:["Après une journée sur les routes, rien ne vaut une soupe chaude.","Tu as entendu ? Les tempêtes en mer sont de plus en plus violentes."]});NPC(4,4.1,"Voyageuse",look("#3a6a9a","#1a3a5a","#d8a050"),{say:["Je viens des îles du Couchant. Il faut un bon bateau pour traverser l'océan !"]})}
  else if(e.k==="guilde"){B(0,-Z+3,12,1.2,1.1,wood,0,true);B(0,-Z+3,12.4,1.4,.1,"#c8a070",1.1);for(let q=0;q<20;q++)box(g,T({x:IX-5+q*.5,y:1.2,z:-Z+3,w:-.4}),.12,.35,.12,["#3a8a4a","#8a3a2a","#d8a030"][q%3]);
    for(let i=0;i<2;i++)for(let j=0;j<3;j++){const x=-9+i*18,z=-3+j*5;table(x,z,6,1.6);for(let q=0;q<4;q++){chair(x-2.2+q*1.5,z-1.2);chair(x-2.2+q*1.5,z+1.2)}}
    B(X-.3,-2,.2,6,3.5,"#8a5a32",1.2,false);for(let q=0;q<10;q++)box(g,T({x:IX+X-.45,y:1.6+(q%3)*.9,z:-4.5+(q/3|0)*1.5+(q%2)*.3,w:-.25}),.05,.7,.55,"#f4ecd8");
    for(const sx of[-1,1])for(let j=-1;j<=1;j++){cyl(g,T({x:IX+sx*(X-4),y:0,z:j*7}),.6,.6,h,10,"#c8b8a0");addC(IX+sx*(X-4),j*7,.7)}
    for(const sx of[-1,1]){B(sx*(X-1.7),0,3,d-2,.3,wood,h*.55);B(sx*(X-3.2),0,.1,d-2,1,dark,h*.55+.3)}for(let i=0;i<4;i++){B(-X*.6+i*X*.4,-Z+.2,1.8,.1,4,"#a81e2a",h-5);B(-X*.6+i*X*.4,-Z+.25,.8,.06,.8,"#ffd84a",h-3.4)}
    fire(0,-Z+.7);rug(0,4,6,12,"#8a2a2a");keeper(-Z+2,"Barman de la guilde",look("#3a3a3a","#1a1a1a","#8a5a32"),{say:["Bienvenue au hall ! Les missions sont affichées sur le tableau à droite.","Une boisson ? Va voir l'épicerie de la ville, moi je ne sers que les habitués !"]});
    NPC(-9,-4.4,"Mage bagarreur",look("#c0392b","#8a1f1a","#e86a2a"),{say:["Hé, toi ! Un jour on se battra, et je gagnerai !"]});NPC(9,1.4,"Mage studieuse",look("#3a6ad8","#1a3a8a","#3a2418"),{say:["Je lis tout sur la magie des lacrimas. Il en existe de toutes les couleurs."]})}
  else if(e.k==="cathedrale"){for(let j=-Z+8;j<Z-4;j+=2.4)for(const sx of[-1,1]){B(sx*4.5,j,6,.5,.5,wood,0,true);B(sx*4.5,j+.3,6,.1,.9,wood,.5)}B(0,-Z+3,5,2.4,1.2,"#e8e0d0",0,true);B(0,-Z+3,5.4,2.8,.1,"#ffd84a",1.2);rug(0,0,3,d-4,"#a81e2a");
    for(let i=0;i<5;i++){const c=["#c0392b","#3a6ad8","#ffd84a","#3f8a43","#8a4ad8"][i];B(-X+.25,-Z+5+i*6,.1,2,6,c,3,false,{w:-1});B(X-.25,-Z+5+i*6,.1,2,6,c,3,false,{w:-1})}
    for(const sx of[-1,1])for(let j=-Z+4;j<Z-2;j+=6){cyl(g,T({x:IX+sx*(X-3),y:0,z:j}),.7,.7,h,10,"#d8d0c0");addC(IX+sx*(X-3),j,.8)}for(let i=0;i<8;i++)sph(g,T({x:IX-2+i*.6,y:1.4,z:-Z+3,w:-2}),.08,"#ffd890",4,2);
    keeper(-Z+5,"Prêtresse",look("#f2efe8","#c9a24a","#e8e8e8"),{say:["Que la lumière veille sur toi, voyageur.","Cette cathédrale a été bâtie il y a quatre siècles, en l'honneur des premiers mages."]})}
  else if(e.k==="theatre"){B(0,-Z+3,w-4,5,1.2,wood,0,true);B(0,-Z+.4,w-2,.2,h-1,"#a81e2a");for(const sx of[-1,1])B(sx*(X-2),-Z+3,1.5,5.4,h-1,"#8a1a22");for(let r=0;r<5;r++)for(let i=0;i<8;i++)chair(-7+i*2,2+r*1.8);
    keeper(-Z+6,"Directeur du théâtre",look("#3a2a5a","#1a1030","#e8e8e8",{hat:"#1a1030"}),{say:["La prochaine représentation raconte la légende du dragon de feu. Ne la manque pas !"]})}
  else if(e.k==="conseil"||e.k==="chateau"){const th=e.k==="chateau";rug(0,0,4,d-2,"#a81e2a");if(th){B(0,-Z+2.5,6,3,.8,"#c8b8a0",0,true);B(0,-Z+2,1.8,1.2,1,"#c9a24a",.8,true);B(0,-Z+1.5,1.8,.3,3,"#c9a24a",.8)}else{table(0,-2,10,3);for(let i=0;i<6;i++){chair(-4+i*1.6,-4);chair(-4+i*1.6,0)}}
    for(const sx of[-1,1])for(let j=-Z+3;j<Z-2;j+=5){cyl(g,T({x:IX+sx*(X-3),y:0,z:j}),.8,.8,h,10,"#e0d8c8");addC(IX+sx*(X-3),j,.9);B(sx*(X-.3),j+2.5,.1,1.6,4,"#2a4a9a",h-6)}
    keeper(th?-Z+4.5:-Z+1.6,th?"Garde royal":"Mage du Conseil",look(th?"#8a8a9a":"#eeeeee",th?"#4a4a5a":"#888888","#3a2418",th?{helm:"#8a8a9a"}:{}),{say:th?["Sa Majesté reçoit les héros qui ont servi le royaume. Reviens quand ta légende sera écrite.","Le château est sûr. Aucune tempête ne traverse ces murs."]:["Le Conseil surveille toutes les guildes du royaume. Sois prudent dans tes missions."]})}
  else if(e.k==="refuge"){for(let i=0;i<3;i++){B(-X+1.2,-Z+1.5+i*2.3,2,1,.5,"#8a6a4a",0,true);B(-X+1.2,-Z+1.5+i*2.3,1.8,.9,.1,"#c0392b",.5)}fire(X-1.6,-Z+.7);B(2,2,1,1,1,"#a8804a",0,true);
    keeper(1,"Gardien du refuge",look("#7a5a3a","#4a3a2a","#dddddd",{hat:"#4a3a2a"}),{say:["Il fait un froid de loup dehors ! Reste au chaud aussi longtemps qu'il le faut."]})}
  seed=ss;if(intM)gl.deleteBuffer(intM.b);intM=upload(g);INT={k:e.k,w,d,h,npcs,name:roleName(e)};}
function drawInterior(sp){if(!INSIDE||!INT)return;if(!sp)drawMesh(intM,ID);for(const n of INT.npcs){n.ry=Math.hypot(n.x-pl.x,n.z-pl.z)<4?Math.atan2(-(pl.x-n.x),-(pl.z-n.z)):n.ry;drawChar(n.parts,n.x,0,n.z,n.ry,1,0,null,0,sp)}}
function intCam(e,tg){if(!INSIDE||!INT)return e;const X=IX,m=.45;e[0]=clamp(e[0],X-INT.w/2+m,X+INT.w/2-m);e[2]=clamp(e[2],-INT.d/2+m,INT.d/2-m);e[1]=clamp(e[1],.6,INT.h-.5);return e}
