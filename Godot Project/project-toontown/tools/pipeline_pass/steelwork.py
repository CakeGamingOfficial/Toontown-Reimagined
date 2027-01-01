"""What the Cogs' ironwork is made of: the game's own Cog HQ steel, painted metal, and the cabin's logs.
build.py and cabin.py both build with these."""
import os,sys
sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','pitchfork_place'))
import kit
from kit import *
TEX.clear()
HQ='../../cog_hq/'; LOGS='../../tunnels/'
for k,f,t in(('rock','rock.png',18.0),('mud','mud.png',20.0),('steel','steel.png',16.0),('planks','planks.png',8.0),('molten','molten.png',34.0),('metal','metal.png',7.0),
    ('rust',HQ+'sellbot_lobby_1.png',8.0),('bolt',HQ+'sellbot_factory_exterior_6.png',4.0),('iron4',HQ+'sellbot_factory_exterior_8.png',8.0),('grey',HQ+'sellbot_factory_exterior_14.png',6.0),
    ('works',HQ+'sellbot_factory_exterior_18.png',1.0),('yard',HQ+'sellbot_lobby_3.png',1.0),('timber',LOGS+'timber.png',7.0),('rings',LOGS+'rings.png',1.0),('board',LOGS+'planks.png',9.0)): TEX[k]={'file':f,'tile':t}
