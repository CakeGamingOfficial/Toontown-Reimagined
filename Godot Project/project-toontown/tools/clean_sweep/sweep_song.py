"""Writes the music and the sounds of The Clean Sweep: "Spick and Spanish", a fussy tango for a bassoon, a harpsichord and two brooms, and the faster one for Spring Cleaning.
blender -b --python sweep_song.py -- <folder for the .wav files>     Blender is only here for its numpy. ffmpeg makes the .ogg files of them."""
import os,sys
src=open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','cog_nation_music','city_march.py'),encoding='utf-8').read().split('# ---- the tune')[0]
def song(bpm,name,late):
    G={}; exec(src.replace('BPM=116.0','BPM=%.1f'%bpm).replace('BARS=32','BARS=24'),G); g=type('g',(),G); S=G['BEAT']/G['SR']; np=G['np']; P=G['Part']()
    Dm,Gm,A7,Bb,E7,F,C7=(38,(62,65,69)),(43,(62,67,70)),(45,(61,64,67)),(46,(62,65,70)),(40,(62,64,68)),(41,(60,65,69)),(36,(60,64,70))
    CH=[Dm,Dm,A7,A7,A7,A7,Dm,Dm, Gm,Gm,Dm,Dm,E7,E7,A7,A7, Dm,Dm,A7,A7,Gm,Dm,A7,Dm]
    A=[(69,.75),(68,.25),(69,.5),(74,.5),(77,1),(76,.5),(74,.5), (73,.5),(74,.5),(69,2),(None,1), (69,.75),(68,.25),(69,.5),(73,.5),(76,1),(74,.5),(73,.5), (70,.5),(69,.5),(67,2),(None,1), (67,.75),(66,.25),(67,.5),(73,.5),(76,1),(79,.5),(76,.5), (77,.5),(76,.5),(73,1),(70,.5),(69,.5),(67,1), (65,.5),(69,.5),(74,.5),(77,.5),(76,.5),(74,.5),(73,.5),(76,.5), (74,1),(69,.5),(65,.5),(62,2)]
    B=[(79,1.5),(77,.5),(74,1),(70,1), (74,.5),(75,.5),(74,.5),(70,.5),(67,2), (77,1.5),(76,.5),(74,1),(69,1), (73,.5),(74,.5),(73,.5),(74,.5),(69,2), (80,1),(76,.5),(74,.5),(71,1),(74,1), (76,.5),(75,.5),(76,.5),(80,.5),(83,2), (81,.5),(79,.5),(77,.5),(76,.5),(73,1),(70,1), (69,.5),(None,.5),(69,.5),(None,.5),(69,1),(None,1)]
    E_=A[:16]+[(67,.5),(70,.5),(74,1),(79,1),(77,.5),(74,.5), (77,.75),(76,.25),(74,.5),(69,.5),(65,1),(69,1), (73,.5),(76,.5),(79,.5),(82,.5),(81,.5),(79,.5),(76,.5),(73,.5), (74,1),(69,.5),(None,.5),(62,1),(None,1)]
    def swish(d,v):                         # a broom, there and back
        n=int(d*g.SR); w=g.noise(d,1400,9000,.6)*np.sin(np.pi*np.arange(n)/n)**1.5; return w*.30*v
    def squeak():
        n=int(.13*g.SR); t=np.arange(n)/g.SR; f=1500+900*np.sin(np.pi*t/.13); return np.sin(2*np.pi*np.cumsum(f)/g.SR)*g.env(n,.01,.05)*.10
    for bar,(root,ch) in enumerate(CH):
        b=bar*4; fifth=root+7 if root<42 else root-5
        for q,m,v in((0,root,1.1),(1.5,root,.8),(2,fifth,.95),(3,root,.8),(3.5,root+1 if late else root,.6)): P.put(g.tuba(m,S*.4),b+q,-.1,v)
        P.put(swish(S*.95,1.0),b,-.55); P.put(swish(S*.95,.8),b+1,.55); P.put(swish(S*.95,1.0),b+2,-.55); P.put(swish(S*.95,.8),b+3,.55)
        for q in(1,1.5,3): [P.put(g.harpsi(m,.3),b+q,.35-.15*i,.42) for i,m in enumerate(ch)]
        P.put(g.kick(),b,0,.55); P.put(g.kick(),b+1.5,0,.35); P.put(g.kick(),b+2,0,.5); P.put(g.snare(.5),b+3,.15,.5); P.put(g.snare(.3),b+3.5,.15,.45)
        if late: [P.put(g.snare(.28),b+q,.2,.5) for q in(.5,1.5,2.5)]; [P.put(g.kick(),b+q,0,.45) for q in(1,3)]; [P.put(g.knock(),b+q,-.4,.5) for q in(.5,2.5)]
        if bar%4==3: P.put(squeak(),b+3.0,.5,1.2); P.put(squeak(),b+3.5,.5,1.2)
        if bar%8==7: [P.put(g.clank(),b+2.5+i*.25,.5-.3*i,.6) for i in range(3)]
    f1,f2=(g.reed,g.brass) if not late else (g.brass,g.reed)
    P.line(f1,A,0,.05,1.25); P.line(f2,B,32,.1,.95); P.line(g.horn,B,32,-.3,.7,up=-12); P.line(f1,E_,64,.05,1.2); P.line(g.pluck,E_,64,-.4,.9,up=12 if late else 0)
    if late: P.line(g.pluck,A,0,-.4,.9,up=12)
    P.done(name,.20,.82)
