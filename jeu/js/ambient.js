/* ===== Sons d'ambiance générés en direct (vent, vagues, oiseaux, foule, pluie, feu, pas…) ===== */
const AMB={ctx:null,on:false,g:{},last:0,step:0,env:{}};
if(OPT.amb==null)OPT.amb=true;if(OPT.avol==null||!OPT.avolv2){OPT.avol=.35;OPT.avolv2=1}
function ambInit(){if(AMB.ctx)return;try{AMB.ctx=new(window.AudioContext||window.webkitAudioContext)()}catch(e){return}const c=AMB.ctx;
  const nb=c.createBuffer(1,c.sampleRate*4,c.sampleRate),d=nb.getChannelData(0);for(let i=0;i<d.length;i++)d[i]=Math.random()*2-1;AMB.noise=nb;
  AMB.master=c.createGain();AMB.master.gain.value=0;AMB.master.connect(c.destination);
  const chain=(name,type,f,q,extra)=>{const s=c.createBufferSource();s.buffer=nb;s.loop=true;s.loopStart=Math.random()*3;const fl=c.createBiquadFilter();fl.type=type;fl.frequency.value=f;fl.Q.value=q||.7;const g=c.createGain();g.gain.value=0;
    s.connect(fl);let last=fl;if(extra){const e2=c.createBiquadFilter();e2.type=extra[0];e2.frequency.value=extra[1];fl.connect(e2);last=e2}last.connect(g);g.connect(AMB.master);s.start(0,Math.random()*3);AMB.g[name]={g,f:fl};return fl};
  chain("wind","lowpass",380,.9);chain("waves","lowpass",520,.6);chain("rain","highpass",2200,.5,["lowpass",9000]);chain("stream","bandpass",1300,.9);chain("crowd","bandpass",480,1.4);chain("fire","lowpass",260,.7);chain("leaves","bandpass",3200,.6);chain("room","lowpass",160,.5);
  // houle : modulation lente du volume des vagues
  const lfo=c.createOscillator(),lg=c.createGain();lfo.frequency.value=.11;lg.gain.value=.45;lfo.connect(lg);AMB.wmod=c.createGain();AMB.wmod.gain.value=.6;lg.connect(AMB.wmod.gain);
  AMB.g.waves.g.disconnect();AMB.g.waves.g.connect(AMB.wmod);AMB.wmod.connect(AMB.master);lfo.start()}
function tone(type,f0,f1,dur,vol,delay,flt){const c=AMB.ctx,t=c.currentTime+(delay||0),o=c.createOscillator(),g=c.createGain();o.type=type;o.frequency.setValueAtTime(f0,t);o.frequency.exponentialRampToValueAtTime(Math.max(20,f1),t+dur);
  g.gain.setValueAtTime(0,t);g.gain.linearRampToValueAtTime(vol,t+Math.min(.02,dur/4));g.gain.exponentialRampToValueAtTime(.0001,t+dur);let n=o;if(flt){const b=c.createBiquadFilter();b.type="bandpass";b.frequency.value=flt;b.Q.value=2;o.connect(b);n=b}n.connect(g);g.connect(AMB.master);o.start(t);o.stop(t+dur+.05)}
function nburst(f,type,dur,vol,delay){const c=AMB.ctx,t=c.currentTime+(delay||0),s=c.createBufferSource(),b=c.createBiquadFilter(),g=c.createGain();s.buffer=AMB.noise;b.type=type;b.frequency.value=f;g.gain.setValueAtTime(vol,t);g.gain.exponentialRampToValueAtTime(.0001,t+dur);s.connect(b);b.connect(g);g.connect(AMB.master);s.start(t,Math.random()*3);s.stop(t+dur+.05)}
const SFXA={bird(){const n=2+(Math.random()*4|0),b=2400+Math.random()*1600;for(let i=0;i<n;i++)tone("sine",b+Math.random()*600,b*1.35,.08+Math.random()*.06,.05,i*.13)},
  cricket(){for(let i=0;i<6;i++)tone("square",4400,4300,.025,.012,i*.05,4400)},owl(){tone("sine",420,360,.35,.05,0);tone("sine",400,340,.5,.05,.55)},
  gull(){tone("sawtooth",1250,700,.35,.03,0,1100);tone("sawtooth",1150,650,.3,.025,.4,1000)},crackle(){for(let i=0;i<3;i++)nburst(2000+Math.random()*3000,"highpass",.02,.08*Math.random(),Math.random()*.3)},
  creak(){tone("sawtooth",110,80,.45,.025,0,320)},dog(){tone("square",520,300,.12,.025,0,700);tone("square",500,280,.12,.025,.2,700)},bell(){[0,.02].forEach(d=>tone("sine",880,870,2.2,.025,d))},frog(){for(let i=0;i<3;i++)tone("square",180,140,.06,.02,i*.09,500)}};
