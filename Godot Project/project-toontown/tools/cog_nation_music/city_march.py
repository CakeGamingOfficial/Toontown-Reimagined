"""Writes the music of the Cog Nation city: "The Nine-to-Five", a march made up for this game, and a part for each district to play over it.
blender -b --python city_march.py -- <folder for the .wav files>     Blender is only here for its numpy. ffmpeg makes the .ogg files of them.
All six files are the same length to the sample, so they can play together and go round for ever."""
import sys,os,wave
import numpy as np
OUT=sys.argv[sys.argv.index('--')+1]; os.makedirs(OUT,exist_ok=True)
SR=44100; BPM=116.0; BEAT=int(SR*60/BPM); BARS=32; LEN=BEAT*4*BARS; R=np.random.RandomState(9)
def hz(n): return 440.0*2**((n-69)/12.0)
def env(n,a,r,hold=None):                              # a short rise, a hold and a soft end, all in seconds
    e=np.ones(n); A=min(n,max(1,int(a*SR))); Z=min(n,max(1,int(r*SR))); e[:A]=np.linspace(0,1,A); e[-Z:]*=np.linspace(1,0,Z)**1.5; return e
def tone(f,n,H,vib=0,det=0.0,bright=None):
    t=np.arange(n)/SR; w=np.zeros(n); ph=2*np.pi*f*t+(vib*np.sin(2*np.pi*5.2*t)*np.clip(t*3-.5,0,1) if vib else 0)
    for k,h in enumerate(H,1):
        if f*k>15000: break
        a=h*(np.exp(-t*bright*(k-1)) if bright else 1.0)
        w+=a*np.sin(ph*k*(1+det)+k*.7)
    return w
def tuba(m,d): n=int(d*SR); return tone(hz(m),n,[1,.7,.45,.25,.13,.07,.04],bright=1.6)*env(n,.018,.09)*.5
def brass(m,d):
    n=int(d*SR); t=np.arange(n)/SR; w=np.zeros(n)
    for det in(-.0024,0,.0027):
        ph=2*np.pi*hz(m)*(1+det)*t+.05*np.sin(2*np.pi*5*t)*np.clip(t*3-.6,0,1)
        for k in range(1,13):
            if hz(m)*k<14000: w+=np.sin(ph*k)*(1.0/k**1.05)*np.clip(t/(.008+.006*k),0,1)*(.55+.45*np.exp(-t*3))**(k*.35)
    return w*env(n,.012,.07)*.13
def horn(m,d): n=int(d*SR); return tone(hz(m),n,[1,.55,.3,.12,.06,.02],vib=.08)*env(n,.05,.12)*.24
def reed(m,d): n=int(d*SR); return (tone(hz(m),n,[1,.12,.7,.1,.42,.08,.25,.05,.14],vib=.12)+.3*tone(hz(m),n,[1,.5,.4,.3],det=.003))*env(n,.02,.06)*.17
def pluck(m,d,b=5.0): n=int(max(d,.5)*SR); t=np.arange(n)/SR; return tone(hz(m),n,[1,.6,.42,.3,.2,.13,.08,.05],bright=b)*np.exp(-t*6.5)*env(n,.002,.05)*.32
def bell(m,d,k=3.2): n=int(1.4*SR); t=np.arange(n)/SR; f=hz(m); return sum(a*np.sin(2*np.pi*f*q*t)*np.exp(-t*k*(1+i*.8)) for i,(q,a) in enumerate(((1,1),(2.76,.5),(5.4,.28),(8.9,.14))) if f*q<16000)*env(n,.001,.1)*.22
def harpsi(m,d): n=int(max(d,.45)*SR); t=np.arange(n)/SR; return (tone(hz(m),n,[1,.9,.8,.7,.55,.45,.35,.28,.2,.15,.1],bright=2.2)+.5*tone(hz(m+12),n,[1,.8,.6,.4,.3],bright=3))*np.exp(-t*4.2)*env(n,.001,.05)*.10
def acid(m,d):
    n=int(d*SR); t=np.arange(n)/SR; w=np.zeros(n); c=300+2600*np.exp(-t*11)
    for k in range(1,26):
        f=hz(m)*k
        if f<12000: w+=np.sin(2*np.pi*f*t)/k*(1.0/(1+(f/c)**4)+1.6*np.exp(-((f-c)/(c*.22))**2))
    return w*env(n,.003,.03)*.17
