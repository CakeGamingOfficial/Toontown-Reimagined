"""Lays out S'more Street: one ring road round a campfire, with the Tent Tunnel on its east side and Canoe Lake on its west.
python street.py "<assets/neighborhoods/acorn_playground>" """
import sys,os
HERE=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,os.path.join(HERE,'..','acorn_streets')); sys.path.insert(0,HERE)
import common as K
from common import *
from smore_names import SHOPS
import smore_shops as shops
HERE=os.path.dirname(os.path.abspath(__file__)); textures(); OUT=sys.argv[1]; RING=100.0; GZ=178.0; LAKE,LR=(-172.0,0.0),(34.0,60.0); WATER=-1.7
polar=lambda a,r:(r*math.cos(math.radians(a)),r*math.sin(math.radians(a)))
north=way([(0,-GZ-14),(0,-RING)]); ring=way([polar(a,RING) for a in range(-90,270,3)],True); south=way([(0,RING),(0,GZ+14)])
plan['gate']+=[[0,-GZ,0,1],[0,GZ,0,-1]]
C.shore=bank(LAKE,LR); edge_=oval(LAKE,LR); C.level=0.0; C.steps=[]; C.dirt=(250,240,222); C.bed=(150,120,84); C.lawn=[(204,232,186),(236,240,170),(214,206,132)]; C.curb=hexc('a8794a'); C.nocurb=lambda x,z:False
GAP=[81.0,180.0]        # the two ways in to the fire
def spoke(x,z,half,r0,r1): return min(max(abs(-x*math.sin(math.radians(a))+z*math.cos(math.radians(a)))-half,r0-(x*math.cos(math.radians(a))+z*math.sin(math.radians(a))),(x*math.cos(math.radians(a))+z*math.sin(math.radians(a)))-r1) for a in GAP)
@cached
def road(x,z): return min(mid(x,z)-HALF,math.hypot(x,z)-15.0,spoke(x,z,4.2,12,92),max(abs(z)-4.2,-139-x,x+108))
@cached
def walk(x,z):
    d=min(mid(x,z)-WALL,math.hypot(x,z)-42,spoke(x,z,9,38,82),max(edge_(x,z,7.2),-201-x),max(abs(z)-46,-160-x,x+112)); d=K.alcove(d,x,z)
    return max(d,-z-GZ-1.5,z-GZ-1.5)
def H(x,z):
    n=.5+.28*math.sin(x*.067+2.1)*math.cos(z*.06+.4)+.22*math.sin(x*.029-z*.046); s=C.shore(x,z)
    if s>0: return -4.6*smooth(0,8,s)
    w=walk(x,z); g=K.gate(x,z); e=max(0,abs(x)-172,abs(z)-196); far_=smooth(2,18,-s)
    return far_*(1.5*n*smooth(13,24,w)*smooth(2,14,g)+(4+9*n)*smooth(0,50,e)*smooth(2,24,g))
C.road,C.walk,C.H=road,walk,cached(H)
HQ=(0.0,-79.0,0+180.0); C.extra=[(HQ[0],HQ[1],180.0,17.0,'hq',17.0,0)]
# --- shops: every front looks at the road
AT=dict(intents=(-LINE,-150,90),campers=(LINE,-150,-90))
def out_(a): x,z=polar(a,RING+LINE); return (x,z,face(-x,-z))
def in_(a): x,z=polar(a,RING-LINE); return (x,z,face(x,z))
for k,a in dict(canoe=-68,past=-51,zip=-34.5,mugs=-18.5,roam=18.5,snack=35.5,bites=52.5,mallow=69.5,fit=110.5,van=127,row=144,pack=216,cocoa=233,glow=250).items(): AT[k]=out_(a)
for k,a in dict(strap=-50,creek=-25,hot=25,wick=52,oar=109,moments=138,jaw=218,naps=244).items(): AT[k]=in_(a)
spots(SHOPS,AT,json.load(open(os.path.join(HERE,'shops_info.json'))),lambda k:0)
DARKEN.append((0,-71,14))
cart(*polar(-76.5,79.6),face(*polar(-76.5,1)))
# --- the Cogs' huts and lanes
OUTER=[-59.5,-26.5,27,61,118.7,152,224.5]; INNER=[-37.5,38.5,95.5,152,205]
for a in OUTER: hut(*out_(a)[:2],0,(0,0)) if 0 else hut(*polar(a,RING+LINE-5.4),out_(a)[2],[round(v,3) for v in polar(a,RING+6)])
for a in INNER: hut(*polar(a,RING-LINE+5.4),in_(a)[2],[round(v,3) for v in polar(a,RING-6)])
hut(LINE-5.4,-128,-90,[6.0,-128.0]); hut(-LINE+5.4,142,90,[-6.0,142.0])
def arc(a,b,r,must):
    s=1 if b>a else -1; M=[a+s*i*(abs(b-a)/round(abs(b-a)/6)) for i in range(int(round(abs(b-a)/6))+1)]; M=sorted([m for m in M if all(abs(m-q)>2.8 for q in must)]+[q for q in must if min(a,b)<=q<=max(a,b)],reverse=s<0); return [tuple(round(v,3) for v in polar(m,r)) for m in M]
