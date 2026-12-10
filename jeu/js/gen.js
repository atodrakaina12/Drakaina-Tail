/* ===== Monde 10x : Edoria déplacé, villes agrandies, nouvelles terres et villages ===== */
const EDX=2000;
(function(){const sx=x=>x>900?x+EDX:x;
  TOWNS.forEach(t=>{t.x=sx(t.x)});ROADS.forEach(r=>r.forEach(p=>{p[0]=sx(p[0])}));NPCDEF.forEach(d=>{if(!d[1])d[2]=sx(d[2])});
  for(const k in BOSS)BOSS[k].x=sx(BOSS[k].x);for(const k in ZONES)ZONES[k].cx=sx(ZONES[k].cx);CHESTS.forEach(c=>{c[0]=sx(c[0])});SIGNPOSTS.forEach(s=>{s[0]=sx(s[0])});SHARDS.forEach(s=>{s[0]=sx(s[0])});
  for(const id in Q)Q[id].steps.forEach(s=>{if(s.k==="goto")s.x=sx(s.x)})})();
/* rayon des villes : de vraies villes avec des rues */
const TR={magnolia:105,hargeon:58,akane:46,clover:46,onibus:52,shirotsume:58,oak:38,era:66,crocus:88,kunugi:48,oshibana:50,hosenka:50,acalypha:52,margaret:52,freesia:48,mildian:48,edovillage:40,edocite:70};
TOWNS.forEach(t=>{if(TR[t.id])t.r=TR[t.id]});
/* nouvelles terres */
const VNAMES=["Valcrest","Combe-aux-Loups","Pierrefeu","Hautecime","Lunebrume","Rochebrune","Fierlac","Bois-Joli","Brisevent","Val-Doré","Fontclaire","Port-Azur","Mirevale","Clairbois","Saule-Pleureur","Ventaile","Cœur-d'Argent","Roseraie","Bellefleur","Sombrecombe","Aubeclaire"];
const VPOS=[[-420,-950],[-60,-1100],[320,-980],[700,-1150],[-300,-1550],[150,-1700],[620,-1600],[1100,-900],
  [1000,-60],[1450,-480],[1500,-40],[1950,-120],[1100,360],[1620,320],[1460,860],
  [-250,960],[250,1000],[700,1110],[-100,1460],[420,1600],[1000,1460]];
const ISL=[["Azuria",-2200,-900,170],["Corallis",-2650,750,200],["Brumeval",-3050,-200,140],["Phare-Saint",-1850,1350,150],["Solvane",-1700,-1500,150]];
ISL.forEach(s=>{VNAMES.push(s[0]);VPOS.push([s[1],s[2]])});
const VZONE=i=>i<8?"nordlointain":i<15?"estlointain":i<21?"sudextreme":"iles";
ZONES.iles={n:"Îles du Couchant",kinds:["crabe","spectre","bandit","poissonCiel"],lv:[16,26],cx:-2400,cz:0};
ZONES.nordlointain={n:"Terres du Grand Nord",kinds:["yeti","loupN","golemP","spectre"],lv:[22,30],cx:200,cz:-1300};
ZONES.estlointain={n:"Plaines de l'Est lointain",kinds:["chevalier","sanglier","bandit","crabe"],lv:[24,32],cx:1450,cz:200};
ZONES.sudextreme={n:"Jungles du Sud",kinds:["demonL","spectreL","chevalier","golemP"],lv:[26,34],cx:350,cz:1250};
VPOS.forEach((p,i)=>{TOWNS.push({id:"v"+i,n:VNAMES[i],x:p[0],z:p[1],r:i>=21?40:30+(i*7)%14,h:0,coach:i<21?1:0,vil:1,isl:i>=21})});
ROADS.push([[60,-470],[60,-780],[320,-980]],[[320,-980],[-60,-1100]],[[-60,-1100],[-420,-950]],[[320,-980],[700,-1150]],[[-60,-1100],[-300,-1550]],[[-300,-1550],[150,-1700]],[[150,-1700],[620,-1600]],[[700,-1150],[620,-1600]],[[700,-1150],[1100,-900]],
  [[560,-60],[700,-60],[1000,-60]],[[1000,-60],[1450,-480]],[[1000,-60],[1500,-40]],[[1500,-40],[1950,-120]],[[1000,-60],[1100,360]],[[1100,360],[1620,320]],[[1620,320],[1460,860]],[[1450,-480],[1100,-900]],
  [[150,470],[150,760],[250,1000]],[[250,1000],[-250,960]],[[250,1000],[700,1110]],[[-250,960],[-100,1460]],[[-100,1460],[420,1600]],[[700,1110],[1000,1460]],[[700,1110],[1460,860]]);