IRON,DARK,BRASS,RUST,WOOD,INK,AMBER=map(hexc,('9aa4b4','525a6a','e0a63e','c0703e','b98249','1b1c24','ffcf6a'))
WHITE=(255,255,255); RED=hexc('ff4a32'); HOT=hexc('ffe2a0'); GLOW=hexc('fff0b0'); LOG,LOGD,LOGE=hexc('d98e46'),hexc('8a5527'),hexc('e8c18c')
DOOR_W,DOOR_H=16.0,13.0
class Mesh(kit.Mesh):
    """everything bare is painted metal, and every box of any size has its edges worn bright"""
    def poly(s,pts,col,mat='plain',nrm=None,uv=None,flat=False,vert=False): kit.Mesh.poly(s,pts,col,'metal' if mat=='plain' else mat,nrm,uv,flat,vert)
    def box(s,c,d,col,mat='plain',top=None,vert=False,skip='',bev=None):
        small=min(d)
        if bev is None: bev=0 if small<.9 or mat!='plain' or skip else min(.28,small*.17)
        if not bev: return kit.Mesh.box(s,c,d,col,mat,top,vert,skip)
        h=[v/2 for v in d]; i=[v-bev for v in h]; lite=mix(col,WHITE,.30); low=mul(col,.72); p=lambda sx,sy,sz,k:tuple(c[a]+(sx,sy,sz)[a]*(h[a] if a==k else i[a]) for a in range(3))
        for k in range(3):
            for g in(-1,1):
                u,v=[a for a in range(3) if a!=k]; P=[]
                for a,b in((-1,-1),(1,-1),(1,1),(-1,1)): q=[0,0,0]; q[k],q[u],q[v]=g,a,b; P.append(p(*q,k))
                if cross(sub(P[1],P[0]),sub(P[2],P[0]))[k]*g<0: P=P[::-1]
                s.poly(P,(top or col) if k==1 and g>0 else col,mat,vert=vert)
        for k in range(3):                     # the worn edges
            u,v=[a for a in range(3) if a!=k]
            for a in(-1,1):
                for b in(-1,1):
                    P=[]
                    for e,f in((-1,u),(1,u),(1,v),(-1,v)): q=[0,0,0]; q[k],q[u],q[v]=e,a,b; P.append(p(*q,f))
                    n=cross(sub(P[1],P[0]),sub(P[2],P[0])); out=[0,0,0]; out[u],out[v]=a,b
                    if dot(n,out)<0: P=P[::-1]
                    s.poly(P,low if (u==1 and a<0) or (v==1 and b<0) else lite,mat)
        for a in(-1,1):
            for b in(-1,1):
                for e in(-1,1):
                    P=[p(a,b,e,k) for k in range(3)]; n=cross(sub(P[1],P[0]),sub(P[2],P[0])); s.poly(P if dot(n,(a,b,e))>0 else P[::-1],lite if b>0 else low,mat)
    def sheets(s,c,d,col,mat='rust',size=None):
        """a box covered in whole riveted sheets, so that no rivet is ever cut in half"""
        x,y,z=c; a,b,e=[v/2 for v in d]; size=size or TEX[mat]['tile']; r=lambda v:max(1,int(round(v/size)))
        for P,w,h in(([(-a,-b,e),(a,-b,e),(a,b,e),(-a,b,e)],d[0],d[1]),([(a,-b,-e),(-a,-b,-e),(-a,b,-e),(a,b,-e)],d[0],d[1]),([(a,-b,e),(a,-b,-e),(a,b,-e),(a,b,e)],d[2],d[1]),([(-a,-b,-e),(-a,-b,e),(-a,b,e),(-a,b,-e)],d[2],d[1]),
                ([(-a,b,e),(a,b,e),(a,b,-e),(-a,b,-e)],d[0],d[2]),([(-a,-b,-e),(a,-b,-e),(a,-b,e),(-a,-b,e)],d[0],d[2])):
            s.poly([(x+p[0],y+p[1],z+p[2]) for p in P],col,mat,uv=[(0,r(h)),(r(w),r(h)),(r(w),0),(0,0)])
    def cell(s,P,c,col=WHITE,mat='works',fx=False,fy=False):
        """one picture out of a sheet of sixteen. c: (u0,v0,u1,v1) in quarters of the sheet"""
        u0,v0,u1,v1=[v/4.0 for v in c]; u0,u1=(u1,u0) if fx else (u0,u1); v0,v1=(v1,v0) if fy else (v0,v1); s.poly(P,col,mat,uv=[(u0,v1),(u1,v1),(u1,v0),(u0,v0)])
    def brace(s,x,w,h,col=WHITE,back=True,light=False):
        """a riveted frame with a cross in it, like the doors of the old Cog HQ elevators. It looks along +Z and its foot is at 0."""
        c=(2.22,.02,3.16,.96) if light else (.02,1.03,.96,1.96)
        for turn in((0,180) if back else (0,)):
            with s.at(x@RY(turn)):
                for sx in(0,1):
                    for sy in(0,1): x0,x1=(-w/2,0) if not sx else (0,w/2); y0,y1=(h/2,h) if not sy else (0,h/2); s.cell([(x0,y0,0),(x1,y0,0),(x1,y1,0),(x0,y1,0)],c,col,'works',bool(sx),bool(sy))
    def log(s,a,b,r,col=LOG,end=LOGE,n=11):
        """a log with the grain running along it and rings on its ends"""
        d=sub(b,a); L=math.sqrt(dot(d,d)); y=unit(d); h=(1,0,0) if abs(y[0])<.9 else (0,0,1); z=unit(cross(h,y)); xx=cross(y,z); t=TEX['timber']['tile']; seed=(a[0]*.37+a[1]*.53+a[2]*.71)%1
        with s.at(X(tuple((xx[i],y[i],z[i]) for i in range(3)),a)):
            P=lambda j,v,k=1.0:(r*k*math.sin(2*math.pi*j/n),v,r*k*math.cos(2*math.pi*j/n))
            for j in range(n): s.poly([P(j,0),P(j+1,0),P(j+1,L),P(j,L)],col,'timber',nrm=[(P(q,0)[0],0,P(q,0)[2]) for q in(j,j+1,j+1,j)],uv=[(seed,j/n),(seed,(j+1)/n),(seed+L/t,(j+1)/n),(seed+L/t,j/n)])
            for v,g in((L,1),(0,-1)):
                Q=[P(j,v) for j in range(n)][::g]; s.poly(Q,end,'rings',uv=[(.5+.46*p[0]/r,.5+.46*p[2]/r) for p in Q])
    def bolts(s,pts,r=.3,col=IRON): [s.ball(p,(r,r,r*.7),col,8,5) for p in pts]
