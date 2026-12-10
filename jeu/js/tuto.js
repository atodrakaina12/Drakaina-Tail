/* ===== Caméra libre en combat ===== */
{const _bc=bCamera;bCamera=function(t){const r=_bc(t);if(!BT)return r;const c=BT.cam||(BT.cam={y:0,p:0,d:1});if(!c.y&&!c.p&&c.d===1)return r;const tg=r.tg;
  const dx=r.e[0]-tg[0],dy=r.e[1]-tg[1],dz=r.e[2]-tg[2],hd=Math.hypot(dx,dz),L=Math.hypot(dx,dy,dz)*c.d,yaw=Math.atan2(dx,dz)+c.y,pit=clamp(Math.atan2(dy,hd)+c.p,.06,1.35);
  const e=[tg[0]+Math.sin(yaw)*Math.cos(pit)*L,tg[1]+Math.sin(pit)*L,tg[2]+Math.cos(yaw)*Math.cos(pit)*L],gh=ground(e[0],e[2])+1;if(e[1]<gh)e[1]=gh;return{tg,e}}}
{let bd=null;const C=$("cv3");
  C.addEventListener("pointerdown",e=>{if(!BT)return;bd={x:e.clientX,y:e.clientY,id:e.pointerId};try{C.setPointerCapture(e.pointerId)}catch(x){}},true);
  C.addEventListener("pointermove",e=>{if(!BT||!bd||bd.id!==e.pointerId)return;const c=BT.cam||(BT.cam={y:0,p:0,d:1}),k=.006*(OPT.sens||1);c.y-=(e.clientX-bd.x)*k;c.p=clamp(c.p+(e.clientY-bd.y)*k*(OPT.invY?-1:1),-.9,1);bd.x=e.clientX;bd.y=e.clientY});
  ["pointerup","pointercancel"].forEach(t=>C.addEventListener(t,()=>bd=null));
  C.addEventListener("wheel",e=>{if(!BT)return;e.stopImmediatePropagation();e.preventDefault();const c=BT.cam||(BT.cam={y:0,p:0,d:1});c.d=clamp(c.d+e.deltaY*.0012,.45,1.8)},{capture:true,passive:false});
  C.addEventListener("contextmenu",e=>{if(BT)e.preventDefault()});
  C.addEventListener("dblclick",()=>{if(BT)BT.cam={y:0,p:0,d:1}});
  const h=document.createElement("div");h.className="bcamhint";h.textContent="🖱️ Glisse pour tourner la caméra · molette : zoom · double-clic : recentrer";$("vPlay").appendChild(h);
  setInterval(()=>{h.classList.toggle("on",!!BT);const c=document.querySelector(".chal");if(c)c.style.display=BT||STY?"none":""},300)}

