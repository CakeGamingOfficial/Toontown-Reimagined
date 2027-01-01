"""Penny Pincher Place, the Cashbot corner of the Cog Nation city: a river of coins that runs in a ring round a pig that is never full,
four bridges, six stingy shops, four towers, the coin press, a wall of cash machines and The Vault at the end.
python penny_place.py "<assets/cog_nation>"     Panda's Python will do. It writes penny_place.glb, penny_place.json and penny_place_bits.glb."""
import sys,os
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import district_base
district_base.begin(1,'penny_place','3f8a60','22523c','6fbf8a')
from district_base import *
COIN=hexc('f2bd4a'); EDGE_=hexc('c98f2c'); COPPER=hexc('c9763a'); SAFE=hexc('5d7a78'); PALE=hexc('dff0dc'); PIG=hexc('a9b2c4'); SNOUT=hexc('8c96aa'); BILL=hexc('8fc79a')
def coin(m,x,r,th,col=COIN,mark='gear'):
    """a coin that looks along +Z, with its middle at the origin"""
    low=mul(col,.74); n=28 if r>6 else 16
    with m.at(x):
        m.cyl((0,0,-th/2),(0,0,th/2),r,low,n=n,capcol=col)
        for e in(-1,1):
            with m.at(X() if e>0 else RY(180)):
                m.ring((0,0,th/2),r*.93,r*.06,mix(col,WHITE,.25),n,5,'z')
                if mark=='gear': leaf_gear(m,(0,0,th/2),r*.62,low,r*.05,10); m.cyl((0,0,th/2),(0,0,th/2+r*.08),r*.25,col,n=12)
                elif mark=='face': scowl(m,T(0,0,th/2-r*.05)@S(1),r*.20)
def stack(m,x,y,z,r,h,n,col=COIN,seed=0):
    """coins that lie on each other, none of them straight"""
    q=random.Random(seed); t=h/n
    for i in range(n): a,b=x+q.uniform(-1,1)*r*.07,z+q.uniform(-1,1)*r*.07; c=mix(col,(COPPER,RIM,COIN)[q.randrange(3)],.5*q.random()); m.cyl((a,y+i*t,b),(a,y+i*t+t*.84,b),r,mul(c,.8),n=18,capcol=c); m.ring((a,y+i*t+t*.84,b),r*.94,r*.045,mix(c,WHITE,.2),18,4)
def vault(m,x,r,coat=STEEL,deep=1.0):
    """a round door for money. What you turn on it moves, and is set down by the game."""
    with m.at(x):
        m.ring((0,0,0),r*1.10,r*.13,DARK,40,8,'z'); m.ring((0,0,r*.07),r*1.02,r*.05,GOLD,40,6,'z'); m.cyl((0,0,-.5),(0,0,r*.10*deep),r,coat,n=40); m.cyl((0,0,r*.1*deep),(0,0,r*.16*deep),r*.80,mix(coat,WHITE,.20),n=36); m.ring((0,0,r*.16*deep),r*.79,r*.03,GOLD,36,5,'z'); m.cyl((0,0,r*.16*deep),(0,0,r*.19*deep),r*.50,mul(coat,.72),n=30); m.ring((0,0,r*.19*deep),r*.50,r*.03,GOLD,30,5,'z')
        for k in range(16): a=2*PI*k/16; m.ball((r*.90*math.cos(a),r*.90*math.sin(a),r*.10*deep),(r*.045,r*.045,r*.04),BRASS,8,5)
        for k in range(8): a=2*PI*(k+.5)/8; m.cyl((r*.56*math.cos(a),r*.56*math.sin(a),r*.20*deep),(r*.76*math.cos(a),r*.76*math.sin(a),r*.20*deep),r*.045,RIM,n=8)
        for e in(-1,1): m.cyl((-r*1.16,e*r*.48-r*.13,r*.10),(-r*1.16,e*r*.48+r*.13,r*.10),r*.085,BRASS,n=12); m.box((-r*1.0,e*r*.48,r*.14*deep),(r*.30,r*.12,r*.09),BRASS)
def wheel_(r):
    """what opens a vault: five spokes with a knob on each"""
    m=Mesh(); m.cyl((0,0,-r*.1),(0,0,r*.26),r*.20,BRASS,n=16); m.ring((0,0,r*.12),r*.66,r*.055,GOLD,32,7,'z'); m.ball((0,0,r*.26),(r*.17,r*.17,r*.10),RIM,12,6)
    for k in range(5): a=2*PI*k/5+PI/2; c,d=math.cos(a),math.sin(a); m.cyl((c*r*.14,d*r*.14,r*.12),(c*r*.90,d*r*.90,r*.12),r*.055,RIM,n=9); m.ball((c*r*.94,d*r*.94,r*.12),(r*.11,r*.11,r*.11),RED,10,7)
    return m
def knob_(r):
    """a lock with numbers that nobody was told"""
    m=Mesh(); m.cyl((0,0,0),(0,0,r*.16),r,BLACK,n=32); m.ring((0,0,r*.16),r*.97,r*.05,GOLD,32,6,'z'); m.cyl((0,0,r*.16),(0,0,r*.42),r*.50,RIM,r2=r*.42,n=20); m.box((0,r*.24,r*.44),(r*.10,r*.34,r*.06),RED,bev=0)
    for k in range(40):
        with m.at(RZ(9*k)): m.box((0,r*(.84 if k%5 else .79),r*.17),(r*.035,r*(.12 if k%5 else .22),r*.03),CREAM,bev=0)
    return m
def pile(m,x,z,r,h,seed=0,y=0):
    """a heap of coins against something"""
    q=random.Random(seed)
    with m.at(T(x,y,z)):
        m.lathe([(r,0),(r*.74,h*.40),(r*.42,h*.78),(0,h)],EDGE_,14)
        for i in range(int(r*3.2)): k=q.random()**.6; a=q.uniform(0,2*PI); f=k*r*.96; yy=h*(1-k)**.9; coin(m,T(f*math.cos(a),yy+.25,f*math.sin(a))@RY(q.uniform(0,360))@RX(-90+q.uniform(-38,38)),q.uniform(1.2,1.9),.42,mix(COIN,COPPER,.4*q.random()),None)
def billstack(m,x,y,z,n,w=5.0,t=0):
    """notes with a band round them"""
    with m.at(T(x,y,z)@RY(t)): [(m.box((.15*math.sin(i*2.1),i*1.15+.55,0),(w,1.05,w*.5),BILL if i%2 else mix(BILL,WHITE,.25),bev=0),m.box((.15*math.sin(i*2.1),i*1.15+.55,0),(w*.2,1.08,w*.52),CREAM,bev=0)) for i in range(n)]
def steps(m,s,w,z,n=3,h=3.4,d=3.0):
    for k in range(n): q=h/n*(k+1); m.box((0,q/2,z+(n-1-k)*d),(w,q,8.0),RIM,bev=.2)
def ledge(m,w,d,h=6.0,z=0):
    m.sheets((0,h/2,z),(w,h,d),WHITE,'rust',6.4); m.box((0,h+.6,z),(w-2,1.6,d-2),GOLD)
def awning(m,z,w=24,y=27.4): m.slab([(-w/2,y+.2),(w/2,y+.2),(w*.4,y+4.2),(-w*.4,y+4.2)],z-10,z,ROSE); m.box((0,y,z-.4),(w+.6,1.2,1.2),GOLD)
def door_(m,z,coat=NIGHT,w=16,h=20):
    suitdoor(m,T(0,7.4,z),w,h,coat); awning(m,z+10)
    for k in range(4): m.box((0,1.0+k*1.9,z+11.9-k*1.9),(24-k,2.0,7.6),RIM,bev=.3)
