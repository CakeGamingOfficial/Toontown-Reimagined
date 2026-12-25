"""Builds the Funny Farm playground: the ground, the terrace, the fence, the scenery
and the plan that farm_yard.gd reads. East is +x, north is -z, one unit is a foot."""
import sys,os,json
HERE=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,os.path.join(HERE,'..','pitchfork_place')); sys.path.insert(0,HERE)
from scenery import *
TEX['bricks']={'file':'bricks.png','tile':14.0}; TEX['stones']['tile']=9.0
TEX['grass']={'file':'grass.png','tile':16.0}; TEX['corn']={'file':'corn.png','tile':13.0,'mask':True,'two':True}
OUT=sys.argv[1]; R=random.Random(21); BLK=70.0
TOP=4.0; WATER=-1.7
GATES=[(0,128,0,-1),(-120,8,1,0),(120,8,-1,0)]     # mouth, and the way out of it
POND=(-66,66,27,20)
HALF=[(17,127),(52,124),(90,108),(112,76),(116,45),(119,26),(119,-10),(114,-44),(99,-84),(66,-117),(26,-129)]
EDGE=[(x,z) for x,z in HALF]+[(-x,z) for x,z in HALF[::-1]]
PATHS=[([(0,136),(0,20)],7),([(-128,8),(128,8)],6),
 ([(0,94),(-38,103),(-82,99),(-103,70),(-101,36),(-88,8)],4.5),([(0,94),(34,96),(64,86),(82,66),(86,38),(80,8)],4.5),
 ([(-62,8),(-62,-54),(-30,-66),(-14,-66)],5),([(62,8),(62,-54),(30,-66),(14,-66)],5),([(0,0),(0,-36)],10.5),([(0,-36),(0,-98)],7),([(-14,-60),(-57,-81)],5),([(14,-60),(57,-81)],5),([(84,60),(98,59)],4.5),([(64,88),(58,97)],5)]
ROUND=[(0,8,21),(0,-66,21),(0,-95,10)]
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
LINES=[(curve(p,6) if len(p)>3 else p,w) for p,w in PATHS]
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
    """how far outside the nearest barn's footprint"""
    d=1e9
    for gx,gz,ox,oz in GATES:
        along=-((x-gx)*ox+(z-gz)*oz); across=abs((x-gx)*oz-(z-gz)*ox)
        d=min(d,math.hypot(max(0,across-17.5),max(0,-along,along-27)))
    return d
def edge_z(x): return -34-.0022*x*x
def up(x,z): return edge_z(x)-z     # above 0 on the terrace
@cached
def ramp(x,z): return 1-smooth(6.5,13,abs(abs(x)-62))
def shore(x,z):
    q=math.hypot((x-POND[0])/POND[2],(z-POND[1])/POND[3]); return (1-q)*(POND[2]*POND[3])/max(1e-6,math.hypot((x-POND[0])*POND[3]/POND[2],(z-POND[1])*POND[2]/POND[3]))*q if q>.3 else 14
KNOLL=(-95,-24)
def H(x,z,high=None):
    if high is None: high=up(x,z)>0
    w=ramp(x,z); base=TOP if high else 0.0
    h=w*TOP*max(0,min(1,(-29-z)/22))+(1-w)*base
    calm=smooth(2,16,road(x,z)); ins=inside(x,z); g=gate(x,z)
    n=.5+.28*math.sin(x*.071+1.3)*math.cos(z*.063)+.22*math.sin(x*.031-z*.044)
    if ins>0:
        h+=(1.3 if not high else .7)*n*calm*(1-w)*smooth(0,10,ins)*smooth(1,12,abs(up(x,z)))*smooth(-2,10,-shore(x,z))
        if not high: h+=3.6*(1-smooth(8,21,math.hypot(x-KNOLL[0],z-KNOLL[1])))*smooth(0,5,road(x,z))
    else: h+=(3+9*n)*smooth(3,52,-ins)*smooth(1,24,g)
    if not high:
        s=shore(x,z)
        if s>0: h=-4.6*smooth(0,9,s)
        if g<=.01: h=-.2
    return h
plan=dict(solid=[],post=[],wall=[],tree=[],hull=[],label=[],flower=[],bale=[])
chunks={}
DECO='deco'
def ck(x,z,kind=None):
    kind=kind or DECO; return chunks.setdefault((kind,math.floor(x/BLK),math.floor(z/BLK)),Mesh())
DARKEN=[]
def put(x,z,yaw=0,y=None,k=1.0): 
    m=ck(x,z); return m.at(T(x,H(x,z) if y is None else y,z)@RY(yaw)@S(k))
