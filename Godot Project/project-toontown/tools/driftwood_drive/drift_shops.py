"""The 24 shops of Driftwood Drive, its tugboat Toon HQ and the beach hut Cogs come and go by.
Fronts face +z and the doorstep is at z 0. python drift_shops.py "<folder for the models>" """
import sys,os,json
HERE=os.path.dirname(os.path.abspath(__file__))
for p in('acorn_playground','hickory_hollow'): sys.path.insert(0,os.path.join(HERE,'..',p))
from woods import *
import woods
import hollow_shops as HS
F=HS.F; PALE=HS.PALE; SKY,VIOLET,ROSE,PLUM=HS.SKY,HS.VIOLET,HS.ROSE,HS.PLUM; bowtie=HS.bowtie
sys.path.insert(0,HERE)
from drift_names import SHOPS
COPPER,BRASS,NAVY,SEA,GLASS,ROPE,WEED=map(hexc,('d98a4a','f2c14a','2f4f8f','3f9fcf','a8ead8','e9cf98','3f9f7a'))
DRIFT=[hexc(c) for c in('b98a5c','a87a50','c69a6c','9c7048')]
def textures():
    HS.textures(); TEX['glass']={'file':'','tile':4.0,'blend':.34}
# --- the thing each shop is known by, about 3 tall, standing on the origin ----
OWN=('mask','letter','map','castle','spyglass','clock','warn','phone','drink','cards','knot','glass','tie','duck','tophat','pumpkin','boot','ship')
def ship(m,sail=WHITE,hull=RED):
    m.slab([(-1.1,.05),(1.0,.05),(1.7,.95),(-1.5,.85)],-.5,.5,hull,mul(hull,.8)); m.box((0,.92,0),(3.0,.12,1.05),CREAM); m.cyl((0,.8,0),(0,3.5,0),.08,WOOD,n=6)
    for s in(1,-1): m.poly([(.12,1.2,.02*s),(1.35,1.25,.02*s),(.12,3.3,.02*s)][::s],sail,flat=True); m.poly([(-.12,1.2,.02*s),(-.12,2.9,.02*s),(-1.1,1.25,.02*s)][::s],mul(sail,.9),flat=True)
    m.slab([(0,3.3),(.7,3.5),(0,3.75)],-.03,.03,GOLD)
def duck(m,hat=True):
    Y=hexc('ffd23f'); m.ball((0,.85,-.1),(1.15,.85,1.4),Y,14,8); m.ball((0,2.05,.65),(.85,.82,.82),Y,14,9); m.ball((0,1.9,1.55),(.42,.16,.42),ORANGE,9,5); eyes(m,(0,2.3,1.3),.6,1.15); m.cyl((0,.95,-1.2),(0,1.5,-1.75),.45,Y,r2=.05,n=8)
    for k in(-1,1): m.ball((k*1.05,.95,-.1),(.25,.45,.75),mul(Y,.9),8,5)
    if hat: m.lathe([(.62,2.7),(.66,2.95),(.9,3.05),(.85,3.3),(0,3.4)],lambda i,j:NAVY if i==0 else WHITE,12)