function ambEnv(){const e={wind:.18,waves:0,rain:0,stream:0,crowd:0,fire:0,leaves:0,room:0,ev:[]},night=P.time<.23||P.time>.79,day=!night;
  if(INSIDE&&INT){const k=INT.k;e.wind=0;e.room=.5;e.rain=WX.c.rain*.18;if(["maison","taverne","guilde","refuge","auberge"].includes(k))e.fire=.35,e.ev.push(["crackle",.35]);if(["taverne","guilde","auberge"].includes(k))e.crowd=.55;if(k==="cathedrale")e.ev.push(["bell",.004]);return e}
  const r=region(pl.x,pl.z),x=pl.x,z=pl.z;let w=0,n=0;for(let i=0;i<12;i++){const a=i/12*6.28;for(const rr of[22,55]){n++;if(Hbase(x+Math.cos(a)*rr,z+Math.sin(a)*rr)<-1)w++}}const wf=w/n,sea=BOAT.on?1:wf;
  const _o=WI(x,z),ocean=r==="ocean"||r==="cote"||r==="iles"||r==="tenro"||BOAT.on||_o[0]<coastX(_o[1])+80||_o[0]>2080||(_o[1]>560&&_o[1]<730);
  if(ocean){e.waves=Math.min(1,sea*1.6);if(day&&sea>.15)e.ev.push(["gull",.05])}else if(wf>.05){e.stream=Math.min(.8,wf*2.5);if(night)e.ev.push(["frog",.08])}
  if(Math.abs(_o[0]-riverX(_o[1]))<45&&_o[1]>-760&&_o[1]<575)e.stream=Math.max(e.stream,.7*(1-Math.abs(_o[0]-riverX(_o[1]))/45));
  const t=TOWN[r];if(t&&!["ruines","manoir","oakruines","tombe"].includes(r)){e.crowd=(day?.35+Math.min(.35,t.r/300):.06);if(day)e.ev.push(["dog",.012]);if(t.r>=80&&day)e.ev.push(["bell",.003])}
  if(["foret","worth","sudextreme","nordlointain","tenro","edolas","oak","galuna"].includes(r)||(!t&&!ocean))e.leaves=.25+WX.c.storm*.4;
  if(!t&&!INSIDE&&!ocean){if(day)e.ev.push(["bird",r==="foret"||r==="sudextreme"?.25:.12]);else e.ev.push(["cricket",.35],["owl",.02])}if(t&&day)e.ev.push(["bird",.05]);
  if(pl.y>18||r==="nordlointain")e.wind+=.45;e.wind+=WX.c.storm*.6+WX.c.rain*.15+(BOAT.on?.25:0);e.rain=WX.c.rain*.9;if(WX.c.snow>.2){e.wind+=.25;e.rain=0}
  if(BOAT.on)e.ev.push(["creak",.12]);if(day&&WX.c.rain>.4){e.ev=e.ev.filter(v=>v[0]!=="bird")}return e}
const AMBVOL={wind:.12,waves:.22,rain:.16,stream:.12,crowd:.14,fire:.2,leaves:.05,room:.08};
function ambTick(){const playing=P&&built&&$("vPlay").classList.contains("on");if(!AMB.ctx)return;const c=AMB.ctx,now2=c.currentTime;
  const mv=playing&&OPT.amb&&OPT.sound?(OPT.avol??.8)*(OPT.vol??1)*(BT?.45:1):0;AMB.master.gain.setTargetAtTime(mv*.6,now2,2.5);if(!mv){return}
  if(c.state==="suspended")c.resume();const e=ambEnv();AMB.env=e;for(const k in AMBVOL)AMB.g[k].g.gain.setTargetAtTime((e[k]||0)*AMBVOL[k],now2,1.2);
  AMB.g.wind.f.frequency.setTargetAtTime(300+Math.sin(now2*.3)*120+WX.c.storm*300,now2,.8);AMB.g.crowd.f.frequency.setTargetAtTime(420+Math.random()*120,now2,.3);
  for(const[k,p]of e.ev)if(Math.random()<p*.25)SFXA[k]()}
function ambStep(dt){if(!AMB.ctx||!OPT.amb||!OPT.sound||!P||BT||panel||BOAT.on||pl.air)return;if(!pl.mv){AMB.step=0;return}AMB.step+=dt*((kd("courir")||keys.shift)?2.9:2);if(AMB.step<1)return;AMB.step=0;
  const r=INSIDE?"in":region(pl.x,pl.z),h=ground(pl.x,pl.z),onPier=!INSIDE&&ground0(pl.x,pl.z)<h-.2,v=.09*(OPT.avol??.8);
  if(INSIDE||onPier)nburst(900,"bandpass",.07,v*1.2);else if(TOWN[r])nburst(1600,"bandpass",.05,v);else if(WX.c.snow>.4||pl.y>22)nburst(3500,"highpass",.09,v*.8);else if(h<2.6&&(r==="cote"||r==="iles"||r==="tenro"))nburst(500,"lowpass",.1,v*1.1);else nburst(700,"lowpass",.08,v*.9)}
const ambGo=()=>{ambInit()};document.addEventListener("pointerdown",ambGo,true);document.addEventListener("keydown",ambGo,true);setInterval(()=>{try{ambTick()}catch(e){}},250);
{const _u=update;update=function(dt){_u(dt);try{ambStep(dt)}catch(e){}}}
