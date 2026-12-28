"""The 24 shops of Pancake Pass, its coffee pot Toon HQ and the milk carton Cogs come and go by.
Fronts face +z and the doorstep is at z 0. python pancake_shops.py "<assets/neighborhoods/acorn_playground>" """
import sys,os
HERE=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,os.path.join(HERE,'..','acorn_streets')); sys.path.insert(0,HERE)
from extra import *
from pancake_names import SHOPS
OWN=('pan','chair','toast','waffle','bat','popcorn','pins','bear','heart','milk','coins','pillow')
SYRUP,PANC,EDGE,BUTTER,CREME,CRUST=hexc('b85f1c'),hexc('f0b868'),hexc('ffdf9e'),hexc('ffe27a'),hexc('fff6e6'),hexc('c07a3a')
def cake(m,c,r,h,seed=0,n=30,top=True):
    """one fat pancake, a little uneven"""
    q=random.Random(seed); a,b=q.uniform(0,6),q.uniform(.012,.03)
    with m.at(T(*c)@RY(seed*47)@S(1,1,q.uniform(.95,1.0))):
        m.lathe([(r*.86,0),(r*.97,h*.16),(r,h*.45),(r*.98,h*.72),(r*.9,h*.96)],lambda i,j:[mul(PANC,.86),EDGE,EDGE,PANC][i],n)
        m.lathe([(r*.9,h*.96),(r*.6,h*1.03),(0,h*1.05)],mul(PANC,1.0),n,mat='cake')
def drips(m,c,r,h,seed,skip=26,n=9,w=.62):
    """syrup on top of something round, running down its sides"""
    q=random.Random(seed); x,y,z=c
    with m.at(T(x,y,z)):
        m.lathe([(r*.98,-.1),(r*1.0,.2),(r*.9,.42),(0,.5)],lambda i,j:mul(SYRUP,1.15 if (j+i)%6==0 else 1),28)
        for i in range(n):
            a=skip+(360-2*skip)*(i+.5)/n+q.uniform(-6,6); t=math.radians(a); l=h*q.uniform(.45,1); e=w*q.uniform(.8,1.25); P=[(r*.92*math.sin(t),.2,r*.92*math.cos(t)),(r*1.04*math.sin(t),-l*.35,r*1.04*math.cos(t)),(r*1.05*math.sin(t),-l,r*1.05*math.cos(t))]
            m.tube(P,[e,e*.92,e*.8],SYRUP,8); m.ball(P[2],(e*1.05,e*1.25,e*1.05),SYRUP,9,6); m.ball((P[1][0]*1.05,P[1][1],P[1][2]*1.05),(e*.3,e*.9,e*.3),hexc('f0b060'),6,4)
def pat(m,c,s=1.0,yaw=12):
    with m.at(T(*c)@RY(yaw)): soft(m,(0,.55*s,0),(2.9*s,1.1*s,2.5*s),BUTTER,e=.25,n=16,k=8)
def cereal(m,x,r,c):
    with m.at(x): m.ring((0,0,0),r*.62,r*.36,lambda i,j:c if (i*3+j)%5 else mul(c,1.2),14,7)
def toast(m,s=1.0,c=hexc('e3a85c')):
    o=[(-1.3,0),(1.3,0),(1.3,1.7),(1.65,2.1),(1.6,2.75),(1.1,3.1),(-1.1,3.1),(-1.6,2.75),(-1.65,2.1),(-1.3,1.7)]
    with m.at(S(s)): m.slab(o,-.3,.3,mul(c,.8)); m.slab([(x*.86,.18+y*.88) for x,y in o],-.34,.34,hexc('ffe0a0'),mat='cake')