def thing(m,k):
    """draws the named thing"""
    if k not in OWN: return HS.thing(m,k)
    if k=='mask':
        m.ball((0,1.6,0),(1.6,1.05,.35),INKY,16,6); m.ball((0,1.62,.2),(1.35,.8,.25),hexc('8fd8f0'),16,6); m.ball((0,1.05,.4),(.3,.35,.3),INKY,8,5); m.tube([(1.5,.6,.2),(1.9,1.4,.1),(1.9,3.3,0)],.2,ORANGE,8); m.ball((1.9,3.4,0),.28,RED,8,5); eyes(m,(0,1.65,.42),.6,1.5)
        for s in(-1,1): m.slab([(s*.9-.3,0),(s*.9+.3,0),(s*.9+.55,.7),(s*.9-.55,.7)],-1.0,.9,GREEN)
    elif k=='letter':
        with m.at(T(0,1.5,0)@RZ(-8)): m.box((0,0,0),(3.4,2.2,.25),CREAM); [m.tube([(s*1.6,1.0,.16),(0,-.1,.18)],.07,hexc('b9a27a'),5) for s in(-1,1)]; m.ball((0,-.05,.2),(.42,.42,.14),RED,10,5)
        m.cyl((0,0,0),(0,.6,0),.3,WOOD,n=8)
    elif k=='map':
        with m.at(T(0,1.6,0)): m.box((0,0,0),(3.2,2.2,.12),hexc('f0d9a0')); [m.cyl((-1.75,s*1.15,0),(1.75,s*1.15,0),.24,hexc('d9b97a'),n=9) for s in(-1,1)]; [m.box((-1.0+i*.45,-.5+.28*i,.1),(.26,.12,.05),BROWN) for i in range(4)]; [m.slab([(.75-.35*s,.2),(.9-.35*s,.2),(.9+.35*s,.95),(.75+.35*s,.95)],.08,.14,RED) for s in(-1,1)]
        m.cyl((0,0,0),(0,.5,0),.3,WOOD,n=8)
    elif k=='castle':
        c=hexc('f0cf8a'); m.box((0,.6,0),(2.6,1.2,2.0),c)
        for x,z,h in((-1.3,.8,2.0),(1.3,.8,2.0),(0,-.3,3.0)): m.cyl((x,0,z),(x,h,z),.62,c,r2=.52,n=11); m.cyl((x,h,z),(x,h+.75,z),.7,mul(c,.92),r2=.02,n=11)
        m.cyl((0,3.6,-.3),(0,4.4,-.3),.05,WOOD,n=4); m.slab([(0,3.9),(.8,4.1),(0,4.35)],-.32,-.28,RED); m.slab([(-.35,0),(.35,0),(.35,.6),(0,.85),(-.35,.6)],1.0,1.05,INKY)
    elif k=='spyglass':
        with m.at(T(0,1.9,0)@RZ(24)): m.cyl((-1.7,0,0),(-.4,0,0),.38,BROWN,n=12); m.cyl((-.4,0,0),(.8,0,0),.5,BRASS,n=12); m.cyl((.8,0,0),(1.9,0,0),.62,BROWN,n=12,capcol=hexc('9fe0f4')); [m.ring((x,0,0),r,.1,BRASS,14,5,'x') for x,r in((-1.7,.4),(-.4,.5),(.8,.62),(1.9,.64))]
        for a in(-.7,0,.7): m.cyl((0,1.7,0),(a,0,.5-abs(a)),.1,WOOD,n=6)
    elif k=='clock':
        m.cyl((0,1.7,-.35),(0,1.7,.35),1.45,RED,n=22,capcol=CREAM); m.ring((0,1.7,.36),1.42,.16,BRASS,22,6,'z'); [m.ball((s*.95,3.15,0),(.55,.5,.5),BRASS,10,6) for s in(-1,1)]; [m.cyl((s*.8,.5,0),(s*1.2,0,.1),.16,BRASS,n=7) for s in(-1,1)]
        m.box((0,2.15,.42),(.14,.95,.08),INKY); m.box((.32,1.75,.42),(.7,.14,.08),INKY); [m.ball((1.12*math.sin(a*math.pi/6),1.7+1.12*math.cos(a*math.pi/6),.38),.09,INKY,5,3) for a in range(12)]
    elif k=='warn': m.cyl((0,0,0),(0,1.4,0),.14,WOOD,n=7); m.slab([(-1.6,1.0),(1.6,1.0),(0,3.8)],-.1,.1,RED); m.slab([(-1.12,1.28),(1.12,1.28),(0,3.24)],.1,.16,GOLD); m.box((0,2.1,.2),(.24,.95,.1),INKY); m.ball((0,1.48,.2),.15,INKY,7,5)
    elif k=='phone':
        m.lathe([(1.5,0),(1.55,.3),(1.1,1.4),(.7,1.7),(0,1.7)],RED,16,sq=(1,.8)); m.cyl((0,.85,.75),(0,1.0,1.2),.6,CREAM,n=14); [m.ball((.4*math.sin(a*.9),.95+.4*math.cos(a*.9),1.2),.11,INKY,5,3) for a in range(7)]; m.tube([(-1.3,2.2,0),(-.8,2.6,0),(.8,2.6,0),(1.3,2.2,0)],.26,RED,8); [m.ball((s*1.3,2.05,0),(.5,.34,.45),RED,9,6) for s in(-1,1)]
    elif k=='drink':
        m.lathe([(.7,0),(1.0,2.2),(.9,2.2),(.88,1.9),(0,1.9)],lambda i,j:hexc('ff9db5') if i==0 and j%2 else hexc('ffd0dc'),14); m.ball((0,2.1,0),(.9,.45,.9),WHITE,12,6); m.ball((.3,2.6,.2),.24,RED,8,5); m.tube([(-.2,1.8,0),(-.3,2.8,0),(-.7,3.2,.2),(-.3,3.5,0),(-.75,3.8,-.1),(-.4,4.2,0)],.1,SKY,6)
    elif k=='cards':
        for i,(a,c) in enumerate(((28,RED),(4,INKY),(-20,RED))):
            with m.at(T(0,.2,-.12*i)@RZ(a)): m.box((0,1.6,0),(1.6,2.5,.08),WHITE); m.ball((0,1.6,.06),(.36,.44,.05),c,4,4); m.ball((-.55,2.5,.06),(.13,.16,.04),c,4,4)
    elif k=='knot': m.tube([(-1.8,.5,.1),(-.6,1.0,.3),(.7,2.3,.1),(.2,3.2,-.1),(-.6,2.5,.1),(.1,1.5,.35),(1.3,.6,.1),(1.8,1.4,0),(1.2,2.2,-.1)],.33,ROPE,8); [m.ball((x,y,.1),.4,mul(ROPE,.85),7,5) for x,y in((-1.85,.45),(1.15,2.3))]
    elif k=='glass':
        with m.at(T(0,.2,0)@RZ(-20)): m.cyl((0,0,0),(0,1.5,0),.22,BROWN,n=8); m.ring((0,2.6,0),1.1,.18,BRASS,20,6,'z'); m.ball((0,2.6,0),(1.0,1.0,.12),hexc('c8f0f8'),16,4)
        m.ball((.45,2.5,.2),(.62,.36,.12),ORANGE,10,5); m.slab([(-.1,2.5),(-.6,2.15),(-.6,2.85)],.12,.26,ORANGE); m.ball((.72,2.6,.32),.1,INKY,6,4)
    elif k=='tie': m.slab([(-.5,3.5),(-.32,2.8),(.32,2.8),(.5,3.5)],-.1,.2,VIOLET); m.slab([(0,.1),(.75,.8),(.32,2.8),(-.32,2.8),(-.75,.8)],-.08,.14,VIOLET,mul(VIOLET,.8)); [m.slab([(-.62,y),(.55,y+.45),(.5,y+.75),(-.55,y+.3)],.14,.17,GOLD) for y in(.8,1.6)]
    elif k=='duck': duck(m)
    elif k=='tophat': m.lathe([(0,.1),(1.8,.1),(1.85,.3),(1.15,.35),(1.05,1.0),(1.1,2.5),(0,2.55)],INKY,18); m.lathe([(1.12,.36),(1.1,.95)],GOLD,18); m.ball((1.1,1.2,.3),(.15,.55,.3),RED,7,5)
    elif k=='pumpkin': pumpkin(m,(0,0,0),1.35,ORANGE,True,14)
    elif k=='boot': m.lathe([(.75,.3),(.7,1.3),(.85,3.1),(.7,3.1),(0,2.7)],hexc('a35a2c'),13); m.ball((0,.6,.75),(.75,.6,1.25),hexc('a35a2c'),12,7); m.box((0,.12,.45),(1.5,.24,2.7),INKY); m.lathe([(.88,2.8),(.98,3.0),(.86,3.2)],CREAM,13); [m.box((0,1.3+.4*i,.78),(.6,.1,.12),CREAM) for i in range(4)]
    elif k=='ship': ship(m)
