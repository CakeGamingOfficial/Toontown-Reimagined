"""The 24 shops of S'more Street, its lookout tower Toon HQ and the camp hut Cogs come and go by.
Fronts face +z and the doorstep is at z 0. python smore_shops.py "<assets/neighborhoods/acorn_playground>" """
import sys,os
HERE=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,os.path.join(HERE,'..','acorn_streets')); sys.path.insert(0,HERE)
from extra import *
from smore_names import SHOPS
OWN=('van','canoe','pillow','camera','pepper','smore','weight','candle','paddle','ghost','pack','lamp','cocoa')
CHOC,GRAHAM,PUFF=hexc('6b3f28'),hexc('dba463'),hexc('fff8ea')
def smore(m,face=True):
    """3.4 tall, lying flat"""
    soft(m,(0,.3,0),(4.2,.6,4.0),GRAHAM,e=.2,n=16,k=6); soft(m,(0,.85,0),(3.9,.5,3.7),CHOC,e=.25,n=16,k=6); soft(m,(0,1.85,0),(4.1,1.8,3.9),PUFF,e=.55); soft(m,(0,2.95,0),(4.2,.6,4.0),GRAHAM,e=.2,n=16,k=6)
    for x in(-1.2,-.4,.4,1.2):
        for z in(-1.1,0,1.1): m.ball((x,3.25,z),.1,mul(GRAHAM,.7),5,3)
    for a,x in((.7,-1.4),(1.0,.9)): m.ball((x,1.15,1.75),(.35,a*.6,.25),CHOC,8,5)
    if face: eyes(m,(0,2.05,1.85),.85,1.1); smile(m,(0,1.55,1.95),.9,.8); [m.ball((k*1.35,1.6,1.75),(.3,.2,.12),PINK,8,4) for k in(-1,1)]
def tinyvan(m,c=RED):
    soft(m,(0,1.75,0),(4.0,2.3,1.9),CREAM,e=.4,n=16,k=8); soft(m,(0,1.15,0),(4.1,1.15,1.98),c,e=.3,n=16,k=6); [m.box((x,2.2,.95),(.8,.65,.08),hexc('9fe0f4')) for x in(-1.2,0,1.2)]; [m.cyl((x,.5,z),(x,.5,z+.25),.5,INKY,n=12,capcol=STEEL) for x in(-1.2,1.2) for z in(-1.0,.8)]; [m.ball((2.0,1.2,z),(.12,.2,.2),hexc('ffe493'),6,4) for z in(-.6,.6)]
def paddle(m,h,col,wood=hexc('c98d52')):
    m.cyl((0,0,0),(0,h*.7,0),.055*h**.5+.04,wood,n=7); m.ball((0,h*.83,0),(h*.085,h*.18,h*.025),col,12,8); m.box((0,h*.83,h*.02),(h*.02,h*.26,h*.015),mul(col,1.2)); m.cyl((-h*.05,0,0),(h*.05,0,0),.05*h**.5,wood,n=6)
def hull(m,L,b,h,col,rim,over=False,n=16):
    """a canoe lying along x. over turns it upside down for a roof"""
    s=-1 if over else 1
    def P(i,j):
        u=-1+2*i/n; w=b*max(0,1-abs(u)**2.4)**.6; t=-math.pi/2+math.pi*j/8; y=-h*math.cos(t)*(max(0,1-abs(u)**3.2)**.5)+h*.42*abs(u)**3
        return (u*L/2,s*y,w*math.sin(t))
    for i in range(n):
        for j in range(8):
            q=[P(i,j),P(i+1,j),P(i+1,j+1),P(i,j+1)]; q=q if s>0 else q[::-1]; q=[p for k,p in enumerate(q) if p!=q[k-1]]
            if len(q)<3: continue
            c=mul(col,1.0 if i%2 else .95); o=[(p[0]*.1,p[1]-s*h*.1,p[2]) for p in q]; m.poly(q,c,nrm=o if not over else [(p[0]*.08,p[1]+.01,p[2]) for p in q]); m.poly(q[::-1],mul(hexc('d9a566'),.8))
    for k in(0,8): m.tube([P(i,k) for i in range(0,n+1,2)],.05*h+.06,rim,6)
