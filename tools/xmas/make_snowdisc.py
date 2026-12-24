# The snow and frost that lies under the Christmas vines: round with a ragged edge and crystal arms. Plain Python, writes a PNG.
import math, random, struct, sys, zlib
N=512; R=random.Random(12)
def clamp(v): return 0 if v<0 else 1 if v>1 else v
arms=[0.0]*(N*N)
def line(x0,y0,x1,y1,w):
    dx,dy=x1-x0,y1-y0; L=dx*dx+dy*dy or 1; m=w/2+1.2
    for y in range(max(0,int(min(y0,y1)-m)),min(N,int(max(y0,y1)+m)+1)):
        for x in range(max(0,int(min(x0,x1)-m)),min(N,int(max(x0,x1)+m)+1)):
            t=clamp(((x-x0)*dx+(y-y0)*dy)/L)
            v=clamp(w*(1-0.6*t)/2+0.7-math.hypot(x-x0-dx*t,y-y0-dy*t))
            if v>arms[y*N+x]: arms[y*N+x]=v
def arm(px,py,a,ln,w,depth):
    ex,ey=px+math.cos(a)*ln,py+math.sin(a)*ln
    line(px,py,ex,ey,max(1.3,w))
    if not depth: return
    n=6 if depth==2 else 4
    for i in range(1,n):
        t=i/n
        for s in (-1,1): arm(px+(ex-px)*t,py+(ey-py)*t,a+s*1.05,ln*(1-t)*0.5*R.uniform(.8,1.15),w*0.6,depth-1)
for i in range(9): arm(N/2,N/2,i*2*math.pi/9+R.uniform(-.09,.09),N*0.47*R.uniform(.84,1),5,2)
waves=[(k,R.uniform(.012,.03),R.uniform(0,6.28)) for k in (3,5,7,11,17,23)]
rows=[]
for y in range(N):
    row=bytearray([0])
    for x in range(N):
        u,v=(x+.5)/N*2-1,(y+.5)/N*2-1
        r,a=math.hypot(u,v),math.atan2(v,u)
        b=clamp((0.80+sum(h*math.sin(k*a+p) for k,h,p in waves)-r)/0.10); b=b*b*(3-2*b)
        c=arms[y*N+x]*clamp((1-r)/0.06)
        al=clamp(b*(0.42+0.16*r)+c*0.62)
        row+=bytes([int(255-26*b*(1-c)),int(255-10*b*(1-c)),255,int(al*255)])
    rows.append(bytes(row))
def chunk(t,d): return struct.pack(">I",len(d))+t+d+struct.pack(">I",zlib.crc32(t+d))
open(sys.argv[1],"wb").write(b"\x89PNG\r\n\x1a\n"+chunk(b"IHDR",struct.pack(">IIBBBBB",N,N,8,6,0,0,0))+chunk(b"IDAT",zlib.compress(b"".join(rows),9))+chunk(b"IEND",b""))