# ================================ the towers
def coin_tower(s,signs,words):
    """a stack of coins with people counting in between"""
    m=Mesh(); ledge(m,68,68); q=random.Random(7); y=7.4
    for n in range(8):
        a,b=q.uniform(-2.2,2.2),q.uniform(-2.2,2.2); r=30-n*.9; c=(COIN,COIN,COPPER,COIN,RIM,COIN,COPPER,COIN)[n]; m.cyl((a*.5,y,b*.5),(a*.5,y+12.6,b*.5),r-4.6,WIN_,n=28,mat='windows'); y+=12.6
        with m.at(T(a,y,b)): m.cyl((0,0,0),(0,5.4,0),r,mul(c,.78),n=36,capcol=c); m.ring((0,0,0),r*.985,.7,c,36,5); m.ring((0,5.4,0),r*.95,1.1,mix(c,WHITE,.22),36,6); [m.box((r*math.cos(t),2.7,r*math.sin(t)),(1.1,4.0,1.1),c,bev=0) for t in(2*PI*k/36 for k in range(36))]
        y+=5.4
    m.cyl((0,y,0),(0,y+4,0),9,DARK,n=20); m.ring((0,y+4,0),8.8,.9,GOLD,24,6); m.sheets((0,18.4,26),(26,22,11),WHITE,'rust',5.5); m.box((0,30,26),(28,1.6,13),GOLD); door_(m,31.4)
    for x,z,r,h in((-29,24,7,16),(28,26,6,10),(36,10,6,22),(-37,8,6,12)): stack(m,x,0,z,r,h,int(h/1.7),seed=x)
    s.put(m); m=Mesh()
    with m.at(T(0,62,32)): board(m,42,14,0); [m.cyl((e*14,0,-1),(e*10,-2,-7),1.0,IRON,n=6) for e in(-1,1)]
    s.put(m); s.move('spin_','Penny',(0,y+23,0),0,1.0,.5); s.flash(signs,(0,62,33.6),40,12); s.bulbs(edge(44,16,0,62,33.2,3.0),.75); s.words(words,(0,29.6,42.2),20,2.4)
    s.solid((0,80,0),(64,160,64)); s.solid((0,80,0),(58,160,58),45); s.solid((0,4,38),(26,8,18)); s.light((0,24,48)); s.light((0,74,56),WARM,.8,1500); [s.light((e*48,140,30),(.8,1,.8),.8,1900) for e in(-1,1)]
def register_tower(s,signs,words):
    """it rings when you pay, and it rings when you do not"""
    m=Mesh(); ledge(m,70,60); side=[(-26,7.4),(27,7.4),(27,34),(20,58),(-4,92),(-26,92)]      # its side, as z and y
    for (z0,y0),(z1,y1) in zip(side,side[1:]+side[:1]): m.poly([(-31,y0,z0),(31,y0,z0),(31,y1,z1),(-31,y1,z1)],COAT if y1>y0 or z1<z0 else DEEP)
    for e in(-1,1): V=[(e*31,y,z) for z,y in side]; m.poly(V if e<0 else V[::-1],mul(COAT,.86)); m.tube([(e*31,y,z) for z,y in side]+[(e*31,side[0][1],side[0][0]+.01)],1.3,GOLD,8)
    for e in(-1,1):
        for y in(26,44,62): m.box((e*31.4,y,-10),(1.2,11,24),DARK); [m.box((e*32,y,-18+k*8),(.6,8.6,6.4),hexc('ffdc8c') if (k+y)%3 else hexc('56506e'),bev=0) for k in range(3)]
    for z0,y0,z1,y1 in((20,58,-4,92),):                                                                    # the keys, on the slope
        d=(z1-z0,y1-y0); L=math.hypot(*d); tilt=math.degrees(math.atan2(-d[0],d[1]))
        with m.at(T(0,y0,z0)@RX(-tilt)):
            for j in range(4):
                for i in range(6): c=(CREAM,CREAM,CREAM,CREAM,RED,BLACK)[i]; x=-23+i*9.2; yy=5+j*9.6; m.cyl((x,yy,0),(x,yy,3.0),1.3,DARK,n=8); m.cyl((x,yy,3.0),(x,yy,4.2),3.7,GOLD,n=18); m.cyl((x,yy,4.2),(x,yy,4.7),3.1,c,n=18)
    with m.at(T(0,46,24.6)@RX(-16.3)): glare(m,T(0,0,-.5),3.3)
    m.box((0,98,-14),(64,12,26),DEEP); m.box((0,112,-14),(58,20,18),COAT); m.box((0,112,-4.6),(52,15,1.2),GOLD); m.box((0,112,-4.0),(49.6,12.6,.8),INK,bev=0); m.slab([(-29,122),(29,122),(20,132),(8,136),(-8,136),(-20,132)],-22,-6,COAT,DEEP); m.tube([(-29,122,-6),(-20,132,-6),(-8,136,-6),(8,136,-6),(20,132,-6),(29,122,-6)],1.2,GOLD,7); coin(m,T(0,128,-5),6.4,1.4); m.ball((0,139,-14),(3.4,3.4,3.4),GOLD,12,8)
    block(m,(0,50,-27.2),(50,64,2.4),WIN_,'windows',26.0); [m.sheets((e*28,50,-27),(6,84,4),WHITE,'bolt',6) for e in(-1,1)]; [m.box((0,y,-27.6),(60,2.4,4),GOLD) for y in(16,84)]; glare(m,T(0,100,-27.4)@RY(180),3.2)
    with m.at(RY(180)): necktie(m,T(0,80,28.6),40)
    m.cyl((31,60,-4),(37,60,-4),4.6,BRASS,n=16); m.tube([(37,60,-4),(38,78,6),(38,84,8)],1.5,RIM,9); m.ball((38,87,9),(4,4,4),RED,12,8)                                    # the crank
    for e in(-1,1): m.sheets((e*24.6,17,27.6),(11,19,3),WHITE,'bolt',5.5)
    door_(m,27.6); s.put(m); s.flash(signs,(0,112,-3.4),47,11); s.bulbs(edge(54.5,17,0,112,-3.7,3.2),.8); s.words(words,(0,29.6,38.2),20,2.4)
    for j in range(4):
        for i in range(6):
            d=(-24,34); L=math.hypot(*d); yy=5+j*9.6; q=(0,34/L,-24/L); n=(0,24/L,34/L); p=(-23+i*9.2,58+q[1]*yy+n[1]*4.9,20+q[2]*yy+n[2]*4.9)
            P.plan.setdefault('lean',[]).append([['1','5','10','50','NO','+'][i] if j%2 else ['2','3','25','99','PAY','='][i]]+[round(v,2) for v in s.x.p(p)]+[round(s.turn,2),4.4*s.big,2.6*s.big,'red' if i<4 else 'cream',-math.degrees(math.atan2(24,34))])
    s.solid((0,60,0),(64,120,54)); s.solid((0,4,36),(26,8,14)); s.light((0,24,48)); s.light((0,80,46),WARM,.9,1500); [s.light((e*52,90,26),(.8,1,.8),.8,1700) for e in(-1,1)]; s.light((0,128,30),WARM,.7,1300); s.light((0,60,-60),WARM,.9,1700)