def thing(m,k):
    if k not in OWN: return DS.thing(m,k)
    if k=='van': tinyvan(m)
    elif k=='canoe':
        with m.at(T(0,1.5,0)@RZ(-8)): hull(m,4.6,.95,1.0,RED,CREAM)
        with m.at(T(.5,.9,.5)@RZ(-58)@RY(30)): paddle(m,3.2,GOLD)
    elif k=='paddle': [paddle_(m,s) for s in(-1,1)]
    elif k=='pillow': soft(m,(0,.8,0),(3.6,1.5,2.5),SKY,'canvas',.62); soft(m,(.1,2.0,-.1),(3.2,1.3,2.2),CREAM,'canvas',.62); m.star((0,2.05),.5,1.0,GOLD,th=.1)
    elif k=='camera':
        soft(m,(0,1.35,0),(3.2,2.2,1.4),INKY,e=.25,n=16,k=8); m.box((0,1.75,.02),(3.24,.5,1.42),STEEL); m.cyl((0,1.3,.6),(0,1.3,1.3),.85,STEEL,n=16); m.cyl((0,1.3,1.3),(0,1.3,1.36),.62,hexc('5fb8e8'),n=16); m.ball((-.22,1.5,1.36),(.16,.16,.08),WHITE,6,4); m.box((-.95,2.7,0),(.8,.6,.8),hexc('ffe493')); m.cyl((1.0,2.4,0),(1.0,2.75,0),.24,RED,n=8)
    elif k=='pepper': m.tube([(0,2.9,0),(.35,2.0,.1),(.25,1.1,.1),(-.35,.35,0),(-1.2,.1,0)],[.75,.8,.62,.4,.06],RED,11); m.ball((0,2.95,0),(.8,.35,.75),GREEN,10,5); m.tube([(0,3.1,0),(.1,3.6,0),(.5,3.9,0)],.15,GREEN,6); eyes(m,(.25,2.2,.75),.55,1.1); smile(m,(.25,1.7,.8),.6,.6)
    elif k=='smore': smore(m)
    elif k=='weight': m.cyl((-1.6,1.1,0),(1.6,1.1,0),.17,STEEL,n=8); [m.cyl((s*x,1.1,0),(s*(x+.4),1.1,0),r,c,n=16,capcol=mul(c,.85)) for s in(-1,1) for x,r,c in((1.0,1.1,RED),(1.45,.8,NAVY))]
    elif k=='candle': m.lathe([(1.3,0),(1.35,.25),(.5,.3)],BRASS,14); m.lathe([(.62,.25),(.62,2.2),(.4,2.35),(0,2.3)],CREAM,12); [m.ball((.58*math.sin(a),1.9-.3*i%1,.58*math.cos(a)),(.16,.42,.16),CREAM,6,5) for i,a in enumerate((.4,2.2,4.1))]; m.ball((0,2.85,0),(.3,.6,.3),FALL[0],9,7); m.ball((0,2.75,.12),(.18,.36,.2),hexc('ffe98a'),7,6); m.ring((1.45,.5,0),.42,.1,BRASS,12,5,'z')
    elif k=='ghost': m.lathe([(1.35,0),(1.2,.9),(1.15,1.9),(.85,2.8),(.4,3.2),(0,3.3)],PUFF,16,ribs=8,rib=.08); eyes(m,(0,2.2,.95),.8,1.0); m.ball((0,1.5,1.12),(.26,.36,.12),INKY,8,5); [m.ball((s*1.25,1.7,.4),(.42,.32,.36),PUFF,8,5) for s in(-1,1)]
    elif k=='pack': soft(m,(0,1.45,0),(2.6,2.9,1.7),RED,'canvas',.45); soft(m,(0,2.4,.12),(2.7,1.2,1.8),mul(RED,.8),'canvas',.45); soft(m,(0,.85,.9),(1.7,1.2,.6),mul(RED,1.15),'canvas',.45); m.cyl((-1.4,3.15,0),(1.4,3.15,0),.42,SKY,n=11,capcol=CREAM); m.box((0,1.75,1.05),(.3,.5,.12),BRASS)
    elif k=='lamp':
        m.lathe([(.95,0),(1.0,.4),(.72,.5)],RED,14); m.lathe([(.72,.5),(.8,1.4),(.72,2.2)],hexc('ffe28a'),14); [m.cyl((.8*math.sin(a),.45,.8*math.cos(a)),(.8*math.sin(a),2.25,.8*math.cos(a)),.07,STEEL,n=5) for a in(.8,2.4,3.9,5.5)]; m.lathe([(1.0,2.2),(.6,2.75),(.3,2.95),(0,3.0)],RED,14); m.ring((0,2.9,0),.75,.07,STEEL,14,5,'z',(-90,90))
    elif k=='cocoa': mug(m,1.15,2.3,ROSE)
def paddle_(m,s):
    with m.at(T(-s*.9,.1,s*.15)@RZ(-s*28)): paddle(m,3.8,[SKY,GOLD][s>0])
