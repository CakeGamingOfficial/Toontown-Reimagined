"""Hard Sell Heights, the Sellbot corner of the Cog Nation city: a street of pushy shops, a square that is a telephone dial,
four towers, a used car lot, a court of telephone booths and the Call Center at the end.
python hard_sell.py "<assets/cog_nation>"     Panda's Python will do. It writes hard_sell.glb, hard_sell.json and hard_sell_bits.glb.
Its own axes: the middle of the district is 0, +Z looks at Chairman Tower and a Toon comes in from there."""
import sys,os
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import city_base
from city_base import *
TEX['glass']={'blend':.30,'tile':8.0}
ANGLE=DISTRICTS[0][0]; COAT=hexc('a8404e'); DEEP=hexc('6e2b36'); ROSE=hexc('d9596a'); PINK=hexc('f0919a'); BLACK=hexc('2b2d3a'); LITE=hexc('fff0b0'); NIGHT=hexc('343a52'); RIM=hexc('d4dbe6')
H=City('hard_sell'); H.dark=.47; H.lights=list(city_base.P.lights); lay_out(H); P=H; H.found=False
class Spot:
    """a place to build at: a mesh is put down here and words, walls and lights are given in its own measures"""
    def __init__(s,x,z,turn=0.0,big=1.0,y=0.0):
        ox,oz=pt(LOT,ANGLE); s.turn=inward(ANGLE)+turn; s.big=big; s.x=T(ox,0,oz)@RY(inward(ANGLE))@T(x,y,z)@RY(turn)@S(big)
    def put(s,m,key=None): p=s.x.p((0,0,0)); H.put(key or 'sell_'+cell(p[0]*3,p[2]*3),m,s.x)
    def words(s,text,at,w,h,ink='amber',turn=0.0): H.label(text,s.x.p(at),s.turn+turn,w*s.big,h*s.big,ink)
    def flash(s,texts,at,w,h,ink='amber',turn=0.0,beat=1.6): p=s.x.p(at); H.plan.setdefault('flash',[]).append([texts]+[round(v,2) for v in(p[0],p[1],p[2],s.turn+turn,w*s.big,h*s.big)]+[ink,beat])
    def solid(s,at,d,turn=0.0): p=s.x.p(at); H.box(p[0],p[1],p[2],d[0]*s.big,d[1]*s.big,d[2]*s.big,s.turn+turn)
    def light(s,at,c=WARM,k=.9,far=420.0): p=s.x.p(at); H.found or H.lights.append((p[0],p[1],p[2],c,k,far))
    def move(s,kind,part,at,turn=0.0,big=1.0,*more): p=s.x.p(at); H.plan.setdefault(kind,[]).append([part]+[round(v,3) for v in(p[0],p[1],p[2],s.turn+turn,s.big*big)]+list(more))
    def slope(s,top,foot,w): H.plan.setdefault('slope',[]).append([round(v,2) for v in s.x.p(top)+s.x.p(foot)]+[w*s.big])
    def bulbs(s,pts,r=.55,c=LITE):
        """lamps that take turns: the dim ones are always there, and the two bright sets are shown in turn"""
        for n,p in enumerate(pts):
            m=Mesh(); m.ball(p,(r*.9,)*3,hexc('8a5f3a'),6,4); H.ck('bulb_base').merge(at_(m,s.x)); m=Mesh(); m.ball(p,(r*1.25,)*3,c,6,4); H.ck('bulbs_a' if n%2 else 'bulbs_b').merge(at_(m,s.x))
def at_(m,x):
    o=Mesh()
    with o.at(x): o.merge(m)
    return o
def edge(w,h,x=0,y=0,z=0,gap=2.4):
    """points all the way round a board"""
    nx,ny=max(2,int(round(w/gap))),max(1,int(round(h/gap))); a,b=w/2,h/2
    return [(x-a+w*i/nx,y+b,z) for i in range(nx)]+[(x+a,y+b-h*i/ny,z) for i in range(ny)]+[(x+a-w*i/nx,y-b,z) for i in range(nx)]+[(x-a,y-b+h*i/ny,z) for i in range(ny)]
def horn(m,x,L,r,col=ROSE,hand=True):
    """a loudspeaker that shouts along +Z"""
    with m.at(x@RX(90)):
        m.lathe([(0,-L*.10),(r*.30,-L*.10),(r*.34,-L*.02),(r*.27,L*.05),(r*.30,L*.34),(r*.46,L*.62),(r*.72,L*.84),(r,L)],col,20); m.lathe([(r*.95,L),(r*.66,L*.84),(r*.38,L*.60),(r*.16,L*.40),(0,L*.38)],DEEP,20)
        m.ring((0,L,0),r*.985,r*.065,GOLD,24,6); m.ring((0,L*.06,0),r*.30,r*.05,GOLD,16,5); m.ball((0,L*.46,0),(r*.17,L*.10,r*.17),GOLD,10,6)
    if hand:
        with m.at(x): m.tube([(0,-r*.25,L*.02),(0,-r*.85,L*.05),(0,-r*.95,L*.22),(0,-r*.32,L*.34)],r*.075,BLACK,7)
def driver(m,x,r):
    """the round part of a loudspeaker. The middle of it moves, and is set down by the game."""
    with m.at(x):
        m.cyl((0,0,-.2),(0,0,.5),r*1.12,RIM,n=24); m.ring((0,0,.5),r*1.02,r*.10,GOLD,26,6,'z'); m.cyl((0,0,.45),(0,0,.62),r*.95,BLACK,n=24)
        for k in range(8): a=k*PI/4+.2; m.ball((r*1.07*math.cos(a),r*1.07*math.sin(a),.55),(r*.055,r*.055,r*.05),DARK,6,4)
def phone_dial(m,x,r,face=True):
    """what lies under the wheel of a telephone. The wheel itself moves."""
    with m.at(x):
        m.cyl((0,0,-1.0),(0,0,.4),r*1.16,BLACK,n=36); m.ring((0,0,.4),r*1.10,r*.055,GOLD,40,7,'z'); m.cyl((0,0,.3),(0,0,.6),r*1.04,CREAM,n=36)
        if face: m.cyl((0,0,.5),(0,0,2.0),r*.40,BLACK,n=24); m.ring((0,0,2.0),r*.40,r*.035,GOLD,26,6,'z'); glare(m,T(0,-r*.03,.8+r*.02),r*.088)
def fingers(r):
    """the wheel with ten holes in it"""
    m=Mesh(); n,k=10,12
    for i in range(n):
        a0=2*PI*i/n; mid=a0+PI/n; c=(r*.70*math.cos(mid),r*.70*math.sin(mid)); q=r*.175; O,I=[],[]
        for j in range(k):
            t=2*PI*j/k; d=(math.cos(mid+t),math.sin(mid+t)); I.append((c[0]+q*d[0],c[1]+q*d[1])); far=r*.5; best=far      # out to the edge of this tenth of the wheel
            for s in range(1,61):
                u=far*s/60; X_,Y_=c[0]+u*d[0],c[1]+u*d[1]; R_,A_=math.hypot(X_,Y_),(math.atan2(Y_,X_)-mid+3*PI)%(2*PI)-PI
                if R_>r or R_<r*.42 or abs(A_)>PI/n: best=u; break
            O.append((c[0]+best*d[0],c[1]+best*d[1]))
        for j in range(k):
            e=(j+1)%k; m.poly([I[j]+(1.0,),O[j]+(1.0,),O[e]+(1.0,),I[e]+(1.0,)],RIM); m.poly([I[j]+(0,),I[j]+(1.0,),I[e]+(1.0,),I[e]+(0,)],DIM)
        m.ring((c[0],c[1],1.0),q,r*.018,GOLD,14,5,'z')
    m.ring((0,0,.7),r*.99,r*.03,GOLD,40,6,'z'); m.ring((0,0,.7),r*.43,r*.025,GOLD,30,6,'z'); return m
def digits(s,at,r,big=1.0,turn=0.0):
    for i in range(10): a=math.radians(60-36*i+18)+0; s.words('1234567890'[i],(at[0]+r*.70*math.cos(a),at[1]+r*.70*math.sin(a),at[2]),r*.24,r*.24,'red',turn)
