/* ===== Secrets : Ato & Violette, quêtes secrètes, Tenrya, entrée du château, lacrimas cachées, orage ===== */
GEAR.push({t:7,arme:"Sceptre améthyste de Violette",tenue:"Robe des cristaux",a:105,d:88,hp:360,p:0},{t:8,arme:"Lame du néant d'Ato",tenue:"Manteau d'ombre d'Ato",a:130,d:110,hp:450,p:0});
const SQI={ame1:"Améthyste de Violette (1)",ame2:"Améthyste de Violette (2)",ame3:"Améthyste de Violette (3)",sce1:"Sceau d'ombre (1)",sce2:"Sceau d'ombre (2)",sce3:"Sceau d'ombre (3)",page:"Page perdue",carte:"Carte du capitaine Morgal"};
const sqInit=()=>{if(!P)return;P.sq=P.sq||{vio:0,ato:0,bib:0,cap:0};P.sqi=P.sqi||[];P.sc=P.sc||{};P.secretsFound=P.secretsFound||[]};
const hasI=k=>P.sqi&&P.sqi.includes(k),giveI=k=>{sqInit();if(hasI(k))return false;P.sqi.push(k);return true};
function secretFound(id){sqInit();if(!P.secretsFound.includes(id)){P.secretsFound.push(id);P.jw+=150;toast("Passage secret découvert ! +150 Joyaux","gold");checkAch();save();hud()}}
const HQ={};
function lootFor(id){if(id==="c_bureau")return{jw:2500,hiether:2};if(id==="g_cristaux")return{jw:2500,hiether:2};if(id==="c_etage")return{jw:2000,hipot:3};if(id==="c_tour")return{jw:3500,plume:2,hiether:1};if(id==="c_galerie")return{jw:1500,q:"ame2"};if(id==="g_lac")return{jw:1800,hipot:2};if(id==="g_os")return{jw:3000,plume:2};
  if(id==="g_epreuve")return{jw:1200,q:"sce1"};if(id==="f_sceau")return{jw:800,q:"sce2"};if(id[0]==="h"){const s=+id.slice(1),q=HQ[s];const r={jw:200+(s%9)*150};const it=["potion","ether","hipot","plume","hiether"][s%5];r[it]=1+(s%2);if(q)r.q=q;return r}return{jw:500}}
function openSecretChest(id){sqInit();if(P.sc[id])return;P.sc[id]=1;const L=lootFor(id),got=[];for(const k in L){if(k==="jw"){P.jw+=L.jw;got.push(fmt(L.jw)+" J")}else if(k==="q"){if(giveI(L.q))got.push("✦ "+SQI[L.q])}else{P.items[k]=(P.items[k]||0)+L[k];got.push(L[k]+" × "+ITEMS[k].n)}}
  sfx.gem();const ex=L.q==="carte"?["Une vieille carte tachée d'encre : un X marqué sur une plage, à l'ouest de la station d'Akaré. « Ici repose l'or du capitaine Morgal »."]:L.q&&L.q.startsWith("ame")&&P.sq.vio<1?["Une pierre violette, tiède au toucher. Elle semble appartenir à quelqu'un…"]:L.q&&L.q.startsWith("sce")&&P.sq.ato<1?["Un sceau noir gravé d'un œil fermé. Quelqu'un doit le chercher…"]:[];
  if(L.q==="carte"&&P.sq.cap<1){P.sq.cap=1;toast("Quête secrète : Le trésor du capitaine Morgal","gold")}say("Coffre secret",["Tu trouves : "+got.join(", ")+" !"].concat(ex));checkAch();save();hud()}
/* ---------- personnages cachés ---------- */
function hiddenNPC(nm,x,z,ry){vrmLoad(nm);const lk=nm==="ato"?{robe:"#3a3a3a",robe2:"#1a1a1a",hair:"#1a1a1a"}:{robe:"#1a1a2a",robe2:"#3a6ad8",hair:"#1a1a1a"};const n=nm==="ato"?"Ato":"Violette";
  const q={id:"sec_"+nm,x:IX+x,z,n,ry:ry||0,say:["…"],act:()=>SQ.talk(nm)};q.parts={vrm:nm,th:nm==="ato"?1.9:1.74,fb:charParts(Object.assign({seed:n,name:n},lk))};addC(q.x,q.z,.6);return q}
