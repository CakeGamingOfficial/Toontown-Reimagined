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
