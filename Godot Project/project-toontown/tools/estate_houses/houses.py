"""The estate houses. +z is the front, one unit is a foot, and the front door stands at z = DOOR."""
import sys,os
HERE=os.path.dirname(os.path.abspath(__file__))
for d in('estate_yard','pitchfork_place','funny_farm_playground'): sys.path.insert(0,os.path.join(HERE,'..',d))
from pieces import *
if not hasattr(math,'dist'): math.dist=lambda a,b:math.sqrt(sum((u-v)**2 for u,v in zip(a,b)))
DOOR=7.15; DW,DH=4.6,6.6
GLASS=hexc('a6def7'); WARM=hexc('ffdf7a'); LIT=Mesh()
HOUSE={}; HSOLID={}; DOORS={}
def house(name,door,trim,solid):
    def wrap(f): HOUSE[name]=f; HSOLID[name]=[list(s) for s in solid]; DOORS[name]=(hexc(door),hexc(trim)); return f
    return wrap
def arch(w,h,n=9,squash=1.0):
    r=w/2; k=r*squash; return [(-r,0),(r,0)]+[(r*math.cos(math.pi*i/n),h-k+k*math.sin(math.pi*i/n)) for i in range(n+1)]
def band(m,a,b,z0,z1,col,closed=False):
    """a frame between two outlines with the same number of points"""
    n=len(a)
    for i in range(n if closed else n-1):
        j=(i+1)%n; p,q,u,v=a[i],a[j],b[i],b[j]
        m.poly([(p[0],p[1],z1),(u[0],u[1],z1),(v[0],v[1],z1),(q[0],q[1],z1)],col); m.poly([(u[0],u[1],z0),(v[0],v[1],z0),(v[0],v[1],z1),(u[0],u[1],z1)],mul(col,.92)); m.poly([(p[0],p[1],z1),(q[0],q[1],z1),(q[0],q[1],z0),(p[0],p[1],z0)],mul(col,.78))
def glass(m,shape,z):
    m.poly([(x,y,z) for x,y in shape],[mix(GLASS,WHITE,.45) if y>sum(p[1] for p in shape)/len(shape) else GLASS for x,y in shape],flat=True)
    LIT.x=m.x; LIT.poly([(x*.99,y,z+.03) for x,y in shape],WARM,flat=True)
def win(m,w,h,trim,box=None,shut=None,seed=0,cross=True,round_=True):
    """a window standing on the origin, facing +z"""
    s=arch(w,h) if round_ else [(-w/2,0),(w/2,0),(w/2,h),(-w/2,h)]; o=arch(w+.7,h+.35) if round_ else [(-w/2-.35,0),(w/2+.35,0),(w/2+.35,h+.35),(-w/2-.35,h+.35)]
    glass(m,s,.08); band(m,s[1:]+s[:1],o[1:]+o[:1],-.3,.3,trim)
    if cross: m.box((0,h/2,.14),(.16,h,.1),trim); m.box((0,h*.45,.14),(w,.16,.1),trim)
    m.box((0,-.14,.22),(w+1.1,.32,.9),trim)
    if shut:
        for k in(-1,1):
            x=k*(w/2+.35+w*.27); m.box((x,h*.46,.1),(w*.5,h*.94,.22),shut)
            for y in(.24,.46,.68): m.box((x,h*y,.23),(w*.36,h*.13,.08),mul(shut,1.13))
    if box:
        m.box((0,-.75,.75),(w+.7,.85,1.1),box); q=random.Random(seed)
        for i in range(max(3,int(w*1.7))): x=-w/2+(i+.5)*w/max(3,int(w*1.7)); m.ball((x,-.22,.8),(.36,.3,.36),GREEN,6,4); bloom(m,x,.18+q.uniform(0,.22),.95,.36,BLOOMS[(i+seed)%6])
def porthole(m,r,trim,n=16):
    P=[(r*math.cos(2*math.pi*k/n),r*math.sin(2*math.pi*k/n)) for k in range(n)]; glass(m,P,.1); m.ring((0,0,.08),r+.14,.24,trim,n,6,'z')
    for k in(0,1): m.box((0,0,.16),((.14,2*r,.1),(2*r,.14,.1))[k],trim)
def around(a,r,y,tilt=0): return RY(a)@T(0,y,r)@RX(tilt)
def doorway(m,trim,wall=None,depth=0,w=7.0,h=8.6,key=GOLD):
    """the arch round the door, and for a round house the little porch it stands in"""
    if wall:
        o=arch(w,h,9,.9); m.slab(o,DOOR-.15-depth,DOOR-.12,wall,mul(wall,.94)); 
        g=arch(w+.9,h+.45,9,.9); band(m,o[1:]+o[:1],g[1:]+g[:1],DOOR-1.1,DOOR+.35,trim)
    i=arch(DW+.05,DH,11); e=arch(DW+1.5,DH+.75,11); band(m,i[1:]+i[:1],e[1:]+e[:1],DOOR-.3,DOOR+.55,trim)
    if key: m.box((0,DH+.4,DOOR+.5),(.95,1.1,.45),key)
    m.box((0,-.7,DOOR+.95),(6.4,1.62,2.2),STONE,'stones',top=mul(STONE,1.08)); m.box((0,.13,DOOR+1.1),(3.6,.1,1.7),hexc('b5532f')); m.box((0,.15,DOOR+1.1),(3.0,.1,1.2),hexc('e0874c'))
    for k in(-1,1):                                                     # a lantern each side
        m.box((k*3.75,5.3,DOOR+.3),(.16,.16,1.0),IRON); m.lathe_at=0
        with m.at(T(k*3.75,4.3,DOOR+.7)): m.lathe([(.22,0),(.34,.1),(.34,.8),(.08,1.05)],hexc('ffe9a3'),8); m.lathe([(.48,.78),(.1,1.25),(0,1.3)],IRON,8); LIT.x=m.x; LIT.lathe([(.25,.02),(.37,.12),(.37,.78)],WARM,8)
