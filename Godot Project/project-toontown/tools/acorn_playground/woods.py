"""Autumn things: trees, acorns, mushrooms, lanterns and little doors."""
import sys,os
HERE=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,os.path.join(HERE,'..','pitchfork_place'))
from props import *
TEX.clear()
for k,t in(('grass',16.0),('path',15.0),('bark',9.0),('leaves',8.5),('cap',12.0),('planks',7.0)): TEX[k]={'file':k+'.png','tile':t}
FALL=[hexc(c) for c in('f27f24','fbae35','e4522d','fcd24a','e2832f')]
BARK,NUT,CAPC,MOSS,STEM,INKY=map(hexc,('9a6238','e2963f','8a5530','86a83e','f6e8c8','35211c'))
YELLOW,TAN=hexc('ffc933'),hexc('d99a55')
def blob(m,c,r,col,n=12,k=8,lump=.05):
    """a round heap of leaves. Its picture is laid flat on it, so the leaves are all one size"""
    def p(i,j):
        b=-math.pi/2+math.pi*i/k; a=2*math.pi*(j%n)/n; w=1+lump*math.sin(3*a+c[0])*math.cos(b)+lump*math.sin(5*b+2*a+c[2])*math.cos(b); return (math.cos(b)*math.sin(a)*w,math.sin(b)*w,math.cos(b)*math.cos(a)*w)
    for i in range(k):
        for j in range(n):
            q=[(i,j),(i,j+1),(i+1,j+1),(i+1,j)]; q=q[1:] if i==0 else q[:3] if i==k-1 else q; q=[(0,0)]+q[1:] if i==0 else q
            if i==0: q=[(0,0),(1,j+1),(1,j)]
            V=[p(*v) for v in q]; m.poly([(c[0]+v[0]*r[0],c[1]+v[1]*r[1],c[2]+v[2]*r[2]) for v in V],[mul(col,.84+.24*v[0]/k) for v in q],'leaves',nrm=V)
def puff(m,c,r,col,n=12,k=8): blob(m,c,(r,r*.88,r),col,n,k)
def acorn(m,x,s,face=False):
    """hangs or stands with its point down, s tall"""
    with m.at(x@S(s)):
        m.lathe([(0,0),(.10,.05),(.27,.22),(.34,.42),(.33,.62)],NUT,14); m.lathe([(.33,.58),(.42,.60),(.43,.68),(.36,.82),(.20,.92),(0,.95)],CAPC,14,mat='cap' if s>5 else 'plain')
        m.tube([(0,.93,0),(.03,1.02,0),(.09,1.08,0)],.035,mul(CAPC,.8),6)
        if face: eyes(m,(0,.45,.30),.22,1.1); smile(m,(0,.29,.29),.2,.32)
def tree(m,h,col,seed=0,nuts=True,cheap=False):
    q=random.Random(seed); r=h*.065; n=6 if cheap else 9
    m.lathe([(r*2.0,-.6),(r*1.25,h*.06),(r*.95,h*.2),(r*.8,h*.5)],BARK,n,mat='bark',ribs=0)
    for k in range(2): a=q.uniform(0,6.28); m.cyl((0,h*.36,0),(h*.17*math.sin(a+3.1*k),h*.54,h*.17*math.cos(a+3.1*k)),r*.5,BARK,r2=r*.35,n=5,cap=False)
    B=[(0,h*.80,0,h*.27),(h*.21,h*.62,h*.06,h*.21),(-h*.20,h*.64,-.05*h,h*.22),(.02*h,h*.60,h*.21,h*.20),(-.05*h,h*.65,-h*.21,h*.20)]
    t=q.uniform(0,6.28)
    for i,(x,y,z,b) in enumerate(B[:3] if cheap else B): X,Z=x*math.cos(t)-z*math.sin(t),x*math.sin(t)+z*math.cos(t); puff(m,(X,y,Z),b*(1.16 if cheap else 1),mul(col,1-.05*(i%3)),*((8,5) if cheap else (12,8)))
    if nuts and not cheap:
        for i in range(4): a=t+i*1.6; acorn(m,T(h*.33*math.sin(a),h*.40,h*.33*math.cos(a)),1.7)