# --- the small goods on shelves ------------------------------------------------
def goods(k,m,c,r,i):
    q=i%3
    if k not in OWN and k not in('book','star','bow','saw','rake','bone'): return HS.goods(k,m,c,r,i)
    with m.at(T(*c)@RY(i*37)):
        col=[RED,SKY,GREEN,GOLD,VIOLET,ORANGE][i%6]
        if k in('mask','duck') and q==1: m.ring((0,.62*r,0),.42*r,.2*r,lambda a,b:col if a%4<2 else WHITE,12,5,'z')
        elif k in('letter','map') and q: m.box((0,.4*r,0),(.9*r,.62*r,.1*r),CREAM); m.ball((0,.4*r,.07*r),(.13*r,.13*r,.05*r),col,6,4)
        elif k in('castle','glass') and q: m.ball((0,.3*r,0),(.55*r,.32*r,.45*r),[hexc('f7b7a6'),hexc('f6dfae'),hexc('cdb9ea')][i%3],9,6,ribs=7,rib=.25)
        elif k in('spyglass','clock','warn','phone') and q: m.cyl((0,0,0),(0,.8*r,0),.36*r,col,n=10); m.ball((0,.8*r,0),(.3*r,.24*r,.3*r),BRASS,8,5)
        elif k in('drink','ship') and q: jar(m,(0,0,0),r*.45,[hexc('ff9db5'),hexc('9fe0c0'),hexc('ffd26a')][i%3],col)
        elif k=='cards' and q: m.box((0,.45*r,0),(.62*r,.9*r,.3*r),col); m.star((0,.45*r),.24*r,.16*r,WHITE,th=.05*r)
        elif k=='knot' and q: [m.ring((0,.16*r+.24*r*y,0),(.5-.08*y)*r,.15*r,mul(ROPE,1-.07*y),11,5) for y in range(3)]
        elif k in('tie','bow') and q: bowtie(m,(0,.42*r,0),.62*r,col)
        elif k in('tophat',) and q: m.lathe([(0,0),(.8*r,0),(.8*r,.1*r),(.45*r,.12*r),(.45*r,.8*r),(0,.82*r)],col,11)
        elif k in('boot',) and q: m.box((0,.3*r,0),(1.0*r,.6*r,.7*r),col); m.box((0,.66*r,0),(1.06*r,.14*r,.76*r),CREAM)
        elif k in('pumpkin','rake') and q: s=r*.9; m.ball((0,.5*r,0),(.5*s,.62*s,.12*s),FALL[i%5],7,5); m.cyl((0,0,0),(0,.4*r,0),.05*r,BARK,n=4)
        elif k in('book','star','bow','saw','rake','bone'): 
            if q: HS.goods(k,m,(0,0,0),r,i)
            else:
                with m.at(S(r*.36)): thing(m,k)
        else:
            with m.at(S(r*.36)): thing(m,k)
# --- shapes ----------------------------------------------------------------------
def starfish(m,x,s,c):
    with m.at(x): m.star((0,0),s,0,c,th=.35*s)
def shell(m,x,s,c):
    with m.at(x): m.ball((0,.42*s,0),(.8*s,.5*s,.62*s),c,12,7,ribs=9,rib=.3)
def coins(m,c,r,n,q,y=0):
    for i in range(n): a=q.uniform(0,6.28); d=r*q.random()**.6; x,z=c[0]+d*math.sin(a),c[2]+d*.7*math.cos(a); m.cyl((x,c[1]+y*(1-d/r)-.05,z),(x+q.uniform(-.1,.1),c[1]+y*(1-d/r)+.14,z),.42,GOLD if i%3 else hexc('ffe58a'),n=9)
def helmet_shop(m,v,k):
    met,trim,dr=[(COPPER,BRASS,RED),(hexc('c9a24a'),COPPER,ROSE),(hexc('8fb3c4'),BRASS,SKY),(COPPER,hexc('6fae9a'),RED)][v]
    with m.at(T(0,0,-7.5)):
        m.lathe([(6.9,-.4),(7.0,.5),(6.6,1.6),(6.0,2.2)],mul(trim,.92),26)
        for i in range(14): a=math.radians(i*360/14+13); abs(math.sin(a))>.45 or math.cos(a)<0 and m.ball((6.85*math.sin(a),1.0,6.85*math.cos(a)),.42,BRASS,8,5)
        for i in range(14):
            a=math.radians(i*360/14+13)
            if math.cos(a)<.75: m.ball((6.9*math.sin(a),1.0,6.9*math.cos(a)),.4,BRASS,8,5)
        m.lathe([(5.6,2.0),(6.5,4.4),(6.7,7.0),(6.3,9.6),(5.2,11.9),(3.2,13.5),(0,14.1)],lambda i,j:mix(met,WHITE,.10 if j%7==3 else 0),28)
        m.lathe([(6.68,6.3),(7.0,6.6),(7.0,7.2),(6.68,7.5)],trim,28)
        with m.at(T(0,10.6,6.0)@RX(-24)):                     # the big window, with somebody at home
            m.ring((0,0,.35),2.55,.42,trim,24,7,'z'); m.ball((0,0,.15),(2.4,2.4,.35),hexc('8fdcee'),20,5); c=[ORANGE,hexc('b48ae0'),hexc('ffd23f'),RED][v]; m.ball((.2,-.1,.45),(1.15,.8,.3),c,12,7); m.slab([(-.8,-.1),(-1.7,-.75),(-1.7,.6)],.3,.5,mul(c,.9)); eyes(m,(.55,.1,.66),.42,1.0); [m.ball((1.2+.25*i,.7+.5*i,.4),.13+.04*i,WHITE,6,4) for i in range(2)]
            for i in range(8): a=i*math.pi/4; m.ball((2.55*math.sin(a),2.55*math.cos(a),.75),.2,BRASS,6,4)
        for a in(-82,82):
            with m.at(RY(a)@T(0,7.4,6.5)): m.ring((0,0,.2),1.9,.4,trim,18,6,'z'); m.ball((0,0,0),(1.8,1.8,.4),hexc('ffe9a0'),14,5); m.box((0,0,.35),(3.4,.22,.16),trim); m.box((0,0,.35),(.22,3.4,.16),trim)
        m.cyl((0,13.8,0),(0,15.2,0),1.3,trim,r2=1.5,n=14); m.tube([(-3.0,12.6,-1.2),(-4.6,14.6,-1.4),(-6.6,13.6,-1.2),(-7.4,9.5,-1),(-7.6,3,-.8),(-7.8,.3,-.5)],.42,hexc('5f6f78'),8)
        with m.at(T(0,15.2,0)@S(1.15)): thing(m,k)
    F.porch(m,mul(met,.95),trim,trim,d=3.6); F.frame(m,0,CREAM); s=F.board(m,(0,6.95,.75),6.8,1.65,PALE,mul(trim,.75))
    starfish(m,T(5.4,.3,.4)@RX(-60),1.1,ORANGE); shell(m,T(-5.6,0,.3),1.4,hexc('f7b7a6'))
    return dict(w=14,d=13.6,sign=s,door=dr,trim=CREAM)
