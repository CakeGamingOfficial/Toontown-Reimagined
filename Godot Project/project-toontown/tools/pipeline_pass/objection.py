"""Objection Junction, the Lawbot corner of the Cog Nation city: a giant pair of scales that Toons ride up and down, a courthouse that stands on
gavels, a judge who finds everybody guilty, a jury that agrees, six shops and four towers.
python objection.py "<assets/cog_nation>"     Panda's Python will do. It writes objection.glb, objection.json and objection_bits.glb."""
import sys,os
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import district_base
district_base.begin(2,'objection','4468a8','26396a','86a6e0')
from district_base import *
WOOD_=hexc('94592f'); OAK=hexc('6d3f24'); SAND=hexc('f0cf82'); MARBLE=hexc('dfe3ee'); VERD=hexc('6fae9e'); WIG=hexc('eceff4'); PAPER=hexc('f6efdc'); ROBE=hexc('33374c'); PEEL=hexc('f5cf45')
BOOKS=[hexc(c) for c in('a8404e','4468a8','4f8a63','8a5f9c','c9763a','3c7f8c','7a4a34')]
def gavel(m,x,r,L,stem,col=WOOD_):
    """its head lies along X with its middle at the origin, and its handle goes up"""
    with m.at(x):
        m.cyl((-L/2,0,0),(L/2,0,0),r,col,n=22,capcol=mix(col,WHITE,.18))
        for e in(-1,1): m.cyl((e*L*.34,0,0),(e*L*.47,0,0),r*1.10,GOLD,n=22,capcol=BRASS); m.ring((e*L*.5,0,0),r*.62,r*.07,OAK,20,5,'x')
        m.ring((0,0,0),r*1.01,r*.08,GOLD,24,6,'x'); m.cyl((0,r*.8,0),(0,r*1.35,0),r*.52,GOLD,r2=r*.40,n=16); m.lathe([(r*.34,r*1.3),(r*.40,r*1.3+stem*.3),(r*.30,r*1.3+stem*.62),(r*.38,r*1.3+stem)],col,14)
        for k in(.16,.5,.84): m.ring((0,r*1.3+stem*k,0),r*.39,r*.06,GOLD,16,5)
def book(m,x,w,h,d,col,spine=True):
    """a law book that lies on its back: the spine or the pages look at +Z"""
    with m.at(x):
        t=min(h*.13,2.4); [m.box((0,y,0),(w,t,d),col,bev=.3) for y in(t/2,h-t/2)]; m.box((0,h/2,-.6),(w-1.6,h-2*t,d-1.8),PAPER,bev=0); z=d/2-t/2 if spine else -d/2+t/2; m.box((0,h/2,z),(w,h,t*1.2),col,bev=.4)
        if spine: [m.box((e*w*.40,h/2,d/2+.1),(w*.035,h+.3,t*.5),GOLD,bev=0) for e in(-1,1)]
        else: [m.box((0,h*(.24+.13*k),d/2-1.4),(w-1.7,.25,.3),mul(PAPER,.72),bev=0) for k in range(5)]
def scroll(m,x,w,h,col=PAPER):
    with m.at(x): m.box((0,0,0),(w,h,.5),col,bev=0); [(m.cyl((-w/2-.6,y,.3),(w/2+.6,y,.3),1.0,mul(col,.9),n=12),[m.ball((e*(w/2+1.2),y,.3),(1,1.2,1.2),RED,9,5) for e in(-1,1)]) for y in(h/2,-h/2)]; [m.box((-w*.05*(k%2),h*(.32-.13*k),.35),(w*(.78-.1*(k%2)),h*.035,.1),INK,bev=0) for k in range(5)]
def curls(m,x,s):
    """a judge's wig, worn on a head of glare() size 1 at the origin"""
    with m.at(x@S(s)):
        for a in range(7): t=PI*(a+.5)/7; m.ball((3.5*math.cos(t),1.5+3.1*math.sin(t),.4),(1.25,1.15,1.7),WIG,10,6)
        for e in(-1,1): [m.ball((e*3.95,1.3-k*1.35,.5),(1.05,.85,1.5),mix(WIG,DIM,.10*(k%2)),10,6) for k in range(4)]
        m.ball((0,3.2,-.6),(3.4,1.9,2.2),WIG,14,7)
# ================================ the towers
def book_tower(s,signs,words):
    """everything they ever found against anybody"""
    m=Mesh(); ledge(m,72,64); y=7.4; q=random.Random(4); at=[]
    for n,(w,h,d) in enumerate(((62,26,54),(56,21,50),(60,24,52),(50,18,46),(54,22,48),(44,17,42),(40,15,38))):
        t=(0,7,-6,5,-9,10,-4)[n]; X_=T(0,y,0)@RY(t); book(m,X_,w,h,d,BOOKS[n],n%2==0 and n>0)
        with m.at(X_):
            if n%2 or n==0: block(m,(0,h/2,d/2-1.6),(w-9,h*.56,1.6),WIN_,'windows',13.0)
            for e in(90,270): 
                with m.at(RY(e)): block(m,(0,h/2,w/2-1.4),(d-12,h*.5,1.6),WIN_,'windows',13.0)
        at.append((y,h,d,t,w)); y+=h
    with m.at(T(0,y,0)): glare(m,T(0,6,1),2.6); curls(m,T(0,6,1),2.6); glare(m,T(0,6,-1)@RY(180),2.6)
    s.put(m); m=Mesh(); door_(m,27); s.put(m)
    for n,name in((2,'LOOPHOLES, VOL. 9'),(4,'HOW TO SUE A DUCK'),(6,'I WIN')):
        yy,h,d,t,w=at[n]; A=Spot.__new__(Spot); A.x=s.x@T(0,yy,0)@RY(t); A.turn=s.turn+t; A.big=s.big; A.words(name,(0,h/2,d/2+.9),w*.70,h*.42)
    m=Mesh(); board(m,44,9,42.5,31); [m.cyl((e*16,42.5,30),(e*13,42.5,22),1.0,IRON,n=6) for e in(-1,1)]; s.put(m); s.flash(signs,(0,42.5,32.4),42,7.6); s.bulbs(edge(46,11,0,42.5,32.2,3.0),.72); s.words(words,(0,29.6,37.8),20,2.4)
    for x,z,c in((-32,26,3),(33,24,4)): mm=Mesh(); [book(mm,T(x,k*3.2,z)@RY(k*17+x),11,3.2,8,BOOKS[(c+k)%7],True) for k in range(3)]; s.put(mm); s.solid((x,5,z),(12,10,9))
    s.solid((0,80,0),(64,160,56)); s.solid((0,4,34),(26,8,14)); s.light((0,24,46)); s.light((0,72,56),WARM,.9,1600); s.light((0,126,50),WARM,.7,1500); [s.light((e*56,90,24),(.78,.86,1),.8,1900) for e in(-1,1)]; s.light((0,80,-60),(.78,.86,1),.8,1900)
