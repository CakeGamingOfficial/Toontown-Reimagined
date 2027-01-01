"""Makes the frog Toon's six speech sounds. The original game has no frog, so each ribbit
is built from scratch: a low throat that opens and shuts in quick pulses, in two vowel shapes.

    python make_voice.py           (run it from the project folder; needs ffmpeg)
"""
import math,os,random,struct,subprocess,wave
R=22050
def croak(length,pitch,bend,pulse=34.0,mouth=(430,1050),shut=(330,1500),loud=1.0,seed=1):
    """Half a ribbit. pitch in Hz; bend is how it moves from start to end; pulse is the rattle of the throat."""
    n=int(length*R); rnd=random.Random(seed); src=[]; ph=0.0; beat=0.0
    for i in range(n):
        t=i/n; f=pitch*(1+bend*t)*(1+.02*math.sin(2*math.pi*7*i/R)); ph=(ph+f/R)%1.0; beat=(beat+pulse*(1+.35*bend*t)/R)%1.0
        buzz=(1-2*ph)*.8+(1.0 if ph<.16 else -.19)*.6; gate=math.exp(-beat*2.6)*(1-math.exp(-beat*40)); src.append((buzz+rnd.uniform(-1,1)*.12)*(.22+1.05*gate))
    out=[0.0]*n
    for k,(band,gain) in enumerate(((120,1.0),(170,.85))):
        a=b=0.0; lo,hi=shut[k],mouth[k]
        for i in range(n):
            f=lo+(hi-lo)*math.sin(math.pi*min(1,i/n*1.15))**.7; r=math.exp(-math.pi*band/R); y=(1-r)*src[i]*2.2+2*r*math.cos(2*math.pi*f/R)*a-r*r*b; b=a; a=y; out[i]+=y*gain
    a=b=0.0
    for i in range(n):
        r=math.exp(-math.pi*260/R); y=(1-r)*src[i]*2+2*r*math.cos(2*math.pi*2350/R)*a-r*r*b; b=a; a=y; out[i]+=y*.30
        s=i/R; t=i/n; out[i]*=min(1,s/.012)*min(1,(1-t)/.18)**1.1*loud
    return out
def quiet(s): return [0.0]*int(s*R)
def rib(p,seed,last=-.10,slow=1.0): return croak(.15*slow,p,.22,38,(520,1250),seed=seed)+quiet(.035)+croak(.24*slow,p*1.06,last,31,(620,1120),seed=seed+1,loud=1.1)
VOICE={
 'short':rib(168,1),
 'med':rib(172,3)+quiet(.07)+rib(158,5,-.16),
 'long':rib(165,7)+quiet(.06)+rib(184,9)+quiet(.08)+rib(156,11,-.2,1.2),
 'question':croak(.15,160,.1,36,(480,1150),seed=13)+quiet(.035)+croak(.34,172,.55,33,(640,1400),seed=14),
 'exclaim':croak(.13,225,.3,42,(560,1350),seed=15)+quiet(.025)+croak(.40,250,-.16,36,(740,1350),seed=16,loud=1.15),
 'howl':croak(.30,135,.35,30,(480,1000),seed=17)+croak(.95,178,-.34,26,(560,900),shut=(360,760),seed=18),
}
for name,o in VOICE.items():
    peak=max(abs(v) for v in o); raw='frog_tmp.wav'; w=wave.open(raw,'wb'); w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes(b''.join(struct.pack('<h',int(max(-1,min(1,math.tanh(v/peak*1.6)*.34))*32000)) for v in o)); w.close()
    subprocess.check_call(['ffmpeg','-y','-loglevel','error','-i',raw,'-b:a','64k','assets/audio/dial/AV_frog_%s.mp3'%name]); os.remove(raw); print(name,round(len(o)/R,2),'s')