def handset(L,r,col=COAT):
    """what you pick up, across X. Its middle is the origin."""
    m=Mesh(); a=L/2; m.tube([(-a*.86,-r*.2,0),(-a*.66,r*1.5,0),(-a*.3,r*2.3,0),(0,r*2.5,0),(a*.3,r*2.3,0),(a*.66,r*1.5,0),(a*.86,-r*.2,0)],r,col,14)
    for s in(-1,1):
        m.ball((s*a*.86,r*.2,0),(r*1.35,r*1.35,r*1.35),col,14,9)
        with m.at(T(s*a*.86,0,0)): m.lathe([(0,-r*1.9),(r*1.75,-r*1.9),(r*2.0,-r*1.7),(r*2.0,-r*1.1),(r*1.5,-r*.3),(r*1.1,r*.4)],mul(col,.9),20); m.ring((0,-r*1.5,0),r*2.0,r*.16,GOLD,22,6); [m.ball((r*1.0*math.cos(t),-r*1.92,r*1.0*math.sin(t)),(r*.22,r*.08,r*.22),INK,6,4) for t in(PI*j/3 for j in range(6))]
    m.cyl((-a*.22,r*2.42,0),(-a*.16,r*2.48,0),r*1.14,GOLD,n=14); m.cyl((a*.16,r*2.48,0),(a*.22,r*2.42,0),r*1.14,GOLD,n=14); return m
def board(m,w,h,y,z=0.0,col=None):
    """a sign with a frame that bulbs fit on"""
    m.box((0,y,z-.3),(w+4.4,h+4.4,2.2),col or DEEP); m.box((0,y,z+.7),(w+1.4,h+1.4,.7),GOLD); m.box((0,y,z+1.0),(w,h,.5),INK,bev=0)
def suitdoor(m,x,w,h,coat):
    with m.at(x): [m.merge(leaf_(w,h,s,coat)) for s in(-1,1)]; frame(m,w,h,IRON,0,1.1,1.8)
def necktie(m,x,h,col=TAPE,band=GOLD):
    """hangs down from the origin"""
    with m.at(x@S(h/20.0)):
        plate(m,[(-2.3,0),(2.3,0),(1.5,-3.2),(-1.5,-3.2)],0,1.9,mix(col,WHITE,.14)); plate(m,[(-1.5,-3.2),(1.5,-3.2),(3.6,-16.6),(0,-20),(-3.6,-16.6)],.1,1.4,col)
        for k in range(3): y=-6.4-k*3.6; w=1.75+k*.56; plate(m,[(-w,y-.7),(w,y+1.0),(w+.1,y-.3),(-w-.1,y-2.0)],1.35,1.6,band)
def price(m,x,s=1.0,col=GOLD):
    """a price tag on a string"""
    with m.at(x@S(s)): plate(m,[(-5,-3),(3,-3),(5.5,0),(3,3),(-5,3)],0,.5,col); plate(m,[(-4.3,-2.4),(2.8,-2.4),(4.7,0),(2.8,2.4),(-4.3,2.4)],.5,.6,CREAM); m.ring((3.4,0,.6),.6,.16,DARK,10,5,'z'); m.tube([(3.4,0,.3),(6.0,2.2,-.2),(6.6,5,-.5)],.12,INK,5)
# ================================ the towers
def brick_phone(s,signs,words,coat=NIGHT):
    """a portable telephone, the first kind, twelve floors of it"""
    m=Mesh(); m.sheets((0,3,0),(64,6,40),WHITE,'rust',6.4); m.box((0,6.6,0),(62,1.6,38),GOLD); m.box((0,74,-1),(52,134,30),coat,bev=2.2); block(m,(0,70,-1),(53.6,112,25),WIN_,'windows',26.0)
    for e in(-1,1): m.sheets((e*25,74,13.2),(5.4,132,3.6),WHITE,'bolt',5.4); m.box((e*25,142,0),(6.4,3,34),GOLD); gear(m,(e*25,132,15),4.2,BRASS,10,1.6)
    m.box((0,126,14.6),(41,22,2.6),DEEP); m.box((0,126,16.0),(38.6,19.6,.6),INK,bev=0); glare(m,T(0,125.4,15.6),3.3)
    for e in(-1,1): [m.box((e*15.6,119+k*4.4,16.5),(5.6,1.8,.5),DIM,bev=0) for k in range(4)]
    m.box((0,98,14.6),(43,24,2.6),DARK); m.box((0,98,16.0),(39,20,.6),hexc('20382c'),bev=0)
    for j in range(4):
        for i in range(3):
            x,y=(i-1)*13.2,77-j*12.4; red=j==3 and i!=1; c=(TAPE if i else hexc('3f8a60')) if red else CREAM; m.box((x,y,15.2),(11.6,10.4,2.0),DARK,bev=.4); m.box((x,y+.3,16.9),(10.0,8.8,2.2),c,bev=.9)
            s.words('1234567890'[(j*3+i)%10] if not red and j<3 else('0' if j==3 and i==1 else('SELL' if i else 'YELL')),(x,y+.3,18.15),8.6,5.0 if not red else 3.4,'red' if not red else 'cream')
    suitdoor(m,T(0,7.4,14.6),16,20,COAT); m.slab([(-12,27.6),(12,27.6),(9.6,31.6),(-9.6,31.6)],13,23,ROSE); m.box((0,27.4,22.6),(24.6,1.2,1.2),GOLD)
    for k in range(4): m.box((0,1.0+k*1.9,26.5-k*1.9),(24-k,2.0,7.6),RIM,bev=.3)
    m.cyl((-17,142,-4),(-17,200,-4),3.4,BLACK,r2=2.2,n=14); m.ball((-17,201,-4),(3.6,3.6,3.6),RED,12,8); [m.ring((-17,y,-4),3.3,.6,GOLD,14,5) for y in(146,160,174)]; m.box((8,144.6,-2),(28,5,18),DEEP); horn(m,T(8,151,-2),15,7); [m.ring((-17,201,-4),r,.5,GOLD,24,5,'z',(20,160)) for r in(8,12,16)]
    s.put(m); s.flash(signs,(0,98,16.6),37,18,'amber'); s.words(words,(0,29.6,23.4),20,2.4); s.bulbs(edge(41,22,0,98,16.6,3.4),.8); s.solid((0,80,0),(64,160,40)); s.solid((0,4,24),(26,8,14)); s.light((0,24,34)); s.light((0,98,44),(1,.8,.6),.7,1200); s.light((0,150,40),(1,.6,.6),.7,1500)
WIN_=(232,214,222)
def speaker_tower(s,signs,words):
    """loudspeakers piled on each other until the neighbors moved out"""
    m=Mesh(); m.sheets((0,3,0),(66,6,58),WHITE,'rust',6.6); m.box((0,6.6,0),(64,1.6,56),GOLD); y=7.4
    for n,(w,h,d,t) in enumerate(((56,48,46,0),(48,38,40,5),(40,32,34,-6),(30,24,26,7))):
        with m.at(T(0,y,0)@RY(t)):
            c=(DEEP,COAT,NIGHT,COAT)[n]; m.box((0,h/2,0),(w,h,d),c,bev=1.4); m.box((0,h-.4,0),(w+1.6,1.8,d+1.6),GOLD); [m.sheets((a*(w/2-1),h/2,b*(d/2-1)),(3.6,h-.6,3.6),WHITE,'bolt',3.6) for a in(-1,1) for b in(-1,1)]
            A=Spot.__new__(Spot); A.x=s.x@T(0,y,0)@RY(t); A.turn=s.turn+t; A.big=s.big; r=min(w*.30,h*.36)
            for q,wide,deep in((0,w,d),(90,d,w),(180,w,d),(270,d,w)):
                if n==0 and q==0: continue
                with m.at(RY(q)): driver(m,T(0,h*.50,deep/2),min(r,wide*.34)); [driver(m,T(e*wide*.35,h*.84,deep/2),wide*.065) for e in(-1,1)]
                v=RY(q).p((0,h*.50,deep/2+.7)); A.move('pulse','Cone',v,q,min(r,wide*.34),n*.7+q*.01)
            if n==0:
                suitdoor(m,T(0,0,d/2+.2),16,20,NIGHT); board(m,38,8,30,d/2+1)
                for e in(-1,1): driver(m,T(e*18.6,13,d/2),6.2); A.move('pulse','Cone',(e*18.6,13,d/2+.7),0,6.2,e*.8); driver(m,T(e*19,41,d/2),3.4)
                block(m,(0,h/2,-d/2-3),(w*.7,h*.8,5),WIN_,'windows',26.0)
        y+=h
    for a in range(4):
        with m.at(T(0,y,0)@RY(a*90+45)): m.cyl((0,0,8),(0,7,10),1.2,IRON,n=8); horn(m,T(0,11,6)@RX(-12),22,9.5,ROSE if a%2 else COAT)
    m.cyl((0,y,0),(0,y+22,0),3.4,DARK,n=12); glare(m,T(0,y+27,1),2.6); glare(m,T(0,y+27,-1)@RY(180),2.6); s.put(m)
    s.flash(signs,(0,37.4,24.9),36,6); s.bulbs(edge(40,10,0,37.4,24.6,2.9),.7); s.solid((0,80,0),(60,160,50)); s.light((0,20,42)); [s.light((e*50,90,30),(1,.66,.66),.8,1500) for e in(-1,1)]; s.light((0,60,60),WARM,.7,1400)
