"""Tiny cartoon drawing kit: flat colours + thickness, light from the top left,
cast shadows and a slight hand-drawn wobble. Icons are drawn on a 512 canvas."""
import math, re
from contextlib import contextmanager

INK, OUT, INN = "#171a26", 44, 15
W="#ffffff"; RED="#ff4638"; G="#4fd13a"; Y="#ffd02e"; B="#cb8246"; SKY="#62c0ff"; CR="#fff0cf"
PUR="#c95cf5"; PK="#ff6d8c"; ROSE="#ff3d68"; POM="#f5305a"; STEEL="#d5e3f7"; LIME="#8be02f"; GD="#2f9e38"
DK={RED:"#c41f3e",G:"#249238",Y:"#f2901c",B:"#8d4e2f",W:"#bccbee",SKY:"#2a7be0",CR:"#f0cd90","#fff0a0":"#f5b638","#f7a51b":"#dd7a1c","#ffb01f":"#e0761a",PUR:"#8429c4",
    PK:"#dc2c5c",ROSE:"#b8164f",POM:"#ad1346",STEEL:"#8ba6d0",LIME:"#4fae22",GD:"#17693a"}
parts=[]; ctm=[(1,0,0,1,0,0)]; seed=[0.0]

def rgb(c): return [int(c[i:i+2],16) for i in (1,3,5)]
def mix(a,b,k): return "#"+"".join(f"{round(x+(y-x)*k):02x}" for x,y in zip(rgb(a),rgb(b)))
def dk(c): return DK.get(c) or mix(c,"#3a1048",.38)
def lt(c,k=.5): return mix(c,W,k)

def mul(m,n):
    a,b,c,d,e,f=m; A,B_,C,D_,E_,F=n
    return (a*A+c*B_,b*A+d*B_,a*C+c*D_,b*C+d*D_,a*E_+c*F+e,b*E_+d*F+f)
def mat(x,y,ang=0,sx=1,sy=None,ox=0,oy=0):
    sy=sx if sy is None else sy; r=math.radians(ang); c,s=math.cos(r),math.sin(r)
    m=(c*sx,s*sx,-s*sy,c*sy,x,y)
    return mul(m,(1,0,0,1,-ox,-oy))
@contextmanager
def at(x,y,s=1,ang=0,sy=None):
    """Draw a whole 512 icon centred on x,y at another size/angle."""
    ctm.append(mul(ctm[-1],mat(x,y,ang,s,sy,256,256)))
    try: yield
    finally: ctm.pop()
def scale(): a,b,c,d,_,_=ctm[-1]; return math.sqrt(abs(a*d-b*c))
def inkw(w=INN): return w*(.5+.5*min(1,scale()))

def wob(x,y,k=1):
    s=seed[0]
    return (x+k*(5*math.sin(x/88+y/131+s)+3.2*math.sin(y/47+s*2.3)), y+k*(5*math.sin(y/93-x/120+s*1.7)+3.2*math.sin(x/51+s*3.1)))

def flat(d,t=None,raw=False):
    """path string -> list of closed/open point lists, transformed + wobbled"""
    m=mul(ctm[-1],mat(*t)) if t else ctm[-1]
    tok=re.findall(r"[MLHVCQZ]|-?[\d.]+(?:e-?\d+)?",d); i=0; subs=[]; cur=None; x=y=0; cmd=None
    def line(x0,y0,x1,y1):
        n=max(1,int(math.hypot(x1-x0,y1-y0)*max(.3,scale())/12))
        for k in range(1,n+1): cur.append((x0+(x1-x0)*k/n,y0+(y1-y0)*k/n))
    def num(n):
        nonlocal i; v=[float(q) for q in tok[i:i+n]]; i+=n; return v
    while i<len(tok):
        if tok[i].isalpha(): cmd=tok[i]; i+=1
        if cmd=="Z":
            if cur and cur[0]!=cur[-1]: line(*cur[-1],*cur[0])
            x,y=cur[0]; continue
        if cmd=="M": x,y=num(2); cur=[(x,y)]; subs.append(cur); cmd="L"; continue
        if cmd=="L": a,b=num(2); line(x,y,a,b); x,y=a,b
        elif cmd=="H": a,=num(1); line(x,y,a,y); x=a
        elif cmd=="V": b,=num(1); line(x,y,x,b); y=b
        elif cmd=="Q":
            a,b,c,e=num(4)
            for k in range(1,15):
                u=k/14; cur.append(((1-u)**2*x+2*u*(1-u)*a+u*u*c,(1-u)**2*y+2*u*(1-u)*b+u*u*e))
            x,y=c,e
        elif cmd=="C":
            a,b,c,e,p,q=num(6)
            for k in range(1,19):
                u=k/18; v=1-u
                cur.append((v**3*x+3*u*v*v*a+3*u*u*v*c+u**3*p, v**3*y+3*u*v*v*b+3*u*u*v*e+u**3*q))
            x,y=p,q
    A,B_,C,D_,E_,F=m
    w=(lambda x,y:(x,y)) if raw else wob
    return [[w(A*px+C*py+E_,B_*px+D_*py+F) for px,py in s] for s in subs]

