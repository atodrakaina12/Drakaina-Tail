/* ===== Intérieurs variés, passages secrets, château de Mercuria, grotte de Tenrya ===== */
Object.assign(IKIND,{mercuria:{n:"Château de Mercuria",w:64,d:72,h:12},grotte:{n:"Grande grotte de Tenrya",w:240,d:300,h:45},cascade:{n:"Grotte derrière la cascade",w:16,d:18,h:7}});
function rngS(s){s=(s>>>0)||1;return()=>{s=(s*1664525+1013904223)>>>0;return s/4294967296}}
function IBld(g){const H={};
  H.B=(x,z,ww,dd,hh,c,y,coll,o)=>{box(g,T(Object.assign({x:IX+x,y:y||0,z},o||{})),ww,hh,dd,c);if(coll)addB(IX+x-ww/2,z-dd/2,IX+x+ww/2,z+dd/2)};
  H.C=(x,z,rb,rt,hh,seg,c,y,o)=>cyl(g,T(Object.assign({x:IX+x,y:y||0,z},o||{})),rb,rt,hh,seg,c);
  H.S=(x,y,z,r,c,o,a,b)=>sph(g,T(Object.assign({x:IX+x,y,z},o||{})),r,c,a||6,b||4);
  const B=H.B,wood="#7a4f2c",dark="#4a2e1a";H.wood=wood;H.dark=dark;
  H.table=(x,z,ww,dd,c)=>{B(x,z,ww,dd,.12,c||wood,.78,true);for(const sx of[-1,1])for(const sz of[-1,1])B(x+sx*(ww/2-.15),z+sz*(dd/2-.15),.12,.12,.78,dark)};
  H.chair=(x,z,c)=>{B(x,z,.5,.5,.08,c||wood,.45);B(x,z+.22,.5,.06,.6,c||wood,.45);for(const sx of[-.2,.2])for(const sz of[-.2,.2])B(x+sx,z+sz,.06,.06,.45,dark)};
  H.shelf=(x,z,ww,rot,hh)=>{hh=hh||2.6;const o=rot?{ry:Math.PI/2}:{};B(x,z,rot?.5:ww,rot?ww:.5,hh,dark,0,true);const n=Math.round(hh/.65);for(let k=0;k<n;k++){B(x,z,rot?.55:ww+.05,rot?ww+.05:.55,.06,wood,.4+k*.6);for(let q=0;q<6;q++){const u=-ww/2+.25+q*(ww-.5)/5;box(g,T({x:IX+x+(rot?0:u),y:.46+k*.6,z:z+(rot?u:0)}),.18,.28+(q%3)*.04,.22,["#c0392b","#e8d070","#3f8a43","#3a6ad8","#d8a070","#8a4ad8"][(q+k*2)%6])}}void o};
  H.fire=(x,z,c)=>{B(x,z,2.6,1,2.6,c||"#8a7e70",0,true);B(x,z+.45,1.4,.1,1.1,"#2a1a10",.2);H.S(x,.45,z+.4,.4,"#ff8a2a",{w:-2},6,3);B(x,z,3,1.2,.2,dark,2.6)};
  H.rug=(x,z,ww,dd,c)=>{B(x,z,ww,dd,.03,c,0);B(x,z,ww-.3,dd-.3,.035,mixc(c,"#ffffff",.25),0)};
  H.plant=(x,z,s)=>{s=s||1;H.C(x,z,.3*s,.25*s,.5*s,8,"#a85a3a");H.S(x,.9*s,z,.45*s,"#3f8a43",{w:.2});H.S(x+.2*s,1.15*s,z,.3*s,"#5aa846",{w:.2});addC(IX+x,z,.4*s)};
  H.lamp=(x,z,y)=>{H.C(x,z,.04,.04,1.2,4,"#2a2a2a",y);H.S(x,y-.25,z,.28,"#ffd890",{w:-1.8})};
  H.bed=(x,z,c,rot)=>{const ry=rot||0,o={ry},cs=Math.cos(ry),sn=Math.sin(ry),P=(u,v)=>[x+u*cs+v*sn,z-u*sn+v*cs];let p=P(0,0);B(p[0],p[1],rot?2.3:1.5,rot?1.5:2.3,.55,"#e8e0d0",0,true);p=P(0,-1.05);B(p[0],p[1],rot?.2:1.5,rot?1.5:.2,1.1,wood);p=P(0,.3);B(p[0],p[1],rot?1.7:1.4,rot?1.4:1.7,.16,c,.55);p=P(0,-.7);B(p[0],p[1],rot?.5:1,rot?1:.5,.18,"#ffffff",.6);void o};
  H.barrel=(x,z,c)=>{H.C(x,z,.42,.42,1,10,c||"#8a5a32");H.C(x,z,.44,.44,.08,10,"#3a3a3a",.2);H.C(x,z,.44,.44,.08,10,"#3a3a3a",.8);addC(IX+x,z,.45)};
  H.crate=(x,z,s)=>{s=s||.9;B(x,z,s,s,s,"#a8804a",0,true);B(x,z,s+.02,s+.02,.08,"#6a4a2a",s*.45)};
  H.paint=(x,z,ww,hh,side,c)=>{const t=.08;if(side==="n"||side==="s"){B(x,z,ww+.2,t,hh+.2,"#c9a24a",1.4);B(x,z+(side==="n"?.03:-.03),ww,t,hh,c,1.5)}else{B(x,z,t,ww+.2,hh+.2,"#c9a24a",1.4);B(x+(side==="w"?.03:-.03),z,t,ww,hh,c,1.5)}};
  H.candle=(x,z,y)=>{H.C(x,z,.05,.05,.25,5,"#f4ecd8",y);H.S(x,y+.32,z,.06,"#ffd060",{w:-2},4,2)};
  H.torch=(x,z,y,side)=>{H.C(x,z,.06,.04,.6,5,dark,y,{rz:side||0});H.S(x,y+.7,z,.22,"#ff9a3a",{w:-2.2},5,3)};
  H.pillar=(x,z,r,hh,c)=>{H.C(x,z,r,r,hh,10,c||"#e0d8c8");H.C(x,z,r*1.25,r*1.25,.4,10,c||"#e0d8c8");H.C(x,z,r*1.25,r*1.25,.4,10,c||"#e0d8c8",hh-.4);addC(IX+x,z,r+.1)};
  H.web=(x,y,z)=>{for(let i=0;i<5;i++)box(g,T({x:IX+x,y,z,rz:i*.63,w:.1}),.02,.9,.02,"#e8e8f0")};
  return H}
function wallsRect(H,x0,x1,z0,z1,h,c,gaps,th){th=th||.4;const seg=(a,b,fix,along)=>{let cur=a;const gs=(gaps||[]).filter(q=>q.s===along).sort((p,q)=>p.at-q.at);
    for(const q of gs){const g0=q.at-q.w/2,g1=q.at+q.w/2;if(g0>cur){if(along==="n"||along==="s")H.B((cur+g0)/2,fix,g0-cur,th,h,c,0,true);else H.B(fix,(cur+g0)/2,th,g0-cur,h,c,0,true)}
      if(along==="n"||along==="s")H.B(q.at,fix,q.w,th,h-(q.hh||3.2),c,q.hh||3.2);else H.B(fix,q.at,th,q.w,h-(q.hh||3.2),c,q.hh||3.2);cur=g1}
    if(b>cur){if(along==="n"||along==="s")H.B((cur+b)/2,fix,b-cur,th,h,c,0,true);else H.B(fix,(cur+b)/2,th,b-cur,h,c,0,true)}};
  seg(x0,x1,z0,"n");seg(x0,x1,z1,"s");seg(z0,z1,x0,"w");seg(z0,z1,x1,"e")}
function floorTiles(H,x0,x1,z0,z1,c1,c2,s){s=s||2;for(let i=x0;i<x1-.01;i+=s)for(let j=z0;j<z1-.01;j+=s)H.B(i+s/2,j+s/2,s,s,.1,((Math.round(i/s)+Math.round(j/s))&1)?c1:c2,-.1)}
/* ---------- maisons variées ---------- */
const THEMES=["famille","erudit","alchimiste","artiste","pecheur","musicien","forgeron","cuisinier","jardinier","collection"];
const THSAY={famille:["Les enfants courent partout aujourd'hui, fais attention où tu marches !","Ma grand-mère disait que certaines maisons cachent des pièces oubliées…"],erudit:["J'ai lu tous ces livres. Enfin… presque tous. L'un d'eux ne s'ouvre jamais.","Le château de Mercuria possède une bibliothèque immense. On dit qu'un livre y murmure la nuit."],
  alchimiste:["Ne touche pas au chaudron vert ! La dernière fois, le chat est devenu bleu.","Les cristaux de la grotte de Tenrya font d'excellentes potions… si on survit pour les ramasser."],artiste:["Je peins les paysages du royaume. Le plus beau ? La cascade de Mercuria, sans hésiter.","Derrière chaque tableau se cache une histoire. Et parfois… autre chose."],
  pecheur:["Le poisson mord mieux juste avant l'orage.","Un vieux marin m'a parlé d'un trésor enterré sur une plage près d'Akaré. Je n'y crois pas trop."],musicien:["Tu veux une chanson ? Elle parle d'une fille aux cheveux sombres qui chante dans une grotte…","La musique, c'est de la magie qu'on entend."],
  forgeron:["Une bonne lame se forge avec patience. Comme un bon mage.","Il paraît qu'un homme nommé Ato possède une épée que personne n'a jamais vue."],cuisinier:["Goûte-moi ça ! … Ah, c'est encore trop chaud.","Une bonne soupe, et même les tempêtes en mer paraissent douces."],
  jardinier:["Ces fleurs viennent de l'île de Tenrya. Elles brillent un peu la nuit, regarde.","Arrose tes plantes, et elles te le rendront."],collection:["Coquillages, cartes, pierres étranges… Je collectionne tout ce que le royaume oublie.","Cette carte montre un X sur une plage. Je ne sais toujours pas ce qu'il cache."]};
