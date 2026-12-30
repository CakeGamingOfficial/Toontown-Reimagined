"""Lays out Pancake Pass: a road that goes round the bottom of a hill, winds up it, and circles the top past Syrup Springs.
A bridge leaves the top for a tunnel that is boarded up for now.
python street.py "<assets/neighborhoods/acorn_playground>". Angles start at east and go by south."""
import sys,os
HERE=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,os.path.join(HERE,'..','acorn_streets')); sys.path.insert(0,HERE)
import common as K
from common import *
from pancake_names import SHOPS
import pancake_shops as shops
HERE=os.path.dirname(os.path.abspath(__file__)); textures(); OUT=sys.argv[1]
LOW,TOP_R,UP,EDGE,IN=124.0,44.0,18.0,82.0,(0.0,130.0); A0,A1,A2=200.0,110.0,40.0; HALFRAMP=13.5
GX,GZ=-128.0,130.0; FX=172.0; PF=(140.0,26.0); PC,PR=(0.0,11.5),(27.0,15.0); WATER=UP-1.7; STACK=(0.0,-14.0)
polar=lambda a,r:(r*math.cos(math.radians(a)),r*math.sin(math.radians(a)))
def ang(x,z):        # 40 to 400, so the way up is one run of numbers
    a=math.degrees(math.atan2(z,x))%360; return a if a>=40 else a+360
def climb(a):
    """how far out the way up is, and how high"""
    u=max(0,min(1,(A0-a)/(A0-A1))); return LOW-55*smooth(0,1,u),UP*(.35*u+.65*smooth(0,1,u))
def winds(a): return climb(a) if a>=A1 else (TOP_R+25*smooth(A2,A1,a),UP)
P=[(GX-14,GZ),(-100,GZ),(-60,GZ),(-38,GZ-.4),(-24,GZ-2.2),(-10,GZ-4.6)]+[polar(a,LOW) for a in range(86,-160,-4)]+[polar(a,winds(a)[0]) for a in range(200,39,-3)]+[polar(a,TOP_R) for a in range(37,-318,-4)]
road_=way(P); K.way([(TOP_R+4,0),(EDGE,0)]); K.way([(PF[0]+4,0),(FX+14,0)])
S_UP=next(s for s in range(int(road_.L)) if s>300 and (lambda p:ang(*p)<201 and ang(*p)>198 and math.hypot(*p)<LOW-.05)(road_.at(s)[0])); S_TOP=next(s for s in range(S_UP,int(road_.L)) if ang(*road_.at(s)[0])<A1); print('way up',S_UP,S_TOP,round(road_.L))
plan['gate']+=[[GX,GZ,1,0],[FX,0,-1,0]]
C.level=UP; b_=bank(PC,PR); C.shore=lambda x,z:b_(x,z) if math.hypot(x,z)<60 else -14.0; C.dirt=(255,240,214); C.bed=(196,132,70); C.lawn=[(246,246,206),(255,240,170),(255,214,140)]; C.curb=hexc('d59a55')
def rim(a): rr=climb(a)[0]-HALFRAMP; return min(EDGE,rr) if A1<=a<=A0 else EDGE          # the edge of the top
def skirt(a): return climb(a)[0]+HALFRAMP if A1<=a<=A0 else EDGE                             # the outside of the way up
@cached
def cliff1(x,z): return math.hypot(x,z)-rim(ang(x,z))
@cached
def cliff2(x,z): return math.hypot(x,z)-skirt(ang(x,z))
@cached
def cliff3(x,z): return max(PF[0]-x,abs(z)-PF[1])
C.steps=[cliff1,cliff2,cliff3]
def H(x,z):
    if cliff1(x,z)<0: s=b_(x,z); return UP-(4.6*smooth(0,8,s) if s>0 else 0)
    if cliff2(x,z)<0: return climb(ang(x,z))[1]
    if cliff3(x,z)<0: return UP
    n=.5+.28*math.sin(x*.067+2.1)*math.cos(z*.06+.4)+.22*math.sin(x*.029-z*.046); w=walk(x,z); e=max(0,math.hypot(x,z)-172); g=min(K.gate(x,z),99)
    return smooth(0,14,min(cliff2(x,z),cliff3(x,z)))*(1.5*n*smooth(13,24,w)*smooth(2,14,g)+(4+9*n)*smooth(0,50,e)*smooth(2,24,g))