def noise(d,lo,hi,dec):
    n=int(d*SR); F=np.fft.rfft(R.randn(n)); q=np.fft.rfftfreq(n,1.0/SR); F*=(1/(1+(lo/np.maximum(q,1))**6))*(1/(1+(q/hi)**6)); w=np.fft.irfft(F,n); return w/np.abs(w).max()*np.exp(-np.arange(n)/SR*dec)*env(n,.0008,.02)
def kick(): n=int(.32*SR); t=np.arange(n)/SR; return np.sin(2*np.pi*(46*t+70*(1-np.exp(-t*26))/26))*np.exp(-t*12)*env(n,.001,.03)*.9
def snare(v=1.0): return (noise(.17,900,8500,22)*.5+.4*tone(185,int(.17*SR),[1,.4])*np.exp(-np.arange(int(.17*SR))/SR*30))*v*.5
def clank():                                           # a hammer on a pipe
    n=int(.7*SR); t=np.arange(n)/SR; w=sum(a*np.sin(2*np.pi*f*t)*np.exp(-t*k) for f,a,k in((523,.6,9),(1187,.8,11),(1893,.6,14),(2811,.5,17),(4130,.3,24))); return (w+noise(.7,2000,9000,60)*1.2)*env(n,.0006,.05)*.17
def key_(v=1.0): return noise(.035,1800,7500,130)*.34*v   # one letter on a typewriter
def ding(): return bell(96,1)*.75
def knock(): n=int(.2*SR); t=np.arange(n)/SR; return (np.sin(2*np.pi*310*t)+.7*np.sin(2*np.pi*520*t))*np.exp(-t*38)*env(n,.0006,.03)*.55+noise(.2,400,3000,70)*.3
def ring_(): n=int(.42*SR); t=np.arange(n)/SR; return sum(np.sin(2*np.pi*f*t) for f in(1245,1568,2489))*(.55+.45*np.sign(np.sin(2*np.pi*21*t)))*env(n,.004,.08)*.055
def coin(): return (bell(95,1,9)+np.pad(bell(100,1,7),(int(.07*SR),0))[:int(1.4*SR)])*.42
class Part:
    def __init__(s): s.w=np.zeros((LEN,2))
    def put(s,w,beat,pan=0.0,v=1.0):
        i=int(round(beat*BEAT))+int(R.uniform(-90,90)); ix=(i+np.arange(len(w)))%LEN; l=np.cos((pan+1)*np.pi/4); r=np.sin((pan+1)*np.pi/4); np.add.at(s.w[:,0],ix,w*l*v); np.add.at(s.w[:,1],ix,w*r*v)
    def line(s,f,notes,at,pan=0.0,v=1.0,up=0,cut=.9):
        b=at
        for m,d in notes:
            if m is not None: s.put(f(m+up,d*BEAT/SR*cut),b,pan,v)
            b+=d
        return b
    def done(s,name,wet,gain):
        n=int(1.5*SR); t=np.arange(n)/SR; out=s.w.copy()
        for c in(0,1):                                 # a big stone room. It goes round the loop like the notes do.
            h=R.randn(n)*np.exp(-t*4.2); h[:int(.018*SR)]=0; h=np.convolve(h,np.ones(5)/5,'same'); h/=np.sqrt((h**2).sum()); out[:,c]+=wet*np.fft.irfft(np.fft.rfft(s.w[:,c])*np.fft.rfft(h,LEN),LEN)
        out=np.tanh(out*gain); k=open(OUT+'/%s.wav'%name,'wb'); f=wave.open(k,'wb'); f.setnchannels(2); f.setsampwidth(2); f.setframerate(SR); f.writeframes((np.clip(out,-1,1)*32000).astype('<i2').tobytes()); f.close(); k.close()
        print(name,'peak %.2f rms %.1f dB'%(np.abs(out).max(),20*np.log10(np.sqrt((out**2).mean()))))
