/* ===== Mode Quiz ===== */
const QM={easy:{rk:"D",name:"Facile",title:"Le golem de la forêt",desc:"Un golem de mousse terrorise les bûcherons.",c:"#4ee0a8",boss:6,hp:5,jok:2,pay:1000,mon:"golem"},
normal:{rk:"B",name:"Normal",title:"La wyverne du mont Hakobe",desc:"Une wyverne d'ombre bloque le col enneigé.",c:"#ffc94a",boss:7,hp:3,jok:1,pay:3000,mon:"wyverne"},
hard:{rk:"S",name:"Difficile",title:"Le démon des abysses",desc:"Mission de rang S : réservée aux plus grands.",c:"#ff3b5c",boss:8,hp:2,jok:0,pay:8000,mon:"demon"}};
let QZ=null;
function qBoard(){$("posts").innerHTML=Object.entries(QM).map(([k,m])=>{const r=store.get("ft4-qbest-"+k);return'<button class="post" style="--c:'+m.c+'" data-k="'+k+'"><span class="rk">Rang '+m.rk+"</span><h4>"+m.title+"</h4><p>"+m.desc+"</p><ul><li>Difficulté : "+m.name+"</li><li>"+m.hp+" PV · "+(m.jok?m.jok+" joker"+(m.jok>1?"s":""):"aucun joker")+"</li><li>"+(r?"Record : "+fmt(r)+" J":"Jamais tentée")+"</li></ul></button>"}).join("");
  $("posts").querySelectorAll(".post").forEach(b=>b.onclick=()=>qStart(b.dataset.k))}
const heartS='<svg viewBox="0 0 24 22"><path d="M12 21C5 15 1 11 1 6.5A5.5 5.5 0 0 1 12 4a5.5 5.5 0 0 1 11 2.5C23 11 19 15 12 21Z" fill="#ff3b5c"/></svg>';
function qStart(k){click();const m=QM[k];QZ={k,m,qs:shuffle(QX[k]).slice(0,10),i:0,hp:m.hp,boss:m.boss,jw:0,streak:0,best:0,good:0,jok:m.jok,lock:false,res:[],miss:[]};
  $("qBoss").textContent=K[m.mon].n;$("qMon").innerHTML=foeSVG(m.mon);$("qMon").classList.remove("dead");show("vQGame");qAsk()}
function qHud(){$("qHp").innerHTML=Array.from({length:QZ.m.hp},(_,i)=>heartS.replace("<svg",'<svg class="'+(i<QZ.hp?"":"off")+'"')).join("");$("qJw").textContent=fmt(QZ.jw)+" J";$("qBar").style.width=QZ.boss/QZ.m.boss*100+"%";
  $("qDots").innerHTML=QZ.qs.map((_,i)=>'<i class="'+(QZ.res[i]||(i===QZ.i?"now":""))+'"></i>').join("");$("qJok").textContent="Joker 50/50 ("+QZ.jok+")";$("qJok").disabled=!QZ.jok||QZ.lock;$("qJok").hidden=!QZ.m.jok}
function qAsk(){const[q,o,x]=QZ.qs[QZ.i];QZ.cur={q,good:o[0],x,opts:shuffle(o)};QZ.lock=false;$("qQ").textContent=q;$("qFb").classList.remove("on");
  $("qAns").innerHTML=QZ.cur.opts.map((a,i)=>'<button data-o="'+i+'"><span>'+(i+1)+"</span>"+esc(a)+"</button>").join("");$("qAns").querySelectorAll("button").forEach(b=>b.onclick=()=>qAnswer(+b.dataset.o));qHud()}
function qAnswer(i){if(QZ.lock)return;QZ.lock=true;const bs=[...$("qAns").querySelectorAll("button")],gi=QZ.cur.opts.indexOf(QZ.cur.good),ok=i===gi;bs.forEach(b=>b.disabled=true);bs[gi].classList.add("ok");if(!ok)bs[i].classList.add("ko");
  let t,c,ex="";if(ok){QZ.streak++;QZ.best=Math.max(QZ.best,QZ.streak);QZ.good++;QZ.boss--;QZ.res[QZ.i]="ok";const pts=Math.round(QZ.m.pay*Math.min(1+(QZ.streak-1)*.5,3));QZ.jw+=pts;fx($("qMon"),"shake");sfx.ok();t=["Sort lancé !","En plein dans le mille !","Coup critique !","Magnifique !"][Math.random()*4|0];c="#4ee0a8";ex="+"+fmt(pts)+" J"+(QZ.streak>1?" · combo ×"+QZ.streak:"")+" — "}
  else{QZ.streak=0;QZ.hp--;QZ.res[QZ.i]="ko";QZ.miss.push({q:QZ.cur.q,a:QZ.cur.opts[i],g:QZ.cur.good});sfx.ko();t="Aïe ! −1 PV";c="#ff3b5c"}
  $("qFbT").textContent=t;$("qFb").style.setProperty("--c",c);$("qFbE").textContent=ex+"Réponse : "+QZ.cur.good+". "+QZ.cur.x;$("qFb").classList.add("on");if(QZ.boss<=0)$("qMon").classList.add("dead");
  $("qNext").textContent=qOver()?"Voir le résultat":"Question suivante";setTimeout(()=>$("qNext").focus({preventScroll:true}),50);qHud()}