def chest_shop(m,v,k):
    wood,band,dr=[(hexc('a8683a'),GOLD,RED),(hexc('8f5a3c'),hexc('c9d2da'),GREEN),(hexc('b4743c'),GOLD,ROSE),(hexc('96503a'),GOLD,SKY)][v]; w,h,d=13.0,7.9,9.4; q=random.Random(v+3)
    m.box((0,h/2,-.4-d/2),(w,h,d),wood,'planks',skip='Y')
    for x in(-w/2+.45,w/2-.45): m.box((x,h/2,-.4-d/2),(1.0,h+.2,d+.4),band)
    for y in(.35,h-.3): m.box((0,y,-.4-d/2),(w+.3,.75,d+.3),band)
    for x in(-w/2+.45,w/2-.45):
        for y in(1.4,3.4,5.4): m.ball((x,y,-.15),.24,mul(band,1.1),7,4)
    # the lid is thrown open
    hinge=(-.4-d+.3); R_=d/2
    with m.at(T(0,h,hinge)@RX(-62)):
        n=9
        for i in range(n):
            a,b=math.pi*i/n,math.pi*(i+1)/n; f=lambda t:(R_-R_*math.cos(t),R_*.82*math.sin(t))
            for x0,x1,c,o in((-w/2,w/2,wood,0),(-w/2-.1,-w/2+1.0,band,.16),(w/2-1.0,w/2+.1,band,.16)):
                p,r=f(a),f(b); P=[(x0,p[1]+o,p[0]),(x1,p[1]+o,p[0]),(x1,r[1]+o,r[0]),(x0,r[1]+o,r[0])]; m.poly(P[::-1],c,'planks' if o==0 else 'plain')
                if o==0: m.poly([(x,y-.35,z) for x,y,z in P],mul(RED,.8)); 
        for s in(-1,1):
            P=[(s*w/2,R_*.82*math.sin(math.pi*i/n),R_-R_*math.cos(math.pi*i/n)) for i in range(n+1)]; m.poly(P if s<0 else P[::-1],wood); m.poly([(x-s*.3,y,z) for x,y,z in(P[::-1] if s<0 else P)],mul(RED,.7))
    # and what is in it
    with m.at(T(0,h-.3,-5.3)):
        m.ball((0,-.2,0),(5.7,2.3,3.9),mul(GOLD,.95),18,8); coins(m,(0,.3,0),5.0,46,q,2.0)
        for x,z,c in((-3.4,1.6,RED),(3.2,2.0,SKY),(2.0,-1.4,VIOLET),(-1.6,2.6,GREEN),(-4.2,-.6,hexc('ff8fc0'))): 
            with m.at(T(x,1.9-abs(x)*.22,z)@RZ(x*6)): m.lathe([(0,0),(.62,.55),(.5,.95),(0,.98)],c,6)
        m.tube([(-4.4,.8,2.4),(-2.6,.6,3.6),(-.4,.2,3.9),(1.6,.5,3.8)],.24,WHITE,7)
        with m.at(T(0,1.9,.2)@S(1.2)): thing(m,k)
    F.porch(m,wood,band,mul(band,.9),d=2.0); F.frame(m,0,band); s=F.board(m,(0,7.05,.75),7.4,1.7,PALE,mul(wood,.7))
    for x in(-4.35,4.35): 
        with m.at(T(x,4.0,-.35)): window(m,X(),1.0,band)
    coins(m,(5.3,.0,.6),1.3,8,q,.4); return dict(w=13.8,d=10.6,sign=s,door=dr,trim=band)
