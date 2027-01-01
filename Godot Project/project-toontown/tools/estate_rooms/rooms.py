"""The inside of the estate houses: trim, ceilings, archways and the furniture each one starts with.
The walls themselves stay where they always were, so nobody's furniture moves. x and z are the room's own, y is up."""
import sys,os
HERE=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,os.path.join(HERE,'..','estate_houses'))
from houses import *
H=14.0
LIVING=[(-19,26),(7,26),(10,25),(14,22),(16,17),(16,7),(13.7,1.8),(10,-1),(7,-2),(-19,-2),(-19,26)]
BEDROOM=[(-1,-3),(-1,-26),(-24,-26),(-24,-3),(-1,-3)]
FOYER=[(-16,27),(-16,33),(-8,33),(-8,27),(-16,27)]
# the same walls with the ways through left out, for whatever runs along the floor
LOW=[[(-8,26),(7,26),(10,25),(14,22),(16,17),(16,7),(13.7,1.8),(10,-1),(7,-2),(-1,-2)],[(-9,-2),(-19,-2),(-19,-1)],[(-19,7),(-19,26),(-16,26)],[(-1,-3),(-1,-26),(-24,-26),(-24,-3),(-9,-3)],[(-16,27),(-16,33),(-14.6,33)],[(-9.4,33),(-8,33),(-8,27)]]
# upstairs: the same room again, one storey up, and the stair hall beside both
LIFT=15.5
HALL=[(-32,30),(-20,30),(-20,-2),(-32,-2),(-32,30)]
HALL_LOW=[[(-20,-1),(-20,-2),(-32,-2),(-32,30),(-20,30),(-20,7)]]
UP_LOW=[[(-19,25),(-19,26),(7,26),(10,25),(14,22),(16,17),(16,7),(13.7,1.8),(10,-1),(7,-2),(-19,-2),(-19,17)]]
LAND_LOW=[[(-20,17),(-20,16)],[(-32,24),(-32,30),(-20,30),(-20,25)]]
HALL_UP=[[(-20,17),(-20,-2),(-32,-2),(-32,30),(-20,30),(-20,25)]]
STEP0,STEP1,STEPS=2.0,24.0,24      # the stairs run along z, from x -32 to -26
def corners(path):
    """where each corner of the path moves for every foot out from the wall"""
    n=len(path); shut=math.dist(path[0],path[-1])<.01; N=[]
    for a,b in zip(path,path[1:]): l=math.dist(a,b); N.append(((b[1]-a[1])/l,-(b[0]-a[0])/l))
    out=[]
    for i in range(n):
        a=N[i-1] if i>0 else (N[-1] if shut else N[0]); b=N[i] if i<n-1 else (N[0] if shut else N[-1]); s=(a[0]+b[0],a[1]+b[1]); k=2/max(.3,s[0]**2+s[1]**2); out.append((s[0]*k,s[1]*k))
    return out
def sweep(m,path,prof,col,mat='plain'):
    """prof: (out from the wall, height) going up. col: a colour or f(i)"""
    M=corners(path)
    for (a,na),(b,nb) in zip(zip(path,M),list(zip(path,M))[1:]):
        for i in range(len(prof)-1):
            (o,y),(p,z)=prof[i],prof[i+1]; f=lambda q,n,d,h:(q[0]+n[0]*d,h,q[1]+n[1]*d)
            m.poly([f(b,nb,o,y),f(a,na,o,y),f(a,na,p,z),f(b,nb,p,z)],col(i) if callable(col) else col,mat)
def along(path,step,inset=0,skip=()):
    """evenly spaced spots on the walls: (x,z,yaw facing the room)"""
    for a,b in zip(path,path[1:]):
        l=math.dist(a,b); n=max(1,int(l/step)); nx,nz=(b[1]-a[1])/l,-(b[0]-a[0])/l
        for i in range(n): t=(i+.5)/n; yield a[0]+(b[0]-a[0])*t+nx*inset,a[1]+(b[1]-a[1])*t+nz*inset,math.degrees(math.atan2(nx,nz)),l/n
# ---- the looks ---------------------------------------------------------------------
class Look: pass
LOOK={}
def look(name,wood,trim,main,second,cloth,sheet,shape,head,mat='boards',**k):
    t=Look(); t.name=name; t.wood,t.trim,t.main,t.second,t.cloth,t.sheet=map(hexc,(wood,trim,main,second,cloth,sheet)); t.shape=shape; t.head=head; t.mat=mat; t.door=hexc(k.get('fire','ff9a2e')); LOOK[name]=t
    def wrap(f): t.badge=f[0]; t.top=f[1]; return t
    return wrap
P2=math.pi
SHAPE={ # how tall a board is at u, which runs -1..1
 'arch':lambda u:math.sqrt(max(0,1-u*u*.92)),'cap':lambda u:max(.35,1.05*math.sqrt(max(0,1-u*u*.9))),'pump':lambda u:.72+.2*abs(math.sin((u+1)*P2*1.5))-.16*u*u*u*u,
 'gable':lambda u:1.05-.55*abs(u),'tent':lambda u:.5+.55*(1-abs(u))**1.5,'pie':lambda u:.62+.36*math.sqrt(max(0,1-u*u))+.05*abs(math.sin(u*P2*4)),
 'wheel':lambda u:.6+.42*math.sqrt(max(0,1-u*u)),'bat':lambda u:.66+.34*abs(math.sin((abs(u)*1.6+.25)*P2))*(1-.25*abs(u))+(.18 if abs(u)<.12 else 0),'pod':lambda u:(1-abs(u)**3)**.5*.55+.48}
def board(m,shape,w,h,y0,z0,z1,col,rim=None,n=20,mat='plain'):
    f=SHAPE[shape]; X=[-1+2*i/n for i in range(n+1)]; T=[(u*w/2,y0+h*f(u)) for u in X]
    for (a,ya),(b,yb) in zip(T,T[1:]):
        m.poly([(a,y0,z1),(b,y0,z1),(b,yb,z1),(a,ya,z1)],col,mat); m.poly([(b,y0,z0),(a,y0,z0),(a,ya,z0),(b,yb,z0)],mul(col,.85),mat); m.poly([(a,ya,z1),(b,yb,z1),(b,yb,z0),(a,ya,z0)],rim or col)
    m.poly([(-w/2,y0,z0),(-w/2,y0,z1),(-w/2,T[0][1],z1),(-w/2,T[0][1],z0)],rim or col); m.poly([(w/2,y0,z1),(w/2,y0,z0),(w/2,T[-1][1],z0),(w/2,T[-1][1],z1)],rim or col)
    if rim: m.tube([(x,y,(z0+z1)/2) for x,y in [(-w/2,y0)]+T+[(w/2,y0)]],(z1-z0)*.62,rim,6)
    return T