def plate(m,pts,z0,z1,col):
    """a flat shape, given in any order round"""
    m.slab(pts if sum(a[0]*b[1]-b[0]*a[1] for a,b in zip(pts,pts[1:]+pts[:1]))>0 else pts[::-1],z0,z1,col)
def gear(m,c,r,col,n=10,th=.8):
    """a wheel with thick teeth that narrow towards the tip, a raised rim, bolts and a hub"""
    n=max(8,int(n*.8)); O=[]; lite,low=mix(col,WHITE,.22),mul(col,.66)
    for i in range(n):
        a=2*math.pi*i/n; w=math.pi/n
        O+=[(a-w*.98,r*.78),(a-w*.56,r*.80),(a-w*.40,r*1.04),(a+w*.40,r*1.04),(a+w*.56,r*.80)]
    O=[(q*math.sin(-a),q*math.cos(-a)) for a,q in O]; k=len(O)
    with m.at(T(*c)):
        for i in range(k):
            a,b=O[i],O[(i+1)%k]; m.poly([(0,0,th*.8),(a[0],a[1],th*.8),(b[0],b[1],th*.8)],col); m.poly([(a[0],a[1],0),(b[0],b[1],0),(b[0],b[1],th*.8),(a[0],a[1],th*.8)][::1],low)
            if r>1.6: m.poly([(0,0,0),(b[0],b[1],0),(a[0],a[1],0)],low)
        G=20 if r>3 else 12
        R=lambda a,b,h0,h1,cc,g=G:[m.poly([(a*math.sin(-t0),a*math.cos(-t0),h0),(a*math.sin(-t1),a*math.cos(-t1),h0),(b*math.sin(-t1),b*math.cos(-t1),h1),(b*math.sin(-t0),b*math.cos(-t0),h1)][::-1],cc) for t0,t1 in((2*math.pi*j/g,2*math.pi*(j+1)/g) for j in range(g))]
        h=th*.8; R(r*.56,r*.62,h*1.35,h,low); R(r*.62,r*.72,h*1.35,h*1.35,lite); R(r*.72,r*.76,h*1.35,h,lite)
        m.cyl((0,0,h*.9),(0,0,h*1.6),r*.30,mul(col,.72),n=14); m.cyl((0,0,h*1.5),(0,0,h*1.85),r*.16,lite,n=10)
        if r>1.2: m.bolts([(r*.45*math.sin(a),r*.45*math.cos(a),h) for a in(math.pi*j/3 for j in range(6))],r*.065,low)
def glare(m,x,s):
    """a Cog's scowl in riveted steel: heavy brows, red eyes sunk in the dark and a grille for a mouth. It looks along +Z."""
    with m.at(x@S(s)):
        gear(m,(0,3.5,.35),1.75,BRASS,10,1.0)
        face=[(-2.2,-2.5),(2.2,-2.5),(3.2,-1.3),(3.3,1.5),(2.7,2.5),(-2.7,2.5),(-3.3,1.5),(-3.2,-1.3)]; m.slab(face,.5,1.75,hexc('7c8698'),hexc('4d5565')); m.slab([(a*.90,b*.90) for a,b in face],1.75,1.92,hexc('a3adbd'),hexc('d3dae4'),back=False)
        m.box((0,2.35,1.35),(5.9,.85,1.7),hexc('6a7486')); m.bolts([(k*2.45,2.35,2.2) for k in(-1,0,1)],.24,BRASS)
        for k in(-1,1):
            m.ball((k*1.45,.52,1.95),(1.12,.86,.22),INK,14,6); m.ball((k*1.45,.50,2.08),(.86,.60,.26),RED,14,6); m.ball((k*1.32,.44,2.3),(.32,.28,.13),HOT,8,4)
            with m.at(T(k*1.55,1.34,2.15)@RZ(k*21)): m.box((0,0,0),(2.9,.74,.85),hexc('5c6577'))
            m.box((k*3.25,-.1,1.2),(.7,1.7,1.0),hexc('6a7486')); m.bolts([(k*2.75,-1.7,1.92)],.22,BRASS)
        m.slab([(-.34,-.55),(.34,-.55),(0,.35)],1.9,2.35,hexc('8893a5')); m.box((0,-1.42,1.92),(4.1,1.25,.25),INK)
        for i in range(6): m.box((-1.62+i*.65,-1.42,2.08),(.36,1.2,.26),hexc('dfe4ec') if i%2 else hexc('c3cbd6'))
        m.box((0,-.74,2.05),(4.5,.26,.5),hexc('5c6577')); m.box((0,-2.12,2.05),(4.5,.28,.5),hexc('5c6577'))
