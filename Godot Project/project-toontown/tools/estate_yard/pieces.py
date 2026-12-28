"""Every piece of the estate yard. +z is the front of a piece, one unit is a foot."""
import sys,os
HERE=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,os.path.join(HERE,'..','pitchfork_place')); sys.path.insert(0,os.path.join(HERE,'..','funny_farm_playground'))
from scenery import *
STONE,STONE2,SLATE,IRON,YEL,SKY=map(hexc,('d9cfbb','c9bda6','8f97a3','4c5563','ffd34d','8fd0f2'))
BLOOMS=[hexc(c) for c in('f2607a','ffd34d','fbf8f0','b98be0','ff9b4a','7fb6f5')]
PIECE={}; SOLID={}; FLAGS={}
def piece(name,solid=(),flags=''):
    """solid: ('box',x,y,z,w,h,d) or ('post',x,z,r,h) rows. flags: L leans with the ground, S small enough to cast no shadow."""
    def wrap(f): PIECE[name]=f; SOLID[name]=[list(s) for s in solid]; FLAGS[name]=flags; return f
    return wrap
def bloom(m,x,y,z,r,col,mid=YEL,tilt=0,petals=6):
    with m.at(T(x,y,z)@RX(20)@RZ(tilt)):
        for k in range(petals):
            with m.at(RY(360*k/petals)): P=[(0,0,0),(r*.4,r*.12,r*.6),(0,r*.05,r*1.1),(-r*.4,r*.12,r*.6)]; m.poly(P,mul(col,1.06)); m.poly(P[::-1],mul(col,.85))
        m.ball((0,r*.08,0),(r*.34,r*.26,r*.34),mid,6,3)
def tuft(m,n,h,seed,col=(96,170,70)):
    q=random.Random(seed)
    for i in range(n):
        a=q.uniform(0,6.28); d=q.uniform(0,.35); x,z=d*math.sin(a),d*math.cos(a); l=h*q.uniform(.7,1.15); b=q.uniform(.15,.5); w=.09; c=mul(col,q.uniform(.85,1.15)); t=(x+b*math.sin(a),l,z+b*math.cos(a)); s,o=math.cos(a)*w,-math.sin(a)*w
        A=[(x-s,0,z-o),(x+s,0,z+o),t]; m.poly(A,[mul(c,.75),mul(c,.75),mul(c,1.2)],flat=True); m.poly(A[::-1],[mul(c,1.2),mul(c,.75),mul(c,.75)],flat=True)
for i in range(3): piece('tuft%d'%i,flags='LS')(lambda m,i=i:tuft(m,9+i*3,.8+.25*i,i,[(104,178,72),(86,160,64),(126,190,80)][i]))
for i in range(6):
    def f(m,i=i):
        q=random.Random(40+i); tuft(m,7,.7,60+i)
        for k in range(5):
            a=k*1.26+q.uniform(-.3,.3); d=.55 if k else 0; h=q.uniform(.8,1.25); x,z=d*math.sin(a),d*math.cos(a); m.cyl((x*.6,0,z*.6),(x,h,z),.045,GREEN,n=4,cap=False); bloom(m,x,h,z,.34,BLOOMS[i],YEL if i!=1 else hexc('b8651f'),q.uniform(-12,12))
    piece('flower%d'%i,flags='LS')(f)
for i in range(3):
    def f(m,i=i):
        q=random.Random(i); r=[1.15,1.35,.95][i]; c=mul(STONE if i%2==0 else STONE2,q.uniform(.96,1.04)); P=[(r*q.uniform(.86,1.1)*math.cos(2*math.pi*k/9),r*.8*q.uniform(.86,1.1)*math.sin(2*math.pi*k/9)) for k in range(9)]
        top=[(x*.9,.13,-z*.9) for x,z in P]; m.poly(top,mul(c,1.05)); 
        for k in range(9): a,b=P[k],P[(k+1)%9]; m.poly([(a[0],-.5,-a[1]),(b[0],-.5,-b[1]),(b[0]*.9,.13,-b[1]*.9),(a[0]*.9,.13,-a[1]*.9)],mul(c,.82))
    piece('step%d'%i,flags='LS')(f)
@piece('bush',[('post',0,0,1.5,2.4)])
def _(m):
    for x,y,z,r in((0,1.2,0,1.5),(1.05,.85,.3,1.05),(-1.05,.9,.2,1.1),(.1,.8,-.95,1.0),(0,.75,1.0,.9)): m.ball((x,y,z),(r,r*.9,r),(84,158,66),11,7)
@piece('bushrose',[('post',0,0,1.5,2.4)])
def _(m):
    PIECE['bush'](m); q=random.Random(4)
    for k in range(13): a=q.uniform(0,6.28); e=q.uniform(.25,1.2); m.ball((1.6*math.cos(e)*math.sin(a),1.1+1.35*math.sin(e),1.6*math.cos(e)*math.cos(a)),.24,BLOOMS[0] if k%3 else BLOOMS[2],7,5)
@piece('topiary',[('post',0,0,1.1,6)])
def _(m):
    m.lathe([(.9,0),(1.15,1.3),(1.28,1.35),(1.28,1.6),(1.0,1.6),(0,1.5)],hexc('c9663d'),14); m.cyl((0,1.4,0),(0,5.2,0),.14,BROWN,n=6,cap=False)
    for y,r in((2.7,1.15),(4.4,.85),(5.7,.55)): m.ball((0,y,0),(r,r*.92,r),(78,152,64),13,8)
@piece('mushrooms',flags='LS')
def _(m):
    for x,z,h,r in((0,0,.95,.6),(.75,.3,.6,.4),(-.55,.5,.45,.32)):
        m.cyl((x,0,z),(x,h,z),r*.3,CREAM,n=8,cap=False)
        with m.at(T(x,h-.08,z)): m.lathe([(0,.02),(r,0),(r*.9,r*.42),(r*.5,r*.72),(0,r*.82)],RED,12); [m.ball((r*.62*math.sin(k*2.1),r*.62,r*.62*math.cos(k*2.1)),r*.13,WHITE,6,4) for k in range(3)]