function buildHouse(e,g,H){const R=rngS(e.seed*7+13),w=Math.round((10+R()*6)*2)/2,d=Math.round((8.5+R()*5.5)*2)/2,h=4.1+R()*1.1,X=w/2,Z=d/2,B=H.B;
  const th=e.theme||THEMES[Math.floor(R()*THEMES.length)],wallC=["#efe3cf","#e8d8c0","#f2ece0","#e6cfb8","#dfe6ee","#efe0e6","#e2ecd8","#f0e6c8","#d8d0e8","#e8d4c4"][R()*10|0];
  const fl=R(),wn=["#4a2e1a","#3a4a6a","#5a3a3a","#3a5a3a","#6a5a3a"][R()*5|0];
  if(fl<.45){const c=[["#9a6a3e","#8a5c34"],["#c0905a","#b0804e"],["#7a4a2a","#6a3e22"],["#a87a4a","#9a6e40"]][R()*4|0];for(let i=-X;i<X-.01;i+=.9)B(i+.45,0,.88,d,.1,c[(Math.round(i/.9))&1],-.1)}
  else if(fl<.75){const c=[["#e8e0d0","#5a4a3a"],["#d8c8b0","#a8885a"],["#e0e4e8","#7a8a9a"]][R()*3|0];floorTiles(H,-X,X,-Z,Z,c[0],c[1],1)}else floorTiles(H,-X,X,-Z,Z,"#a8a094","#989084",1.5);
  wallsRect(H,-X,X,-Z,Z,h,wallC,[{s:"s",at:0,w:2.4,hh:2.8}],.3);for(const[x,z,ww,dd]of[[0,-Z+.17,w,.06],[-X+.17,0,.06,d],[X-.17,0,.06,d]])B(x,z,ww,dd,1.1,wn);
  B(0,0,w,d,.2,R()<.5?"#8a6a4a":"#e8e0d4",h);if(R()<.6)for(let i=-X+1;i<X;i+=2.2)B(i,0,.3,d,.35,H.dark,h-.35);
  B(0,Z-.05,2.6,.2,.25,H.dark,2.8);for(const sx of[-1.3,1.3])B(sx,Z-.05,.2,.2,2.8,H.dark);box(g,T({x:IX,y:0,z:Z+.1}),2.2,2.7,.1,"#2a1a10");
  for(let i=-X+2.5;i<X-1.5;i+=4.5)if(R()<.75){B(i,-Z+.2,1.6,.1,1.8,"#a8c8e0",h*.38,false,{w:-.9});B(i,-Z+.24,1.8,.08,.12,H.dark,h*.38+.85)}
  for(let j=-Z+2.5;j<Z-2.5;j+=5)for(const sx of[-1,1])if(R()<.6)B(sx*(X-.2),j,.1,1.6,1.8,"#a8c8e0",h*.38,false,{w:-.9});
  for(let i=-X+3;i<X-1;i+=Math.max(5,w/3))H.lamp(i,0,h-1.2);
  const bedC=["#c0392b","#3a6ad8","#3f8a43","#8a4ad8","#e8a030","#2a8a8a"][R()*6|0],side=R()<.5?-1:1,o=-side;
  H.bed(side*(X-1.1),-Z+1.4,bedC);H.rug(0,.5+R()*1.2,3+R()*2,2+R()*1.5,["#8a3a3a","#3a5a8a","#6a3a8a","#3a7a5a","#a8703a"][R()*5|0]);
  H.paint(side*(X-.2),1,1.4,1,side<0?"w":"e",["#6aa8d8","#e8b060","#8ad070","#d070a0"][R()*4|0]);if(R()<.7)H.plant(o*(X-.7),Z-1.2,.8+R()*.5);
  let secretAt=null;const S=(x,z,lbl)=>{secretAt={x,z,lbl}};
  if(th==="famille"){H.table(o*1.5,-.3,2.4,1.3);for(const dx of[-.7,.7]){H.chair(o*1.5+dx,.75);H.chair(o*1.5+dx,-1.35)}H.fire(0,-Z+.7);S(0,-Z+1.6,"Examiner la cheminée");B(side*(X-2.8),-Z+.8,1,.8,1.2,"#e8d8b0",0,true);for(let i=0;i<4;i++)H.S(side*2+i*.3,.15,2+i*.2,.15,["#e84a4a","#4ae84a","#4a8ae8","#e8e04a"][i])}
  else if(th==="erudit"){H.shelf(o*(X-.4),-1,3,true);H.shelf(0,-Z+.4,3.2);H.shelf(o*(X-.4),2.6,2.2,true);H.table(o*1.3,.5,1.8,1);H.chair(o*1.3,1.3);H.candle(o*1.6,.5,.9);H.S(o*.9,1.15,.4,.3,"#3a8ad8",{},8,5);H.C(o*.9,.4,.04,.04,.86,4,"#8a6a3a",0);S(0,-Z+1.1,"Examiner l'étagère")}
  else if(th==="alchimiste"){H.C(o*1.6,-1,.9,.7,.8,12,"#3a3a3a");H.C(o*1.6,-1,.75,.75,.05,12,"#6aff6a",.78,{w:-1.6});for(let i=0;i<5;i++)H.S(o*1.6+Math.cos(i)*.3,1+i*.12,-1+Math.sin(i)*.3,.08,"#9aff9a",{w:-1.6},4,2);
    H.shelf(o*(X-.4),.5,3,true);for(let i=0;i<10;i++)H.S(o*(X-.5),1.05+(i%3)*.6,-.7+(i/3|0)*.6,.1,["#ff4a8a","#4ab0ff","#ffe04a","#b04aff"][i%4],{w:-.8},5,3);for(let i=0;i<5;i++)B(-1+i*.6,-Z+.3,.12,.12,.7,"#5a8a3a",h-1.5);S(o*(X-1),.5,"Examiner les fioles")}
  else if(th==="artiste"){for(let i=0;i<2;i++){const x=o*(.8+i*1.8),z=-.5+i*.6;H.C(x,z,.03,.03,1.6,4,H.wood,0,{rx:-.15});B(x,z-.1,1.1,.06,.8,["#f4ecd8","#e8f0f8"][i],1);B(x,z-.14,.8,.04,.5,["#d86a4a","#4a8ad8"][i],1.15)}
    for(let i=0;i<6;i++)H.C(o*(X-.6),-2+i*.35,.08,.08,.15,6,["#ff4a4a","#4aff4a","#4a4aff","#ffff4a","#ff4aff","#4affff"][i],.8);B(o*(X-.6),-1.1,.6,2.6,.8,H.wood,0,true);H.paint(0,-Z+.2,1.8,1.2,"n","#e8a050");H.paint(o*(X-.2),-1,1.2,.9,o<0?"w":"e","#5a9ad8");S(0,-Z+1,"Examiner le grand tableau")}
  else if(th==="pecheur"){for(let i=0;i<6;i++)for(let k=0;k<4;k++)B(o*(X-.15),-2+i*.4,.03,.03,1.6,"#c8b888",1.2,false);for(let k=0;k<5;k++)B(o*(X-.15),-1,.03,2.4,.03,"#c8b888",1.2+k*.4);H.barrel(o*(X-1),2);H.barrel(o*(X-1.9),2.3,"#6a4a2a");
    B(o*1,-Z+.6,2.6,.15,.15,"#8a6a3a",1.8);for(let i=0;i<4;i++)H.S(o*(0+i*.6),1.55,-Z+.6,.15,"#8aa8c0",{sx:2.2},5,3);H.C(0,.3,.05,.04,2.6,5,"#8a5a32",0,{rz:1.3});H.table(-o*1,0,1.6,1);H.chair(-o*1,.8);S(o*(X-1.5),2.2,"Examiner le tonneau")}
  else if(th==="musicien"){B(o*(X-1.2),-1,1.4,2.6,1,"#1a1a1e",0,true);B(o*(X-.75),-1,.5,2.4,.1,"#f4f4f4",1);for(let i=0;i<10;i++)B(o*(X-.65),-2.1+i*.24,.3,.08,.04,"#1a1a1a",1.08);H.chair(o*(X-2.3),-1,"#3a2a2a");
    H.C(-o*1.5,-1,.05,.05,1.2,4,"#2a2a2a");B(-o*1.5,-1,.5,.04,.35,"#2a2a2a",1.1);H.S(-o*1,.5,1,.35,"#b8783a",{sy:.4,rz:1.2});H.paint(0,-Z+.2,1.4,1,"n","#3a3a6a");S(o*(X-2.5),-1,"Examiner le piano")}
  else if(th==="forgeron"){B(o*1.6,-1.2,.9,.5,.55,"#3a3a3a",0,true);B(o*1.6,-1.2,1.2,.45,.2,"#4a4a4a",.55);B(o*(X-1),-Z+1,1.6,1.4,1,"#5a5a5a",0,true);H.S(o*(X-1),1.2,-Z+1,.4,"#ff6a1a",{w:-2},6,3);
    for(let i=0;i<4;i++)box(g,T({x:IX-o*(X-.3),y:.8,z:-2+i*.6,rz:.08}),.05,1.5,.1,"#b8c0c8");B(-o*(X-.3),-1,.2,2.6,.2,H.wood,2);S(o*(X-1),-Z+2.1,"Examiner la forge")}
  else if(th==="cuisinier"){B(0,-Z+.6,4.4,1,.95,"#e0d8c8",0,true);B(0,-Z+.6,4.6,1.1,.08,"#a88a6a",.95);for(let i=0;i<3;i++){H.C(-1.4+i*1.4,-Z+.6,.3,.3,.35,10,"#5a5a5a",1.03)}B(o*(X-1),-Z+.9,1.4,1.2,1.4,"#3a3a3a",0,true);H.S(o*(X-1),.5,-Z+1.5,.2,"#ff8a2a",{w:-2},5,3);
    for(let i=0;i<3;i++)H.S(-1+i,h-1.3,-1,.25,"#b85a3a",{sy:1.5});H.table(o*1.3,1,1.8,1.1);H.chair(o*1.3,1.8);for(let i=0;i<3;i++)H.crate(-o*(X-.8),-1+i*1,.7);S(o*(X-1),-Z+1.9,"Examiner le four")}
  else if(th==="jardinier"){for(let i=0;i<7;i++)H.plant(-X+1+i*(w-2)/6,(i%2?-1:1)*(Z-1.2)*(i%3===0?.2:1),.7+(i%3)*.25);B(o*(X-.5),0,.6,3,.4,"#a85a3a",0,true);for(let i=0;i<6;i++)H.S(o*(X-.5),.55,-1.2+i*.5,.16,["#ff6a8a","#ffe060","#ffffff","#a07aff"][i%4],{w:-.6},5,3);
    for(let i=0;i<3;i++)B(-o*(X-.8),1+i*.8,.7,.6,.7,"#c8b888",0,true);H.C(o*1,.8,.2,.25,.35,8,"#6a8a9a");S(-o*(X-.8),1.8,"Examiner les sacs de graines")}
  else{for(let i=0;i<3;i++){B(o*(X-.6),-2+i*1.8,.9,1.4,.9,H.wood,0,true);B(o*(X-.6),-2+i*1.8,.8,1.3,.5,"#c8e0f0",.9,false,{w:-.3});for(let k=0;k<3;k++)H.S(o*(X-.6),1.1,-2.4+i*1.8+k*.4,.1,["#f0d8c0","#e8a0a0","#a0c8e8"][k],{sy:.6},5,3)}
    B(0,-Z+.2,2,.05,1.3,"#e8d8a8",1.4);B(.4,-Z+.24,.2,.04,.2,"#c0303a",1.9);H.C(-o*1.3,-1,.06,.05,1.4,5,"#8a6a3a",0,{rz:-.5});H.C(-o*1.3+.5,-1,.08,.06,.9,6,"#c9a24a",1.3,{rz:-1.2});S(0,-Z+1,"Examiner la vieille carte")}
  const tn=TOWN[e.town]?TOWN[e.town].n.split(",")[0]:"la ville",look=(a,b,c,x)=>Object.assign({robe:a,robe2:b,hair:c},x||{}),npcs=[];
  const nm={famille:"Mère de famille",erudit:"Érudit",alchimiste:"Alchimiste",artiste:"Peintre",pecheur:"Pêcheur",musicien:"Musicienne",forgeron:"Forgeron",cuisinier:"Cuisinier",jardinier:"Jardinière",collection:"Collectionneur"}[th]+" de "+tn;
  const nx=-side*1.5,nz=1.6+R();const q={id:"int_0",x:IX+nx,z:nz,n:nm,look:look(["#3a6a9a","#9a4a3a","#4a7a4a","#8a6a9a","#c08a3a","#3a8a8a"][R()*6|0],"#3a2a1a",["#3a2418","#d8a050","#e8e8e8","#c04a2a","#1a1a1a"][R()*5|0]),ry:0,say:THSAY[th]};q.parts=charParts(Object.assign({seed:nm,name:nm},q.look));npcs.push(q);addC(q.x,q.z,.6);
  const acts=[],chests=[];let box2={x0:-X,x1:X,z0:-Z,z1:Z};
  const hasSecret=e.forceSecret||R()<.34;
  if(hasSecret&&secretAt){const z0=-Z-6.5,z1=-Z-.3,c="#7a7468";floorTiles(H,-3,3,z0,z1,"#6a6458","#5e584c",1);wallsRect(H,-3.2,3.2,z0,z1+.15,3.6,c,[],.4);B(0,(z0+z1)/2,6.4,6.4,.2,"#4a4438",3.6);
    H.torch(-2.6,z0+.4,1.6);H.torch(2.6,z0+.4,1.6);H.web(-2.7,3,z0+.5);H.web(2.6,3.1,z1-.5);for(let i=0;i<4;i++)H.crate(-2.3+(i%2)*.9,z1-1.2-(i/2|0)*.9,.7);H.barrel(2.4,z1-1.2);
    const cid="h"+e.seed;chests.push({id:cid,x:0,z:z0+1.2,ry:0});box2={x0:-X,x1:X,z0:z0,z1:Z};
    const sp=secretAt;acts.push({x:sp.x,z:sp.z,r:1.4,lbl:sp.lbl,f:()=>{if(!P.secretsFound)P.secretsFound=[];if(!P.secretsFound.includes(cid)){P.secretsFound.push(cid);toast("Un passage secret !","gold")}intTP(0,z1-1.2,Math.PI,"Un passage secret s'ouvre…")}});
    acts.push({x:0,z:z1-.9,r:1.4,lbl:"Repasser par le passage",f:()=>intTP(sp.x,sp.z+1.2,0,"Retour dans la maison")})}
  return{w,d,h,npcs,acts,chests,box:box2,name:nm.split(" de ")[0]==="Mère"?"Maison de famille":"Maison · "+nm.split(" de ")[0]}}