@cached
def road(x,z):
    d=mid(x,z)-HALF; r=math.hypot(x,z); lane_=max(abs(z)-5.5,TOP_R-x)
    if x>TOP_R and abs(z)<13: # the short ways to the bridge and the tunnel are narrower
        d=min(abs(r-(LOW if r>EDGE+6 else TOP_R))-HALF,lane_ if r<EDGE+.2 or x>PF[0]-.2 else 99)
        if x>PF[0]+4: d=min(d,abs(z)-6.5)
    return min(d,r-34.0 if r<34 and b_(x,z)<-99 else 99)
@cached
def walk(x,z):
    r,a=math.hypot(x,z),ang(x,z); c1=cliff1(x,z); low=abs(r-LOW)-WALL if not A1+8<a<A0 else 99
    if z>70 and x<10: low=min(low,max(abs(z-GZ)-WALL,x-8,GX-1.5-x,-98-x if 0 else -999))
    low=max(low,-cliff2(x,z)+1.8,-cliff3(x,z)+3.6)
    top=r-(TOP_R+WALL) if a>A1 else r-max(TOP_R+WALL,winds(a)[0]+WALL-6); top=max(top,c1+1.6)
    top=min(top,max(abs(z)-7.4,TOP_R-x,x-EDGE-3)); up=99
    if A1-1<=a<=A0+9: up=max(abs(r-winds(a)[0])-11.4,(A1-a)*1.0); up=up if a<A0 else max(up,(a-A0)*2-16)
    pf=max(abs(z)-13.5,PF[0]-1-x,x-FX-1.5); d=min(low,top,up,pf)
    q=K.alcove(99,x,z); return min(d,q)
C.road,C.walk,C.H=road,walk,cached(H); C.nocurb=lambda x,z:abs(z)<14 and (abs(x-EDGE)<2.5 or abs(x-PF[0])<2.5)
HQ=(5.0,103.0,0.0); C.extra=[(HQ[0],HQ[1],0.0,23.0,'hq',19.0,0)]
# --- shops
AT=dict(flip=(-96,GZ+LINE,180),sticky=(-58,GZ+LINE,180),full=(-66,GZ-LINE,0),batter=(-31,GZ-LINE-1.6,4))
def out_(a,r=LOW): x,z=polar(a,r+LINE); return (x,z,face(-x,-z))
def in_(a): x,z=polar(a,LOW-LINE); return (x,z,face(x,z))
for k,a in dict(chairs=98,slice=80,cereal=62,lot=44,waffling=25,pour=-23,eggs=-42,basics=-60,grid=-78,pop=-96,bowl=-115,sunny=-134,spoon=-153).items(): AT[k]=out_(a)
for k,a in dict(special=58,slow=31).items(): AT[k]=in_(a)
TOPS=dict(crumb=184,sappy=226,milk=255,together=284,broke=313)
for k,a in TOPS.items(): AT[k]=out_(a,TOP_R)
spots(SHOPS,AT,json.load(open(os.path.join(HERE,'shops_info.json'))),lambda k:UP if k in TOPS else 0)
# the Branch Manager's treehouse on the hilltop. Its model has its own sign, and no Cog building lands on it
plan['place'].append(dict(b=25,d=19.0,m='branch_office',p=[54.2,18.0,-24.1],s=1,sign=[],w=15.0,yaw=-66))
DARKEN.append((5,94,15)); cart(*polar(76.5,LOW-LINE+.8),face(*polar(76.5,1)))
# --- the Cogs' huts and lanes
SIDE=6.0; OUTER=[89,71,34.5,-32.5,-69,-105.5,-143.5]; must=[]
for a in OUTER: e=[round(v,3) for v in polar(a,LOW+SIDE)]; hut(*polar(a,LOW+LINE-5.4),out_(a)[2],e)
e=[round(v,3) for v in polar(44.5,LOW-SIDE)]; hut(*polar(44.5,LOW-LINE+5.4),in_(44.5)[2],e)
hut(-77,GZ+LINE-5.4,180,[-77.0,GZ+SIDE])
for a in(205,269.5): hut(*polar(a,TOP_R+LINE-5.4),out_(a)[2],[round(v,3) for v in polar(a,TOP_R+SIDE)],UP)
pts=[]; S0,S1=17.0,road_.L-3
for side in(-1,1):
    L=[]; s=S0
    while s<S1:
        p,d=road_.at(s); g=(p[0]-d[1]*SIDE*side,p[1]+d[0]*SIDE*side); y=climb(ang(*g))[1] if S_UP<=s<=S_TOP else (UP if s>S_TOP else 0); L.append((round(g[0],3),round(y,3),round(g[1],3))); s+=7
    pts+=L if side>0 else L[::-1]
