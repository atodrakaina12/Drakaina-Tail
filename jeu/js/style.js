/* ===== Style « figurine 3D » : grosses têtes, coiffures animées, tenues modernes, tous les personnages ===== */
Object.assign(LOOKDEF,{tips:"aucune",tipC:"#3ab0e8",sex:""});
Object.assign(CAT.find(c=>c[0]==="hair")[2],{anime:["Animée en couches",0],meche2:["Grande mèche",500],pony2:["Queue haute",0]});
Object.assign(CAT.find(c=>c[0]==="outfit")[2],{bomber:["Bomber matelassé",900],sweat:["Sweat à capuche",500],tshirt:["T-shirt oversize",0],cuir:["Veste en cuir",1400],decollete:["Haut décolleté",600],harnais:["Haut à sangles",1100],corset:["Bustier",1300]});
Object.assign(CAT.find(c=>c[0]==="legs")[2],{cargo:["Cargo large",0],jogger:["Jogging",300]});
Object.assign(CAT.find(c=>c[0]==="shoes")[2],{baskets:["Baskets montantes",0]});
Object.assign(CAT.find(c=>c[0]==="acc")[2],{choker:["Collier ras-du-cou",250],sac:["Sac à dos",600]});
Object.assign(CAT.find(c=>c[0]==="hat")[2],{casquette:["Casquette",250]});
Object.assign(CAT.find(c=>c[0]==="arms")[2],{resille:["Manches résille",400]});
Object.assign(CAT.find(c=>c[0]==="chest")[2],{genereuse:["Généreuse",0]});
{const i=CAT.findIndex(c=>c[0]==="hair");CAT.splice(i+1,0,["tips","Mèches colorées",{aucune:["Aucune",0],pointes:["Pointes colorées",300],meche:["Mèche colorée",250]}])}
COLS.splice(2,0,["tipC","Pointes / mèche","hair"]);
const DECO=["decollete","harnais","corset"];
heroModel=function(Lk){const L=Object.assign({},LOOKDEF,Lk||curLook());if(!L.sex&&!Lk&&P&&P.g)L.sex=P.g;const S=L.skin,C1=L.c1,C2=L.c2,C3=L.c3,HC=L.hairC,TC=L.tips==="aucune"?HC:L.tipC,fem=L.sex?L.sex==="femme":L.chest!=="plate",
    wb=({mince:.88,normale:1,athletique:1.14}[L.build]||1)*(fem?.93:1),s={ap:[.43*wb,1.4],lp:[.16,.95]},b=new Geo(),O=L.outfit,deco=DECO.includes(O),puffy=O==="bomber"||O==="sweat";
  // --- jambes / bas
  if(L.legs==="jupe")cyl(b,T({y:.52}),.44,.32,.44,12,L.lc);
  // --- torse
  const tw=puffy?1.16:1;cyl(b,T({y:.86}),(fem?.29:.32)*wb*tw,(fem?.3:.34)*wb*tw,.26,12,deco&&O!=="corset"?C1:C1);
  if(O==="harnais")cyl(b,T({y:.98}),.3*wb,.31*wb,.16,12,S);
  cyl(b,T({y:1.1}),.34*wb*tw,.39*wb*tw,.42,12,C1);
  const shc=O==="corset"||O==="debardeur"||O==="harnais"?S:C1;for(const sx of[-1,1])sph(b,T({x:sx*.37*wb*tw,y:1.45}),puffy?.19:.15,shc,8,5);
  if(fem&&L.chest!=="plate"){const r={legere:.105,marquee:.135,genereuse:.158}[L.chest]||.12,cz=-.3*wb*tw,cy=1.25;
    for(const sx of[-1,1]){const x=sx*.118*wb;if(deco){sph(b,T({x,y:cy,z:cz,sy:.94,sz:.86}),r,S,12,7);sph(b,T({x:x*1.02,y:cy-r*.42,z:cz-.006,sy:.78,sz:.9}),r*1.05,C1,12,7)}else sph(b,T({x,y:cy,z:cz,sy:.92,sz:.84}),r,C1,12,7)}
    if(deco){box(b,T({y:1.27,z:-.34*wb*tw}),.24*wb,.27,.05,S)}}
  if(deco&&!fem)box(b,T({y:1.3,z:-.37*wb}),.16,.26,.04,S);
  // --- tenues
  if(O==="manteau"||O==="fourrure"||O==="pirate"){cyl(b,T({y:.33}),.54,.34,.7,12,C1);cyl(b,T({y:.31}),.56,.55,.07,12,C3);for(const sx of[-1,1])box(b,T({x:sx*.1,y:.35,z:-.44,rx:-.22}),.06,.68,.03,C3);
    box(b,T({y:.94}),.74*wb,.18,.56,C2);box(b,T({y:.22,z:.33}),.86,1.32,.05,C1);box(b,T({y:1.2,z:-.38}),.05,.3,.03,C3);
    if(O==="manteau")for(let i=0;i<7;i++){const a=Math.PI*(.12+i*.127),x=Math.cos(a)*.27,z=Math.sin(a)*.24+.02;box(b,T({x:x*1.15,y:1.5,z:z*1.1,ry:-a+Math.PI/2,rx:.25}),.15,.22,.05,C1)}
    if(O==="fourrure")for(let i=0;i<12;i++){const a=i/12*6.28;sph(b,T({x:Math.cos(a)*.3,y:1.52,z:Math.sin(a)*.27}),.13,C3,5,3)}}
  else if(O==="robe"||O==="toge"){cyl(b,T({y:.06}),.62,.36,.98,12,C1);cyl(b,T({y:.05}),.63,.62,.08,12,C3);box(b,T({y:.94}),.74*wb,.14,.56,C2);if(O==="robe")sph(b,T({y:1.62,z:.22,sy:.8,sz:.6}),.3,C2,7,4)}
  else if(O==="tunique"){cyl(b,T({y:.52}),.46,.35,.48,12,C1);cyl(b,T({y:.94}),.35*wb,.35*wb,.1,12,C3)}
  else if(O==="veste"){box(b,T({y:.95,z:-.33}),.22,.55,.06,C2);for(const sx of[-1,1])box(b,T({x:sx*.14,y:1.2,z:-.36,rz:sx*.4}),.08,.32,.03,C3);cyl(b,T({y:.74}),.4,.34,.18,12,C1)}
  else if(O==="armure"){box(b,T({y:1.0,z:-.32}),.5*wb,.5,.12,C1);for(const sx of[-1,1]){sph(b,T({x:sx*.42*wb,y:1.5,sy:.7}),.22,C1,8,4);cyl(b,T({x:sx*.42*wb,y:1.42}),.24,.24,.04,8,C3)}for(let i=-2;i<=2;i++)box(b,T({x:i*.15,y:.6,z:-.3,rx:-.15}),.14,.32,.06,C1);cyl(b,T({y:.9}),.36*wb,.36*wb,.1,12,C2)}
  else if(O==="kimono"){cyl(b,T({y:.25}),.5,.36,.65,12,C1);cyl(b,T({y:.88}),.38*wb,.38*wb,.24,12,C2);for(const sx of[-1,1])box(b,T({x:sx*.1,y:1.25,z:-.36,rz:sx*.45}),.07,.42,.03,C3)}
  else if(O==="uniforme"){for(const sx of[-1,1])box(b,T({y:1.2,z:-.37,rz:sx*.6}),.07,.7,.03,C3);cyl(b,T({y:.88}),.35*wb,.35*wb,.1,12,C3);cyl(b,T({y:.66}),.4,.34,.24,12,C1)}
  else if(O==="combat"){for(let i=0;i<3;i++)box(b,T({y:.95+i*.18,z:-.37}),.5*wb,.04,.03,C2);cyl(b,T({y:.88}),.34*wb,.34*wb,.08,12,C3)}
  else if(O==="bomber"){cyl(b,T({y:.78}),.4*wb,.41*wb,.16,12,C2);box(b,T({y:.92,z:-.44*wb}),.2*wb,.62,.04,C2);for(const sx of[-1,1]){box(b,T({x:sx*.11*wb,y:.86,z:-.455*wb}),.025,.7,.03,"#d0d0d8");box(b,T({x:sx*.27*wb,y:1.02,z:-.42*wb,rz:sx*.6,w:-1.2}),.035,.17,.03,C3)}
    box(b,T({x:0,y:1.3,z:-.45*wb,w:-1.2}),.11,.05,.03,C3);sph(b,T({y:1.56,z:.28,sy:.62,sz:.62}),.34,C1,9,5);cyl(b,T({y:1.47}),.24,.24,.12,10,C2);box(b,T({x:.24*wb,y:1.15,z:-.42*wb,rz:.15}),.07,.55,.04,"#2a2a2a")}
  else if(O==="sweat"){cyl(b,T({y:.78}),.39*wb,.4*wb,.14,12,C2);box(b,T({y:.94,z:-.43*wb}),.42*wb,.22,.05,C1);sph(b,T({y:1.56,z:.27,sy:.62,sz:.62}),.33,C1,9,5);for(const sx of[-1,1])cyl(b,T({x:sx*.07,y:1.18,z:-.44*wb}),.016,.016,.3,4,C3)}
  else if(O==="tshirt"){cyl(b,T({y:.8}),.36*wb,.36*wb,.12,12,C1);cyl(b,T({y:1.49}),.17,.17,.05,10,C2)}
  else if(O==="cuir"){cyl(b,T({y:.86}),.36*wb,.37*wb,.62,12,C2);box(b,T({y:1.1,z:-.3}),.05,.05,.05,C2);for(const sx of[-1,1]){box(b,T({x:sx*.21*wb,y:1.0,z:-.33*wb}),.17*wb,.6,.06,C1);box(b,T({x:sx*.16,y:1.35,z:-.37*wb,rz:sx*.5}),.11,.26,.04,C1)}cyl(b,T({y:.8}),.39*wb,.38*wb,.1,12,C1)}
  else if(O==="decollete"){cyl(b,T({y:.9}),.33*wb,.33*wb,.06,12,C3)}
  else if(O==="corset"){for(let i=0;i<5;i++)box(b,T({y:.9+i*.07,z:-.36*wb}),.05,.012,.03,C3);cyl(b,T({y:.86}),.31*wb,.31*wb,.05,12,C3)}
  else if(O==="harnais"){for(const sx of[-1,1]){box(b,T({x:sx*.13,y:1.32,z:-.36*wb,rz:sx*.5}),.035,.32,.03,"#1a1a1a");box(b,T({x:sx*.21,y:1.05,z:-.34*wb,rz:-sx*.25}),.035,.3,.03,"#1a1a1a")}sph(b,T({y:1.16,z:-.37*wb,w:-.4}),.03,"#c8c8d0",5,3);cyl(b,T({y:.88}),.32*wb,.32*wb,.04,12,"#1a1a1a")}
  // --- accessoires
  const A=L.acc;if(A==="echarpe"){cyl(b,T({y:1.47}),.24,.24,.14,10,C2);box(b,T({x:.12,y:1.05,z:-.32,rz:-.1}),.12,.42,.04,C2)}
  if(A==="cape"){box(b,T({y:.3,z:.36,rx:.08}),.84,1.2,.04,C2)}if(A==="plastron")box(b,T({y:1.05,z:-.36}),.46*wb,.42,.06,C3);if(A==="sangle")box(b,T({y:1.15,z:-.39,rz:.65}),.07,.8,.03,"#5a3a20");
  if(A==="medaillon"){cyl(b,T({y:1.43}),.18,.18,.03,10,C3);sph(b,T({y:1.24,z:-.42,w:-1.2}),.06,"#7fe8ff",6,3)}if(A==="col")for(let i=0;i<10;i++){const a=i/10*6.28;sph(b,T({x:Math.cos(a)*.28,y:1.5,z:Math.sin(a)*.25}),.11,"#e8dcc0",5,3)}
  if(A==="choker"){cyl(b,T({y:1.5}),.115,.115,.05,10,"#1a1a1a");for(let i=0;i<6;i++){const a=Math.PI*(1.15+i*.14);cyl(b,T({x:Math.cos(a)*.12,y:1.52,z:Math.sin(a)*.12,rz:-Math.cos(a)*1.4,rx:Math.sin(a)*1.4}),.012,0,.06,4,"#d8d8e0")}}
  if(A==="sac"){box(b,T({y:.85,z:.4}),.44,.5,.2,C2);for(const sx of[-1,1])box(b,T({x:sx*.17,y:1.05,z:-.02,rx:.05}),.05,.55,.8,"#2a2a2a")}
  // --- tête (agrandie façon figurine)
  const h0=b.d.length,hs={ovale:[1,1.05,1],rond:[1.07,.97,1.03],carre:[1.08,1,1]}[L.face]||[1,1,1];
  cyl(b,T({y:1.5}),.1,.1,.16,8,S);sph(b,T({y:1.76,sx:hs[0],sy:hs[1],sz:hs[2]}),.24,S,L.face==="carre"?7:12,L.face==="carre"?5:8);for(const sx of[-1,1])sph(b,T({x:sx*.235,y:1.75,sx:.5}),.06,S,6,4);
  const fz=-.215*hs[2],ec="#1a1018",ey=1.765;
  for(const sx of[-1,1]){const x=sx*.088,big=fem||L.eyes==="grands";
    if(L.eyes==="souriants"){box(b,T({x:x-.02,y:ey,z:fz,rz:.5}),.05,.016,.03,ec);box(b,T({x:x+.02,y:ey,z:fz,rz:-.5}),.05,.016,.03,ec)}
    else{const eh=L.eyes==="fins"?.03:big?.085:.065,ew=L.eyes==="fins"?.095:.075;box(b,T({x,y:ey-eh/2,z:fz,rz:L.eyes==="percants"?sx*.25:0}),ew,eh,.02,"#ffffff");box(b,T({x:x+sx*.004,y:ey-eh*.45,z:fz-.008}),ew*.62,eh*.86,.02,L.eyeC);box(b,T({x:x+sx*.004,y:ey-eh*.3,z:fz-.012}),ew*.3,eh*.42,.02,"#1a1018");
      box(b,T({x:x-.012,y:ey+eh*.15,z:fz-.016,w:-1}),.016,.016,.01,"#ffffff");box(b,T({x,y:ey+eh*.5,z:fz-.006,rz:fem?-sx*.12:0}),ew+.012,fem?.018:.012,.025,ec);if(fem)box(b,T({x:x+sx*.045,y:ey+eh*.55,z:fz-.004,rz:-sx*.6}),.03,.012,.02,ec)}
    const bw={normal:[.09,.02,.18],epais:[.1,.035,.15],fins:[.09,.011,.2],fronces:[.1,.028,-.35]}[L.brows]||[.09,.02,.18];box(b,T({x,y:1.838,z:fz,rz:-sx*bw[2]}),bw[0],bw[1],.03,HC)}
  const nc=dkc(S,.86);if(L.nose==="petit")box(b,T({y:1.715,z:fz-.01}),.025,.035,.03,nc);else if(L.nose==="pointu")cyl(b,T({y:1.705,z:fz-.005,rx:-Math.PI/2}),.025,0,.06,4,nc);else if(L.nose==="rond")sph(b,T({y:1.71,z:fz-.01}),.03,nc,5,3);else box(b,T({y:1.71,z:fz-.004}),.018,.02,.02,nc);
  const mc=fem?"#c0505a":"#8a3a3a";if(L.mouth==="sourire"||(L.mouth==="aucun"&&fem)){box(b,T({x:-.022,y:1.66,z:fz+.008,rz:-.3}),.04,.014,.03,mc);box(b,T({x:.022,y:1.66,z:fz+.008,rz:.3}),.04,.014,.03,mc)}
  else if(L.mouth==="neutre"||L.mouth==="aucun")box(b,T({y:1.655,z:fz+.008}),.06,.013,.03,mc);else if(L.mouth==="grand"){box(b,T({y:1.65,z:fz+.006}),.09,.04,.03,"#5a1a1a");box(b,T({y:1.662,z:fz+.003}),.08,.012,.03,"#ffffff")}else if(L.mouth==="moue")sph(b,T({y:1.655,z:fz+.008,sz:.5}),.02,mc,5,3);
  if(fem)for(const sx of[-1,1])sph(b,T({x:sx*.13,y:1.7,z:fz+.03,sz:.3}),.035,"#f0a0a0",5,3);
  if(L.mark==="cicatrice")box(b,T({x:.088,y:1.77,z:fz-.014,rz:.25}),.014,.15,.02,"#c86a6a");if(L.mark==="rousseur")for(let i=0;i<8;i++)box(b,T({x:(i<4?-1:1)*(.05+(i%4)*.02),y:1.725-(i%2)*.012,z:fz-.004}),.01,.01,.02,"#a8603a");
  if(L.mark==="guilde")box(b,T({x:.14,y:1.72,z:fz+.04,ry:-.5}),.06,.06,.02,"#c0303a");if(L.mark==="peinture")for(const sx of[-1,1])box(b,T({x:sx*.12,y:1.74,z:fz+.02,ry:sx*.4}),.07,.025,.02,"#3a6ad8");
  // --- coiffures
  const H=L.hair,cap=(sy,r)=>sph(b,T({y:1.86,z:.03,sy:sy||.8}),r||.275,HC,12,6);
  const strand=(x,y,z,rz0,rx0,len,rad,tip)=>{const tt=Math.hypot(rz0,rx0),aa=Math.atan2(rx0,-rz0),rz=-tt,ry=-aa,t=T({x,y,z,rz,ry}),d=ap(T({rz,ry}),[0,1,0]),k=tip?.62:1;cyl(b,t,rad,rad*.42,len*k,5,HC);cyl(b,T({x:x+d[0]*len*k,y:y+d[1]*len*k,z:z+d[2]*len*k,rz,ry}),rad*.42,0,len*(1-k)+.02,5,tip?TC:HC)};
  const tipOn=L.tips==="pointes";
  if(H==="pics"){cap();for(let i=0;i<11;i++){const a=i/11*6.2832+.3,back=Math.max(0,Math.sin(a));strand(Math.cos(a)*.17,1.88,Math.sin(a)*.17+.04,-Math.cos(a)*(.9+back*.4),Math.sin(a)*(.8+back*.6),.42+back*.18,.09,tipOn)}
    for(const[x,r]of[[-.12,.25],[0,0],[.12,-.25],[-.06,.1],[.07,-.1]])strand(x,1.98,-.16,r,-2.5,.24,.065,tipOn)}
  else if(H==="anime"){cap(.86,.285);for(let i=0;i<16;i++){const a=i/16*6.2832,back=Math.sin(a)>.2,t=(back?2.82:2.72)+(i%3)*.07;if(Math.sin(a)<-.55)continue;strand(Math.cos(a)*.25,1.98,Math.sin(a)*.24+.04,-Math.cos(a)*t,Math.sin(a)*t,back?.46:.36,.11,tipOn)}
    for(let i=0;i<6;i++){const a=i/6*6.2832+.4;strand(Math.cos(a)*.1,2.08,Math.sin(a)*.1+.03,-Math.cos(a)*.9,Math.sin(a)*.9,.2,.09,false)}
    for(let i=0;i<7;i++){const x=-.2+i*.065;strand(x,1.99,-.2,(i-3)*.12+.25,-2.55+(i%2)*.15,.34+(i%3)*.06,.075,tipOn)}}
  else if(H==="rase")sph(b,T({y:1.83,z:.02,sy:.72}),.258,HC,10,5);
  else if(H==="crete"){sph(b,T({y:1.83,z:.02,sy:.7}),.255,dkc(S,.85),9,5);for(let i=0;i<6;i++)strand(0,1.95,-.15+i*.07,0,-.2+i*.12,.28,.05,tipOn)}
  else{cap();for(const sx of[-1,1])box(b,T({x:sx*.225,y:1.62,z:.02}),.06,.26,.22,HC);
    if(H==="court")for(let i=0;i<6;i++)strand(-.15+i*.06,1.98,-.18,(i-2.5)*.15,-2.3,.16,.07,tipOn);
    if(H==="meche"||H==="meche2"){box(b,T({x:-.05,y:1.86,z:-.21,rz:.5}),.34,.1,.1,HC);if(H==="meche2"){for(let i=0;i<4;i++)strand(.02+i*.05,1.98,-.22,-.55-i*.08,-2.75,.34,.075,tipOn);strand(.14,1.9,-.2,-.25,-2.9,.3,.07,true)}else box(b,T({x:-.18,y:1.74,z:-.19,rz:.2}),.08,.22,.08,HC)}
    if(H==="milong"||H==="long"){const lg=H==="long";box(b,T({y:lg?1.0:1.42,z:.18}),.5,lg?.9:.45,.14,HC);for(const sx of[-1,1]){box(b,T({x:sx*.24,y:lg?1.18:1.5,z:-.03}),.075,lg?.6:.32,.2,HC);if(tipOn)box(b,T({x:sx*.24,y:lg?1.12:1.46,z:-.031}),.077,.08,.202,TC)}for(let i=0;i<6;i++)strand(-.17+i*.07,1.99,-.2,(i-2.5)*.1,-2.6,.26,.07,tipOn)}
    if(H==="queue"||H==="pony2"){sph(b,T({y:H==="pony2"?2.04:1.8,z:H==="pony2"?.16:.26}),.07,C2,5,3);const py=H==="pony2"?2.05:1.78,pz=H==="pony2"?.2:.3;cyl(b,T({y:py,z:pz,rx:2.55}),.11,.05,.55,7,HC);cyl(b,T({y:py-.47,z:pz+.27,rx:2.85}),.05,0,.4,6,tipOn?TC:HC);
      if(H==="pony2"){for(const sx of[-1,1]){box(b,T({x:sx*.2,y:1.62,z:-.15,rz:sx*.08}),.06,.34,.06,HC);if(tipOn)box(b,T({x:sx*.2,y:1.47,z:-.151}),.062,.06,.062,TC)}for(let i=0;i<5;i++)strand(-.13+i*.065,1.99,-.21,(i-2)*.16+.1,-2.65,.25,.07,false)}}
    if(H==="chignon"){sph(b,T({y:2.05,z:.12}),.14,HC,8,5);cyl(b,T({y:2.0,z:.2,rx:.9}),.015,.015,.35,4,C3)}
    if(H==="tresses")for(const sx of[-1,1])for(let i=0;i<7;i++)sph(b,T({x:sx*.2,y:1.6-i*.09,z:-.05-Math.min(i,3)*.04}),.055,i>4&&tipOn?TC:HC,5,3);
    if(H==="couettes")for(const sx of[-1,1]){sph(b,T({x:sx*.27,y:1.86,z:.05}),.06,C2,5,3);cyl(b,T({x:sx*.3,y:1.83,z:.05,rz:sx*2.6}),.1,.03,.6,6,HC)}
    if(H==="boucles")for(let i=0;i<16;i++){const a=i/16*6.28;sph(b,T({x:Math.cos(a)*.24,y:1.8+Math.sin(i*1.7)*.08,z:Math.sin(a)*.24+.03}),.09,HC,5,3)}
    if(H==="sauvage"){for(let i=0;i<9;i++){const a=Math.PI*(1.1+i*.1);strand(Math.cos(a)*.15,1.9,.1,Math.cos(a)*.6,1.9+Math.sin(i)*.2,.6,.09,tipOn)}box(b,T({y:1.9,z:-.2}),.42,.1,.08,HC)}}
  if(L.tips==="meche")box(b,T({x:.1,y:1.92,z:-.205,rz:-.4}),.06,.24,.05,TC);
  // --- chapeaux
  if(L.hat==="mage"){cyl(b,T({y:1.95}),.45,.45,.04,12,C1);cyl(b,T({y:1.98,rx:-.12}),.26,0,.62,10,C1);cyl(b,T({y:1.98}),.27,.27,.07,10,C3)}
  if(L.hat==="bandeau")cyl(b,T({y:1.86}),.27,.27,.06,10,C2);if(L.hat==="bonnet"){sph(b,T({y:1.92,sy:.8}),.29,C2,10,5);cyl(b,T({y:1.84}),.29,.29,.1,12,dkc(C2,.8))}
  if(L.hat==="casquette"){sph(b,T({y:1.9,sy:.62}),.28,C2,10,5);box(b,T({y:1.9,z:-.3,rx:.12}),.3,.03,.22,C2)}
  if(L.hat==="fleurs")for(let i=0;i<10;i++){const a=i/10*6.28;sph(b,T({x:Math.cos(a)*.24,y:1.93,z:Math.sin(a)*.24}),.045,["#ff8ad8","#ffffff","#ffd84a"][i%3],4,2)}
  if(L.hat==="couronne"){cyl(b,T({y:1.95}),.22,.22,.1,10,"#ffd84a");for(let i=0;i<6;i++){const a=i/6*6.28;cyl(b,T({x:Math.cos(a)*.21,y:2.04,z:Math.sin(a)*.21}),.04,0,.12,4,"#ffd84a")}}
  if(L.hat==="casque"){sph(b,T({y:1.8,sy:1.05}),.3,"#9aa0aa",10,6);box(b,T({y:1.76,z:-.27}),.3,.05,.06,"#1a1a1a");cyl(b,T({y:2.08}),.03,.03,.2,4,C2)}
  {const k=1.3,d=b.d;for(let i=h0;i<d.length;i+=10){d[i]*=k;d[i+1]=1.5+(d[i+1]-1.5)*k+.03;d[i+2]*=k}}
  s.body=upload(b);
  // --- bras
  const arm=right=>{const g=new Geo(),sl=L.arms,fish=sl==="resille",sleeveC=fish?dkc(S,.5):C1,up=sl==="nues"||O==="corset"||O==="harnais"&&!fish?S:sleeveC,lo=sl==="manches"||sl==="gants"||sl==="brassards"||fish||puffy?sleeveC:S,wide=O==="kimono"||O==="robe",pf=puffy?1.5:O==="tshirt"?1.35:1;
    cyl(g,T({y:-.3}),.085*pf,.095*pf,.3,8,O==="tshirt"?C1:up);cyl(g,T({y:-.59}),(wide?.16:.09)*(puffy?1.45:1),(wide?.12:.1)*(puffy?1.5:1),.3,8,O==="tshirt"?S:lo);if(puffy)cyl(g,T({y:-.62}),.1,.1,.06,8,C2);
    sph(g,T({y:-.67}),.09,sl==="gants"?"#2a2020":S,7,5);if(sl==="brassards")cyl(g,T({y:-.56}),.11,.11,.2,7,C3);if(sl==="bandages")for(let i=0;i<3;i++)cyl(g,T({y:-.56+i*.08}),.1,.1,.03,7,"#f0ece0");
    if(fish)for(let i=0;i<5;i++)cyl(g,T({y:-.62+i*.12}),.1,.1,.012,8,"#111111");if(right&&L.mark==="guilde")box(g,T({x:.08,y:-.2}),.02,.13,.1,"#b01a2a");return upload(g)};s.arm=arm(false);s.armR=arm(true);
  // --- jambes
  const leg=new Geo(),lg=L.legs,sk=lg==="short"||lg==="jupe"?S:L.lc;
  if(lg==="cargo"){cyl(leg,T({y:-.66}),.21,.19,.66,9,L.lc);box(leg,T({x:.19,y:-.42}),.07,.2,.16,dkc(L.lc,.8));cyl(leg,T({y:-.7}),.14,.14,.08,8,dkc(L.lc,.85))}
  else if(lg==="jogger"){cyl(leg,T({y:-.66}),.18,.15,.66,9,L.lc);cyl(leg,T({y:-.7}),.135,.135,.08,8,C3)}
  else if(lg==="bouffant")cyl(leg,T({y:-.62}),.22,.17,.62,9,L.lc);else if(lg==="collant")cyl(leg,T({y:-.62}),.15,.12,.62,9,L.lc);else{cyl(leg,T({y:-.62}),.17,.14,.62,9,sk);if(lg==="short")cyl(leg,T({y:-.3}),.18,.17,.3,9,L.lc)}
  if(lg==="armure"){cyl(leg,T({y:-.62}),.18,.15,.62,8,L.lc);box(leg,T({y:-.55,z:-.12}),.18,.3,.05,C3)}
  const sh=L.shoes;if(sh==="baskets"){box(leg,T({y:-.98,z:-.06}),.27,.1,.44,"#1a1a1a");box(leg,T({y:-.88,z:-.05}),.24,.16,.38,C2);box(leg,T({y:-.86,z:-.2}),.1,.13,.08,"#e8e8e8");cyl(leg,T({y:-.86}),.15,.15,.12,8,C2)}
  else{const shc=sh==="sandales"?"#8a5a32":sh==="chaussures"?"#2a1a12":"#2a1c16";if(sh==="hautes")cyl(leg,T({y:-.95}),.15,.16,.5,8,shc);else if(sh==="sandales"){cyl(leg,T({y:-.95}),.13,.14,.33,8,S);box(leg,T({y:-.95,z:-.08}),.2,.05,.34,shc)}else cyl(leg,T({y:-.95}),.14,.15,.36,8,shc);
    if(sh!=="sandales")box(leg,T({y:-.95,z:-.1}),.23,.14,.38,shc)}
  s.leg=upload(leg);return s};

