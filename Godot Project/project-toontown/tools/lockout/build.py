"""The models of The Lockout, the mini-boss behind the UNDERGROUND ASSETS door of Pipeline Pass.
python build.py "<assets/cog_nation>"     Panda's Python will do. Run paint.py first. Add names to make only those.
Writes lock_*.glb there and his head in assets/cogs/heads. It uses the shapes of The Pressure Point's own build.py, and everything
stands on its origin and looks along +Z. scenes/battle/lock_show.gd works the seven doors of his vault."""
import sys,os
sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','pressure_point'))
import build as first
from build import *
for k,f,t in(('vwall','vault_wall.png',13.0),('vfloor','vault_floor.png',9.0),('vface','vault_face.png',1.0),('vbrass','vault_brass.png',1.0),('vsign','vault_signs.png',1.0),('vtag','vault_tags.png',1.0)): TEX[k]={'file':f,'tile':t}
GOLDY,GOLDD,GOLDL,STEELY,STEELD,STEELL,NAVY,NAVYL,LINK,MAT=hexc('e2aa48'),hexc('9a6424'),hexc('ffe08a'),hexc('b4c2d6'),hexc('6e7f9a'),hexc('dfe8f2'),hexc('2e3f74'),hexc('4a62a8'),hexc('d9a044'),hexc('8a4f2c')
def sign(m,x,k,w,back=True):
    h=w/2; u,v=(k%2)*.5,(k//2)*.25
    with m.at(x):
        if back: m.box((0,0,-.12),(w+.3,h+.3,.24),hexc('5a3c28'),bev=0)
        m.poly([(-w/2,-h/2,.03),(w/2,-h/2,.03),(w/2,h/2,.03),(-w/2,h/2,.03)],WHITE,'vsign',flat=True,uv=[(u,v+.25),(u+.5,v+.25),(u+.5,v),(u,v)])
def tag(m,x,k,w=1.5):
    u,v=(k%2)*.5,((k//2)%2)*.5
    with m.at(x): m.poly([(-w/2,-w/4,0),(w/2,-w/4,0),(w/2,w/4,0),(-w/2,w/4,0)],WHITE,'vtag',flat=True,uv=[(u,v+.5),(u+.5,v+.5),(u+.5,v),(u,v)])
def hole(m,z,s=1.0,c=INK,d=.06):
    """a keyhole, flat on to +Z. s is half of how wide its top is."""
    n=16; m.poly([(s*math.sin(-2*PI*i/n),.35*s+s*math.cos(-2*PI*i/n),z) for i in range(n)],c,flat=True); m.poly([(-s*.95,-1.9*s,z+d*.1),(s*.95,-1.9*s,z+d*.1),(s*.45,.2*s,z+d*.1),(-s*.45,.2*s,z+d*.1)],c,flat=True)
def loop(m,w,h,r,c=STEELY,foot=0.0,n=12,k=8):
    """the shackle: two legs and a bow, standing on y=0"""
    m.tube([(-w,foot,0),(-w,h-w,0)]+[(-w*math.cos(PI*i/n),h-w+w*math.sin(PI*i/n),0) for i in range(1,n)]+[(w,h-w,0),(w,foot,0)],r,c,k)
def padlock(m,x,k=1.0,c=GOLDY,open_=False,shackle=STEELY):
    """4 wide and about 6 high, and its middle is the origin"""
    with m.at(x@S(k)):
        m.box((0,-.6,0),(4.0,3.4,1.5),c,bev=.28); m.box((0,-.6,.76),(3.2,2.6,.08),mul(c,1.12),bev=0); [m.ball((a*1.45,-.6+b*1.2,.8),(.17,.17,.1),GOLDL,6,4) for a in(-1,1) for b in(-1,1)]; m.cyl((0,-.4,.78),(0,-.4,.86),.95,mul(c,.72),n=18)
        with m.at(T(0,-.5,0)): hole(m,.9,.42)
        with m.at(T(0,1.0,0)@(T(-1.15,0,0)@RZ(0)@RY(-50)@T(1.15,.55,0) if open_ else X())): loop(m,1.15,2.3,.3,shackle,-.6 if not open_ else 0)
def chain(m,pts,r=.5,c=LINK):
    """links along a line, every other one on its side"""
    L=r*1.5; last=pts[0]; n=0; P=[]
    for a,b in zip(pts,pts[1:]):
        d=math.sqrt(sum((q-p)**2 for p,q in zip(a,b))); k=max(1,int(d/L)); P+=[(tuple(p+(q-p)*i/k for p,q in zip(a,b)),tuple((q-p)/d for p,q in zip(a,b))) for i in range(k)]
    for (p,u) in P:
        n+=1; h=(0,0,1) if abs(u[2])<.9 else (0,1,0); v=unit(cross(h,u)); w=cross(u,v); s=v if n%2 else w
        m.tube([tuple(p[i]+u[i]*r*.95*math.cos(t)+s[i]*r*.6*math.sin(t) for i in range(3)) for t in(2*PI*k/6 for k in range(7))],r*.2,c,3)
def swag(a,b,drop,n=10): return [tuple(p+(q-p)*i/n-(drop*4*(i/n)*(1-i/n) if j==1 else 0) for j,(p,q) in enumerate(zip(a,b))) for i in range(n+1)]
def onekey(m,x,c=GOLDY,k=1.0):
    """plain, flat, and the same as all the others. It hangs from the origin and is 2 long."""
    with m.at(x@S(k)): m.ring((0,-.32,0),.3,.1,c,6,3,'z'); m.box((0,-1.2,0),(.14,1.25,.1),c,bev=0); m.box((.16,-1.72,0),(.28,.14,.1),c,bev=0); m.box((.14,-1.45,0),(.22,.12,.1),c,bev=0)
def bunch(m,x,n=5,seed=0,k=1.0):
    q=random.Random(seed)
    with m.at(x@S(k)): m.ring((0,-.3,.1),.36,.06,STEELY,7,3,'z'); [onekey(m,T(0,-.5,.06*i)@RZ((i-(n-1)/2)*17+q.uniform(-5,5)),(GOLDY,GOLDL,hexc('c8883a'),STEELY)[q.randrange(4)]) for i in range(n)]
# ================================ him
def skin(m):
    for k,g in m.parts.items(): g[2]=[(.5+u*.3,.5+v*.3) for u,v in g[2]] if k=='metal' else g[2]
    return m
def head():
    """a padlock as wide as his shoulders. The bow on top looks like a bald head with one thin ring of hair left."""
    W,Hh,D=1.02,1.56,.50; f=Mesh(); b=Mesh(); tr=Mesh(); z=D; y0=.06; y1=y0+Hh; e=.16
    f.poly([(-W+e,y0,z),(W-e,y0,z),(W,y0+e,z-.02),(W,y1-e,z-.02),(W-e,y1,z),(-W+e,y1,z),(-W,y1-e,z-.02),(-W,y0+e,z-.02)],WHITE,'vface',flat=True,uv=[((x+W)/(2*W),1-(y-y0)/Hh) for x,y in((-W+e,y0),(W-e,y0),(W,y0+e),(W,y1-e),(W-e,y1),(-W+e,y1),(-W,y1-e),(-W,y0+e))])
    O=[(-W+e,y0),(W-e,y0),(W,y0+e),(W,y1-e),(W-e,y1),(-W+e,y1),(-W,y1-e),(-W,y0+e)]; n=len(O)
    for i in range(n):                      # the sides of it, rounded off at the back
        p,q=O[i],O[(i+1)%n]; cx,cy=0,y0+Hh/2; g=lambda p,k:(cx+(p[0]-cx)*k,cy+(p[1]-cy)*k)
        for (za,ka),(zb,kb) in(((z,1.0),(z-.10,1.05)),((z-.10,1.05),(-D+.10,1.05)),((-D+.10,1.05),(-D,.94))): A,B,C_,E=g(p,ka),g(q,ka),g(q,kb),g(p,kb); b.poly([(A[0],A[1],za),(E[0],E[1],zb),(C_[0],C_[1],zb),(B[0],B[1],za)],WHITE,'vbrass',flat=True,uv=[(.1,.2),(.1,.8),(.5,.8),(.5,.2)])
    b.poly([(cx+(p[0])*.94,y0+Hh/2+(p[1]-y0-Hh/2)*.94,-D) for p in O][::-1],WHITE,'vbrass',flat=True,uv=[(.5+.45*p[0],1-(p[1]-y0)/Hh) for p in O][::-1])
    with b.at(T(0,.85,-D-.01)@RY(180)): hole(b,.02,.2,mul(GOLDD,.6))
    tr.cyl((0,-.12,0),(0,.08,0),.42,GOLDD,n=14); [tr.cyl((s*.60,y1-.02,0),(s*.60,y1+.09,0),.25,GOLDD,n=12) for s in(-1,1)]
    # two rivets for ears, and a nose of a bolt that is a size too small
    for s in(-1,1): tr.cyl((s*1.05,y0+.95,0),(s*1.17,y0+.95,0),.22,GOLDY,n=10); tr.ball((s*1.18,y0+.95,0),(.06,.12,.12),STEELY,8,5)
    tr.cyl((0,y0+.80,D-.05),(0,y0+.80,D+.16),.11,GOLDY,r2=.13,n=8); tr.ball((0,y0+.80,D+.17),(.13,.13,.07),GOLDL,10,6)
    sh=Mesh(); loop(sh,.60,1.06,.155,STEELY,-.25,12,9); [sh.ball((s*.40*math.sin(.7),.98,.13),(.05,.05,.03),STEELL,5,3) for s in(-1,1)]
    save('lockout',[dict(name='Face',mesh=f),dict(name='Body',mesh=skin(b)),dict(name='Trim',mesh=skin(tr)),dict(name='Shackle',mesh=skin(sh),pos=(0,y1+.06,0))],OUT_+'/../cogs/heads','=../../cog_nation/tex/')
def ring():
    """ninety-nine keys, and not one label. It hangs from the origin, as big as a hula hoop."""
    m=Mesh(); R_=1.75; m.ring((0,-R_,0),R_,.1,STEELY,26,6,'z'); q=random.Random(4); m.box((0,-.02,0),(.5,.3,.36),GOLDD,bev=.04)
    for i in range(33):
        a=.55+(2*PI-1.1)*i/32; x,y=R_*math.sin(a),-R_+R_*math.cos(a); low=max(0,-math.cos(a)); 
        with m.at(T(x,y+.06,(i%3-1)*.13)@RZ(q.uniform(-16,16)+math.degrees(math.sin(a))*.28)@RX((i%3-1)*16)): onekey(m,X(),(GOLDY,GOLDL,hexc('c8883a'),STEELY,hexc('b87a4a'))[q.randrange(5)],.62+.12*q.random())
    one('lock_keyring',m); m=Mesh(); onekey(m,T(0,1,0)); one('lock_onekey',m)
def locks():
    m=Mesh(); padlock(m,X()); one('lock_padlock',m); m=Mesh(); padlock(m,X(),open_=True); one('lock_padlock_open',m)
    m=Mesh(); loop(m,.60,1.06,.155,STEELY,-.25,12,9); one('lock_loop',m)
    m=Mesh(); chain(m,[(-6,0,0),(6,0,0)],.5); one('lock_chain',m)
    m=Mesh(); m.cyl((-3.2,0,0),(3.2,0,0),.62,STEELY,n=14); m.cyl((3.1,0,0),(3.6,0,0),.62,STEELL,r2=.4,n=14); [m.box((x,-.1,-.3),(1.1,1.9,1.5),GOLDY,bev=.12) for x in(-1.8,1.2)]; m.box((-2.6,.75,.2),(.5,1.1,.4),GOLDD,bev=.05); m.ball((-2.6,1.4,.2),(.42,.42,.42),GOLDL,9,6); one('lock_bolt',m)        # a dead bolt
# ================================ the rooms
def bays(r,c=NAVY):
    for s in(-1,1):
        m=Mesh(); m.box((s*(r.w-.2),2.0,0),(.4,4.0,2*r.d),c,bev=0); m.box((s*(r.w-.34),4.15,0),(.68,.45,2*r.d),GOLDY,bev=0); m.box((s*(r.w-.34),.35,0),(.68,.7,2*r.d),mul(c,.7),bev=0); k=int(2*r.d//6); [m.box((s*(r.w-.46),2.25,-r.d+3+i*(2*r.d-6)/(k-1)),(.2,2.6,4.0),NAVYL,bev=0) for i in range(k)]; r.put('Trim',m)
def hooks(m,w,h,seed=0,step=1.72):
    """a board full of keys. Every label says the same thing."""
    q=random.Random(seed); m.box((0,0,-.2),(w+.9,h+.9,.4),hexc('6a4228'),bev=.06); m.box((0,0,0),(w+.1,h+.1,.1),hexc('a8713f'),bev=0); nx,ny=int(w/step),int(h/2.7)
    for j in range(ny):
        for i in range(nx):
            x=-w/2+step*(i+.5)+(w-nx*step)/2; y=h/2-.55-j*2.7; tag(m,T(x,y,.08),q.randrange(4),1.42); m.cyl((x,y-.52,.05),(x,y-.52,.42),.07,STEELL,n=6); 
            if q.random()<.9: bunch(m,T(x,y-.34,.26)@RZ(q.uniform(-9,9)),q.choice((1,1,2,3)),q.random(),.78)
def heap(m,x,n=60,r=3.4,h=2.4,seed=0):
    """lost keys"""
    q=random.Random(seed)
    with m.at(x):
        m.lathe([(r,0),(r*.72,h*.45),(r*.36,h*.84),(0,h)],lambda i,j:(GOLDD,mul(GOLDY,.8),hexc('b07a34'))[(i+j*2)%3],14)
        for i in range(n):
            t=q.random(); a=q.uniform(0,2*PI); e=r*(1-t)*.98; y=h*(1-((1-t))**1.25)*.98
            with m.at(T(e*math.sin(a),y+.12,e*math.cos(a))@RY(math.degrees(a))@RX(-58+q.uniform(-12,12))@RZ(q.uniform(-170,170))@T(0,1,0)): onekey(m,X(),(GOLDY,GOLDL,hexc('c8883a'),STEELY)[q.randrange(4)],1.15)
def drawers(m,x,w=7.0,h=8.4,seed=0):
    """a chest of drawers, and keys are coming out of all of them"""
    q=random.Random(seed)
    with m.at(x):
        m.box((0,h/2,0),(w,h,3.4),hexc('7c4c2a'),bev=.1); m.box((0,h+.15,.1),(w+.6,.45,4.0),hexc('96602f'),bev=.06)
        for j in range(4):
            y=1.15+j*(h-1.0)/4; o=(.1,.9,.0,1.5)[(j+seed)%4]; m.box((0,y,1.7+o/2),(w-.8,1.6,.3+o),hexc('b47c46'),bev=.05); m.ball((0,y,1.95+o),(.24,.24,.2),GOLDL,8,5)
            if o>.5: [onekey(m,T(-w*.36+k*.62,y+.75,1.9+o*.9)@RX(-22)@RZ(q.uniform(-20,20))@T(0,.5,0),(GOLDY,STEELY,GOLDL)[k%3],.9) for k in range(int(w*.72/.62))]
def lobby():
    r=Room(20,16,20,.62); [r.lamp(x,15,z,(1,.92,.78)) for x in(-9,9) for z in(-6,7)]; r.shell('vwall','vfloor','iron4'); [r.hang(x,14.5,z) for x in(-9,9) for z in(-6,7)]; bays(r); m=Mesh()
    for e in(-1,1):                         # the way back out, and even that has three locks on it
        m.box((e*4.1,6.2,0),(8.0,12.4,.9),hexc('7c4c2a')); m.box((e*4.1,8.9,.5),(5.8,4.6,.25),hexc('96602f'),bev=.05); m.box((e*4.1,3.2,.5),(5.8,4.4,.25),hexc('96602f'),bev=.05); m.cyl((e*1.0,4.8,.6),(e*1.0,7.0,.6),.25,GOLDY,n=8)
    for y,k in((9.6,.42),(8.0,.34),(3.6,.5)): padlock(m,T(0,y,1.0),k)
    r.put('Exit',m,T(0,0,16.2)@RY(180))
    for s in(-1,1): m=Mesh(); hooks(m,18.6,8.2,3 if s<0 else 8); r.put('Hooks',m,T(s*19.5,10.2,-2.6)@RY(-90*s))
    for k,x,w in((0,-15.0,8.4),(4,15.0,8.4)): m=Mesh(); sign(m,X(),k,w); r.put('Signs',m,T(x,9.4,-15.7),True)
    m=Mesh(); sign(m,X(),1,9.0); r.put('Signs',m,T(0,15.4,15.1)@RY(180),True)
    d=Mesh()                                # the desk. Nobody has sat at it since he lost the key to the chair
    d.box((0,3.1,0),(8.4,.5,3.8),hexc('9a6338')); [d.box((s*3.0,1.5,0),(2.0,3.0,3.2),hexc('7c4c2a')) for s in(-1,1)]; [d.box((s*3.0,y,1.65),(1.6,.8,.15),hexc('a56d40'),bev=0) for s in(-1,1) for y in(.8,1.9)]; sign(d,T(.3,4.4,1.1)@RX(-12),3,4.0); [padlock(d,T(s*3.0,y,1.95),.16) for s in(-1,1) for y in(.8,1.9)]; heap(d,T(-3.1,3.35,.2)@S(.3),26,3.2,2.4,2); d.ball((3.3,3.55,.4),(.55,.4,.55),GOLDY,12,6); d.ball((3.3,3.98,.4),(.14,.12,.14),STEELY,6,4)
    chain(d,swag((-4.1,2.2,1.9),(4.1,2.2,1.9),1.1),.3); r.put('Desk',d,T(-14.6,0,11.0)@RY(128))
    c=Mesh(); drawers(c,X(),6.6,8.4,1); r.put('Chest',c,T(17.4,0,10.6)@RY(-90)); m=Mesh(); sign(m,X(),7,5.6); r.put('Signs',m,T(19.6,12.2,10.6)@RY(-90),True) if 0 else None
    c=Mesh(); heap(c,T(0,0,0),46,2.6,1.9,5); r.put('Chest',c,T(13.6,0,13.0)); m=Mesh(); m.poly([(-4.6,.06,12.4),(4.6,.06,12.4),(4.6,.06,8.0),(-4.6,.06,8.0)],hexc('5a3420'),flat=True); m.poly([(-4.1,.08,12.0),(4.1,.08,12.0),(4.1,.08,8.4),(-4.1,.08,8.4)],MAT,flat=True)
    with m.at(T(0,.095,10.3)@RX(-90)@S(1.2)): hole(m,0,.8,hexc('5a3420'))
    r.put('Floor2',m); save_room(r,'lock_lobby')
# His seven doors: how wide and how high each hole is, where its leaf hangs, and how far back it is. The first one is round.
HOLES=((16.0,16.0,-1,4.2),(11.0,13.4,1,2.8),(8.6,11.0,-1,1.5),(6.8,8.8,1,.2),(5.2,6.8,-1,-1.1),(3.8,4.8,1,-2.4),(2.3,2.2,-1,-3.7))
BACK=-5.0
def wallhole(m,z,w,h,W,H_,c,th=.5,y0=.25):
    """a wall from -W/2 to W/2 and up to H_ with a hole in it that is w wide and h high"""
    m.box((0,(y0+h+H_)/2,z-th/2),(W,H_-h-y0,th),c,bev=0); [m.box((s*(w+W)/4,(y0+h)/2,z-th/2),((W-w)/2,y0+h,th),c,bev=0) for s in(-1,1)]
    for s in(-1,1): m.box((s*(w/2+.25),(h+y0)/2+.1,z+.05),(.5,h+.2,.5),GOLDY,bev=0)
    m.box((0,h+y0+.25,z+.05),(w+1.0,.5,.5),GOLDY,bev=0)
def vault(m):
    """the front of it, and the stairs of doorways behind. 22 wide and 21 high."""
    n=32; z=HOLES[0][3]; R_=8.0; cy=8.4; W,Hh=11.0,20.6
    def edge(t):
        s,c=math.sin(t),math.cos(t); k=min(W/abs(s) if abs(s)>1e-6 else 1e9,((Hh-cy) if c>0 else cy)/abs(c) if abs(c)>1e-6 else 1e9); return (k*s,cy+k*c,z)
    ang=sorted(set([2*PI*i/n for i in range(n)]+[math.atan2(s*W,q)%(2*PI) for s in(-1,1) for q in(Hh-cy,-cy)]))
    for a,b in zip(ang,ang[1:]+[2*PI]): m.poly([(R_*math.sin(b),cy+R_*math.cos(b),z),(R_*math.sin(a),cy+R_*math.cos(a),z),edge(a),edge(b)][::-1],STEELD,"siron",flat=True,uv=[(p[0]/6,-p[1]/6) for p in(edge(b),edge(a),(R_*math.sin(a),cy+R_*math.cos(a)),(R_*math.sin(b),cy+R_*math.cos(b)))])
    m.ring((0,cy,z+.1),R_+.5,.75,GOLDY,36,7,'z'); [m.ball(((R_+1.9)*math.sin(t),cy+(R_+1.9)*math.cos(t),z+.15) if abs((R_+1.9)*math.sin(t))<10.6 and cy+(R_+1.9)*math.cos(t)>.4 else (0,cy+R_+1.9,z+.15),(.42,.42,.3),GOLDL,7,4) for t in(2*PI*k/20 for k in range(20))]
    for s in(-1,1): m.box((s*(W+.5),10.5,0),(1.6,21,9.4),NAVY,bev=.12); m.box((s*(W+.5),21.2,0),(2.4,.9,10.2),GOLDY,bev=.08); m.box((s*(W+.5),.6,.1),(2.2,1.2,10.0),mul(NAVY,.7),bev=.08)
    m.box((0,20.9,0),(2*W,.9,9.2),NAVY,bev=0); m.box((0,22.6,3.6),(18,3.4,1.0),NAVY,bev=.15); sign(m,T(-5.9,22.6,4.15),0,5.4,False); sign(m,T(5.9,22.6,4.15),6,5.4,False); padlock(m,T(0,23.0,4.3),.72)
    # inside. Each wall has the next hole in it, and a floor in front of it.
    C=(None,hexc('3f5596'),hexc('a8413a'),hexc('3f8f86'),hexc('e8dcc0'),hexc('b98249'),hexc('7a5aa0')); pw,ph,pz=18.0,17.6,z-.05
    for i in range(1,7):
        w,h,s,zz=HOLES[i]; wallhole(m,zz,w,h,pw,ph,C[i]); m.box((0,.1,(zz+pz)/2),(pw,.22,pz-zz),mul(C[i],.8),bev=0); pw,ph,pz=w+1.2,h+.8,zz-.4
    m.box((0,1.6,BACK+.1),(5,3.4,.2),hexc('20160f'),bev=0); m.box((0,.1,-4.4),(4,.22,1.6),hexc('20160f'),bev=0)
def leaf(i):
    """one of the seven doors. Its hinge is the origin, and it is shut when it has not been turned."""
    w,h,s,zz=HOLES[i]; m=Mesh(); a=-s; cx=a*w/2; y0=.25
    if i==0:                                # the round one
        R_=8.0; cy=8.4; cx=a*(R_+.2)
        with m.at(T(cx,cy,0)):
            m.cyl((0,0,-.9),(0,0,.7),R_-.05,STEELY,n=32,mat='siron'); m.ring((0,0,.7),R_-.7,.5,STEELL,32,6,'z'); m.cyl((0,0,.7),(0,0,1.0),R_*.62,STEELD,n=28); m.ring((0,0,1.0),R_*.62,.3,GOLDY,28,6,'z')
            for k in range(12): t=2*PI*(k+.5)/12; m.cyl((R_*.66*math.sin(t),R_*.66*math.cos(t),.95),(R_*.9*math.sin(t),R_*.9*math.cos(t),.95),.42,GOLDY,n=10)
            for k in range(20): t=2*PI*k/20; m.ball(((R_-.7)*math.sin(t),(R_-.7)*math.cos(t),1.15),(.26,.26,.2),GOLDL,6,4)
            sign(m,T(0,-3.6,1.1),4,4.4,False)
        for y in(4.4,12.4): m.box((a*.6,y,.6),(3.0,1.5,1.1),GOLDD,bev=.12); m.cyl((0,y-1.1,.5),(0,y+1.1,.5),.5,GOLDY,n=10)
        return m
    if i==6:                                # the cat flap
        m.box((cx,y0+h/2,0),(w-.1,h-.1,.25),hexc('a8683a'),bev=.05); m.box((cx,y0+h*.5,.14),(w-.6,h-.6,.06),hexc('e0b070'),bev=0); [m.ball((cx+e*.42,y0+h*.66,.17),(.2,.24,.05),INK,7,4) for e in(-1,1)]; m.ball((cx,y0+h*.36,.17),(.34,.26,.05),INK,8,4); return m
    c=(None,NAVYL,RED,TEAL,hexc('f4f1e6'),hexc('c08a4e'))[i]
    m.box((cx,y0+h/2,0),(w-.1,h-.1,.45),c,bev=.08); far=a*(w-.9)
    if i==1: [m.box((cx,y0+h*q,.28),(w-1.6,h*.34,.2),mul(c,1.18),bev=.05) for q in(.27,.73)]; wheel(m,T(far*.82,y0+h*.5,.75),1.3,GOLDY); m.cyl((far*.82,y0+h*.5,.2),(far*.82,y0+h*.5,.7),.3,GOLDD,n=8); [m.ball((a*(.7 if e<0 else w-.7),y0+.7+k*(h-1.4)/5,.26),(.24,.24,.14),GOLDL,6,4) for e in(-1,1) for k in range(6)]
    if i==2: [m.box((cx+e*w*.21,y0+h*q,.28),(w*.34,h*.36,.2),mul(c,.82),bev=.05) for e in(-1,1) for q in(.27,.72)]; m.ball((far,y0+h*.48,.5),(.34,.34,.34),GOLDL,9,6); m.box((cx,y0+h*.9,.3),(w*.3,.5,.12),GOLDY,bev=0)
    if i==3: m.cyl((cx,y0+h*.72,.2),(cx,y0+h*.72,.34),1.3,hexc('ffe9a8'),n=18); m.ring((cx,y0+h*.72,.34),1.3,.2,GOLDY,20,5,'z'); [m.box((cx+e*1.2,y0+h*.28,.28),(1.7,h*.34,.18),mul(c,1.2),bev=.05) for e in(-1,1)]; m.ball((far,y0+h*.46,.5),(.3,.3,.3),GOLDL,9,6)
    if i==4: m.box((cx,y0+h*.64,.24),(w-.1,.14,.1),hexc('9aa4b4'),bev=0); [m.box((far,y0+h*q,.5),(.24,1.4,.5),STEELY,bev=.05) for q in(.46,.8)]; [m.box((cx+x,y0+h*y,.26),(.7,.55,.06),q,bev=0) for x,y,q in((.2,.84,DUCK),(1.0,.78,TAPE),(-.1,.5,TEAL))]        # a refrigerator
    if i==5: [m.box((cx,y0+h*q,.28),(w-.9,.2,.12),hexc('8a5a30'),bev=0) for q in(.2,.35,.5,.65,.8)]; padlock(m,T(far*.95,y0+h*.5,.5),.28)
    return m
def office():
    r=Room(36,37.5,36,.58); [r.lamp(x,24,z,(1,.93,.8),1.15) for x in(-14,14) for z in(-22,0,24)]; r.lights+=[(0,16,-28,(1,.85,.6),1.0),(-16,9,-12,(1,.86,.6),1.2)]
    r.shell('vwall','vfloor','iron4'); [r.hang(x,23,z) for x in(-14,14) for z in(-22,0,24)]; bays(r)
    # over the lift hangs the biggest padlock anybody has ever seen, with his own face on it
    m=Mesh(); z=-35.2; m.box((0,22.3,z),(19,13.0,2.6),GOLDY,bev=.9)
    with m.at(T(0,29.4,z-.2)): loop(m,5.6,7.6,1.25,STEELY,-1.5,14,10)
    m.poly([(-9,16.1,z+1.36),(9,16.1,z+1.36),(9,28.5,z+1.36),(-9,28.5,z+1.36)],WHITE,'vface',flat=True,uv=[(0,1),(1,1),(1,0),(0,0)]); r.put('BigLock',m)
    for s in(-1,1):                         # chains that hold it up, as if it might get away
        m=Mesh(); chain(m,swag((s*9.6,27.5,-34.2),(s*35.2,35.0,-34.2),3.0,12),1.15); chain(m,swag((s*9.6,18.0,-34.2),(s*35.2,24.5,-34.2),3.4,12),1.15); r.put('Chains',m)
    spots={}; fx=T(*FURN[:3])@RY(FURN[3]); m=Mesh(); vault(m); r.put('Vault',m,fx)
    for i,(w,h,s,zz) in enumerate(HOLES): r.parts['Door%d'%(i+1)]=leaf(i); p=fx.p((s*(w/2+(.2 if i==0 else 0)),0,zz+(.5 if i==0 else .12))); spots['Door%d'%(i+1)]=(p[0],p[1],p[2],FURN[3])
    w_=Mesh(); wheel(w_,X(),3.2,GOLDY,.13); [w_.ball((3.2*math.sin(2*PI*k/8),3.2*math.cos(2*PI*k/8),0),(.55,.55,.5),STEELL,8,5) for k in range(8)]; r.parts['Wheel']=w_; p=fx.p((0,9.6,6.1)); spots['Wheel']=(p[0],p[1],p[2],FURN[3])
    f=Mesh(); f.box((0,-1.1,0),(2.6,2.2,.2),hexc('a8683a'),bev=.05); f.box((0,-1.1,.12),(2.0,1.6,.06),hexc('e0b070'),bev=0); [f.ball((e*.42,-.8,.16),(.18,.22,.05),INK,7,4) for e in(-1,1)]; f.ball((0,-1.4,.16),(.3,.22,.05),INK,8,4); r.parts['Flap']=f; p=fx.p((0,3.2,5.05)); spots['Flap']=(p[0],p[1],p[2],FURN[3])
    # the walls: key boards, drawers, and heaps of what he could not find a hook for
    for s,zz,sd in((1,-14,3),(1,10,9),(-1,8,5),(-1,27,2)): m=Mesh(); hooks(m,18.4,8.2,sd); r.put("Hooks",m,T(s*35.5,13.4,zz)@RY(-90*s))
    for s,zz,sd in((1,-4,1),(1,20,2),(-1,18,3),(-1,31,0)): m=Mesh(); drawers(m,X(),7.0,7.0,sd); r.put('Chest',m,T(s*33.9,0,zz)@RY(-90*s))
    for x,zz,q,sd in((29,-29,1.5,1),(31,31,1.3,2),(-30,3,1.0,3),(31,6,.9,4)): m=Mesh(); heap(m,S(q),80,3.6,2.6,sd); r.put('Heap',m,T(x,0,zz))
    for k,(x,y,zz,t,w) in enumerate(((-35.5,25.0,18,90,12),(35.5,25.0,-2,-90,12),(35.5,25.0,22,-90,11),(20.5,11.0,-35.5,0,8.0))): m=Mesh(); sign(m,X(),(3,2,7,1)[k],w); r.put('Signs',m,T(x,y,zz)@RY(t),True)
    m=Mesh(); n=36; RR=14.5
    for i in range(n):
        a,b=2*PI*i/n,2*PI*(i+1)/n
        for q0,q1,c in((RR,RR-.8,GOLDY),(RR-.8,RR-1.5,mul(NAVY,.8))): m.poly([(q1*math.sin(a),.05,q1*math.cos(a)),(q0*math.sin(a),.05,q0*math.cos(a)),(q0*math.sin(b),.05,q0*math.cos(b)),(q1*math.sin(b),.05,q1*math.cos(b))],c,flat=True)
    r.put('Floor2',m); save_room(r,'lock_office',spots)
def lift():
    """a safe. You dial 1, 2, 3. On the lift's own axes, the size of the usual one, as in strongholds.py"""
    Z=X(((1,0,0),(0,0,-1),(0,1,0)),(0,0,0)); nodes=[]
    def node(name,f):
        o=Mesh(); m=Mesh(); f(m)
        with o.at(Z): o.merge(m)
        nodes.append(dict(name=name,mesh=o)); return len(nodes)-1
    def back(m): m.sheets((0,4.6,-6.9),(8.4,9.2,.3),WHITE,'vwall',8.4); sign(m,T(0,6.0,-6.65),5,5.6)
    def body(m):
        m.box((0,-.02,-3.7),(8.4,.24,6.4),hexc('a8413a'),bev=0); m.box((0,9.5,-3.7),(8.6,.7,6.4),STEELD); [m.cyl((x,9.15,-3.8),(x,9.05,-3.8),.9,GLOW,n=14) for x in(-2,2)]
        for s in(-1,1): m.sheets((s*4.3,4.6,-3.7),(.4,9.2,6.4),WHITE,'vwall',8.4); m.cyl((s*3.9,3.6,-.8),(s*3.9,3.6,-6.6),.2,GOLDY,n=9)
        for k in range(3): m.box((-2.6+k*.3,.25+k*.3,-6.0),(2.0,.3,1.0),GOLDL,bev=.05)
    def frame_(m):
        for s in(-1,1): m.sheets((s*6.1,5.6,.4),(3.6,11.2,2.8),WHITE,'siron',3.6); m.box((s*6.1,.6,.5),(4.2,1.2,3.4),NAVY,bev=.1); [m.ball((s*(6.1+e*1.3),y,1.85),(.3,.3,.2),GOLDL,7,4) for e in(-1,1) for y in(2.0,4.6,7.2,9.8)]; m.cyl((s*7.9,3.0,.9),(s*7.9,4.8,.9),.55,GOLDY,n=10); m.cyl((s*7.9,7.0,.9),(s*7.9,8.8,.9),.55,GOLDY,n=10)
        m.sheets((0,12.6,.4),(16.0,3.4,2.8),WHITE,'siron',4.0); m.box((0,11.3,1.75),(9.0,1.5,.35),INK,bev=0); m.box((0,14.5,.4),(16.8,.6,3.4),GOLDY,bev=.06); sign(m,T(0,13.2,2.0),5,3.4) if 0 else None
        for k,t in enumerate((-1,0,1)): m.cyl((t*4.6,13.2,1.7),(t*4.6,13.2,2.1),.85,GOLDY,n=16); m.cyl((t*4.6,13.2,2.05),(t*4.6,13.2,2.2),.6,STEELL,n=14); m.box((t*4.6,13.2+.3,2.25),(.12,.5,.08),RED,bev=0)
    def leaf(s):
        def f(m):
            m.sheets((s*5.5,4.5,-1.1),(4.0,9.0,.6),WHITE,'siron',4.5); m.box((s*5.5,8.7,-.75),(4.0,.4,.3),GOLDY,bev=0); m.box((s*5.5,.35,-.75),(4.0,.5,.3),GOLDY,bev=0)
            # half of the dial is on each door
            n=12; V=lambda q,z:[(s*3.5+s*q*math.sin(PI*i/n),5.0+q*math.cos(PI*i/n),z) for i in range(n+1)]
            for q,z,c in((2.5,-.72,GOLDD),(2.25,-.66,GOLDY),(1.75,-.60,INK),(.7,-.50,STEELL)): P=V(q,z); m.poly(P if s<0 else P[::-1],c,flat=True); P=V(q,-1.42-(z+.72)); m.poly(P[::-1] if s<0 else P,c,flat=True)
            for k in range(9): t=PI*(k+.5)/9; m.ball((s*3.5+s*2.0*math.sin(t),5.0+2.0*math.cos(t),-.62),(.12,.12,.07),WHITE,5,3)
            m.box((s*3.9,5.0,-.40),(.8,.34,.3),RED,bev=.05); m.box((s*3.62,1.5,-.8),(.22,3,.5),STEELL,bev=0)
        return f
    node('Back',back); node('Car',body); node('Frame',frame_); a=node('left-door-panel',leaf(-1)); b=node('right-door-panel',leaf(1)); nodes+=[dict(name='left-door',kids=[a]),dict(name='right-door',kids=[b])]
    for i in range(7): node('floor_light_%d'%(i+1),lambda m,i=i:m.ball((-3.6+i*1.2,11.3,2.0),(.42,.42,.2),WHITE,12,6))
    nodes.append(dict(name='lift',matrix=[1,0,0,0,0,0,-1,0,0,1,0,0,0,0,0,1],kids=[i for i,n in enumerate(nodes) if not n['name'].endswith('-panel')])); save('lock_lift',nodes)
def front():
    """hung around the old door in the tunnel: eleven padlocks, a chain, somebody's bike lock, and a note"""
    m=Mesh(); n=0
    for s in(-1,1):
        m.sheets((s*10.9,8.8,.6),(3.4,17.6,1.6),WHITE,'siron',3.4); m.box((s*10.9,17.9,.7),(4.0,.8,2.4),GOLDY,bev=.06); m.box((s*10.9,.6,.7),(4.0,1.2,2.4),NAVY,bev=.06)
        for y,k,q in((15.0,.62,-6),(11.4,.78,5),(7.6,.56,-4),(4.2,.74,7)): padlock(m,T(s*10.9,y,2.2)@RZ(q*s),k,(GOLDY,hexc('c8883a'),STEELY)[n%3]); n+=1
        chain(m,swag((s*12.8,16.6,1.4),(s*12.8,2.2,1.4),0,8),.55); chain(m,[(s*9.2,16.4,1.9),(s*12.6,13.2,2.3)],.42); chain(m,[(s*9.2,6.0,1.9),(s*12.6,9.4,2.3)],.42)
    chain(m,swag((-10.9,20.6,1.8),(10.9,20.6,1.8),1.5,14),.75); chain(m,swag((-12.5,24.2,1.0),(-5.4,23.0,1.2),.9,6),.6); chain(m,swag((5.4,23.0,1.2),(12.5,24.2,1.0),.9,6),.6)
    [padlock(m,T(x,y,2.5),k) for x,y,k in((-6.8,18.9,.5),(6.8,18.9,.5))]; n+=2
    with m.at(T(13.6,6.4,2.6)@RZ(-8)): m.tube([(1.9*math.sin(2*PI*i/20),2.9*math.cos(2*PI*i/20),.12*math.sin(6*PI*i/20)) for i in range(21)],.27,hexc('d84a9a'),7); m.box((0,-2.9,0),(1.5,.9,.8),INK,bev=.1); [m.box((-.45+.3*k,-2.9,.42),(.22,.5,.06),WHITE,bev=0) for k in range(4)]     # the bike lock
    with m.at(T(0,26.4,.4)):                # a padlock with his own face. It is the eleventh.
        m.box((0,0,0),(10.4,8.6,2.4),GOLDY,bev=.6); m.poly([(-4.8,-4.0,1.26),(4.8,-4.0,1.26),(4.8,4.0,1.26),(-4.8,4.0,1.26)],WHITE,'vface',flat=True,uv=[(0,1),(1,1),(1,0),(0,0)])
        with m.at(T(0,4.2,0)): loop(m,3.0,5.4,.75,STEELY,-.6,12,9)
    for s in(-1,1): onekey(m,T(s*14.4,19.8,.9)@RZ(s*20),GOLDL,4.2)
    with m.at(T(-9.6,0,6.6)@RY(26)):        # the note, on a board on the ground
        m.box((0,2.9,0),(6.2,3.5,.35),hexc('8a5a34'),bev=.05); sign(m,T(0,2.9,.22),2,5.7,False); [m.box((s*2.3,1.4,-.35),(.45,2.9,.35),hexc('6a4228'),bev=0) for s in(-1,1)]
    G=Mesh()
    for a,z0,z1,y,c in((4.9,2.4,7.2,.12,hexc('4a2c1c')),(4.4,2.8,6.8,.14,MAT)): G.poly([(-a,y,z1),(a,y,z1),(a,y,z0),(-a,y,z0)],c,flat=True)
    with G.at(T(0,.155,4.9)@RX(-90)): hole(G,0,.9,hexc('4a2c1c'))
    with G.at(T(7.6,0,9.0)@S(.5)): heap(G,X(),40,3.2,2.0,7)
    save('lock_front',[dict(name='Front',mesh=m),dict(name='Mat',mesh=G)])
# ================================ the small things
def key():
    """the last key of the Broom Closet, with a broom at the end that you hold"""
    m=Mesh(); G=hexc('ffc94a'); m.cyl((0,-1.0,0),(0,-4.6,0),.24,G,n=10); m.box((.55,-4.2,0),(.95,.42,.34),G,bev=.05); m.box((.5,-3.6,0),(.85,.34,.34),G,bev=.05); m.box((.4,-3.05,0),(.65,.3,.34),G,bev=.05); m.ring((0,-1.05,0),.34,.13,mul(G,.8),12,5); m.cyl((0,-1.1,0),(0,-.3,0),.28,hexc('c98a4a'),n=10); m.box((0,0,0),(2.7,.6,.7),hexc('c8402e'),bev=.08)
    for k in range(9): a=-1.2+k*.3; c=(hexc('e8b45a'),hexc('c98a34'))[k%2]; m.box((a*1.08,1.1,0),(.28,1.9+.12*(k%3),.6),c,bev=0)
    one('lock_key',m)
def mat():
    """the mat he keeps it under. Everybody does."""
    m=Mesh(); m.box((0,.07,0),(9.0,.14,5.0),hexc('4a2c1c'),bev=0); m.box((0,.15,0),(8.2,.04,4.2),MAT,bev=0)
    with m.at(T(0,.19,.2)@RX(-90)): hole(m,0,.8,hexc('4a2c1c'))
    [m.box((-4.2+k*.6,.05,s*2.7),(.2,.06,.5),hexc('c98a4a'),bev=0) for k in range(15) for s in(-1,1)]; one('lock_mat',m)
def party():
    """what was behind his doors all along"""
    for k,c in enumerate((TEAL,hexc('d8453a'),hexc('f0b43a'))):
        m=Mesh(); robot(m,X(),c)
        if k==0: m.cyl((0,2.2,2.4),(0,3.6,3.4),1.5,CREAM,n=14); m.ring((0,2.9,2.9),1.5,.2,RED,14,5); [m.cyl((e*2.9,2.0,.8),(e*.7,4.4,3.2),.13,hexc('c98a4a'),n=6) for e in(-1,1)]
        if k==1: m.cyl((2.6,2.2,1.0),(0,4.9,2.2),.2,GOLDY,n=8); m.cyl((0,4.9,2.2),(-.4,5.3,4.6),.24,GOLDY,r2=1.3,n=12)
        if k==2: [m.cyl((e*1.0,3.0,2.6),(e*1.25,3.0,2.6),1.3,GOLDL,n=16) for e in(-1,1)]
        one('lock_robot_%d'%(k+1),m)
    m=Mesh(); m.lathe([(1.5,0),(2.3,.9),(2.15,.95),(0,.8)],hexc('d9a45a'),16); m.lathe([(2.0,.85),(1.6,1.5),(.7,2.0),(0,2.25)],hexc('fffaf0'),14); [m.ball((1.75*math.sin(t),1.1,1.75*math.cos(t)),(.45,.35,.45),WHITE,7,4) for t in(2*PI*k/10 for k in range(10))]; m.ball((0,2.45,0),(.38,.38,.38),RED,9,6); one('lock_pie',m)
    m=Mesh(); n=14; k=8                     # a very small disco ball
    for i in range(k):
        for j in range(n): a,b=[PI*(i+e)/k for e in(0,1)]; u,v=[2*PI*(j+e)/n for e in(0,1)]; f=lambda t,p:(math.sin(t)*math.sin(p),math.cos(t),math.sin(t)*math.cos(p)); V=[f(b,u),f(b,v),f(a,v),f(a,u)]; V=V[:3] if i==0 else ([V[0]]+V[2:] if i==k-1 else V); m.poly(V,(hexc('eef5fb'),hexc('9fb4d0'),hexc('ffd6ec'),hexc('c8f0e4'),hexc('ffffff'))[(i*3+j*5)%5],flat=True)
    m.cyl((0,1,0),(0,1.25,0),.25,GOLDY,n=8); one('lock_disco',m)
    m=Mesh(); teddy(m,X()); one('lock_teddy',m); m=Mesh(); duck(m,X()); one('lock_duck',m)
    m=Mesh(); chain(m,[(-13,9.0,0),(13,9.0,0)],.6); [chain(m,[(x,9.2,0),(x,26,0)],.6) for x in(-11,11)]; [padlock(m,T(x,8.0,.3),.55,open_=True) for x in(-11,11)]; m.box((0,1.2,0),(24.4,12.4,.5),hexc('c8402e'),bev=.1); m.box((0,1.2,.28),(23.2,11.2,.12),CREAM,bev=0)
    for s in(-1,1): hole_=T(s*10.0,1.2,.38); 
    for s in(-1,1):
        with m.at(T(s*10.0,1.4,.36)): hole(m,0,.8,hexc('d8a040'))
    one('lock_banner',m)
if __name__=='__main__': first.OUT_=OUT_; [f() for f in(head,ring,locks,lobby,office,lift,front,key,mat,party) if len(sys.argv)<3 or f.__name__ in sys.argv[2:]]