def safe_tower(s,signs,words):
    """if one safe is good, five are better"""
    m=Mesh(); ledge(m,64,58); y=7.4
    for n,(w,h,d,t,c) in enumerate(((54,42,48,0,SAFE),(44,34,40,7,COAT),(36,30,34,-9,hexc('6b6f8c')),(29,25,28,6,DEEP),(21,19,20,-12,SAFE))):
        with m.at(T(0,y,0)@RY(t)):
            m.box((0,h/2,0),(w,h-1,d),c); [m.sheets((a*(w/2-1.2),h/2,b*(d/2-1.2)),(3.8,h,3.8),WHITE,'bolt',3.8) for a in(-1,1) for b in(-1,1)]; [m.box((0,v,0),(w+1,1.5,d+1),GOLD) for v in(.8,h-.8)]
            A=Spot.__new__(Spot); A.x=s.x@T(0,y,0)@RY(t); A.turn=s.turn+t; A.big=s.big
            if n: m.box((0,h/2,d/2+.3),(w*.74,h*.74,1.4),mix(c,WHITE,.16)); m.box((0,h/2,d/2+1.1),(w*.64,h*.64,.6),c); A.move('knob','Knob',(-w*.12,h*.5,d/2+1.4),0,h*.17/10,n*1.3); m.cyl((w*.20,h*.5,d/2+1),(w*.20,h*.5,d/2+3),h*.05,BRASS,n=10); m.box((w*.20,h*.5,d/2+3.2),(h*.05,h*.34,1.0),RIM); [m.cyl((-w*.38,h*(.5+e*.24)-2,d/2+1),(-w*.38,h*(.5+e*.24)+2,d/2+1),1.2,BRASS,n=9) for e in(-1,1)]
            else:
                suitdoor(m,T(0,0,d/2+.2),16,20,NIGHT); board(m,40,8,31,d/2+1); [(vault(m,T(e*19.2,14,d/2),6.0),A.move('knob','VaultWheel',(e*19.2,14,d/2+1.4),0,.30,e)) for e in(-1,1)]
            for q,wd,dp in((90,d,w),(270,d,w),(180,w,d)):
                with m.at(RY(q)): vault(m,T(0,h*.5,dp/2),min(wd,h)*.32,mix(c,RIM,.4))
                v=RY(q).p((0,h*.5,dp/2+min(wd,h)*.07)); A.move('knob','VaultWheel',v,q,min(wd,h)*.32*.048,n+q*.01)
        y+=h
    glare(m,T(0,y+6,1),2.4); glare(m,T(0,y+6,-1)@RY(180),2.4); [pile(m,x,z,6,4,x) for x,z in((-30,26),(31,27))]; s.put(m); s.flash(signs,(0,38.4,26.9),38,6); s.bulbs(edge(42,10,0,38.4,26.6,2.9),.7)
    s.solid((0,80,0),(58,160,52)); s.light((0,20,44)); [s.light((e*50,84,34),(.8,1,.85),.8,1600) for e in(-1,1)]; s.light((0,62,56),WARM,.8,1500)
def bead_tower(s,signs,words):
    """they still do it by hand, since a hand never asks for a raise"""
    m=Mesh(); ledge(m,82,50); block(m,(0,76,-12),(66,136,20),WIN_,'windows',26.0)
    for e in(-1,1): m.sheets((e*37,78,2),(8,142,10),WHITE,'rust',8.0); m.box((e*37,150.4,2),(10,3,12),GOLD); m.ball((e*37,154,2),(3.6,3.6,3.6),GOLD,12,8)
    for y in(36,62,146): m.box((0,y,2),(70,4.6,8),DEEP); m.box((0,y,6.2),(70,1.4,.8),GOLD,bev=0)
    for n in range(8):
        y=(46,54,71,82,93,104,115,126)[n]; m.cyl((-34,y,6),(34,y,6),.9,RIM,n=8); k=4 if n>1 else 2
        for i in range(k): s.move('bead',('BeadA','BeadB','BeadC')[(n+i)%3],(0,y,6),0,1.0,n,i,k)
    glare(m,T(0,137,5.4),2.5); door_(m,14.4)
    for e in(-1,1): m.sheets((e*22,20,10),(14,25,8),WHITE,'bolt',7); m.box((e*22,33,10),(16,2,10),GOLD)
    s.put(m); m=Mesh(); b=at_(Mesh(),X()); board(b,60,10,0); s.put(at_(b,T(0,160,2))); s.flash(signs,(0,160,3.6),57,8); s.bulbs(edge(62,12,0,160,3.2,3.0),.75); s.words(words,(0,29.6,25.0),20,2.4)
    s.solid((0,80,-2),(84,160,46)); s.solid((0,4,24),(26,8,14)); s.light((0,24,36)); s.light((0,66,44),WARM,.9,1500); s.light((0,112,44),WARM,.9,1500); [s.light((e*56,120,20),(.8,1,.85),.7,1700) for e in(-1,1)]
# ================================ the shops
def base_(m,y,w=32,d=18): m.box((0,y+1,-13),(w,2,d),DARK); m.box((0,y+2.1,-13),(w-2,.6,d-2),GOLD)
def pinch(m,y): base_(m,y); m.cyl((0,y+2,-13),(0,y+9,-13),3.4,IRON,r2=2.2,n=12); m.ring((0,y+9,-13),2.6,.8,GOLD,16,6); coin(m,T(0,y+21,-12),5.2,1.4,COPPER,'face')
def late(m,y):
    base_(m,y); m.cyl((0,y+16,-16),(0,y+16,-9),13.6,COAT,n=32); m.ring((0,y+16,-9),13.2,1.2,GOLD,34,7,'z'); m.cyl((0,y+16,-9),(0,y+16,-8.6),12.0,CREAM,n=32); scowl(m,T(0,y+11.2,-9.2),.9)
    for k in range(12):
        with m.at(T(0,y+16,-8.5)@RZ(30*k)): m.box((0,10.4,0),(1.0 if k%3 else 1.7,2.6,.3),INK,bev=0)
    for e in(-1,1): m.ball((e*9,y+30.5,-12.5),(5,4.4,5),GOLD,14,7); m.cyl((e*6.4,y+27,-12.5),(e*9,y+30,-12.5),.8,IRON,n=7); m.cyl((e*7,y+2,-12.5),(e*9.4,y+6,-12.5),1.5,GOLD,n=9)
    m.ball((0,y+33.4,-12.5),(1.6,2.6,1.6),RED,9,6); m.cyl((0,y+28,-12.5),(0,y+32,-12.5),.7,IRON,n=7)
def shark(m,y):
    """he lends you an arm and a leg, and then he takes them back"""
    base_(m,y); G=hexc('7d8ca6'); W=hexc('dfe6ee'); D=mul(G,.72)
    m.ball((0,y+15.5,-13),(11.5,9.6,11),G,22,12); m.ball((0,y+19.0,-3.5),(8.2,4.6,8.0),G,20,10); m.ball((0,y+10.8,-3.6),(8.6,5.4,5.4),INK,20,10); m.ball((0,y+5.8,-4.4),(8.2,3.0,7.2),W,20,8)      # his back, his nose, his mouth and his jaw
    for k in range(7):
        x=-6.3+k*2.1; z=3.1-abs(x)*.42; m.cyl((x,y+15.6,z),(x*.96,y+11.6,z+.5),1.15,WHITE,r2=.06,n=5); m.cyl((x*.92,y+7.6,z-.8),(x*.9,y+10.8,z-.4),1.05,WHITE,r2=.06,n=5)
    for e in(-1,1):
        m.ball((e*5.6,y+22.4,-.6),(2.6,2.2,1.8),INK,12,7); m.ball((e*5.5,y+22.3,.5),(1.8,1.5,1.2),RED,10,6); m.ball((e*1.7,y+20.6,4.0),(.6,.4,.4),INK,6,4)
        with m.at(T(e*5.6,y+24.8,.2)@RZ(e*24)): m.box((0,0,0),(6.2,1.6,2.6),D)
        plate(m,[(e*9,y+17),(e*19,y+6),(e*9.6,y+8)][::-e],-13,-11.6,D); [m.box((e*(10.9-k*.5),y+17-k*.3,-6.6-k*1.6),(.5,6,.6),D,bev=0) for k in range(3)]
    plate(m,[(-5.6,y+23),(5.6,y+23),(3.8,y+36),(1.4,y+35)],-14,-12.6,D); necktie(m,T(0,y+5.4,2.6),8.6)