/* --- tous les personnages du jeu dans ce style, chacun avec sa propre tenue --- */
const hstr=s=>{let h=2166136261;for(let i=0;i<s.length;i++){h^=s.charCodeAt(i);h=Math.imul(h,16777619)}return h>>>0};
const FEMW=/(euse|ière|esse|ienne|ante\b|trice|Mina|Sora|Reine|Princesse|Prêtresse|fille|Dame|Habitante|Voyageuse|Marchande|Gardienne|Cheffe|Réceptionniste|Mage studieuse|Fleuriste|Couturière|Lyra|Erina|Lucie)/i;
const TEAMLOOK={mina:{sex:"femme",skin:"#fde0c8",hair:"long",hairC:"#a8642a",tips:"aucune",eyeC:"#2a9a6a",outfit:"decollete",c1:"#f2efe8",c2:"#c9a24a",c3:"#c9a24a",legs:"jupe",lc:"#6b4a2a",shoes:"bottes",chest:"marquee",build:"mince",acc:"medaillon",arms:"nues"},
  kaito:{sex:"homme",skin:"#c89068",hair:"court",hairC:"#3a2418",tips:"pointes",tipC:"#e86a2a",eyeC:"#3a2418",outfit:"bomber",c1:"#b8642a",c2:"#3a2a1a",c3:"#ffd84a",legs:"cargo",lc:"#2a2a2a",shoes:"baskets",build:"athletique",hat:"bonnet",arms:"manches"},
  sora:{sex:"femme",skin:"#f0c8a8",hair:"anime",hairC:"#e0d8f0",tips:"pointes",tipC:"#3ab0e8",eyeC:"#d8a020",outfit:"tshirt",c1:"#f2efe8",c2:"#6fd8b0",c3:"#1f7a5a",legs:"jogger",lc:"#2f6a5a",shoes:"baskets",chest:"legere",build:"mince",acc:"choker",arms:"courtes"}};
