"""Things that turn up on the street, on the shops and inside them."""
from kit import *
for k,f,t in [('boards','boards.png',4.0),('stones','stones.png',9.0),('hay','hay.png',4.0),('gingham','gingham.png',3.0),('burlap','burlap.png',3.0),('shingle','shingle.png',5.0),('corrugated','corrugated.png',4.0),('earth','earth.png',12.0)]: TEX[k]={'file':f,'tile':t}
RED,CREAM,GOLD,GREEN,LEAF,ORANGE=map(hexc,('c2372c','f4ead2','f0b93a','3f8f4a','5fae3f','ee7f22'))
BROWN,DARK,WOOD,BLUE,PINK,PURPLE,TEAL,WHITE=map(hexc,('7a4a26','2c2a30','b98249','3a78bd','f29bb0','7d56a8','3aa39a','fbf8f0'))
def eyes(m,c,s=1,gap=1.0,look=(0,0),white=True,lid=None):
    for k in(-1,1):
        x=c[0]+k*gap*.5*s
        if white: m.ball((x,c[1],c[2]),(.42*s,.56*s,.2*s),WHITE,12,6)
        m.ball((x+look[0]*s,c[1]+look[1]*s-.05*s,c[2]+.13*s),(.2*s,.3*s,.12*s),DARK,10,5)
        m.ball((x+look[0]*s+.07*s,c[1]+look[1]*s+.09*s,c[2]+.23*s),.07*s,WHITE,6,4)
def smile(m,c,w,s=1,col=DARK,deep=.35,r=.09):
    m.tube([(c[0]+w*t,c[1]+deep*w*(t*t)*2,c[2]) for t in(-.5,-.36,-.18,0,.18,.36,.5)],r*s,col,6)
def leaf(m,x,size,col=LEAF):
    with m.at(x):
        o=[(0,0,0),(.3,.1,.35),(.36,.12,.75),(0,.02,1.25),(-.36,.12,.75),(-.3,.1,.35)]; o=[sc(p,size) for p in o]
        m.poly(o[::-1],col); m.poly(o,mul(col,.8))
def pumpkin(m,c,r,col=ORANGE,face=False,n=20):
    m.ball((c[0],c[1]+r*.78,c[2]),(r,r*.8,r),col,n,8,ribs=10,rib=.13)
    m.tube([(c[0],c[1]+r*1.45,c[2]),(c[0]+.06*r,c[1]+r*1.75,c[2]),(c[0]+.28*r,c[1]+r*1.95,c[2])],[.17*r,.12*r,.1*r],GREEN,6)
    if face:
        z=c[2]+r*.93
        for k in(-1,1): m.poly([(c[0]+k*.36*r-.15*r,c[1]+.85*r,z-.02*r),(c[0]+k*.36*r+.15*r,c[1]+.85*r,z-.02*r),(c[0]+k*.36*r,c[1]+1.13*r,z-.02*r)],hexc('3a1c08'),flat=True)
        m.poly([(c[0]-.45*r,c[1]+.68*r,z-.03*r),(c[0]-.2*r,c[1]+.46*r,z),(c[0]+.2*r,c[1]+.46*r,z),(c[0]+.45*r,c[1]+.68*r,z-.03*r),(c[0],c[1]+.6*r,z+.06*r)],hexc('3a1c08'),flat=True)
def apple(m,c,r,col=RED,n=14):
    p=[(0,.10),(.35,0),(.72,.12),(.97,.55),(1.0,.95),(.82,1.42),(.5,1.62),(.2,1.55),(0,1.42)]
    with m.at(T(*c)@S(r)): m.lathe(p,col,n)
    m.tube([(c[0],c[1]+1.42*r,c[2]),(c[0]+.08*r,c[1]+1.9*r,c[2])],.07*r,BROWN,6); leaf(m,T(c[0]+.06*r,c[1]+1.7*r,c[2])@RY(80)@RX(-25),.5*r)
def melon(m,c,r,n=16):
    with m.at(T(c[0],c[1]+r*.8,c[2])@RZ(90)@S(r*.82,r*1.25,r*.82)):
        m.lathe([(0,-1)]+[(math.sin(math.pi*i/8),-math.cos(math.pi*i/8)) for i in range(1,8)]+[(0,1)],lambda i,j:hexc('2f7a3a') if j%2 else hexc('8cc85a'),n)
