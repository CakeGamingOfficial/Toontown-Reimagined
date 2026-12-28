"""The 24 shops of Hickory Hollow, its pinecone Toon HQ and the hut Cogs come and go by.
Fronts face +z and the doorstep is at z 0. python hollow_shops.py "<folder for the models>" """
import sys,os,json
HERE=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,os.path.join(HERE,'..','acorn_playground'))
from woods import *
import woods
from hollow_names import SHOPS
import importlib.util as _u
_s=_u.spec_from_file_location('farm_fronts',os.path.join(HERE,'..','pitchfork_place','shops.py')); F=_u.module_from_spec(_s); _s.loader.exec_module(F)
def textures():
    TEX['boards']={'file':'planks.png','tile':6.0}; TEX['shingle']={'file':'cap.png','tile':9.0}; TEX['stones']={'file':'path.png','tile':9.0}
PALE=(255,244,206)
SKY,VIOLET,ROSE,PLUM=map(hexc,('4f9fd8','9a62c0','ee7f9a','6b4a8f'))
# --- the thing each shop is known by, about 3 tall, standing on the origin ----
def owl(m,tie=False):
    c=hexc('a9713f'); m.ball((0,1.5,0),(1.25,1.55,1.05),c,14,9); m.ball((0,1.2,.5),(.85,1.0,.65),hexc('ecd0a0'),12,7); eyes(m,(0,2.25,.85),1.05,1.05)
    m.cyl((0,1.95,1.05),(0,1.75,1.45),.2,GOLD,r2=.02,n=7)
    for k in(-1,1): m.cyl((k*.65,2.75,.2),(k*.95,3.45,.2),.35,c,r2=.03,n=6); m.ball((k*1.2,1.35,0),(.3,.95,.65),mul(c,.82),9,6); m.ball((k*.45,.1,.6),(.3,.14,.4),GOLD,7,4)
    if tie: bowtie(m,(0,1.45,1.2),.8,RED)
def bowtie(m,c,s,col):
    for k in(-1,1): m.ball((c[0]+k*.62*s,c[1],c[2]),(.62*s,.45*s,.24*s),col,9,6)
    m.ball(c,(.26*s,.28*s,.3*s),mul(col,.8),8,5)
def squirrel(m):
    c=hexc('c8743a'); m.ball((0,1.15,0),(.85,1.1,.8),c,12,8); m.ball((0,1.05,.4),(.55,.8,.5),CREAM,10,6); m.ball((0,2.45,.25),(.72,.68,.72),c,12,8); eyes(m,(0,2.62,.78),.62,1.1); m.ball((0,2.3,.95),(.16,.12,.12),DARK,7,4)
    for k in(-1,1): m.cyl((k*.42,2.95,.1),(k*.55,3.5,.1),.22,c,r2=.05,n=6); m.ball((k*.5,1.45,.75),(.2,.2,.4),c,7,5); m.ball((k*.5,.15,.45),(.32,.18,.6),c,8,4)
    m.tube([(0,.5,-.7),(.1,1.2,-1.5),(.2,2.6,-1.7),(.3,3.7,-1.2)],[.45,.75,.85,.5],mul(c,.92),9); acorn(m,T(0,1.05,1.15),1.0)
