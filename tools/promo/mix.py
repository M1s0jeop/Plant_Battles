import wave,numpy as np
from cuts import C,B
sr=48000; N=int(29.9*sr); out=np.zeros((N,2),np.float32); rng=np.random.default_rng(1)
def lp(x,fc): # smooth spectral low-pass
    X=np.fft.rfft(x,axis=0); f=np.fft.rfftfreq(len(x),1/sr); return np.fft.irfft(X/(1+(f/fc)**4)[:,None]**.5,len(x),axis=0).astype(np.float32)
def hp(x,fc):
    X=np.fft.rfft(x,axis=0); f=np.fft.rfftfreq(len(x),1/sr); return np.fft.irfft(X*((f/fc)**4/(1+(f/fc)**4))[:,None]**.5,len(x),axis=0).astype(np.float32)
def add(x,t,g=1):
    i=int(t*sr); 
    if i<0: x=x[-i:]; i=0
    n=min(len(x),N-i)
    if n>0: out[i:i+n]+=x[:n]*g
song=np.load('song.npy')[:N].copy(); song=np.pad(song,((0,max(0,N-len(song))),(0,0)))
# the opening sounds far away and opens up on the third bar
d=lp(song[:int(4*sr)],420); t=np.arange(len(d))/sr; w=np.clip((t-1.2)/(2*B-1.2),0,1)[:,None]**2; song[:len(d)]=d*1.25*(1-w)+song[:len(d)]*w
duck=np.ones(N,np.float32)
def dip(t,a,l):
    i=int(t*sr); n=min(int(l*sr),N-i); duck[i:i+n]=np.minimum(duck[i:i+n],1-a*(1-np.arange(n)/n))
def st(m,p=0): return np.stack([m*(1-max(p,0)),m*(1+min(p,0))],1).astype(np.float32)
def boom(l=1.6,f0=95,f1=34,g=1):
    t=np.arange(int(l*sr))/sr; ph=2*np.pi*np.cumsum(f1+(f0-f1)*np.exp(-t*9))/sr; s=np.sin(ph)*np.exp(-t*2.6); s=np.tanh(s*1.8)*.8
    n=lp(rng.standard_normal((len(t),2)),900)*np.exp(-t*7)[:,None]*1.6; c=hp(rng.standard_normal((len(t),2)),2500)*np.exp(-t*30)[:,None]*.25
    return (st(s)+n+c)*g
def whoosh(l=.42,p=0,hi=2600):
    t=np.linspace(0,1,int(l*sr)); e=np.sin(np.pi*t**1.8)**2; n=rng.standard_normal((len(t),2)); return ((lp(hp(n,300),hi)*e[:,None])*np.array([1-max(p,0)*.7,1+min(p,0)*.7])).astype(np.float32)
def riser(l=1.5):
    t=np.linspace(0,1,int(l*sr)); n=hp(rng.standard_normal((len(t),2)),1200)*(t**2.6)[:,None]*.35; ph=2*np.pi*np.cumsum(120*2**(t*2.6))/sr; s=(np.sin(ph)+.5*np.sin(ph*1.5))*t**2*.18; return (n+st(s)).astype(np.float32)
def pop(f=520):
    t=np.arange(int(.12*sr))/sr; return st(np.sin(2*np.pi*np.cumsum(f*(1+t*9))/sr)*np.exp(-t*38))
for b in [3,4,5,5.25,6.5,7,7.5,8,8.5,9,9.5,10,10.5,12.5,13,13.5,15,16.5]: add(whoosh(p=rng.uniform(-1,1)),b*B-.24,.30)
for b,g in ((2,.35),(3.5,.35),(4.5,.4),(5.5,.3),(6,.85),(11,.9),(11.5,.75),(12,.5),(14,.9),(14.5,.6),(16,1),(17,1),(18,.95),(19,1)): add(boom(),b*B-.004,.62*g); dip(b*B,.35*g,.45)
for b,l in ((6,1.0),(11,1.5),(14,.75),(16,1.4),(17,.7)): add(riser(l),b*B-l,.55)
for k,b in enumerate(np.arange(2.05,2.95,.125)): add(pop(380*2**(rng.integers(0,8)/12)),b*B,.13)
for t,g in ((.10,.35),(.377,.5)): add(boom(.6,140,60),18*B+t+.17,g*.7)
# real game sound under the boss shots
def wav(f): w=wave.open(f'raw/{f}.wav'); return np.frombuffer(w.readframes(w.getnframes()),'<i2').reshape(-1,2).astype(np.float32)/32768
R={}
for f,t0,b0,b1,s,n in C:
    if n in('malakor','colossus','stars','glacier','rifts','swing','hole','zero','slayv','blastv','lotus','slayi','pack','hatch','hall','cannon','beam','slam','trap','maul','wand'):
        x=R.setdefault(f,wav(f)); l=(b1-b0)*B+.12; i=int(t0*sr); y=x[i:i+int(l*sr)].copy(); r=np.sqrt((y**2).mean())
        if r<1e-4: print('silent',n); continue
        y*=min((.05 if b0<9 else .085)/r,3); e=int(.02*sr); y[:e]*=np.linspace(0,1,e)[:,None]; e=int(.14*sr); y[-e:]*=np.linspace(1,0,e)[:,None]; add(y,b0*B,.8); print(n,round(float(r),3),end=' ')
out+=song*duck[:,None]*.95
out[:int(.05*sr)]*=np.linspace(0,1,int(.05*sr))[:,None]; e=int(.35*sr); out[-e:]*=np.linspace(1,0,e)[:,None]
pk=abs(out).max(); out*=1.05/ pk if pk>1.6 else 1; out=np.tanh(out*1.05)/np.tanh(1.05)*.0+np.where(abs(out)<.7,out,np.sign(out)*(.7+.27*np.tanh((abs(out)-.7)/.27)))
print('\npeak before',pk,'after',abs(out).max(),'rms',np.sqrt((out**2).mean()))
w=wave.open('mix.wav','wb'); w.setnchannels(2); w.setsampwidth(2); w.setframerate(sr); w.writeframes((out*32767).astype('<i2').tobytes()); w.close()
print(' '.join(f'{np.sqrt((out[i:i+sr//2]**2).mean())*100:.0f}' for i in range(0,N-sr//2,sr//2)))