def mug(m,r,h,c):
    m.lathe([(r*.9,0),(r,.1*h),(r,h),(r*.88,h),(r*.86,h*.9)],c,18); m.lathe([(r*.87,h*.9),(0,h*.9)],CHOC,16); m.ring((r*1.0,h*.5,0),h*.3,r*.16,mul(c,.9),14,6,'z',(0,180)); [soft(m,(x*r,h*.98,z*r),(r*.62,r*.55,r*.6),PUFF,e=.5,n=10,k=6) for x,z in((-.4,.2),(.35,.3),(0,-.4))]
def goods(k,m,c,r,i):
    q=i%3
    if k not in OWN: return DS.goods(k,m,c,r,i)
    with m.at(T(*c)@RY(i*37)):
        col=[RED,SKY,GREEN,GOLD,VIOLET,ORANGE][i%6]
        if q==0:
            with m.at(S(r*.36)): thing(m,k)
        elif k in('van','weight','camera'): m.box((0,.3*r,0),(1.0*r,.6*r,.7*r),col); m.box((0,.66*r,0),(1.06*r,.14*r,.76*r),CREAM)
        elif k in('canoe','paddle'): m.cyl((0,0,0),(0,.9*r,0),.09*r,WOOD,n=5); m.ball((0,1.1*r,0),(.22*r,.4*r,.07*r),col,7,5)
        elif k in('pillow','pack'): soft(m,(0,.32*r,0),(1.2*r,.62*r,.8*r),col,'canvas',.6,8,5)
        elif k in('pepper','cocoa'): jar(m,(0,0,0),r*.48,[hexc('c8452c'),hexc('7a4a2c'),hexc('ffd26a')][i%3],col)
        elif k=='smore': m.box((0,.12*r,0),(.95*r,.16*r,.9*r),GRAHAM); m.box((0,.36*r,0),(.86*r,.34*r,.82*r),PUFF); m.box((0,.6*r,0),(.95*r,.16*r,.9*r),GRAHAM)
        else: m.cyl((0,0,0),(0,.75*r,0),.3*r,col,n=9); m.ball((0,.95*r,0),(.13*r,.24*r,.13*r),FALL[1],6,4)
# --- shapes ----------------------------------------------------------------------
def tent_shop(m,v,k):
    c,s_,dr=[(hexc('e2574a'),CREAM,SKY),(hexc('8f6fc8'),hexc('ffe6a8'),GREEN),(hexc('f2b63a'),hexc('fff3d0'),ROSE),(hexc('3f86c8'),hexc('ffe6c8'),RED)][v]; H_,W_,D_=13.6,7.2,11.4; n=6
    pr=lambda t:(W_*(1-t)-1.0*math.sin(math.pi*t)*(1-t*.3),H_*t)
    A_=[pr(i/n) for i in range(n+1)]
    for j in range(8):        # canvas in broad stripes, a little slack between the poles
        z0,z1=-.6-D_*j/8,-.6-D_*(j+1)/8; q=lambda z:1-.035*math.sin(math.pi*((-z-.6)/D_*2%1)); col=c if j%2==0 else s_
        for s in(-1,1):
            for (a,y0),(b,y1) in zip(A_,A_[1:]):
                P=[(s*a*q(z0),y0*1.0,z0),(s*a*q(z1),y0,z1),(s*b*q(z1),y1*q(z1)**.5,z1),(s*b*q(z0),y1*q(z0)**.5,z0)]; m.poly(P[::s],col,'canvas')
    for z,s in((-.75,1),(-.45-D_,-1)):
        P=[(0,0)]+A_+[(-a,y) for a,y in A_[::-1][1:]]; P=[(x*.985,y*.985,z) for x,y in P]; m.poly(P if s>0 else P[::-1],mix(s_,c,.12),'canvas')
    m.poly([(-5.3,0,-.7),(5.3,0,-.7),(3.3,4.8,-.7),(0,10.6,-.7),(-3.3,4.8,-.7)],hexc('5a3a34'),flat=True)
    for s in(-1,1):           # flaps tied back
        P=[(s*5.7,0,-.5),(s*3.1,0,-.2),(s*4.0,3.4,.15),(s*1.4,8.2,-.3),(s*.2,11.6,-.6),(s*3.6,5.2,-.6)]; m.poly(P[::s],s_,'canvas'); m.poly(P[::-s],mul(s_,.8),'canvas'); m.ball((s*4.1,3.5,.1),(.42,.5,.4),BRASS,8,5); m.tube([(s*4.1,3.4,.2),(s*4.4,2.3,.3)],.09,ROPE,5)
        for z in(-.4,-.8-D_): m.cyl((s*7.3,-.3,z),(-s*1.5,H_*1.19,z),.26,WOOD,n=7)
        for z in(-1.5,-6.3,-11): m.tube([(s*5.2,4.0,z),(s*8.0,.05,z)],.07,ROPE,4); m.cyl((s*8.0,-.2,z),(s*8.25,.7,z),.12,BARK,n=5)
    m.cyl((0,H_-.05,.5),(0,H_-.05,-1.6-D_),.24,WOOD,n=7); m.cyl((0,H_*1.0,-.9-D_),(0,H_+4.6,-.9-D_),.12,WOOD,n=5); m.slab([(0,H_+2.8),(3.0,H_+3.6),(0,H_+4.5)],-.95-D_,-.85-D_,[SKY,GOLD,RED,GOLD][v])
    soft(m,(0,H_+.3,-5.2),(4.2,.8,3.6),TAN,'planks',.2,12,5)
    with m.at(T(0,H_+.6,-5.2)@S(1.15)): thing(m,k)
    F.porch(m,mix(s_,WHITE,.3),CREAM,c,d=1.0); F.frame(m,0,CREAM); s=F.board(m,(0,7.0,.75),6.4,1.6,PALE,mul(c,.8))
    with m.at(T(-6.0,0,1.2)@S(.6)): thing(m,'lamp')
    return dict(w=14.4,d=12.4,sign=s,door=dr,trim=CREAM)