const SQ={
  talk(nm){sqInit();const s=P.sq;if(nm==="violette"){
    if(s.vio===0)return say("Violette",["… Oh. Tu m'as trouvée ?","Personne ne vient jamais jusqu'ici. Les cristaux me protègent… et me cachent.","Je m'appelle Violette. Je chantais autrefois dans les villes du royaume, avant de me réfugier ici.","J'ai perdu trois améthystes qui m'étaient très chères. Sans elles, ma voix s'éteint peu à peu.",
        "La première est dans une maison de Magnélia… celle d'une musicienne, derrière son instrument.","La deuxième est au château de Mercuria, derrière un tableau violet de la galerie.","La dernière est dans les ruines de Tenrya, sous une dalle gravée d'une étoile. Elle ne brille presque pas…"],[{t:"Je te les rapporterai.",f:()=>{s.vio=1;toast("Quête secrète : Les larmes de Violette","gold");sfx.spell();save()}},{t:"Plus tard"}]);
    if(s.vio===1){const n=["ame1","ame2","ame3"].filter(hasI).length;if(n<3)return say("Violette",["Il m'en manque encore "+(3-n)+"… Souviens-toi : la maison de la musicienne à Magnélia, le tableau violet du château, la dalle étoilée de Tenrya."]);
      s.vio=2;P.gear.hero=P.gear.hero||{a:0,t:0};P.gear.hero.a=Math.max(P.gear.hero.a,7);P.gear.hero.t=Math.max(P.gear.hero.t,7);P.jw+=6000;sfx.win();checkAch();save();hud();
      return say("Violette",["Mes trois améthystes… Tu les as toutes retrouvées !","Écoute… ma voix revient.","Prends ceci : le Sceptre améthyste et la Robe des cristaux. Ils ont été forgés dans le cœur de cette grotte. Personne d'autre ne les possède.","(Tu reçois : Sceptre améthyste de Violette, Robe des cristaux, 6 000 Joyaux)","Encore une chose… Sous le château de Mercuria vit un homme nommé Ato. Si tu le trouves, dis-lui que Violette pense encore à lui."])}
    return say("Violette",["Merci encore. Quand tu passes près d'un cristal, écoute bien : c'est peut-être ma chanson.","Ato se cache sous le château. Il faut d'abord trouver le bureau secret de la bibliothèque… puis une tombe qui n'est pas vraiment fermée."])}
   if(nm==="ato"){
    if(s.ato===0)return say("Ato",["…","Peu de gens trouvent ce caveau. Et ceux qui le trouvent repartent rarement avec leur curiosité intacte.","Je suis Ato. Autrefois, je gardais les secrets de ce château. Aujourd'hui, je garde les miens.",s.vio>=2?"Violette t'envoie ? … Alors tu es digne de confiance.":"Tu as du cran d'être descendu jusqu'ici.",
        "J'ai besoin de trois Sceaux d'ombre, volés il y a longtemps. Sans eux, ma lame reste endormie.","Le premier repose dans la grande grotte de Tenrya, dans la salle des épreuves.","Le deuxième est derrière la cascade du château. Il faut s'approcher très près de l'eau pour voir le passage.","Le dernier est dans la cave secrète d'une maison du port de Hargane, chez un forgeron."],[{t:"Je les trouverai.",f:()=>{s.ato=1;toast("Quête très secrète : Le serment d'Ato","gold");sfx.spell();save()}},{t:"Pas maintenant"}]);
    if(s.ato===1){const n=["sce1","sce2","sce3"].filter(hasI).length;if(n<3)return say("Ato",["Il manque encore "+(3-n)+" sceau"+(3-n>1?"x":"")+". La grotte de Tenrya, la cascade, la cave du forgeron de Hargane. Ne reviens pas les mains vides."]);
      s.ato=2;P.gear.hero=P.gear.hero||{a:0,t:0};P.gear.hero.a=8;P.gear.hero.t=8;P.jw+=12000;P.items.hiether=(P.items.hiether||0)+5;P.items.plume=(P.items.plume||0)+5;sfx.win();checkAch();save();hud();
      return say("Ato",["Les trois sceaux… réunis.","Ma lame se réveille enfin. Mais elle ne m'appartient plus : c'est toi qui l'as méritée.","Prends la Lame du néant et le Manteau d'ombre. Il n'en existe qu'un exemplaire dans tout le royaume.","(Tu reçois : Lame du néant d'Ato, Manteau d'ombre d'Ato, 12 000 Joyaux, 5 super éthers, 5 plumes du phénix)","Et ne parle à personne de ce caveau."])}
    return say("Ato",["Tu portes bien ma lame. Fais-en bon usage.",s.vio>=2?"Violette chante de nouveau, à ce qu'on dit. Merci pour elle.":"Si tu croises une fille aux cheveux sombres dans une grotte de cristal… dis-lui que je vais bien."])}},
  ghostBook(){sqInit();const s=P.sq;if(s.bib===0)return say("Livre lumineux",["Les pages tournent toutes seules… Une voix murmure :","« Là où dort le premier maître, quand la lune est haute, une page attend celui qui sait lire. »"],[{t:"Chercher cette page",f:()=>{s.bib=1;toast("Quête secrète : Le livre qui murmure","gold");save()}},{t:"Refermer le livre"}]);
    if(s.bib===1&&hasI("page")){s.bib=2;P.jw+=3000;P.items.hiether=(P.items.hiether||0)+3;sfx.win();checkAch();save();hud();return say("Livre lumineux",["La page se glisse d'elle-même dans le livre. Une lumière douce t'enveloppe.","(Tu reçois : 3 000 Joyaux, 3 super éthers)"])}
    return say("Livre lumineux",s.bib===2?["Le livre est silencieux, comme apaisé."]:["« La tombe du premier maître… quand la lune est haute… »"])}};