def post(x,z,r,h=8): plan['post'].append([round(x,2),round(H(x,z),2),round(z,2),r,h]); DARKEN.append((x,z,r+2.2))
def solid(x,z,w,d,h,yaw=0): plan['solid'].append([round(x,2),round(H(x,z)+h/2,2),round(z,2),w,h,d,yaw]); DARKEN.append((x,z,max(w,d)*.6+2))
def wallrun(a,b,y,h): plan['wall'].append([round(v,2) for v in(a[0],a[1],b[0],b[1],y,h)])
def turn(x,z,yaw,a,b): t=math.radians(yaw); return (x+math.cos(t)*a+math.sin(t)*b,z-math.sin(t)*a+math.cos(t)*b)

# --- fence ---------------------------------------------------------------
def gapped(x,z): return gate(x,z)<3.2
WHITE_=hexc('fbf3df'); run=0; last=None
def picket(m,h):
    m.slab([(-.34,.3),(.34,.3),(.34,h-.45),(0,h),(-.34,h-.45)],-.09,.09,WHITE_)
def fenceline(pts,tall,high=None,skip=lambda x,z:False,gapstep=1.15,inv=16):
    L=[0]
    for a,b in zip(pts,pts[1:]): L.append(L[-1]+math.hypot(b[0]-a[0],b[1]-a[1]))
    def at(s):
        for i in range(len(pts)-1):
            if L[i+1]>=s or i==len(pts)-2: t=(s-L[i])/(L[i+1]-L[i]+1e-9); return (pts[i][0]+(pts[i+1][0]-pts[i][0])*t,pts[i][1]+(pts[i+1][1]-pts[i][1])*t)
    n=int(L[-1]/(gapstep*8)); size=L[-1]/n
    for i in range(n):
        a,b=at(i*size),at((i+1)*size); mid=((a[0]+b[0])/2,(a[1]+b[1])/2)
        if skip(*mid): continue
        ha,hb=H(a[0],a[1],high),H(b[0],b[1],high); yaw=math.degrees(math.atan2(-(b[1]-a[1]),b[0]-a[0])); m=ck(*mid)
        if abs(ha-hb)>2.5: continue
        for k in range(8):
            t=(k+.5)/8; x,z=a[0]+(b[0]-a[0])*t,a[1]+(b[1]-a[1])*t
            with m.at(T(x,ha+(hb-ha)*t-.1,z)@RY(yaw)): picket(m,tall)
        for q in(.3,.72):
            m.cyl((a[0],ha+tall*q,a[1]),(b[0],hb+tall*q,b[1]),.13,mul(WHITE_,.93),n=4,cap=False)
        for p,h in((a,ha),(b,hb)):
            with m.at(T(p[0],h-.2,p[1])@RY(yaw)): m.box((0,tall*.55,0),(.62,tall*1.1,.62),WHITE_); m.ball((0,tall*1.1+.3,0),.42,RED,8,6)
        wallrun(a,b,min(ha,hb)-1,inv)
fenceline(EDGE+[EDGE[0]],4.4,None,gapped,1.15,24)
# close the last few feet up to each barn's front corners
ends=[q for w in plan['wall'] for q in((w[0],w[1]),(w[2],w[3]))]
for gx,gz,ox,oz in GATES:
    for side in(-1,1):
        c=(gx-oz*side*17.3-ox*1.2,gz+ox*side*17.3-oz*1.2); e=min(ends,key=lambda q:math.hypot(q[0]-c[0],q[1]-c[1])); L=math.hypot(e[0]-c[0],e[1]-c[1]); print('barn corner',c,'fence',e,round(L,1)); L>.5 and fenceline([c,e],4.4,None,lambda x,z:False,min(1.15,L/8),24)
# the terrace edge, open at the stairs and the two ramps
for lo,hi in((-104,-74),(-50,-11.5),(11.5,50),(74,104)):
    xs=[lo+(hi-lo)*i/12 for i in range(13)]; fenceline([(x,edge_z(x)-.4) for x in xs],2.9,True,lambda x,z:inside(x,z)<1,1.15,14)

# --- stairs --------------------------------------------------------------
m=ck(0,-30)
for i in range(8):
    z1=-24.4-1.2*i; m.box((0,.25+.5*i-.3,(z1-34.6)/2),(21,.5+.6,z1+34.6),mul((236,226,206),.97 if i%2 else 1.04),'stones')
plan['hull'].append([[x,y,z] for x in(-10.6,10.6) for y,z in((0,-23.2),(4.0,-32.9),(4.0,-34.8),(-1,-34.8),(-1,-23.2))])
for k in(-1,1):
    for i,(z,h) in enumerate(((-25.6,2.0),(-28.6,3.2),(-31.6,4.4),(-34.2,5.2))): m.box((k*11.5,h/2,z),(2.0,h,3.1),(226,214,192),'stones'); m.box((k*11.5,h+.15,z),(2.4,.3,3.3),CREAM)
    plan['solid'].append([k*11.5,3,-29.8,2.0,14,11.6,0]); pumpkin(m,(k*11.5,2.3,-25.6),1.15,face=True,n=14); pumpkin(m,(k*11.5,5.5,-34.2),1.15,face=True,n=14)