if 1:                    # each hut has its own spot on the lane
    for e in ex:
        q=e['exit']; i=min(range(len(pts)),key=lambda i:math.hypot(pts[i][0]-q[0],pts[i][2]-q[2])+9*abs(pts[i][1]-q[1])); assert math.hypot(pts[i][0]-q[0],pts[i][2]-q[2])<5,('hut far from the lane',e); pts[i]=(q[0],q[1],q[2])
pts=[list(p) for p in pts]; print('lane',len(pts))
cells=[]; s=30.0
while s<road_.L-20:
    (x,z),_=road_.at(s); flat=s<S_UP-14 or s>S_TOP+4
    if flat and not(x>90 and abs(z)<26) and all(math.hypot(x-c[0],z-c[2])>21 for c in cells) and abs(H(x,z)-(0 if s<S_UP else UP))<.1: cells.append((x,UP if s>S_UP else 0,z)); s+=24
    else: s+=2
K.cogs(19300,'pancake_pass',OUT,pts,cells,[50,20,15,15],[3,4,5,6])
# --- waffle walls hold the hill up
WF=hexc('ffd08a')
def wafflewall(Q,low,high,side):
    """Q along the edge, low and high at each point; side is 1 if the drop is on the left of the way along"""
    arc=0
    for (a,b),(l0,l1),(h0,h1) in zip(zip(Q,Q[1:]),zip(low,low[1:]),zip(high,high[1:])):
        d=math.hypot(b[0]-a[0],b[1]-a[1])
        if d<.01: continue
        u=((b[0]-a[0])/d,(b[1]-a[1])/d); n=(u[1]*side,-u[0]*side); arc1=arc+d
        if max(h0-l0,h1-l1)>.7:
            e_=.52 if d>6.2 or len(Q)<5 else .1; a,b=(a[0]-u[0]*e_,a[1]-u[1]*e_),(b[0]+u[0]*e_,b[1]+u[1]*e_)
            m=ck((a[0]+b[0])/2,(a[1]+b[1])/2); cap=1.7; o=.5
            q=[(a[0]+n[0]*o,l0-.8,a[1]+n[1]*o),(b[0]+n[0]*o,l1-.8,b[1]+n[1]*o),(b[0]+n[0]*o,h1+cap,b[1]+n[1]*o),(a[0]+n[0]*o,h0+cap,a[1]+n[1]*o)]; uv=[(arc/8,-q[0][1]/8),(arc1/8,-q[1][1]/8),(arc1/8,-q[2][1]/8),(arc/8,-q[3][1]/8)]
            F_=1 if side<0 else 0
            shade_=[mul(WF,k*(.92+.16*max(0,n[0]*.5+n[1]*.6))) for k in(.74,.74,1,1)]
            m.poly(q if F_ else q[::-1],shade_ if F_ else shade_[::-1],'waffle',uv=uv if F_ else uv[::-1],flat=True)
            q=[(a[0]-n[0]*o,h0-.5,a[1]-n[1]*o),(b[0]-n[0]*o,h1-.5,b[1]-n[1]*o),(b[0]-n[0]*o,h1+cap,b[1]-n[1]*o),(a[0]-n[0]*o,h0+cap,a[1]-n[1]*o)]; uv=[(arc/8,-q[0][1]/8),(arc1/8,-q[1][1]/8),(arc1/8,-q[2][1]/8),(arc/8,-q[3][1]/8)]; m.poly(q[::-1] if F_ else q,mul(WF,.95),'waffle',uv=uv[::-1] if F_ else uv,flat=True)
            m.tube([(a[0],h0+cap,a[1]),(b[0],h1+cap,b[1])],.95,shops.CRUST,8)
        arc=arc1