def gable(m,hw,y0,y1,z0,z1,col,trim,p=1.4,sag=.5,n=8,k=5,mat='shingle',lean=0,curl=0):
    """a roof with its peak to the front, flared at the eaves like a storybook's"""
    def at(s,i,j,d=0):
        t=i/n; z=z0+(z1-z0)*j/k; y=y0+(y1-y0)*t**p-sag*math.sin(math.pi*j/k)*t+(curl*t*t if j in(0,k) else 0); return (s*hw*(1-t)+lean*t*t,y-d,z)
    tile=TEX[mat].get('tile',4.0)
    for s in(-1,1):
        L=0
        for i in range(n):
            a,b=at(s,i,0),at(s,i+1,0); d=math.dist(a,b)
            for j in range(k):
                q=[at(s,i,j+1),at(s,i,j),at(s,i+1,j),at(s,i+1,j+1)]; u=[((z0+(z1-z0)*jj/k)/tile,-l/tile) for jj,l in((j+1,L),(j,L),(j,L+d),(j+1,L+d))]
                if s<0: q=q[::-1]; u=u[::-1]
                m.poly(q,mul(col,.93+.1*i/n),mat,uv=u); r=[(x,y-.45,z) for x,y,z in q][::-1]; m.poly(r,mul(trim,.72))
            L+=d
            for j,w in((0,-1),(k,1)):                                   # bargeboards
                a,b=at(s,i,j),at(s,i+1,j); z=a[2]; e=[(a[0],a[1]-.95,z+w*.12),(a[0],a[1]+.12,z+w*.12),(b[0],b[1]+.12,z+w*.12),(b[0],b[1]-.95,z+w*.12)]
                m.poly(e if s*w<0 else e[::-1],trim); m.poly([(x,y,zz-w*.4) for x,y,zz in (e[::-1] if s*w<0 else e)],mul(trim,.8)); t=[(a[0],a[1]+.12,z+w*.12),(a[0],a[1]+.12,z-w*.3),(b[0],b[1]+.12,z-w*.3),(b[0],b[1]+.12,z+w*.12)]; m.poly(t if s*w>0 else t[::-1],mul(trim,1.05))
        for j in range(k): a,b=at(s,0,j),at(s,0,j+1); q=[(a[0],a[1]-.5,a[2]),(b[0],b[1]-.5,b[2]),(b[0],b[1]+.05,b[2]),(a[0],a[1]+.05,a[2])]; m.poly(q if s<0 else q[::-1],trim)
    m.tube([(at(1,n,j)[0],at(1,n,j)[1]+.08,at(1,n,j)[2]) for j in range(k+1)],.3,trim,7)
    return at
def gablewall(m,at,z,back,hw,y0,col,mat='boards',n=8,d=.4,face=1,vert=True):
    """the wall up under that roof"""
    P=[(min(hw,abs(at(1,i,back)[0]-at(1,n,back)[0]*(i/n)**2)),at(1,i,back)[1]-d,at(1,n,back)[0]*(i/n)**2) for i in range(n+1)]
    P=[(hw,y0,0)]+[p for p in P if p[1]>y0]
    for a,b in zip(P,P[1:]):
        q=[(-a[0]+a[2],a[1],z),(a[0]+a[2],a[1],z),(b[0]+b[2],b[1],z),(-b[0]+b[2],b[1],z)]
        if b[0]<.02: q=q[:3]
        m.poly(q if face>0 else q[::-1],col,mat,vert=vert)
def footing(m,w,z0,z1,h=1.1): m.box((0,h/2-2,(z0+z1)/2),(w,h+4,z1-z0),STONE,'stones',top=mul(STONE,1.06))
def chimney(m,x,y,z,h,col=hexc('c8674a'),lean=0,pot=True):
    with m.at(T(x,y,z)@RZ(lean)):
        m.box((0,h/2,0),(2.1,h,2.1),col,'bricks'); m.box((0,h+.2,0),(2.7,.6,2.7),STONE)
        if pot: m.lathe([(.7,h+.5),(.55,h+1.7),(.72,h+1.75),(.72,h+2.05),(.45,h+2.05),(0,h+1.4)],hexc('d98455'),10)
def vines(m,pts,seed,col=(92,160,72),blooms=None):
    q=random.Random(seed); m.tube(pts,.1,mul(col,.7),4)
    for a,b in zip(pts,pts[1:]):
        for i in range(int(math.dist(a,b)*2.2)):
            t=q.random(); c=[a[k]+(b[k]-a[k])*t+q.uniform(-.35,.35)*(k<2) for k in range(3)]; m.ball((c[0],c[1],c[2]+.1),(q.uniform(.25,.42),.28,.2),mul(col,q.uniform(.85,1.15)),6,4)
            if blooms and i%4==0: m.ball((c[0],c[1],c[2]+.3),.17,blooms,6,4)