/* ===== Tutoriel ===== */
const K_=a=>'<kbd>'+esc(keyName(BIND[a]))+"</kbd>";
const TUTO=()=>[
  ["🐉","Bienvenue dans Drakaina Tail !","Tu viens de rejoindre la guilde. Ce petit tutoriel t'explique les bases en quelques étapes. Tu pourras le revoir à tout moment depuis le menu de démarrage."],
  ["🚶","Se déplacer",K_("avancer")+K_("gauche")+K_("reculer")+K_("droite")+" pour marcher.<br>Garde "+K_("courir")+" appuyée pour courir.<br>"+K_("sauter")+" pour sauter."],
  ["🎥","La caméra","Bouge la <b>souris</b> pour regarder autour de toi. Clique dans le jeu pour capturer la souris et tourner librement.<br><b>Molette</b> : rapprocher ou éloigner la caméra.<br><kbd>Échap</kbd> libère la souris et ouvre le menu."],
  ["💬","Parler et explorer","Approche-toi d'un personnage ou d'un coffre et appuie sur "+K_("interagir")+".<br><b style='color:#ffd76a'>« ! » doré</b> : quête principale · <b>« ! » argenté</b> : quête secondaire.<br>Les étoiles de la mini-carte montrent où aller. "+K_("carte")+" ouvre la grande carte."],
  ["🎒","Inventaire et objets",K_("inventaire")+" ouvre ton sac (nourriture, boissons, potions, ton arme de classe).<br>Utilise vite un objet avec les touches <kbd>1</kbd> <kbd>2</kbd> <kbd>3</kbd> <kbd>4</kbd> de la barre en bas.<br>"+K_("journal")+" : journal des quêtes · "+K_("equipe")+" : ton équipe."],
  ["🍖","Faim et soif","Les jauges orange et bleue diminuent avec le temps. Achète à manger et à boire chez les <b>épiciers</b> des villes, sinon tu ne pourras plus courir et tu perdras des forces."],
  ["⚔️","Les combats","Les combats commencent quand tu touches un monstre. Choisis <b>Attaque</b>, <b>Magie</b> (dont la technique de ta classe), <b>Objets</b>, <b>Défense</b> ou <b>Fuite</b>.<br>Flèches + Entrée, ou la souris. Chaque monstre a un point faible élémentaire.<br><b>Pendant le combat</b>, glisse avec la souris pour tourner la caméra et utilise la molette pour zoomer."],
  ["💎","Joyaux et boutiques","Les quêtes et les combats rapportent des <b>Joyaux</b>. Dépense-les chez les épiciers, armuriers et <b>tailleurs</b> (nouvelles tenues et coiffures pour le style personnalisable)."],
  ["⛵","Voyager","Ton bateau t'attend au <b>port de Hargane</b> : approche-toi et appuie sur "+K_("interagir")+" pour naviguer jusqu'aux îles. Les cochers des villes déjà visitées te font voyager rapidement."],
  ["✨","À toi de jouer !","Une dernière chose : quelques petits défis vont s'afficher en haut de l'écran pour t'entraîner. Réussis-les tous pour gagner <b>100 Joyaux</b>. Bonne aventure !"]];
let TUT=null;
function tutoOpen(fromTitle){if(TUT)return;TUT={i:0,title:!!fromTitle};if(!fromTitle){panel=true;try{document.exitPointerLock()}catch(e){}}const ov=document.createElement("div");ov.id="tuto";ov.className="tuto";document.body.appendChild(ov);tutoR()}
function tutoR(){const ov=$("tuto");if(!ov||!TUT)return;const S=TUTO(),s=S[TUT.i],last=TUT.i===S.length-1,n=S.length;
  ov.innerHTML='<div class="tcard"><div class="tico">'+s[0]+'</div><small>Tutoriel · '+(TUT.i+1)+" / "+n+"</small><h3>"+s[1]+'</h3><div class="ttxt">'+s[2]+'</div><div class="tdots">'+S.map((_,i)=>'<i class="'+(i===TUT.i?"on":i<TUT.i?"done":"")+'"></i>').join("")+
    '</div><div class="tbtn"><button class="ghost" id="tSkip">'+(last?"":"Passer")+'</button><span></span>'+(TUT.i?'<button class="ghost" id="tPrev">◂ Retour</button>':"")+'<button class="cta" id="tNext">'+(last?(TUT.title?"Fermer":"C'est parti !"):"Suivant ▸")+"</button></div></div>";
  const sk=$("tSkip");if(last)sk.style.visibility="hidden";sk.onclick=()=>tutoClose(true);$("tNext").onclick=()=>{click();if(last)tutoClose(false);else{TUT.i++;tutoR()}};const pv=$("tPrev");if(pv)pv.onclick=()=>{click();TUT.i--;tutoR()}}