@piece('fence',[('box',0,1.4,0,5.0,2.8,.6)],'L')
def _(m):
    for x in(-2.5,2.5): m.box((x,1.3,0),(.4,3.6,.4),WHITE); m.ball((x,3.2,0),.3,SKY,10,6)
    for y in(.75,1.95): m.box((0,y,-.1),(5,.3,.14),mul(WHITE,.95))
    for k in range(5): x=-1.8+k*.9; m.slab([(x-.26,.12),(x+.26,.12),(x+.26,2.35),(x,2.75),(x-.26,2.35)],0,.14,WHITE,mul(WHITE,.88))
@piece('arch',[('post',-4.6,0,.6,9),('post',4.6,0,.6,9)])
def _(m):
    q=random.Random(9)
    for s in(-1,1):
        m.box((s*4.6,.45,0),(1.5,1.9,1.5),STONE,'stones'); m.box((s*4.6,1.5,0),(1.7,.22,1.7),mul(STONE,1.05))
        for z in(-.45,.45): m.box((s*4.6,4.9,z),(.34,7,.28),WHITE)
        for y in(2.6,4.1,5.6,7.1): m.box((s*4.6,y,0),(.24,.22,.9),WHITE)
    R=[(4.6*math.cos(math.pi*k/16),8.3+2.5*math.sin(math.pi*k/16)) for k in range(17)]
    for z in(-.45,.45): m.tube([(x,y,z) for x,y in R],.2,WHITE,7)
    for k in range(1,16): m.cyl((R[k][0],R[k][1],-.45),(R[k][0],R[k][1],.45),.12,WHITE,n=5,cap=False)
    for k in range(17):
        x,y=R[k]; 
        for z in(-.4,.4): m.ball((x+q.uniform(-.2,.2),y+.12,z),(.62,.5,.5),mul((84,158,66),q.uniform(.9,1.1)),8,5)
        if k%2==0: m.ball((x,y+.48,.62),.34,BLOOMS[0],8,5); m.ball((x+.3,y+.2,.82),.24,BLOOMS[2],7,5)
    for s in(-1,1):
        for k in range(8): m.ball((s*4.6+q.uniform(-.35,.35),2+k*.85,.5+q.uniform(-.1,.2)),(.45,.42,.35),mul((84,158,66),q.uniform(.9,1.1)),7,5); (k%2) or m.ball((s*4.6+q.uniform(-.3,.3),2.2+k*.85,.88),.24,BLOOMS[k%3],7,5)
    O=[(-3.7,-.75),(3.7,-.75),(4.05,0),(3.7,.75),(-3.7,.75),(-4.05,0)]
    m.slab([(x,8.35+y) for x,y in O],-.16,.16,hexc('b9783c'),mul(BROWN,1.1)); m.slab([(x*.94,8.35+y*.8) for x,y in O],.16,.2,hexc('ffe9b8')); m.slab([(x*.94,8.35+y*.8) for x,y in O][::-1] and [(-x*.94,8.35+y*.8) for x,y in O][::-1],-.2,-.16,hexc('ffe9b8'))
    for s in(-1,1): m.cyl((s*3,9.0,0),(s*3,10.1,0),.06,IRON,n=5,cap=False)
@piece('lamp',[('post',0,0,.5,8)])
def _(m):
    m.lathe([(.8,0),(.75,.5),(.42,.8),(.3,1.1),(.2,1.5),(.17,6.2),(.3,6.4),(.55,6.5),(.55,6.62),(0,6.62)],hexc('3f6b8c'),12)
    for k in range(4): a=math.pi*(k*.5+.25); m.cyl((.46*math.sin(a),6.6,.46*math.cos(a)),(.62*math.sin(a),7.9,.62*math.cos(a)),.05,hexc('3f6b8c'),n=5,cap=False)
    m.lathe([(.95,7.85),(.8,8.05),(.35,8.6),(.12,8.75),(.12,8.9),(0,8.95)],hexc('3f6b8c'),12); m.lathe([(.95,7.85),(0,7.84)][::-1],hexc('3f6b8c'),12); m.ball((0,9.05,0),.17,GOLD,8,5)
@piece('bulb',flags='S')
def _(m): m.lathe([(0,0),(.36,.02),(.5,1.2),(0,1.22)],hexc('fff0a8'),12)
@piece('bench',[('box',0,1.0,-.2,5.6,2.0,2.0)])
def _(m):
    for x in(-2.1,2.1): m.box((x,.55,.1),(.34,1.9,1.5),SLATE); m.box((x,2.3,-.85),(.3,2.3,.28),SLATE)
    for i in range(3): m.box((0,1.6,-.45+i*.55),(5.6,.2,.46),hexc('d98f4a'),'boards',vert=True)
    for i in range(2): m.box((0,2.35+i*.75,-.7),(5.6,.56,.18),hexc('d98f4a'),'boards',vert=True)
@piece('sign',[('post',0,0,.4,5)])
def _(m):
    for s in(-1,1): m.box((s*2.1,1.9,0),(.34,4.8,.34),BROWN); m.ball((s*2.1,4.4,0),.28,GOLD,8,5)
    m.slab([(-2.9,2.3),(2.9,2.3),(3.1,3.1),(2.9,3.9),(-2.9,3.9),(-3.1,3.1)],.1,.4,hexc('b9783c'),mul(BROWN,1.1)); m.slab([(-2.7,2.45),(2.7,2.45),(2.85,3.1),(2.7,3.75),(-2.7,3.75),(-2.85,3.1)],.4,.44,hexc('ffe9b8'))
    for x,c in((-2.2,0),(2.3,3)): m.ball((x,.3,.4),(.5,.35,.4),(84,158,66),8,5); bloom(m,x,.75,.5,.32,BLOOMS[c])