# --- things that stand on the ground -------------------------------------
# watering can fountain in the lower plaza
x,z=0,8; solid(x,z,0.1,0.1,.1); plan['solid'].pop(); post(x,z,8.6,14)
with put(x,z,0,0):
    m=ck(x,z); m.lathe([(8.8,0),(8.8,1.5),(9.2,1.6),(9.2,2.1),(7.9,2.1),(7.9,1.2)],(236,226,206),28,'stones',smooth=False)
    m.lathe([(7.95,1.55),(5,1.6),(0,1.6)],lambda i,j:hexc('4fb0e6') if i==0 else hexc('7ccbf2'),28); m.lathe([(2.6,1.4),(2.4,3.6),(3.4,4.0),(3.4,4.4),(0,4.4)],(226,214,192),14,'stones',smooth=False)
    can=hexc('3f9f8f')
    with m.at(T(-.4,4.4,0)@RZ(-14)):
        m.lathe([(2.7,0),(2.9,.3),(2.5,4.2),(2.7,4.4),(2.3,4.5),(0,4.4)],can,20); m.lathe([(2.86,.7),(2.92,.95),(2.82,1.2)],CREAM,20); m.lathe([(2.62,3.2),(2.68,3.5),(2.56,3.8)],CREAM,20)
        m.tube([(2.3,1.2,0),(4.2,2.6,0),(5.6,4.8,0)],[.75,.5,.42],can,10); m.cyl((5.5,4.6,0),(6.3,5.6,0),.5,mul(can,.9),r2=1.25,n=12,capcol=CREAM)
        m.tube([(-2.3,3.9,0),(-4.3,4.3,0),(-4.9,2.6,0),(-4.0,1.0,0),(-2.7,.8,0)],.34,RED,8); m.ring((0,4.5,0),2.3,.3,RED,18,6,'z',(-90,90)); eyes(m,(0,2.5,2.62),1.3,1.4); smile(m,(0,1.5,2.78),1.9,1.4)
    for k in range(5):
        a=(k-2)*.34; P=[(5.9+q*1.1*math.cos(a),8.3-.4*q-1.35*q*q*.62,q*1.1*math.sin(a)) for q in(0,.6,1.2,1.8,2.45)]; m.tube(P,.13,hexc('d6f1fb'),4)
# a round flower bed on the terrace
x,z=0,-66; post(x,z,6.4,5)
with put(x,z):
    m=ck(x,z); m.lathe([(6.6,0),(6.6,1.2),(6.9,1.3),(6.9,1.7),(6,1.7),(6,1.3)],(236,226,206),24,'stones',smooth=False); m.lathe([(6.1,1.4),(3,1.9),(0,2.1)],hexc('6b4a2e'),20,'earth')
    for i in range(30): a=i*2.399; r=.95*math.sqrt(i+.5); sunflower(m,r*math.sin(a),r*math.cos(a),2.6+R.uniform(0,.8)+max(0,3-r)*.7) if i<9 else (m.cyl((r*math.sin(a),1.3,r*math.cos(a)),(r*math.sin(a),2.5,r*math.cos(a)),.09,GREEN,n=4,cap=False),m.ball((r*math.sin(a),2.65,r*math.cos(a)),(.62,.36,.62),[RED,PINK,PURPLE,WHITE,GOLD][i%5],7,4),m.ball((r*math.sin(a),2.95,r*math.cos(a)),.2,GOLD,5,3))
# the arch over the way in
z=101
for k in(-1,1):
    post(k*10.5,z,1.2,20)
    with put(k*10.5,z,0,0):
        m=ck(k*10.5,z); m.box((0,1,0),(2.8,2,2.8),(226,214,192),'stones'); m.cyl((0,1.8,0),(0,15.5,0),.75,WOOD,r2=.62,n=10); balepile(m,[(k*.62,0,.2)],k+4,2.4); pumpkin(m,(k*1.9,1.9,.5),.95,face=k>0,n=12)
with put(0,z,0,0):
    m=ck(0,z); m.cyl((-12.6,14.4,0),(12.6,14.4,0),.55,WOOD,n=9); m.box((0,17.2,0),(17,4.2,.7),RED,'boards'); [m.box((0,17.2+k*2.2,0),(18,.5,1.1),CREAM) for k in(-1,1)]; [m.box((k*8.7,17.2,0),(.5,4.6,1.1),CREAM) for k in(-1,1)]
    bunting(m,(-10.4,13.7,.2),(10.4,13.7,.2),1.3,12)
    for k in(-1,1): m.star((k*7.4,17.2),1.0,.4,GOLD)