lane=[(6,z) for z in(-162,-150,-139,-128,-117)]+arc(-86,86,RING+6,OUTER)+[(6,z) for z in(117,130,142,152,162)]+[(-6,z) for z in(162,152,142,130,117)]+arc(94,266,RING+6,OUTER)+arc(260,-86+0,RING-6,INNER+[q+360 for q in INNER])[0:0]
inner=arc(262,-90,RING-6,INNER)+[polar(-98,RING-6)] if 0 else arc(264,-84,RING-6,INNER)       # all the way round the inside, then back out up the way it came
lane=lane+inner+[(3,-108),(-6,-118),(-6,-128),(-6,-139),(-6,-150),(-6,-162)]; pts=[[p[0],0,p[1]] for p in lane]
cells=[(0,0,z) for z in(-142,142)]+[(polar(a,RING)[0],0,polar(a,RING)[1]) for a in(-90,-72,-54,-36,36,54,72,90,108,126,144,162,180,198,216,234,252)]
K.cogs(19200,'smore_street',OUT,pts,cells,[20,20,20,40],[3,4,5,6])
# --- the Tent Tunnel: the road goes through a tent
TX_,Z0,Z1=RING-1.0,-17.0,17.0; tm=Mesh(); TC=[hexc('f28a3a'),hexc('fff0cf')]; TOPY,TW=35.0,25.0
prof=lambda t:(TW*(1-t)-2.6*math.sin(math.pi*t),TOPY*t)
for j in range(10):
    za,zb=[Z0+(Z1-Z0)*q/10 for q in(j,j+1)]; sag=lambda z:1-.03*math.sin(math.pi*(z-Z0)/(Z1-Z0))
    for s in(-1,1):
        for i in range(8):
            for inn in(0,1):
                P=[]
                for t,z in((i/8,za),(i/8,zb),((i+1)/8,zb),((i+1)/8,za)): w,y=prof(t); P.append((TX_+s*max(0,w-1.0*inn),y*sag(z)-.8*inn*t,z))
                P=P if (s<0)!=bool(inn) else P[::-1]; tm.poly(P,mul(mix(TC[j%2],hexc('ffcf8a'),.4),.8+.05*(i%2)) if inn else TC[j%2],'canvas',flat=bool(inn))
for z,s in((Z0,-1),(Z1,1)):
    for k in(-1,1):           # the flaps are tied back
        P=[(TX_+k*24.4,0,z),(TX_+k*15.4,0,z+s*1.6),(TX_+k*16.6,9,z+s*2.4),(TX_+k*12,17,z+s*1.0),(TX_+k*3.4,28,z+s*.4),(TX_,TOPY-.6,z),(TX_+k*9.6,18.5,z)]
        for q in(P,P[::-1]): tm.poly(q,mul(TC[1],1 if q is P else .84),'canvas')
        tm.ball((TX_+k*16.8,9.2,z+s*2.2),(1.1,1.5,1.1),BRASS,10,6); tm.tube([(TX_+k*16.8,9,z+s*2.4),(TX_+k*17.6,5.6,z+s*2.7)],.25,ROPE,6)
        tm.cyl((TX_+k*26.0,-.6,z+s*.2),(TX_-k*5.4,TOPY*1.2,z+s*.2),.8,WOOD,r2=.6,n=9,mat='bark')
        for e in(-6,6): x_=TX_+k*(30+abs(e)*.2); tm.tube([(TX_+k*17,11.6,z*.55+e*.6),(x_,.2,z*.55+e)],.13,ROPE,5); tm.cyl((x_,-.3,z*.55+e),(x_+k*.4,1.5,z*.55+e),.24,BARK,n=6)
    with tm.at(T(TX_,23.4,z+s*2.4)@RY(0 if s>0 else 180)): board(tm,(0,0,0),21,3.9); [tm.cyl((k*8.0,1.6,-.2),(k*4.2,9.4,-2.0),.14,ROPE,n=5) for k in(-1,1)]; [smore_(tm,k) for k in()]
    label(TX_,23.4,z+s*2.92,0 if s>0 else 180,'THE TENT TUNNEL',18,2.7)