/* ---------- succès secrets ---------- */
ACH.push(["sq_vio","Les larmes de Violette","Terminer une quête très bien cachée",()=>P.sq&&P.sq.vio>=2,"Ami·e de Violette",0],["sq_ato","Le serment d'Ato","Terminer la quête la plus secrète du royaume",()=>P.sq&&P.sq.ato>=2,"Héritier de l'ombre",0],
  ["sq_bib","Le livre qui murmure","Rendre sa page au livre",()=>P.sq&&P.sq.bib>=2,"Érudit des secrets",0],["sq_cap","Trésor du capitaine","Déterrer l'or du capitaine Morgal",()=>P.sq&&P.sq.cap>=2,"Chasseur de trésor",0],
  ["sec5","Fouineur","Découvrir 5 passages secrets",()=>P.secretsFound&&P.secretsFound.length>=5,"Fouineur",1000]);
/* ---------- journal ---------- */
{const _j=journal;journal=function(){_j();sqInit();const s=P.sq,L=[];const st=(v,a,b,c)=>v===0?null:v===1?a:b;
  const add=(v,t,h1)=>{if(v>0)L.push("<li><b>"+t+(v>=2?" ✓":"")+"</b>"+(v>=2?"Terminée":h1)+"</li>")};
  add(s.vio,"Les larmes de Violette",["ame1","ame2","ame3"].filter(hasI).length+" / 3 améthystes · retourne voir Violette dans sa grotte de cristal");add(s.ato,"Le serment d'Ato",["sce1","sce2","sce3"].filter(hasI).length+" / 3 sceaux d'ombre · Ato attend dans son caveau");
  add(s.bib,"Le livre qui murmure",hasI("page")?"Rapporte la page au livre de la bibliothèque du château":"La tombe du premier maître, quand la lune est haute…");add(s.cap,"Le trésor du capitaine Morgal","Un X sur une plage à l'ouest d'Akaré");void st;
  if(L.length)$("pbox").insertAdjacentHTML("beforeend",'<h4 class="jh">Quêtes secrètes</h4><ul class="ql">'+L.join("")+"</ul>")}}