def thing(m,k):
    """draws the named thing"""
    if k=='peanut':
        with m.at(RZ(12)): m.lathe([(0,0),(.8,.25),(1.05,.9),(.72,1.6),(.9,2.3),(.6,3.0),(0,3.25)],lambda i,j:hexc('e8b565') if j%2 else hexc('d59d4c'),14); eyes(m,(0,2.35,.72),.7,1.0); smile(m,(0,1.0,1.0),.8,.8)
    elif k=='rake':
        with m.at(T(0,0,0)@RZ(14)):
            m.cyl((0,0,0),(0,3.1,0),.1,WOOD,n=7); m.box((0,3.1,0),(1.9,.2,.2),RED)
            for i in range(7): m.tube([(-.9+i*.3,3.1,0),(-1.1+i*.37,3.7,.05),(-1.1+i*.37,3.85,.25)],.05,RED,4)
        leafblade(m,1.7,.6,.2,FALL[0],.2,5)
    elif k=='pine':
        m.cyl((0,0,0),(0,.8,0),.28,BARK,n=7)
        for i in range(4): m.cyl((0,.6+i*.72,0),(0,1.8+i*.72,0),1.35-.27*i,mul(hexc('3f8f52'),1+.07*i),r2=.12,n=11)
        m.star((0,4.05),.45,-.05,GOLD)
    elif k in('face','laugh'):
        acorn(m,T(0,-.15,0),3.7); eyes(m,(0,1.75,1.15),.85,1.05); m.ball((0,1.0,1.12),(.62,.36,.2),hexc('8a2b2b'),12,6); m.ball((0,.84,1.24),(.34,.16,.14),PINK,8,4)
        if k=='laugh': [m.ball((s*1.1,1.4,1.0),(.12,.26,.12),SKY,6,5) for s in(-1,1)]
    elif k=='saw':
        with m.at(T(0,1.0,0)@RZ(-18)): m.poly([(-1.5,.1,0),(1.6,.5,0),(1.6,1.5,0),(-1.5,1.7,0)],hexc('cfd8de')); m.poly([(-1.5,.1,-.02),(1.6,.5,-.02),(1.6,1.5,-.02),(-1.5,1.7,-.02)][::-1],hexc('b3bec6')); [m.slab([(-1.4+i*.38,.12+i*.05),(-1.2+i*.38,-.2+i*.05),(-1.02+i*.38,.17+i*.05)],-.02,.02,hexc('cfd8de')) for i in range(8)]; m.box((-2.0,.95,0),(1.0,1.7,.4),RED)
        m.cyl((-1.2,.45,-.5),(1.6,.45,-.5),.45,BARK,n=9,capcol=TAN)
    elif k=='walnut': m.ball((0,1.5,0),(1.5,1.5,1.3),hexc('c08a4e'),18,10,ribs=9,rib=.12); m.ring((0,1.5,0),1.42,.16,hexc('9c6a36'),18,5,'x'); eyes(m,(0,1.85,1.15),.8,1.1); smile(m,(0,1.05,1.25),.9,.9)
    elif k=='bucket':
        m.lathe([(.95,0),(1.2,1.9),(1.05,1.9),(1.0,1.5),(0,1.5)],lambda i,j:hexc('b9c4cb') if i==0 else hexc('c06a1a'),14); m.ring((0,1.9,0),1.17,.09,hexc('8b979f'),16,5); [m.lathe([(1.0+.13*y,y*1.0),(1.05+.13*y,y+.08),(1.0+.14*y,y+.16)],RED,14) for y in(.5,1.3)]
        [m.ball((x,1.55-.2*i,1.12),(.2,.55+.12*i,.14),hexc('d9801f'),8,6) for i,x in enumerate((-.45,.1,.6))]; m.tube([(-1.15,1.9,0),(-.8,2.9,0),(.8,2.9,0),(1.15,1.9,0)],.06,hexc('8b979f'),5)
    elif k=='book':
        for i,(c,w) in enumerate(((RED,2.4),(SKY,2.1),(GREEN,1.8))):
            with m.at(T(0,.55*i,0)@RY([6,-10,14][i])): m.box((0,.26,0),(w,.5,1.7),c); m.box((.06,.26,.06),(w-.04,.34,1.68),CREAM)
        with m.at(T(0,1.65,0)@RZ(-8)): m.cyl((0,0,0),(0,1.6,0),.05,INKY,n=5); leafblade(m,.1,.1,0,FALL[0],0,2); m.ball((0,1.7,0),(.36,.6,.1),FALL[1],8,6)
    elif k in('owl','owltie'): owl(m,k=='owltie')
    elif k=='bow': bowtie(m,(0,1.5,.1),1.9,ROSE); [m.tube([(0,1.3,0),(s*.5,.6,.1),(s*1.0,.05,.1)],.24,ROSE,7) for s in(-1,1)]
    elif k=='loaf':
        m.ball((0,.95,0),(1.95,1.0,1.0),hexc('d9923f'),16,9); [m.ball((x,1.55,.25),(.18,.4,.62),hexc('f4d79a'),8,5) for x in(-.95,0,.95)]; eyes(m,(0,1.25,.92),.6,1.1); smile(m,(0,.72,.98),.6,.7)
    elif k=='star': m.star((0,1.75),1.75,.1,GOLD,th=.45); m.star((0,1.75),1.75,-.1,mul(GOLD,.8),th=.05); m.cyl((0,0,-.1),(0,1.2,-.1),.12,BARK,n=6)
    elif k=='question': m.tube([(-.85,2.5,0),(-.6,3.2,0),(.1,3.5,0),(.8,3.1,0),(.85,2.5,0),(.4,1.95,0),(.05,1.55,0),(0,1.0,0)],.27,GOLD,9); m.ball((0,.35,0),.36,GOLD,10,7)
    elif k=='case': m.box((0,1.05,0),(2.7,1.9,.95),hexc('8a4f2a')); m.box((0,1.3,0),(2.76,.12,1.0),hexc('5e3318')); [m.box((s*.75,1.3,.5),(.34,.42,.12),GOLD) for s in(-1,1)]; m.tube([(-.5,2.0,0),(-.45,2.4,0),(.45,2.4,0),(.5,2.0,0)],.1,hexc('5e3318'),6); leaf(m,T(1.0,1.9,.2)@RY(40),.8,FALL[0])
    elif k=='squirrel': squirrel(m)
    elif k=='blocks':
        for x,y,c,a in((-.75,0,RED,8),(.8,0,SKY,-10),(0,1.32,GOLD,20)):
            with m.at(T(x,y,0)@RY(a)): m.box((0,.65,0),(1.3,1.3,1.3),c); m.box((0,.65,.62),(.95,.95,.1),CREAM); m.star((0,.65),.36,.68,c)
        m.ball((0,3.1,0),.5,GREEN,11,7)
    elif k=='note': [m.ball((x,.45+.25*(x>0),0),(.52,.4,.3),VIOLET,10,7) for x in(-.8,.8)]; m.box((-.36,1.6,0),(.17,2.4,.17),VIOLET); m.box((1.24,1.85,0),(.17,2.4,.17),VIOLET); m.slab([(-.45,2.45),(1.33,2.7),(1.33,3.2),(-.45,2.95)],-.12,.12,VIOLET)
    elif k=='tooth': m.ball((0,1.95,0),(1.25,1.05,.95),WHITE,14,9); [m.lathe_ if 0 else m.cyl((s*.62,1.7,0),(s*.72,.15,0),.55,WHITE,r2=.2,n=10) for s in(-1,1)]; eyes(m,(0,2.2,.82),.7,1.1); smile(m,(0,1.55,.95),.8,.9)
    elif k=='glasses':
        acorn(m,T(0,-.15,0),3.6); [m.ring((s*.5,1.7,1.25),.42,.1,INKY,12,5,'z') for s in(-1,1)]; [m.ball((s*.5,1.7,1.15),(.3,.36,.14),WHITE,8,5) for s in(-1,1)]; [m.ball((s*.5,1.65,1.28),.13,DARK,6,4) for s in(-1,1)]; m.ball((0,1.25,1.4),(.3,.42,.38),PINK,9,6); [m.ball((s*.35,.85,1.25),(.42,.18,.2),INKY,8,5) for s in(-1,1)]
    elif k=='paper': m.box((0,1.5,0),(2.4,3.0,.3),hexc('f3ecd8')); m.box((0,2.6,.17),(2.0,.42,.06),INKY); [m.box((x,1.9-.28*i,.17),(.85,.1,.05),hexc('8c8778')) for i in range(6) for x in((-.55,.55) if i>2 else(-.55,))]; m.box((.55,1.6,.17),(.85,.8,.05),FALL[0]); 
    elif k=='screen': m.box((0,1.9,0),(2.8,2.1,.8),BARK,'bark'); m.box((0,1.95,.42),(2.3,1.6,.08),hexc('2d4d63'),skip='Z'); m.star((0,1.95),.0001,.4,GOLD); acorn(m,T(0,1.25,.5)@S(1,1,.2),1.35); m.cyl((0,0,0),(0,.9,0),.3,BARK,n=8); m.box((0,.1,.2),(1.8,.2,1.3),BARK)
    elif k=='bone':
        with m.at(T(0,1.6,0)@RZ(24)): m.cyl((-1.15,0,0),(1.15,0,0),.38,WHITE,n=10); [m.ball((s*1.35,t*.36,0),(.5,.46,.42),WHITE,10,7) for s in(-1,1) for t in(-1,1)]
        [m.ball((0,.35,0),(.5,.35,.4),hexc('b9824d'),8,5)]