for Q in([polar(a,EDGE) for a in(-5.9,-2,2,5.9)],[(PF[0],8.2),(PF[0],-8.2)]): wafflewall(Q,[0]*len(Q),[UP-3.4]*len(Q),1)
mouth=lambda x,z:x>60 and abs(z)<8.0
# round the top, broken where the bridge starts
A_=sorted({a for a in range(8,353,4)}|{A1,A0}); A_[0],A_[-1]=5.9,354.1; top=[polar(a,EDGE) for a in A_ if not A1<a<A0]; 
i=sum(1 for a in A_ if a<=A1)
for Q in(top[:i],top[i:]): wafflewall(Q,[0]*len(Q),[UP]*len(Q),1)
B_=[A1+3*i for i in range(31)]; Q=[polar(a,skirt(a)) for a in B_]; wafflewall(Q,[0]*len(Q),[climb(a)[1] for a in B_],1)
Q=[polar(a,rim(a)) for a in B_]; wafflewall(Q,[climb(a)[1] for a in B_],[UP]*len(Q),1)
wafflewall([polar(A1,EDGE)]+[polar(A1,skirt(A1))],[0,0],[UP,UP],1)
Q=[(FX+34,PF[1]),(PF[0],PF[1])]; Q=[(FX+34-(FX+34-PF[0])*i/8,PF[1]) for i in range(9)]+[(PF[0],8.2)]; wafflewall(Q,[0]*len(Q),[UP]*len(Q),1); Q=[(PF[0],-8.2)]+[(PF[0]+(FX+34-PF[0])*i/8,-PF[1]) for i in range(9)]; wafflewall(Q,[0]*len(Q),[UP]*len(Q),1)
q=random.Random(12)
for a in range(9,350,17):       # syrup and butter have run over the edge here and there
    if A1-6<a<A0+4 or any(abs((a-c+180)%360-180)<7 for c in(58,31,88)): continue
    x,z=polar(a,EDGE+.5); m=ck(x,z); t=(-math.sin(math.radians(a)),math.cos(math.radians(a))); o=polar(a,1)
    for k in range(-2,3): l=q.uniform(4,12); w=q.uniform(.7,1.2); b=(x+t[0]*k*1.7,z+t[1]*k*1.7); m.tube([(b[0]-o[0]*1.2,UP+2.4,b[1]-o[1]*1.2),(b[0]+o[0]*.6,UP+2.0,b[1]+o[1]*.6),(b[0]+o[0]*.8,UP+2-l,b[1]+o[1]*.8)],[w,w,w*.8],shops.SYRUP,8); m.ball((b[0]+o[0]*.8,UP+1.8-l,b[1]+o[1]*.8),(w,w*1.3,w),shops.SYRUP,9,6)
    with m.at(T(x,UP+2.6,z)@RY(face(*o))): shops.pat(m,(0,0,0),.8,q.uniform(-20,20))
def low_fence(a,b):          # the edge of the woods: a row of little waffle fingers
    m_=((a[0]+b[0])/2,(a[1]+b[1])/2)
    if min(abs(cliff1(*m_)),abs(cliff2(*m_)),abs(cliff3(*m_)))<4.6 or (abs(m_[1])<9 and 60<m_[0]<FX): return
    m=ck(*a); L=math.hypot(b[0]-a[0],b[1]-a[1]); n=max(2,int(L/1.5)); yaw=face(b[0]-a[0],b[1]-a[1])-90
    for i in range(n):
        t=(i+.5)/n; x,z=a[0]+(b[0]-a[0])*t,a[1]+(b[1]-a[1])*t; h=2.6+.35*math.sin(i*2.4)
        with m.at(T(x,H(x,z)-.3,z)@RY(yaw)): m.slab([(-.55,0),(.55,0),(.55,h-.3),(.3,h),(-.3,h),(-.55,h-.3)],-.22,.22,mul(WF,.96+.06*(i%2)),shops.CRUST)
    for y in(.9,1.95): m.cyl((a[0],H(*a)+y,a[1]),(b[0],H(*b)+y,b[1]),.17,shops.CRUST,n=5,cap=False)