function intTP(x,z,ry,txt){loadingFade(txt,()=>{pl.x=IX+x;pl.z=z;pl.ry=ry;cam.yaw=ry;eye=null;placeFollowers()})}
/* ---------- coffres et interactions intérieures ---------- */
{const _bi=buildInterior;buildInterior=function(e){const custom=e.k==="maison"||e.k==="mercuria"||e.k==="grotte"||e.k==="cascade";if(!custom){_bi(e);INT.acts=[];INT.chests=[];return}
  clearIntCollisions();const g=new Geo(),H=IBld(g),ss=seed;seed=e.seed%2147483646+1;let r;
  try{r=e.k==="maison"?buildHouse(e,g,H):e.k==="mercuria"?buildCastle(e,g,H):e.k==="grotte"?buildCave(e,g,H):buildFallsCave(e,g,H)}catch(err){console.error(err);seed=ss;e.k="refuge";return _bi(e)}
  seed=ss;if(intM)gl.deleteBuffer(intM.b);intM=upload(g);INT=Object.assign({k:e.k,npcs:[],acts:[],chests:[],name:roleName(e)},r);if(r.name&&e.k==="maison")INT.name=r.name}}
{const _rn=roleName;roleName=function(e){if(e.k==="maison"&&!e.nm)return"Maison";return _rn(e)}}
{const _dn=doorNear;doorNear=function(){const r=_dn();if(INSIDE&&INT){let best=near&&near.x!=null?Math.hypot(near.x-pl.x,near.z-pl.z):9;if(near&&near.act===exitBuilding)best=1.2;
    for(const a of INT.acts||[]){if(a.cond&&!a.cond())continue;const d=Math.hypot(IX+a.x-pl.x,a.z-pl.z);if(d<(a.r||1.6)&&d<best){best=d;near={act:a.f,lbl:a.lbl,n:a.lbl}}}
    for(const c of INT.chests||[]){if(P.sc&&P.sc[c.id])continue;const d=Math.hypot(IX+c.x-pl.x,c.z-pl.z);if(d<1.9&&d<best){best=d;near={act:()=>openSecretChest(c.id),lbl:"Ouvrir le coffre",n:"Coffre"}}}}
  else if(!INSIDE&&typeof OUTS!=="undefined"){for(const a of OUTS){if(a.cond&&!a.cond())continue;if(Math.abs(a.x-pl.x)>3||Math.abs(a.z-pl.z)>3)continue;const d=Math.hypot(a.x-pl.x,a.z-pl.z);if(d<(a.r||1.6)){near={act:a.f,lbl:a.lbl,n:a.lbl};break}}}return r}}
{const _di=drawInterior;drawInterior=function(sp){_di(sp);if(!INSIDE||!INT||sp)return;for(const c of INT.chests||[])drawMesh(P.sc&&P.sc[c.id]?chestO:chestM,mdl(IX+c.x,0,c.z,c.ry||0,1.1))}}
{const _ic=intCam;intCam=function(e,tg){if(!INSIDE||!INT||!INT.box)return _ic(e,tg);const b=INT.box,m=.45;e[0]=clamp(e[0],IX+b.x0+m,IX+b.x1-m);e[2]=clamp(e[2],b.z0+m,b.z1-m);e[1]=clamp(e[1],.6,INT.h-.5);return e}}
{const _l=lighting;lighting=function(){if(INSIDE&&INT&&(INT.dark||(INT.dz&&INT.dz(pl.x-IX,pl.z)))){const k=INT.dark==="grotte"?1:.8;return{L:[.35,.88,.3].map(v=>v/Math.hypot(.35,.88,.3)),sunD:[0,1,0],sunC:[.16*k,.18*k,.3*k],top:[.01,.01,.03],hor:[.02,.025,.05],amb:[.22,.24,.38],gnd:[.08,.08,.14],night:1,moon:false}}return _l()}}
/* ---------- château de Mercuria ---------- */
function buildCastle(e,g,H){const w=64,d=72,h=12,X=32,Z=36,B=H.B,W="#ece6da",ST="#d8d0c0",RED="#a81e2a",BLU="#2a4a9a",GOLD="#c9a24a";
  floorTiles(H,-X,X,-Z,Z,"#c8c0b0","#b0a898",2);
  const gp=(s,at,ww)=>({s,at,w:ww||3.4,hh:4.2});
  wallsRect(H,-X,X,-Z,Z,h,W,[gp("s",0,4)],.6);
  // murs intérieurs (3 rangées × 3 colonnes)
  const xs=[-12,12],zs=[12,-12];
  for(const x of xs){for(const[a,b]of[[12,Z],[-12,12],[-Z,-12]]){const mid=(a+b)/2;H.B(x,mid-((b-a)/2-((b-a)-3.6)/4)-0,.6,((b-a)-3.6)/2,h,W,0,true);H.B(x,mid+((b-a)/2-((b-a)-3.6)/4),.6,((b-a)-3.6)/2,h,W,0,true);H.B(x,mid,.6,3.6,h-4.2,W,4.2)}}
  for(const z of zs){for(const[a,b]of[[-X,-12],[-12,12],[12,X]]){const mid=(a+b)/2,L=b-a,s=(L-3.6)/2;H.B(mid-(1.8+s/2),z,s,.6,h,W,0,true);H.B(mid+(1.8+s/2),z,s,.6,h,W,0,true);H.B(mid,z,3.6,.6,h-4.2,W,4.2)}}
  B(0,0,w,d,.3,"#e8e0d0",h);for(let i=-X+4;i<X;i+=8)B(i,0,.5,d,.6,"#b8a888",h-.6);
  // fenêtres hautes et bannières
  for(let i=-X+5;i<X-3;i+=7){B(i,-Z+.35,1.4,.1,3,"#a8c8f0",5.5,false,{w:-.9});for(const sx of[-1,1])B(sx*(X-.35),i*1.05,.1,1.4,3,"#a8c8f0",5.5,false,{w:-.9})}
  const banner=(x,z,side,c)=>{if(side==="n"||side==="s")B(x,z,1.6,.08,4.2,c,5);else B(x,z,.08,1.6,4.2,c,5);if(side==="n"||side==="s")B(x,z+(side==="n"?.05:-.05),.7,.06,.7,GOLD,7);else B(x+(side==="w"?.05:-.05),z,.06,.7,.7,GOLD,7)};
  for(let x=-8;x<=8;x+=8)H.lamp(x,0,h-1.6);for(const x of[-22,22])for(const z of[24,0,-24])H.lamp(x,z,h-1.6);
  // 1. Hall d'entrée
  H.rug(0,24,5,20,RED);for(const sx of[-1,1])for(const z of[30,22,15]){H.pillar(sx*7,z,.6,h)}banner(-11.6,24,"e",RED);banner(11.6,24,"w",BLU);H.S(0,h-2.5,24,.9,"#ffe8a0",{w:-1.4},8,5);
  for(let i=0;i<6;i++)H.C(0,24,.06,.06,1.6,4,"#c9a24a",h-2.5,{rz:i*1.05-2.6});
  const guard=(x,z,ry)=>{const q={id:"int_g"+x+z,x:IX+x,z,n:"Garde du château",look:{robe:"#8a8a9a",robe2:"#4a4a5a",hair:"#3a2418",helm:"#8a8a9a"},ry:ry||0,say:["Bienvenue au château de Mercuria. Ne touche à rien… surtout pas aux livres de la bibliothèque.","Le roi est en voyage. Mais le château, lui, ne dort jamais."]};q.parts=charParts(Object.assign({seed:q.n+x,name:q.n},q.look));addC(q.x,q.z,.6);return q};
  const npcs=[guard(-3.5,31,Math.PI),guard(3.5,31,Math.PI)];
  // 2. Armurerie (ouest avant)
  for(let i=0;i<4;i++){const z=16+i*4.5;B(-X+.6,z,.4,3,2.6,H.wood,0,true);for(let q=0;q<5;q++)box(g,T({x:IX-X+.9,y:.7,z:z-1.1+q*.55,rz:.08}),.06,1.8,.12,"#b8c0c8")}
  for(let i=0;i<3;i++){const x=-26+i*4.5;H.C(x,30,.06,.06,1.5,4,H.dark);B(x,30,.8,.4,.9,"#9aa0a8",1);H.S(x,1.8,30,.22,"#9aa0a8");addC(IX+x,30,.45)}B(-22,20,3,1.6,.9,H.dark,0,true);for(let q=0;q<6;q++)B(-23.2+q*.5,20,.1,1.4,.08,"#c8ccd4",.92);
  banner(-X+.4,26,"w",BLU);
  // 3. Cuisine / salle à manger (est avant)
  H.table(22,22,9,2.2,"#8a5a32");for(let i=0;i<5;i++){H.chair(18.5+i*1.8,23.6);H.chair(18.5+i*1.8,20.4)}for(let i=0;i<7;i++)H.candle(18.5+i*1.2,22,.92);for(let i=0;i<4;i++)H.S(19+i*2,1.02,22.4,.25,["#e8a030","#c0392b","#8ac040","#f4e4c8"][i],{sy:.5});
  H.fire(28,13.2,"#9a8a7a");for(let i=0;i<4;i++)H.barrel(X-1,29-i*1.2);B(28,33,6,1,1,"#d8cfc0",0,true);for(let i=0;i<3;i++)H.C(26+i*2,33,.35,.35,.4,10,"#5a5a5a",1);
  // 4. Galerie (centre)
  for(const sx of[-1,1])for(let z=-8;z<=8;z+=5.3){H.paint(sx*11.5,z,1.8,1.4,sx<0?"e":"w",["#5a8ad8","#d8a050","#8ad070","#c06a9a","#6ac0c0"][Math.abs(z|0)%5]);B(sx*9.5,z,1,1,1,ST,0,true);H.S(sx*9.5,1.5,z,.45,"#e8e4dc")}
  H.rug(0,0,4,22,BLU);
  // 5. Bibliothèque (ouest milieu)
  for(let i=0;i<3;i++){H.shelf(-X+.4,-8+i*5.5,4.5,true,3.8);H.shelf(-22,-6+i*5,3.5,true,3.4)}H.shelf(-20,11.3,7,false,3.8);H.table(-17,0,3,1.6);H.chair(-17,1.1);H.candle(-16.5,0,.9);H.candle(-17.6,.2,.9);
  for(let i=0;i<3;i++)B(-17.8+i*.5,0,.35,.5,.08,["#8a2a2a","#2a4a8a","#2a6a3a"][i],.92);B(-14.3,-8,1.2,1,1.4,H.wood,0,true);B(-14.3,-8,1.3,.8,.1,"#f4ecd8",1.4);H.S(-14.3,1.75,-8,.15,"#b8a8ff",{w:-1.2},6,3);
  // 6. Chapelle (est milieu)
  for(let z=-8;z<=6;z+=2.6)for(const sx of[16,24]){B(sx,z,4,.5,.5,H.wood,0,true);B(sx,z+.3,4,.1,.9,H.wood,.5)}B(20,-10,4,1.6,1.2,"#f2eee6",0,true);B(20,-10,4.4,2,.1,GOLD,1.2);for(let i=0;i<6;i++)H.candle(18.4+i*.6,-10,1.3);
  for(let i=0;i<4;i++)B(X-.35,-8+i*4.5,.08,1.6,3.6,["#c0392b","#3a6ad8","#ffd84a","#8a4ad8"][i],4.5,false,{w:-1});
  // 7. Salle du trône (centre arrière)
  H.rug(0,-24,4,22,RED);B(0,-33,8,3.2,1,"#c8b8a0",0,true);B(0,-33.5,2,1.2,1.2,GOLD,1,true);B(0,-34.1,2,.3,3.4,GOLD,1);H.S(0,4.6,-34.1,.35,RED,{w:-.6});for(const sx of[-1,1]){H.pillar(sx*8,-16,.8,h);H.pillar(sx*8,-24,.8,h);H.pillar(sx*8,-31,.8,h)}
  banner(-6,-35.6,"n",RED);banner(6,-35.6,"n",RED);banner(0,-35.6,"n",BLU);npcs.push(guard(-3,-30,0),guard(3,-30,0));
  {const q={id:"int_cham",x:IX+5,z:-20,n:"Chambellan",look:{robe:"#5a2a6a",robe2:"#2a1a3a",hair:"#e8e8e8"},ry:-.5,say:["Sa Majesté est absente. Je veille sur ce château depuis quarante ans.","Ce château a été bâti sur la falaise pour voir venir les dragons. On n'en a jamais vu… officiellement.","La bibliothèque ? Mieux vaut ne pas s'y attarder la nuit. Certains livres… parlent."]};q.parts=charParts(Object.assign({seed:q.n,name:q.n},q.look));npcs.push(q);addC(q.x,q.z,.6)}
  // 8. Chambre royale (ouest arrière)
  H.bed(-24,-32,"#8a2a5a");B(-24,-34,3,.4,3,GOLD,0);H.rug(-22,-24,5,6,"#6a3a8a");B(-X+1,-18,1.2,3,2.4,H.wood,0,true);H.table(-17,-22,1.6,1);H.chair(-17,-21.2);H.paint(-X+.35,-26,2,1.4,"w","#d8a050");H.plant(-14,-34,1.1);H.plant(-30,-14,1);
  // 9. Salle des trophées (est arrière)
  for(let i=0;i<4;i++){const x=16+i*4.5;B(x,-34.5,1.6,.3,1.6,H.wood,2.5);H.S(x,3.3,-34.4,.5,["#c0c0c0","#c9a24a","#8a6a4a","#a0c0e0"][i],{sz:.4})}
  {const x=24,z=-22;B(x,z,7,4,.8,ST,0,true);for(let i=0;i<8;i++)H.C(x-3+i*.85,z,.12,.02,1.2+(i%3)*.4,5,"#e8e4d8",.8,{rz:(i%2?.3:-.3)});H.S(x-3.4,1.5,z,.7,"#e8e4d8",{sx:1.4})}
  for(let i=0;i<5;i++)B(X-.4,-30+i*3.2,.3,1.4,1.4,["#9aa0a8","#c9a24a","#a8783a","#9aa0a8","#6a7a9a"][i],1.5);
  // ----- pièces secrètes -----
  const acts=[],chests=[];
  // a) Bureau secret derrière la bibliothèque (x -44..-33)
  floorTiles(H,-44,-33,-6,6,"#6a6458","#5e584c",1);wallsRect(H,-44.2,-32.4,-6.2,6.2,5,"#7a7468",[],.5);B(-38.3,0,12,12.4,.2,"#3a342a",5);H.table(-39,0,2.4,1.2,"#5a3a2a");H.chair(-39,1);H.candle(-38.4,0,.9);H.torch(-43.7,-4,1.8);H.torch(-43.7,4,1.8);
  H.shelf(-43.6,0,4,true,3.2);H.web(-43.5,4.2,-5.6);H.web(-33.3,4.4,5.6);chests.push({id:"c_bureau",x:-36,z:-4.5,ry:Math.PI/2});
  B(-35.5,4,2.2,2.2,.15,"#2a2620",0);B(-35.5,4,1.9,1.9,.16,"#0a0806",0);
  acts.push({x:-30.6,z:-2.5,r:1.3,lbl:"Examiner le livre qui dépasse",f:()=>{secretFound("c_biblio");intTP(-35,-1,-Math.PI/2,"L'étagère pivote…")}});
  acts.push({x:-34,z:-1,r:1.3,lbl:"Repasser derrière l'étagère",f:()=>intTP(-29.5,-2.5,Math.PI/2,"Retour à la bibliothèque")});
  acts.push({x:-14.3,z:-6.8,r:1.4,lbl:"Lire le livre lumineux",f:()=>SQ.ghostBook()});
  // b) Crypte (sous le bureau : zone isolée x 40..62)
  floorTiles(H,40,62,-14,14,"#4a463e","#423e36",2);wallsRect(H,39.6,62.4,-14.4,14.4,6,"#5a564c",[],.6);B(51,0,23,29,.2,"#2a2620",6);
  for(let z=-10;z<=10;z+=5){for(const sx of[44,58]){B(sx,z,2.2,1,.8,"#8a867a",0,true);B(sx,z,2.4,1.2,.1,"#9a968a",.8)}}for(let z=-12;z<=12;z+=6)H.torch(40.2,z,2,0);H.web(61.6,5.4,13.6);H.web(40.5,5.2,-13.6);
  for(let i=0;i<10;i++)H.S(46+(i%5)*2.6,.2,-12+(i/5|0)*24,.3,"#d8d0c0",{sy:.5},5,3);
  acts.push({x:-35.5,z:4,r:1.3,lbl:"Descendre l'escalier caché",f:()=>intTP(51,12,Math.PI,"Tu descends dans la crypte…")});
  acts.push({x:51,z:13,r:1.5,lbl:"Remonter l'escalier",f:()=>intTP(-35.5,2.5,Math.PI,"Retour au bureau secret")});
  // tombe descellée → caveau d'Ato (x 40..62, z -34..-18)
  floorTiles(H,42,60,-34,-18,"#2e2a26","#26221e",2);wallsRect(H,41.6,60.4,-34.4,-17.6,6,"#3a3630",[],.6);B(51,-26,19,17,.2,"#1a1612",6);B(51,-33,3,1.4,1.2,"#5a3a6a",0,true);H.S(51,1.6,-33,.25,"#8a4aff",{w:-1.4});
  for(let i=0;i<5;i++)H.S(44+i*3.5,.4+(i%2)*.3,-19,.4,"#3a3a4a",{sy:.6});H.torch(59.8,-26,1.6);
  acts.push({x:51,z:-12,r:1.3,lbl:"Examiner la tombe descellée",cond:()=>true,f:()=>{secretFound("c_caveau");intTP(51,-21,Math.PI,"La dalle glisse dans un grondement…")}});
  B(51,-12.6,2.6,1.4,.9,"#7a766a",0,true);B(51,-12.6,2.8,1.6,.12,"#6a665a",.9);
  acts.push({x:51,z:-19.6,r:1.4,lbl:"Ressortir du caveau",f:()=>intTP(51,-10.5,0,"Retour dans la crypte")});
  npcs.push(hiddenNPC("ato",51,-30.5,0));
  // c) Coffre-fort derrière un tableau de la galerie (hors plan : z -44..-38)
  floorTiles(H,-5,5,-44,-38.4,"#6a6458","#5e584c",1);wallsRect(H,-5.4,5.4,-44.4,-38,4,"#7a7468",[],.4);B(0,-41.2,10.8,6.4,.2,"#3a342a",4);
  chests.push({id:"c_galerie",x:0,z:-42.8,ry:0});H.torch(-4.8,-43.6,1.6);H.torch(4.8,-43.6,1.6);H.paint(-6,-11.6,1.6,1.2,"s","#6a2a8a");
  acts.push({x:-6,z:-10.6,r:1.3,lbl:"Examiner le tableau violet",f:()=>{secretFound("c_tableau");intTP(0,-39.4,Math.PI,"Le tableau s'ouvre comme une porte…")}});
  acts.push({x:0,z:-38.9,r:1.2,lbl:"Repasser par le tableau",f:()=>intTP(-6,-10,0,"Retour à la galerie")});
  // ----- grand escalier du hall -----
  for(let i=0;i<14;i++){const y=.3*(i+1);B(9.5,28-i*.86,2.6,.86,y,"#d8d0c0")}B(9.5,22,2.8,12.4,.01,"#d8d0c0",0,true);for(let i=0;i<8;i++)H.C(8.1,28-i*1.6,.06,.06,1+i*.6,4,GOLD);
  acts.push({x:9.5,z:29.6,r:1.5,lbl:"Monter à l'étage royal",f:()=>intTP(102,31,Math.PI,"Tu montes le grand escalier…")});
  // ===== Étage royal (x 70..134) =====
  {const X0=70,X1=134,hh=8,W2="#f0e8dc";for(let i=X0;i<X1-.01;i+=.9)B(i+.45,0,.88,72,.1,(Math.round(i/.9)&1)?"#a87a4a":"#9a6e40",-.1);
    wallsRect(H,X0,X1,-36,36,hh,W2,[],.6);B(102,0,64,72,.3,"#efe6d8",hh);
    for(const x of[96,108])for(const[a,b]of[[12,36],[-12,12],[-36,-12]]){const mid=(a+b)/2,L=b-a,sg=(L-3.2)/2;B(x,mid-(1.6+sg/2),.5,sg,hh,W2,0,true);B(x,mid+(1.6+sg/2),.5,sg,hh,W2,0,true);B(x,mid,.5,3.2,hh-3.4,W2,3.4)}
    for(const z of[12,-12])for(const[a,b]of[[X0,96],[108,X1]])B((a+b)/2,z,b-a,.5,hh,W2,0,true);
    for(const x of[X0+.35,X1-.35])for(let z=-30;z<=30;z+=8)B(x,z,.1,1.6,2.6,"#a8c8f0",2.6,false,{w:-.9});
    H.rug(102,0,4,68,RED);for(let z=-28;z<=28;z+=8){H.lamp(102,z,hh-1.2);H.paint(96.3,z,1.4,1.1,"e",["#7a5aa8","#c8904a","#5a9ad8","#a84a5a"][Math.abs(z/8|0)%4]);H.paint(107.7,z+4,1.4,1.1,"w",["#5aa86a","#d8b060","#6a6ad8","#c87a4a"][Math.abs(z/8|0)%4])}
    B(102,33.4,3,2.4,.02,"#1a120a",0);for(const sx of[-1.6,1.6])B(102+sx,33.4,.12,2.4,1,GOLD,0,true);B(102,32.2,3.3,.12,.12,GOLD,1);acts.push({x:102,z:32.6,r:1.4,lbl:"Descendre au rez-de-chaussée",f:()=>intTP(9.5,30.6,0,"Tu redescends…")});
    // salon de musique
    B(80,28,2.4,1.6,1.1,"#1a1a1e",0,true);B(80,27.1,2.2,.4,.1,"#f4f4f4",1.1);H.chair(80,26);H.C(88,30,.06,.06,1.8,4,GOLD,0,{rz:.2});H.S(88.4,1,30,.5,"#b8783a",{sy:1.4,sx:.4});H.rug(83,22,8,6,"#3a5a8a");for(let i=0;i<4;i++)H.chair(79+i*2.5,18);H.plant(72,34);H.plant(94,34);
    // salle des cartes + porte du balcon ouest
    H.table(83,0,7,4,"#6a4a2a");B(83,0,6.4,3.4,.02,"#e8d8a8",.92);for(let i=0;i<9;i++)H.S(80.5+(i%3)*2.4,.95,-1.2+(i/3|0)*1.2,.12,["#3a8a4a","#3a6ad8","#c0392b"][i%3]);H.S(91,1.3,8,.7,"#3a7ad8",{},10,6);H.C(91,8,.05,.05,.7,4,H.wood);H.shelf(72.6,-7,4,true,3);
    B(70.25,0,.12,2.6,3.2,"#8ab8e0",0,false,{w:-.6});B(70.3,0,.14,3,.3,GOLD,3.2);acts.push({x:71.6,z:0,r:1.6,lbl:"Sortir sur le balcon",f:()=>toTerrace(2.15)});
    // appartements de la princesse
    H.bed(80,-32,"#d87aa8");for(const[x,z]of[[78.6,-33.4],[81.4,-33.4],[78.6,-30.6],[81.4,-30.6]])H.C(x,z,.06,.06,3.2,4,GOLD);B(80,-32,3,3,.08,"#f4c8e0",3.2);B(90,-35.4,2,.4,1,"#f0e8f0",0,true);B(90,-35.5,1.2,.06,1.4,"#d8f0ff",1.1,false,{w:-.3});
    B(73,-24,1.2,3.4,2.6,"#e8d8e8",0,true);H.rug(84,-24,6,5,"#e8a8c8");H.plant(94,-14);H.plant(72,-14);chests.push({id:"c_etage",x:92,z:-20,ry:-Math.PI/2});
    // salle d'armes d'apparat
    for(let i=0;i<5;i++){const x=112+i*4.6;H.C(x,30,.06,.06,1.5,4,H.dark);B(x,30,.8,.45,.9,"#c8ccd8",1);H.S(x,1.85,30,.22,"#c8ccd8");addC(IX+x,30,.45);B(X1-.4,16+i*3.6,.1,.2,1.8,"#d8dce4",1.4,false,{rz:.5})}banner(108.4,24,"e",RED);banner(X1-.4,24,"w",BLU);
    // salon de thé + balcon est
    for(const[x,z]of[[114,-4],[122,4],[126,-6]]){H.C(x,z,.1,.1,.75,6,H.dark);H.C(x,z,.8,.8,.06,12,"#f4ece0",.75);addC(IX+x,z,.9);for(const a of[0,2.1,4.2])H.chair(x+Math.cos(a)*1.2,z+Math.sin(a)*1.2);H.S(x,.85,z,.12,"#f4f4f4");H.S(x+.3,.82,z+.2,.07,"#c87a4a")}
    H.fire(121,-11.3,"#d8d0c0");B(133.75,0,.12,2.6,3.2,"#8ab8e0",0,false,{w:-.6});B(133.7,0,.14,3,.3,GOLD,3.2);acts.push({x:132.4,z:0,r:1.6,lbl:"Sortir sur le balcon est",f:()=>toTerrace(4.6)});
    // chambre d'amis
    H.bed(113,-32,"#3a6ad8");H.bed(119,-32,"#3a8a6a");H.bed(125,-32,"#a8703a");H.rug(119,-24,10,4,"#6a4a8a");B(131,-20,1.2,3,2.4,H.wood,0,true);H.plant(132,-34);
    // escalier de la tour
    for(let i=0;i<8;i++)B(102,-33.6+i*.6,2.4,.6,.35+i*.35,"#c8c0b0");acts.push({x:102,z:-31.4,r:1.4,lbl:"Monter au sommet de la tour",f:()=>intTP(154,9,Math.PI,"Tu gravis l'escalier en colimaçon…")});
    const q={id:"int_dame",x:IX+84,z:-26,n:"Dame de compagnie",look:{robe:"#d87aa8",robe2:"#8a3a6a",hair:"#e8c070"},ry:.4,say:["La princesse est partie voir la mer. Elle adore le balcon de l'ouest : on y voit la cascade et Magnélia.","On raconte qu'au sommet de la tour, on peut voir jusqu'à l'île de Tenrya par temps clair."]};q.parts=charParts(Object.assign({seed:q.n,name:q.n},q.look));npcs.push(q);addC(q.x,q.z,.6)}
  // ===== Sommet de la tour (x 142..166) =====
  {floorTiles(H,142,166,-12,12,"#5a5a7a","#4a4a6a",2);wallsRect(H,142,166,-12,12,7,"#e8e2d6",[],.5);B(154,0,24,24,.3,"#2a3a6a",7);for(let i=0;i<20;i++)H.S(143+((i*37)%22),6.8,-11+((i*53)%22),.08,"#ffffff",{w:-2},4,2);
    for(const z of[-6,0,6])for(const x of[142.3,165.7])B(x,z,.1,2,2.6,"#a8c8f0",2,false,{w:-1});H.C(154,-2,.5,.6,1.2,10,"#6a5a4a");H.C(154,-1.6,.32,.24,3,10,"#c9a24a",1.2,{rx:-.7});addC(IX+154,-2,1);
    H.S(148,1.2,4,.8,"#3a5ad8",{},10,6);H.C(148,4,.06,.06,.5,4,H.wood);H.shelf(165.5,-6,4,true,3);H.rug(154,3,6,5,"#1a2a5a");H.lamp(154,4,5.8);chests.push({id:"c_tour",x:160,z:6,ry:-Math.PI/2});
    acts.push({x:154,z:10.6,r:1.4,lbl:"Redescendre à l'étage",f:()=>intTP(102,-30,Math.PI,"Tu redescends de la tour…")});
    B(154,-11.75,2.6,.12,3.2,"#8ab8e0",0,false,{w:-.6});acts.push({x:154,z:-10.4,r:1.5,lbl:"Sortir sur le chemin de ronde",f:()=>toTerrace(2.9)})}
  return{w,d,h,npcs,acts,chests,box:{x0:-44.5,x1:166.5,z0:-44.6,z1:36},dz:(x,z)=>(x>39&&x<63)||x<-32.5,name:"Château de Mercuria"}}