/* ---------- lieux extérieurs cachés ---------- */
let OUTS=[];
function secretsWorld(){OUTS=[];const R=rngS(4242);
  // château : porte au pied de la falaise + passage derrière la cascade
  {const cx=258,cz=-100,RR=a=>31+2.6*Math.sin(3*a+1)+1.8*Math.sin(7*a)+1.2*Math.sin(13*a+2),ga=Math.PI*.72,ux=Math.cos(ga),uz=Math.sin(ga),r0=RR(ga)*1.04,gx=cx+ux*r0,gz=cz+uz*r0,g=CG(gx,gz),y=ground(gx,gz)-.3,ry=-ga+Math.PI/2;
    const P2=(u,v)=>[gx+ux*v-uz*u,gz+uz*v+ux*u];for(const sd of[-1,1]){const p=P2(sd*5.5,1.5);cyl(g,T({x:p[0],y,z:p[1]}),2.4,2.2,13,10,"#ece6da");cyl(g,T({x:p[0],y:y+13,z:p[1]}),2.8,0,5,10,"#4c58a0");addC(p[0],p[1],2.4)}
    {const p=P2(0,.8);box(g,T({x:p[0],y,z:p[1],ry}),9,11,2,"#e2dccd");box(g,T({x:p[0]+ux*1.02,y:y+.2,z:p[1]+uz*1.02,ry}),4.2,6.2,.2,"#3a2418");box(g,T({x:p[0]+ux*1.05,y:y+6.6,z:p[1]+uz*1.05,ry}),5.4,.6,.3,"#c9a24a");box(g,T({x:p[0]+ux*1.1,y:y+8,z:p[1]+uz*1.1,ry,w:.6}),2.2,2.6,.06,"#a81e2a")}
    for(let i=-3;i<=3;i++){const p=P2(i*.9,3.2);box(g,T({x:p[0],y:y-.2,z:p[1],ry}),.85,.25,2.6,"#cfc8b8")}
    const ex=cx+ux*38.5,ez=cz+uz*38.5;ENTR.push({x:ex,z:ez,ox:ux,oz:uz,k:"mercuria",town:"crocus",seed:9001,nm:"Château de Mercuria"});
    const wa=Math.PI*.97,wx=cx+Math.cos(wa)*37.2,wz=cz+Math.sin(wa)*37.2;OUTS.push({x:wx,z:wz,r:2.2,lbl:"Se glisser derrière la cascade",f:()=>{secretFound("cascade");enterBuilding({x:wx,z:wz,ox:Math.cos(wa),oz:Math.sin(wa),k:"cascade",seed:4141,nm:"Grotte derrière la cascade"})}})}
  // Tenrya
  const TX=-1280,TZ=-10;
  {const a=Math.atan2(70,100),ux=Math.cos(a),uz=Math.sin(a),mx=-1180,mz=60,g=CG(mx,mz),y=ground(mx,mz);
    sph(g,T({x:mx-ux*9,y:y-3,z:mz-uz*9,sy:.65}),15,"#6a6a5a",10,6);addC(mx-ux*11,mz-uz*11,13);
    for(let i=0;i<=10;i++){const t=i/10*Math.PI,lx=Math.cos(t)*6.5,ly=Math.sin(t)*7.5,p=[mx-uz*lx,mz+ux*lx];sph(g,T({x:p[0],y:y+ly,z:p[1],sy:1.1}),2.6+R()*1.4,["#7a7a6a","#6a6a5c","#8a8a7a"][i%3],7,5);if(ly<3)addC(p[0],p[1],2.4)}
    box(g,T({x:mx-ux*1.6,y:y-.2,z:mz-uz*1.6,ry:-a+Math.PI/2}),11,7.4,3,"#050508");for(let i=0;i<6;i++)sph(g,T({x:mx+ux*(1+R()*3)-uz*(R()*10-5),y:y+.2,z:mz+uz*(1+R()*3)+ux*(R()*10-5),sy:.5}),.8+R(),"#5a5a4e",6,3);
    for(const sd of[-1,1]){const px=mx+ux*4-uz*sd*9,pz=mz+uz*4+ux*sd*9,yy=ground(px,pz);box(CG(px,pz),T({x:px,y:yy,z:pz,ry:-a+Math.PI/2}),1.6,2.6,.5,"#a8a49a");addC(px,pz,.9)}
    ENTR.push({x:mx+ux*2.6,z:mz+uz*2.6,ox:ux,oz:uz,k:"grotte",town:"tenro",seed:7777,nm:"Grande grotte de Tenrya"});SIGNS.push({t:"Grotte des épreuves de rang S",x:mx,y:y+12,z:mz})}
  // ruines effondrées
  const ruinC=["#a8a294","#9a9486","#b4ae9e","#8e887a"];const sites=[[.25,88],[1.05,105],[1.75,78],[2.35,118],[-.45,125],[-1.65,70],[-2.35,110],[.7,140]];
  sites.forEach(([a,r],si)=>{const x0=TX+Math.cos(a)*r,z0=TZ+Math.sin(a)*r;if(ground(x0,z0)<1.5)return;const g=CG(x0,z0),y=ground(x0,z0)-.3,rr=R()*6.28,cs=Math.cos(rr),sn=Math.sin(rr),P2=(u,v)=>[x0+u*cs-v*sn,z0+u*sn+v*cs];
    box(g,T({x:x0,y:y-.3,z:z0,ry:rr}),14,.6,10,ruinC[3]);
    for(let k=0;k<4;k++){const u=-6+k*4,pp=P2(u,-4.5);for(let s=0;s<3;s++){const hh=1.5+R()*4.5;box(g,T({x:pp[0]+Math.cos(rr)*s*1.3,y,z:pp[1]+Math.sin(rr)*s*1.3,ry:rr,rz:(R()-.5)*.08}),1.3,hh,.8,ruinC[(k+s)%4])}addC(pp[0],pp[1],1.2)}
    for(let k=0;k<5;k++){const pp=P2(-5+k*2.6,3.2);if(R()<.5){const hh=1.5+R()*4;cyl(g,T({x:pp[0],y,z:pp[1]}),.55,.5,hh,10,ruinC[k%3]);cyl(g,T({x:pp[0],y:y+hh-.1,z:pp[1],rz:.3}),.5,.5,.4,10,ruinC[(k+1)%3]);addC(pp[0],pp[1],.7)}
      else{cyl(g,T({x:pp[0],y:y+.5,z:pp[1],rz:Math.PI/2,ry:rr+R()}),.5,.5,4+R()*2,10,ruinC[k%3]);addC(pp[0],pp[1],1)}}
    if(R()<.7){const pp=P2(0,0);for(const sd of[-1,1]){box(g,T({x:pp[0]+Math.cos(rr)*sd*2,y,z:pp[1]+Math.sin(rr)*sd*2,ry:rr}),.9,4,.9,ruinC[0]);addC(pp[0]+Math.cos(rr)*sd*2,pp[1]+Math.sin(rr)*sd*2,.7)}for(let i=0;i<5;i++){const t=i/4*Math.PI;if(i===3)continue;box(g,T({x:pp[0]+Math.cos(rr)*Math.cos(t)*-2,y:y+4+Math.sin(t)*1.4,z:pp[1]+Math.sin(rr)*Math.cos(t)*-2,ry:rr,rz:t-Math.PI/2}),.8,1,.9,ruinC[1])}}
    for(let i=0;i<14;i++){const pp=P2(R()*14-7,R()*10-5);box(g,T({x:pp[0],y:y+.1,z:pp[1],ry:R()*3,rx:R()*.4,rz:R()*.4}),.5+R()*.9,.4+R()*.5,.5+R()*.8,ruinC[i%4])}
    for(let i=0;i<9;i++){const pp=P2(R()*12-6,R()*8-4);sph(g,T({x:pp[0],y:y+.3+R()*1.5,z:pp[1],sy:.35,w:.2}),.6+R()*.8,["#4a8a3a","#5a9a42","#3e7a34"][i%3],6,3)}
    if(si===2){const pp=P2(3.5,-1.5),gg=CG(pp[0],pp[1]),yy=ground(pp[0],pp[1]);box(gg,T({x:pp[0],y:yy-.08,z:pp[1],ry:rr}),1.3,.12,1,"#9a948a");for(let k=0;k<5;k++){const t=k/5*6.28;box(gg,T({x:pp[0]+Math.cos(t)*.25,y:yy+.05,z:pp[1]+Math.sin(t)*.25,ry:t,w:-.8}),.05,.02,.3,"#b08aff")}
      OUTS.push({x:pp[0],z:pp[1],r:1.3,lbl:"Soulever la dalle étoilée",cond:()=>!hasI("ame3"),f:()=>{giveI("ame3");sfx.gem();say("Dalle étoilée",["Sous la dalle, une petite pierre violette scintille faiblement.","(Tu obtiens : "+SQI.ame3+")"].concat(P.sq.vio<1?["Elle semble appartenir à quelqu'un…"]:[]));save()}})}
    SIGNS.push({t:"Ruines de Tenrya",x:x0,y:y+9,z:z0,small:1})});
  // vaisseau volant de Grimoire Heart
  {const x=-1060,z=-150,y=62,g=CG(x,z),H="#3a2a4a",GD="#c9a24a";box(g,T({x,y,z}),14,5,60,H);box(g,T({x,y:y-2.6,z}),10,2.6,50,"#2a1e36");box(g,T({x,y:y-4.6,z}),5,2,38,"#241a2e");box(g,T({x,y:y+5,z}),14.4,.5,60.4,GD);
    cyl(g,T({x,y:y+2,z:z-33,rx:-Math.PI/2}),4,0,10,8,H);cyl(g,T({x,y:y+2,z:z-38,rx:-Math.PI/2}),.4,.1,10,5,GD);box(g,T({x,y:y+7,z:z+26}),12,5,8,"#2e2240");
    for(const[dz,hh]of[[-16,26],[0,32],[16,24]]){cyl(g,T({x,y:y+5,z:z+dz}),.45,.35,hh,6,"#4a3a2a");for(let k=0;k<3;k++){const sy=y+10+k*(hh/3.6),sw=12-k*2.5;box(g,T({x,y:sy,z:z+dz+.6,w:.15}),sw,hh/4.4,.2,k===1?"#e8e0d0":"#d8d0c0")}box(g,T({x,y:y+10+hh/3.6,z:z+dz+.85,w:-.6}),2.4,2.4,.06,"#8a1a3a")}
    for(const sd of[-1,1])for(let k=0;k<3;k++){cyl(g,T({x:x+sd*8,y:y-1,z:z-12+k*12,rz:sd*Math.PI/2}),1.4,1.4,2,8,"#5a4a3a");sph(g,T({x:x+sd*10,y:y-1,z:z-12+k*12,w:-1}),.8,"#ff4a6a",6,3)}
    SIGNS.push({t:"Vaisseau de Grimoire Heart",x,y:y+40,z})}
  // tombe du premier maître (quête du livre) et trésor du capitaine
  OUTS.push({x:-1200,z:-119.5,r:2,lbl:"Examiner la tombe du premier maître",cond:()=>P.sq&&P.sq.bib===1&&!hasI("page"),f:()=>{const t=P.time,night=t<.24||t>.79;if(!night)return say("Tombe du premier maître",["Une inscription dit : « Je veille quand la lune veille. » Il faudra revenir de nuit."]);giveI("page");sfx.gem();say("Tombe du premier maître",["Sous la lumière de la lune, une page dorée apparaît au pied de la tombe.","(Tu obtiens : "+SQI.page+")"]);save()}});
  {let bx=-372,bz=246;for(let i=0;i<400;i++){const x=-318-40-R()*60,z=228+R()*60-30,h=ground(x,z);if(h>.35&&h<1.4&&!blocked(x,z,1.5)){bx=x;bz=z;break}}const g=CG(bx,bz),y=ground(bx,bz);for(const r of[.7,-.7])box(g,T({x:bx,y:y-.05,z:bz,ry:r}),.12,.1,1.3,"#6a4a2a");
    OUTS.push({x:bx,z:bz,r:1.4,lbl:"Creuser ici",cond:()=>P.sq&&P.sq.cap===1,f:()=>{P.sq.cap=2;P.jw+=5000;P.items.plume=(P.items.plume||0)+3;P.items.hipot=(P.items.hipot||0)+3;sfx.win();checkAch();save();hud();say("Trésor du capitaine Morgal",["Ta main heurte un coffre de bois pourri… rempli de pièces d'or !","(Tu reçois : 5 000 Joyaux, 3 plumes du phénix, 3 super potions)"])}})}}
{const _nt=newTowns;newTowns=function(){_nt.apply(this,arguments);try{secretsWorld()}catch(e){console.error(e)}}}
/* maisons désignées (quêtes) */
{const _re=registerEntrances;registerEntrances=function(){_re.apply(this,arguments);const pick=(town,f,q,th)=>{const T0=TOWN[town];if(!T0)return;const L=ENTR.filter(e=>e.k==="maison"&&e.town===town);if(!L.length)return;L.sort(f);const e=L[0];e.forceSecret=true;e.theme=th;HQ[e.seed]=q};
  pick("magnolia",(a,b)=>b.x-a.x,"ame1","musicien");pick("hargeon",(a,b)=>a.x-b.x,"sce3","forgeron");pick("hargeon",(a,b)=>b.x-a.x,"carte","collection");
  for(const e of ENTR)if(e.k==="maison"&&!e.theme)e.theme=null}}