def cabinet(s,signs,words):
    """your case is in there somewhere. It is not coming out."""
    m=Mesh(); ledge(m,68,60); STEELY=mix(COAT,STEEL,.45); m.box((0,20,-1),(60,26,52),COAT); m.box((0,34.5,-1),(63,3,55),GOLD); m.box((0,92,-4),(60,113,46),STEELY,bev=1.2); m.box((0,150,-1),(64,3.4,56),GOLD); [m.sheets((a*29,92,b),(3.6,113,3.6),WHITE,'bolt',3.6) for a in(-1,1) for b in(-26,19.6)]
    for e in(-1,1):
        with m.at(RY(e*90)): block(m,(0,92,29.4),(34,92,1.6),WIN_,'windows',26.0); [m.box((0,y,30.2),(37,2,2),GOLD) for y in(45,139)]
    with m.at(RY(180)): block(m,(0,92,26.6),(44,92,1.6),WIN_,'windows',26.0); necktie(m,T(0,122,27.8),34); glare(m,T(0,130,27),2.8)
    for k in range(4): y=49.5+k*27; m.box((0,y,19.2),(53,25,1.2),INK,bev=0)
    door_(m,25.4); 
    for e in(-1,1): m.sheets((e*22.5,18,25),(12,21,3),WHITE,'bolt',6); [m.box((e*(12+k*3.1),153.4+k*.9,4-k*3),(20,3.2+k*1.5,15),(PAPER,CREAM,PAPER)[k]) for k in range(3)]
    glare(m,T(0,158,8),2.7); s.put(m)
    for k,t in enumerate(('GUILTY: N TO Z','GUILTY: A TO M','NOT GUILTY: (EMPTY)','LUNCH')): s.move('drawer','Drawer',(0,49.5+k*27,19.6),0,1.0,k*1.9,t)
    m=Mesh(); board(m,50,8,172,2); [m.cyl((e*18,151,0),(e*18,170,0),1.1,IRON,n=7) for e in(-1,1)]; s.put(m); s.flash(signs,(0,172,3.5),48,6.8); s.bulbs(edge(52,10,0,172,3.2,3.0),.72); s.words(words,(0,29.6,36.2),20,2.4)
    s.solid((0,80,-2),(64,160,54)); s.solid((0,4,34),(26,8,14)); s.light((0,24,46)); s.light((0,70,60),WARM,.9,1600); s.light((0,128,56),WARM,.9,1700); [s.light((e*56,90,10),(.78,.86,1),.8,1900) for e in(-1,1)]; s.light((0,90,-60),(.78,.86,1),.9,1900)
def hourglass(s,signs,words):
    """they bill by the hour, and the hour never ends"""
    m=Mesh(); ledge(m,66,60); m.cyl((0,7,0),(0,36,0),27,COAT,n=32); block(m,(0,22,1),(46,16,50),WIN_,'windows',13.0)
    for y,r in((36,30),(150,30)): m.cyl((0,y,0),(0,y+6,0),r,OAK,n=36,capcol=WOOD_); m.ring((0,y+.6,0),r,1.1,GOLD,36,6); m.ring((0,y+5.4,0),r,1.1,GOLD,36,6)
    for k in range(4): a=PI/4+PI/2*k; x,z=26*math.cos(a),26*math.sin(a); m.cyl((x,42,z),(x,150,z),2.3,WOOD_,n=12); [m.ball((x,y,z),(3.6,2.6,3.6),GOLD,12,6) for y in(44,96,148)]
    m.lathe([(21,43),(18,52),(9,62),(0,67)],SAND,28); m.lathe([(2.2,97),(12,110),(19,122),(20.4,128),(0,126.5)],SAND,28); m.cyl((0,60,0),(0,98,0),.9,mix(SAND,WHITE,.3),n=8); m.ring((0,96,0),3.3,1.3,GOLD,18,7); glare(m,T(0,164,1),3.0); glare(m,T(0,164,-1)@RY(180),3.0); door_(m,27.6); s.put(m)
    g=Mesh(); g.lathe([(21.5,43),(23,54),(20.5,70),(12,86),(3.0,96),(12,106),(20.5,122),(23,138),(21.5,149.5)],hexc('d6ecff'),28,'glass'); s.put(g,'glass'); s.move('fall','SandBit',(0,93,0),0,.35,28)
    m=Mesh(); board(m,46,9,49,30); [m.cyl((e*16,49,29),(e*14,44,18),1.0,IRON,n=6) for e in(-1,1)]; s.put(m); s.flash(signs,(0,49,31.5),44,7.6); s.bulbs(edge(48,11,0,49,31.2,3.0),.72); s.words(words,(0,29.6,38.4),20,2.4)
    s.solid((0,80,0),(54,160,54)); s.solid((0,80,0),(50,160,50),45); s.solid((0,4,35),(26,8,14)); s.light((0,24,46)); s.light((0,70,50),WARM,1.0,1500); s.light((0,126,50),WARM,1.0,1500); [s.light((e*50,96,-20),(.78,.86,1),.9,1700) for e in(-1,1)]