function npcLookFrom(o){const key=(o.seed||"")+"|"+o.robe+"|"+o.robe2+"|"+o.hair,h=hstr(key),pick=(a,k)=>a[(h>>>(k||0))%a.length],fem=o.sex?o.sex==="femme":o.name?FEMW.test(o.name):(h&3)===0;
  if(o.helm)return{sex:"homme",outfit:"armure",c1:o.robe||"#8a8f9a",c2:o.robe2||"#4a4a5a",c3:"#c9a24a",hat:"casque",hair:"court",hairC:"#3a2418",legs:"armure",lc:"#4a4a5a",shoes:"hautes",arms:"brassards",skin:pick(PAL.skin.slice(0,5),3)};
  const hairs=fem?["anime","pony2","long","milong","meche2","chignon","tresses","couettes","boucles"]:["anime","court","meche","meche2","pics","sauvage","rase","crete"],outs=fem?["decollete","harnais","corset","bomber","sweat","tshirt","cuir","tunique","kimono","robe","veste"]:["bomber","sweat","tshirt","cuir","veste","tunique","uniforme","kimono","manteau","combat","pirate"];
  const L={sex:fem?"femme":"homme",skin:pick(PAL.skin,2),hair:pick(hairs,5),hairC:o.hair&&o.hair!=="#333"?o.hair:pick(PAL.hair,7),tips:pick(["aucune","aucune","pointes","meche"],11),tipC:pick(PAL.hair,13),eyeC:pick(PAL.eye,9),
    outfit:o.hood?"sweat":o.staff?pick(["robe","manteau","toge"],4):pick(outs,15),c1:o.robe||pick(PAL.cloth,17),c2:o.robe2||pick(PAL.cloth,19),c3:pick(["#c9a24a","#e8e8e8","#2a2a2a","#3ab0e8","#8ae070","#e84a6a"],21),
    legs:fem?pick(["jupe","cargo","jogger","collant","pantalon","short"],23):pick(["cargo","jogger","pantalon","bouffant","pantalon"],23),lc:pick(["#1c1820","#2a2a3a","#3a3a3a","#4a3a2a","#2a4a6a","#6b4a2a"],25),
    shoes:pick(["baskets","baskets","bottes","hautes","chaussures"],27),chest:fem?pick(["legere","marquee","genereuse","marquee"],29):"plate",build:fem?"mince":pick(["mince","normale","athletique"],29),
    acc:fem?pick(["aucun","choker","aucun","medaillon","echarpe"],30):pick(["aucun","sac","echarpe","sangle","aucun"],30),arms:fem?pick(["nues","courtes","manches","resille"],31):pick(["manches","courtes","gants","manches"],31),
    hat:o.hat?pick(["bonnet","casquette","mage"],1):pick(["aucun","aucun","aucun","bonnet","casquette"],6),eyes:fem?"grands":pick(["normaux","fins","percants"],8),mouth:pick(["sourire","neutre","aucun"],10),brows:fem?"fins":pick(["normal","epais"],12)};
  if(o.hood)L.hat="aucun";if(o.staff)L.acc="medaillon";return L}