def fish_shop(m,v,k):
    c,fin,dr=[(hexc('f08a3c'),hexc('d9582c'),VIOLET),(hexc('3f86d8'),hexc('2c5aa8'),GREEN),(hexc('f5c33a'),hexc('e08a2a'),RED),(hexc('d8453a'),hexc('f0a040'),SKY)][v]; belly=mix(c,WHITE,.62)
    with m.at(T(0,0,-6.0)@S(1,1,.9)):
        def col(i,j): a=(j+.5)*360/28; a=min(a,360-a); return belly if a<40 else mix(c,WHITE,.16 if (i+j)%2 else 0)
        m.lathe([(5.0,-.4),(6.2,1.8),(6.7,4.4),(6.6,7.0),(5.9,9.6),(4.5,11.8),(2.8,13.4),(1.7,14.4)],col,28); m.lathe([(1.7,14.4),(1.5,15.0),(0,15.2)],c,28)
        # tail in the air
        for s in(-1,1):
            o=[(0,14.2),(s*2.6,16.2),(s*5.6,19.6),(s*2.4,18.7),(0,17.2)]; o=o if s>0 else o[::-1]; m.slab(o,-.45,.45,fin,mul(fin,.8)); [m.tube([(s*.6,15.3,.48),(s*(2.0+t),17.3+t*.6,.48)],.12,mul(fin,1.2),5) for t in(.2,1.4)]
        for s in(-1,1):          # side fins and one along the back
            with m.at(T(s*6.2,6.0,.5)@RZ(s*-20)): o=[(0,-1.6),(s*3.4,-2.6),(s*4.0,.2),(s*2.8,2.2),(0,1.6)]; m.slab(o if s>0 else o[::-1],-.3,.3,fin,mul(fin,.8)); [m.tube([(s*.4,t*.7,.33),(s*3.2,t*1.3-.2,.33)],.11,mul(fin,1.2),5) for t in(-1.2,0,1.1)]
        for s in(-1,1):
            with m.at(RY(s*30)@T(0,10.2,5.2)@RX(-16)): m.ball((0,0,0),(1.75,1.9,.8),WHITE,16,8); m.ball((-s*.25,-.1,.62),(.8,1.0,.4),INKY,12,6); m.ball((.15,.4,.95),(.28,.3,.14),WHITE,7,4); m.ring((0,0,-.1),1.78,.22,mul(c,.8),18,5,'z')
    # lips round the doorway
    P=[(-2.7,.1),(-3.15,1.6),(-3.05,3.6),(-2.3,5.1),(-1.0,5.75),(0,5.9),(1.0,5.75),(2.3,5.1),(3.05,3.6),(3.15,1.6),(2.7,.1)]; lip=mix(ROSE,WHITE,.25)
    m.tube([(x,y,-.05) for x,y in P],.72,lip,10); m.slab([(-2.7,0),(2.7,0),(3.1,1.6),(3.0,3.6),(2.3,5.0),(0,5.8),(-2.3,5.0),(-3.0,3.6),(-3.1,1.6)],-3.2,-.42,hexc('8f3350'))
    F.frame(m,0,CREAM); m.cyl((0,6.6,-1.2),(0,7.5,.3),.3,WOOD,n=6); s=F.board(m,(0,7.35,.95),6.8,1.6,PALE,mul(fin,.8))
    with m.at(T(-6.3,0,.2)@S(.85)): thing(m,k)
    for i in range(3): m.ball((6.0+.5*(i%2),1.0+1.5*i,.3),.35+.12*i,hexc('d8f4fa'),10,6)
    return dict(w=13.8,d=11.4,sign=s,door=dr,trim=CREAM)
def tower_shop(m,v,k):
    roof,wall,dr=[(SKY,DRIFT[0],SKY),(WEED,DRIFT[1],GREEN),(RED,DRIFT[2],SKY),(FALL[0],DRIFT[3],RED)][v]; q=random.Random(v+20); L=1 if v%2 else -1
    def storey(w,h,d,c):
        n=int(w/1.45); m.box((0,h/2,-d/2+.12),(w-.4,h,d-.5),mul(c,.7))
        for i in range(n):          # planks of all lengths, up the front and the sides
            x=-w/2+(i+.5)*w/n; cc=mul(DRIFT[(i*3+v)%4],q.uniform(.95,1.12)); m.box((x,h/2+q.uniform(-.25,.25),0),(w/n-.1,h+q.uniform(-.1,.5),.36),cc,'planks',vert=True)
        for s in(-1,1):
            for i in range(5): m.box((s*w/2,h/2+q.uniform(-.2,.2),-(i+.5)*d/5),(.36,h+q.uniform(-.1,.4),d/5-.1),mul(DRIFT[(i*2+v+1)%4],q.uniform(.9,1.05)),'planks',vert=True)
    with m.at(T(0,0,-.6)): storey(11.6,7.2,9.6,wall)
    m.box((0,7.4,-5.2),(12.6,.6,11.2),mul(BARK,.95),'planks')
    with m.at(T(L*.7,7.6,-1.6)@RZ(L*-4)): 
        storey(9.4,6.2,8.0,wall)
        for x in(-2.5,2.5):
            with m.at(T(x,3.4,.24)): window(m,X(),1.15,CREAM)
        m.box((0,6.4,-4),(10.4,.55,9.4),mul(BARK,.95),'planks')
        with m.at(T(-L*1.0,6.6,-1.0)@RZ(L*8)):
            storey(6.4,4.6,6.0,wall)
            with m.at(T(0,2.4,.24)): window(m,X(),1.2,CREAM)
            a=4.4; top=(0,11.6,-3); B=[(-a,4.4,-3+a),(a,4.4,-3+a),(a,4.4,-3-a),(-a,4.4,-3-a)]
            for i in range(4): m.poly([B[i],B[(i+1)%4],top],mul(roof,(1,.9,.8,.92)[i]),'shingle')
            m.poly(B[::-1],mul(roof,.55)); m.cyl((0,11.2,-3),(0,14.0,-3),.13,WOOD,n=5); m.slab([(0,12.6),(2.4,13.1),(0,13.8)],-3.05,-2.95,[RED,GOLD,SKY,CREAM][v])
    with m.at(T(-L*5.1,7.7,-.5)@S(.78)): thing(m,k)                        # on the ledge
    for x in(-6.0,6.0): m.cyl((x,-.3,.2),(x,7.4,.2),.42,BARK,n=8); m.ring((x,2.2,.2),.46,.2,ROPE,10,5); m.ring((x,2.55,.2),.46,.2,ROPE,10,5)
    F.porch(m,DRIFT[2],CREAM,roof,d=1.4); F.frame(m,0,CREAM); s=F.board(m,(0,6.75,.75),6.6,1.6,PALE,mul(roof,.75))
    for x in(-4.2,4.2): 
        with m.at(T(x,3.6,-.3)): window(m,X(),.95,CREAM)
    m.ring((4.3,1.4,.0),.95,.32,lambda a,b:RED if a%5<2 else WHITE,20,6,'z')
    return dict(w=13.2,d=11.4,sign=s,door=dr,trim=CREAM)