def stripes(m,x0,x1,z0,z1,y=.06,n=None):
    """warning stripes on the floor"""
    n=n or int((x1-x0)/1.6); w=(x1-x0)/n; d=z1-z0
    m.poly([(x0,y,z1),(x1,y,z1),(x1,y,z0),(x0,y,z0)],hexc('33353f'),flat=True)
    for i in range(0,n): a=x0+i*w; b=min(x1,a+w*.5+w*.35); m.poly([(a,y+.02,z1),(a+w*.5,y+.02,z1),(b,y+.02,z0),(b-w*.5,y+.02,z0)],hexc('f2bd3c'),flat=True)
def beacon(m,c,s=1.0):
    """a red lamp in a cage"""
    with m.at(T(*c)@S(s)):
        m.lathe([(1.15,0),(1.15,.35),(.95,.5),(0,.5)],BRASS,14); m.ball((0,1.0,0),(.72,.95,.72),RED,12,8); m.ball((.18,1.25,.35),(.3,.42,.35),HOT,8,5); m.ring((0,1.05,0),.9,.09,DARK,14,5)
        for a in(0,90,180,270): r=math.radians(a); m.tube([(.9*math.cos(r),.4,.9*math.sin(r)),(.9*math.cos(r),1.5,.9*math.sin(r)),(0,2.15,0)],.09,DARK,5)
def dial(m,x,r,turn=40):
    """a round gauge with its needle nearly in the red"""
    with m.at(x):
        m.cyl((0,0,0),(0,0,.45),r,BRASS,n=20); m.cyl((0,0,.4),(0,0,.5),r*.84,hexc('fbf3dc'),n=20)
        for i in range(7):
            with m.at(RZ(110-i*36.7)): m.box((0,r*.66,.52),(r*.10,r*.22,.06),RED if i>4 else INK)
        with m.at(RZ(-turn)): m.slab([(-r*.09,-r*.15),(r*.09,-r*.15),(0,r*.6)],.52,.62,hexc('c8362c'))
        m.ball((0,0,.55),(r*.14,r*.14,r*.1),DARK,8,5)
def joints(m,pts,r,col,flange=1.35):
    """a pipe with a collar and bolts at every bend, in the rusty paint of the Factory's"""
    m.tube(pts,r,col,12)
    for a,b in zip(pts,pts[1:]):
        d=unit(sub(b,a)); L=math.sqrt(dot(sub(b,a),sub(b,a)))
        for t in((r*1.5,L-r*1.5) if L>r*5 else (L/2,)): c=add(a,sc(d,t)); m.cyl(sub(c,sc(d,.32)),add(c,sc(d,.32)),r*flange,mul(col,.78),n=12)
# --- the lift --------------------------------------------------------------------------------------
def lattice(m,x,w,h,n,r=.11,col=IRON):
    """bars that cross, like the gates of old lifts"""
    s=w/n; k=max(1,int(round(h/s)))
    with m.at(x):
        for i in range(-k,n):
            for g in(1,-1):
                p0,p1=(i*s,0.0),((i+k)*s,h); lo,hi=max(0,p0[0]),min(w,p1[0])
                if hi-lo<.05: continue
                f=lambda u:(u-p0[0])/(k*s)*h; a,b=(lo,f(lo)),(hi,f(hi)); a,b=((a[0] if g>0 else w-a[0]),a[1]),((b[0] if g>0 else w-b[0]),b[1]); m.cyl((a[0],a[1],.10*g),(b[0],b[1],.10*g),r,col if g>0 else mul(col,.8),n=5,cap=False)
