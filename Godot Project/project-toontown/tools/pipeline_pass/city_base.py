"""What every part of the Cog Nation city shares: its measures, its light and the pieces it is laid out with. city.py makes the city itself
and hard_sell.py a district in it. A district makes its own City and hands it over with lay_out(), so that the pieces go there."""
import sys,os
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from place import *
from city_track import TRACK,RT,RAIL,FLAT,STOPS,TICK
for k,t in(('drawers',10.0),('lino',20.0),('windows',26.0),('pave',22.0),('oil',14.0)): TEX[k]={'file':k+'.png','tile':t}
TAPE,CREAM,STEEL,DIM=hexc('d8352f'),hexc('fbf3dc'),hexc('8d98aa'),hexc('5b6478'); GOLD=hexc('f0b542'); ROAD=hexc('6c7488')
WARM,MOLTEN,COOL=(1.0,.84,.58),(1.0,.50,.20),(.62,.76,1.0)
F=2.5                                                   # how much bigger the tower, the cavern and the skyline stand than they were drawn. What a Toon touches keeps its size.
PLAZA,BANK,LOT,EDGE,ARCH=475.0,590.0,1290.0,1600.0,1095.0          # the plaza, the far side of the moat, the middle of each district and the last step a Toon can take
GATE_Z,DECK_Z,FOOT_Z,HIGH=1664.0,1606.0,1416.0,110.0     # the gate, the top and the foot of the stairs and how high the balcony is
DISTRICTS=[(-160,0,'HARD SELL HEIGHTS'),(-118,1,'PENNY PINCHER PLACE'),(-62,2,'OBJECTION JUNCTION'),(-20,3,'CORNER OFFICE COMMONS'),(28,4,'BETA BLOCK')]; HIDEOUT,PLOT=152,64
TOWER=(0.0,-165.0); BIG=1.85*F; BK=BIG/1.5          # the tower was drawn at about half of its size
MID=(PLAZA+BANK)/2; RA,RB,RC,RD=BANK+13,BANK+37,1500.0,1524.0; MA,MB=786.0,806.0; RW=22.0; FZ=300.0; H_=90.0
PLAT=RAIL+2.6; J=FLAT/11.0          # how high a platform is, and what its angles were drawn with
#        # the middle of the moat and the two sides of the ring road
def pt(r,a): a=math.radians(a); return r*math.cos(a),r*math.sin(a)
class Near:
    """how close the track of the train comes to a spot"""
    def __init__(s):
        s.g={}
        for x,y,z in TRACK['path'][::3]: s.g.setdefault((int(x//80),int(z//80)),[]).append((x,y,z))
    def __call__(s,x,z,d,under=999): i,k=int(x//80),int(z//80); return any((x-a)**2+(z-c)**2<d*d and y<under for u in(-1,0,1) for v in(-1,0,1) for a,y,c in s.g.get((i+u,k+v),()))
by_track=Near()
def cell(x,z): return '%d_%d'%((x+2100)//420,(z+2100)//420)
def far_from(a,lst,d): return all(abs((a-b+180)%360-180)>=d for b in lst)
def inward(a): x,z=pt(1,a); return yaw(-x,-z)
class City(Place):
    """a place with so many lights that each corner of it only asks the near ones. A light may say how far it reaches."""
    CELL=150.0
    def ready(s):
        s.near={}
        for L in s.lights:
            x,y,z,c,k=L[:5]; far=L[5] if len(L)>5 else 330.0; R=4*math.sqrt(far); r=lambda v:range(int((v-R)//s.CELL),int((v+R)//s.CELL)+1)
            for i in r(x):
                for j in r(z): s.near.setdefault((i,j),[]).append((x,y,z,c,k,far))
    def glow(s,p):
        r=g=b=s.dark
        for x,y,z,c,k,far in s.near.get((int(p[0]//s.CELL),int(p[2]//s.CELL)),()):
            d=((p[0]-x)**2+(p[1]-y)**2+(p[2]-z)**2)/far
            if d<16: w=k/(1+d)-k/17; r+=w*c[0]; g+=w*c[1]; b+=w*c[2]
        return min(r,1.14),min(g,1.10),min(b,1.08)
    def put(s,key,m,x):
        """as before, but lit windows shine by themselves"""
        o=Mesh()
        with o.at(x): o.merge(m)
        for mat,g in o.parts.items(): g[1]=[tuple(int(min(255,v*max(k,.80 if mat=='windows' else 0))) for v,k in zip(c,s.glow(p))) for p,c in zip(g[0],g[1])]
        s.ck(key).merge(o)
P=City('cog_city'); P.dark=.47; PI=math.pi
def turned(V,toward):
    n=cross(sub(V[1],V[0]),sub(V[2],V[0])); c=[sum(v[i] for v in V)/len(V) for i in range(3)]; return dot(n,sub(toward,c))>=0
def face(key,V,col,mat,toward,uv=None):
    """a flat piece that is seen from a point"""
    ok=turned(V,toward); P.quad(key,V if ok else V[::-1],col,mat,(uv if ok else uv[::-1]) if uv else None)
def floor_(key,V,col,mat,lit=True):
    t=TEX.get(mat,{}).get('tile',7.0); ok=turned(V,(V[0][0],1e6,V[0][2])); V=V if ok else V[::-1]; C=col if isinstance(col,list) else [col]*len(V); C=C if ok else C[::-1]
    P.ck(key).poly(V,[P.lit(v,c) if lit else c for v,c in zip(V,C)],mat,flat=True,uv=[(v[0]/t,v[2]/t) for v in V])
def block(m,c,d,col,mat,cell=13.0,roof=None):
    """a box in small pieces, so that light falls off across it. The picture always comes out whole."""
    x,y,z=c; a,b,e=[v/2 for v in d]; t=TEX[mat]['tile']; r=lambda v:max(1,int(round(v/t)))
    for A,B,w in(((-a,e),(a,e),d[0]),((a,-e),(-a,-e),d[0]),((a,e),(a,-e),d[2]),((-a,-e),(-a,e),d[2])):
        n,k=max(1,int(math.ceil(w/cell))),max(1,int(math.ceil(d[1]/cell)))
        for i in range(n):
            for j in range(k): q=[(i,j),(i+1,j),(i+1,j+1),(i,j+1)]; m.poly([(x+A[0]+(B[0]-A[0])*u/n,y-b+d[1]*v/k,z+A[1]+(B[1]-A[1])*u/n) for u,v in q],col,mat,uv=[(r(w)*u/n,r(d[1])*(1-v/k)) for u,v in q])
    m.poly([(x-a,y+b,z+e),(x+a,y+b,z+e),(x+a,y+b,z-e),(x-a,y+b,z-e)],roof or DARK)
def scowl(m,x,s):
    """the same face as glare(), for things that are small or far away: a tenth of the work"""
    with m.at(x@S(s)):
        face_=[(-2.2,-2.5),(2.2,-2.5),(3.2,-1.3),(3.3,1.5),(2.7,2.5),(-2.7,2.5),(-3.3,1.5),(-3.2,-1.3)]; m.slab(face_,.5,1.9,hexc('939db0'),hexc('4d5565')); m.box((0,2.35,1.35),(5.9,.85,1.7),hexc('6a7486'),bev=0); m.box((0,-1.5,1.95),(4.3,1.5,.25),INK,bev=0)
        for i in range(5): m.box((-1.6+i*.8,-1.5,2.1),(.5,1.2,.2),hexc('dfe4ec'),bev=0)
        for k in(-1,1):
            m.ball((k*1.45,.5,1.95),(1.1,.84,.25),INK,8,4); m.ball((k*1.45,.48,2.1),(.84,.6,.28),RED,8,4)
            with m.at(T(k*1.55,1.34,2.15)@RZ(k*21)): m.box((0,0,0),(2.9,.74,.85),hexc('5c6577'),bev=0)
def bulb(m,c,s=1.0):
    """a red lamp, without the cage"""
    with m.at(T(*c)@S(s)): m.lathe([(1.15,0),(1.15,.4),(0,.45)],BRASS,9); m.ball((0,1.0,0),(.78,1.0,.78),RED,8,5)
# ---- light
for a in range(0,360,12): x,z=pt(MID,a); P.lights.append((x,-15,z,MOLTEN,1.15,420.0*F*F))
BITS={}
def bit(kind,x,z,turn,big=1.0): P.plan.setdefault('many',{}).setdefault(kind,[]).append([round(v,2) for v in(x,z,turn,big)+P.glow((x,9*big,z))])
def leaf_gear(m,c,r,col,th,n=10):
    """a gear with nothing on it, for trees and far away: a tenth of the work"""
    with m.at(T(*c)):
        low=mul(col,.66)
        for i in range(n):
            w=PI/n; q=lambda a,k:(k*r*math.sin(a),k*r*math.cos(a)); a=2*w*i; O=[q(a-w,.78),q(a-w*.5,1.03),q(a+w*.4,1.03),q(a+w*.62,.78),q(a+w,.78)]; m.poly([(0,0,th)]+[(u,v,th) for u,v in O][::-1],col); m.poly([(0,0,0)]+[(u,v,0) for u,v in O],low); [m.poly([(b[0],b[1],0),(b[0],b[1],th),(e[0],e[1],th),(e[0],e[1],0)],mul(col,.8)) for b,e in zip(O,O[1:])]
def lamppost(x,z,turn,big=1.0):
    """a street lamp with a scowl: it keeps an eye on you"""
    bit('Lamp',x,z,turn,big); P.box(x,6,z,2.6,12,2.6)
def lamp_():
    m=Mesh(); m.lathe([(1.7,0),(1.7,.8),(1.1,1.3),(.55,2.4),(.42,11.0),(.7,11.4),(0,11.5)],DARK,8); m.ring((0,2.4,0),.62,.18,BRASS,8,4)
    for s in(-1,1): m.tube([(0,10.9,0),(s*1.9,12.3,0),(s*3.5,11.9,0)],.26,DARK,7); m.cyl((s*3.5,11.9,0),(s*3.5,11.2,0),.4,BRASS,r2=1.45,n=12); m.ball((s*3.5,10.7,0),(1.05,1.0,1.05),hexc('fff2c0'),9,5)
    scowl(m,T(0,12.9,-.55),.5); return m
LAMPS=[]; TREES=[]
AVENUES=[(a,ARCH+4) for a,*_ in DISTRICTS]+[(HIDEOUT,ARCH+4),(90,FOOT_Z+1),(PLOT,LOT-H_)]
for a,r1 in AVENUES:
    r0=BANK+10; n=int(round((r1-r0)/50.0))
    for i in range(n+1):
        for s in(-1,1):
            x,z=pt(r0+(r1-r0)*i/n,a); q=(x,z,pt(1,a)); o=off(q,s*(RW+3.5)); LAMPS.append((o[0],o[1],inward(a)))
            if i<n: x,z=pt(r0+(r1-r0)*(i+.5)/n,a); q=(x,z,pt(1,a)); o=off(q,s*(RW+5)); TREES.append((o[0],o[1],inward(a),.8))
for r_,k,lo,hi in((PLAZA-14,10,0,360),(RB+7,7.5,0,360),(MB+6,5,0,360),(RC-7,3.6,96,444)):
    a=lo+k/2
    while a<hi: x,z=pt(r_,a); LAMPS.append((x,z,inward(a))) if far_from(a,[b for b,_ in AVENUES],math.degrees((RW+9)/r_)) else None; a+=k
LAMPS=[l for l in LAMPS if not by_track(l[0],l[1],15,40)]
P.lights+= [(x,11,z,WARM,.95,250.0) for x,z,_ in LAMPS]
for a in range(0,360,15):
    c=COOL
    for b,i,_ in DISTRICTS:
        if abs((a-b+180)%360-180)<20: c=mix((1,1,1),tuple(v/190.0 for v in JACKETS[i]),.75)
    for r,y,k in((606,30,.95),(616,110,.9),(640,215,.85),(690,335,.8)): x,z=pt(r*F,a); P.lights.append((x,y*F,z,c,k,2400.0*F*F))
    x,z=pt(480*F,a); P.lights.append((x,60*F,z,c,.42,2600.0*F*F))
for a in range(0,360,40): x,z=pt(430*F,a); P.lights.append((x,620*F,z,(.60,.50,.92),.85,11000.0*F*F))
P.lights+= [(s*45*F,y*BIG,TOWER[1]+66*BIG,c,k,2600.0*F*F) for s in(-1,1) for y,c,k in((22,WARM,.9),(84,WARM,.7),(140,(1,.9,.8),.85),(200,(1,.86,.74),1.5),(262,WARM,1.25))]+[(s*111*BK,y*BK,TOWER[1],COOL,.8,2900.0*F*F) for s in(-1,1) for y in(60,180,315)]+[(0,y*BK,TOWER[1]-105*BK,COOL,.8,2900.0*F*F) for y in(60,180,315)]+[pt(RT+14,a)[:1]+(PLAT+9,)+pt(RT+14,a)[1:]+(WARM,.95,300.0) for a,_ in STOPS]+[pt(RT+14,a+e)[:1]+(9,)+pt(RT+14,a+e)[1:]+(WARM,.7,420.0) for a,_ in STOPS for e in(-7*J,7*J)]+[(x,y+14,z,WARM,.75,900.0) for x,y,z in TRACK['path'][::34]]
P.lights+= [(s*36,HIGH+18,GATE_Z-28,WARM,1.0,420.0) for s in(-1,1)]+[(s*30,HIGH*f+12,FOOT_Z+(DECK_Z-FOOT_Z)*f,WARM,.8,500.0) for s in(-1,1) for f in(.08,.3,.52,.74,.95)]+[(s*120,y,GATE_Z-60,(.9,.86,1),.16,5200.0) for s in(-1,1) for y in(60,190,320)]+[(s*58,HIGH*.5,DECK_Z-34,(1,.72,.5),.9,420.0) for s in(-1,1)]; P.ready()
def lay_out(place):
    global P
    P=place