def candlestick(s,signs,words):
    """the telephone your grandfather was sold on, with offices all the way up"""
    m=Mesh(); m.lathe([(40,0),(40,5),(37,7),(36,7)],STEEL,36); m.lathe([(36,7),(36,30)],WIN_,36,mat='windows'); m.lathe([(37.6,30),(38.4,32),(37.4,34.6),(32,36.4),(20,41),(15,46),(14.4,48),(0,48)],COAT,36); m.ring((0,7.6,0),37,1.1,GOLD,40,6); m.ring((0,33,0),38.2,1.2,GOLD,40,6)
    m.cyl((0,46,0),(0,146,0),12.5,WIN_,r2=10.5,n=24,mat='windows'); [m.ring((0,y,0),12.9-(y-46)*.02,1.3,GOLD,26,7) for y in(50,80,112,142)]; [[m.cyl((13*math.cos(t),48,13*math.sin(t)),(11*math.cos(t),146,11*math.sin(t)),.9,DEEP,n=6) for t in(PI/4+PI/2*k for k in range(4))]]
    m.ball((0,156,0),(17,15,17),COAT,24,14); m.ring((0,147,0),11.6,2.0,GOLD,26,7); horn(m,T(0,157,8)@RX(-8),34,20,COAT,False); m.ball((0,171,-2),(8,6,8),GOLD,14,8); m.cyl((0,174,-2),(0,192,-2),.9,IRON,n=7); m.ball((0,193,-2),(2.6,2.6,2.6),RED,10,7)
    m.tube([(0,128,0),(-20,128,0),(-28,134,0),(-31,144,0)],2.0,GOLD,10); m.tube([(-24,132,-5),(-31,138,-5),(-37,138,-5)],1.1,GOLD,7)
    with m.at(T(-31,120,0)@RZ(6)): m.lathe([(0,-36),(10.5,-36),(11.5,-34),(11,-29),(6,-22),(4.6,-14),(4.6,14),(3.4,20),(0,21)],DEEP,20); [m.ring((0,y,0),q,.9,GOLD,20,6) for y,q in((-33,11.4),(-14,4.9),(13,4.9))]
    m.tube([(-31,140,0),(-40,152,-6),(-46,128,-12),(-44,80,-16),(-43,40,-16),(-38,6,-14)],.8,INK,7)
    phone_dial(m,T(0,20.5,35.5),11.6,False); glare(m,T(0,20.3,36.6),1.9); [m.ball((11.9*.72*math.cos(t),20.5+11.9*.72*math.sin(t),36.5),(1.4,1.4,.5),INK,8,4) for t in(2*PI*k/10 for k in range(10))]
    for e in(-1,1):
        with m.at(RY(e*38)): suitdoor(m,T(0,.2,36.2)@S(.9),13,16,NIGHT); m.slab([(-9,16.6),(9,16.6),(7,20),(-7,20)],35,42,ROSE); m.box((0,16.4,41.8),(18.6,1,1),GOLD)
    s.put(m); m=Mesh()
    with m.at(T(0,58,15)): board(m,42,13,0); [m.cyl((e*14,0,-1),(e*6,-2,-6),1.0,IRON,n=6) for e in(-1,1)]
    s.put(m); s.flash(signs,(0,58,16.6),40,11); s.bulbs(edge(44,15,0,58,16.2,3.0),.75); s.solid((0,24,0),(56,48,74)); s.solid((0,24,0),(74,48,56)); s.solid((0,24,0),(68,48,68),45); s.light((0,20,54)); s.light((0,74,48),WARM,.8,1500); [s.light((e*46,150,34),(1,.66,.66),.8,1800) for e in(-1,1)]
def horn_tower(s,signs,words):
    """an office that has the last word"""
    m=Mesh(); m.sheets((0,3,0),(60,6,54),WHITE,'rust',6.0); m.box((0,6.6,0),(58,1.6,52),GOLD); block(m,(0,62,0),(50,110,44),WIN_,'windows',26.0)
    for a in(-1,1):
        for b in(-1,1): m.sheets((a*24,62,b*21),(6.6,112,6.6),WHITE,'rust',6.6); m.box((a*24,119,b*21),(8.4,3,8.4),GOLD)
    for y in(44,82): m.box((0,y,0),(53,2.6,47),DEEP)
    m.box((0,118.4,0),(56,5,50),DARK); m.box((0,121.6,0),(50,2,44),GOLD); glare(m,T(0,103,22.4),3.4); necktie(m,T(0,92,23),44)
    for a in(-1,1): plate(m,[(a*.4,94),(a*13,94),(a*11,86),(a*1.4,80)],22.6,24.0,CREAM)
    for a in range(8): m.cyl((9*math.cos(a*PI/4),122,9*math.sin(a*PI/4)),(6.5*math.cos(a*PI/4),142,6.5*math.sin(a*PI/4)),.9,IRON,n=6)
    for y in(128,135): m.ring((0,y,0),8.2-(y-128)*.14,.6,GOLD,18,5)
    m.cyl((0,141,0),(0,144,0),10,DARK,n=20); m.ring((0,144,0),10,.8,GOLD,22,6); suitdoor(m,T(0,7.4,22.6),16,20,COAT); m.slab([(-12,27.6),(12,27.6),(9.6,31.6),(-9.6,31.6)],22,32,ROSE); m.box((0,27.4,31.6),(24.6,1.2,1.2),GOLD)
    for k in range(4): m.box((0,1.0+k*1.9,33.5-k*1.9),(24-k,2.0,7.6),RIM,bev=.3)
    for e in(-1,1):
        with m.at(T(e*25.4,64,0)@RY(e*90)): board(m,34,40,0); driver(m,T(0,-4,1.3),11); driver(m,T(0,13,1.3),4)
        s.move('pulse','Cone',(e*27.6,60,0),e*90,11,e*.4)
    s.put(m); s.move('roam','Horns',(0,144,0)); s.words(words,(0,29.6,32.4),20,2.4)
    with_=Mesh(); board(with_,40,11,0); s2=at_(with_,T(0,48,24)); s.put(s2); s.flash(signs,(0,48,25.6),38,9); s.bulbs(edge(42,13,0,48,25.2,3.0),.75); s.solid((0,80,0),(58,160,52)); s.solid((0,4,31),(26,8,14)); s.light((0,24,42)); s.light((0,60,56),WARM,.8,1500); [s.light((e*48,120,30),(1,.66,.66),.9,1900) for e in(-1,1)]