/* ---------- lacrimas plus discrètes ---------- */
drawLac=function(t){if(INSIDE)return;const L2=lighting(),night=L2.night||0;LAC.forEach((l,i)=>{if(P.lac.includes(i))return;const d=Math.hypot(l[0]-pl.x,l[1]-pl.z);if(d>(night>.5?60:32))return;
  const s=.62+Math.sin(t*2+i)*.06;drawMesh(lacM[l[2]],mdl(l[0],ground(l[0],l[1])+.28+Math.sin(t*1.3+i)*.06,l[1],t*.6+i,s),ONE,.15+night*.9)})};
/* ---------- vrai tonnerre ---------- */
function thunder(dist){const c=AMB&&AMB.ctx;if(!c||OPT.sound===false||OPT.thunder===false)return;const sr=c.sampleRate,dur=5+Math.random()*2.5,L=Math.floor(sr*dur),b=c.createBuffer(2,L,sr),near=dist<.35;
  const bursts=[];let t0=0;for(let i=0;i<7+Math.random()*7;i++){bursts.push([t0,(.4+Math.random()*.6)*(i?1:1.2),.25+Math.random()*1.1]);t0+=Math.random()*(i<3?.25:.6)}
  for(let ch=0;ch<2;ch++){const d=b.getChannelData(ch);let br=0,br2=0;for(let i=0;i<L;i++){const t=i/sr,w=Math.random()*2-1;br=(br+.025*w)/1.025;br2=(br2+.08*w)/1.08;let env=0;for(const q of bursts){if(t>=q[0]){env+=q[1]*Math.exp(-(t-q[0])/q[2])*Math.min(1,(t-q[0])*30)}}
      env*=Math.min(1,t*6)*Math.exp(-t/(dur*.55));let v=br*6*env+br2*1.2*env*(near?1:.4);if(near&&t<.22)v+=w*Math.exp(-t*16)*.9*(1-t*3);d[i]=v}}
  const s=c.createBufferSource();s.buffer=b;const lp=c.createBiquadFilter();lp.type="lowpass";lp.frequency.setValueAtTime(near?2200:700,c.currentTime);lp.frequency.exponentialRampToValueAtTime(near?220:140,c.currentTime+2.5);
  const lo=c.createBiquadFilter();lo.type="lowshelf";lo.frequency.value=120;lo.gain.value=8;const gn=c.createGain();gn.gain.value=(OPT.vol==null?.8:OPT.vol)*(near?.32:.18)*(INSIDE?.4:1)*(OPT.avol==null?1:Math.max(.2,OPT.avol*2));s.connect(lp);lp.connect(lo);lo.connect(gn);gn.connect(c.destination);s.start()}

