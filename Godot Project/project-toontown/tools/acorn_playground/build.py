"""Builds the Acorn Acres playground: the ground, the Great Oak, the fence, the scenery and
the plan that acorn_playground.gd reads. East is +x, north is -z, one unit is a foot.
The way the ground is cut and curbed comes from tools/funny_farm_playground."""
import sys,os,json
HERE=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,HERE)
from woods import *
OUT=sys.argv[1]; R=random.Random(12); BLK=70.0
WATER=-1.7
GATES=[(0,128,0,-1),(-120,8,1,0),(120,8,-1,0)]     # mouth, and the way out of it
POND=(80,62,25,19)
HALF=[(17,127),(52,124),(90,108),(112,76),(116,45),(119,26),(119,-10),(114,-44),(99,-84),(66,-117),(26,-129)]
EDGE=[(x,z) for x,z in HALF]+[(-x,z) for x,z in HALF[::-1]]
RING=28.0
PATHS=[([(0,136),(0,28)],6.5),([(-128,8),(-60,6),(-27,0)],5.2),([(128,8),(60,6),(27,0)],5.2),([(0,-28),(0,-98)],6),
 ([(-19,-20),(-36,-42),(-62,-62)],4.6),([(19,-20),(36,-42),(62,-62)],4.6),([(-62,-60),(-32,-73),(0,-75),(32,-73),(62,-60)],4.5),
 ([(-24,14),(-50,34),(-84,56)],4.6),([(0,78),(-26,80),(-49,88)],4.6),([(0,78),(18,84),(35,96)],4.6),([(24,14),(40,30),(56,44)],4.4)]
CIRCLE=[(i*18*math.pi/180) for i in range(21)]
ROUND=[(0,-92,11),(-62,-60,8),(62,-60,8),(-82,54,8),(35,96,8),(-50,89,8)]
def smooth(a,b,v):
    t=max(0,min(1,(v-a)/(b-a))); return t*t*(3-2*t)
def curve(P,n=8,closed=False):
    Q=[]; m=len(P)
    for i in range(m if closed else m-1):
        g=lambda k:P[k%m] if closed else P[max(0,min(m-1,k))]
        a,b,c,d=g(i-1),g(i),g(i+1),g(i+2)
        for k in range(n):
            t=k/n; Q.append(tuple(.5*(2*b[j]+(c[j]-a[j])*t+(2*a[j]-5*b[j]+4*c[j]-d[j])*t*t+(3*b[j]-a[j]-3*c[j]+d[j])*t**3) for j in(0,1)))
    return Q if closed else Q+[P[-1]]
EDGE=curve(EDGE,6,True)
LINES=[(curve(p,6) if len(p)>2 else p,w) for p,w in PATHS]+[([(RING*math.sin(a),RING*math.cos(a)) for a in CIRCLE],5.0)]
def seg(x,z,a,b):
    dx,dz=b[0]-a[0],b[1]-a[1]; t=max(0,min(1,((x-a[0])*dx+(z-a[1])*dz)/(dx*dx+dz*dz+1e-9))); return math.hypot(x-a[0]-dx*t,z-a[1]-dz*t)
memo={}
def cached(f):
    def g(x,z):
        k=(f.__name__,round(x,3),round(z,3))
        if k not in memo: memo[k]=f(x,z)
        return memo[k]
    return g
@cached
def inside(x,z):
    """how far inside the fence"""
    d=1e9; hit=False
    for i in range(len(EDGE)):
        a,b=EDGE[i],EDGE[(i+1)%len(EDGE)]; d=min(d,seg(x,z,a,b))
        if (a[1]>z)!=(b[1]>z) and x<(b[0]-a[0])*(z-a[1])/(b[1]-a[1])+a[0]: hit=not hit
    return d if hit else -d
@cached
def road(x,z):
    """below 0 on a path"""
    d=min(math.hypot(x-a,z-b)-r for a,b,r in ROUND)
    for p,w in LINES:
        for a,b in zip(p,p[1:]): d=min(d,seg(x,z,a,b)-w)
    return d
@cached
def gate(x,z):
    """how far outside the nearest tunnel's mound. The mound leans to the tunnel's left"""
    d=1e9
    for gx,gz,ox,oz in GATES:
        along=-((x-gx)*ox+(z-gz)*oz); across=(x-gx)*-oz+(z-gz)*ox
        d=min(d,math.hypot(max(0,across-20,-34-across),max(0,-along,along-36)))
    return d
@cached
def log(x,z):
    """how far outside the hollow log itself"""
    return min(math.hypot(max(0,abs((x-gx)*-oz+(z-gz)*ox)-13),max(0,-(-((x-gx)*ox+(z-gz)*oz)),-((x-gx)*ox+(z-gz)*oz)-12)) for gx,gz,ox,oz in GATES)
def shore(x,z):
    q=math.hypot((x-POND[0])/POND[2],(z-POND[1])/POND[3]); return (1-q)*(POND[2]*POND[3])/max(1e-6,math.hypot((x-POND[0])*POND[3]/POND[2],(z-POND[1])*POND[2]/POND[3]))*q if q>.3 else 14