function tutoClose(skipped){const t=TUT;TUT=null;const ov=$("tuto");if(ov)ov.remove();if(t&&!t.title&&P){panel=false;P.tuto=1;if(!skipped)chalStart();else toast("Tu peux revoir le tutoriel depuis le menu de démarrage.")}}
document.addEventListener("keydown",e=>{if(!TUT)return;if(e.key==="Escape"){e.preventDefault();e.stopImmediatePropagation();tutoClose(true)}else if(e.key==="Enter"||e.key==="ArrowRight"){e.preventDefault();e.stopImmediatePropagation();$("tNext").click()}else if(e.key==="ArrowLeft"&&TUT.i){e.preventDefault();e.stopImmediatePropagation();TUT.i--;tutoR()}else e.stopImmediatePropagation()},true);
/* défis d'entraînement */
const CHAL=[["move","Marcher ("+"ZQSD)"],["run","Courir (Maj)"],["jump","Sauter (Espace)"],["cam","Tourner la caméra (souris)"],["inv","Ouvrir l'inventaire"],["map","Ouvrir la carte"]];
let CH=null;function chalStart(){P.chal=P.chal||{};CH=document.createElement("div");CH.className="chal";$("vPlay").appendChild(CH);chalR()}
function chalR(){if(!CH||!P||!P.chal)return;const names={move:"Marcher ("+keyName(BIND.avancer)+keyName(BIND.gauche)+keyName(BIND.reculer)+keyName(BIND.droite)+")",run:"Courir ("+keyName(BIND.courir)+")",jump:"Sauter ("+keyName(BIND.sauter)+")",cam:"Tourner la caméra (souris)",inv:"Ouvrir l'inventaire ("+keyName(BIND.inventaire)+")",map:"Ouvrir la carte ("+keyName(BIND.carte)+")"};
  CH.innerHTML="<b>🎯 Premiers pas</b>"+CHAL.map(c=>'<div class="'+(P.chal[c[0]]?"ok":"")+'"><i>'+(P.chal[c[0]]?"✓":"○")+"</i>"+names[c[0]]+"</div>").join("")}
function chalDone(k){if(!CH||!P||!P.chal||P.chal[k])return;P.chal[k]=1;sfx.gem&&sfx.gem();chalR();if(CHAL.every(c=>P.chal[c[0]])){P.jw+=100;P.chal.fin=1;setTimeout(()=>{toast("Tutoriel terminé ! +100 Joyaux","gold");hud();if(CH){CH.classList.add("bye");setTimeout(()=>{if(CH)CH.remove();CH=null},600)}},700)}}
{let y0=null;setInterval(()=>{if(!CH||!P||!P.chal||busy())return;if(pl.mv)chalDone("move");if(pl.mv&&(kd("courir")||keys.shift))chalDone("run");if(pl.air)chalDone("jump");if(y0==null)y0=cam.yaw;else if(Math.abs(cam.yaw-y0)>.8)chalDone("cam")},150)}
{const _ip=invPanel;invPanel=function(){const r=_ip.apply(this,arguments);chalDone("inv");return r};const _mp=mapPanel;mapPanel=function(){const r=_mp.apply(this,arguments);chalDone("map");return r}}
/* déclenchement : après la création du personnage (et une fois pour les parties existantes) */
setInterval(()=>{if(!P||P.tuto||TUT||!built||!$("vPlay").classList.contains("on")||P.needCreate2||STY||D||BT||panel)return;tutoOpen(false)},700);
/* reprise d'une partie où les défis n'étaient pas finis */
setInterval(()=>{if(P&&P.tuto&&P.chal&&!P.chal.fin&&!CH&&built&&$("vPlay").classList.contains("on"))chalStart();if(CH&&(!P||!$("vPlay").classList.contains("on"))){CH.remove();CH=null}},1000);
/* bouton du menu de démarrage */
{const b=document.createElement("button");b.className="ghost";b.id="bTuto";b.textContent="Tutoriel";const h=$("bHow");h.parentNode.insertBefore(b,h);b.onclick=()=>{click();tutoOpen(true)}}
