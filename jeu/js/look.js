/* ===== Personnalisation complète du personnage ===== */
const LOOKDEF={skin:"#f0c8a8",face:"ovale",hair:"pics",hairC:"#141018",eyes:"normaux",eyeC:"#3a2418",brows:"normal",nose:"aucun",mouth:"aucun",mark:"aucun",
  build:"normale",chest:"plate",outfit:"manteau",c1:"#17131b",c2:"#9a1a2a",c3:"#c9a24a",acc:"aucun",arms:"manches",legs:"pantalon",lc:"#1c1820",shoes:"bottes",hat:"aucun"};
const PAL={skin:["#fde0c8","#f0c8a8","#e0b088","#c89068","#a06a48","#7a4a30","#5a3420"],
  hair:["#141018","#3a2418","#6a3a1a","#a8642a","#d8a050","#f0d890","#e8e8e8","#9a9aa8","#c0303a","#e86a2a","#3a6ad8","#4ac0c0","#8a4ad8","#e870b0","#3a8a4a"],
  eye:["#3a2418","#1a1018","#3a6ad8","#2a9a6a","#8a4ad8","#d8a020","#c0303a","#9ab0c0"],
  cloth:["#17131b","#2a2a3a","#f2efe8","#9a1a2a","#c0392b","#e86a2a","#c9a24a","#3a6a2a","#2f8f7a","#2a5a9a","#3a3a8a","#6a3a8a","#c04a8a","#6b4a2a","#8a8a8a","#d8c8a0"]};
const CAT=[
  ["hair","Coiffure",{pics:["En pics",0],court:["Courte",0],meche:["Mèche de côté",400],milong:["Mi-longue",500],long:["Longue",700],queue:["Queue de cheval",600],chignon:["Chignon",600],tresses:["Tresses",900],couettes:["Couettes",800],boucles:["Bouclée",800],crete:["Crête",700],sauvage:["Sauvage",1000],rase:["Rasée",200]}],
  ["face","Visage",{ovale:["Ovale",0],rond:["Rond",0],carre:["Carré",0]}],
  ["eyes","Yeux",{normaux:["Normaux",0],grands:["Grands",0],fins:["Fins",0],souriants:["Souriants",0],percants:["Perçants",0]}],
  ["brows","Sourcils",{normal:["Normaux",0],epais:["Épais",0],fins:["Fins",0],fronces:["Froncés",0]}],
  ["nose","Nez",{aucun:["Discret",0],petit:["Petit",0],pointu:["Pointu",0],rond:["Rond",0]}],
  ["mouth","Bouche",{aucun:["Discrète",0],neutre:["Neutre",0],sourire:["Sourire",0],grand:["Grand sourire",0],moue:["Moue",0]}],
  ["mark","Marques",{aucun:["Aucune",0],cicatrice:["Cicatrice",150],rousseur:["Taches de rousseur",0],guilde:["Marque de guilde",300],peinture:["Peinture de guerre",250]}],
  ["build","Torse",{mince:["Mince",0],normale:["Normal",0],athletique:["Athlétique",0]}],
  ["chest","Poitrine",{plate:["Plate",0],legere:["Légère",0],marquee:["Marquée",0]}],
  ["outfit","Tenue",{manteau:["Manteau de mage",0],tunique:["Tunique de voyage",0],veste:["Veste ajustée",800],robe:["Robe de mage",1200],armure:["Armure légère",2500],kimono:["Kimono",1800],debardeur:["Débardeur",300],fourrure:["Manteau de fourrure",2200],pirate:["Tenue de pirate",2000],uniforme:["Uniforme de guilde",1500],toge:["Toge céleste",3500],combat:["Tenue de combat",1600]}],
  ["acc","Accessoire",{aucun:["Aucun",0],echarpe:["Écharpe",250],cape:["Cape",900],plastron:["Plastron",1100],sangle:["Sangle croisée",300],medaillon:["Médaillon lacrima",1500],col:["Col de fourrure",700]}],
  ["arms","Bras",{manches:["Manches longues",0],courtes:["Manches courtes",0],nues:["Bras nus",0],gants:["Gants",350],brassards:["Brassards dorés",900],bandages:["Bandages",200]}],
  ["legs","Jambes",{pantalon:["Pantalon",0],short:["Short",200],jupe:["Jupe",400],bouffant:["Pantalon bouffant",500],armure:["Jambières d'armure",1400],collant:["Collant",300]}],
  ["shoes","Chaussures",{bottes:["Bottes",0],hautes:["Bottes hautes",500],sandales:["Sandales",150],chaussures:["Chaussures de ville",300]}],
  ["hat","Chapeau",{aucun:["Aucun",0],mage:["Chapeau de mage",700],bandeau:["Bandeau",150],fleurs:["Couronne de fleurs",400],bonnet:["Bonnet",200],couronne:["Couronne",5000]}]];