# --- the small goods on shelves ------------------------------------------------
def goods(k,m,c,r,i):
    with m.at(T(*c)@RY(i*37)):
        q=i%3
        if k in('face','laugh','glasses','peanut','walnut','squirrel') and (q or k=='face'): acorn(m,T(0,-.05*r,0),r*1.5)
        elif k in('rake','pine') and q: s=r*.9; m.ball((0,.5*r,0),(.5*s,.62*s,.12*s),FALL[i%5],7,5); m.cyl((0,-.0,0),(0,.4*r,0),.05*r,BARK,n=4)
        elif k in('saw','screen') and q: m.cyl((-.6*r,.35*r,0),(.6*r,.35*r,0),.34*r,BARK,n=7,capcol=TAN)
        elif k=='bucket' and q: jar(m,(0,0,0),r*.6,hexc(('d9801f','c05f14','eba63a')[i%3]),RED)
        elif k in('book','paper','question','case') and q: m.box((0,.5*r,0),(.36*r,1.0*r,.8*r),[RED,SKY,GREEN,PURPLE,GOLD][i%5]); m.box((.4*r,.45*r,0),(.32*r,.9*r,.75*r),[TEAL,ORANGE,PINK][i%3])
        elif k=='loaf' and q: m.ball((0,.35*r,0),(.72*r,.4*r,.45*r),hexc(('d9923f','c27a30','e8b565')[i%3]),8,5)
        elif k in('note','star') and q: m.star((0,.7*r),.62*r,-.05*r,[GOLD,VIOLET,ROSE][i%3],th=.2*r)
        elif k in('bow','owltie') and q: bowtie(m,(0,.42*r,0),.62*r,[RED,SKY,VIOLET,GREEN][i%4])
        else:
            with m.at(S(r*.36)): thing(m,k)