def van_shop(m,v,k):
    c,p,dr=[(hexc('3f8fd8'),RED,RED),(hexc('e2574a'),GOLD,GREEN),(hexc('4fae96'),ROSE,VIOLET),(hexc('9a6fce'),GOLD,SKY)][v]; L=15.0
    with m.at(T(0,0,-5.2)):
        soft(m,(0,5.6,0),(L,8.6,8.6),CREAM,e=.3,n=28,k=14); soft(m,(0,3.1,0),(L+.2,3.8,8.85),c,e=.22,n=28,k=10); soft(m,(0,5.05,0),(L+.3,.45,8.95),WHITE,e=.2,n=24,k=4)
        soft(m,(0,10.1,-.3),(10.4,1.1,6.6),mul(CREAM,.95),e=.3)
        for x in range(5): m.box((-3.8+x*1.9,11.2,2.6),(1.9,1.9,.14),[p,CREAM][x%2],'canvas'); m.box((-3.8+x*1.9,11.2,-3.2),(1.9,1.9,.14),[p,CREAM][x%2],'canvas')
        for s in(-1,1): m.box((s*4.7,11.2,-.3),(.14,1.9,5.9),p,'canvas')
        with m.at(T(0,12.2,-.3)): soft(m,(0,.35,0),(10.8,1.0,7.0),c,e=.3)
        with m.at(T(0,13.0,-.2)@S(1.1)): thing(m,k)
        for x in(-5.0,5.0):
            m.cyl((x,1.7,3.9),(x,1.7,4.75),1.75,INKY,n=22,capcol=mul(INKY,1.3)); m.cyl((x,1.7,4.75),(x,1.7,4.9),1.05,STEEL,n=18); m.ball((x,1.7,4.95),(.4,.4,.2),BRASS,9,5); m.ring((x,1.95,4.3),2.05,.24,mul(c,.8),20,5,'z',(-95,95)); m.cyl((x,1.7,-4.6),(x,1.7,-3.6),1.75,INKY,n=16)
            soft(m,(x,7.2,4.25),(3.9,2.5,.35),CREAM,e=.25,n=16,k=6); soft(m,(x,7.2,4.4),(3.3,1.95,.25),hexc('a8e4f4'),e=.25,n=16,k=6); [m.slab([(x+s*1.6,8.1),(x+s*.4,8.1),(x+s*1.45,6.5)][::-s],4.5,4.56,p) for s in(-1,1)]
        for s in(-1,1): soft(m,(s*L/2-s*.05,6.9,0),(.5,2.7,6.2),hexc('a8e4f4'),e=.3,n=14,k=6)
        for z in(-2.6,2.6): m.ball((L/2+.02,3.5,z),(.35,.85,.85),hexc('ffe493'),12,7); m.ring((L/2+.05,3.5,z),.85,.15,STEEL,14,5,'x'); m.ball((-L/2-.02,3.5,z),(.25,.5,.5),RED,8,5)
        for s in(-1,1): soft(m,(s*(L/2+.15),1.7,0),(.7,.9,8.4),STEEL,e=.3,n=12,k=6)
        m.star((L/2+.0,0),.01,0,GOLD)
    for i in range(5):         # an awning over the way in
        x=-3.4+i*1.7; q=[(x-.85,6.0,1.6),(x+.85,6.0,1.6),(x+.85,6.6,-.9),(x-.85,6.6,-.9)]; m.poly(q,[p,CREAM][i%2],'canvas'); m.poly(q[::-1],mul([p,CREAM][i%2],.75)); m.cyl((x,5.98,1.52),(x,5.98,1.62),.85,[p,CREAM][i%2],n=12)
    m.box((0,2.9,-.6),(4.6,5.8,.7),mul(CREAM,.96)); F.frame(m,0,CREAM); s=F.board(m,(0,7.75,.05),6.0,1.7,PALE,mul(c,.8))
    m.tube([(-2.4,5.9,1.4),(-2.6,0,1.9)],.1,STEEL,5) if 0 else None
    with m.at(T(6.7,0,1.9)@RY(-24)): m.box((0,1.0,0),(1.9,.2,1.6),p,'canvas'); m.box((0,1.9,-.8),(1.9,1.7,.16),p,'canvas'); [m.cyl((a,0,b),(a,1.0,b),.08,WOOD,n=4) for a in(-.8,.8) for b in(-.7,.7)]
    return dict(w=15.2,d=10.4,sign=s,door=dr,trim=CREAM)