def wallet(m,y):
    base_(m,y); L=hexc('8a5a3a')
    with m.at(T(0,y+2.4,-12)): m.box((0,11,-1.6),(27,19,2.6),L,bev=.6); m.box((0,11,1.8),(27,19,2.6),mul(L,1.12),bev=.6); m.box((0,20.6,0),(23,1.4,1.2),BILL,bev=0); [m.box((e*9,20.9,0),(4,1.8,1.6),mix(BILL,WHITE,.3),bev=0) for e in(-1,1)]; coin(m,T(0,11,3.2),3.6,.8)
    for e in(-1,1): m.box((e*11,y+13,-12),(3,26,9),IRON); m.box((e*11,y+13,-7.4),(4.2,5,1.4),GOLD); m.cyl((e*13,y+13,-12),(e*19,y+13,-12),1.3,RIM,n=10); m.cyl((e*19,y+9,-12),(e*19,y+17,-12),.9,RED,n=8)      # clamped, to be sure
    m.ring((0,y+13,-12),15.4,.8,DARK,26,6,'z'); m.box((0,y+27.4,-9),(8,7,3),GOLD); m.ring((0,y+31,-9),2.8,.8,RIM,16,6,'z'); m.ball((0,y+27.4,-7.2),(.9,1.4,.5),INK,8,5)
def short(m,y): base_(m,y); [stack(m,x,y+2.4,-13,r,h,n,seed=n) for x,r,h,n in((-10.5,5.2,26,11),(0,5.2,15,6),(9.6,5.2,5,2))]; plate(m,[(-15,y+33),(-12.4,y+35.4),(7.6,y+14.6),(10.2,y+18.4),(13,y+6.4),(1.6,y+9.4),(4.8,y+12.0)],-6.8,-4.8,TAPE)
def stove(m,y):
    base_(m,y); m.box((0,y+11,-12.6),(22,16,14),BLACK,bev=1); [m.cyl((a*8,y+2,-12.6+b*5),(a*8,y+4,-12.6+b*5),1.2,GOLD,n=8) for a in(-1,1) for b in(-1,1)]; m.box((0,y+11,-5.3),(13,10,.8),GOLD); m.box((0,y+11,-4.9),(11,8,.5),hexc('ff9a3c'),bev=0); [m.box((-3.6+k*2.4,y+11,-4.6),(.7,8,.5),DARK,bev=0) for k in range(4)]
    for e in(-1,1): m.ball((e*5.4,y+17.3,-5.2),(1.6,1.1,.7),RED,8,5)
    m.box((0,y+19.6,-12.6),(24,1.6,16),DARK); m.cyl((5,y+20,-14),(5,y+33,-14),2.6,DARK,n=12); m.cyl((5,y+33,-14),(5,y+35,-14),4.0,IRON,r2=1.4,n=12); billstack(m,-6,y+20.4,-12,5,7); [m.cyl((-5.4+k*2.6,y+8,-4.3),(-5+k*2.6,y+11.4+k%2*1.6,-4.3),1.1,(255,214,90) if k%2 else (255,120,40),r2=.05,n=5) for k in range(5)]
def g_claws(m): [(m.cyl((x,0,0),(x,4.6,0),.5,IRON,n=7),[m.tube([(x,4.4,0),(x+e*2.2,5.6,0),(x+e*.4,8.2,0)],.5,(RED,COPPER,GOLD)[(i)%3],6) for e in(-1,1)],coin(m,T(x,7.8,.2),.9,.4,mark=None)) for i,x in enumerate((-6.4,0,6.4))]
def g_clocks(m):
    for i,(x,r) in enumerate(((-6.8,2.3),(-1.2,3.1),(5.6,2.6))): m.cyl((x,r+.6,-.3),(x,r+.6,.6),r,(RED,COAT,NIGHT)[i],n=18); m.cyl((x,r+.6,.6),(x,r+.6,.8),r*.84,CREAM,n=18); m.box((x,r+.6+r*.3,.95),(.3,r*.7,.2),INK,bev=0); m.box((x+r*.2,r+.6,.95),(r*.5,.3,.2),INK,bev=0); [m.ball((x+e*r*.6,r*2+.7,.1),(r*.36,r*.3,r*.36),GOLD,8,5) for e in(-1,1)]
def g_loans(m):
    for x in(-7,0,7):
        with m.at(T(x,0,0)): m.slab([(-2.6,0),(2.6,0),(1.4,5.6),(-1.8,7.4)],-.5,.5,hexc('7d8ca6'))
    [billstack(m,x,0,.8,n,3.6) for x,n in((-3.5,3),(3.5,5))]
def g_wallets(m): [(m.box((x,2.2,.2),(4.4,4,1.1),hexc(c),bev=.2),m.box((x,2.2,.9),(4.6,.5,.3),IRON,bev=0),m.box((x,2.2,1.1),(1.1,1.3,.4),GOLD,bev=0)) for x,c in((-6.6,'8a5a3a'),(-1.2,'a8404e'),(4.2,'44659c'))]; stack(m,8.4,0,.4,1.2,3,4)
def g_change(m): [stack(m,-7.8+i*3.1,0,.3,1.25,(7,5.4,3.8,2.4,1.2,.6)[i],(9,7,5,3,2,1)[i],seed=i) for i in range(6)]
def g_fire(m):
    for x,n in((-7,4),(-2,6),(6.6,3)): billstack(m,x,0,.3,n,4)
    [m.cyl((2+k*1.0,0,.6),(2+k*1.0,5,.6),.22,hexc('e9c98c'),n=5) for k in range(3)]; [m.ball((2+k*1.0,5.2,.6),(.42,.55,.42),RED,7,5) for k in range(3)]
