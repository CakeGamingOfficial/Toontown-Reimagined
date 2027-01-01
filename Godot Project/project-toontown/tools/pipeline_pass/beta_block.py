"""Beta Block, the Protobot corner of the Cog Nation city: a street of houses that fold up and build themselves again, a bit wrong every time,
a prototype whose parts swap places, a claw that sorts out Toons, booths that send a Toon to the wrong place, a crash test, and a big drawing board.
python beta_block.py "<assets/cog_nation>"     Panda's Python will do. It writes beta_block.glb, beta_block.json and beta_block_bits.glb."""
import sys,os
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import district_base
district_base.begin(4,'beta_block','d9813a','7a4426','ffd09a')
from district_base import *
BLUE,BLUE2,LINE=hexc('3f74ad'),hexc('356499'),hexc('e6f2ff'); PENCIL,PINK,LEAD=hexc('f3b73c'),hexc('ee9aa6'),hexc('3b3d48'); TEAL,LIME,PLUM=hexc('4fa39b'),hexc('a9c65a'),hexc('8b6bb0'); CARD=hexc('c99a63'); BRICK=hexc('b8563f')
WALLS=[hexc('e9a45c'),hexc('6fb0a6'),hexc('e3c77a')]; ROOFS=[hexc('a8483c'),hexc('4b6fa3'),hexc('6a8f4a')]
def pencil(m,x,h,r,col=PENCIL):
    """it stands on its point, and its rubber is at the top"""
    with m.at(x):
        m.cyl((0,0,0),(0,r*.7,0),0.3,LEAD,r2=r*.30,n=12); m.cyl((0,r*.7,0),(0,r*2.3,0),r*.30,hexc('ecca94'),r2=r*.98,n=6); m.cyl((0,r*2.3,0),(0,h-r*2.1,0),r,col,n=6)
        m.cyl((0,h-r*2.1,0),(0,h-r*.9,0),r*1.04,RIM,n=16); [m.ring((0,h-r*(2.0-k*.35),0),r*1.04,r*.07,STEEL,16,5) for k in range(4)]; m.cyl((0,h-r*.9,0),(0,h,0),r*.98,PINK,n=16)
def signs_(s,signs,w,h,y,z,back=6,words=None,wy=29.6,wz=37):
    m=Mesh(); board(m,w,h,y,z); [m.cyl((e*w*.36,y,z-1),(e*w*.34,y,z-back),1.0,IRON,n=6) for e in(-1,1)]; s.put(m); s.flash(signs,(0,y,z+1.5),w-2,h-1.4); s.bulbs(edge(w+2,h+2,0,y,z+1.2,3.0),.72)
    if words: s.words(words,(0,wy,wz),20,2.4)
def hazard(m,w,y,z,h=2.2,turn=0.0):
    """a strip of warning stripes on a wall that looks along +Z"""
    with m.at(RY(turn)@T(0,y,z)):
        m.box((0,0,0),(w,h,.5),hexc('33353f'),bev=0); n=max(2,int(w/(h*1.5))); q=w/n
        for i in range(n): a=-w/2+i*q; m.poly([(a,-h/2,.3),(a+q*.5,-h/2,.3),(a+q*.9,h/2,.3),(a+q*.4,h/2,.3)],hexc('f2bd3c'),flat=True)
def crate(m,x,s,col=CARD):
    with m.at(x@S(s)): m.box((0,3,0),(6,6,6),col,bev=.2); [m.box((0,y,0),(6.4,.9,6.4),mul(col,.72),bev=.1) for y in(.6,5.4)]; scowl(m,T(0,3,2.2),.62)
def cone_(m,x,z,s=1.0):
    with m.at(T(x,0,z)@S(s)): m.box((0,.3,0),(4,.6,4),DARK,bev=.1); m.cyl((0,.6,0),(0,5.6,0),1.5,COAT,r2=.35,n=12); m.cyl((0,2.2,0),(0,3.4,0),1.17,CREAM,r2=.9,n=12)
def truss(m,a,b,w,col=COAT,n=None,r=.7):
    """four bars with crosses between them, from a to b"""
    d=sub(b,a); L=math.sqrt(dot(d,d)); d=unit(d); u=unit(cross(d,(0,1,0) if abs(d[1])<.9 else (1,0,0))); v=cross(d,u); n=n or max(2,int(L/(w*1.3)))
    at=lambda i,j,t:tuple(a[k]+d[k]*L*t+u[k]*i*w/2+v[k]*j*w/2 for k in range(3)); C=((1,1),(-1,1),(-1,-1),(1,-1))
    [m.cyl(at(i,j,0),at(i,j,1),r,col,n=6) for i,j in C]
    for k in range(n):
        for q in range(4): p,t=C[q],C[(q+1)%4]; f=(p,t) if k%2 else (t,p); m.cyl(at(f[0][0],f[0][1],k/n),at(f[1][0],f[1][1],(k+1)/n),r*.55,mul(col,.8),n=5,cap=False)
# ================================ the houses that fold. The ground part stays, and everything above it is in the bits
HW,HD,HH,HR,PL=40.0,34.0,24.0,38.0,9.0          # how wide and deep a house is, how high its walls and its ridge are, and how high the machine under it is
def plinth(s,n,name):
    m=Mesh(); m.sheets((0,PL/2,0),(54,PL,52),WHITE,'rust',5.4); m.box((0,PL-.5,0),(56,1.4,54),GOLD); m.box((0,PL+.1,0),(50,.5,48),DARK); [hazard(m,52,1.5,d,2.2,t) for d,t in((26.3,0),(26.3,180),(27.3,90),(27.3,-90))]
    for e in(-1,1):
        gear(m,(e*21,5.2,26),4.2,BRASS,10,1.5); gear(m,(e*15.4,3.6,26),2.5,STEEL,8,1.2); [m.cyl((e*23.5,PL,z),(e*23.5,PL+2.6,z),1.5,IRON,n=10,capcol=GOLD) for z in(-22,22)]; m.tube([(e*27,3,-14),(e*30,3,-14),(e*30,6.4,-4),(e*27,6.4,-4)],1.0,COAT,8)
    m.box((0,4.9,26.6),(23,6.6,1.2),GOLD); m.box((0,4.9,27.0),(21.6,5.4,.7),INK,bev=0); s.put(m)
    s.move('house','HWallF0',(0,PL+.3,0),0,1.0,n*2.3); p=s.x.p((0,4.9,27.5)); H.plan.setdefault('version',[]).append([round(v,2) for v in(p[0],p[1],p[2],s.turn,20*s.big,4.6*s.big)])
    s.solid((0,30,0),(57,60,55)); s.light((0,18,40),WARM,1.0,700); s.light((0,46,30),(1,.95,.84),.8,1100); [s.light((e*36,24,0),(1,.93,.82),.6,700) for e in(-1,1)]
    m=Mesh(); x=-33.0; m.cyl((x,0,24),(x,8,24),.6,IRON,n=8); m.box((x,9.6,24),(6.6,5,4),RED,bev=.8); m.box((x,9.6,26.1),(4.6,1,.3),INK,bev=0); m.box((x+3.7,11,24.4),(.5,4,1),GOLD,bev=0); s.put(m); s.solid((x,6,24),(6,12,4)); s.words(name,(x,12.9,26.2),6.2,1.0,'cream')
