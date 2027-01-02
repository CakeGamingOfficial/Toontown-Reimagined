"""The models of The Clean Sweep, the mini-boss behind the SLUSH FUND door of Pipeline Pass.
python build.py "<assets/cog_nation>"     Panda's Python will do. Run paint.py first. Add names to make only those.
Writes sweep_*.glb there and his head in assets/cogs/heads. It uses the shapes of The Pressure Point's own build.py, and everything
stands on its origin and looks along +Z. scenes/battle/dust_show.gd works the named parts of his room."""
import sys,os
sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','pressure_point'))
import build as first
from build import *
for k,f,t in(('wtile','sweep_tile.png',8.0),('wfloor','sweep_floor.png',9.0),('wface','sweep_face.png',1.0),('wchrome','sweep_chrome.png',1.0),('wsign','sweep_signs.png',1.0),('wnum','sweep_numbers.png',1.0),('wdust','sweep_dust.png',1.0)): TEX[k]={'file':f,'tile':t}
STEELY,STEELD,PAIL,MOPY,TEALY,BRISTLE,BRISD,HANDLE,PAINTR,RUB=hexc('b9c6d6'),hexc('7f8ea4'),hexc('f2b93a'),hexc('f4ecd8'),hexc('4a9a90'),hexc('dca85a'),hexc('a9742f'),hexc('c98a4a'),hexc('c8402e'),hexc('3a3d48')
def sign(m,x,k,w,back=True):
    """one of the eight signs on the sheet"""
    h=w/2; u,v=(k%2)*.5,(k//2)*.25
    with m.at(x):
        if back: m.box((0,0,-.12),(w+.3,h+.3,.24),hexc('6a4a34'),bev=0)
        m.poly([(-w/2,-h/2,.03),(w/2,-h/2,.03),(w/2,h/2,.03),(-w/2,h/2,.03)],WHITE,'wsign',flat=True,uv=[(u,v+.25),(u+.5,v+.25),(u+.5,v),(u,v)])
def number(m,x,n,w=1.3):
    k=n-34; u,v=(k%4)*.25,(k//4)*.25
    with m.at(x): m.box((0,0,-.06),(w+.16,w+.16,.12),hexc('7a5018'),bev=0); m.poly([(-w/2,-w/2,.02),(w/2,-w/2,.02),(w/2,w/2,.02),(-w/2,w/2,.02)],WHITE,'wnum',flat=True,uv=[(u,v+.25),(u+.25,v+.25),(u+.25,v),(u,v)])
def bristles(m,w,l,d,n=None,c=BRISTLE,c2=BRISD,flare=1.12,rag=.12):
    """a row of stiff bristles that hang down from 0, in locks that don't all end at the same height"""
    n=n or max(4,int(w/.42))
    for r in range(2):
        for i in range(n):
            a=-w/2+w*i/n; b=a+w/n; k=(i*7+r*3)%5; e=l*(1-rag*k/4); z=(-d*.25,d*.25)[r]; g=mix(c,c2,.18*k); z0,z1=z-d*.23,z+d*.23
            A,B=a*flare,b*flare; f=lambda s,z_,t:[(a+(b-a)*.04,0,z_*1.0),(b-(b-a)*.04,0,z_*1.0)]
            m.poly([(A+.02,-e,z1*1.5),(B-.02,-e*(.97 if k%2 else 1),z1*1.5),(b,0,z1),(a,0,z1)],[g,g,mul(g,.62),mul(g,.62)],flat=True); m.poly([(B-.02,-e,z0*1.5),(A+.02,-e,z0*1.5),(a,0,z0),(b,0,z0)],[mul(g,.8),mul(g,.8),mul(g,.5),mul(g,.5)],flat=True)
            m.poly([(B-.02,-e,z1*1.5),(B-.02,-e,z0*1.5),(b,0,z0),(b,0,z1)],mul(g,.66),flat=True); m.poly([(A+.02,-e,z0*1.5),(A+.02,-e,z1*1.5),(a,0,z1),(a,0,z0)],mul(g,.66),flat=True)
def pail(m,x,r=1.0,h=1.5,c=STEELY,rim=None,ears=True,full=None):
    """a bucket, standing up"""
    with m.at(x):
        m.lathe([(0,0),(r*.74,0),(r*.97,h*.96)],c,16); m.lathe([(r*.9,h*.97),(r*.7,.12),(0,.1)],mul(c,.55),16); m.ring((0,h,0),r*.96,r*.07,rim or mul(c,1.15),18,5); m.ring((0,h*.66,0),r*.93,r*.035,mul(c,.7),18,4); m.ring((0,h*.1,0),r*.76,r*.035,mul(c,.7),18,4)
        if full: m.cyl((0,h*.7,0),(0,h*.78,0),r*.86,full,n=16)
        if ears: [m.ball((s*r*.97,h*.84,0),(r*.1,r*.16,r*.16),STEELD,7,5) for s in(-1,1)]
def broom(m,x,w=4.6,l=9.5,c=PAINTR,head=True):
    """a push broom standing on its bristles, with its handle straight up"""
    with m.at(x):
        m.cyl((0,1.2,0),(0,l,0),.17,HANDLE,n=8); m.ball((0,l,0),(.2,.24,.2),c,8,5); m.cyl((0,1.45,0),(0,2.3,0),.27,STEELD,n=8)
        if head: m.box((0,1.25,0),(w,.5,1.0),c,bev=.1); [m.tube([(s*w*.28,1.45,0),(0,2.9,0)],.07,STEELD,5) for s in(-1,1)]; [m.ball((s*w*.28,1.5,0),(.13,.1,.13),BRASS,6,4) for s in(-1,1)]
        if head:
            with m.at(T(0,1.02,0)): bristles(m,w*.97,1.0,.9)
# ================================ him
def skin(m):
    for k,g in m.parts.items():
        g[2]=[(.5+u*.3,.5+v*.3) for u,v in g[2]] if k=='metal' else g[2]
    return m
def polish(prof,n,A0,A1):
    """what is not his face: bright bands all the way round"""
    m=Mesh(); H=prof[-1][1]; q=24
    for i in range(len(prof)-1):
        for j in range(q):
            a,b=[math.radians(A0+(A1-A0)*(j+e)/q) for e in(0,1)]; (r0,y0),(r1,y1)=prof[i],prof[i+1]; f=lambda r,y,t:(r*math.sin(t),y,r*math.cos(t)); m.poly([f(r0,y0,a),f(r0,y0,b),f(r1,y1,b),f(r1,y1,a)],WHITE,'wchrome',uv=[((j+e)/q,1-y/H) for e,y in((0,y0),(1,y0),(1,y1),(0,y1))],flat=True)
    return m
def stache():
    """the head of a push broom, and it is his mustache. The middle of its back is the origin, so that it can sweep."""
    m=Mesh(); m.box((0,0,.16),(1.30,.17,.30),PAINTR,bev=.03); [m.ball((s*.5,.02,.33),(.045,.045,.03),BRASS,6,4) for s in(-1,1)]
    with m.at(T(0,-.07,.16)): bristles(m,1.26,.36,.3,13,flare=1.22)
    return m
def hat():
    """upside down, with the handle under his chin. The rim is at the origin."""
    m=Mesh(); R_,H=.80,1.06; m.lathe([(R_,0),(R_*.77,H),(0,H+.005)],STEELY,18); m.lathe([(0,.3),(R_*.7,.3),(R_*.93,.01)],mul(STEELY,.4),18); m.ring((0,.02,0),R_,.065,hexc('dfe8f2'),20,6); [m.ring((0,y,0),R_*(1-.23*y/H)+.005,.028,STEELD,20,4) for y in(.3,.84)]; m.ring((0,H,0),R_*.77,.045,STEELD,18,5); m.poly([(R_*(1-.23*y/H)*1.006*math.sin(t),y,R_*(1-.23*y/H)*1.006*math.cos(t)) for t,y in((-.16,.36),(-.06,.36),(-.06,.78),(-.16,.78))],hexc('f4f9ff'),flat=True)
    [m.ball((s*(R_-.03),.14,0),(.06,.12,.12),STEELD,7,5) for s in(-1,1)]; return m
def head():
    A0=82.0; n=10; prof=[(.44,0),(.56,.14),(.63,.55),(.65,1.1),(.63,1.7),(.60,2.1)]; f=Mesh(); H=2.1
    for i in range(len(prof)-1):
        for j in range(n):
            a,b=[math.radians(-A0+2*A0*(j+e)/n) for e in(0,1)]; (r0,y0),(r1,y1)=prof[i],prof[i+1]; f.poly([(r0*math.sin(a),y0,r0*math.cos(a)),(r0*math.sin(b),y0,r0*math.cos(b)),(r1*math.sin(b),y1,r1*math.cos(b)),(r1*math.sin(a),y1,r1*math.cos(a))],WHITE,'wface',flat=True,uv=[((j+e)/n,1-y/H) for e,y in((0,y0),(1,y0),(1,y1),(0,y1))])
    iron=polish(prof,n,A0,360-A0); iron.lathe([(.44,0),(0,0)][::1],hexc('6b7890'),14); trim=Mesh()
    # a long thin nose, to look down
    trim.slab([(-.07,1.34),(.07,1.34),(.15,.80),(-.15,.80)],.55,.60,STEELY); N=[(0,1.36,.58),(-.15,.80,.58),(.15,.80,.58),(0,.78,1.16)]
    for a,b,c,k in((0,1,3,.98),(0,3,2,.82),(1,2,3,.55)): trim.poly([N[a],N[b],N[c]],mul(hexc('c9d5e2'),k),flat=True)
    trim.ball((0,.83,1.12),(.10,.09,.10),hexc('e6eef6'),10,6)
    for s in(-1,1): trim.cyl((s*.58,1.12,-.05),(s*.72,1.12,-.05),.17,STEELD,n=10); trim.ball((s*.73,1.12,-.05),(.06,.12,.12),BRASS,8,5)
    pts=[(.78*math.cos(t),2.16-abs(math.sin(t))*2.36,.05+.10*math.sin(t)) for t in(PI*k/14 for k in range(15))]; trim.tube(pts,.032,STEELD,6); trim.cyl((-.16,-.2,.15),(.16,-.2,.15),.065,PAINTR,n=8)
    save('clean_sweep',[dict(name='Face',mesh=f),dict(name='Iron',mesh=skin(iron)),dict(name='Trim',mesh=skin(trim)),dict(name='Mustache',mesh=skin(stache()),pos=(0,.70,.60)),dict(name='Hat',mesh=skin(hat()),matrix=[math.cos(-.10),math.sin(-.10),0,0,-math.sin(-.10),math.cos(-.10),0,0,0,0,1,0,0,1.93,0,1])],OUT_+'/../cogs/heads','=../../cog_nation/tex/')
def vacuum():
    """on his back. The origin is between his shoulders, +Z is the way he looks. Its bag hangs on the side and gets fatter."""
    m=Mesh(); m.cyl((0,-1.5,-.72),(0,.55,-.72),.58,PAINTR,n=16); m.lathe([(.60,0),(.60,.12),(.34,.42),(0,.46)],STEELD,16) if 0 else None
    with m.at(T(0,.55,-.72)): m.lathe([(.64,0),(.64,.14),(.36,.44),(0,.48)],STEELY,16); m.cyl((0,.44,0),(0,.66,0),.2,RUB,n=10)
    with m.at(T(0,-1.5,-.72)): m.lathe([(0,-.3),(.42,-.28),(.64,-.1),(.64,.06)],STEELD,16)
    for y in(-1.05,.1): m.ring((0,y,-.72),.6,.05,BRASS,18,5)
    for s in(-1,1): m.ball((s*.24,-.25,-1.27),(.16,.13,.06),INK,10,5); m.ball((s*.24,-.26,-1.31),(.11,.08,.05),RED,8,5)
    m.box((0,-.7,-1.30),(.62,.16,.1),INK,bev=0); [m.box((-.25+k*.125,-.7,-1.35),(.07,.14,.05),hexc('dfe4ec'),bev=0) for k in range(5)]
    for s in(-1,1): m.tube([(s*.36,.2,-.22),(s*.42,.62,.1),(s*.44,.5,.52),(s*.42,-.3,.66)],.075,hexc('6a3f22'),6)
    m.tube([(0,1.15,-.72),(.3,1.6,-.75),(.95,1.55,-.5),(1.28,.8,-.1),(1.3,-.3,.15),(1.24,-1.3,.25)],.15,RUB,9); [m.ring((1.3,y,.12),.155,.03,hexc('666b7a'),10,4) for y in(.2,-.2,-.6)]; m.cyl((1.24,-1.2,.25),(1.24,-2.1,.3),.13,STEELY,n=9); m.box((1.24,-2.2,.34),(.6,.2,.34),STEELD,bev=.03)
    b=Mesh(); b.lathe([(0,-1.0),(.30,-.94),(.46,-.6),(.48,-.1),(.40,.42),(.16,.72),(.10,.86)],hexc('e8d7b0'),12); b.ring((0,.74,0),.15,.05,PAINTR,10,5); b.box((0,-.15,-.47),(.42,.42,.06),hexc('b9a06a'),bev=0); [b.box((0,-.05-k*.14,-.51),(.3,.04,.02),INK,bev=0) for k in range(3)]
    save('sweep_vacuum',[dict(name='Tank',mesh=m),dict(name='Bag',mesh=b,pos=(0,-.30,-1.62))])
def brooms():
    # his own, head up in his hand, and the one he pushes, which is wider than he is tall
    m=Mesh()
    with m.at(RX(180)): broom(m,T(0,-7.6,0),5.0,10.4)
    one('sweep_broom_held',m); m=Mesh()
    with m.at(T(0,0,0)): m.box((0,1.5,0),(11.5,.8,1.5),PAINTR,bev=.15); [m.ball((x,1.9,.3),(.2,.16,.2),BRASS,7,5) for x in(-5,-2.5,0,2.5,5)]; m.tube([(0,1.7,-.2),(0,6.0,-4.2)],.24,HANDLE,8); [m.tube([(s*2.8,1.8,-.1),(0,3.4,-1.8)],.11,STEELD,6) for s in(-1,1)]
    with m.at(T(0,1.12,0)): bristles(m,11.2,1.12,1.3,26)
    one('sweep_broom_wide',m); m=Mesh(); broom(m,X()); one('sweep_broom',m)
# ================================ dust
def pile():
    """everything a Cog leaves behind when you sweep the floor after him"""
    q=random.Random(5); m=Mesh(); L=[(0,0,0,1.7,1.25),(1.2,0,.3,1.0,.72),(-1.15,0,.35,1.05,.8),(.3,0,1.1,1.05,.66),(-.35,0,-1.05,1.1,.74),(.9,0,-.8,.8,.55),(-.95,0,-.6,.7,.5)]
    def lump(m,x,y,z,r,h,c):
        N=14; M_=6
        for i in range(M_):
            for j in range(N):
                P=[]; U=[]
                for a,b in((i,j),(i,j+1),(i+1,j+1),(i+1,j)):
                    t=a/M_*PI/2; u=2*PI*(b%N)/N; w=1+.13*math.sin(u*5+x*3)*math.cos(t)+.07*math.sin(u*9+t*6); P.append((x+r*w*math.cos(t)*math.sin(u),y+h*math.sin(t)*(1+.05*math.sin(u*4)),z+r*w*math.cos(t)*math.cos(u))); U.append((b/N*2,a/M_))
                s=[.62+.38*min(1,p[1]/1.1) for p in P]; m.poly(P if i<M_-1 else P[:3],[mul(c,k) for k in s][:4 if i<M_-1 else 3],'wdust',uv=U[:4 if i<M_-1 else 3])
    for i,(x,y,z,r,h) in enumerate(L): lump(m,x,y,z,r,h,(WHITE,(236,230,222),(222,220,218))[i%3])
    gear(m,(1.25,.62,1.0),.42,BRASS,8,.2)
    with m.at(T(-.9,.85,.9)@RZ(28)@RX(-30)): gear(m,(0,0,0),.52,IRON,8,.22)
    with m.at(T(.25,1.2,.3)@RZ(-24)@RX(20)): m.cyl((0,0,0),(0,.62,0),.11,IRON,n=6); m.cyl((0,.6,0),(0,.76,0),.22,IRON,n=6)
    with m.at(T(-1.5,.35,-.2)@RY(40)@RX(-20)): m.tube([(-.3,0,0),(.3,0,0),(.38,.1,0),(.3,.2,0),(-.2,.2,0),(-.26,.28,0),(.2,.3,0)],.035,hexc('5aa0d8'),5)
    with m.at(T(.1,.5,1.75)@RX(-50)): m.cyl((0,0,0),(0,0,.1),.3,PAINTR,n=12); [m.ball((a,b,.11),(.05,.05,.03),INK,5,3) for a in(-.09,.09) for b in(-.09,.09)]
    one('sweep_pile',m); m=Mesh(); lump(m,0,0,0,.9,.9,WHITE); lump(m,.45,.2,.3,.6,.7,(226,222,214)); lump(m,-.5,.1,-.1,.55,.6,(236,232,226)); one('sweep_fluff',m)
def print_():
    """somebody was here: one muddy shoe print, looking along +Z. A sole with bars across it, and a heel."""
    m=Mesh(); D,L=hexc('5a3a22'),hexc('8a6238')
    wide=lambda z:.30+.26*math.sin(max(0,min(1,(z+.25)/1.75))*PI)**.7 if z<1.48 else .05
    S=[z/12*1.75-.25 for z in range(13)]; R=[(wide(z)*(.92 if z<.3 else 1)+.06*max(0,z),0,z) for z in S]; L_=[(-wide(z)+.06*max(0,z),0,z) for z in S]
    for i in range(12): a0,a1,b0,b1=L_[i],R[i],L_[i+1],R[i+1]; m.poly([a0,b0,b1,a1],D,flat=True)
    m.poly([(.36*math.sin(k*PI/8),0,-.86+.42*math.cos(k*PI/8)*(1 if math.cos(k*PI/8)<0 else .75)) for k in range(16)],D,flat=True)
    for z in(.0,.27,.54,.81,1.08): w=wide(z)*.74; x=.06*z; m.poly([(x-w,.012,z-.05),(x-w,.012,z+.06),(x+w,.012,z+.06),(x+w,.012,z-.05)],L,flat=True)
    for z in(-.98,-.78): m.poly([(-.2,.012,z-.05),(-.2,.012,z+.05),(.2,.012,z+.05),(.2,.012,z-.05)],L,flat=True)
    one('sweep_print',m)
def bubble():
    m=Mesh(); m.ball((0,0,0),(1,1,1),hexc('dff4ff'),12,8); one('sweep_bubble',m)
# ================================ the rooms
def aframe(m,x,k=1.0):
    """a WET FLOOR sign that stands by itself"""
    with m.at(x@S(k)):
        for s in(0,180):
            with m.at(RY(s)@T(0,0,1.0)@RX(-18)): plate(m,[(-1.5,0),(1.5,0),(1.05,4.6),(-1.05,4.6)],-.1,.1,hexc('ffce38')); sign(m,T(0,2.3,.12),2,2.1,False); m.box((0,.16,0),(3.1,.3,.24),INK,bev=0)
        m.box((0,4.42,0),(1.9,.3,.5),INK,bev=0)
def mopset(m,x,c=PAIL):
    """a bucket on wheels with a mop in it"""
    with m.at(x):
        m.lathe([(0,.45),(1.5,.45),(1.9,2.9)],c,8); m.lathe([(1.75,2.9),(1.5,1.0)],mul(c,.5),8); m.ring((0,2.9,0),1.86,.13,mul(c,1.1),16,5); m.cyl((0,2.2,0),(0,2.35,0),1.66,hexc('a9dce8'),n=16); [m.ball((a,.24,b),(.26,.26,.26),INK,7,5) for a in(-1,1) for b in(-1,1)]; m.box((0,3.1,-1.1),(2.2,1.0,.8),STEELD); m.cyl((.3,1.2,.2),(1.5,9.4,-.9),.15,HANDLE,n=7); [m.cyl((.5+.16*k,2.7,.1+.1*(k%2)),(.45+.34*k,1.9,.3),.14,MOPY,n=5) for k in range(-3,4)]
def soap(m,x,k,w=2.4):
    with m.at(x): c=(hexc('3f78b8'),hexc('d8453a'),hexc('3f9a7a'),hexc('f0b43a'))[k%4]; m.box((0,1.7,0),(w,3.4,1.2),c,bev=.06); sign(m,T(0,2.0,.63),5,w*.92,False); m.box((0,3.45,0),(w*.5,.16,.5),STEELY,bev=0)
def bottle(m,x,c):
    with m.at(x): m.lathe([(.62,0),(.66,.3),(.66,1.9),(.3,2.5),(.24,2.9)],c,10); m.box((0,3.05,.12),(.42,.42,.8),RUB,bev=0); m.cyl((0,3.0,.5),(0,3.0,.72),.09,STEELY,n=6); m.cyl((0,.6,0),(0,1.5,0),.68,CREAM,n=10,cap=False)
def shelf(m,x,w=11.0,seed=0,rows=3):
    """soap, and nothing else, all facing the same way"""
    q=random.Random(seed)
    with m.at(x):
        [m.box((s*w/2,rows*2.5+.4,0),(.4,rows*5+.8,2.4),STEELD,bev=.04) for s in(-1,1)]
        for r in range(rows):
            m.box((0,.5+r*5,0),(w,.35,2.4),STEELY,bev=.05); k=q.randrange(4)
            if (r+seed)%2: [soap(m,T(-w/2+1.7+i*(w-3.4)/3,.68+r*5,.2),k+i//2) for i in range(4)]
            else: [bottle(m,T(-w/2+1.1+i*(w-2.2)/6,.68+r*5,.1),(TEALY,PAINTR,hexc('6b8fd0'),hexc('e8a63a'))[(k+i//3)%4]) for i in range(7)]
def hook(m,x,n,c=PAINTR,there=True):
    """a broom on its own hook, with its number over it"""
    with m.at(x):
        number(m,T(0,10.6,.14),n,1.5); m.box((0,9.2,.2),(.7,.5,.4),STEELD,bev=0); [m.tube([(s*.28,9.2,.3),(s*.28,9.1,1.0),(s*.28,9.45,1.15)],.08,BRASS,5) for s in(-1,1)]
        if there: broom(m,T(0,.1,.85),3.0,9.0,c)
def brush_(r=8.5,d=5.0,c1=TEALY,c2=hexc('f0e4c0')):
    """a round brush out of a car wash. Its back is at 0 and it turns round Z."""
    m=Mesh(); m.cyl((0,0,0),(0,0,d+.6),r*.24,STEELD,n=14); m.cyl((0,0,d+.5),(0,0,d+.9),r*.34,BRASS,n=14); n=26
    for L,z0,z1,k in((0,.2,d*.55,1.0),(1,d*.5,d,.86)):
        for i in range(n):
            a=2*PI*(i+.5*L)/n; w=PI/n*.92; R0=r*.26; R1=r*k*(1-.06*((i*3)%4)/3); c=c1 if (i//2)%2 else c2; f=lambda q,t,z:(q*math.sin(-t),q*math.cos(-t),z); sw=.22
            m.poly([f(R0,a-w*.4,z1),f(R0,a+w*.4,z1),f(R1,a+w+sw,z1),f(R1,a-w+sw,z1)][::-1],[mul(c,.6),mul(c,.6),c,c][::-1],flat=True); m.poly([f(R1,a-w+sw,z0),f(R1,a+w+sw,z0),f(R1,a+w+sw,z1),f(R1,a-w+sw,z1)][::-1],mul(c,.8),flat=True); m.poly([f(R0,a+w*.4,z0),f(R1,a+w+sw,z0),f(R1,a+w+sw,z1),f(R0,a+w*.4,z1)],mul(c,.66),flat=True); m.poly([f(R0,a-w*.4,z1),f(R1,a-w+sw,z1),f(R1,a-w+sw,z0),f(R0,a-w*.4,z0)],mul(c,.66),flat=True)
    return m
def band(r,y,h,c):
    """a painted stripe round the room, with a rail on it"""
    for s in(-1,1): m=Mesh(); m.box((s*(r.w-.12),y,0),(.24,h,2*r.d),c,bev=0); m.box((s*(r.w-.25),y+h/2,0),(.5,.35,2*r.d),BRASS,bev=0); r.put('Trim',m)
def bays(r,c=TEALY):
    """the panels under the tiles"""
    for s in(-1,1):
        m=Mesh(); m.box((s*(r.w-.18),2.1,0),(.36,4.2,2*r.d),c,bev=0); m.box((s*(r.w-.3),4.3,0),(.6,.4,2*r.d),BRASS,bev=0); m.box((s*(r.w-.3),.35,0),(.6,.7,2*r.d),hexc('2f5f58'),bev=0); k=int(2*r.d//6); [m.box((s*(r.w-.42),2.3,-r.d+3+i*(2*r.d-6)/(k-1)),(.2,2.8,4.0),mul(c,1.16),bev=0) for i in range(k)]; r.put('Trim',m)
def lobby():
    r=Room(20,16,20,.66); [r.lamp(x,15,z,(1,.95,.86)) for x in(-9,9) for z in(-6,7)]; r.shell('wtile','wfloor','wtile'); [r.hang(x,14.5,z) for x in(-9,9) for z in(-6,7)]; bays(r); m=Mesh()
    for e in(-1,1): m.box((e*4.1,6.2,0),(8.0,12.4,.9),hexc('7c5636')); m.box((e*4.1,8.7,.5),(5.6,4.6,.2),hexc('d6eef2'),bev=0); m.box((e*4.1,3.0,.5),(5.6,4.0,.25),hexc('966a42'),bev=.05); m.cyl((e*1.0,4.8,.6),(e*1.0,7.0,.6),.25,BRASS,n=8)
    r.put('Exit',m,T(0,0,16.2)@RY(180))
    n=36
    for s in(-1,1):                         # forty to a wall would be too many, so there are four, and one of them is a sore point
        for i in range(4):
            k=n+i+(4 if s>0 else 0); m=Mesh(); hook(m,X(),k,(PAINTR,TEALY,hexc('3f78b8'),hexc('e0a63e'))[(k*3)%4],k!=41); r.put('Brooms',m,T(s*19.3,0,(-8.8+i*3.9))@RY(-90*s))
        m=Mesh(); m.box((0,9.1,-.1),(16.4,.9,.5),hexc('7a5236')); r.put('Brooms',m,T(s*19.4,0,-3.0)@RY(-90*s))
    m=Mesh(); sign(m,X(),4,3.2); r.put('Signs',m,T(19.1,5.6,(-8.8+3.9))@RY(-90)@RZ(-5),True)
    m=Mesh(); sign(m,X(),0,7.2); r.put("Signs",m,T(-15.9,9.6,-15.7),True); m=Mesh(); sign(m,X(),3,7.2); r.put("Signs",m,T(15.9,9.6,-15.7),True); m=Mesh(); sign(m,X(),1,9.0); r.put('Signs',m,T(0,15.0,15.1)@RY(180),True)
    d=Mesh()                                # his desk, with one thing on it
    d.box((0,3.1,0),(8.4,.5,3.8),hexc('9a6338')); [d.box((s*3.0,1.5,0),(2.0,3.0,3.2),hexc('7c4c2a')) for s in(-1,1)]; [d.box((s*3.0,y,1.65),(1.6,.8,.15),hexc('a56d40'),bev=0) for s in(-1,1) for y in(.8,1.9)]; [d.ball((s*3.0,y,1.8),(.14,.14,.1),BRASS,6,4) for s in(-1,1) for y in(.8,1.9)]; sign(d,T(0,4.3,1.2)@RX(-12),7,3.6); d.box((2.8,3.5,.2),(1.3,.3,1.3),WHITE,bev=0); pail(d,T(-3.1,3.35,.1),.6,.9); r.put('Desk',d,T(-15.2,0,10.6)@RY(125))
    m=Mesh(); sign(m,X(),6,6.4); r.put('Signs',m,T(-19.6,11.0,10.6)@RY(90),True); m=Mesh(); shelf(m,X(),8.0,3,2); r.put('Shelf',m,T(18.3,0,10.8)@RY(-90))
    m=Mesh(); aframe(m,X()); r.put('Signs2',m,T(-9.5,0,-9.5)@RY(28)); m=Mesh(); aframe(m,X()); r.put('Signs2',m,T(9.5,0,-9.5)@RY(-28)); m=Mesh(); mopset(m,X()); r.put('Signs2',m,T(12.6,0,12.6)@RY(200))
    m=Mesh(); m.poly([(-4.6,.06,12.4),(4.6,.06,12.4),(4.6,.06,8.0),(-4.6,.06,8.0)],hexc('7a2f26'),flat=True); m.poly([(-4.1,.08,12.0),(4.1,.08,12.0),(4.1,.08,8.4),(-4.1,.08,8.4)],hexc('b8473a'),flat=True); r.put('Floor2',m); save_room(r,'sweep_lobby')
# where the towers of buckets stand: [x, z, how many, color]
TOWERS=((-27,-16,7,0),(-30,-2,9,1),(-27,13,8,2),(-29,27,7,0),(27,-16,8,2),(30,-2,7,0),(27,13,9,1),(29,27,8,2))
def stack(n,k,seed=0):
    """a tower of buckets, each one upside down in the last. It falls over around its foot."""
    m=Mesh(); q=random.Random(seed); C=(STEELY,PAIL,hexc('d2604a'))
    for i in range(n):
        r=2.3-.03*i; h=2.5; c=C[(k+i)%3] if i%3 else C[k]
        with m.at(T(q.uniform(-.16,.16),i*2.15,q.uniform(-.16,.16))@RY(q.randrange(360))): m.lathe([(r,0),(r*.78,h),(0,h+.01)],c,14); m.ring((0,.06,0),r,.16,mix(c,WHITE,.4),14,5); m.ring((0,h*.66,0),r*.86,.07,mul(c,.7),14,4); m.ball((r*.94,.5,0),(.16,.3,.3),STEELD,6,4); m.ball((-r*.94,.5,0),(.16,.3,.3),STEELD,6,4)
    return m
def office():
    r=Room(36,37.5,36,.60); [r.lamp(x,24,z,(1,.95,.86),1.15) for x in(-14,14) for z in(-22,0,24)]; r.lights+=[(0,14,-30,(.8,1,.95),1.0)]
    r.shell('wtile','wfloor','wtile'); [r.hang(x,23,z) for x in(-14,14) for z in(-22,0,24)]; bays(r); band(r,19.0,1.6,PAINTR)
    # the whole back wall washes itself
    spots={}; m=Mesh(); m.box((0,20.6,-35.6),(66,1.2,2.4),STEELD); m.box((0,35.0,-35.6),(70,1.6,2.6),STEELD)
    for s in(-1,1):
        r.parts['Brush%s'%('L' if s<0 else 'R')]=brush_(9.2,4.6); spots['Brush%s'%('L' if s<0 else 'R')]=(s*22.5,11.4,-37.2,0)
        m.box((s*12.4,17.5,-35.8),(1.6,35,2.4),STEELY); m.box((s*33.8,17.5,-35.8),(1.6,35,2.4),STEELY); joints(m,[(s*33.8,26.5,-34.6),(s*12.4,26.5,-34.6)],.8,TEALY); [m.cyl((s*(15+k*4.5),26.5,-34.6),(s*(15+k*4.5),25.0,-33.9),.5,BRASS,r2=.8,n=10) for k in range(4)]
    r.parts['BrushT']=brush_(6.6,4.0,PAINTR,hexc('ffe6b0')); spots['BrushT']=(-22.5,28.4,-37.2,0); r.parts['BrushU']=brush_(6.6,4.0,PAINTR,hexc('ffe6b0')); spots['BrushU']=(22.5,28.4,-37.2,0)
    glare(m,T(0,25.6,-36.4),2.55); r.put('Wash',m)
    g=Mesh()                                # his face over the lift has a mustache too
    with g.at(T(0,22.9,-30.6)@S(6.0)): g.merge(stache())
    r.parts['BigStache']=Mesh(); b=Mesh(); 
    with b.at(S(6.2)): b.merge(stache())
    r.parts['BigStache']=b; spots['BigStache']=(0,24.6,-31.6,0)
    for i,(x,z,n,k) in enumerate(TOWERS): r.parts['Tower%d'%i]=Mesh(); r.parts['Tower%d'%i].merge(stack(n,k,i)); spots['Tower%d'%i]=(x,0,z,0)
    for s in(-1,1):
        for i,z in enumerate((-8.5,6.0,20.5)): m=Mesh(); shelf(m,X(),11,i+(4 if s>0 else 0),3); r.put('Shelf',m,T(s*34.2,0,z)@RY(-90*s))
    for k,(x,y,z,t,w) in enumerate(((-35.5,24.6,6,90,12),(35.5,24.6,6,-90,12),(-35.5,24.6,-14,90,10),(35.5,24.6,24,-90,10))): m=Mesh(); sign(m,X(),(3,0,1,7)[k],w); r.put('Signs',m,T(x,y,z)@RY(t),True)
    for x,z,t in((-21,-27,30),(21,-27,-30),(-20,31,150),(20,31,-150)): m=Mesh(); aframe(m,X(),1.15); r.put('Signs2',m,T(x,0,z)@RY(t))
    m=Mesh(); mopset(m,X()); r.put('Signs2',m,T(-18.5,0,-31)@RY(20)); m=Mesh(); mopset(m,X(),hexc('d2604a')); r.put('Signs2',m,T(18.5,0,-31)@RY(-20))
    m=Mesh(); n=36; RR=14.5
    for i in range(n):
        a,b=2*PI*i/n,2*PI*(i+1)/n
        for q0,q1,c in((RR,RR-.8,BRASS),(RR-.8,RR-1.5,hexc('7a4c2a'))): m.poly([(q1*math.sin(a),.05,q1*math.cos(a)),(q0*math.sin(a),.05,q0*math.cos(a)),(q0*math.sin(b),.05,q0*math.cos(b)),(q1*math.sin(b),.05,q1*math.cos(b))],c,flat=True)
    r.put('Floor2',m); save_room(r,'sweep_office',spots)
def lift():
    """a mop bucket on a chain, with a wringer for a roof. On the lift's own axes, the size of the usual one, as in strongholds.py"""
    Z=X(((1,0,0),(0,0,-1),(0,1,0)),(0,0,0)); nodes=[]
    def node(name,f):
        o=Mesh(); m=Mesh(); f(m)
        with o.at(Z): o.merge(m)
        nodes.append(dict(name=name,mesh=o)); return len(nodes)-1
    DK=mul(PAIL,.72)
    def back(m):
        m.box((0,4.6,-6.9),(8.4,9.2,.3),PAIL,bev=0); [m.box((x,4.6,-6.7),(.3,9.2,.2),DK,bev=0) for x in(-3.0,-1.0,1.0,3.0)]; m.box((0,1.3,-6.68),(8.4,1.5,.25),hexc('a9dce8'),bev=0); [m.ball((-3.4+k*.85,2.1+.16*(k%3),-6.6),(.5,.42,.25),WHITE,10,6) for k in range(9)]; sign(m,T(0,6.0,-6.55),1,5.4)
    def body(m):
        m.sheets((0,-.02,-3.7),(8.4,.24,6.4),WHITE,'wtile',4.2); m.box((0,9.5,-3.7),(8.6,.7,6.4),STEELD); [m.cyl((x,9.15,-3.8),(x,9.05,-3.8),.9,GLOW,n=14) for x in(-2,2)]
        for s in(-1,1): m.box((s*4.3,4.6,-3.7),(.4,9.2,6.4),PAIL,bev=0); [m.box((s*4.05,4.6,z),(.15,9.2,.3),DK,bev=0) for z in(-5.6,-3.7,-1.8)]; m.cyl((s*3.9,3.6,-.8),(s*3.9,3.6,-6.6),.2,STEELY,n=9); m.box((s*4.0,1.3,-3.7),(.2,1.5,6.0),hexc('a9dce8'),bev=0)
    def frame_(m):
        for s in(-1,1):
            m.lathe([(1.55,0),(1.95,10.2)],PAIL,14) if 0 else None
            with m.at(T(s*6.1,0,.6)): m.lathe([(1.45,1.0),(1.9,10.4)],PAIL,14); m.ring((0,10.4,0),1.9,.2,mix(PAIL,WHITE,.4),16,6); m.ring((0,3.6,0),1.6,.12,DK,16,5); m.cyl((0,.6,0),(0,1.1,0),1.6,STEELD,n=14); m.ball((0,.55,0),(.6,.6,.6),INK,10,6); m.cyl((0,10.4,0),(0,22,0),.2,STEELD,n=7)
            for k in range(7): m.ring((s*6.1,11.4+k*1.0,.6),.42,.14,STEELY,10,5,'z' if k%2 else 'y')
        m.cyl((-5.4,11.6,.7),(5.4,11.6,.7),.95,STEELY,n=14); m.cyl((-5.4,13.2,.5),(5.4,13.2,.5),.85,STEELY,n=14); m.box((0,11.3,1.75),(9.0,1.5,.35),INK,bev=0); wheel(m,T(7.6,12.4,1.4)@RY(0),1.1,PAINTR); [m.box((s*5.5,12.4,.6),(.6,3.6,2.4),STEELD) for s in(-1,1)]
    def leaf(s):
        def f(m):
            m.box((s*5.5,4.5,-1.1),(4.0,9.0,.6),PAIL,bev=0); [m.box((s*5.5,y,-.75),(4.0,.35,.25),DK,bev=0) for y in(.35,3.1,8.7)]; m.box((s*3.62,4.5,-.8),(.22,9,.5),STEELY,bev=0)
            for z,q in((-.76,0),(-1.44,180)):
                with m.at(T(s*5.5,6.0,z)@RY(q)): m.ring((0,0,0),1.25,.2,STEELY,20,6,'z'); n=18; m.poly([(1.15*math.sin(-2*PI*i/n),1.15*math.cos(-2*PI*i/n),.02) for i in range(n)],[mix(hexc('9fd4e4'),hexc('f0fbff'),.5+.5*math.cos(2*PI*i/n+.6)) for i in range(n)],flat=True); [m.ball((a,b,.06),(c,c,.05),WHITE,8,5) for a,b,c in((-.5,-.6,.22),(-.1,-.75,.16),(.45,-.5,.2))]
        return f
    node('Back',back); node('Car',body); node('Frame',frame_); a=node('left-door-panel',leaf(-1)); b=node('right-door-panel',leaf(1)); nodes+=[dict(name='left-door',kids=[a]),dict(name='right-door',kids=[b])]
    for i in range(7): node('floor_light_%d'%(i+1),lambda m,i=i:m.ball((-3.6+i*1.2,11.3,2.0),(.42,.42,.2),WHITE,12,6))
    nodes.append(dict(name='lift',matrix=[1,0,0,0,0,0,-1,0,0,1,0,0,0,0,0,1],kids=[i for i,n in enumerate(nodes) if not n['name'].endswith('-panel')])); save('sweep_lift',nodes)
def front():
    """hung around the old door in the tunnel: the cleanest few feet of the whole Pass"""
    m=Mesh()
    for s in(-1,1):
        with m.at(T(s*10.9,0,1.0)): m.box((0,8.6,-.4),(3.2,17.2,1.2),TEALY); m.sheets((0,8.9,.3),(2.5,15.6,.3),WHITE,'wtile',2.6); m.box((0,17.5,-.2),(3.8,.8,2.0),BRASS); m.box((0,.5,0),(3.8,1.0,2.0),hexc('2f5f58'))
        broom(m,T(s*10.9,.2,2.2),3.0,13.0,PAINTR if s<0 else hexc('3f78b8')); aframe(m,T(s*9.4,0,7.6)@RY(-s*24),1.1); pail(m,T(s*13.9,0,3.4),1.3,2.0,STEELY if s<0 else PAIL,full=hexc('a9dce8')); pail(m,T(s*10.9,17.9,-.2),1.5,2.2,PAIL if s<0 else STEELY)
    with m.at(T(0,25.6,.6)):                # his own face, which he shines on Sundays
        m.cyl((0,0,-1.6),(0,0,.6),5.2,STEELY,n=26); m.ring((0,0,.6),5.0,.45,hexc('e6eef6'),28,7,'z'); m.poly([(4.6*math.sin(-2*PI*i/24),4.6*math.cos(-2*PI*i/24),.62) for i in range(24)],[mix(hexc('8fa0b8'),hexc('eef5fb'),.5+.5*math.cos(4*PI*i/24)) for i in range(24)],flat=True)
        for s in(-1,1):
            m.ball((s*1.9,.9,.8),(1.35,.8,.3),INK,14,6); m.ball((s*1.9,.85,.95),(1.05,.55,.3),WHITE,14,6); m.ball((s*1.7,.7,1.2),(.45,.42,.16),hexc('2f6a5c'),9,5); m.ball((s*1.9,1.35,.98),(1.2,.45,.34),hexc('8c9ab0'),12,6)
            with m.at(T(s*2.0,2.2,1.0)@RZ(s*16)): m.box((0,0,0),(3.0,.6,.6),hexc('6a3f22'),bev=.08)
        m.cyl((0,.9,.7),(0,-.5,2.4),.34,STEELY,r2=.42,n=10)
        with m.at(T(0,-1.5,.5)@S(3.6)): m.merge(stache())
        with m.at(T(0,3.9,-.4)@S(4.4)): m.merge(hat())
    G=Mesh()                                # a mat nobody has ever dared to stand on, and a floor that shines
    for a,b,y,c in((11.0,12.6,.07,hexc('9fc4c0')),(10.4,12.0,.085,hexc('cfe6e0'))): G.poly([(-a,y,1.6),(-a,y,b),(a,y,b),(a,y,1.6)],c,flat=True)
    for x in(-7.5,-4.5,5.5): G.poly([(x,.095,11.6),(x+1.1,.095,11.6),(x+4.0,.095,2.0),(x+2.9,.095,2.0)],hexc('eefaf6'),flat=True)
    for a,z0,z1,y,c in((4.9,2.4,7.2,.12,hexc('6e2a22')),(4.4,2.8,6.8,.14,hexc('c04a3a')),(3.9,3.2,6.4,.155,hexc('a83c30'))): G.poly([(-a,y,z1),(a,y,z1),(a,y,z0),(-a,y,z0)],c,flat=True)
    save('sweep_front',[dict(name='Front',mesh=m),dict(name='Mat',mesh=G)])
# ================================ the small things
def key():
    """the second key of the Broom Closet, with a mop at the end that you hold"""
    m=Mesh(); G=hexc('ffc94a'); m.cyl((0,-1.0,0),(0,-4.6,0),.24,G,n=10); m.box((.55,-4.2,0),(.95,.42,.34),G,bev=.05); m.box((.45,-3.2,0),(.75,.38,.34),G,bev=.05); m.ring((0,-1.05,0),.34,.13,mul(G,.8),12,5); m.cyl((0,-1.1,0),(0,-.4,0),.3,hexc('4a9a90'),n=10); m.box((0,-.25,0),(2.2,.42,.6),hexc('4a9a90'),bev=.05)
    for k in range(9): a=-1.0+k*.25; m.tube([(a,-.1,0),(a*1.35,1.0,.16*(k%2)),(a*1.7,2.1+.25*math.cos(k*1.7),.1)],.2,MOPY if k%2 else hexc('ddd2b4'),6)
    one('sweep_key',m)
def glove(m,x,c=WHITE):
    """a Toon's glove, and always the left one: 3 high, palm to +Z"""
    with m.at(x):
        m.ball((0,1.5,0),(.85,.95,.42),c,14,8); [m.ball((a,2.45+h,0),(.27,.62,.27),c,9,6) for a,h in((-.5,0),(.05,.14),(.58,-.02))]; 
        with m.at(T(.95,1.35,.05)@RZ(-52)): m.ball((0,.3,0),(.25,.6,.26),c,9,6)
        m.lathe([(.5,.1),(.56,.5),(.62,.75)],c,12); m.ring((0,.12,0),.56,.17,mul(c,.9),14,6); [m.box((a,1.5,-.42),(.07,.6,.06),INK,bev=0) for a in(-.3,0,.3)]
def bits():
    m=Mesh(); glove(m,X()); one('sweep_glove',m); m=Mesh(); glove(m,X(),hexc('ffd84a')); one('sweep_glove_b',m)
    m=Mesh(); P=hexc('ef7f9c'); m.ball((0,.55,0),(1.7,.55,1.7),P,18,8); m.ring((0,.55,0),1.68,.1,mul(P,.78),20,5); m.slab([(-.35,0),(.35,0),(.62,1.1),(-.62,1.1)],-.14,.14,mul(P,.9)) if 0 else m.box((0,.55,2.0),(.9,.22,1.0),mul(P,.9),bev=.05); m.box((0,1.05,.2),(1.5,.08,.5),CREAM,bev=0); one('sweep_cushion',m)
    m=Mesh(); B=hexc('f0a63a'); m.box((0,1.5,0),(2.3,3.0,.7),CREAM,bev=0); m.box((0,1.5,.38),(2.5,3.2,.12),B,bev=0); m.box((0,1.5,-.38),(2.5,3.2,.12),B,bev=0); m.box((-1.25,1.5,0),(.14,3.2,.84),mul(B,.8),bev=0); m.ball((0,1.75,.46),(.75,.75,.06),hexc('ffe27a'),14,6); [m.ball((s*.26,1.95,.53),(.1,.16,.04),INK,6,4) for s in(-1,1)]; m.tube([(-.4,1.6,.53),(-.2,1.38,.53),(.2,1.38,.53),(.4,1.6,.53)],.06,INK,5); m.box((0,.55,.46),(1.7,.36,.06),PAINTR,bev=0); one('sweep_book',m)
    m=Mesh(); m.cyl((-13,8.2,0),(13,8.2,0),.3,HANDLE,n=10); [m.cyl((x,8.2,0),(x,40,0),.14,INK,n=6,cap=False) for x in(-10,10)]; m.box((13.4,8.2,0),(.9,5.4,1.4),PAINTR,bev=.1)        # a dust sheet on a broom
    with m.at(T(13.9,8.2,0)@RZ(90)): bristles(m,5.2,1.6,1.2)
    n=24
    for i in range(n):
        x0,x1=-12+i,-11+i; z=lambda x:.3*math.sin(x*PI/3); y=lambda x:-6.2-.8*abs(math.sin(x*.8)); V=[(x0,y(x0),z(x0)),(x1,y(x1),z(x1)),(x1,8.0,z(x1)),(x0,8.0,z(x0))]; c=hexc('f2efe4') if i%2 else hexc('e4e0d2'); m.poly(V,c,flat=True); m.poly(V[::-1],mul(c,.8),flat=True)
    for x,y,a,c in((-9,4.8,1.6,hexc('b79a7a')),(9.4,-3.6,2.0,hexc('a8b08a')),(-8.2,-3.9,1.2,hexc('d89a6a')),(8.6,5.2,1.1,hexc('c8a0b0'))): m.poly([(x+a*(1+.25*math.sin(5*t))*math.sin(-t),y+a*(1+.25*math.sin(5*t))*math.cos(-t),.42) for t in(2*PI*k/20 for k in range(20))],c,flat=True)
    one('sweep_banner',m); m=Mesh(); pail(m,X(),1.6,2.4); one('sweep_pail',m)
if __name__=='__main__': first.OUT_=OUT_; [f() for f in(head,vacuum,brooms,pile,print_,bubble,lobby,office,lift,front,key,bits) if len(sys.argv)<3 or f.__name__ in sys.argv[2:]]