# ================================ The Vault
def the_vault(s):
    m=Mesh(); m.sheets((0,1.7,-36),(164,3.4,82),WHITE,'rust',8.0); m.sheets((0,8,-38),(140,12,74),WHITE,'rust',8.0); m.box((0,14.6,-38),(136,1.8,70),GOLD); m.box((0,56,-38),(128,86,66),COAT,bev=3)
    for a in(-1,1):
        for b in(-71,-5): m.sheets((a*63,55,b),(7.6,92,7.6),WHITE,'bolt',7.6); m.box((a*63,101.6,b),(10,3.4,10),GOLD); m.ball((a*63,106,b),(4.4,4.4,4.4),GOLD,14,9)
    m.box((0,99.4,-38),(132,4,72),GOLD); m.box((0,102.8,-38),(120,4,60),DEEP)
    for e in(-1,1):
        block(m,(e*50,59,-4.6),(13,70,1.8),WIN_,'windows',13.0); [m.box((e*50,y,-3.9),(15.4,2.2,2.6),GOLD) for y in(23,94)]; [m.box((e*(50+f*7),58.5,-4.0),(1.6,70,2.2),GOLD) for f in(-1,1)]
        block(m,(e*42,56,-71.2),(26,74,1.6),WIN_,'windows',26.0); [m.box((e*42,y,-71.4),(29,2.4,3),GOLD) for y in(18,94)]; [m.box((e*42+f*14,56,-71.4),(2,76,2.6),GOLD) for f in(-1,1)]
    with m.at(RY(180)): necktie(m,T(0,50,71.6),30)
    for e in(-1,1): m.box((e*64.2,55,-38),(1.6,62,48),DEEP); vault(m,T(e*65,55,-38)@RY(e*90),22,SAFE); s.move('knob','VaultWheel',(e*68.6,55,-38),e*90,1.05,e*2)
    with m.at(T(0,35,-4.6)): vault(m,X(),31,SAFE,1.25)
    for k in range(3): m.ring((0,35,-3.6),34.5+k*2.6,1.0,(GOLD,DARK,GOLD)[k],52,6,'z')
    s.move('knob','VaultWheel',(0,35,3.2),0,1.0,0); s.put(m); m=Mesh(); steps(m,s,84,12); s.put(m)
    m=Mesh(); board(m,76,10,77,1.4); [gear(m,(e*45,77,.6),7,BRASS,12,2.4) for e in(-1,1)]; s.put(m); s.words('THE VAULT',(0,77,2.95),60,7.4); s.bulbs(edge(78.6,12.4,0,77,2.8,3.0),.8)
    m=Mesh(); glare(m,T(0,113,-10),5.2); m.sheets((0,106,-26),(40,12,34),WHITE,'rust',6); m.slab([(-20,112),(20,112),(12,126),(-12,126)],-40,-16,COAT,DEEP); [stack(m,x,104,z,r,h,int(h/2),seed=x) for x,z,r,h in((-34,-22,8,18),(35,-20,8,12),(-46,-40,9,30),(48,-42,9,24),(-20,-50,10,26),(18,-54,10,34),(0,-60,9,18))]; s.put(m)
    for e in(-1,1):                                                                                          # coins fall from the mouths of two heads into two bowls
        m=Mesh(); m.sheets((e*84,48,-20),(28,96,34),WHITE,'rust',8.0); m.box((e*84,97.4,-20),(31,3,37),GOLD); m.box((e*84,30,-2.6),(22,50,1.6),DEEP); stack(m,e*84,99,-20,11,26,12,seed=e+3); glare(m,T(e*84,78,-1.6),3.5); m.cyl((e*84,63.6,-3),(e*84,62.4,7),4.6,BRASS,r2=5.4,n=16); m.cyl((e*84,62.3,7),(e*84,62.25,7.2),4.4,INK,n=16); m.ring((e*84,62.4,7),5.3,.7,GOLD,18,6,'z')
        with m.at(T(e*84,0,11)): m.lathe([(8,0),(8,1.2),(4.6,2.6),(5,4.4),(12.6,8.6),(13.4,10.2)],BRASS,26); m.lathe([(13.4,10.2),(12.2,10.2),(11.6,9.2),(0,9.2)],EDGE_,26); m.ring((0,10.2,0),12.9,.8,GOLD,28,6)
        pile(m,e*84,11,11.4,4.6,e+9,9.0); s.put(m); s.move('fall','CoinBit',(e*84,61,12),0,1.0,51); s.solid((e*84,50,-20),(28,100,34)); s.solid((e*84,6,11),(22,12,22)); s.light((e*84,70,30),WARM,.9,900); s.light((e*84,16,30),WARM,1.0,500)
    m=Mesh(); m.sheets((44,8.2,5.0),(5.4,11.6,4.4),WHITE,'bolt',2.7); m.box((44,9.2,7.4),(4.4,8,.6),COAT); m.box((44,7.6,7.8),(3.2,.6,.4),INK,bev=0); m.ball((44,11.6,7.8),(1,1,.5),RED,10,6); m.box((44,14.4,5),(6,1.2,5),GOLD); [(m.sheets((e*52,12,4),(6,24,6),WHITE,'bolt',6.0),m.box((e*52,24.8,4),(8,2,8),GOLD),beacon(m,(e*52,25.6,4),2.6)) for e in(-1,1)]; glare(m,T(0,74,-71.5)@RY(180),4.6); s.put(m)
    s.solid((0,55,-37),(146,110,72)); s.solid((0,35,-2),(72,70,7)); s.solid((0,1.7,7),(84,3.4,14)); s.slope((0,3.4,12),(0,0,20.5),84); s.solid((44,8,5.6),(5.8,14,6.6)); [s.solid((e*52,12,4),(7,24,7)) for e in(-1,1)]
    p=s.x.p((44,12.4,7.8)); H.plan['reader']=[round(v,2) for v in p]
    s.light((0,18,34),WARM,1.0,800); s.light((0,62,44),(1,.92,.74),1.2,1900); [s.light((e*56,84,30),(.8,1,.85),.9,2200) for e in(-1,1)]; s.light((0,130,14),(.9,1,.85),1.1,2600); [s.light((e*110,90,-36),(.75,1,.82),.8,2400) for e in(-1,1)]; s.light((0,66,-112),(.8,1,.85),.9,2600)
# ================================ the river of coins: a ring with round corners, and its bed is a belt that carries you along
RX_,Z0,Z1,CR,RWD=118.0,-46.0,80.0,40.0,8.6
def ring_way():
    """points along the middle of the river, about three units apart, the way the coins go"""
    o=[]; zc=(Z0+Z1)/2; hx,hz=RX_-CR,(Z1-Z0)/2-CR
    def line(a,b): n=max(1,int(math.hypot(b[0]-a[0],b[1]-a[1])/3.0)); o.extend((a[0]+(b[0]-a[0])*i/n,a[1]+(b[1]-a[1])*i/n) for i in range(n))
    def turn(cx,cz,a0): n=21; o.extend((cx+CR*math.cos(math.radians(a0+90*i/n)),cz+CR*math.sin(math.radians(a0+90*i/n))) for i in range(n))
    line((hx,Z1),(-hx,Z1)); turn(-hx,zc+hz,90); line((-RX_,zc+hz),(-RX_,zc-hz)); turn(-hx,zc-hz,180); line((-hx,Z0),(hx,Z0)); turn(hx,zc-hz,270); line((RX_,zc-hz),(RX_,zc+hz)); turn(hx,zc+hz,0); return o
