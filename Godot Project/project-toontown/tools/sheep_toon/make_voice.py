"""Makes the sheep Toon's six speech sounds. The original game has no sheep, so each
bleat is built from scratch: a buzzing throat, three vowel shapes, and the wobble.

    python make_voice.py           (run it from the project folder; needs ffmpeg)
"""
import math,os,random,struct,subprocess,sys,wave
R=22050
def bleat(length,pitch,bend,wobble=8.5,loud=1.0,seed=1):
    """One baa. pitch in Hz; bend is how the pitch moves from start to end."""
    n=int(length*R); rnd=random.Random(seed); src=[]; ph=0.0
    for i in range(n):
        t=i/n; s=i/R; w=math.sin(2*math.pi*wobble*s+.4*math.sin(2*math.pi*2.3*s)); f=pitch*(1+bend*t)*(1+.05*w)*(1-.18*max(0,1-t*9)); ph=(ph+f/R)%1.0
        buzz=(1-2*ph)*.75+(1.0 if ph<.12 else -.14)*.5; src.append(buzz+rnd.uniform(-1,1)*.10)
    out=[0.0]*n
    for lo,hi,band,gain in((420,820,110,1.0),(1250,1720,150,.75),(2450,2700,230,.38)):
        a=b=0.0
        for i in range(n):
            open_=min(1,i/(R*.07)); f=lo+(hi-lo)*open_; r=math.exp(-math.pi*band/R); y=(1-r)*src[i]*2.2+2*r*math.cos(2*math.pi*f/R)*a-r*r*b; b=a; a=y; out[i]+=y*gain
    for i in range(n):
        s=i/R; t=i/n; w=.5+.5*math.sin(2*math.pi*wobble*s-.6); deep=.62*min(1,s/.12); out[i]*=min(1,s/.018)*min(1,(1-t)/.22)**1.2*(1-deep*w)*loud
    return out
def quiet(s): return [0.0]*int(s*R)
def line(*parts):
    o=[]
    for p in parts: o+=p
    return o
VOICE={
 'short':line(bleat(.36,285,-.10,seed=2)),
 'med':line(bleat(.30,300,-.05,seed=3),quiet(.05),bleat(.48,270,-.14,seed=4)),
 'long':line(bleat(.28,290,.04,seed=5),quiet(.05),bleat(.30,320,-.08,seed=6),quiet(.06),bleat(.62,272,-.16,seed=7)),
 'question':line(bleat(.24,265,-.02,seed=8),quiet(.04),bleat(.46,285,.34,seed=9)),
 'exclaim':line(bleat(.50,365,-.14,wobble=10,loud=1.15,seed=10)),
 'howl':line(bleat(1.15,262,-.22,wobble=6.5,seed=11)),
}
for name,o in VOICE.items():
    peak=max(abs(v) for v in o); raw='sheep_tmp.wav'; w=wave.open(raw,'wb'); w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes(b''.join(struct.pack('<h',int(max(-1,min(1,math.tanh(v/peak*1.6)*.30))*32000)) for v in o)); w.close()
    subprocess.check_call(['ffmpeg','-y','-loglevel','error','-i',raw,'-b:a','64k','assets/audio/dial/AV_sheep_%s.mp3'%name]); os.remove(raw); print(name,round(len(o)/R,2),'s')