def corn(m,x,h,husk=True):
    with m.at(x):
        r=h*.17; pr=[(r*.7,0),(r,h*.12),(r*1.02,h*.4),(r*.86,h*.7),(r*.5,h*.92),(0,h)]
        q=[]
        N_=16 if husk else 7
        for i in range(N_+1):
            t=i/N_*h
            for a,b in zip(pr,pr[1:]):
                if a[1]<=t<=b[1]: q.append((a[0]+(b[0]-a[0])*(t-a[1])/(b[1]-a[1]),t)); break
        m.lathe(q,lambda i,j:mix(hexc('ffd84a'),hexc('eda522'),((i+j)%2)*.55),14 if husk else 8)
        if husk:
            for a in range(5):
                with m.at(RY(a*72+36)):
                    A=[(-r*.75,0,r*.6),(r*.75,0,r*.6),(r*.8,h*.3,r*1.25),(r*.35,h*.55,r*1.9),(0,h*.66,r*2.3),(-r*.35,h*.55,r*1.9),(-r*.8,h*.3,r*1.25)]
                    m.poly(A,LEAF); m.poly(A[::-1],mul(LEAF,1.12))
def carrot(m,x,h):
    with m.at(x):
        m.lathe([(0,0),(h*.08,h*.2),(h*.17,h*.7),(h*.15,h*.78),(0,h*.8)],ORANGE,10)
        for a in range(4): m.tube([(0,h*.78,0),(h*.12*math.sin(a*1.57),h*1.0,h*.12*math.cos(a*1.57)),(h*.22*math.sin(a*1.57),h*1.15,h*.22*math.cos(a*1.57))],.03*h,LEAF,5)
def egg(m,c,r,col=hexc('f6e3c4')): m.lathe_at=None; \
    m.ball(c,(r*.78,r,r*.78),col,12,8)
def jar(m,c,r,col,lid=None):
    x,y,z=c
    with m.at(T(x,y,z)): m.lathe([(0,0),(r*.92,0),(r,.12*r),(r,1.7*r),(r*.8,1.95*r),(r*.8,2.05*r),(0,2.05*r)],lambda i,j:col if i<4 else WHITE,14); m.lathe([(0,2.05*r),(r*.95,2.0*r),(r*.95,2.35*r),(0,2.42*r)],lid or RED,14)
def crate(m,x,w,h,d,col=WOOD,open=True):
    with m.at(x):
        for k in range(3):
            y=h*(k+.5)/3; t=h/3*.72
            for s_ in(-1,1): m.box((0,y,s_*d/2),(w,t,.09),col,'boards'); m.box((s_*w/2,y,0),(.09,t,d),mul(col,.95),'boards')
        for a in(-1,1):
            for b in(-1,1): m.box((a*(w/2+.02),h/2,b*(d/2+.02)),(.2,h+.08,.2),mul(col,.82))
        m.box((0,h*.42,0),(w-.1,.05,d-.1),mul(col,.6))
def barrel(m,c,r,h,col=hexc('94602f')):
    with m.at(T(*c)):
        m.lathe([(r*.82,0),(r*.97,h*.25),(r,h*.5),(r*.97,h*.75),(r*.82,h)],lambda i,j:col if j%2 else mul(col,.88),14)
        for q in(.16,.84): m.lathe([(r*.93,h*q-.12),(r*.97,h*q),(r*.93,h*q+.12)],hexc('5d6470'),14)
        m.lathe([(r*.82,h),(r*.7,h),(r*.7,h-.12),(0,h-.12)],mul(col,.7),14)
def heap(m,c,w,d,item,n,seed=1):
    R=random.Random(seed)
    for i in range(n):
        lay=0 if i<n*.6 else (1 if i<n*.88 else 2); k=1-.3*lay
        item((c[0]+(R.random()-.5)*w*k,c[1]+lay*.45*R.uniform(.8,1),c[2]+(R.random()-.5)*d*k),i)
def goods(kind,m,c,r,i):
    """one small thing the shop sells"""
    if kind=='pumpkin': pumpkin(m,c,r,[ORANGE,hexc('f3a531'),hexc('e9e2c8')][i%3],n=10)
    elif kind=='apple': apple(m,c,r*.8,[RED,hexc('8cc044'),hexc('d9483b')][i%3],8)
    elif kind=='melon': melon(m,c,r*.8,10)
    elif kind=='corn': corn(m,T(*c)@RZ(90-20*(i%3))@RY(i*50),r*2.6,False)
    elif kind=='jam': jar(m,c,r*.62,[PURPLE,RED,ORANGE][i%3],[RED,GREEN,BLUE][i%3])
    elif kind=='hive': jar(m,c,r*.62,hexc('f2a81d'),[GOLD,BROWN,WHITE][i%3])
    elif kind=='egg': m.ball((c[0],c[1]+r*.6,c[2]),(r*.5,r*.64,r*.5),[hexc('f6e3c4'),WHITE,hexc('c99a6b'),hexc('a9d3cf')][i%4],8,6)
    elif kind=='pie':
        with m.at(T(*c)): m.lathe([(0,0),(r*.7,0),(r*.95,.45*r),(r*1.02,.5*r),(r*.9,.6*r),(0,.72*r)],lambda a,j:hexc('b9c0c8') if a<2 else ([hexc('8c2c4a'),hexc('d98a2e'),hexc('5b3f8d')][i%3] if a==4 else hexc('e3ab5c')),10)
    elif kind=='pig': m.ball((c[0],c[1]+r*.6,c[2]),(r*.8,r*.62,r*.6),PINK,10,6); m.cyl((c[0],c[1]+r*.6,c[2]+r*.5),(c[0],c[1]+r*.6,c[2]+r*.78),r*.22,mul(PINK,.85),n=8)
    elif kind=='barn':
        with m.at(T(*c)): m.box((0,r*.45,0),(r*1.5,r*.9,r*.9),HAYC,'hay')
    elif kind=='tent':
        with m.at(T(*c)): m.lathe([(0,0),(r*.4,0),(r*.4,r*.5),(r*.7,r*.62),(0,r*1.5)],lambda a,j:[[RED,WHITE],[BLUE,WHITE],[GOLD,PURPLE]][i%3][j%2],10,smooth=False)
    elif kind=='cart': [apple,carrot_,pumpkin_][i%3](m,c,r)