/* ---------- grande grotte de Tenrya ---------- */
function buildCave(e,g,H0){const K=2,YS=1.5,H=Object.assign({},H0,{B:(x,z,w,d,h,c,y,coll,o)=>H0.B(x*K,z*K,w*K,d*K,h*YS,c,(y||0)*YS,coll,o),C:(x,z,rb,rt,hh,seg,c,y,o)=>H0.C(x*K,z*K,rb*K*.75,rt*K*.75,hh*YS,seg,c,(y||0)*YS,o),S:(x,y,z,r,c,o,a,b2)=>H0.S(x*K,y*YS,z*K,r*K*.8,c,o,a,b2),torch:(x,z,y)=>H0.torch(x*K,z*K,y)}),ftK=(x0,x1,z0,z1,c1,c2,st)=>floorTiles(H0,x0*K,x1*K,z0*K,z1*K,c1,c2,(st||2)*K),_ac=addC;addC=(x,z,r)=>_ac(IX+(x-IX)*K,z*K,r*K*.8);try{
const w=120,d=150,h=30,X=60,Z=75,B=H.B,R=rngS(777),rockC=["#4a4a5a","#55556a","#3e3e4e","#5a5a6e"];
  B(0,0,w,d,.2,"#2e2e3a",-.2);for(let i=0;i<500;i++){const x=-X+R()*w,z=-Z+R()*d;H.S(x,0,z,1+R()*2.5,["#3a3a48","#34343f","#40404e"][i%3],{sy:.12},5,3)}
  B(0,0,w,d,.5,"#1e1e28",h);B(0,-Z,w,.6,h,"#2a2a36",0,true);B(0,Z,w,.6,h,"#2a2a36",0,true);B(-X,0,.6,d,h,"#2a2a36",0,true);B(X,0,.6,d,h,"#2a2a36",0,true);
  const wallLine=(pts,r0,r1,coll)=>{for(let k=0;k<pts.length-1;k++){const[a,b]=[pts[k],pts[k+1]],L=Math.hypot(b[0]-a[0],b[1]-a[1]),n=Math.ceil(L/2.6);for(let i=0;i<=n;i++){const t=i/n,x=a[0]+(b[0]-a[0])*t,z=a[1]+(b[1]-a[1])*t,r=r0+R()*(r1-r0);
    H.S(x,r*.4,z,r,rockC[(i+k)%4],{sy:1.6},7,5);if(coll!==false)addC(IX+x,z,r*.85)}}};
  // tunnel d'entrée
  wallLine([[-7,75],[-7,46]],3,4.5);wallLine([[7,75],[7,46]],3,4.5);B(0,60,16,30,.6,"#24242e",12);
  // grande caverne
  wallLine([[-7,46],[-30,44],[-52,34],[-56,10],[-54,-12]],4,7);wallLine([[7,46],[30,44],[52,36],[56,14],[55,-10]],4,7);
  // lac souterrain
  {const lx=-30,lz=18;H.C(lx,lz,16,16,.15,28,"#2a6aa8",.02,{w:-.25});H.C(lx,lz,14,14,.16,28,"#3a8ad0",.04,{w:-.4});addC(IX+lx,lz,15);for(let i=0;i<14;i++){const a=i/14*6.28;H.S(lx+Math.cos(a)*16.5,.4,lz+Math.sin(a)*16.5,1.2+R(),rockC[i%4],{sy:.6})}}
  // forêt de cristaux
  const crystal=(x,z,s,c)=>{for(let k=0;k<4;k++){const a=R()*6.28,t=.2+R()*.5;H.C(x+Math.cos(a)*.4*s,z+Math.sin(a)*.4*s,.35*s,0,(1.6+R()*2.2)*s,6,c,0,{rz:Math.cos(a)*t,rx:Math.sin(a)*t,w:-1.4})}addC(IX+x,z,.8*s)};
  for(let i=0;i<55;i++){const x=12+R()*38,z=-8+R()*48;if(Math.hypot(x-30,z-14)<4)continue;crystal(x,z,.7+R()*.9,["#6ad8ff","#b08aff","#8affd8"][i%3])}
  // stalagmites / stalactites
  for(let i=0;i<170;i++){const x=-55+R()*110,z=-70+R()*140;if(Math.abs(x)<9&&z>40)continue;const s=.6+R()*1.6;H.C(x,z,s,0,s*3+R()*4,6,rockC[i%4],h-.2,{rx:Math.PI});if(i%2&&Math.hypot(x+30,z-18)>18){H.C(x,z,s*.9,0,s*2.5+R()*3,6,rockC[(i+1)%4]);addC(IX+x,z,s*.8)}}
  // champignons lumineux
  for(let i=0;i<100;i++){const x=-55+R()*110,z=-70+R()*140;if(Math.abs(x)<8&&z>40)continue;H.C(x,z,.08,.06,.5,5,"#d8d0f0");H.S(x,.55,z,.28,["#ff6ad8","#6affb8","#6ab8ff"][i%3],{sy:.5,w:-1.2},6,3)}
  // passage vers le fond (z -12 → -40)
  wallLine([[-54,-12],[-20,-20],[-10,-40]],4,6);wallLine([[55,-10],[20,-22],[10,-40]],4,6);
  // salle des épreuves (gauche) et salle du dragon (fond)
  wallLine([[-10,-40],[-40,-44],[-55,-60],[-50,-72]],4,6);wallLine([[10,-40],[24,-46]],4,6);
  for(let i=0;i<5;i++){const x=-44+i*6,z=-58;B(x,z,2,.8,3.2,"#8a8a9a",0,true);B(x,z+.42,1.4,.05,1.4,"#d8d8ff",1.2,false,{w:-.8})}
  {const x=8,z=-60;for(let i=0;i<9;i++){const a=i/9*Math.PI;H.C(x+Math.cos(a)*9,z+Math.sin(a)*2-2,.5,.2,6+Math.sin(a)*5,6,"#e8e0cc",0,{rx:-.4})}H.S(x-11,1.6,z,2.2,"#e8e0cc",{sx:1.4,sy:.8},8,5);for(let i=0;i<7;i++)H.S(x-6+i*2.2,.5,z+3,.6,"#e8e0cc",{sz:2})}
  // torches
  for(const[x,z]of[[-6.4,70],[6.4,70],[-6.4,55],[6.4,55],[-8,40],[8,40],[-20,-30],[20,-30],[-30,-50],[30,-50]])H.torch(x,z,1.4);
  // coffres
  const chests=[{id:"g_lac",x:-30,z:-2,ry:.4},{id:"g_os",x:14,z:-64,ry:0},{id:"g_epreuve",x:-48,z:-66,ry:.8}];
  // grotte de cristal secrète (Violette) : x 28..58, z -74..-48, fermée par la roche
  wallLine([[26,-46],[58,-46]],3,4.5);wallLine([[26,-46],[24.5,-74]],3,4.5);
  ftK(28,58,-74,-48,"#2a2a44","#30304e",2);for(let i=0;i<18;i++){const x=32+R()*22,z=-70+R()*18;if(Math.hypot(x-46,z+62)<4||Math.abs(z+60)<3&&x<36)continue;crystal(x,z,.6+R()*.7,["#c08aff","#8a6aff","#e0b0ff"][i%3])}
  B(23,-60,1.2,3,3.4,"#a07aff",0,false,{w:-1.6});
  const acts=[{x:21.2,z:-60,r:1.5,lbl:"Toucher le cristal fissuré",f:()=>{secretFound("g_cristal");intTP(30.5*K,-60*K,Math.PI/2,"Le cristal se fend… un passage s'ouvre !")}},
    {x:30,z:-60,r:1.3,lbl:"Ressortir par la fissure",f:()=>intTP(20.5*K,-60*K,-Math.PI/2,"Retour dans la grotte")}];
  const npcs=[hiddenNPC("violette",46*K,-64*K,0)];
  // cascade souterraine
  for(let j=-4;j<4;j++)H.B(-56+j*.0,-30+j*1.2,.6,1.2,28,["#bfe2f8","#e8f6ff"][j&1],0,false,{w:.15});H.C(-50,-30,6,6,.15,20,"#3a8ad0",.03,{w:-.3});addC(IX-50,-30,6);
  for(const c2 of chests){c2.x*=K;c2.z*=K}for(const a2 of acts){a2.x*=K;a2.z*=K;a2.r=(a2.r||1.5)}
  return{w:w*K,d:d*K,h:h*YS,npcs,acts,chests,dark:"grotte",name:"Grande grotte de Tenrya"}}finally{addC=_ac}}