# ---- emblems, about one foot in radius, facing +z ---------------------------------------
def e_flower(m,t):
    for k in range(6): a=k*P2/3; m.ball((.58*math.cos(a),.58*math.sin(a),.05),(.38,.38,.16),t.main,8,5)
    m.ball((0,0,.12),(.34,.34,.2),GOLD,9,5)
def e_shroom(m,t):
    m.lathe([(.38,-.9),(.3,-.2),(.34,.1)],hexc('fff3dc'),10,sq=(1,.5)); m.lathe([(0,.02),(1.0,-.05),(1.05,.15),(.8,.6),(.4,.88),(0,.95)],hexc('e4473f'),14,sq=(1,.5))
    for x,y,r in((-.5,.35,.17),(.05,.6,.2),(.55,.3,.15),(0,.22,.11)): m.ball((x,y,.5*math.sqrt(max(.05,1-(x/1.05)**2-(y/1.1)**2))),(r,r,.07),WHITE,8,4)
def e_pump(m,t):
    m.ball((0,0,0),(1,.8,.55),lambda i,j:mul(hexc('f08a2c'),.8 if j%6 in(0,5) else 1),30,8,ribs=5,rib=.16); m.tube([(0,.65,0),(.05,.95,0),(.25,1.12,0)],.12,t.second,6)
    for s in(-1,1): m.poly([(s*.38-.17,.08,.53),(s*.38+.17,.08,.53),(s*.38,.36,.5)],WARM,flat=True)
    m.poly([(-.5,-.12,.52),(-.25,-.4,.55),(.25,-.4,.55),(.5,-.12,.52),(0,-.24,.6)],WARM,flat=True)
def e_leaf(m,t):
    for k,a in enumerate((-55,0,55)):
        with m.at(RZ(a)): m.ball((0,.55,.02*k),(.34,.6,.12),mul(hexc('6fae48'),1+.08*k),8,6)
    for x in(-.28,.28): m.ball((x,-.25,.16),.28,hexc('e2483f'),9,6)
def e_star(m,t): m.star((0,0),1.05,0,GOLD,5,.32); m.ball((0,0,.22),.22,hexc('fff3c4'),8,4)
def e_cherry(m,t):
    m.lathe([(1,-.55),(1.08,-.35),(.95,-.2)],hexc('d99a4e'),16,sq=(1,.5)); 
    for r,y in((.92,-.12),(.66,.22),(.36,.5)): m.ball((0,y,0),(r,.3,r*.5),hexc('fffaf2'),12,6)
    m.ball((0,.85,0),.27,hexc('d3263c'),10,6); m.tube([(0,1.05,0),(.12,1.35,0)],.04,GREEN,4)
def e_wheel(m,t):
    m.ring((0,0,0),.72,.1,hexc('b67a45'),20,6,'z'); m.ball((0,0,0),.2,GOLD,9,5)
    for k in range(8): a=k*P2/4; m.cyl((.15*math.cos(a),.15*math.sin(a),0),(1.05*math.cos(a),1.05*math.sin(a),0),.06,hexc('8d5a32'),n=6)
def e_bat(m,t):
    P=[(0,-.2),(.3,-.42),(.5,-.1),(.8,-.38),(1.35,.3),(.75,.42),(.3,.2),(0,.25)]; q=mul(hexc('4a3a70'),1)
    for s in(1,-1):
        R=[(s*x,y) for x,y in P]; 
        for i in range(1,len(R)-1): a=[(R[0][0],R[0][1],.05),(R[i][0],R[i][1],.0),(R[i+1][0],R[i+1][1],0)]; m.poly(a if s>0 else a[::-1],q)
    m.ball((0,.05,.08),(.3,.38,.24),mul(q,1.2),9,6)
    for s in(-1,1): m.lathe_at=0; m.cyl((s*.15,.35,.08),(s*.22,.66,.08),.1,q,.0,5); m.ball((s*.11,.13,.3),.065,hexc('b6ec62'),6,4)
def e_planet(m,t):
    m.ball((0,0,0),.68,lambda i,j:hexc('f2a24a') if i%3 else hexc('ffd08a'),16,9)
    with m.at(RZ(18)@RX(72)): m.ring((0,0,0),1.08,.07,hexc('fff0bf'),24,5,'z')
# ---- a hanging lamp each, from the ceiling down to about ten feet ----------------------------
def chain(m,y,col): m.cyl((0,y,0),(0,H,0),.07,col,n=6,cap=False); m.lathe([(.7,H-.3),(.5,H-.05),(.5,H)],col,12)
def candle(m,x,z,y,cup): m.lathe_at=0; m.push(T(x,y,z)); m.lathe([(0,0),(.32,.1),(.36,.3)],cup,9); m.cyl((0,.1,0),(0,.95,0),.15,hexc('fff6dc'),n=8); m.ball((0,1.2,0),(.13,.26,.13),WARM,7,5); m.x=m.stack.pop()
def l_wheel(m,t):
    chain(m,12.6,IRON); m.ring((0,11.3,0),2.2,.17,t.wood,22,6)
    for k in range(6): a=k*P2/3; m.cyl((0,12.7,0),(2.2*math.sin(a),11.35,2.2*math.cos(a)),.045,IRON,n=4,cap=False); candle(m,2.2*math.sin(a),2.2*math.cos(a),11.3,t.main)
def l_shroom(m,t):
    for x,z,y,r in((0,0,11.0,1.7),(2.1,.9,12.0,1.0),(-1.9,1.2,12.2,.85),(-.5,-2.1,11.8,1.0)):
        m.cyl((x,y+r*.8,z),(x,H,z),.06,t.wood,n=5,cap=False)
        with m.at(T(x,y,z)): m.lathe([(0,-.55*r),(.42*r,-.4*r),(.36*r,.1*r)],hexc('fff0b8'),12); m.lathe([(.36*r,.05*r),(r,-.05*r),(1.05*r,.12*r),(.8*r,.6*r),(.4*r,.85*r),(0,.92*r)],lambda i,j:hexc('ffdf8f') if i==0 else hexc('e4473f'),18)