# --- shapes ----------------------------------------------------------------------
def deck(m,w=5.4): m.box((0,-.25,.35),(w,.5,1.5),hexc('c9a06a'),'planks')
def shroom_shop(m,v,k):
    cap,tr,dr=[(RED,CREAM,SKY),(SKY,CREAM,GREEN),(VIOLET,CREAM,hexc('c8445f')),(FALL[0],CREAM,GREEN)][v]
    with m.at(T(0,0,-6.3)):
        m.lathe([(6.0,-.4),(5.6,1.2),(5.1,4),(5.2,7),(5.7,8.8)],lambda i,j:mix(STEM,(232,206,160),.5 if j%4==0 else 0),24); m.lathe([(5.7,8.7),(8.6,8.4)],mul(STEM,.8),28); m.lathe([(8.2,8.45),(8.7,8.5),(8.9,9.4),(8.0,11.8),(5.9,13.7),(3.2,14.7),(0,15.0)],cap,28)
        for i,(a,y,s) in enumerate(((8,11.0,1.15),(-38,10.4,1.4),(50,10.6,1.3),(95,11.6,1.2),(145,10.7,1.4),(200,11.4,1.2),(262,10.8,1.35),(-14,13.3,1.1),(75,13.6,1.0),(-90,13.4,1.05),(170,13.5,1.1))):
            r=8.9*math.sqrt(max(.05,1-((y-9)/6.1)**2)); 
            with m.at(RY(a)@T(0,y,r-.12)@RX(-(y-8.6)*11)): m.ball((0,0,0),(s,s,.28),WHITE,12,4)
        with m.at(T(0,14.8,0)@S(1.25)): thing(m,k)
        for a in(-58,58): 
            with m.at(RY(a)@T(0,4.4,5.05)): window(m,X(),.95)
    F.porch(m,STEM,tr,cap,d=2.4); F.frame(m,0,tr); s=F.board(m,(0,6.85,.75),6.6,1.6,PALE,mul(cap,.75))
    mushroom(m,T(5.9,0,-.6),1.9,cap,5); mushroom(m,T(-5.9,0,-1.0),1.4,FALL[1],4)
    return dict(w=13.6,d=11.5,sign=s,door=dr,trim=tr)
