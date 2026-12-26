from lib import *
W,H=1920,1080
cv=rays(W,H,960,600,16,(.93,.42,.03),(1,.66,.10)); g=radial(W,H,960,600,1000,1.2)[...,None]; cv=1-(1-cv)*(1-g*np.array([1,.9,.55])*.75)
v=1-radial(W,H,960,560,1400,.6)[...,None]; cv=np.clip(cv*(1-v*np.array([.55,.75,.6])),0,1).astype(np.float32)
o=dict(outline=7,oc=(1,1,1),o2=5,o2c=(.20,.06,.02),sat=1.08)
# the weapons fly out of the egg like a fan
from math import sin,cos,radians
fan=[('w_maul',480,-64,540,1.4),('w_twins',400,-39,540,1.3),('w_katana',560,-14,500,1.35),('w_thornsteel',540,12,500,1.35),('w_wand',500,38,560,1.5),('w_stinger',500,64,560,1.4)]
base={'w_katana':8,'w_maul':5,'w_thornsteel':8,'w_wand':5,'w_stinger':14,'w_twins':0}
for n,h,a,r,k in fan:
    x,y=960+r*sin(radians(a)),720-r*.98*cos(radians(a)); paste(cv,sprite(n,h,deg=a-base[n],gain=k,glow=16,gc=(1,.95,.5),ga=.7,**o),x,y)
paste(cv,sprite('e_gold3',640,gain=1.55,sat=1.15,con=1.05,outline=9,oc=(1,1,1),o2=5,o2c=(.20,.06,.02),glow=50,gc=(1,1,.7),ga=1),960,765)
rng=np.random.default_rng(6)
for i in range(60):
    a=rng.uniform(0,2*np.pi); r=rng.uniform(380,1000); s=radial(60,60,30,30,rng.uniform(6,20),1)[...,None]; paste(cv,np.dstack([s*np.array([1,.95,.6]),s]).astype(np.float32),960+r*np.cos(a),600+r*.6*np.sin(a),.9,'add')
paste(cv,sprite('h_cheer',560,deg=4,outline=9,oc=(1,1,1),o2=5,o2c=(.08,.05,.12),glow=22,gc=(1,1,.7),ga=.8,gain=1.5,sat=1.08),300,800)
paste(cv,title('HATCH!',225,top=(1,1,1),bot=(1,.86,.25),edge=(.24,.05,.02),dc=(.78,.22,.03),arc=5,out=.035),1430,905)
wr('th/5.png',cv)