/* ---------- château : étages, balcons et chemin de ronde ---------- */
function castleE(){return ENTR.find(e=>e.k==="mercuria")}
function enterCastleAt(x,z,ry,txt){const e=castleE();if(!e||BOAT.on)return;loadingFade(txt||"Château de Mercuria",()=>{buildInterior(e);INSIDE=true;INT.back={x:e.x+e.ox*.8,z:e.z+e.oz*.8,ry:Math.atan2(-e.ox,-e.oz)+Math.PI};
  pl.x=IX+x;pl.z=z;pl.ry=ry;cam.yaw=ry;cam.pitch=.28;INT.cd=cam.dist;cam.dist=Math.min(cam.dist,6.5);eye=null;placeFollowers();$("mm").style.visibility="hidden";lastReg=""})}
const terrSpot=(a,r)=>{const R2=MERC.RR(a)*.9,rr=r||(25.7+R2-1.4)/2;return[MERC.cx+Math.cos(a)*rr,MERC.cz+Math.sin(a)*rr]};
function toTerrace(a){if(!MERC||!INT)return;const p=terrSpot(a),ry=Math.atan2(Math.cos(a),-Math.sin(a));INT.back={x:p[0],z:p[1],ry};exitBuilding()}
{const _sw=secretsWorld;secretsWorld=function(){_sw();if(!MERC)return;for(const[a,x,z,ry,l]of[[2.15,71.8,0,Math.PI/2,"Entrer au château (balcon ouest)"],[4.6,132.2,0,-Math.PI/2,"Entrer au château (balcon est)"],[2.9,154,-9.6,0,"Entrer dans la tour"]]){const p=terrSpot(a,25.9);OUTS.push({x:p[0],z:p[1],r:1.7,lbl:l,f:()=>enterCastleAt(x,z,ry)})}
  OUTS.push({x:MERC.cx+3.6,z:MERC.cz-9.6,r:1.8,lbl:"Entrer dans le donjon",f:()=>enterCastleAt(102,-28,Math.PI)});SIGNS.push({t:"Chemin de ronde",x:terrSpot(2.15)[0],y:MERC.TP+5,z:terrSpot(2.15)[1],small:1})}}