def mushroom(m,x,s,col=RED,dots=6):
    with m.at(x@S(s)):
        m.lathe([(.30,0),(.24,.2),(.22,.62)],STEM,9); m.lathe([(.22,.58),(.62,.52)],mul(STEM,.8),12); m.lathe([(.62,.52),(.66,.60),(.58,.80),(.34,1.0),(0,1.07)],col,12)
        for i in range(dots): a=i*2.4; e=.62 if i%2 else .3; m.ball((.60*e*1.35*math.sin(a),.70+.36*(1-e*1.2),.60*e*1.35*math.cos(a)),(.10,.07,.10),WHITE,7,4)
def lamp(m):
    """a branch with an acorn lantern on it"""
    m.lathe([(.95,0),(.55,.7),(.38,1.6),(.32,9.6),(.22,10.4)],BARK,8,mat='bark'); m.tube([(0,9.4,0),(0,11.1,.7),(0,11.0,2.0),(0,10.3,2.6)],[.3,.26,.2,.14],BARK,7)
    m.cyl((0,10.3,2.6),(0,9.3,2.6),.05,INKY,n=4); mushroom(m,T(.7,0,.5),1.3,FALL[1],4)
    with m.at(T(0,6.9,2.6)):
        m.lathe([(0,0),(.25,.08),(.72,.55),(.86,1.15),(.82,1.6)],lambda i,j:hexc('ffe48a') if j%3 else hexc('f3b53c'),12); m.lathe([(.8,1.55),(1.05,1.6),(1.05,1.8),(.8,2.2),(.3,2.45),(0,2.5)],CAPC,12)
def bench(m):
    """half a log on two stumps"""
    for x in(-2,2): m.cyl((x,0,0),(x,1.4,0),.62,BARK,n=9,capcol=TAN)
    m.box((0,1.62,0),(6.2,.5,1.7),TAN,'planks'); m.box((0,1.32,0),(6.1,.25,1.5),BARK)
    for x in(-2.4,2.4): m.cyl((x,1.6,-.75),(x,3.6,-1.1),.18,BARK,n=6)
    m.box((0,3.2,-1.05),(6.2,1.1,.3),TAN,'planks')
def stump(m,r,h):
    m.lathe([(r*1.35,-.3),(r*1.05,h*.35),(r,h)],BARK,12,mat='bark'); m.lathe([(r,h),(r*.86,h+.04),(r*.6,h+.05),(r*.3,h+.06),(0,h+.06)],lambda i,j:[BARK,TAN,mul(TAN,.86),TAN][i],12)
def rounddoor(m,w,h,z,col,frame=TAN,knob=GOLD,two=True):
    """an arched door on the front, standing at z"""
    def arch(w,h,n=8): r=w/2; return [(r,0)]+[(r*math.cos(math.pi*k/n),h-r*.8+r*.8*math.sin(math.pi*k/n)) for k in range(n+1)]+[(-r,0)]
    m.slab(arch(w+1.7,h+.95),z-1.0,z,frame,mul(frame,.8)); m.slab(arch(w,h),z,z+.12,col,mul(col,.8))
    if two: m.box((0,(h-.2)/2,z+.16),(.16,h-.3,.12),mul(col,.62))
    for k in(-1,1) if two else(1,):
        x=k*w*.25 if two else 0
        m.ball((k*w*.07 if two else w*.33,h*.42,z+.3),.26,knob,8,5); m.ball((x,h*.68,z+.12),(w*.13,w*.15,.08),hexc('ffe9a0'),12,4); m.ring((x,h*.68,z+.16),w*.14,.12,mul(col,.7),14,5,'z'); m.box((x,h*.24,z+.15),(w*.3,h*.22,.1),mul(col,1.15))