# ================================ the shops of the street
def shop(s,name,line,coat,topper,goods,signs=None,tall=34,w=42,d=34):
    """a shop front at z 0, standing back along -Z"""
    m=Mesh(); k=mul(coat,.64); m.sheets((0,1.3,-d/2),(w,2.6,d+1.6),WHITE,'rust',5.2); m.box((0,tall/2+2,-d/2),(w-1.2,tall-3,d-1.2),coat,bev=.8); block(m,(0,tall/2+6,-d/2-.4),(w-.9,tall*.42,d-.6),WIN_,'windows',26.0)
    for e in(-1,1): m.sheets((e*(w/2-2.1),tall/2+1,-.6),(4.2,tall,4.2),WHITE,'bolt',4.2); m.box((e*(w/2-2.1),tall+1.4,-.6),(5.4,1.8,5.4),GOLD); m.box((e*(w/2-2.1),1.6,-.4),(5.2,3.2,5.2),DARK)
    m.box((0,tall+.6,-d/2),(w+.8,2.4,d+1.2),DARK); m.box((0,tall+2.0,-d/2),(w-1,1.0,d-1),GOLD)
    door=-10.0; suitdoor(m,T(door,2.6,-.2),10.5,13.4,NIGHT)                                                  # the door is on the left and the window on the right
    m.box((7.2,10.3,-.4),(20.6,13.6,1.4),GOLD); m.box((7.2,10.3,.1),(19.0,12.0,1.0),hexc('ffdf98'),bev=0); m.box((7.2,4.0,1.2),(21,1.6,3.6),k)
    with m.at(T(7.2,4.8,1.6)): goods(m)
    for i in range(10): x=-w/2+4.4+(w-8.8)*(i+.5)/10; c=CREAM if i%2 else ROSE; q=(w-8.8)/20; m.poly([(x-q,17.2,6.6),(x+q,17.2,6.6),(x+q,20.8,.4),(x-q,20.8,.4)],c); m.poly([(x-q,17.2,6.6),(x-q,20.8,.4),(x+q,20.8,.4),(x+q,17.2,6.6)],mul(c,.5)); m.slab([(x-q,17.25),(x-q,16.0),(x-q*.5,15.2),(x+q*.5,15.2),(x+q,16.0),(x+q,17.25)],6.3,6.6,c)
    m.box((0,20.9,.6),(w-8,.9,1.2),GOLD); board(m,w-10,6.0,26.2,.4); topper(m,tall+2.4); s.put(m)
    s.words(name,(0,26.2,1.85),w-13,4.3); s.bulbs(edge(w-8.2,7.8,0,26.2,1.5,2.5),.52)
    b=Mesh(); b.box((7.2,2.0,3.2),(19,2.4,.6),INK); s.put(b); s.words(line,(7.2,2.0,3.6),18,1.5,'cream'); s.solid((0,tall/2,-d/2+.4),(w,tall,d+2.4)); s.light((-2,13,11),WARM,1.0,300); s.light((8,30,16),(1,.8,.7),.55,500)
    if signs:                                                                                                # one more sign that sticks out over the street
        m=Mesh(); x=w/2-2.1; m.box((x,29,5.6),(1.0,1.2,9),IRON)
        with m.at(T(x,23.5,7.4)@RY(90)): m.box((0,0,0),(9,9.6,1.4),DEEP); [m.box((0,0,q*.8),(7.6,8.2,.3),INK,bev=0) for q in(-1,1)]
        s.put(m); [s.flash(signs,(x+q*1.0,23.5,7.4),7.0,7.4,'amber',q*90,1.1) for q in(-1,1)]
def ice(m,y):
    with m.at(T(0,y,-14)): m.slab([(-15,0),(15,0),(11,12),(7,16),(-7,16),(-11,12)],-9,9,hexc('7fb4e0')); phone_dial(m,T(0,8,9.2),5.6,False); m.merge(at_(fingers(5.6),T(0,8,10))); m.merge(at_(handset(34,2.3,hexc('9fd0f2')),T(0,19.5,0)));
    for x in(-15,-12,-9,9,12.4,15.6): m.cyl((x,y+18.0,-13),(x,y+10.5-abs(x)%3,-13),1.1,hexc('e6f6ff'),r2=.1,n=7)
    for x,r in((-10,4),(0,5),(10,4)): m.ball((x,y+1.2,-4),(r,2.0,3.4),hexc('f4faff'),10,6)
def shoe(m,y):
    """a door that somebody put his foot in"""
    with m.at(T(0,y,-12)):
        m.box((0,1,0),(30,2,20),DARK); frame(m,13,22,GOLD,0,2.4,3); m.box((0,11,-1.6),(13,22,.6),INK,bev=0)
        with m.at(T(-6.4,0,.6)@RY(-38)): m.box((6,11,0),(12,21.6,1.2),hexc('8a5a3a')); [m.box((6,q,.7),(8.6,7.6,.4),hexc('a8714a')) for q in(6,15.6)]; m.ball((10.6,10.6,1.2),(.9,.9,.9),GOLD,8,5)
        with m.at(T(5.2,2,6)@RY(-12)): m.ball((0,2.6,5),(4.0,3.4,8.4),BLACK,16,9); m.ball((0,4.6,-2.4),(3.5,4.6,4.4),BLACK,14,8); m.box((0,.5,2.4),(7.4,1.2,18.6),hexc('7a4a34')); m.cyl((0,6,-3),(0,15,-5),3.1,NIGHT,r2=3.8,n=14); m.cyl((0,8.3,-3.4),(0,9.0,-3.5),3.5,CREAM,n=14); [m.tube([(-1.7,5.8-k*.2,4+k*1.5),(0,6.5-k*.25,4.2+k*1.5),(1.7,5.8-k*.2,4+k*1.5)],.26,CREAM,5) for k in range(3)]
def lens(m,y):
    with m.at(T(-2,y+17,-12)@RZ(-38)): m.ring((0,0,0),13,1.9,GOLD,34,9,'z'); m.cyl((0,0,-.4),(0,0,.4),12,hexc('bfe0f0'),n=30); m.cyl((0,-14.5,0),(0,-18,0),1.9,DARK,n=12); m.cyl((0,-18,0),(0,-30,0),2.9,COAT,r2=2.3,n=14); m.ball((0,-30.6,0),(2.9,2.0,2.9),GOLD,12,7)
    glare(m,T(-2,y+17.6,-11.5),1.9); m.box((0,y+1,-12),(30,2,16),DARK)
def bigtie(m,y):
    m.box((0,y+1.2,-12),(30,2.4,16),DARK); [m.cyl((e*12,y+2,-12),(e*12,y+31,-12),1.3,IRON,n=10) for e in(-1,1)]; m.cyl((-15,y+31,-12),(15,y+31,-12),1.7,GOLD,n=12); [m.ball((e*15.4,y+31,-12),(2.5,2.5,2.5),GOLD,12,7) for e in(-1,1)]
    for x,h,c in((-7.4,21,hexc('4a70b4')),(0,26,TAPE),(7.4,21,hexc('3f8a60'))): necktie(m,T(x,y+32.4,-11),h,c)
def alldoors(m,y):
    for n,(x,h,c,t) in enumerate(((-13.4,17,'4a70b4',0),(-4.6,22,'a8404e',0),(5,19,'3f8a60',0),(14,15,'d98240',0))):
        with m.at(T(x,y,-9-n%2*2)): frame(m,7,h-2,GOLD,0,1.2,1.6); m.box((0,h/2-1,0),(7,h-2,1.0),hexc(c)); [m.box((0,h*q,.6),(4.6,h*.3,.4),mix(hexc(c),WHITE,.22)) for q in(.24,.66)]; m.ball((2.5,h*.45,1.0),(.6,.6,.6),GOLD,8,5); m.box((0,.4,1.2),(9,.8,3.4),DARK)
    m.box((0,y+.6,-16),(34,1.2,22),DARK)
def upsell(m,y):
    m.box((0,y+1.2,-12),(30,2.4,16),DARK)
    for n,(x,h,c) in enumerate(((-10.6,8,CREAM),(-3.4,13,PINK),(3.8,19,ROSE))): m.box((x,y+2+h/2,-12),(5.6,h,7),c); m.box((x,y+2.4+h,-12),(6.4,1,7.8),GOLD)
    plate(m,[(-14,y+13),(-11.4,y+10.4),(8.6,y+27),(11.4,y+23.6),(14,y+35),(2.6,y+33.4),(5.8,y+30)],-7.6,-5.4,TAPE); gear(m,(11.6,y+7,-10),5,BRASS,10,2)
def g_phones(m):
    for x in(-6,0,6): m.slab([(x-2.3,0),(x+2.3,0),(x+1.3,3),(x-1.3,3)],-.6,1.2,hexc('8fc6ea')); m.cyl((x,1.5,1.2),(x,1.5,1.6),1.0,CREAM,n=12); m.merge(at_(handset(5.4,.42,hexc('5b8fc0')),T(x,3.7,.2)))
def g_shoes(m):
    for x in(-7,-3.4,3.4,7): m.ball((x,.9,.5),(1.1,.95,2.0),BLACK,10,6); m.ball((x,1.5,-.9),(1.0,1.5,1.1),BLACK,8,5)
    m.box((0,3,-.2),(2.6,6,1.2),hexc('8a5a3a')); 
def g_papers(m):
    for x,h in((-7,5),(-3,7),(1,4),(5,8)):
        for k in range(h): m.box((x+.2*math.sin(k*2.3),.3+k*.62,.3),(3.2,.5,2.2),CREAM if k%2 else hexc('ecd59e'),bev=0)
    m.ring((7.6,3.4,1),1.7,.3,GOLD,14,5,'z'); m.cyl((7.6,1.6,1),(7.6,-.2,1),.3,DARK,n=6)
def g_ties(m):
    m.cyl((-9,9.0,.4),(9,9.0,.4),.28,GOLD,n=7)
    for i,c in enumerate(('d8352f','4a70b4','3f8a60','d98240','8e5aa0','d8352f','44659c')): necktie(m,T(-7.8+i*2.6,9.1,.3),7.6,hexc(c))
