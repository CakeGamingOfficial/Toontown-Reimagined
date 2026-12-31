# Makes the sounds of the wacky teleports. Run from the project folder:  python tools/teleports/sounds.py FFMPEG
import array,math,os,random,subprocess,sys,tempfile,wave
R=44100; D='assets/audio/sfx/'
def save(name,v,gain=.6):
    top=max(map(abs,v)); a=array.array('h',[int(32000*gain*x/top) for x in v]); p=os.path.join(tempfile.gettempdir(),name+'.wav')
    w=wave.open(p,'wb'); w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes(a.tobytes()); w.close()
    subprocess.check_call([sys.argv[1],'-y','-loglevel','error','-i',p,'-c:a','libvorbis','-q:a','5',D+name+'.ogg']); os.remove(p)
def make(long,f):
    n=int(long*R); return [f(i/float(R))*min(1,i/300.,(n-i)/1500.) for i in range(n)]
r=random.Random(4); ph=[0.]*6; lp=[0.]*4
def step(k,hz): ph[k]=(ph[k]+hz/R)%1; return ph[k]
def soft(k,x,a): lp[k]+=a*(x-lp[k]); return lp[k]
S=lambda x:math.sin(2*math.pi*x)
# Water going round and round, with a gurgle that gets faster and one last gulp.
def drain(t):
    g=3+t*4.2; b=abs(S(step(0,g/2))); n=soft(0,r.uniform(-1,1),.05+.05*b)*3
    return n*.5*min(1,t)*(t<2.75)+S(step(1,150+260*b*(1+t*.3)))*b**3*(.35+t*.12)*(t<2.75)+(S(step(2,520-900*(t-2.75)))*1.1*math.exp(-9*(t-2.75)) if t>2.75 else 0)
save('teleport_drain',make(3.1,drain))
# A wobbly saw, the way flying saucers have always sounded.
ph=[0.]*6
save('teleport_saucer',make(3.0,lambda t:(S(step(0,480+170*S(5.5*t)+ (900*max(0,t-2.5)**2*4)))*.7+S(step(1,723+255*S(5.5*t+.1)))*.3)*min(1,t*3)*min(1,(3.0-t)*2.2)),.4)
# One breath into a balloon: a rubbery squeak going up.
ph=[0.]*6
def puff(t):
    h=320+900*t+30*S(38*t); return (S(step(0,h))*.6+S(step(1,h*2.01))*.25)*math.exp(-3*t)+soft(1,r.uniform(-1,1),.4)*.5*math.exp(-6*t)
save('teleport_puff',make(.34,puff),.5)
# The balloon let go: a raspberry that whines up and down as it runs out.
ph=[0.]*6
def whee(t):
    hz=(150+60*S(2.6*t)+40*S(7.1*t))*(1-.25*t); p=step(0,hz); buzz=(1 if p<.32 else -.45)*(1+.5*S(step(1,23))); return (soft(2,buzz,.3)*.8+S(step(2,hz*6))*.22+soft(3,r.uniform(-1,1),.5)*.25)*(1-t/1.5)**.6
save('teleport_whee',make(1.42,whee),.5)
# A sheet of paper in the wind.
lp=[0.]*4
def flutter(t):
    f=abs(S(7.5*t+.8*S(.9*t)))**5; return soft(0,r.uniform(-1,1),.25+.3*f)*(.15+f)*(1-t/1.7)
save('teleport_flutter',make(1.6,flutter),.55)

def fresh():
    ph[:]=[0.]*6; lp[:]=[0.]*4