def canoe_shop(m,v,k):
    c,b,dr=[(hexc('ee8a3c'),hexc('a8693c'),GREEN),(hexc('3f7fd0'),hexc('9c5f38'),GREEN),(hexc('4fae96'),hexc('b4743c'),RED),(hexc('e2574a'),hexc('a5673a'),ROSE)][v]; w,h,d=11.8,7.6,9.2
    m.box((0,h/2,-.6-d/2),(w-.5,h,d-.5),mul(b,.7))
    for i in range(6):
        y=.65+i*1.25; q=mul(b,1.08-.07*(i%2))
        for x0,x1 in(((-w/2-.5,-1.8),(1.8,w/2+.5)) if i<4 else((-w/2-.5,w/2+.5),)): m.cyl((x0,y,-.75),(x1,y,-.75),.66,q,n=9,mat='bark',capcol=TAN)
        m.cyl((-w/2-.5,y,-.6-d),(w/2+.5,y,-.6-d),.66,q,n=7,mat='bark',capcol=TAN)
        for s in(-1,1): m.cyl((s*w/2,y+.3,-d-1.3),(s*w/2,y+.3,0),.66,mul(q,.96),n=8,mat='bark',capcol=TAN)
    m.box((0,h+.2,-.6-d/2),(w+.6,.6,d+.6),mul(BARK,.9),'planks')
    with m.at(T(0,h+.5,-.6-d/2)): hull(m,21.0,5.9,5.0,c,CREAM,True); [m.tube([(x,4.95*math.cos(t)*(1-abs(x/10.5)**3.2)**.5-2.1*abs(x/10.5)**3+.12,5.85*(1-abs(x/10.5)**2.4)**.6*math.sin(t)) for t in [-1.5+3*i/8 for i in range(9)]],.2,mix(c,WHITE,.6),5) for x in(-5.6,5.6)]
    with m.at(T(0,h+5.3,-.6-d/2)@S(1.15)): thing(m,k)
    for s in(-1,1):
        with m.at(T(s*5.4,0,.35)@RZ(-s*13)@RX(-3)): paddle(m,13.5,[mix(c,WHITE,.35),GOLD][s>0])
    for x in(-4.0,4.0): F.window(m,x,3.4,CREAM,1.7,1.7,z=-.2)
    F.porch(m,mul(b,1.1),CREAM,c,d=1.2); F.frame(m,0,CREAM); s=F.board(m,(0,7.0,.75),6.9,1.65,PALE,mul(c,.8))
    m.ring((-4.4,6.0,.0),.01,.01,CREAM,4,3) if 0 else None; barrel(m,(6.6,0,-.2),.85,1.9)
    return dict(w=14.0,d=10.8,sign=s,door=dr,trim=CREAM)