def l_pump(m,t):
    for x,z,y,r in((0,0,11.0,1.45),(2.4,-.7,12.1,.9),(-2.0,1.4,12.0,.95)):
        m.cyl((x,y+r*.8,z),(x,H,z),.06,t.second,n=5,cap=False)
        with m.at(T(x,y,z)):
            m.ball((0,0,0),(r,r*.8,r),lambda i,j:mul(hexc('ff9d36'),.84 if j%6 in(0,5) else 1.1),36,9,ribs=6,rib=.15); m.cyl((0,r*.7,0),(0,r*1.1,0),.2*r,t.second,n=7)
            for s in(0,180):
                with m.at(RY(s)): 
                    for q in(-1,1): m.poly([((q*.38-.18)*r,.1*r,r*.94),((q*.38+.18)*r,.1*r,r*.94),(q*.38*r,.4*r,r*.88)],hexc('fff0a0'),flat=True)
                    m.poly([(-.52*r,-.14*r,r*.9),(-.25*r,-.42*r,r*.93),(.25*r,-.42*r,r*.93),(.52*r,-.14*r,r*.9),(0,-.26*r,r*1.02)],hexc('fff0a0'),flat=True)
def l_leaf(m,t):
    for x,z,y in((0,0,10.8),(2.2,1.0,11.8),(-1.8,1.5,12.1),(-.6,-2.2,11.6)):
        m.cyl((x,y+1.0,z),(x,H,z),.05,hexc('c9a36a'),n=5,cap=False)
        with m.at(T(x,y,z)): m.lathe([(0,-.65),(.5,-.6),(.62,0),(.5,.6)],hexc('ffe58c'),10); m.lathe([(.75,.5),(.25,1.0),(0,1.05)],t.wood,10); m.ring((0,-.6,0),.52,.09,t.wood,12,5)
        for k in range(3): a=k*2.1+x; m.ball((x+.4*math.sin(a),y+1.2+.25*k,z+.4*math.cos(a)),(.36,.12,.24),hexc('79b34e'),6,4)
def l_star(m,t):
    chain(m,12.4,GOLD); m.ring((0,11.4,0),1.9,.16,hexc('e2574c'),22,6); m.ball((0,11.5,0),.9,lambda i,j:hexc('ffd75a') if j%2 else hexc('fff3d8'),12,8)
    for k in range(8):
        a=k*P2/4; m.ball((1.95*math.sin(a),11.65,1.95*math.cos(a)),.24,hexc('fff2a8'),7,5); m.cyl((0,12.5,0),(1.9*math.sin(a),11.4,1.9*math.cos(a)),.04,GOLD,n=4,cap=False)
    with m.at(T(0,10.4,0)):
        for s in(0,90,180,270):
            with m.at(RY(s)): m.star((0,0),.7,.05,GOLD,5,.15)
def l_cherry(m,t):
    for x,z,y,r in((-.9,.4,10.9,.95),(1.2,-.5,11.3,.85)):
        m.tube([(x,y+r*.8,z),(x*.6,y+1.8,z*.6),(0,H-.4,0)],.09,GREEN,6); m.ball((x,y,z),r,hexc('e83a54'),16,10); m.ball((x-.3*r,y+.45*r,z+.62*r),(.22*r,.16*r,.12*r),hexc('ffd9de'),7,4)
    m.lathe([(0,H-.9),(.9,H-.7),(1.3,H-.35),(1.1,H)],hexc('fffaf2'),14)
    with m.at(T(.9,H-1.1,.3)@RZ(-25)): m.ball((0,0,0),(.8,.1,.4),hexc('6fa84a'),8,4)
def l_ship(m,t):
    chain(m,12.5,GOLD)
    with m.at(T(0,11.6,0)): 
        m.ring((0,0,0),1.7,.17,hexc('b67a45'),24,6); m.cyl((0,-.3,0),(0,.3,0),.45,GOLD,n=12)
        for k in range(8): a=k*P2/4; m.cyl((0,0,0),(2.35*math.sin(a),0,2.35*math.cos(a)),.1,hexc('8d5a32'),n=6)
        for k in range(4):
            a=k*P2/2+P2/8*2; m.cyl((0,.95,0),(1.7*math.sin(a),.1,1.7*math.cos(a)),.04,hexc('e9d3a0'),n=4,cap=False)
            with m.at(T(1.7*math.sin(a),-1.0,1.7*math.cos(a))): m.lathe([(0,-.1),(.33,0),(.38,.55),(.25,.8)],hexc('fff0ae'),9); m.lathe([(.42,.7),(.2,1.0),(0,1.05)],GOLD,9)
def l_candle(m,t):
    chain(m,12.8,hexc('2c2340')); m.ball((0,11.4,0),(.4,.55,.4),hexc('43355f'),9,6)
    for k in range(6): a=k*P2/3; x,z=1.9*math.sin(a),1.9*math.cos(a); m.tube([(0,11.3,0),(x*.55,10.8,z*.55),(x,11.1,z),(x,11.4,z)],.1,hexc('43355f'),5); m.push(T(x,11.4,z)); m.lathe([(.12,0),(.4,.15)],hexc('43355f'),8); m.cyl((0,.1,0),(0,1.0,0),.15,hexc('e6f7c8'),n=7); m.ball((0,1.25,0),(.14,.28,.14),hexc('b6ec62'),7,5); m.x=m.stack.pop()
def l_planet(m,t):
    chain(m,11.9,hexc('8fa0b2')); m.ball((0,11.2,0),1.0,hexc('ffe27a'),16,10)
    for k,(d,y,r,c) in enumerate(((2.0,11.3,.42,'5fc3ea'),(2.9,11.9,.55,'f2874a'),(3.5,11.1,.36,'8fd07a'))):
        a=k*2.2+.4; x,z=d*math.sin(a),d*math.cos(a); m.ring((0,y,0),d,.035,hexc('c3cfda'),30,4); m.ball((x,y,z),r,hexc(c),12,8)
        if k==1: 
            with m.at(T(x,y,z)@RZ(20)): m.ring((0,0,0),.9,.06,hexc('fff0bf'),20,4)
# ---- over the walls -------------------------------------------------------------------------------
BEAMS=[('x',-19,14.6,2.5),('x',-19,16,8.0),('x',-19,16,16.0),('x',-19,13.2,22.4),('x',-24,-1,-8.0),('x',-24,-1,-14.5),('x',-24,-1,-21.0)]
def beams(m,col,mat,w=.9,d=1.0,cap=None):
    for _,a,b,z in BEAMS:
        m.box(((a+b)/2,H-d/2,z),(b-a,d,w),col,mat,skip='y')
        if cap:
            for x in(a+.7,b-.7): m.box((x,H-d-.35,z),(1.1,.7,w+.3),cap)
def c_cottage(m,t):
    beams(m,t.wood,'boards'); m.box((-1.5,H-.45,12),(1.1,.9,28),mul(t.wood,.93),'boards',skip='y'); m.box((-12.5,H-.45,-14.5),(1.1,.9,23),mul(t.wood,.93),'boards',skip='y')