def thing(m,k):
    if k not in OWN: return DS.thing(m,k)
    if k=='pan':
        with m.at(T(0,1.0,0)@RX(24)): m.lathe([(1.4,0),(1.75,.5),(1.6,.5),(1.4,.15),(0,.15)],INKY,18); m.box((0,.4,2.6),(.36,.26,2.2),WOOD); m.ball((0,.4,3.7),(.26,.2,.3),WOOD,7,4)
        with m.at(T(.2,2.9,-.4)@RX(-24)@RZ(14)): cake(m,(0,0,0),1.35,.42,3,18)
    elif k=='chair': soft(m,(0,.9,0),(3.0,1.0,2.6),ROSE,'canvas',.45,16,8); soft(m,(0,2.2,-1.0),(3.0,3.0,.9),ROSE,'canvas',.5,16,8); [soft(m,(s*1.45,1.3,.1),(.8,1.6,2.6),mul(ROSE,.88),'canvas',.5,14,8) for s in(-1,1)]; [m.cyl((s*1.1,0,z),(s*1.1,.5,z),.14,WOOD,n=6) for s in(-1,1) for z in(-.9,.9)]; m.ball((0,1.45,.1),(.9,.25,.8),hexc('fffbe8'),12,5); m.ball((0,1.65,.1),(.42,.25,.42),GOLD,10,6)
    elif k=='toast': toast(m,1.1); eyes(m,(0,2.0,.42),.62,1.1); smile(m,(0,1.45,.42),.8,.7); pat(m,(0,3.35,0),.4)
    elif k=='waffle':
        with m.at(T(0,1.75,0)@RX(-8)): m.cyl((0,0,-.3),(0,0,.3),1.75,CRUST,n=22,capcol=hexc('eab061')); [m.box((x,0,.34),(.17,2*math.sqrt(3.0-x*x),.2),mul(CRUST,1.1)) for x in(-1.15,-.4,.4,1.15)]; [m.box((0,x,.34),(2*math.sqrt(3.0-x*x),.17,.2),mul(CRUST,1.1)) for x in(-1.15,-.4,.4,1.15)]
        pat(m,(0,1.5,.6),.32,0)
    elif k=='bat':
        for s in(-1,1):
            with m.at(T(s*.9,.1,-.05*s)@RZ(s*28)): m.lathe([(.26,0),(.2,.2),(.16,1.2),(.4,2.6),(.44,3.4),(.25,3.65),(0,3.7)],[hexc('d9a35c'),hexc('b4743c')][s>0],10)
        m.ball((0,.6,.6),.6,WHITE,12,8); [m.ring((s*.28,.6,.62),.42,.05,RED,12,4,'x') for s in(-1,1)]
    elif k=='popcorn':
        m.lathe([(.9,0),(1.35,2.2),(1.2,2.2),(0,2.0)],lambda i,j:RED if i==0 and j%2 else WHITE,14); q=random.Random(2); [m.ball((1.05*math.sin(i*1.9)*(i%5+1)/5,2.35+.6*(1-(i%5+1)/5)+q.uniform(0,.15),1.05*math.cos(i*1.9)*(i%5+1)/5),q.uniform(.34,.46),[CREME,hexc('ffe9a8')][i%2],7,5) for i in range(15)]
    elif k=='pins':
        for x,z in((-.9,-.2),(.9,-.2),(0,.4)):
            with m.at(T(x,0,z)): m.lathe([(.32,0),(.52,.8),(.42,1.6),(.2,2.2),(.3,2.7),(.2,3.0),(0,3.08)],WHITE,11); m.lathe([(.27,2.0),(.24,2.15),(.24,2.3)],RED,11)
        m.ball((1.5,.55,1.0),.55,PLUM,11,7)
    elif k=='bear': 
        c=hexc('b5763c'); m.ball((0,1.15,0),(1.15,1.2,1.0),c,13,8); m.ball((0,1.05,.5),(.75,.8,.6),hexc('eccb94'),11,6); m.ball((0,2.75,.1),(.95,.85,.85),c,13,8); [m.ball((s*.72,3.4,0),(.34,.34,.22),c,8,5) for s in(-1,1)]; m.ball((0,2.5,.85),(.45,.34,.3),hexc('eccb94'),9,5); m.ball((0,2.65,1.12),(.18,.13,.1),INKY,6,4); eyes(m,(0,2.95,.85),.55,1.1); [m.ball((s*1.05,1.5,.35),(.35,.7,.4),c,8,5) for s in(-1,1)]; [m.ball((s*.6,.2,.75),(.45,.3,.6),c,8,4) for s in(-1,1)]
    elif k=='heart': [m.ball((s*.68,2.35,0),(.95,.95,.55),RED,13,8) for s in(-1,1)]; m.cyl((0,2.1,0),(0,.3,0),1.42,RED,r2=.05,n=13) if 0 else m.slab([(0,.35),(1.52,2.0),(.8,2.3),(-.8,2.3),(-1.52,2.0)],-.42,.42,RED,mul(RED,.85)); eyes(m,(0,2.3,.5),.6,1.1); smile(m,(0,1.7,.45),.7,.7)
    elif k=='milk': m.lathe([(.95,0),(1.0,1.9),(.55,2.7),(.52,3.3),(.68,3.35),(.68,3.6),(0,3.65)],lambda i,j:SKY if i>3 else WHITE,14); m.ball((0,1.2,.92),(.55,.55,.14),INKY,9,5); m.ball((.55,1.8,.75),(.28,.3,.14),INKY,7,4); m.ball((-.6,.6,.75),(.25,.25,.14),INKY,7,4)
    elif k=='coins':
        for x,z,n in((-.85,0,4),(.85,-.1,6),(0,.7,2)): [m.cyl((x+.05*(i%2),i*.3,z),(x+.05*(i%2),i*.3+.27,z),.75,GOLD if i%2 else hexc('ffe58a'),n=13) for i in range(n)]
        with m.at(T(0,2.9,0)@RZ(8)): m.cyl((0,0,-.12),(0,0,.12),.8,GOLD,n=16); m.star((0,0),.5,.12,hexc('fff2b0'),th=.1)
    elif k=='pillow': soft(m,(0,.8,0),(3.6,1.5,2.5),GOLD,'canvas',.62); soft(m,(.1,2.0,-.1),(3.2,1.3,2.2),CREME,'canvas',.62); m.ball((0,2.75,-.1),(.6,.3,.5),FALL[1],10,5)