# ================================ the prototype in the middle
def prototype(s):
    m=Mesh(); m.lathe([(33,0),(33,2.4),(31,3.4),(0,3.4)],DARK,40); m.ring((0,2.6,0),32.6,.9,GOLD,40,6); m.lathe([(27,3.4),(27,4.0),(0,4.0)],STEEL,36); [m.ball((29.6*math.sin(a),3.9,29.6*math.cos(a)),(.8,.6,.8),RED if i%2 else LITE,8,5) for i,a in enumerate([2*PI*k/24 for k in range(24)])]
    for e in(-1,1):
        m.box((e*9,6.4,2.5),(10,4.8,17),BLACK,bev=1.0); m.box((e*9,6.0,10.6),(8,2.2,2),STEEL,bev=.5); m.cyl((e*9,8,0),(e*9,18,0),3.4,RIM,n=16); [m.ring((e*9,9.6+k*2.0,0),3.5,.55,(COAT,CREAM)[k%2],16,5) for k in range(4)]; m.ball((e*9,19.4,0),(5,5,5),BRASS,14,8); m.cyl((e*9,20,0),(e*8,28,0),4.2,(TEAL,PLUM)[e>0],n=16)           # one leg of each color: they ran out
    m.lathe([(12,25),(15,28),(16.4,38),(18.4,48),(16,55),(8,58.6),(5,60)],STEEL,26,'plain',0,0.0,True,(0,360),None,(1,.72)); m.ring((0,58.8,0),6.2,1.1,GOLD,20,6)
    m.sheets((-7.6,44,12.0),(12,10,1.2),COAT,'bolt',3.4); m.box((8,48,12.4),(11,7,1.0),CREAM,bev=.3); m.box((8,48,13.0),(9.4,5.4,.3),INK,bev=0); [m.box((4.6+k*2.3,46.4+k*.8,13.3),(1.5,1.6+k*1.6,.2),(LIME,LIME,GOLD,TAPE)[k],bev=0) for k in range(4)]
    m.cyl((0,35.5,8),(0,35.5,12.6),6.2,DARK,n=22,capcol=INK); m.ring((0,35.5,12.6),6.0,.9,GOLD,22,6,'z')                                         # four sockets: the neck, two shoulders and the belly
    for e in(-1,1): m.cyl((e*13,50,0),(e*19,51.4,0),5.6,DARK,n=18,capcol=INK); m.ring((e*18.6,51.3,0),5.5,.8,GOLD,18,6,'x')
    with m.at(RY(180)): m.sheets((0,43,11.6),(16,18,1.2),WHITE,'bolt',4); m.box((0,45,12.4),(13,6,.6),CREAM,bev=0); gear(m,(0,35,12),4.6,BRASS,12,1.4)
    s.put(m)
    with_=Mesh(); board(with_,40,7.4,7.6,32.0); [with_.cyl((e*15,3,29),(e*15,7,31),.9,IRON,n=6) for e in(-1,1)]; s.put(with_); s.flash(['PROTOTYPE 1','ATTEMPT 4,211','ALMOST FINISHED','PARTS MAY DIFFER'],(0,7.6,33.5),37,5.6); s.bulbs(edge(42,9.4,0,7.6,33.2,3.0),.6)
    A=Spot.__new__(Spot); A.x=s.x@RY(180); A.turn=s.turn+180; A.big=s.big; A.words('RETURN IF FOUND.\nOR DO NOT.',(0,45,12.9),11.6,4.6,'red'); s.move('proto','PHead',(0,0,0)); s.solid((0,40,0),(36,80,30)); [s.solid((0,1.9,0),(53,3.8,53),t) for t in(0,45)]; s.solid((0,6,31.5),(44,12,4))
    for e in(-1,1): s.move('arm','ArmUp',(e*39,6.4,-20),-e*118,1.0,e*.5+1); m=Mesh(); m.lathe([(7.4,0),(7.4,1.6),(5.4,3),(4.4,6.4),(0,6.4)],DARK,20); m.ring((0,1.6,0),7.2,.5,GOLD,20,5); m.sheets((0,2.6,-6),(6,5,6),WHITE,'bolt',3); n=Mesh(); n.merge(at_(m,T(e*39,0,-20))); s.put(n); s.solid((e*39,8,-20),(13,16,13))
    s.light((0,22,46),WARM,1.0,900); s.light((0,56,46),(1,.95,.82),1.1,1700); [s.light((e*46,40,10),(1,.95,.85),.9,1300) for e in(-1,1)]; s.light((0,50,-44),(1,.95,.86),.9,1500)
# ================================ the claw: it picks up what does not belong here, has a look at it and throws it in the bin
CLAW_A,SCAN_,CLAW_B,RAIL_Y=-58.0,-4.0,56.0,64.0
def chute_way():
    """from the mouth of the bin out into the street, in the bin's own measures"""
    P=((0,24),(0,24.0)); W=[]; A,B,C=(0,-6),(0,-46),(-40,-46)
    for i in range(25): t=i/24.0; W.append(tuple((1-t)**2*A[k]+2*t*(1-t)*B[k]+t*t*C[k] for k in(0,1)))
    return [(x,19.0*(1-i/24.0)**1.35+.35,z) for i,(x,z) in enumerate(W)]
def soft_(s,at,d,turn=0.0):
    """solid, but not for the Toon who is inside of it"""
    p=s.x.p(at); H.plan.setdefault('soft',[]).append([round(v,2) for v in(p[0],p[1],p[2],d[0]*s.big,d[1]*s.big,d[2]*s.big,s.turn+turn)])