def bottle_shop(m,v,k):
    gl,sail,dr=[(hexc('8fe0d0'),WHITE,SKY),(hexc('b6e88a'),hexc('ffd0dc'),ROSE),(hexc('9fd0f4'),VIOLET,SKY),(hexc('8fe0d0'),FALL[1],SKY)][v]
    TOPS=[(0,-6.9),(4.4,-6.9),(5.0,-6.2),(5.0,2.2),(4.6,3.5),(2.4,5.2),(1.9,5.8),(1.9,8.2)]
    with m.at(T(-.6,5.4,-6.2)@RZ(-90)):              # lying down, neck to the right
        m.lathe(TOPS,gl,26,mat='glass')
        for r,y in((5.05,-6.4),(5.05,-2.0),(5.05,2.2),(2.0,7.6),(1.98,5.7)): m.lathe([(r-.03,y-.16),(r+.12,y),(r-.03,y+.16)],mix(gl,WHITE,.45),26)
        for a in(25,150,205): t=math.radians(a); m.tube([(4.95*math.sin(t),-6.0,4.95*math.cos(t)),(4.95*math.sin(t),2.0,4.95*math.cos(t)),(2.6*math.sin(t),5.0,2.6*math.cos(t))],.13,mix(gl,WHITE,.7),5)
        m.cyl((0,7.4,0),(0,9.6,0),1.75,hexc('c99a62'),r2=1.95,n=14); [m.ball((1.8*math.sin(i*2.1),8.8,1.8*math.cos(i*2.1)),.18,hexc('9c7040'),5,3) for i in range(6)]
    # sea, and a ship under sail inside
    n=14
    for i in range(n):
        x0,x1=-7.2+i*8.8/n,-7.2+(i+1)*8.8/n; h=lambda x:3.5+.28*math.sin(x*1.9); m.poly([(x0,h(x0),-2.3),(x1,h(x1),-2.3),(x1,h(x1),-10.1),(x0,h(x0),-10.1)],[SEA,SEA,mul(SEA,.8),mul(SEA,.8)],flat=True)
        m.poly([(x0,1.8,-2.75),(x1,1.8,-2.75),(x1,h(x1),-2.3),(x0,h(x0),-2.3)],mul(SEA,.86),flat=True)
    with m.at(T(-2.9,3.2,-5.4)@RZ(5)@S(1.65)): ship(m,sail,[RED,PLUM,NAVY,hexc('8a4f2a')][v])
    for s in(-1,1):          # the cradle it lies in
        x=-.6+s*4.4; m.box((x,1.2,-6.2),(1.1,2.4,8.6),BARK,'planks'); [m.box((x,2.9,-6.2+z*3.7),(1.1,1.8,1.2),BARK,'planks') for z in(-1,1)]
    m.box((0,.35,-6.2),(13.8,.7,9.6),mul(BARK,.9),'planks')
    F.porch(m,DRIFT[0],CREAM,[RED,PLUM,VIOLET,FALL[0]][v],d=2.4); F.frame(m,0,CREAM); s=F.board(m,(0,6.85,.75),6.9,1.65,PALE,[mul(RED,.8),PLUM,VIOLET,mul(FALL[0],.8)][v])
    with m.at(T(-5.0,.1,.0)@S(.85)): thing(m,k)
    m.cyl((5.2,0,.0),(5.2,1.9,0),.8,DRIFT[1],r2=.95,n=12); m.lathe_=0; m.ring((5.2,1.3,0),.93,.1,INKY,12,4)
    return dict(w=15.2,d=11.4,sign=s,door=dr,trim=CREAM)
def stern_shop(m,v,k):
    crest,wood,dr=[(RED,hexc('a5673a'),GREEN),(NAVY,hexc('9c5f38'),ROSE),(WEED,hexc('a8703f'),ROSE),(FALL[1],hexc('96552f'),GREEN)][v]
    prof=[(5.3,0),(6.2,2.4),(6.7,5.0),(6.6,8.0),(6.1,11.0),(5.9,13.0)]
    def ring(z,k_): return [(x*k_,y,z) for x,y in prof]
    for i in range(len(prof)-1):           # front planks, then the sides running away
        (a,y0),(b,y1)=prof[i],prof[i+1]; c=mul(wood,1.06 if i%2 else .96); m.poly([(-a,y0,-.7),(a,y0,-.7),(b,y1,-.7),(-b,y1,-.7)],c,'planks')
        for s in(-1,1):
            P=[(s*a,y0,-.7),(s*a*.92,y0,-10.6),(s*b*.92,y1,-10.6),(s*b,y1,-.7)]; m.poly(P if s>0 else P[::-1],mul(c,.95),'planks')
        m.poly([(a*.92,y0,-10.6),(-a*.92,y0,-10.6),(-b*.92,y1,-10.6),(b*.92,y1,-10.6)],mul(c,.8),'planks')
    m.poly([(-5.9,13.0,-.7),(5.9,13.0,-.7),(5.4,13.0,-10.6),(-5.4,13.0,-10.6)],TAN,'planks')
    m.slab([(-6.4,12.6),(6.4,12.6),(6.0,14.2),(3.6,15.5),(0,16.1),(-3.6,15.5),(-6.0,14.2)],-1.0,-.35,crest,mul(crest,.8)); m.tube([(-6.4,12.6,-.4),(-6.0,14.2,-.4),(-3.6,15.5,-.4),(0,16.1,-.4),(3.6,15.5,-.4),(6.0,14.2,-.4),(6.4,12.6,-.4)],.3,GOLD,7); m.star((0,14.2),1.15,-.35,GOLD,th=.3)
    for y in(8.05,12.3): m.box((0,y,-.45),(13.4,.5,.9),GOLD)
    m.box((0,8.4,.0),(12.4,.35,1.6),mul(wood,.8),'planks'); [m.cyl((-5.8+i*1.45,8.5,.6),(-5.8+i*1.45,9.5,.6),.13,GOLD,n=5) for i in range(9)]; m.box((0,9.6,.6),(12.2,.22,.3),GOLD)
    for x in(-3.9,0,3.9): m.box((x,10.9,-.55),(2.7,2.0,.3),hexc('ffe493')); [m.box((x+a,10.9,-.36),(.16,2.1,.14),GOLD) for a in(-1.3,-.45,.45,1.3)]; [m.box((x,10.9+a,-.36),(2.8,.16,.14),GOLD) for a in(-1.0,0,1.0)]
    for s in(-1,1):          # stern lanterns
        m.tube([(s*5.7,13.4,-.8),(s*6.6,14.6,-.4)],.18,INKY,6)
        with m.at(T(s*6.7,14.6,-.3)): m.lathe([(.45,0),(.75,.3),(.85,1.7),(.5,2.1),(0,2.6)],lambda i,j:hexc('ffe48a') if i==1 and j%2 else BRASS,10)
        for z in(-3.2,-7.4):
            with m.at(T(s*6.25,5.2,z)@RY(s*90)): window(m,X(),.95,GOLD)
    with m.at(T(0,16.0,-.75)@S(1.05)): thing(m,k)
    F.porch(m,wood,GOLD,crest,d=1.6); F.frame(m,0,CREAM); s=F.board(m,(0,6.75,.75),6.9,1.65,PALE,mul(crest,.8))
    for x in(-4.6,4.6): 
        with m.at(T(x,4.3,-.65)): window(m,X(),1.0,GOLD)
    return dict(w=13.8,d=10.8,sign=s,door=dr,trim=CREAM)