# ---- the tune. D minor, two times eight bars that answer each other, a middle that climbs, and the way back
Dm,Gm,A7,Bb,F_,C_,Eo,Eb=(38,(62,65,69)),(43,(62,67,70)),(45,(61,64,67)),(46,(62,65,70)),(41,(60,65,69)),(48,(60,64,67)),(40,(61,64,70)),(39,(63,67,70))
A_=[Dm,Dm,Gm,Dm,Bb,Gm,A7,A7]; A2=[Dm,Dm,Gm,Dm,Bb,Eo,A7,Dm]; B_=[F_,C_,Dm,Bb,Gm,F_,Eo,A7]; C2=[Bb,F_,Gm,Dm,Eb,Bb,A7,A7]; CH=A_+A2+B_+C2
T1=[(74,1.5),(74,.5),(77,1),(74,1), (81,1.5),(80,.5),(81,2), (79,1.5),(77,.5),(76,1),(79,1), (77,1),(74,1),(69,2), (70,1.5),(74,.5),(77,1),(82,1), (81,1),(79,1),(77,1),(79,1), (76,1),(73,.5),(76,.5),(79,1),(77,1), (76,3),(None,1)]
T2=[(74,1.5),(74,.5),(77,1),(74,1), (81,1.5),(80,.5),(81,2), (82,1.5),(81,.5),(79,1),(77,1), (81,1),(77,1),(74,2), (70,.5),(74,.5),(77,1),(82,1),(81,1), (79,1),(76,1),(82,1),(79,1), (81,1),(79,.5),(77,.5),(76,1),(73,1), (74,2),(74,.5),(74,.5),(74,1)]
T3=[(77,2),(81,1),(84,1), (82,1.5),(81,.5),(79,2), (81,1),(77,1),(74,1),(77,1), (74,3),(None,1), (79,2),(82,1),(86,1), (84,1.5),(82,.5),(81,2), (82,1),(79,1),(76,1),(70,1), (73,3),(None,1)]
T4=[(77,1),(74,.5),(77,.5),(82,2), (81,1),(77,.5),(81,.5),(84,2), (82,1),(79,.5),(82,.5),(86,2), (81,3),(None,1), (79,1),(75,.5),(79,.5),(82,1),(87,1), (86,1.5),(82,.5),(77,2), (76,.5),(79,.5),(81,.5),(85,.5),(88,1),(85,1), (81,2),(73,1),(76,1)]
B=Part(); E8=32*4
for bar,(root,chord) in enumerate(CH):
    b=bar*4; quiet=16<=bar<20; fifth=root+7 if root<43 else root-5
    for q,m in((0,root),(1,fifth),(2,root),(3,fifth)): B.put(tuba(m-(0 if m<44 else 12)+0,BEAT/SR*.62),b+q,-.1,1.0 if q%2==0 else .8)
    for q in(.5,1.5,2.5,3.5): [B.put(pluck(m,.3),b+q,-.45+.3*i,.62) for i,m in enumerate(chord)]
    B.put(kick(),b,0,.6); B.put(kick(),b+2,0,.5); [B.put(snare(.55 if q==1 else .7),b+q,.15,.62) for q in(1,3)]
    if bar%4==3: [B.put(snare(.3+.1*i),b+3+i*.25,.15,.6) for i in range(4)]
    [B.put(clank(),b+q,.5,.55) for q in((1,3) if not quiet else (3,))]
    for i in range(8):                                 # the typing pool. They stop for nothing but the end of a line.
        for j in range(2):
            if (i*2+j+bar)%7!=3 and not(bar%4==3 and i>5): B.put(key_(R.uniform(.5,1)),b+i*.5+j*.25,-.6+R.uniform(-.1,.1),.8)
    if bar%4==3: B.put(ding(),b+3.5,-.55,.5)
B.line(brass,T1,0,.1,.95); B.line(brass,T2,32,.1,1.0); B.line(horn,T3,64,-.15,1.15,up=-12+12); B.line(brass,T4,96,.1,1.0)
B.line(horn,T2,32,-.35,.6,up=-12); B.line(horn,T4,96,-.35,.7,up=-12)
for bar,(root,chord) in enumerate(CH):
    if 16<=bar<24: [B.put(horn(m-12,4*BEAT/SR*.95),bar*4,-.3+.3*i,.35) for i,m in enumerate(chord)]
    if 24<=bar: [B.put(brass(m,BEAT/SR*.3),bar*4+q,.35,.4) for m in chord for q in(1.5,2.5)]