/* ---------- grotte derrière la cascade ---------- */
function buildFallsCave(e,g,H){const w=16,d=18,h=7,X=8,Z=9,B=H.B;B(0,0,w,d,.2,"#4a4a52",-.2);wallsRect(H,-X,X,-Z,Z,h,"#5a5a64",[{s:"s",at:0,w:3,hh:3}],.6);B(0,0,w,d,.3,"#3a3a44",h);
  for(let i=0;i<14;i++)H.S(-X+1+(i%7)*2.3,.6,(i<7?-Z+1:Z-1.2),1.3,"#55555f",{sy:1.4});for(let i=-2;i<=2;i++)B(i*.7,Z-.1,.6,.1,3,[ "#d8f0ff","#bfe2f8"][i&1],0,false,{w:.2});
  H.torch(-X+.4,-2,1.5);H.torch(X-.4,-2,1.5);for(let i=0;i<8;i++)H.S(-4+i,.1,-3,.25,["#6ad8ff","#b08aff"][i%2],{w:-1.2});
  return{w,d,h,npcs:[],acts:[],chests:[{id:"f_sceau",x:0,z:-Z+1.6,ry:0}],dark:"grotte",name:"Grotte derrière la cascade"}}
/* ===== Grande grotte de Tenrya (×4) avec les 8 routes de l'épreuve ===== */
IKIND.grotte={n:"Grande grotte de Tenrya",w:240,d:300,h:40};
clearIntCollisions=function(){for(let i=Math.floor((IX-230)/BXS);i<=Math.floor((IX+230)/BXS);i++)for(let j=Math.floor(-230/BXS);j<=Math.floor(230/BXS);j++)BXG.delete(i*100000+j);
  for(let i=Math.floor((IX-230)/8);i<=Math.floor((IX+230)/8);i++)for(let j=-30;j<=30;j++)CGR.delete(ckk(i,j))};
