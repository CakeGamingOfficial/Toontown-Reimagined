"""Lays out Pitchfork Place: the ground model, the plan, the Cog path and the names."""
import sys,json,os,bisect
from props import *
from names import NAMES
import shops
TEX['bricks']={'file':'bricks.png','tile':14.0}; TEX['stones']['tile']=9.0
TEX['grass']={'file':'grass.png','tile':16.0}; TEX['corn']={'file':'corn.png','tile':13.0,'mask':True,'two':True}
OUT=sys.argv[1]; HAY=sys.argv[2]; R=random.Random(73); BLK=68.0
ROAD=[(-74,82,-11,11),(82,158,-38,38),(109,131,38,281),(-70,131,259,281),(-150,-70,230,310),(-121,-99,310,511),(-121,120,489,511),(120,200,460,540)]
SPUR=(200,214,489,511); GATE=(211,500)   # the way to Protobot HQ
CLINE=[(-60,0),(120,0),(120,270),(-110,270),(-110,500),(160,500)]
ISLE=[(120,0,20,'fork'),(-110,270,24,'wheel'),(160,500,22,'ride')]
POND=(10,199); HQ=(10,291)
plan=dict(place=[],side=[],front=[],solid=[],deck=[],round=[],outhouse=[],label=[],move=[],wheel=[])
chunks={}; parts=[]; fronts={}
def ck(x,z): return chunks.setdefault((math.floor(x/BLK),math.floor(z/BLK)),Mesh())
def put(x,z,yaw=0,y=0.0):
    m=ck(x,z); return m.at(T(x,y,z)@RY(yaw))
def solid(x,z,w,d,h=6): plan['solid'].append([round(x,2),h/2,round(z,2),round(w,2),h,round(d,2)])
def way(yaw): t=math.radians(yaw); return (math.sin(t),math.cos(t))   # where local +z goes
def side(yaw): t=math.radians(yaw); return (math.cos(t),-math.sin(t))  # where local +x goes
def off(x,z,yaw,a,b): s,f=side(yaw),way(yaw); return (x+s[0]*a+f[0]*b,z+s[1]*a+f[1]*b)
def solid_l(x,z,yaw,a,b,w,d,h=6):
    c=off(x,z,yaw,a,b); q=abs(math.sin(math.radians(yaw)))>.5; solid(c[0],c[1],d if q else w,w if q else d,h)
def inroad(x,z,g=0): return any(a-g<x<b+g and c-g<z<d+g for a,b,c,d in ROAD)
def eroded(x,z,e): 
    return all(inroad(x+a*e*.999,z+b*e*.999) for a in(-1,0,1) for b in(-1,0,1))
def grid(f,xs,zs):
    """edges between inside and outside: runs (axis,const,lo,hi,normal toward outside)"""
    xs,zs=sorted(set(xs)),sorted(set(zs)); I=[[f((xs[i]+xs[i+1])/2,(zs[j]+zs[j+1])/2) for j in range(len(zs)-1)] for i in range(len(xs)-1)]
    g=lambda i,j:0<=i<len(xs)-1 and 0<=j<len(zs)-1 and I[i][j]; E=[]
    for i in range(len(xs)):
        for s in(1,-1):
            cur=None
            for j in range(len(zs)-1):
                hit=(g(i-1,j) and not g(i,j)) if s==1 else (g(i,j) and not g(i-1,j))
                if hit:
                    if cur and cur[3]==zs[j]: cur[3]=zs[j+1]
                    else: cur=['x',xs[i],zs[j],zs[j+1],s]; E.append(cur)
    for j in range(len(zs)):
        for s in(1,-1):
            cur=None
            for i in range(len(xs)-1):
                hit=(g(i,j-1) and not g(i,j)) if s==1 else (g(i,j) and not g(i,j-1))
                if hit:
                    if cur and cur[3]==xs[i]: cur[3]=xs[i+1]
                    else: cur=['z',zs[j],xs[i],xs[i+1],s]; E.append(cur)
    return E,xs,zs,I
X=[v for r in ROAD for v in r[:2]]; Zs=[v for r in ROAD for v in r[2:]]
spur=lambda x,z:SPUR[0]<x<SPUR[1] and SPUR[2]<z<SPUR[3]
kerbs,_,_,_=grid(lambda x,z:inroad(x,z) or spur(x,z),X+[200,214],Zs+[489,511])
kerbs=[e for e in kerbs if not(e[0]=='x' and e[1]==214)]
walk=lambda x,z:not spur(x,z) and not inroad(x,z) and inroad(x,z,10) and (x>-74 or z>100)
outer,wx,wz,WI=grid(lambda x,z:inroad(x,z,10) and (x>-74 or z>100),[v+s for v in X for s in(-10,0,10)],[v+s for v in Zs for s in(-10,0,10)])
# --- ground -----------------------------------------------------------------
def patch(a,b,c,d,y,mat,col,step,var):
    nx,nz=max(1,round((b-a)/step)),max(1,round((d-c)/step))
    def shade(x,z):
        q=random.Random(int(x*7)*100003+int(z*7)); return mul(col,1-var+2*var*(.5+.25*math.sin(x*.07+z*.031)+.25*math.sin(z*.09-x*.05))-var*.5*q.random())
    for i in range(nx):
        for j in range(nz):
            x0,x1=a+(b-a)*i/nx,a+(b-a)*(i+1)/nx; z0,z1=c+(d-c)*j/nz,c+(d-c)*(j+1)/nz
            P=[(x0,y,z1),(x1,y,z1),(x1,y,z0),(x0,y,z0)]; ck((x0+x1)/2,(z0+z1)/2).poly(P,[shade(p[0],p[2]) for p in P],mat,flat=True)
xs,zs=sorted(set(X)),sorted(set(Zs)); patch(*SPUR,0,'bricks',(246,240,232),11,.09)
for i in range(len(xs)-1):
    for j in range(len(zs)-1):
        if inroad((xs[i]+xs[i+1])/2,(zs[j]+zs[j+1])/2): patch(xs[i],xs[i+1],zs[j],zs[j+1],0,'bricks',(246,240,232),11,.09)
decks=[]
for j in range(len(wz)-1):
    i=0
    while i<len(wx)-1:
        f=lambda k:walk((wx[k]+wx[k+1])/2,(wz[j]+wz[j+1])/2)
        if f(i):
            k=i
            while k+1<len(wx)-1 and f(k+1): k+=1
            decks.append([wx[i],wx[k+1],wz[j],wz[j+1]]); i=k
        i+=1
ch=True
while ch:
    ch=False
    for a in decks:
        for b in decks:
            if a is not b and a[0]==b[0] and a[1]==b[1] and a[3]==b[2]: a[3]=b[3]; decks.remove(b); ch=True; break
        if ch: break
plan['deck']=decks
for a,b,c,d in decks: patch(a,b,c,d,.45,'stones',(236,226,206),10,.07)
def corner(ax,c,s,e,w):
    if ax=='z' and e==214: return False
    p=(c+s,e+w) if ax=='x' else (e+w,c+s); return inroad(*p)
for ax,c,lo,hi,s in kerbs:
    if ax=='x' and c==-74: continue
    n=max(1,round((hi-lo)/4.5)); 
    for i in range(n):
        a,b=lo+(hi-lo)*i/n,lo+(hi-lo)*(i+1)/n; col=[hexc('d9493c'),hexc('fbf3df')][i%2]; e=.54
        def P(t,o,y):
            for e_,w_ in((lo,-1),(hi,1)):
                if t==e_: t=t+(-w_*o if corner(ax,c,s,e_,w_) else w_*o); break
            return (c+s*o,y,t) if ax=='x' else (t,y,c+s*o)
        for (o0,y0),(o1,y1),k in(((-e,.02),(0,.47),.93),((0,.47),(1.0,.49),1.03)):
            q=[P(a,o0,y0),P(b,o0,y0),P(b,o1,y1),P(a,o1,y1)]
            up=(q[1][0]-q[0][0])*(q[2][2]-q[1][2])-(q[1][2]-q[0][2])*(q[2][0]-q[1][0])
            ck(q[0][0],q[0][2]).poly(q if up<0 else q[::-1],mul(col,k),flat=True)
# --- rounds, islands, pond --------------------------------------------------
def disc(m,x,z,r0,r1,y,col,mat='plain',n=40,y1=None):
    y1=y if y1 is None else y1
    for i in range(n):
        a,b=2*math.pi*i/n,2*math.pi*(i+1)/n; p=lambda r,t,h:(x+r*math.sin(t),h,z+r*math.cos(t)); c=col(i) if callable(col) else col
        q=[p(r1,a,y1),p(r1,b,y1),p(r0,b,y),p(r0,a,y)] if r0>0 else [p(r1,a,y1),p(r1,b,y1),(x,y,z)]
        m.poly(q,c,mat,flat=True)
