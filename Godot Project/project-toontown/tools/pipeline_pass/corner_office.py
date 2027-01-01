"""Corner Office Commons, the Bossbot corner of the Cog Nation city: a giant golfer who drives Toons up onto a tower with a green on top, a slide
back down, a clubhouse without members, a boss who fires everybody with a boot, a pond with sharks, six shops and more towers with greens on them.
python corner_office.py "<assets/cog_nation>"     Panda's Python will do. It writes corner_office.glb, corner_office.json and corner_office_bits.glb."""
import sys,os
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import district_base
district_base.begin(3,'corner_office','9a6a45','573a2a','e0b98c')
from district_base import *
WOOD_=hexc('94592f'); OAK=hexc('6d3f24'); SAND=hexc('f2dca0'); FAIR,FAIR2,ROUGH=hexc('7cc466'),hexc('66ad56'),hexc('3f8049'); LEATHER=hexc('8e3b46'); BALL=hexc('f6f4ec'); PIT=hexc('c6c8cc'); TAN=hexc('d9c49a'); WATER_=hexc('57a8cf'); ROOF_=hexc('3c7a52')
CASES=[hexc(c) for c in('8a5330','6b4a3a','a8703c','7a3f3a','b98a52')]
def golfball(m,c,r,n=64):
    m.ball(c,(r,)*3,BALL,22,13)
    for i in range(n): y=1-2*(i+.5)/n; q=math.sqrt(1-y*y); a=i*2.39996; m.ball((c[0]+r*.975*q*math.cos(a),c[1]+r*.975*y,c[2]+r*.975*q*math.sin(a)),(r*.085,)*3,PIT,5,3)
def club(m,x,L,s=1.0,iron=True):
    """hangs down from its grip at the origin, and its head points to +X"""
    with m.at(x):
        m.cyl((0,1,0),(0,-L*.28,0),1.15*s,BLACK,r2=.9*s,n=10); [m.ring((0,-L*.04*k,0),1.15*s,.16*s,RED,12,4) for k in range(6)]; m.cyl((0,-L*.28,0),(0,-L+2*s,0),.62*s,RIM,n=9); m.cyl((0,-L+7*s,0),(0,-L+2*s,0),.95*s,GOLD,n=10)
        if iron: m.slab([(-1.4*s,-L+3.2*s),(-1.6*s,-L),(7.4*s,-L-.4*s),(8.2*s,-L+5.4*s)],-1.3*s,1.3*s,STEEL,DIM); [m.box((3.4*s,-L+(1.2+k*1.1)*s,f*1.35*s),(6.2*s,.32*s,.2*s),DARK,bev=0) for k in range(3) for f in(-1,1)]
        else: m.ball((2.6*s,-L+2*s,0),(5.0*s,2.9*s,3.8*s),LEATHER,14,8); m.ring((2.6*s,-L+1.6*s,0),4.2*s,.35*s,GOLD,18,5)
def tee(m,x,h,r,col=WOOD_):
    """what a ball of this size sits on"""
    with m.at(x): m.lathe([(r*.10,0),(r*.24,h*.14),(r*.27,h*.62),(r*.40,h*.84),(r*.74,h*.97),(r*.82,h),(r*.6,h)],col,18); m.ring((0,h*.985,0),r*.80,r*.06,GOLD,20,5); m.ring((0,h*.62,0),r*.29,r*.05,GOLD,16,5)
def green(m,x,r,flag=True,at=(0,0),words=None):
    """a putting green with a short fringe"""
    with m.at(x):
        m.lathe([(r+2.4,-.6),(r+2.2,.8),(r+.6,1.2),(r-.2,.9)],ROUGH,36)
        for i in range(24): a,b=2*PI*i/24,2*PI*(i+1)/24; m.poly([(0,1.0,0),(r*math.sin(a),1.0,r*math.cos(a)),(r*math.sin(b),1.0,r*math.cos(b))],FAIR if i%2 else FAIR2)
        if flag: pin(m,T(at[0],1.0,at[1]))
def pin(m,x,h=24):
    with m.at(x): m.cyl((0,0,0),(0,.12,0),1.9,INK,n=16); m.ring((0,.14,0),1.9,.22,WHITE,16,4); m.cyl((0,0,0),(0,h,0),.38,CREAM,n=8); m.slab([(0,h),(0,h-8),(11,h-4.6)],-.25,.25,TAPE); m.ball((0,h+.5,0),(.8,.8,.8),GOLD,8,5)
def cap_(m,x,s,col=TAN):
    """a flat golf cap for a head of glare() size 1"""
    with m.at(x@S(s)): m.ball((0,2.9,-.5),(3.9,1.5,3.7),col,18,8); m.ball((0,4.3,-.5),(.5,.4,.5),RED,8,4); m.slab([(-3.1,2.3),(3.1,2.3),(2.7,2.9),(-2.7,2.9)],1.6,4.9,mul(col,.8))
def hedge(s,x,z,w,d,h=5.2):
    m=Mesh(); m.box((x,1.1,z),(w+.8,2.2,d+.8),GOLD,bev=.3); m.box((x,1.2+h/2,z),(w,h,d),ROUGH,bev=.9); q=random.Random(int(x*7+z)); [m.ball((x+q.uniform(-.5,.5)*(w-1),1.2+h*q.uniform(.3,1.0),z+q.uniform(-.5,.5)*(d-1)),(1.5,1.2,1.5),mix(ROUGH,FAIR,q.uniform(.1,.6)),7,4) for _ in range(max(4,int(w*d/9)))]; s.put(m); s.solid((x,4,z),(w,8,d))
def signs_(s,signs,w,h,y,z,back=6,words=None,wy=29.6,wz=37):
    m=Mesh(); board(m,w,h,y,z); [m.cyl((e*w*.36,y,z-1),(e*w*.34,y,z-back),1.0,IRON,n=6) for e in(-1,1)]; s.put(m); s.flash(signs,(0,y,z+1.5),w-2,h-1.4); s.bulbs(edge(w+2,h+2,0,y,z+1.2,3.0),.72)
    if words: s.words(words,(0,wy,wz),20,2.4)
# ================================ the towers
TOP=88.0          # how high the green is that the golfer aims at
def slide_way():
    """where a Toon slides: from the green, once around the tower and out into the square"""
    R_=49.0; P0,P1,P2=(17,-8),(51,-3),(R_*math.cos(math.radians(20)),R_*math.sin(math.radians(20))); W=[]
    for i in range(12): t=i/12.0; W.append(tuple((1-t)**2*P0[k]+2*t*(1-t)*P1[k]+t*t*P2[k] for k in(0,1)))
    n=86
    for i in range(n+1): a=math.radians(20+380*i/n); W.append((R_*math.cos(a),R_*math.sin(a)))
    a=math.radians(400); [W.append((R_*math.cos(a)-math.sin(a)*k*4,R_*math.sin(a)+math.cos(a)*k*4)) for k in range(1,9)]
    N=len(W)-1; g=[0.0]                                                                                      # level at both ends, and steeper in between
    for i in range(1,N+1): t=i/N; g.append(g[-1]+max(0.0,min(1.0,t/.12,(1-t)/.10)))
    return [(x,TOP+1.3-(TOP-.9)*g[i]/g[-1],z) for i,(x,z) in enumerate(W)]