def statue(s,signs,words):
    """the Statue of Limitations. Whatever you wanted, it is too late."""
    m=Mesh(); ledge(m,66,60); m.sheets((0,24,-2),(54,34,48),WHITE,'rust',8.0); block(m,(0,25,-1.6),(40,18,50),WIN_,'windows',13.0); m.box((0,42,-2),(60,3,54),GOLD); m.box((0,46,-2),(46,6,42),DARK); D=mul(VERD,.8)
    m.lathe([(18,49),(17,60),(13.5,84),(11.5,100),(13.5,112),(12,121),(5.5,126),(4,130)],VERD,26)
    for k in range(13): a=2*PI*k/13; m.tube([(17.6*math.sin(a),49.5,17.6*math.cos(a)),(13.9*math.sin(a+.1),84,13.9*math.cos(a+.1)),(11.9*math.sin(a+.16),102,11.9*math.cos(a+.16))],1.15,D,6)
    m.tube([(-11,119,4),(0,108,13),(11,98,10),(13,88,3)],2.5,mix(VERD,WHITE,.12),9); necktie(m,T(0,123,11.6)@RX(-3),25); glare(m,T(0,137,3),3.3); glare(m,T(0,137,-1)@RY(180),3.0)
    for k in range(7):
        t=PI*(k+.5)/7-PI/2; m.cyl((8.6*math.sin(t),143+5*math.cos(t),2),(17*math.sin(t),147+13*math.cos(t),2),1.7,GOLD,r2=.1,n=7)
    m.ring((0,143.4,2),9.6,1.0,GOLD,26,6,'z',(0,180)); m.tube([(11,116,0),(19,126,2),(20,142,5)],[4.4,3.8,3.2],VERD,11); m.ball((20,144,5),(3.9,3.9,3.9),VERD,12,7); gavel(m,T(20,164,5)@RZ(180),5.6,15,12); m.tube([(-11,116,0),(-18,106,6),(-14,96,16)],[4.4,3.8,3.0],VERD,11)
    with m.at(T(-12,96,19)): m.cyl((0,0,-1.6),(0,0,.6),10.6,GOLD,n=28); m.cyl((0,0,.6),(0,0,.9),9.4,CREAM,n=28); [m.box((8*math.sin(k*PI/6),8*math.cos(k*PI/6),1.1),(.7,.7,.3) if k%3 else (1.3,1.3,.3),INK,bev=0) for k in range(12)]
    door_(m,23.6); s.put(m); s.move('clock','HandL',(-12,96,20.4),0,.86,3.4); s.move('clock','HandS',(-12,96,20.8),0,.86,.28)
    m=Mesh(); board(m,50,8.6,42,27.4); s.put(m); s.flash(signs,(0,42,28.9),48,7.2); s.bulbs(edge(52,10.6,0,42,28.6,3.0),.72); s.words(words,(0,29.6,34.4),20,2.4)
    s.solid((0,80,-2),(60,160,54)); s.solid((0,4,32),(26,8,14)); s.light((0,24,42)); s.light((0,66,54),WARM,.9,1500); s.light((-10,112,54),WARM,1.0,1700); s.light((20,160,34),WARM,.7,1100); [s.light((e*50,90,-20),(.78,.86,1),.8,1700) for e in(-1,1)]; s.light((0,110,-52),(.78,.86,1),.8,1500)
# ================================ the shops
def base_(m,y,w=32,d=18): m.box((0,y+1,-13),(w,2,d),DARK); m.box((0,y+2.1,-13),(w-2,.6,d-2),GOLD)
def t_gavel(m,y): base_(m,y); m.cyl((0,y+2,-10),(0,y+5,-10),9,OAK,n=26,capcol=WOOD_); m.ring((0,y+4.6,-10),8.8,.6,GOLD,26,6)
def t_loop(m,y):
    """a law with a hole in it big enough to walk through"""
    base_(m,y)
    with m.at(T(0,y+18,-13)): m.ring((0,0,0),9.6,4.9,hexc('d79a54'),34,12,'z'); m.ring((0,0,1.0),9.6,4.6,hexc('e88fb0'),34,12,'z'); q=random.Random(3); [m.box((r*math.cos(a),r*math.sin(a),5.3),(1.6,.5,.5),(RED,CREAM,PEEL,ROSE)[i%4],bev=0) for i in range(26) for a,r in[(q.uniform(0,2*PI),q.uniform(7.2,12.0))]]
    scowl(m,T(0,y+17.6,-14),1.75)
def t_lens(m,y): base_(m,y); m.cyl((0,y+2,-13),(0,y+6,-13),4,IRON,r2=2.4,n=14); m.box((0,y+5.4,-13),(20,1.2,1.2),DARK); scroll(m,T(0,y+15,-17),22,19)
def t_briefs(m,y):
    """legal ones"""
    base_(m,y); C=CREAM
    with m.at(T(0,y+5,-12)):
        m.slab([(-13,18),(-11.5,9),(-4.2,0),(4.2,0),(11.5,9),(13,18)],-3.6,3.6,C,mul(C,.8)); m.slab([(-13.6,17),(13.6,17),(13.9,22),(-13.9,22)],-4.1,4.1,C,mul(C,.85)); [m.box((0,v,4.2),(27,.9,.3),TAPE if k else COAT,bev=0) for k,v in enumerate((18.6,20.4))]
        for i in range(5):
            for j in range(3):
                x=-9+i*4.5+(j%2)*2; yy=4+j*4.6
                if abs(x)<4.4+yy*.66: necktie(m,T(x,yy+1.5,3.3)@RZ(12*(-1)**i),3.6)
        scowl(m,T(0,11,2.4),1.0)
    for e in(-1,1): m.cyl((e*16,y+2,-12),(e*16,y+29,-12),1.0,IRON,n=8); m.ball((e*16,y+29.6,-12),(1.7,1.7,1.7),GOLD,9,5); m.tube([(e*16,y+28.4,-12),(e*13.8,y+26.6,-12)],.4,IRON,5); m.box((e*13.6,y+27,-12),(1.6,3.4,2.6),RED)
def t_peel(m,y):
    """the last appeal"""
    base_(m,y); 
    with m.at(T(0,y+2.4,-12)):
        m.tube([(0,6,0),(-.6,13,0),(0,20,0),(2.2,26.5,0),(5.0,31,0)],[4.3,4.5,4.0,2.9,1.0],CREAM,14); m.ball((5.2,31.3,0),(1.1,1.0,1.1),OAK,8,5)
        for a in(75,-75,20,-20,180): c,s_=math.sin(math.radians(a)),math.cos(math.radians(a)); m.tube([(c*3.2,8,s_*3.2),(c*6.6,13.6,s_*6.6),(c*11.0,13.4,s_*9.0),(c*14.4,7.6,s_*10.6),(c*15.6,1.0,s_*11.0)],[2.6,2.7,2.3,1.7,.4],PEEL,9)
        m.lathe([(0,-.4),(2.4,0),(4.9,5),(5.0,9.4),(4.2,10.2)],PEEL,16); scowl(m,T(-.3,17.6,2.9),1.0)
