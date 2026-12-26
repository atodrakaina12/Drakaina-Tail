/* =====================================================================
   menus.js : menu principal et menu du jeu plus clairs
   ===================================================================== */
(()=>{const m=document.querySelector("#vTitle .menu");if(!m)return;
  // le son se règle uniquement dans les Réglages
  const snd=$("bSnd");if(snd)snd.remove();
  // « Tutoriel » et « Comment jouer » ne font plus qu'un
  const how=$("bHow"),tut=$("bTuto");if(how)how.remove();
  if(tut){tut.textContent="Tutoriel";tut.onclick=()=>{click();show("vHow")}}
  // ordre : aventure · prologue, quiz, tutoriel · réglages, quitter
  const sep=()=>{const d=document.createElement("div");d.className="sep";return d};
  const ids=["bNew","bCont","bInst","|","bProl","bQuiz","bTuto","|","bSet","bQuit"];
  m.querySelectorAll(".sep").forEach(s=>s.remove());
  for(const id of ids){if(id==="|"){m.appendChild(sep());continue}const b=$(id);if(b)m.appendChild(b)}
  // le tutoriel guidé se lance depuis la page Tutoriel
  const v=$("vHow");if(v){const bar=v.querySelector(".bar h2");if(bar)bar.textContent="Tutoriel";v.setAttribute("aria-label","Tutoriel");
    if(!$("bTutoGo")){const d=document.createElement("div");d.style.cssText="display:flex;align-items:center;gap:14px;flex-wrap:wrap;margin:6px 0 14px;padding:14px 16px;border-radius:14px;background:#ffffff10;border:1px solid #ffffff22";
      d.innerHTML='<button class="cta" id="bTutoGo">▶ Lancer le tutoriel guidé</button><span style="opacity:.85">Le jeu te montre pas à pas comment te déplacer, parler, combattre et voyager. Tu trouveras aussi toutes les commandes ci-dessous.</span>';
      const b=v.querySelector(".bar");b.after(d);$("bTutoGo").onclick=()=>{click();tutoOpen(true)}}}
})();
/* l'heure du jour suit toujours le cycle jour / nuit */
try{if(OPT.tod!=="cycle"){OPT.tod="cycle";saveOpt()}}catch(e){}
/* « Quitter » séparé des autres catégories du menu du jeu */
{const st=document.createElement("style");st.textContent='.gmside button[data-g="quit"]{order:99;margin-top:auto;border:1px solid #ff6a6a40;color:#ffc0c0}.gmside button[data-g="quit"]:hover{background:#ff3b5c22}.gmside .res{order:98;margin-top:10px}';document.head.appendChild(st)}