WAY=ring_way()
def river(s):
    m=Mesh(); N=len(WAY); Q=[]
    for i,(x,z) in enumerate(WAY): a,b=WAY[i-1],WAY[(i+1)%N]; d=unit((b[0]-a[0],0,b[1]-a[1])); Q.append((x,z,-d[2],d[0]))       # to its left and right
    def at(i,u,y): x,z,a,b=Q[i%N]; return (x+a*u,y,z+b*u)
    for i in range(N):
        for u0,y0,u1,y1,c in((-RWD,2.6,-RWD,1.0,DARK),(RWD,1.0,RWD,2.6,DARK),(-RWD-2.0,2.6,-RWD,2.6,GOLD),(RWD,2.6,RWD+2.0,2.6,GOLD),(-RWD-2.0,0,-RWD-2.0,2.6,COAT),(RWD+2.0,2.6,RWD+2.0,0,COAT),(-RWD,1.05,RWD,1.05,EDGE_)):
            V=[at(i,u0,y0),at(i+1,u0,y0),at(i+1,u1,y1),at(i,u1,y1)]; c_=tuple((V[0][k]+V[2][k])/2 for k in range(3)); eye=(c_[0],99,c_[2]) if y0==y1 else at(i,(0 if c==DARK else u0*3),y0)
            V=V if turned(V,eye) else V[::-1]; m.poly(V,c)
        if i%4==0:
            for u in(-RWD-2.05,RWD+2.05): m.ball(at(i,u,1.3),(.5,.5,.5),BRASS,6,4)
    s.put(m,'river'); k=3
    for i in range(0,N,k):                                                                                   # its walls and the belt, in short pieces
        (x0,_,z0),(x1,_,z1)=at(i,0,0),at(i+k,0,0); L=math.hypot(x1-x0,z1-z0)
        for u in(-RWD-1,RWD+1): a,b=at(i,u,0),at(i+k,u,0); l=math.hypot(b[0]-a[0],b[2]-a[2]); t=math.degrees(math.atan2(-(b[2]-a[2]),b[0]-a[0])); s.solid(((a[0]+b[0])/2,1.3,(a[2]+b[2])/2),(l+.6,2.6,2.0),t)
        t=math.degrees(math.atan2(-(z1-z0),x1-x0)); p=s.x.p(((x0+x1)/2,.85,(z0+z1)/2)); d=s.x.p((x1,0,z1)); e=s.x.p((x0,0,z0)); H.plan.setdefault('belt',[]).append([round(v,3) for v in p]+[round(L+1.2,2),1.7,RWD*2,round(s.turn+t,3),round((d[0]-e[0])/L,4),round((d[2]-e[2])/L,4)])
    H.plan['river']=[[round(v,2) for v in s.x.p((x,1.5,z))] for x,z in WAY]
def bridge(s):
    """over the river along Z: the top is high enough to drift under. Its middle is the middle of the river."""
    Y,a,b,w=10.5,11.0,35.0,13.0; m=Mesh(); prof=[(-b,0),(-a,Y),(a,Y),(b,0)]
    for (z0,y0),(z1,y1) in zip(prof,prof[1:]):
        n=max(1,int(abs(z1-z0)/4)); 
        for i in range(n):
            q=lambda t:(y0+(y1-y0)*t,z0+(z1-z0)*t); (p,r),(p1,r1)=q(i/n),q((i+1)/n); c=mix(COAT,WHITE,.22) if i%2 else COAT; V=[(-w,p+.05,r),(w,p+.05,r),(w,p1+.05,r1),(-w,p1+.05,r1)]; m.poly(V if turned(V,(0,99,r)) else V[::-1],c); V=[(-3,p+.10,r),(3,p+.10,r),(3,p1+.10,r1),(-3,p1+.10,r1)]; m.poly(V if turned(V,(0,99,r)) else V[::-1],GOLD if i%2 else mix(GOLD,WHITE,.3))
    for e in(-1,1):
        x=e*(w+.8)
        for tri in([(-b,0),(-a-3,0),(-a-3,Y-3),(-a,Y)],[(b,0),(a+3,0),(a+3,Y-3),(a,Y)],[(-a-3,Y-3),(-a,Y),(a,Y),(a+3,Y-3)]):
            for f in(1,-1): q=[(x,y,z) for z,y in tri]; eye=(x+f*99,5,0); m.poly(q if turned(q,eye) else q[::-1],mul(COAT,.72 if f==e else .6))
        m.tube([(x,2.9,-b),(x,Y+3.1,-a),(x,Y+3.1,a),(x,2.9,b)],.7,GOLD,8)
        for k in range(13):
            z=-b+2*b*k/12; y=Y if abs(z)<a else Y*(b-abs(z))/(b-a); m.cyl((x,y-.2,z),(x,y+3.0,z),.42,BRASS,n=7)
        for z in(-b,b): m.sheets((x,3.0,z),(3.4,6,3.4),WHITE,'bolt',3.4); m.box((x,6.3,z),(4.4,1,4.4),GOLD); stack(m,x,6.8,z,1.5,2.4,3,seed=int(z))
        coin(m,T(x+e*.9,Y-1.0,0)@RY(e*90),3.4,.8,COIN,'face')
    V=[(-w,Y-1.5,-a-2),(w,Y-1.5,-a-2),(w,Y-1.5,a+2),(-w,Y-1.5,a+2)]; m.poly(V if turned(V,(0,-99,0)) else V[::-1],DEEP); [m.poly([(-w,0,z),(w,0,z),(w,Y-2.6,z),(-w,Y-2.6,z)][::(1 if z<0 else -1)],DEEP) for z in(-a-3,a+3)]
    s.put(m); s.solid((0,Y-.85,0),(2*w+2,1.7,2*a+.4)); [s.slope((0,Y,e*a),(0,0,e*b),2*w+2) for e in(-1,1)]
    for e in(-1,1):
        s.solid((e*(w+.8),Y+1.5,0),(1.4,4.4,2*a))
        for f in(-1,1):
            for k in range(4): z=a+(b-a)*(k+.5)/4; y=Y*(b-z)/(b-a); s.solid((e*(w+.8),y/2+1.6,f*z),(1.4,y+4.2,(b-a)/4+.2))
            s.solid((e*(w+.8),3,f*b),(3.4,8,3.4))
    for f in(-1,1): s.solid((0,(Y-3.4)/2,f*(a+4.6)),(2*w,Y-3.4,2.4)); s.light((0,Y+8,f*16),WARM,.8,320); s.light((0,6,f*36),WARM,.6,260)
# ================================ the pig, the press and the machines
def pig_():
    """it has eaten since 1926 and never given anything back. It looks along +Z and stands on 0."""
    m=Mesh(); m.ball((0,16,0),(12.6,11,15.4),PIG,26,16); [m.ring((0,16,z),math.sqrt(max(0,1-(z/15.4)**2))*12.0,.55,BRASS,30,6,'z') for z in(-8,7)]
    for a in(-1,1):
        for b in(-1,1): m.cyl((a*7,0,b*8),(a*6.4,8,b*7.4),3.1,SNOUT,r2=3.6,n=14); m.cyl((a*7,0,b*8),(a*7,1.6,b*8),3.5,BLACK,n=14)
        with m.at(T(a*7.4,26,6)@RZ(a*-24)@RX(-14)): m.slab([(-3.4,0),(3.4,0),(a*1.2,7.4)],-.7,.7,PIG,SNOUT); m.slab([(-2.1,.6),(2.1,.6),(a*.8,5.2)],.7,.9,hexc('c98a98'))
        m.ball((a*4.9,20.6,12.0),(2.6,2.2,1.5),INK,12,7); m.ball((a*4.9,20.5,12.9),(1.9,1.6,1.1),RED,10,6); m.ball((a*4.7,20.9,13.8),(.5,.5,.3),WHITE,6,4)
        with m.at(T(a*4.9,23.2,13.0)@RZ(a*24)): m.box((0,0,0),(6.0,1.6,2.0),mul(SNOUT,.7))
    m.cyl((0,15,12),(0,14.6,18.6),5.0,SNOUT,r2=5.4,n=20,capcol=mix(SNOUT,WHITE,.25)); m.ring((0,14.6,18.6),5.2,.6,GOLD,22,6,'z'); [m.ball((a*1.9,14.8,18.9),(1.0,1.6,.5),INK,8,5) for a in(-1,1)]; m.box((0,7.6,13.2),(7.2,1.9,1.0),INK,bev=0); [m.box((-2.8+k*1.4,7.6,13.8),(.9,1.5,.3),WHITE,bev=0) for k in range(5)]
    m.box((0,26.8,-1),(2.6,1.2,11.6),GOLD); m.box((0,27.3,-1),(1.5,.5,9.8),INK,bev=0); necktie(m,T(0,6.6,15.0)@RX(8),6.2); pts=[(1.6*math.cos(t*.9),17+1.6*math.sin(t*.9),-15-t*.5) for t in range(13)]; m.tube(pts,.6,SNOUT,6)
    return m