def car():
    """the lift. The foot of its doorway is the origin and it runs back along -Z. The back is low, since the ride is watched from there."""
    m=Mesh(); w,d,h=7.4,14.0,12.6; P=w-.8
    m.sheets((0,-.45,-d/2),(w*2,.9,d),WHITE,'iron4',7.0); m.sheets((0,-1.4,-d/2),(w*2+.9,1.2,d+.9),WHITE,'bolt',2.4); stripes(m,-w+.2,w-.2,-1.7,-.15,.05,9)
    for s in(-1,1):
        for z in(-.8,-d+.8):
            m.sheets((s*P,h/2,z),(1.6,h,1.6),WHITE,'bolt',2.1); m.box((s*P,.7,z),(2.1,1.4,2.1),DARK); m.box((s*P,h-.7,z),(2.1,1.4,2.1),DARK); m.bolts([(s*P+a,y,z+b*1.06) for a in(-.6,.6) for y in(.7,h-.7) for b in(-1,1)],.2,BRASS)
        for i in range(3):
            z=-.8-(i+.5)*(d-1.6)/3; L=(d-1.6)/3-(1.0 if i!=1 else 0); z+=(0 if i==1 else (-.5 if i==0 else .5)); m.brace(T(s*P,.1,z)@RY(90),L,4.3)
        m.box((s*P,4.65,-d/2),(1.0,.7,d-2.6),BRASS); lattice(m,T(s*P,5.0,-d+1.6)@RY(-90),d-3.2,h-6.6,7)
        m.sheets((s*P,h,-d/2),(1.9,1.7,d),WHITE,'rust',3.5)
        m.cyl((s*(P-1.15),3.5,-1.8),(s*(P-1.15),3.5,-d+1.8),.2,BRASS,n=8); [m.cyl((s*P,3.5,z),(s*(P-1.15),3.5,z),.13,BRASS,n=6) for z in(-2.6,-7,-11.4)]
        m.cyl((s*4.4,-1.8,-3.5),(s*4.4,-4.2,-3.5),1.0,IRON,n=12); m.cyl((s*4.4,-4.0,-3.5),(s*4.4,-6.0,-3.5),.55,BRASS,n=10); m.cyl((s*4.4,-1.8,-10.5),(s*4.4,-4.2,-10.5),1.0,IRON,n=12); m.cyl((s*4.4,-4.0,-10.5),(s*4.4,-6.0,-10.5),.55,BRASS,n=10)
    # the low back, with a rail to hold
    for s in(-1,1): m.brace(T(s*2.95,.05,-d+.8),5.8,1.5)
    m.box((0,1.8,-d+.8),(w*2-3.0,.6,.9),BRASS)
    # the head of the front, which looks down at whoever is riding, and the arch over the back
    m.sheets((0,h,-.8),(w*2-3.4,1.7,1.5),WHITE,'rust',3.6); m.sheets((0,h+.1,-d+.8),(w*2-3.4,1.2,1.3),WHITE,'bolt',2.1)
    for s in(-1,1): plate(m,[(s*(w-1.6),h-.4),(s*(w-1.6),h-3.4),(s*(w-2.2),h-3.2),(s*(w-4.6),h-.9),(s*(w-4.8),h-.4)],-d+.5,-d+1.1,hexc('8b95a4'))
    # the roof and its four lamps
    m.sheets((0,h+1.0,-d/2),(w*2+.4,.5,d+.4),WHITE,'iron4',7.0)
    for x in(-3.1,3.1):
        for z in(-4.0,-10.0): m.cyl((x,h+.45,z),(x,h+.8,z),1.35,BRASS,n=18); m.cyl((x,h+.40,z),(x,h+.5,z),1.1,GLOW,n=18)
    with m.at(T(0,h-.1,-1.5)@RY(180)): glare(m,X(),.72)
    # the winch on top, its drum of cable and the wheels that turn it
    m.sheets((0,h+2.0,-d/2),(6.4,1.6,6.4),WHITE,'bolt',2.6); m.cyl((-2.6,h+4.6,-d/2),(2.6,h+4.6,-d/2),1.5,hexc('b98a52'),n=18); [m.ring((x,h+4.6,-d/2),1.52,.13,hexc('6b5232'),18,5,'x') for x in(-2.0,-1.5,-1.0,-.5,0,.5,1.0,1.5,2.0)]
    for s in(-1,1):
        with m.at(T(s*2.6,h+4.6,-d/2)@RY(90*s)): gear(m,(0,0,0),2.5,BRASS,12,.7)
        m.sheets((s*3.9,h+3.9,-d/2),(.7,3.4,2.0),WHITE,'bolt',2.0); m.cyl((s*1.5,h+5.9,-d/2),(s*1.5,h+262,-d/2),.2,hexc('2b2c35'),n=6,cap=False); beacon(m,(s*5.4,h+1.3,-2.0),1.0); beacon(m,(s*5.4,h+1.3,-d+2.0),1.0)
    # where a Cog would stand to drive it
    with m.at(T(w-2.5,0,-2.7)@RY(-90)):
        m.sheets((0,2.1,0),(1.9,4.2,1.1),WHITE,'bolt',2.0); m.box((0,4.3,.2),(2.3,.8,1.7),DARK); dial(m,T(0,3.0,.5),.72,70); [m.ball((x,4.75,.45),(.24,.2,.24),c,8,5) for x,c in((-.7,RED),(0,AMBER),(.7,hexc('6fd07a')))]; m.cyl((0,4.5,-.2),(0,6.3,.4),.12,IRON,n=6); m.ball((0,6.4,.43),.34,hexc('d2483a'),10,6)
    return m