const COLS=[["skin","Peau","skin"],["hairC","Cheveux","hair"],["eyeC","Yeux","eye"],["c1","Tenue","cloth"],["c2","Tenue (2e)","cloth"],["c3","Bordures","cloth"],["lc","Jambes","cloth"]];
function curLook(){return Object.assign({},LOOKDEF,P&&P.look||{})}
function owns(cat,id){const c=CAT.find(c=>c[0]===cat);return !c||c[2][id][1]===0||(P.own||[]).includes(cat+":"+id)}
const dkc=(c,k)=>hex(c).map(v=>v*k);
heroModel=function(Lk){const L=Lk||curLook(),S=L.skin,C1=L.c1,C2=L.c2,C3=L.c3,HC=L.hairC,wb={mince:.88,normale:1,athletique:1.14}[L.build]||1,s={ap:[.42*wb,1.42],lp:[.16,.95]},b=new Geo();
  const longSkirt=["manteau","robe","fourrure","pirate","toge"].includes(L.outfit);
  // jambes en jupe / bas du corps
  if(L.legs==="jupe")cyl(b,T({y:.55}),.42,.33,.42,10,L.lc);
  // torse
  cyl(b,T({y:.88}),.31*wb,.34*wb,.26,10,C1);cyl(b,T({y:1.1}),.34*wb,.39*wb,.42,10,L.outfit==="debardeur"?C1:C1);
  for(const sx of[-1,1])sph(b,T({x:sx*.36*wb,y:1.45}),.14,L.outfit==="debardeur"?S:C1,7,4);
  if(L.chest!=="plate"){const r=L.chest==="legere"?.1:.135;for(const sx of[-1,1])sph(b,T({x:sx*.12*wb,y:1.25,z:-.27*wb,sz:.8}),r,C1,7,4)}
  const O=L.outfit;
  if(O==="manteau"||O==="fourrure"||O==="pirate"){cyl(b,T({y:.33}),.54,.34,.7,10,C1);cyl(b,T({y:.31}),.56,.55,.07,10,C3);for(const sx of[-1,1]){box(b,T({x:sx*.1,y:.35,z:-.44,rx:-.22}),.06,.68,.03,C3);box(b,T({x:sx*.36,y:.36,z:-.28,ry:sx*.6,rx:-.2}),.05,.6,.03,C3)}
    box(b,T({y:.94}),.74*wb,.18,.56,C2);box(b,T({x:.34,y:.38,z:-.08,rz:.12}),.14,.58,.34,C2);cyl(b,T({y:1.02}),.37*wb,.37*wb,.09,10,"#3a2418");cyl(b,T({y:1.06,z:-.37,rx:Math.PI/2}),.09,.09,.04,8,C3);
    box(b,T({y:1.2,z:-.37}),.05,.3,.03,C3);for(const sx of[-1,1])box(b,T({x:sx*.16,y:1.15,z:-.35,rz:sx*.35}),.04,.36,.03,C3);
    box(b,T({y:.22,z:.33}),.86,1.32,.05,C1);box(b,T({y:.26,z:.3}),.8,1.26,.03,C2);
    if(O==="manteau")for(let i=0;i<7;i++){const a=Math.PI*(.12+i*.127),x=Math.cos(a)*.27,z=Math.sin(a)*.24+.02;box(b,T({x:x*1.15,y:1.5,z:z*1.1,ry:-a+Math.PI/2,rx:.25}),.15,.22,.05,C1);box(b,T({x:x*1.18,y:1.71,z:z*1.14,ry:-a+Math.PI/2}),.16,.035,.06,C3)}
    if(O==="fourrure")for(let i=0;i<12;i++){const a=i/12*6.28;sph(b,T({x:Math.cos(a)*.3,y:1.52,z:Math.sin(a)*.27}),.13,C3,5,3)}
    if(O==="pirate"){for(const sx of[-1,1])box(b,T({x:sx*.2,y:1.18,z:-.36,rz:sx*.5}),.18,.4,.03,C3);for(let i=0;i<4;i++)sph(b,T({x:.07,y:1.0+i*.13,z:-.38}),.03,"#ffd84a",4,2)}}
  else if(O==="robe"||O==="toge"){cyl(b,T({y:.06}),.62,.36,.98,12,C1);cyl(b,T({y:.05}),.63,.62,.08,12,C3);box(b,T({y:.94}),.74*wb,.14,.56,C2);if(O==="robe")sph(b,T({y:1.62,z:.22,sy:.8,sz:.6}),.3,C2,7,4);
    if(O==="toge"){box(b,T({x:-.05,y:.9,z:-.36,rz:.55}),.22,.75,.04,C2);for(const sx of[-1,1])sph(b,T({x:sx*.36*wb,y:1.47,w:-.4}),.06,C3,5,3)}}
  else if(O==="tunique"){cyl(b,T({y:.52}),.46,.35,.48,10,C1);cyl(b,T({y:.94}),.35*wb,.35*wb,.1,10,C3);box(b,T({y:1.25,z:-.37}),.14,.25,.03,C2)}
  else if(O==="veste"){box(b,T({y:.95,z:-.33}),.22,.55,.06,C2);for(const sx of[-1,1])box(b,T({x:sx*.14,y:1.2,z:-.36,rz:sx*.4}),.08,.32,.03,C3);cyl(b,T({y:.74}),.4,.34,.18,10,C1)}
  else if(O==="armure"){box(b,T({y:1.0,z:-.32}),.5*wb,.5,.12,C1);for(const sx of[-1,1]){sph(b,T({x:sx*.42*wb,y:1.5,sy:.7}),.22,C1,8,4);cyl(b,T({x:sx*.42*wb,y:1.42}),.24,.24,.04,8,C3)}for(let i=-2;i<=2;i++)box(b,T({x:i*.15,y:.6,z:-.3,rx:-.15}),.14,.32,.06,C1);cyl(b,T({y:.9}),.36*wb,.36*wb,.1,10,C2)}
  else if(O==="kimono"){cyl(b,T({y:.25}),.5,.36,.65,10,C1);cyl(b,T({y:.88}),.38*wb,.38*wb,.24,10,C2);for(const sx of[-1,1])box(b,T({x:sx*.1,y:1.25,z:-.36,rz:sx*.45}),.07,.42,.03,C3)}
  else if(O==="debardeur"){cyl(b,T({y:.88}),.33*wb,.33*wb,.08,10,C2)}
  else if(O==="uniforme"){for(const sx of[-1,1])box(b,T({x:0,y:1.2,z:-.36,rz:sx*.6}),.07,.7,.03,C3);box(b,T({x:-.15,y:1.3,z:-.385}),.12,.12,.02,C2);cyl(b,T({y:.88}),.35*wb,.35*wb,.1,10,C3);cyl(b,T({y:.66}),.4,.34,.24,10,C1)}
  else if(O==="combat"){for(let i=0;i<3;i++)box(b,T({y:.95+i*.18,z:-.36}),.5*wb,.04,.03,C2);cyl(b,T({y:.88}),.34*wb,.34*wb,.08,10,C3)}
  // accessoires
  const A=L.acc;if(A==="echarpe"){cyl(b,T({y:1.47}),.24,.24,.14,10,C2);box(b,T({x:.12,y:1.05,z:-.3,rz:-.1}),.12,.42,.04,C2)}
  if(A==="cape"){box(b,T({y:.3,z:.34,rx:.08}),.84,1.2,.04,C2);for(const sx of[-1,1])sph(b,T({x:sx*.22,y:1.47,z:-.2}),.05,C3,4,2)}
  if(A==="plastron")box(b,T({y:1.05,z:-.34}),.46*wb,.42,.06,C3);if(A==="sangle")box(b,T({y:1.15,z:-.37,rz:.65}),.07,.8,.03,"#5a3a20");
  if(A==="medaillon"){cyl(b,T({y:1.43}),.18,.18,.03,10,C3);sph(b,T({y:1.24,z:-.38,w:-1.2}),.06,"#7fe8ff",6,3)}if(A==="col")for(let i=0;i<10;i++){const a=i/10*6.28;sph(b,T({x:Math.cos(a)*.28,y:1.5,z:Math.sin(a)*.25}),.11,"#e8dcc0",5,3)}
  // tête
  const hs={ovale:[1,1.05,1],rond:[1.07,.97,1.03],carre:[1.08,1,1]}[L.face]||[1,1,1];
  cyl(b,T({y:1.52}),.1,.1,.14,6,S);sph(b,T({y:1.76,sx:hs[0],sy:hs[1],sz:hs[2]}),.24,S,L.face==="carre"?6:9,L.face==="carre"?4:6);
  const fz=-.215*hs[2],ec="#1a1018",ey=1.77;
  for(const sx of[-1,1]){const x=sx*.085;
    if(L.eyes==="normaux")box(b,T({x,y:ey,z:fz}),.075,.035,.03,L.eyeC);
    else if(L.eyes==="grands"){box(b,T({x,y:ey-.02,z:fz}),.085,.075,.02,"#ffffff");box(b,T({x,y:ey-.02,z:fz-.008}),.05,.065,.02,L.eyeC);box(b,T({x:x+.012,y:ey+.02,z:fz-.014,w:-1}),.016,.016,.01,"#ffffff")}
    else if(L.eyes==="fins")box(b,T({x,y:ey,z:fz}),.09,.02,.03,L.eyeC);
    else if(L.eyes==="souriants"){box(b,T({x:x-.02,y:ey,z:fz,rz:.5}),.05,.016,.03,ec);box(b,T({x:x+.02,y:ey,z:fz,rz:-.5}),.05,.016,.03,ec)}
    else{box(b,T({x,y:ey,z:fz,rz:sx*.3}),.08,.03,.03,L.eyeC);box(b,T({x,y:ey+.012,z:fz-.005,rz:sx*.3}),.085,.01,.02,ec)}
    const bw={normal:[.09,.022,.25],epais:[.1,.04,.2],fins:[.09,.012,.2],fronces:[.1,.03,-.35]}[L.brows]||[.09,.022,.25];box(b,T({x,y:1.825,z:fz,rz:-sx*bw[2]}),bw[0],bw[1],.03,HC)}
  if(L.nose==="petit")box(b,T({y:1.72,z:fz-.01}),.03,.04,.03,dkc(S,.88));else if(L.nose==="pointu")cyl(b,T({y:1.71,z:fz-.005,rx:-Math.PI/2}),.03,0,.07,4,dkc(S,.9));else if(L.nose==="rond")sph(b,T({y:1.715,z:fz-.01}),.035,dkc(S,.9),5,3);
  const mc="#7a2a2a";if(L.mouth==="neutre")box(b,T({y:1.655,z:fz+.01}),.07,.014,.03,mc);else if(L.mouth==="sourire"){box(b,T({x:-.025,y:1.66,z:fz+.01,rz:-.35}),.045,.014,.03,mc);box(b,T({x:.025,y:1.66,z:fz+.01,rz:.35}),.045,.014,.03,mc)}
  else if(L.mouth==="grand"){box(b,T({y:1.65,z:fz+.008}),.1,.04,.03,"#5a1a1a");box(b,T({y:1.662,z:fz+.004}),.09,.012,.03,"#ffffff")}else if(L.mouth==="moue")sph(b,T({y:1.655,z:fz+.01,sz:.5}),.022,mc,5,3);
  if(L.mark==="cicatrice")box(b,T({x:.085,y:1.78,z:fz-.012,rz:.25}),.016,.16,.02,"#c86a6a");if(L.mark==="rousseur")for(let i=0;i<6;i++)box(b,T({x:(i<3?-1:1)*(.06+(i%3)*.025),y:1.735-(i%2)*.012,z:fz-.003}),.012,.012,.02,"#a8603a");
  if(L.mark==="guilde")box(b,T({x:.14,y:1.72,z:fz+.04,ry:-.5}),.06,.06,.02,"#c0303a");if(L.mark==="peinture")for(const sx of[-1,1])box(b,T({x:sx*.12,y:1.74,z:fz+.02,ry:sx*.4}),.07,.025,.02,"#3a6ad8");
  // cheveux
  const H=L.hair,cap=(sy)=>sph(b,T({y:1.86,z:.03,sy:sy||.78}),.27,HC,9,5);
  if(H==="pics"){cap();for(let i=0;i<11;i++){const a=i/11*6.2832+.3,back=Math.max(0,Math.sin(a));const x=Math.cos(a)*.17,z=Math.sin(a)*.17+.04;cyl(b,T({x,y:1.88,z,rz:-Math.cos(a)*(.9+back*.4),rx:Math.sin(a)*(.8+back*.6)}),.09,0,.42+back*.18,5,HC)}
    for(const[x,r]of[[-.12,.25],[0,0],[.12,-.25],[-.06,.1],[.07,-.1]])cyl(b,T({x,y:1.98,z:-.16,rx:-2.5,rz:r}),.065,0,.24,5,HC);cyl(b,T({y:2,z:.02,rx:.3}),.1,0,.5,5,HC)}
  else if(H==="rase")sph(b,T({y:1.82,z:.02,sy:.72}),.255,HC,9,5);
  else if(H==="crete"){sph(b,T({y:1.82,z:.02,sy:.7}),.252,dkc(S,.85),9,5);for(let i=0;i<6;i++)cyl(b,T({y:1.95,z:-.15+i*.07,rx:-.2+i*.12}),.05,0,.28,4,HC)}
  else{cap();for(const sx of[-1,1])box(b,T({x:sx*.22,y:1.62,z:.02}),.06,.24,.22,HC);
    if(H==="court")for(let i=0;i<5;i++)sph(b,T({x:-.12+i*.06,y:1.96,z:-.17}),.07,HC,5,3);
    if(H==="meche"){box(b,T({x:-.05,y:1.86,z:-.2,rz:.5}),.32,.1,.1,HC);box(b,T({x:-.18,y:1.74,z:-.18,rz:.2}),.08,.22,.08,HC)}
    if(H==="milong"||H==="long"){box(b,T({y:H==="long"?1.0:1.42,z:.17}),.48,H==="long"?.9:.45,.14,HC);for(const sx of[-1,1])box(b,T({x:sx*.24,y:H==="long"?1.22:1.5,z:-.02}),.07,H==="long"?.55:.3,.2,HC);box(b,T({y:1.9,z:-.2}),.4,.08,.08,HC)}
    if(H==="queue"){sph(b,T({y:1.8,z:.26}),.07,C2,5,3);cyl(b,T({y:1.78,z:.3,rx:2.7}),.1,.04,.75,6,HC)}
    if(H==="chignon"){sph(b,T({y:2.05,z:.12}),.14,HC,7,4);cyl(b,T({y:2.0,z:.2,rx:.9}),.015,.015,.35,4,C3)}
    if(H==="tresses")for(const sx of[-1,1])for(let i=0;i<7;i++)sph(b,T({x:sx*.2,y:1.6-i*.09,z:-.05-Math.min(i,3)*.04}),.055,HC,5,3);
    if(H==="couettes")for(const sx of[-1,1]){sph(b,T({x:sx*.27,y:1.85,z:.05}),.06,C2,5,3);cyl(b,T({x:sx*.3,y:1.82,z:.05,rz:sx*2.6}),.1,.03,.6,6,HC)}
    if(H==="boucles")for(let i=0;i<16;i++){const a=i/16*6.28;sph(b,T({x:Math.cos(a)*.24,y:1.8+Math.sin(i*1.7)*.08,z:Math.sin(a)*.24+.03}),.09,HC,5,3)}
    if(H==="sauvage"){for(let i=0;i<9;i++){const a=Math.PI*(1.1+i*.1);cyl(b,T({x:Math.cos(a)*.15,y:1.9,z:.1,rx:1.9+Math.sin(i)*.2,rz:Math.cos(a)*.6}),.09,0,.6,5,HC)}box(b,T({y:1.9,z:-.2}),.42,.1,.08,HC)}}
  // chapeaux
  if(L.hat==="mage"){cyl(b,T({y:1.95}),.45,.45,.04,12,C1);cyl(b,T({y:1.98,rx:-.12}),.26,0,.62,10,C1);cyl(b,T({y:1.98}),.27,.27,.07,10,C3)}
  if(L.hat==="bandeau")cyl(b,T({y:1.86}),.265,.265,.06,10,C2);if(L.hat==="bonnet")sph(b,T({y:1.9,sy:.85}),.28,C2,8,4);
  if(L.hat==="fleurs")for(let i=0;i<10;i++){const a=i/10*6.28;sph(b,T({x:Math.cos(a)*.24,y:1.93,z:Math.sin(a)*.24}),.045,["#ff8ad8","#ffffff","#ffd84a"][i%3],4,2)}
  if(L.hat==="couronne"){cyl(b,T({y:1.95}),.22,.22,.1,10,"#ffd84a");for(let i=0;i<6;i++){const a=i/6*6.28;cyl(b,T({x:Math.cos(a)*.21,y:2.04,z:Math.sin(a)*.21}),.04,0,.12,4,"#ffd84a")}sph(b,T({y:2.0,z:-.22,w:-1}),.035,"#ff4a6a",4,2)}
  s.body=upload(b);
  // bras
  const arm=right=>{const g=new Geo(),sl=L.arms,up=sl==="nues"?S:C1,lo=sl==="manches"||sl==="gants"||sl==="brassards"?C1:S;const wide=L.outfit==="kimono"||L.outfit==="robe";
    cyl(g,T({y:-.3}),.08,.09,.3,7,up);cyl(g,T({y:-.59}),wide?.16:.09,wide?.12:.1,.3,7,lo);sph(g,T({y:-.65}),.085,sl==="gants"?"#2a2020":S,6,4);
    if(sl==="brassards")cyl(g,T({y:-.56}),.11,.11,.2,7,C3);if(sl==="bandages")for(let i=0;i<3;i++)cyl(g,T({y:-.56+i*.08}),.1,.1,.03,7,"#f0ece0");
    if(sl==="manches"&&L.outfit==="manteau")cyl(g,T({y:-.34}),.105,.105,.05,7,C3);
    if(right&&L.mark==="guilde"){box(g,T({x:.08,y:-.2}),.02,.13,.1,"#b01a2a")}return upload(g)};s.arm=arm(false);s.armR=arm(true);
  // jambes
  const leg=new Geo(),lg=L.legs,sk=lg==="short"||lg==="jupe"?S:L.lc;
  if(lg==="bouffant")cyl(leg,T({y:-.62}),.22,.17,.62,8,L.lc);else if(lg==="collant")cyl(leg,T({y:-.62}),.15,.12,.62,8,L.lc);else{cyl(leg,T({y:-.62}),.17,.14,.62,8,sk);if(lg==="short")cyl(leg,T({y:-.3}),.18,.17,.3,8,L.lc)}
  if(lg==="armure"){cyl(leg,T({y:-.62}),.18,.15,.62,8,L.lc);box(leg,T({y:-.55,z:-.12}),.18,.3,.05,C3)}
  const sh=L.shoes,shc=sh==="sandales"?"#8a5a32":sh==="chaussures"?"#2a1a12":"#2a1c16";
  if(sh==="hautes")cyl(leg,T({y:-.95}),.15,.16,.5,8,shc);else if(sh==="sandales"){cyl(leg,T({y:-.95}),.13,.14,.33,8,S);box(leg,T({y:-.95,z:-.08}),.2,.05,.34,shc)}else cyl(leg,T({y:-.95}),.14,.15,.36,8,shc);
  if(sh!=="sandales")box(leg,T({y:-.95,z:-.1}),.22,.13,.36,shc);if(sh==="bottes"){cyl(leg,T({y:-.74}),.155,.155,.04,8,C3);cyl(leg,T({y:-.86}),.152,.152,.03,8,C3)}
  s.leg=upload(leg);return s};