tm.cyl((TX_,TOPY-.2,Z0-1.6),(TX_,TOPY-.2,Z1+1.6),.7,WOOD,n=9); tm.cyl((TX_,TOPY,0),(TX_,TOPY+10,0),.3,WOOD,n=7); tm.slab([(TX_,TOPY+5),(TX_+8.5,TOPY+7.4),(TX_,TOPY+9.8)],-.12,.12,SKY)
for i,z in enumerate((-12,-4,4,12)):        # camp lanterns down the middle and bedrolls along the sides
    tm.cyl((TX_,TOPY-2.4,z),(TX_,24.6,z),.07,INKY,n=4)
    with tm.at(T(TX_,20.6,z)@S(1.35)): shops.thing(tm,'lamp')
    for k in(-1,1):
        with tm.at(T(TX_+k*17.6,1.2,z)): tm.cyl((0,0,-2.6),(0,0,2.6),1.3,[RED,SKY,GREEN,VIOLET][(i+(k>0))%4],n=14,mat='canvas',capcol=CREAM); tm.ring((0,0,-1.4),1.34,.16,BARK,14,4,'z'); tm.ring((0,0,1.4),1.34,.16,BARK,14,4,'z')
for k in(-1,1): solid(TX_+k*20.6,0,9.8,Z1-Z0,24)
DARKEN.append((TX_,0,26)); KEEP.append((TX_,0,30)); NODES.append(dict(name='deco_tent',mesh=tm))
# --- the Big Toast
STONE=[hexc(c) for c in('a9a4ad','938e99','bcb6bd')]; q=random.Random(3); m=ck(0.1,0.1)
m.lathe([(8.6,.02),(8.6,.14),(0,.16)],hexc('7a5a40'),26)
for i in range(16): a=i*22.5+q.uniform(-4,4); x,z=polar(a,9.6); soft(m,(x,.9,z),(q.uniform(3.0,3.9),q.uniform(2.2,3.0),q.uniform(2.6,3.4)),STONE[i%3],e=.7,n=10,k=6)
for i in range(6): a=i*60+20; x,z=polar(a,6.4); m.cyl((x,.4,z),(-x*.1,6.6,-z*.1),1.05,BARK,r2=.8,n=9,mat='bark',capcol=TAN)
for i in range(10): x,z=polar(i*36+8,3.5+i%3); m.ball((x,.5,z),(1.0,.5,.9),[FALL[2],INKY][i%2],8,4)
wood['post'].append([0,0,0,11.4,22]); DARKEN.append((0,0,20)); KEEP.append((0,0,15))
for i,(h,w,c,n) in enumerate(((17,4.9,'ee5a2c',9),(11.6,5.7,'fb9a2e',8),(6.6,6.3,'ffdc5e',9))):      # flames, one inside another
    f=Mesh(); k=.94**i
    for j in range(n):
        a=math.radians(j*360/n+i*17); r=w*(.52 if n else 0); hh=h*(.62+.38*((j*37)%10)/10); x,z=r*math.sin(a),r*math.cos(a); f.tube([(x,0,z),(x*1.25,hh*.28,z*1.25),(x*.95,hh*.6,z*.95),(x*.35+.4*math.sin(j*2),hh,z*.35)],[w*.3,w*.46,w*.3,.05],hexc(c),8)
    f.lathe([(w*.7,0),(w*.8,h*.2),(w*.5,h*.55),(0,h)],hexc(c),12); NODES.append(dict(name='fire_%d'%i,mesh=f,pos=(0,1.0,0)))
toast=Mesh()
with toast.at(T(0,0,0)@S(4.1)): shops.smore(toast)
for i in range(3): toast.ball(((-5,1,5.6)[i],3.2,(6.6,7.4,7.0)[i]),(1.0,2.6,.9),shops.CHOC,10,6)
toast.cyl((-13.4,-8.8,0),(-6.8,3.6,0),.85,WOOD,r2=.7,n=9) if 0 else None
NODES.append(dict(name='big_toast',mesh=toast,pos=(0,19.5,0)))
m.tube([(-21,1.5,-13),(-14,14,-8.6),(-7,24.4,-4.2),(3,29,1.6),(8.8,28.0,5.2)],[1.3,1.15,1.0,.8,.55],WOOD,9,)
for a in(-1,1): m.cyl((-19+a*3.4,-.4,-11.6-a*4),(-15.6-a*1.1,13.6,-9.6+a*1.1),.8,BARK,r2=.6,n=8,mat='bark')
post(-19,-12,3.6,14)
for a in(20,52,118,150,205,250,300,338):            # log seats all round
    x,z=polar(a,24); yaw=face(-x,-z); solid(x,z,9.0,3.2,2.2,yaw); KEEP.append((x,z,5))
    with put(x,z,yaw): m=ck(x,z); m.cyl((-4.4,1.05,0),(4.4,1.05,0),1.35,BARK,n=12,mat='bark',capcol=TAN); [m.box((b*3,.3,0),(.8,.6,3.4),mul(BARK,.8)) for b in(-1,1)]