const MCACHE=new Map();
charParts=function(o){let L=null;for(const id in TEAMLOOK)if(TEAM[id]&&TEAM[id].look===o)L=TEAMLOOK[id];if(!L)L=npcLookFrom(o);const k=JSON.stringify(L);let m=MCACHE.get(k);if(!m){m=heroModel(L);MCACHE.set(k,m)}return m};
/* chargement progressif des PNJ (seulement ceux proches, quelques-uns par image) */
let NPCB=0;function lazyNPC(n){let p=null;Object.defineProperty(n,"parts",{configurable:true,get(){if(p)return p;if(NPCB>2)return null;NPCB++;p=charParts(Object.assign({seed:n.id,name:n.n},n.look));return p},set(v){p=v}})}
{const _r=render;render=function(){NPCB=0;_r()}}
const SVGHAIR={anime:'<path d="M50 66 L42 40 L56 48 L52 22 L70 36 L74 12 L88 32 L100 6 L112 32 L128 12 L130 36 L150 24 L146 48 L160 42 L150 66 Q140 44 124 52 L118 74 L106 50 L96 76 L86 50 L76 74 L72 52 Q60 46 50 66Z"/>',
  meche2:'<path d="M56 62 Q56 18 100 18 Q144 18 144 60 L140 70 Q128 44 104 46 L84 98 L80 60 Q66 58 56 62Z"/>',
  pony2:'<path d="M58 62 Q58 20 100 20 Q142 20 142 62 L138 110 L128 110 L130 62 Q100 40 70 62 L72 110 L62 110 Z"/><path d="M110 22 Q150 0 162 40 Q170 90 150 130 Q150 70 120 34Z"/>'};