def claw_line(s):
    """its middle is the scanner's, and the claw goes from -X to +X"""
    m=Mesh()
    for x in(-82,82):
        for z in(-13,13): truss(m,(x,0,z),(x,RAIL_Y+4,z*.35),4.4,COAT,9,.62); m.box((x,1,z),(9,2,9),DARK); s.solid((x,20,z*.9),(7,40,7))
        m.box((x,RAIL_Y+5,0),(7,3.4,17),GOLD); beacon(m,(x,RAIL_Y+6.6,0),2.6)
    truss(m,(-88,RAIL_Y+1.6,0),(88,RAIL_Y+1.6,0),5.6,STEEL,26,.75); m.box((0,RAIL_Y-2.0,0),(176,1.2,3.4),IRON,bev=.1)
    with m.at(T(CLAW_A,0,0)):                                                                                                                    # where a Toon is picked up
        m.cyl((0,0,0),(0,.4,0),10.5,hexc('33353f'),n=32); [m.poly([(8.4*math.sin(a),.44,8.4*math.cos(a)),(10.3*math.sin(a),.44,10.3*math.cos(a)),(10.3*math.sin(a+.13),.44,10.3*math.cos(a+.13)),(8.4*math.sin(a+.13),.44,8.4*math.cos(a+.13))],hexc('f2bd3c'),flat=True) for a in [2*PI*k/24 for k in range(24)]]; m.cyl((0,.4,0),(0,.48,0),7.6,CREAM,n=32)
        for t in(45,-45):
            with m.at(RY(t)): m.box((0,.6,0),(11,.3,2.4),TAPE,bev=0)
    with m.at(T(SCAN_,0,0)):                                                                                                                     # an arch that looks at what comes through
        for e in(-1,1): m.sheets((0,35,e*17),(8,70,7),WHITE,'bolt',4); m.box((0,1.4,e*17),(11,2.8,10),DARK); [m.box((f*4.2,10+k*9,e*13.3),(1.2,5,.5),LIME if k%2 else TAPE,bev=0) for k in range(6) for f in(-1,0,1)]
        m.box((0,74,0),(9,8,42),COAT,bev=.8); m.box((0,78.4,0),(10.4,1.6,43),GOLD); [glare(m,T(f*4.6,74,0)@RY(f*90),1.6) for f in(-1,1)]; [s.solid((SCAN_,35,e*17),(9,70,8)) for e in(-1,1)]; [dial(m,T(f*4.1,40,e*17)@RY(f*90),2.4,80) for e in(-1,1) for f in(-1,1)]
    with m.at(T(CLAW_B,0,0)):                                                                                                                    # the bin, and the way out of it
        m.lathe([(7.6,22),(8.4,26),(15.5,38),(16.2,38.6),(14.6,38.6),(7.4,26.5),(6.4,22)],lambda i,j:(COAT if j%4<2 else CREAM) if i<3 else DARK,32); m.ring((0,38.6,0),15.5,1.1,GOLD,32,7); m.cyl((0,15,0),(0,22.4,0),8.2,STEEL,n=24); m.ring((0,22.2,0),8.3,.8,GOLD,24,6)
        for a in(40,140,220,320): r=math.radians(a); m.cyl((12*math.sin(r),0,12*math.cos(r)),(9*math.sin(r),30,9*math.cos(r)),1.3,IRON,n=8)
        m.cyl((0,0,0),(0,15,0),7.0,DEEP,n=20); [scowl(m,T(0,8,6.6),1.7)]; W=chute_way(); n=8; prof=[(5.0*math.sin(math.radians(a)),4.8-4.8*math.cos(math.radians(a))) for a in [-98+196*i/n for i in range(n+1)]]; L=[]
        for i,p in enumerate(W):
            a,b=W[max(i-1,0)],W[min(i+1,len(W)-1)]; dx,dz=b[0]-a[0],b[2]-a[2]; l=math.hypot(dx,dz); L.append([(p[0]-dz/l*u,p[1]+v-.2,p[2]+dx/l*u) for u,v in prof])
        for i in range(len(L)-1):
            for j in range(n): q=[L[i][j],L[i+1][j],L[i+1][j+1],L[i][j+1]]; c=(CREAM if (i//2)%2 else TAPE) if j in(0,n-1) else STEEL; m.poly(q,c); m.poly(q[::-1],mul(c,.7))
        for j in(0,n): m.tube([L[i][j] for i in range(0,len(L),2)],.5,GOLD,6)
        for i in(6,11,16): x,y,z=W[i]; m.cyl((x,0,z),(x,y-.4,z),.9,IRON,n=7)
    s.put(m); W=chute_way()
    for i in range(0,len(W)-2,2): a,b=W[i],W[i+2]; soft_(s,(CLAW_B+(a[0]+b[0])/2,a[1]/2+1.5,(a[2]+b[2])/2),(10.5,a[1]+3,math.hypot(b[0]-a[0],b[2]-a[2])+.6),yaw(b[0]-a[0],b[2]-a[2]))
    soft_(s,(CLAW_B,19,0),(20,38,20)); e=W[-1]; H.plan['chute']=[[round(v,2) for v in s.x.p(p)] for p in [(CLAW_B,42,0),(CLAW_B,34,0),(CLAW_B,26,0),(CLAW_B,21,-2)]+[(CLAW_B+x,y,z) for x,y,z in W]+[(CLAW_B+e[0]-k*3,.1,e[2]) for k in(1,2,3)]]
    H.plan['pad']=[round(v,2) for v in s.x.p((CLAW_A,.3,0))]; H.plan['scan']=[round(v,2) for v in s.x.p((SCAN_,0,0))+s.x.p((SCAN_+6,60,-9))]; H.plan['bin']=[round(v,2) for v in s.x.p((CLAW_B,0,0))]; H.plan['rail']=RAIL_Y; s.move('claw','Claw',(CLAW_A,0,0)); s.move('crate','Crate',(CLAW_A,.5,0))
    for e in(-1,1):                                                                                                                              # a board on each side that counts down
        A=Spot.__new__(Spot); A.x=s.x@RY(0 if e>0 else 180); A.turn=s.turn+(0 if e>0 else 180); A.big=s.big; m=Mesh(); x=e*CLAW_A*.72; board(m,46,8,RAIL_Y+13,1); [m.cyl((q*18,RAIL_Y+3,0),(q*18,RAIL_Y+10,0),1,IRON,n=6) for q in(-1,1)]; n=Mesh(); n.merge(at_(m,T(x,0,0))); A.put(n); A.bulbs(edge(48,10,x,RAIL_Y+13,2.2,3.0),.7); p=A.x.p((x,RAIL_Y+13,2.5)); H.plan.setdefault('count',[]).append([round(v,2) for v in(p[0],p[1],p[2],A.turn,43*s.big,6.2*s.big)])
        A.words('QUALITY CONTROL',(e*-SCAN_ if e<0 else SCAN_,0,0),.1,.1) if 0 else None
    s.light((CLAW_A,16,16),WARM,1.0,500); s.light((SCAN_,24,26),(1,.95,.85),.9,1000); s.light((SCAN_,24,-26),(1,.95,.85),.9,1000); s.light((CLAW_B,26,26),WARM,1.0,900); s.light((0,RAIL_Y+14,22),WARM,.9,1700); s.light((0,RAIL_Y+14,-22),WARM,.9,1700); s.light((CLAW_B-20,12,-60),WARM,.9,500); [s.light((e*76,36,20),WARM,.7,900) for e in(-1,1)]
# ================================ the crash test. It passes as soon as it fails
def crash(s):
    """the car drives to +Z, from 0 to the wall"""
    m=Mesh(); m.box((0,.4,58),(15,.8,136),hexc('4b5060'),bev=.1); [m.box((e*4.2,1.0,54),(.8,.5,124),RIM,bev=0) for e in(-1,1)]; [m.box((0,.85,-4+k*10),(13,.3,2.4),mul(STEEL,.7),bev=0) for k in range(12)]
    for e in(-1,1): [(m.box((e*9.6,2.6,-8+k*12.2),(1.2,5.2,1.2),DARK),m.ball((e*9.6,5.6,-8+k*12.2),(.9,.9,.9),RED if k%2 else GOLD,8,5)) for k in range(12)]; [m.box((e*9.6,y,59),(.7,1.1,134),CREAM if y>3 else COAT,bev=0) for y in(2,4.2)]
    m.sheets((0,14,128),(24,28,9),WHITE,'rust',6); m.box((0,28.6,128),(27,2.2,11),GOLD); hazard(m,24,3,123,3.4,0) if 0 else None
    with m.at(T(0,0,123.2)@RY(180)): hazard(m,23,3.4,.2,3.6); m.box((0,13.6,.4),(17,12.6,1.6),TAPE,bev=.8); m.ring((0,13.6,1.4),4.6,.6,CREAM,24,5,'z'); m.ring((0,13.6,1.4),2.2,.6,CREAM,18,5,'z'); glare(m,T(0,24.4,0),1.2)
    m.sheets((0,3,-14),(17,6,3),WHITE,'bolt',3); s.put(m); s.solid((0,4,58),(21,8,146)); s.solid((0,14,128),(25,28,10)); s.move('car','Car',(0,1.3,0)); s.move('wheel','Wheel',(0,0,0)); H.plan['crash']=100.0
    for e in(-1,1):
        A=Spot.__new__(Spot); A.x=s.x@T(e*13,0,96)@RY(e*90); A.turn=s.turn+e*90; A.big=s.big; m=Mesh(); [m.cyl((q*17,0,-1),(q*17,24,-1),1.0,IRON,n=8) for q in(-1,1)]; board(m,42,9,21,0); A.put(m); [A.solid((q*17,10,-1),(2.4,20,2.4)) for q in(-1,1)]; A.flash(['CRASH TEST','DAYS SINCE LAST CRASH: 0','THE WALL IS FINE'],(0,21,1.5),39,6.6); A.bulbs(edge(44,11,0,21,1.2,3.0),.66)
    s.light((0,22,20),WARM,.9,1000); s.light((0,24,70),WARM,.9,1000); s.light((0,22,112),WARM,1.0,700); [s.light((e*30,16,96),WARM,.7,700) for e in(-1,1)]
# ================================ three booths that are all connected to each other, but not in the way their signs say
def booth(s,to):
    m=Mesh(); m.lathe([(9.4,0),(9.4,.5),(8.6,.8),(0,.8)],DARK,28); m.ring((0,.6,0),9.1,.4,GOLD,28,5); m.cyl((0,.8,0),(0,.95,0),6.6,LINE,n=28); m.cyl((0,.95,0),(0,1.0,0),4.4,BLUE,n=28)
    m.lathe([(7.8,.8),(7.8,17)],TEAL,26,'plain',0,0.0,True,(60,300)); m.lathe([(7.3,17),(7.3,.8)],BLUE2,26,'plain',0,0.0,True,(60,300))
    for e in(-1,1): a=math.radians(60); m.cyl((e*7.6*math.sin(a),.8,7.6*math.cos(a)),(e*7.6*math.sin(a),17,7.6*math.cos(a)),.9,GOLD,n=9)
    m.lathe([(0,16.6),(9.2,16.6),(9.2,18.4),(6.6,21.6),(3.2,23.2),(0,23.4)],COAT,28); m.ring((0,17.5,0),9.2,.6,GOLD,28,6); [m.ring((0,24.6+k*2.1,0),3.3-k*.6,.55,(TAPE,CREAM)[k%2],18,6) for k in range(4)]; m.cyl((0,23,0),(0,33,0),.7,IRON,n=8); m.ball((0,34,0),(1.8,1.8,1.8),LITE,12,7); scowl(m,T(0,20.3,6.4),.9)
    m.box((0,15.0,8.4),(13.4,3.6,1.0),GOLD); m.box((0,15.0,8.9),(12.4,2.8,.3),INK,bev=0); s.put(m); s.words(to,(0,15.0,9.3),11.6,2.0); s.solid((0,10,-8.2),(15,20,2.4)); [s.solid((e*8.2,10,-1.5),(2.2,20,11)) for e in(-1,1)]; s.light((0,11,2),(.8,.95,1),.9,160); s.light((0,20,18),WARM,.9,420)
    H.plan.setdefault('booth',[]).append([round(v,2) for v in s.x.p((0,.9,0))+s.x.p((0,.3,19))]+[s.turn])
def button(s):
    """somebody always does"""
    m=Mesh(); m.cyl((0,0,0),(0,.5,0),11.5,hexc('33353f'),n=32); [m.poly([(9*math.sin(a),.54,9*math.cos(a)),(11.3*math.sin(a),.54,11.3*math.cos(a)),(11.3*math.sin(a+.13),.54,11.3*math.cos(a+.13)),(9*math.sin(a+.13),.54,9*math.cos(a+.13))],hexc('f2bd3c'),flat=True) for a in [2*PI*k/24 for k in range(24)]]; m.ring((0,.7,0),8.0,.7,RIM,32,6); s.put(m); s.move('button','Button',(0,.5,0)); H.plan['press']=[round(v,2) for v in s.x.p((0,.5,0))]; s.light((0,12,10),WARM,.9,300)
# ================================ the towers
def side_lights(s,y,r=58): [s.light((e*r,y,8),(.92,.9,.86),.8,1900) for e in(-1,1)]; s.light((0,y,-r),(.9,.9,.9),.8,1900); s.light((0,y*.9,r),WARM,1.0,1700); s.light((0,24,46))
def block_tower(s,words,letters='BETA'):
    """nobody has knocked it over yet, since nobody may touch it"""
    m=Mesh(); ledge(m,70,62); C=[COAT,TEAL,hexc('d9b23e'),PLUM]; Y=7.0; SZ=(46,38,33,28); TU=(0,-9,8,-14); XX=(0,-2,2.5,-1)
    for n,ch in enumerate(letters):
        q=SZ[n]
        with m.at(T(XX[n],Y+q/2,0)@RY(TU[n])):
            m.box((0,0,0),(q,q,q),C[n],bev=1.4)
            for t in(0,90,180,270):
                with m.at(RY(t)):
                    if t==0: m.box((0,0,q/2),(q*.76,q*.76,.8),CREAM,bev=0); [m.box((a*q*.43,b*q*.43,q/2),(q*.1,q*.1,1.6),GOLD,bev=.2) for a in(-1,1) for b in(-1,1)]
                    else: m.box((0,0,q/2-.1),(q*.82,q*.82,.7),mul(C[n],.7),bev=0); block(m,(0,0,q/2-.3),(q*.70,q*.70,1.8),WIN_,'windows',13.0)
        if n: A=Spot.__new__(Spot); A.x=s.x@T(XX[n],Y+q/2,0)@RY(TU[n]); A.turn=s.turn+TU[n]; A.big=s.big; A.words(ch,(0,0,q/2+.9),q*.62,q*.62,'red')
        Y+=q
    with m.at(T(0,Y,0)): gear(m,(0,9.5,-2),9.5,GOLD,12,4); glare(m,T(0,9.2,2),1.9); glare(m,RY(180)@T(0,9.2,2),1.9)
    door_(m,23.4,NIGHT,14,18); s.put(m); s.words(words,(0,29.6,34.0),20,2.4); s.words('B',(0,39.5,24.2),8,8,'red'); s.solid((0,Y/2,0),(48,Y,48)); s.solid((0,4,30.5),(26,8,18)); side_lights(s,70); s.light((0,Y+10,36),(1,.95,.8),1.0,1300); s.light((0,120,44),(1,.95,.84),.9,1500)
def scaffold_tower(s,signs,words):
    """the top half has been 'next week' since it opened"""
    m=Mesh(); ledge(m,68,60); m.box((0,32,-2),(54,50,44),BRICK,bev=.8); block(m,(0,36,-2),(46,34,45.6),WIN_,'windows',13.0)
    for e in(-1,1):
        with m.at(RY(e*90)): block(m,(e*2,36,27.3),(34,34,1.6),WIN_,'windows',13.0)
    m.box((0,57.6,-2),(57,2.4,47),GOLD); G=lambda a,b:m.box(tuple((a[k]+b[k])/2 for k in range(3)),tuple(max(abs(a[k]-b[k]),2.4) for k in range(3)),COAT,bev=.2)
    for k in range(4):
        y=58.5+k*15
        if k<3: [G((x,y,z),(x,y+15+(3 if (x>0)==(z>0) else 0),z)) for x in(-24,0,24) for z in(-22,18) if not(k==2 and x>0)]
        if k: [G((-25,y,z),(25 if k<3 else 2,y,z)) for z in(-22,18)]; [G((x,y,-22),(x,y,18)) for x in((-24,0,24) if k<3 else(-24,0))]
        if k in(1,2): m.box((-12 if k==2 else 6,y+1.7,-2),(22,1.0,38),CARD,bev=0); [crate(m,T(x,y+2.2,z),.9+.2*(x%3)) for x,z in((-14,8),(-10,-10))]
        if k<3: [m.cyl((x,y+1,19.4),(x+22,y+14,19.4),.5,IRON,n=6) for x in(-23,)]
    m.box((-13,67,18.4),(20,14,1.2),BRICK,bev=.2); block(m,(-13,67,18.8),(15,10,1.2),WIN_,'windows',13.0)                          # the one piece of wall they got to
    m.cyl((-12,103,-2),(-12,122,-2),2.2,COAT,n=10); m.ring((-12,121,-2),2.8,.8,GOLD,14,6); door_(m,22.4); s.put(m); s.move('jib','Jib',(-12,122,-2),0,1.0,.0)
    signs_(s,signs,44,9,44,25,6,words,29.6,33.2); s.solid((0,30,-2),(56,60,48)); s.solid((0,4,29),(26,8,18)); side_lights(s,60,56); s.light((0,88,46),(1,.95,.82),1.1,1900); s.light((0,126,20),(1,.95,.84),.9,1500)
def jack_tower(s,signs,words):
    """they could not agree on how high it should be"""
    m=Mesh(); ledge(m,66,58); m.box((0,26,-2),(50,38,42),TEAL,bev=1.0); block(m,(0,32,-2),(42,24,43.6),WIN_,'windows',13.0)
    for e in(-1,1):
        with m.at(RY(e*90)): block(m,(e*2,30,25.3),(32,28,1.6),WIN_,'windows',13.0)
    m.box((0,46,-2),(55,3,47),GOLD); m.box((0,47.8,-2),(40,1.2,32),DARK); [m.cyl((a*17,47,-2+b*13),(a*17,96,-2+b*13),2.3,RIM,n=12,capcol=STEEL) for a in(-1,1) for b in(-1,1)]; [m.ring((a*17,48.6,-2+b*13),2.6,.8,GOLD,14,5) for a in(-1,1) for b in(-1,1)]; [beacon(m,(a*24,47.4,17),2.0) for a in(-1,1)]; door_(m,20.4); s.put(m)
    s.move('lift','Lift',(0,0,-2),0,1.0,s.turn*.03); s.words(words,(0,29.6,31.2),20,2.4); signs_(s,signs,40,8.4,40.4,22,5); s.solid((0,24,-2),(52,48,45)); s.solid((0,4,27),(26,8,18)); side_lights(s,60,54); s.light((0,96,48),(1,.95,.82),1.1,1900); s.light((0,130,0),(1,.95,.84),.8,1700)
def little(m,x,w,h,c,r):
    """a little house with a face for a door"""
    with m.at(x):
        m.box((0,h/2,0),(w,h,w*.86),c,bev=.6); [m.box((e*w*.29,h*.62,w*.43),(w*.22,h*.34,.8),GOLD,bev=0) for e in(-1,1)]; [m.box((e*w*.29,h*.62,w*.45),(w*.18,h*.28,.8),hexc('ffdf98'),bev=0) for e in(-1,1)]; scowl(m,T(0,h*.36,w*.36),w*.045)
        for t in(90,180,270):
            with m.at(RY(t)): block(m,(0,h*.5,(w/2 if t!=180 else w*.43)-.5),(w*.6,h*.6,1.4),WIN_,'windows',13.0)
        with m.at(T(0,h,0)): m.slab([(-w*.6,0),(w*.6,0),(0,w*.44)],-w*.49,w*.49,r,mul(r,.8)); [m.box((0,.3,e*w*.5),(w*1.22,1.2,.8),GOLD,bev=0) for e in(-1,1)]; m.box((w*.26,w*.3,0),(w*.13,w*.34,w*.13),BRICK,bev=.2)
def house_stack(s,signs,words):
    """one of them is the right way up"""
    m=Mesh(); ledge(m,68,60); m.box((0,20,-2),(50,26,42),DEEP,bev=.8); [block(m,(e*17,20,19.2),(12,16,1.4),WIN_,'windows',13.0) for e in(-1,1)]; m.box((0,34,-2),(54,2.6,46),GOLD)
    little(m,T(0,35,-2)@RY(4),38,24,WALLS[0],ROOFS[1]); little(m,T(-3,107,-2)@RY(-8)@RZ(180),32,22,WALLS[1],ROOFS[0]); little(m,T(1,107,-2)@RY(11)@RZ(6),27,19,WALLS[2],ROOFS[2]); [m.cyl((e*17,58,-2+f*12),(e*12,86,-2+f*10),1.3,IRON,n=7) for e in(-1,1) for f in(-1,1)]; door_(m,20.4); s.put(m)
    signs_(s,signs,46,9,42.5,24,6,words,29.6,31.2); s.solid((0,66,-2),(52,130,44)); s.solid((0,4,27),(26,8,18)); side_lights(s,70,56); s.light((0,112,48),(1,.95,.82),1.1,2000)
# ================================ the shops
def base_(m,y,w=32,d=18): m.box((0,y+1,-13),(w,2,d),DARK); m.box((0,y+2.1,-13),(w-2,.6,d-2),GOLD)
def t_beta(m,y):
    base_(m,y)
    with m.at(T(0,y+14,-14)): gear(m,(0,0,0),11,COAT,12,4); m.box((6.5,-7,4.6),(10,9,1.6),STEEL,bev=.2); [m.ball((6.5+a*4,-7+b*3.4,5.6),(.7,.7,.5),GOLD,7,4) for a in(-1,1) for b in(-1,1)]; m.tube([(-9,7,4),(-4,2,5),(-7,-1,4.6),(-2,-6,5)],.5,INK,6); scowl(m,T(-.6,1.4,4),1.3)
def t_heads(m,y): base_(m,y); glare(m,T(-8,y+8.6,-13),2.0); glare(m,T(8,y+8.6,-13)@RY(16),2.0); glare(m,T(0,y+20.4,-13)@RZ(180),2.0); m.box((0,y+14.6,-13),(20,1.2,8),CARD,bev=.1)
def t_patch(m,y):
    base_(m,y)
    with m.at(T(0,y+15,-13)):
        for t in(38,-38):
            with m.at(RZ(t)@T(0,0,t*.02)): m.box((0,0,0),(31,9.4,3),hexc('f0c39a'),bev=1.0); m.box((0,0,.4),(10,8.4,3.2),CREAM,bev=.4); [m.ball((a*(8.4+k*2.6),b*2.2,1.5),(.5,.5,.3),hexc('b98a62'),6,4) for a in(-1,1) for b in(-1,1) for k in(0,1)]
        scowl(m,T(0,0,1.6),.9)
def t_bug(m,y):
    base_(m,y)
    with m.at(T(0,y+5.5,-13)):
        m.ball((0,6,-1),(10,8,9),TAPE,20,11); m.box((0,9,-1),(.8,12,17),INK,bev=0); [m.ball((a*5,9.4+b,z),(2,1.6,2),INK,10,6) for a,b,z in((-1,1,3),(1,1,3),(-1.3,-.6,-4),(1.3,-.6,-4))]; m.ball((0,5,8),(5,4.6,4),DARK,14,8); scowl(m,T(0,5,10.4),1.15)
        for e in(-1,1): [m.tube([(e*8,4,z),(e*14,6,z*1.3),(e*15.4,-3,z*1.5)],.8,IRON,7) for z in(-5,0,5)]; m.tube([(e*2,9,9),(e*5,15,11),(e*8,16,13)],.4,IRON,6); m.ball((e*8,16,13),(1.2,1.2,1.2),GOLD,8,5)
def t_nuts(m,y):
    base_(m,y); m.cyl((-6,y+2,-13),(-6,y+7,-13),8.5,RIM,n=6,capcol=STEEL); m.cyl((-6,y+7,-13),(-6,y+24,-13),4.2,STEEL,n=16); [m.ring((-6,y+8.4+k*1.9,-13),4.2,.5,RIM,16,5) for k in range(8)]
    with m.at(T(8.5,y+11,-12)): m.cyl((0,0,-2.6),(0,0,2.6),8.6,GOLD,n=6,capcol=BRASS); m.cyl((0,0,2.6),(0,0,2.8),4.3,INK,n=18); m.ring((0,0,2.7),4.6,.6,RIM,18,5,'z'); [m.ball((e*3.9,5.0,2.8),(1.3,1.1,.6),RED,9,5) for e in(-1,1)]
def t_load(m,y):
    base_(m,y); m.cyl((0,y+2,-13),(0,y+5,-13),4,IRON,n=14); m.ring((0,y+17,-13),11.5,1.6,DARK,30,8,'z')
def g_beta(m): [(m.box((x,y+1.5,0),(4.4,3,3),c,bev=.2),scowl(m,T(x,y+1.5,.9),.42)) for x,y,c in((-6.4,0,COAT),(-.4,0,TEAL),(6,0,PLUM),(-3.2,3.1,LIME),(3.2,3.1,CARD),(0,6.2,ROSE))]
def g_heads(m): [scowl(m,T(x,y,-.6)@RZ(t),.82) for x,y,t in((-6.6,2.1,0),(0,2.1,180),(6.6,2.1,8),(-3.4,7,90),(3.4,7,-6))]; m.box((0,4.5,0),(17,.5,3),CARD)
def g_patch(m): [m.cyl((x,0,0),(x,4.4,0),1.5,c,n=14,capcol=CREAM) for x,c in zip((-7,-3.5,0,3.5,7),(hexc('f0c39a'),TEAL,ROSE,LIME,TAPE))]; [m.ring((x,6.6,0),1.3,.6,GOLD,14,6,'z') for x in(-5,0,5)]
def g_bug(m): [(m.cyl((x,0,0),(x,5.6,0),2.0,hexc('bfe0df'),n=14,capcol=GOLD),m.ball((x,2.2,1.2),(1.1,.9,1.1),c,9,6)) for x,c in((-6.4,TAPE),(-1.9,LIME),(2.6,PLUM),(7,COAT))]
def g_nuts(m): [m.cyl((x,y,0),(x,y+1.5,0),1.9,c,n=6,capcol=STEEL) for x,y,c in((-7,0,GOLD),(-3,0,RIM),(1,0,GOLD),(5,0,RIM),(-5,1.6,RIM),(-1,1.6,GOLD),(3,1.6,RIM),(-3,3.2,GOLD),(1,3.2,RIM),(-1,4.8,GOLD))]
def g_load(m): [(m.cyl((x,0,0),(x,.5,0),2.2,CREAM,n=16),m.slab([(-1.6,0),(1.6,0),(1.6,w),(-1.6,w)],x,x+.1,LIME) if 0 else m.box((x,2.0,0),(2.6,2.6,2.6),c,bev=.5)) for x,w,c in((-6.4,1,hexc('c98a4a')),(0,1,hexc('d9c06a')),(6.4,1,hexc('b5674a')))]; m.box((0,7.6,0),(15,1.8,.6),INK,bev=0); m.box((-5.2,7.6,.4),(3.8,1.2,.3),LIME,bev=0)
# ================================ the big building: one half of it is done
def drawing_board(s):
    m=Mesh(); m.sheets((0,1.7,-33),(168,3.4,88),WHITE,'rust',8.0); m.box((-37,39,-47),(70,72,48),WALLS[0],bev=1.2); m.box((-37,10,-22.8),(71,13,1.6),DEEP); m.box((-37,17,-22.6),(72,1.6,2.4),GOLD)
    for x in(-54,-30): block(m,(x,42,-22.8),(17,40,1.8),WIN_,'windows',13.0); m.box((x,21,-22),(20,2,2.8),GOLD); m.box((x,63,-22),(20,2,2.8),GOLD); [m.box((x+f*11.6,42,-22.4),(4.6,42,1.4),TEAL,bev=.3) for f in(-1,1)]
    with m.at(RY(-90)): block(m,(-47,42,71.6),(36,44,1.8),WIN_,'windows',13.0)
    # the other half is beams and a dark hole, and the wall keeps falling off
    m.box((36,39,-50),(68,72,40),hexc('2c3a55'),bev=0); [m.box((x,39,-22.6),(2.2,72,2.2),COAT,bev=.2) for x in(15,28.6,42.2,55.8,69.4)]; [m.box((42,y,-22.6),(57,2.2,2.2),COAT,bev=.2) for y in(6,21.6,37.2,52.8,68.4,74)]; [m.cyl((15+13.6*i,21.6+15.6*j,-24.6),(28.6+13.6*i,37.2+15.6*j,-24.6),.5,IRON,n=6) for i,j in((0,0),(1,1),(2,2),(3,1),(2,0),(0,2))]
    with m.at(RY(90)): [m.box((z,39,70.4),(2.4,72,2.4),COAT,bev=.2) for z in(28,42,56,70)]; [m.box((49,y,70.4),(46,2.4,2.4),COAT,bev=.2) for y in(6,28,50,74)]
    for x,c in((-42,WALLS[0]),(42,hexc('2c3a55'))): m.box((x,39,-71.2),(62,70,1),c,bev=0)
    block(m,(-42,42,-71.6),(40,44,1.6),WIN_,'windows',13.0)
    with m.at(RY(180)): m.sheets((-42,40,71.6),(46,50,1.4),COAT,'bolt',6.0); m.box((-42,44,72.6),(34,12,.8),CREAM,bev=0); m.box((0,40,71.6),(20,40,1.6),DEEP); glare(m,T(0,46,72.4),3.0); necktie(m,T(0,37,73),19)
    suitdoor(m,T(0,3.4,-22.4),27,40,NIGHT); m.box((0,24,-25),(36,46,4),DEEP,bev=.4); m.box((0,47,-21),(33,3.4,5),GOLD); glare(m,T(0,55.5,-21.6),2.0); m.box((0,58,-25),(30,22,4),DEEP,bev=.4)
    for e in(-1,1): m.cyl((e*16.4,3.4,-20),(e*16.4,46,-20),1.7,BRASS,n=12)
    PX=(-64,-41,-18,18,41,64)
    for n,x in enumerate(PX): m.cyl((x,3.4,-4),(x,6.0,-4),6.6,GOLD,n=24,capcol=BRASS); pencil(m,T(x,5.4,-4),70.4,5.4,(PENCIL,TAPE,TEAL,PENCIL,TAPE,TEAL)[n]); s.solid((x,36,-4),(11,66,11))
    m.box((0,81,-34),(152,11,78),DEEP); m.box((0,87.4,-34),(158,2.4,84),GOLD); m.box((0,75.8,-34),(156,1.8,82),GOLD); m.box((0,91,-38),(140,6,64),DARK)
    for e in(-1,1):                                                                                                                               # a set square and a ruler hold up its ends
        m.sheets((e*79,46,-46),(14,92,26),WHITE,'rust',7.0); m.box((e*79,93,-46),(19,3,31),GOLD)
        with m.at(T(e*87,0,-34)): m.box((0,58,0),(9,116,1.8),hexc('f2d27a'),bev=.2); [m.box((-e*(3.0 if k%4 else 2.2),4+k*4.4,1.1),(3.0 if k%4 else 4.6,.5,.3),INK,bev=0) for k in range(25)]; m.ring((0,110,1),2.2,.5,INK,16,4,'z'); s.solid((e*87,40,-34),(10,80,4))
    # the drawing board itself leans back on the roof
    A=T(0,95,-26)@RX(-11); W_,B_=124,62
    with m.at(A):
        m.box((0,B_/2+2,-1.6),(W_+6,B_+6,3),CARD,bev=.6); m.box((0,B_/2+2,.1),(W_,B_,.6),BLUE,bev=0); [m.box((-W_/2+x,B_/2+2,.45),(.35 if x%24 else .7,B_,.1),mix(BLUE,LINE,.35),bev=0) for x in range(12,W_,12)]; [m.box((0,2+y,.45),(W_,.35,.1),mix(BLUE,LINE,.35),bev=0) for y in range(12,B_,12)]
        [m.box((0,y,.5),(W_-3,.8,.2),LINE,bev=0) for y in(3.6,B_+.4)]; [m.box((e*(W_/2-1.6),B_/2+2,.5),(.8,B_-3,.2),LINE,bev=0) for e in(-1,1)]; [m.ball((a*(W_/2-3),B_/2+2+b*(B_/2-3),1),(1.8,1.8,1.2),RED,10,6) for a in(-1,1) for b in(-1,1)]
        ln=lambda pts:[m.cyl((p[0],p[1],.7),(q[0],q[1],.7),.55,LINE,n=5) for p,q in zip(pts,pts[1:])]
        with m.at(T(-31,34,.2)@S(4.6,4.6,1)): ln([(-2.2,-2.5),(2.2,-2.5),(3.2,-1.3),(3.3,1.5),(2.7,2.5),(-2.7,2.5),(-3.3,1.5),(-3.2,-1.3),(-2.2,-2.5)]); ln([(-2.6,2.0),(-.5,1.1)]); ln([(2.6,2.0),(.5,1.1)]); ln([(-2,-.9),(2,-.9),(2,-2.0),(-2,-2.0),(-2,-.9)]); [ln([(x,-.9),(x,-2.0)]) for x in(-1.2,-.4,.4,1.2)]; [ln([(e*1.45+.9*math.sin(2*PI*k/10),.35+.6*math.cos(2*PI*k/10)) for k in range(11)]) for e in(-1,1)]
        ln([(-53,16),(-9,16)]); ln([(-53,14),(-53,18)]); ln([(-9,14),(-9,18)]); ln([(-8,20),(-8,50)])
        with m.at(T(33,22,.2)): ln([(-16,-8),(16,-8),(16,12),(-16,12),(-16,-8)]); ln([(-20,11),(0,28),(20,11)]); ln([(-4,-8),(-4,3),(4,3),(4,-8)]); [ln([(e*10-3,2),(e*10+3,2),(e*10+3,8),(e*10-3,8),(e*10-3,2)]) for e in(-1,1)]; ln([(-13,20),(-13,30),(-7,30),(-7,23)])
        m.box((0,-1.6,3.6),(W_+4,2,6.5),GOLD,bev=.4); pencil(m,T(46,1.4,4.6)@RZ(-90)@T(0,-11,0),22,1.5,TAPE); [m.box((-50+k*6,1.0,4),(4.4,3.2,3.6),(PINK,CREAM)[k%2],bev=.5) for k in range(2)]
    with m.at(T(0,95,-26)): [m.cyl((e*44,0,-34),(e*44,46,-11),1.6,IRON,n=8) for e in(-1,1)]; [m.cyl((e*44,0,-6),(e*44,40,-9.6),1.3,IRON,n=8) for e in(-1,1)]
    with m.at(T(0,95,-26)@RX(-11)@RY(180)): m.sheets((0,B_/2+2,3.2),(W_,B_-4,.8),COAT,'rust',8.0); glare(m,T(0,B_/2+4,4),5.4)
    steps(m,s,120,17); s.put(m); s.move('pencil','Pencil',(0,0,0)); H.plan['drawing']=[[round(v,2) for v in s.x.p(A.p((33+x,22+y,2.2)))] for x,y in((-16,-8),(16,-8),(16,12),(20,11),(0,28),(-20,11),(-16,12),(-16,-8))]
    for i in range(4):
        for j in range(4): s.move('panel','Panel%d'%((i+j*3)%3),(21.8+13.6*i,13.8+15.6*j,-21.4),0,1.0,j*4+i)
    m=Mesh(); board(m,96,8.4,81.4,6.4); s.put(m); s.words('THE DRAWING BOARD',(0,81.4,7.9),92,6.4); s.bulbs(edge(98.6,11,0,81.4,7.6,3.0),.75)
    B=Spot.__new__(Spot); B.x=s.x@RY(180); B.turn=s.turn+180; B.big=s.big; B.words('WE ARE BACK TO IT',(-42,44,73.2),31,8,'red')
    for x,z,t in((58,-10,-150),): s.move('arm','ArmUp',(x+17,94,z-14),t,1.15,2.2); m=Mesh(); m.cyl((x+17,90,z-14),(x+17,94,z-14),6.4,DARK,n=18,capcol=STEEL); s.put(m)
    m=Mesh(); m.sheets((29.5,8.2,8),(5.4,11.6,4.4),WHITE,'bolt',2.7); m.box((29.5,9.2,10.4),(4.4,8,.6),COAT); m.box((29.5,7.6,10.8),(3.2,.6,.4),INK,bev=0); m.ball((29.5,11.6,10.8),(1,1,.5),RED,10,6); m.box((29.5,14.4,8),(6,1.2,5),GOLD); [beacon(m,(e*80,3.4,6),2.6) for e in(-1,1)]; s.put(m)
    s.solid((0,60,-47),(142,120,50)); s.solid((0,60,-46),(178,120,28)); s.solid((0,1.7,-10),(168,3.4,42)); s.solid((0,1.7,14),(120,3.4,7)); s.slope((0,3.4,17),(0,0,25.5),120); s.solid((29.5,8,8.6),(5.8,14,6.6)); p=s.x.p((29.5,12.4,10.8)); H.plan['reader']=[round(v,2) for v in p]
    s.light((0,20,18),WARM,1.0,900); [s.light((e*46,22,20),WARM,.9,800) for e in(-1,1)]; s.light((0,70,44),(1,.92,.74),1.0,2000); [s.light((e*56,92,44),(1,.94,.84),.9,2200) for e in(-1,1)]; s.light((0,140,34),(1,.95,.86),1.1,2600); [s.light((e*116,80,-30),(.9,.88,.86),.9,2400) for e in(-1,1)]; s.light((0,66,-116),(.9,.88,.86),.9,2600); s.light((0,120,-110),(.9,.88,.86),.8,2600); s.light((0,40,-14),WARM,.6,500)
# ================================ laying it out
def disc(x,z,r0,r1,c,y,n=48,c2=None,key='square',mat='plain'):
    A=Spot(x,z)
    for i in range(n):
        a,b=2*PI*i/n,2*PI*(i+1)/n; V=[A.x.p((q*math.sin(t),y,q*math.cos(t))) for q,t in((r0,a),(r1,a),(r1,b),(r0,b))]; city_base.floor_(key,V[1:] if r0==0 else V,c2 if c2 and i%2 else c,mat)
def gate(s):
    """two pencils with a ruler across"""
    m=Mesh()
    for e in(-1,1): pencil(m,T(e*27.4,1.4,0),47,4.4,(TAPE,PENCIL)[e>0]); s.solid((e*27.4,20,0),(7,40,7)); m.cyl((e*27.4,0,0),(e*27.4,3.4,0),5.4,DARK,n=20,capcol=GOLD)
    m.box((0,35,0),(64,6.4,1.6),hexc('f2d27a'),bev=.2); [m.box((-30+k*2.5,33.0 if k%4 else 33.5,f*.95),(.4,1.8 if k%4 else 2.8,.2),INK,bev=0) for k in range(25) for f in(-1,1)]; board(m,46,8,25.4,.6); [m.cyl((e*19,29,0),(e*19,33,0),.7,IRON,n=6) for e in(-1,1)]
    with m.at(RY(180)): board(m,46,8,25.4,.6)
    s.put(m); s.flash(['BETA BLOCK','NOW IN TESTING','YOU ARE THE TEST'],(0,25.4,2.1),44,6.6); s.flash(['THANKS FOR TESTING','BUGS ARE FEATURES','COME BACK FIXED'],(0,25.4,-2.1),44,6.6,'amber',180); s.bulbs(edge(48.4,10.4,0,25.4,1.8,3.0),.7); s.light((0,18,0),WARM,.9,500); s.light((0,40,24),WARM,.8,700)
SHOPS=((-44,135,90,'BETA THAN NOTHING','NO REFUNDS, NO PROMISES',COAT,t_beta,g_beta,['BETA','GOOD\nENUF']),(-44,177,90,'SPARE HEADS','QUIT WHILE YOU ARE ONE',hexc('5b7fae'),t_heads,g_heads,['HEADS','TWO\nFOR 1']),
    (44,135,-90,'THE LOADING BAR','YOUR LUNCH IS AT 3%',PLUM,t_load,g_load,['EAT','PLEASE\nWAIT']),(44,177,-90,'PATCH WORKS','WE COVER IT UP',TEAL,t_patch,g_patch,['PATCH','V 2.0\nV 2.1']),
    (-166,100,90,'BUG SHOP','FRESH BUGS DAILY',hexc('7f9a45'),t_bug,g_bug,['BUGS','IT IS A\nFEATURE']),(166,100,-90,'NUTS AND BOLTS','MOSTLY NUTS',hexc('a8703c'),t_nuts,g_nuts,['NUTS','BOLT\nNOW']))
HOUSES=((-98,-42,0,'NO. 1'),(-164,-42,0,'NO. 3'),(-230,-42,0,'NO. 2'),(-98,42,180,'NO. 11'),(-164,42,180,'NO. 7B'),(-230,42,180,'NO. NO'))
def lay():
    prototype(Spot(0,12)); drawing_board(Spot(0,-112)); gate(Spot(0,104)); claw_line(Spot(162,-18)); crash(Spot(96,48,90))
    for n,(x,z,t,name) in enumerate(HOUSES): plinth(Spot(x,z,t),n,name)
    for x,z,t,name,line,coat,top,goods,signs in SHOPS:
        A=Spot(x,z,t); shop(A,name,line,coat,top,goods,signs)
        if top is t_load: A.move('spin','Loader',(0,36.4+17,-13),0,1.0)
    booth(Spot(-58,76,140),'TO: THE CLAW'); booth(Spot(60,78,-140),'TO: THE HOUSES'); booth(Spot(68,-70,-40),'TO: THE EXIT'); button(Spot(-58,-62))
    block_tower(Spot(-176,-136,42),'TOY DEPT.'); scaffold_tower(Spot(176,-138,-42),['OPENING SOON','SINCE 1929','MIND YOUR HEAD'],'WET FLOOR, NO ROOF'); jack_tower(Spot(-134,160,140),['UPS AND DOWNS','GOING UP?','GOING DOWN!'],'PICK A HEIGHT'); house_stack(Spot(138,160,-140),['STARTER HOMES','THIS WAY UP?','SOME ASSEMBLY'],'MIND THE ROOF')
    jack_tower(Spot(-232,128,110,.76),['LOW CEILINGS','HIGH CEILINGS'],'HOLD ON'); block_tower(Spot(236,112,-100,.72),'MORE TOYS')
    G=mix((232,226,214),COAT,.20); street(-262,262,-198,195,G,'pave',.05)
    for x0,x1,z0,z1 in((-22,22,80,206),(-22,22,-84,-52),(-262,-62,-13,13)): street(x0,x1,z0,z1,ROAD,'grey',.12)
    for e in(-1,1):
        for z0,z1 in((80,206),(-84,-52)): street(e*22.7-.7,e*22.7+.7,z0,z1,GOLD,'plain',.16)
        street(-262,-62,e*13-.6,e*13+.6,GOLD,'plain',.16)
    for k in range(13): street(-256+k*15,-248+k*15,-.6,.6,GOLD,'plain',.17)
    for z0,z1 in((84,94),(-66,-56)): [street(-19+k*7,-15+k*7,z0,z1,CREAM,'plain',.17) for k in range(6)]
    [street(-.7,.7,99+i*12,106+i*12,GOLD,'plain',.17) for i in range(9)]
    # the floor around the prototype is its own blueprint
    disc(0,12,0,60,BLUE,.15,48,BLUE2); [disc(0,12,r,r+w,LINE,.18,64) for r,w in((36,.5),(46,.5),(57.4,1.2))]; Q=Spot(0,12)
    for k in range(24): a=2*PI*k/24; r=(52 if k%6 else 36); p=lambda q,o:Q.x.p((q*math.sin(a)+o*math.cos(a),.19,q*math.cos(a)-o*math.sin(a))); city_base.floor_('square',[p(r,-.3),p(57,-.3),p(57,.3),p(r,.3)],LINE,'plain')
    street(86,258,-36,0,mix(G,DARK,.22),'grey',.10)
    m=Mesh(); R=random.Random(9); Q=Spot(0,0)
    for x,z,s_ in((84,26,1.2),(92,25,.9),(250,20,1.3),(246,-48,1.1),(-62,24,1.0),(-62,-26,1.1),(40,-62,1.2),(47,-60,.8),(-120,102,1.2),(-129,104,.9),(120,100,1.0),(-238,-92,1.3),(-228,-96,1.0),(224,-92,1.2)): crate(m,T(x,0,z)@RY(R.uniform(-30,30)),s_,R.choice((CARD,COAT,TEAL,CARD))); Q.solid((x,3*s_,z),(7.4*s_,6*s_,7.4*s_))
    [cone_(m,x,z,1.0) for x,z in((-30,70),(-38,64),(30,70),(38,64),(-70,-15),(-70,15),(84,-38),(84,2),(116,-38),(116,2),(-44,-50),(-72,-50),(88,62),(88,34),(27,-58),(-27,-58))]; Q.put(m)
    for x,z in[(e*28,z) for e in(-1,1) for z in(156,118,84)]+[(-64,z) for z in(-17,17)]+[(128,22),(200,22),(-128,-82),(-204,-78),(128,-84),(210,-66)]+[(e*40,-76) for e in(-1,1)]+[(e*112,128) for e in(-1,1)]:
        q=Spot(x,z); p=q.x.p((0,0,0)); q.light((0,11,0),WARM,.95,260); bit('Lamp',p[0],p[2],inward(ANGLE),1.0); q.solid((0,6,0),(2.6,12,2.6))
    for x,z in((-94,102),(94,104),(-96,-88),(96,-92),(-262,92),(258,62),(-258,-84),(252,-92)): p=Spot(x,z).x.p((0,0,0)); bit('Tree',p[0],p[2],x*3,1.1); Spot(x,z).solid((0,8,0),(9,16,9))
    for x,z,t,w in((-29,166,60,'PARDON\nOUR DUST.\nIT IS NEW.'),(29,148,-60,'THIS SIGN\nIS A DRAFT'),(-29,124,50,'FREE TRIAL!\nTHE JUDGE\nIS WAITING'),(30,170,-50,'PLEASE\nREPORT BUGS\nTO THE BUG'),(-76,-74,20,'DO NOT\nPRESS THE\nBUTTON'),(-52,-90,20,'ENTER CARD\n2 OF 1'),(-68,-22,50,'MODEL HOMES\nMODELS OF\nWHAT? ASK.'),(90,12,-50,'STAND ON X\nTO BE\nSORTED'),(84,70,-30,'NO COGS WERE\nFIXED IN\nTHIS TEST'),(44,92,-20,'ALL SIGNS\nARE 50%\nCORRECT')): easel(Spot(x,z,t,1.15),w)
finish(lay)
# ================================ what moves, each on its own
# a house: walls that hang on their lower edge and look along +Z, a half roof that hangs on the ridge and lies along +X, and five things that never find their own place
for n in range(3):
    c=WALLS[n]; m=Mesh(); m.slab([(-HW/2,0),(HW/2,0),(HW/2,HH),(0,HR),(-HW/2,HH)],-.7,.7,c,mul(c,.7)); [m.box((0,y,.8),(HW-.6,.5,.3),mul(c,.84),bev=0) for y in range(4,int(HH),4)]; [m.box((e*(HW/2-1.2),HH/2,.7),(2.4,HH,1.2),CREAM,bev=.2) for e in(-1,1)]
    dash=lambda x,y,w,h:[m.box((x+a*w/2,y+(k-1)*h/3,1.0),(.5,h/5,.3),INK,bev=0) for a in(-1,1) for k in range(3)]+[m.box((x+(k-1)*w/3,y+b*h/2,1.0),(w/5,.5,.3),INK,bev=0) for b in(-1,1) for k in range(3)]
    dash(-9,8.6,11.4,16); dash(10,12,11,9); bit_('HWallF%d'%n,m)
    m=Mesh(); m.box((0,HH/2,0),(HD-1.4,HH,1.4),c,bev=.1); [m.box((0,y,.8),(HD-1.6,.5,.3),mul(c,.84),bev=0) for y in range(4,int(HH),4)]; m.box((0,HH/2,.9),(13,13,.6),mul(c,.66),bev=0); m.sheets((0,HH/2,1.1),(11,11,.6),WHITE,'bolt',3.6); bit_('HWallS%d'%n,m)
    c=ROOFS[n]; m=Mesh(); L=30.0; m.box((L/2,-.4,0),(L,1.2,HD+7),mul(c,.7),bev=0)
    for k in range(6): m.box((2.6+k*5,.6,0),(5.3,1.2,HD+7.6),c if k%2 else mul(c,.88),bev=.3)
    m.box((L,0,0),(1.6,2.2,HD+8.4),GOLD,bev=.3); m.cyl((0,.6,-HD/2-4),(0,.6,HD/2+4),1.2,GOLD,n=8); bit_('HRoof%d'%n,m)
m=Mesh(); suitdoor(m,T(0,-7.6,0),9.6,14.6,NIGHT); bit_('HDoor',m)
m=Mesh(); m.box((0,0,.4),(12,10,1.4),GOLD,bev=.2); m.box((0,0,.9),(10,8,1.0),hexc('ffdf98'),bev=0); m.box((0,0,1.5),(.7,8,.4),GOLD,bev=0); m.box((0,0,1.5),(10,.7,.4),GOLD,bev=0); m.box((0,-5.6,2.2),(12.6,2.4,3.4),DEEP,bev=.3); [(m.cyl((x,-4.4,2.4),(x,-2.4,2.4),.25,IRON,n=5),leaf_gear(m,(x,-1.4,2.3),1.5,(COAT,TAPE,TEAL)[i],.5,8)) for i,x in enumerate((-4,0,4))]; bit_('HWindow',m)
m=Mesh(); m.box((0,7,0),(7,16,7),BRICK,bev=.2); [m.box((0,1+k*3,0),(7.3,.4,7.3),mul(BRICK,1.3),bev=0) for k in range(5)]; m.box((0,15.4,0),(9,1.8,9),GOLD,bev=.3); m.cyl((0,16,0),(0,19,0),2.4,DARK,n=12,capcol=INK); bit_('HChimney',m)
m=Mesh(); m.cyl((0,0,0),(0,6,0),.9,IRON,n=8); m.box((0,.4,0),(5,.8,5),DARK,bev=.1)
with m.at(T(0,8,0)@RX(40)): m.lathe([(0,-1.6),(4.6,-.4),(7.2,2.4),(6.8,2.8),(4.2,.4),(0,-.8)],CREAM,22); m.ring((0,2.6,0),7.0,.4,GOLD,22,5); m.cyl((0,-1,0),(0,5,0),.35,IRON,n=6); m.ball((0,5.4,0),(1,1,1),RED,9,6)
bit_('HDish',m)
m=Mesh(); m.ball((0,4.6,0),(8.4,4.2,4.8),CREAM,20,10); m.cyl((0,5.4,0),(0,7.6,0),4.6,CREAM,n=20,capcol=hexc('8fd0e6')) if 0 else None; m.box((0,7.0,0),(15.4,3.2,9),CREAM,bev=1.3); m.box((0,8.7,0),(12.6,.4,6.6),hexc('8fd0e6'),bev=0); [m.cyl((a*5,0,b*2.6),(a*4.6,2.4,b*2.4),.7,GOLD,r2=1.0,n=8) for a in(-1,1) for b in(-1,1)]; m.tube([(7,8,0),(7,12,0),(4,12,0),(4,10.4,0)],.6,GOLD,7); [m.ball((x,9.2,z),(1.3,1.1,1.3),WHITE,8,5) for x,z in((-4,1),(-2,-1.4),(0,1.2),(-5,-1))]; bit_('HTub',m)
# the parts of the prototype, each of them along +Y from the hole it sits in
m=Mesh(); m.cyl((0,-1,0),(0,4.4,0),3.6,RIM,n=16); [m.ring((0,.8+k*1.5,0),3.8,.6,STEEL,16,5) for k in range(3)]; glare(m,T(0,16.4,-3),4.6)
with m.at(T(0,16.4,0)@RY(180)): m.ball((0,0,-.4),(13,11,6),hexc('7c8698'),18,10); m.cyl((0,0,4),(0,0,8),3,BRASS,n=14)
m.tube([(6,27,-1),(8,33,-1),(7,37,-1)],.5,IRON,6); m.ball((7,38,-1),(1.7,1.7,1.7),LIME,10,6); bit_('PHead',m)
def limb(m,c): m.ball((0,1,0),(4.6,4.6,4.6),BRASS,14,8); m.cyl((0,2,0),(0,13,0),2.9,c,n=14); m.ball((0,14.6,0),(3.8,3.8,3.8),BRASS,14,8)
m=Mesh(); limb(m,TEAL); m.cyl((0,15,0),(0,26,0),2.7,RIM,n=14); m.ring((0,25.6,0),3.0,.8,GOLD,14,6); m.ball((0,28,0),(3.6,2.6,3.6),DARK,12,7); [m.tube([(4.4*math.sin(a)*.7,28,4.4*math.cos(a)*.7),(6.4*math.sin(a),33,6.4*math.cos(a)),(3.0*math.sin(a),38,3.0*math.cos(a))],[1.5,1.4,.7],COAT,8) for a in(0,2.1,4.2)]; bit_('PClaw',m)
m=Mesh(); limb(m,PLUM); m.cyl((0,15,0),(0,31,0),1.8,CARD,n=12); m.cyl((-8,33,0),(8,33,0),4.6,STEEL,n=18,capcol=RIM); [m.ring((e*6.4,33,0),4.7,.6,GOLD,18,5,'x') for e in(-1,1)]; bit_('PHammer',m)
m=Mesh(); m.cyl((0,-1,0),(0,11,0),1.9,RIM,n=12); [m.ring((0,1+k*1.7,0),2.4,.5,COAT,14,5) for k in range(6)]; m.lathe([(1.8,10.6),(8.8,12.6),(9.6,18),(8.8,19),(0,14.6)],TAPE,24); m.ring((0,18.4,0),9.2,.7,CREAM,24,6); bit_('PPlunger',m)
# an arm of the workshop, in two pieces
m=Mesh(); m.cyl((-3.6,0,0),(3.6,0,0),4.0,DARK,n=16,capcol=GOLD); [m.box((e*2.4,12.5,0),(1.6,25,4.6),COAT,bev=.4) for e in(-1,1)]; m.cyl((0,3,-1),(0,18,-1),1.3,RIM,n=10); m.cyl((-3.8,25,0),(3.8,25,0),3.2,DARK,n=16,capcol=GOLD); bit_('ArmUp',m)
m=Mesh(); m.box((0,9,0),(3.4,20,4),COAT,bev=.5); hazard(m,3.4,9,2.1,4.0); m.cyl((0,18,0),(0,22,0),2.2,STEEL,n=12); m.ring((0,20.4,0),2.5,.6,GOLD,14,5); [m.tube([(e*1.4,22,0),(e*4.4,25,0),(e*3.2,29.6,0),(e*1.0,31,0)],[1.1,1.1,.9,.5],RIM,8) for e in(-1,1)]; bit_('ArmLow',m)
# the claw hangs from the origin, and its fingers are on their own
m=Mesh(); m.cyl((0,0,0),(0,3.4,0),3.4,DARK,n=18,capcol=GOLD); m.ball((0,-1,0),(6.4,3.8,6.4),COAT,20,10); m.ring((0,-.6,0),6.5,.7,GOLD,24,6); [scowl(m,RY(t)@T(0,-.6,4.9),.62) for t in(0,120,240)]; bit_('Claw',m)
m=Mesh(); m.ball((0,0,0),(1.6,1.6,1.6),BRASS,10,6); m.tube([(0,0,0),(0,-3.4,3.0),(0,-8.6,3.4),(0,-12.6,.4)],[1.4,1.4,1.2,.5],RIM,9); bit_('Finger',m)
m=Mesh(); m.cyl((0,0,0),(0,1,0),.55,INK,n=8,cap=False); bit_('Cable',m)
m=Mesh(); m.box((0,1.4,0),(11,3.4,8),DARK,bev=.5); [m.cyl((e*3.6,3,f*3),(e*3.6,3,f*4.2),1.8,GOLD,n=12) for e in(-1,1) for f in(-1,1)]; beacon(m,(0,-2.4,4.4),.01); bit_('Trolley',m)
m=Mesh(); crate(m,X(),1.15,CARD); bit_('Crate',m)
# the car of the crash test drives to +Z
m=Mesh(); m.box((0,3.4,0),(10.6,3.6,20),COAT,bev=1.1); m.box((0,2.0,0),(11.4,1.2,21),GOLD,bev=.3); m.box((0,6.2,6.4),(9.6,2.4,6.6),COAT,bev=1.0); m.box((0,7,-7.6),(9.6,4,3.4),COAT,bev=.9); m.box((0,5.4,-1),(8.6,.6,9.6),INK,bev=0); m.box((0,8,-4.8),(8,5.6,1.4),CREAM,bev=.5); scowl(m,T(0,4.8,9.2),.95); m.ring((0,8.4,2.2),1.7,.3,BLACK,14,5,'z'); [m.ball((e*3.9,5.6,9.8),(1.2,1.2,.7),LITE,10,6) for e in(-1,1)]; [m.box((e*5.5,3.6,0),(.3,2.2,7),INK,bev=0) for e in(-1,1)]; [m.cyl((e*4.8,2,-6),(e*6.2,2,-6),2.4,BLACK,n=16,capcol=GOLD) for e in(-1,1)]; m.cyl((-5.0,2,6),(-6.2,2,6),2.4,BLACK,n=16,capcol=GOLD)
m.lathe([(2.4,5.6),(2.7,8),(2.2,10.6),(.9,11.4)],hexc('f2c14e'),14); [m.tube([(e*2.2,10,-2.0+2),(e*3.0,8.4,1.6),(e*1.5,8.6,2.2)],.75,hexc('f2c14e'),7) for e in(-1,1)]; bit_('Car',m)
m=Mesh(); [m.ring((0,.4+k*.7,0),.9,.22,STEEL,12,4) for k in range(3)]; m.ball((0,4.6,0),(3.0,3.2,2.9),hexc('f2c14e'),16,10); [m.ring((0,4.6,0),3.02,.2,INK,20,4,a) for a in('x','z')]; scowl(m,T(0,4.6,1.5),.55); bit_('Dummy',m)
m=Mesh(); m.cyl((-.7,0,0),(.7,0,0),2.4,BLACK,n=16,capcol=GOLD); bit_('Wheel',m)
m=Mesh(); m.ball((0,0,0),(7.4,3.0,7.4),RED,28,10); m.ball((-2.4,2.2,1.6),(1.8,.5,1.2),HOT,10,5); bit_('Button',m)
for n in range(3): c=(WALLS[0],WALLS[2],BRICK)[n]; m=Mesh(); m.box((0,0,0),(12.6,14.6,1.4),c,bev=.3); block(m,(0,.4,.5),(8.4,9.4,1.2),WIN_,'windows',13.0); m.box((0,-5.4,1.2),(10,1,1.6),GOLD,bev=.1); [m.ball((a*5.4,b*6.4,.8),(.5,.5,.4),BRASS,6,4) for a in(-1,1) for b in(-1,1)]; bit_('Panel%d'%n,m)
m=Mesh()
with m.at(RX(38)@RZ(-16)): pencil(m,X(),34,2.3,PENCIL)
bit_('Pencil',m)
m=Mesh(); [m.ball((9.0*math.sin(2*PI*k/8),9.0*math.cos(2*PI*k/8),0),((.9+k*.22),)*3,mix(LIME,WHITE,k*.05),10,6) for k in range(8)]; bit_('Loader',m)
m=Mesh(); m.cyl((0,-2,0),(0,3,0),3.0,DARK,n=14); truss(m,(0,3,-20),(0,3,44),4.4,COAT,13,.5); m.box((0,2,-19),(7,6,7),STEEL,bev=.5); m.box((4,2.4,4),(4.6,6,6),CREAM,bev=.5); m.box((4,3.2,6.9),(3.6,3,.4),INK,bev=0); [m.cyl((0,11,2),(0,5,z),.25,INK,n=5) for z in(-18,40)]; m.cyl((0,5,2),(0,11.4,2),.9,COAT,n=7); m.cyl((0,1,38),(0,-17,38),.25,INK,n=5); little(m,T(0,-32,38),10,7.5,WALLS[1],ROOFS[0]); bit_('Jib',m)
m=Mesh(); m.box((0,1.2,0),(48,2.6,40),GOLD); m.box((0,19,0),(44,33,36),PLUM,bev=1.0); block(m,(0,19,0),(36,24,37.6),WIN_,'windows',13.0)
for e in(-1,1):
    with m.at(RY(e*90)): block(m,(0,19,22.3),(26,24,1.6),WIN_,'windows',13.0)
m.box((0,36.4,0),(49,2.8,41),GOLD); m.slab([(-22,37.6),(22,37.6),(0,52)],-18,18,ROOFS[0],mul(ROOFS[0],.8)); glare(m,T(0,43,18.4),1.5); glare(m,RY(180)@T(0,43,18.4),1.5); beacon(m,(0,51.6,0),2.2); bit_('Lift',m)
save()