for i,a in enumerate((35,135,228,320)):     # marshmallows on sticks
    x,z=polar(a,17.4); m=ck(x,z); b=polar(a,10.6); m.cyl((x,-.2,z),(b[0],7.4,b[1]),.16,WOOD,n=5)
    with m.at(T(b[0],7.4,b[1])@RY(-a)): soft(m,(0,0,0),(1.9,1.5,1.5),[hexc('fff8ea'),hexc('f0c88a')][i%2],e=.5,n=10,k=6)
for a,yaw in((81,face(*polar(81,1))),(180,-90)):
    x,z=polar(a,27) if a==180 else polar(a,27); x+=0 if a==180 else 9.5; z+=9.5 if a==180 else 0
    with put(x,z,yaw): m=ck(x,z); [m.cyl((k*5.4,-.4,-.2),(k*5.4,5.2,-.2),.42,BARK,n=8) for k in(-1,1)]; board(m,(0,3.7,.2),14,2.6)
    p=turned(x,z,yaw,0,.72); label(p[0],3.7,p[1],yaw,'THE BIG TOAST',11.6,1.75); solid(x,z,12.6,1.6,5,yaw); KEEP.append((x,z,7))
# --- Canoe Lake
docks([((-126.0,z),(-172.0,z*.8)) for z in(-37,-13,13,37)])
p=(-125.5,24.5); plan['fisher']=[p[0],0,p[1],90]; KEEP.append((p[0],p[1],3.4))
cols=[hexc(c) for c in('2f86c6','3a94d2','56b0e2','a4dcf2')]; NODES.append(dict(name='acorn_sz_water',mesh=K.pool(LAKE,LR,WATER,cols)))
x=-112.5; m=ck(x,0)
for k in(-1,1):
    m.cyl((x,-.4,k*8.2),(x,13.0,k*7.8),.9,BARK,r2=.7,n=9,mat='bark'); post(x,k*8.0,1.0,12)
    with m.at(T(x+.2,0,k*10.4)@RX(k*9)): shops.paddle(m,13,[RED,GOLD][k>0])
for yaw in(90,-90):
    with m.at(T(x,12.2,0)@RY(yaw)): board(m,(0,0,.4),17,3.0)
    label(x+(.92 if yaw>0 else -.92),12.2,0,yaw,'CANOE LAKE',14,2.1)
KEEP.append((x,0,10))
for i,(x,z,c,yaw) in enumerate(((-168,-34,RED,70),(-180,24,GOLD,100),(-160,2,GREEN,40))):
    b=Mesh(); b.stack=[]; 
    with b.at(T(0,.75,0)): shops.hull(b,13,2.0,1.9,c,CREAM); [b.box((k*2.6,.1,0),(.8,.2,3.2),TAN,'planks') for k in(-1,1)]
    with b.at(T(.4,1.2,.4)@RZ(-68)@RY(20)): shops.paddle(b,8,SKY)
    NODES.append(dict(name='canoe_%d'%i,mesh=b,pos=(x,WATER,z)))