def g_doors(m):
    for i,c in enumerate(('d98240','3f8a60','4a70b4','8a5a3a')): m.box((-6.9+i*4.6,4,.2),(3.6,8,.7),hexc(c)); m.ball((-5.7+i*4.6,3.8,.8),(.35,.35,.35),GOLD,7,4); m.box((-6.9+i*4.6,5.8,.6),(2.3,2.3,.3),mix(hexc(c),WHITE,.3),bev=0)
def g_boxes(m):
    for x,y,w,c in((-6,1.6,4,ROSE),(-6.3,4.4,3,CREAM),(-1,1.4,3.6,'g'),(4,2.2,5,COAT),(4.3,5.5,3,GOLD)): c=hexc('4a70b4') if c=='g' else c; m.box((x,y,.2),(w,w*.82 if w>3.3 else 2.6,2.6),c); m.box((x,y,.2),(.6,(w*.82 if w>3.3 else 2.6)+.1,2.8),GOLD,bev=0)
# ================================ the Call Center
def call_center(s):
    m=Mesh(); m.sheets((0,6,-32),(150,12,76),WHITE,'rust',8.0); m.box((0,12.8,-32),(146,2.0,72),GOLD); m.box((0,1.4,-32),(154,2.8,80),DARK)
    O=[(-62,13.6),(62,13.6),(62,26),(57,50),(47,74),(39,86),(30,92),(-30,92),(-39,86),(-47,74),(-57,50),(-62,26)]; m.slab(O,-62,-2,COAT,DEEP)
    I=[(a*.93,53+(b-53)*.92) for a,b in O]; m.slab(I,-2.2,-.4,mix(COAT,WHITE,.10),GOLD,back=False); m.slab([(a,b) for a,b in I],-63.6,-61.8,GOLD,DEEP)
    for z in(-2,-62): m.tube([(a,b,z) for a,b in O]+[O[0]+(z,)],1.5,GOLD,8)
    for z in(-22,-42): m.tube([(a*1.005,b,z) for a,b in O[1:]],1.0,GOLD,6)
    for e in(-1,1):                                                                                          # offices all the way up its sides
        for y,x in((22,47.5),(33,46.4),(44,44.0),(55,40.8),(66,36.8)): m.box((e*x,y,-.1),(12.4,7.4,1.4),DARK); m.box((e*x,y,.7),(10.6,5.8,.5),hexc('ffdc8c') if (y+e)%3 else hexc('56506e'),bev=0); m.box((e*x,y,1.0),(.7,5.8,.4),DARK,bev=0); m.box((e*x,y-3.9,1.1),(13,.9,1.8),GOLD,bev=0)
        m.sheets((e*68,24,-6),(15,24,15),WHITE,'rust',7.5); m.box((e*68,36.8,-6),(18,2.4,18),GOLD); m.box((e*68,13.6,-6),(18,3,18),DARK); horn(m,T(e*68,46,-10)@RY(e*14)@RX(-10),26,13,ROSE); m.cyl((e*68,37,-6),(e*68,42,-6),2.4,DARK,n=10)
        m.sheets((e*20,98,-32),(9,14,40),WHITE,'bolt',4.5); m.box((e*20,105.6,-32),(11.6,2.4,43),GOLD); [m.slab([(e*20-7,105),(e*20-3.4,105),(e*20-5,113)],z-1.5,z+1.5,DARK) for z in(-50,-14)]; [m.slab([(e*20+3.4,105),(e*20+7,105),(e*20+5,113)],z-1.5,z+1.5,DARK) for z in(-50,-14)]
    m.box((0,93.4,-32),(56,3,54),DARK); phone_dial(m,T(0,60,.2),25); s.put(m); digits(s,(0,60,1.0),25); s.move('dial','Wheel',(0,60,1.6)); s.move('ring','Handset',(0,111,-32))
    m=Mesh(); m.sheets((0,18,2.6),(44,36,7),WHITE,'rust',7.3); m.box((0,36.6,2.6),(48,2.6,10),GOLD)                                # the way in, which nobody has a card for yet
    with m.at(T(0,2.8,6.6)): [m.merge(leaf_(22,24,e,NIGHT)) for e in(-1,1)]; frame(m,22,24,BRASS,0,2.4,3.4)
    for k in range(3): m.box((0,(1.13*(k+1))/2,18-k*3.0),(38,1.13*(k+1),8.0),RIM,bev=.2)
    for e in(-1,1): m.sheets((e*23.5,12,8),(6,24,6),WHITE,'bolt',6.0); m.box((e*23.5,24.8,8),(8,2,8),GOLD); beacon(m,(e*23.5,25.6,8),2.6); m.box((e*23.5,1.4,8),(8,2.8,8),DARK)
    m.sheets((16.4,8.2,11.0),(5.4,11.6,4.4),WHITE,'bolt',2.7); m.box((16.4,9.2,13.4),(4.4,8,.6),COAT); m.box((16.4,7.6,13.8),(3.2,.6,.4),INK,bev=0); m.ball((16.4,11.6,13.8),(1,1,.5),RED,10,6); m.box((16.4,14.4,11),(6,1.2,5),GOLD); s.put(m)
    m=Mesh(); board(m,62,9,34.4,9.4); [gear(m,(e*36,34.4,8.4),6.4,BRASS,12,2.2) for e in(-1,1)]; s.put(m); s.words('THE CALL CENTER',(0,34.4,10.95),58,6.6); s.bulbs(edge(64.6,11.4,0,34.4,10.8,2.9),.75)
    m=Mesh(); N=220; pts=[]                                                                                   # the cord, from its side to the thing you pick up
    C=[(-63,24,-30),(-84,14,-24),(-98,34,-28),(-96,70,-34),(-82,98,-36),(-62,109,-32)]
    def on(t): i=min(len(C)-2,int(t*(len(C)-1))); f=t*(len(C)-1)-i; g=f*f*(3-2*f)*.3+f*.7; return mix(C[i],C[i+1],g)
    for n in range(N+1): t=n/N; a=t*2*PI*27; c,d=on(t),unit(sub(on(min(1,t+.01)),on(max(0,t-.01)))); u=unit(cross(d,(0,0,1))); v=cross(d,u); pts.append(tuple(c[i]+2.6*(u[i]*math.cos(a)+v[i]*math.sin(a)) for i in range(3)))
    m.tube(pts,.85,BLACK,5); s.put(m); m=Mesh()
    for e in(-1,1): m.sheets((e*40,12,-70.5),(14,20,3),WHITE,'bolt',5)                                       # its back has nothing to say either
    glare(m,T(0,54,-63.5)@RY(180),7.0); s.put(m)
    s.solid((0,45,-32.5),(156,90,84)); s.solid((0,18,5),(54,36,12)); s.solid((0,1.7,12),(38,3.4,8)); s.slope((0,3.4,16),(0,0,22.6),38); s.solid((16.4,8,11.6),(5.8,14,6.6)); p=s.x.p((16.4,12.4,13.8)); H.plan['reader']=[round(v,2) for v in p]; s.light((0,22,24),WARM,1.1,700); s.light((0,62,44),(1,.86,.7),1.2,1900); [s.light((e*62,70,30),(1,.7,.66),1.0,2200) for e in(-1,1)]; s.light((0,128,10),(1,.8,.76),1.1,2600); [s.light((e*70,110,-30),(1,.66,.7),.8,2600) for e in(-1,1)]; s.light((0,70,-110),(1,.66,.7),.9,2600)
# ================================ small things
def car(m,x,c,hat=0):
    """a used car. Every one of them has a past."""
    k=mul(c,.72)
    with m.at(x):
        m.box((0,3.3,0),(8.2,2.6,19),c,bev=.7); m.box((0,5.2,-2.4),(7.6,1.6,11),c,bev=.6); m.slab([(-3.9,5.6),(3.9,5.6),(3.2,9.4),(-3.2,9.4)],-7,1.8,k); m.box((0,9.7,-2.6),(7.4,.9,9.8),c,bev=.3); m.box((0,7.5,2.0),(6.0,2.6,.3),hexc('bfe0f0'),bev=0); m.box((0,7.5,-7.2),(5.0,2.2,.3),hexc('bfe0f0'),bev=0)
        for e in(-1,1):
            m.box((e*3.66,7.4,-2.6),(.3,2.4,6.4),hexc('bfe0f0'),bev=0); m.box((e*3.8,7.4,-2.6),(.3,2.8,.6),c,bev=0)
            for z in(6.0,-6.2): m.ball((e*4.2,3.0,z),(1.9,2.7,3.5),k,12,7); m.cyl((e*4.3,1.9,z),(e*5.5,1.9,z),1.95,BLACK,n=14); m.cyl((e*5.45,1.9,z),(e*5.7,1.9,z),1.1,GOLD,n=10)
            m.cyl((e*2.9,4.6,9.2),(e*2.9,4.6,10.4),1.15,GOLD,r2=1.35,n=12); m.ball((e*2.9,4.6,10.4),(1.15,1.15,.5),LITE,10,6); m.box((e*4.5,1.9,0),(1.2,.6,8),DARK)
        glare(m,T(0,3.5,9.2),.68); m.box((0,1.6,10.0),(9.4,1.1,1.0),RIM); m.box((0,1.6,-9.9),(9.4,1.1,1.0),RIM); m.ball((0,5.6,9.0),(.5,1.0,.9),GOLD,8,5)