MAKE=dict(helmet=helmet_shop,chest=chest_shop,fish=fish_shop,tower=tower_shop,bottle=bottle_shop,stern=stern_shop)
def tug_hq():
    """a retired tugboat, sideways to the road, with the door in the side of its cabin"""
    m=Mesh(); HL=hexc('d8453a'); BL=hexc('3f7fd0'); C=-7.2
    def half(x):          # how far the hull reaches out from its middle
        t=x/16.5; return 6.6*(1-max(0,t)**3*.92)*(1-max(0,-t)**5*.35)
    n=22; XS=[-16+33*i/n for i in range(n+1)]
    for s in(-1,1):
        for i in range(n):
            a,b=XS[i],XS[i+1]; sh=lambda x:4.4+1.9*(max(0,x)/17)**2+.9*(max(0,-x)/16)**2
            for y0,y1,k0,k1,c in((-.3,1.3,.80,.90,hexc('2f3b4f')),(1.3,3.9,.90,1.0,HL),(3.9,None,1.0,1.05,WHITE)):
                Y=lambda x,y:sh(x) if y is None else y*sh(x)/4.4 if y>1.3 else y
                P=[(a,Y(a,y0),C+s*half(a)*k0),(b,Y(b,y0),C+s*half(b)*k0),(b,Y(b,y1),C+s*half(b)*k1),(a,Y(a,y1),C+s*half(a)*k1)]; m.poly(P if s>0 else P[::-1],c)
            m.poly([(a,sh(a)-.7,C),(a,sh(a)-.7,C+s*half(a)),(b,sh(b)-.7,C+s*half(b)),(b,sh(b)-.7,C)][::s],TAN,'planks') 
            P=[(a,sh(a),C+s*half(a)*.9),(a,sh(a),C+s*half(a)*1.08),(b,sh(b),C+s*half(b)*1.08),(b,sh(b),C+s*half(b)*.9)]; m.poly(P[::s],GOLD)
            P=[(a,sh(a)-.8,C+s*half(a)*.9),(a,sh(a),C+s*half(a)*.9),(b,sh(b),C+s*half(b)*.9),(b,sh(b)-.8,C+s*half(b)*.9)]; m.poly(P[::s],WHITE)
    y=[(-16,-.3,.8),(-16,1.3,.9),(-16,4.3,1.0),(-16,5.3,1.05)]
    for (x,y0,k0),(_,y1,k1),c in zip(y,y[1:],(hexc('2f3b4f'),HL,WHITE)): m.poly([(x,y0,C-half(x)*k0),(x,y0,C+half(x)*k0),(x,y1,C+half(x)*k1),(x,y1,C-half(x)*k1)],c)
    for x in(-12.5,-8.6,8.4,12.0): m.ring((x,2.6,C+half(x)*1.0+.25),1.15,.5,hexc('35363f'),16,7,'z'); m.cyl((x,3.6,C+half(x)+.2),(x,5.0,C+half(x)*1.04),.09,ROPE,n=4)
    # cabin, wheelhouse, funnel
    m.box((-.4,7.0,C),(15.6,5.4,8.6),WHITE,skip='Y'); m.box((-.4,9.9,C),(17.2,.6,10.2),BL); m.box((-1.2,12.3,C),(9.0,4.4,6.6),WHITE); m.box((-1.2,14.8,C),(10.6,.6,8.2),BL); m.box((-.4,5.2,C),(15.8,.5,8.8),GOLD)
    for s,z in((1,C+4.3),(-1,C-4.3)):
        for x in(-6.0,5.4) if s>0 else(-5.6,-.4,4.8):
            with m.at(T(x,7.6,z)@RY(0 if s>0 else 180)): window(m,X(),1.3,BRASS)
    for x in(-4.0,-1.2,1.6): m.box((x,12.6,C+3.34),(2.2,2.0,.12),hexc('ffe493')); m.box((x,12.6,C+3.42),(.14,2.0,.08),BL)
    for s in(-1,1): m.box((-1.2+s*4.54,12.6,C),(.12,2.0,4.4),hexc('ffe493'))
    with m.at(T(6.2,10.1,C-.6)@RZ(-6)): m.lathe([(1.9,0),(1.9,3.6),(2.0,3.6),(2.0,5.0),(1.9,5.0),(1.9,6.6),(1.5,6.6),(1.4,5.6),(0,5.6)],lambda i,j:[GOLD,RED,RED,RED,INKY,INKY,INKY,INKY][i],18); m.star((0,2.0),1.1,1.88,RED,th=.2)
    for i,(x,yy,r) in enumerate(((7.4,18.0,1.2),(8.6,19.8,1.6),(10.4,21.8,2.0))): puff_=hexc('f4f6fa'); m.ball((x,yy,C-.6),(r,r*.85,r),puff_,11,7)
    m.cyl((-4.2,15,C),(-4.2,21.5,C),.2,WOOD,n=6); m.slab([(-4.2,19.4),(-.9,20.2),(-4.2,21.2)],C-.05,C+.05,GOLD); m.tube([(-4.2,21.2,C),(-15.6,5.6,C)],.06,ROPE,4); m.ball((15.2,6.8,C),(.5,.5,.5),BRASS,8,5)
    # a life ring each side, and the way in
    for x in(-9.2+1.6,8.2-1.0): pass
    wall=hexc('f4f0e4'); m.box((0,4.9,-1.95),(8.6,9.8,2.7),wall,'planks',vert=True); [m.cyl((k*4.3,0,-.6),(k*4.3,9.9,-.6),.42,BARK,n=8) for k in(-1,1)]
    F.gable(m,8.6,2.7,9.8,2.6,BL,wall,CREAM,z=-.6,over=.8); swingdoor(m,5.6,7.4,-.55,hexc('3f86c8'),frame=hexc('ffd24a')); woods.board(m,(0,11.3,.55),11.2,2.6); m.box((0,-.2,.5),(8,.5,2.0),hexc('c9a06a'),'planks')
    with m.at(T(0,14.3,-.2)): m.star((0,0),1.7,.3,GOLD); m.star((0,0),2.2,.1,RED)
    for k in(-1,1): m.ring((k*7.2,2.6,.35),1.35,.45,lambda a,b:RED if a%5<2 else WHITE,20,7,'z')
    return [dict(name='tug_hq',mesh=m)]+[dict(name=t,pos=at,mesh=q) for t,at,q in LEAVES]