# ---- the free one: a storybook cottage, in a scheme for each seat -------------
SCHEME=[('f7e6bd','4f86c6','e2574c','fff8e8'),('fbd9c0','3fa08a','f0a23a','fff8e8'),('d9ecf7','d9574a','3f7fc4','ffffff'),('f6efdf','7b5cc0','4fa35c','fffaf0'),('dff0cf','e08a35','b04a8f','fffbee'),('fbe6a2','5f8f3f','3f78bf','fff9ea')]
def cottage(m,k):
    wall,roof,door,trim=map(hexc,SCHEME[k]); beam=hexc('9a6b42')
    footing(m,15.4,-6.9,7.0)
    m.box((0,5.0,0),(14.6,8.4,13.4),wall,skip='yY')
    at=gable(m,9.4,8.0,19.6,-8.3,8.7,roof,trim,1.35,.55,9,6)
    for z,b,f in((6.7,6,1),(-6.7,0,-1)): gablewall(m,at,z,b,7.3,9.1,wall,'plain',9,.5,f)
    for x in(-7.2,7.2):
        for z in(-6.6,6.6): m.box((x,4.2,z),(.75,8.0,.75),beam)
    m.box((0,9.25,6.78),(14.6,.6,.5),beam); m.box((0,9.25,-6.78),(14.6,.6,.5),beam)
    doorway(m,trim)
    for s in(-1,1): m.push(T(s*5.05,3.1,6.72)); win(m,2.0,3.4,trim,hexc('c9763d'),None,seed=k+(s>0)); m.x=m.stack.pop()
    with m.at(T(0,11.2,6.72)): win(m,2.7,3.5,trim,hexc('c9763d'),door,seed=k+3)
    with m.at(T(0,16.3,6.95)): m.star((0,0),.75,0,GOLD)
    # the hood over the door, on two brackets
    for s in(-1,1):
        P=[(s*3.7,7.55,6.6),(s*3.7,7.3,9.4),(0,9.15,9.4),(0,9.4,6.6)]; m.poly(P if s<0 else P[::-1],roof,'shingle'); m.poly([(x,y-.3,z) for x,y,z in(P[::-1] if s<0 else P)],mul(trim,.78)); e=[(s*3.7,7.0,9.42),(s*3.7,7.35,9.42),(0,9.2,9.42),(0,8.75,9.42)]; m.poly(e if s>0 else e[::-1],trim); m.cyl((s*3.4,5.7,6.9),(s*3.4,7.2,8.7),.17,trim,n=6)
    # a round tower on one side for a reading corner
    with m.at(T(7.3,0,-.6)):
        m.lathe([(3.7,-2.5),(3.7,1.1),(3.35,1.1)],STONE,18,'stones'); m.lathe([(3.3,1.1),(3.3,11.4)],wall,18); m.lathe([(3.45,8.6),(3.6,8.75),(3.6,9.1),(3.45,9.25)],beam,18)
        m.lathe([(3.3,11.2),(4.35,10.6),(4.35,10.95),(3.1,12.6),(1.9,15.2),(.8,18.4),(0,20.4)],lambda i,j:trim if i<2 else roof,18,'shingle'); m.ball((0,20.6,0),.42,GOLD,10,6); m.slab([(0,20.9),(2.1,21.5),(0,22.1)],-.04,.04,door); m.cyl((0,20.6,0),(0,22.3,0),.08,IRON,n=5)
        for a in(35,90,145): 
            with m.at(around(a,3.26,3.6)): win(m,1.7,3.2,trim,hexc('c9763d') if a==90 else None,seed=k)
        for a in(20,90,160):
            with m.at(around(a,3.3,10.0)): porthole(m,.42,trim,10)
    for z in(-3.2,2.6):
        with m.at(T(-7.3,3.1,z)@RY(-90)): win(m,2.4,3.6,trim,hexc('c9763d'),door,seed=k+int(z))
    for x in(-3.4,3.4):
        with m.at(T(x,3.1,-6.7)@RY(180)): win(m,2.4,3.6,trim,None,door)
    chimney(m,-4.4,11.0,-2.4,8.2,lean=5)
    vines(m,[(-6.9,.6,6.95),(-6.8,4,7.05),(-6.4,7.4,7.05),(-4.9,9.6,7.0),(-3.4,11.2,6.95)],k,blooms=hexc(SCHEME[k][2]))
for k in range(6): house('base%d'%k,SCHEME[k][2],SCHEME[k][3],[('box',0,8,0,15,16,13.6),('post',7.3,-.6,3.6,12)])(lambda m,k=k:cottage(m,k))

# ---- the ones Clarabelle sells -------------------------------------------------
@house('mushroom','4f9d5c','fff3dc',[('post',0,0,6.6,14),('box',0,4.4,5,7.2,8.8,4),('post',-8.6,-1.4,2.2,7)])
def _(m):
    S_=hexc('f7ead0'); R=hexc('e4473f')
    m.lathe([(7.7,-2.5),(7.2,0),(6.4,2.4),(5.9,5.4),(5.9,8.4),(6.6,10.6)],lambda i,j:mul(S_,.92+.03*i),24)
    m.lathe([(5.8,9.7),(9.9,9.2),(10.6,9.7)],lambda i,j:mul(hexc('f2d3ae'),1.0 if j%2 else .84),44)
    m.lathe([(10.6,9.7),(10.75,10.7),(10.1,13.0),(8.4,15.7),(5.8,17.8),(2.8,18.9),(0,19.2)],lambda i,j:mul(R,.9+.03*i),28)
    for a,e,r in((12,28,1.9),(62,50,1.6),(100,22,1.5),(150,42,1.9),(205,25,1.5),(250,52,1.7),(300,24,1.8),(338,58,1.4),(20,72,1.3),(180,76,1.5),(38,12,1.0),(278,10,1.0),(128,10,1.1)):
        h=math.radians(e); 
        with m.at(RY(a)@T(0,10.0+9.0*math.sin(h),10.35*math.cos(h)**.75)@RX(90-e*1.02)): m.lathe([(r,-.2),(r*.96,.12),(r*.7,.3),(0,.4)],WHITE,16)
    doorway(m,hexc('fff3dc'),S_,4.5,key=R)
    for a in(48,-48,100,-128,170): 
        with m.at(around(a,5.95,4.2)): porthole(m,1.15,hexc('b9774a'))
    with m.at(around(0,6.2,9.0)): pass
    with m.at(T(-8.6,0,-1.4)@RZ(6)):
        m.lathe([(2.3,-2.5),(2.0,.4),(1.6,3.0),(1.75,5.2)],S_,14); m.lathe([(1.7,4.8),(3.3,4.7),(3.3,5.4),(2.6,6.9),(1.3,7.8),(0,8.1)],lambda i,j:hexc('f2d3ae') if i==0 else hexc('f0a23a'),18)
        for a,e in((20,30),(120,40),(230,30),(320,45)): 
            with m.at(RY(a)@T(0,5.1+2.6*math.sin(math.radians(e)),3.05*math.cos(math.radians(e))**.8)@RX(90-e)): m.ball((0,0,0),(.6,.16,.6),WHITE,9,4)
        with m.at(around(25,1.72,2.4)): porthole(m,.55,hexc('b9774a'),10)
    chimney(m,4.4,14.6,-3.4,5.0,hexc('b98a5e'),-6)
    for x,z,h in((5.9,5.4,1.6),(6.9,4.2,1.1),(-5.6,5.9,1.2)): m.cyl((x,-1,z),(x,h,z),.32,S_,n=8); m.lathe_at=0; m.push(T(x,h-.1,z)); m.lathe([(0,.02),(.85,0),(.75,.5),(.4,.85),(0,.95)],hexc('f0a23a'),12); m.x=m.stack.pop()