def booth(s,n):
    m=Mesh(); m.box((0,.1,0),(9.4,.3,9.4),DARK); m.box((0,.25,0),(8.8,.2,8.8),GOLD)
    for a in(-1,1):
        for b in(-1,1): m.box((a*3.9,8.4,b*3.9),(1.1,16.6,1.1),COAT)
    for t in(90,180,270):
        with m.at(RY(t)): m.box((0,2.5,3.9),(6.8,4.4,.7),COAT); m.box((0,9.6,4.0),(6.8,.5,.5),COAT,bev=0); m.box((0,14,4.0),(6.8,.5,.5),COAT,bev=0); m.box((0,9.8,4.0),(.5,10.4,.5),COAT,bev=0); m.poly([(-3.4,4.7,4.0),(3.4,4.7,4.0),(3.4,15.6,4.0),(-3.4,15.6,4.0)],hexc('cfe6ff'),'glass')
    m.box((0,17.4,0),(10,2.6,10),COAT,bev=.5); m.box((0,17.4,4.9),(7.8,1.7,.5),INK,bev=0); m.box((0,19.0,0),(10.6,.8,10.6),GOLD); m.lathe([(4.6,19.3),(4.2,20.6),(2.6,21.6),(0,22)],COAT,16)
    m.box((0,5.2,-3.1),(3.6,5.0,1.4),BLACK); m.cyl((0,4.5,-2.4),(0,4.5,-2.0),1.15,CREAM,n=14); m.ring((0,4.5,-2.0),.7,.12,DARK,14,5,'z'); scowl(m,T(0,8.6,-2.9),.34); m.box((0,2.5,-2.5),(4.6,.5,2.4),GOLD); s.put(m); s.words('PHONE',(0,17.4,5.25),6.8,1.35,'cream'); s.solid((0,9,-4),(9,18,1.2)); s.solid((0,9,-2.7),(4.6,18,3.4)); [s.solid((e*4,9,0),(1.2,18,9)) for e in(-1,1)]
    s.light((0,13,1),WARM,.9,120); s.move('booth','Receiver',(0,6.0,-2.0),0,.8,n)
def easel(s,text):
    m=Mesh()
    for e in(1,-1):
        with m.at(T(0,0,e*1.5)@RX(-e*13)): m.box((0,4.4,0),(7.6,8.8,.6),hexc('8a5a3a')); m.box((0,4.6,e*.35),(6.6,7.4,.2),INK,bev=0)
    m.box((0,8.7,0),(8,.7,1.4),GOLD); s.put(m); s.solid((0,4,0),(7.6,8,4)); A=Spot.__new__(Spot); A.big=s.big; A.turn=s.turn; A.x=s.x@T(0,0,1.5)@RX(-13); p=A.x.p((0,4.6,.62)); H.plan.setdefault('lean',[]).append([text]+[round(v,2) for v in(p[0],p[1],p[2],s.turn,6.0*s.big,6.6*s.big)]+['cream',-13])
def billboard(s,signs,w,h,y,ink='amber'):
    m=Mesh(); [(m.cyl((e*w*.34,0,-2),(e*w*.34,y+h*.4,-2),1.1,IRON,n=8),m.cyl((e*w*.34,0,-9),(e*w*.34,y+h*.2,-2),.7,IRON,n=6)) for e in(-1,0,1)]; board(m,w,h,y,0); m.sheets((0,y,-1.9),(w+2,h+2,.8),WHITE,'rust',6.0); scowl(m,T(0,y+h/2+4.6,0),1.3); [horn(m,T(e*(w/2-1),y+h/2+5,-1)@RY(e*20),8,3.8) for e in(-1,1)]; s.put(m); s.flash(signs,(0,y,1.7),w-2,h-1.4,ink); s.bulbs(edge(w+2.6,h+2.6,0,y,1.4,3.0),.72); s.light((0,y,20),WARM,.6,900)