def pack_shop(m,v,k):
    c,b,dr=[(hexc('f0b43a'),RED,RED),(hexc('7fae48'),SKY,SKY),(hexc('3f7fc8'),hexc('f0b43a'),RED),(hexc('d8504a'),hexc('6fbf9a'),GREEN)][v]; L=hexc('9c6238')
    with m.at(T(0,0,-5.8)):
        soft(m,(0,6.9,0),(12.4,14.2,9.4),c,'canvas',.45,30,16); soft(m,(0,11.6,.5),(13.0,6.0,10.0),mul(c,.84),'canvas',.5,30,12); soft(m,(0,9.35,.6),(12.9,.7,10.1),mul(L,1.0),e=.4,n=26,k=4)
        for s in(-1,1):
            soft(m,(s*6.3,3.6,.4),(3.4,6.4,5.4),mul(c,.93),'canvas',.5,18,10); soft(m,(s*6.35,6.3,.45),(3.6,1.5,5.7),mul(c,.8),'canvas',.5,18,6)
            m.box((s*3.7,8.6,5.25),(1.0,6.2,.25),L); m.box((s*3.7,7.6,5.45),(1.7,1.5,.25),BRASS); m.box((s*3.7,7.6,5.6),(.9,.75,.2),L)
            m.tube([(s*4.0,13.8,-3.6),(s*5.0,10.5,-5.6),(s*4.6,4,-5.7),(s*4,1.2,-4.2)],.75,L,8)
        m.lathe([(1.1,3.4),(1.15,8.3),(.7,8.9),(.7,9.4),(0,9.5)],hexc('5fb8e8'),12) if 0 else None
        m.cyl((-7.4,15.2,0),(7.4,15.2,0),2.0,b,n=20,mat='canvas',capcol=CREAM)
        for s in(-1,1): [m.ring((s*7.42,15.2,0),r,.13,mul(b,.75),18,4,'x') for r in(.5,1.05,1.6)]; m.ring((s*4.0,15.2,0),2.06,.3,L,18,5,'x')
        with m.at(T(0,17.1,0)@S(1.1)): thing(m,k)
        for s in(-1,1): soft(m,(s*4.6,3.2,4.75),(2.6,3.4,.8),mul(c,1.12),'canvas',.45,14,8); m.ball((s*4.6,4.0,5.2),(.3,.3,.15),BRASS,7,4)
        for z in(-1.4,1.6): m.lathe([(0,0)],c,4) if 0 else None
        with m.at(T(7.2,5.0,.6)): m.lathe([(1.0,0),(1.05,3.2),(.7,3.8),(.65,4.3),(.8,4.35),(.8,5.0),(0,5.1)],lambda i,j:RED if i>2 else hexc('8fd8f0'),12)
    F.porch(m,mul(c,1.08),CREAM,b,d=2.4); F.frame(m,0,CREAM); s=F.board(m,(0,7.0,.75),6.6,1.65,PALE,mul(L,.9))
    return dict(w=14.4,d=11.2,sign=s,door=dr,trim=CREAM)
def lantern_shop(m,v,k):
    c,dr=[(hexc('3f9f97'),SKY),(hexc('d8453a'),ROSE),(hexc('eab23a'),VIOLET),(hexc('6f9f3a'),SKY)][v]; GL=hexc('ffe08a')
    with m.at(T(0,0,-6.4)):
        m.lathe([(6.6,-.4),(6.9,.4),(6.9,1.2),(6.2,1.9),(5.4,2.3)],c,28); m.lathe([(6.95,.55),(7.05,.8),(6.95,1.05)],BRASS,28)
        m.lathe([(5.3,2.2),(5.75,4.6),(5.8,6.6),(5.5,8.6),(5.0,9.9)],lambda i,j:mix(GL,WHITE,.35 if j%7 in(0,1) else .0) if i<2 else mix(GL,FALL[1],.12+.1*(i-2)),28)
        for a in range(0,360,45):
            t=math.radians(a+22.5); m.tube([(5.6*math.sin(t),2.0,5.6*math.cos(t)),(6.05*math.sin(t),5.6,6.05*math.cos(t)),(5.3*math.sin(t),10.0,5.3*math.cos(t))],.2,mul(STEEL,.9),6)
        for y,r in((4.2,5.95),(8.0,5.85)): m.ring((0,y,0),r,.16,mul(STEEL,.9),28,5)
        for a in(-46,46):       # the flame shows through on both sides
            with m.at(RY(a)@T(0,5.6,5.72)): m.ball((0,.1,0),(1.0,1.9,.22),FALL[0],12,8); m.ball((0,-.25,.12),(.62,1.25,.2),hexc('fff2a8'),10,7)
        m.lathe([(5.2,9.7),(7.0,9.9),(7.1,10.4),(5.6,11.6),(3.4,13.3),(3.1,13.6)],c,28,mat='plain'); m.lathe([(2.7,13.4),(2.7,15.0),(3.4,15.0),(3.4,15.6),(0,16.2)],mul(c,.8),20); [m.box((2.72*math.sin(a*.785),14.2,2.72*math.cos(a*.785)),(.5,.9,.5),INKY) for a in range(8)]
        m.ring((0,10.6,0),7.4,.24,STEEL,26,6,'z',(-88,88)); [m.ball((s*7.3,10.4,0),.55,BRASS,8,5) for s in(-1,1)]; m.ring((0,18.0,0),.55,.3,mul(c,.8),12,5,'x') if 0 else None
        with m.at(T(0,15.9,0)@S(.62)): thing(m,k)
    F.porch(m,mul(c,1.05),BRASS,c,d=3.0); F.frame(m,0,CREAM); s=F.board(m,(0,6.95,.75),6.6,1.65,PALE,mul(c,.75))
    m.cyl((5.6,0,.2),(5.6,1.5,.2),.7,BARK,n=9,capcol=TAN)
    with m.at(T(5.6,1.5,.2)@S(.62)): thing(m,'candle')
    return dict(w=14.0,d=13.2,sign=s,door=dr,trim=CREAM)