const qOver=()=>QZ.boss<=0||QZ.hp<=0||QZ.i+1>=QZ.qs.length;
$("qNext").onclick=()=>{click();if(qOver())return qEnd();QZ.i++;qAsk()};
$("qJok").onclick=()=>{if(!QZ.jok||QZ.lock)return;QZ.jok--;const gi=QZ.cur.opts.indexOf(QZ.cur.good);let n=0;shuffle([...$("qAns").querySelectorAll("button")]).forEach(b=>{if(+b.dataset.o!==gi&&n<2&&!b.disabled){b.disabled=true;b.classList.add("gone");n++}});beep(740,.15,"triangle");qHud()};
$("qQuit").onclick=()=>{click();show("vQuiz")};
function qKey(e,k){if(/^[1-4]$/.test(k)&&!QZ.lock){const b=$("qAns").querySelectorAll("button")[+k-1];if(b&&!b.disabled)qAnswer(+k-1)}else if(k==="Enter"&&QZ.lock&&document.activeElement!==$("qNext")){e.preventDefault();$("qNext").click()}}
function qEnd(){const win=QZ.boss<=0,n=QZ.res.filter(Boolean).length,acc=Math.round(QZ.good/n*100),m=QZ.m,mon=K[m.mon].n.toLowerCase();let rank,ver="";
  if(win){const b=Math.round(m.pay*2*(QZ.hp/m.hp));QZ.jw+=b;ver="Bonus de mission : +"+fmt(b)+" J. "}
  if(win&&QZ.hp===m.hp){rank="Mage de rang S !";ver+="Sans une égratignure, tu as vaincu le "+mon+". Toute la guilde fait la fête !"}else if(win){rank="Mission réussie !";ver+="Le "+mon+" est vaincu, avec "+QZ.hp+" PV restant"+(QZ.hp>1?"s":"")+"."}
  else if(QZ.hp<=0){rank="K.O.";ver="Le "+mon+" t'a mis au tapis. Repose-toi au bar de la guilde et retente ta chance !"}else{rank="Il s'est enfui…";ver="Le "+mon+" a survécu avec "+QZ.boss+" PV. Encore un petit effort !"}
  win?sfx.win():sfx.lose();$("qRank").textContent=rank;$("qVer").textContent=ver;
  $("qStats").innerHTML=[[fmt(QZ.jw)+" J","Jewels"],[QZ.good+" / "+n,"bonnes réponses"],[acc+" %","précision"],["×"+QZ.best,"meilleur combo"]].map(([v,l])=>'<div class="qstat"><div class="bang">'+v+"</div><small>"+l+"</small></div>").join("");
  const key="ft4-qbest-"+QZ.k,prev=store.get(key)||0;if(QZ.jw>prev){store.set(key,QZ.jw);$("qRec").textContent="Nouveau record en rang "+m.rk+" !"}else $("qRec").textContent="Record en rang "+m.rk+" : "+fmt(prev)+" J";
  $("qRev").innerHTML=QZ.miss.length?"<h3>Tes erreurs à revoir</h3><ul>"+QZ.miss.map(x=>"<li><b>"+esc(x.q)+"</b>Tu as répondu « "+esc(x.a)+" ». Bonne réponse : <span>"+esc(x.g)+"</span></li>").join("")+"</ul>":"";show("vQEnd")}
$("qAgain").onclick=()=>qStart(QZ.k);

/* ===== Démarrage ===== */
function appIcon(){const c=document.createElement("canvas");c.width=c.height=256;const x=c.getContext("2d");const g=x.createRadialGradient(128,110,10,128,128,180);g.addColorStop(0,"#5a1424");g.addColorStop(1,"#1a0610");x.fillStyle=g;x.fillRect(0,0,256,256);
  x.strokeStyle="#ffc94a";x.lineWidth=6;x.beginPath();x.arc(128,128,96,0,7);x.stroke();x.lineWidth=3;x.strokeStyle="#3fd0c9";x.beginPath();x.arc(128,128,72,0,7);x.stroke();
  x.fillStyle="#ff5a2c";x.beginPath();x.moveTo(128,64);x.bezierCurveTo(150,100,178,112,178,148);x.bezierCurveTo(178,178,156,198,128,198);x.bezierCurveTo(100,198,78,178,78,148);x.bezierCurveTo(78,124,94,112,102,92);x.bezierCurveTo(108,112,118,114,122,104);x.bezierCurveTo(126,90,122,78,128,64);x.fill();
  x.fillStyle="#ffc94a";x.beginPath();x.moveTo(128,118);x.bezierCurveTo(140,140,152,146,152,162);x.bezierCurveTo(152,176,140,186,128,186);x.bezierCurveTo(116,186,104,176,104,162);x.bezierCurveTo(104,150,116,140,128,118);x.fill();return c.toDataURL("image/png")}
(async()=>{try{if(!window.claude||!window.claude.use)return;const dk=await window.claude.use("desktop");if(!dk)return;
  if(dk.window){isApp=true;document.body.classList.add("app");dk.app.dock.setIcon(appIcon()).catch(()=>{});dk.window.setOptions({width:1280,height:820,minWidth:900,minHeight:600,backgroundColor:"#12040a"}).catch(()=>{});return}
  const b=$("bInst");const offer=s=>{if(s==="opened"||s==="cancelled")return;const open=s==="installed"&&dk.install.open;if(open||s==="available"){b.hidden=false;b.textContent=open?"Ouvrir le jeu sur ce PC":"Installer le jeu sur ce PC";b.onclick=()=>dk.install[open?"open":"request"]().then(offer,()=>{})}else b.hidden=true};
  offer(await dk.install.state())}catch(e){}})();
show("vTitle");requestAnimationFrame(loop);