# ================================ laying it out
def lay():
    call_center(Spot(0,-98,0,1.28))
    brick_phone(Spot(-138,112,135,1.12),['HELLO?\nHELLO?','SIGN\nHERE','NO\nREFUNDS','HOLD\nPLEASE'],'PORTABLE OFFICES')
    horn_tower(Spot(138,112,-135,1.18),['LOUDER IS BETTER','BUY! BUY! BUY!','QUIET HOURS: NEVER'],'DEPT. OF SHOUTING')
    speaker_tower(Spot(-162,-128,45,1.15),['NOW HEAR THIS','AND THIS','AND THIS TOO'],'')
    candlestick(Spot(162,-128,-45,1.10),['OPERATORS\nARE SCOWLING','YOUR CALL IS\nNOT IMPORTANT'],'')
    for n,(z,sd,name,line,coat,top,goods,signs) in enumerate((
        (158,-1,'COLD CALLS','SERVED ICE COLD',hexc('4f79a8'),ice,g_phones,['COLD','COLDER']),(116,-1,'FOOT IN THE DOOR','FINE SHOES FOR PUSHY FEET',hexc('8a5f4a'),shoe,g_shoes,['STEP\nIN','STAY\nIN']),(74,-1,'THE SMALL PRINT','YOU SHOULD HAVE READ IT',hexc('6b5a8c'),lens,g_papers,['READ\nIT','TOO\nLATE']),
        (158,1,'FIT TO BE TIED','NECKTIES FOR STIFF NECKS',hexc('a8404e'),bigtie,g_ties,['TIES','MORE\nTIES']),(116,1,'DOOR TO DOOR DOORS','WE KNOCK. YOU PAY.',hexc('4f8a6c'),alldoors,g_doors,['KNOCK','KNOCK']),(74,1,'THE UPSELL','BUY TWO, PAY FOR THREE',hexc('c9763a'),upsell,g_boxes,['SALE','NO\nSALE']))):
        shop(Spot(sd*41,z,-90*sd),name,line,coat,top,goods,signs)
    # the lot of used cars
    A=Spot(-150,-10,90); CARS=[(-30,-14,20,'4a70b4'),(-9,-16,8,'d98240'),(13,-16,-6,'3f8a60'),(34,-13,-20,'8e5aa0'),(-30,20,22,'d8352f'),(33,20,-22,'e0b13e')]; TAGS=['RUNS*\n*AWAY','ONE OWNER.\nHE WANTS\nIT BACK.','SLIGHTLY\nEVIL','BRAKES\nSOLD\nSEPARATELY','AS IS.\nAS WAS.','NO REVERSE.\nNO REFUNDS.']
    m=Mesh(); R2=random.Random(4)
    for (x,z,t,c),tag in zip(CARS,TAGS):
        car(m,T(x,.1,z)@RY(t),hexc(c)); A.solid((x,5,z),(11,10,21),t); B=Spot(-150,-10,90); B.x=A.x@T(x,0,z)@RY(t); B.turn=A.turn+t; q=Mesh(); q.cyl((7.4,0,8),(7.4,7,8),.3,DARK,n=7); q.box((7.4,9,8),(7.4,6,.6),GOLD); q.box((7.4,9,8.35),(6.6,5.2,.2),CREAM,bev=0); B.put(q); B.words(tag,(7.4,9,8.55),6.2,4.8,'red')
    A.put(m); m=Mesh(); m.sheets((0,7,-44),(34,14,18),WHITE,'rust',7.0); m.slab([(-20,14),(20,14),(16,20),(-16,20)],-55,-32,COAT); m.box((0,14,-32.4),(41,1.6,1.6),GOLD); suitdoor(m,T(-7,.4,-34.8),8.6,11,NIGHT); m.box((8,7.4,-34.8),(12,8,.9),GOLD); m.box((8,7.4,-34.5),(10.6,6.6,.8),hexc('ffdf98'),bev=0); glare(m,T(0,26,-44),1.9); A.put(m); A.solid((0,10,-44),(34,20,18)); A.light((0,12,-20),WARM,1.0,500); [A.light((e*30,13,6),WARM,.95,480) for e in(-1,1)]
    B=Spot(-150,-10,90); B.x=A.x@T(0,20,-34); billboard(B,['DEALS ON WHEELS','YOU BREAK IT\nYOU ALREADY\nBOUGHT IT'],38,12,20)
    m=Mesh(); POLES=[(-46,-34),(-46,34),(46,34),(46,-34)]
    for (x,z),(x1,z1) in zip(POLES,POLES[1:]+POLES[:1]):
        m.cyl((x,0,z),(x,22,z),.6,IRON,n=8); m.ball((x,22.6,z),(1.2,1.2,1.2),GOLD,9,6); m.box((x,.8,z),(3,1.6,3),DARK); A.solid((x,8,z),(2.4,16,2.4)); n=int(math.hypot(x1-x,z1-z)/4.4)
        for i in range(n):                                                                                       # flags on a string
            f=lambda u:(x+(x1-x)*u,21.6-14*u*(1-u),z+(z1-z)*u); a,b=f(i/n),f((i+1)/n); m.cyl(a,b,.12,INK,n=4,cap=False); c=(TAPE,CREAM,GOLD,ROSE)[i%4]; p=mix(a,b,.15); q=mix(a,b,.85); r=mix(a,b,.5); V=[p,q,(r[0],r[1]-3.0,r[2])]; m.poly(V,c,flat=True); m.poly(V[::-1],mul(c,.8),flat=True)
    A.put(m); [A.move('tube','Tube',(e*46,0,42),0,1,e*1.3+2) for e in(-1,1)]; [A.solid((e*46,2,42),(7,4,7)) for e in(-1,1)]
    # the court of telephone booths
    A=Spot(150,-10,-90); m=Mesh(); m.sheets((0,8,-44),(92,16,3),WHITE,'rust',8.0); m.box((0,16.8,-44),(95,2,5),GOLD); [(m.sheets((e*46,10,-44),(6,20,6),WHITE,'bolt',6.0),m.box((e*46,20.8,-44),(8,2,8),GOLD),beacon(m,(e*46,21.6,-44),2.3)) for e in(-1,1)]; A.put(m); A.solid((0,10,-44),(96,20,5)); B=Spot(150,-10,-90); B.x=A.x@T(0,10,-41); billboard(B,['COLD CALL COURT','PICK UP. WE DARE YOU.'],60,10,20)
    for n in range(6):
        u=(n-2.5)*15.5; B=Spot(150,-10,-90); B.x=A.x@T(u,0,-30+abs(n-2.5)**2*1.5)@RY(-(n-2.5)*8); B.turn=A.turn-(n-2.5)*8; booth(B,n)
    m=Mesh(); m.lathe([(13,0),(13,2),(12,2.6),(10.4,2.6),(10.4,5),(0,5)],STEEL,28); m.ring((0,2.5,0),12.6,.5,GOLD,30,6); A.x,keep=A.x@T(0,0,14),A.x; A.put(m)        # somebody was on hold for a long time
    m=Mesh(); m.box((0,8.4,0),(7.4,1.6,7),hexc('8a5a3a')); m.box((0,13,-3.2),(7.4,9,1.2),hexc('8a5a3a')); [m.cyl((a*3,5,b*2.8),(a*3,8,b*2.8),.5,DARK,n=7) for a in(-1,1) for b in(-1,1)]; G=hexc('dfe4ec'); m.ball((0,18.0,.2),(2.4,2.7,2.4),G,14,9); [m.ball((e*.95,18.5,2.1),(.75,.85,.4),INK,8,5) for e in(-1,1)]; m.box((0,16.4,1.7),(1.9,.9,1.0),G,bev=0); [m.box((-.6+k*.4,16.3,2.25),(.28,.7,.1),INK,bev=0) for k in range(4)]; m.cyl((0,9,0),(0,15.6,0),.5,G,n=8); [m.ring((0,11+k*1.3,.4),2.0-k*.1,.26,G,14,5) for k in range(4)]; necktie(m,T(0,15.4,1.6),6.0); [m.tube([(e*1,9.6,.6),(e*1.8,9.8,4.6),(e*1.9,5.4,5.2)],.42,G,7) for e in(-1,1)]; [m.ball((e*1.9,5.3,6.1),(.9,.6,1.6),BLACK,9,5) for e in(-1,1)]; m.tube([(-2,14.4,0),(-4.4,11.6,1.4),(-2.6,15.4,2.0),(-2.5,17.6,1.0)],.36,G,7); m.tube([(2,14.4,0),(4.0,11.4,1.2),(2.0,9.8,3.4)],.36,G,7); m.cyl((-2.9,16.4,1.2),(-2.9,19.4,.6),.45,BLACK,n=8); [m.ball((-2.7,y,z),(.8,.8,.8),BLACK,8,5) for y,z in((16.2,1.4),(19.6,.5))]; m.box((0,21.0,.2),(5.6,.5,5.6),NIGHT); m.cyl((0,21.0,.2),(0,23.6,.2),1.9,NIGHT,n=14); m.cyl((0,21.3,.2),(0,22.0,.2),1.98,TAPE,n=14); A.put(m)
    m=Mesh(); m.box((0,3.8,12.2),(13,3.4,.9),GOLD); m.box((0,3.8,12.7),(12,2.5,.3),INK,bev=0); A.put(m); A.words('STILL ON HOLD',(0,3.8,13.0),11,1.5); A.solid((0,8,0),(25,16,25)); A.solid((0,8,0),(25,16,25),45); A.light((0,20,16),WARM,1.0,420); A.x=keep
    # the back row: fills the gaps so that no corner looks out on nothing
    brick_phone(Spot(-206,24,90,.86),['DIAL S\nFOR\nSALE','WRONG\nNUMBER'],'RINGTONE RESEARCH',hexc('6e2b36')); horn_tower(Spot(212,-60,-90,.80),['ALL TALK','NO ACTION'],'HOT AIR SUPPLY'); candlestick(Spot(-214,-62,90,.74),['PRESS 1\nTO PRESS 2'],''); speaker_tower(Spot(212,36,-90,.80),['BLAH','BLAH BLAH'],'')
    # the square is a dial, with a bell in the middle that rings for every sale
    A=Spot(0,-10); 
    for n in range(20):
        for r0,r1,c,y,mat in((0,30,COAT,.10,'grey'),(30,76,(226,216,222),.10,'pave'),(76,79,GOLD,.14,'plain'),(28.6,30.4,GOLD,.14,'plain')):
            V=[A.x.p((r*math.sin(t),y,r*math.cos(t))) for r,t in((r0,2*PI*n/20),(r1,2*PI*n/20),(r1,2*PI*(n+.5)/20),(r1,2*PI*(n+1)/20),(r0,2*PI*(n+1)/20))]; V=V[1:] if r0==0 else V; city_base.floor_('square',V,c,mat,True)
    for i in range(10):
        t=2*PI*(i+.5)/10; x,z=53*math.sin(t),53*math.cos(t)
        q=lambda r,j,y:A.x.p((x+r*math.sin(2*PI*j/24),y,z+r*math.cos(2*PI*j/24))); city_base.floor_('square',[q(12.4,j,.15) for j in range(24)],DEEP,'plain'); [city_base.floor_('square',[q(12.4,j,.15),q(13.6,j,.15),q(13.6,j+1,.15),q(12.4,j+1,.15)],GOLD,'plain') for j in range(24)]
        p=A.x.p((x,.24,z)); H.plan.setdefault('flat',[]).append(['1234567890'[i]]+[round(v,2) for v in(p[0],p[1],p[2],A.turn,12,13)]+['cream'])
    A=Spot(0,-10,0,.72); m=Mesh(); m.lathe([(17,0),(17,.24),(15.6,.34),(0,.34)],STEEL,32); m.ring((0,.2,0),16.8,.4,GOLD,36,6)
    for e in(-1,1): m.sheets((e*12,15,0),(4.4,26,4.4),WHITE,'bolt',4.4); m.box((e*12,3,0),(6.4,2.4,6.4),DARK); m.box((e*12,28.8,0),(6,1.8,6),GOLD); scowl(m,T(e*12,16,2.2),.66); scowl(m,T(e*12,16,-2.2)@RY(180),.66); A.solid((e*12,14,0),(6,28,6))
    m.sheets((0,31.4,0),(34,4.6,5.4),WHITE,'rust',5.0); m.box((0,34.4,0),(36,1.6,7),GOLD); glare(m,T(0,38.6,-.6),1.5); glare(m,T(0,38.6,.6)@RY(180),1.5); m.cyl((0,29,0),(0,27,0),1.1,IRON,n=8); A.put(m); A.move('bell','Bell',(0,28,0)); A.words('RING IF YOU SOLD SOMETHING',(0,31.4,2.95),31,2.3); A.words('RING IF YOU SOLD SOMETHING',(0,31.4,-2.95),31,2.3,'amber',180); A.light((0,22,12),WARM,1.1,500); A.light((0,22,-12),WARM,1.0,500)
    # the street, lamps and the boards that stand about on the walk
    A=Spot(0,0)
    def street(x0,x1,z0,z1,c,mat,y):
        nx,nz=max(1,int(round((x1-x0)/11))),max(1,int(round((z1-z0)/11)))
        for i in range(nx):
            for j in range(nz): city_base.floor_('street',[A.x.p((x0+(x1-x0)*u/nx,y,z0+(z1-z0)*v/nz)) for u,v in((i,j),(i+1,j),(i+1,j+1),(i,j+1))],c,mat)
    street(-240,240,-205,195,mix((226,214,222),COAT,.16),'pave',.05); street(-22,22,86,206,ROAD,'grey',.12); [street(e*22.7-.7,e*22.7+.7,86,206,GOLD,'plain',.16) for e in(-1,1)]; [street(-.7,.7,92+i*12,99+i*12,GOLD,'plain',.17) for i in range(10)]
    for e in(-1,1): street(min(e*79,e*104),max(e*79,e*104),-22,2,ROAD,'grey',.12); [street(min(e*79,e*104),max(e*79,e*104),z-.6,z+.6,GOLD,'plain',.16) for z in(-22,2)]
    for x0,x1,z0,z1,c,mat in((-196,-100,-62,42,hexc('5b6078'),'grey'),(100,196,-62,42,COAT,'grey')):
        street(x0,x1,z0,z1,c,mat,.06); [street(a,b,c_,d,GOLD,'plain',.10) for a,b,c_,d in((x0,x1,z0,z0+1.6),(x0,x1,z1-1.6,z1),(x0,x0+1.6,z0,z1),(x1-1.6,x1,z0,z1))]
    for z in(-50,-30,-9,13,34): street(-178,-150,z-.5,z+.5,CREAM,'plain',.10)
    for x,z in((-112,-84),(112,-84),(-78,178),(78,178),(-178,60),(178,62),(-104,100),(104,100)): p=Spot(x,z).x.p((0,0,0)); bit('Tree',p[0],p[2],x*3,1.1); Spot(x,z).solid((0,8,0),(9,16,9))
    SPOTS_=[(e*28,z) for e in(-1,1) for z in(180,137,95)]+[(e*84,z) for e in(-1,1) for z in(-40,20)]+[(e*46,-104) for e in(-1,1)]+[(e*100,z) for e in(-1,1) for z in(-68,48)]
    for x,z in SPOTS_: q=Spot(x,z); p=q.x.p((0,0,0)); q.light((0,11,0),WARM,.95,260); bit('Lamp',p[0],p[2],inward(ANGLE),1.0); q.solid((0,6,0),(2.6,12,2.6))
    for x,z,t,w in((-29,148,60,'FREE ADVICE\n$9.99'),(29,126,-60,'LAST DAY!\n(EVERY DAY)'),(-29,84,50,'LIMITED\nTIME ONLY\nSINCE 1926'),(30,168,-50,'TOONS PAY\nDOUBLE'),(-62,-76,20,'PLEASE\nDO NOT\nHANG UP'),(62,-76,-20,'ABC:\nALWAYS\nBE\nCOGS')): easel(Spot(x,z,t,1.15),w)
    for x,z,t,a in((-90,60,140,['BUY NOW','THINK LATER']),(90,60,-140,['HURRY!','WHY WAIT?'])): billboard(Spot(x,z,t),a,40,13,26); Spot(x,z,t).solid((0,16,-4),(36,32,12))