/* caméra sur le chemin de ronde : ne traverse pas les remparts */
{const _ch=camHook;camHook=function(e,tg){e=_ch(e,tg);if(INSIDE||!MERC||Math.abs(pl.y-MERC.TP)>.5)return e;const C=[MERC.cx,MERC.cz],rp=Math.hypot(pl.x-C[0],pl.z-C[1]);
  const re=p=>Math.hypot(p[0]-C[0],p[2]-C[1]),bad=p=>rp>24.6?re(p)<26:re(p)>23.2;if(!bad(e))return e;
  for(let k=.95;k>.05;k-=.05){const p=[tg[0]+(e[0]-tg[0])*k,tg[1]+(e[1]-tg[1])*k+(1-k)*1.2,tg[2]+(e[2]-tg[2])*k];if(!bad(p))return p}return[tg[0],tg[1]+1.5,tg[2]]}}

/* ---------- Tenrya : les 8 routes de l'épreuve de rang S ---------- */
let ROUTES=[];
{const _sw2=secretsWorld;secretsWorld=function(){_sw2();ROUTES=[];const TX=-1280,TZ=-10,am=Math.atan2(70,100),rm=Math.hypot(100,70),R=rngS(99);
  ROUTES.push({l:"A",x:-1180+Math.cos(am)*2.6,z:60+Math.sin(am)*2.6,ox:Math.cos(am),oz:Math.sin(am)});const ks=[-1,1,-2,2,-3,3,4];
  "BCDEFGH".split("").forEach((L,i)=>{const a=am+ks[i]*.13,ux=Math.cos(a),uz=Math.sin(a),mx=TX+ux*rm,mz=TZ+uz*rm;if(ground(mx,mz)<1.2)return;const g=CG(mx,mz),y=ground(mx,mz);
    sph(g,T({x:mx-ux*5,y:y-2,z:mz-uz*5,sy:.7}),8,"#6a6a5a",9,5);addC(mx-ux*6,mz-uz*6,6.5);
    for(let k=0;k<=8;k++){const t=k/8*Math.PI,lx=Math.cos(t)*3.4,ly=Math.sin(t)*4,p=[mx-uz*lx,mz+ux*lx];sph(g,T({x:p[0],y:y+ly,z:p[1],sy:1.1}),1.5+R()*.8,["#7a7a6a","#6a6a5c","#8a8a7a"][k%3],6,4);if(ly<2)addC(p[0],p[1],1.3)}
    box(g,T({x:mx-ux*.8,y:y-.2,z:mz-uz*.8,ry:-a+Math.PI/2}),5.6,4.2,1.6,"#050508");
    const sx=mx+ux*2.4+uz*3.6,sz=mz+uz*2.4-ux*3.6,sy=ground(sx,sz);box(CG(sx,sz),T({x:sx,y:sy,z:sz,ry:-a+Math.PI/2}),1.2,1.8,.35,"#a8a49a");box(CG(sx,sz),T({x:sx+ux*.19,y:sy+.9,z:sz+uz*.19,ry:-a+Math.PI/2,w:-.8}),.6,.6,.04,"#ffd84a");addC(sx,sz,.7);
    const r={l:L,x:mx+ux*2.4,z:mz+uz*2.4,ox:ux,oz:uz};ROUTES.push(r);ENTR.push({x:r.x,z:r.z,ox:ux,oz:uz,k:"grotte",town:"tenro",seed:7777,nm:"Épreuve de rang S · Route "+L,spawn:L});
    SIGNS.push({t:"Route "+L,x:mx,y:y+6,z:mz,small:1})})}}
{const _eb=enterBuilding;enterBuilding=function(e){if(!e||!e.spawn)return _eb(e);const p=CAVE_SPAWN[e.spawn];loadingFade("Chargement · "+e.nm,()=>{buildInterior(e);INSIDE=true;INT.back={x:e.x+e.ox*.8,z:e.z+e.oz*.8,ry:Math.atan2(-e.ox,-e.oz)+Math.PI};
  pl.x=IX+p[0];pl.z=p[1];pl.ry=p[2];cam.yaw=p[2];cam.pitch=.28;INT.cd=cam.dist;cam.dist=Math.min(cam.dist,6.5);eye=null;placeFollowers();$("mm").style.visibility="hidden";lastReg="";P.st.ints=(P.st.ints||0)+1})}}