FLAT=[(0,0,23),(0,-108,20),(-72,-72,21),(72,-72,21),(-94,61,16),(44,106,17),(-62,101,20)]
def H(x,z):
    ins=inside(x,z); g=gate(x,z); n=.5+.28*math.sin(x*.067+2.1)*math.cos(z*.06+.4)+.22*math.sin(x*.029-z*.046); h=0
    if ins>0:
        k=smooth(2,16,road(x,z))*smooth(0,10,ins)*smooth(-2,10,-shore(x,z))
        for a,b,r in FLAT: k*=smooth(r,r+9,math.hypot(x-a,z-b))
        h=1.8*n*k
    else: h=(3+9*n)*smooth(3,52,-ins)*smooth(1,24,g)
    s=shore(x,z)
    if s>0: h=-4.6*smooth(0,9,s)
    if g<=.01: h=-.2
    return h
plan=dict(solid=[],post=[],wall=[],hull=[],label=[])
chunks={}
DECO='deco'
def ck(x,z,kind=None):
    kind=kind or DECO; return chunks.setdefault((kind,math.floor(x/BLK),math.floor(z/BLK)),Mesh())
DARKEN=[]
def put(x,z,yaw=0,y=None,k=1.0): return ck(x,z).at(T(x,H(x,z) if y is None else y,z)@RY(yaw)@S(k))
def post(x,z,r,h=8): plan['post'].append([round(x,2),round(H(x,z),2),round(z,2),r,h]); DARKEN.append((x,z,r+2.2))
def solid(x,z,w,d,h,yaw=0): plan['solid'].append([round(x,2),round(H(x,z)+h/2,2),round(z,2),w,h,d,yaw]); DARKEN.append((x,z,max(w,d)*.6+2))
def wallrun(a,b,y,h): plan['wall'].append([round(v,2) for v in(a[0],a[1],b[0],b[1],y,h)])
def turn(x,z,yaw,a,b): t=math.radians(yaw); return (x+math.cos(t)*a+math.sin(t)*b,z-math.sin(t)*a+math.cos(t)*b)
def label(x,y,z,yaw,t,w,h,c=(1,.95,.80)): plan['label'].append(dict(p=[round(x,2),round(y,2),round(z,2)],yaw=yaw,t=t,w=w,h=h,c=list(c)))

# --- fence: branches, each post with an acorn cap ------------------------
def fenceline(pts,gapstep=8.5):
    L=[0]
    for a,b in zip(pts,pts[1:]): L.append(L[-1]+math.hypot(b[0]-a[0],b[1]-a[1]))
    def at(s):
        for i in range(len(pts)-1):
            if L[i+1]>=s or i==len(pts)-2: t=(s-L[i])/(L[i+1]-L[i]+1e-9); return (pts[i][0]+(pts[i+1][0]-pts[i][0])*t,pts[i][1]+(pts[i+1][1]-pts[i][1])*t)
    n=max(1,round(L[-1]/gapstep)); size=L[-1]/n
    for i in range(n):
        a,b=at(i*size),at((i+1)*size); mid=((a[0]+b[0])/2,(a[1]+b[1])/2)
        if log(*mid)<4.5: continue
        ha,hb=H(*a),H(*b); m=ck(*mid)
        for q,w in((1.3,.3),(2.7,.26),(3.9,.22)):
            e=R.uniform(-.25,.25); m.cyl((a[0],ha+q+e,a[1]),(mid[0]+R.uniform(-.2,.2),(ha+hb)/2+q+R.uniform(-.2,.2),mid[1]),w,BARK,n=6,cap=False); m.cyl((mid[0],(ha+hb)/2+q,mid[1]),(b[0],hb+q-e,b[1]),w,BARK,n=6,cap=False)
        for p,h in((a,ha),(b,hb)):
            with m.at(T(p[0],h-.3,p[1])@RZ(R.uniform(-3,3))): m.cyl((0,0,0),(0,4.9,0),.62,BARK,r2=.5,n=8,mat='bark'); m.lathe([(.5,4.8),(.95,4.85),(.95,5.1),(.72,5.6),(.3,5.95),(0,6)],CAPC,10); m.cyl((0,5.9,0),(.1,6.4,0),.12,mul(CAPC,.8),n=5)
        wallrun(a,b,min(ha,hb)-1,24)
fenceline(EDGE+[EDGE[0]])
ends=[q for w in plan['wall'] for q in((w[0],w[1]),(w[2],w[3]))]
for gx,gz,ox,oz in GATES:
    for side in(-1,1):
        c=(gx-oz*side*12.8-ox*3.5,gz+ox*side*12.8-oz*3.5); e=min(ends,key=lambda q:math.hypot(q[0]-c[0],q[1]-c[1])); L=math.hypot(e[0]-c[0],e[1]-c[1]); print('tunnel corner',c,'fence',e,round(L,1)); wallrun(c,e,-1,24)
        m=ck(*c)
        for q in(1.3,2.7,3.9): m.cyl((c[0],q,c[1]),(e[0],q,e[1]),.26,BARK,n=6,cap=False)

