/* ===== Personnages « anime réaliste » : vraies proportions, formes lissées, visages animés, tenues détaillées ===== */
Object.assign(LOOKDEF,{h:1,chestS:-1,hipsS:-1,legs2:""});
Object.assign(CAT.find(c=>c[0]==="outfit")[2],{tactique:["Tenue tactique",1600],infirmiere:["Tenue de soigneuse",1400]});
Object.assign(CAT.find(c=>c[0]==="legs")[2],{chaussettes:["Jupe et chaussettes hautes",400]});
CAT.push(["extra","Extras",{aucun:["Aucun",0],chat:["Oreilles et queue de chat",800],renard:["Oreilles et queue de renard",900],casque_audio:["Casque audio",600],chat_casque:["Chat + casque audio",1300]}]);LOOKDEF.extra="aucun";
Object.assign(CAT.find(c=>c[0]==="legs")[2],{collants:["Jupe et collants",500]});
Object.assign(CAT.find(c=>c[0]==="shoes")[2],{plateformes:["Bottines à plateforme",700]});
Object.assign(CAT.find(c=>c[0]==="acc")[2],{jarretieres:["Sangles de cuisse",300]});
Object.assign(CAT.find(c=>c[0]==="hair")[2],{bob:["Carré plongeant",0]});
{const i=CAT.findIndex(c=>c[0]==="chest");if(i>=0)CAT.splice(i,1)}
const mixc=(a,b,t)=>{a=hex(a);b=hex(b);return[a[0]+(b[0]-a[0])*t,a[1]+(b[1]-a[1])*t,a[2]+(b[2]-a[2])*t]};
function smoothGeo(g){const d=g.d,m=new Map(),q=v=>Math.round(v*400);for(let i=0;i<d.length;i+=10){const k=q(d[i])+","+q(d[i+1])+","+q(d[i+2]);let n=m.get(k);if(!n){n=[0,0,0];m.set(k,n)}n[0]+=d[i+3];n[1]+=d[i+4];n[2]+=d[i+5]}
  for(let i=0;i<d.length;i+=10){const n=m.get(q(d[i])+","+q(d[i+1])+","+q(d[i+2])),l=Math.hypot(n[0],n[1],n[2])||1;d[i+3]=n[0]/l;d[i+4]=n[1]/l;d[i+5]=n[2]/l}return g}