def sv(subs,dx=0,dy=0,close=True):
    return " ".join("M"+" ".join(f"{x+dx:.1f},{y+dy:.1f}" for x,y in s)+("Z" if close else "") for s in subs)
def E(cx,cy,rx,ry=None):
    ry=ry or rx; k=.5523
    return (f"M{cx-rx},{cy} C{cx-rx},{cy-ry*k} {cx-rx*k},{cy-ry} {cx},{cy-ry} C{cx+rx*k},{cy-ry} {cx+rx},{cy-ry*k} {cx+rx},{cy} "
            f"C{cx+rx},{cy+ry*k} {cx+rx*k},{cy+ry} {cx},{cy+ry} C{cx-rx*k},{cy+ry} {cx-rx},{cy+ry*k} {cx-rx},{cy} Z")
def R(x,y,w,h,r):
    return (f"M{x+r},{y} H{x+w-r} Q{x+w},{y} {x+w},{y+r} V{y+h-r} Q{x+w},{y+h} {x+w-r},{y+h} "
            f"H{x+r} Q{x},{y+h} {x},{y+h-r} V{y+r} Q{x},{y} {x+r},{y} Z")
def P(*pts): return "M"+" L".join(f"{x:.1f},{y:.1f}" for x,y in pts)+" Z"
def star(cx,cy,r,k=.5,n=5,rot=-90):
    return P(*[(cx+math.cos(math.radians(rot+i*180/n))*(r if i%2==0 else r*k),cy+math.sin(math.radians(rot+i*180/n))*(r if i%2==0 else r*k)) for i in range(2*n)])

def _ink(p,st=OUT):
    return f'<path d="{sv(p)}" fill="{INK}" stroke="{INK}" stroke-width="{st}" stroke-linejoin="round" fill-rule="evenodd"/>' \
           f'<path d="{sv(p,4,7)}" fill="{INK}" stroke="{INK}" stroke-width="{st}" stroke-linejoin="round" fill-rule="evenodd"/>'
_id=[0]
def S(d,fill,*over,t=None,inn=INN,shade=1,cast=True,dark=None,back=True):
    """Solid shape with automatic shadow side, rim light and cast shadow."""
    p=flat(d,t); _id[0]+=1; c=f"c{_id[0]}"
    xs=[q[0] for s in p for q in s]; ys=[q[1] for s in p for q in s]
    sz=min(max(xs)-min(xs),max(ys)-min(ys)); dark=dark or dk(fill); body=sv(p)
    big="M-900,-900 L1500,-900 L1500,1500 L-900,1500Z "
    f=""
    if cast: k=min(1,.35+sz/260); f+=f'<path d="{sv(p,9*k,17*k)}" fill="{INK}" stroke="{INK}" stroke-width="{inkw()}" fill-opacity=".34" stroke-opacity=".34" stroke-linejoin="round" fill-rule="evenodd"/>'
    f+=f'<clipPath id="{c}"><path d="{body}" clip-rule="evenodd"/></clipPath><path d="{body}" fill="{fill}" fill-rule="evenodd"/><g clip-path="url(#{c})">'
    f+="".join(f'<path d="{sv(flat(o,t))}" fill="{col}" fill-rule="evenodd"/>' for o,col in over)
    if shade:
        q=sz*.15*shade
        f+=f'<path d="{big}{sv(p,-q*.85,-q)}" fill="{dark}" fill-opacity="{.62 if over else 1}" fill-rule="evenodd"/>'
        if sz>110: f+=f'<path d="{big}{sv(p,-sz*.035-5,-sz*.04-6)}" fill="{mix(dark,fill,.45)}" fill-opacity="{.5 if over else 1}" fill-rule="evenodd"/>'
        r=INN*.5+sz*.035
        f+=f'<path d="{big}{sv(p,r*.8,r)}" fill="{lt(fill,.55)}" fill-opacity=".8" fill-rule="evenodd"/>'
    f+="</g>"
    if inn: f+=f'<path d="{body}" fill="none" stroke="{INK}" stroke-width="{inkw(inn):.1f}" stroke-linejoin="round"/>'
    parts.append((_ink(p) if back else "",f)); return p