C.notree=lambda x,z,r:(math.hypot(x,z)<EDGE+3) or cliff2(x,z)<r+2 or cliff3(x,z)<r*.8+2 or (100<x<150 and abs(z)<16) or walk(x,z)<r*.6
fence((-190.3,190.3,-172.3,176.3),2.05,lambda p:abs(p[1])<7.6 and (abs(p[0]-EDGE-3)<3.2 or abs(p[0]-PF[0]+1)<2.0),lambda p:17.0 if abs(p[1])<16 and p[0]>85 and p[0]<PF[0]+8 and H(*p)<9 else 27,low_fence)
wood['wall'][:]=[w for w in wood['wall']]
# --- the Flapjack Flyover
X0,X1=EDGE-1.5,PF[0]+1.5; m=Mesh(); n=22; DT=UP+.16
wood['hull'].append([[X0-2.2,UP-.3,z] for z in(-7.6,7.6)]+[[X1+2.2,UP-.3,z] for z in(-7.6,7.6)]+[[X0,DT,z] for z in(-7.6,7.6)]+[[X1,DT,z] for z in(-7.6,7.6)]+[[x,UP-1.4,z] for x in(X0,X1) for z in(-7.6,7.6)])
for i in range(n):
    a,b=X0+(X1-X0)*i/n,X0+(X1-X0)*(i+1)/n; m.box(((a+b)/2,DT-.35,0),(b-a-.08,.7,15.6),[hexc('ffcf8c'),hexc('eeb467')][i%2],'waffle')
for k in(-1,1):
    m.box(((X0+X1)/2,UP-1.1,k*7.2),(X1-X0,1.3,1.0),shops.CRUST); wood['wall'].append([round(v,2) for v in(EDGE-1,k*8.3,PF[0]+1,k*8.3,UP-1.4,25)])
    for i in range(8):
        x=X0+2.6+(X1-X0-5.2)*i/7; m.cyl((x,UP-.4,k*7.3),(x,UP+4.2,k*7.3),.42,WOOD,n=8)
        for j in range(3): m.cyl((x,UP+4.1+j*.55,k*7.3),(x,UP+4.55+j*.55,k*7.3),1.05-.05*j,shops.PANC if j%2==0 else shops.EDGE,n=12)
        with m.at(T(x,UP+5.7,k*7.3)): shops.pat(m,(0,0,0),.38,20*i)
    for y in(1.9,3.5): m.tube([(X0+2.6+(X1-X0-5.2)*i/28,UP+y-.55*abs(math.sin(math.pi*i/4)),k*7.3) for i in range(29)],.2,ROPE,6)
for x in(104.0,143.0 if 0 else 0):
    if not x: continue
    for k in(-1,1):
        with m.at(T(x-5.4,0,k*5.6)): [shops.cake(m,(.15*math.sin(j*2),-.2+j*1.5,.1*math.cos(j)),2.3,1.55,j,16) for j in range(11)]
        wood['post'].append([x-5.4,0,round(k*5.6,2),2.4,17]); DARKEN.append((x-5.4,k*5.6,4)); KEEP.append((x-5.4,k*5.6,3))
NODES.append(dict(name='deco_bridge',mesh=m))
for x,yaw,t in((EDGE-7.0,-90,'THE FLAPJACK FLYOVER'),):
    m=ck(x,0)
    for k in(-1,1): m.cyl((x,UP-.4,k*9.4),(x,UP+13.0,k*9.0),.85,WOOD,r2=.65,n=9,mat='bark'); wood['post'].append([x,UP,k*9.2,1.0,12]); shops.cake(m,(x,UP+13,k*9.0),1.6,.7,3,14); shops.pat(m,(x,UP+13.7,k*9.0),.45)
    for y_ in(-90,90):
        with m.at(T(x,UP+12.0,0)@RY(y_)): board(m,(0,0,.3),19.5,3.2)
        label(x+math.copysign(.82,y_),UP+12.0,0,y_,t,17,2.0)
    KEEP.append((x,9.2,3)); KEEP.append((x,-9.2,3))
# a banner on the side of the bridge for whoever is on the road under it
for k in(-1,1):
    with ck(124.0,k*8).at(T(124,UP-3.6,k*8.0)@RY(0 if k>0 else 180)): m=ck(124.0,k*8); board(m,(0,0,0),19,3.0); [m.cyl((s*7,1,-.1),(s*7,3.4,-.4),.14,ROPE,n=5) for s in(-1,1)]
    label(124,UP-3.6,k*8.5,0 if k>0 else 180,'THE FLAPJACK FLYOVER',16.4,2.0)
