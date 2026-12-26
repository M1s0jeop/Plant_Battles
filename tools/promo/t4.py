from lib import *
W,H=1920,1080
p=plate('fr/n_hole2.png',crop=(.5,.42,1.06))
cv=grade(p,1.45,1.3,.92)
g=radial(W,H,905,90,1050,1.5)[...,None]; s=rays(W,H,905,60,14,(0,0,0),(.9,.5,1),twist=0,soft=.6)*radial(W,H,905,60,1400,1)[...,None]*.35
yy,xx=np.mgrid[0:H,0:W].astype(np.float32); hole=np.clip((np.hypot(xx-905,(yy-70))-215)/40,0,1)[...,None]; cv=np.clip(1-(1-cv)*(1-s*hole)*(1-g*np.array([.45,.1,.7])*.4*hole),0,1)
v=1-radial(W,H,960,480,1400,.55)[...,None]; cv=np.clip(cv*(1-v*.55),0,1)
paste(cv,sprite('mal_event',820,outline=6,oc=(1,.7,1),glow=34,gc=(.8,.15,1),ga=1,gain=1.4,sat=1.1),905,545)
paste(cv,sprite('h_scream',800,flip=True,outline=9,oc=(1,1,1),o2=5,o2c=(.1,.03,.2),glow=26,gc=(1,.8,1),ga=.8,gain=1.5,sat=1.08,deg=5),1480,680)
paste(cv,title('ESCAPE!',235,top=(1,1,1),bot=(1,.55,1),edge=(.13,.01,.25),dc=(.55,.08,.75),arc=5,out=.03),550,810)
wr('th/4.png',cv)