def fan(m,cx,cz,path,col,drop,n,mat='plain',skirt=None,sag=0):
    """cloth or gills from a middle point out to the walls"""
    pts=[(x,z) for x,z,_,_ in along(path,n)]; pts.append(pts[0])
    for i,(a,b) in enumerate(zip(pts,pts[1:])):
        c=col(i); k=4
        for j in range(k):
            u,v=j/k,(j+1)/k; f=lambda q,s:(cx+(q[0]-cx)*s,H-.05-drop*s-sag*math.sin(P2*s),cz+(q[1]-cz)*s); q=[f(a,u),f(b,u),f(b,v),f(a,v)]
            if j==0: q=[f(a,0),f(b,v),f(a,v)]
            m.poly(q,c,mat)
def c_shroom(m,t):
    fan(m,-1.5,12,LIVING,lambda i:hexc('ffe9c9') if i%2 else hexc('efcfa4'),.9,1.7,sag=-.2); fan(m,-12.5,-14.5,BEDROOM,lambda i:hexc('ffe9c9') if i%2 else hexc('efcfa4'),.9,1.7,sag=-.2)
def c_pump(m,t):
    fan(m,-1.5,12,LIVING,lambda i:mul(hexc('f5a94f'),1.05 if i%2 else .93),1.0,3.4,sag=-.3); fan(m,-12.5,-14.5,BEDROOM,lambda i:mul(hexc('f5a94f'),1.05 if i%2 else .93),1.0,3.4,sag=-.3)
    for path,s in((LIVING,1),(BEDROOM,2)):
        q=random.Random(s)
        for x,z,a,l in along(path,3.4,.55):
            with m.at(T(x,12.2,z)@RY(a)):
                m.tube([(-l/2,.1,0),(-l/4,-.35,.1),(0,-.5,.1),(l/4,-.35,.1),(l/2,.1,0)],.09,t.second,5)
                for i in range(5): u=q.uniform(-.5,.5); m.ball((u*l,-.5+2*u*u+q.uniform(-.2,.2),.2),(q.uniform(.24,.4),.24,.12),mul(t.second,q.uniform(.95,1.25)),6,4)
                if q.random()<.4: m.ball((0,-.85,.2),(.36,.3,.3),hexc('f08a2c'),10,6)
def c_leaf(m,t):
    q=random.Random(5)
    for a,b,r in(((-19,12.6,20),(6,13.4,10),.75),((6,13.4,10),(16,12.6,14),.55),((-19,13.0,4),(-4,13.4,13),.55),((2,13.4,12),(4,12.8,-2),.45),((-24,12.7,-9),(-8,13.5,-15),.7),((-8,13.5,-15),(-1,12.8,-11),.5),((-11,13.4,-14),(-14,12.9,-26),.5)):
        m.cyl(a,b,r,t.wood,r*.85,9,'boards'); n=int(math.dist(a,b)*1.5)
        for i in range(n): 
            u=q.random(); p=[a[k]+(b[k]-a[k])*u for k in range(3)]; c=mul(hexc('6fae48'),q.uniform(.8,1.2)); m.ball((p[0]+q.uniform(-1.5,1.5),min(13.7,p[1]+q.uniform(-.7,.3)),p[2]+q.uniform(-1.5,1.5)),(q.uniform(.5,1.0),q.uniform(.25,.45),q.uniform(.5,1.0)),c,7,4)
            if i%5==0: m.ball((p[0]+q.uniform(-1.2,1.2),p[1]-r-.2,p[2]+q.uniform(-1.2,1.2)),.26,hexc('e2483f'),7,5)
def c_tent(m,t):
    fan(m,-1.5,12,LIVING,lambda i:hexc('e8564b') if i%2 else hexc('fff3da'),1.5,3.0,sag=.35); fan(m,-12.5,-14.5,BEDROOM,lambda i:hexc('e8564b') if i%2 else hexc('fff3da'),1.5,3.0,sag=.35)
    for path in(LIVING,BEDROOM):
        for i,(x,z,a,l) in enumerate(along(path,1.5,.3)):
            c=[hexc(k) for k in('ffd34d','4a86cc','fff3da')][i%3]
            with m.at(T(x,12.5,z)@RY(a)): m.slab([(-l/2,0),(0,-1.15),(l/2,0)],0,.08,c)
def c_pie(m,t):
    C=hexc('e3a854')
    for i in range(6): z=-.2+i*4.7; a,b=(-19,14.0 if i in(0,5) else 16); m.box(((a+b)/2,H-.3,z+.4),(b-a,.6,1.5),C,skip='y')
    for i in range(7): x=-16+i*4.8; m.box((x,H-.55,12),(1.5,.6,27.6 if x<9 else 21),mul(C,.93),skip='y')
    for i in range(5): m.box((-12.5,H-.3,-24+i*4.7),(23,.6,1.5),C,skip='y'); m.box((-22+i*4.7,H-.55,-14.5),(1.5,.6,23),mul(C,.93),skip='y')
    for path in(LIVING,BEDROOM):
        for i,(x,z,a,l) in enumerate(along(path,1.7,.25)): m.ball((x,12.15-(.25 if i%2 else 0),z),(l*.56,.62+.2*(i%3),.5),hexc('fffaf2'),9,6)
def c_ship(m,t):
    beams(m,hexc('f3efe2'),'boards',.8,.8,hexc('d9574a'))
    for path in(LIVING,BEDROOM):
        for i,(x,z,a,l) in enumerate(along(path,4.2,.4)):
            with m.at(T(x,12.0,z)@RY(a)): m.tube([(-l/2,0,0),(-l/4,-.55,.1),(0,-.75,.1),(l/4,-.55,.1),(l/2,0,0)],.13,hexc('e6cf9c'),6); m.ball((-l/2,0,.05),.26,GOLD,8,5)
def web(m,x,z,sx,sz,y,r=3.2):
    c=hexc('d8d2ea'); w=.035; rays=[(0,-1.0,0)]+[(sx*math.cos(a),-.12,sz*math.sin(a)) for a in(0,.52,1.05,1.57)]
    for d in rays: m.cyl((x,y,z),(x+d[0]*r,y+d[1]*r,z+d[2]*r),w,c,n=4,cap=False)
    for k in(.35,.6,.85):
        P=[(x+d[0]*r*k*.95,y+d[1]*r*k*.95,z+d[2]*r*k*.95) for d in rays[1:]]
        for a,b in zip(P,P[1:]): g=((a[0]+b[0])/2-sx*.12,(a[1]+b[1])/2+.02,(a[2]+b[2])/2-sz*.12); m.cyl(a,g,w,c,n=4,cap=False); m.cyl(g,b,w,c,n=4,cap=False)
        for d in(rays[1],rays[-1]): m.cyl((x,y-r*k*.95,z),(x+d[0]*r*k*.95,y+d[1]*r*k*.95,z+d[2]*r*k*.95),w,c,n=4,cap=False)