for face in(0,180): plan['label'].append(dict(p=[0,17.2,z+(.42 if face==0 else -.42)],yaw=face,t="FUNNY FARM",w=12.4,h=3.2,c=[1,.96,.86]))
# crops, one patch either side of the plaza
def bed(cx,cz,w,d,rows,item):
    for r in range(rows):
        zz=cz-d/2+d*(r+.5)/rows
        with put(cx,zz,0): m=ck(cx,zz); L=w/2; m.poly([(-L,.0,.95),(L,.0,.95),(L-.3,.62,.35),(-L+.3,.62,.35)],(168,116,78),'earth'); m.poly([(L,.0,-.95),(-L,.0,-.95),(-L+.3,.62,-.35),(L-.3,.62,-.35)],(150,102,68),'earth'); m.poly([(-L+.3,.62,.35),(L-.3,.62,.35),(L-.3,.62,-.35),(-L+.3,.62,-.35)],(176,122,82),'earth'); [m.poly([(k*L,0,k*.95),(k*L,0,-k*.95),(k*(L-.3),.62,-k*.35),(k*(L-.3),.62,k*.35)],(150,102,68),'earth') for k in(-1,1)]
        n=int(w/3.1)
        for i in range(n):
            xx=cx-w/2+1.2+(w-2.4)*(i+.5)/n+R.uniform(-.2,.2)
            with put(xx,zz,R.uniform(0,360)): item(ck(xx,zz),r,i)
def cabbage(m,c):
    m.ball((0,1.15,0),(.72,.64,.72),c,9,6)
    for k in range(6):
        with m.at(RY(60*k)@T(0,.6,.35)@RX(-28)): m.poly([(-.5,0,0),(.5,0,0),(.62,.7,.3),(0,1.05,.45),(-.62,.7,.3)],mul(c,.92)); m.poly([(-.5,0,0),(-.62,.7,.3),(0,1.05,.45),(.62,.7,.3),(.5,0,0)],mul(c,.8))
def carrots(m):
    m.lathe([(.34,.5),(.42,.8),(.2,.98),(0,1)],ORANGE,8)
    for k in range(5): m.tube([(0,.95,0),(.28*math.sin(k*1.26),1.75,.28*math.cos(k*1.26)),(.8*math.sin(k*1.26),2.2,.8*math.cos(k*1.26))],.075,LEAF,4)