# --- garden ---
@piece('shed',[('box',0,4,0,9,8,7)])
def _(m):
    m.box((0,-1.9,0),(8.8,4.2,6.8),STONE,'stones',skip='Y')
    W=hexc('f3c66a'); m.box((0,3.2,0),(8.4,7.4,6.4),W,'boards',vert=True,skip='yY')
    g=[(-4.2,6.9),(4.2,6.9),(0,10.4)]; m.slab(g,-3.2,3.2,W,W,'boards',vert=True)
    for s in(-1,1):
        P=[(s*5.0,6.15,3.9),(s*5.0,6.15,-3.9),(0,10.75,-3.9),(0,10.75,3.9)]; P=P if s>0 else P[::-1]; m.poly(P,hexc('d9574a'),'shingle'); m.poly([(x,y-.22,z) for x,y,z in P][::-1],mul(CREAM,.8))
        for z in(-3.9,3.9): m.cyl((s*5.0,6.05,z),(0,10.65,z),.17,CREAM,n=5)
        m.box((s*4.2,3.4,3.2),(.4,7,.4),CREAM); m.box((s*4.2,3.4,-3.2),(.4,7,.4),CREAM)
    m.ball((0,10.8,3.9),.3,GOLD,8,5)
    m.box((0,3.0,3.24),(3.2,6.2,.12),CREAM); m.box((0,2.95,3.32),(2.7,5.8,.14),hexc('4f9d8f'),'boards',vert=True)
    m.slab([(.36*math.cos(k*.5236),7.9+.36*math.sin(k*.5236)) for k in range(12)],3.2,3.34,hexc('9fdcff')); m.ring((0,7.9,3.3),.5,.14,CREAM,16,5,'z')
    for y in(1.3,4.6): m.box((0,y,3.42),(2.5,.36,.08),CREAM)
    m.ball((.95,3,3.5),.17,GOLD,8,5); m.box((0,.1,4.0),(3.6,.5,1.6),STONE,'stones')
    m.box((-4.5,3.9,0),(.3,2.4,2.8),CREAM); m.box((4.5,3.9,0),(.3,2.4,2.8),CREAM); m.box((-4.62,3.9,0),(.2,1.9,2.3),hexc('9fdcff')); m.box((4.62,3.9,0),(.2,1.9,2.3),hexc('9fdcff'))
    for s in(-1,1):
        m.box((s*4.75,2.5,0),(.7,.6,3),hexc('c9663d')); [bloom(m,s*4.9,3.15,z,.36,BLOOMS[int(z)+2]) for z in(-1,0,1)]
    for k,(y,l) in enumerate(((5,3.2),(5,2.7))): m.cyl((3.0+k*.62,1.0,3.5),(3.0+k*.62,5.0,3.4),.09,WOOD,n=6)
    m.slab([(2.6,.2),(3.4,.2),(3.4,1.3),(2.6,1.3)],3.4,3.5,SLATE)
    for t in(-.3,0,.3): m.box((3.62+t,.55,3.5),(.08,.9,.08),RED)
@piece('scarecrow',[('post',0,0,.7,7)])
def _(m): scarecrow(m,1)
@piece('pots',[('post',0,0,1.6,2)])
def _(m):
    for x,z,s,c in((-1,0,1,0),(.7,.5,.8,3),(.5,-.9,.9,1)):
        with m.at(T(x,0,z)@S(s)): m.lathe([(.5,0),(.75,1.0),(.88,1.02),(.88,1.3),(.7,1.3),(0,1.2)],hexc('c9663d'),12); [bloom(m,.4*math.sin(k*2.1),1.75+.12*k,.4*math.cos(k*2.1),.36,BLOOMS[c]) or m.cyl((0,1.2,0),(.4*math.sin(k*2.1),1.75+.12*k,.4*math.cos(k*2.1)),.05,GREEN,n=4) for k in range(3)]
@piece('can',[('post',0,0,1.0,2)])
def _(m):
    c=hexc('4fa3d8'); m.lathe([(0,0),(.95,0),(1.0,.15),(.9,1.7),(.75,1.75),(0,1.5)],c,14); m.cyl((.7,.5,0),(2.0,1.9,0),.2,c,r2=.13,n=8); m.cyl((1.95,1.85,0),(2.25,2.15,0),.15,mul(c,.85),r2=.42,n=10); m.ring((-.75,1.2,0),.75,.1,mul(c,.85),16,6,'z',(180,360)); m.ring((0,1.7,0),.7,.09,mul(c,.85),14,6,'x',(270,450))
@piece('hive',[('post',0,0,1.0,4)])
def _(m):
    for a in(-1,1):
        for b in(-1,1): m.box((a*.7,.5,b*.7),(.22,1.6,.22),BROWN)
    m.box((0,1.3,0),(2.2,.22,2.2),WOOD); m.lathe([(1.05,1.4),(1.12,1.8),(1.0,2.3),(.98,2.35),(.85,2.9),(.8,2.95),(.5,3.4),(0,3.6)],lambda i,j:GOLD if i%2==0 else mul(GOLD,.88),16); m.ball((0,1.85,1.0),(.28,.28,.16),DARK,8,5); bee(m,T(1.3,3.3,.6)@RY(40),.36); bee(m,T(-1.1,2.6,1.0)@RY(-30),.3)
@piece('sunflowers',[('post',0,0,.8,4)])
def _(m):
    for x,z,h in((-1.3,0,5.2),(0,.3,6.2),(1.3,-.1,4.6)): sunflower(m,x,z,h,.2*x)