def c_spooky(m,t):
    beams(m,hexc('352849'),'boards',1.0,1.1,hexc('6e57a0'))
    for x,z,a,b in((-18.8,-1.8,1,1),(-18.8,25.8,1,-1),(-23.8,-25.8,1,1),(-1.2,-25.8,-1,1)): web(m,x,z,a,b,13.6)
    for i,(x,y,z) in enumerate(((6,11.7,5),(-9,12.0,12),(9,12.2,19),(-6,11.8,-10),(-19,12.0,-19))):
        with m.at(T(x,y,z)@RY(40+i*70)@RX(-25)): e_bat(m,t)
        m.cyl((x,y+.3,z),(x,H,z),.02,hexc('8c76b5'),n=4,cap=False)
def c_rocket(m,t):
    beams(m,hexc('c9d4de'),'plain',1.3,.7,hexc('8fa0b2'))
    for _,a,b,z in BEAMS: m.box(((a+b)/2,H-.74,z),(b-a-4,.12,.45),hexc('b9f0ff'),skip='y')
    for path in(LIVING,BEDROOM): sweep(m,path,[(.02,12.0),(.4,12.0),(.4,12.35),(.02,12.35)],lambda i:hexc('7fdcf5'))
SH=[('cottage'+str(k),dict(wood='a8733f',trim=SCHEME[k][3],main=SCHEME[k][2],second=SCHEME[k][1],cloth=SCHEME[k][2],sheet='fffaf0')) for k in range(6)]
for n,c in SH: look(n,c['wood'],c['trim'],c['main'],c['second'],c['cloth'],c['sheet'],'arch',l_wheel)((e_flower,c_cottage))
look('mushroom','9a6b42','fff3dc','e4473f','5fa05a','e4473f','fff6e6','cap',l_shroom)((e_shroom,c_shroom))
look('pumpkin','7d4e2a','f3b765','f08a2c','5f8f3a','f08a2c','fff0d0','pump',l_pump)((e_pump,c_pump))
look('treehouse','8a5d34','a87647','6fa84a','dc5148','7cb552','fdf6dc','gable',l_leaf)((e_leaf,c_leaf))
look('bigtop','d9574a','ffd75a','e2574c','3f78bf','3f78bf','fff3da','tent',l_star,'plain')((e_star,c_tent))
look('pie','d99a4e','fffaf2','e8647e','7fb56a','f29bb0','fffaf2','pie',l_cherry,'plain')((e_cherry,c_pie))
look('lighthouse','b67a45','ffffff','d9574a','2f5f94','2f5f94','ffffff','wheel',l_ship)((e_wheel,c_ship))
look('spooky','43355f','7f68b3','7a5bb0','7fb35a','8a5fc0','d9efc0','bat',l_candle,fire='9be04a')((e_bat,c_spooky))
look('rocket','b4c1ce','e9eff4','e2574c','4f9ad6','e2574c','eef6ff','pod',l_planet,'plain',fire='5fd0ff')((e_planet,c_rocket))
# ---- the room's own trim ------------------------------------------------------------------------------
def archway(m,t,x,z0,z1,open_=6.0,h=9.8,w=8.0):
    """a way through between two rooms: rounded, cased, with the house's emblem over it"""
    r=open_/2; o=arch(open_,h,14); top=o[2:]; c=mul(t.wood,1.06)
    for z,f in((z0,-1),(z1,1)):
        with m.at(T(x,0,z)):
            Q=[]
            for s in(-1,1): Q.append([(s*r,0,0),(s*w/2,0,0),(s*w/2,H,0),(s*r,H,0)] if s>0 else [(s*w/2,0,0),(s*r,0,0),(s*r,H,0),(s*w/2,H,0)])
            for a,b in zip(top,top[1:]): Q.append([(b[0],b[1],0),(a[0],a[1],0),(a[0],H,0),(b[0],H,0)])
            for q in Q: m.poly(q if f>0 else q[::-1],c,t.mat)
            i=arch(open_+.02,h,14); e=arch(open_+1.3,h+.7,14); 
            with m.at(RY(0 if f>0 else 180)):
                band(m,i[1:]+i[:1],e[1:]+e[:1],0,.35,t.trim)
                for s in(-1,1): m.box((s*(r+.36),.55,.25),(.95,1.1,.6),t.main)
                with m.at(T(0,h+1.5,.35)@S(1.15)): t.badge(m,t)
    for a,b in zip(o[1:]+o[:1],(o[1:]+o[:1])[1:]): m.poly([(x+a[0],a[1],z1),(x+a[0],a[1],z0),(x+b[0],b[1],z0),(x+b[0],b[1],z1)],mul(t.trim,.86))
def trim(t):
    m=Mesh(); m.dim=1.14
    for p in LOW: sweep(m,p,[(.24,0),(.24,.62),(.12,.78),(.0,.8)],t.trim)
    for p in LOW: sweep(m,p,[(.0,2.36),(.2,2.42),(.22,2.62),(.0,2.7)],t.trim)
    for p in(LIVING,BEDROOM,FOYER): sweep(m,p,[(.0,12.08),(.2,12.14),(.22,12.34),(.0,12.42)],t.trim)
    archway(m,t,-5,-3,-2); archway(m,t,-12,26,27)
    # the front door's casing, with a mat in front of it
    with m.at(T(-12,0,33)@RY(180)):
        i=arch(4.85,6.95,11); e=arch(6.5,7.75,11); band(m,i[1:]+i[:1],e[1:]+e[:1],-.05,.4,t.trim)
        with m.at(T(0,8.7,.2)@S(.8)): t.badge(m,t)
        m.box((0,.05,1.9),(4.6,.1,2.4),t.main,skip='Y'); m.box((0,.08,1.9),(3.9,.1,1.7),mul(t.main,1.18),skip='Y')
    return m
def overhead(t):
    """hidden while the furniture is moved, when the room is seen from above"""
    m=Mesh()
    for p in(LIVING,BEDROOM,FOYER): sweep(m,p,[(.0,13.0),(.25,13.1),(.35,13.5),(.9,14.0)],t.trim)
    m.dim=1.42; t.top(m,t); m.dim=1.15
    for x,z in((-1.5,12),(-12.5,-14.5)):
        with m.at(T(x,0,z)): t.head(m,t)
    return m