def bars():
    """the gate. Shut, its two halves make one scowling wheel. Both sides are finished, since the ride is seen from behind."""
    o=[]; H=11.6
    for s,n in((-1,'GateL'),(1,'GateR')):
        m=Mesh(); lo,hi=.12,DOOR_W/2-.1; mid=s*(lo+hi)/2; W=hi-lo
        for x in(lo+.3,hi-.3): m.box((s*x,H/2,0),(.6,H,.7),BRASS)
        for y in(.35,3.6,H-.3): m.box((mid,y,0),(W,.6,.62),BRASS)
        for g in(1,-1): m.brace(T(mid,.6,.12*g)@RY(0 if g>0 else 180),W-1.2,2.75,WHITE,False)
        lattice(m,T(min(s*lo,s*hi)+.6,3.9,0),W-1.2,H-4.5,4,.12,hexc('b4bdca')); m.bolts([(s*x,y,g*.38) for x in(lo+.3,hi-.3) for y in(.35,3.6,7.2,H-.3) for g in(-1,1)],.17,IRON)
        R=3.0; cy=7.4; k=10                     # half of the wheel, and one eye
        for g in(1,-1):
            with m.at(RY(0 if g>0 else 180)):
                q=s*g; f=lambda a,r,z:(q*r*math.sin(a),cy+r*math.cos(a),z); pt=lambda *v:v if q<0 else v[::-1]
                for i in range(k):
                    a,b=math.pi*i/k,math.pi*(i+1)/k; m.poly(pt((0,cy,.62),f(a,R*.84,.62),f(b,R*.84,.62)),hexc('8b95a6')); m.poly(pt(f(a,R*.84,.72),f(a,R,.72),f(b,R,.72),f(b,R*.84,.72)),BRASS); m.poly(pt(f(a,R,.72),f(a,R,0),f(b,R,0),f(b,R,.72)),mul(BRASS,.7)); m.poly(pt(f(a,R*.84,.62),f(a,R*.84,.72),f(b,R*.84,.72),f(b,R*.84,.62)),mul(BRASS,.6)) 
                for i in range(5):
                    with m.at(T(0,cy,0)@RZ(-q*(18+i*36))): m.box((0,R+.25,.36),(.95,.8,.66),BRASS)
                m.ball((q*1.15,cy+.35,.68),(.85,.62,.16),INK,12,6); m.ball((q*1.1,cy+.32,.78),(.64,.44,.18),RED,12,6); m.ball((q*1.0,cy+.28,.93),(.22,.2,.09),HOT,8,4)
                with m.at(T(q*1.25,cy+1.02,.8)@RZ(q*21)): m.box((0,0,0),(2.1,.55,.5),hexc('4d5565'),bev=.1)
                m.box((q*.95,cy-1.15,.68),(1.8,.85,.14),INK); [m.box((q*(.3+j*.5),cy-1.15,.76),(.3,.8,.16),hexc('dfe4ec')) for j in range(4)]
        o.append(dict(name=n,mesh=m))
    return o