def bell(t,hz,at): return 0 if t<at else (S(hz*(t-at))+.4*S(2*hz*(t-at))+.15*S(3*hz*(t-at)))*math.exp(-4.5*(t-at))
# Ta-da! Two quick notes and a chord.
save('teleport_tada',make(1.3,lambda t:bell(t,523.3,0)*.7*(t<.16)+sum(bell(t,h,.16) for h in(523.3,659.3,784,1046.5))*.5),.45)
# A whirlwind going by.
fresh()
save('teleport_wind',make(3.0,lambda t:(soft(1,soft(0,r.uniform(-1,1),.02+.05*(.5+.5*S(1.3*t))),.2)*6+S(step(0,210+130*S(1.3*t)))*.16)*min(1,t*2)*min(1,(3.0-t)*1.4)),.55)
# A slide whistle: up as the feet go, and down again.
fresh()
save('teleport_slip',make(.95,lambda t:S(step(0,500+1500*math.sin(math.pi*min(t/.8,1))**1.3+18*S(7*t)))*.8+soft(0,r.uniform(-1,1),.6)*.06),.35)
# Swallowed whole.
fresh()
save('teleport_gulp',make(.6,lambda t:S(step(0,(420-900*t) if t<.25 else 130+420*(t-.25)))*math.exp(-3*abs(t-.12))+S(step(1,90+260*t))*.5*(t>.25)*math.exp(-9*(t-.25))),.6)
# The other way out.
fresh()
save('teleport_spit',make(.4,lambda t:S(step(0,160+1500*t*t*3))*math.exp(-4*t)+soft(0,r.uniform(-1,1),.35)*.8*math.exp(-9*t)),.5)
# A bad picture, a turn of the dial, and an old set going off.
fresh()
save('teleport_static',make(.8,lambda t:r.uniform(-1,1)*(.5+.5*(S(9*t)>0))*(1-t/.9)+S(step(0,120))*.3*(1-t/.8)),.2)
fresh()
save('teleport_click',make(.12,lambda t:(r.uniform(-1,1)*.6+S(step(0,1300-6000*t)))*math.exp(-45*t)),.4)
fresh()
save('teleport_tv',make(.9,lambda t:S(step(0,2600*math.exp(-3.4*t)+70))*math.exp(-2.2*t)+r.uniform(-1,1)*.25*math.exp(-14*t)),.4)
# A reel letting out line, and the pull.
fresh()
save('teleport_reel',make(.9,lambda t:(r.uniform(-1,1)*.5+S(step(0,1900)))*math.exp(-90*((t*(34-14*t))%1)/(34-28*t+.01))*(1-t*.6)),.35)
fresh()
save('teleport_whip',make(.8,lambda t:S(step(0,260+2100*t*t))*.6*(1-t/.8)+soft(0,r.uniform(-1,1),.2+.5*t)*.8*(1-t/.8)),.45)
fresh()
save('teleport_boing',make(.8,lambda t:(S(step(0,190+120*t+90*S(13*t)*math.exp(-2*t)))+.4*S(step(1,390+240*t+180*S(13*t)*math.exp(-2*t))))*math.exp(-3.6*t)),.5)
# A snowball getting bigger.
fresh()
save('teleport_roll',make(2.4,lambda t:soft(1,soft(0,r.uniform(-1,1),.03),.12)*9*(.55+.45*S((3+2.2*t)*t))*min(1,t*2)*min(1,(2.4-t)*1.5)),.6)
# Old hinges, and a long way down.
fresh()
save('teleport_creak',make(.5,lambda t:(1 if step(0,70+110*t+25*S(9*t))<.12 else -.12)*(1-t/.55)*(.6+.4*S(31*t))),.35)
fresh()
save('teleport_fall',make(1.1,lambda t:S(step(0,1500*math.exp(-1.5*t)+20*S(8*t)))*(1-t/1.1)),.3)

# ---- the rarest ten ----
fresh()
save('teleport_fold',make(.16,lambda t:soft(0,r.uniform(-1,1),.5)*math.exp(-22*t)*(1+.6*S(90*t))),.35)
fresh()
save('teleport_fuse',make(1.0,lambda t:r.uniform(-1,1)*(.45+.55*(r.random()<.25))*min(1,t*12)*min(1,(1-t)*8)),.22)
fresh()
save('teleport_ribbit',make(.5,lambda t:(1 if step(0,95+70*t+60*(t>.22))<.25 else -.3)*(.5+.5*S(38*t))*math.exp(-3*abs(t-.3))*min(1,(.5-t)*12)),.38)
fresh()
save('teleport_sizzle',make(1.7,lambda t:(r.uniform(-1,1)*.5+r.uniform(-1,1)*(r.random()<.03)*3)*min(1,t*6)*min(1,(1.7-t)*2)),.2)
fresh()
save('teleport_flip',make(.4,lambda t:S(step(0,320+1900*t))*.7*(1-t/.4)+soft(0,r.uniform(-1,1),.4)*.3*math.exp(-10*t)),.35)
fresh()
save('teleport_clang',make(.9,lambda t:sum(S(h*t)*w for h,w in((410,1),(1130,.7),(1790,.5),(2570,.3)))*math.exp(-6*t)),.45)
fresh()
save('teleport_rub',make(.28,lambda t:soft(0,r.uniform(-1,1),.25)*math.sin(math.pi*t/.28)*(.7+.3*S(60*t))),.35)
fresh()
save('teleport_scribble',make(1.1,lambda t:soft(0,r.uniform(-1,1),.45)*abs(S(6.5*t))**.6*min(1,(1.1-t)*8)),.35)
fresh()
save('teleport_knock',make(.2,lambda t:S(step(0,300*math.exp(-9*t)+110))*math.exp(-20*t)),.55)
fresh()
save('teleport_ding',make(.7,lambda t:(S(988*t)+.6*S(1976*t)+.3*S(2964*t))*math.exp(-7*t)),.38)
fresh()
save('teleport_stretch',make(1.3,lambda t:(1 if step(0,60+190*t+10*S(17*t))<.3 else -.4)*(.4+.6*S((14+16*t)*t)**2)*min(1,(1.3-t)*6)*.7),.28)
# Four on the floor, with a bass line of our own.
def disco(t):
    b=t*4.4; k=b%1; s=k/4.4; bass=(110,110,130.8,146.8,164.8,146.8,130.8,98)[int(b*2)%8]; h=(b*2)%1/8.8; chord=(440,523.3,659.3) if int(b/4)%2==0 else (392,493.9,587.3)
    return S(step(0,45+120*math.exp(-40*s)))*math.exp(-14*s)*1.0+(1 if step(1,bass)<.4 else -.6)*.28*math.exp(-9*h)+r.uniform(-1,1)*.22*math.exp(-60*h)*(int(b*2)%2)+(r.uniform(-1,1)*.4*math.exp(-22*s) if int(b)%2 else 0)+(sum(S(c*t) for c in chord)*.12*math.exp(-12*s) if int(b)%4 in(1,3) else 0)
fresh()
save('teleport_disco',make(3.1,lambda t:disco(t)*min(1,(3.1-t)*3)),.5)
fresh()
save('teleport_disco_in',make(1.6,lambda t:disco(t)*min(1,(1.6-t)*3)),.5)