B.done('city_march',.30,.80)
def over(name,fn,gain,wet=.28): p=Part(); fn(p); p.done(name,wet,gain)
def sell(p):                                           # phones that never stop, and somebody who talks over the tune
    for bar,(root,ch) in enumerate(CH):
        b=bar*4
        if bar%2==1: [p.put(ring_(),b+q,.45,1.5) for q in(0,1)]
        L=[(ch[0]+12,.5),(ch[1]+12,.5),(ch[2]+12,.5),(ch[1]+12,.5),(None,.5),(ch[2]+12,.5),(ch[2]+13,.25),(ch[2]+12,.25),(ch[0]+12,.5)] if bar%2==0 else [(None,2),(ch[2]+12,.5),(ch[1]+12,.5),(ch[0]+12,1)]
        p.line(reed,L,b,-.3,1.0,cut=.7)
def cash(p):
    for bar,(root,ch) in enumerate(CH):
        b=bar*4; N=[ch[0],ch[1],ch[2],ch[0]+12,ch[2],ch[1],ch[2],ch[1]]
        for i,m in enumerate(N): p.put(bell(m+12,1,5.5),b+i*.5,-.5+i*.14,.85)
        p.put(coin(),b+1,.55,.8); p.put(coin(),b+3.5,-.55,.6)
def law(p):
    for bar,(root,ch) in enumerate(CH):
        b=bar*4; N=[ch[2]+12,ch[1]+12,ch[0]+12,ch[2],ch[0]+12,ch[1]+12,ch[2]+12,ch[1]+12]
        for i in range(8): p.put(harpsi(N[i],.3),b+i*.5,-.25,1.15); p.put(harpsi(N[i]-1 if i%2==0 else N[(i+1)%8],.2),b+i*.5+.25,-.1,.65)
        [p.put(harpsi(m-12,.9),b+q,.25,.8) for m in ch for q in(0,2)]
        if bar%2==1: [p.put(knock(),b+q,.4,1.0) for q in(2,2.5,3)]
def boss(p):
    for bar,(root,ch) in enumerate(CH):
        b=bar*4
        if bar%2==0: p.line(brass,[(ch[0]+12,.75),(ch[0]+12,.25),(ch[1]+12,1),(ch[2]+12,2)],b,.3,.8); p.line(brass,[(ch[1],.75),(ch[1],.25),(ch[2],1),(ch[0]+12,2)],b,-.3,.7)
        else: [p.put(horn(m,3.6*BEAT/SR),b,-.4+.4*i,.8) for i,m in enumerate(ch)]
        n=int(.9*SR); t=np.arange(n)/SR; p.put(np.sin(2*np.pi*hz(root)*t*(1+.02*np.exp(-t*9)))*np.exp(-t*4)*env(n,.002,.1)*.5,b,0,.9); p.put(np.sin(2*np.pi*hz(root)*t)*np.exp(-t*4)*env(n,.002,.1)*.5,b+2,0,.6)
def proto(p):
    for bar,(root,ch) in enumerate(CH):
        b=bar*4; N=[root,root+12,ch[0]-12,root,ch[1]-12,root+12,ch[2]-12,ch[1]-12]*2
        for i,m in enumerate(N):
            if R.rand()<.9: p.put(acid(m+(12 if R.rand()<.12 else 0),BEAT/SR*.23),b+i*.25,.3*np.sin(i*.8),.95)
        if bar%4==2:                                   # it gets stuck on a note, and is fixed
            [p.put(acid(ch[2],BEAT/SR*.09),b+3+i*.125,.5,.9) for i in range(8)]
        p.put(noise(.25,3000,12000,16)*.3,b+1,-.4,.5); p.put(noise(.25,3000,12000,16)*.3,b+3,.4,.5)
over('over_sellbot',sell,.95); over('over_cashbot',cash,.95); over('over_lawbot',law,1.0); over('over_bossbot',boss,.85); over('over_protobot',proto,.95)