const VLOOK=[["#7a5a3a","#4a3a2a","#3a2a1a"],["#3a5a8a","#1a3a5a","#aaaaaa"],["#8a3a3a","#5a1a1a","#222222"],["#4a7a4a","#2a4a2a","#5a3a1a"]];
VPOS.forEach((p,i)=>{const t="v"+i,nm=VNAMES[i],lk=VLOOK[i%4];
  NPCDEF.push(["vq"+i,t,0,-7,"Chef de "+nm,L(lk[0],lk[1],"#dddddd",{hat:lk[1]})],["vs"+i,t,-8,6,"Épicier de "+nm,L("#2f8f7a","#1f5f50","#333333"),{shop:"items"}],["vi"+i,t,8,6,"Aubergiste de "+nm,L("#8a4fb0","#5a2f80","#5a3a1a"),{inn:1}],
    ["vc"+i,t,12,-3,"Cocher de "+nm,L("#3a5a3a","#1a3a1a","#222222",{hat:"#222222"}),{coach:1}],["vp"+i,t,-7,-4,"Habitant de "+nm,L(lk[1],lk[0],lk[2]),{say:["Bienvenue à "+nm+" ! On voit rarement des mages de Drakaina Tail par ici.","Les routes deviennent dangereuses dès qu'on s'éloigne du village. Restez sur vos gardes."]}]);
  NPCDEF.push(["vt"+i,t,-12,6,"Tailleur de "+nm,L("#c04a8a","#7a2a5a","#e8c070"),{style:1}]);if(i>=21)NPCDEF.push(["vf"+i,t,12,8,"Pêcheur de "+nm,L("#3a6a9a","#1a3a5a","#5a3a1a",{hat:"#c8a860"}),{say:["La mer est calme aujourd'hui… mais méfie-toi des tempêtes, elles arrivent sans prévenir.","Avec ton bateau, tu peux aller partout sur l'océan. Appuie sur E près d'un quai pour embarquer."]}]);
  if(i%3===0||i>=21)NPCDEF.push(["vg"+i,t,-12,-2,"Armurier de "+nm,L("#6a4a3a","#3a2a1a","#222222"),{gear:i<8?5:6}]);
  const z=ZONES[VZONE(i)],lv=z.lv[0]+(i%5);const j=(i+1)%VPOS.length;
  Q["va"+i]={ch:8,t:"Menace sur "+nm,g:"vq"+i,rl:lv,offer:()=>["Des créatures rôdent autour de "+nm+" et attaquent nos voyageurs.","Bats-en 6 dans les environs, et le village saura te remercier."],
    steps:[{k:"kill",kinds:z.kinds,n:6,zone:VZONE(i),o:"Bats 6 monstres autour de "+nm},{k:"talk",npc:"vq"+i,o:"Retourne voir le chef de "+nm,say:["Les routes sont plus sûres grâce à toi. "+nm+" ne t'oubliera pas !"]}],xp:900*lv/10|0,jw:250*lv,items:{hipot:2}};
  Q["vb"+i]={ch:8,t:"Message pour "+VNAMES[j],g:"vq"+i,req:["va"+i],rl:lv,offer:()=>["Pourrais-tu porter ce message au chef de "+VNAMES[j]+" ? Nos villages doivent s'entraider."],
    steps:[{k:"talk",npc:"vq"+j,o:"Porte le message au chef de "+VNAMES[j],say:["Un message de "+nm+" ? Merci, voyageur. Voici pour ta peine."]}],xp:600*lv/10|0,jw:180*lv,items:{hiether:1}};
  CHESTS.push([p[0]+(i%2?90:-90),p[1]+(i%3?80:-70),{jw:300*lv}]);});
SIGNPOSTS.push([60,-760,"↑ Terres du Grand Nord"],[720,-50,"→ Est lointain"],[150,740,"↓ Jungles du Sud"]);

/* tailleurs et épiceries dans les grandes villes */
TOWNS.forEach(t=>{if(t.vil||!t.coach)return;NPCDEF.push(["tl_"+t.id,t.id,-15,11,"Tailleur de "+t.n.split(",")[0],L("#c04a8a","#7a2a5a","#e8c070"),{style:1}],["ep_"+t.id,t.id,15,11,"Épicerie de "+t.n.split(",")[0],L("#e0a040","#8a5a20","#5a3a1a"),{shop:"food"}])});