# --- the Great Oak -------------------------------------------------------
TOP=17.0; PLAT=16.0; IN,OU=16.0,21.0; A0,A1=40.0,318.0; A2=334.0; CHUTE=108.0
def P(a,r,y=0): t=math.radians(a); return (r*math.sin(t),y,r*math.cos(t))
def rise(a): return TOP*max(0,min(1,(a-A0)/(A1-A0)))
oak=Mesh(); top=Mesh(); deck=Mesh()
def rootr(j,h): return 1+.42*math.exp(-h/2.6)*max(0,math.cos(j*2*math.pi/36*6+.6))
for lo,hi in zip([0,.8,2,4,7,11,TOP-.8],[.8,2,4,7,11,TOP-.8,TOP+22]):
    rad=lambda h:6.4+4.6*math.exp(-h/3.0)+(.8*smooth(9,17,h) if h<=TOP else .8-.13*(h-TOP))
    for j in range(36):
        q=[(j,lo),(j+1,lo),(j+1,hi),(j,hi)]; v=[(rad(h)*rootr(k,h)*math.sin(k*math.pi/18),h-(.5 if h==0 else 0),rad(h)*rootr(k,h)*math.cos(k*math.pi/18)) for k,h in q]
        oak.poly(v,BARK,'bark',nrm=[(p[0],.2,p[2]) for p in v],uv=[(k/36*4,-h/9) for k,h in q])
# the hollow in the front, with somebody home
z0=8.7
deck.slab([(3.5*math.cos(math.pi*k/14)*(1 if k else 1),4.6+3.6*math.sin(math.pi*k/14)) for k in range(15)]+[(-3.7,.2),(3.7,.2)],z0-2.2,z0-.1,INKY)
deck.tube([(4.0,0,z0),(3.9,4.6,z0-.4),(2.9,7.3,z0-.9),(0,8.6,z0-1.2),(-2.9,7.3,z0-.9),(-3.9,4.6,z0-.4),(-4.0,0,z0)],.75,BARK,8)
eyes(deck,(-1.3,4.9,z0+.05),1.5,.8,(.05,0)); eyes(deck,(1.6,2.7,z0+.05),1.1,.85,(-.05,.04))
acorn(deck,T(1.6,1.1,z0+.2)@RZ(18),1.7)
# the platform, the ramp and what holds them up
N=36
for j in range(N):
    a,b=j*10,(j+1)*10; f=[P(a,6),P(a,PLAT),P(b,PLAT),P(b,6)]; g=[(p[0],TOP,p[2]) for p in f]
    oak.poly(g,TAN,'planks',flat=False); oak.poly([(p[0],TOP-.9,p[2]) for p in f][::-1],mul(TAN,.62),'planks'); oak.poly([P(a,PLAT,TOP-.9),P(b,PLAT,TOP-.9),P(b,PLAT,TOP),P(a,PLAT,TOP)],mul(BARK,1.1))
for k in range(12): deck.cyl(P(k*30+15,6.8,TOP-6.5),P(k*30+15,PLAT-1,TOP-.9),.5,BARK,n=7)
steps=44
for i in range(steps):
    a,b=A0+(A1-A0)*i/steps,A0+(A1-A0)*(i+.86)/steps; y=rise((a+b)/2); q=[P(a,IN-.1),P(a,OU+.2),P(b,OU+.2),P(b,IN-.1)]; c=mul(TAN,[1,.93,1.05][i%3])
    deck.poly([(p[0],y,p[2]) for p in q],c,'planks',vert=True); deck.poly([(p[0],y-.4,p[2]) for p in q][::-1],mul(c,.6))
    for u in range(4): s,e=q[u],q[(u+1)%4]; deck.poly([(s[0],y-.4,s[2]),(e[0],y-.4,e[2]),(e[0],y,e[2]),(s[0],y,s[2])],mul(c,.8))
q=[P(A1-.3,IN-.1,TOP),P(A1-.3,OU+.2,TOP),P(A2,OU+.2,TOP),P(A2,IN-.1,TOP)]; deck.poly(q,TAN,'planks'); deck.poly([(p[0],TOP-.5,p[2]) for p in q][::-1],mul(TAN,.6)); 
for u in range(4): s,e=q[u],q[(u+1)%4]; deck.poly([(s[0],TOP-.5,s[2]),(e[0],TOP-.5,e[2]),e,s],mul(TAN,.8))
def wedge(a,b,ya,yb,r0,r1): plan['hull'].append([[round(v,2) for v in p] for p in(P(a,r0,ya),P(a,r1,ya),P(b,r0,yb),P(b,r1,yb),P(a,r0,ya-.8),P(a,r1,ya-.8),P(b,r0,yb-.8),P(b,r1,yb-.8))])
k=int((A1-A0)/6)
for i in range(k): a,b=A0+(A1-A0)*i/k,A0+(A1-A0)*(i+1)/k; wedge(a-.4,b,rise(a)+.05,rise(b)+.05,IN-.4,OU+.3)
wedge(A1-.4,A2,TOP+.02,TOP+.02,IN-1.5,OU+.3)
def rail(pts,closed=False):
    """posts and a rope, and the wall nobody sees"""
    for i,p in enumerate(pts):
        deck.cyl((p[0],p[1]-.4,p[2]),(p[0],p[1]+3.1,p[2]),.27,BARK,n=7); deck.ball((p[0],p[1]+3.25,p[2]),.42,CAPC,8,5)
        if i: a=pts[i-1]; deck.tube([tuple(a[u]+(p[u]-a[u])*t+(2.7-1.6*t*(1-t) if u==1 else 0) for u in range(3)) for t in(0,.25,.5,.75,1)],.13,hexc('e9cf98'),5); wallrun((a[0],a[2]),(p[0],p[2]),min(a[1],p[1])-.4,7.5)
