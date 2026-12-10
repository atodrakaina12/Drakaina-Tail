/* =====================================================================
   compte.js : comptes en ligne (Supabase)
   connexion obligatoire, sauvegarde cloud, profil, classement, amis
   ===================================================================== */
if(document.readyState==="loading")document.addEventListener("DOMContentLoaded",()=>accBoot());else setTimeout(()=>accBoot(),0);
var ACC={cfg:window.DRK_SUPA||{},s:null,prof:null,st:"",lastUp:0,upT:null,busy:false,offline:false,cloudT:0,err:""};
function accOn(){return !!(ACC.cfg.url&&ACC.cfg.key)&&!/claude\.ai|claudeusercontent|anthropic/.test(location.hostname)}
const accE=s=>String(s==null?"":s).replace(/[&<>"']/g,c=>({"&":"&amp;","<":"&lt;",">":"&gt;",'"':"&quot;","'":"&#39;"}[c]));
const accLS={get(k){try{return JSON.parse(localStorage.getItem(k))}catch(e){return null}},set(k,v){try{v==null?localStorage.removeItem(k):localStorage.setItem(k,JSON.stringify(v))}catch(e){}}};

/* ---------- traduction des erreurs du serveur ---------- */
function accErr(j,st){const m=String((j&&(j.msg||j.message||j.error_description||j.error||j.hint))||"");const c=(j&&(j.error_code||j.code))||"";
  if(/invalid login|invalid_credentials/i.test(m+c))return"E-mail ou mot de passe incorrect.";
  if(/already registered|user_already_exists|email_exists/i.test(m+c))return"Un compte existe déjà avec cet e-mail.";
  if(/not confirmed|email_not_confirmed/i.test(m+c))return"Confirme d'abord ton e-mail (regarde ta boîte mail, et les spams).";
  if(/password.*(at least|short)|weak_password/i.test(m+c))return"Mot de passe trop faible : 8 caractères minimum, avec des lettres et des chiffres.";
  if(/database error saving new user|profiles_pseudo_unique|duplicate key/i.test(m))return"Ce pseudo est déjà pris.";
  if(/pseudo_format/i.test(m))return"Pseudo invalide : 3 à 16 lettres, chiffres, - ou _.";
  if(st===429||/rate limit|over_.*limit/i.test(m+c))return"Trop d'essais d'un coup : attends quelques minutes puis réessaie.";
  if(/invalid.*email|email_address_invalid/i.test(m+c))return"Cette adresse e-mail n'est pas valide.";
  if(/email_provider_disabled|email signups are disabled/i.test(m+c))return"Inscription impossible : la connexion par e-mail est désactivée sur le serveur du jeu (réglage Supabase « Email »).";if(/signup.*(disabled|not allowed)/i.test(m+c))return"Inscription impossible : les nouveaux comptes sont bloqués sur le serveur du jeu (réglage Supabase « Allow new users to sign up »).";
  if(st===401||/jwt|token/i.test(m))return"Ta session a expiré : reconnecte-toi.";
  return"Erreur du serveur"+(st?" ("+st+")":"")+(m?" : "+m:"");}

/* ---------- appels au serveur ---------- */
async function accReq(path,o){o=o||{};const h={apikey:ACC.cfg.key,"Content-Type":"application/json"};Object.assign(h,o.headers||{});
  if(o.auth!==false&&ACC.s){await accFresh();h.Authorization="Bearer "+ACC.s.access_token}else if(/^eyJ/.test(ACC.cfg.key))h.Authorization="Bearer "+ACC.cfg.key;
  const ctl=new AbortController(),to=setTimeout(()=>ctl.abort(),o.timeout||15000);let r;
  try{r=await fetch(ACC.cfg.url.replace(/\/+$/,"")+path,{method:o.method||"GET",headers:h,body:o.body!==undefined?JSON.stringify(o.body):undefined,signal:ctl.signal,keepalive:!!o.keep})}
  catch(e){throw{net:true,msg:"Le serveur du jeu est injoignable. Vérifie ta connexion internet."}}finally{clearTimeout(to)}
  const t=await r.text();let j=null;try{j=t?JSON.parse(t):null}catch(e){}
  if(!r.ok)throw{status:r.status,msg:accErr(j,r.status),raw:j};return j}
let accRefP=null;
async function accFresh(force){if(!ACC.s)return;if(!force&&ACC.s.expires_at*1000-Date.now()>90000)return;
  if(!accRefP)accRefP=(async()=>{const s=ACC.s;let j;try{j=await accReq("/auth/v1/token?grant_type=refresh_token",{method:"POST",auth:false,body:{refresh_token:s.refresh_token}})}
    catch(e){if(!e.net){ACC.s=null;accSaveSess()}throw e}accSetSess(j)})().finally(()=>{accRefP=null});
  return accRefP}
function accSetSess(j){ACC.s={access_token:j.access_token,refresh_token:j.refresh_token,expires_at:j.expires_at||Math.floor(Date.now()/1000)+(j.expires_in||3600),user:{id:j.user.id,email:j.user.email}};accSaveSess()}
function accSaveSess(){if(ACC.s&&accLS.get("drk-keep")!==false)accLS.set("drk-sess",ACC.s);else accLS.set("drk-sess",null)}
const accUid=()=>ACC.s&&ACC.s.user.id;

/* ---------- écran de connexion ---------- */
function accCss(){if($("accCss"))return;const st=document.createElement("style");st.id="accCss";st.textContent=`
#accOv{position:fixed;inset:0;z-index:300;display:flex;align-items:center;justify-content:center;background:radial-gradient(90% 70% at 50% 20%,#4a1020ee,#12040af5 75%);backdrop-filter:blur(4px);padding:16px}
#accOv .abox{width:min(440px,96vw);background:linear-gradient(#2a0a14,#1a0610);border:2px solid var(--gold);border-radius:20px;padding:22px 26px 20px;box-shadow:0 24px 70px #000c;max-height:94vh;overflow:auto}
#accOv h2{margin:0;text-align:center;font:900 30px Georgia,serif;color:var(--ink)}#accOv h2 span{color:var(--gold)}#accOv .sub{text-align:center;color:var(--muted);margin:2px 0 16px;font-size:14px}
#accOv .atabs{display:flex;background:#ffffff0d;border-radius:12px;padding:4px;margin-bottom:14px}#accOv .atabs button{flex:1;border:0;background:none;color:var(--muted);font-weight:800;font-size:15px;font-family:inherit;padding:9px;border-radius:9px;cursor:pointer}
#accOv .atabs button.on{background:var(--gold);color:#2a0508}
#accOv label{display:block;font-weight:800;font-size:14px;margin:10px 0 4px}#accOv input[type=text],#accOv input[type=email],#accOv input[type=password]{width:100%;box-sizing:border-box;padding:11px 13px;border-radius:10px;border:1px solid #ffffff30;background:#12040a;color:var(--ink);font-size:16px;font-family:inherit}
#accOv input:focus{border-color:var(--gold);outline:none}#accOv .hint{font-size:12.5px;color:var(--muted);margin-top:4px}
#accOv .chk{display:flex;align-items:center;gap:8px;margin:12px 0 4px;font-size:14px;cursor:pointer}#accOv .chk input{width:18px;height:18px;accent-color:var(--gold)}
#accOv .go{width:100%;margin-top:14px;padding:13px;border:0;border-radius:12px;background:linear-gradient(#ffd97a,#e8a630);color:#2a0508;font-weight:900;font-size:17px;font-family:inherit;letter-spacing:.5px;cursor:pointer}#accOv .go:disabled{opacity:.6;cursor:wait}
#accOv .lnk{background:none;border:0;color:var(--gold);cursor:pointer;font-weight:700;font-size:14px;font-family:inherit;padding:6px 0;text-decoration:underline}
#accOv .msg{margin-top:12px;padding:10px 12px;border-radius:10px;font-size:14px;display:none}#accOv .msg.bad{display:block;background:#ff3b5c22;border:1px solid #ff3b5c66;color:#ffc3cc}#accOv .msg.ok{display:block;background:#4ee0a822;border:1px solid #4ee0a866;color:#c4ffe8}
#accOv .alt{display:flex;justify-content:space-between;flex-wrap:wrap;gap:6px;margin-top:8px}
.accline{margin:10px 0 0;font-size:14px;color:var(--muted);text-align:center}.accline b{color:var(--gold)}.accline button{background:none;border:0;color:var(--muted);text-decoration:underline;cursor:pointer;font:inherit}
.accst{display:inline-block;width:9px;height:9px;border-radius:50%;margin-right:6px;background:#888;vertical-align:1px}.accst.on{background:#4ee0a8;box-shadow:0 0 6px #4ee0a8}.accst.wait{background:#ffc94a}.accst.off{background:#ff3b5c}
.acctab{display:flex;gap:6px;margin:0 0 12px;flex-wrap:wrap}.acctab button{background:#ffffff10;border:1px solid #ffffff22;color:var(--ink);padding:7px 14px;border-radius:999px;font-weight:800;cursor:pointer}.acctab button.on{background:var(--gold);color:#2a0508;border-color:var(--gold)}
.acctbl{width:100%;border-collapse:collapse}.acctbl td,.acctbl th{padding:8px 6px;border-bottom:1px solid #ffffff14;text-align:left}.acctbl th{color:var(--gold);font-size:13px}.acctbl tr.me td{background:#ffc94a1c;font-weight:800}
.acctbl td.r{font-weight:900;color:var(--gold);width:42px}.accadd{display:flex;gap:8px;margin-bottom:6px}.accadd input{flex:1;padding:9px 12px;border-radius:10px;border:1px solid #ffffff30;background:#12040a;color:var(--ink);font-size:15px;font-family:inherit}
.accsec{margin:16px 0 6px;color:var(--gold);font-size:15px}`;document.head.appendChild(st)}

function accShow(mode,msg,cls){accCss();let o=$("accOv");if(!o){o=document.createElement("div");o.id="accOv";o.addEventListener("keydown",e=>e.stopPropagation());document.body.appendChild(o)}
  mode=mode||"login";const keep=accLS.get("drk-keep")!==false,canOff=!!accLS.get("drk-last");
  const tabs='<div class="atabs"><button data-am="login" class="'+(mode==="login"?"on":"")+'">Connexion</button><button data-am="signup" class="'+(mode==="signup"?"on":"")+'">Créer un compte</button></div>';
  let f="";
  if(mode==="login")f='<form id="accF"><label for="aMail">E-mail</label><input id="aMail" type="email" autocomplete="email" required value="'+accE(accLS.get("drk-mail")||"")+'"><label for="aPw">Mot de passe</label><input id="aPw" type="password" autocomplete="current-password" required>'+
    '<label class="chk"><input type="checkbox" id="aKeep"'+(keep?" checked":"")+'> Rester connecté sur ce PC</label><button class="go" type="submit">SE CONNECTER</button></form><div class="alt"><button class="lnk" data-am="forgot">Mot de passe oublié ?</button>'+(canOff?'<button class="lnk" data-am="offline">Jouer hors ligne</button>':"")+"</div>";
  else if(mode==="signup")f='<form id="accF"><label for="aPs">Pseudo</label><input id="aPs" type="text" maxlength="16" autocomplete="username" required><div class="hint">3 à 16 caractères : lettres, chiffres, - ou _. Un numéro sera ajouté automatiquement (ex. Lyra#4821) : tes amis t\'ajouteront avec.</div>'+
    '<label for="aMail">E-mail</label><input id="aMail" type="email" autocomplete="email" required><div class="hint">Sert seulement à te connecter et à retrouver ton mot de passe. Il n\'est jamais montré aux autres.</div>'+
    '<label for="aPw">Mot de passe</label><input id="aPw" type="password" autocomplete="new-password" required><label for="aPw2">Confirme le mot de passe</label><input id="aPw2" type="password" autocomplete="new-password" required>'+
    '<label class="chk"><input type="checkbox" id="aKeep"'+(keep?" checked":"")+'> Rester connecté sur ce PC</label><button class="go" type="submit">CRÉER MON COMPTE</button></form>';
  else if(mode==="forgot")f='<form id="accF"><p style="margin:0 0 6px;color:var(--muted);font-size:14px">Indique l\'e-mail de ton compte : tu vas recevoir un lien pour choisir un nouveau mot de passe.</p><label for="aMail">E-mail</label><input id="aMail" type="email" required value="'+accE(accLS.get("drk-mail")||"")+'"><button class="go" type="submit">ENVOYER LE LIEN</button></form><div class="alt"><button class="lnk" data-am="login">← Retour à la connexion</button></div>';
  else if(mode==="wait")f='<div style="text-align:center;padding:26px 0;color:var(--gold);font-weight:800">Connexion au serveur…</div>';
  else if(mode==="net")f='<p style="color:var(--muted)">'+accE(msg||"Le serveur du jeu est injoignable.")+'</p><button class="go" data-am="retry">RÉESSAYER</button><div class="alt">'+(canOff?'<button class="lnk" data-am="offline">Jouer hors ligne</button>':"")+'<button class="lnk" data-am="login">Autre compte</button></div>';
  o.innerHTML='<div class="abox" role="dialog" aria-label="Compte joueur"><h2>Drakaina <span>Tail</span></h2><p class="sub">'+(mode==="signup"?"Crée ton compte de mage, c'est gratuit":"Connecte-toi pour rejoindre le royaume de Fiora")+"</p>"+(mode==="wait"||mode==="net"?"":tabs)+f+'<div class="msg'+(msg&&mode!=="net"?" "+(cls||"bad"):"")+'" id="accMsg">'+(mode!=="net"&&msg?accE(msg):"")+"</div></div>";
  o.style.display="flex";
  o.querySelectorAll("[data-am]").forEach(b=>b.onclick=e=>{e.preventDefault();const m=b.dataset.am;if(m==="retry")return accBoot();if(m==="offline")return accOffline();accShow(m)});
  const F=$("accF");if(F){F.onsubmit=e=>{e.preventDefault();accSubmit(mode)};const fi=F.querySelector("input:not([value]),input[value='']")||F.querySelector("input");setTimeout(()=>{try{(mode==="login"&&$("aMail").value?$("aPw"):fi).focus()}catch(e){}},50)}}
function accMsg(t,cls){const m=$("accMsg");if(m){m.className="msg "+(cls||"bad");m.textContent=t}}
function accHide(){const o=$("accOv");if(o)o.style.display="none"}

async function accSubmit(mode){const g=k=>($(k)||{}).value||"",btn=document.querySelector("#accF .go");const kp=$("aKeep");if(kp)accLS.set("drk-keep",kp.checked);
  const mail=g("aMail").trim().toLowerCase(),pw=g("aPw");if(mail)accLS.set("drk-mail",mail);
  const lock=v=>{if(btn){btn.disabled=v;btn.dataset.t=btn.dataset.t||btn.textContent;btn.textContent=v?"Patiente…":btn.dataset.t}};
  try{lock(true);
    if(mode==="login"){const j=await accReq("/auth/v1/token?grant_type=password",{method:"POST",auth:false,body:{email:mail,password:pw}});accSetSess(j);await accAfterLogin()}
    else if(mode==="signup"){const ps=g("aPs").trim();
      if(!/^[A-Za-z0-9_À-ÖØ-öø-ÿ-]{3,16}$/.test(ps))return accMsg("Pseudo invalide : 3 à 16 caractères, lettres, chiffres, - ou _.");
      if(pw.length<8||!/[0-9]/.test(pw)||!/[A-Za-zÀ-ÿ]/.test(pw))return accMsg("Mot de passe trop faible : 8 caractères minimum, avec des lettres et des chiffres.");
      if(pw!==g("aPw2"))return accMsg("Les deux mots de passe ne sont pas identiques.");
      const libre=await accReq("/rest/v1/rpc/pseudo_libre",{method:"POST",auth:false,body:{p:ps}});if(libre===false)return accMsg("Ce pseudo est déjà pris, choisis-en un autre.");
      const j=await accReq("/auth/v1/signup",{method:"POST",auth:false,body:{email:mail,password:pw,data:{pseudo:ps}}});
      if(j&&j.access_token){accSetSess(j);toast("Bienvenue "+ps+" ! Ton compte est créé.","gold");await accAfterLogin()}
      else accShow("login","Compte créé ! Ouvre l'e-mail de confirmation que tu viens de recevoir (regarde aussi les spams), clique sur le lien, puis connecte-toi ici.","ok")}
    else if(mode==="forgot"){const red=ACC.cfg.site?"?redirect_to="+encodeURIComponent(ACC.cfg.site):"";await accReq("/auth/v1/recover"+red,{method:"POST",auth:false,body:{email:mail}});accShow("login","Si un compte existe avec cet e-mail, tu vas recevoir un lien pour changer ton mot de passe.","ok")}
  }catch(e){accMsg(e.msg||"Erreur inconnue")}finally{lock(false)}}

/* ---------- démarrage ---------- */
async function accBoot(){if(!accOn())return;accCss();
  ACC.s=accLS.get("drk-sess");if(!ACC.s)return accShow("login");
  accShow("wait");
  try{await accFresh(true);await accAfterLogin()}
  catch(e){if(e.net)accShow("net",e.msg);else accShow("login",e.msg||"Reconnecte-toi.")}}
function accOffline(){const last=accLS.get("drk-last");if(!last)return accShow("login");ACC.offline=true;ACC.prof=last.prof;ACC.s=ACC.s||accLS.get("drk-sess");accSwitchLocal(last.uid);accHide();accTitle();toast("Mode hors ligne : ta progression sera envoyée en ligne à la prochaine connexion.")}

/* chaque compte a sa propre sauvegarde sur le PC */
function accSwitchLocal(uid){const owner=accLS.get("ft4-owner");
  if(owner&&owner!==uid){accLS.set("ft4-save@"+owner,store.get("ft4-save"));store.set("ft4-save",accLS.get("ft4-save@"+uid));accLS.set("ft4-save@"+uid,null)}
  accLS.set("ft4-owner",uid)}

async function accAfterLogin(){const uid=accUid();ACC.offline=false;
  const owner=accLS.get("ft4-owner"),hadAnon=!owner&&!!store.get("ft4-save");accSwitchLocal(uid);
  const pr=await accReq("/rest/v1/profiles?select=*&id=eq."+uid);ACC.prof=pr&&pr[0]||{pseudo:"Mage",lvl:1};
  accLS.set("drk-last",{uid,prof:ACC.prof,mail:ACC.s.user.email});
  let cloud=null;try{const c=await accReq("/rest/v1/saves?select=data,updated_at&user_id=eq."+uid);cloud=c&&c[0]||null}catch(e){if(e.net)throw e}
  const loc=store.get("ft4-save"),lt=loc&&loc._t||0,ct=cloud?Date.parse(cloud.updated_at)||0:0;ACC.cloudT=ct;
  if(cloud&&cloud.data&&(!loc||ct>=lt-1500)){store.set("ft4-save",cloud.data);ACC.st="ok";ACC.lastUp=Date.now()}
  else if(loc){ACC.st="wait";setTimeout(()=>accUpload(true),400);if(hadAnon)setTimeout(()=>toast("Ta partie déjà commencée sur ce PC est maintenant liée à ton compte.","gold"),600)}
  else ACC.st="ok";
  accHide();accTitle();accHeart();
  accReq("/rest/v1/friendships?select=id&status=eq.attente&addressee=eq."+uid).then(r=>{if(r&&r.length)setTimeout(()=>toast(r.length+" demande"+(r.length>1?"s":"")+" d'ami en attente (menu → Amis)","gold"),1200)}).catch(()=>{})}

function accTitle(){const t=$("vTitle");if(!t)return;let l=$("accLine");if(!l){l=document.createElement("p");l.id="accLine";l.className="accline";const m=t.querySelector(".menu");if(m)m.after(l);else t.appendChild(l)}
  if(!accOn()||!ACC.prof){l.style.display="none";return}l.style.display="";
  l.innerHTML='<span class="accst '+(ACC.offline?"off":"on")+'"></span>'+(ACC.offline?"Hors ligne · ":"Connecté : ")+"<b>"+accE(ACC.prof.pseudo)+(ACC.prof.tag?'<span style="opacity:.6">#'+ACC.prof.tag+"</span>":"")+'</b> · <button id="accSw">changer de compte</button>';
  $("accSw").onclick=()=>{click();accLogout()};
  if($("bCont"))$("bCont").disabled=!store.get("ft4-save");
  const nm=$("nm");if(nm&&!nm.value)nm.value=ACC.prof.pseudo}

async function accLogout(){if(P&&ACC.s&&!ACC.offline){try{save();await accUpload(true)}catch(e){}}
  const s=ACC.s;if(s&&!ACC.offline)accReq("/auth/v1/logout",{method:"POST"}).catch(()=>{});
  ACC.s=null;ACC.prof=null;accLS.set("drk-sess",null);accLS.set("drk-last",null);
  if(P){location.reload();return}accTitle();accShow("login")}

/* ---------- sauvegarde en ligne ---------- */
function accQueue(){if(!accOn()||!ACC.s||!P)return;ACC.st="wait";clearTimeout(ACC.upT);const wait=Math.max(4000,20000-(Date.now()-ACC.lastUp));ACC.upT=setTimeout(()=>accUpload(),wait)}
async function accUpload(now){if(!accOn()||!ACC.s)return;if(ACC.busy){clearTimeout(ACC.upT);ACC.upT=setTimeout(()=>accUpload(),3000);return}
  const d=store.get("ft4-save");if(!d)return;ACC.busy=true;const uid=accUid();
  try{const t=d._t?new Date(d._t).toISOString():new Date().toISOString();
    await accReq("/rest/v1/saves",{method:"POST",headers:{Prefer:"resolution=merge-duplicates,return=minimal"},body:{user_id:uid,data:d,updated_at:t}});
    const cl=(v,a,b)=>Math.max(a,Math.min(b,Math.floor(+v||0)));
    const pf={elem:String(d.elem||"").slice(0,20),lvl:cl(d.lvl,1,999),tower:cl(d.tw&&d.tw.best,0,100000),ach:cl((d.ach||[]).length,0,10000),days:cl(d.days,0,1000000),last_seen:new Date().toISOString(),hero:String(d.name||"").slice(0,40)};if(ACC.prof&&ACC.prof.tag){try{pf.look=curLook()}catch(e){}}
    await accReq("/rest/v1/profiles?id=eq."+uid,{method:"PATCH",headers:{Prefer:"return=minimal"},body:pf});
    Object.assign(ACC.prof||{},pf);accLS.set("drk-last",{uid,prof:ACC.prof,mail:ACC.s.user.email});
    ACC.lastUp=Date.now();ACC.st="ok";ACC.err="";if(ACC.offline){ACC.offline=false;accTitle()}}
  catch(e){ACC.st=e.net?"off":"err";ACC.err=e.msg||"";if(e.net){ACC.offline=true;clearTimeout(ACC.upT);ACC.upT=setTimeout(()=>accUpload(),60000)}
    else if(e.status===401){toast("Ta session a expiré : reconnecte-toi pour sauvegarder en ligne.")}}
  finally{ACC.busy=false;if(gmCat==="compte"&&$("accP"))accPanel()}}
let accHB=null;function accHeart(){clearInterval(accHB);accHB=setInterval(()=>{if(!ACC.s||ACC.busy)return;
  if(ACC.st==="wait"||ACC.st==="off")return accUpload();
  if(P&&!document.hidden)accReq("/rest/v1/profiles?id=eq."+accUid(),{method:"PATCH",headers:{Prefer:"return=minimal"},body:{last_seen:new Date().toISOString()}}).then(()=>{if(ACC.offline){ACC.offline=false;accTitle()}}).catch(e=>{if(e.net)ACC.offline=true})},150000)}
document.addEventListener("visibilitychange",()=>{if(document.hidden&&ACC.s&&ACC.st==="wait"){clearTimeout(ACC.upT);accUpload(true)}});
window.addEventListener("pagehide",()=>{if(!ACC.s||ACC.st!=="wait")return;const d=store.get("ft4-save");if(!d)return;const b=JSON.stringify({user_id:accUid(),data:d,updated_at:new Date(d._t||Date.now()).toISOString()});
  if(b.length<60000)try{fetch(ACC.cfg.url.replace(/\/+$/,"")+"/rest/v1/saves",{method:"POST",keepalive:true,headers:{apikey:ACC.cfg.key,Authorization:"Bearer "+ACC.s.access_token,"Content-Type":"application/json",Prefer:"resolution=merge-duplicates,return=minimal"},body:b})}catch(e){}});

try{const _sv=save;save=function(){if(P)P._t=Date.now();const r=_sv.apply(this,arguments);accQueue();return r}}catch(e){console.warn("compte: save",e)}

/* ---------- menu : Compte, Classement, Amis ---------- */
const accAgo=t=>{const s=(Date.now()-t)/1000;return s<60?"à l'instant":s<3600?"il y a "+Math.floor(s/60)+" min":s<86400?"il y a "+Math.floor(s/3600)+" h":"il y a "+Math.floor(s/86400)+" j"};
let accRk="lvl";
try{GMC.splice(GMC.findIndex(c=>c[0]==="param"),0,["compte","👤","Compte"],["classement","🏅","Classement"],["amis","🤝","Amis"]);const _r=rGm;rGm=function(){_r.apply(this,arguments);const m=$("gm"),main=m&&m.querySelector(".gmmain");if(!main||!["compte","classement","amis"].includes(gmCat))return;accKeyGuard(m);
  if(!accOn()){main.insertAdjacentHTML("beforeend",'<p class="muted">Les comptes en ligne ne sont pas activés dans cette version du jeu.</p>');return}
  if(!ACC.s||!ACC.prof){main.insertAdjacentHTML("beforeend",'<p class="muted">Tu n\'es pas connecté.</p><div class="mlist"><div class="mcard"><div class="tx"><b>Se connecter</b><small>Ta partie sera sauvegardée et tu retourneras au menu principal</small></div><button id="accGo">Connexion</button></div></div>');$("accGo").onclick=()=>{click();save();location.reload()};return}
  main.insertAdjacentHTML("beforeend",'<div id="accP"></div>');if(gmCat==="compte")accPanel();else if(gmCat==="classement")accRank();else accFriends()}}catch(e){console.warn("compte: menu",e)}

function accPanel(){const el=$("accP");if(!el)return;const p=ACC.prof,st=ACC.offline?"off":ACC.st==="ok"?"on":ACC.st==="err"?"off":"wait";
  const stTx=ACC.offline?"Hors ligne : la sauvegarde sera envoyée dès que possible":ACC.st==="ok"?"Sauvegardée en ligne "+(ACC.lastUp?accAgo(ACC.lastUp):""):ACC.st==="err"?"Échec de l'envoi : "+ACC.err:"Envoi en attente…";
  el.innerHTML='<div class="gmhero"><div class="gmname">'+accE(p.pseudo)+(p.tag?'<span style="opacity:.6">#'+p.tag+"</span>":"")+"<small>"+accE(ACC.s.user.email)+'</small></div></div><div class="mlist">'+
    '<div class="mcard"><div class="tx"><b><span class="accst '+st+'"></span>Sauvegarde en ligne</b><small>'+accE(stTx)+'. Ta partie te suit sur n\'importe quel PC avec le launcher.</small></div><button id="accUp">Envoyer maintenant</button></div>'+
    '<div class="mcard"><div class="tx"><b>Profil public</b><small>Héros : '+accE(P.name)+" · niveau "+(P.lvl||1)+" · tour : étage "+((P.tw&&P.tw.best)||0)+" · "+((P.ach||[]).length)+' succès. Visible dans le classement et par tes amis.</small></div></div>'+
    '<div class="mcard"><div class="tx"><b>Mot de passe</b><small>Choisis un nouveau mot de passe pour ton compte</small></div><button id="accPwB">Changer</button></div>'+
    '<div class="mcard"><div class="tx"><b>Se déconnecter</b><small>Ta partie est envoyée en ligne, puis le jeu revient à l\'écran de connexion</small></div><button id="accOut">Déconnexion</button></div></div><div id="accPwF"></div>';
  $("accUp").onclick=()=>{click();save();clearTimeout(ACC.upT);ACC.st="wait";accPanel();accUpload(true)};
  $("accOut").onclick=()=>{click();accLogout()};
  $("accPwB").onclick=()=>{click();$("accPwF").innerHTML='<div class="accadd" style="margin-top:12px"><input id="accNp" type="password" placeholder="Nouveau mot de passe (8 caractères minimum)" autocomplete="new-password"><button id="accNpB" class="cta">Valider</button></div>';
    $("accNpB").onclick=async()=>{const v=$("accNp").value;if(v.length<8||!/[0-9]/.test(v)||!/[A-Za-zÀ-ÿ]/.test(v))return toast("8 caractères minimum, avec des lettres et des chiffres");
      try{await accReq("/auth/v1/user",{method:"PUT",body:{password:v}});toast("Mot de passe changé ✔","gold");$("accPwF").innerHTML=""}catch(e){toast(e.msg)}}}}

async function accRank(){const el=$("accP");if(!el)return;const K={lvl:["Niveau","lvl"],tower:["Tour infinie","tower"],ach:["Succès","ach"]};
  el.innerHTML='<div class="acctab">'+Object.keys(K).map(k=>'<button data-rk="'+k+'" class="'+(accRk===k?"on":"")+'">'+K[k][0]+"</button>").join("")+'</div><div id="accRkB"><p class="muted">Chargement du classement…</p></div>';
  el.querySelectorAll("[data-rk]").forEach(b=>b.onclick=()=>{click();accRk=b.dataset.rk;accRank()});
  const col=K[accRk][1],ord=col==="lvl"?"lvl.desc,ach.desc,created_at.asc":col+".desc,lvl.desc";
  try{const r=await accReq("/rest/v1/profiles?select=*&order="+ord+"&limit=50"+(col!=="lvl"?"&"+col+"=gt.0":""));const b=$("accRkB");if(!b)return;
    if(!r||!r.length){b.innerHTML='<p class="muted">Personne n\'est encore classé ici. Sois le premier !</p>';return}
    const me=accUid(),inTop=r.some(x=>x.id===me);
    b.innerHTML='<table class="acctbl"><tr><th>#</th><th>Joueur</th><th>Héros</th><th>'+K[accRk][0]+"</th></tr>"+r.map((x,i)=>'<tr class="'+(x.id===me?"me":"")+'"><td class="r">'+(i<3?["🥇","🥈","🥉"][i]:i+1)+"</td><td>"+accE(x.pseudo)+(x.tag?'<span style="opacity:.55">#'+x.tag+"</span>":"")+"</td><td>"+accE(x.hero||"—")+"</td><td>"+(accRk==="lvl"?"Niv. "+x.lvl:accRk==="tower"?"Étage "+x.tower:x.ach)+"</td></tr>").join("")+"</table>"+
      (inTop?"":'<p class="muted" style="margin-top:10px">Tu n\'es pas encore dans le top 50 : continue ton aventure !</p>')+'<p class="muted" style="font-size:12px">Le classement se met à jour à chaque sauvegarde en ligne.</p>'}
  catch(e){const b=$("accRkB");if(b)b.innerHTML='<p class="muted">'+accE(e.msg)+"</p>"}}

async function accFriends(){const el=$("accP");if(!el)return;const me=accUid();
  el.innerHTML='<p class="muted" style="margin-top:0">Ajoute tes amis avec leur pseudo. Tu verras quand ils sont connectés et leur progression.</p><div class="accadd"><input id="accFq" type="text" maxlength="16" placeholder="Pseudo de ton ami"><button id="accFa" class="cta">Ajouter</button></div><div id="accFl"><p class="muted">Chargement…</p></div>';
  const add=async()=>{const q=$("accFq").value.trim();if(!q)return;if(ACC.prof&&q.toLowerCase()===ACC.prof.pseudo.toLowerCase())return toast("C'est ton propre pseudo !");
    try{const r=await accReq("/rest/v1/profiles?select=id,pseudo&pseudo=ilike."+encodeURIComponent(q.replace(/[\\_%*]/g,m=>"\\"+m))+"&limit=1");
      if(!r||!r.length)return toast("Aucun joueur ne s'appelle « "+q+" »");
      await accReq("/rest/v1/friendships",{method:"POST",headers:{Prefer:"return=minimal"},body:{requester:me,addressee:r[0].id}});toast("Demande d'ami envoyée à "+r[0].pseudo,"gold");accFriends()}
    catch(e){toast(e.status===409?"Vous êtes déjà amis, ou une demande est déjà en cours.":e.msg)}};
  $("accFa").onclick=()=>{click();add()};$("accFq").onkeydown=e=>{e.stopPropagation();if(e.key==="Enter")add()};
  try{const fr=await accReq("/rest/v1/friendships?select=id,requester,addressee,status,created_at&order=created_at.desc");const ids=[...new Set((fr||[]).map(f=>f.requester===me?f.addressee:f.requester))];
    let pr={};if(ids.length){const ps=await accReq("/rest/v1/profiles?select=id,pseudo,hero,lvl,tower,last_seen&id=in.("+ids.join(",")+")");(ps||[]).forEach(p=>pr[p.id]=p)}
    const L=$("accFl");if(!L)return;const other=f=>pr[f.requester===me?f.addressee:f.requester]||{pseudo:"?"};
    const inc=fr.filter(f=>f.status==="attente"&&f.addressee===me),out=fr.filter(f=>f.status==="attente"&&f.requester===me),fri=fr.filter(f=>f.status==="ami");
    const on=p=>p.last_seen&&Date.now()-Date.parse(p.last_seen)<5*60000;
    fri.sort((a,b)=>(on(other(b))?1:0)-(on(other(a))?1:0)||(other(b).lvl||0)-(other(a).lvl||0));
    let h="";
    if(inc.length)h+='<h4 class="accsec">Demandes reçues</h4><div class="mlist">'+inc.map(f=>{const p=other(f);return'<div class="mcard"><div class="tx"><b>'+accE(p.pseudo)+"</b><small>Niveau "+(p.lvl||1)+'</small></div><button data-fa="'+f.id+'">Accepter</button><button data-fd="'+f.id+'">Refuser</button></div>'}).join("")+"</div>";
    h+='<h4 class="accsec">Mes amis ('+fri.length+")</h4>"+(fri.length?'<div class="mlist">'+fri.map(f=>{const p=other(f);return'<div class="mcard"><div class="tx"><b><span class="accst '+(on(p)?"on":"")+'"></span>'+accE(p.pseudo)+"</b><small>"+(on(p)?"En ligne":"Vu "+(p.last_seen?accAgo(Date.parse(p.last_seen)):"jamais"))+" · "+accE(p.hero||"")+" · niveau "+(p.lvl||1)+" · tour : étage "+(p.tower||0)+'</small></div><button data-fd="'+f.id+'" data-nm="'+accE(p.pseudo)+'">Retirer</button></div>'}).join("")+"</div>":'<p class="muted">Pas encore d\'amis : ajoute-les avec leur pseudo.</p>');
    if(out.length)h+='<h4 class="accsec">Demandes envoyées</h4><div class="mlist">'+out.map(f=>'<div class="mcard"><div class="tx"><b>'+accE(other(f).pseudo)+'</b><small>En attente de réponse</small></div><button data-fd="'+f.id+'">Annuler</button></div>').join("")+"</div>";
    L.innerHTML=h;
    L.querySelectorAll("[data-fa]").forEach(b=>b.onclick=async()=>{click();try{await accReq("/rest/v1/friendships?id=eq."+b.dataset.fa,{method:"PATCH",headers:{Prefer:"return=minimal"},body:{status:"ami"}});toast("Nouvel ami !","gold");accFriends()}catch(e){toast(e.msg)}});
    L.querySelectorAll("[data-fd]").forEach(b=>b.onclick=async()=>{click();if(b.dataset.nm&&!b.dataset.c){b.dataset.c=1;b.textContent="Confirmer";return}try{await accReq("/rest/v1/friendships?id=eq."+b.dataset.fd,{method:"DELETE"});accFriends()}catch(e){toast(e.msg)}})}
  catch(e){const L=$("accFl");if(L)L.innerHTML='<p class="muted">'+accE(e.msg)+"</p>"}}

/* les touches tapées dans les champs du compte ne doivent pas faire bouger le héros */
function accKeyGuard(g){if(g&&!g._accK){g._accK=1;g.addEventListener("keydown",e=>{const t=e.target;if(t&&t.tagName==="INPUT"&&t.closest("#accP"))e.stopPropagation()})}}


