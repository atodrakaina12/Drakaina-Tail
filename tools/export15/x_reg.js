(()=>{const X0=-12400,Z0=-8800,S=16,W=1025,H=1113;const names=[],idx=new Map();const a=new Uint8Array(W*H);let o=0;
for(let j=0;j<H;j++){const z=Z0+(j+.5)*S;for(let i=0;i<W;i++){const x=X0+(i+.5)*S;let r;try{r=region(x,z)}catch(e){r="?"}let k=idx.get(r);if(k===undefined){k=names.length;names.push(r);idx.set(r,k)}a[o++]=k}}
let s='';for(let i=0;i<a.length;i+=32768)s+=String.fromCharCode.apply(null,a.subarray(i,i+32768));return JSON.stringify({names,data:btoa(s)})})()