def t_wig(m,y):
    base_(m,y); m.cyl((0,y+2,-13),(0,y+6,-13),5,OAK,r2=3,n=16); m.ring((0,y+6,-13),3.2,.6,GOLD,16,6); glare(m,T(0,y+15.5,-13.5),2.7); curls(m,T(0,y+15.5,-13.5),2.7)
def g_gavels(m): [gavel(m,T(x,2.0,.4)@RZ((-20,0,16)[i]),1.5,4.2,4.2,(WOOD_,RED,COAT)[i]) for i,x in enumerate((-6.6,-.2,6.2))]
def g_loop(m): [(m.ring((x,2.3,.3),1.5,.85,hexc('d79a54'),16,7,'z'),m.ring((x,2.3,.55),1.5,.76,c,16,7,'z')) for x,c in zip((-7,-2.3,2.4,7.1),(ROSE,hexc('e88fb0'),PEEL,CREAM))]; [(m.ring((x,7.2,.2),1.2,.7,hexc('d79a54'),14,6,'z'),) for x in(-4.6,0,4.7)]; m.box((0,5.0,0),(17,.5,3),WOOD_)
def g_print(m): [scroll(m,T(x,4.0,.2),4.2,5.6) for x in(-6.4,0,6.4)]
def g_briefs(m):
    m.tube([(-9,8.6,0),(0,8.0,0),(9,8.6,0)],.2,INK,5)
    for i,x in enumerate((-6.2,0,6.2)): c=(TAPE,ROSE,CREAM)[i]; m.slab([(x-2.3,8),(x-2.1,5.6),(x-.8,4),(x+.8,4),(x+2.1,5.6),(x+2.3,8)],-.4,.6,c); m.box((x,7.7,.2),(4.9,.9,1.3),GOLD,bev=0)
def g_peel(m): [m.tube([(x-2.2,3.6,0),(x-1.2,1.6,.3),(x+.8,1.2,.3),(x+2.4,2.8,0)],[.35,.9,.95,.3],PEEL,8) for x in(-6.6,-.6,5.6)]; [m.tube([(x-2.0,6.4,0),(x-1,4.4,.3),(x+.8,4.2,.3),(x+2.2,5.8,0)],[.35,.85,.9,.3],PEEL,8) for x in(-3.6,2.6)]
def g_wigs(m): [(m.cyl((x,0,0),(x,1.2,0),.9,OAK,n=10),m.ball((x,3.4,0),(1.9,2.0,1.6),WIG,10,6),[m.ball((x+e*1.9,2.6-k*.9,.4),(.75,.55,.8),WIG,7,4) for e in(-1,1) for k in range(2)]) for x in(-6.4,0,6.4)]
# ================================ the courthouse
PX=(-64,-41,-18,18,41,64)
def courthouse(s):
    m=Mesh(); m.sheets((0,1.7,-33),(164,3.4,88),WHITE,'rust',8.0); m.box((0,43,-47),(140,80,48),COAT,bev=1.5); m.box((0,5.4,-22.6),(142,4,2),GOLD)
    for e in(-1,1):
        for x in(41,): block(m,(e*x,40,-22.8),(26,50,1.8),WIN_,'windows',26.0); [m.box((e*x,y,-22),(29,2.2,2.6),GOLD) for y in(14,66)]; [m.box((e*x+f*14,40,-22),(1.8,54,2.4),GOLD) for f in(-1,1)]
        with m.at(RY(e*90)): block(m,(e*47,43,69.6),(36,58,1.8),WIN_,'windows',26.0)
        m.sheets((e*68,43,-25),(5,80,5),WHITE,'bolt',5); m.sheets((e*68,43,-69),(5,80,5),WHITE,'bolt',5)
    suitdoor(m,T(0,3.4,-22.4),27,44,NIGHT); m.box((0,52,-21),(33,3.4,5),GOLD); glare(m,T(0,60,-21.6),2.0)
    for e in(-1,1): m.cyl((e*16.4,3.4,-20),(e*16.4,50,-20),1.7,BRASS,n=12)
    for x in PX: m.cyl((x,3.4,-4),(x,4.9,-4),8.4,OAK,n=28,capcol=WOOD_); m.ring((x,4.6,-4),8.2,.6,GOLD,28,6); m.cyl((x,71,-4),(x,76,-4),5.4,GOLD,n=20); m.box((x,77,-4),(13,2.6,13),DARK); s.move('pillar','Pillar',(x,4.9,-4),0,1.0,(x+64)/128.0*1.2); s.solid((x,36,-4),(13,66,12))
    m.box((0,84,-34),(150,13,78),DEEP); m.box((0,91.4,-34),(156,2.4,84),GOLD); m.box((0,78.2,-34),(154,1.8,82),GOLD)
    m.slab([(-76,92.6),(76,92.6),(0,127)],-26,3,COAT,mix(DEEP,COAT,.5)); [m.tube([(e*77,93,3.6),(0,128,3.6)],1.9,GOLD,8) for e in(-1,1)]; m.slab([(-60,95.6),(60,95.6),(0,122)],3,3.7,DEEP); glare(m,T(0,103,3.4),3.2); curls(m,T(0,103,3.4),3.2); [gear(m,(e*26,100.4,3.4),6.4,BRASS,12,1.8) for e in(-1,1)]; [gavel(m,T(e*42,98.6,5.6)@RZ(-e*68),2.3,7,10) for e in(-1,1)]
    m.box((0,100,-50),(120,16,40),COAT); m.box((0,109,-50),(124,2.4,44),GOLD); [book(m,T(e*(70-k*1.5),92.6+k*5.4,-60)@RY(k*19*e),20,5.4,15,BOOKS[(k*2+e)%7]) for e in(-1,1) for k in range(4)]; gavel(m,T(0,119,-50),8,26,24)
    for e in(-1,1): block(m,(e*42,43,-71.4),(34,58,1.6),WIN_,'windows',26.0); [m.box((e*42,y,-71.6),(37,2.2,3),GOLD) for y in(13,73)]
    with m.at(RY(180)): necktie(m,T(0,46,71.6),28); glare(m,T(0,58,71),4.0); curls(m,T(0,58,71),4.0)
    steps(m,s,120,17); s.put(m)
    m=Mesh(); board(m,88,8.4,84.6,6.4); s.put(m); s.words('COURT OF NO APPEAL',(0,84.6,7.9),84,6.4); s.bulbs(edge(90.6,11,0,84.6,7.6,3.0),.75)
    m=Mesh(); m.sheets((29.5,8.2,8),(5.4,11.6,4.4),WHITE,'bolt',2.7); m.box((29.5,9.2,10.4),(4.4,8,.6),COAT); m.box((29.5,7.6,10.8),(3.2,.6,.4),INK,bev=0); m.ball((29.5,11.6,10.8),(1,1,.5),RED,10,6); m.box((29.5,14.4,8),(6,1.2,5),GOLD); [beacon(m,(e*78,3.4,6),2.6) for e in(-1,1)]; s.put(m)
    s.solid((0,55,-47),(142,110,50)); s.solid((0,1.7,-10),(164,3.4,42)); s.solid((0,1.7,14),(120,3.4,7)); s.slope((0,3.4,17),(0,0,25.5),120); s.solid((29.5,8,8.6),(5.8,14,6.6)); p=s.x.p((29.5,12.4,10.8)); H.plan['reader']=[round(v,2) for v in p]
    s.light((0,20,18),WARM,1.0,900); [s.light((e*46,22,20),WARM,.9,800) for e in(-1,1)]; s.light((0,70,44),(1,.92,.74),1.1,2000); [s.light((e*56,92,40),(.8,.88,1),.9,2200) for e in(-1,1)]; s.light((0,140,24),(.86,.9,1),1.1,2400); [s.light((e*110,70,-40),(.78,.86,1),.9,2400) for e in(-1,1)]; s.light((0,66,-116),(.84,.9,1),.9,2600); s.light((0,40,-14),WARM,.6,500)