function rebuildHero(){if(!gl||!P)return;const old=heroParts;heroParts=heroModel();if(old)for(const k of["body","arm","armR","leg"])if(old[k]&&old[k].b)gl.deleteBuffer(old[k].b)}

/* --- éditeur d'apparence (boutique du tailleur ou menu) --- */
let STY=null;
function styleEditor(mode,n){if(!P.look)P.look=Object.assign({},LOOKDEF);P.own=P.own||[];STY={mode,n,cat:"hair",orig:JSON.stringify(P.look),ry0:pl.ry};if(n)pl.ry=Math.atan2(-(pl.x-n.x),-(pl.z-n.z));eye=null;panel=true;clearInput();
  let ov=$("styv");if(!ov){ov=document.createElement("div");ov.id="styv";ov.className="styv";document.body.appendChild(ov)}ov.classList.add("on");hideWorldUI(true);rSty()}
function rSty(){const ov=$("styv"),L=P.look,shop=STY.mode==="shop",cat=CAT.find(c=>c[0]===STY.cat);
  let h='<div class="sty"><h3>'+(shop?"Boutique du tailleur":"Apparence")+'</h3><p class="muted">'+(shop?"Essaie tout gratuitement, ne paie que ce que tu gardes. Tu as <b>"+fmt(P.jw)+" J</b>.":"Choisis parmi ce que tu possèdes. Les tailleurs des villes vendent d'autres styles.")+'</p><div class="scats">'+
    CAT.map(c=>'<button class="'+(c[0]===STY.cat?"on":"")+'" data-c="'+c[0]+'">'+c[1]+"</button>").join("")+'<button class="'+(STY.cat==="col"?"on":"")+'" data-c="col">Couleurs</button></div><div class="sopts">';
  if(STY.cat==="col")h+=COLS.map(c=>'<div class="pal"><span>'+c[1]+'</span>'+PAL[c[2]].map(v=>'<i data-k="'+c[0]+'" data-v="'+v+'" style="background:'+v+'" class="'+(L[c[0]]===v?"on":"")+'"></i>').join("")+"</div>").join("");
  else h+=Object.entries(cat[2]).map(([id,o])=>{const own=owns(cat[0],id),cur=L[cat[0]]===id;return'<button class="sop'+(cur?" on":"")+(own?"":" lock")+'" data-k="'+cat[0]+'" data-v="'+id+'"><b>'+o[0]+"</b><small>"+(own?(cur?"Porté":"Possédé"):shop?fmt(o[1])+" J":"À acheter chez un tailleur")+"</small></button>"}).join("");
  const cost=styleCost();h+='</div><div class="srot"><button class="ghost" data-r="-1">⟲ Tourner</button><button class="ghost" data-r="1">Tourner ⟳</button></div><div class="prow">'+
    (shop&&cost?'<button class="cta" id="styBuy">Acheter et garder ('+fmt(cost)+' J)</button>':'<button class="cta" id="styOk">Valider</button>')+'<button class="ghost" id="styNo">Annuler</button></div></div>';
  ov.innerHTML=h;
  ov.querySelectorAll("[data-c]").forEach(e=>e.onclick=()=>{STY.cat=e.dataset.c;click();rSty()});
  ov.querySelectorAll("[data-k]").forEach(e=>e.onclick=()=>{const k=e.dataset.k,v=e.dataset.v;if(!shop&&k!=="skin"&&!COLS.some(c=>c[0]===k)&&!owns(k,v)){toast("À acheter chez un tailleur");return}P.look[k]=v;click();rebuildHero();rSty()});
  ov.querySelectorAll("[data-r]").forEach(e=>e.onclick=()=>{pl.ry+=+e.dataset.r*.6});
  const fin=()=>{ov.classList.remove("on");STY=null;panel=false;hideWorldUI(false);rebuildHero();save();hud()};
  if($("styBuy"))$("styBuy").onclick=()=>{const c=styleCost();if(P.jw<c){toast("Pas assez de Joyaux ("+fmt(c)+" J)");return}P.jw-=c;for(const x of CAT)if(!owns(x[0],L[x[0]])){P.own.push(x[0]+":"+L[x[0]]);P.st.buys=(P.st.buys||0)+1}sfx.gem();toast("Nouveau style acheté !","gold");fin()};
  if($("styOk"))$("styOk").onclick=()=>{click();fin()};
  $("styNo").onclick=()=>{P.look=JSON.parse(STY.orig);pl.ry=STY.ry0;click();fin()}}
function styleCost(){let c=0;for(const x of CAT){const id=P.look[x[0]];if(!owns(x[0],id))c+=x[2][id][1]}return c}