def isle(x,z,r):
    m=ck(x,z); st=lambda i:[hexc('d9493c'),hexc('fbf3df')][(i//2)%2]
    disc(m,x,z,r,r+.6,.6,st,y1=.02,n=56); disc(m,x,z,r-.9,r,.62,st,n=56); disc(m,x,z,0,r-.9,.58,(236,240,226),'grass',56); plan['round'].append([x,z,r,.6])
for x,z,r,_ in ISLE: isle(x,z,r)
def labelw(x,y,z,yaw,t,w,h,c,r=0): plan['label'].append(dict(p=[round(x,2),round(y,2),round(z,2)],yaw=yaw,r=r,t=t,w=w,h=h,c=[round(v/255,3) for v in c]))
def balepile(m,rows,seed=0,s=2.6,strap=RED):
    q=random.Random(seed)
    for i,(x,y,z) in enumerate(rows):
        with m.at(T(x*s*1.45,y*s*.8+.0,z*s)@RY(q.uniform(-4,4))): m.box((0,s*.4,0),(s*1.4,s*.78,s*.94),HAYC,'hay'); [m.box((k*s*.4,s*.4,0),(.14,s*.8,s*.97),strap) for k in(-1,1)]
def tree(m,h,col,fruit=None,seed=0):
    q=random.Random(seed); m.cyl((0,0,0),(0,h*.5,0),h*.075,hexc('7d5230'),r2=h*.05,n=8,cap=False)
    B=[(0,h*.72,0,h*.30),(h*.2,h*.56,h*.08,h*.22),(-h*.2,h*.58,-.04*h,h*.23),(.02*h,h*.55,h*.2,h*.2),(-.04*h,h*.6,-h*.2,h*.21)]
    for i,(x,y,z,r) in enumerate(B): m.ball((x,y,z),(r,r*.86,r),mul(col,1-.05*(i%3)),12,8)
    if fruit:
        for i in range(12): x,y,z,r=B[i%5]; a=q.uniform(0,6.28); e=q.uniform(-.5,.6); m.ball((x+r*math.cos(e)*math.sin(a),y+r*.86*math.sin(e),z+r*math.cos(e)*math.cos(a)),h*.034,fruit,6,4)
def fence(m,L,col=hexc('fbf3df'),h=2.6):
    n=max(1,round(L/5))
    for i in range(n+1): x=-L/2+L*i/n; m.box((x,h/2,0),(.42,h,.42),col); m.lathe_=0; m.ball((x,h+.12,0),.28,RED,8,5)
    for y in(.38,.75): m.box((0,h*y,0),(L,.3,.16),mul(col,.96))
def sunflower(m,x,z,h,lean=0):
    m.cyl((x,0,z),(x+lean,h,z+.2),.1,GREEN,n=5,cap=False); leaf(m,T(x+lean*.4,h*.45,z)@RY(70),.9); leaf(m,T(x+lean*.5,h*.55,z)@RY(-80),.9)
    with m.at(T(x+lean,h,z+.3)@RX(12)): m.slab([((1.0 if k%2 else .62)*math.cos(math.pi*k/9),(1.0 if k%2 else .62)*math.sin(math.pi*k/9)) for k in range(18)],-.05,.05,hexc('ffcb2e')); m.ball((0,0,.06),(.5,.5,.16),hexc('6b4020'),10,5)
def scarecrow(m,seed=0):
    q=random.Random(seed); sh=[BLUE,RED,GREEN,PURPLE][seed%4]
    m.cyl((0,0,0),(0,8,0),.2,WOOD,n=7); m.cyl((-2.7,5.6,0),(2.7,5.6,0),.17,WOOD,n=7)
    m.lathe([(0,0)]*1+[(0,0)],sh) if 0 else None
    with m.at(T(0,3.4,0)): m.lathe([(.95,0),(.8,1.4),(.95,2.5),(.35,2.9)],sh,12,sq=(1,.7))
    for k in(-1,1): m.cyl((k*.5,5.6,0),(k*2.3,5.5,0),.5,sh,r2=.42,n=9); m.cyl((k*2.3,5.5,0),(k*2.8,5.3,0),.3,hexc('ebc95f'),r2=.5,n=7); m.cyl((k*.42,3.5,0),(k*.5,1.2,0),.42,hexc('52606f'),n=9); m.cyl((k*.5,1.2,0),(k*.5,.7,0),.3,hexc('ebc95f'),r2=.5,n=7)
    m.ball((0,7.2,0),(.95,.95,.9),(252,240,214),14,9,mat='plain'); eyes(m,(0,7.4,.75),.5,1.2); smile(m,(0,6.95,.84),.8,.8)
    with m.at(T(0,7.8,0)@RZ(8)): m.lathe([(1.6,0),(1.6,.12),(.85,.25),(.55,1.5),(0,1.7)],hexc('c9964c'),14)
def silo(m,h,c,cap):
    m.lathe([(4.1,0),(4.1,1),(3.7,1.2),(3.7,h)],lambda i,j:c,20,mat='corrugated'); m.lathe([(4.1,h),(3.6,h+2),(2,h+3.4),(0,h+3.9)],cap,20)
    for q in(.3,.62,.94): m.lathe([(3.74,h*q-.5),(3.85,h*q),(3.74,h*q+.5)],cap,20)
    eyes(m,(0,h*.72,3.75),1.5,1.35); smile(m,(0,h*.6,3.8),2.0,1.4)
def windmill(m,h):
    for a in(-1,1):
        for b in(-1,1): m.cyl((a*1.9,0,b*1.9),(a*.4,h,b*.4),.16,hexc('8c97a5'),n=5,cap=False)
    for q in(.25,.5,.75): w=1.9-1.5*q; [m.box((0,h*q,k*w),(2*w,.16,.16),hexc('8c97a5')) or m.box((k*w,h*q,0),(.16,.16,2*w),hexc('8c97a5')) for k in(-1,1)]
    m.box((0,h+.3,-.6),(1.1,1.1,2.4),RED); m.slab([(-.1,h-.2),(.1,h-.2),(.1,h+1.6),(-.1,h+1.6)],-3.6,-1.6,RED)
def blades(r,col=CREAM,alt=RED):
    m=Mesh(); m.ball((0,0,0),.5,GOLD,9,6)
    for i in range(10):
        with m.at(RZ(36*i)@RY(24)): c=col if i%2 else alt; q=[(-.18,.7,0),(.18,.7,0),(.75,r,0),(-.75,r,0)]; m.poly(q,c); m.poly(q[::-1],mul(c,.8))
    m.ring((0,0,0),r*.72,.07,hexc('8c97a5'),18,4,'z'); return m
def stall(m,k,w=10):
    a,b,g=[(RED,CREAM,'pumpkin'),(GREEN,CREAM,'apple'),(BLUE,GOLD,'melon'),(ORANGE,CREAM,'jam'),(PURPLE,CREAM,'corn'),(TEAL,CREAM,'pie'),(hexc('d98a1e'),CREAM,'egg')][k%7]
    for x in(-w/2,w/2):
        for z,h in((-2.4,8.2),(2.0,6.9)): m.cyl((x,0,z),(x,h,z),.18,WOOD,n=6,cap=False)
    m.box((0,1.4,.2),(w-.4,2.8,3.2),WOOD,'boards',top=mul(WOOD,1.1)); m.box((0,2.95,.3),(w+.2,.25,3.7),mul(WOOD,.8))
    n=10
    for i in range(n):
        x0,x1=-w/2-.7+(w+1.4)*i/n,-w/2-.7+(w+1.4)*(i+1)/n; c=a if i%2 else b
        for q in([(x0,6.7,2.9),(x1,6.7,2.9),(x1,8.7,-2.9),(x0,8.7,-2.9)],): m.poly(q,c); m.poly(q[::-1],mul(c,.75))
        f=[(x0,6.7,2.9),((x0+x1)/2,5.75,2.95),(x1,6.7,2.9)]; m.poly(f,c); m.poly(f[::-1],c)
    for i in range(3): 
        with m.at(T(-w/3+i*w/3,3.05,.4)): m.box((0,.25,0),(w/3-.5,.5,2.5),mul(WOOD,.72),'boards'); heap(m,(0,.45,0),w/3-1.5,1.4,lambda p,j:goods(g,m,p,.62,j+i),7,k*3+i)
def goat(m,c=CREAM,horn=True,look=0):
    m.ball((0,2.3,0),(1.0,1.0,1.7),c,12,8)
    for a in(-1,1):
        for b in(-1,1): m.cyl((a*.55,0,b*1.0),(a*.55,1.8,b*1.0),.2,mul(c,.92),n=6); m.cyl((a*.55,0,b),(a*.55,.35,b),.24,DARK,n=6)
    with m.at(T(0,3.6,1.6)@RY(look)):
        m.tube([(0,-1.0,-.3),(0,0,0)],.55,c,8); m.ball((0,.25,.35),(.62,.68,.9),c,12,8); m.ball((0,.02,1.05),(.42,.36,.35),mix(c,PINK,.5),9,6); eyes(m,(0,.62,.95),.42,1.5)
        for k in(-1,1):
            m.ball((k*.85,.35,.1),(.5,.18,.28),mul(c,.88),8,5)
            if horn: m.tube([(k*.3,.8,.1),(k*.42,1.5,-.1),(k*.5,1.8,-.6)],[.16,.12,.05],hexc('a08a68'),6)
        if horn: m.lathe_=0; m.cyl((0,-.3,.9),(0,-1.1,.8),.22,WHITE,r2=.02,n=6)
    m.ball((0,3.0,-1.7),(.2,.45,.2),c,6,5)
def lamp(m,arm=1):
    """a pitchfork stuck in the pavement with a lantern on it"""
    m.lathe([(.85,0),(.7,.6),(.35,.9),(0,1)],hexc('5a6472'),10); pitchfork(m,T(0,.5,0)@RZ(0),13.4,hexc('8d97a6'),hexc('b0713a'))
    m.tube([(0,8.0,0),(0,8.7,arm*1.5),(0,8.5,arm*2.6)],.12,hexc('5a6472'),6)
    with m.at(T(0,6.3,arm*2.6)): m.cyl((0,1.7,0),(0,2.2,0),.05,DARK,n=4); m.lathe([(0,0),(.45,.05),(.6,.3),(.6,1.3),(.75,1.4),(.2,1.9),(0,1.9)],lambda i,j:hexc('ffe58c') if i==2 else hexc('c2372c'),10)
def bench(m):
    for x in(-2,2): m.box((x,.75,0),(.3,1.5,1.5),hexc('5a6472'))
    for i in range(3): m.box((0,1.6,-.6+i*.55),(5.4,.18,.45),[RED,CREAM][i%2]); m.box((0,2.2+i*.55,-.95),(5.4,.42,.16),[RED,CREAM][i%2])
def board_post(m,w,h,y,col,postc=WOOD):
    for k in(-1,1): m.cyl((k*w*.36,0,-.3),(k*w*.36,y+h/2+.6,-.3),.32,postc,n=7); m.cyl((k*w*.36,0,-3.4),(k*w*.36,y,-.5),.2,mul(postc,.85),n=5)
    m.box((0,y,0),(w,h,.4),CREAM,'boards'); 
    for k in(-1,1): m.box((0,y+k*h/2,0),(w+.6,.45,.6),col); m.box((k*w/2,y,0),(.45,h+.4,.6),col)
    for i in range(7): m.ball((-w/2+w*i/6,y+h/2+.45,.1),.24,hexc('fff0a8'),6,4)
# --- landmarks --------------------------------------------------------------
def moving(name,mesh,pos,**kw):
    parts.append(dict(name=name,mesh=mesh,pos=pos)); 
    if kw: plan['move'].append(dict(n=name,**kw))
# the World's Largest Pitchfork
x,z,r,_=ISLE[0]
with put(x,z,0,.58) as _m:
    m=ck(x,z)
    m.lathe([(9.5,0),(9.2,3.2),(7.6,6.4),(4.6,8.6),(1.8,9.6),(0,9.8)],HAYC,22,mat='hay',smooth=True)
    pitchfork(m,T(0,3,0)@RZ(-7),41,hexc('9aa6b8'),hexc('c07a3c'))
    for i in range(16):
        a=i*.41; [m.cyl((9*math.sin(a*2.4),.2,9*math.cos(a*2.4)),(11.5*math.sin(a*2.4+.2),.1,11.5*math.cos(a*2.4+.2)),.12,hexc('e8bf55'),n=4)]
    with m.at(T(0,0,11.5)): 
        pass
    for a in range(0,360,45):
        with m.at(RY(a+22)@T(0,0,15.6)): pumpkin(m,(0,0,0),1.35,[ORANGE,hexc('f3a531')][a//45%2],face=a//45%2==0,n=12)
for yaw in(-90,0,180):
    p=off(x,z,yaw,0,10.6)
    with put(p[0],p[1],yaw,.58): board_post(ck(p[0],p[1]),12.4,3.6,3.6,RED)
    q=off(x,z,yaw,0,10.6+.3); labelw(q[0],.58+3.6,q[1],yaw,"WORLD'S LARGEST PITCHFORK",11.2,2.9,hexc('8a2b20'))
solid(x,z,21,21,16)
# the wheel: rides that stay upright are hung by the street's own script
x,z,r,_=ISLE[1]; hub=21.5; rad=16.0
with put(x,z,90,.58):
    m=ck(x,z)
    for s in(-1,1):
        for k in(-1,1): m.cyl((k*10,0,s*5.6),(0,hub,s*3.4),.7,[RED,BLUE][s>0],r2=.5,n=9)
        m.box((0,.5,s*5.6),(23,1,2.2),hexc('8a939f')); m.ball((0,hub,s*3.5),(1.4,1.4,.7),GOLD,12,7)
        for q in(.35,.68): m.box((0,hub*q,s*(5.6-2.2*q)),(20*(1-q),.4,.4),CREAM)
    m.cyl((0,hub,-3.6),(0,hub,3.6),.6,hexc('6a7482'),n=10)
    m.box((0,1.2,0),(9,2.4,6.4),hexc('c98d4b'),'boards'); bunting(m,(-17,7,14),(17,7,14),1.6,16); [m.cyl((k*17,0,14),(k*17,7.4,14),.22,WOOD,n=6) for k in(-1,1)]
wm=Mesh(); wm.push(RY(90))
for s in(-1,1):
    for q,c in((rad,RED),(rad*.62,CREAM)): wm.ring((0,0,s*2.6),q,.26,c,40,5,'z')
    for i in range(10): t=2*math.pi*i/10; wm.cyl((0,0,s*2.6),(rad*math.sin(t),rad*math.cos(t),s*2.6),.18,[GOLD,CREAM][i%2],n=5,cap=False)
    wm.cyl((0,0,s*2.4),(0,0,s*3.0),1.8,GOLD,n=16); wm.star((0,0),1.5,s*3.02,RED) if s>0 else None
    for i in range(20): t=2*math.pi*i/20; wm.ball((rad*math.sin(t),rad*math.cos(t),s*2.95),.26,hexc('fff0a8'),6,4)
for i in range(10): t=2*math.pi*i/10; wm.cyl((rad*math.sin(t),rad*math.cos(t),-2.6),(rad*math.sin(t),rad*math.cos(t),2.6),.16,hexc('6a7482'),n=5)
moving('spin_wheel',wm,(x,.58+hub,z),axis=[1,0,0],speed=.22)
for i in range(10):
    g=Mesh(); g.push(RY(90)); k=i%5; g.cyl((0,0,0),(0,-1.4,0),.14,hexc('6a7482'),n=5)
    with g.at(T(0,-4.6,0)):
        if k==0: pumpkin(g,(0,0,0),2.0,face=True,n=14)
        elif k==1: apple(g,(0,0,0),2.0,RED)
        elif k==2: g.ball((0,1.6,0),(1.9,1.6,1.9),PINK,14,9); g.cyl((0,1.7,1.6),(0,1.7,2.3),.6,mul(PINK,.85),n=10); eyes(g,(0,2.5,1.4),.5,1.5); [g.cyl((a*1.1,2.7,.3),(a*1.4,3.6,.4),.5,PINK,r2=.05,n=6) for a in(-1,1)]
        elif k==3: melon(g,(0,0,0),1.7,14)
        else: g.ball((0,1.7,0),(1.7,1.7,1.7),lambda a,b:GOLD if a%2 else DARK,14,8); eyes(g,(0,2.1,1.35),.6,1.3); [g.ball((a*1.5,3.0,-.3),(.9,.5,.3),hexc('e6f4ff'),8,5) for a in(-1,1)]
    a=360*i/10; parts.append(dict(name='seat_%d'%i,mesh=g,pos=(x,.58+hub+rad*math.cos(math.radians(a)),z-rad*math.sin(math.radians(a)))))
    plan['wheel'].append(dict(n='seat_%d'%i,hub=[x,.58+hub,z],side=[0,0,-1],r=rad,turn=round(math.radians(a),5)))
solid(x,z,15,24,20); solid(x+14,z,.9,35)
# the merry-go-round at the end
x,z,r,_=ISLE[2]
with put(x,z,0,.58):
    m=ck(x,z); m.lathe([(13.4,0),(13.4,1.1),(12.6,1.25),(0,1.25)],lambda i,j:([RED,CREAM][j%2] if i==0 else hexc('d9a05c')),32,smooth=False); m.cyl((0,1,0),(0,16,0),2.3,CREAM,n=16)
    for i in range(8): t=math.radians(45*i); m.star((2.2*math.sin(t),6),.01,2.2,GOLD) if 0 else None
top=Mesh(); top.lathe([(13.6,11.0),(13.6,13.0)],lambda i,j:[GOLD,RED][j%2],32,smooth=False); top.lathe([(14.0,13.0),(8,16.4),(3,18.6),(.4,21.5)],lambda i,j:[RED,CREAM][(j//2)%2],32); top.lathe([(0,11.3),(13.6,11.0)],mul(CREAM,.8),32); top.ball((0,22,0),1.0,GOLD,12,8)
for i in range(32): t=2*math.pi*(i+.5)/32; top.ball((13.75*math.sin(t),12,13.75*math.cos(t)),.3,hexc('fff0a8'),6,4)
for i in range(8):
    with top.at(RY(45*i)@T(10.2,0,0)):
        top.cyl((0,1.3,0),(0,11.2,0),.16,GOLD,n=7)
        with top.at(T(0,2.6+1.1*(i%2),0)@S(1.15)):
            if i%4==0: goat(top,CREAM)
            elif i%4==1: goat(top,PINK,False); top.cyl((0,3.65,2.6),(0,3.65,2.9),.3,mul(PINK,.8),n=8)
            elif i%4==2: goat(top,hexc('b9824d')); 
            else: top.ball((0,2.6,0),(1.3,1.3,1.8),WHITE,12,8); top.tube([(0,3.2,1.2),(0,4.8,1.6)],[.7,.6],WHITE,8); top.ball((0,4.9,1.6),.75,WHITE,10,7); top.ball((0,5.7,1.6),(.18,.4,.5),RED,7,5); top.cyl((0,4.8,2.2),(0,4.7,2.8),.22,GOLD,r2=.02,n=6); eyes(top,(0,5.2,2.15),.4,1.2)
            top.box((0,3.5,-.1),(1.5,.35,1.1),[BLUE,RED,GREEN,PURPLE][i%4])
moving('spin_ride',top,(x,.58,z),axis=[0,1,0],speed=.3)
solid(x,z,24,24,16)
# --- shops ------------------------------------------------------------------
def run_yaw(ax,s): return {('z',-1):0,('z',1):180,('x',-1):90,('x',1):-90}[(ax,s)]
info=json.load(open('shops_info.json')); keys=['%s_%d'%(k,v) for k,(f,n) in shops.KINDS.items() for v in range(n)]
order=[]; kinds=list(shops.KINDS)
for v in range(3): order+=['%s_%d'%(k,v) for k in kinds if v<shops.KINDS[k][1]]
perm=[0,9,6,3,11,2,12,8,5,7,1,10,4]   # neighbours differ
order=[order[i] for i in perm]+[order[i] for i in range(13,26)][3:]+[order[i] for i in range(13,16)]+order[26:]
runs=[e for e in outer if not(e[0]=='x' and e[1]==-74 and e[2]<100)]
def spots(sp):
    P=[]
    for ax,c,lo,hi,s in runs:
        L=hi-lo; free=[(lo+9,hi-9)]
        if ax=='z' and abs(c)<22 and lo<-60: free=[(-52,hi-9)]
        if ax=='z' and c==249 and s==-1: free=[(lo+9,POND[0]-26),(POND[0]+26,hi-9)]
        if ax=='z' and c==291 and s==1: free=[(lo+9,HQ[0]-26),(HQ[0]+26,hi-9)]
        for a,b in free:
            if b-a<9: continue
            n=int((b-a)/sp+.55)
            for i in range(n): t=a+(b-a)*(i+.5)/n; P.append((ax,c,s,t))
    Q=[]
    for ax,c,s,t in P:
        yaw=run_yaw(ax,s); p=(c,t) if ax=='x' else (t,c); f=off(p[0],p[1],yaw,0,-6.2); q=abs(math.sin(math.radians(yaw)))>.5; hw,hd=(6.4,7.2) if q else (7.2,6.4)
        if any(abs(f[0]-g[0])<hw+g[2]+1 and abs(f[1]-g[1])<hd+g[3]+1 for g in Q) or inroad(f[0],f[1],16): continue
        Q.append((f[0],f[1],hw,hd,p,yaw))
    return Q
sp=60.0
while len(spots(sp))<36 and sp>20: sp-=.25
S36=spots(sp); print('spacing',sp,'shops',len(S36))
def along(p): # distance along the street
    best=None; d0=0
    for a,b in zip(CLINE,CLINE[1:]):
        L=math.hypot(b[0]-a[0],b[1]-a[1]); t=max(0,min(L,((p[0]-a[0])*(b[0]-a[0])+(p[1]-a[1])*(b[1]-a[1]))/L)); q=(a[0]+(b[0]-a[0])*t/L,a[1]+(b[1]-a[1])*t/L); d=math.hypot(p[0]-q[0],p[1]-q[1])
        if best is None or d<best[0]: best=(d,d0+t)
        d0+=L
    return best[1]
S36=sorted(S36,key=lambda q:along(q[4])); S36=S36[:36]; row=[]
i=next(i for i,q in enumerate(S36) if q[4]==(210,500.0)); S36[i]=S36[i][:4]+((210,533.0),S36[i][5])   # moves over for the gate
i=next(i for i,e in enumerate(runs) if e[0]=='x' and e[1]==210); e=runs[i]; runs[i:i+1]=[[e[0],e[1],e[2],482.0,e[4]],[e[0],e[1],518.0,e[3],e[4]]]
for b,(q,key) in enumerate(zip(S36,order),1):
    (px,pz),yaw=q[4],q[5]; f=info[key]; plan['place'].append(dict(b=b,d=f['d'],m=key,p=[round(px,3),.42,round(pz,3)],s=1,sign=f['sign'],w=f['w'],yaw=yaw)); row.append((px,pz,yaw,f['w'],key))
# --- clutter by the doors, which leaves with the shop -------------------------
for b,(px,pz,yaw,w,key) in enumerate(row,1):
    m=Mesh(); q=random.Random(b*17); kind=key[:-2]; g=dict(honey='hive',fork='barn').get(kind,kind)
    if g=='cider': g='apple'
    if g in('tent','pig','barn'): g=['pumpkin','melon','corn','apple'][b%4]
    for k in(-1,1):
        t=q.choice(['crate','barrel','bale','cart']) if k>0 else q.choice(['crate','barrel','pot']); ax=k*q.uniform(5.2,6.4)
        with m.at(T(px,.45,pz)@RY(yaw)@T(ax,0,q.uniform(1.5,2.2))@RY(q.uniform(-12,12))):
            if t=='crate': crate(m,T(0,0,0),2.6,1.5,1.9); heap(m,(0,1.2,0),1.7,1.0,lambda p,i:goods(g,m,p,.55,i),9,b)
            elif t=='barrel': barrel(m,(0,0,0),1.1,2.6); heap(m,(0,2.4,0),1.0,1.0,lambda p,i:goods(g,m,p,.45,i),6,b)
            elif t=='bale': m.box((0,.95,0),(2.9,1.9,1.9),HAYC,'hay'); [m.box((c*.8,.95,0),(.14,1.95,1.95),RED) for c in(-1,1)]; pumpkin(m,(.2,1.9,0),.8,face=True,n=12)
            elif t=='cart':
                m.slab([(-1.6,1.1),(-1.1,.6),(1.0,.6),(1.5,1.8),(-1.6,1.8)],-.9,.9,RED); m.cyl((1.6,.55,-.15),(1.6,.55,.15),.55,DARK,n=12); [m.cyl((-1.2,1.0,s*.8),(-3.2,1.7,s*.8),.09,WOOD,n=5) for s in(-1,1)]; heap(m,(0,1.7,0),1.8,.9,lambda p,i:goods(g,m,p,.5,i),8,b)
            else: m.lathe([(.7,0),(1.0,1.3),(1.1,1.4),(.9,1.4),(0,1.3)],hexc('c96f43'),12); [m.ball((.55*math.sin(a),1.75+.2*(a%2),.55*math.cos(a)),.36,[PINK,GOLD,WHITE,PURPLE,RED][a],7,5) for a in range(5)]
    parts.append(dict(name='front_%d'%b,mesh=m,pos=None)); plan['front'].append(dict(b=b,n='front_%d'%b))
def on(ax,c,t): return (c,t) if ax=='x' else (t,c)
# --- the gaps between shops ---------------------------------------------------
gaps=[]
for ax,c,lo,hi,s in runs:
    yaw=run_yaw(ax,s); here=sorted((( p[1] if ax=='x' else p[0]),p[3]) for p in row if (p[0]==c if ax=='x' else p[1]==c) and p[2]==yaw and lo<=(p[1] if ax=='x' else p[0])<=hi)
    marks=[(lo,lo)]+[(t-w/2,t+w/2) for t,w in here]+[(hi,hi)]
    if ax=='z' and c==249 and s==-1: marks.append((POND[0]-18,POND[0]+18))
    if ax=='z' and c==291 and s==1: marks.append((HQ[0]-21,HQ[0]+21))
    marks.sort(); 
    for a,b in zip(marks,marks[1:]):
        if b[0]-a[1]>3: gaps.append((ax,c,s,yaw,a[1],b[0]))
    # the line nobody walks past, broken only for the pond
    segs=[(lo,hi)]
    if ax=='z' and c==249 and s==-1: segs=[(lo,POND[0]-16),(POND[0]+16,hi)]
    for a,b in segs:
        if a==lo and not inroad(*on(ax,c+s,lo-1),10): a-=1.5
        if b==hi and not inroad(*on(ax,c+s,hi+1),10): b+=1.5
        mid=(a+b)/2; k=c+s*1.0
        solid(*( (k,mid,.8,b-a) if ax=='x' else (mid,k,b-a,.8)),h=8)
E,lx,lz,LI=grid(lambda x,z:eroded(x,z,5) and (x>-50 or z>100),[v+s for v in X for s in(-5,0,5)]+[-50],[v+s for v in Zs for s in(-5,0,5)])
adj={}
for ax,c,lo,hi,s in E:
    a,b=on(ax,c,lo),on(ax,c,hi); adj.setdefault(a,[]).append(b); adj.setdefault(b,[]).append(a)
assert all(len(v)==2 for v in adj.values()),'lane is not one loop'
start=min(adj,key=lambda p:(p[0],-p[1])); loop=[start]; prev=None
while True:
    n=[p for p in adj[loop[-1]] if p!=prev]; nxt=n[0]; prev=loop[-1]
    if nxt==start: break
    loop.append(nxt)
if len(loop)!=len(adj): print('LOOP',loop,'REST',[p for p in adj if p not in loop]); raise SystemExit(1)
def lane_at(px,pz,yaw):
    h=off(px,pz,yaw,0,6.6); f=way(yaw)
    for a,b in zip(loop,loop[1:]+loop[:1]):
        if a[0]==b[0] and abs(f[0])>.5 and min(a[1],b[1])<=pz<=max(a[1],b[1]) and 0<(a[0]-h[0])*f[0]<16: return (a[0],pz)
        if a[1]==b[1] and abs(f[1])>.5 and min(a[0],b[0])<=px<=max(a[0],b[0]) and 0<(a[1]-h[1])*f[1]<16: return (px,a[1])
sheds=[]; shed_try=sorted([g for g in gaps if g[5]-g[4]>=10.5],key=lambda g:along(on(g[0],g[1],(g[4]+g[5])/2)))
last=-99
for g in shed_try:
    p=on(g[0],g[1],(g[4]+g[5])/2); d=along(p)
    if any(math.hypot(p[0]-u[0],p[1]-u[1])<62 for u in sheds) or (abs(p[0]-HQ[0])<34 and 240<p[1]<300) or p[0]<-40 and abs(p[1])<30 or lane_at(p[0],p[1],g[3]) is None: continue
    sheds.append((p[0],p[1],g[3],g))
BOARDS=[("GOURD VIBES ONLY",ORANGE),("PIG RACES AT NOON",hexc('c9506e')),("CORN MAZE: GOOD LUCK",GREEN),("LETTUCE ENTERTAIN YOU",hexc('3f7f3a')),("HOLD YOUR HORSES",BROWN),("COGS MUST BE THIS TALL TO LEAVE",BLUE),("PLEASE DO NOT TICKLE THE PIGS",hexc('c9506e')),("FAIR TODAY, FAIR TOMORROW",PURPLE),("THIS WAY, THAT WAY",TEAL),("HAYSTACK FOR RENT, NEEDLE INCLUDED",RED)]
nb=0; feats=['patch','board','stall','sun','pen','bales','silo','orch','stall','mill','hives','patch','board','stall']
fi=0; mill=0; prev_=None
for g in gaps:
    if g[0]=='z' and prev_ and prev_[1]==210: fi,nb,mill=68,4,5   # so the gate changes nothing farther along
    prev_=g
    ax,c,s,yaw,a,b=g; L=b-a; mid=(a+b)/2; p=on(ax,c,mid); shed=next((u for u in sheds if u[3] is g),None)
    slots=[(a,b)] if L<34 else ([(a,mid),(mid,b)] if L<64 else [(a,a+L/3),(a+L/3,b-L/3),(b-L/3,b)])
    if shed:
        h=[(a,mid-4.6),(mid+4.6,b)] ; slots=[t for t in h if t[1]-t[0]>5]
    for a1,b1 in slots:
        w=b1-a1; q=on(ax,c,(a1+b1)/2); f=None
        for _ in range(len(feats)):
            f=feats[fi%len(feats)]; fi+=1
            if w>=dict(patch=9,board=15,stall=12.5,sun=5,pen=16,bales=8,silo=10,orch=12,mill=8,hives=9)[f]: break
        else: f='sun'
        o=off(q[0],q[1],yaw,0,-.7)
        if inroad(o[0],o[1],9): continue
        with put(o[0],o[1],yaw,.42):
            m=ck(o[0],o[1]); rr=random.Random(fi*7)
            if f=='patch':
                fence(m,w-1.2)
                for i in range(int(w*.55)): r_=rr.uniform(.7,1.5); pumpkin(m,(rr.uniform(-w/2+1.5,w/2-1.5),0,rr.uniform(-8,-2)),r_,rr.choice([ORANGE,ORANGE,hexc('f3a531'),hexc('e9e2c8')]),face=rr.random()<.35,n=12)
                for i in range(3): vx=rr.uniform(-w/2+2,w/2-2); m.tube([(vx-1.5,.15,-3-i),(vx,.4,-4-i),(vx+1.8,.12,-3.4-i)],.12,LEAF,5); leaf(m,T(vx,.4,-4-i)@RY(i*70),1.2)
                with m.at(T(rr.uniform(-1,1),0,-5)): scarecrow(m,fi)
            elif f=='board':
                t,col=BOARDS[nb%len(BOARDS)]; nb+=1; bw=min(w-2,17); tilt=[-1.5,2,0][nb%3]
                with m.at(T(0,0,-3)): board_post(m,bw,4.8,8.6,col)
                l=off(o[0],o[1],yaw,0,-3+.26); labelw(l[0],.42+8.6,l[1],yaw,t,round(bw*.9,2),3.9,mul(col,.62))
                fence(m,w-1.2); [sunflower(m,x_,-1.4+.4*(i%2),3.0+.5*(i%3)) for i,x_ in enumerate([-w/2+1.6,-w/2+3.2,w/2-3.2,w/2-1.6])]
            elif f=='stall':
                with m.at(T(0,0,-2.6)): stall(m,fi)
                crate(m,T(w/2-1.6,0,-1.8),2.2,1.3,1.7); heap(m,(w/2-1.6,1,-1.8),1.4,.9,lambda p,i:goods('apple',m,p,.5,i),7,fi)
            elif f=='sun':
                fence(m,w-1.0); [sunflower(m,-w/2+1+i*1.35,-1.3-(i%3)*.9,3.2+rr.uniform(0,1.8),rr.uniform(-.3,.3)) for i in range(int((w-1.5)/1.35))]
            elif f=='pen':
                fence(m,w-1); [m.at(T(-w/3+i*w/3.2,0,-3.4-1.3*(i%2))@RY(rr.uniform(-40,40))) and (goat(m,[CREAM,hexc('b9824d'),hexc('6a5a52')][i%3],True,rr.uniform(-25,25)),m.__exit__()) for i in range(3)]
                m.box((w/2-3,.6,-6),(3.6,1.2,1.4),WOOD,'boards'); m.box((w/2-3,1.1,-6),(3.2,.3,1.1),HAYC,'hay')
            elif f=='bales':
                n=max(1,int((w-1.5)/3.9)); rows=[(i-(n-1)/2,0,-.9) for i in range(n)]+[(i-(n-2)/2,1,-.95) for i in range(n-1)]+([(i-(n-3)/2,2,-1) for i in range(n-2)])
                balepile(m,rows,fi); pumpkin(m,(0,0,-.9+.9),.01,n=4) if 0 else None; pitchfork(m,T(w/2-1.4,0,-.5)@RX(-8),6.4)
            elif f=='silo':
                with m.at(T(0,0,-6)): silo(m,[19,23][fi%2],(232,236,240),[RED,GREEN,BLUE][fi%3])
                fence(m,w-1)
            elif f=='orch':
                fence(m,w-1); [m.at(T(x_,0,-5-2*(i%2))) and (tree(m,11+2*(i%2),hexc('5da043'),RED,fi+i),m.__exit__()) for i,x_ in enumerate([-w/4,w/4])]
                [apple(m,(rr.uniform(-w/2+1,w/2-1),0,rr.uniform(-4,-1.4)),.45,n=8) for _ in range(6)]
            elif f=='mill':
                with m.at(T(0,0,-5)): windmill(m,17)
                fence(m,w-1); mill+=1; h=off(o[0],o[1],yaw,0,-5+1.2); w_=way(yaw)
                bm=Mesh(); 
                with bm.at(RY(yaw)): bm.merge(blades(4.6,CREAM,[RED,BLUE,GREEN][mill%3]))
                moving('spin_mill_%d'%mill,bm,(round(h[0],3),.42+17.4,round(h[1],3)),axis=[round(w_[0],3),0,round(w_[1],3)],speed=2.0+.3*(mill%3))
            elif f=='hives':
                fence(m,w-1)
                for i in range(int(w/4)):
                    with m.at(T(-w/2+2.6+i*3.9,0,-3)): m.box((0,.6,0),(2.4,.3,2.4),WOOD); [m.box((k*.9,.3,j*.9),(.25,.6,.25),WOOD) for k in(-1,1) for j in(-1,1)]; m.lathe([(1.1,.75),(1.3,1.4),(1.25,2.1),(1.0,2.8),(.55,3.4),(0,3.6)],lambda i_,j_:hexc('edbd4a') if i_%2 else hexc('dba638'),14); m.ball((0,1.25,1.2),(.3,.35,.15),DARK,8,5)
                bee(m,T(0,4.6,-2),.6)
# corn all the way round behind everything
def cornwall(ax,c,lo,hi,s,depth,h=12.5):
    if c==210 and hi<500+14: hi=min(hi,483)
    if c==210 and lo>500-14: lo=max(lo,517)
    k=c+s*depth; n=max(1,round((hi-lo)/13)); 
    for i in range(n):
        a,b=lo+(hi-lo)*i/n,lo+(hi-lo)*(i+1)/n; j=R.uniform(-.8,.8); hh=h*R.uniform(.92,1.08)
        A,B=on(ax,k+j,a),on(ax,k+j,b); mm=((A[0]+B[0])/2,(A[1]+B[1])/2)
        if inroad(mm[0],mm[1],11.5) or math.hypot(mm[0]-POND[0],mm[1]-POND[1])<44: continue
        u=(b-a)/13; ck(*mm).poly([(A[0],.3,A[1]),(B[0],.3,B[1]),(B[0],.3+hh,B[1]),(A[0],.3+hh,A[1])],[(205,212,190),(205,212,190),(255,255,246),(255,255,246)],'corn',uv=[(0,1),(u,1),(u,0.02),(0,0.02)],flat=True)
for ax,c,lo,hi,s in runs:
    cornwall(ax,c,lo-12,hi+12,s,13.6); cornwall(ax,c,lo-14,hi+14,s,16.4,14)
# lawn between the sidewalk and the corn
for ax,c,lo,hi,s in runs:
    n=max(1,round((hi-lo)/16))
    for i in range(n):
        a,b=lo+(hi-lo)*i/n,lo+(hi-lo)*(i+1)/n; k0,k1=sorted((c,c+s*18)); q=(k0,k1,a,b) if ax=='x' else (a,b,k0,k1)
        patch(*q,.42,'grass',(240,246,226),18,.06)
# --- sheds, their doors for Cogs, and the lane ---------------------------------
ex={}
for i,(px,pz,yaw,_) in enumerate(sheds):
    h=off(px,pz,yaw,0,6.6); plan['outhouse'].append(dict(p=[round(h[0],3),.45,round(h[1],3)],yaw=yaw)); f=way(yaw)
    t=lane_at(px,pz,yaw)
    assert t,('no lane by shed',px,pz,yaw); hh=off(h[0],h[1],yaw,0,-1.9); ex[i]=dict(exit=[round(t[0],3),0,round(t[1],3)],pos=[round(hh[0],3),.5,round(hh[1],3)])
pts=[]
for a,b in zip(loop,loop[1:]+loop[:1]):
    L=abs(a[0]-b[0])+abs(a[1]-b[1]); stop=[0,L]+[abs(e['exit'][0]-a[0])+abs(e['exit'][2]-a[1]) for e in ex.values() if (a[0]==b[0]==e['exit'][0] and min(a[1],b[1])<=e['exit'][2]<=max(a[1],b[1])) or (a[1]==b[1]==e['exit'][2] and min(a[0],b[0])<=e['exit'][0]<=max(a[0],b[0]))]
    stop=sorted(set(round(v,3) for v in stop))
    for u,v in zip(stop,stop[1:]):
        n=max(1,round((v-u)/15.5))
        for i in range(n): t=(u+(v-u)*i/n)/L; pts.append([round(a[0]+(b[0]-a[0])*t,3),0,round(a[1]+(b[1]-a[1])*t,3)])
ln=sum(math.hypot(a[0]-b[0],a[2]-b[2]) for a,b in zip(pts,pts[1:]+pts[:1]))
cells=[]
for a,b in zip(CLINE,CLINE[1:]):
    L=math.hypot(b[0]-a[0],b[1]-a[1]); n=int(L/25)
    for i in range(1,n+1):
        t=i*25/L; p=(a[0]+(b[0]-a[0])*t,a[1]+(b[1]-a[1])*t)
        if any(math.hypot(p[0]-q[0],p[1]-q[1])<q[2]+13 for q in ISLE) or any(math.hypot(p[0]-u['pos'][0],p[1]-u['pos'][2])<20 for u in cells): continue
        cells.append(dict(height=20,width=20,pos=[round(p[0],2),0,round(p[1],2)],zone=str(7301+len(cells))))
for (x,z,r,_),half in zip(ISLE,(38,40,40)):
    for sx in(-1,1):
        for sz in(-1,1): d=half-13; cells.append(dict(height=20,width=20,pos=[x+sx*d,0,z+sz*d],zone=str(7301+len(cells))))
suits=dict(zone=7300,count=12,tracks=[25]*4,levels=[6,7,8,9],max_type=6,points=pts,edges=[[i,(i+1)%len(pts)] for i in range(len(pts))],cells=cells)
blocks=[]
for b,(px,pz,yaw,w,key) in enumerate(row,1):
    d=sorted(ex,key=lambda i:math.hypot(sheds[i][0]-px,sheds[i][1]-pz))[:2]; blocks.append(dict(block=b,title=NAMES[key][0],pos=[round(px,3),0,round(pz,3)],doors=[ex[i] for i in d],narrow=True))
# --- lamps, benches, bunting -----------------------------------------------------
lamps=[]
for ax,c,lo,hi,s in kerbs:
    if ax=='x' and c==-74: continue
    if lo>=200: continue
    L=hi-lo; n=int((L-16)/46)+1
    for i in range(n):
        t=lo+8+(L-16)*(i/(n-1) if n>1 else .5); p=on(ax,c+s*1.9,t); yaw=run_yaw(ax,s)
        if any(math.hypot(p[0]-q[0],p[1]-q[1])<20 for q in lamps) or any(math.hypot(p[0]-e['exit'][0],p[1]-e['exit'][2])<11 for e in ex.values()) or p[0]<-62: continue
        if any(math.hypot(p[0]-r_[0],p[1]-r_[1])<12.0 for r_ in row) or abs(p[0]-HQ[0])<12 and 240<p[1]<300: continue
        lamps.append(p); solid(p[0],p[1],1.3,1.3,8)
        with put(p[0],p[1],yaw,.45): lamp(ck(*p))
for i,(a,b) in enumerate(zip(CLINE,CLINE[1:])):
    L=math.hypot(b[0]-a[0],b[1]-a[1]); d=((b[0]-a[0])/L,(b[1]-a[1])/L); t=30 if i==0 else 58
    while t<L-52:
        p=(a[0]+d[0]*t,a[1]+d[1]*t); n=(-d[1],d[0]); e=[(p[0]+n[0]*k*12.9,p[1]+n[1]*k*12.9) for k in(-1,1)]
        if all(math.hypot(q[0]-r_[0],q[1]-r_[1])>11.5 for q in e for r_ in row) and all(math.hypot(q[0]-v['exit'][0],q[1]-v['exit'][2])>10 for q in e for v in ex.values()) and not(abs(p[0]-HQ[0])<15 and 240<p[1]<300) and all(math.hypot(q[0]-l[0],q[1]-l[1])>3 for q in e for l in lamps):
            m=ck(*p)
            for q in e: m.cyl((q[0],.4,q[1]),(q[0],15,q[1]),.26,CREAM,n=8); m.ball((q[0],15.2,q[1]),.55,GOLD,9,6); solid(q[0],q[1],1,1,8)
            bunting(m,(e[0][0],14.6,e[0][1]),(e[1][0],14.6,e[1][1]),1.5,16); t+=62
        else: t+=4
k=0
for ax,c,lo,hi,s in runs:
    t=lo+14
    while t<hi-12:
        p=on(ax,c-s*2.2,t); yaw=run_yaw(ax,s)
        if all(math.hypot(p[0]-r_[0],p[1]-r_[1])>12 for r_ in row) and all(math.hypot(p[0]-u[0],p[1]-u[1])>9 for u in sheds) and not(abs(p[0]-HQ[0])<22 and 240<p[1]<300) and p[0]>-54:
            with put(p[0],p[1],yaw,.45): bench(ck(*p))
            solid_l(p[0],p[1],yaw,0,0,5.6,2,4); t+=74
        else: t+=5
# --- pond ---------------------------------------------------------------------------
x,z=POND; m=ck(x,z)
disc(m,x,z,0,14,.15,hexc('3f9fd0')); disc(m,x,z,14,22,.15,lambda i:mix(hexc('5fbbe0'),hexc('3f9fd0'),.2*(i%2))); disc(m,x,z,21.4,23.4,.15,hexc('c98f55'),y1=.6); disc(m,x,z,23.4,32,.6,(240,246,226),'grass'); disc(m,x,z,32,33,.62,lambda i:[hexc('d9493c'),hexc('fbf3df')][i%2]); disc(m,x,z,33,33.6,.62,lambda i:[hexc('d9493c'),hexc('fbf3df')][i%2],y1=.05); disc(m,x,z,33.4,45,.06,(238,226,196),'stones')
patch(x-16,x+16,z+42,249,.07,'stones',(238,226,196),8,.05); plan['round'].append([x,z,33,.6])
dock=read(HAY+'/dock.glb')
for yaw,dx,dz in((0,0,18),(180,0,-18),(90,18,0),(-90,-18,0)):
    with m.at(T(x+dx,.95,z+dz)@RY(yaw)): m.merge(dock)
q0=json.load(open(HAY+'/haywire_street.json'))
for w in q0['solid']:
    if math.hypot(w[0]+54,w[2]-246)<25.5 and w[4]==3: plan['solid'].append([round(w[0]+54+x,2),1.5,round(w[2]-246+z,2),w[3],3,w[5]])
for i in range(84):
    t=2*math.pi*(i+.5)/84; px,pz=x+42.4*math.sin(t),z+42.4*math.cos(t)
    if pz>z and abs(px-x)<16: continue
    solid(px,pz,2.6,2.6,12)
for i in range(28):
    t=2*math.pi*(i+.5)/28; px,pz=x+41*math.sin(t),z+41*math.cos(t)
    if pz>z and abs(px-x)<19: continue
    with put(px,pz,math.degrees(t),.0): fence(ck(px,pz),9.0)
    for rr_ in(43.6,46):
        A=[(x+rr_*math.sin(t+k*.1125),z+rr_*math.cos(t+k*.1125)) for k in(-1,1)]; ck(px,pz).poly([(A[0][0],0,A[0][1]),(A[1][0],0,A[1][1]),(A[1][0],13,A[1][1]),(A[0][0],13,A[0][1])],[(205,212,190)]*2+[(255,255,246)]*2,'corn',uv=[(0,1),(.76,1),(.76,.02),(0,.02)],flat=True)
for k in(-1,1): solid(x+k*17.5,z+43.5,3,14,12); ck(x,249).box((x+k*17,4,248),(1.6,8,1.6),RED); ck(x,249).ball((x+k*17,8.4,248),1.1,GOLD,10,7)
m=ck(x,249); m.box((x,10,248),(26,3.6,.5),CREAM,'boards'); [m.box((x,10+k*1.8,248),(26.6,.5,.8),GREEN) for k in(-1,1)]; [m.box((x+k*13,10,248),(.5,4,.8),GREEN) for k in(-1,1)]; [m.cyl((x+k*15.5,7,248),(x+k*12.8,10,248),.3,GREEN,n=6) for k in(-1,1)]
labelw(x,10,248.3,0,"APPLE BOBBING POND",24,2.8,hexc('2c6b38'))
for i,(a,rr_) in enumerate([(35,10),(150,13),(250,9),(310,15),(95,6),(200,17)]):
    t=math.radians(a); am=Mesh(); 
    with am.at(RZ([12,-15,9,-8,14,-11][i])): apple(am,(0,-1.0,0),1.5,[RED,hexc('8cc044'),GOLD][i%3])
    if i%3==0: eyes(am,(0,.65,1.35),.6,.9)
    moving('bob_apple_%d'%i,am,(round(x+rr_*math.sin(t),2),.2,round(z+rr_*math.cos(t),2)),axis=[0,1,0],speed=1,bob=.28,phase=round(i*1.1,2)); disc(ck(x,z),x+rr_*math.sin(t),z+rr_*math.cos(t),1.7,2.2,.17,hexc('d6f1fb'),n=16)
for i in range(30):
    t=2*math.pi*i/30+.1; 
    if min(abs(math.sin(2*t)),1)<.28: continue
    for k in range(2): px,pz=x+(24+k)*math.sin(t+k*.05),z+(24+k)*math.cos(t+k*.05); m=ck(x,z); m.cyl((px,.5,pz),(px,3.6+k,pz),.08,GREEN,n=4,cap=False); m.cyl((px,3.0+k,pz),(px,4.1+k,pz),.22,hexc('7a4a26'),n=6)
plan['pond']=dict(center=[x,z],docks=16.6,fisher=[x+7.5,.6,z+29,180],reach=33)
# --- Toon HQ: a show barn with rosettes ----------------------------------------------
x,z=HQ; tip=(x,z+4.9)
with put(tip[0],tip[1],180,.42):
    m=ck(*tip); w,d,h=19,15,9.5; wall=hexc('2f7fa8'); z0=.35
    m.poly([(-w/2,0,0),(-3.05,0,0),(-3.05,h,0),(-w/2,h,0)],wall,'boards',vert=True); m.poly([(3.05,0,0),(w/2,0,0),(w/2,h,0),(3.05,h,0)],wall,'boards',vert=True); m.poly([(-3.05,7.4,0),(3.05,7.4,0),(3.05,h,0),(-3.05,h,0)],wall,'boards',vert=True); m.poly([(-3.05,0,-.35),(3.05,0,-.35),(3.05,7.4,-.35),(-3.05,7.4,-.35)],hexc('2a211b'),flat=True)
    for k in(-1,1): q=[(k*w/2,0,0),(k*w/2,0,-d),(k*w/2,h,-d),(k*w/2,h,0)]; m.poly(q[::k],wall,'boards',vert=True); m.box((k*w/2,h/2,0),(.8,h,.6),CREAM); m.box((k*3.1,3.7,.1),(.7,7.4,.7),CREAM)
    m.box((0,7.6,.1),(7.6,.7,.8),CREAM); arc=[(w/2*math.cos(math.pi*i/14),h+7*math.sin(math.pi*i/14)) for i in range(15)]; m.slab(arc,-d,0,wall,mat='boards',vert=True)
    for i in range(14):
        a,b=arc[i],arc[i+1]; g=1.07; A,B=(a[0]*g,h+(a[1]-h)*g+.1),(b[0]*g,h+(b[1]-h)*g+.1); m.poly([(A[0],A[1],1),(A[0],A[1],-d-1),(B[0],B[1],-d-1),(B[0],B[1],1)],RED if i%2 else CREAM); m.poly([(a[0],a[1],1),(A[0],A[1],1),(B[0],B[1],1),(b[0],b[1],1)],GOLD); m.poly([(a[0],a[1],1),(b[0],b[1],1),(b[0],b[1],-.1),(a[0],a[1],-.1)],mul(CREAM,.7))
    m.box((0,12.0,.35),(11.4,3.4,.5),hexc('24508f')); [m.box((0,12+k*1.8,.4),(12,.5,.7),GOLD) for k in(-1,1)]; [m.box((k*5.8,12,.4),(.5,4,.7),GOLD) for k in(-1,1)]
    for i in range(9): [m.ball((-5.2+i*1.3,12+k*2.3,.5),.26,hexc('fff0a8'),6,4) for k in(-1,1)]
    for k in(-1,1):
        shops.window(m,k*6.2,3.7,CREAM,2.6,3,z=.05); ribbon(m,(k*8.0,7.6,.4),1.15,[RED,BLUE][k>0])
        with m.at(T(k*12.6,0,-3)): m.lathe([(3.1,0),(3.1,13)],(228,234,240),18,mat='corrugated'); m.lathe([(3.4,13),(2.9,14.8),(1.5,16),(0,16.4)],[GREEN,ORANGE][k>0],18); flag(m,(0,16,0),4,RED); m.star((0,8),1.5,3.12,GOLD)
    m.cyl((-3,16,-6),(-3,22,-6),.2,hexc('8a939f'),n=6); [m.cyl((-5,20+i,-6),(-1,20+i,-6),.1,hexc('8a939f'),n=4) for i in(0,1)]
    with m.at(T(3.4,17.5,-6)@RX(-55)@RZ(-20)): m.lathe([(0,0),(2,.5),(3.4,1.7)],hexc('dfe5ea'),18); m.lathe([(3.4,1.7),(2,.6),(0,.1)],hexc('b9c2cb'),18); m.cyl((0,0,0),(0,2.4,0),.12,RED,n=5)
    m.box((0,-.02,1.0),(9,.3,2.4),hexc('9a948a'),'stones'); balepile(m,[(-2.6,0,.55),(-2.0,0,.8),(-2.4,1,.6)],3,2.0); pumpkin(m,(7.4,0,1.6),1.3,face=True); barrel(m,(5.2,0,1.5),1.1,2.6)
l=(x,tip[1]-.72); labelw(x,.42+12,l[1],180,"TOON HQ",9.8,2.6,(255,246,226))
plan['hq']=dict(court=[x-21,x+21,z,z+5],hw=2.7,p=[x,.45,tip[1]],yaw=180)
patch(x-21,x+21,z,z+6,.45,'stones',(236,226,206),8,.05)
_n=len(plan['solid']); plan['solid']=[w for w in plan['solid'] if not(w[2]==292 and w[0]-w[3]/2<HQ[0]<w[0]+w[3]/2)]; assert len(plan['solid'])==_n-1
for a,b in((-61.5,x-20),(x+20,142.5)): solid((a+b)/2,292,b-a,.8,8)
for k in(-1,1): solid(x+k*20.5,z+3,1,6,8); solid(x+k*15,z+4.4,11,1,8)
# --- the tunnel end -------------------------------------------------------------------
for w in([-75,8,15.3,2,16,13.4],[-75,8,-15.3,2,16,13.4],[-83,8,9.4,18,16,2],[-83,8,-9.4,18,16,2],[-92,8,0,2,16,60]): plan['solid'].append(w)
for k in(-1,1):
    for x_ in(-73.6,-77): ck(-73,k*20).poly([(x_,.0,k*24 if k>0 else k*9.6),(x_,.0,k*9.6 if k>0 else k*24),(x_,13,k*9.6 if k>0 else k*24),(x_,13,k*24 if k>0 else k*9.6)],[(205,212,190)]*2+[(255,255,246)]*2,'corn',uv=[(0,1),(1.1,1),(1.1,.02),(0,.02)],flat=True)
    with put(-71.5,k*14.6,90,.45): balepile(ck(-71.5,k*14.6),[(0,0,0),(.0,1,0)],k+3,3.0)
# --- the way to Protobot HQ: the fair stops and the building site starts ---------------
gx,gz=GATE; STEEL=hexc('8d97a6'); HZ=hexc('e6b628')
for w in([gx+1,8,gz+15.3,2,16,13.4],[gx+1,8,gz-15.3,2,16,13.4],[gx+12,8,gz+9.4,18,16,2],[gx+12,8,gz-9.4,18,16,2],[gx+21,8,gz,2,16,60]): plan['solid'].append(w)
def stripes(m,w,h,y,z,n):
    for i in range(n): m.box((-w/2+w*(i+.5)/n,y,z),(w/n,h,.3),[HZ,DARK][i%2])
for k in(-1,1):
    p=(gx-5.6,gz+k*14.6)
    with put(p[0],p[1],-90,.45):                     # striped barriers with a lamp on each end
        m=ck(*p); stripes(m,6.4,1.0,3.0,0,8); stripes(m,6.4,1.0,1.5,0,8)
        for a in(-1,1): m.box((a*2.8,1.9,-.25),(.35,3.8,.35),STEEL); m.box((a*2.8,.12,0),(.5,.25,2.6),STEEL); m.ball((a*2.8,4.1,-.2),(.5,.6,.5),ORANGE,9,6)
    solid(p[0],p[1],2,6.8,6)
    for i in range(2):
        q_=(gx-9.0-i*2.2,gz+k*(12.4+i*.6))
        with put(q_[0],q_[1],0,.45): m=ck(*q_); m.box((0,.1,0),(1.7,.2,1.7),ORANGE); m.lathe([(.68,.2),(.5,1.0),(.36,1.6),(.12,2.5),(0,2.5)],lambda i_,j_:WHITE if i_==1 else ORANGE,12)
p=(gx-1.5,gz-24.5)
with put(p[0],p[1],-90,.42): m=ck(*p); board_post(m,11.5,4.6,7.4,HZ,STEEL)
l=off(p[0],p[1],-90,0,.26); labelw(l[0],.42+7.4,l[1],-90,"HARD HATS OR HARD HEADS ONLY",10.4,3.7,hexc('7a3c12'))
# --- the country round about -------------------------------------------------------------
land=Mesh(); cx,cz=25,255
def ground(x,z): return .0
for i in range(-14,14):
    for j in range(-14,14):
        a,b,c,d=cx+i*50,cx+i*50+50,cz+j*50,cz+j*50+50
        q=random.Random(i*91+j*7); col=mul((226,238,204),q.uniform(.92,1.05)); land.poly([(a,-.06,d),(b,-.06,d),(b,-.06,c),(a,-.06,c)],col,'grass',flat=True)
H=[hexc('8fbf4f'),hexc('e2a63c'),hexc('b7c04a'),hexc('d9843a'),hexc('6fae4a')]; q=random.Random(5)
for ring,(rad_,n,rr_,hh) in enumerate([(455,17,(95,140),(34,64)),(590,16,(130,190),(70,120))]):
    for i in range(n):
        t=2*math.pi*(i+q.uniform(-.2,.2))/n; r_=q.uniform(*rr_); h_=q.uniform(*hh); col=H[(i*2+ring)%5]
        with land.at(T(cx+rad_*math.sin(t)*.95,-3,cz+rad_*math.cos(t)*1.05)): land.lathe([(r_,0),(r_*.93,h_*.2),(r_*.75,h_*.55),(r_*.45,h_*.86),(r_*.18,h_*.98),(0,h_)],lambda a,b:mix(col,(255,255,220),.10 if (b//2)%2 else 0),20)
def tgood(x,z,g=24): return not inroad(x,z,g+10) and math.hypot(x-POND[0],z-POND[1])>56
n=0; tries=0
while n<74 and tries<4000:
    tries+=1; x_,z_=q.uniform(-230,290),q.uniform(-110,620)
    if not tgood(x_,z_,25) or inroad(x_,z_,120)==False: continue
    if math.hypot(x_-HQ[0],z_-305)<26: continue
    n+=1; col=q.choice([hexc('5da043'),hexc('d9772a'),hexc('e2a63c'),hexc('c2503a'),hexc('7db04a')])
    with put(x_,z_): tree(ck(x_,z_),q.uniform(15,23),col,None,n)
nodes=[dict(name='block_%s_%s'%(str(a).replace('-','m'),str(b).replace('-','m')),mesh=m) for (a,b),m in chunks.items()]+[dict(name='land',mesh=land)]+parts
tri=write(OUT+'/pitchfork_street.glb',nodes,'tex/')
for k in('spin_wheel',): pass
json.dump(plan,open(OUT+'/pitchfork_street.json','w'),separators=(',',':'))
json.dump(suits,open(OUT+'/pitchfork_place_suits.json','w'),separators=(',',':')); json.dump(dict(zone=7300,bmin=0,bmax=99,tracks=[[25]*4]*1 and [25]*4,levels=[6,7,8,9],blocks=blocks),open(OUT+'/pitchfork_place_buildings.json','w'),indent=1)
print('triangles',tri,'parts',len(nodes),'sheds',len(sheds),'gaps',len(gaps),'solids',len(plan['solid']),'cells',len(cells),'half the Cog path',round(ln/2),'lane pts',len(pts),'lamps',len(lamps),'boards',nb,'mills',mill)