rail([P(a,OU,rise(a)) for a in range(int(A0)+6,int(A1),12)]+[P(A1,OU,TOP),P(A2,OU,TOP),P(A2,PLAT-.3,TOP)]+[P(a,PLAT-.3,TOP) for a in list(range(344,344+110,11))+[int(CHUTE)-8+360]])
rail([P(a,PLAT-.3,TOP) for a in list(range(int(CHUTE)+8,int(A1)-4,11))+[int(A1)-2]])
rail([P(a,IN+.1,rise(a)) for a in range(int(A0)+24,int(A1)-12,14)])
for a in range(int(A0)+30,int(A1),24): y=rise(a); p=P(a,OU-.7); deck.cyl((p[0],H(p[0],p[2])-.4,p[2]),(p[0],y-.4,p[2]),.42,BARK,r2=.34,n=7,cap=False); y>7 or post(p[0],p[2],.5,max(1,y-.8))
# the treehouse
W=9.8
deckwall=hexc('f0c078'); oak.lathe([(W,TOP),(W-.3,TOP+8)],deckwall,28,mat='planks'); deck.lathe([(W+.35,TOP),(W+.35,TOP+.8),(W,TOP+.85)],BARK,28)
deck.lathe([(W+3.2,TOP+6.6),(W+3.4,TOP+7.2),(W+1.2,TOP+9.4),(8.6,TOP+12.6),(6.4,TOP+16.5)],hexc('dd4a35'),28,mat='cap'); deck.lathe([(W-.5,TOP+7.6),(W+3.2,TOP+6.6)],mul(TAN,.62),28)
with deck.at(T(0,TOP,0)): rounddoor(deck,4.6,6.3,W+.15,hexc('4f9e57'),two=False)
for a in(52,CHUTE,164,218,274,322): 
    with deck.at(RY(a)@T(0,TOP+4.3,W-.05)): window(deck,X(),1.55); deck.box((0,-2.2,.55),(3.6,.7,1.0),BARK); [deck.ball((-1.2+.8*i,-1.6,.6),(.5,.45,.45),[RED,GOLD,PINK,WHITE][i],7,5) for i in range(4)]
# branches and the crown
CROWN=[(0,54,0,17,3),(17,45,9,14,1),(-18,46,7,14.5,0),(9,45,-17,14,0),(-11,46,-17,14,2),(3,44,19,13,2),(-27,41,-6,10,4),(27,41,-6,10,3),(-13,58,3,11,1),(13,58,-4,11,0),(-14,40,20,9.5,3),(17,39,22,8.5,4)]
for x,y,z,r,c in CROWN:
    puff(top,(x,y,z),r,FALL[c]); l=math.hypot(x,z)
    if l>8: deck.tube([(x/l*5,TOP+17,z/l*5),(x*.55,y-r*.75,z*.55),(x*.9,y-r*.35,z*.9)],[2.0,1.4,.9],BARK,8)
for a,r,y in((10,19,31),(38,24,31),(75,24,30),(130,22,31.5),(165,23,32),(205,23,31),(250,26,31),(292,27,31),(335,22,30)): p=P(a,r,y); top.cyl((p[0],y+3,p[2]),(p[0],y+7,p[2]),.09,INKY,n=4,cap=False); acorn(top,T(p[0],y-.6,p[2])@RY(a),3.6)
# lights strung round the platform
for k in range(12):
    a,b=P(k*30,PLAT+.1,TOP+3),P(k*30+30,PLAT+.1,TOP+3)
    for i in range(1,5): t=i/5; q=[a[u]+(b[u]-a[u])*t for u in range(3)]; q[1]+=.1-3.0*t*(1-t); deck.ball(tuple(q),.3,[hexc('ffe070'),hexc('ff9d6b'),hexc('a8e07a')][i%3],7,5)
# the slide
def chute(t): r=15.2+27.5*t; a=CHUTE+7*math.sin(t*math.pi); return P(a,r,1.7+(TOP-1.5)*(1-smooth(.04,.98,t)*.94-.06*t))
CH=[chute(i/20) for i in range(21)]
def cross_(i): a,b=CH[max(0,i-1)],CH[min(20,i+1)]; dx,dz=b[0]-a[0],b[2]-a[2]; l=math.hypot(dx,dz); return (-dz/l,dx/l)
prof=[(-2.6,1.9),(-2.2,1.9),(-2.0,.5),(-1.1,0),(1.1,0),(2.0,.5),(2.2,1.9),(2.6,1.9)]
def cp(i,j): n=cross_(i); o,h=prof[j]; return (CH[i][0]+n[0]*o,CH[i][1]+h,CH[i][2]+n[1]*o)
for i in range(20):
    for j in range(7):
        q=[cp(i,j),cp(i,j+1),cp(i+1,j+1),cp(i+1,j)]; c=hexc('ff8f2e') if j in(0,6) else YELLOW; w=cross(sub(q[1],q[0]),sub(q[2],q[1])); q=q if w[1]>0 else q[::-1]; oak.poly(q,c); deck.poly([(v[0],v[1]-.25,v[2]) for v in q][::-1],mul(c,.9))
    for j in(0,7): a,b=cp(i,j),cp(i+1,j); deck.cyl(a,b,.3,hexc('ff8f2e'),n=6,cap=i in(0,19))