def carrot_(m,c,r): carrot(m,T(c[0],c[1]+r*.3,c[2])@RZ(80),r*1.9)
def pumpkin_(m,c,r): pumpkin(m,c,r*.7,n=8)
def bee(m,x,s=1):
    with m.at(x@S(s)):
        m.ball((0,0,0),(.55,.5,.75),lambda i,j:GOLD if i%2 else DARK,10,7); eyes(m,(0,.15,.68),.4,1.0)
        for k in(-1,1):
            with m.at(T(k*.45,.5,-.05)@RZ(k*-35)): m.ball((0,.25,0),(.32,.5,.1),hexc('e6f4ff'),8,5)
def flag(m,c,h,col,way=1):
    m.cyl(c,(c[0],c[1]+h,c[2]),.09,hexc('8a8f98'),n=6); m.ball((c[0],c[1]+h,c[2]),.18,GOLD,8,5)
    a=[(c[0],c[1]+h-.15,c[2]),(c[0],c[1]+h-1.35,c[2]),(c[0]+way*2.1,c[1]+h-.75,c[2]+.15)]
    m.poly(a if way>0 else a[::-1],col); m.poly(a[::-1] if way>0 else a,mul(col,.85))
def bunting(m,a,b,sag=1.6,n=14,cols=(RED,WHITE,GOLD,BLUE,GREEN)):
    P=[tuple(a[k]+(b[k]-a[k])*i/n-(sag*4*(i/n)*(1-i/n) if k==1 else 0) for k in range(3)) for i in range(n+1)]
    for i in range(n):
        m.cyl(P[i],P[i+1],.05,CREAM,n=4,cap=False); u,v=P[i],P[i+1]; q=lambda t,d:tuple(u[k]+(v[k]-u[k])*t-(d if k==1 else 0) for k in range(3))
        t=[q(.1,0),q(.5,1.15),q(.9,0)]; m.poly(t,cols[i%len(cols)],flat=True); m.poly(t[::-1],cols[i%len(cols)],flat=True)
def pitchfork(m,x,h,col=hexc('8d949e'),wood=hexc('a86b35')):
    """points up"""
    with m.at(x):
        m.cyl((0,0,0),(0,h*.66,0),h*.022,wood,n=10); m.cyl((0,h*.62,0),(0,h*.71,0),h*.032,mul(col,.8),n=10)
        for k in(-1,0,1):
            if k: m.tube([(0,h*.70,0),(k*h*.07,h*.705,0),(k*h*.125,h*.75,0),(k*h*.13,h*.93,0)],h*.016,col,8); m.cyl((k*h*.13,h*.93,0),(k*h*.128,h,0),h*.016,col,r2=.01,n=8)
            else: m.cyl((0,h*.70,0),(0,h*.93,0),h*.016,col,n=8); m.cyl((0,h*.93,0),(0,h,0),h*.016,col,r2=.01,n=8)
def ribbon(m,c,s=1,col=BLUE):
    for k in(-1,1): m.slab([(c[0]+k*.35*s-.28*s,c[1]-2.1*s),(c[0]+k*.35*s+.05*k*s,c[1]-1.75*s),(c[0]+k*.35*s+.28*s,c[1]-2.1*s),(c[0]+k*.12*s+.28*s,c[1]),(c[0]+k*.12*s-.28*s,c[1])],c[2]-.05,c[2]+.05,mul(col,.85))
    pts=[(c[0]+(1 if k%2 else .86)*s*math.cos(math.pi*k/12),c[1]+(1 if k%2 else .86)*s*math.sin(math.pi*k/12)) for k in range(24)]; m.slab(pts,c[2],c[2]+.18*s,col); m.cyl((c[0],c[1],c[2]+.15*s),(c[0],c[1],c[2]+.3*s),.6*s,GOLD,n=16,capcol=hexc('ffe39a'))
    m.star((c[0],c[1]),.36*s,c[2]+.31*s,hexc('d8902a'),th=.06*s)
HAYC=(255,218,128)
