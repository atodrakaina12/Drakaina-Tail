(()=>{const R=v=>Math.round(v*100)/100;const f=(x,z)=>{const q=WF(x,z);return[R(q[0]),R(q[1])]};
const o={wf_test:[WF(-300,20),WF(0,0),WF(-2200,-900)],
segs:SEGS.map(s=>[...f(s[0],s[1]),...f(s[2],s[3])]),
roads:ROADS.map(p=>p.map(q=>f(q[0],q[1]))),
isl:ISL.map(s=>[s[0],...f(s[1],s[2]),R(s[3]*WK)]),
lakes:LAKES.map(l=>[...f(l[0],l[1]),R(l[2]*WK)]),
walks:(typeof WALKS!=='undefined'?WALKS:[]).map(w=>[...f(w[0],w[1]),...f(w[2],w[3]),R(w[4]),R(w[5])])};
// les routes déjà en coordonnées nouvelles (au-delà de la limite de déformation) ne doivent pas être transformées : on le signale
o.wlim=typeof WLIM!=='undefined'?WLIM:null;return JSON.stringify(o)})()