for i in(9,14): p=CH[i]; deck.cyl((p[0],-.3,p[2]),(p[0],p[1]-.2,p[2]),.6,BARK,n=8); post(p[0],p[2],.8,p[1]-1)
plan['slide']=[[round(v,2) for v in p] for p in CH]
PILE=P(CHUTE,47.5); plan['pile']=[round(PILE[0],2),round(H(PILE[0],PILE[2]),2),round(PILE[2],2)]
print('slide',CH[0],CH[-1],'pile',PILE,'road',round(road(PILE[0],PILE[2]),1))
plan['post'].append([0,0,0,8.4,16]); plan['post'].append([0,TOP,0,W+.2,14]); DARKEN.append((0,0,20))
with put(23.5,-23.5+.1): pass
label_y=TOP+8.4
with deck.at(T(0,TOP+9.3,W+3.2)@RX(-8)): board(deck,(0,0,0),12.5,2.9)
label(0,TOP+9.3,W+3.75,0,'THE GREAT OAK',11,2)

# --- leaf pile -----------------------------------------------------------
q=random.Random(3); m=ck(PILE[0],PILE[2])
with put(PILE[0],PILE[2]):
    for r,y,c in((7.2,0,4),(5.6,.9,1),(3.9,1.9,0),(2.2,2.8,3)): blob(m,(q.uniform(-.4,.4),y,q.uniform(-.4,.4)),(r,1.5,r),FALL[c],16,8)
    for i in range(46):
        a,r=q.uniform(0,6.28),q.uniform(3,9.5); y=max(.12,2.7*(1-r/7)+.4)
        with m.at(T(r*math.sin(a),y,r*math.cos(a))@RY(q.uniform(0,360))@RX(q.uniform(-14,14))): s=q.uniform(.7,1.1); o=[(0,0,-s),(.45*s,.1,-.1),(0,.05,s),(-.45*s,.1,-.1)]; c=FALL[i%5]; m.poly(o,c); m.poly(o[::-1],mul(c,.95))

# --- trolley stop --------------------------------------------------------
TX,TZ,TY=-62,101,150.0
with put(TX,TZ,TY,0):
    m=ck(TX,TZ); m.box((0,.02,0),(46,.3,8.4),(214,186,146))
    for i in range(20): m.cyl((-22+i*2.32,.2,-3.6),(-22+i*2.32,.2,3.6),.42,BARK,n=6)
    for k in(-1,1): m.box((0,.62,k*2.3),(46,.3,.34),hexc('8a939f'))
    for e in(-1,1):
        with m.at(T(e*23.4,0,0)): stump(m,2.2,2.6)
    for q in(-9.5,0,9.5): m.lathe([(1.0,0),(.7,1),(.55,14.4)],BARK,8,mat='bark') if q==0 and False else m.cyl((q,0,-6.4),(q,14.4,-6.4),.62,BARK,r2=.5,n=8,mat='bark')
    for q in(-9.5,9.5): m.cyl((q,10.6,-6.4),(q,13.4,-1.0),.36,BARK,n=6)
    for i in range(7): 
        with m.at(T(-12.6+4.2*i,15.3,-8.2)@RX(4)): leafblade(m,10.6,2.9,1.6,FALL[(i*2)%5],.6)
    board(m,(0,18.2,-5.6),16,3.6); acorn(m,T(-9.6,16.2,-5.6),4.2); acorn(m,T(9.6,16.2,-5.6),4.2)
p=turn(TX,TZ,TY,0,-5.1); label(p[0],18.2,p[1],TY,'TROLLEY',12,2.5)
plan['trolley']=[TX,.62,TZ,TY]
for q in(-9.5,0,9.5): p=turn(TX,TZ,TY,q,-6.4); post(p[0],p[1],.7,14)
for e in(-1,1): p=turn(TX,TZ,TY,e*23.4,0); post(p[0],p[1],2.4,6)
plan['party']=[46,0,107,205]; DARKEN.append((46,107,15))
# --- things that stand about ---------------------------------------------
def okay(x,z,what,r=1.5):
    bad=road(x,z)<r or inside(x,z)<2.5 or shore(x,z)>-1
    if bad: print(what,'badly placed',x,z,round(road(x,z),1),round(inside(x,z),1),round(shore(x,z),1))
    return not bad