def press(s):
    """it makes money, and it makes noise"""
    m=Mesh(); ledge(m,52,46,5); [m.sheets((a*20,38,b*13),(6.4,64,6.4),WHITE,'rust',6.4) for a in(-1,1) for b in(-1,1)]; m.box((0,72,0),(54,10,40),DEEP); m.box((0,77.6,0),(50,2,36),GOLD); glare(m,T(0,70,19.6),2.6); m.cyl((0,78,0),(0,92,0),9,COAT,n=20); m.ring((0,92,0),9,1,GOLD,22,6); gear(m,(-13,82,8),8,BRASS,12,2.4); gear(m,(13,84,8),10,RUST,14,2.4); [(m.cyl((e*19,78,-10),(e*19,104,-10),3.6,DARK,n=12),m.ring((e*19,104,-10),3.6,.7,GOLD,14,5)) for e in(-1,1)]
    m.box((0,9,0),(30,6,28),IRON); m.box((0,12.4,0),(26,1.2,24),RIM); coin(m,T(0,13.4,0)@RX(-90),9.6,1.2)
    s.put(m); s.move('stamp','Stamp',(0,15,0)); m=Mesh(); board(m,44,9,0); s2=at_(m,T(0,58,20)); s.put(s2); s.flash(['MINT CONDITION','WE MAKE MONEY','YOU DO NOT'],(0,58,21.6),42,7.4); s.bulbs(edge(46,11,0,58,21.2,3),.72)
    s.solid((0,40,0),(54,80,46)); s.light((0,22,34),WARM,1.1,500); s.light((0,62,44),WARM,.9,1200); s.light((34,50,20),(.8,1,.85),.7,1200)
LINES=['PAY TO SEE','PAY MORE','NO CASH','SMILE: $5','THANK YOU','FEE: YES','SORRY. NOT SORRY.','INSERT ARM']
def machine(s,n):
    """a cash machine. It only takes."""
    m=Mesh(); m.box((0,.4,0),(9.6,.8,8),DARK); m.box((0,6.4,-.4),(8.6,11.6,6.6),COAT if n%2 else DEEP,bev=.5); m.slab([(-4.3,12),(4.3,12),(3.4,15.2),(-3.4,15.2)],-3.4,2.6,GOLD); scowl(m,T(0,15.4,.6),.62); m.box((0,8.8,3.0),(7.0,4.2,.7),DARK); m.box((0,8.8,3.3),(6.2,3.4,.4),hexc('20382c'),bev=0); m.slab([(-3.6,4.6),(3.6,4.6),(3.6,5.4),(-3.6,5.4)],2.6,5.2,RIM)
    for i in range(3): [m.box((-2.2+i*1.1,5.7,3.3+j*.75),(.8,.4,.5),CREAM,bev=0) for j in range(2)]
    m.box((2.2,5.6,3.8),(1.6,.4,.5),INK,bev=0); m.box((0,2.6,3.0),(5.0,1.2,.6),INK,bev=0); m.box((0,2.5,3.5),(4.0,.25,1.2),BILL,bev=0); s.put(m); s.flash([LINES[n%8],LINES[(n+3)%8]],(0,8.8,3.56),5.8,2.6,'amber',0,1.3+n*.17); s.solid((0,8,-.2),(9.6,16,7.4)); s.light((0,9,10),(.8,1,.75),.9,110)
    p=s.x.p((0,0,7.2)); q=s.x.p((0,16.5,1)); H.plan.setdefault('teller',[]).append([round(v,2) for v in p+q])
# ================================ laying it out
SHOPS=((-44,135,90,'PENNY PINCHERS','YOU WILL FEEL THE PINCH',hexc('c9763a'),pinch,g_claws,['OUCH','PINCH']),(-44,177,90,'THE LATE FEE','CLOCKS THAT RUN FAST',hexc('4f79a8'),late,g_clocks,['LATE','LATER']),
    (44,135,-90,'TIGHT WALLETS','GUARANTEED NOT TO OPEN',hexc('8a5f4a'),wallet,g_wallets,['SHUT','STAY\nSHUT']),(44,177,-90,'LOAN SHARKS','WE BITE BACK',hexc('5b6f8c'),shark,g_loans,['LOANS','CHOMP']),
    (-164,74,90,'SHORT CHANGE','COUNT IT. WE DID NOT.',hexc('6b5a8c'),short,g_change,['LESS','EVEN\nLESS']),(164,74,-90,'MONEY TO BURN','STOVES THAT EAT CASH',hexc('a8404e'),stove,g_fire,['HOT\nCASH','ASH']))