# ================================ the scales. The game moves the beam and the two pans by the clock of the server, so they stand the same for everybody
ARM,PIVOT,SWING,ROPE=45.0,66.0,16.0,48.2
def scales(s):
    m=Mesh(); m.lathe([(12,0),(12,2.4),(10.4,3.4),(10.4,5),(7.4,6.4),(5.4,10),(4.4,26),(5.2,36),(4.2,50),(4.6,60),(6.4,64)],BRASS,26); [m.ring((0,y,0),r,.8,GOLD,26,6) for y,r in((2.4,11.8),(6.2,7.6),(26,4.8),(50,4.6),(63,6.2))]; necktie(m,T(0,56,4.6),26); m.cyl((0,PIVOT,-4.4),(0,PIVOT,5.0),4.6,DARK,n=20,capcol=BRASS); glare(m,T(0,PIVOT+14,0),3.0); glare(m,T(0,PIVOT+14,-1)@RY(180),3.0); m.cyl((0,PIVOT,0),(0,PIVOT+8,0),3.2,BRASS,n=14)
    for f in(1,-1):                                                                                           # a blindfold, pushed up so that it can see who pays
        with m.at(RY(0 if f>0 else 180)): m.box((0,PIVOT+20.6,2.2),(20.4,3.0,6),CREAM,bev=.5); [m.slab([(10,PIVOT+20),(16,PIVOT+17+k*3),(15.4,PIVOT+20+k*3),(10,PIVOT+21.6)],-1-k,0-k,CREAM) for k in range(2)]
    for e in(-1,1): m.cyl((e*ARM*.98,0,0),(e*ARM*.98,.9,0),15.4,DARK,n=36,capcol=STEEL); m.ring((e*ARM*.98,.8,0),15.2,.5,GOLD,36,5)
    s.put(m); s.move('beam','Beam',(0,PIVOT,0)); [s.move('pan','Pan',(0,0,0),0,1.0,e) for e in(-1,1)]; s.solid((0,34,0),(13,68,13)); s.solid((0,2,0),(22,4,9)); s.solid((0,2,0),(9,4,22)); [s.solid((e*ARM*.98,.45,0),(28,.9,13)) for e in(-1,1)]; [s.solid((e*ARM*.98,.45,0),(13,.9,28)) for e in(-1,1)]
    H.plan['scale']=[ARM,PIVOT,SWING,ROPE]; [s.light((e*24,26,26),WARM,.9,900) for e in(-1,1)]; s.light((0,74,34),WARM,.9,1100); s.light((0,40,-36),WARM,.8,900)
def beam_():
    m=Mesh(); m.slab([(-ARM,1.3),(-ARM,-1.3),(-20,-2.6),(0,-4.6),(20,-2.6),(ARM,-1.3),(ARM,1.3),(20,3.2),(0,5.4),(-20,3.2)],-1.8,1.8,GOLD,BRASS); m.cyl((0,0,-3.2),(0,0,3.2),5.2,BRASS,n=22,capcol=RIM); [m.ring((0,0,f*3.2),4.4,.6,GOLD,20,5,'z') for f in(-1,1)]; [(m.ball((e*ARM,0,0),(3.0,3.0,3.0),RED,12,7),m.ring((e*ARM,-3.6,0),1.5,.5,DARK,14,5,'z')) for e in(-1,1)]; [leaf_gear(m,(e*20,0,1.8),3.6,BRASS,.8,10) for e in(-1,1)]; return m
def pan_():
    """what a Toon stands on is at 0, and the hook is ROPE higher"""
    m=Mesh(); m.cyl((0,-.7,0),(0,0,0),13.6,BRASS,n=36,capcol=GOLD); m.lathe([(0,-4.4),(6,-3.8),(11,-2.2),(13.6,-.7)],BRASS,32); m.ring((0,-.3,0),13.8,.75,RIM,36,6); m.ring((0,.05,0),9.0,.22,BRASS,32,4)
    for k in range(3): a=2*PI*k/3+PI/2; x,z=13.2*math.cos(a),13.2*math.sin(a); m.tube([(x,0,z),(x*.06,ROPE-3.4,z*.06)],.34,DARK,5); m.ball((x,.5,z),(.9,.9,.9),RED,8,5)
    m.ball((0,ROPE-3,0),(1.3,1.3,1.3),DARK,10,6); m.ring((0,ROPE-1.2,0),1.2,.4,DARK,12,5,'x'); return m