# ---- the second storey ------------------------------------------------------------------------------
BASE=[(.24,0),(.24,.62),(.12,.78),(.0,.8)]; RAIL=[(.0,2.36),(.2,2.42),(.22,2.62),(.0,2.7)]; PICT=[(.0,12.08),(.2,12.14),(.22,12.34),(.0,12.42)]
def slope(z): return LIFT*(z-STEP0)/(STEP1-STEP0)
def post(m,t,x,z,y,h=3.9):
    with m.at(T(x,y,z)):
        m.box((0,.4,0),(.8,.8,.8),t.main); m.lathe([(.26,.8),(.34,1.1),(.2,1.5),(.27,2.3),(.2,2.9),(.34,3.2)],t.trim,8); m.box((0,h-.45,0),(.72,.5,.72),t.main); m.ball((0,h+.12,0),(.4,.4,.4),GOLD,10,7)
def railing(m,t,a,b):
    """from a to b, each (x,y,z) on the floor; the rail follows the slope"""
    l=math.hypot(b[0]-a[0],b[2]-a[2]); n=max(2,int(l/1.15)); up=lambda p,h:(p[0],p[1]+h,p[2])
    m.tube([up(a,3.1),up(b,3.1)],.24,mul(t.wood,1.12),8); m.tube([up(a,.35),up(b,.35)],.13,t.trim,6)
    for i in range(1,n):
        u=i/n; p=[a[k]+(b[k]-a[k])*u for k in range(3)]
        with m.at(T(*p)): m.lathe([(.1,.3),(.17,.8),(.1,1.3),(.15,1.9),(.09,2.5),(.11,3.05)],t.trim,6)
def side(m,x,pts,col,mat,face=1):
    """a flat piece standing along z; pts are (z,y)"""
    m.poly([(x,y,z) for z,y in (pts if face>0 else pts[::-1])],col,mat)
def stairs(t):
    """seen from downstairs: the archway, the stairs and the foot of the hall"""
    m=Mesh(); m.dim=1.14; W=mul(t.wood,1.06); d=(STEP1-STEP0)/STEPS; h=LIFT/STEPS
    with m.at(T(-19.5,0,3)@RY(90)): archway(m,t,0,-.5,.5)
    for p in HALL_LOW:
        for prof in(BASE,RAIL): sweep(m,p,prof,t.trim)
    sweep(m,HALL,PICT,t.trim)
    for i in range(STEPS):
        z=STEP0+i*d; y=(i+1)*h
        m.poly([(-32,y-h,z),(-32,y,z),(-26,y,z),(-26,y-h,z)],mul(t.trim,.9)); m.poly([(-32,y,z),(-32,y,z+d),(-26,y,z+d),(-26,y,z)],W,t.mat)
        m.box((-29,y-.07,z-.02),(6,.14,.22),W)
        m.poly([(-30.9,y-h,z-.03),(-30.9,y+.03,z-.03),(-27.1,y+.03,z-.03),(-27.1,y-h,z-.03)],mul(t.main,.9)); m.poly([(-30.9,y+.03,z-.14),(-30.9,y+.03,z+d),(-27.1,y+.03,z+d),(-27.1,y+.03,z-.14)],t.main)
        for x in(-30.75,-27.25): m.poly([(x-.14,y+.045,z-.14),(x-.14,y+.045,z+d),(x+.14,y+.045,z+d),(x+.14,y+.045,z-.14)],t.trim)
        side(m,-26,[(z+d,0),(z,0),(z,y),(z+d,y)] if y<14 else [(z+d,0),(z,0),(z,14),(z+d,14)],W,t.mat)
    # the skirting that climbs the wall, the trim along the open side, and panels under it
    for x,w in((-31.86,.28),(-26,.34)):
        for z0,z1 in((STEP0-.2,STEP1),): 
            a,b=slope(z0)+.35,slope(z1)+(.55 if x<-30 else .35); lo=1.0
            P=[(z0,a-lo),(z1,b-lo),(z1,b+.35),(z0,a+.35)]
            if x>-30: P=[(z0,a-lo),(16.6,slope(16.6)+.35-lo),(16.6,slope(16.6)+.7),(z0,a+.35)]
            side(m,x+w/2,P[::-1],t.trim,'plain'); side(m,x-w/2,P,t.trim,'plain'); q,r=P[3],P[2]; m.poly([(x-w/2,q[1],q[0]),(x-w/2,r[1],r[0]),(x+w/2,r[1],r[0]),(x+w/2,q[1],q[0])],mul(t.trim,1.05))
    for z0 in(5.5,9.5,13.5,17.5,21.0):
        z1=min(z0+3.2,23.6); y0,y1=min(slope(z0)-1.6,12.6),min(slope(z1)-1.6,12.6)
        if y0<1.0: y0=1.0
        side(m,-25.94,[(z1,.9),(z0,.9),(z0,max(1.3,y0)),(z1,y1)],mul(W,.88),t.mat)
    side(m,-25.95,[(24,0),(2,0),(2,.62),(24,.62)],t.trim,'plain')
    m.poly([(-32,0,24),(-26,0,24),(-26,14,24),(-32,14,24)],W,t.mat)
    railing(m,t,(-26,slope(2.6),2.6),(-26,slope(16),16)); post(m,t,-26,2.1,0)
    # little plaques that climb the wall with you
    for k,z in enumerate((6.5,12.0,17.5)):
        with m.at(T(-31.95,slope(z)+6.6,z)@RY(90)):
            m.lathe_at=0; m.ball((0,0,0),(1.5,1.5,.16),t.trim,18,4); m.ball((0,0,.08),(1.25,1.25,.16),mul(t.second,1.05) if k%2 else mul(t.main,1.05),18,4)
            with m.at(T(0,0,.3)@S(.8)): t.badge(m,t)
    return m
def upstairs(t):
    """the trim of the second storey, hidden while the owner decorates downstairs"""
    m=Mesh(); m.dim=1.14; W=mul(t.wood,1.06)
    with m.at(T(0,LIFT,0)):
        with m.at(T(-19.5,0,21)@RY(90)): archway(m,t,0,-.5,.5)
        for p in UP_LOW+LAND_LOW: sweep(m,p,BASE,t.trim)
        for p in UP_LOW+HALL_UP: sweep(m,p,RAIL,t.trim)
        for p in(LIVING,HALL): sweep(m,p,PICT,t.trim)
        railing(m,t,(-26,0,24),(-26,0,16)); railing(m,t,(-26,0,16),(-20.1,0,16))
        for x,z in((-26,24),(-26,16)): post(m,t,x,z,-.2)
    sweep(m,HALL,[(.0,13.95),(.22,14.05),(.3,14.75),(.22,15.45),(.0,15.55)],t.wood,t.mat)
    m.box((-23,14.75,15.9),(6.2,1.5,.35),t.wood,t.mat); m.box((-26.05,14.75,20),(.35,1.5,8.1),t.wood,t.mat); m.box((-29,14.75,24.12),(6.1,1.5,.2),t.wood,t.mat,skip='Z')
    return m
