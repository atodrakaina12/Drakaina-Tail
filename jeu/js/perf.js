/* ===== Qualité automatique : si le jeu rame, on allège tout seul ===== */
if(OPT.autoq===undefined)OPT.autoq=true;
{let fr0=0,t0=0,low=0,stage=OPT.autoStage||0,last=performance.now();const steps=[
  ()=>{if(typeof BJ!=="undefined"&&BJ.on&&OPT.ssao!==false)OPT.ssao=false;else OPT.rs=Math.min(OPT.rs||1,.8)},()=>{OPT.rs=Math.min(OPT.rs||1,.8)},()=>{OPT.shadows=false},()=>{OPT.outline=false;OPT.rs=Math.min(OPT.rs||1,.65)},()=>{OPT.dist=Math.min(OPT.dist||340,220)},()=>{OPT.rs=.5;OPT.low=true}];
  function tick(){const n=performance.now(),dt=n-last;last=n;const play=$("vPlay")&&$("vPlay").classList.contains("on")&&!document.hidden&&built;
    if(play&&OPT.autoq!==false&&dt<500){fr0++;t0+=dt;if(t0>4000){const fps=fr0*1000/t0;fr0=0;t0=0;if(fps<Math.min(50,(OPT.fpscap||60)*.83)){low++;if(low>=1&&stage<steps.length){steps[stage]();stage++;OPT.autoStage=stage;saveOpt();try{applyOpt()}catch(e){}low=0;
          toast("Le jeu ralentissait : qualité ajustée automatiquement ("+stage+"/"+steps.length+"). Réglages → Graphismes pour changer.")}}else low=0}}
    requestAnimationFrame(tick)}requestAnimationFrame(tick)}