def goods(k,m,c,r,i):
    q=i%3
    if k not in OWN: return DS.goods(k,m,c,r,i)
    with m.at(T(*c)@RY(i*37)):
        col=[RED,SKY,GREEN,GOLD,VIOLET,ORANGE][i%6]
        if q==0:
            with m.at(S(r*.36)): thing(m,k)
        elif k in('pan','waffle'): [m.cyl((0,j*.2*r,0),(0,(j*.2+.17)*r,0),.5*r,[PANC,CRUST][j%2],n=9) for j in range(4)]
        elif k in('chair','pillow'): soft(m,(0,.32*r,0),(1.2*r,.62*r,.8*r),col,'canvas',.6,8,5)
        elif k in('milk','popcorn'): m.cyl((0,0,0),(0,.75*r,0),.3*r,[WHITE,hexc('ffd0dc'),hexc('c99a6a')][i%3],r2=.36*r,n=9); m.ball((0,.8*r,0),(.36*r,.16*r,.36*r),col,7,4)
        elif k in('heart','coins'): m.box((0,.3*r,0),(1.0*r,.6*r,.7*r),col); m.box((0,.66*r,0),(1.06*r,.14*r,.76*r),CREAM)
        elif k=='toast': jar(m,(0,0,0),r*.48,[hexc('c8452c'),hexc('7a4a9c'),hexc('ffb52a')][i%3],col)
        else: m.ball((0,.4*r,0),.4*r,lambda a,b:col if b//2%2 else WHITE,8,6)
# --- shapes ----------------------------------------------------------------------
def stack_shop(m,v,k):
    dr,rf,tr=[(ROSE,RED,CREAM),(RED,SKY,CREAM),(VIOLET,GREEN,CREAM),(GREEN,VIOLET,CREAM)][v]; h=2.25
    with m.at(T(0,0,-7.5)):
        for i in range(6): cake(m,(.35*math.sin(i*2.3+v),-.3+i*h,.2*math.cos(i*1.7+v)),6.9-.18*i,h*1.02,i+v*7,32)
        drips(m,(0,-.3+6*h,0),5.7,7.2,v+2,30,10,.72)
        pat(m,(0,13.6,0),1.35,14+v*20)
        with m.at(T(0,14.9,0)@S(1.15)): thing(m,k)
        for a in(-54,54):
            with m.at(RY(a)@T(0,5.0,6.75)): window(m,X(),1.15,CREAM)
        for i in range(3): m.ball((3.9*math.sin(i*1.1+2.4),13.9,3.9*math.cos(i*1.1+2.4)),.72,[RED,hexc('5a6fc8'),RED][i],10,6)
    F.porch(m,PANC,tr,rf,d=3.2); F.frame(m,0,tr); s=F.board(m,(0,6.95,.75),6.6,1.65,PALE,mul(rf,.8))
    return dict(w=14.0,d=14.4,sign=s,door=dr,trim=tr)
def syrup_shop(m,v,k):
    cap,dr,body=[(hexc('f2c14a'),SKY,hexc('c4681e')),(SKY,ROSE,hexc('b4551a')),(hexc('5f9a45'),VIOLET,hexc('cc7424')),(RED,GREEN,hexc('b85f1c'))][v]
    with m.at(T(0,0,-6.2)):
        lit=lambda i,j:mix(body,hexc('ffc766'),.42 if j%14 in(3,4) else .0)
        m.lathe([(5.2,-.4),(6.0,.6),(6.35,3.0),(6.3,6.0),(5.6,8.6),(4.2,10.8),(2.6,12.2),(2.0,13.4),(2.05,14.6)],lit,28,sq=(1,.94)); m.lathe([(2.4,14.4),(2.55,14.6),(2.55,16.4),(2.2,16.9),(0,17.0)],lambda i,j:mul(cap,1 if j%2 else .9),20); m.ring((0,14.3,0),2.3,.28,CREAM,18,6)
        for s in(-1,1): m.tube([(s*2.2,13.0,0),(s*3.9,13.3,0),(s*4.5,12.0,0),(s*3.7,10.9,0)],.42,body,8)
        with m.at(T(0,17.0,0)@S(1.1)): thing(m,k)
        m.lathe([(6.42,2.4),(6.42,6.6),(6.05,7.6)],CREAM,28,sq=(1,.94),arc=(24,156)); m.lathe([(6.42,2.4),(6.42,6.6),(6.05,7.6)],CREAM,28,sq=(1,.94),arc=(204,336))
        for a in(-78,78):
            with m.at(RY(a)@T(0,4.9,6.42)): c=FALL[2]; [m.poly([(0,0,.12),(math.sin(math.radians(t-16))*.8,math.cos(math.radians(t-16))*.8,.1),(math.sin(math.radians(t))*2.0,math.cos(math.radians(t))*2.0,.1),(math.sin(math.radians(t+16))*.8,math.cos(math.radians(t+16))*.8,.1)][::-1],c,flat=True) for t in(0,58,-58,112,-112)]; m.box((0,-1.3,.12),(.2,1.6,.1),mul(c,.8))
        q=random.Random(v); [m.ball((5.9*math.sin(a),.3,5.9*math.cos(a)),(1.1,.4,.9),body,10,5) for a in(2.2,3.4,4.3)]
        m.tube([(-1.6,14.2,1.9),(-2.3,12.2,3.0),(-3.2,9.6,4.6)],[.42,.5,.6],mul(body,1.18),8); m.ball((-3.2,9.3,4.7),(.7,.95,.6),mul(body,1.18),10,6)
    F.porch(m,CREAM,CREAM,cap,d=2.6); F.frame(m,0,CREAM); s=F.board(m,(0,6.95,.75),6.7,1.65,PALE,mul(body,.85))
    return dict(w=13.0,d=12.2,sign=s,door=dr,trim=CREAM)
def toaster_shop(m,v,k):
    c,b,dr=[(hexc('f07f52'),CREAM,ROSE),(hexc('f2c23f'),RED,RED),(hexc('4fae9f'),CREAM,RED),(hexc('8f7fd8'),hexc('ffd98a'),SKY)][v]
    with m.at(T(0,0,-5.6)):
        soft(m,(0,5.5,0),(14.4,10.2,9.4),c,e=.36,n=32,k=16); soft(m,(0,1.0,0),(14.9,1.5,9.9),INKY,e=.25,n=26,k=6); soft(m,(0,3.0,0),(14.75,.8,9.75),STEEL,e=.3,n=28,k=5)
        for z in(-1.9,1.5): soft(m,(0,10.35,z),(11.2,.7,2.0),INKY,e=.25,n=18,k=5)
        for z,y,a in((1.5,10.0,3),(-1.9,11.0,-4)):
            for x in(-2.75,2.75):
                with m.at(T(x,y,z)@RZ(a*(1 if x>0 else -1))@S(1.62,1.62,2.0)): toast(m,1.0,hexc('e3a85c') if (x>0)==(z>0) else hexc('d8964a'))
        with m.at(T(7.3,0,0)): m.box((0,6.0,0),(.35,5.4,.9),INKY); soft(m,(.75,7.4,0),(1.6,.9,2.4),b,e=.45,n=14,k=8)
        for x in(-4.9,4.9): m.cyl((x,7.2,4.45),(x,7.2,4.95),1.25,STEEL,n=20); m.cyl((x,7.2,4.95),(x,7.2,5.1),.95,hexc('ffe493'),n=18); m.box((x,7.65,5.15),(.2,.9,.1),INKY); [m.ball((x+1.65*math.sin(t),7.2+1.65*math.cos(t),4.62),.13,b,6,4) for t in(-1.8,-1.1,-.4,.4,1.1,1.8)]
        for x in(-4.9,4.9): soft(m,(x,4.4,4.7),(2.6,1.0,.4),b,e=.4,n=12,k=6)
        for x in(-5.4,5.4):
            for z in(-3.4,3.4): m.cyl((x,-.3,z),(x,.7,z),.8,INKY,n=10)
    with m.at(T(0,10.6,-2.2)@S(1.0)): thing(m,k)
    F.porch(m,mul(c,1.08),CREAM,b if b!=CREAM else RED,d=1.6); F.frame(m,0,CREAM); s=F.board(m,(0,7.0,.75),6.6,1.65,PALE,mul(c,.75))
    return dict(w=15.0,d=11.2,sign=s,door=dr,trim=CREAM)
def waffle_shop(m,v,k):
    dr,top,fr=[(ROSE,CREME,RED),(RED,CREME,hexc('5a6fc8')),(GREEN,hexc('ffd6e2'),RED),(ROSE,hexc('8a5636'),RED)][v]; w,h,d=12.4,9.4,9.6; W_=hexc('ffc878')
    m.box((0,h/2,-.6-d/2),(w,h,d),W_,'waffle',skip='Y')
    for a in(-1,1): 
        for z in(-.6,-.6-d): m.cyl((a*w/2,-.2,z),(a*w/2,h,z),.62,CRUST,n=10); m.ball((a*w/2,h*.0+.3,z),(.95,.6,.95),CRUST,10,5)
    m.box((0,.35,-.6-d/2),(w+.7,.9,d+.7),CRUST); R=random.Random(v+9)
    with m.at(T(0,h,-.6-d/2)):             # whipped cream, heaped up and hanging over the eaves
        soft(m,(0,.6,0),(w+2.4,2.6,d+2.4),top,e=.55,n=30,k=8)
        for i in range(26):
            a=i*2*math.pi/26; f=lambda q:math.copysign(abs(q)**.5,q); x,z=(w/2+.75)*f(math.sin(a)),(d/2+.75)*f(math.cos(a)); l=R.uniform(.9,1.9); m.ball((x,-.15-l*.25,z),(1.0,l,.8),top,9,6)
        for r,y,hh in((4.7,2.0,2.6),(3.3,3.9,2.2),(1.9,5.5,1.8)):
            m.lathe([(r*1.15,y),(r*1.22,y+hh*.4),(r*.85,y+hh*.95),(0,y+hh)],top,26,ribs=9,rib=.13)
        with m.at(T(0,7.2,0)@S(1.1)): thing(m,k)
        for i in range(5): a=i*1.2566+.5; m.ball((4.6*math.sin(a),2.9,3.9*math.cos(a)),(.85,.95,.85),fr,12,7); m.lathe([(0,0)],top,3) if 0 else m.ball((4.6*math.sin(a),3.75,3.9*math.cos(a)),(.4,.15,.4),GREEN,7,4)
        if v in(0,3): [m.cyl((R.uniform(-4,4),2.5+R.uniform(0,.2),4.2+R.uniform(0,1)),(R.uniform(-4,4),2.7,4.6+R.uniform(0,1)),.01,RED,n=3) for _ in range(0)]
    for x in(-4.2,4.2):
        with m.at(T(x,4.6,-.45)): window(m,X(),1.15,CREAM)
    F.porch(m,hexc('e8a75c'),CREAM,fr,d=1.2); F.frame(m,0,CREAM); s=F.board(m,(0,6.95,.75),6.6,1.65,PALE,mul(CRUST,.85))
    return dict(w=13.8,d=11.2,sign=s,door=dr,trim=CREAM)
def egg_shop(m,v,k):
    c,z_,dr=[(hexc('4fae9f'),CREAM,SKY),(hexc('f2b93f'),RED,SKY),(hexc('7fae48'),CREAM,GREEN),(hexc('e8789a'),CREAM,GREEN)][v]; E=hexc('fff2dc')
    with m.at(T(0,0,-6.3)):
        m.lathe([(4.9,-.4),(5.1,.4),(4.0,1.4),(4.2,2.4),(5.9,4.4),(6.6,6.6),(6.75,7.6),(6.3,7.7)],c,30)
        for i in range(15): a=math.radians(i*24+12); m.tube([(6.05*math.sin(a),4.7,6.05*math.cos(a)),(6.75*math.sin(a+.21),6.6,6.75*math.cos(a+.21)),(6.05*math.sin(a+.42),4.7,6.05*math.cos(a+.42))],.2,z_,5) if i not in(14,0) or 1 else 0
        m.ring((0,7.65,0),6.55,.32,z_,30,6)
        m.lathe([(5.9,7.0),(6.0,8.6),(5.7,10.8),(4.9,13.0)],lambda i,j:mix(E,WHITE,.5 if j%9==0 else 0),30)
        n=14                 # the top is cracked open and the yolk shows
        for i in range(n):
            a,b=2*math.pi*i/n,2*math.pi*(i+1)/n; r=4.9; h0,h1=[13.0+(1.0 if t%2 else .1) for t in(i,i+1)]; P=[(r*math.sin(a),12.95,r*math.cos(a)),(r*math.sin(b),12.95,r*math.cos(b)),((r-.25)*math.sin(b),h1,(r-.25)*math.cos(b)),((r-.25)*math.sin(a),h0,(r-.25)*math.cos(a))]; m.poly(P,E,nrm=[(p[0],.4,p[2]) for p in P]); m.poly(P[::-1],mul(E,.85))
        m.lathe([(4.75,12.9),(0,13.0)],WHITE,24); m.ball((0,13.0,0),(3.7,2.3,3.7),hexc('ffb92e'),22,10); m.ball((-1.2,14.6,1.4),(.8,.4,.6),hexc('ffe9a8'),9,5)
        with m.at(T(0,15.2,0)@S(1.05)): thing(m,k)
        for a in(-34,34):
            with m.at(RY(a)@T(0,10.0,5.8)@RX(-10)): window(m,X(),1.2,z_)
        with m.at(T(5.9,0,3.6)@RZ(-30)): m.lathe([(1.7,0),(2.2,1.2),(1.9,2.4)],E,12) if 0 else None
    m.lathe([(0,0)],E,3) if 0 else None
    F.porch(m,mul(c,1.08),z_,c,d=2.4); F.frame(m,0,CREAM); s=F.board(m,(0,6.95,.75),6.6,1.65,PALE,mul(c,.75))
    with m.at(T(-5.7,0,.2)@RZ(14)): m.lathe([(0,0),(.9,.25),(1.25,1.0),(1.15,1.7),(1.0,1.5),(.9,1.9),(.75,1.5),(0,1.0)],E,13)
    return dict(w=13.8,d=13.0,sign=s,door=dr,trim=CREAM)
def bowl_shop(m,v,k):
    c,z_,dr=[(hexc('3fa6a0'),CREAM,ROSE),(hexc('f2b93f'),CREAM,RED),(hexc('e8703f'),hexc('ffe9b0'),ROSE),(hexc('4a86d0'),CREAM,SKY)][v]; COL=[RED,FALL[1],GREEN,VIOLET,ROSE,SKY]; q=random.Random(v+3)
    with m.at(T(0,0,-7.0)):
        m.lathe([(4.6,-.4),(4.8,.4),(4.3,1.0),(5.4,2.6),(6.8,5.4),(7.5,8.4),(7.75,10.4),(7.5,10.8),(7.1,10.5),(6.9,9.6)],c,34)
        for y,r in((8.6,7.62),(9.5,7.72)): m.ring((0,y,0),r,.2,z_,34,5)
        for i in range(12): a=math.radians(i*30+15); m.ball((6.65*math.sin(a),4.9,6.65*math.cos(a)),(.75,.75,.75),z_,10,6)
        m.lathe([(7.0,9.7),(5,9.95),(0,10.0)],hexc('fffaf0'),28)
        for i in range(30):
            a=i*2.4; r=6.1*math.sqrt((i+.5)/30); y=10.15+.9*(1-r/6.1)+q.uniform(0,.3); cereal(m,T(r*math.sin(a),y,r*math.cos(a))@RY(a*50)@RX(q.uniform(-40,40)),q.uniform(1.15,1.5),COL[i%6])
        with m.at(T(3.8,10.4,-2.2)@RZ(-34)@RX(-8)): m.cyl((0,-2,0),(0,8.4,0),.42,STEEL,r2=.55,n=9); m.ball((0,9.4,0),(1.0,1.5,.35),STEEL,12,7)
        with m.at(T(-.4,11.4,.6)@S(1.15)): thing(m,k)
        for a in(-50,50):
            with m.at(RY(a)@T(0,6.4,7.15)@RX(14)): window(m,X(),1.1,z_)
    F.porch(m,mul(c,1.08),z_,mul(c,.85),d=3.6); F.frame(m,0,CREAM); s=F.board(m,(0,6.95,.75),6.6,1.65,PALE,mul(c,.75))
    cereal(m,T(5.6,.5,.0)@RX(16),1.3,COL[v+1]); cereal(m,T(-5.5,.5,-.3)@RX(-12)@RY(30),1.2,COL[v+2])
    return dict(w=15.4,d=14.4,sign=s,door=dr,trim=CREAM)
MAKE=dict(stack=stack_shop,syrup=syrup_shop,toaster=toaster_shop,waffle=waffle_shop,egg=egg_shop,bowl=bowl_shop)
def pot_hq():
    """a big blue enamel coffee pot"""
    m=Mesh(); C=-9.4; B_,G,W_=hexc('3f7fd0'),hexc('f6c944'),hexc('f7f3e6'); prof=[(8.6,-.4),(9.0,.8),(8.9,2.4),(8.2,8),(7.2,14),(6.3,18.6),(6.1,19.6)]
    with m.at(T(0,0,C)):
        m.lathe(prof,lambda i,j:mix(B_,WHITE,.18 if j%16 in(4,5) else 0),32); m.lathe([(9.05,.4),(9.3,1.2),(9.0,2.0)],G,32); m.ring((0,19.5,0),6.3,.45,G,30,7)
        q=random.Random(4)
        for i in range(60):         # enamel specks
            y=q.uniform(2.6,18); a=q.uniform(35,325); r=8.9-(y-2.4)*.158; t=math.radians(a); m.ball((r*math.sin(t),y,r*math.cos(t)),(.16,.16,.16),WHITE,5,3)
        m.lathe([(6.3,19.6),(5.6,21.2),(3.6,22.6),(1.6,23.2)],mix(B_,WHITE,.12),28); m.lathe([(1.2,23.0),(1.3,24.0),(1.0,24.2)],G,14); m.ball((0,25.2,0),(1.5,1.4,1.5),RED,14,9)
        m.tube([(-6.6,5.6,0),(-10.6,8.6,0),(-12.2,13.4,0),(-14.6,16.8,0)],[2.4,1.7,1.3,1.05],B_,14); m.ring((-14.6,16.9,0),1.05,.25,G,14,5)
        m.tube([(6.0,17.4,0),(10.0,18.0,0),(12.4,14.6,0),(12.0,9.0,0),(9.6,5.2,0),(7.6,4.6,0)],[.8,.95,1.0,.95,.85,.8],G,11)
        for i,(x,y,r) in enumerate(((-15.2,19.2,1.0),(-14.4,21.6,1.4),(-15.6,24.4,1.9))): m.ball((x,y,0),(r,r*.85,r),hexc('f6f4ee'),11,7)
        for a in(-52,52,128,-128):
            with m.at(RY(a)@T(0,9.6,8.05)@RX(-9)): window(m,X(),1.7,G)
        with m.at(T(0,16.8,6.72)@RX(-9)): m.star((0,0),1.7,0,G,th=.3)
    m.box((0,4.9,-3.2),(8.6,9.8,4.0),W_,'planks',vert=True); hqfront(m,W_,RED,G)
    for k in(-1,1):
        with m.at(T(k*7.4,0,.0)): cake(m,(0,0,0),1.7,.8,k+3,18); cake(m,(.1,.75,0),1.6,.8,k+5,18); pat(m,(0,1.5,0),.5)
    return [dict(name='pancake_hq',mesh=m)]+[dict(name=t,pos=at,mesh=q) for t,at,q in LEAVES]
def hut():
    """a carton of milk with a door in it. The door hangs at -2.3,.3,-.1"""
    m=Mesh(); A_,B_=hexc('fffaf0'),hexc('4a96dc'); m.box((0,.15,-3.1),(7.2,.3,6.2),B_)
    for k in(-1,1):
        m.box((k*3.0,5.2,-.3),(1.3,10.4,.5),A_); m.box((k*3.4,5.2,-3.2),(.45,10.4,6.2),A_); m.box((k*3.44,2.2,-3.2),(.45,2.6,6.24),B_); m.box((k*3.03,2.2,-.28),(1.32,2.6,.52),B_)
        for y,z,r in((6.4,-2.0,.95),(8.2,-4.2,.7),(5.2,-4.8,.8)): m.ball((k*3.62,y,z),(.1,r,r*1.15),INKY,11,5)
    m.box((0,5.2,-6.1),(7.0,10.4,.45),A_); m.box((0,10.0,-.3),(7.2,1.0,.5),A_); m.box((0,5,-5.8),(6,9.8,.2),hexc('22303c')); [m.box((k*3.1,5,-3.2),(.1,9.8,5.2),hexc('2b3d4c')) for k in(-1,1)]
    a,z0,z1=3.65,-.05,-6.35; P=[(-a,10.4),(a,10.4),(0,14.2)]
    m.poly([(-a,10.4,z0),(a,10.4,z0),(0,13.9,-1.3)],B_); m.poly([(a,10.4,z1),(-a,10.4,z1),(0,13.9,-5.1)],B_)
    m.poly([(a,10.4,z0),(a,10.4,z1),(0,14.2,z1+.2),(0,14.2,z0-.2)],mix(B_,WHITE,.12)); m.poly([(-a,10.4,z1),(-a,10.4,z0),(0,14.2,z0-.2),(0,14.2,z1+.2)],mul(B_,.9))
    m.box((0,14.7,-3.2),(.55,1.7,6.0),A_); m.ball((0,12.0,-.45),(.9,.9,.2),A_,12,6); m.ball((0,11.95,-.3),(.45,.55,.14),INKY,9,5) if 0 else m.star((0,12.0),.6,-.3,GOLD)
    m.lathe([(0,0)],A_,3) if 0 else m.ball((4.6,.12,.4),(1.3,.14,.9),A_,12,4)
    return m,moondoor(hexc('ffe9b8'),B_,GOLD)
if __name__=='__main__': build(sys.argv[1],'pancake',SHOPS,MAKE,('stack','syrup','egg','bowl'),pot_hq,hut,os.path.join(os.path.dirname(os.path.abspath(__file__)),'shops_info.json'))