# --- the stack, the bottle and Syrup Springs
st=Mesh(); SX,SZ=STACK; HP=3.5
for i in range(8): shops.cake(st,(.7*math.sin(i*2.1),-.3+i*HP,.6*math.cos(i*1.6)),15.6-.35*i+.5*(i%2),HP*1.03,i+20,44)
T_=8*HP-.3; shops.drips(st,(0,T_,0),14.5,17,5,34,12,1.55); shops.pat(st,(-4.6,T_+.4,1.6),2.3,24)
for i,(a,r) in enumerate(((195,9.4),(-60,9.6),(235,8.4),(130,9.8))): x,z=polar(a,r); st.ball((x,T_+1.2,z),(1.5,1.5,1.5),[RED,hexc('5a6fc8')][i%2],14,9); st.ball((x,T_+2.6,z),(.7,.25,.7),GREEN,7,4)
fall=Mesh()         # one wide stream down the front into the pool
SP=[(2.4,T_+5.0,5.0),(1.5,T_+3.0,6.4),(1.5,T_+1.0,11.0),(1.6,T_-1.2,15.6),(1.6,T_-8,17.2),(1.6,8,17.6),(1.6,-2.6,17.8)]
for k,(dx,w,c) in enumerate(((0,3.1,shops.SYRUP),(-1.5,.55,hexc('e79a45')),(1.3,.38,hexc('f0b060')))): fall.tube([(a+dx,b,c_+(w*.0 if k==0 else 2.75)) for a,b,c_ in SP],[w*.45,w*.6,w,w,w*.92,w,w*1.25],c,14)
st.ball((1.6,-1.6,18.0),(5.4,.5,4.0),hexc('d98a3c'),18,5)
bot=Mesh(); BD=hexc('cf7326')
BA=101.0; BO=(17.6,6.4,0)
with bot.at(T(*BO)@RZ(BA)):
    bot.lathe([(0,-.1),(4.8,0),(5.6,1.2),(5.7,6.6),(5.0,9.6),(2.9,12.0),(1.9,13.0),(1.9,14.2)],lambda i,j:mix(BD,hexc('ffc766'),.35 if j%14 in(3,4) else 0),28,sq=(1,.85)); bot.lathe([(2.3,14.0),(2.4,15.4),(2.1,15.8),(1.3,15.8)],RED,18); bot.ring((0,14,0),2.2,.3,CREAM,16,6)
    bot.lathe([(5.75,1.6),(5.75,2.8)],CREAM,28,sq=(1,.85))
eyes(bot,(12.6,7.4,4.55),2.1,1.05); smile(bot,(12.6,4.9,4.85),2.4,1.6); [bot.ball((12.6+k*2.9,5.2,4.3),(.95,.7,.4),PINK,10,5) for k in(-1,1)]       # it lies on its side and still smiles
bot.tube([(11.6,10.6,0),(11.0,13.2,.8),(13.0,15.2,1.2)],[.75,.62,.55],BD,8); bot.ball((13.7,15.7,1.3),(1.15,1.15,.95),WHITE,10,7)
with ck(SX,SZ).at(T(SX,UP,SZ)):
    m=ck(SX,SZ)
    for i in range(14): a=i*360/14+8; x,z=polar(a,17.8); z<10 and shops.cereal(m,T(x,.5,z)@RY(a*3)@RX(14),1.5,[RED,FALL[1],GREEN,VIOLET,SKY][i%5])
NODES+= [dict(name='deco_stack',mesh=st,pos=(SX,UP,SZ)),dict(name='syrup_fall',mesh=fall,pos=(SX,UP,SZ)),dict(name='jolly_bottle',mesh=bot,pos=(SX,UP+T_,SZ+4.0))]
wood['post'].append([SX,UP-1,SZ,15.9,34]); DARKEN.append((SX,SZ,24)); KEEP.append((SX,SZ,19))
cols=[hexc(c) for c in('b45a18','c86c22','dd8a38','ffd28a')]; NODES.append(dict(name='syrup_sz_water',mesh=K.pool(PC,PR,WATER,cols)))
docks([(polar(a,35),(PC[0]+.45*polar(a,35)[0],PC[1]+1.5)) for a in(142,108,72,38)])
p=polar(90,33.0); plan['fisher']=[round(p[0]+1.2,2),UP,round(p[1]-2.2,2),0]; KEEP.append((p[0],p[1],3.4))
x,z=polar(90,68.5); m=ck(x,z)
for yaw,zz,k in((180,31.0,0),):
    pass