def landing(P,x):
    """the front of the lift: two riveted towers, a name board and the biggest wheel the Cogs had, with a scowl on it"""
    m=Mesh(); a=DOOR_W/2+2.5; H=DOOR_H
    for s in(-1,1):
        m.sheets((s*a,9.6,0),(4.6,19.2,4.2),WHITE,'rust',4.6); m.box((s*a,1.1,0),(5.8,2.2,5.4),DARK); m.box((s*a,19.6,0),(5.8,1.6,5.4),DARK); m.box((s*a,20.8,0),(4.8,.9,4.4),IRON); m.bolts([(s*a+u,y,2.75) for u in(-2.1,2.1) for y in(1.1,19.6)],.38,BRASS)
        m.sheets((s*(DOOR_W/2+.35),H/2,.4),(.9,H,4.2),WHITE,'bolt',2.4); beacon(m,(s*a,21.2,0),1.5)
        m.brace(T(s*a,8.4,2.14),3.7,8.6,WHITE,False); dial(m,T(s*a,6.0,2.1),1.45,35 if s<0 else 82)
        m.cyl((s*a,2.2,2.9),(s*a,4.2,2.9),.55,BRASS,n=12) ; m.ball((s*a,4.3,2.9),.62,BRASS,10,6)
        joints(m,[(s*(a+4.3),0,1.1),(s*(a+4.3),14.5,1.1),(s*(a+2.0),16.6,1.1)],.95,hexc('b0663a')); joints(m,[(s*(a+6.4),0,.9),(s*(a+6.4),22.5,.9),(s*(a-1.0),24.6,.4)],.7,hexc('8f9aab'))
    m.sheets((0,H+1.1,.3),(DOOR_W+1.0,2.2,4.0),WHITE,'bolt',2.2)
    m.box((0,H+5.0,-.2),(21.5,5.6,2.8),hexc('6a7486')); m.box((0,H+5.0,1.15),(19.6,4.0,.4),INK,bev=.1); m.bolts([(u,y,1.3) for u in(-10.3,-5,0,5,10.3) for y in(H+2.5,H+7.5)],.26,BRASS)
    gear(m,(0,H+12.2,-1.1),6.6,hexc('8d98aa'),12,2.0); gear(m,(0,H+12.2,.6),4.6,BRASS,14,.7); glare(m,T(0,H+11.6,.9),1.28)
    for s in(-1,1): gear(m,(s*8.6,H+9.6,-.6),2.7,BRASS,10,1.0); gear(m,(s*12.2,H+12.6,-.9),2.2,hexc('b0663a'),10,.9)
    stripes(m,-DOOR_W/2,DOOR_W/2,-.1,2.5,.07,10); m.box((0,.02,3.0),(DOOR_W+1,.18,.9),IRON)
    with m.at(T(15.6,0,6.6)@RY(-22)):           # the lever that calls it
        m.sheets((0,1.9,0),(2.4,3.8,2.0),WHITE,'bolt',2.2); m.box((0,4.0,0),(3.0,.7,2.6),DARK); dial(m,T(0,2.1,1.0),.8,60); m.box((0,4.45,0),(1.6,.35,.7),INK); m.cyl((0,4.3,0),(1.3,7.2,.0),.22,IRON,n=8); m.ball((1.35,7.35,0),.62,hexc('e04a3a'),12,8)
    P.put('landing',m,x)