def up_over(t):
    """the ceilings up there, with a lamp for the room and one for the hall"""
    m=Mesh(); rim=[(.0,13.0),(.25,13.1),(.35,13.5),(.9,14.0)]; q=Mesh(); q.dim=1.42; q.x=T(0,LIFT,0); t.top(q,t)
    for mat,(P,C,U,I) in q.parts.items():
        g=m.parts.setdefault(mat,[[],[],[],[]])
        for k in range(0,len(I),3):
            tri=I[k:k+3]
            if sum(P[i][2] for i in tri)/3<-2.4: continue      # that was the bedroom's
            b=len(g[0])
            for i in tri: g[0].append(P[i]); g[1].append(C[i]); g[2].append(U[i])
            g[3]+=[b,b+1,b+2]
    with m.at(T(0,LIFT,0)):
        for p in(LIVING,HALL): sweep(m,p,rim,t.trim)
        m.dim=1.15
        for x,z in((-1.5,12),(-25.5,8)):
            with m.at(T(x,0,z)): t.head(m,t)
    return m
# ---- furniture: the back stands at z=0 and it faces +z, the way the old pieces did -----------------------
def feet(m,w,d,h,col,z=0):
    for x in(-w/2+.3,w/2-.3):
        for y in(z+.3,z+d-.3): m.lathe_at=0; m.push(T(x,0,y)); m.lathe([(.2,0),(.3,.2),(.3,h*.5),(.2,h)],col,8); m.x=m.stack.pop()
def soft(m,c,d,col,r=.25):
    """a cushion"""
    x,y,z=c; a,b,e=[k/2 for k in d]; n=5
    with m.at(T(x,y,z)):
        prof=[(1-r,-1),(1-r*.3,-.8),(1,-.3),(1,.3),(1-r*.3,.8),(1-r,1)]
        for i in range(5):
            (p,u),(q,v)=prof[i],prof[i+1]
            for A,B,sw in((a,e,0),(e,a,1)):
                for s in(-1,1):
                    A0,A1=A-r*min(A,B)*(1-p)/r*r*1.5,A-r*min(A,B)*(1-q)/r*r*1.5; B0,B1=B-r*min(A,B)*(1-p)/r*r*1.5,B-r*min(A,B)*(1-q)/r*r*1.5
                    P=[(-A0,u*b,B0),(A0,u*b,B0),(A1,v*b,B1),(-A1,v*b,B1)]
                    with m.at(RY(90*sw+(180 if s<0 else 0))): m.poly(P,col)
        k=1.5*r*min(a,e)*r; m.poly([(-a+k,b,e-k),(a-k,b,e-k),(a-k,b,-e+k),(-a+k,b,-e+k)],mul(col,1.04))
def bed(t):
    m=Mesh(); w=4.4; W=t.wood
    board(m,t.shape,w,4.0,.5,-.32,.12,mul(W,1.08),t.trim,20,t.mat)
    with m.at(T(0,3.35,.2)@S(.72)): t.badge(m,t)
    board(m,t.shape,w,1.9,.5,6.25,6.6,mul(W,1.08),t.trim,16,t.mat)
    for s in(-1,1): m.box((s*(w/2-.12),1.15,3.2),(.3,.95,6.4),W,t.mat)
    feet(m,w+.15,7.0,.75,t.trim,-.4)
    soft(m,(0,1.75,3.2),(w-.45,.95,6.1),t.sheet,.35)
    soft(m,(0,2.1,3.85),(w-.12,.75,4.7),t.cloth,.4)
    m.box((0,2.49,1.75),(w-.55,.07,.75),t.sheet)
    for i in range(3):
        for s in(-1,0,1): m.ball((s*1.2+(.6 if i%2 else 0)*(1 if s<1 else -2.6 if i%2 else 0),2.49,2.8+i*1.05),(.27,.05,.27),t.second if (i+s)%2 else t.trim,10,4)
    for s in(-1,1): 
        with m.at(T(s*.98,2.4,.95)@RX(-24)): soft(m,(0,.1,0),(1.75,.55,1.2),mul(t.sheet,1.02),.5)
    return m
def closet(t):
    m=Mesh(); W=t.wood; w=4.2; d=2.5
    m.box((0,2.95,0),(w,4.7,d),W,t.mat); feet(m,w+.1,d+.1,.7,t.trim,-d/2-.05); m.box((0,.75,0),(w+.3,.3,d+.3),t.trim)
    m.box((0,5.35,0),(w+.45,.3,d+.4),t.trim)
    with m.at(T(0,5.45,0)): board(m,t.shape,w+.1,1.25,0,.55,.95,mul(W,1.08),t.trim,18,t.mat)
    with m.at(T(0,6.05,1.05)@S(.5)): t.badge(m,t)
    for s in(-1,1):
        m.box((s*1.02,3.45,d/2+.06),(1.92,3.4,.14),mul(W,1.12),t.mat); m.box((s*1.02,3.45,d/2+.15),(1.4,2.75,.1),t.main); m.box((s*1.02,3.45,d/2+.2),(1.1,2.4,.1),mul(t.main,1.14))
        m.ball((s*.2,3.3,d/2+.28),.14,GOLD,9,6)
        with m.at(T(s*1.02,3.5,d/2+.26)@S(.36)): t.badge(m,t)
    m.box((0,1.3,d/2+.08),(3.9,.75,.16),mul(W,1.12),t.mat)
    for s in(-1,1): m.ball((s*1.0,1.3,d/2+.22),.14,GOLD,9,6)
    return m