with ck(-15,34).at(T(*[polar(118,34.0)[0],UP,polar(118,34.0)[1]])@RY(face(*polar(118,1)))): m=ck(-15,34); [m.cyl((k*4.6,-.4,-.2),(k*4.6,4.8,-.2),.38,WOOD,n=8) for k in(-1,1)]; board(m,(0,3.6,.1),12,2.3)
px,pz=polar(118,34.0); q_=turned(px,pz,face(px,pz),0,.6); label(q_[0],UP+3.6,q_[1],face(px,pz),'SYRUP SPRINGS',9.8,1.55); solid(px,pz,10,1.4,5,face(px,pz),UP); KEEP.append((px,pz,5.4))
# --- lamps, things and woods
light(); sit()
def things(m,i,s):
    f=i%6
    if f==0:
        for j in range(3+i%3): shops.cake(m,(0,j*s*.3,0),s*(.85-.04*j),s*.31,i+j,16)
        shops.pat(m,(0,(3+i%3)*s*.3,0),s*.2); return s*.7
    if f==1: shops.cereal(m,T(0,s*.3,0)@RX(12),s*.9,[RED,FALL[1],GREEN,VIOLET][i//6%4]); shops.cereal(m,T(s*.9,s*.5,s*.5)@RX(70),s*.62,[SKY,GOLD,ROSE][i//6%3]); return s*.6
    if f==2: m.ball((0,s*.6,0),(s*.62,s*.68,s*.62),RED,14,9); [m.ball((s*.6*math.sin(j*1.1)*math.cos(j),s*(.6+.4*math.sin(j)),s*.6*math.cos(j*1.1)*math.cos(j)),(.09,.13,.09),hexc('ffe49a'),5,3) for j in range(14)]; [m.ball((s*.3*math.sin(j*1.26),s*1.24,s*.3*math.cos(j*1.26)),(s*.24,s*.07,s*.24),GREEN,7,4) for j in range(5)]; return s*.5
    if f==3: soft(m,(0,s*.35,0),(s*1.5,s*.7,s*1.2),shops.BUTTER,e=.25,n=16,k=8); return s*.6
    if f==4:
        for dx,dz,r in((0,0,.5),(.75,.25,.42),(.2,.75,.38)): m.ball((dx*s,r*s*.9,dz*s),(r*s,r*s*.95,r*s),hexc('5a6fc8'),12,8); m.ball((dx*s,r*s*1.78,dz*s),(r*s*.45,.12,r*s*.45),hexc('44549c'),8,4)
        return s*.5
    mushroom(m,X(),s*1.4,[RED,FALL[1]][i%2]); mushroom(m,T(s,0,s*.4),s*.8,FALL[2],4); return 0
scatter(things,64)
def growth(m,h,i,cheap): tree(m,h,FALL[i*2%5 if i%6 else 3] if i%7 else hexc('9dae42'),i,cheap=cheap)
K.woods_(growth,(-222,232,-216,222),lambda x,z:math.hypot(x,z)>196,.36,5200)
litter(480)
ground((-214.5,214.5,-201.5,208.0))
land=Mesh(); col=[hexc(c) for c in('f0a040','e8b84a','e27a38','f6c455','c9bb48')]; q=random.Random(9)
for no,(rad,cnt,rr,hh) in enumerate(((300,22,(48,64),(38,56)),(395,18,(74,104),(66,98)))):
    for i in range(cnt):
        t=2*math.pi*(i+q.uniform(-.2,.2)+no*.5)/cnt; r=q.uniform(*rr); h=q.uniform(*hh); c=col[(i*2+no)%5]
        with land.at(T(rad*math.sin(t),-4,rad*math.cos(t))):
            if no and i%3==0:       # some of the hills are stacks too
                for j in range(6): shops.cake(land,(3*math.sin(j*2),j*h*.24,2*math.cos(j*3)),r*(.72-.03*j),h*.25,i+j,26,False)
                shops.drips(land,(0,h*1.44,0),r*.5,h*.8,i,0,9,r*.055); shops.pat(land,(0,h*1.45,0),r*.13)
            else: land.lathe([(r,0),(r*.93,h*.2),(r*.75,h*.55),(r*.45,h*.86),(r*.18,h*.98),(0,h)],lambda a,b:mix(c,(255,240,200),.10 if (b//2)%2 else 0),20)
far(land,(-214,214,-201,207),(240,216,150)); NODES.append(dict(name='land',mesh=land))
K.save(OUT,'pancake',[(-100,130),(0,-124),(0,44),(155,0)],lambda x,z:abs(z)<12 and x>78 and x<146)
