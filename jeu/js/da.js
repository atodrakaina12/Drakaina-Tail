/* =====================================================================
   da.js : direction artistique « fantasy MMO » des menus
   (menu principal, menu du jeu, réglages) — polices incluses dans le jeu
   ===================================================================== */
{const st=document.createElement("style");st.id="daFantasy";st.textContent=`
@font-face{font-family:"DT Cinzel";src:url(fonts/Cinzel.ttf) format("truetype");font-weight:400 900;font-display:swap}
@font-face{font-family:"DT Cinzel Deco";src:url(fonts/CinzelDecorative-Bold.ttf) format("truetype");font-weight:700;font-display:swap}
@font-face{font-family:"DT Cinzel Deco";src:url(fonts/CinzelDecorative-Black.ttf) format("truetype");font-weight:900;font-display:swap}
@font-face{font-family:"DT Alegreya";src:url(fonts/AlegreyaSans-Medium.ttf) format("truetype");font-weight:500;font-display:swap}
@font-face{font-family:"DT Alegreya";src:url(fonts/AlegreyaSans-Bold.ttf) format("truetype");font-weight:700 900;font-display:swap}
:root{--or:#e9c46f;--or2:#fbe7a6;--or3:#8d6a2b;--nuit:#0a1024;--nuit2:#121b3a;--arc:#79c3ff;
  --fTitre:"DT Cinzel Deco","DT Cinzel",Georgia,serif;--fMenu:"DT Cinzel",Georgia,serif;--fTexte:"DT Alegreya","Nunito",sans-serif}

/* ---------- Menu principal ---------- */
#vTitle,#vHow,#vQuiz{font-family:var(--fTexte)}
#vTitle h1{font-family:var(--fTitre)!important;font-weight:900;font-size:clamp(46px,6.6vw,94px)!important;letter-spacing:.02em!important;line-height:1!important;
  color:#f4f1ea!important;text-shadow:0 2px 0 #6b5220,0 0 2px #000,0 8px 26px #000c,0 0 46px #79c3ff55!important}
#vTitle h1 span{color:transparent!important;background:linear-gradient(180deg,#fff6cf 8%,#f1cf78 45%,#b8862f 62%,#f6d98a 90%);-webkit-background-clip:text;background-clip:text;
  text-shadow:none!important;filter:drop-shadow(0 2px 0 #5a3c10) drop-shadow(0 8px 18px #000b)}
#vTitle .sub{font-family:var(--fMenu)!important;font-weight:700;letter-spacing:.42em!important;color:var(--or2)!important;font-size:13px;
  display:flex;align-items:center;gap:12px}
#vTitle .sub:before,#vTitle .sub:after{content:"";height:1px;width:46px;background:linear-gradient(90deg,transparent,var(--or))}
#vTitle .sub:after{background:linear-gradient(90deg,var(--or),transparent)}
#vTitle .tag{font-family:var(--fTexte);font-size:17px}
#vTitle .menu{width:min(360px,90vw)!important;gap:7px!important;position:relative;padding:18px 18px 16px;
  background:linear-gradient(180deg,#0a1230d9,#070c20e6);border:1px solid #e9c46f66;box-shadow:0 18px 50px #000b,inset 0 0 0 1px #ffffff0a,inset 0 0 40px #79c3ff12;
  clip-path:polygon(14px 0,calc(100% - 14px) 0,100% 14px,100% calc(100% - 14px),calc(100% - 14px) 100%,14px 100%,0 calc(100% - 14px),0 14px)}
#vTitle .menu button{font-family:var(--fMenu)!important;font-weight:700!important;text-transform:uppercase;letter-spacing:.13em;font-size:15px!important;
  padding:12px 20px 12px 38px!important;border-radius:0!important;position:relative;
  clip-path:polygon(10px 0,100% 0,100% calc(100% - 10px),calc(100% - 10px) 100%,0 100%,0 10px);transition:color .15s,background .2s,transform .15s,filter .2s!important}
#vTitle .menu button:before{content:"◆";position:absolute;left:16px;top:50%;transform:translateY(-50%) scale(.8);font-size:11px;color:var(--or3);transition:.2s}
#vTitle .menu .ghost{background:linear-gradient(90deg,#1a2550f0,#101a3ce6)!important;border:0!important;color:#e9e4d6!important;backdrop-filter:none!important;
  box-shadow:inset 0 0 0 1px #e9c46f40,inset 0 1px 0 #ffffff14!important}
#vTitle .menu .ghost:hover:not(:disabled){background:linear-gradient(90deg,#2b3a72,#16224a)!important;color:var(--or2)!important;transform:translateX(5px)!important;
  box-shadow:inset 0 0 0 1px #e9c46faa,inset 3px 0 0 var(--or),0 0 18px #79c3ff33!important}
#vTitle .menu .ghost:hover:not(:disabled):before{color:var(--or2);transform:translateY(-50%) scale(1.15) rotate(45deg);text-shadow:0 0 8px var(--or)}
#vTitle .menu .cta{background:linear-gradient(180deg,#fff1b8,#eec463 45%,#c8912f 100%)!important;color:#241606!important;border:0!important;
  box-shadow:inset 0 0 0 1px #fff6d070,inset 0 -3px 0 #8d6a2b,0 6px 18px #000a!important;text-shadow:0 1px 0 #fff4c855}
#vTitle .menu .cta:before{color:#5a3c10}
#vTitle .menu .cta:hover{transform:translateX(5px)!important;filter:brightness(1.08) drop-shadow(0 0 12px #f1cf7888)}
#vTitle .menu .ghost:disabled{opacity:.4!important}
#vTitle .menu .sep{height:12px!important;margin:2px 0!important;border:0!important;background:none!important;position:relative}
#vTitle .menu .sep:before{content:"";position:absolute;left:8%;right:8%;top:50%;height:1px;background:linear-gradient(90deg,transparent,#e9c46f99,transparent)}
#vTitle .menu .sep:after{content:"✦";position:absolute;left:50%;top:50%;transform:translate(-50%,-52%);font-size:11px;color:var(--or);background:#0a1230;padding:0 8px;line-height:1}
#vTitle .menu #bQuit{color:#f0c4bc!important}
#vTitle .foot{font-family:var(--fTexte)}
#vHow .bar h2,#vQuiz h2{font-family:var(--fTitre)!important;letter-spacing:.03em;color:var(--or2)}
#vHow h3{font-family:var(--fMenu);letter-spacing:.08em;color:var(--or)}
#bTutoGo{font-family:var(--fMenu)!important;text-transform:uppercase;letter-spacing:.1em}

/* ---------- Cadres communs (menu du jeu et réglages) ---------- */
.gm,.setv{font-family:var(--fTexte)}
.gmside,.sfull aside{width:262px!important;padding:24px 14px!important;gap:3px!important;
  background:linear-gradient(90deg,#060b1cf5,#0a1230e6 80%,#0a123099)!important;border-right:0!important;
  box-shadow:inset -1px 0 0 #e9c46f55,inset -6px 0 0 #0006,inset -7px 0 0 #e9c46f22,8px 0 30px #0008;position:relative}
.gmlogo,.sfull .slogo{font-family:var(--fTitre)!important;font-weight:900;font-size:23px!important;letter-spacing:.02em;line-height:1.05;flex:none;
  color:var(--or2)!important;text-shadow:0 2px 0 #5a3c10,0 0 18px #e9c46f44!important;padding-bottom:14px;margin-bottom:12px!important;
  border-bottom:1px solid transparent;border-image:linear-gradient(90deg,transparent,var(--or),transparent) 1}
.gmlogo small,.sfull .slogo small{font-family:var(--fMenu)!important;font-weight:700;font-size:11px!important;letter-spacing:.35em!important;color:#c9d6f2!important;margin-top:6px}
.gmside button,.sfull aside button{flex:none;font-family:var(--fMenu)!important;font-weight:700!important;font-size:13.5px!important;letter-spacing:.09em;text-transform:uppercase;
  color:#ddd8c8!important;padding:8px 12px!important;border-radius:0!important;border:0!important;background:none!important;position:relative;line-height:1.2;
  clip-path:polygon(8px 0,100% 0,100% calc(100% - 8px),calc(100% - 8px) 100%,0 100%,0 8px)}
.gmside button i,.sfull aside button i{filter:saturate(.75) drop-shadow(0 1px 2px #000);font-size:16px}
.gmside button:hover,.sfull aside button:hover{background:linear-gradient(90deg,#e9c46f22,transparent)!important;color:var(--or2)!important;transform:translateX(3px)!important}
.gmside button.on,.sfull aside button.on{background:linear-gradient(90deg,#e9c46f3d,#79c3ff14 70%,transparent)!important;color:#fff7dc!important;
  box-shadow:inset 3px 0 0 var(--or),inset 0 1px 0 #e9c46f44,inset 0 -1px 0 #e9c46f44;text-shadow:0 0 10px #e9c46f88}
.gmside .res,.sfull aside .sback{justify-content:center;background:linear-gradient(180deg,#fff1b8,#eec463 45%,#c8912f)!important;color:#241606!important;
  box-shadow:inset 0 -3px 0 #8d6a2b,0 4px 14px #0009;margin-top:10px}
.gmside .res:hover,.sfull aside .sback:hover{filter:brightness(1.08);color:#241606!important}
.gmside button[data-g="quit"]{color:#f0b9b0!important;box-shadow:inset 0 0 0 1px #d9645a55!important;margin-top:14px!important;order:99}
.gmside button[data-g="quit"]:hover{background:linear-gradient(90deg,#d9645a33,transparent)!important;color:#ffd9d2!important}
.gmside .res{order:98;margin-top:auto!important}
.gmmain h2,.sfull h2{font-family:var(--fTitre)!important;font-weight:900;font-size:32px!important;letter-spacing:.03em;color:var(--or2)!important;
  text-shadow:0 2px 0 #5a3c10,0 6px 20px #000a!important;padding-bottom:10px;margin-bottom:14px!important;
  background:linear-gradient(90deg,var(--or),#e9c46f44 50%,transparent) bottom left/100% 1px no-repeat}
.gmmain h3,.gmmain h4{font-family:var(--fMenu);letter-spacing:.06em;color:var(--or)}
.gmname{font-family:var(--fMenu);letter-spacing:.03em}
.gmstats div{clip-path:polygon(8px 0,100% 0,100% calc(100% - 8px),calc(100% - 8px) 100%,0 100%,0 8px);border-radius:0!important;
  background:linear-gradient(180deg,#1a2550cc,#0c1430cc)!important;box-shadow:inset 0 0 0 1px #e9c46f40}
.gmstats small{font-family:var(--fMenu);letter-spacing:.08em;text-transform:uppercase;font-size:10.5px!important;color:#c9b88a!important}
.gm .cta,.gm .ghost,.setv .cta,.setv .ghost{font-family:var(--fMenu);letter-spacing:.06em}

/* ---------- Réglages ---------- */
.sfull section{padding:30px 46px!important}
.sfull section{background:radial-gradient(ellipse at 60% 0,#79c3ff10,transparent 60%)}
.sfull h4{font-family:var(--fMenu)!important;font-weight:700;font-size:13px!important;letter-spacing:.28em!important;color:var(--or)!important;
  display:flex;align-items:center;gap:12px;margin:26px 0 6px!important}
.sfull h4:before{content:"◆";font-size:9px;color:var(--or2);text-shadow:0 0 8px var(--or)}
.sfull h4:after{content:"";flex:1;height:1px;background:linear-gradient(90deg,#e9c46f88,transparent)}
.sfull .srow{border-radius:0!important;border-bottom:1px solid #e9c46f1c!important;padding:11px 10px!important}
.sfull .srow:hover{background:linear-gradient(90deg,#e9c46f12,transparent)!important}
.sfull .srow label{font-family:var(--fTexte);font-weight:700;font-size:16.5px;color:#f1ece0;letter-spacing:.01em}
.sfull .srow small{font-family:var(--fTexte);font-weight:500;font-size:13.5px!important;color:#aab6d3!important}
.setv select{appearance:none;-webkit-appearance:none;font-family:var(--fTexte)!important;font-weight:700;font-size:15px!important;letter-spacing:.02em;
  background:linear-gradient(180deg,#1a2550,#0c1430) !important;color:var(--or2)!important;border:1px solid #e9c46f77!important;border-radius:0!important;
  padding:7px 30px 7px 12px!important;cursor:pointer;
  background-image:linear-gradient(45deg,transparent 50%,var(--or) 50%),linear-gradient(135deg,var(--or) 50%,transparent 50%),linear-gradient(180deg,#1a2550,#0c1430)!important;
  background-position:calc(100% - 15px) 52%,calc(100% - 10px) 52%,0 0!important;background-size:5px 5px,5px 5px,100% 100%!important;background-repeat:no-repeat!important;
  clip-path:polygon(6px 0,100% 0,100% calc(100% - 6px),calc(100% - 6px) 100%,0 100%,0 6px)}
.setv select:hover{border-color:var(--or2)!important;filter:brightness(1.15)}
.setv select option{background:#0c1430;color:#f1ece0;font-family:var(--fTexte)}
.setv .sw i{background:#0a1230!important;box-shadow:inset 0 0 0 1px #e9c46f66,inset 0 2px 5px #000a}
.setv .sw i:after{background:linear-gradient(180deg,#e8e4da,#9a958a)!important;box-shadow:0 1px 3px #000a}
.setv .sw input:checked+i{background:linear-gradient(90deg,#8d6a2b,#e9c46f)!important;box-shadow:inset 0 0 0 1px #fbe7a6,0 0 10px #e9c46f66}
.setv .sw input:checked+i:after{background:linear-gradient(180deg,#fffbe8,#f1cf78)!important}
.setv input[type=range]{-webkit-appearance:none;appearance:none;height:22px;background:transparent;cursor:pointer}
.setv input[type=range]::-webkit-slider-runnable-track{height:6px;background:linear-gradient(90deg,#8d6a2b,#e9c46f) 0/var(--p,50%) 100% no-repeat,#0a1230;
  box-shadow:inset 0 0 0 1px #e9c46f66,inset 0 1px 3px #000a}
.setv input[type=range]::-webkit-slider-thumb{-webkit-appearance:none;width:16px;height:16px;margin-top:-5px;transform:rotate(45deg);
  background:linear-gradient(135deg,#fffbe8,#e9c46f 55%,#8d6a2b);box-shadow:0 0 0 1px #3a2a0c,0 0 10px #e9c46f88}
.setv input[type=range]:hover::-webkit-slider-thumb{box-shadow:0 0 0 1px #3a2a0c,0 0 16px #fbe7a6}
.setv .srow b,.setv .srow output,.setv .srow .v{font-family:var(--fTexte);font-weight:900;font-size:16px;color:var(--or2)!important;letter-spacing:.04em}
.setv button.ghost,.setv .srow button{font-family:var(--fMenu)!important;font-weight:700;letter-spacing:.06em;border-radius:0!important;
  background:linear-gradient(180deg,#1f2c5c,#101a3c)!important;color:var(--or2)!important;border:1px solid #e9c46f77!important;
  clip-path:polygon(6px 0,100% 0,100% calc(100% - 6px),calc(100% - 6px) 100%,0 100%,0 6px)}
.setv .srow button:hover{filter:brightness(1.25)}
#sCal>div{clip-path:polygon(8px 0,100% 0,100% calc(100% - 8px),calc(100% - 8px) 100%,0 100%,0 8px)}
/* ---------- Création du personnage et boutiques d'apparence ---------- */
.etop,.epanel,.ebar{font-family:var(--fTexte)}
.etitle small{font-family:var(--fMenu)!important;font-weight:700!important;letter-spacing:.3em!important;color:var(--or2)!important}
.etitle b{font-family:var(--fTitre)!important;font-weight:900;font-size:32px!important;color:#f4f1ea!important;text-shadow:0 2px 0 #5a3c10,0 8px 20px #000b!important}
.esteps span{font-family:var(--fMenu);letter-spacing:.08em;text-transform:uppercase;font-size:12px!important;border-radius:0!important;
  background:linear-gradient(180deg,#1a2550e6,#0c1430e6)!important;border:1px solid #e9c46f55!important;color:#ddd8c8!important;
  clip-path:polygon(7px 0,100% 0,100% calc(100% - 7px),calc(100% - 7px) 100%,0 100%,0 7px)}
.esteps span.on{background:linear-gradient(180deg,#fff1b8,#eec463 45%,#c8912f)!important;color:#241606!important;border-color:transparent!important}
.esteps span.done{color:#a9e8c2!important}
.epanel{border-radius:0!important;background:linear-gradient(180deg,#0a1230e8,#070c20f0)!important;border:1px solid #e9c46f66!important;
  box-shadow:0 18px 50px #000b,inset 0 0 0 1px #ffffff0a,inset 0 0 40px #79c3ff12!important;
  clip-path:polygon(14px 0,calc(100% - 14px) 0,100% 14px,100% calc(100% - 14px),calc(100% - 14px) 100%,14px 100%,0 calc(100% - 14px),0 14px)}
.esec h5{font-family:var(--fMenu)!important;font-weight:700;letter-spacing:.24em!important;color:var(--or)!important;display:flex;align-items:center;gap:10px}
.esec h5:after{content:"";flex:1;height:1px;background:linear-gradient(90deg,#e9c46f88,transparent)}
.ecard{border-radius:0!important;background:linear-gradient(180deg,#1a2550cc,#0c1430cc)!important;border:0!important;box-shadow:inset 0 0 0 1px #e9c46f44;
  clip-path:polygon(8px 0,100% 0,100% calc(100% - 8px),calc(100% - 8px) 100%,0 100%,0 8px)}
.ecard:hover{box-shadow:inset 0 0 0 1px #e9c46faa,0 0 14px #79c3ff33;filter:brightness(1.12)}
.ecard b{font-family:var(--fMenu);letter-spacing:.04em}
.ecard.on{background:linear-gradient(180deg,#fff1b8,#eec463 45%,#c8912f)!important;color:#241606!important;box-shadow:inset 0 -2px 0 #8d6a2b}
.epanel input[type=text],.epanel input:not([type]){border-radius:0!important;background:#070c20!important;border:1px solid #e9c46f66!important;color:#f4f1ea!important;font-family:var(--fMenu)!important;letter-spacing:.06em}
.epanel .ghost,.epanel .cta,.ebar .ghost,.ebar .cta{border-radius:0!important;font-family:var(--fMenu)!important;font-weight:700!important;letter-spacing:.07em;
  clip-path:polygon(8px 0,100% 0,100% calc(100% - 8px),calc(100% - 8px) 100%,0 100%,0 8px)}
.epanel .ghost,.ebar .ghost{background:linear-gradient(180deg,#1f2c5c,#101a3c)!important;border:1px solid #e9c46f66!important;color:#efe9da!important}
.epanel .ghost.on{background:linear-gradient(180deg,#fff1b8,#eec463 45%,#c8912f)!important;color:#241606!important}
.epanel .cta,.ebar .cta{background:linear-gradient(180deg,#fff1b8,#eec463 45%,#c8912f)!important;color:#241606!important;border:0!important;box-shadow:inset 0 -3px 0 #8d6a2b}
/* menu du jeu : liste qui défile, « Reprendre » et « Quitter » toujours visibles en bas */
.gmside button:not(.res):not([data-g="quit"]){padding:6px 12px!important}
.gmside .res,.gmside button[data-g="quit"]{position:sticky;z-index:2}
.gmside button[data-g="quit"]{bottom:0;clip-path:none!important;background:linear-gradient(180deg,#2a1420,#170a14)!important;box-shadow:inset 0 0 0 1px #d9645a55,0 -14px 0 0 #070c1f,0 14px 0 0 #070c1f!important}
.gmside .res{bottom:46px}
.gmside:after{content:"";order:97;position:sticky;bottom:86px;flex:none;height:26px;margin-top:-26px;pointer-events:none;background:linear-gradient(transparent,#070c1f)}
.gmside{scrollbar-width:thin;scrollbar-color:#e9c46f66 transparent}
.gmlogo small,.sfull .slogo small{letter-spacing:.16em!important;font-size:10px!important;white-space:nowrap}
body:has(.gm.on) #seasC,body:has(.setv.on) #seasC{display:none!important}
.echips button{border-radius:0!important;font-family:var(--fMenu)!important;font-weight:700!important;letter-spacing:.06em;
  background:linear-gradient(180deg,#1a2550cc,#0c1430cc)!important;border:0!important;box-shadow:inset 0 0 0 1px #e9c46f44;color:#efe9da!important;
  clip-path:polygon(8px 0,100% 0,100% calc(100% - 8px),calc(100% - 8px) 100%,0 100%,0 8px)}
.echips button.on{background:linear-gradient(180deg,#fff1b8,#eec463 45%,#c8912f)!important;color:#241606!important;box-shadow:inset 0 -2px 0 #8d6a2b}
`;document.head.appendChild(st)}
/* remplissage doré des curseurs (jusqu'à la valeur choisie) */
{const fill=r=>{const a=+r.min||0,b=+r.max||100,v=+r.value;r.style.setProperty("--p",(100*(v-a)/((b-a)||1))+"%")};
  document.addEventListener("input",e=>{if(e.target&&e.target.type==="range")fill(e.target)},true);
  new MutationObserver(()=>{document.querySelectorAll('.setv input[type=range]').forEach(fill)}).observe(document.body,{childList:true,subtree:true})}