def corner_tower(s,signs,words):
    """every office in it is a corner office: above the door each floor is turned against the one below"""
    m=Mesh(); ledge(m,64,60)
    for k in range(6):
        y=7+k*13.0
        with m.at(RY(45 if k in(2,4) else 0)): m.box((0,y+6.5,0),(44,13,44),COAT,bev=.6); block(m,(0,y+6.8,0),(45,8.6,45),WIN_,'windows',11.0); m.box((0,y+12.6,0),(47,1.5,47),GOLD); [m.cyl((a*22,y,b*22),(a*22,y+12,b*22),1.5,RIM,n=8) for a in(-1,1) for b in(-1,1)]
    m.cyl((0,84.4,0),(0,TOP-.4,0),33,DARK,n=36,capcol=ROUGH); m.ring((0,TOP-1.6,0),33,1.1,GOLD,36,6); green(m,T(0,TOP-1,0),30.5,True,(-13,-11)); door_(m,24.5); s.put(m)
    W=slide_way(); e=W[-1]; f=[(e[k]-W[-2][k]) for k in range(3)]; H.plan['slide']=[[round(v,2) for v in s.x.p(p)] for p in W+[(e[0]+f[0]*k,max(.1,e[1]*(1-k/2.0)),e[2]+f[2]*k) for k in(1,2,3,4)]]; m=Mesh(); n=9; prof=[(5.6*math.sin(math.radians(a)),5.4-5.4*math.cos(math.radians(a))) for a in [-104+208*i/n for i in range(n+1)]]; L=[]
    for i,p in enumerate(W):
        a,b=W[max(i-1,0)],W[min(i+1,len(W)-1)]; dx,dz=b[0]-a[0],b[2]-a[2]; l=math.hypot(dx,dz); sx,sz=-dz/l,dx/l; L.append([(p[0]+sx*u,p[1]+v-.25,p[2]+sz*u) for u,v in prof])
    for i in range(len(L)-1):
        for j in range(n):
            q=[L[i][j],L[i+1][j],L[i+1][j+1],L[i][j+1]]; c=(CREAM if (i//3)%2 else TAPE) if j in(0,n-1) else GOLD; m.poly(q,c); m.poly(q[::-1],mul(c,.8) if j in(0,n-1) else BRASS)
    for j in(0,n): m.tube([L[i][j] for i in range(0,len(L),2)]+[L[-1][j]],.55,RIM,6)
    s.put(m); m=Mesh()
    for i in range(16,len(W)-10,8):                                                                             # what holds it up
        x,y,z=W[i]; r=math.hypot(x,z)
        if z>abs(x)*1.1: continue                                                                               # not in front of the sign
        m.tube([(x,y-1.9,z),(x*22/r,y-5,z*22/r)],.9,IRON,7); m.ball((x,y-1.9,z),(1.5,1.2,1.5),RED,8,5)
    with m.at(T(17,TOP,-8)@RY(-84)):  # the way in looks at the middle of the green
        for e in(-1,1): m.box((e*7.6,6,0),(2.6,13,3.4),WOOD_); m.box((e*7.6,13,0),(3.6,1.4,4.4),GOLD)
        board(m,15,4.2,15.6,.2); scowl(m,T(0,21.8,0),1.25)
    s.put(m); A=Spot.__new__(Spot); A.x=s.x@T(17,TOP,-8)@RY(-84); A.turn=s.turn-84; A.big=s.big; A.flash(['SEVERANCE SLIDE','THIS WAY OUT'],(0,15.6,1.7),14,3.4)
    for i in range(2,len(W)):
        x,y,z=W[i]
        if y<15: a=W[i-1]; s.solid((x,(y+3)/2,z),(10.4,y+3,5),yaw(x-a[0],z-a[2]))
    signs_(s,signs,40,8.4,47,35,12,words,29.6,35.3); [s.solid((0,(TOP-1)/2+1,0),(52,TOP-1,52),t) for t in(0,45)]; s.solid((0,4,31.5),(26,8,18))
    H.plan['roof']=[round(v,2) for v in s.x.p((-5,TOP,3))]; s.light((0,24,40)); s.light((0,62,58),WARM,1.0,1700); s.light((0,TOP+22,14),(1,.95,.8),1.1,1500); [s.light((e*60,60,-20),(.86,.86,.9),.8,1800) for e in(-1,1)]; s.light((0,60,-62),(.86,.86,.9),.8,1700)
def ladder_tower(s,signs,words):
    """they have climbed it for years. The top step is greased."""
    m=Mesh(); ledge(m,72,60); m.box((0,64,-3),(62,114,46),COAT,bev=1.2); block(m,(0,66,-3),(34,96,47.6),WIN_,'windows',13.0); [m.sheets((a*30,64,b),(3.8,114,3.8),WHITE,'bolt',3.8) for a in(-1,1) for b in(-25,19)]
    for e in(-1,1):
        with m.at(RY(e*90)): block(m,(e*3,66,31.2),(34,96,1.6),WIN_,'windows',13.0)
    m.box((0,122,-3),(68,3.2,52),GOLD); green(m,T(0,123.6,-3)@S(1,1,.78),30,True,(14,6)); glare(m,T(-8,134,2),2.8); cap_(m,T(-8,134,2),2.8); glare(m,T(-8,134,-4)@RY(180),2.8); door_(m,20.6)
    for e in(-1,1):
        [m.cyl((e*24+f*4.6,7.4,23.4),(e*24+f*4.6,121,23.4),.8,GOLD,n=8) for f in(-1,1)]; [m.cyl((e*24-4.6,11+k*5.6,23.4),(e*24+4.6,11+k*5.6,23.4),.55,BRASS,n=6) for k in range(20)]
        m.box((e*24,113,21.4),(13,4.6,1),INK,bev=0)
    s.put(m); [s.words(t,(e*24,113,22.1),11.6,3.2,'red') for e,t in((-1,'GREASED'),(1,'SLIPPERY'))]
    for e in(-1,1): [s.move('climber','Climber',(e*24,9,25.6),0,1.0,k/3.0+(.16 if e>0 else 0)) for k in range(3)]
    signs_(s,signs,32,10,46,24,4,words,29.6,31.4); s.solid((0,64,-3),(64,128,50)); s.solid((0,4,28),(26,8,18)); s.light((0,24,42)); s.light((0,64,58),WARM,1.0,1700); s.light((0,112,54),WARM,.9,1500); s.light((0,146,20),(1,.95,.8),.9,1300); [s.light((e*56,80,0),(.86,.86,.9),.8,1900) for e in(-1,1)]; s.light((0,80,-60),(.86,.86,.9),.9,1900)
def case(m,x,w,h,d,col):
    """a briefcase that lies flat, with its handle at the front"""
    with m.at(x):
        m.box((0,h/2,0),(w,h-.8,d),col,bev=1.2); m.box((0,h/2,0),(w+.6,1.2,d+.6),GOLD,bev=0); [m.box((a*(w/2-2.4),h/2,b*(d/2-2.4)),(6,h-.2,6),mul(col,.68),bev=.6) for a in(-1,1) for b in(-1,1)]; z=d/2
        m.tube([(-6,h*.52,z),(-6,h*.52,z+3.6),(6,h*.52,z+3.6),(6,h*.52,z)],1.0,BLACK,8); [(m.box((e*w*.29,h*.52,z+.5),(5,4.4,1.2),GOLD,bev=.2),m.box((e*w*.29,h*.46,z+1.2),(1.4,1.8,.4),INK,bev=0)) for e in(-1,1)]
        for a in(90,270,180):
            with m.at(RY(a)): W=(w if a==180 else d)-15; D=(d if a==180 else w)/2; block(m,(0,h*.5,D-.3),(W,h*.56,1.4),WIN_,'windows',13.0)
def case_tower(s,signs,words):
    """nobody knows what is in them. It is sandwiches."""
    m=Mesh(); ledge(m,72,62); y=7.4; 
    for n,(w,h,d) in enumerate(((62,26,52),(56,20,48),(60,22,50),(50,18,44),(54,18,46))): case(m,T(0,y,0)@RY((0,6,-5,9,-3)[n]),w,h,d,CASES[n]); y+=h
    green(m,T(0,y+.4,0)@S(1,1,.84),25,True,(8,2)); m.slab([(-8,y-30),(-2,y-30),(-1,y-19),(-9,y-19)],23.6,24.4,CREAM); [m.box((e*20,17,26.6),(15,12,1),WIN_,'windows',bev=0) for e in(-1,1)]; door_(m,26.2); s.put(m)
    signs_(s,signs,42,9,43.5,31,8,words,29.6,37); s.solid((0,y/2,0),(63,y,53)); s.solid((0,4,33),(26,8,18)); s.light((0,24,46)); s.light((0,68,56),WARM,1.0,1700); s.light((0,y+20,24),(1,.95,.8),1.0,1300); [s.light((e*56,70,20),(.86,.86,.9),.8,1900) for e in(-1,1)]; s.light((0,70,-60),(.86,.86,.9),.8,1900)
def parachute_tower(s,signs,words):
    """for when it all goes wrong, and it is never the boss who lands hard"""
    m=Mesh(); ledge(m,66,58); m.box((0,20,-1),(54,26,46),DEEP); m.box((0,34.4,-1),(57,3,49),GOLD); m.box((0,68,-3),(46,66,40),COAT,bev=1.0); block(m,(0,68,-3),(38,54,41.6),WIN_,'windows',13.0); [m.sheets((a*22,68,b),(3.4,66,3.4),WHITE,'bolt',3.4) for a in(-1,1) for b in(-22,16)]
    for e in(-1,1):
        with m.at(RY(e*90)): block(m,(e*3,68,23.2),(30,54,1.6),WIN_,'windows',13.0)
    m.box((0,102,-3),(52,3,46),GOLD); green(m,T(0,103.4,-3)@S(1,1,.88),23,True,(-11,5)); door_(m,22.4); [block(m,(e*20,20,22.3),(11,16,1),WIN_,'windows',13.0) for e in(-1,1)]; s.put(m); s.move('chute','Chute',(4,128,-3),0,1.0,0.0)
    signs_(s,signs,44,9,43.5,26,8,words,29.6,33.2); s.solid((0,52,-2),(56,104,48)); s.solid((0,4,29),(26,8,18)); s.light((0,24,44)); s.light((0,70,54),WARM,1.0,1600); s.light((0,128,46),(1,.95,.8),1.1,1900); [s.light((e*52,80,10),(.86,.86,.9),.8,1800) for e in(-1,1)]; s.light((0,80,-56),(.86,.86,.9),.8,1800)
# ================================ the shops
def ell(m,x,y,s,z0,z1,col,side=None,k=.34):
    """a corner: two bars, since a flat outline has to be convex"""
    m.slab([(x,y),(x+s,y),(x+s,y+s*k),(x,y+s*k)],z0,z1,col,side or mul(col,.7)); m.slab([(x,y+s*k),(x+s*k,y+s*k),(x+s*k,y+s),(x,y+s)],z0,z1,col,side or mul(col,.7))
def base_(m,y,w=32,d=18): m.box((0,y+1,-13),(w,2,d),DARK); m.box((0,y+2.1,-13),(w-2,.6,d-2),GOLD)
def shirt(m,x,s,col):
    with m.at(x@S(s)): m.slab([(-3.4,0),(3.4,0),(3.4,5.6),(5.6,4.2),(6.8,6.4),(3.0,9.4),(1.2,9.6),(0,8.6),(-1.2,9.6),(-3.0,9.4),(-6.8,6.4),(-5.6,4.2),(-3.4,5.6)],-.7,.7,col,mul(col,.75)); necktie(m,T(0,8.6,.8),6.4)
def t_shirt(m,y): base_(m,y); m.cyl((0,y+2,-13),(0,y+30,-13),.8,IRON,n=8); m.tube([(-9,y+25,-13),(0,y+28.4,-13),(9,y+25,-13)],.7,WOOD_,7); shirt(m,T(0,y+3.6,-13)@S(1,1,3),2.35,BALL); scowl(m,T(7.2,y+17.6,-9),.7)
def t_bag(m,y):
    base_(m,y)
    with m.at(T(0,y+2,-13)@RZ(-9)):
        m.lathe([(6.4,0),(6.8,1.4),(5.6,2.2),(5.6,15),(6.9,18),(6.9,19.6),(5.9,19.6)],LEATHER,22); [m.ring((0,k,0),6.0+q,.55,GOLD,22,5) for k,q in((2,.3),(10,-.2),(18.6,.9))]; m.cyl((0,19,0),(0,19.2,0),5.9,INK,n=20); m.box((0,7.2,5.4),(7,7,3),mul(LEATHER,.8)); m.tube([(5.6,4,0),(10,10,0),(6.4,16,0)],.8,BLACK,7); scowl(m,T(0,13.6,4.4),1.0)
        for i,(a,b) in enumerate(((-3,-2),(3,-2),(0,2.4))): club(m,T(a,19,b)@RZ(180+(-12,13,2)[i]),15,.8,i!=2)
def t_mug(m,y):
    base_(m,y)
    with m.at(T(0,y+2.4,-13)): m.lathe([(7.4,0),(8.4,1.6),(8.4,16),(8.9,17.2),(7.6,17.2)],TAPE,26); m.ring((0,2.6,0),8.5,.5,GOLD,26,5); m.cyl((0,15.4,0),(0,15.6,0),7.7,hexc('5a3724'),n=24); m.tube([(8.2,13,0),(13,12.4,0),(13.6,7,0),(8.2,4,0)],1.4,TAPE,9); scowl(m,T(0,8.4,7.0),1.5); [m.tube([(x,16.6,0),(x+1.8,20,0),(x-1.0,23.6,0),(x+1.0,27,0)],[.7,.9,.7,.15],mix(WHITE,STEEL,.35),7) for x in(-3.6,0,3.6)]
def t_yes(m,y): base_(m,y); m.cyl((0,y+2,-13),(0,y+5,-13),7,OAK,n=22,capcol=WOOD_); [m.ring((0,y+5.6+k*1.3,-13),2.2,.5,RIM,16,5) for k in range(5)]
def t_corner(m,y):
    base_(m,y)
    with m.at(T(0,y+2.4,-13)): ell(m,-12,0,25,-3.4,3.4,GOLD,BRASS); ell(m,-10.6,1.4,22.2,3.4,3.9,CREAM,None,.255); scowl(m,T(-7.4,4.4,3.4),1.0); [m.box((-6.8,10+k*3,4.1),(2.2,.5,.3),INK,bev=0) for k in range(5)]; [m.box((-2+k*3,5.2,4.1),(.5,2.2,.3),INK,bev=0) for k in range(5)]
def t_hands(m,y):
    base_(m,y)
    with m.at(T(0,y+13,-13)):
        for e in(-1,1):
            m.cyl((e*15,-3.4,0),(e*9.4,-.6,0),4.6,NIGHT,n=16); m.cyl((e*10,-.9,0),(e*7.6,.2,0),4.8,WHITE,n=16); m.ball((e*3.6,1.2,e*1.0),(5.4,3.5,3.0),GOLD,14,8); [m.tube([(e*.6,2.6-k*1.7,e*2.2),(-e*3.8,2.2-k*1.7,e*3.0),(-e*6.4,.8-k*1.5,e*2.0)],[1.1,1.0,.8],mix(GOLD,WHITE,.15),8) for k in range(3)]; m.tube([(e*3.6,3.6,0),(e*.6,6.4,0)],[1.5,1.1],GOLD,8)
        m.cyl((0,-11,0),(0,-2,0),2.2,IRON,n=10); [m.tube([(x,6.5,0),(x*1.5,11,0)],.5,RED,6) for x in(-6,0,6)]
def g_shirts(m): m.tube([(-9,8.8,0),(9,8.8,0)],.22,INK,5); [shirt(m,T(x,2.0,.2),.66,c) for x,c in zip((-6.2,.0,6.2),(FAIR,CREAM,ROSE))]
def g_clubs(m): [club(m,T(-7+i*2.9,8.6,.2),8.2,.34,i%2==0) for i in range(6)]
def g_mugs(m): [(m.cyl((x,y,.2),(x,y+2.6,.2),1.25,c,n=14,capcol=hexc('5a3724')),m.ring((x+1.5,y+1.3,.2),.75,.24,c,10,5,'z')) for x,y,c in((-7,0,TAPE),(-2.4,0,CREAM),(2.2,0,COAT),(6.8,0,ROSE),(-4.6,5,CREAM),(0,5,TAPE),(4.6,5,GOLD))]; m.box((0,4.4,0),(17,.5,3),WOOD_)
def g_yes(m): [(m.cyl((x,0,0),(x,1.0,0),1.5,OAK,n=12),m.cyl((x,1,0),(x,2.6,0),.4,RIM,n=6),scowl(m,T(x,4.3,-.2),.72)) for x in(-6.4,0,6.4)]
def g_corner(m): [ell(m,x-2.2,0,4.4,-.5,.5,c) for x,c in zip((-6.4,0,6.4),(GOLD,STEEL,TAPE))]; [ell(m,x-1.5,6.0,3.0,-.4,.4,c) for x,c in((-3.4,COAT),(3.0,GOLD))]; m.box((0,5.7,0),(15,.5,2.6),WOOD_)
def g_hands(m): [(m.cyl((x,0,0),(x,2.4,0),1.1,NIGHT,n=10),m.ball((x,4.0,0),(1.5,1.8,.9),GOLD,10,6),[m.cyl((x-1.0+k*.7,4.8,0),(x-1.2+k*.8,7.2,0),.34,GOLD,n=6) for k in range(4)],m.cyl((x+1.2,3.8,0),(x+2.3,5.2,0),.4,GOLD,n=6)) for x in(-6.2,0,6.2)]
# ================================ the clubhouse
PX=(-64,-41,-18,18,41,64)
def clubhouse(s):
    m=Mesh(); m.sheets((0,1.7,-33),(168,3.4,88),WHITE,'rust',8.0); m.box((0,39,-47),(140,72,48),CREAM,bev=1.2); m.box((0,10,-22.8),(141,13,1.6),COAT); m.box((0,17,-22.6),(142,1.6,2.4),GOLD)
    for e in(-1,1):
        for x in(30,54): block(m,(e*x,42,-22.8),(17,40,1.8),WIN_,'windows',13.0); m.box((e*x,21,-22),(20,2,2.8),GOLD); m.box((e*x,63,-22),(20,2,2.8),GOLD); [m.box((e*x+f*11.6,42,-22.4),(4.6,42,1.4),ROOF_,bev=.3) for f in(-1,1)]
        with m.at(RY(e*90)): block(m,(e*47,42,69.6),(36,44,1.8),WIN_,'windows',13.0)
        block(m,(e*42,42,-71.4),(40,44,1.6),WIN_,'windows',13.0); [m.box((e*42,y,-71.6),(43,2.2,3),GOLD) for y in(19,65)]
        # a tower at each end
        m.box((e*76,52,-46),(24,98,26),COAT,bev=.8); block(m,(e*76,60,-46),(15,64,27.6),WIN_,'windows',13.0); m.box((e*76,102,-46),(29,3,31),GOLD)
        with m.at(T(e*76,103,-46)@RY(45)): m.lathe([(20.5,0),(19,2),(.6,32)],ROOF_,4,'plain',0,0,False); 
        m.cyl((e*76,134,-46),(e*76,150,-46),.5,CREAM,n=7); golfball(m,(e*76,136,-46),2.6,20); m.slab([(e*76,150),(e*76,142),(e*76+12,146)],-46.3,-45.7,TAPE)
        with m.at(RY(e*90)): block(m,(e*46,60,87.6),(15,64,1.4),WIN_,'windows',13.0)
    suitdoor(m,T(0,3.4,-22.4),27,40,NIGHT); m.box((0,47,-21),(33,3.4,5),GOLD); glare(m,T(0,55.5,-21.6),2.0); cap_(m,T(0,55.5,-21.6),2.0)
    for e in(-1,1): m.cyl((e*16.4,3.4,-20),(e*16.4,46,-20),1.7,BRASS,n=12)
    for x in PX: m.cyl((x,3.4,-4),(x,5.4,-4),6.4,GOLD,n=24,capcol=BRASS); tee(m,T(x,5.2,-4),50,8.6,(WOOD_,TAPE)[PX.index(x)%2]); golfball(m,(x,62.4,-4),8.2,60); m.cyl((x,69.6,-4),(x,76,-4),5.4,GOLD,n=20); s.solid((x,36,-4),(11,66,11))
    m.box((0,81,-34),(152,11,78),DEEP); m.box((0,87.4,-34),(158,2.4,84),GOLD); m.box((0,75.8,-34),(156,1.8,82),GOLD)
    with m.at(RY(90)): m.slab([(-8,88.6),(76,88.6),(58,118),(10,118)],-74,74,mul(ROOF_,.9),ROOF_)
    for k in range(5): f=(k+.5)/5; y=88.6+29.4*f; [m.box((0,y,z),(148.6,1.0,1.0),mul(ROOF_,.72),bev=0) for z in(8-18*f+.3,-76+18*f-.3)]
    m.box((0,118.4,-34),(150,2.2,50),GOLD)
    m.slab([(-34,88.6),(34,88.6),(0,114)],-8,11,CREAM,ROOF_); [m.tube([(e*36,88.6,11.4),(0,115.4,11.4)],1.8,GOLD,8) for e in(-1,1)]; [club(m,T(e*15,112,13.6)@RZ(e*40)@S(e,1,1),29,1.0) for e in(-1,1)]; glare(m,T(0,97.4,13.6),2.1); cap_(m,T(0,97.4,13.6),2.1)
    tee(m,T(0,119,-34),17,15,GOLD); golfball(m,(0,149,-34),16,120); [glare(m,T(0,149,-34+f*12.6)@RY(0 if f>0 else 180),3.6) for f in(1,-1)]
    for k in range(9): a=2*PI*k/9; m.cyl((8.6*math.sin(a),162,-34+8.6*math.cos(a)),(11*math.sin(a),172,-34+11*math.cos(a)),2.2,GOLD,r2=.3,n=7); m.ball((11*math.sin(a),172,-34+11*math.cos(a)),(1.1,1.1,1.1),RED,7,4)
    m.ring((0,162,-34),8.8,1.6,GOLD,26,7)
    with m.at(RY(180)): m.box((0,40,71.4),(22,34,1.6),OAK); necktie(m,T(0,38,73),19); glare(m,T(0,47,72),3.0); cap_(m,T(0,47,72),3.0)
    steps(m,s,120,17); s.put(m)
    m=Mesh(); board(m,88,8.4,81.4,6.4); s.put(m); s.words('THE KEEP OUT CLUB',(0,81.4,7.9),84,6.4); s.bulbs(edge(90.6,11,0,81.4,7.6,3.0),.75)
    m=Mesh(); m.sheets((29.5,8.2,8),(5.4,11.6,4.4),WHITE,'bolt',2.7); m.box((29.5,9.2,10.4),(4.4,8,.6),COAT); m.box((29.5,7.6,10.8),(3.2,.6,.4),INK,bev=0); m.ball((29.5,11.6,10.8),(1,1,.5),RED,10,6); m.box((29.5,14.4,8),(6,1.2,5),GOLD); [beacon(m,(e*80,3.4,6),2.6) for e in(-1,1)]; s.put(m)
    [s.move('guard','Guard',(e*17.5,4.0,-14.5-e*1.4),0,1.0,e) for e in(-1,1)]
    s.solid((0,60,-47),(142,120,50)); s.solid((0,60,-46),(178,120,28)); s.solid((0,1.7,-10),(168,3.4,42)); s.solid((0,1.7,14),(120,3.4,7)); s.slope((0,3.4,17),(0,0,25.5),120); s.solid((29.5,8,8.6),(5.8,14,6.6)); p=s.x.p((29.5,12.4,10.8)); H.plan['reader']=[round(v,2) for v in p]
    s.light((0,20,18),WARM,1.0,900); [s.light((e*46,22,20),WARM,.9,800) for e in(-1,1)]; s.light((0,70,44),(1,.92,.74),1.0,2000); [s.light((e*56,92,44),(1,.94,.84),.9,2200) for e in(-1,1)]; s.light((0,150,26),(1,.95,.86),1.1,2400); [s.light((e*116,80,-30),(.9,.88,.86),.9,2400) for e in(-1,1)]; s.light((0,66,-116),(.9,.88,.86),.9,2600); s.light((0,40,-14),WARM,.6,500)
# ================================ the golfer. He swings by the clock of the server, so he hits at the same moment for everybody
AIM,REACH_,HUB=-44.4,30.0,48.0
def golfer(s):
    m=Mesh(); D=mul(COAT,.8)
    for e in(-1,1):
        m.box((e*9,2.2,2),(8,3.4,15),BALL,bev=.8); m.box((e*9,.8,2),(8.8,1.4,16),OAK,bev=.3); m.box((e*9,3.6,6.6),(5,1.6,3),OAK,bev=.3); m.cyl((e*9,3,-1),(e*9,16,-1),3.2,CREAM,n=14); [plate(m,[(e*9-1.7,y),(e*9,y-2.4),(e*9+1.7,y),(e*9,y+2.4)],2.0,2.5,TAPE) for y in(6.6,12)]
        m.ball((e*9,20.4,-.6),(6.8,8.2,6.6),TAN,16,9); m.ring((e*9,14.6,-.8),4.0,.9,OAK,16,6)
    m.lathe([(12.5,24),(14,29),(13,34)],TAN,24,'plain',0,0.0,True,(0,360),None,(1,.74)); m.lathe([(13.4,33),(13.4,35.4)],OAK,24,'plain',0,0.0,True,(0,360),None,(1,.76)); m.box((0,34.2,10.2),(5,3.6,1),GOLD)
    m.lathe([(13.6,35),(16,43),(16.6,52),(13,59),(6,62.5),(4.4,66)],COAT,26,'plain',0,0.0,True,(0,360),None,(1,.72))
    for i in range(5):
        for j in range(2): x=-10+i*5; y=39.6+j*6+(i%2)*3; plate(m,[(x-2.3,y),(x,y-3),(x+2.3,y),(x,y+3)],10.6-abs(x)*.34,11.6-abs(x)*.34,(CREAM,TAPE,ROOF_)[(i+j)%3])
    m.cyl((0,HUB,7),(0,HUB,12),7.4,DARK,n=26,capcol=STEEL); m.ring((0,HUB,12),7.0,.7,GOLD,26,6,'z'); m.slab([(-4.6,64),(4.6,64),(3,58.6),(0,60.6),(-3,58.6)],6.4,8.6,WHITE)
    with m.at(RY(180)): [plate(m,[(x-3,y),(x,y-4),(x+3,y),(x,y+4)],10.4-abs(x)*.3,11.6-abs(x)*.3,(CREAM,TAPE)[(i+j)%2]) for i,x in enumerate((-8,0,8)) for j,y in enumerate((42,51))]; gear(m,(0,57,8.6),4.6,BRASS,12,1.4)
    s.put(m); s.move('head','GolfHead',(0,72,2)); s.move('swing','Swing',(0,HUB,13.4)); s.solid((0,30,0),(30,60,18))
    m=Mesh(); m.cyl((0,0,REACH_),(0,.5,REACH_),8.4,TAPE,n=32,capcol=TAPE); m.cyl((0,.5,REACH_),(0,.56,REACH_),7.2,CREAM,n=32); m.cyl((0,.56,REACH_),(0,.62,REACH_),5.4,TAPE,n=32); m.cyl((0,.62,REACH_),(0,.68,REACH_),3.2,CREAM,n=24); s.put(m); s.move('ball','Ball',(0,4.4,REACH_)); H.plan['tee']=[round(v,2) for v in s.x.p((0,.3,REACH_))]; H.plan['swing_tilt']=round(math.degrees(math.atan2(REACH_-13.4,HUB-3.0)),2)
    s.light((0,26,34),WARM,1.0,900); s.light((0,60,40),(1,.94,.8),1.1,1500); s.light((-26,40,-26),WARM,.8,1100); s.light((26,40,-26),WARM,.8,1100)
# ================================ the boss who fires everybody
def boss(s):
    m=Mesh(); ledge(m,84,44,5,-10); m.box((0,16.4,3),(64,23,15),OAK,bev=.8); m.box((0,28.8,3),(69,2.6,20),WOOD_); m.box((0,30.2,3),(66,.8,17),ROOF_)
    for e in(-1,1): m.box((e*21,16.4,10.7),(18,19,.8),WOOD_); [m.box((e*21,11+k*9.6,11.2),(15.6,7.6,.4),mul(OAK,1.15),bev=0) for k in(0,1)]; [m.ball((e*21,11+k*9.6,12),(1.2,1.2,.9),GOLD,9,5) for k in(0,1)]; m.sheets((e*39,26,-6),(6.6,44,9),WHITE,'rust',6.6); m.box((e*39,48.8,-6),(9,2.2,11),GOLD); beacon(m,(e*39,49.8,-6),2.4)
    m.box((0,12,10.8),(18,16,1.2),GOLD); m.box((0,12,11.3),(15.4,13.4,.6),INK,bev=0)                                                                  # the boot comes out of here
    m.box((0,24.6,12),(34,5.2,1.4),GOLD); m.box((0,24.6,12.7),(32,4,.6),INK,bev=0)
    with m.at(T(-24,30.6,5)): m.cyl((0,0,0),(0,6.4,0),3.2,CREAM,n=16,capcol=hexc('5a3724')); m.ring((3.9,3.2,0),1.8,.6,CREAM,12,6,'z'); scowl(m,T(0,3.2,2.6),.55)
    with m.at(T(24,30.6,4)): m.box((0,1.2,0),(9,2.4,7),TAPE,bev=.5); m.tube([(-4.6,4.6,0),(-3,5.4,0),(3,5.4,0),(4.6,4.6,0)],1.1,TAPE,8); [m.ball((e*4.6,4,0),(1.9,1.6,1.9),TAPE,9,5) for e in(-1,1)]; m.cyl((0,2.4,1),(0,2.9,1),2.0,CREAM,n=14)
    for k in range(5): m.box((13+k*.3,31+k*.7,6-k*.2),(8,.6,6),CREAM if k%2 else TAN,bev=0)
    s.put(m); s.words('A. BIGSHOT, BOSS',(0,24.6,13.2),29,2.8); s.move('chair','Chair',(0,22,-16)); s.move('boot','Boot',(0,4.6,-12)); A=Spot.__new__(Spot); A.x=s.x@T(0,54,-26); A.turn=s.turn; A.big=s.big; billboard(A,['NOW FIRING','NEXT VICTIM, PLEASE','EXIT INTERVIEWS'],64,9,34); m=Mesh(); [m.cyl((e*21.8,5,-28),(e*21.8,62,-28),1.3,IRON,n=8) for e in(-1,1)]; s.put(m)
    m=Mesh(); m.box((0,.25,60),(15,.5,15),LEATHER,bev=0); m.box((0,.55,60),(12.6,.12,12.6),CREAM,bev=0); m.box((0,.65,60),(11.4,.12,11.4),LEATHER,bev=0); [m.box((e*2,.72,59.6),(2.6,.1,6),GOLD,bev=0) for e in(-1,1)]; s.put(m); s.solid((0,34,-9),(88,68,44)) 
    p,q,r=s.x.p((0,.3,60)),s.x.p((0,.2,106)),s.x.p((30,50,-4)); H.plan['fired']=[round(v,2) for v in p+q+r]; s.light((0,24,34),WARM,1.0,900); s.light((0,56,22),WARM,1.1,1300); s.light((0,16,66),WARM,.8,420); s.light((0,92,0),WARM,.7,900)
# ================================ laying it out
def patch(x,z,rx,rz,c,y=.14,rim=None,key='square',n=30,c2=None,r0=0.0,mat='plain'):
    """a round piece of ground. The edge wobbles a little when it has a rim."""
    A=Spot(x,z); w=lambda a:1+(.07*math.sin(3*a+x)+.05*math.sin(5*a+z) if rim else 0)
    for i in range(n):
        a,b=2*PI*i/n,2*PI*(i+1)/n
        if rim: city_base.floor_(key,[A.x.p((rx*q*w(t)*math.sin(t),y-.02,rz*q*w(t)*math.cos(t))) for q,t in((.9,a),(1.1,a),(1.1,b),(.9,b))],rim,mat)
        V=[A.x.p((rx*q*w(t)*math.sin(t),y,rz*q*w(t)*math.cos(t))) for q,t in((r0,a),(1,a),(1,b),(r0,b))]; city_base.floor_(key,V[1:] if r0==0 else V,c2 if c2 and i%2 else c,mat)
def pond(s):
    patch(-188,-30,34,28,WATER_,.16,mix(SAND,GOLD,.25)); patch(-188,-30,24,19,mix(WATER_,DEEP,.18),.19)
    m=Mesh(); tee(m,T(0,0,0),9,8,GOLD); golfball(m,(0,14.6,0),6.6,40); glare(m,T(0,15,3.6),1.7); s.put(m); s.solid((0,10,0),(9,20,9)); s.light((0,20,18),WARM,1.0,800)
    for k in range(3): s.move('fin','Fin',(0,0,0),0,1.0,k*2.1)
    m=Mesh(); q=random.Random(5)
    for k in range(16): a=2*PI*k/16+.1; m.ball((37.5*math.cos(a),.7,31*math.sin(a)),(q.uniform(2,3.4),q.uniform(1.0,1.9),q.uniform(1.8,3)),mix(STEEL,CREAM,q.uniform(.1,.5)),8,5)
    s.put(m)
def signal(s):
    m=Mesh()
    for e in(-1,1): tee(m,T(e*27.4,0,0),34,9,(WOOD_,TAPE)[e>0]); golfball(m,(e*27.4,40.4,0),7.4,54); s.solid((e*27.4,20,0),(7,40,7)); m.box((e*27.4,.8,0),(8,1.6,8),DARK)
    m.box((0,31.6,0),(50,2.6,3),IRON); board(m,46,8,25.4,.6)
    with m.at(RY(180)): board(m,46,8,25.4,.6)
    s.put(m); s.flash(['FORE!','FIVE!','SIX O\'CLOCK MEETING!'],(0,25.4,2.1),44,6.6); s.flash(['FORE!','WORK HARDER','GOLF LATER'],(0,25.4,-2.1),44,6.6,'amber',180); s.bulbs(edge(48.4,10.4,0,25.4,1.8,3.0),.7); s.light((0,18,0),WARM,.9,500); s.light((0,40,24),WARM,.8,700)
SHOPS=((-44,135,90,'TEE SHIRTS','ALL SIZES: BOSS',hexc('5d8f5a'),t_shirt,g_shirts,['TEES','TEE\nHEE']),(-44,177,90,'FORE SALE','PRICES TO DRIVE YOU OFF',hexc('a8703c'),t_bag,g_clubs,['CLUBS','JOIN\nNONE']),
    (44,135,-90,'THE DAILY GRIND','GROUNDS FOR FIRING',hexc('7a4a34'),t_mug,g_mugs,['HOT','TOO\nHOT']),(44,177,-90,'YES MEN','THEY AGREE WITH YOU',hexc('4f79a8'),t_yes,g_yes,['YES','YES\nBOSS']),
    (-164,74,90,'CORNER STORE','WE ONLY SELL CORNERS',hexc('a8404e'),t_corner,g_corner,['CUT','A\nCORNER']),(164,74,-90,'GOLDEN SHAKES','ONE FIRM HANDSHAKE',hexc('8a5f9c'),t_hands,g_hands,['DEAL','NO\nDEAL']))
def lay():
    corner_tower(Spot(-172,-130,42),['ALL CORNER OFFICES','48 CORNERS, NO EXIT'],'CORNERED')
    G_=Spot(10,6,AIM); golfer(G_); clubhouse(Spot(0,-112)); signal(Spot(0,104)); pond(Spot(-188,-30,60))
    for x,z,t,name,line,coat,top,goods,signs in SHOPS:
        A=Spot(x,z,t); shop(A,name,line,coat,top,goods,signs)
        if top is t_yes: A.move('nod','Nod',(0,36.4+18.6,-13),0,1.0)
    case_tower(Spot(-142,152,140),['THE CASE IS\nCLOSED','LUNCH IS\nINSIDE'],'CARRY ON'); parachute_tower(Spot(142,152,-140),['GOLDEN PARACHUTES','BOSSES ONLY'],'JUMP HERE')
    ladder_tower(Spot(172,-134,-42,1.04),['THE CORPORATE\nLADDER','WATCH YOUR\nSTEP'],'GOING UP'); parachute_tower(Spot(-222,40,90,.74),['SOFT LANDINGS','HARD FEELINGS'],'BAIL OUT'); case_tower(Spot(218,20,-90,.74),['BAGGAGE CLAIM','WE CLAIM IT ALL'],'PACK UP')
    boss(Spot(198,-44,-90))
    G=mix((232,226,214),COAT,.20); street(-240,240,-198,195,G,'pave',.05)
    for x0,x1,z0,z1 in((-22,22,80,206),(-22,22,-84,-45),(-150,-83,2,32),(83,150,2,32)): street(x0,x1,z0,z1,ROAD,'grey',.12)
    for e in(-1,1):
        for z0,z1 in((80,206),(-84,-45)): street(e*22.7-.7,e*22.7+.7,z0,z1,GOLD,'plain',.16)
        for z in(2,32): street(min(e*83,e*150),max(e*83,e*150),z-.6,z+.6,GOLD,'plain',.16)
        for k in range(5): street(min(e*86,e*96),max(e*86,e*96),4.4+k*5.6,7.4+k*5.6,CREAM,'plain',.17)
        for k in range(4): street(min(e*(101+k*12),e*(107+k*12)),max(e*(101+k*12),e*(107+k*12)),16.4,17.6,GOLD,'plain',.17)
    for z0,z1 in((84,94),(-58,-48)): [street(-19+k*7,-15+k*7,z0,z1,CREAM,'plain',.17) for k in range(6)]
    [street(-.7,.7,99+i*12,106+i*12,GOLD,'plain',.17) for i in range(9)]; [street(-.7,.7,-80+i*12,-73+i*12,GOLD,'plain',.17) for i in range(2)]
    # the course: a green in the middle, a path for the carts around it, and sand to land in
    patch(0,17,66,46,FAIR,.15,None,'square',36,FAIR2); patch(0,17,82,61,ROUGH,.13,None,'square',36,None,.78); patch(0,17,80,59.5,TAN,.18,None,'square',48,mul(TAN,.94),.846)
    patch(96,-44,19,15,SAND,.17,FAIR2); patch(-104,-22,15,11,SAND,.17,FAIR2); patch(-40,24,11,7,SAND,.20,ROUGH); patch(44,34,9,6,SAND,.20,ROUGH)
    H.plan['carts']=[[round(v,3) for v in Spot(0,17).x.p((0,.2,0))]+[inward(ANGLE),74.0,54.6]]; [Spot(0,0).move('cart','Cart',(0,0,0),0,1.0,k*PI) for k in(0,1)]
    m=Mesh(); pin(m,T(-46,.2,8),30); pin(m,T(38,.2,46),26); Q=Spot(0,0); Q.put(m)
    for e in(-1,1): hedge(Q,e*29,-66,4,26); hedge(Q,e*126,-64,24,4) if e<0 else None; hedge(Q,e*128,62,26,4)
    for x,z in[(e*28,z) for e in(-1,1) for z in(156,118,84)]+[(e*94,z) for e in(-1,1) for z in(-8,56)]+[(e*124,z) for e in(-1,1) for z in(-4,38)]+[(e*40,-62) for e in(-1,1)]+[(e*150,104) for e in(-1,1)]:
        q=Spot(x,z); p=q.x.p((0,0,0)); q.light((0,11,0),WARM,.95,260); bit('Lamp',p[0],p[2],inward(ANGLE),1.0); q.solid((0,6,0),(2.6,12,2.6))
    for x,z in((112,-84),(-94,92),(94,92),(-76,-60),(74,-64),(-218,104),(218,104),(134,-90),(-214,-72)): p=Spot(x,z).x.p((0,0,0)); bit('Tree',p[0],p[2],x*3,1.1); Spot(x,z).solid((0,8,0),(9,16,9))
    for x,z,t,w in((-29,166,60,'TEE TIME:\nALL THE TIME'),(29,148,-60,'COMPLAINTS?\nFILE THEM\nIN THE POND'),(-29,124,50,'ASK ABOUT\nOUR NEW\nOVERTIME'),(30,170,-50,'FREE LUNCH\n$40'),(-36,90,24,'STAND ON\nTHE TARGET.\nTRUST US.'),(-52,-72,20,'NO MEMBERS\nNO GUESTS\nNO YOU'),(-146,-8,40,'WATER HAZARD\nTHE SHARKS\nWORK HERE'),(140,-16,-60,'GET FIRED\nHERE. NO\nWAITING.'),(52,-76,-20,'PLEASE KEEP\nOFF THE\nEVERYTHING')): easel(Spot(x,z,t,1.15),w)
finish(lay)
# ================================ what moves, each on its own
m=Mesh(); glare(m,X(),3.4); cap_(m,X(),3.4); m.ring((0,-8.2,-.6),3.6,1.0,GOLD,18,6); bit_('GolfHead',m)
L_=math.hypot(REACH_-13.4,HUB-3.0)
m=Mesh(); m.cyl((0,0,-2.4),(0,0,2.0),6.0,BRASS,n=24,capcol=GOLD); leaf_gear(m,(0,0,2.2),4.2,RIM,.9,10)
for e in(-1,1): m.tube([(e*4,-1,0),(e*10.5,-8,1.6),(e*9,-15,2.4),(e*1.4,-22.5,.4)],[4.2,4.2,3.6,2.8],CREAM,12); m.ring((e*3.2,-20.4,.9),3.0,.7,TAPE,14,5); m.ball((e*.8,-23-e*1.2,0),(3.0,2.4,3.0),STEEL,11,6)
club(m,T(0,-19,0)@S(-1,1,1),L_-19,1.15); bit_('Swing',m)
m=Mesh(); golfball(m,(0,0,0),3.6,44); scowl(m,T(0,.2,2.2),.62); bit_('Ball',m)
m=Mesh(); club(m,T(0,46,0)@S(1,1,1),45,1.25); m.ball((0,46.6,0),(2.2,2.2,2.2),RED,10,6); bit_('Guard',m)
m=Mesh(); m.lathe([(3.4,0),(4.2,4),(3.8,8),(1.6,9.4)],NIGHT,14); necktie(m,T(0,8.6,3.6),7); scowl(m,T(0,12.2,0),1.15); [(m.tube([(e*3.6,7.4,0),(e*5.4,10.6,-1),(e*4.4,15,-1.8)],[1.2,1.1,.9],NIGHT,8),m.ball((e*4.4,15.4,-1.8),(1.1,1.1,1.1),STEEL,8,5),m.box((e*1.8,-1.2,0),(2.2,3,3.4),BLACK,bev=.3)) for e in(-1,1)]; bit_('Climber',m)
m=Mesh(); GC=lambda i,j:GOLD if j//3%2 else CREAM
m.lathe([(30,20),(28.6,28),(23,37),(13,43.4),(0,45.6)],GC,36); m.lathe([(0,44.6),(13,42.4),(22.4,36),(28,27.6),(30,20)],lambda i,j:BRASS if j//3%2 else DIM,36); m.ring((0,20,0),30,.7,GOLD,36,5)
for k in range(8): a=2*PI*k/8; m.cyl((29.6*math.sin(a),20,29.6*math.cos(a)),(2.6*math.sin(a),0,2.0*math.cos(a)),.28,INK,n=5)
m.lathe([(3.6,-12),(4.6,-7),(4.0,-2),(1.8,-.6)],NIGHT,14); necktie(m,T(0,-1.6,4.0),8); scowl(m,T(0,2.8,.2),1.35); [(m.tube([(e*3.8,-2.4,0),(e*6.8,-5,1),(e*7.4,-9,2)],1.2,NIGHT,8),m.ball((e*7.6,-12,2.2),(3.0,3.2,3.0),TAN,11,6),m.ring((e*7.6,-9.2,2.2),1.2,.4,GOLD,10,5),m.box((e*1.9,-13.6,0),(2.4,3.4,4),BLACK,bev=.3)) for e in(-1,1)]; bit_('Chute',m)
m=Mesh(); m.cyl((0,-15,0),(0,0,0),2.0,IRON,n=10); m.box((0,1,0),(22,4,18),LEATHER,bev=1.2); m.box((0,1,0),(22.6,1.0,18.6),GOLD,bev=.2)                 # his chair, and he sits in it looking at +Z
m.slab([(-12,2),(12,2),(13.4,26),(10,36),(0,39.6),(-10,36),(-13.4,26)],-10.4,-6.2,LEATHER,mul(LEATHER,.72)); [m.ball((x,y,-10.5),(.9,.9,.6),GOLD,8,4) for x,y in((-6.6,10),(0,10),(6.6,10),(-6.6,18),(0,18),(6.6,18),(-5,26),(5,26))]
with m.at(RY(180)): plate(m,[(-7,29),(7,29),(5.4,35),(-5.4,35)],10.6,11.4,GOLD); [m.box((-3.6+k*3.6,32,11.6),(2,2.6,.3),INK,bev=0) for k in range(3)]
[m.tube([(e*12,8,-7),(e*13.4,11,0),(e*12.6,10,8)],1.9,LEATHER,9) for e in(-1,1)]; m.lathe([(10,3),(10.6,11),(9.4,19),(4,23)],NIGHT,22,'plain',0,0.0,True,(0,360),None,(1,.7)); m.slab([(-3.8,22.6),(3.8,22.6),(2.4,17),(0,19),(-2.4,17)],4.6,6.8,WHITE); necktie(m,T(0,20.4,6.6),12); glare(m,T(0,31,1),2.7)
[m.cyl((e*4.6,35.6,3.6),(e*1.6,37.4,3.6),.9,BLACK,n=7) for e in(-1,1)]; [(m.tube([(e*9,18,0),(e*12.4,12.6,5),(e*6.4,11,9.4)],[3.2,2.9,2.3],NIGHT,10),m.ball((e*5.4,11,10),(2.2,2.0,2.2),STEEL,10,6)) for e in(-1,1)]; golfball(m,(0,12.4,11),2.8,26); bit_('Chair',m)
m=Mesh(); m.box((0,1.2,6),(8.6,2.4,21),BLACK,bev=.4); m.box((0,1.0,-3.6),(8.6,3.4,5),BLACK,bev=.4); m.ball((0,4.2,11),(4.6,3.9,6.6),OAK,16,9); m.ball((0,4.6,2),(4.5,4.3,7.4),OAK,16,9); m.cyl((0,4,-2),(0,12.6,-3),4.3,OAK,r2=4.9,n=18); m.ring((0,12.4,-3),4.9,.8,GOLD,18,6); [m.tube([(-2.4,7.6+k*1.3,6.6-k*2),(2.4,7.6+k*1.3,6.6-k*2)],.35,CREAM,5) for k in range(3)]; [m.ring((0,6.4,-6-k*2.6),3.6,.7,RIM if k%2 else STEEL,16,6,'z') for k in range(19)]; bit_('Boot',m)
m=Mesh(); m.slab([(-4.4,0),(4.4,0),(1.6,4.4),(-2.2,7.4)],-.6,.6,STEEL,DIM); m.slab([(-1.6,0),(.6,0),(1.0,3.0),(-.3,4.4),(-1.4,3.0)],.6,.8,TAPE); m.slab([(.6,0),(-1.6,0),(-1.4,3.0),(-.3,4.4),(1.0,3.0)],-.8,-.6,TAPE); m.ring((0,.06,0),4.6,.35,WHITE,18,4); bit_('Fin',m)
m=Mesh(); glare(m,X(),2.5); m.cyl((0,-6.4,-.4),(0,-4.8,-.4),1.6,RIM,n=10); bit_('Nod',m)
m=Mesh()                                                                                                     # a cart drives to +Z
m.box((0,2.9,0),(9,2.6,17),COAT,bev=.9); m.box((0,1.9,0),(9.6,1.0,17.8),GOLD,bev=.3); m.box((0,4.9,6.4),(8.4,2.6,4),COAT,bev=.9); scowl(m,T(0,4.5,7.2),.78); m.box((0,4.8,-2.4),(8,1.4,4.4),CREAM,bev=.5); m.box((0,7.4,-4.8),(8,4.6,1.2),CREAM,bev=.5); m.box((0,14.4,-.6),(10,1,13),ROOF_,bev=.4); m.box((0,15,-.6),(8,.5,11),GOLD,bev=.2)
[m.cyl((a*4.2,4,b),(a*4.5,14.2,b*.9),.3,RIM,n=6) for a in(-1,1) for b in(5.2,-6)]; [(m.cyl((a*4.2,1.7,b),(a*5.4,1.7,b),1.8,BLACK,n=16,capcol=GOLD),) for a in(-1,1) for b in(5.4,-5.4)]
with m.at(T(0,0,-2)): m.lathe([(2.0,5.2),(2.3,7.4),(1.9,9.4),(.8,10)],NIGHT,12); scowl(m,T(0,11.4,0),.66); cap_(m,T(0,11.2,0),.66); necktie(m,T(0,9.4,2.0),3.4); [m.tube([(e*2,8.8,0),(e*2.6,7.4,2.4),(e*1.2,7.6,4.2)],.7,NIGHT,7) for e in(-1,1)]
m.ring((0,7.6,2.4),1.5,.25,BLACK,14,5,'z'); m.cyl((0,7.6,2.4),(0,5.4,4.6),.3,IRON,n=6); [club(m,T(-2+k*2,11+k*.4,-7.4)@RZ((k-1)*7)@RZ(180),5,.5,k!=1) for k in range(3)]; m.cyl((0,3.4,-7.6),(0,10.6,-7.6),2.3,LEATHER,n=12); bit_('Cart',m)
save()
