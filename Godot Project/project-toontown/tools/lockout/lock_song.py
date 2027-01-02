"""Writes the music and the sounds of The Lockout: "Ninety-Nine Keys", a sneaky waltz-footed march for a pizzicato bass, a music box and a lot of padlocks, and the faster one for Dead Bolt.
blender -b --python lock_song.py -- <folder for the .wav files>     Blender is only here for its numpy. ffmpeg makes the .ogg files of them."""
import os,sys
src=open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','cog_nation_music','city_march.py'),encoding='utf-8').read().split('# ---- the tune')[0]
def song(bpm,name,late):
    G={}; exec(src.replace('BPM=116.0','BPM=%.1f'%bpm).replace('BARS=32','BARS=24'),G); g=type('g',(),G); S=G['BEAT']/G['SR']; np=G['np']; P=G['Part']()
    Cm,Fm,G7,Ab,D7,Eb,Db=(36,(60,63,67)),(41,(60,65,68)),(43,(59,62,65)),(44,(60,63,68)),(38,(60,62,66)),(39,(58,63,67)),(37,(61,65,68))
    CH=[Cm,Cm,Fm,Cm,Ab,D7,G7,G7, Cm,Cm,Fm,Cm,Ab,G7,Cm,Cm, Eb,Ab,Db,Ab,D7,D7,G7,G7]
    # somebody tries a key, and another one, and it is not that one either
    A=[(60,.5),(None,.5),(63,.5),(None,.5),(67,.5),(66,.5),(67,1), (60,.5),(None,.5),(63,.5),(None,.5),(67,.5),(66,.5),(67,1), (68,.5),(67,.5),(65,.5),(68,.5),(72,1),(68,1), (67,.5),(66,.5),(67,.5),(63,.5),(60,1),(None,1), (68,.5),(None,.5),(72,.5),(None,.5),(75,.5),(74,.5),(72,1), (74,.5),(72,.5),(69,.5),(66,.5),(62,1),(66,1), (67,.5),(71,.5),(74,.5),(77,.5),(75,.5),(74,.5),(71,.5),(68,.5), (67,1),(None,1),(67,.5),(None,1.5)]
    A2=A[:25+2]+[(68,.5),(None,.5),(72,.5),(None,.5),(75,.5),(74,.5),(72,1), (71,.5),(74,.5),(77,.5),(80,.5),(79,.5),(77,.5),(74,.5),(71,.5), (72,1),(67,.5),(63,.5),(60,1),(None,1), (72,.5),(None,.5),(67,.5),(None,.5),(60,1),(None,1)]
    B=[(75,1.5),(74,.5),(75,1),(79,1), (80,1.5),(79,.5),(75,2), (77,1.5),(76,.5),(77,1),(80,1), (84,1.5),(82,.5),(80,2), (78,.5),(74,.5),(72,.5),(69,.5),(78,1),(74,1), (81,1),(78,.5),(74,.5),(72,2), (79,.5),(None,.5),(79,.5),(None,.5),(80,.5),(79,.5),(77,.5),(74,.5), (71,.5),(None,.5),(67,.5),(None,.5),(55,1),(None,1)]
    def fix(t,n):                            # every part has to be exactly this many beats long
        left=n-sum(d for _,d in t); return t+[(None,left)] if left>0 else t
    def click(v=1.0):
        n=int(.09*g.SR); t=np.arange(n)/g.SR; w=g.noise(.09,1800,9000,40)*.5; w[:n]+=np.sin(2*np.pi*2100*t)*np.exp(-t*70)*.3; k=int(.045*g.SR); w[k:]+=(np.sin(2*np.pi*1250*t[:n-k])*np.exp(-t[:n-k]*60))*.5; return w*.34*v
    def keys(v=1.0):
        n=int(.3*g.SR); t=np.arange(n)/g.SR; r=np.random.RandomState(3); w=np.zeros(n)
        for i in range(7): k=int(r.uniform(0,.16)*g.SR); f=r.uniform(3200,6400); w[k:]+=np.sin(2*np.pi*f*t[:n-k])*np.exp(-t[:n-k]*28)*r.uniform(.3,1)
        return w*.07*v
    for bar,(root,ch) in enumerate(CH):
        b=bar*4; fifth=root+7 if root<42 else root-5
        for q,m,v in((0,root,1.1),(1,root+12,.5),(2,fifth,.95),(3,root+12,.5))+(((3.5,root+1,.6),) if late else ()): P.put(g.tuba(m,S*.38),b+q,-.1,v)
        for q in(1,3): [P.put(g.harpsi(m,.25),b+q,.35-.15*i,.40) for i,m in enumerate(ch)]
        P.put(click(),b+1,-.5); P.put(click(),b+3,.5); P.put(click(.6),b+3.5,.5)
        P.put(keys(),b+.5,.45); P.put(keys(.7),b+2.5,-.45)
        P.put(g.kick(),b,0,.55); P.put(g.kick(),b+2,0,.5); P.put(g.snare(.4),b+3,.15,.45)
        if late: [P.put(g.snare(.28),b+q,.2,.5) for q in(.5,1.5,2.5)]; [P.put(g.kick(),b+q,0,.45) for q in(1,3)]; [P.put(g.knock(),b+q,-.4,.5) for q in(.5,2.5)]
        if bar%8==7: [P.put(g.clank(),b+2+i*.5,.5-.3*i,.7) for i in range(4)]        # CLUNK, CLUNK, CLUNK
    f1,f2=(g.pluck,g.reed) if not late else (g.brass,g.brass)
    P.line(f1,fix(A,32),0,.05,1.35 if not late else 1.1); P.line(g.reed,fix(A2,32),32,.05,1.15); P.line(g.pluck,fix(A2,32),32,-.4,.9,up=12); P.line(f2,fix(B,32),64,.1,.95); P.line(g.horn,fix(B,32),64,-.3,.7,up=-12)
    if late: P.line(g.pluck,fix(A,32),0,-.4,.9,up=12)
    P.done(name,.20,.82)