@house('pumpkin','6a9b3c','7d4e2a',[('post',0,-.6,7.2,14),('box',0,4.4,5,7.2,8.8,4)])
def _(m):
    O=hexc('f08a2c')
    with m.at(T(0,6.6,-.6)): m.ball((0,0,0),(9.6,7.6,7.6),lambda i,j:mul(O,(.88+.02*i)*(.8 if j%6 in(0,5) else 1.0)),60,14,ribs=10,rib=.17)
    m.lathe([(6.6,-2.5),(5.6,1.6)],hexc('c96d1f'),24)
    m.tube([(0,13.2,-.6),(.3,15.2,-.8),(1.3,16.9,-.7),(2.9,17.6,-.2)],[1.5,1.05,.8,.62],hexc('6f8f3c'),9)
    for a,l in((40,4.2),(160,4.8),(280,4.0)): 
        with m.at(T(0,14.1,-.6)@RY(a)@RX(18)):
            q=[(0,0,0),(1.7,.25,1.1),(1.9,.1,2.4),(.9,0,3.1),(0,-.35,l),(-.9,0,3.1),(-1.9,.1,2.4),(-1.7,.25,1.1)]; m.poly(q,(104,160,62)); m.poly(q[::-1],(72,120,46))
    m.tube([(1.0,14.4,.4),(3.2,15.4,1.8),(4.4,14.0,3.2),(3.6,13.0,4.2),(4.8,12.0,5.0)],.17,(104,160,62),6)
    doorway(m,hexc('8a5a30'),O,4.5,key=hexc('6a9b3c'))
    for s in(-1,1):                                                    # the eyes are the upstairs windows
        with m.at(T(s*3.75,9.0,5.75)@RY(s*24)@RX(-22)): 
            t=[(-1.65,0),(1.65,0),(s*-.25,2.7)]; o=[(-2.35,-.4),(2.35,-.4),(s*-.35,3.7)]; glass(m,t,.42); band(m,t,o,-1.2,.55,hexc('7d4e2a'),True); m.box((0,1.05,.46),(.16,2.1,.1),hexc('7d4e2a')); m.box((0,.8,.46),(2.3,.14,.1),hexc('7d4e2a'))
    for a in(72,-72,144,-144):
        h=math.radians(a); R_=1/math.sqrt((math.sin(h)/9.4)**2+(math.cos(h)/7.4)**2)
        with m.at(T(0,0,-.6)@around(a,R_,5.6)): porthole(m,1.15,hexc('7d4e2a'))
    for x,z,r in((8.0,5.6,1.15),(-7.6,6.2,.9),(-8.8,4.6,1.2)): m.push(T(x,r*.7,z)); m.ball((0,0,0),(r,r*.8,r),O,20,8,ribs=8,rib=.14); m.cyl((0,r*.6,0),(.15,r*1.2,0),.14,(104,140,62),n=5); m.x=m.stack.pop()
    vines(m,[(-8.8,.2,4.6),(-7.4,.3,7.0),(-4.4,.3,8.2)],2)