def tree_shop(m,v,k):
    wall,roof,dr=[(hexc('c98a4a'),hexc('d8432f'),GREEN),(hexc('b9743c'),hexc('3f8f5a'),hexc('d84a78')),(hexc('d79a55'),SKY,hexc('b5382c')),(hexc('c07f44'),VIOLET,GOLD)][v]; c=FALL[[0,3,1,2][v]]; c2=FALL[[1,4,3,0][v]]
    with m.at(T(0,0,-5.2)):
        m.lathe([(5.0,-.4),(4.7,1.2),(4.3,4),(4.2,8)],BARK,16,mat='bark')
        m.lathe([(7.2,7.7),(7.4,7.8),(7.4,8.4),(0,8.4)],TAN,20,mat='planks'); m.lathe([(0,7.7),(7.2,7.7)],mul(TAN,.6),20)
        for a in range(0,360,30): m.cyl((7.0*math.sin(math.radians(a)),8.4,7.0*math.cos(math.radians(a))),(7.0*math.sin(math.radians(a)),10.0,7.0*math.cos(math.radians(a))),.2,BARK,n=6)
        m.ring((0,10.0,0),7.0,.16,hexc('e9cf98'),24,5)
        m.box((0,11.4,-.4),(8.6,6,7),wall,'planks'); 
        for x in(-2.4,2.4): 
            with m.at(T(x,12.0,3.15)): window(m,X(),1.15)
        F.gable(m,8.6,7,14.4,3.6,roof,wall,CREAM,z=3.1,over=1.0)
        for x,y,z,r,q in((-6.3,14.5,-3.4,4.0,c),(6.3,14.7,-3.6,4.1,c2),(0,18.0,-5.6,5.0,c),(-3.8,18.6,-3.6,3.3,c2),(4.3,18.4,-3.8,3.2,c)): puff(m,(x,y,z),r,q)
        with m.at(T(0,18.1,1.2)@S(1.05)): thing(m,k)
        acorn(m,T(-6.6,8.6,2.6),1.6); acorn(m,T(6.4,8.6,3.0),1.3)
    F.porch(m,hexc('a8703f'),CREAM,roof,d=2.4,h=5.0); F.frame(m,0,CREAM); s=F.board(m,(0,8.0,2.35),7.2,1.6,PALE,mul(roof,.8))
    return dict(w=13.6,d=11,sign=s,door=dr,trim=CREAM)
def cabin_shop(m,v,k):
    log,roof,dr=[(hexc('b0713c'),hexc('5f9a45'),RED),(hexc('9c6238'),hexc('a8456e'),GOLD),(hexc('bb7f48'),hexc('d9822f'),SKY),(hexc('a4683a'),hexc('4a7fb5'),hexc('5f9a45'))][v]; w,d,n=11.6,8.6,6; r=.58
    m.box((0,3.4,-.9-d/2),(w-.6,6.8,d-.6),mul(log,.62))
    for i in range(n):
        y=r+i*2*r*.96; c=mul(log,1-.06*(i%2))
        for a,b in((-w/2-.5,-1.75),(1.75,w/2+.5)): 
            if i<4: m.cyl((a,y,-.9),(b,y,-.9),r,c,n=9,mat='bark',capcol=TAN)
        if i>=4: m.cyl((-w/2-.5,y,-.9),(w/2+.5,y,-.9),r,c,n=9,mat='bark',capcol=TAN)
        m.cyl((-w/2-.5,y,-.9-d),(w/2+.5,y,-.9-d),r,c,n=7,mat='bark',capcol=TAN)
        for k_ in(-1,1): m.cyl((k_*w/2,y+.3,-d-1.6),(k_*w/2,y+.3,-.25),r,mul(c,.95),n=8,mat='bark',capcol=TAN)
    F.gable(m,w,d+1.2,6.8,4.4,roof,log,CREAM,z=-.3,over=1.0)
    with m.at(T(3.6,7.5,-6.4)): m.box((0,2.2,0),(1.9,5.2,1.9),hexc('a59a8c'),'stones'); m.box((0,4.9,0),(2.4,.5,2.4),hexc('8d8375'))
    for x in(-3.9,3.9): F.window(m,x,3.1,CREAM,1.7,1.7,z=-.35)
    m.box((0,2.4,-.6),(3.9,5.0,.7),mul(log,.8)); F.frame(m,0,CREAM); s=F.board(m,(0,7.6,.25),7.4,1.7,PALE,mul(roof,.75))
    with m.at(T(0,11.2,-2.0)@S(1.15)): thing(m,k)
    for i,(x,y) in enumerate(((0,.4),(.85,.4),(.42,1.1))): m.cyl((5.2+x*.8,y,-.2),(5.2+x*.8,y,1.5),.4,BARK,n=8,capcol=TAN)
    return dict(w=13.4,d=11,sign=s,door=dr,trim=CREAM)