def lay():
    the_vault(Spot(0,-110)); river(Spot(0,0))
    for x,z,t in((0,Z1,0),(0,Z0,0),(-RX_,17,90),(RX_,17,90)): bridge(Spot(x,z,t))
    for x,z,t,name,line,coat,top,goods,signs in SHOPS:
        A=Spot(x,z,t); shop(A,name,line,coat,top,goods,signs); y=36.4
        if top is pinch: [A.move('claw','Claw',(0,y+9,-13),0,1.0,e) for e in(-1,1)]
        if top is late: A.move('clock','HandL',(0,y+16,-8.2),0,1.0,1.9); A.move('clock','HandS',(0,y+16,-7.8),0,1.0,.16)
    coin_tower(Spot(-142,152,140,1.0),['A PENNY SAVED\nIS OURS','COUNTING...\nCOUNTING...'],'COUNTING HOUSE'); register_tower(Spot(142,152,-140,1.05),['NO SALE','TOTAL: TOO MUCH','THANK YOU. PAY AGAIN.'],'CASH OR CASH')
    safe_tower(Spot(-172,-134,42,1.12),['SAFE AND SORRY','PLAYING IT SAFE'],''); bead_tower(Spot(172,-134,-42,1.0),['DEPT. OF LONG DIVISION','CARRY THE ONE. HIDE IT.'],'COUNT ON US')
    register_tower(Spot(-218,20,90,.74),['NO REFUNDS','NO CHANGE'],'CHANGE? NO.'); coin_tower(Spot(218,20,-90,.74),['TIME IS MONEY\nPAY UP','SPARE A\nMILLION?'],'PETTY CASH')
    A=Spot(-192,-40,90); press(A); m=Mesh(); B=Spot(0,0); pts=[(-166,22,-34),(-140,17,-33),(-112,12,-31)]
    for (a,b) in zip(pts,pts[1:]): m.cyl(a,b,3.4,COPPER,n=14); [m.ring(mix(a,b,f),3.5,.5,GOLD,14,5,'x') for f in(.1,.9)]
    m.cyl(pts[-1],(-108,9.6,-30.6),3.6,BRASS,r2=5.2,n=16); m.cyl((-140,0,-33),(-140,14,-33),1.6,IRON,n=9); m.sheets((-166,16,-34),(10,16,14),WHITE,'bolt',5); B.put(m); B.move('fall','CoinBit',(-107,9.4,-30.6),0,1.0,8); B.solid((-140,8,-33),(3.4,16,3.4)); B.solid((-166,12,-34),(10,24,14))
    A=Spot(194,-40,-90); m=Mesh(); m.sheets((0,10,-6),(80,20,4),WHITE,'rust',7.0); m.box((0,20.8,-6),(83,2,6),GOLD); [(m.sheets((e*40,12,-5),(6,24,7),WHITE,'bolt',6.0),m.box((e*40,24.8,-5),(8,2,9),GOLD),beacon(m,(e*40,25.6,-5),2.3)) for e in(-1,1)]; A.put(m); A.solid((0,12,-6),(86,24,6)); C=Spot(194,-40,-90); C.x=A.x@T(0,10,-4); billboard(C,['GRAB & GO AWAY','YOUR MONEY. OUR MACHINE.'],56,9,19)
    for n in range(6): C=Spot(194,-40,-90); C.x=A.x@T((n-2.5)*12.4,0,0); machine(C,n)
    # the pig on its island, on a coin that is as big as a house
    A=Spot(0,17); R=26.0
    for n in range(24):
        for r0,r1,c,y in((0,R*.56,COIN,.14),(R*.56,R*.62,EDGE_,.14),(R*.62,R*.93,COIN,.14),(R*.93,R,mix(COIN,WHITE,.3),.14)): V=[A.x.p((r*math.sin(t),y,r*math.cos(t))) for r,t in((r0,2*PI*n/24),(r1,2*PI*n/24),(r1,2*PI*(n+.5)/24),(r1,2*PI*(n+1)/24),(r0,2*PI*(n+1)/24))]; city_base.floor_('square',V[1:] if r0==0 else V,c,'plain')
    m=Mesh(); m.lathe([(17,0),(17,1.6),(15.6,2.4),(0,2.4)],STEEL,32); m.ring((0,1.9,0),16.8,.6,GOLD,36,6); [m.box((0,1.2,e*17.0),(15,2.6,1.6),INK) for e in(-1,1)]; A.put(m); A.words('FEED ME',(0,1.3,17.95),12,1.7); A.words('NO WITHDRAWALS',(0,1.3,-17.95),13.4,1.3,'amber',180)
    A.solid((0,9,0),(26,18,32)); A.solid((0,1.2,0),(33,2.4,14)); A.solid((0,1.2,0),(26,2.4,26),45); A.move('pig','Pig',(0,2.4,0)); [A.light((e*16,26,26),WARM,.9,800) for e in(-1,1)]; A.light((0,20,-28),WARM,.8,700)
    # the floor, the road, the lamps and the boards
    G=mix((222,230,222),COAT,.20); street(-240,240,-198,195,G,'pave',.05); street(-22,22,116,206,ROAD,'grey',.12); [street(e*22.7-.7,e*22.7+.7,116,206,GOLD,'plain',.16) for e in(-1,1)]; [street(-.7,.7,120+i*12,127+i*12,GOLD,'plain',.17) for i in range(7)]
    street(-104,104,-32,66,mix(G,WHITE,.25),'pave',.10)
    for e in(-1,1): street(min(e*153,e*190),max(e*153,e*190),6,28,ROAD,'grey',.12); [street(min(e*153,e*190),max(e*153,e*190),z-.6,z+.6,GOLD,'plain',.16) for z in(6,28)]
    for x,z in[(e*28,z) for e in(-1,1) for z in(156,118)]+[(e*50,z) for e in(-1,1) for z in(-16,50)]+[(e*88,17+f*26) for e in(-1,1) for f in(-1,1)]+[(e*152,-4) for e in(-1,1)]+[(e*30,-74) for e in(-1,1)]+[(e*150,100) for e in(-1,1)]:
        q=Spot(x,z); p=q.x.p((0,0,0)); q.light((0,11,0),WARM,.95,260); bit('Lamp',p[0],p[2],inward(ANGLE),1.0); q.solid((0,6,0),(2.6,12,2.6))
    for x,z in((-118,-78),(118,-78),(-86,104),(86,104),(-70,17+34),(70,17+34),(-70,-17),(70,-17),(-218,104),(218,104)): p=Spot(x,z).x.p((0,0,0)); bit('Tree',p[0],p[2],x*3,1.1); Spot(x,z).solid((0,8,0),(9,16,9))
    for x,z,t,w in((-29,166,60,'EVERYTHING\nMUST GO\n(UP)'),(29,148,-60,'SAVE!\nOUR MONEY,\nNOT YOURS'),(-29,124,50,'FREE HUGS\n$4 EACH'),(30,170,-50,'2 FOR THE\nPRICE OF 3'),(-34,44,150,'NO COINS\nIN THE\nRIVER.\nJUST KIDDING.'),(36,-14,-20,'DO NOT\nTICKLE\nTHE PIG'),(-60,-84,20,'SORRY,\nWE ARE\nCLOSED-\nFISTED'),(62,-84,-20,'TIPS\nREQUIRED')): easel(Spot(x,z,t,1.15),w)
finish(lay)
# ================================ what moves, each on its own
bit_('VaultWheel',wheel_(20)); bit_('Knob',knob_(10)); bit_('Pig',pig_()); m=Mesh(); coin(m,X(),19,4.2,COPPER,None); [glare(m,T(0,0,e*1.4)@(X() if e>0 else RY(180)),3.5) for e in(-1,1)]; bit_('Penny',m); m=Mesh(); coin(m,X(),5.2,1.0); bit_('BigCoin',m)
m=Mesh(); coin(m,X(),1.5,.42,mark=None); bit_('CoinBit',m)
Q=random.Random(5)
for k in 'ABC':                                                                                              # a piece of the river, five units of it
    m=Mesh()
    for i in range(16): u=-RWD+1.6+(2*RWD-3.2)*((i*7)%16)/15.0; c=mix(COIN,(COPPER,RIM)[Q.randrange(2)],.55*Q.random()**2); t=T(u,.2+Q.random()*.5,Q.uniform(-2.6,2.6))@RY(Q.uniform(0,360))@RX(-90+Q.uniform(-24,24)); r=Q.uniform(1.5,2.1); low=mul(c,.72); m.push(t); m.cyl((0,0,-.2),(0,0,.25),r,low,n=10,capcol=c); m.cyl((0,0,.25),(0,0,.34),r*.66,mix(c,WHITE,.22),n=8); m.__exit__()
    bit_('Flow'+k,m)
for name,c in(('BeadA',COAT),('BeadB',COIN),('BeadC',TAPE)):
    m=Mesh()
    with m.at(RZ(90)): m.lathe([(1.2,-3.0),(3.6,-1.6),(4.6,0),(3.6,1.6),(1.2,3.0)],c,16); m.ring((0,0,0),4.5,.3,mix(c,WHITE,.35),18,5)
    bit_(name,m)
m=Mesh(); m.cyl((0,0,0),(0,8,0),10.6,IRON,n=24); m.ring((0,.8,0),10.6,.9,GOLD,26,6); m.ring((0,7.4,0),10.6,.8,GOLD,26,6); m.cyl((0,8,0),(0,16,0),7.4,DARK,r2=5,n=18); m.cyl((0,16,0),(0,58,0),4.0,RIM,n=14); scowl(m,T(0,12,5.4),.9); bit_('Stamp',m)
m=Mesh(); m.tube([(0,0,0),(8.4,6,0),(9.4,14,0),(5.6,20,0)],[1.9,2.2,2.0,1.1],RED,11); m.ball((9.2,10.5,0),(3.2,5.4,2.4),RED,14,8); m.ball((0,0,0),(2.5,2.5,2.5),GOLD,12,7); [m.ball((7.6-k*.5,12.6+k*2.4,0),(.9,.9,.9),WHITE,7,4) for k in range(3)]; bit_('Claw',m)
m=Mesh(); m.box((0,4.4,0),(.9,10,.4),INK); m.cyl((0,0,-.2),(0,0,.5),1.1,RED,n=12); bit_('HandL',m); m=Mesh(); m.box((0,2.8,0),(1.3,7,.4),INK); m.cyl((0,0,-.2),(0,0,.5),1.0,GOLD,n=12); bit_('HandS',m)
save()