# ================================ the judge and the jury
def bench(s):
    m=Mesh(); ledge(m,74,40,5,-6); m.box((0,17.6,2),(56,24,16),OAK,bev=.8); m.box((0,30.2,2),(60,2.4,19),WOOD_); m.box((0,31.6,2),(57,.8,16),GOLD)
    for e in(-1,0,1): m.box((e*18,17.4,10.2),(15,18,.8),WOOD_); m.box((e*18,17.4,10.7),(12.6,15.4,.4),mul(OAK,1.15),bev=0)
    m.box((0,25.6,11.2),(32,5.2,1.4),GOLD); m.box((0,25.6,11.9),(30,4,.6),INK,bev=0); scowl(m,T(0,15.4,10.0),1.9); [(m.sheets((e*33,26,0),(6.6,40,9),WHITE,'rust',6.6),m.box((e*33,46.8,0),(9,2.2,11),GOLD),beacon(m,(e*33,47.8,0),2.4)) for e in(-1,1)]
    with m.at(T(0,0,-13)): m.lathe([(19,6),(19,26),(17,40),(12,48),(4,52)],ROBE,26,'plain',0,0.0,True,(0,360),None,(1,.62)); m.slab([(-5,51),(5,51),(3.4,44),(0,46.4),(-3.4,44)],9.0,11.0,WHITE); necktie(m,T(0,48,10.4)@RX(-9),15)
    m.tube([(-16,44,-11),(-21,37,-2),(-14,33.4,5)],[4.6,4.2,3.2],ROBE,11); m.ball((-13,33.6,6),(3.1,2.0,3.1),STEEL,11,6); m.cyl((15,32,5),(15,33.8,5),6.2,OAK,n=24,capcol=WOOD_); m.ring((15,33.4,5),6,.5,GOLD,24,5)
    book(m,T(-22,32,3)@RY(14),9,3,7,BOOKS[0]); book(m,T(-22,35,3)@RY(-8),8,2.6,6,BOOKS[2]); s.put(m); s.move('judge','JudgeHead',(0,58,-10)); s.move('arm','JudgeArm',(17,44,-11))
    m=Mesh(); board(m,44,7.6,101,-10); [m.cyl((e*19,40,-20),(e*19,100,-12),1.1,IRON,n=7) for e in(-1,1)]; s.put(m); s.flash(['ALL RISE','ALL FALL','ALL PAY'],(0,101,-8.4),42,6.4); s.bulbs(edge(46,9.6,0,101,-8.8,3.0),.72); s.words('JUDGE NOTLEST',(0,25.6,12.5),27,2.8)
    s.solid((0,40,-6),(76,80,42)); s.light((0,24,34),WARM,1.0,900); s.light((0,62,26),WARM,1.1,1300)
    m=Mesh(); m.cyl((0,0,36),(0,.5,36),8.6,OAK,n=28,capcol=WOOD_); m.ring((0,.4,36),8.4,.35,GOLD,28,5)                                                                 # where the accused stands
    for lo,hi in((-150,-30),(30,150)): m.tube([(7.8*math.sin(math.radians(a)),4.3,36+7.8*math.cos(math.radians(a))) for a in range(lo,hi+1,15)],.55,GOLD,7)
    for a in range(-150,151,30): m.cyl((7.8*math.sin(math.radians(a)),.4,36+7.8*math.cos(math.radians(a))),(7.8*math.sin(math.radians(a)),4.2,36+7.8*math.cos(math.radians(a))),.42,BRASS,n=7) if abs(a)>=30 else None
    s.put(m); p=s.x.p((0,0,36)); q=s.x.p((0,69,-6)); H.plan['dock']=[round(v,2) for v in p+q]
    for a in(-120,-90,-60,60,90,120): x,z=7.8*math.sin(math.radians(a)),36+7.8*math.cos(math.radians(a)); s.solid((x,2.2,z),(1.0,4.4,4.4),0)
    s.light((0,16,44),WARM,.8,420)
def jury(s):
    m=Mesh(); ledge(m,88,34,5,-8); m.box((0,10.4,4),(82,10,3),OAK); m.box((0,16.2,4),(85,1.8,5),GOLD); m.box((0,14,-8),(82,17,3),OAK); m.box((0,23.4,-8),(85,1.8,5),GOLD); m.sheets((0,27,-22),(86,42,4),WHITE,'rust',7.0); m.box((0,48.8,-22),(89,2,7),GOLD)
    for i in range(6): m.box((-34+i*13.6,10.2,5.7),(11,7.4,.7),WOOD_); m.box((-34+i*13.6,10.2,6.1),(8.8,5.4,.3),mul(OAK,1.15),bev=0)
    [(m.sheets((e*43,15,-2),(5.4,20,7),WHITE,'bolt',5.4),m.box((e*43,25.6,-2),(7.4,2,9),GOLD),beacon(m,(e*43,26.6,-2),2.2)) for e in(-1,1)]; s.put(m)
    for r,(y,z) in enumerate(((15.6,0),(23.4,-13))): [s.move('juror','Juror',(-34+i*13.6,y,z),0,1.0,i*.5+r*1.3) for i in range(6)]
    A=Spot.__new__(Spot); A.x=s.x@T(0,48,-22); A.turn=s.turn; A.big=s.big; billboard(A,['THE JURY IS OUT','OUT OF PATIENCE','GUILTY UNTIL PROVEN BROKE'],66,9,10); s.solid((0,24,-9),(90,48,32)); s.light((0,24,26),WARM,1.0,800); [s.light((e*30,34,14),WARM,.8,700) for e in(-1,1)]; p=s.x.p((0,0,20)); q=s.x.p((0,40,-4)); H.plan['jury']=[round(v,2) for v in p+q]
def signal(s):
    """over the street: what the light says changes, and it never says go"""
    m=Mesh()
    for e in(-1,1): m.sheets((e*27.4,18,0),(5,36,5),WHITE,'bolt',5); m.box((e*27.4,1.6,0),(8,3.2,8),DARK); m.box((e*27.4,36.8,0),(7.4,2,7.4),GOLD); s.solid((e*27.4,18,0),(6,36,6)); beacon(m,(e*27.4,37.8,0),2.0)
    m.box((0,31.6,0),(52,2.6,3),IRON); board(m,46,8,25.4,.6); 
    with m.at(RY(180)): board(m,46,8,25.4,.6)
    s.put(m); s.flash(['OBJECTION!','OVERRULED!','ORDER! (PAY FIRST)'],(0,25.4,2.1),44,6.6); s.flash(['OBJECTION!','SUSTAINED!','NEXT!'],(0,25.4,-2.1),44,6.6,'amber',180); s.bulbs(edge(48.4,10.4,0,25.4,1.8,3.0),.7); s.light((0,18,0),WARM,.9,500)