def X(d,dx,dy,fill,*over,side=None,t=None,face=True,**kw):
    """Solid shape with thickness: sides are shaded by the way they face."""
    p=flat(d,t); q=flat(d,t,True); side=side or fill; b=f1=f2=""; dx*=scale(); dy*=scale()
    for s,u in zip(p,q):
        area=sum(a[0]*c[1]-c[0]*a[1] for a,c in zip(s,s[1:]+s[:1])); sg=1 if area>0 else -1
        if s is not p[0]: sg=1 if area>0 else -1; sg=-sg
        for a,c,a0,c0 in zip(s,s[1:],u,u[1:]):
            ex,ey=c0[0]-a0[0],c0[1]-a0[1]; ln=math.hypot(ex,ey) or 1; nx,ny=sg*ey/ln,-sg*ex/ln
            if nx*dx+ny*dy<=0: continue
            l=-.6*nx-.8*ny; col=lt(side,.3) if l>.45 else side if l>-.05 else dk(side) if l>-.8 else mix(dk(side),INK,.2)
            z=sv([[a,c,(c[0]+dx,c[1]+dy),(a[0]+dx,a[1]+dy)]])
            b+=f'<path d="{z}" fill="{INK}" stroke="{INK}" stroke-width="{OUT}" stroke-linejoin="round"/>'
            f1+=f'<path d="{z}" fill="{INK}" stroke="{INK}" stroke-width="{inkw():.1f}" stroke-linejoin="round"/>'
            f2+=f'<path d="{z}" fill="{col}" stroke="{col}" stroke-width="1.5"/>'
    parts.append((b,f1+f2))
    if face: S(d,fill,*over,t=t,cast=False,**kw)

def L(d,w,col,t=None,cast=True,hi=True,dark=None):
    """Round tube / cord."""
    w=w*scale() if scale()<1 else w
    p=flat(d,t); a='fill="none" stroke-linecap="round" stroke-linejoin="round"'
    def st(c,ww,dx=0,dy=0,o=1): return f'<path d="{sv(p,dx,dy,False)}" {a} stroke="{c}" stroke-width="{max(1,ww):.1f}" stroke-opacity="{o}"/>'
    k=inkw(); f=(st(INK,w+k*.4,7,13,.34) if cast else "")+st(INK,w+k*.5)+st(dark or dk(col),w-k*.5)
    f+=st(col,w*.66-k*.25,-w*.09,-w*.11)
    if hi and w>20: f+=st(lt(col,.6),w*.13,-w*.2,-w*.23)
    parts.append((st(INK,w+OUT-6)+st(INK,w+OUT-6,4,7),f))

def D(d,fill,t=None,o=1):
    parts.append(("",f'<path d="{sv(flat(d,t))}" fill="{fill}" fill-opacity="{o}" fill-rule="evenodd"/>'))
def K(d,w=INN,col=INK,t=None,o=1):
    parts.append(("",f'<path d="{sv(flat(d,t),close=False)}" fill="none" stroke="{col}" stroke-opacity="{o}" stroke-width="{inkw(w):.1f}" stroke-linecap="round" stroke-linejoin="round"/>'))
def cloud(cs,col,dark=None):
    """Puffy cloud out of circles (x,y,r)."""
    dark=dark or dk(col)
    p=[flat(E(x,y,r)) for x,y,r in cs]; q=[flat(E(x-r*.12,y-r*.15,r*.8)) for x,y,r in cs]; h=[flat(E(x-r*.36,y-r*.42,r*.27,r*.2)) for x,y,r in cs if r*scale()>34]
    f="".join(f'<path d="{sv(a,8,15)}" fill="{INK}" fill-opacity=".3"/>' for a in p)
    f+="".join(f'<path d="{sv(a)}" fill="{INK}" stroke="{INK}" stroke-width="{inkw():.1f}"/>' for a in p)
    f+="".join(f'<path d="{sv(a)}" fill="{dark}"/>' for a in p)+"".join(f'<path d="{sv(a)}" fill="{col}"/>' for a in q)
    f+="".join(f'<path d="{sv(a)}" fill="{lt(col,.6)}"/>' for a in h)
    parts.append(("".join(_ink(a) for a in p),f))
def shine(x,y,rx,ry,ang=0,col=W,o=.75): D(E(0,0,rx,ry),col,(x,y,ang),o)

def leaf(x,y,ln,w,ang,col=G):
    S(f"M0,0 C{ln*.12},{-w} {ln*.7},{-w*1.05} {ln},{-w*.1} C{ln*.75},{w*.95} {ln*.2},{w*.95} 0,0 Z",col,
      (f"M0,0 Q{ln*.5},{-w*.25} {ln},{-w*.1} V{w*2} H0 Z",dk(col)),t=(x,y,ang),shade=.5)

def build(fn,sd):
    parts.clear(); seed[0]=sd; fn()
    body="".join(b for b,_ in parts)+"".join(f for _,f in parts)
    box=[]
    for b,_ in parts:
        for tag in re.findall(r"<path[^>]*>",b):
            h=float(re.search(r'stroke-width="([\d.]+)"',tag)[1])/2; q=re.findall(r"(-?[\d.]+),(-?[\d.]+)",tag.split('d="',1)[1].split('"')[0])
            X_=[float(i[0]) for i in q]; Y_=[float(i[1]) for i in q]; box.append((min(X_)-h,min(Y_)-h,max(X_)+h,max(Y_)+h))
    x0,y0=min(i[0] for i in box),min(i[1] for i in box); x1,y1=max(i[2] for i in box),max(i[3] for i in box)
    s=min(1.2,504/max(x1-x0,y1-y0)); tx=256-s*(x0+x1)/2; ty=256-s*(y0+y1)/2
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="512" height="512" viewBox="0 0 512 512"><g transform="translate({tx:.1f},{ty:.1f}) scale({s:.3f})">{body}</g></svg>'