def mug_shop(m,v,k):
    c,z_,dr=[(hexc('dc4f48'),CREAM,ROSE),(hexc('4a86d0'),CREAM,GREEN),(hexc('f0924a'),hexc('fff0c0'),ROSE),(hexc('9a6fce'),hexc('ffd98a'),GREEN)][v]
    with m.at(T(-.6,0,-6.3)):
        m.lathe([(5.2,-.4),(5.7,.5),(5.9,2),(6.0,6),(6.1,11.4),(6.25,11.8),(5.9,12.1),(5.5,11.9),(5.45,10.8)],c,32); m.lathe([(5.5,10.9),(4.8,11.2),(0,11.3)],CHOC,26); m.lathe([(4.9,11.25),(4.2,11.5),(2.8,11.4)],hexc('c79a6c'),22)
        for i in range(16):      # a knitted band
            a=math.radians(i*22.5+11.25); y=8.9 if i%2 else 9.9; b=math.radians(i*22.5+33.75); m.tube([(6.1*math.sin(a),y,6.1*math.cos(a)),(6.1*math.sin(b),18.8-y,6.1*math.cos(b))],.3,z_,6)
        for y in(8.3,10.6): m.ring((0,y,0),6.07,.18,z_,30,5)
        m.ring((6.4,6.2,0),3.3,.95,mul(c,.93),20,9,'z',(-8,188))
        for x,y,z,s,a in((-2.6,12.0,1.6,3.2,14),(1.9,12.2,2.2,3.0,-10),(2.4,11.9,-2.0,3.3,24),(-1.9,11.9,-2.6,3.1,-20)):
            with m.at(T(x,y,z)@RY(a)@RZ(a*.5)): soft(m,(0,.2,0),(s,s*.86,s),PUFF,e=.52,n=16,k=9)
        with m.at(T(0,13.1,0)@S(1.1)): thing(m,k)
        for i,(x,y,r) in enumerate(((-3.4,15.6,.7),(-4.0,17.2,.95),(-3.2,19.0,1.2))): m.ball((x,y,-1.2),(r,r*.8,r),hexc('f6f2ea'),10,6)
        for a in(-52,52):
            with m.at(RY(a)@T(0,5.3,5.95)): window(m,X(),1.05,z_)
    F.porch(m,mul(c,1.06),z_,mul(c,.85),d=2.4); F.frame(m,0,CREAM); s=F.board(m,(0,6.95,.75),6.6,1.65,PALE,mul(c,.75))
    with m.at(T(-5.6,0,.3)@RY(20)): smore_=S(.62); m.push(smore_); smore(m,False); m.x=m.stack.pop()
    return dict(w=14.4,d=12.6,sign=s,door=dr,trim=CREAM)