song(112,'lock',False); song(146,'lock_late',True)
# ---- the sounds
G={}; exec(src,G); np=G['np']; SR=G['SR']; noise=G['noise']; env=G['env']
def out(name,w):
    f=G['wave'].open(open(G['OUT']+'/%s.wav'%name,'wb'),'wb'); f.setnchannels(1); f.setsampwidth(2); f.setframerate(SR); f.writeframes((np.clip(w/np.abs(w).max()*.85,-1,1)*32000).astype('<i2').tobytes()); f.close()
def ping(f,d,q,parts=((1,1),(2.76,.5),(5.4,.25))): n=int(d*SR); t=np.arange(n)/SR; return sum(a*np.sin(2*np.pi*f*k*t) for k,a in parts)*np.exp(-t*q)
def lay(d,*bits):
    w=np.zeros(int(d*SR))
    for at,b in bits: k=int(at*SR); n=min(len(b),len(w)-k); w[k:k+n]+=b[:n]
    return w
out('lock_click',lay(.5,(0,ping(900,.2,45)),(0,noise(.05,1500,9000,60)),(.085,ping(420,.4,22)*1.3),(.085,noise(.08,600,6000,40)*1.4)))
n=int(.9*SR); t=np.arange(n)/SR; out('lock_slam',lay(1.1,(0,np.sin(2*np.pi*(95*t-22*t*t))*np.exp(-t*9)*1.6),(0,noise(.5,120,3500,9)*1.5),(.02,ping(210,.9,7)*.7),(.11,ping(700,.25,30)*.6)))
r=np.random.RandomState(8); out('lock_jingle',lay(1.0,*[(r.uniform(0,.55),ping(r.uniform(2600,5600),.4,16,((1,1),(1.51,.5)))*r.uniform(.3,1)) for _ in range(26)]))
n=int(.16*SR); t=np.arange(n)/SR; out('lock_pop',lay(.7,(0,np.sin(2*np.pi*(420*t+2600*t*t))*np.exp(-t*20)*1.5),(.02,ping(1500,.5,12)*.8),(.03,noise(.06,2000,9000,50))))
n=int(.7*SR); t=np.arange(n)/SR; f=170+120*t/.7+26*np.sin(2*np.pi*9*t); w=np.sign(np.sin(2*np.pi*np.cumsum(f)/SR))*.25+np.sin(2*np.pi*np.cumsum(f*3.1)/SR)*.4; out('lock_creak',w*env(n,.08,.25)*(.6+.4*np.sin(2*np.pi*31*t)))
n=int(1.6*SR); t=np.arange(n)/SR; out('lock_swell',(np.sin(2*np.pi*np.cumsum(70+210*(t/1.6)**2)/SR)+noise(1.6,200,2500,.1)*.5*(t/1.6))*env(n,.1,.05))
