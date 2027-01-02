"""What the Cogs of Cog Nation lost and will not admit to: umbrellas, hats, odd shoes and one teddy bear. hideout_front.py and
hideout_room.py both build with these. Everything stands on its origin and looks along +Z, about as big as a Toon could carry."""
from district_base import *
LEATHER,TAN,CARD,TEDDY=hexc('96592f'),hexc('c98f4e'),hexc('d9ac6c'),hexc('c68a4c')
DUCK,BEAK,TEAL,PLUM,MINT,BLUSH=hexc('ffd23e'),hexc('f58a2c'),hexc('3fa7a3'),hexc('7b5aa8'),hexc('8fd0a0'),hexc('f08aa0')
GAY=[TAPE,hexc('3f78c8'),DUCK,TEAL,PLUM,BEAK,hexc('5aa04a'),BLUSH]
def umbrella(m,x,c,c2=CREAM,hook=True,n=8):
    """open, standing on its handle: 10 high and 13 wide"""
    with m.at(x):
        P=[(6.6,5.7),(5.7,7.7),(3.2,9.3),(0,10.1)]; f=lambda i,j:c if (j//2)%2 else c2
        m.lathe(P,f,n*2); m.lathe([(a*.97,b-.25) for a,b in P][::-1],lambda i,j:mul(c if (j//2)%2 else c2,.62),n*2)
        for k in range(n): a=2*PI*k/n; m.ball((6.6*math.sin(a),5.6,6.6*math.cos(a)),(.28,.28,.28),GOLD,5,4)
        m.cyl((0,1.2,0),(0,10.6,0),.24,hexc('7a5236'),n=7); m.ball((0,10.9,0),(.4,.6,.4),GOLD,7,5)
        if hook: m.tube([(0,1.4,0),(0,.5,.1),(0,.1,.8),(0,.4,1.6),(0,1.2,1.7)],.36,hexc('7a5236'),7)
def brolly(m,x,c):
    """the same, folded up: 11 high"""
    with m.at(x): m.lathe([(.12,0),(.3,.6),(1.15,6.6),(.9,7.4),(.35,7.8)],c,10); m.ring((0,4.2,0),.86,.17,mul(c,.6),10,4); m.cyl((0,7.6,0),(0,9.6,0),.24,hexc('7a5236'),n=7); m.tube([(0,9.5,0),(0,10.6,.3),(0,10.9,1.1),(0,10.3,1.8),(0,9.6,1.8)],.34,hexc('7a5236'),7)
def case(m,x,c=LEATHER,w=9.0,h=6.4,d=2.8,tag=None):
    """a briefcase that stands on its bottom"""
    with m.at(x):
        m.box((0,h/2,0),(w,h,d),c,bev=.3); m.box((0,h*.66,0),(w+.16,.3,d+.16),mul(c,.55),bev=0)
        for e in(-1,1):
            for f in(-1,1): m.box((e*(w/2-.55),h/2+f*(h/2-.55),0),(1.3,1.3,d+.3),GOLD,bev=.1)
            m.box((e*w*.26,h*.66,d/2+.1),(.9,1.2,.3),GOLD,bev=0)
        m.tube([(-1.5,h,0),(-1.3,h+1.1,0),(1.3,h+1.1,0),(1.5,h,0)],.3,mul(c,.6),6)
        if tag: m.box((w*.22,h*.3,d/2+.06),(w*.26,h*.3,.16),tag,bev=0)
def trunk(m,x,c,w=10.0,h=7.0,d=6.0,seed=0):
    """a suitcase lying flat, with straps and labels from places that no Cog has been to"""
    q=random.Random(seed)
    with m.at(x):
        m.box((0,h/2,0),(w,h,d),c,bev=.45); m.box((0,h*.62,0),(w+.2,.34,d+.2),mul(c,.5),bev=0)
        for e in(-1,1): m.box((e*w*.28,h/2,0),(w*.09,h+.24,d+.24),mul(c,.6),bev=0); m.box((e*w*.28,h*.62,d/2+.2),(w*.12,h*.18,.3),GOLD,bev=0)
        for a in(-1,1):
            for b in(-1,1):
                for f in(-1,1): m.ball((a*(w/2-.2),h/2+b*(h/2-.25),f*(d/2-.2)),(.75,.75,.75),GOLD,7,5)
        for k in range(3): m.box((q.uniform(-.14,.14)*w,h*q.uniform(.2,.5),d/2+.06+k*.02),(w*q.uniform(.1,.18),h*q.uniform(.14,.24),.1),q.choice(GAY),bev=0)
        m.tube([(-w*.12,h*.3,d/2),(-w*.11,h*.3,d/2+.9),(w*.11,h*.3,d/2+.9),(w*.12,h*.3,d/2)],.26,mul(c,.5),6)
def bowler(m,x,c=hexc('3a3f52'),band=TAPE):
    with m.at(x): m.lathe([(0,.1),(4.0,.1),(4.5,.6),(4.2,.8),(2.9,.55),(2.9,.55)],c,20); m.lathe([(2.9,.5),(2.9,1.7),(2.5,3.1),(1.4,3.9),(0,4.1)],c,20); m.ring((0,1.1,0),2.95,.38,band,20,5)
def topper(m,x,c=hexc('3a3f52'),band=TAPE):
    with m.at(x): m.lathe([(0,.1),(4.2,.1),(4.6,.7),(2.7,.5),(2.5,5.6),(3.0,6.6),(0,6.7)],c,20); m.ring((0,1.3,0),2.68,.5,band,20,5)
def shoe(m,x,c=hexc('7a4a34')):
    """just the one"""
    with m.at(x):
        m.box((0,.4,0),(3.0,.8,8.4),INK,bev=.25); m.ball((0,1.5,2.2),(1.6,1.4,2.5),c,12,7); m.box((0,1.8,-1.8),(2.7,2.2,4.2),c,bev=.5); m.cyl((0,2.4,-2.2),(0,4.6,-2.4),1.5,c,r2=1.75,n=12,capcol=INK); m.ring((0,4.6,-2.4),1.7,.28,mul(c,1.3),14,5)
        for k in range(3): m.cyl((-.9,2.5+k*.35,.6-k*.9),(.9,2.5+k*.35,.6-k*.9),.17,CREAM,n=5)
def glasses(m,x,c=INK):
    with m.at(x): [(m.ring((e*2.0,1.9,0),1.6,.28,c,18,5,'z'),m.cyl((e*2.0,1.9,-.08),(e*2.0,1.9,.08),1.5,hexc('bfe4f2'),n=16),m.tube([(e*3.6,2.2,0),(e*3.8,2.2,-3.6),(e*3.7,1.2,-4.6)],.2,c,5)) for e in(-1,1)]; m.tube([(-.5,2.1,0),(0,2.5,.1),(.5,2.1,0)],.22,c,5)
def phone(m,x,c=TAPE):
    with m.at(x):
        m.lathe([(3.4,0),(3.2,1.2),(1.9,2.8),(0,2.9)],c,4,smooth=False); m.cyl((0,1.5,1.5),(0,2.2,2.0),1.35,CREAM,n=16); m.cyl((0,1.7,1.7),(0,2.4,2.2),.5,c,n=10)
        m.tube([(-2.6,3.7,0),(-1.4,4.3,0),(1.4,4.3,0),(2.6,3.7,0)],.5,c,8); [m.ball((e*2.8,3.3,0),(1.0,.8,1.0),c,10,6) for e in(-1,1)]
def key(m,x,c=GOLD):
    """as tall as 9, standing on its teeth"""
    with m.at(x): m.ring((0,7.4,0),1.7,.45,c,16,6,'z'); m.cyl((0,0,0),(0,5.7,0),.42,c,n=8); [m.box((.9,y,0),(1.5,.7,.6),c,bev=.1) for y in(.5,1.9)]; m.ring((0,5.3,0),.5,.25,mul(c,.8),10,4)
def watch(m,x,c=GOLD):
    with m.at(x): m.cyl((0,3,-.5),(0,3,.5),3,c,n=24,capcol=CREAM); m.ring((0,3,.5),2.8,.35,c,24,5,'z'); m.ring((0,6.9,0),.8,.22,c,12,5,'z'); m.box((0,3.8,.6),(.3,2.2,.12),INK,bev=0); m.box((.7,3.0,.6),(1.6,.3,.12),INK,bev=0); [m.box((2.2*math.sin(PI*k/6),3+2.2*math.cos(PI*k/6),.55),(.25,.25,.1),INK,bev=0) for k in range(12)]
def mug(m,x,c=CREAM):
    with m.at(x): m.cyl((0,0,0),(0,3.2,0),1.5,c,r2=1.6,n=14,capcol=hexc('5b3823')); m.ring((1.9,1.6,0),.9,.24,c,12,5,'z'); m.ring((0,3.2,0),1.55,.16,c,14,4)
def duck(m,x):
    """the C.E.O. would like it known that this is not his"""
    with m.at(x): m.ball((0,2.0,-.3),(2.7,2.1,3.3),DUCK,18,10); m.ball((0,5.0,1.2),(1.9,1.9,1.9),DUCK,16,10); m.ball((0,4.7,3.2),(1.0,.45,1.1),BEAK,10,6); [m.ball((e*.85,5.5,2.72),(.38,.5,.3),INK,8,5) for e in(-1,1)]; [m.ball((e*.78,5.65,2.95),(.14,.16,.1),WHITE,5,3) for e in(-1,1)]; [m.ball((e*2.3,2.3,-.5),(.7,1.1,1.9),hexc('f5bd2c'),10,6) for e in(-1,1)]; m.cyl((0,2.6,-2.8),(0,4.2,-4.2),1.0,DUCK,r2=.25,n=8)
def teddy(m,x,c=TEDDY,bow=TAPE):
    """sitting, 11 high, with one button for an eye"""
    l=mix(c,CREAM,.55)
    with m.at(x):
        m.ball((0,3.2,0),(3.0,3.4,2.7),c,18,10); m.ball((0,3.1,1.2),(2.1,2.5,1.9),l,14,8); m.ball((0,8.0,.2),(2.8,2.6,2.5),c,18,10); m.ball((0,7.3,2.2),(1.25,1.0,1.0),l,12,7); m.ball((0,7.7,3.1),(.5,.36,.3),INK,8,5)
        for e in(-1,1): m.ball((e*2.2,10.1,0),(1.15,1.15,.7),c,12,7); m.ball((e*2.2,10.1,.45),(.7,.7,.4),l,9,5); m.ball((e*3.3,4.2,.9),(1.0,2.2,1.0),c,10,7); m.ball((e*1.9,1.0,3.0),(1.2,1.2,2.0),c,11,7); m.ball((e*1.9,1.1,4.8),(.9,.9,.3),l,9,5)
        m.ball((-1.05,8.6,2.45),(.42,.5,.25),INK,8,5); m.cyl((1.05,8.6,2.3),(1.05,8.6,2.65),.62,RED,n=12); [m.ball((1.05+a*.2,8.6+b*.2,2.7),(.1,.1,.08),INK,4,3) for a in(-1,1) for b in(-1,1)]
        m.ball((0,5.7,2.5),(.5,.5,.4),bow,7,5); [plate(m,[(e*.3,5.7),(e*1.9,6.7),(e*1.9,4.7)],2.2,2.7,bow) for e in(-1,1)]
def parcel(m,x,w=6.0,h=5.0,d=5.0,c=CARD,s=TAPE):
    with m.at(x): m.box((0,h/2,0),(w,h,d),c,bev=.12); m.box((0,h/2,0),(w*.1,h+.1,d+.1),s,bev=0); m.box((0,h/2,0),(w+.1,h+.1,d*.1),s,bev=0); [m.ball((e*.8,h+.4,0),(.9,.45,.5),s,8,5) for e in(-1,1)]; m.box((w*.27,h*.66,d/2+.06),(w*.3,h*.24,.1),CREAM,bev=0)
def teeth(m,x):
    """false ones, that still chatter"""
    with m.at(x):
        m.box((0,.5,0),(4.4,1.0,3.2),BLUSH,bev=.3); [m.box((-1.6+k*.8,1.5,1.2),(.66,1.1,.6),WHITE,bev=.1) for k in range(5)]
        with m.at(T(0,2.4,-1.5)@RX(-24)): m.box((0,1.0,1.5),(4.4,1.0,3.2),BLUSH,bev=.3); [m.box((-1.6+k*.8,0,2.7),(.66,1.1,.6),WHITE,bev=.1) for k in range(5)]
        [m.cyl((e*.8,0,1.0),(e*.8,-.01,2.6),.01,TAPE,n=4) for e in(-1,1)]; m.ring((2.9,1.2,-.4),.7,.2,GOLD,10,4,'x')
def robot(m,x,c=TEAL):
    """a wind-up toy"""
    with m.at(x): m.box((0,3.2,0),(3.6,3.6,2.6),c,bev=.3); m.box((0,6.4,0),(2.8,2.4,2.4),RIM,bev=.3); [m.ball((e*.65,6.7,1.2),(.42,.42,.25),DUCK,8,5) for e in(-1,1)]; m.box((0,5.8,1.25),(1.5,.3,.15),INK,bev=0); [(m.box((e*1.0,.7,.2),(1.3,1.5,2.0),RIM,bev=.15),m.cyl((e*1.9,4.2,0),(e*2.9,2.0,.8),.45,RIM,n=7)) for e in(-1,1)]; m.cyl((0,7.6,0),(0,8.7,0),.16,IRON,n=5); m.ball((0,8.9,0),(.45,.45,.45),TAPE,8,5); m.cyl((0,3.6,-1.3),(0,3.6,-2.4),.2,GOLD,n=6); m.ring((0,3.6,-2.8),.7,.22,GOLD,10,4)
def books(m,x,n=4,seed=0):
    q=random.Random(seed); y=0
    with m.at(x):
        for k in range(n):
            h=q.uniform(.7,1.3); c=q.choice(GAY)
            with m.at(T(q.uniform(-.3,.3),y+h/2,0)@RY(q.uniform(-16,16))): m.box((0,0,0),(4.4,h,3.2),mul(c,.85),bev=0); m.box((.15,0,.1),(4.3,h*.7,3.24),CREAM,bev=0)
            y+=h
def head(m,x,tint=None):
    """somebody lost his head over something. It is still cross about it."""
    with m.at(x@T(0,2.5,0)): glare(m,T(0,0,-1),1.0)
def thing(m,x,k,q):
    """any one of them, by number"""
    c=q.choice(GAY); [lambda:case(m,x,q.choice((LEATHER,TAN,hexc('4d4a58'),PLUM)),tag=CREAM),lambda:bowler(m,x,q.choice((hexc('3a3f52'),hexc('6b4a3a'),c)),TAPE if c!=TAPE else CREAM),lambda:shoe(m,x,q.choice((hexc('7a4a34'),hexc('3a3f52'),TAPE))),lambda:parcel(m,x,q.uniform(4,7),q.uniform(3,5),q.uniform(4,5),CARD,c),lambda:phone(m,x,c),lambda:trunk(m,x@S(.8),q.choice((LEATHER,TEAL,PLUM,TAN)),seed=q.random()),lambda:books(m,x,q.randrange(3,6),q.random()),lambda:topper(m,x),lambda:mug(m,x@S(1.2),c),lambda:watch(m,x),lambda:glasses(m,x),lambda:robot(m,x,c),lambda:duck(m,x@S(.8)),lambda:teddy(m,x@S(.7)),lambda:teeth(m,x),lambda:key(m,x@S(.8)),lambda:head(m,x)][k]()
THINGS=17
def quest(m,x,s=1.0,c=hexc('ffcf4a')):
    """a question mark, 20 high"""
    with m.at(x@S(s)):
        A=[(5.4*math.sin(a),14.2+5.2*math.cos(a),0) for a in[math.radians(v) for v in(-100,-65,-30,5,40,75,110,145)]]+[(.6,7.4,0),(0,4.9,0)]; m.tube(A,1.7,c,12); m.ball(A[0],(1.7,1.7,1.7),c,10,6); m.ball((0,1.3,0),(2.1,2.1,2.1),c,14,8)
def badge(m,x,s=1.0):
    """the mark of the Toon Resistance: a cream pie on a gold star, 10 wide"""
    with m.at(x@S(s)): m.star((0,0),5.6,0,GOLD,5,1.1); m.cyl((0,-.2,.5),(0,-.2,1.6),2.7,hexc('d99a4e'),r2=3.1,n=18); m.ball((0,-.1,1.7),(2.6,2.6,.9),CREAM,16,8); m.ball((0,.1,2.6),(1.2,1.2,.6),WHITE,10,6); m.ball((0,.2,3.2),(.6,.6,.5),RED,8,5)
def banner(m,w,h,c=hexc('3f7a4a')):
    """a green flag of the Resistance that hangs from a rod. The rod is at the origin."""
    m.cyl((-w/2-1.2,0,0),(w/2+1.2,0,0),.5,GOLD,n=8); [m.ball((e*(w/2+1.4),0,0),(.9,.9,.9),GOLD,8,5) for e in(-1,1)]; plate(m,[(-w/2,0),(w/2,0),(w/2,-h),(0,-h*.84),(-w/2,-h)],-.15,.15,c); [m.box((e*(w/2-.8),-h*.44,.2),(.5,h*.84,.12),GOLD,bev=0) for e in(-1,1)]; badge(m,T(0,-h*.42,.2),w/15.0)