def fireplace(t):
    m=Mesh(); B={'rocket':hexc('9fb0c0'),'spooky':hexc('6a5a8c'),'pie':hexc('e9b468'),'bigtop':hexc('fff1d2'),'lighthouse':hexc('f3efe6')}.get(t.name,STONE); mt='plain' if t.name in('rocket','pie','bigtop') else 'stones'
    m.box((0,.18,2.5),(10.4,.36,4.6),mul(B,.96),mt,top=B)
    for s in(-1,1): m.box((s*3.45,3.1,1.5),(2.1,5.7,3.0),B,mt); m.box((s*3.45,.7,1.6),(2.5,.7,3.3),t.trim); m.box((s*3.45,5.6,1.6),(2.5,.5,3.3),t.trim)
    o=arch(4.8,4.6,12,.8); top=o[2:]
    for a,b in zip(top,top[1:]): m.poly([(b[0],b[1]+.3,2.9),(a[0],a[1]+.3,2.9),(a[0],6.12,2.9),(b[0],6.12,2.9)],B,mt)
    i=[(x,y+.3) for x,y in o]; e=[(x,y+.3) for x,y in arch(5.7,5.05,12,.8)]; band(m,i[1:]+i[:1],e[1:]+e[:1],1.2,3.12,t.main)
    m.box((0,3.2,.35),(4.9,6.0,.3),hexc('2b2422')); 
    for s in(-1,1): m.poly([(s*2.36,.36,.5),(s*2.36,.36,2.88),(s*2.36,4.5,2.88),(s*2.36,4.5,.5)][::-s],hexc('3a302c'))
    m.box((0,6.35,1.65),(9.6,.55,3.7),t.wood,t.mat); m.box((0,6.68,1.65),(9.9,.14,3.9),t.trim)
    with m.at(T(0,5.05 if t.name=='pie' else 5.5,3.2)@S(.72 if t.name=='pie' else .78)): t.badge(m,t)
    with m.at(T(0,6.72,.35)): board(m,t.shape,6.0,1.9,0,-.2,.15,mul(t.wood,1.1),t.trim,20,t.mat)
    for s in(-1,1): m.push(T(s*3.8,6.75,1.7)); m.lathe([(.45,0),(.15,.2),(.13,.7),(.34,.85)],GOLD,9); m.cyl((0,.8,0),(0,1.6,0),.16,t.sheet,n=8); m.ball((0,1.82,0),(.13,.26,.13),mix(t.door,WHITE,.4),7,5); m.x=m.stack.pop()
    m.box((0,.85,1.7),(3.4,.12,.12),IRON)
    for s in(-1,1): m.cyl((s*1.3,.3,1.4),(s*1.3,1.4,2.3),.09,IRON,n=6)
    for a,b in(((-1.5,.95,1.5),(1.5,.95,1.4)),((-1.4,.95,2.0),(1.45,.95,2.05)),((-1.2,1.35,1.7),(1.1,1.45,1.85))): m.cyl(a,b,.27,hexc('7b5031'),n=8,capcol=hexc('d9a86c'))
    return m
def fire(t):
    m=Mesh(); c=t.door
    for x,h,r,z in((0,2.5,.75,1.7),(-.75,1.8,.55,1.65),(.8,1.7,.55,1.75),(-.35,1.5,.5,2.0),(.4,1.35,.45,2.05)):
        with m.at(T(x,1.2,z)):
            for k,col in((1,c),(.62,mix(c,WHITE,.45))): m.poly([(-r*k,0,.02+.3*(1-k)),(r*k,0,.02+.3*(1-k)),(r*k*.75,h*k*.45,.02+.3*(1-k)),(0,h*k,.02+.3*(1-k)),(-r*k*.75,h*k*.45,.02+.3*(1-k))],col,flat=True)
    return m
def chair(t):
    m=Mesh(); W=t.wood; C=t.cloth
    feet(m,3.5,2.7,.75,W,.15); m.box((0,1.0,1.5),(3.5,.55,2.75),W,t.mat)
    with m.at(T(0,1.2,.55)@RX(-7)):
        board(m,t.shape,3.5,3.4,0,-.45,.1,C,W,18)
        board(m,t.shape,2.7,2.7,.1,.05,.35,mul(C,1.12),None,16)
        with m.at(T(0,2.05,.4)@S(.45)): t.badge(m,t)
    soft(m,(0,1.55,1.75),(2.5,.7,2.3),mul(C,1.12),.4)
    for s in(-1,1): soft(m,(s*1.55,1.75,1.6),(.7,1.5,2.5),C,.5); m.cyl((s*1.55,2.45,.45),(s*1.55,2.45,2.85),.36,C,n=10); m.ball((s*1.55,2.45,2.87),(.25,.25,.08),t.second,9,4)
    return m
def rug(t):
    """2.8 across and 2 deep; the house stretches it for each room"""
    m=Mesh(); n=40; sh=t.shape
    def edge(a,k):
        r=1.0
        if sh=='tent': r=.94+.06*math.cos(10*a)
        if sh in('pump','pie'): r=.95+.05*abs(math.cos(6*a))
        if sh=='bat': r=.93+.07*abs(math.cos(4*a))
        if sh=='gable': r=.95+.05*math.cos(12*a)
        return (1.4*k*r*math.sin(a),k*r*math.cos(a))
    R=[(1.0,.004,t.main),(.88,.008,t.trim),(.8,.011,t.second),(.56,.014,t.trim),(.5,.017,t.main)]
    for k,y,c in R: m.poly([(edge(2*P2*i/n,k)[0],y,edge(2*P2*i/n,k)[1]) for i in range(n)],c,flat=True)
    def disc(x,z,a,b,c,y=.02): m.poly([(x+a*math.sin(2*P2*i/12),y,z+b*math.cos(2*P2*i/12)) for i in range(12)],c,flat=True)
    for i in range(12): a=2*P2*i/12; x,z=edge(a,.68); disc(x,z,.075,.055,t.trim)
    def st(r,c,y,k=5): 
        P=[((r if i%2==0 else r*.45)*math.sin(P2*i/k)*1.2,(r if i%2==0 else r*.45)*-math.cos(P2*i/k)) for i in range(2*k)]
        for i in range(2*k): a,b=P[i],P[(i+1)%(2*k)]; m.poly([(0,y,0),(b[0],y,b[1]),(a[0],y,a[1])],c,flat=True)
    if t.name.startswith('cottage'):
        for i in range(6): a=2*P2*i/6; disc(.27*math.sin(a),.2*math.cos(a),.15,.12,t.trim,.02)
        disc(0,0,.13,.1,GOLD,.024)
    elif t.name=='mushroom':
        for i in range(5): a=2*P2*i/5; disc(.4*math.sin(a),.29*math.cos(a),.12,.09,WHITE,.02)
        disc(0,0,.17,.13,WHITE,.02)
    elif t.name=='rocket': disc(0,0,.3,.24,GOLD,.02); [disc(.5*math.sin(a),.36*math.cos(a),.05,.04,WHITE,.02) for a in(.3,1.7,3.0,4.4,5.5)]
    elif t.name=='lighthouse': st(.42,t.sheet,.02,4); st(.24,t.second,.024,4)
    else: st(.4,GOLD if t.name!='spooky' else hexc('b6ec62'),.02,6 if t.name=='pie' else 5)
    return m
