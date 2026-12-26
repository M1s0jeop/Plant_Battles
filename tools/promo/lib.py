import numpy as np, OpenImageIO as oiio
IB=oiio.ImageBufAlgo
def rd(p):
    return oiio.ImageBuf(p).get_pixels(oiio.FLOAT).astype(np.float32)
def buf(a):
    a=np.ascontiguousarray(a.astype(np.float32)); a=a if a.ndim==3 else a[...,None]
    b=oiio.ImageBuf(oiio.ImageSpec(a.shape[1],a.shape[0],a.shape[2],oiio.FLOAT)); b.set_pixels(oiio.ROI(),a); return b
def arr(b,sq=False):
    a=b.get_pixels(oiio.FLOAT); return a[...,0] if sq else a
def wr(p,a,q=None):
    b=buf(np.clip(a,0,1)); s=b.specmod()
    if q: s.attribute('CompressionQuality',q)
    b.set_write_format(oiio.UINT8); b.write(p)
def rs(a,w,h):
    sq=a.ndim==2; r=IB.resize(buf(a),roi=oiio.ROI(0,int(w),0,int(h),0,1,0,1 if sq else a.shape[2])); return arr(r,sq)
def blur(a,s):
    if s<=0: return a
    sq=a.ndim==2; k=IB.make_kernel('gaussian',s*2.5*1.0+1,s*2.5*1.0+1)
    if s>7:  # work small
        f=max(1,int(s/3)); h,w=a.shape[:2]; pad=int(s*3)
        b=np.pad(a,((pad,pad),(pad,pad))+(((0,0),) if not sq else ()),mode='edge'); H,W=b.shape[:2]
        c=blur(rs(b,W//f,H//f),s/f); c=rs(c,W,H); return c[pad:pad+h,pad:pad+w]
    return arr(IB.convolve(buf(a),k),sq)
def pre(a): b=a.copy(); b[...,:3]*=b[...,3:]; return b   # straight -> premultiplied
def rot(a,deg):
    if not deg: return a
    h,w=a.shape[:2]; d=int(np.hypot(h,w))+2; c=np.zeros((d,d,a.shape[2]),np.float32); y,x=(d-h)//2,(d-w)//2; c[y:y+h,x:x+w]=a
    return arr(IB.rotate(buf(c),np.radians(deg)))
def paste(cv,im,cx,cy,op=1,mode='over'):  # im premultiplied rgba, centre cx,cy
    H,W=cv.shape[:2]; h,w=im.shape[:2]; x0,y0=int(cx-w/2),int(cy-h/2)
    X0,Y0,X1,Y1=max(x0,0),max(y0,0),min(x0+w,W),min(y0+h,H)
    if X1<=X0 or Y1<=Y0: return
    s=im[Y0-y0:Y1-y0,X0-x0:X1-x0]*op; d=cv[Y0:Y1,X0:X1]
    if mode=='add': d+=s[...,:3]
    elif mode=='screen': d[:]=1-(1-d)*(1-np.clip(s[...,:3],0,1))
    else: d[:]=d*(1-s[...,3:])+s[...,:3]
def dil(m,r):  # round dilation: many small filled discs, so thin tips stay solid
    r=int(round(r)); H,W=m.shape; o=m
    while r>0:
        k=min(r,3); p=np.pad(o,k); q=o.copy()
        for dy in range(-k,k+1):
            for dx in range(-k,k+1):
                if (dx or dy) and dx*dx+dy*dy<=(k+.3)**2: np.maximum(q,p[k+dy:k+dy+H,k+dx:k+dx+W],out=q)
        o=q; r-=k
    return o
def solid(m,c): return np.dstack([m*c[0],m*c[1],m*c[2],m]).astype(np.float32)
def over(a,b): return b+a*(1-b[...,3:])   # b on top of a, both premult
def pad(im,p): return np.pad(im,((p,p),(p,p),(0,0)))
def sprite(name,h,flip=False,deg=0,outline=0,oc=(1,1,1),o2=0,o2c=(0,0,0),glow=0,gc=(1,1,1),ga=.8,gain=1,sat=1,con=1,crop=None):
    a=rd(f'cut/{name}.png')
    if crop: H=a.shape[0]; a=a[int(crop[0]*H):int(crop[1]*H)]
    r=a[...,:3]*gain; l=r.mean(2,keepdims=True); a[...,:3]=np.clip((np.clip(l+(r-l)*sat,0,9)-.42)*con+.42,0,1)
    a=pre(a); w=a.shape[1]*h/a.shape[0]; a=np.clip(rs(a,w,h),0,1)
    if flip: a=a[:,::-1]
    a=np.clip(rot(a,deg),0,1)
    P=int(outline+o2+glow*3)+4; a=pad(a,P); m=np.clip(a[...,3]*1.6-.5,0,1)
    base=np.zeros_like(a)
    if glow: base=over(base,solid(np.clip(blur(dil(m,outline+o2+glow*.4),glow)*1.3,0,1)*ga,gc))
    if o2: base=over(base,solid(dil(m,outline+o2),o2c))
    if outline: base=over(base,solid(dil(m,outline),oc))
    return over(base,a)
F='/Applications/RobloxStudio.app/Contents/Resources/content/fonts/'
def textmask(t,size,font='LuckiestGuy-Regular.ttf',track=0):
    import subprocess,tempfile
    d=tempfile.mkdtemp(dir='fr')+'/g'; subprocess.run(['../glyph',F+font,str(size),d,t],check=True); ms=[]
    for i,ch in enumerate(t):
        if ch==' ': ms.append(np.zeros((size*2,int(size*.32)),np.float32)); continue
        m=rd(f'{d}{i}.png')[...,0]; xs=np.where(m.max(0)>.2)[0]; ms.append(m[:,xs[0]:xs[-1]+1])
    return ms
def title(t,size,top=(1,.95,.3),bot=(1,.55,.05),edge=(.16,.05,.02),depth=.16,dc=(.62,.2,.02),line=.085,white=.0,font='LuckiestGuy-Regular.ttf',arc=0,jig=3,seed=1,gap=.05,out=None,outc=(1,1,1)):
    """fat cartoon letters: gradient face, highlight, chunky side, thick dark outline"""
    rng=np.random.default_rng(seed); ms=textmask(t,size,font); n=len(ms); g=int(size*gap)
    W=sum(m.shape[1] for m in ms)+g*(n-1); P=int(size*.6); H=size*2+2*P; face=np.zeros((H,W+2*P),np.float32); x=P
    for i,m in enumerate(ms):
        u=(x+m.shape[1]/2-P)/W*2-1; d=u*arc*-1+(rng.uniform(-jig,jig) if jig else 0); q=np.pad(m,int(size*.25)); 
        q=np.clip(arr(IB.rotate(buf(q),np.radians(d)),True),0,1); dy=int(abs(u)**2*arc*size*.012+(rng.uniform(-.02,.02)*size if jig else 0))
        yy,xx=P+dy-int(size*.25),x-int(size*.25); s=face[yy:yy+q.shape[0],xx:xx+q.shape[1]]; s[:]=np.maximum(s,q[:s.shape[0],:s.shape[1]]); x+=m.shape[1]+g
    ys=np.where(face.max(1)>.2)[0]; y0,y1=ys[0],ys[-1]
    D=int(size*depth); side=face.copy()
    for k in range(1,D+1): side[k:]=np.maximum(side[k:],face[:-k])
    L=int(size*line); o=dil(side,L); im=np.zeros(face.shape+(4,),np.float32)
    if out: im=over(im,solid(dil(o,int(size*out)),outc))
    im=over(im,solid(o,edge)); im=over(im,solid(side,dc))
    v=np.clip((np.arange(H)-y0)/(y1-y0),0,1)[:,None,None]; g3=np.array(top)*(1-v)+np.array(bot)*v
    fc=np.broadcast_to(g3,face.shape+(3,)).copy()
    k=max(3,int(size*.035)); hi=np.clip(face-np.pad(face,((k,0),(0,0)))[:-k],0,1)*(np.arange(H)[:,None]<y0+(y1-y0)*.55); lo=np.clip(face-np.pad(face,((0,k),(0,0)))[k:],0,1)
    fc=fc*(1-hi[...,None]*.75)+hi[...,None]*.75; fc*=1-lo[...,None]*.22
    im=over(im,np.dstack([fc*face[...,None],face]).astype(np.float32))
    a=im[...,3]; ys,xs=np.where(a>.02); return im[ys.min():ys.max()+1,xs.min():xs.max()+1]
def rays(W,H,cx,cy,n,c1,c2,twist=0,soft=.08):
    y,x=np.mgrid[0:H,0:W].astype(np.float32); a=np.arctan2(y-cy,x-cx); r=np.hypot(x-cx,y-cy)/W
    s=np.sin((a+twist*r)*n); t=np.clip(s/soft*.5+.5,0,1)[...,None]; return np.array(c1,np.float32)*(1-t)+np.array(c2,np.float32)*t
def radial(W,H,cx,cy,r,p=1.5):
    y,x=np.mgrid[0:H,0:W].astype(np.float32); return np.clip(1-np.hypot(x-cx,y-cy)/r,0,1)**p
def plate(p,W=1920,H=1080,crop=None):
    a=rd(p)[...,:3]; h,w=a.shape[:2]; cw=h*W/H
    if crop: cx,cy,z=crop; cw/=z; ch=h/z; x0=int(np.clip(cx*w-cw/2,0,w-cw)); y0=int(np.clip(cy*h-ch/2,0,h-ch)); a=a[y0:y0+int(ch),x0:x0+int(cw)]
    else: x0=int((w-cw)/2); a=a[:,x0:x0+int(cw)]
    return np.clip(rs(a,W,H),0,1)
def grade(a,sat=1.2,con=1.1,gain=1,tint=(1,1,1)):
    a=a*gain*np.array(tint,np.float32); l=a.mean(2,keepdims=True); a=l+(a-l)*sat; return np.clip((a-.5)*con+.5,0,1)