# ================================ laying it out
SHOPS=((-44,135,90,'LOOPHOLES','HOLES IN EVERY LAW',hexc('c9763a'),t_loop,g_loop,['HOLE\nFOODS','WHOLE\nTRUTH?']),(-44,177,90,'SUE-VENIRS','YOU TOUCH IT, WE SUE',hexc('4f79a8'),t_gavel,g_gavels,['SUE','SUE\nTOO']),
    (44,135,-90,'FINE PRINT','IF YOU CAN READ THIS, PAY',hexc('5f7f6c'),t_lens,g_print,['READ\nIT','YOU\nAGREED']),(44,177,-90,'LEGAL BRIEFS','ONE SIZE FITS NOBODY',hexc('8a5f9c'),t_briefs,g_briefs,['SHORT','BRIEF']),
    (-164,74,90,'THE LAST APPEAL','SLIPPERY SINCE 1926',hexc('a8404e'),t_peel,g_peel,['APPEAL','A PEEL']),(164,74,-90,'WIGS AND WRITS','LOOK WISE. SAY NO.',hexc('3c7f8c'),t_wig,g_wigs,['CURL','UP AND\nPAY']))
def lay():
    courthouse(Spot(0,-112)); scales(Spot(0,17)); signal(Spot(0,104))
    for x,z,t,name,line,coat,top,goods,signs in SHOPS:
        A=Spot(x,z,t); shop(A,name,line,coat,top,goods,signs); y=36.4
        if top is t_gavel: A.move('bang','ShopGavel',(13,y+10,-10),0,1.0)
        if top is t_lens: A.move('lens','Lens',(0,y+16,-8),0,1.0)
    book_tower(Spot(-142,152,140,1.0),['IT IS ALL IN\nTHE BOOKS','THE BOOKS\nARE COOKED'],'LAW LIBRARY'); cabinet(Spot(142,152,-140,1.0),['CASE CLOSED','CASE OPEN. NO, CLOSED.'],'FILED AWAY')
    hourglass(Spot(-172,-134,42,1.08),['BILLABLE HOURS','THAT LOOK COST YOU $9'],'TIME SERVED'); statue(Spot(172,-134,-42,1.08),['STATUE OF LIMITATIONS','TOO LATE','WAY TOO LATE'],'EXPIRED')
    cabinet(Spot(-218,20,90,.74),['LOST: YOUR CASE','FOUND: YOUR WALLET'],'MISFILED'); book_tower(Spot(218,20,-90,.74),['THROW THE BOOK','AT EVERYBODY'],'OVERDUE')
    bench(Spot(-192,-46,90)); jury(Spot(194,-44,-90))
    # the junction: four roads meet under the scales, and no one has the right of way
    G=mix((222,226,234),COAT,.20); street(-240,240,-198,195,G,'pave',.05); street(-104,104,-60,92,mix(G,WHITE,.25),'pave',.10)
    for x0,x1,z0,z1 in((-22,22,62,206),(-22,22,-84,-28),(-150,-62,2,32),(62,150,2,32)): street(x0,x1,z0,z1,ROAD,'grey',.12)
    for e in(-1,1):
        for z0,z1 in((62,206),(-84,-28)): street(e*22.7-.7,e*22.7+.7,z0,z1,GOLD,'plain',.16)
        for z in(2,32): street(min(e*62,e*150),max(e*62,e*150),z-.6,z+.6,GOLD,'plain',.16)
        for k in range(5): street(min(e*66,e*78),max(e*66,e*78),4.4+k*5.6,7.4+k*5.6,CREAM,'plain',.17)
        for k in range(6): street(min(e*(83+k*11),e*(89+k*11)),max(e*(83+k*11),e*(89+k*11)),16.4,17.6,GOLD,'plain',.17)
    for z0,z1 in((66,76),(-42,-32)): [street(-19+k*7,-15+k*7,z0,z1,CREAM,'plain',.17) for k in range(6)]
    [street(-.7,.7,82+i*12,89+i*12,GOLD,'plain',.17) for i in range(10)]; [street(-.7,.7,-80+i*12,-73+i*12,GOLD,'plain',.17) for i in range(3)]
    A=Spot(0,17)
    for n in range(36):
        for r0,r1,c in((0,20,DEEP),(20,22.4,GOLD),(22.4,58,mix(COAT,DEEP,.35) if n%2 else mix(COAT,WHITE,.10)),(58,61,GOLD)):
            sx=1.06; V=[A.x.p((r*sx*math.sin(t),.15,r*.72*math.cos(t))) for r,t in((r0,2*PI*n/36),(r1,2*PI*n/36),(r1,2*PI*(n+1)/36),(r0,2*PI*(n+1)/36))]; city_base.floor_('square',V[1:] if r0==0 else V,c,'plain')
    # red tape, all the way to the door
    for e in(-1,1):
        B=Spot(0,0); pts=[(e*27,-34),(e*27,-50),(e*27,-66),(e*27,-82)]
        m=Mesh()
        for x,z in pts:
            with m.at(T(x,0,z)): m.lathe([(2.2,0),(2.0,.6),(.5,1.1),(.5,5.4),(.9,5.6),(0,6.6)],BRASS,12); m.ball((0,6.5,0),(1,1,1),GOLD,9,5)
            B.solid((x,3.2,z),(2.2,6.4,2.2))
        for (x,z),(x1,z1) in zip(pts,pts[1:]):
            n=8; P2=[(x,5.0-1.9*math.sin(PI*i/n),z+(z1-z)*i/n) for i in range(n+1)]
            for p,r in zip(P2,P2[1:]): [m.poly(V,TAPE) for V in([(p[0],p[1]-.8,p[2]),(r[0],r[1]-.8,r[2]),(r[0],r[1]+.8,r[2]),(p[0],p[1]+.8,p[2])],[(p[0],p[1]+.8,p[2]),(r[0],r[1]+.8,r[2]),(r[0],r[1]-.8,r[2]),(p[0],p[1]-.8,p[2])])]
            B.solid((x,3,(z+z1)/2),(.8,6,abs(z1-z)))
        B.put(m)
    for x,z in[(e*28,z) for e in(-1,1) for z in(156,118,84)]+[(e*76,z) for e in(-1,1) for z in(-22,56)]+[(e*118,z) for e in(-1,1) for z in(-4,38)]+[(e*40,-62) for e in(-1,1)]+[(e*150,104) for e in(-1,1)]:
        q=Spot(x,z); p=q.x.p((0,0,0)); q.light((0,11,0),WARM,.95,260); bit('Lamp',p[0],p[2],inward(ANGLE),1.0); q.solid((0,6,0),(2.6,12,2.6))
    for x,z in((-112,-84),(112,-84),(-94,92),(94,92),(-92,-44),(92,-44),(-218,104),(218,104),(-134,-86),(134,-86)): p=Spot(x,z).x.p((0,0,0)); bit('Tree',p[0],p[2],x*3,1.1); Spot(x,z).solid((0,8,0),(9,16,9))
    for x,z,t,w in((-29,166,60,'OBJECTIONS\n$2 EACH\n3 FOR $9'),(29,148,-60,'NO PARKING\nNO STANDING\nNO SITTING\nNO'),(-29,124,50,'SILENCE\nWILL BE USED\nAGAINST YOU'),(30,170,-50,'FREE ADVICE:\nDO NOT ASK'),(-34,60,20,'RIDE THE\nSCALES\nAT YOUR\nOWN FAULT'),(56,-22,-20,'YOU WILL BE\nWEIGHED AND\nFOUND\nDELICIOUS'),(-52,-76,20,'NO\nTAP DANCING\nIN COURT'),(-140,-24,70,'GET YOUR\nVERDICT HERE\nALWAYS FRESH'),(52,-76,-20,'JUSTICE IS\nSERVED.\nSOUP IS NOT.')): easel(Spot(x,z,t,1.15),w)