function joinGeo(a,b){const g=new Geo();g.d=a.d.concat(b.d);return g}
heroModel=function(Lk){const L=Object.assign({},LOOKDEF,Lk||curLook());if(!L.sex&&!Lk&&P&&P.g)L.sex=P.g;
  const fem=L.sex?L.sex==="femme":L.chest!=="plate",sk=L.skin,C1=L.c1,C2=L.c2,C3=L.c3,HC=L.hairC,TC=L.tips==="aucune"?HC:L.tipC,O=L.outfit,lg=L.legs,
    bw={mince:.92,normale:1,athletique:1.1}[L.build]||1,cs=L.chestS>=0?L.chestS:({plate:0,legere:.35,marquee:.6,genereuse:.85}[L.chest]??(fem?.5:0)),hp=L.hipsS>=0?L.hipsS:(fem?.55:.2),
    S=new Geo(),F=new Geo(),s={ap:[(fem?.17:.19)*bw,1.44],lp:[fem?.085:.09,.94]};
  const deco=["decollete","harnais","corset"].includes(O),bare=O==="corset"||O==="harnais"||O==="debardeur",longC=["manteau","fourrure","pirate"].includes(O),robeL=O==="robe"||O==="toge",
    skirt=lg==="jupe"||lg==="collants"||lg==="chaussettes",top=deco?C1:O==="tshirt"||O==="sweat"||O==="bomber"||O==="cuir"?(O==="cuir"?C2:C1):C1,cloth=(r)=>r*1.08;
  const sw=(fem?.92:1.05)*bw;
  // ---- corps (lissé)
  sph(S,T({y:.95,sx:(fem?1.22+hp*.25:1.05)*bw,sz:.78}),.15,skirt||lg==="short"?L.lc:L.lc,16,10);
  cyl(S,T({y:.98,sx:1.12*sw,sz:.74}),fem?.135:.15,fem?.112:.14,.17,16,bare&&O!=="harnais"?C1:top);
  if(O==="harnais"||O==="tactique"&&fem){cyl(S,T({y:1.08,sx:1.12*sw,sz:.74}),fem?.114:.14,fem?.113:.14,.08,16,O==="harnais"?sk:top)}
  cyl(S,T({y:1.15,sx:1.15*sw,sz:.76}),fem?.113:.14,fem?.13:.16,.23,16,top);
  cyl(S,T({y:1.38,sx:1.3*sw,sz:.74}),fem?.13:.16,.1,.1,16,bare?sk:top);
  for(const sx of[-1,1])sph(S,T({x:sx*s.ap[0]*.92,y:1.435,sz:.9}),.056*bw,bare||O==="tshirt"&&false?sk:top,12,8);
  cyl(S,T({y:1.46}),.044,.04,.15,12,sk);
  if(fem&&cs>0){const r=.04+cs*.045,cy=1.28-cs*.02,cz=-.06-cs*.014;for(const sx of[-1,1]){const x=sx*(.062+cs*.012);
      if(deco){sph(S,T({x,y:cy,z:cz,sx:1,sy:.95,sz:.9}),r,sk,14,9);sph(S,T({x:x*1.03,y:cy-r*.4,z:cz-.004,sy:.78,sz:.92}),r*1.07,C1,14,9)}else sph(S,T({x,y:cy,z:cz,sy:.9,sz:.78}),r*1.03,top,14,9)}}
  if(deco)box(S,T({y:1.27,z:-.1-cs*.01}),.07+cs*.03,.18,.03,sk);
  if(!fem&&!bare)for(const sx of[-1,1])sph(S,T({x:sx*.07,y:1.3,z:-.08,sz:.5}),.07*bw,top,10,6);
  // ---- tête (lissée)
  const s0=S.d.length;
  const H0=1.72;sph(S,T({y:H0,sy:1.1,sz:1.04}),.112,sk,18,12);sph(S,T({y:H0-.06,z:-.012,sx:.74,sy:.74,sz:.88}),.092,sk,14,9);for(const sx of[-1,1])sph(S,T({x:sx*.11,y:H0-.005,sx:.35,sz:.7}),.03,sk,8,5);
  const s1=S.d.length,f0=F.d.length;
  // ---- visage (facettes nettes)
  const fz=-.116,ey=H0-.008,lash="#1a1018";
  for(const sx of[-1,1]){const x=sx*.044,ry=sx*.42,eh=L.eyes==="fins"?.026:L.eyes==="grands"||fem?.052:.04,ew=.04;
    if(L.eyes==="souriants"){box(F,T({x:x-.008,y:ey,z:fz+.004,ry,rz:.45}),.024,.006,.006,lash);box(F,T({x:x+.008,y:ey,z:fz+.004,ry,rz:-.45}),.024,.006,.006,lash)}
    else{box(F,T({x,y:ey-eh*.45,z:fz+.004,ry}),ew*.92,eh*.82,.004,"#f4f2f6");sph(F,T({x:x+sx*.002,y:ey-eh*.42,z:fz+.001,ry,sx:.62,sy:1,sz:.2}),eh*.5,L.eyeC,10,6);sph(F,T({x:x+sx*.002,y:ey-eh*.5,z:fz-.002,ry,sx:.6,sy:.6,sz:.2}),eh*.32,dkc(L.eyeC,.45),8,5);sph(F,T({x:x+sx*.002,y:ey-eh*.44,z:fz-.004,ry,sx:.6,sz:.2}),eh*.16,"#0a0608",6,4);
      box(F,T({x:x-sx*.004,y:ey-eh*.12,z:fz-.003,ry,w:-1}),.009,.009,.003,"#ffffff");box(F,T({x,y:ey+eh*.5,z:fz+.002,ry,rz:-sx*(L.eyes==="percants"?.25:.1)}),ew+.012,fem?.009:.006,.006,lash);
      if(fem)box(F,T({x:x+sx*.022,y:ey+eh*.42,z:fz+.004,ry,rz:-sx*.55}),.014,.006,.005,lash);box(F,T({x,y:ey-eh*.02,z:fz+.003,ry}),ew*.8,.003,.004,dkc(sk,.7))}
    const bw2={normal:[.04,.006,.12],epais:[.044,.01,.1],fins:[.04,.004,.16],fronces:[.044,.008,-.3]}[L.brows]||[.04,.006,.12];box(F,T({x,y:H0+.042,z:fz+.008,ry,rz:-sx*bw2[2]}),bw2[0],bw2[1],.005,HC)}
  box(F,T({y:H0-.045,z:fz-.004,rx:-.3}),.008,L.nose==="pointu"?.02:.014,.008,dkc(sk,.82));
  const mc=fem?"#c84858":"#9a4a4a";if(L.mouth==="grand"){box(F,T({y:H0-.083,z:fz+.016}),.03,.012,.004,"#5a1a1a")}else if(L.mouth==="moue")sph(F,T({y:H0-.082,z:fz+.016,sz:.4}),.007,mc,5,3);
  else{box(F,T({x:-.008,y:H0-.082,z:fz+.017,rz:L.mouth==="sourire"||fem?-.25:0}),.016,.004,.004,mc);box(F,T({x:.008,y:H0-.082,z:fz+.017,rz:L.mouth==="sourire"||fem?.25:0}),.016,.004,.004,mc)}
  if(fem)for(const sx of[-1,1])sph(F,T({x:sx*.06,y:H0-.048,z:fz+.024,sy:.5,sz:.2}),.011,mixc(sk,"#ff8090",.35),6,4);
  if(L.mark==="cicatrice")box(F,T({x:.043,y:ey,z:fz-.004,rz:.3}),.005,.07,.004,"#c86a6a");if(L.mark==="rousseur")for(let i=0;i<8;i++)box(F,T({x:(i<4?-1:1)*(.03+(i%4)*.01),y:H0-.04-(i%2)*.006,z:fz+.01}),.004,.004,.004,"#a8603a");
  if(L.mark==="guilde")box(F,T({x:.075,y:H0-.05,z:fz+.04,ry:-.7}),.025,.025,.004,"#c0303a");if(L.mark==="peinture")for(const sx of[-1,1])box(F,T({x:sx*.06,y:H0-.03,z:fz+.02,ry:sx*.5}),.035,.008,.004,"#3a6ad8");
  // ---- cheveux (mèches)
  const blade=(x,y,z,t,a,len,w,col,tipc)=>{const rz=-t,ry=-a,d=ap(T({rz,ry}),[0,1,0]),k=tipc?.65:1;cyl(F,T({x,y,z,rz,ry,sx:1,sz:.45}),w,w*.45,len*k,6,col);cyl(F,T({x:x+d[0]*len*k,y:y+d[1]*len*k,z:z+d[2]*len*k,rz,ry,sz:.45}),w*.45,0,len*(1-k)+.01,6,tipc||col)};
  const tip=L.tips==="pointes"?TC:null,Hs=L.hair;
  const capH=()=>{sph(F,T({y:H0+.02,z:.012,sy:1.08,sz:1.1}),.123,HC,16,10)};
  const bangs=(n,len,spread)=>{for(let i=0;i<n;i++){const u=(i/(n-1)-.5)*2,x=u*.075*(spread||1);blade(x,H0+.105,-.088,2.95-Math.abs(u)*.2,-Math.PI/2+u*.6,len*.72*(1-Math.abs(u)*.1),.026,HC,tip)}};
  const sides=(len)=>{for(const sx of[-1,1])for(let i=0;i<3;i++){blade(sx*(.112+i*.004),H0+.06,-.03+i*.045,2.98,sx>0?.12:Math.PI-.12,len-i*.02,.03,HC,tip)}};
  const back=(len,n)=>{for(let i=0;i<n;i++){const a=Math.PI*(.15+.7*i/(n-1));blade(Math.cos(a)*.1,H0+.08,Math.sin(a)*.09+.03,3.0,a,len,.04,HC,tip)}};
  if(Hs!=="rase")capH();
  if(Hs==="rase")sph(F,T({y:H0+.012,z:.008,sy:1.08,sz:1.08}),.117,HC,14,8);
  else if(Hs==="bob"||Hs==="milong"){bangs(7,.1);sides(.17);back(.15,7)}
  else if(Hs==="long"||Hs==="boucles"){bangs(7,.1);sides(.34);back(.55,9);if(Hs==="boucles")for(let i=0;i<10;i++){const a=Math.PI*(.1+.8*i/9);sph(F,T({x:Math.cos(a)*.11,y:1.25,z:Math.sin(a)*.09+.04}),.035,tip||HC,6,4)}}
  else if(Hs==="queue"||Hs==="pony2"){bangs(6,.09);sides(.15);const py=Hs==="pony2"?H0+.11:H0+.02;sph(F,T({y:py,z:.1}),.03,C2,6,4);for(let i=0;i<5;i++)blade(-.02+i*.01,py,.12,2.75+i*.04,Math.PI/2,.42,.035,HC,tip)}
  else if(Hs==="couettes"||Hs==="tresses"){bangs(7,.1);for(const sx of[-1,1]){sph(F,T({x:sx*.1,y:H0+.06,z:.03}),.025,C2,6,4);if(Hs==="tresses")for(let i=0;i<8;i++)sph(F,T({x:sx*.1,y:H0-.02-i*.045,z:-.01}),.028,i>5&&tip?tip:HC,6,4);else for(let i=0;i<4;i++)blade(sx*.11,H0+.06,.03+i*.008,2.6,sx>0?0:Math.PI,.4,.035,HC,tip)}back(.12,5)}
  else if(Hs==="chignon"){bangs(6,.08);sides(.12);sph(F,T({y:H0+.12,z:.07}),.06,HC,10,6);back(.08,5)}
  else if(Hs==="meche"||Hs==="meche2"){for(let i=0;i<6;i++)blade(-.06+i*.025,H0+.1,-.088,2.75,-Math.PI/2-.55,.17-i*.01,.032,HC,tip);sides(.14);back(.12,7)}
  else if(Hs==="pics"||Hs==="sauvage"||Hs==="crete"){for(let i=0;i<14;i++){const a=i/14*6.2832;blade(Math.cos(a)*.08,H0+.09,Math.sin(a)*.08+.01,.9+Math.max(0,Math.sin(a))*.7,a,.16,.04,HC,tip)}bangs(5,.08)}
  else{for(let i=0;i<12;i++){const a=i/12*6.2832;if(Math.sin(a)<-.6)continue;blade(Math.cos(a)*.1,H0+.08,Math.sin(a)*.09+.015,2.55+Math.max(0,Math.sin(a))*.3,a,Hs==="anime"?.15:.1,.04,HC,tip)}bangs(6,Hs==="anime"?.11:.07,1.1);for(let i=0;i<5;i++){const a=i/5*6.28;blade(Math.cos(a)*.05,H0+.125,Math.sin(a)*.05,.6,a,.06,.035,HC,null)}}
  if(L.tips==="meche")blade(.04,H0+.1,-.09,2.85,-Math.PI/2-.2,.14,.02,TC,null);
  // ---- chapeaux
  if(L.hat==="mage"){cyl(F,T({y:H0+.09}),.22,.22,.015,16,C1);cyl(F,T({y:H0+.1,rx:-.1}),.12,0,.32,12,C1);cyl(F,T({y:H0+.1}),.125,.125,.035,12,C3)}
  if(L.hat==="bandeau")cyl(F,T({y:H0+.035}),.124,.124,.025,14,C2);if(L.hat==="bonnet"){sph(F,T({y:H0+.05,sy:.85}),.13,C2,12,6);cyl(F,T({y:H0+.01}),.13,.13,.045,14,dkc(C2,.8))}
  if(L.hat==="casquette"){sph(F,T({y:H0+.05,sy:.6}),.126,C2,12,6);box(F,T({y:H0+.05,z:-.14,rx:.12}),.13,.012,.1,C2)}if(L.hat==="fleurs")for(let i=0;i<10;i++){const a=i/10*6.28;sph(F,T({x:Math.cos(a)*.11,y:H0+.08,z:Math.sin(a)*.11}),.02,["#ff8ad8","#ffffff","#ffd84a"][i%3],4,2)}
  if(L.hat==="couronne"){cyl(F,T({y:H0+.1}),.08,.08,.035,10,"#ffd84a");for(let i=0;i<6;i++){const a=i/6*6.28;cyl(F,T({x:Math.cos(a)*.075,y:H0+.135,z:Math.sin(a)*.075}),.015,0,.05,4,"#ffd84a")}}
  if(L.hat==="casque"){sph(S,T({y:H0+.01,sy:1.1}),.135,"#9aa0aa",14,9);box(F,T({y:H0-.005,z:-.13}),.14,.02,.02,"#1a1a1a")}
  {const X=L.extra||"aucun",cat=X==="chat"||X==="chat_casque",fox=X==="renard",hph=X==="casque_audio"||X==="chat_casque",ec=fox?"#e8902a":HC;
    if(cat||fox)for(const sx of[-1,1]){cyl(F,T({x:sx*.075,y:H0+.09,z:.01,rz:-sx*.35,sz:.55}),.05,0,fox?.12:.095,6,ec);cyl(F,T({x:sx*.075,y:H0+.095,z:-.012,rz:-sx*.35,sz:.3}),.03,0,fox?.08:.065,6,"#f4b0c0")}
    if(hph){for(let i=0;i<9;i++){const a=Math.PI*(i/8);cyl(F,T({x:Math.cos(a)*.13,y:H0+.01+Math.sin(a)*.12,z:.0,rz:a-Math.PI/2}),.012,.012,.05,6,C3)}for(const sx of[-1,1]){cyl(F,T({x:sx*.12,y:H0-.005,z:0,rz:sx*Math.PI/2}),.045,.045,.035,12,"#f4f4f8");cyl(F,T({x:sx*.155,y:H0-.005,rz:sx*Math.PI/2}),.03,.03,.008,10,C2)}}}
  {const k=1.13,ky=H0-.13;for(const[g,a,b]of[[S,s0,s1],[F,f0,F.d.length]]){const d=g.d;for(let i=a;i<b;i+=10){d[i]*=k;d[i+1]=ky+(d[i+1]-ky)*k+.012;d[i+2]*=k}}}
  // ---- tenues (par-dessus le corps)
  const coat=(y0,col,open)=>{cyl(S,T({y:y0,sx:1.15*sw,sz:.8}),fem?.2+hp*.03:.2,fem?.14:.16,.98-y0+.04,16,col);if(open)box(F,T({y:y0+.02,z:-.125}),.03,.98-y0,.01,top)};
  const belt=(y,col)=>{cyl(F,T({y,sx:1.16*sw,sz:.78}),(fem?.125:.148)+.004,(fem?.125:.148)+.004,.035,16,col);box(F,T({y:y+.002,z:-.12}),.035,.04,.01,"#d8c070")};
  if(longC){coat(.38,C1,true);belt(1.0,C2);for(const sx of[-1,1])box(F,T({x:sx*.05,y:1.15,z:-.128,rz:sx*.3}),.022,.25,.01,C3);if(O==="fourrure")for(let i=0;i<12;i++){const a=i/12*6.28;sph(F,T({x:Math.cos(a)*.13,y:1.47,z:Math.sin(a)*.1}),.04,C3,6,4)}
    if(O==="manteau")cyl(F,T({y:1.44}),.09,.12,.12,12,C1);if(O==="pirate")for(let i=0;i<4;i++)sph(F,T({x:.03,y:1.05+i*.07,z:-.128}),.01,"#ffd84a",4,2)}
  else if(robeL){coat(.04,C1,false);cyl(F,T({y:.04}),.205,.2,.03,16,C3);belt(1.0,C2);if(O==="robe")sph(F,T({y:1.5,z:.1,sy:.7,sz:.6}),.13,C2,8,5)}
  else if(O==="tunique"){coat(.7,C1,false);belt(.98,C3)}
  else if(O==="armure"){box(S,T({y:1.12,z:-.04}),.26*sw,.3,.2,C1);for(const sx of[-1,1]){sph(S,T({x:sx*s.ap[0],y:1.46,sy:.75}),.09,C1,12,7);cyl(F,T({x:sx*s.ap[0],y:1.43}),.095,.095,.015,10,C3)}for(let i=-2;i<=2;i++)box(F,T({x:i*.06,y:.78,z:-.12,rx:-.12}),.055,.16,.02,C1);belt(.97,C2)}
  else if(O==="kimono"){coat(.1,C1,false);cyl(F,T({y:.94,sx:1.16*sw,sz:.78}),.15,.15,.1,16,C2);for(const sx of[-1,1])box(F,T({x:sx*.03,y:1.3,z:-.11,rz:sx*.45}),.02,.2,.01,C3)}
  else if(O==="uniforme"){for(const sx of[-1,1])box(F,T({y:1.2,z:-.118,rz:sx*.6}),.02,.35,.008,C3);belt(.98,C3);cyl(F,T({y:1.44}),.085,.1,.08,12,C1)}
  else if(O==="combat"){for(let i=0;i<3;i++)box(F,T({y:1.05+i*.08,z:-.117}),.17,.012,.008,C2);belt(.97,C3)}
  else if(O==="bomber"||O==="sweat"){cyl(S,T({y:1.0,sx:1.2*sw,sz:.82}),.16,.175,.47,16,C1);cyl(S,T({y:.95,sx:1.2*sw,sz:.82}),.155,.16,.06,16,C2);sph(F,T({y:1.48,z:.08,sy:.6,sz:.6}),.13,C1,10,6);
    if(O==="bomber"){for(const sx of[-1,1])box(F,T({x:sx*.025,y:1.2,z:-.142}),.008,.48,.008,"#d0d0d8");box(F,T({x:.09,y:1.3,z:-.13,w:-1}),.04,.015,.008,C3)}else{box(F,T({y:1.05,z:-.14}),.16,.08,.012,C1);for(const sx of[-1,1])cyl(F,T({x:sx*.03,y:1.25,z:-.142}),.005,.005,.15,4,C3)}}
  else if(O==="tshirt"){cyl(S,T({y:1.0,sx:1.18*sw,sz:.8}),.15,.168,.45,16,C1);cyl(F,T({y:1.44}),.05,.055,.02,12,C2)}
  else if(O==="cuir"){for(const sx of[-1,1]){box(S,T({x:sx*.075*sw,y:1.0,z:-.07}),.1*sw,.46,.13,C1);box(F,T({x:sx*.055,y:1.37,z:-.12,rz:sx*.5}),.05,.12,.01,C1)}cyl(S,T({y:1.0,sx:1.2*sw,sz:.82,}),.158,.17,.45,16,C1);box(S,T({y:1.15,z:-.1}),.08*sw,.3,.06,C2)}
  else if(O==="veste"||O==="tactique"){cyl(S,T({y:1.13,sx:1.2*sw,sz:.82}),.15,.168,.33,16,C1);cyl(F,T({y:1.43}),.065,.075,.12,12,C1);belt(.98,"#1a1a1a");
    if(O==="tactique"){for(let i=0;i<5;i++){const a=i/5*6.28;cyl(F,T({x:Math.cos(a)*.072,y:1.5,z:Math.sin(a)*.072,rz:-Math.cos(a)*1.3,ry:0,rx:Math.sin(a)*1.3}),.008,0,.04,4,"#d8d8e0")}for(const sx of[-1,1]){box(F,T({x:sx*.09,y:1.18,z:-.13}),.03,.07,.008,C2);box(F,T({x:sx*.12,y:1.3,z:-.05,rz:sx*.2}),.015,.35,.17,"#1a1a1a")}
      if(fem||skirt){cyl(S,T({y:.7,sx:1.22,sz:.85}),.25,.17,.28,16,C1);box(F,T({x:.1,y:.75,z:-.17}),.06,.24,.01,C2)}}else box(F,T({y:1.1,z:-.14}),.06,.3,.01,C2)}
  else if(O==="infirmiere"){cyl(S,T({y:.62,sx:1.18,sz:.84}),.215+hp*.02,.15,.38,16,C1);cyl(S,T({y:1.0,sx:1.17*sw,sz:.8}),.148,.168,.45,16,C1);cyl(F,T({y:.62,sx:1.18,sz:.84}),.217+hp*.02,.217+hp*.02,.02,16,C2);
    cyl(F,T({y:1.43}),.058,.062,.09,12,"#1a1a22");box(F,T({y:1.37,z:-.07}),.06,.06,.012,"#1a1a22");box(F,T({y:1.37,z:-.077}),.03,.008,.004,"#ffffff");box(F,T({y:1.37,z:-.077}),.008,.03,.004,"#ffffff");
    for(const sx of[-1,1]){box(F,T({x:sx*.115,y:1.05,z:-.02,rz:sx*.05}),.02,.3,.16,"#1a1a22");box(F,T({x:sx*.09,y:.88,z:-.145,rz:-sx*.4}),.008,.2,.006,C2);box(F,T({x:sx*.17,y:.88,z:.0}),.05,.06,.07,"#f4f4f8");box(F,T({x:sx*.17,y:.91,z:-.02}),.02,.03,.075,"#d8b040")}
    const cc=mixc(C3,"#ffffff",.35);box(F,T({y:.5,z:.13,rx:.1}),.3,.5,.012,cc);for(const sx of[-1,1]){box(F,T({x:sx*.18,y:.5,z:-.02,rz:sx*.12,ry:sx*.3}),.012,.48,.2,cc);box(F,T({x:sx*.17,y:.52,z:-.12,rz:sx*.1}),.05,.46,.012,C2)}}
  else if(O==="decollete"){belt(.98,C3)}else if(O==="corset"){for(let i=0;i<5;i++)box(F,T({y:1.0+i*.045,z:-.118}),.03,.006,.006,C3);belt(.97,C3)}
  else if(O==="harnais"){for(const sx of[-1,1]){box(F,T({x:sx*.05,y:1.34,z:-.12,rz:sx*.5}),.01,.16,.008,"#111111");box(F,T({x:sx*.07,y:1.13,z:-.118,rz:-sx*.2}),.01,.16,.008,"#111111")}sph(F,T({y:1.22,z:-.13,w:-.4}),.012,"#c8c8d0",5,3);belt(.95,"#111111")}
  else if(O==="debardeur")belt(.97,C2);
  if(skirt&&!robeL&&!longC&&O!=="tactique"&&O!=="infirmiere")cyl(S,T({y:lg==="collants"?.72:.66,sx:1.2,sz:.86}),lg==="collants"?.235:.26,.17,lg==="collants"?.27:.33,16,L.lc);
  // ---- accessoires
  const A=L.acc;if(A==="echarpe"){cyl(S,T({y:1.47}),.07,.075,.06,12,C2);box(F,T({x:.05,y:1.25,z:-.13,rz:-.1}),.045,.22,.015,C2)}
  if(A==="cape")box(F,T({y:.45,z:.14,rx:.07}),.36,1.0,.015,C2);if(A==="plastron")box(S,T({y:1.15,z:-.08}),.22,.22,.08,C3);if(A==="sangle")box(F,T({y:1.15,z:-.13,rz:.65}),.025,.42,.01,"#5a3a20");
  if(A==="medaillon"){cyl(F,T({y:1.44}),.06,.06,.01,10,C3);sph(F,T({y:1.31,z:-.13,w:-1.2}),.018,"#7fe8ff",6,4)}if(A==="col")for(let i=0;i<10;i++){const a=i/10*6.28;sph(F,T({x:Math.cos(a)*.1,y:1.48,z:Math.sin(a)*.09}),.04,"#e8dcc0",6,4)}
  if(A==="choker"){cyl(F,T({y:1.52}),.047,.047,.02,12,"#1a1a1a");for(let i=0;i<5;i++){const a=Math.PI*(1.2+i*.15);cyl(F,T({x:Math.cos(a)*.05,y:1.53,z:Math.sin(a)*.05,rz:-Math.cos(a)*1.4,rx:Math.sin(a)*1.4}),.005,0,.02,4,"#d8d8e0")}}
  if(L.extra==="chat"||L.extra==="renard"||L.extra==="chat_casque"){const fox=L.extra==="renard",tc=fox?"#e8902a":HC;for(let i=0;i<9;i++){const t=i/8,y=.9-Math.sin(t*2.6)*.25+t*.2,z=.13+t*.32;sph(S,T({x:Math.sin(t*3)*.03,y,z}),(fox?.05:.028)*(1-t*.3)+(fox&&i>5?.01:0),i>6?(fox?"#ffffff":dkc(tc,.4)):tc,8,5)}}
  if(A==="sac"){box(F,T({y:1.0,z:.16}),.2,.26,.1,C2);for(const sx of[-1,1])box(F,T({x:sx*.07,y:1.18,z:0}),.02,.3,.3,"#2a2a2a")}
  // ---- corps final
  s.body=upload(joinGeo(smoothGeo(S),F));
  // ---- bras (épaule→coude, coude→main : articulés)
  const arm=right=>{const g=new Geo(),f=new Geo(),g2=new Geo(),f2=new Geo(),sl=L.arms,fish=sl==="resille",slv=O==="tshirt"||O==="infirmiere"?"courtes":["bomber","sweat","cuir","veste","tactique","armure","manteau","fourrure","pirate","robe","toge","kimono","uniforme","combat"].includes(O)&&sl!=="nues"&&sl!=="courtes"?"manches":sl;
    const blk=O==="infirmiere"?"#1a1a22":null,upC=blk?(slv==="nues"?sk:C1):bare&&slv!=="manches"&&!fish?sk:fish?mixc(sk,"#111111",.55):slv==="nues"?sk:C1,loC=blk?blk:slv==="manches"||sl==="gants"||sl==="brassards"?C1:fish?mixc(sk,"#111111",.55):sk,wide=O==="kimono"||O==="robe"||O==="toge",pf=O==="bomber"||O==="sweat"?1.35:1;
    cyl(g,T({y:-.3}),.043*bw*pf,.054*bw*pf,.3,12,blk&&slv!=="nues"?blk:upC);if(O==="infirmiere"||O==="tshirt")cyl(g,T({y:-.17}),.06*bw,.064*bw,.17,12,C1);sph(g,T({y:0}),.054*bw,O==="infirmiere"?C1:upC,10,6);
    sph(g2,T({y:0}),.044*bw*pf,loC,10,6);cyl(g2,T({y:-.27}),(wide?.075:.034)*pf,(wide?.06:.045)*bw*pf,.27,12,loC);
    sph(g2,T({y:-.32,sy:1.35,sz:.7}),.034,sl==="gants"?"#1a1414":sk,10,6);for(let i=0;i<4;i++)box(f2,T({x:-.02+i*.013,y:-.38,z:-.008}),.009,.045,.012,sl==="gants"?"#1a1414":sk);
    if(sl==="brassards")cyl(f2,T({y:-.23}),.05,.05,.1,10,C3);if(sl==="bandages")for(let i=0;i<3;i++)cyl(f2,T({y:-.25+i*.06}),.048,.048,.015,10,"#f0ece0");if(O==="tactique"||O==="infirmiere")cyl(f2,T({y:-.25}),.05,.05,.035,10,O==="infirmiere"?C2:"#c8c8d0");
    if(right&&L.mark==="guilde")box(f,T({x:.05,y:-.15}),.008,.05,.04,"#b01a2a");return[upload(joinGeo(smoothGeo(g),f)),upload(joinGeo(smoothGeo(g2),f2))]};
  {const a=arm(false),b2=arm(true);s.arm=a[0];s.fore=a[1];s.armR=b2[0];s.foreR=b2[1]}
  // ---- jambes (hanche→genou, genou→pied : articulées)
  const leg=new Geo(),lf=new Geo(),shin=new Geo(),sf=new Geo(),tights=lg==="collants",socks=lg==="chaussettes",skinLeg=lg==="short"||lg==="jupe"||socks,thC=tights?mixc(sk,"#1a1414",.7):skinLeg?sk:L.lc,caC=socks?"#f4f4f8":thC,ft=fem?1+hp*.15:1,bag=lg==="cargo"||lg==="bouffant"?1.3:lg==="jogger"?1.12:1;
  cyl(leg,T({y:-.46}),.058*bag,.078*ft*bag,.46,14,thC);sph(leg,T({y:-.03,sx:1.05,sz:.95}),.082*ft*bag,lg==="short"?L.lc:thC,12,7);
  if(socks){cyl(leg,T({y:-.46}),.06,.07,.3,14,"#f4f4f8");cyl(lf,T({y:-.17}),.072,.072,.02,12,C2)}
  sph(shin,T({y:0}),.058*bag,caC,10,6);cyl(shin,T({y:-.4}),.034*(bag>1?1.25:1),.056*bag,.4,14,caC);sph(shin,T({y:-.14,sy:1.6,sz:.95}),.05*bag,caC,10,6);
  if(lg==="short")cyl(leg,T({y:-.2}),.084,.086,.2,14,L.lc);if(lg==="armure"){box(sf,T({y:-.04,z:-.055}),.09,.2,.03,C3);box(sf,T({y:-.34,z:-.04}),.08,.3,.03,L.lc)}
  if(lg==="cargo")box(lf,T({x:.075,y:-.3}),.03,.1,.08,dkc(L.lc,.8));if(lg==="jogger"||lg==="cargo")cyl(sf,T({y:-.41}),.05,.05,.04,10,dkc(L.lc,.85));
  if(L.acc==="jarretieres")for(const y of[-.22,-.3])cyl(lf,T({y}),.083*ft,.083*ft,.018,12,"#111111");
  const sh=L.shoes,o=.46;if(sh==="plateformes"){box(sf,T({y:-.96+o,z:-.03}),.1,.08,.2,C2);cyl(shin,T({y:-.9+o}),.052,.05,.16,12,"#1a1a1a");box(sf,T({y:-.89+o,z:-.06}),.085,.07,.15,"#1a1a1a");box(sf,T({y:-.87+o,z:-.135}),.03,.04,.01,C2)}
  else if(sh==="baskets"){box(sf,T({y:-.96+o,z:-.03}),.1,.04,.22,"#f2f2f2");box(sf,T({y:-.92+o,z:-.03}),.09,.07,.2,C2);cyl(shin,T({y:-.9+o}),.048,.046,.08,12,C2)}
  else if(sh==="sandales"){box(sf,T({y:-.96+o,z:-.025}),.08,.02,.2,"#8a5a32");box(sf,T({y:-.93+o,z:-.03}),.072,.04,.18,sk)}
  else{const shc=sh==="chaussures"?"#2a1a12":"#1c1a22";if(sh==="hautes"||sh==="bottes"){cyl(shin,T({y:-.94+o}),.052,.05,sh==="hautes"?.34:.24,12,shc);if(O==="infirmiere")cyl(sf,T({y:-.94+o+.2}),.053,.053,.02,10,C2)}box(sf,T({y:-.95+o,z:-.035}),.088,.065,.2,shc);box(sf,T({y:-.978+o,z:-.03}),.092,.018,.21,"#e8e8ee")}
  s.leg=upload(joinGeo(smoothGeo(leg),lf));s.shin=upload(joinGeo(smoothGeo(shin),sf));
  // ---- taille globale
  s.sc=clamp(L.h||1,.85,1.15);return s};