bv=Mesh(); BR_,LT=hexc('9a6440'),hexc('c79468')        # somebody swims in it
bv.ball((0,.4,0),(2.7,2.2,4.2),BR_,16,10); bv.ball((0,1.9,4.0),(1.9,1.8,1.9),BR_,15,10); bv.ball((0,1.3,5.5),(1.15,.85,.9),LT,12,8); bv.ball((0,1.9,6.2),(.48,.36,.34),INKY,8,5); bv.box((0,.55,6.05),(.75,.8,.2),WHITE); bv.box((0,.55,6.17),(.06,.8,.03),INKY); eyes(bv,(0,2.6,5.4),.95,1.05)
[bv.ball((k*1.4,3.3,3.5),(.5,.5,.35),BR_,8,5) for k in(-1,1)]; [bv.ball((k*2.4,-.1,2.4),(.7,.45,1.2),mul(BR_,.85),8,5) for k in(-1,1)]; NODES.append(dict(name='beaver',mesh=bv,pos=(-160,WATER,-20)))
tl=Mesh(); tl.ball((0,0,-2.6),(1.7,.35,2.9),hexc('6b4630'),14,6); [tl.box((k*.7,.3,-2.6),(.08,.1,4.4),hexc('54361f')) for k in(-1,0,1)]; NODES.append(dict(name='beaver_tail',mesh=tl,pos=(0,.5,-3.6)))
for i in range(60):
    a=i*6+q.uniform(-2,2); x,z=LAKE[0]+LR[0]*.93*math.cos(math.radians(a)),LAKE[1]+LR[1]*.95*math.sin(math.radians(a))
    if x>-152 and abs(z)<50 or i%4==3: continue
    y=H(x,z); m=ck(x,z)
    for k in range(3): xx,zz=x+q.uniform(-1,1),z+q.uniform(-.8,.8); h=q.uniform(3.4,5.0); m.cyl((xx,y,zz),(xx+q.uniform(-.2,.2),y+h,zz),.08,GREEN,n=4,cap=False); k and m.cyl((xx,y+h-1.2,zz),(xx,y+h-.1,zz),.22,BROWN,n=6)
# --- fence, lamps, things and woods
C.notree=lambda x,z,r:edge_(x,z,6)<r*.8 or (math.hypot(x,z)<46+r*.5 and False)
fence((-216.3,163.3,-200.3,200.3),2.6,lambda p:False,lambda p:27,branches)
light(); sit()
def things(m,i,s):
    f=i%5
    if f==0:
        with m.at(S(s*.62)): shops.smore(m,i%2==0)
        return s*.75
    if f==1:
        with m.at(S(s*.62)): shops.thing(m,'lamp')
        return s*.6
    if f==2: stump(m,s*.6,s*.7); m.cyl((s*.3,s*.6,0),(s*.1,s*1.6,.2),.12,WOOD,n=5); m.box((s*.1,s*1.6,.2),(.7,.45,.3),STEEL) if 0 else m.ball((s*.02,s*.86,-.1),(.4,.3,.4),RED,8,5); return s*.6
    if f==3:
        c=[SKY,RED,GOLD,GREEN][i//5%4]; soft(m,(0,s*.6,0),(s*1.3,s*1.2,s*.9),c,'canvas',.45,14,8); m.cyl((-s*.7,s*1.35,0),(s*.7,s*1.35,0),s*.24,CREAM,n=11,capcol=c); return s*.7
    mushroom(m,X(),s*1.4,[RED,FALL[1]][i%2]); mushroom(m,T(s,0,s*.4),s*.8,FALL[2],4); return 0
scatter(things,52)
def growth(m,h,i,cheap):
    if i%4==0: tree(m,h*.92,FALL[i%5],i,cheap=cheap)
    else: pine(m,h*1.16,PINE[i%4],i,cheap)
for a in range(0,360,9):        # a ring of little pines round the fire, so nobody sees the backs of the shops
    if min(abs((a-g+180)%360-180) for g in GAP)>15: x,z=polar(a,50+3*(a//9%2)); grow(lambda m,h,i,c:pine(m,h,PINE[i%4],i),x,z,17+3*(a//9%3),False,.26)
K.woods_(growth,(-262,214,-236,236),lambda x,z:abs(z)>206 or x>176 or x<-214,.33,7000)
litter(520)
ground((-240.5,188.75,-221,221.0))
land=Mesh(); col=[hexc(c) for c in('5f9a56','7fae58','4f8a5a','c9a848','6fa25c')]; q=random.Random(9)
for no,(rad,cnt,rr,hh) in enumerate(((315,24,(48,66),(40,62)),(405,20,(74,104),(74,112)))):
    for i in range(cnt):
        t=2*math.pi*(i+q.uniform(-.2,.2)+no*.5)/cnt; r=q.uniform(*rr); h=q.uniform(*hh); c=col[(i*2+no)%5]
        with land.at(T(rad*math.sin(t)-20,-4,rad*math.cos(t))): land.lathe([(r,0),(r*.93,h*.2),(r*.75,h*.55),(r*.45,h*.86),(r*.18,h*.98),(0,h)],lambda a,b:mix(c,(230,250,200),.10 if (b//2)%2 else 0),20)
far(land,(-240,188,-221,221),(196,222,150)); NODES.append(dict(name='land',mesh=land))
K.save(OUT,'smore',[(0,-140),(0,30),(0,140)])