@house('lighthouse','2f6db0','ffffff',[('post',0,-.5,5.6,26),('box',0,4.4,4.5,7.2,8.8,5),('box',-7.2,4,-1.5,6.2,8,8)])
def _(m):
    R=hexc('dd4a44'); W=hexc('fbf8f0'); N=24
    m.lathe([(7.0,-2.5),(6.6,.8),(5.8,1.2)],STONE,N,'stones')
    H=[1.2,4.2,7.2,10.2,13.2,16.2,19.2]; rr=lambda y:5.4-1.7*((y-1.2)/18)**.8
    for i in range(6): m.lathe([(rr(H[i]),H[i]),(rr(H[i+1]),H[i+1])],R if i%2 else W,N)
    m.lathe([(3.7,19.2),(5.2,19.9),(5.2,20.4),(3.3,20.4)],STONE,N)
    for k in range(14): a=2*math.pi*k/14; x,z=4.95*math.sin(a),4.95*math.cos(a); m.cyl((x,20.4,z),(x,22.2,z),.1,W,n=5)
    m.ring((0,22.2,0),4.95,.14,W,28,5); m.ring((0,21.3,0),4.95,.09,W,28,5)
    m.lathe([(2.9,20.4),(2.9,24.2)],GLASS,12); LIT.x=X(); LIT.lathe([(2.93,20.5),(2.93,24.1)],WARM,12)
    for k in range(12): a=2*math.pi*(k+.0)/12; m.cyl((2.95*math.sin(a),20.4,2.95*math.cos(a)),(2.95*math.sin(a),24.3,2.95*math.cos(a)),.12,IRON,n=4)
    m.lathe([(3.6,24.2),(3.6,24.5),(2.9,25.8),(1.5,26.8),(.4,27.2),(0,27.3)],R,N); m.ball((0,27.8,0),.55,GOLD,10,6); m.cyl((0,28,0),(0,29.8,0),.08,IRON,n=5)
    m.push(T(0,-.5,0)); m.x=m.stack.pop()
    doorway(m,hexc('2f6db0'),W,4.6)
    for a,y in((0,11.4),(52,7),(-55,14.6),(0,16.8),(120,9),(190,13),(250,6)): 
        with m.at(around(a,rr(y+1.2)-.08,y,-4)): win(m,1.6,2.6,hexc('2f6db0'),None)
    # the keeper's kitchen
    with m.at(T(-7.2,0,-1.5)):
        m.box((0,-.7,0),(6.6,3.6,8.4),STONE,'stones'); m.box((0,4,0),(6,6.2,7.8),W,'boards',skip='yY'); at=gable(m,4.0,6.7,11.4,-4.7,4.7,R,W,1.2,.2,5,3)
        for z,b,f in((3.9,3,1),(-3.9,0,-1)): gablewall(m,at,z,b,3.0,7.1,W,'boards',5,.4,f)
        with m.at(T(0,3.0,3.92)): win(m,2.2,3.0,hexc('2f6db0'),hexc('2f6db0'),seed=2)
        with m.at(T(-3.0,3.0,0)@RY(-90)): win(m,2.2,3.0,hexc('2f6db0'),None)
        chimney(m,-1.0,9.0,-2.4,3.6)
    with m.at(T(4.6,2.9,5.9)@RY(28)): m.ring((0,0,0),1.05,.3,lambda i,j:R if (i//3)%2 else W,24,7,'z')
    for x,z in((6.9,4.6),(7.4,3.3)): m.cyl((x,-.8,z),(x,2.4,z),.32,WOOD,n=8); m.ring((x,1.8,z),.36,.1,hexc('e8d7a8'),10,5)
@house('rocket','f0a23a','e9eef5',[('post',0,-.4,6.4,24),('box',0,4.4,4.8,7.2,8.8,4.4),('box',8,3,-.4,5,6,1.2),('box',-8,3,-.4,5,6,1.2)])
def _(m):
    W=hexc('eef2f7'); B=hexc('3f7fd0'); R=hexc('e2503f'); N=26
    m.lathe([(5.0,-2.5),(5.0,.5),(5.7,1.6),(6.3,4.5),(6.45,8.5),(6.0,13),(4.9,17.4),(4.1,19.6)],lambda i,j:B if i in(1,) else W,N)
    m.lathe([(6.42,7.6),(6.7,7.9),(6.7,8.9),(6.44,9.2)],R,N); m.lathe([(5.55,14.6),(5.8,14.8),(5.65,15.5),(5.3,15.7)],B,N)
    m.lathe([(4.1,19.6),(4.35,19.8),(3.5,22.4),(2.1,25.0),(.7,27.0),(0,27.5)],R,N); m.cyl((0,27.2,0),(0,29.8,0),.12,IRON,n=6); m.ball((0,30,0),.55,GOLD,12,7)
    for k in range(20): a=2*math.pi*k/20; m.ball((6.72*math.sin(a),8.4,6.72*math.cos(a)),.17,mul(W,.9),6,4)
    fin=[(5.0,2.2),(7.8,-1.2),(10.3,-1.2),(9.7,4.4),(7.6,8.8),(5.6,11.6)]
    for a in(0,90,180):
        with m.at(RY(a)): m.slab([(5.0,2.0),(7.4,-1.2),(10.2,-1.2),(9.8,4.0),(7.8,8.4),(5.7,11.4)],-.45,.45,R,mul(R,.85)); m.ring((9.95,1.4,0),.0001,.001,GOLD,3,3)
    doorway(m,hexc('b8c4d4'),W,4.4,key=B)
    for a,y,r in((0,11.4,1.5),(60,5.4,1.15),(-60,5.4,1.15),(125,11,1.2),(-125,11,1.2),(0,17.0,.95)):
        rad=6.45 if y<9 else 6.2 if y<12 else 5.05
        with m.at(around(a,rad,y,0 if y<9 else -9 if y<12 else -14)): porthole(m,r,GOLD)
    for s in(-1,1): m.push(T(s*4.9,-.4,5.6)); m.lathe([(.7,-1),(1.0,.2),(.7,1.5),(.35,1.9)],IRON,10); m.x=m.stack.pop()
    with m.at(T(-4.8,14.0,2.2)@RZ(35)): m.cyl((0,0,0),(0,2.2,0),.14,IRON,n=5); m.lathe([(0,2.0),(.9,2.3),(1.5,3.0),(1.4,3.05),(.8,2.5),(0,2.3)],W,14); m.cyl((0,2.2,0),(0,3.5,0),.07,R,n=4)
@house('pie','c2456b','fff6e2',[('post',0,-1.5,7.4,13),('box',0,4.4,5,7.2,8.8,4)])
def _(m):
    tin=hexc('c6ced8'); C=hexc('e3a75a'); W=hexc('fffaf0')
    with m.at(T(0,0,-1.5)@S(.92,1,.92)):
        m.lathe([(7.6,-2.5),(7.6,.3),(7.9,.5),(8.0,1.1),(7.8,1.3),(8.6,6.6)],lambda i,j:mul(tin,1.08 if i in(2,3) else 1.0),40); m.lathe([(8.6,6.6),(9.5,6.7),(9.5,7.0),(8.4,7.0)],tin,40)
        for k in range(26): a=2*math.pi*k/26; m.ball((8.75*math.sin(a),7.45,8.75*math.cos(a)),(1.2,.85,1.2),mul(C,1.05 if k%2 else .93),9,6)
        for r,y,h in((8.1,7.2,2.3),(5.6,9.3,2.2),(3.2,11.2,2.0)): m.ball((0,y+h*.45,0),(r,h*.92,r),W,40,9,ribs=12,rib=.14)
        with m.at(T(0,12.6,0)): m.lathe([(1.7,0),(1.2,1.0),(.6,1.9),(0,2.5)],W,14)
        m.ball((0,15.2,0),(1.75,1.65,1.75),hexc('d92f3f'),18,11); m.tube([(0,16.7,0),(.3,18.2,.1),(1.2,19.5,.2)],.13,(92,130,50),6); leaf(m,T(.7,18.7,.1)@RY(60),1.3)
        for k,c in enumerate(('6a4bb0','d92f3f','4a62c0','d92f3f','6a4bb0','4a62c0','d92f3f','6a4bb0')): a=math.radians(k*45+22); m.ball((7.0*math.sin(a),9.6,7.0*math.cos(a)),.78,hexc(c),11,7)
    doorway(m,hexc('fff6e2'),C,4.6,key=hexc('d92f3f'))
    for a in(48,-48,95,-95,150,-150): 
        with m.at(T(0,0,-1.5)@around(a,7.6,3.6,8)): porthole(m,1.15,W)
    with m.at(T(0,9.0,DOOR-.2)): 
        for k in range(7): m.ball(((k-3)*1.0,.45-.045*(k-3)**2*2.2,0),(.66,.6,.62),W,9,6)
    for s in(-1,1): m.push(T(s*8.3,0,6.1)@RZ(s*-9)); m.cyl((0,-1,0),(0,5.2,0),.24,tin,n=8); m.push(T(0,6.0,0)); m.ball((0,0,0),(.95,1.35,.4),tin,12,8) if s<0 else [m.cyl((x,-.8,0),(x,1.5,0),.13,tin,n=6) for x in(-.6,-.2,.2,.6)]+[m.box((0,-.7,0),(1.5,.5,.3),tin)]; m.x=m.stack.pop(); m.x=m.stack.pop()
@house('treehouse','c9763d','e8c98f',[('post',0,-.5,6.3,20),('box',0,4.4,4.8,7.2,8.8,4.4)])
def _(m):
    B=hexc('8a5f3a'); G=[(92,164,66),(78,146,58),(108,180,76)]; q=random.Random(5)
    with m.at(T(0,0,-.5)): 
        m.lathe([(8.4,-2.5),(7.2,.2),(6.1,2.4),(5.5,6),(5.2,10),(5.6,13.5),(6.4,15.5)],lambda i,j:mul(B,1.04 if j%3 else .84),42,ribs=14,rib=.1)
        for a in(38,-42,95,150,-100,-155): m.push(RY(a)); m.tube([(0,2.6,5.4),(0,.9,7.6),(0,-.6,9.3)],[1.25,.9,.4],B,8); m.x=m.stack.pop()
        for k in range(13): a=2*math.pi*k/13; r=q.uniform(2.9,3.7); d=6.4 if k%2 else 5.2; m.ball((d*math.sin(a),16.6+2.2*(k%2)-(.0 if abs(math.sin(a/2))>.35 else -1.8),d*math.cos(a)),(r,r*.86,r),G[k%3],13,9)
        m.ball((0,20.6,-1.5),(6.0,4.4,5.4),G[2],18,11); m.ball((-3.2,22.8,-1),(3.2,2.6,3.0),G[0],13,9); m.ball((3.4,22.2,.4),(2.9,2.5,2.8),G[1],13,9)
        for k in range(12): a=q.uniform(0,6.28); m.ball((8.9*math.sin(a),16.8+q.uniform(-1.5,2),8.9*math.cos(a)),.5,hexc('e2503f'),8,6)
    # the lookout, out over the door
    m.box((0,10.6,6.3),(9.4,.5,5.6),B,'boards'); [m.cyl((s*3.9,10.3,8.4),(s*3.0,7.4,5.0),.28,B,n=6) for s in(-1,1)]
    W=hexc('f0cf8b'); m.box((0,13.1,5.4),(6.4,4.6,3.8),W,'boards',skip='yY'); at=gable(m,4.4,14.9,19.0,2.4,8.5,hexc('d9574a'),CREAM,1.2,.2,5,3)
    gablewall(m,at,7.32,3,3.2,15.3,W,'boards',5,.4,1)
    with m.at(T(0,12.0,7.32)): win(m,2.5,2.8,CREAM,hexc('4f9d8f'),hexc('4f9d8f'),seed=4)
    for x in(-4.5,-3.0,3.0,4.5): m.cyl((x,10.8,8.9),(x,12.6,8.9),.13,CREAM,n=5)
    for s in(-1,1): m.cyl((s*4.5,12.5,8.9),(s*2.9,12.5,8.9),.13,CREAM,n=5); m.cyl((s*4.5,12.5,8.9),(s*4.5,12.5,4.6),.13,CREAM,n=5); m.cyl((s*4.5,10.8,6.6),(s*4.5,12.5,6.6),.13,CREAM,n=5)
    doorway(m,hexc('e8c98f'),B,4.4,key=(92,164,66))
    for a in(58,-58,125,-125): 
        with m.at(T(0,0,-.5)@around(a,5.75,4.4)): porthole(m,1.1,hexc('e8c98f'))
    for s,x in((1,6.6),): 
        for k in(-.55,.55): m.cyl((x+k,-.6,6.6),(x+k-2.2,10.8,6.2),.12,hexc('d9b26a'),n=5)
        for k in range(9): t=(k+.7)/9.6; m.box((x-2.2*t,-.6+11.4*t,6.62-.4*t),(1.3,.2,.3),B)
    m.tube([(-7.8,15.0,1.6),(-7.8,8.0,1.6)],.08,hexc('e8d7a8'),4); m.ring((-7.8,6.7,1.6),1.2,.38,IRON,18,7,'z')
@house('bigtop','e2503f','ffd34d',[('post',0,-1.1,7.6,16),('box',0,4.4,5,7.2,8.8,4)])
def _(m):
    R=hexc('e2503f'); W=hexc('fff6e2'); B=hexc('3f7fd0'); N=32; st=lambda a,b:(lambda i,j:a if (j//2)%2 else b)
    with m.at(T(0,0,-1.1)@S(.93,1,.93)):
        m.lathe([(8.5,-2.5),(8.4,.5),(8.0,8.6)],st(R,W),N); m.lathe([(8.45,-.2),(8.6,0),(8.55,.8),(8.4,.9)],B,N)
        m.lathe([(9.3,8.5),(7.2,10.3),(4.9,12.7),(2.9,15.8),(1.5,19.2),(.5,22.0),(0,22.2)],st(R,W),N); m.lathe([(8.0,8.4),(9.3,8.5)],mul(W,.75),N)
        for j in range(16):
            a0,a1=2*math.pi*j/16,2*math.pi*(j+1)/16; c=B if j%2 else hexc('ffd34d'); p=lambda a,y,r=9.36:(r*math.sin(a),y,r*math.cos(a)); am=(a0+a1)/2
            if j in(0,15): continue
            Q=[p(a0,8.7),p(a0,7.7),p(a0+(am-a0)*.5,7.1),p(am,6.9),p(a1-(am-a0)*.5,7.1),p(a1,7.7),p(a1,8.7)]; m.poly(Q,c); m.poly(Q[::-1],mul(c,.75)); m.ball(p(a0,8.65),.26,hexc('ffd34d'),7,5)
        m.cyl((0,21.6,0),(0,26.4,0),.16,hexc('ffd34d'),n=7); m.ball((0,26.5,0),.4,hexc('ffd34d'),9,6); m.slab([(.1,23.4),(4.0,24.6),(.1,25.8)],-.05,.05,B)
        for a in(45,135,225,315): m.push(RY(a)); m.cyl((0,9.0,8.7),(0,13.6,8.7),.12,hexc('ffd34d'),n=6); m.slab([(.1,11.6),(2.0,12.4),(.1,13.2)],8.65,8.75,R); m.x=m.stack.pop()
        for a in(55,-55,110,-110,165): 
            with m.at(around(a,8.15,3.8,-3)): win(m,2.2,3.0,hexc('ffd34d'),None,B)
    doorway(m,hexc('ffd34d'),B,4.6,w=7.4,h=8.7,key=None)
    with m.at(T(0,0,DOOR)): m.slab([(-3.6,8.6),(3.6,8.6),(3.1,11.3),(0,12.4),(-3.1,11.3)],-.5,.2,R,mul(R,.8)); m.star((0,10.3),1.35,.2,hexc('ffd34d')); [m.ball((-3+k*1.0,8.95,.3),.2,WHITE,7,5) for k in range(7)]
    for s in(-1,1): m.push(T(s*7.6,0,7.2)); m.lathe([(1.3,-1),(1.3,1.0),(1.05,1.1),(1.05,1.9),(0,1.9)],lambda i,j:B if i==0 else hexc('ffd34d'),14); m.ball((0,3.0,0),1.15,lambda i,j:(R,W,B,W)[(j//2)%4],16,9); m.x=m.stack.pop()
@house('spooky','7bbf4a','cbb8e6',[('box',0,9,-.2,13.4,18,13),('box',6.6,5,-1,5,12,7)])
def _(m):
    P=hexc('7a5fa8'); D=hexc('4b3f73'); T_=hexc('cbb8e6'); V=hexc('8fd05a')
    footing(m,13.4,-6.8,6.95)
    # walls that lean out as they climb
    def wall(y0,y1,a0,a1,b0,b1,c):
        F=lambda a,b,y:[(-a,y,b[1]),(a,y,b[1]),(a,y,b[0]),(-a,y,b[0])]; L,U=F(a0,b0,y0),F(a1,b1,y1)
        for i in range(4): j=(i+1)%4; m.poly([L[i],L[j],U[j],U[i]],c,'boards')
    wall(1.0,9.4,6.0,6.5,(-6.2,6.75),(-6.5,6.75),P); m.box((0,9.6,.1),(14.0,.6,14.2),T_); wall(9.8,15.6,6.2,7.0,(-6.2,6.6),(-6.8,6.9),mul(P,1.1))
    at=gable(m,9.0,14.6,26.5,-8.2,8.4,D,T_,1.9,.9,10,6,lean=1.6,curl=.8); 
    for z,b,f in((6.9,6,1),(-6.8,0,-1)): gablewall(m,at,z,b,7.0,15.6,mul(P,1.1),'boards',10,.5,f)
    doorway(m,T_,key=V)
    for s in(-1,1):
        with m.at(T(s*4.75,3.0,6.78)@RZ(s*4)): win(m,1.9,3.9,T_,None,None)
        with m.at(T(s*3.6,11.0,6.85)@RZ(s*-6)): win(m,2.1,3.4,T_,None,V)
    with m.at(T(.3,17.4,7.0)): porthole(m,1.05,T_)
    for s in(-1,1): e=[(s*3.7,7.6,6.7),(s*3.9,7.3,9.4),(0,9.0,9.6),(0,9.3,6.7)]; m.poly(e if s<0 else e[::-1],D,'shingle'); m.poly([(x,y-.3,z) for x,y,z in(e[::-1] if s<0 else e)],T_); g=[(s*3.9,7.0,9.42),(s*3.9,7.35,9.42),(0,9.1,9.62),(0,8.65,9.62)]; m.poly(g if s>0 else g[::-1],T_); m.cyl((s*3.5,5.6,6.9),(s*3.5,7.2,8.9),.17,T_,n=6)
    with m.at(T(7.0,0,-1)):                                              # the crooked tower
        m.lathe([(3.2,-2.5),(3.0,1.0),(2.6,1.2),(2.7,13.2)],lambda i,j:D if i<2 else P,12); m.lathe([(2.7,13.0),(3.8,12.5),(3.8,12.9),(2.4,15.2),(1.3,18.6),(.5,22),(0,23.6)],lambda i,j:T_ if i<2 else D,12)
        m.tube([(0,23.2,0),(.5,24.6,0),(1.4,25.2,0)],[.24,.16,.1],D,6); m.ball((1.6,25.2,0),.26,V,8,5)
        for a,y in((40,3.8),(90,8.4),(30,9.4)): 
            with m.at(around(a,2.62,y)): win(m,1.3,2.6,T_,None)
    for z in(-3,2.4):
        with m.at(T(-6.25,3.2,z)@RY(-90)@RX(3)): win(m,2.2,3.6,T_,None,V)
        with m.at(T(-6.6,11,z)@RY(-90)@RX(5)): win(m,2.0,3.0,T_,None)
    for x in(-3,3): 
        with m.at(T(x,3.2,-6.3)@RY(180)): win(m,2.2,3.6,T_,None,V)
    chimney(m,-4.2,17.2,-2.6,7.4,hexc('6b6480'),14)
    for x,y,z,s in((-2.6,22.4,8.6,1.0),(3.6,20.6,9.0,.8),(-6.0,18.8,8.8,.75)):   # bats, all smiles
        with m.at(T(x,y,z)@S(s)):
            m.ball((0,0,0),(.45,.55,.4),hexc('3a3158'),10,7); eyes(m,(0,.12,.36),.24,.34)
            for k in(-1,1): w=[(k*.3,.15,0),(k*1.2,.75,-.1),(k*2.0,.2,-.2),(k*1.55,-.1,-.15),(k*1.1,.05,-.1),(k*.75,-.25,-.05)]; m.poly(w if k<0 else w[::-1],hexc('5a4d85')); m.poly(w[::-1] if k<0 else w,hexc('5a4d85')); m.cyl((k*.22,.4,0),(k*.32,.85,0),.12,hexc('3a3158'),r2=.02,n=5)
    for x,z in((-7.4,6.6),(7.9,5.4)): m.push(T(x,.75,z)); m.ball((0,0,0),(1.05,.85,1.0),hexc('f08a2c'),20,8,ribs=8,rib=.14); eyes(m,(0,.2,.85),.4,.6); smile(m,(0,-.2,.93),.9,.8); m.cyl((0,.6,0),(.1,1.15,0),.14,GREEN,n=5); m.x=m.stack.pop()

# ---- doors --------------------------------------------------------------------
def leafdoor(m,s,col,trim,dep=.24):
    """one half of a round door. It hangs from its own edge, so x runs 0 to the middle."""
    w=DW/2; r=w; n=8; P=[(0,0),(w,0)]+[(w*(1-math.sin(math.pi/2*i/n)),DH-r+r*math.cos(math.pi/2*i/n)) for i in range(n+1)]
    P=[(w-x if 0 else x,y) for x,y in P]                                # tall edge at the middle
    P=[(0,.02),(w-.03,.02)]+[(w-.03-(w-.03)*math.sin(math.pi/2*i/n),DH-r+r*math.cos(math.pi/2*i/n)-.03) for i in range(n+1)]
    if s>0: P=[(-x,y) for x,y in P][::-1]
    m.slab(P,-dep/2,dep/2,col,mul(col,.85))
    for f in(-1,1):
        for y,h in((1.35,1.9),(3.75,2.1)): m.box((-s*w*.52,y,f*(dep/2+.03)),(w*.62,h,.08),mul(col,1.14)); m.box((-s*w*.52,y,f*(dep/2+.07)),(w*.44,h*.76,.06),mul(col,.95))
        m.ball((-s*(w-.32),2.75,f*(dep/2+.16)),.2,GOLD,9,6)
def doorparts(name):
    col,trim=DOORS[name]; flat=Mesh(); a=arch(DW,DH,11); flat.poly([(x,y,-.06) for x,y in a],mul(col,.6))
    for s in(-1,1):
        with flat.at(T(s*DW/2,0,0)@S(1,1,.35)): leafdoor(flat,s,col,trim)
    flat.box((0,2.9,.03),(.07,5.7,.08),mul(col,.55)); L,R=Mesh(),Mesh(); leafdoor(L,-1,col,trim); leafdoor(R,1,col,trim); return flat,L,R
def hole(s):
    m=Mesh(); w=DW/2; n=8; P=[(0,0),(w,0)]+[(w*math.cos(math.pi/2*i/n),DH-w+w*math.sin(math.pi/2*i/n)) for i in range(n+1)]
    if s<0: P=[(-x,y) for x,y in P][::-1]
    m.poly([(x,0,y) for x,y in P],(0,0,0),flat=True); return m      # stands up in z, the way door_motion.gd shifts it