const CAVE_SPAWN={A:[0,146,0],B:[-92,62,1.2],C:[92,60,-1.2],D:[-96,-8,1.6],E:[98,4,-1.6],F:[-62,-104,2.6],G:[30,-104,3.1],H:[0,-60,3]};
buildCave=function(e,g,H){const w=240,d=300,h=40,X=120,Z=150,B=H.B,R=rngS(777),rockC=["#4a4a5a","#55556a","#3e3e4e","#5a5a6e"];
  B(0,0,w,d,.2,"#2e2e3a",-.2);for(let i=0;i<520;i++){const x=-X+R()*w,z=-Z+R()*d;H.S(x,0,z,1.4+R()*3.5,["#3a3a48","#34343f","#40404e"][i%3],{sy:.1},5,3)}
  B(0,0,w,d,.6,"#1c1c26",h);B(0,-Z,w,.6,h,"#2a2a36",0,true);B(0,Z,w,.6,h,"#2a2a36",0,true);B(-X,0,.6,d,h,"#2a2a36",0,true);B(X,0,.6,d,h,"#2a2a36",0,true);
  const wallLine=(pts,r0,r1)=>{for(let k=0;k<pts.length-1;k++){const a=pts[k],b=pts[k+1],L=Math.hypot(b[0]-a[0],b[1]-a[1]),n=Math.ceil(L/4);for(let i=0;i<=n;i++){const t=i/n,x=a[0]+(b[0]-a[0])*t,z=a[1]+(b[1]-a[1])*t,r=r0+R()*(r1-r0);
    H.S(x,r*.5,z,r,rockC[(i+k)%4],{sy:1.9},7,5);addC(IX+x,z,r*.85)}}};
  // tunnel d'entrée et grande caverne
  wallLine([[-12,150],[-12,100]],4,6);wallLine([[12,150],[12,100]],4,6);B(0,125,26,50,.8,"#24242e",16);
  wallLine([[-12,100],[-60,92],[-104,68],[-112,20],[-108,-24]],6,10);wallLine([[12,100],[60,92],[104,72],[112,28],[110,-20]],6,10);
  // lac souterrain + cascade souterraine
  {const lx=-60,lz=36;H.C(lx,lz,32,32,.15,40,"#2a6aa8",.02,{w:-.25});H.C(lx,lz,28,28,.16,40,"#3a8ad0",.04,{w:-.4});addC(IX+lx,lz,31);for(let i=0;i<24;i++){const a=i/24*6.28;H.S(lx+Math.cos(a)*33,.5,lz+Math.sin(a)*33,1.6+R()*1.4,rockC[i%4],{sy:.6})}
    for(const[ix,iz,r]of[[-70,30,4],[-50,46,3]]){H.S(ix,.4,iz,r,"#4a4a58",{sy:.4});H.C(ix,iz,.3,0,3,5,"#6ad8ff",.6,{w:-1.4})}
    for(let j=-4;j<4;j++)for(let k=0;k<6;k++){const y0=k*h/6,y1=(k+1)*h/6;g.quad([IX-104+j*1,y0,62],[IX-104+j*1+1,y0,62],[IX-104+j*1+1,y1,62],[IX-104+j*1,y1,62],[[1.5,1.7,1.9],[1.2,1.5,1.8]][(j+k)&1],.15)}
    for(let i=0;i<10;i++)H.S(-104+R()*8-4,R()*3,58+R()*4,1.5+R()*1.5,[1.4,1.45,1.5],{w:.2},6,4)}
  // forêt de cristaux
  const crystal=(x,z,s,c)=>{for(let k=0;k<4;k++){const a=R()*6.28,t=.2+R()*.5;H.C(x+Math.cos(a)*.4*s,z+Math.sin(a)*.4*s,.35*s,0,(1.6+R()*2.4)*s,6,c,0,{rz:Math.cos(a)*t,rx:Math.sin(a)*t,w:-1.4})}addC(IX+x,z,.8*s)};
  for(let i=0;i<70;i++){const x=24+R()*80,z=-16+R()*96;if(Math.hypot(x-60,z-28)<6)continue;crystal(x,z,.8+R()*1.4,["#6ad8ff","#b08aff","#8affd8"][i%3])}
  for(let i=0;i<4;i++)crystal(40+i*14,30+(i%2)*14,3.2,["#6ad8ff","#b08aff"][i%2]);
  // stalactites, stalagmites, champignons
  for(let i=0;i<220;i++){const x=-112+R()*224,z=-146+R()*292;if(Math.abs(x)<14&&z>96)continue;const s=.8+R()*2.4;H.C(x,z,s,0,s*3+R()*6,6,rockC[i%4],h-.3,{rx:Math.PI});if(i%2&&Math.hypot(x+60,z-36)>36){H.C(x,z,s*.9,0,s*2.6+R()*4,6,rockC[(i+1)%4]);addC(IX+x,z,s*.8)}}
  for(let i=0;i<120;i++){const x=-112+R()*224,z=-146+R()*292;if(Math.abs(x)<12&&z>96)continue;const s=.8+R()*.8;H.C(x,z,.08*s,.06*s,.5*s,5,"#d8d0f0");H.S(x,.55*s,z,.28*s,["#ff6ad8","#6affb8","#6ab8ff"][i%3],{sy:.5,w:-1.2},6,3)}
  // passages vers le fond, salle des épreuves, salle du dragon
  wallLine([[-108,-24],[-40,-40],[-20,-80]],6,9);wallLine([[110,-20],[40,-44],[20,-80]],6,9);
  wallLine([[-20,-80],[-80,-88],[-110,-120],[-100,-146]],6,9);wallLine([[20,-80],[48,-92]],6,9);
  "ABCDEFGH".split("").forEach((L,i)=>{const x=-92+i*8,z=-118;B(x,z,3,1,5,"#8a8a9a",0,true);B(x,z+.52,2,.05,2,"#d8d8ff",2,false,{w:-.8});for(let k=0;k<3;k++)B(x-.5+k*.5,z+.56,.18,.04,.5,"#ffd84a",2.6+(k%2)*.4,false,{w:-1})});
  {const x=16,z=-122;for(let i=0;i<11;i++){const a=i/11*Math.PI;H.C(x+Math.cos(a)*18,z+Math.sin(a)*4-4,1,.4,12+Math.sin(a)*10,6,"#e8e0cc",0,{rx:-.4})}H.S(x-22,3,z,4.4,"#e8e0cc",{sx:1.4,sy:.8},8,5);H.S(x-27,2,z+2,2.6,"#e8e0cc",{sx:1.6,sy:.6});for(let i=0;i<10;i++)H.S(x-12+i*3.4,1,z+6,1.1,"#e8e0cc",{sz:2})}
  // torches
  for(const[x,z]of[[-10,140],[10,140],[-10,115],[10,115],[-14,96],[14,96],[-40,-34],[40,-38],[-60,-100],[60,-90],[-100,0],[104,10],[0,40],[0,0]])H.torch(x,z,2);
  const chests=[{id:"g_lac",x:-60,z:-4,ry:.4},{id:"g_os",x:28,z:-130,ry:0},{id:"g_epreuve",x:-96,z:-134,ry:.8},{id:"g_cristaux",x:96,z:70,ry:-1}];
  // grotte de cristal secrète (Violette)
  wallLine([[52,-92],[116,-92]],4,6);wallLine([[52,-92],[49,-148]],4,6);
  floorTiles(H,56,116,-148,-96,"#2a2a44","#30304e",4);for(let i=0;i<36;i++){const x=62+R()*50,z=-144+R()*44;if(Math.hypot(x-88,z+124)<7||Math.abs(z+120)<5&&x<70)continue;crystal(x,z,.7+R()*1.1,["#c08aff","#8a6aff","#e0b0ff"][i%3])}
  B(47,-120,1.6,4,5,"#a07aff",0,false,{w:-1.6});
  const acts=[{x:43,z:-120,r:1.8,lbl:"Toucher le cristal fissuré",f:()=>{secretFound("g_cristal");intTP(61,-120,Math.PI/2,"Le cristal se fend… un passage s'ouvre !")}},
    {x:60,z:-120,r:1.5,lbl:"Ressortir par la fissure",f:()=>intTP(41,-120,-Math.PI/2,"Retour dans la grotte")}];
  for(const L in CAVE_SPAWN){if(L==="A")continue;const p=CAVE_SPAWN[L];acts.push({x:p[0],z:p[1]-2,r:1.5,lbl:"Sortir par la route "+L,f:()=>{const r=(typeof ROUTES!=="undefined"?ROUTES:[]).find(q=>q.l===L);if(r)INT.back={x:r.x+r.ox*.8,z:r.z+r.oz*.8,ry:Math.atan2(-r.ox,-r.oz)+Math.PI};exitBuilding()}});
    H.S(p[0],0,p[1]-1.6,1.6,"#3a3a4a",{sy:.5});B(p[0],p[1]-2,1.2,.4,1.8,"#8a8a9a");B(p[0],p[1]-1.78,.7,.05,.7,"#ffd84a",.8,false,{w:-1})}
  const npcs=[hiddenNPC("violette",88,-128,0)];
  return{w,d,h,npcs,acts,chests,dark:"grotte",name:"Grande grotte de Tenrya"}};

{const _cl=clearIntCollisions;clearIntCollisions=function(){_cl();for(let i=Math.floor((IX-260)/BXS);i<=Math.floor((IX+260)/BXS);i++)for(let j=Math.floor(-200/BXS);j<=Math.floor(200/BXS);j++)BXG.delete(i*100000+j);
  for(let i=Math.floor((IX-260)/8);i<=Math.floor((IX+260)/8);i++)for(let j=-26;j<=26;j++)CGR.delete(ckk(i,j))}}