finish(lay)
# ================================ what moves, each on its own
bit_('Beam',beam_()); bit_('Pan',pan_()); m=Mesh(); gavel(m,T(0,5.6,0),5.6,13,64); bit_('Pillar',m)
m=Mesh(); glare(m,X(),4.0); curls(m,X(),4.0); bit_('JudgeHead',m)
m=Mesh(); m.tube([(0,0,0),(4,-5,7),(0,-2.0,15)],[4.6,4.2,3.2],ROBE,11); m.ball((-1,-1.6,16),(2.8,2.8,2.8),STEEL,11,6)
with m.at(T(-1,-1.6,16)): m.cyl((0,0,-3),(0,0,9),.9,WOOD_,n=10); m.cyl((0,-5.2,9.4),(0,5.2,9.4),3.4,WOOD_,n=20,capcol=mix(WOOD_,WHITE,.18)); [m.cyl((0,e*3.3,9.4),(0,e*4.7,9.4),3.8,GOLD,n=20,capcol=BRASS) for e in(-1,1)]
bit_('JudgeArm',m)
m=Mesh(); m.lathe([(4.4,-6),(4.6,-1),(3.6,2.2),(1.4,3.2)],NIGHT,14); scowl(m,T(0,6.2,-1.2),1.45); necktie(m,T(0,2.6,3.3),6.4); m.cyl((4.6,-1,3),(5.0,7.6,3),.35,WOOD_,n=6); m.box((5.0,10.0,3),(8.2,4.8,.5),CREAM,bev=.2); m.box((5.0,10.0,3.3),(7.4,4.0,.1),TAPE,bev=0); m.ball((4.6,1.6,3.2),(1.1,1.1,1.1),STEEL,8,5); bit_('Juror',m)
m=Mesh(); m.box((0,0,-8),(51,22.6,17),mix(COAT,STEEL,.30)); m.box((0,0,.6),(52.6,24.4,1.8),COAT,bev=.5); m.box((0,0,1.7),(49,21,.4),mix(COAT,WHITE,.12),bev=0); m.box((0,5.2,2.1),(34,6.6,.6),GOLD); m.box((0,5.2,2.5),(32.4,5.2,.3),CREAM,bev=0); m.tube([(-8,-3.4,1.8),(-8,-4.6,4.2),(8,-4.6,4.2),(8,-3.4,1.8)],.9,BRASS,8)
[m.box((-21+k*6,12.4+(k*5%3)*.8,-8),(.8,6,14),(PAPER,CREAM,hexc('e8c98a'))[k%3],bev=0) for k in range(8)]; bit_('Drawer',m)
m=Mesh(); m.ball((0,0,0),(.5,.5,.5),SAND,5,3); bit_('SandBit',m)
m=Mesh(); m.box((0,4.4,0),(.9,10,.4),INK); m.cyl((0,0,-.2),(0,0,.5),1.1,RED,n=12); bit_('HandL',m); m=Mesh(); m.box((0,2.8,0),(1.3,7,.4),INK); m.cyl((0,0,-.2),(0,0,.5),1.0,GOLD,n=12); bit_('HandS',m)
m=Mesh(); m.cyl((0,0,0),(-10,0,0),1.1,WOOD_,n=10); m.cyl((-13,-5.4,0),(-13,5.4,0),4.0,WOOD_,n=20,capcol=mix(WOOD_,WHITE,.18)); [m.cyl((-13,e*3.4,0),(-13,e*4.8,0),4.4,GOLD,n=20,capcol=BRASS) for e in(-1,1)]; m.ball((0,0,0),(1.9,1.9,1.9),RED,10,6); bit_('ShopGavel',m)
m=Mesh(); m.ring((0,0,0),7.2,1.0,GOLD,30,7,'z'); m.ring((0,0,0),6.3,.4,BRASS,30,5,'z'); m.cyl((5.2,-5.2,0),(11,-11,0),1.2,WOOD_,n=10); m.ball((11.2,-11.2,0),(1.6,1.6,1.6),RED,9,5); m.ball((0,0,.1),(3.6,2.8,1.2),WHITE,14,8); m.ball((0,-.2,1.0),(1.9,1.9,.7),RED,12,7); m.ball((0,-.2,1.5),(.9,.9,.4),INK,8,5)
with m.at(T(0,3.2,1.0)@RZ(-14)): m.box((0,0,0),(8,1.3,1.2),DIM)
bit_('Lens',m)
save()
