import sys
X0,Z0,STEP,W,H=-12400,-8800,4,4100,4450
rows=int(sys.argv[1]);parts=(H+rows-1)//rows
for k in range(parts):
    j0=k*rows;j1=min(H,j0+rows)
    open(f"/tmp/h/x_h{k:02d}.js","w").write("(()=>{const X0=%d,Z0=%d,S=%d,W=%d,j0=%d,j1=%d;const a=new Int16Array(W*(j1-j0));let o=0;for(let j=j0;j<j1;j++){const z=Z0+j*S;for(let i=0;i<W;i++){let h=ground(X0+i*S,z);if(!(h>-60))h=-60;if(h>1600)h=1600;a[o++]=Math.round(h*20)}}let s='';const u=new Uint8Array(a.buffer);for(let i=0;i<u.length;i+=32768)s+=String.fromCharCode.apply(null,u.subarray(i,i+32768));return btoa(s)})()"%(X0,Z0,STEP,W,j0,j1))
print(parts)
