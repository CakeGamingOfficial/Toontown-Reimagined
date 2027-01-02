"""Writes the music and the sounds of The Pressure Point: "Under Pressure, Over Easy", a shuffle for a tuba, a hammer and a steam engine, and the faster one for after the pipe bursts.
blender -b --python steam_song.py -- <folder for the .wav files>     Blender is only here for its numpy. ffmpeg makes the .ogg files of them."""
import os,sys
src=open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','cog_nation_music','city_march.py'),encoding='utf-8').read().split('# ---- the tune')[0]
def song(bpm,name,late):
    G={}; exec(src.replace('BPM=116.0','BPM=%.1f'%bpm).replace('BARS=32','BARS=24'),G); g=type('g',(),G); S=G['BEAT']/G['SR']; np=G['np']; P=G['Part'](); R=G['R']
    Cm,Ab,Gm,Fm,Bb,D7=(36,(60,63,67)),(44,(60,63,68)),(43,(59,62,65)),(41,(60,65,68)),(46,(58,62,65)),(38,(60,62,66))
    CH=[Cm,Cm,Ab,Gm,Cm,Fm,Gm,Cm, Ab,Bb,Cm,Cm,Fm,Cm,D7,Gm, Cm,Cm,Ab,Gm,Cm,Fm,Gm,Cm]
    A=[(72,.75),(72,.25),(75,1),(72,.5),(79,1.5), (78,.5),(79,.5),(75,1),(72,2), (80,.75),(80,.25),(79,1),(75,.5),(72,1.5), (74,.5),(75,.5),(74,.5),(71,.5),(67,2), (72,.75),(72,.25),(75,1),(72,.5),(79,1.5), (77,.5),(80,.5),(84,1),(82,.5),(80,.5),(77,1), (79,.5),(77,.5),(75,.5),(74,.5),(71,1),(74,1), (72,1),(75,.5),(74,.5),(72,2)]
    B=[(80,1.5),(79,.5),(80,2), (82,1.5),(80,.5),(82,2), (84,1),(79,1),(75,1),(79,1), (84,3),(None,1), (80,.5),(77,.5),(80,.5),(84,.5),(80,2), (79,.5),(75,.5),(79,.5),(84,.5),(79,2), (78,1),(81,1),(78,1),(74,1), (79,3),(None,1)]
    def chuff(v): return g.noise(.16,300,4200,17)*.42*v
    def toot(d):
        n=int(d*g.SR); t=np.arange(n)/g.SR; up=1+.05*(1-np.exp(-t*9)); w=sum(a*np.sin(2*np.pi*f*t*up) for f,a in((784,1),(988,.8),(1175,.6))); return (w*.5+g.noise(d,2500,9000,1.2)*.5)*g.env(n,.05,.18)*.13
    for bar,(root,ch) in enumerate(CH):
        b=bar*4; fifth=root+7 if root<42 else root-5
        for q,m in((0,root),(.75,root),(1,fifth),(2,root),(2.75,root+3 if root==36 else root),(3,fifth)): P.put(g.tuba(m,S*(.5 if q in(0,1,2,3) else .22)),b+q,-.1,1.05 if q in(0,2) else .8)
        for i in range(8): P.put(chuff(1.0 if i%4==0 else (.62 if i%2==0 else .42)),b+i*.5,-.35+.1*(i%2),1.0)
        for q in(.5,1.5,2.5,3.5): [P.put(g.pluck(m,.25),b+q,.4-.2*i,.6) for i,m in enumerate(ch)]
        P.put(g.kick(),b,0,.7); P.put(g.kick(),b+2,0,.6); [P.put(g.snare(.7),b+q,.15,.6) for q in(1,3)]; [P.put(g.clank(),b+q,.5,.75) for q in(1,3)]
        if late: P.put(g.kick(),b+1,0,.5); P.put(g.kick(),b+3,0,.5); [P.put(g.snare(.3),b+q,.2,.5) for q in(.5,1.5,2.5,3.5)]; [P.put(g.clank(),b+q,-.55,.45) for q in(.5,2.5)]
        if bar%4==3: [P.put(g.snare(.3+.12*i),b+3+i*.25,.15,.6) for i in range(4)]
        if bar in(7,15,23): P.put(toot(S*.8),b+2.5,.3,1.3); P.put(toot(S*.45),b+3.5,.3,1.3)
        if late and bar%4==1: P.put(toot(S*1.6),b+2,-.3,1.0)
    P.line(g.brass,A,0,.1,1.0); P.line(g.horn,B,32,-.15,1.2); P.line(g.brass,B,32,.25,.55 if not late else .8,up=-12); P.line(g.brass,A,64,.1,1.05); P.line(g.reed,A,64,-.4,.8,up=-12 if not late else 0)
    P.done(name,.22,.82)
song(138,'steam',False); song(166,'steam_late',True)
# ---- the sounds
G={}; exec(src,G); np=G['np']; SR=G['SR']; noise=G['noise']; env=G['env']
def out(name,w):
    f=G['wave'].open(open(G['OUT']+'/%s.wav'%name,'wb'),'wb'); f.setnchannels(1); f.setsampwidth(2); f.setframerate(SR); f.writeframes((np.clip(w/np.abs(w).max()*.85,-1,1)*32000).astype('<i2').tobytes()); f.close()
n=int(1.9*SR); out('steam_hiss',(noise(1.9,1500,11000,1.6)+.5*noise(1.9,200,1500,3.0))*env(n,.02,.5))
d=2.3; n=int(d*SR); t=np.arange(n)/SR; f=1500+900*np.clip(t/1.5,0,1)**1.6+14*np.sin(2*np.pi*31*t); ph=2*np.pi*np.cumsum(f)/SR; out('steam_whistle',(np.sin(ph)+.55*np.sin(ph*1.26)+.3*np.sin(ph*2)+.6*noise(d,2500,10000,.2))*np.clip(.15+t/1.2,0,1)*env(n,.08,.22))
n=int(2.6*SR); t=np.arange(n)/SR; f=520*np.exp(-t*.75)*(1+.05*np.sin(2*np.pi*(17-3*t)*t)); ph=2*np.pi*np.cumsum(f)/SR; out('steam_flat',(np.sign(np.sin(ph))*.5+np.sin(ph)+.5*noise(2.6,300,3000,.5))*(.65+.35*np.sign(np.sin(2*np.pi*(19-4*t)*t)))*env(n,.01,.5))