def acorn_shop(m,v,k):
    nut,cap,dr=[(NUT,CAPC,ROSE),(hexc('d8a24c'),hexc('b2453a'),RED),(hexc('cf7f3c'),hexc('6f8a3a'),hexc('d84a78')),(hexc('e8b04c'),hexc('4f6fa8'),RED)][v]
    with m.at(T(0,0,-6.1)):
        m.lathe([(3.6,-.4),(5.0,1.2),(5.9,4),(6.1,7),(5.8,9.4)],lambda i,j:mix(nut,(255,226,150),.12 if (j//2)%2 else 0),28); m.lathe([(5.6,8.8),(7.2,9.0),(7.4,9.9),(6.7,12.0),(4.7,14.0),(2.2,15.1),(0,15.3)],cap,28,mat='shingle')
        for a in(-55,55):
            with m.at(RY(a)@T(0,5.2,5.85)): window(m,X(),1.05)
        m.tube([(0,15.1,-1),(.2,16.6,-1.1),(.9,17.8,-1.2)],[.65,.5,.5],mul(CAPC,.8),8); leafblade(m,.1,.1,0,cap,0,1)
        with m.at(T(0,14.6,1.4)@S(1.1)): thing(m,k)
    F.porch(m,mul(nut,.95),CREAM,cap,d=2.6); F.frame(m,0,CREAM); s=F.board(m,(0,6.95,.75),6.6,1.65,PALE,mul(cap,.8))
    acorn(m,T(5.2,-.2,-.4)@RZ(-14),2.3); acorn(m,T(-5.3,-.2,-.8)@RZ(18),1.8)
    return dict(w=13,d=11.5,sign=s,door=dr,trim=CREAM)
def stump_shop(m,v,k):
    a,b,dr=[(0,1,SKY),(3,4,GREEN),(2,1,SKY),(1,2,hexc('5f9a45'))][v]
    with m.at(T(0,0,-6.0)):
        m.lathe([(5.9,-.5),(5.6,.9),(5.4,3),(5.3,8.6)],BARK,20,mat='bark'); m.lathe([(5.3,8.6),(4.4,8.7),(0,8.7)],TAN,20)
        for q in(-68,-120,68,120,180): p=math.radians(q); m.tube([(5.4*math.sin(p),1.6,5.4*math.cos(p)),(7.2*math.sin(p),.1,7.2*math.cos(p))],[1.0,.35],BARK,7)
        for i in range(9):
            with m.at(T(0,14.0,0)@RY(i*40)@T(0,0,-.4)): leafblade(m,8.7,2.9,5.4,FALL[a if i%2 else b],.9,8)
        m.cyl((0,8.6,0),(0,14,0),1.0,BARK,n=8)
        for q in(-56,56):
            with m.at(RY(q)@T(0,4.7,5.45)): window(m,X(),1.0)
        with m.at(T(0,14.1,0)@S(1.25)): thing(m,k)
    F.porch(m,hexc('a8703f'),CREAM,FALL[b],d=2.6); F.frame(m,0,CREAM); s=F.board(m,(0,6.95,.75),6.6,1.65,PALE,hexc('8a4f2a'))
    m.cyl((5.6,.0,.0),(5.6,1.3,0),.95,BARK,n=9,capcol=TAN); [m.cyl((5.35,1.5,0),(7.0,3.0,0),.13,hexc('d9a35c'),n=6),m.slab([(4.95,1.2),(5.5,1.15),(5.75,1.65),(5.4,2.0),(4.75,1.75)],-.12,.12,hexc('9aa3ad'))]
    return dict(w=13.6,d=11.5,sign=s,door=dr,trim=CREAM)
def bird_shop(m,v,k):
    wall,roof,dr=[(hexc('f1c84f'),hexc('3f7fc4'),RED),(hexc('7cc0d0'),hexc('d8432f'),hexc('d84a78')),(hexc('72b98a'),hexc('8a5aa8'),RED),(hexc('ef8b86'),hexc('3f8f9a'),hexc('5f9a45'))][v]; w,d,h=10.4,8.4,10.4
    m.box((0,h/2,-.4-d/2),(w,h,d),wall,'planks',vert=True,skip='Y'); m.box((0,.2,-.4-d/2),(w+.7,.9,d+.7),BARK)
    for a in(-1,1): m.box((a*w/2,h/2,-.4),(.5,h,.4),CREAM)
    F.gable(m,w,d,h,4.8,roof,wall,CREAM,over=1.2)
    m.cyl((0,11.0,-.45),(0,11.0,-.3),1.75,hexc('3a2620'),n=20); m.ring((0,11.0,-.3),1.8,.28,CREAM,20,6,'z'); m.cyl((0,8.9,-.4),(0,8.9,2.0),.2,WOOD,n=7)
    c=[SKY,GOLD,ROSE,FALL[0]][v]; m.ball((0,10.7,-.1),(1.05,1.15,.9),c,12,8); eyes(m,(0,11.1,.65),.75,1.05); m.cyl((0,10.6,.7),(0,10.45,1.35),.28,ORANGE,r2=.02,n=7)
    for a in(-3.7,3.7): F.window(m,a,3.0,CREAM,1.6,1.8)
    F.frame(m,0,CREAM); s=F.board(m,(0,7.0,.05),7.4,1.7,PALE,mul(roof,.8))
    with m.at(T(0,15.2,-3.4)@S(1.15)): thing(m,k)
    return dict(w=12,d=9.6,sign=s,door=dr,trim=CREAM)
MAKE=dict(shroom=shroom_shop,tree=tree_shop,cabin=cabin_shop,acorn=acorn_shop,stump=stump_shop,bird=bird_shop)
def pinecone_hq():
    """the seat of the Toon Council's woodland branch: a pinecone with its door in front"""
    m=Mesh(); C=-10.6
    prof=lambda y:10.6*math.sin(math.pi*min(1,(y+7.5)/33.0))**.8*(1.0 if y<12 else 1-.012*(y-12))
    with m.at(T(0,0,C)):
        m.lathe([(prof(y)-1.0,y) for y in(-.5,3,7,11,15,19,22,24)]+[(0,25.2)],hexc('7a4a2a'),24)
        rows=11
        for i in range(rows):
            y=1.0+i*2.15; r=prof(y); n=max(5,int(2*math.pi*r/3.7)); tilt=38-i*1.6
            for j in range(n):
                a=360*(j+.5*(i%2))/n; q=(a+180)%360-180
                if abs(q)*math.pi/180*r<4.4 and y<11.5: continue
                if y<8.6 and y>2.2 and min(abs(abs(q)-64),abs(abs(q)-128))*math.pi/180*r<2.3: continue
                with m.at(RY(a)@T(0,y-.6,r-1.0)@RX(tilt)):
                    o=[(-1.75,0),(-1.5,1.7),(-.6,2.5),(.6,2.5),(1.5,1.7),(1.75,0)][::-1]; col=mix(hexc('b9783e'),hexc('e0a660'),i/rows)
                    m.slab([(x_,y_-.2) for x_,y_ in o],-.28,.28,col,mul(col,.7)); m.ball((0,1.75,.3),(.42,.42,.25),mul(col,1.25),7,4)
        m.tube([(0,24.6,0),(.3,26.4,0),(1.3,27.9,0)],[.9,.7,.8],BARK,8); m.star((0,0),.01,0,GOLD)
        for a in(-64,64,128,-128):
            with m.at(RY(a)@T(0,5.6,prof(5.6)-.3)): window(m,X(),1.8)
    wall=hexc('d8984e'); m.box((0,4.9,-3.4),(9.4,9.8,5.2),wall,'planks',vert=True); F.gable(m,9.4,5.2,9.8,3.4,hexc('5f9a45'),wall,CREAM,z=-.85,over=1.1)
    for k in(-1,1): m.cyl((k*4.7,0,-.6),(k*4.7,9.8,-.6),.5,BARK,n=8,mat='bark')
    swingdoor(m,5.6,7.4,-.55,hexc('3f86c8'),frame=hexc('ffd24a')); woods.board(m,(0,11.4,.6),11.2,2.6); m.box((0,-.2,.5),(8,.5,2.0),hexc('c9a06a'),'planks')
    with m.at(T(0,14.6,-.2)): m.star((0,0),1.9,.3,GOLD); m.star((0,0),2.4,.1,RED)
    for k in(-1,1): mushroom(m,T(k*7.0,0,-.4),2.2,[RED,SKY][k>0],5)
    return [dict(name='hickory_hq',mesh=m)]+[dict(name=t,pos=at,mesh=q) for t,at,q in LEAVES]
def hut():
    """a hollow stump with a moon in the door. The door hangs at -2.3,.3,-.1"""
    m=Mesh()
    m.box((0,.15,-3.1),(7.0,.3,6.2),mul(BARK,.8))
    for k in(-1,1): m.box((k*2.95,5.1,-.3),(1.3,10.2,.6),BARK,'bark'); m.box((k*3.35,5.1,-3.2),(.5,10.2,5.8),BARK,'bark')
    m.box((0,5.1,-6.0),(6.8,10.2,.4),BARK,'bark'); m.box((0,9.7,-.3),(4.7,1.0,.6),BARK,'bark'); m.box((0,5,-5.7),(6,9.8,.2),hexc('241a18')); 
    for k in(-1,1): m.box((k*3.05,5,-3.2),(.1,9.8,5.2),hexc('2c201d')); m.cyl((k*3.4,-.2,-.2),(k*3.3,10.3,-.4),.45,mul(BARK,1.05),r2=.36,n=8,mat='bark')
    for i in range(8):
        with m.at(T(0,13.4,-3.1)@RY(i*45+22)): leafblade(m,6.0,2.3,3.6,FALL[i%5],.7,7)
    m.lathe([(3.6,8.0),(1.2,10.8),(0,11.2)],hexc('8a5530'),10) if 0 else m.cyl((0,10.0,-3.1),(0,13.3,-3.1),2.6,BARK,r2=.5,n=10); acorn(m,T(0,13.2,-3.1),1.8)
    mushroom(m,T(3.9,0,.2),1.2,RED,4)
    d=Mesh(); w,h=4.6,9.0; d.box((w/2,h/2,.05),(w,h,.24),hexc('c98a4a'),'planks',vert=True); [d.box((w/2,y,.2),(w-.3,.5,.12),mul(BARK,.9)) for y in(1.3,7.4)]
    c=(w/2,5.6); mo=[(c[0]+.75*math.sin(math.radians(a)),c[1]+.75*math.cos(math.radians(a))) for a in range(20,201,20)]
    for z in(.19,): d.cyl((c[0],c[1],z-.02),(c[0],c[1],z),.8,hexc('2c201d'),n=16); d.cyl((c[0]+.34,c[1]+.12,z),(c[0]+.34,c[1]+.12,z+.03),.66,hexc('c98a4a'),n=16)
    d.ball((w-.5,3.0,.32),.22,GOLD,8,5)
    return m,d
if __name__=='__main__':
    textures(); out=sys.argv[1]; os.makedirs(os.path.join(out,'shops'),exist_ok=True); info={}
    for key,shape,v,title,who,sex,k in SHOPS:
        m=Mesh(); r=MAKE[shape](m,v,k); L=F.leaves('round' if shape in('shroom','acorn','tree') else 'barn',r['door'],r['trim'])
        N=[dict(name='ShopShell',mesh=m),dict(name='door_origin',pos=(0,0,-.22),kids=[2,3]),dict(name='def_left_door',pos=(-1.5,.03,0),mesh=L[0]),dict(name='def_right_door',pos=(1.5,.03,0),mesh=L[1]),dict(name='VisualDoorRecess')]
        print(key,write('%s/shops/%s.glb'%(out,key),N,'=../../tex/'),end='; '); info[key]={a:r[a] for a in('w','d','sign')}
    print('hq',write(out+'/hickory_hq.glb',pinecone_hq(),'=../tex/')); a,b=hut(); write(out+'/hut.glb',[dict(name='Hut',mesh=a)],'=../tex/'); write(out+'/hut_door.glb',[dict(name='HutDoor',mesh=b)],'=../tex/')
    json.dump(info,open(os.path.join(HERE,'shops_info.json'),'w'))