@piece('trellis',[('box',0,3,0,6,6,.8)])
def _(m):
    q=random.Random(2)
    for x in(-3,3): m.box((x,3.1,0),(.36,7.2,.36),WHITE); m.ball((x,6.9,0),.3,SKY,8,5)
    for k in range(6): m.cyl((-3,.6+k*1.0,0),(-3+min(6,6.4-k*1.0),min(6.6,.6+k*1.0+min(6,6.4-k*1.0)),0),.09,WHITE,n=4,cap=False); m.cyl((3,.6+k*1.0,.1),(3-min(6,6.4-k*1.0),min(6.6,.6+k*1.0+min(6,6.4-k*1.0)),.1),.09,WHITE,n=4,cap=False)
    m.box((0,6.5,0),(6.2,.3,.3),WHITE)
    for k in range(26): x=q.uniform(-2.8,2.8); y=q.uniform(.4,6.4); m.ball((x,y,.15),(.5,.42,.25),mul((84,158,66),q.uniform(.9,1.1)),7,4); (k%2) or m.ball((x,y+.1,.42),.25,BLOOMS[(k//2)%4],7,5)
# --- pond ---
@piece('reeds',flags='LS')
def _(m):
    tuft(m,14,3.0,5,(92,158,74)); q=random.Random(5)
    for k in range(4): x,z=q.uniform(-.7,.7),q.uniform(-.7,.7); h=q.uniform(3,4.2); m.cyl((x,0,z),(x,h,z),.05,GREEN,n=4,cap=False); m.ball((x,h,z),(.17,.55,.17),BROWN,8,6)
@piece('lily',flags='S')
def _(m):
    for x,z,r,a in((0,0,1.5,20),(2.3,.8,1.1,150),(.6,2.2,1.2,260)):
        P=[(x,.06,z)]+[(x+r*math.sin(math.radians(a+20+k*32)),.06,z+r*math.cos(math.radians(a+20+k*32))) for k in range(11)]; m.poly(P,(96,176,82))
    for k in range(8):
        with m.at(T(0,.08,0)@RY(45*k)@RX(-38)): m.ball((0,.1,.42),(.2,.09,.46),BLOOMS[0] if k%2 else (255,214,224),6,4)
    m.ball((0,.25,0),.2,YEL,7,5)
@piece('rack',[('box',0,1.5,0,4.6,3,1.6)])
def _(m):
    for s in(-1,1): m.box((s*2,1.6,0),(.3,4,.3),BROWN)
    for y in(1.2,3.0): m.box((0,y,0),(4.4,.26,.3),WOOD)
    for k,c in enumerate((RED,BLUE,GREEN)): x=-1.2+k*1.2; m.cyl((x,0,.7),(x,5.6,-.25),.09,c,r2=.03,n=6); m.ball((x+.14,1.5,.55),.2,SLATE,8,5)
    with m.at(T(3.0,0,.6)): m.lathe([(.65,0),(.85,1.3),(.75,1.3),(.7,1.0),(0,1.0)],lambda i,j:SLATE if i<2 else SKY,14); m.ring((0,1.3,0),.8,.05,DARK,12,5,'z',(270,450))
    with m.at(T(3.0,1.0,.6)@RX(-40)): m.ball((0,.5,0),(.28,.65,.18),ORANGE,10,7); m.slab([(-.4,1.35),(.4,1.35),(0,.95)],-.05,.05,ORANGE)
@piece('boat')
def _(m):
    L=[(-3.6,.0),(-3.2,.9),(-1.8,1.35),(.6,1.4),(2.4,1.0),(3.8,0)]; O=L+[(x,-z) for x,z in L[1:-1][::-1]]; n=len(O)
    for k in range(n):
        a,b=O[k],O[(k+1)%n]; lo=lambda p:(p[0]*.86,-.55,p[1]*.7); mid=lambda p:(p[0]*.97,.35,p[1]*.95); hi=lambda p:(p[0],.85,p[1]); q=lambda f,g:[f(a),f(b),g(b),g(a)]
        for f,g,c in((lo,mid,RED),(mid,hi,WHITE)): m.poly(q(f,g),c); m.poly(q(f,g)[::-1],mul(WOOD,1.0))
        m.cyl(hi(a),hi(b),.12,hexc('b9783c'),n=6)
    m.poly([(x*.93,-.1,-z*.86) for x,z in O][::-1] if 0 else [(x*.93,-.1,z*.86) for x,z in O],mul(WOOD,.9)); 
    for x in(-1.3,1.2): m.box((x,.45,0),(.8,.14,2.5),WOOD)
    for s in(-1,1): m.cyl((-.2,.95,s*.9),(1.6,.5,s*3.4),.07,WOOD,n=6); m.box((1.7,.47,s*3.6),(.5,.07,1.1),RED)
@piece('duck')
def _(m):
    m.ball((0,.7,0),(1.5,1.05,1.9),YEL,16,10); m.ball((0,2.35,1.0),1.05,YEL,14,10); m.ball((0,1.25,-1.75),(.6,.5,.7),YEL,10,6); eyes(m,(0,2.6,1.85),.62,1.0); m.ball((0,2.15,2.15),(.55,.2,.5),ORANGE,10,6)
    for s in(-1,1): m.ball((s*1.35,.95,-.1),(.35,.6,1.0),mul(YEL,.93),10,6)
# --- the empty lots ---
@piece('table',[('box',0,1.4,0,7,2.8,6.6)])
def _(m):
    m.box((0,2.7,0),(6.6,.26,3.4),WHITE,'gingham')
    for s in(-1,1):
        m.box((0,2.4,s*1.74),(6.6,.62,.06),WHITE,'gingham'); m.box((0,1.5,s*2.7),(6.4,.24,1.0),WOOD,'boards',vert=True); m.box((s*2.3,1.3,0),(.3,2.4,.4),BROWN); m.box((s*2.3,1.3,0),(.3,.3,5.6),BROWN); [m.box((s*2.3,.55,t*2.6),(.3,1.8,.4),BROWN) for t in(-1,1)]
    goods('pie',m,(-1.7,2.85,.4),.95,0); melon(m,(1.5,2.85,-.5),.62,12); jar(m,(.2,2.85,.9),.36,hexc('ffb7c4')); jar(m,(-.6,2.85,-1),.36,hexc('ffd34d'),GREEN)
    for x,z in((2.4,.9),(-2.6,-.9),(.6,-.2)): m.lathe_ if 0 else m.cyl((x,2.84,z),(x,2.9,z),.45,WHITE,n=12)
@piece('basket',flags='S')
def _(m):
    m.poly([(-2.6,.06,2),(2.6,.06,2),(2.6,.06,-2),(-2.6,.06,-2)],WHITE,'gingham'); m.box((-1,.65,-.6),(1.9,1.1,1.3),WOOD,'burlap'); m.ring((-1,1.2,-.6),.75,.1,BROWN,14,6,'z',(270,450)); apple(m,(.7,.06,.3),.34); apple(m,(1.3,.06,-.3),.34,GREEN); goods('pie',m,(.2,.06,-1.2),.6,1)
@piece('grill',[('post',0,0,1.1,3)])
def _(m):
    for k in range(3): m.cyl((.3*math.sin(k*2.1),1.7,.3*math.cos(k*2.1)),(1.0*math.sin(k*2.1),0,1.0*math.cos(k*2.1)),.08,SLATE,n=5)
    m.lathe([(0,1.3),(.7,1.45),(1.15,2.2),(1.2,2.5),(0,2.5)],RED,16); m.cyl((0,2.5,0),(0,2.56,0),1.08,IRON,n=16); [m.box((x,2.65,z),(.7,.2,.28),hexc('a8542a')) for x,z in((-.3,.35),(.3,-.3),(-.4,-.35))]
@piece('umbrella',[('post',0,0,.3,7)])
def _(m):
    m.cyl((0,0,0),(0,8,0),.13,WHITE,n=8)
    for a,k in((1,0),(-1,0)):
        pr=[(4.4,6.4),(3.3,7.2),(1.7,7.8),(0,8.1)]; f=lambda i,j:(RED if (j//2)%2 else WHITE)
        m.lathe(pr,f,16) if a>0 else m.lathe([(r,h-.04) for r,h in pr[::-1]],lambda i,j:mul(f(i,j),.8),16)
    m.ball((0,8.2,0),.24,GOLD,8,5)
@piece('beachumbrella',[('post',0,0,.3,7)])
def _(m):
    m.cyl((0,-.5,0),(0,7.4,0),.12,WHITE,n=8)
    pr=[(4.2,5.7),(3.1,6.6),(1.6,7.2),(0,7.5)]; f=lambda i,j:[BLUE,YEL,TEAL,WHITE][(j//2)%4]
    m.lathe(pr,f,16); m.lathe([(r,h-.04) for r,h in pr[::-1]],lambda i,j:mul(f(i,j),.8),16); m.ball((0,7.6,0),.22,RED,8,5)
@piece('towels',flags='LS')
def _(m):
    for x,c,d in((-1.7,RED,WHITE),(1.7,BLUE,YEL)):
        for k in range(6): m.box((x,.02,-2.15+k*.9),(2.4,.5,.9),c if k%2 else d)
@piece('castle',[('post',0,0,1.9,3)])
def _(m):
    s=hexc('f2cf86'); m.lathe([(2.6,-.3),(2.3,.3),(2.0,.4),(0,.45)],s,18); m.box((0,1.0,0),(2.6,1.4,2.6),s); m.box((0,.8,1.35),(.7,1.0,.1),mul(s,.6))
    for x in(-1.3,1.3):
        for z in(-1.3,1.3): m.lathe([(.62,.3),(.52,2.2),(.68,2.3),(.68,2.6),(0,2.6)],s,12); 
    for x in(-1.3,1.3):
        for z in(-1.3,1.3):
            with m.at(T(x,0,z)): m.lathe([(.62,.3),(.5,2.1),(.64,2.2),(.64,2.5),(0,2.5)],s,12)
    m.lathe([(.8,1.6),(.66,3.0),(.85,3.1),(.85,3.4),(0,3.4)],s,14); flag(m,(0,3.4,0),1.7,RED)
    with m.at(T(3.2,0,.8)): m.lathe([(.42,0),(.55,.9),(.48,.9),(0,.6)],BLUE,12)
@piece('ball',[('post',0,0,.9,2)])
def _(m): m.ball((0,1.05,0),1.05,lambda i,j:[RED,WHITE,BLUE,WHITE,YEL,WHITE][(j//2)%6],12,9)
@piece('surfboard',[('post',0,0,.5,5)])
def _(m):
    O=[(0,-.4),(.75,.8),(.95,2.6),(.8,4.6),(.35,5.9),(0,6.3)]; O=O+[(-x,y) for x,y in O[1:-1][::-1]]
    with m.at(RX(-10)): m.slab(O,-.1,.1,hexc('ff9b4a'),WHITE); m.slab([(-.12,.4),(.12,.4),(.12,5.8),(-.12,5.8)],.1,.12,WHITE); m.star((0,3.4),.6,.12,YEL)
@piece('palm',[('post',0,0,.8,8)])
def _(m):
    P=[(0,-.5,0),(.25,3,0),(.9,6.4,0),(2.0,9.6,0),(3.4,12.2,0)]
    for i in range(4):
        for t in range(3): a=[P[i][k]+(P[i+1][k]-P[i][k])*t/3 for k in range(3)]; b=[P[i][k]+(P[i+1][k]-P[i][k])*(t+1)/3 for k in range(3)]; r=.72-.03*(i*3+t); m.cyl(tuple(a),tuple(b),r*.86,hexc('b58550') if t%2 else hexc('a37341'),r2=r,n=9,cap=False)
    for k in range(9):
        with m.at(T(3.4,12.2,0)@RY(40*k)):
            q=[(0,0,0),(0,.9,1.9),(0,.6,3.9),(0,-.8,5.6)]; w=[.25,.85,.8,.08]; c=mul((122,214,92),1+.08*(k%3-1))
            for i in range(3):
                for s in(-1,1): Q=[(0,q[i][1],q[i][2]),(0,q[i+1][1],q[i+1][2]),(s*w[i+1],q[i+1][1]-.35,q[i+1][2]),(s*w[i],q[i][1]-.35,q[i][2])]; m.poly(Q if s<0 else Q[::-1],mul(c,1.05)); m.poly(Q[::-1] if s<0 else Q,mul(c,.95))
    for k in range(3): m.ball((3.4+.5*math.sin(k*2.1),11.7,.5*math.cos(k*2.1)),.42,BROWN,9,6)
@piece('doghouse',[('box',0,2.4,0,5.2,4.8,5.4)])
def _(m):
    c=hexc('4f9dd9'); g=[(-2.4,-.4),(2.4,-.4),(2.4,3.2),(0,5.3),(-2.4,3.2)]; m.slab(g,-2.4,2.4,c,c,'boards',vert=True)
    D=[(-1.15,-.1),(1.15,-.1),(1.15,1.7)]+[(1.15*math.cos(math.pi*k/8),1.7+1.15*math.sin(math.pi*k/8)) for k in range(1,8)]+[(-1.15,1.7)]
    m.slab([(x*1.2,y*1.08) for x,y in D],2.4,2.52,WHITE); m.slab(D,2.52,2.56,hexc('27455e'))
    for s in(-1,1): P=[(s*3.0,2.75,3.0),(s*3.0,2.75,-2.8),(0,5.55,-2.8),(0,5.55,3.0)]; P=P if s>0 else P[::-1]; m.poly(P,RED,'shingle'); m.poly([(x,y-.18,z) for x,y,z in P][::-1],mul(CREAM,.8)); m.cyl((s*3.0,2.68,3.0),(0,5.48,3.0),.15,WHITE,n=5)
    with m.at(T(0,3.75,2.6)): m.box((0,0,0),(1.1,.32,.16),WHITE); [m.ball((a*.6,b*.18,0),.24,WHITE,8,5) for a in(-1,1) for b in(-1,1)]
@piece('hoop',[('post',-1.9,0,.3,5),('post',1.9,0,.3,5)])
def _(m):
    for s in(-1,1): m.cyl((s*2.0,-.3,0),(s*2.0,4.4,0),.16,WHITE,n=8); m.box((s*2.0,.12,0),(.5,.3,2.2),BLUE); m.ball((s*2.0,4.5,0),.27,GOLD,8,5)
    m.ring((0,2.7,0),1.65,.24,lambda i,j:RED if (i//3)%2 else WHITE,24,8,'z')
@piece('tunnel',[('box',-1.75,1.4,0,.5,2.8,7),('box',1.75,1.4,0,.5,2.8,7),('box',0,3.6,0,3.6,.5,7)])
def _(m):
    for k in range(7):
        c=[BLUE,YEL][k%2]; z=-3.5+k; 
        with m.at(T(0,1.6,z)@RX(90)): m.lathe([(2.0,0),(2.12,.5),(2.0,1)],c,18); m.lathe([(1.88,1),(1.96,.5),(1.88,0)],mul(c,.72),18)
    for z in(-3.5,3.5): m.ring((0,1.6,z),1.98,.18,RED,22,6,'z')
@piece('bowls',flags='S')
def _(m):
    for x,c,f in((-1,RED,SKY),(1,BLUE,hexc('a8642f'))):
        with m.at(T(x,0,0)): m.lathe([(.95,0),(.7,.55),(.6,.55),(.5,.35),(0,.35)],lambda i,j:c if i<3 else f,14)
@piece('seesaw',[('box',0,.8,0,1.4,1.6,7.4)])
def _(m):
    m.slab([(-1.2,-.3),(1.2,-.3),(0,1.7)],-.7,.7,GREEN) if 0 else None
    with m.at(RY(90)): m.slab([(-1.4,-.3),(1.4,-.3),(0,1.5)],-.6,.6,GREEN)
    with m.at(T(0,1.5,0)@RX(16)): [m.box((0,.1,-3.6+k*1.2+.6),(1.5,.24,1.2),[YEL,RED][k%2]) for k in range(6)]
@piece('ring',[('post',0,0,1.9,6)])
def _(m):
    q=random.Random(3); m.cyl((0,-.2,0),(0,.08,0),1.7,hexc('4b4038'),n=16)
    for k in range(11): a=2*math.pi*k/11; r=q.uniform(.45,.6); m.ball((1.75*math.sin(a),.25,1.75*math.cos(a)),(r,r*.8,r),mul(SLATE,q.uniform(.9,1.15)),8,6)
    for k in range(5): a=2*math.pi*k/5; m.cyl((1.1*math.sin(a),.1,1.1*math.cos(a)),(-.12*math.sin(a),1.5,-.12*math.cos(a)),.2,BROWN,n=7)
@piece('flame',flags='S')
def _(m):
    for s,c in((1,hexc('ff7a22')),(.72,hexc('ffb52e')),(.42,hexc('fff0a0'))):
        with m.at(T(0,0,(1-s)*.0)): m.lathe([(0,0),(.7*s,.35),(.85*s,.9),(.55*s,1.8*s+.3),(.2*s,2.6*s+.2),(0,3.2*s+.1)],c,9) if s==1 else [m.at(RY(120*k)@T(0,.1,.32)) .__enter__() and (m.lathe([(0,0),(.5*s,.3),(.6*s,.8),(.3*s,1.7*s+.2),(0,2.6*s)],c,8),m.__exit__()) for k in range(3)]
@piece('log',[('box',0,.8,0,5.2,1.6,1.7)])
def _(m):
    m.cyl((-2.6,.75,0),(2.6,.75,0),.85,hexc('8a5a33'),n=12,capcol=hexc('e7c08a')); [m.ring((s*2.61,.75,0),r,.04,hexc('b9834a'),14,4,'x') for s in(-1,1) for r in(.3,.58)]; m.cyl((1.2,1.3,.2),(1.5,1.95,.35),.18,hexc('8a5a33'),n=6)
@piece('tent',[('box',0,2.2,0,6.4,4.4,7)])
def _(m):
    c=hexc('f08a3c'); 
    for s in(-1,1): P=[(s*3.4,0,3.6),(s*3.4,0,-3.6),(0,5.2,-3.6),(0,5.2,3.6)]; P=P if s>0 else P[::-1]; n=6; 
    for s in(-1,1):
        for k in range(6):
            z0,z1=3.6-k*1.2,3.6-(k+1)*1.2; P=[(s*3.4,0,z0),(s*3.4,0,z1),(0,5.2,z1),(0,5.2,z0)]; P=P if s>0 else P[::-1]; d=c if k%2 else CREAM; m.poly(P,d); m.poly(P[::-1],mul(d,.6))
    m.poly([(3.4,0,-3.6),(-3.4,0,-3.6),(0,5.2,-3.6)],mul(c,.9)); m.poly([(-3.4,0,3.3),(3.4,0,3.3),(0,5.2,3.3)],hexc('5b3a22'))
    for s in(-1,1): Q=[(s*3.4,0,3.6),(0,5.2,3.6),(s*1.2,0,3.75)]; m.poly(Q if s<0 else Q[::-1],c); m.poly(Q[::-1] if s<0 else Q,mul(c,.8)); 
    for z in(-3.7,3.7): m.cyl((0,0,z),(0,5.7,z),.12,WOOD,n=6)
    m.ball((0,5.75,3.7),.22,GOLD,8,5); [m.cyl((s*3.4,.2,z),(s*4.5,0,z*1.12),.03,CREAM,n=4) for s in(-1,1) for z in(-3.4,3.4)]
@piece('gazebo',[('post',6.2*math.sin(math.pi*(k+.5)/3),6.2*math.cos(math.pi*(k+.5)/3),.45,10) for k in range(6)])
def _(m):
    R=7.0; V=[(math.sin(math.pi*(k+.5)/3),math.cos(math.pi*(k+.5)/3)) for k in range(6)]
    m.poly([(x*R,.22,z*R) for x,z in V],WHITE,'boards'); 
    for k in range(6):
        a,b=V[k],V[(k+1)%6]; m.poly([(a[0]*R,-1.6,a[1]*R),(b[0]*R,-1.6,b[1]*R),(b[0]*R,.22,b[1]*R),(a[0]*R,.22,a[1]*R)],STONE,'stones')
        m.lathe_=0; m.cyl((a[0]*6.2,.2,a[1]*6.2),(a[0]*6.2,8.6,a[1]*6.2),.32,WHITE,n=10); m.ball((a[0]*6.2,.5,a[1]*6.2),(.55,.4,.55),SKY,10,5)
        m.cyl((a[0]*6.2,8.2,a[1]*6.2),(b[0]*6.2,8.2,b[1]*6.2),.22,WHITE,n=6)
        if k not in(5,2):
            m.cyl((a[0]*6.2,2.7,a[1]*6.2),(b[0]*6.2,2.7,b[1]*6.2),.14,WHITE,n=6); m.cyl((a[0]*6.2,.8,a[1]*6.2),(b[0]*6.2,.8,b[1]*6.2),.12,WHITE,n=6)
            for t in range(1,7): t/=7; x,z=(a[0]+(b[0]-a[0])*t)*6.2,(a[1]+(b[1]-a[1])*t)*6.2; m.cyl((x,.8,z),(x,2.7,z),.08,WHITE,n=5,cap=False)
        for j,(r0,h0,r1,h1) in enumerate(((7.8,8.3,4.2,10.8),(4.2,10.8,0,14.2))):
            P=[(a[0]*r0,h0,a[1]*r0),(b[0]*r0,h0,b[1]*r0),(b[0]*r1,h1,b[1]*r1),(a[0]*r1,h1,a[1]*r1)] if r1 else [(a[0]*r0,h0,a[1]*r0),(b[0]*r0,h0,b[1]*r0),(0,h1,0)]; c=[hexc('4fa7c9'),hexc('6fc0dc')][k%2]; m.poly(P,c,'shingle'); m.poly([(x,y-.12,z) for x,y,z in P][::-1],mul(CREAM,.85))
        m.cyl((a[0]*7.8,8.3,a[1]*7.8),(b[0]*7.8,8.3,b[1]*7.8),.2,WHITE,n=6)
    m.ball((0,14.4,0),.5,GOLD,12,8); m.star((0,15.4),.8,-.1,GOLD,th=.2); m.star((0,15.4),.8,.0,GOLD,th=.2)
@piece('gazebofloor',[('post',0,0,6.3,.46)])
def _(m): m.box((0,-1,0),(.1,.1,.1),STONE)
@piece('telescope',[('post',0,0,.9,4)])
def _(m):
    for k in range(3): m.cyl((0,3.3,0),(1.2*math.sin(k*2.1),0,1.2*math.cos(k*2.1)),.12,WOOD,n=6)
    with m.at(T(0,3.7,0)@RX(-28)): m.cyl((0,0,-1.6),(0,0,.4),.32,GOLD,n=12); m.cyl((0,0,.4),(0,0,2.2),.45,BLUE,n=12,capcol=hexc('9fdcff')); m.ring((0,0,2.2),.46,.09,GOLD,16,5,'z'); m.cyl((0,0,-2.0),(0,0,-1.6),.24,DARK,n=10)
@piece('swing',[('post',-4.4,2,.4,8),('post',-4.4,-2,.4,8),('post',4.4,2,.4,8),('post',4.4,-2,.4,8)])
def _(m):
    for s in(-1,1):
        for z in(-1,1): m.cyl((s*4.6,-.4,z*2.4),(s*4.1,8.2,0),.24,[RED,BLUE][z>0],n=9)
        m.cyl((s*4.4,3,-1.55),(s*4.4,3,1.55),.13,WHITE,n=6); m.ball((s*4.1,8.3,0),.4,GOLD,9,6)
    m.cyl((-4.2,8.2,0),(4.2,8.2,0),.24,YEL,n=9)
@piece('seat')
def _(m):
    for s in(-1,1): m.cyl((s*.9,0,0),(s*.9,-6.4,0),.05,SLATE,n=5,cap=False)
    m.box((0,-6.45,0),(2.1,.2,.95),GREEN)
@piece('slide',[('box',0,2.6,-2.6,2.6,5.2,1.8),('box',0,1.0,1.8,2.6,2.0,5)])
def _(m):
    for s in(-1,1): m.cyl((s*1.1,-.3,-3.6),(s*1.1,6.8,-2.9),.15,BLUE,n=7); m.cyl((s*1.1,-.3,-1.6),(s*1.1,6.8,-1.8),.15,BLUE,n=7); m.cyl((s*1.1,6.7,-2.9),(s*1.1,6.7,-1.8),.13,BLUE,n=6)
    for k in range(5): m.box((0,.7+k*.95,-3.55+k*.1),(2.2,.18,.45),YEL)
    m.box((0,5.0,-2.3),(2.4,.22,1.5),YEL)
    C=[(5.05,-1.6),(4.4,-.6),(2.6,1.4),(1.2,3.1),(.65,4.4),(.6,5.4)]
    for (y0,z0),(y1,z1) in zip(C,C[1:]):
        m.poly([(-1.1,y1,z1),(1.1,y1,z1),(1.1,y0,z0),(-1.1,y0,z0)],RED); m.poly([(-1.1,y1-.14,z1),(1.1,y1-.14,z1),(1.1,y0-.14,z0),(-1.1,y0-.14,z0)][::-1],mul(RED,.75))
        for s in(-1,1): m.cyl((s*1.15,y0+.3,z0),(s*1.15,y1+.3,z1),.2,ORANGE,n=7)
    for s in(-1,1): m.cyl((s*1.1,-.3,3.6),(s*1.1,1.1,3.4),.13,BLUE,n=6)
@piece('trampoline',[('post',0,0,3.1,1.15)])
def _(m):
    for k in range(8): a=math.pi*k/4; m.cyl((3.0*math.sin(a),-.4,3.0*math.cos(a)),(3.0*math.sin(a),1.1,3.0*math.cos(a)),.13,SLATE,n=6)
    m.lathe([(3.35,1.0),(3.4,1.2),(3.2,1.35),(2.6,1.24),(2.55,1.1)],lambda i,j:[BLUE,YEL][(j//2)%2],24); m.lathe([(3.35,1.0),(2.55,1.0)][::-1],mul(BLUE,.7),24)
@piece('skin')
def _(m): m.poly([(2.62*math.sin(2*math.pi*k/20),0,2.62*math.cos(2*math.pi*k/20)) for k in range(20)],hexc('39424f')); m.star((0,0),.01,0,DARK); m.poly([((1.3 if k%2==0 else .55)*math.sin(math.pi*k/5),.03,(1.3 if k%2==0 else .55)*math.cos(math.pi*k/5)) for k in range(10)],YEL,flat=True)
@piece('sandbox',[('box',0,.4,3.1,6.8,.8,.7),('box',0,.4,-3.1,6.8,.8,.7),('box',3.1,.4,0,.7,.8,6.8),('box',-3.1,.4,0,.7,.8,6.8)])
def _(m):
    m.poly([(-3,.35,3),(3,.35,3),(3,.35,-3),(-3,.35,-3)],hexc('f2cf86'))
    for s in(-1,1): m.box((0,.3,s*3.1),(6.9,1.2,.7),[RED,BLUE][s>0]); m.box((s*3.1,.3,0),(.7,1.2,5.6),[GREEN,YEL][s>0])
    for x,z,r in((-1,-1,.8),(1.2,.5,.6)): m.lathe_=0; m.ball((x,.35,z),(r*1.3,r*.8,r*1.3),hexc('ecc678'),12,6)
    with m.at(T(1.2,.4,-1.5)): m.lathe([(.4,0),(.55,.8),(.48,.8),(0,.5)],RED,12)
@piece('well',[('post',0,0,2.5,3)])
def _(m):
    m.lathe([(2.5,-.6),(2.4,2.2)],STONE,18,'stones'); m.lathe([(2.4,2.2),(2.6,2.25),(2.6,2.6),(1.9,2.6),(1.85,1.6),(0,1.6)],lambda i,j:mul(STONE,1.05) if i<3 else (mul(STONE,.7) if i==3 else hexc('55b4dd')),18)
    for s in(-1,1): m.box((s*2.1,4.4,0),(.34,4.6,.34),BROWN); P=[(3.1,6.0,s*2.2),(-3.1,6.0,s*2.2),(-3.1,8.3,0),(3.1,8.3,0)]; P=P[::-1] if s>0 else P; m.poly(P,hexc('8a62b8'),'shingle'); m.poly([(x,y-.15,z) for x,y,z in P][::-1],mul(CREAM,.8)); m.slab([(-1.7,6.1),(1.7,6.1),(0,8.1)],0,.01,CREAM) if 0 else None
    m.cyl((-2.3,5.4,0),(2.6,5.4,0),.18,WOOD,n=8); m.cyl((0,5.4,0),(0,3.6,0),.05,CREAM,n=5); m.lathe([(.45,2.9),(.6,3.6),(.5,3.6),(0,3.3)],WOOD,12); m.cyl((2.6,5.4,0),(2.6,4.7,0),.09,IRON,n=5); m.ball((2.7,4.7,0),.17,RED,8,5)
@piece('fountain',[('post',0,0,4.0,2),('post',0,0,1.2,6)])
def _(m):
    s=hexc('eee6d6'); m.lathe([(4.1,-.6),(4.0,1.2),(4.3,1.35),(4.3,1.7),(3.6,1.7),(3.5,1.1),(0,1.1)],lambda i,j:s if i<5 else hexc('6cc6ea'),24); m.lathe([(.9,1.1),(.55,1.6),(.45,3.0),(.8,3.4),(2.1,3.9),(2.2,4.2),(1.8,4.2),(1.6,3.95),(0,3.95)],lambda i,j:s if i<7 else hexc('6cc6ea'),20); m.lathe([(.35,3.95),(.3,5.0),(.9,5.3),(.95,5.5),(0,5.45)],lambda i,j:s if i<3 else hexc('6cc6ea'),16)
@piece('spray',flags='S')
def _(m):
    c=hexc('c8eefc')
    for k in range(10):
        a=2*math.pi*k/10; P=[(r*math.sin(a),y,r*math.cos(a)) for r,y in((0,5.5),(.35,6.6),(.9,6.5),(1.4,5.4),(1.7,4.1))]
        m.tube(P,[.1,.12,.13,.12,.1],c,5) if 0 else [m.cyl(P[i],P[i+1],.1,c,n=5,cap=False) for i in range(4)]
@piece('bunting')
def _(m):
    for x in(-6,6): m.cyl((x,-.4,0),(x,7.6,0),.16,WHITE,n=8); m.ball((x,7.7,0),.28,GOLD,8,5)
    bunting(m,(-6,7.4,0),(6,7.4,0),1.3,12)
SOLID['bunting']=[['post',-6,0,.35,8],['post',6,0,.35,8]]
@piece('pinwheelpost',[('post',0,0,.35,5)])
def _(m): m.cyl((0,-.4,0),(0,4.8,0),.11,WHITE,n=7); m.ball((0,4.8,0),.17,GOLD,7,5)
@piece('pinwheel',flags='S')
def _(m):
    for k in range(6):
        with m.at(RZ(60*k)): c=BLOOMS[k]; P=[(0,0,0),(.55,.75,.3),(0,1.7,0)]; m.poly(P,c); m.poly(P[::-1],mul(c,.8)); Q=[(0,0,0),(0,1.7,0),(-.12,.8,.05)]; m.poly(Q,mul(c,.9)); m.poly(Q[::-1],mul(c,.75))
    m.ball((0,0,.1),.2,GOLD,8,5)
def model(name):
    m=Mesh(); PIECE[name](m); return m