MAKE=dict(tent=tent_shop,van=van_shop,canoe=canoe_shop,pack=pack_shop,lantern=lantern_shop,mug=mug_shop)
def tower_hq():
    """a fire lookout tower: the way in is at the bottom and the lookout is up top"""
    m=Mesh(); C=-7.4; BL,RD,WD=hexc('3f7fd0'),hexc('d8453a'),hexc('b4743c')
    m.box((0,5.0,C),(11.6,10.0,10.6),BL,'planks',vert=True); m.box((0,10.2,C),(12.8,.6,11.8),WD,'planks'); [m.box((a*5.8,5,C+b*5.3),(.7,10.2,.7),CREAM) for a in(-1,1) for b in(-1,1)]
    for a in(-1,1):
        for b in(-1,1): m.cyl((a*7.9,-.4,C+b*7.4),(a*5.3,20.4,C+b*5.0),.72,BARK,r2=.55,n=9,mat='bark')
        for y0,y1 in((10.8,19.6),): 
            f=lambda y:(7.9-2.6*y/20.4,7.4-2.4*y/20.4); (p,q),(r,s)=f(y0),f(y1)
            for w in((((-p,y0,C+a*q),(r,y1,C+a*s))),((p,y0,C+a*q),(-r,y1,C+a*s)),((a*p,y0,C-q),(a*r,y1,C+s)),((a*p,y0,C+q),(a*r,y1,C-s))): m.cyl(w[0],w[1],.3,WD,n=6)
    m.box((0,20.6,C),(16.8,.8,15.8),WD,'planks')
    for s in(-1,1):
        m.box((s*8.1,22.6,C),(.3,.35,15.4),CREAM); m.box((0,22.6,C+s*7.6),(16.4,.35,.3),CREAM)
        for i in range(8): m.box((s*8.1,21.8,C-7.4+i*2.1),(.3,1.8,.3),CREAM); m.box((-8.0+i*2.28,21.8,C+s*7.6),(.3,1.8,.3),CREAM)
    m.box((0,23.9,C),(11.0,6.2,10.0),hexc('f6d273'),'planks',vert=True)
    for yaw,dist,wide in((0,5.05,1),(180,5.05,1),(90,5.55,.9),(-90,5.55,.9)):
        with m.at(T(0,24.6,C)@RY(yaw)): m.box((0,0,dist),(8.4*wide,3.2,.14),hexc('aee6f4')); [m.box((x*wide,0,dist+.1),(.3,3.4,.2),CREAM) for x in(-4.2,-1.4,1.4,4.2)]; [m.box((0,y,dist+.1),(8.7*wide,.3,.24),CREAM) for y in(-1.7,1.7)]
    a=7.6; top=(0,33.6,C); B=[(-a,26.8,C+a),(a,26.8,C+a),(a,26.8,C-a),(-a,26.8,C-a)]
    for i in range(4): m.poly([B[i],B[(i+1)%4],top],mul(RD,(1,.9,.82,.92)[i]),'shingle')
    m.poly(B[::-1],mul(RD,.55)); m.cyl((0,33.0,C),(0,39.0,C),.2,WOOD,n=6); m.slab([(0,36.2),(4.4,37.5),(0,38.8)],C-.06,C+.06,GOLD); m.ball((0,39.0,C),.45,BRASS,8,5)
    for y in range(11): m.box((-6.9+.17*y+.0,10.6+y*.95,C-1.0),(.25,.25,2.4),WD) # rungs up the side
    m.cyl((5.2,21.0,C+6.2),(5.2,23.4,C+6.2),.2,BARK,n=6)
    with m.at(T(5.2,23.6,C+6.2)@RX(-12)): m.cyl((0,0,-1.5),(0,0,1.7),.42,BRASS,r2=.6,n=11,capcol=hexc('9fe0f4'))
    hqfront(m,hexc('f4e6c4'),RD,BARK)
    for k in(-1,1):
        with m.at(T(k*6.6,0,.4)@S(.8)): thing(m,'lamp')
    return [dict(name='smore_hq',mesh=m)]+[dict(name=t,pos=at,mesh=q) for t,at,q in LEAVES]
def hut():
    """a plank hut with a canvas top. The door hangs at -2.3,.3,-.1"""
    m=Mesh(); A_=hexc('5f9a5a'); B_=mul(A_,.88); m.box((0,.15,-3.1),(7.2,.3,6.2),TAN,'planks')
    for k in(-1,1):
        m.box((k*3.0,4.7,-.3),(1.3,9.4,.5),A_,'planks',vert=True); m.cyl((k*3.55,-.2,-.2),(k*3.55,10.2,-.2),.34,BARK,n=7)
        for i in range(5): m.box((k*3.35,4.7,-.75-i*1.15),(.5,9.4,1.13),[A_,B_][i%2],'planks',vert=True)
    m.box((0,4.7,-6.0),(6.8,9.4,.5),A_,'planks',vert=True); m.box((0,9.7,-.3),(7.2,.9,.5),A_,'planks'); m.box((0,5,-5.7),(6,9.8,.2),hexc('20302a')); [m.box((k*3.05,5,-3.2),(.1,9.8,5.2),hexc('2a3d34')) for k in(-1,1)]
    a=4.5; top=(0,14.6,-3.1); B=[(-a,9.7,-3.1+a-.2),(a,9.7,-3.1+a-.2),(a,9.7,-3.1-a+.3),(-a,9.7,-3.1-a+.3)]
    for i in range(4):
        p,q=B[i],B[(i+1)%4]
        for u in range(4): f=lambda t:tuple(p[w]+(q[w]-p[w])*t for w in range(3)); m.poly([f(u/4),f((u+1)/4),top],mul([hexc('e2574a'),CREAM][u%2],(1,.92,.85,.92)[i]),'canvas')
    m.poly(B[::-1],hexc('8a3a34')); m.ball((0,14.6,-3.1),.45,BRASS,8,5)
    with m.at(T(4.3,0,.1)@S(.6)): thing(m,'lamp')
    return m,moondoor(hexc('c98a4a'),mul(BARK,.9),mat='planks')
if __name__=='__main__': build(sys.argv[1],'smore',SHOPS,MAKE,('lantern','mug','pack'),tower_hq,hut,os.path.join(os.path.dirname(os.path.abspath(__file__)),'shops_info.json'))