/* taille globale : on étire le rendu via drawChar */
{const _dc=drawChar;drawChar=function(s,x,y,z,ry,sc,walk,tint,em,sp){return _dc(s,x,y,z,ry,sc*(s&&s.sc||1),walk,tint,em,sp)}}
/* PNJ : tailles et silhouettes variées */
{const _nl=npcLookFrom;npcLookFrom=function(o){const L=_nl(o),h=hstr("h"+(o.seed||"")+o.robe);L.h=.94+(h%13)/100;if(L.sex==="femme"){L.chestS=.25+((h>>>4)%60)/100;L.hipsS=.35+((h>>>8)%50)/100;if((h>>>12)%4===0)L.legs="collants";if((h>>>14)%5===0)L.shoes="plateformes"}else{L.chestS=0;L.hipsS=.2}if(L.hair==="pony2"&&(h>>>16)%2)L.hair="bob";return L}}

/* ===== Éditeur 3D refait : corps à curseurs, zoom visage/corps, création gratuite ===== */
{const _owns=owns;owns=function(c,id){if(STY&&STY.mode==="create")return true;return _owns(c,id)}}
let styT=0;const styRe=()=>{clearTimeout(styT);styT=setTimeout(rebuildHero,90)};
{const _r=rSty;rSty=function(){const corps=STY.cat==="corps";if(corps)STY.cat="build";_r();if(corps)STY.cat="corps";const ov=$("styv"),L=P.look,fem=(L.sex||P.g)==="femme";
  const sc=ov.querySelector(".scats");if(sc){const b=document.createElement("button");b.textContent="Corps";b.dataset.c="corps";b.className=corps?"on":"";sc.prepend(b);sc.querySelectorAll("button").forEach(x=>{if(corps&&x.dataset.c==="build")x.classList.remove("on");x.onclick=()=>{STY.cat=x.dataset.c;click();rSty()}})}
  if(STY.mode==="create"){const h3=ov.querySelector("h3");if(h3)h3.textContent="Crée ton personnage";const p=ov.querySelector(".sty>p");if(p)p.textContent="Tout est gratuit pendant la création. Tu pourras changer de style plus tard chez les tailleurs."}
  const z=ov.querySelector(".srot");if(z){z.innerHTML='<button class="ghost" data-z="v">🙂 Visage</button><button class="ghost" data-z="b">🧍 Corps entier</button><button class="ghost" data-r="-1">⟲</button><button class="ghost" data-r="1">⟳</button>';
    z.querySelectorAll("[data-z]").forEach(e=>e.onclick=()=>{STY.zd=e.dataset.z==="v"?1.1:3.4;STY.zy=e.dataset.z==="v"?1.68:1.0});z.querySelectorAll("[data-r]").forEach(e=>e.onclick=()=>{pl.ry+=+e.dataset.r*.6})}
  if(STY.mode==="create"&&$("styOk")){const o=$("styOk").onclick;$("styOk").textContent="Commencer l'aventure ▸";$("styOk").onclick=()=>{P.own=P.own||[];for(const x of CAT){const id=L[x[0]];if(x[2][id]&&x[2][id][1]&&!P.own.includes(x[0]+":"+id))P.own.push(x[0]+":"+id)}o()}}
  if(!corps)return;const sl=(k,lab,mn,mx,st,v,fmt2)=>'<div class="cslide"><span>'+lab+'</span><input type="range" min="'+mn+'" max="'+mx+'" step="'+st+'" value="'+v+'" data-s="'+k+'"><output>'+fmt2(v)+"</output></div>";
  const cs=L.chestS>=0?L.chestS:({plate:0,legere:.35,marquee:.6,genereuse:.85}[L.chest]??(fem?.5:0)),hs=L.hipsS>=0?L.hipsS:(fem?.55:.2),pc=v=>Math.round(v*100)+" %";
  let h='<div class="cgen2"><button class="'+(!fem?"on":"")+'" data-sex="homme">♂ Homme</button><button class="'+(fem?"on":"")+'" data-sex="femme">♀ Femme</button></div>'+sl("h","Taille",.88,1.12,.01,L.h||1,v=>Math.round(170*v)+" cm")+
    (fem?sl("chestS","Poitrine",0,1,.02,cs,pc):"")+sl("hipsS","Hanches",0,1,.02,hs,pc)+'<div class="cslide"><span>Carrure</span><div class="cgen2">'+[["mince","Fine"],["normale","Normale"],["athletique","Athlétique"]].map(o=>'<button class="'+(L.build===o[0]?"on":"")+'" data-build="'+o[0]+'">'+o[1]+"</button>").join("")+"</div></div>";
  const so=ov.querySelector(".sopts");so.innerHTML=h;so.style.display="block";
  so.querySelectorAll("[data-s]").forEach(e=>e.oninput=()=>{L[e.dataset.s]=+e.value;e.nextElementSibling.textContent=e.dataset.s==="h"?Math.round(170*e.value)+" cm":pc(+e.value);styRe()});
  so.querySelectorAll("[data-sex]").forEach(e=>e.onclick=()=>{L.sex=e.dataset.sex;P.g=L.sex;if(L.sex==="homme")L.chestS=0;else if(!(L.chestS>0))L.chestS=.5;click();rebuildHero();rSty()});
  so.querySelectorAll("[data-build]").forEach(e=>e.onclick=()=>{L.build=e.dataset.build;click();rebuildHero();rSty()})}}
{const _se=styleEditor;styleEditor=function(m,n){_se(m,n);STY.zd=3.4;STY.zy=1.0}}
{const _st=startNew;startNew=function(){_st();if(P)P.needCreate=1}}
{const _u3=update;update=function(dt){_u3(dt);if(P&&P.needCreate&&LI&&!D&&!panel&&!BT){P.needCreate=0;styleEditor("create");STY.cat="corps";rSty()}}}
{const _so=$("styv");void _so}
