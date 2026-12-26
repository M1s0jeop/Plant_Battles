from lib import *
W,H=1920,1080
p=plate('fr/n_ice.png',crop=(.5,.45,1.0)); cv=grade(blur(p,2.6),1.2,1.15,.62)
s=rays(W,H,960,360,16,(0,0,0),(.45,.85,1),soft=.25)*radial(W,H,960,360,1500,.9)[...,None]*.32; cv=np.clip(1-(1-cv)*(1-s),0,1)
g=radial(W,H,960,420,900,1.2)[...,None]; cv=np.clip(1-(1-cv)*(1-g*np.array([.2,.7,1])*.45),0,1)
paste(cv,sprite('col_leap',1290,outline=8,oc=(.85,1,1),glow=36,gc=(.05,.7,1),ga=.95,gain=1.0,sat=1.1,con=1.3,deg=-3),1340,600)
rng=np.random.default_rng(2)
for i in range(26): # flying shards, bigger and blurrier near the edge
    a=rng.uniform(0,2*np.pi); r=rng.uniform(.62,1.15); px,py=960+np.cos(a)*1000*r,470+np.sin(a)*640*r; l=rng.uniform(40,120)*r; w=l*.32
    yy,xx=np.mgrid[0:200,0:200].astype(np.float32); u,v=(xx-100)/90,(yy-100)/30; k=np.clip((1-abs(u)-abs(v))*12,0,1); sh=np.where(v+u*.2<0,1,.62)
    im=np.dstack([k*sh*.62,k*sh*.93,k*np.minimum(sh*1.15,1),k]).astype(np.float32); im=np.clip(rot(rs(im,l*2,l*2*.9),-np.degrees(a)),0,1); paste(cv,blur(im,2 if r>.95 else .8),px,py,.95)
v=1-radial(W,H,960,500,1400,.55)[...,None]; cv[:]=np.clip(cv*(1-v*.7),0,1)
paste(cv,sprite('h_scream',720,outline=9,oc=(1,1,1),o2=5,o2c=(.03,.06,.2),glow=26,gc=(1,.95,.5),ga=.75,gain=1.5,sat=1.08,deg=-4),520,745)
paste(cv,title('RUN!',315,top=(1,.95,.3),bot=(1,.38,.04),edge=(.22,.02,.02),dc=(.62,.05,.02),arc=6,out=.03),470,215)
wr('th/3.png',cv)