def hut():
    """a striped changing hut with a moon in the door. The door hangs at -2.3,.3,-.1"""
    m=Mesh(); A_,B_=hexc('4fa8d8'),WHITE
    m.box((0,.15,-3.1),(7.2,.3,6.2),DRIFT[1],'planks')
    def plank(x,z,w,ax,c,h=9.4):
        m.box((x,h/2,z),(w,h,.5) if ax else (.5,h,w),c)
    for k in(-1,1):
        plank(k*2.72,-.3,.86,1,A_); plank(k*3.32,-.3,.5,1,B_)
        for i in range(5): plank(k*3.35,-.75-i*1.15,1.13,0,[A_,B_][i%2])
    for i in range(6): plank(-2.8+i*1.12,-6.0,1.1,1,[A_,B_][i%2])
    m.box((0,9.7,-.3),(7.2,.9,.5),A_); m.box((0,5,-5.7),(6,9.8,.2),hexc('1c2a38')); [m.box((k*3.05,5,-3.2),(.1,9.8,5.2),hexc('24384a')) for k in(-1,1)]
    F.gable(m,7.2,5.8,10.0,3.0,RED,A_,WHITE,z=-.2,over=.7)
    with m.at(T(0,11.3,.0)): starfish(m,X(),.95,GOLD)
    m.cyl((0,13.2,-1),(0,15.0,-1),.1,WOOD,n=5); m.slab([(0,13.9),(1.7,14.3),(0,14.9)],-1.05,-.95,GOLD); shell(m,T(4.2,0,.2),1.2,hexc('f7b7a6'))
    d=Mesh(); w,h=4.6,9.0
    for i in range(5): d.box((w*(i+.5)/5,h/2,.05),(w/5-.03,h,.24),[hexc('ffd86a'),hexc('fff0b8')][i%2])
    [d.box((w/2,y,.2),(w-.3,.5,.12),A_) for y in(1.3,7.4)]
    c=(w/2,5.6); d.cyl((c[0],c[1],.17),(c[0],c[1],.19),.8,hexc('1c2a38'),n=16); d.cyl((c[0]+.34,c[1]+.12,.19),(c[0]+.34,c[1]+.12,.22),.66,hexc('ffd86a'),n=16); d.ball((w-.5,3.0,.32),.22,BRASS,8,5)
    return m,d
if __name__=='__main__':
    textures(); out=sys.argv[1]; os.makedirs(os.path.join(out,'shops'),exist_ok=True); info={}; TX='../../acorn_playground/tex/'
    for key,shape,v,title,who,sex,k in SHOPS:
        m=Mesh(); r=MAKE[shape](m,v,k); L=F.leaves('round' if shape in('helmet','fish','bottle') else 'barn',r['door'],r['trim'])
        N=[dict(name='ShopShell',mesh=m),dict(name='door_origin',pos=(0,0,-.22),kids=[2,3]),dict(name='def_left_door',pos=(-1.5,.03,0),mesh=L[0]),dict(name='def_right_door',pos=(1.5,.03,0),mesh=L[1]),dict(name='VisualDoorRecess')]
        print(key,write('%s/shops/%s.glb'%(out,key),N,'=../'+TX),end='; '); info[key]={a:r[a] for a in('w','d','sign')}
    print('hq',write(out+'/tug_hq.glb',tug_hq(),'='+TX)); a,b=hut(); write(out+'/hut.glb',[dict(name='Hut',mesh=a)],'='+TX); write(out+'/hut_door.glb',[dict(name='HutDoor',mesh=b)],'='+TX)
    json.dump(info,open(os.path.join(HERE,'shops_info.json'),'w'))