# the lights hang on the things themselves, so everything is laid out twice: once to find them and once to be lit by them
H.near={}; lay(); H.ready(); H.chunks.clear(); H.plan=dict(wall=[],box=[],label=[],prop=[],lamp=[]); H.found=True; lay()
# ================================ what moves, each on its own
K=Place('x'); K.dark=.96
def bit_(name,m): K.put(name,m,X())
m=Mesh()
with m.at(RX(90)): m.lathe([(.90,0),(.86,.10),(.34,-.16),(0,-.16)],hexc('4a4d5e'),22)
m.ring((0,0,.10),.86,.07,ROSE,22,6,'z'); m.ball((0,0,-.10),(.34,.34,.24),GOLD,14,7); bit_('Cone',m)
m=Mesh(); m.cyl((0,0,0),(0,4,0),8.4,BLACK,n=20); m.cyl((0,4,0),(0,24,0),4.4,DARK,r2=3.0,n=14); m.ring((0,4.2,0),7.6,.8,GOLD,22,6); glare(m,T(0,29.5,1),2.3); glare(m,T(0,29.5,-1)@RY(180),2.3)
for a in range(4):
    with m.at(RY(a*90+45)): horn(m,T(0,14,5)@RX(-9),30,14,ROSE if a%2 else COAT,False); m.cyl((0,8,2),(0,13,11),1.2,IRON,n=8)
bit_('Horns',m); bit_('Wheel',fingers(25)); bit_('Handset',handset(128,7.6)); m=Mesh(); m.merge(at_(handset(5.6,.5,BLACK),RX(0))); bit_('Receiver',m)
m=Mesh(); m.cyl((0,0,0),(0,-2,0),1.0,IRON,n=8); m.lathe([(0,-2),(3.4,-2.3),(5.4,-5),(6.2,-10),(7.4,-14),(9.4,-16.4),(9.6,-17.2)][::-1],GOLD,24); m.lathe([(9.3,-17.2),(7.0,-14),(5.6,-9),(0,-5)],hexc('7a5526'),24); m.ring((0,-16.9,0),9.5,.6,hexc('ffd470'),26,6); m.ring((0,-9.6,0),6.2,.4,hexc('ffd470'),24,5); m.cyl((0,-5,0),(0,-16,0),.5,IRON,n=7); m.ball((0,-17.6,0),(1.9,1.9,1.9),BRASS,12,7); bit_('Bell',m)
m=Mesh(); m.lathe([(2.6,0),(2.9,1.3),(2.9,3.2),(2.6,4.5)],COAT,16); m.ring((0,4.4,0),2.55,.24,DEEP,16,5); bit_('TubeSeg',m)
m=Mesh(); m.lathe([(2.6,0),(3.1,1.6),(3.3,5.4),(2.7,8.0),(0,8.8)],hexc('aab3c2'),18); m.lathe([(4.3,7.5),(4.3,8.1),(2.8,8.2),(2.7,11.6),(0,11.6)],NIGHT,18); m.ring((0,8.7,0),2.8,.45,TAPE,18,6); scowl(m,T(0,4.6,1.3),.62); necktie(m,T(0,.6,2.8),7.0)
for k in range(7): a=k*PI*2/7; m.tube([(1.5*math.cos(a),11.5,1.5*math.sin(a)),(2.2*math.cos(a),14,2.2*math.sin(a)),(3.4*math.cos(a),15.6,3.4*math.sin(a))],.28,(ROSE,CREAM,GOLD)[k%3],5)
bit_('TubeTop',m)
m=Mesh(); m.lathe([(1.15,0),(1.3,1.4),(1.15,4.0)],COAT,12); m.ball((0,4.0,0),(1.2,.9,1.2),COAT,10,6); bit_('TubeArm',m)
m=Mesh(); m.lathe([(4.6,0),(4.6,1.4),(3.6,3.4),(3.2,3.4)],DARK,16); m.ring((0,3.3,0),3.1,.5,GOLD,18,6); scowl(m,T(0,1.6,3.2),.42); bit_('TubeFan',m)
write(OUT+'/hard_sell_bits.glb',[dict(name=q,mesh=K.chunks[q]) for q in sorted(K.chunks)],'=tex/')
H.plan['home']=[round(v,2) for v in(pt(LOT,ANGLE)[0],0,pt(LOT,ANGLE)[1],inward(ANGLE))]; H.plan['floor']=2; H.save()
for c,g in sorted(H.chunks.items(),key=lambda e:-sum(len(q[3]) for q in e[1].parts.values()))[:10]: print(c,sum(len(q[3]) for q in g.parts.values())//3,end='  ')
print(); print({k:len(v) for k,v in H.plan.items() if hasattr(v,'__len__')})
