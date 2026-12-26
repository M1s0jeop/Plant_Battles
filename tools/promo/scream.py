from lib import *
a=rd('cut/h_run.png'); ox,oy=760,60
H,W=a.shape[:2]; y,x=np.mgrid[0:H,0:W].astype(np.float32)
box=(slice(oy+100,oy+420),slice(ox+240,ox+470)); s=a[box].copy(); m=(s[...,:3].mean(2)<.24).astype(np.float32); m=np.clip(dil(m,9),0,1)
f=s[...,:3]*(1-m[...,None]); k=(1-m); fb=f.copy()
num=blur(f,22); den=blur(k,22)[...,None]; fill=num/np.maximum(den,1e-3); mm=blur(m,2)[...,None]; s[...,:3]=s[...,:3]*(1-mm)+fill*mm; a[box]=s
def se(cx,cy,rx,ry,n,deg=5):
    th=np.radians(deg); u=(x-cx)*np.cos(th)+(y-cy)*np.sin(th); v=-(x-cx)*np.sin(th)+(y-cy)*np.cos(th); d=(np.abs(u/rx)**n+np.abs(v/ry)**n)**(1/n); return np.clip((1-d)*min(rx,ry)/1.4+.5,0,1),u,v
def put(m,c): a[...,:3]=a[...,:3]*(1-m[...,None])+np.array(c,np.float32)*m[...,None]
cx,cy=ox+352,oy+322
put(se(cx,cy,92,74,2.6)[0],(.05,.02,.03)); I,u,v=se(cx,cy,81,63,2.6); put(I,(.36,.03,.08)); put(I*se(cx-2,cy+58,56,44,2)[0],(.95,.36,.44)); put(I*np.clip((-v-34)/1.4,0,1),(1,1,1))
for ex,ey in ((322,152),(410,160)):
    put(se(ox+ex,oy+ey,41,50,2.2)[0],(.05,.02,.03)); put(se(ox+ex,oy+ey,33,42,2.2)[0],(1,1,1)); put(se(ox+ex+4,oy+ey+6,12,16,2)[0],(.04,.03,.05))
o=buf(a); o.set_write_format(oiio.UINT8); o.write('cut/h_scream.png'); wr('h.png',pre(a)[60:660,760:1360,:3])