LEAVES=[]
def swingdoor(m,w,h,z,col,frame=TAN,knob=GOLD):
    """like rounddoor, but the two leaves are left out for the game to swing: LEAVES holds (name, hinge, mesh)"""
    def top(x): r=w/2; return h-r*.8+.8*math.sqrt(max(0,r*r-x*x))
    def arch(w,h,n=8): r=w/2; return [(r,0)]+[(r*math.cos(math.pi*k/n),h-r*.8+r*.8*math.sin(math.pi*k/n)) for k in range(n+1)]+[(-r,0)]
    m.slab(arch(w+1.7,h+.95),z-1.0,z,frame,mul(frame,.8)); m.slab(arch(w,h),z-.2,z+.05,hexc('120c10'),back=False)
    LEAVES[:]=[]
    for k,name in((-1,'leaf_left'),(1,'leaf_right')):
        d=Mesh(); X0=k*w/2; n=7; P=[(k*w/2*i/n) for i in range(n+1)]; P=P if k>0 else P[::-1]
        o=[(P[0]-X0,0),(P[-1]-X0,0)]+[(x-X0,top(x)) for x in P[::-1] if abs(x)<w/2-.01 or True]; edge=mul(col,.72)
        d.slab(o,.08,.34,col,edge)
        d.box((k*.09-X0,(h-.2)/2,.36),(.12,h-.3,.08),mul(col,.62)); x=k*w*.25-X0
        for f in(.34,.08):
            s=1 if f>.2 else -1
            d.ball((k*w*.07-X0,h*.42,f+s*.16),.26,knob,8,5); d.ball((x,h*.68,f),(w*.13,w*.15,.08),hexc('ffe9a0'),12,4); d.ring((x,h*.68,f+s*.04),w*.14,.12,mul(col,.7),14,5,'z'); d.box((x,h*.24,f+s*.03),(w*.3,h*.22,.1),mul(col,1.15))
        LEAVES.append((name,(X0,0,z),d))
def window(m,x,r,frame=TAN):
    """round, looking along +z"""
    with m.at(x): m.ball((0,0,0),(r,r,.18),hexc('ffe493'),14,4); m.ring((0,0,.1),r,.26*r**.5,frame,16,6,'z'); m.box((0,0,.2),(2*r,.2,.14),frame); m.box((0,0,.2),(.2,2*r,.14),frame)
def board(m,c,w,h,col=hexc('a3622f'),d=.7):
    """a plank sign that does not lie quite flat"""
    x,y,z=c; o=[(-w/2,-h*.46),(-w*.1,-h*.53),(w/2,-h*.45),(w/2+h*.14,0),(w/2,h*.47),(w*.12,h*.53),(-w/2,h*.45),(-w/2-h*.14,0)]
    m.slab([(x+a*1.05,y+b*1.16) for a,b in o],z-d/2,z+d/2-.12,mul(CAPC,.9)); m.slab([(x+a,y+b) for a,b in o],z,z+d/2,col,mat='planks')
def leafblade(m,L,wide,drop,col,lift=.0,n=7):
    """one big leaf from the origin out along +z, hanging down as it goes. Seen from both sides."""
    def p(t,k): w=wide*math.sin(math.pi*min(1,t*.97+.05)**.75)*(1 if t<1 else 0); return (k*w,-drop*t**1.7+lift*math.sin(math.pi*t)-abs(k)*w*.22,L*t)
    for i in range(n):
        a,b=i/n,(i+1)/n
        for k in(-1,1):
            q=[p(a,0),p(a,k),p(b,k),p(b,0)]; q=q if k<0 else q[::-1]; q=q[::-1]; c=mul(col,1.0 if k<0 else .9); m.poly(q,c); m.poly(q[::-1],mul(col,.66))
    m.tube([tuple(add(p(i/n,0),(0,.12,0))) for i in range(n+1)],.16,mul(col,.72),5)