bed(-39,-13,25,17,5,lambda m,r,i:cabbage(m,[hexc('8fd06a'),hexc('a779c9')][r//1%2]) if r%2==0 else carrots(m))
bed(39,-13,25,17,5,lambda m,r,i:pumpkin(m,(0,.45,0),R.uniform(.75,1.15),[ORANGE,hexc('f3a531')][i%2],n=10) if r%2==0 else corn(m,T(0,.4,0),3.6))
for k in(-1,1):
    solid(k*39,-13,25.5,18,1.4)
    for i in range(2):
        pass
for x,z,s in((-39,-25.5,0),(39,-25.5,1)): 
    post(x,z,1.0,10)
    with put(x,z,0): scarecrow(ck(x,z),s)
# hay to climb by the slide
steps=[(0,0,0),(1,0,0),(2,0,0),(0,0,1),(1,0,1),(2,0,1),(.5,1,0),(1.5,1,0),(1,2,0)]; bx,bz=93,-46; s=3.0
with put(bx,bz,-60): balepile(ck(bx,bz),[(a-1,b,c-.5) for a,b,c in steps],2,s)
for a,b,c in steps:
    p=turn(bx,bz,-60,(a-1)*s*1.45,(c-.5)*s); plan['solid'].append([round(p[0],2),round(H(bx,bz)+b*s*.8+s*.4,2),round(p[1],2),s*1.4,s*.78,s*.94,-60]); DARKEN.append((p[0],p[1],3))
for x,z,yaw in((33,112,10),(-24,82,40),(24,-52,-20),(-26,-50,15),(-108,-2+30,80),(84,-2,30)):
    solid(x,z,3.6,2.4,2,yaw)
    with put(x,z,yaw): balepile(ck(x,z),[(0,0,0)],int(x)+200,2.6)
# lanterns, benches, barrels
for x,z,yaw in((10.5,58,-90),(-10.5,58,90),(10.5,84,-90),(-10.5,84,90),(-30,17.5,180),(30,17.5,180),(-84,17,180),(74,17,180),(-24,-46,0),(24,-46,0),(-24,-84,130),(24,-84,-130),(-54.5,-22,-90),(54.5,-22,90),(-111,54,90),(92,78,-120)):
    if road(x,z)<.7: print('lamp on path',x,z,round(road(x,z),1))
    post(x,z,.9,14)
    with put(x,z,yaw): lamp(ck(x,z))
for x,z,yaw in((17.5,-9,-40),(-17.5,-9,40),(17.5,25,-140),(-17.5,25,140),(-20,-82,45),(20,-82,-45),(-32,103-12,195),(12.5,70,-90),(-94,82,-125),(74,56,-60)):
    solid(x,z,5.4,2,2.2,yaw)
    with put(x,z,yaw): bench(ck(x,z))
for x,z,r in((-12.8,-99,1.1),(12.8,-99,1.1),(14.6,-97,.9),(-40,-88,1.1),(42,-90,1.0),(104,46,1.1),(20.5,120,1.2),(-20.5,120,1.2),(-112,30,1.2),(-112,-13,1.2),(112,30,1.2),(112,-13,1.2)):
    post(x,z,r,4)
    with put(x,z): barrel(ck(x,z),(0,0,0),r,r*2.4)
# trolley stop: rails, sleepers and a covered platform. The car rolls to -x here.
TX,TZ,TY=62,107,205.0; ty=.25
with put(TX,TZ,TY,0):
    m=ck(TX,TZ); m.box((0,.02,0),(44,.3,8.4),(196,176,150),'stones')
    for i in range(19): m.box((-21+i*2.33,.24,0),(1.0,.22,7.2),hexc('7a4a26'))
    for k in(-1,1): m.box((0,.48,k*2.3),(44,.3,.34),hexc('8a939f'))
    for e in(-1,1): m.box((e*22,1.4,0),(1.0,2.8,6),RED,'boards'); [m.ball((e*21.3,1.8,k*1.7),.55,hexc('5a6472'),8,6) for k in(-1,1)]
    # the roof stands behind the car
    for q in(-9,0,9): m.cyl((q,0,-6.6),(q,14.6,-6.6),.5,WOOD,n=8)
    for i in range(12):
        x0,x1=-12+2*i,-10+2*i; c=[RED,CREAM][i%2]; q=[(x0,13.2,1.2),(x1,13.2,1.2),(x1,15.4,-8.6),(x0,15.4,-8.6)]; m.poly(q,c); m.poly(q[::-1],mul(c,.78)); f=[(x0,13.2,1.2),((x0+x1)/2,12.0,1.25),(x1,13.2,1.2)]; m.poly(f,c); m.poly(f[::-1],c)
    m.box((0,17.2,-6.6),(16,3.4,.6),hexc('24508f'),'boards'); [m.box((0,17.2+k*1.8,-6.6),(16.8,.4,.9),GOLD) for k in(-1,1)]; [m.box((k*8.2,17.2,-6.6),(.4,3.9,.9),GOLD) for k in(-1,1)]
p=turn(TX,TZ,TY,0,-6.25); plan['label'].append(dict(p=[p[0],17.2,p[1]],yaw=TY,t="TROLLEY",w=12,h=2.6,c=[1,.96,.86]))
plan['trolley']=[TX,.45,TZ,TY]
for q in(-9,0,9): p=turn(TX,TZ,TY,q,-6.6); post(p[0],p[1],.6,14)
for e in(-1,1): p=turn(TX,TZ,TY,e*22,0); solid(p[0],p[1],1.2,7,5,TY)
# pond: reeds and lily pads
for i in range(46):
    a=i*2*math.pi/46+R.uniform(-.05,.05)
    if any(abs((a-b+math.pi)%(2*math.pi)-math.pi)<.24 for b in(.75,2.35,3.95,5.5)): continue
    q=1-(3.2+R.uniform(-.6,.5))/22; x,z=POND[0]+POND[2]*q*math.sin(a),POND[1]+POND[3]*q*math.cos(a); m=ck(x,z); y=H(x,z)
    for k in range(3): xx,zz=x+R.uniform(-.8,.8),z+R.uniform(-.8,.8); h=R.uniform(3.4,5.2); m.cyl((xx,y,zz),(xx+R.uniform(-.2,.2),y+h,zz),.08,GREEN,n=4,cap=False); k and m.cyl((xx,y+h-1.2,zz),(xx,y+h-.1,zz),.22,hexc('7a4a26'),n=6)
for x,z,r in((-79,74,1.5),(-76.4,76,1.1),(-54,57,1.4),(-56.6,55.4,1.0),(-70,55,1.2)):
    m=ck(x,z); P=[(x+r*math.sin(t),WATER+.06,z+r*math.cos(t)) for t in [.3+i*(2*math.pi-.6)/12 for i in range(13)]]; m.poly([(x,WATER+.06,z)]+P,hexc('63b04a'),flat=True); r>1.3 and m.ball((x+.3,WATER+.3,z),(.5,.35,.5),PINK,8,5)
# trees inside. farm_yard.gd plants the Toontown Central ones on these spots
for x,z,s in((30,30,.72),(56,24,.66),(32,58,.7),(66,48,.74),(48,80,.62),(26,78,.66),(-30,58,.6) ,(-24,26,.66),(-46,30,.74),(-86,26,.7),(-104,-12-32,.72),(-74,-24+2,.6),(103,24,.7),(76,-28,.66),(-84,-66,.74),(-22,-112,.76),(24,-114,.72),(-44,-108,.68),(46,-110,.7),(86,-66,.74),(-36,113,.74),(-58,110,.66),(26,113-1,.6),(103,-4-60,.0)):
    if s<=0: continue
    if road(x,z)<2 or inside(x,z)<3 or shore(x,z)>-1: print('tree badly placed',x,z,round(road(x,z),1),round(inside(x,z),1),round(shore(x,z),1)); continue
    plan['tree'].append([x,round(H(x,z)-.15,2),z,s,round(R.uniform(0,360))]); post(x,z,1.5*s+.3,18); DARKEN.append((x,z,8*s))
for x,z in((24,-4),(-24,-4),(24,20),(-24,20),(12.5,44),(-12.5,44),(12.5,116),(-12.5,116),(-15,-90),(15,-90),(-27,-74),(27,-74),(-36,-81),(36,-81),(75,57),(-52,18),(52,18),(-73,-46-10),(73,-56)):
    if road(x,z)<1.6: print('flowers on path',x,z,round(road(x,z),1))
    plan['flower'].append([x,round(H(x,z),2),z]); DARKEN.append((x,z,3.2))
plan['picnic']=[[44,round(H(44,42),2),42,20],[60,round(H(60,64),2),64,-35],[36,round(H(36,68),2),68,75]]
for x,_,z,_ in plan['picnic']: DARKEN.append((x,z,7))
for x,z,r in((0,-106,13),(-68,-88,18),(69,-88,18),(103,62,14),(-32,42,10),(KNOLL[0],KNOLL[1],8),(92,-20,11)): DARKEN.append((x,z,r+3))
plan['mill']=[KNOLL[0],round(H(*KNOLL),2),KNOLL[1]]; plan['slide']=[92,round(H(92,-20)-.05,2),-20]; plan['gazebo']=[-32,round(H(-32,42),2),42]
for x,z in((-32,42),(92,-20)): print('level under',x,z,[round(H(x+a,z+b),2) for a in(-7,7) for b in(-6,6)])

# --- ground --------------------------------------------------------------
def shade(x,z,y,grass):
    k=1+.05*math.sin(x*.05+z*.023)+.04*math.sin(z*.083-x*.041)
    for a,b,r in DARKEN:
        d=math.hypot(x-a,z-b)
        if d<r: k*=1-.26*(1-d/r)
    if grass:
        s=shore(x,z)
        if s>0: return mul(mix((240,246,226),(150,120,84),smooth(.5,5,s)),k*(1-.35*smooth(3,9,s)))
        c=mix((240,246,226),(255,250,200),.5+.5*math.sin(x*.027+2)*math.cos(z*.034)) if inside(x,z)>0 else mix((226,240,204),(246,232,170),smooth(12,60,-inside(x,z))); r=road(x,z); return mul(c,k*(1-.12*(1-smooth(0,3,r))))
    return mul((246,240,232),k)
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
curbs=[]; walls=[]
for i in range(len(XS)-1):
    for j in range(len(ZS)-1):
        a,b,c,d=(XS[i],ZS[j]),(XS[i+1],ZS[j]),(XS[i+1],ZS[j+1]),(XS[i],ZS[j+1])
        for tri in(((a,d,c),(a,c,b)) if (i+j)%2 else ((a,d,b),(b,d,c))):
            for high in(True,False):
                P,new=cut(tri,up,1 if high else -1)
                if len(P)<3: continue
                if high and len(new)==2: walls.append(new)
                for paved in(True,False):
                    Q,nw=cut(P,road,-1 if paved else 1)
                    if len(Q)<3: continue
                    if paved and len(nw)==2: curbs.append((nw,high))
                    V=[(p[0],H(p[0],p[1],high),p[1]) for p in Q]; cx,cz=sum(p[0] for p in Q)/len(Q),sum(p[1] for p in Q)/len(Q)
                    ck(cx,cz,'ground').poly(V,[shade(p[0],p[1],0,not paved) for p in Q],'bricks' if paved else 'grass',flat=True,uv=[(p[0]/TEX['bricks' if paved else 'grass']['tile'],p[1]/TEX['bricks' if paved else 'grass']['tile']) for p in Q])
def slope(f,x,z):
    e=.3; g=(f(x+e,z)-f(x-e,z),f(x,z+e)-f(x,z-e)); l=math.hypot(*g) or 1; return (g[0]/l,g[1]/l)
def strip(m,p,q,n0,n1,prof,cols,mat='plain'):
    """a moulding along p-q. prof: (outward, height above the ground given per end)"""
    for k in range(len(prof)-1):
        (o0,y0),(o1,y1)=prof[k],prof[k+1]; A=[(p[0]+n0[0]*o0,p[1]+y0,p[2]+n0[1]*o0),(q[0]+n1[0]*o0,q[1]+y0,q[2]+n1[1]*o0),(q[0]+n1[0]*o1,q[1]+y1,q[2]+n1[1]*o1),(p[0]+n0[0]*o1,p[1]+y1,p[2]+n0[1]*o1)]
        u=sub(A[1],A[0]); v=sub(A[2],A[1]); w=cross(u,v); want=(n0[0]*-(y1-y0),(o1-o0),n0[1]*-(y1-y0)); want=(n0[0]*(y0-y1)if o1<=o0 else n0[0]*(y0-y1),abs(o1-o0),n0[1]*(y0-y1))
        m.poly(A if dot(w,want)>0 else A[::-1],cols[k],mat,flat=True)
for (p,q),high in curbs:
    if gate(*p)<.6 or gate(*q)<.6 or inside(*p)<-3: continue
    if abs(p[0])<11 and -35<p[1]<-23: continue
    a,b=(p[0],H(p[0],p[1],high),p[1]),(q[0],H(q[0],q[1],high),q[1]); strip(ck(*p,'deco'),a,b,slope(road,*p),slope(road,*q),[(-.55,.02),(-.42,.2),(.42,.2),(.62,-.08)],[mul(CREAM,.86),CREAM,mul(CREAM,.8)])
low=lambda x,z:-up(x,z)
for p,q in walls:
    if abs(p[0])<10.4 or abs(q[0])<10.4: continue
    hp,hq=H(p[0],p[1],True),H(q[0],q[1],True); lp,lq=H(p[0],p[1],False),H(q[0],q[1],False)
    if max(hp-lp,hq-lq)<.12: continue
    n0,n1=slope(low,*p),slope(low,*q); m=ck(*p,'deco'); L=[]
    s0,s1=p[0]/9,q[0]/9
    for (o,ya,yb,oo,yc,yd,col) in((1.1,lp-.6,lq-.6,.8,hp-.1,hq-.1,(232,222,204)),):
        A=[(p[0]+n0[0]*o,ya,p[1]+n0[1]*o),(q[0]+n1[0]*o,yb,q[1]+n1[1]*o),(q[0]+n1[0]*oo,yd,q[1]+n1[1]*oo),(p[0]+n0[0]*oo,yc,p[1]+n0[1]*oo)]; uv=[(s0,-ya/9),(s1,-yb/9),(s1,-yd/9),(s0,-yc/9)]; w=cross(sub(A[1],A[0]),sub(A[2],A[1]))
        if w[0]*n0[0]+w[2]*n0[1]<0: A=A[::-1]; uv=uv[::-1]
        m.poly(A,[mul(col,.72 if v[1]<hp-2 else 1) for v in A],'stones',uv=uv,flat=True)
    strip(m,(p[0],hp,p[1]),(q[0],hq,q[1]),n0,n1,[(1.15,-.15),(1.15,.3),(-.75,.3),(-.75,-.1)],[mul(CREAM,.85),CREAM,mul(CREAM,.85)])
    if inside(*p)>-2: wallrun(p,q,min(lp,lq)-1,max(hp,hq)-min(lp,lq)+1.2)
# --- water ---------------------------------------------------------------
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
def cornfield(x,z): return z>-20 and not (x<-20 and z>84)
for off,h in((6,11),(10,12.5),(15,14)):
    Q=around(off,12)
    for a,b in zip(Q,Q[1:]):
        c=((a[0]+b[0])/2,(a[1]+b[1])/2)
        if gate(*c)<7 or not cornfield(*c): continue
        ya,yb=H(*a),H(*b); u=.92; ck(*c).poly([(a[0],ya-.3,a[1]),(b[0],yb-.3,b[1]),(b[0],yb+h,b[1]),(a[0],ya+h,a[1])],[(200,208,184)]*2+[(255,255,246)]*2,'corn',uv=[(0,1),(u,1),(u,.02),(0,.02)],flat=True)
GREENS=[hexc('5da043'),hexc('6fae4a'),hexc('7db04a'),hexc('4f9447')]; q=random.Random(8)
n=0
for off,step in((9,13),(22,15),(38,19),(54,24)):
    for x,z in around(off,step):
        x+=q.uniform(-3.5,3.5); z+=q.uniform(-3.5,3.5)
        if gate(x,z)<10 or inside(x,z)>-6 or (cornfield(x,z) and off<30): continue
        n+=1
        with put(x,z,q.uniform(0,360)): tree(ck(x,z),q.uniform(15,24),q.choice(GREENS),RED if n%7==0 else None,n)
for x,z,h,c,cap,yaw in((-34,-140,30,(226,232,238),RED,0),(-45,-137,24,(226,232,238),RED,0),(38,-141,27,(214,196,170),GREEN,0),(136,-44,26,(226,232,238),hexc('24508f'),-90),(-137,56,24,(214,196,170),RED,90)):
    with put(x,z,yaw,k=1.15): silo(ck(x,z),h,c,cap)
parts=[]; plan['move']=[]
for i,(x,z,h,yaw) in enumerate(((84,-134,30,-20),(144,58,28,-90),(-104,-118,30,30))):
    y=H(x,z)
    with put(x,z,yaw): windmill(ck(x,z),h)
    p=turn(x,z,yaw,0,.85); b=Mesh(); b.push(RY(yaw)); parts.append(dict(name='mill_%d'%i,mesh=(b.merge(blades(6.2)) or b),pos=(p[0],y+h+.3,p[1]))); t=math.radians(yaw); plan['move'].append(dict(n='mill_%d'%i,axis=[round(math.sin(t),4),0,round(math.cos(t),4)],speed=[.8,-.65,.7][i]))
land=Mesh(); col=[hexc('8fbf4f'),hexc('b7c04a'),hexc('6fae4a'),hexc('e2b24a'),hexc('7cb552')]
for ring,(rad,cnt,rr,hh) in enumerate(((205,17,(42,60),(26,42)),(275,17,(64,92),(48,76)))):
    for i in range(cnt):
        t=2*math.pi*(i+q.uniform(-.2,.2)+ring*.5)/cnt; r=q.uniform(*rr); h=q.uniform(*hh); c=col[(i*2+ring)%5]
        with land.at(T(rad*math.sin(t)*.96,-4,rad*math.cos(t)*1.0)): land.lathe([(r,0),(r*.93,h*.2),(r*.75,h*.55),(r*.45,h*.86),(r*.18,h*.98),(0,h)],lambda a,b:mix(c,(255,255,220),.10 if (b//2)%2 else 0),20)
for i in range(-10,10):
    for j in range(-10,10):
        a,c=i*40,j*40
        if -183<=a and a+40<=183 and -189<=c and c+40<=189: continue
        land.poly([(a,-.6,c+40),(a+40,-.6,c+40),(a+40,-.6,c),(a,-.6,c)],(226,238,204),'grass',flat=True)
# --- docks: the end over the water, three past where the Toon stands ------
plan['dock']=[]
for a in(.75,2.35,3.95,5.5):
    best=min((abs(shore(POND[0]+POND[2]*q*math.sin(a),POND[1]+POND[3]*q*math.cos(a))-8.6),q) for q in [i/200 for i in range(70,200)])[1]; x,z=POND[0]+POND[2]*best*math.sin(a),POND[1]+POND[3]*best*math.cos(a); g=slope(shore,x,z); yaw=math.degrees(math.atan2(-g[0],-g[1])); plan['dock'].append([round(x,1),.35,round(z,1),round(yaw,1)])
d=plan['dock'][0]; p=turn(d[0],d[2],d[3],6.2,9.4); plan['fisher']=[round(p[0],1),round(H(*p),2),round(p[1],1),d[3]+180]; plan['water']=WATER
nodes=[dict(name='%s_%d_%d'%(k,a+9,b+9),mesh=m) for (k,a,b),m in sorted(chunks.items())]+[dict(name='land',mesh=land),dict(name='farm_sz_water',mesh=water)]+parts
tri=write(os.path.join(OUT,'funny_playground.glb'),nodes,'../pitchfork/tex/'); json.dump(plan,open(os.path.join(OUT,'funny_playground.json'),'w'),separators=(',',':'))
print('triangles',tri,'nodes',len(nodes),{k:len(v) for k,v in plan.items() if isinstance(v,list)},'docks',plan['dock'],'fisher',plan['fisher'],'highest',{n:round(H(*p),2) for n,p in dict(spawn=(0,112),hq=(0,-98),gag=(-56,-80),pet=(98,59),ramp_low=(62,-29),ramp_mid=(62,-40),ramp_top=(62,-52)).items()})
