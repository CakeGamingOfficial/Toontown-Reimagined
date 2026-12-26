"""Farm scenery shared with Pitchfork Place."""
from props import *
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
def lamp(m,arm=1):
    """a pitchfork stuck in the pavement with a lantern on it"""
    m.lathe([(.85,0),(.7,.6),(.35,.9),(0,1)],hexc('5a6472'),10); pitchfork(m,T(0,.5,0)@RZ(0),13.4,hexc('8d97a6'),hexc('b0713a'))
    m.tube([(0,8.0,0),(0,8.7,arm*1.5),(0,8.5,arm*2.6)],.12,hexc('5a6472'),6)
    with m.at(T(0,6.3,arm*2.6)): m.cyl((0,1.7,0),(0,2.2,0),.05,DARK,n=4); m.lathe([(0,0),(.45,.05),(.6,.3),(.6,1.3),(.75,1.4),(.2,1.9),(0,1.9)],lambda i,j:hexc('ffe58c') if i==2 else hexc('c2372c'),10)
def bench(m):
    for x in(-2,2): m.box((x,.75,0),(.3,1.5,1.5),hexc('5a6472'))
    for i in range(3): m.box((0,1.6,-.6+i*.55),(5.4,.18,.45),[RED,CREAM][i%2]); m.box((0,2.2+i*.55,-.95),(5.4,.42,.16),[RED,CREAM][i%2])