for i,(x,z,h) in enumerate(((-34,-104,21),(34,-104,22),(-22,-56,17),(22,-56,18),(-46,-22,20),(50,-28,19),(-78,-26,22),(80,-26,22),(-101,-40,20),(102,-38,21),(-60,20,18),(-98,26,20),(100,28,19),(70,20,17),(-34,58,18),(-20,46,15),(-108,76,19),(-30,116,18),(30,58,17),(22,112,16),(70,100,18),(96,92,20),(106,-12,17),(-106,-10,17),(-46,-88,18),(46,-88,17),(-88,96,16),(-57,66,16))):
    if not okay(x,z,'tree',2.2): continue
    with put(x,z,R.uniform(0,360)): tree(ck(x,z),h,FALL[(i*2+i//5)%5],i)
    post(x,z,h*.085+.4,18); DARKEN.append((x,z,h*.42))
for i,(x,z,yaw) in enumerate(((9.5,56,-90),(-9.5,56,90),(9.5,98,-90),(-9.5,98,90),(-46,14.5,180),(46,14.5,180),(-88,16.5,180),(88,16.5,180),(-11.5,-50,90),(11.5,-50,-90),(-30,-66,0),(30,-66,0),(-62,33,-35),(35,42.5,140),(-15.5,-98,90),(15.5,-98,-90),(-31,72,0),(24,73,0))):
    if not okay(x,z,'lamp',.7): continue
    post(x,z,1.0,14)
    with put(x,z,yaw): lamp(ck(x,z))
for x,z,yaw in((14,41,200),(-14,41,160),(-39,10,240),(40,-22,-60),(-39,-18,70),(-13,-86,90),(13,-86,-90),(-76,38,215),(56,30,150),(-14,108,90),(14,66,-90)):
    if not okay(x,z,'bench',1.0): continue
    solid(x,z,6.4,2.2,2.4,yaw)
    with put(x,z,yaw): bench(ck(x,z))
for i,(x,z,s) in enumerate(((-17,30+14,1.8),(37,-32+1,2.6),(-52,-38,3.0),(-108,44,3.4),(107,46,3.0),(56,-94,3.6),(-56,-96,3.2),(-24,-116,3.4),(26,-118,3.0),(-70,8+17,2.4),(90,-54,3.0),(-92,-56,2.8),(16,120,2.6),(-104,-74+8,3.4),(60,82,2.6))):
    if not okay(x,z,'mushroom',1.2): continue
    with put(x,z,i*47): m=ck(x,z); c=[RED,FALL[1],hexc('b25fb0'),hexc('4f8fd0')][i%4]; mushroom(m,X(),s*1.5,c); mushroom(m,T(s*1.0,0,s*.5),s*.8,c,4); mushroom(m,T(-s*.7,0,s*.8),s*.6,c,3)
    post(x,z,s*.75,s*1.6)
for i,(x,z,s,face) in enumerate(((18.5,34.5+2,4.2,1),(-19,37,3.4,0),(84,-8+1,5.0,1),(-84,-7,4.6,0),(20,-112,4.0,1),(-19,-114,3.4,0),(100,72+14,3.8,0),(-72,86,3.6,0),(-109,58,4.2,1))):
    if not okay(x,z,'acorn',1.0): continue
    with put(x,z,math.degrees(math.atan2(-x,-z))): acorn(ck(x,z),T(0,-.25*s*.4,0)@RZ([14,-20,9][i%3]),s*1.25,bool(face))
    post(x,z,s*.45,s)
plan['picnic']=[[60,round(H(60,23)+0,2),23+3,20],[92,round(H(92,36),2),33,-30]]
for r in plan['picnic']: r[1]=round(H(r[0],r[2]),2); DARKEN.append((r[0],r[2],7)); okay(r[0],r[2],'picnic',5)
for i in range(150):
    # little flowers and tufts
    x,z=R.uniform(-112,112),R.uniform(-122,122)
    if road(x,z)<1.2 or inside(x,z)<3 or shore(x,z)>-2 or math.hypot(x,z)<24 or any(math.hypot(x-a,z-b)<r for a,b,r in FLAT) : continue
    m=ck(x,z); y=H(x,z); c=[WHITE,GOLD,PINK,PURPLE,FALL[0]][i%5]
    for k in range(3): a,b=x+R.uniform(-.9,.9),z+R.uniform(-.9,.9); h=R.uniform(.7,1.3); m.cyl((a,y-.1,b),(a,y+h,b),.06,GREEN,n=3,cap=False); m.ball((a,y+h,b),(.32,.2,.32),c,6,4); m.ball((a,y+h+.16,b),.12,GOLD if c!=GOLD else BROWN,5,3)
# reeds and lily pads
DOCKS=(.55,2.45,3.85,5.5)
for i in range(44):
    a=i*2*math.pi/44+R.uniform(-.05,.05)
    if any(abs((a-b+math.pi)%(2*math.pi)-math.pi)<.26 for b in DOCKS): continue
    q=1-(3.2+R.uniform(-.6,.5))/21; x,z=POND[0]+POND[2]*q*math.sin(a),POND[1]+POND[3]*q*math.cos(a); m=ck(x,z); y=H(x,z)
    for k in range(3): xx,zz=x+R.uniform(-.8,.8),z+R.uniform(-.8,.8); h=R.uniform(3.4,5.2); m.cyl((xx,y,zz),(xx+R.uniform(-.2,.2),y+h,zz),.08,GREEN,n=4,cap=False); k and m.cyl((xx,y+h-1.2,zz),(xx,y+h-.1,zz),.22,BROWN,n=6)
for i,(dx,dz,r) in enumerate(((-13,8,1.5),(-10.4,10,1.1),(12,-9,1.4),(9.4,-10.6,1.0),(-4,-11,1.2),(14,6,1.3))):
    x,z=POND[0]+dx,POND[1]+dz; m=ck(x,z); m.poly([(x,WATER+.06,z)]+[(x+r*math.sin(t),WATER+.06,z+r*math.cos(t)) for t in [.3+i*(2*math.pi-.6)/12 for i in range(13)]],hexc('63b04a'),flat=True); r>1.25 and m.ball((x+.3,WATER+.3,z),(.5,.35,.5),PINK,8,5)
for i in range(16): a=R.uniform(0,6.28); r=R.uniform(.2,.75); x,z=POND[0]+POND[2]*r*math.sin(a),POND[1]+POND[3]*r*math.cos(a); s=.8; m=ck(x,z); t=R.uniform(0,6.28); o=[(x+s*u*math.cos(t)-s*v*math.sin(t),WATER+.09,z+s*u*math.sin(t)+s*v*math.cos(t)) for u,v in((0,-1),(-.45,-.1),(0,1),(.45,-.1))]; m.poly(o,FALL[i%5],flat=True)
for x,z,r in((0,-108,20),(-71,-71,21),(71,-71,21),(-93,60,15)): DARKEN.append((x,z,r+3))

# --- ground --------------------------------------------------------------
def shade(x,z,grass):
    k=1+.05*math.sin(x*.05+z*.023)+.04*math.sin(z*.083-x*.041)
    for a,b,r in DARKEN:
        d=math.hypot(x-a,z-b)
        if d<r: k*=1-.24*(1-d/r)
    if grass:
        s=shore(x,z)
        if s>0: return mul(mix((240,246,226),(150,120,84),smooth(.5,5,s)),k*(1-.35*smooth(3,9,s)))
        w=.5+.5*math.sin(x*.027+2)*math.cos(z*.034); c=mix((236,246,222),(255,240,176),w) if inside(x,z)>0 else mix((232,236,190),(255,214,140),smooth(8,60,-inside(x,z))); return mul(c,k*(1-.12*(1-smooth(0,3,road(x,z)))))
    return mul((250,242,230),k)
STEP=3.0; XS=[-183+STEP*i for i in range(123)]; ZS=[-189+STEP*i for i in range(127)]
def cut(P,f,s):
    out=[]; new=[]; n=len(P); V=[f(*p)*s for p in P]
    for i in range(n):
        a,b,u,v=P[i],P[(i+1)%n],V[i],V[(i+1)%n]
        if u>=0: out.append(a)
        if (u>0 and v<0) or (u<0 and v>0):
            # put the corner on the real line, not on a straight guess
            lo,hi=(a,b) if u>0 else (b,a)
            for _ in range(9):
                q=((lo[0]+hi[0])/2,(lo[1]+hi[1])/2)
                if f(*q)*s>=0: lo=q
                else: hi=q
            out.append(q); new.append(q)
    return out,new
curbs=[]
for i in range(len(XS)-1):
    for j in range(len(ZS)-1):
        a,b,c,d=(XS[i],ZS[j]),(XS[i+1],ZS[j]),(XS[i+1],ZS[j+1]),(XS[i],ZS[j+1])
        for tri in(((a,d,c),(a,c,b)) if (i+j)%2 else ((a,d,b),(b,d,c))):
            for paved in(True,False):
                Q,nw=cut(tri,road,-1 if paved else 1)
                if len(Q)<3: continue
                if paved and len(nw)==2: curbs.append(nw)
                t='path' if paved else 'grass'; cx,cz=sum(p[0] for p in Q)/len(Q),sum(p[1] for p in Q)/len(Q)
                ck(cx,cz,'ground').poly([(p[0],H(*p),p[1]) for p in Q],[shade(p[0],p[1],not paved) for p in Q],t,flat=True,uv=[(p[0]/TEX[t]['tile'],p[1]/TEX[t]['tile']) for p in Q])
def slope(f,x,z):
    e=.3; g=(f(x+e,z)-f(x-e,z),f(x,z+e)-f(x,z-e)); l=math.hypot(*g) or 1; return (g[0]/l,g[1]/l)
def strip(m,p,q,n0,n1,prof,cols,mat='plain'):
    """a moulding along p-q. prof: (outward, height above the ground given per end)"""
    for k in range(len(prof)-1):
        (o0,y0),(o1,y1)=prof[k],prof[k+1]; A=[(p[0]+n0[0]*o0,p[1]+y0,p[2]+n0[1]*o0),(q[0]+n1[0]*o0,q[1]+y0,q[2]+n1[1]*o0),(q[0]+n1[0]*o1,q[1]+y1,q[2]+n1[1]*o1),(p[0]+n0[0]*o1,p[1]+y1,p[2]+n0[1]*o1)]
        u=sub(A[1],A[0]); v=sub(A[2],A[1]); w=cross(u,v); want=(n0[0]*-(y1-y0),(o1-o0),n0[1]*-(y1-y0)); want=(n0[0]*(y0-y1)if o1<=o0 else n0[0]*(y0-y1),abs(o1-o0),n0[1]*(y0-y1))
        m.poly(A if dot(w,want)>0 else A[::-1],cols[k],mat,flat=True)
CURB=hexc('b98450')
for p,q in curbs:
    if log(*p)<.6 or log(*q)<.6 or inside(*p)<-3: continue
    strip(ck(*p),(p[0],H(*p),p[1]),(q[0],H(*q),q[1]),slope(road,*p),slope(road,*q),[(-.5,.02),(-.36,.24),(.36,.24),(.56,-.08)],[mul(CURB,.86),CURB,mul(CURB,.8)])
water=Mesh(); N=40; f=lambda q,i:(POND[0]+POND[2]*q*math.sin(2*math.pi*i/N),WATER,POND[1]+POND[3]*q*math.cos(2*math.pi*i/N))
for q0,q1,c0,c1 in((0,.55,hexc('2f86c6'),hexc('3a94d2')),(.55,.8,hexc('3a94d2'),hexc('56b0e2')),(.8,.93,hexc('56b0e2'),hexc('a4dcf2'))):
    for i in range(N): water.poly([f(q0,i),f(q1,i),f(q1,i+1),f(q0,i+1)] if q0 else [f(0,0),f(q1,i),f(q1,i+1)],[c0,c1,c1,c0] if q0 else [c0,c1,c1],flat=True)
# --- outside the fence ---------------------------------------------------
def around(off,step):
    n=len(EDGE); P=[]
    for i in range(n):
        a,b=EDGE[i],EDGE[(i+1)%n]; L=math.hypot(b[0]-a[0],b[1]-a[1]); nx,nz=slope(inside,(a[0]+b[0])/2,(a[1]+b[1])/2); P.append((a[0]-nx*off,a[1]-nz*off))
    Q=[P[0]]; 
    for p in P[1:]+[P[0]]:
        while math.hypot(p[0]-Q[-1][0],p[1]-Q[-1][1])>=step: d=math.hypot(p[0]-Q[-1][0],p[1]-Q[-1][1]); Q.append((Q[-1][0]+(p[0]-Q[-1][0])*step/d,Q[-1][1]+(p[1]-Q[-1][1])*step/d))
    return Q
DECO='far'
q=random.Random(8); n=0
for off,step in((8,12),(20,15),(36,19),(53,24)):
    for x,z in around(off,step):
        x+=q.uniform(-3.5,3.5); z+=q.uniform(-3.5,3.5)
        if gate(x,z)<7 or inside(x,z)>-6: continue
        n+=1
        with put(x,z,q.uniform(0,360)): tree(ck(x,z),q.uniform(22,34),FALL[(n*3+n//7)%5] if n%6 else hexc('9dae42'),n,cheap=True)
# a leafy bank fills in under the trees
for off,h in((13,9),(28,13)):
    Q=around(off,9)
    for i,(x,z) in enumerate(Q):
        if gate(x,z)<5: continue
        blob(ck(x,z),(x,H(x,z)+h*.15,z),(7.5,h*.62,7.5),mul(FALL[(i*2)%5],.9),9,6)
land=Mesh(); col=[hexc('f0a040'),hexc('c9bb48'),hexc('e27a38'),hexc('f6c455'),hexc('a9bb50')]
for ring,(rad,cnt,rr,hh) in enumerate(((236,19,(42,58),(34,52)),(305,18,(64,92),(60,90)))):
    for i in range(cnt):
        t=2*math.pi*(i+q.uniform(-.2,.2)+ring*.5)/cnt; r=q.uniform(*rr); h=q.uniform(*hh); c=col[(i*2+ring)%5]
        with land.at(T(rad*math.sin(t)*.96,-4,rad*math.cos(t))): land.lathe([(r,0),(r*.93,h*.2),(r*.75,h*.55),(r*.45,h*.86),(r*.18,h*.98),(0,h)],lambda a,b:mix(c,(255,240,200),.10 if (b//2)%2 else 0),20)
for i in range(-10,10):
    for j in range(-10,10):
        a,c=i*40,j*40
        if -183<=a and a+40<=183 and -189<=c and c+40<=189: continue
        land.poly([(a,-.6,c+40),(a+40,-.6,c+40),(a+40,-.6,c),(a,-.6,c)],(236,214,160),'grass',flat=True)
plan['dock']=[]
for a in DOCKS:
    best=min((abs(shore(POND[0]+POND[2]*q*math.sin(a),POND[1]+POND[3]*q*math.cos(a))-8.6),q) for q in [i/200 for i in range(70,200)])[1]; x,z=POND[0]+POND[2]*best*math.sin(a),POND[1]+POND[3]*best*math.cos(a); g=slope(shore,x,z); yaw=math.degrees(math.atan2(-g[0],-g[1])); plan['dock'].append([round(x,1),.35,round(z,1),round(yaw,1)])
d=plan['dock'][3]; p=turn(d[0],d[2],d[3],6.2,9.4); plan['fisher']=[round(p[0],1),round(H(*p),2),round(p[1],1),d[3]+180]
nodes=[dict(name='%s_%d_%d'%(k,a+9,b+9),mesh=m) for (k,a,b),m in sorted(chunks.items())]+[dict(name='ground_oak',mesh=oak),dict(name='oak_deck',mesh=deck),dict(name='oak_crown',mesh=top),dict(name='land',mesh=land),dict(name='acorn_sz_water',mesh=water)]
tri=write(os.path.join(OUT,'acorn_playground.glb'),nodes,'ROOM'); json.dump(plan,open(os.path.join(OUT,'acorn_playground.json'),'w'),separators=(',',':'))
print('triangles',tri,'nodes',len(nodes),{k:len(v) for k,v in plan.items() if isinstance(v,list)},'docks',plan['dock'],'fisher',plan['fisher'])
pts=[(20,48),(-22,70),(52,8+10),(34,72),(40,-8+24),(-50,-4),(-108,34),(-42,40),(74,-46),(52,-44),(-46,-40),(-24,-88),(24,-88),(-80,-44),(98,8+16),(20,96),(-74,72),(-20,112),(-78,30),(60,92)]
print('treasure',[[x,-z,round(H(x,z)+.05,2)] for x,z in pts if okay(x,z,'treasure',.5)])