song(122,'sweep',False); song(154,'sweep_late',True)
# ---- the sounds
G={}; exec(src,G); np=G['np']; SR=G['SR']; noise=G['noise']; env=G['env']
def out(name,w):
    f=G['wave'].open(open(G['OUT']+'/%s.wav'%name,'wb'),'wb'); f.setnchannels(1); f.setsampwidth(2); f.setframerate(SR); f.writeframes((np.clip(w/np.abs(w).max()*.85,-1,1)*32000).astype('<i2').tobytes()); f.close()
def voice(f,d,form,br=.25):                 # somebody's nose and mouth
    n=int(d*SR); t=np.arange(n)/SR; ph=2*np.pi*np.cumsum(f(t))/SR; w=sum(np.sin(k*ph)*sum(a*np.exp(-((k*150-c)/q)**2) for c,q,a in form) for k in range(1,22)); return w+br*noise(d,400,5000,.2)*np.abs(w).max()
AH=((760,220,1),(1250,260,.6),(2600,400,.25)); OO=((360,160,1),(820,200,.4),(2300,400,.12))
a1=voice(lambda t:150+90*t/.45,.45,AH,.5); a1*=env(len(a1),.25,.05)*.35; a2=voice(lambda t:185+170*t/.5,.5,AH,.5); a2*=env(len(a2),.3,.04)*.5; gap=np.zeros(int(.16*SR)); ch=noise(.16,1800,11000,6)*1.5; oo=voice(lambda t:300*np.exp(-t*1.6),.85,OO,.9); oo*=env(len(oo),.008,.55)*1.15; bl=noise(1.1,200,7000,3.2)*.75; m=max(len(oo),len(bl)); z=np.zeros(m); z[:len(oo)]+=oo; z[:len(bl)]+=bl
out('sweep_achoo',np.concatenate([a1,np.zeros(int(.1*SR)),a2,gap,ch,z]))
n=int(.8*SR); w=noise(.8,900,9000,.4)*np.sin(np.pi*np.arange(n)/n)**1.3; out('sweep_swish',w)
d=3.2; n=int(d*SR); t=np.arange(n)/SR; r=np.clip(t/.9,0,1); f=90+230*r; ph=2*np.pi*np.cumsum(f)/SR; out('sweep_vacuum',(sum(np.sin(k*ph)/k for k in range(1,9))*.5+noise(d,300,6000,.05)*.9*r)*env(n,.1,.8))
d=1.5; n=int(d*SR); t=np.arange(n)/SR; f=900+500*t+60*np.sin(2*np.pi*23*t); out('sweep_slide',(np.sin(2*np.pi*np.cumsum(f)/SR)*.6+noise(d,2000,9000,.6)*.5)*env(n,.05,.6))
n=int(.55*SR); t=np.arange(n)/SR; f=170-70*t+14*np.sin(2*np.pi*27*t); w=np.sign(np.sin(2*np.pi*np.cumsum(f)/SR))*.5+np.sin(2*np.pi*np.cumsum(f)/SR); out('sweep_cushion',w*(.6+.4*np.sign(np.sin(2*np.pi*31*t)))*env(n,.02,.15))
def pop(f0,d=.12): n=int(d*SR); t=np.arange(n)/SR; return np.sin(2*np.pi*(f0*t+f0*2.4*t*t))*np.exp(-t*26)
w=np.zeros(int(2.0*SR)); rr=np.random.RandomState(4)
for k in range(15): at=int((.06+.11*k+.03*rr.rand())*SR); cl=noise(.35,500,6000,14)*.5; n=len(cl); q=np.arange(n)/SR; fr=rr.choice([520,640,770,910]); cl=cl+(np.sin(2*np.pi*fr*q)+.6*np.sin(2*np.pi*fr*2.76*q))*np.exp(-q*12)*.5; w[at:at+n]+=cl[:max(0,len(w)-at)]*(.6+.4*rr.rand())
out('sweep_buckets',w)
