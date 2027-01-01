"""Lays out the Cog Nation city: a cavern with a moat of molten metal, a balcony to come in by, the plaza, the roads and Chairman Tower.
python city.py "<assets/cog_nation>"     Panda's Python will do. Run office_textures.py and city_textures.py first.
Godot's axes: X across, Y up, -Z ahead. The tower's plaza is the middle, the gate is at +Z, and every floor but the balcony's is flat at 0.
An angle goes round from +X by way of +Z, so that the gate is at 90."""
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
# ---- the cavern: rock over everything, held up by steel ribs that meet in one wheel
PROF=[(round(r*1.42),round(y*1.4)) for r,y in((606,-2),(612,60),(610,150),(594,240),(562,330),(506,420),(424,500),(322,566),(204,616),(90,644),(0,652))]
def rock_(i,a):
    r,y=PROF[i]; k=0 if i in(0,len(PROF)-1) else 1; g=bump(a*1.1,i*2.3,i)*17*k; return (max(0,r+g-4*k),y+g*.5*(i>4))
for n in range(72):
    a,b=n*5,n*5+5
    for i in range(len(PROF)-1):
        q=[(i,a),(i,b),(i+1,b),(i+1,a)]; V=[]
        for j,e in q: r,y=rock_(j,e%360); x,z=pt(r*F,e); V.append((x,y*F,z))
        V=V[:3] if i==len(PROF)-2 else V; s=18.0*3.2; U=[(e*10.5/s,-(PROF[j][1]*.7+(860-PROF[j][0]))/s) for j,e in q][:len(V)]; face('cave_%d'%(n//12),V,(132,124,176),'rock',(0,60,0),U)
for k in range(12):
    a=15+k*30; c=math.radians(a); side=(-math.sin(c),math.cos(c)); L=[(r-9,y-3) for r,y in PROF[:-2]]+[(85,890)]; W=11.0; p=lambda r,y,s:tuple(F*v for v in(r*math.cos(c)+side[0]*s,y,r*math.sin(c)+side[1]*s))
    for (r0,y0),(r1,y1) in zip(L,L[1:]):
        face('ribs_%d'%(k//3),[p(r0,y0,-W),p(r0,y0,W),p(r1,y1,W),p(r1,y1,-W)],(190,200,220),'rust',(0,60,0),[(0,0),(1,0),(1,5),(0,5)])
        for s in(-1,1): q=p(200,100,s*300); face('ribs_%d'%(k//3),[p(r0,y0,s*W),p(r0+9,y0+4,s*W),p(r1+9,y1+4,s*W),p(r1,y1,s*W)],(150,160,182),'rust',q,[(0,0),(1,0),(1,5),(0,5)])
    for i in(2,4,6): m=Mesh(); r,y=L[i]; ahead=math.degrees(math.atan2(y-90,r)); gear(m,(0,0,0),20,BRASS,12,5); P.put('ribs_%d'%(k//3),m,T(*p(r-.5,y,0))@S(F)@RY(inward(a))@RX(max(0,(i-2)*13)))
m=Mesh()
with m.at(RX(90)): gear(m,(0,0,0),58,hexc('6a7486'),16,8); gear(m,(0,0,7),40,BRASS,14,4); glare(m,T(0,-4,11)@RZ(180),8.0)
P.put('hub',m,T(0,882*F,0)@S(2.1*F))
for k in range(60):                                     # chains, and lamps that hang a long way down
    q=random.Random(k); a=q.uniform(0,360); r=q.uniform(200,610)
    if 78<a<102 or any(abs((a-b+180)%360-180)<6 for b,*_ in DISTRICTS) or 330<r<440: continue
    x,z=pt(r,a); top=912-(r/860.0)**2*462; y=q.uniform(170,420); m=Mesh(); m.cyl((0,y,0),(0,top,0),.6,INK,n=5,cap=False); m.lathe([(5.2,y-3),(4.6,y-1),(1.6,y+2),(0,y+2.6)],DARK,14); m.ball((0,y-3,0),(3.2,2.4,3.2),hexc('fff0b0'),12,7); P.put('chains',m,S(F)@T(x,0,z))
# ---- the skyline round the edge: offices as far as you can see
Q=random.Random(21)
def office(r,a,w,d,h,i,near,big=1.0,key=None,flip=0):
    """one office block. big is how much bigger it stands than it is drawn."""
    x,z=pt(r,a); m=Mesh(); coat=JACKETS[i] if i is not None else Q.choice(JACKETS); tint=mix((214,220,236),coat,.26); block(m,(0,h/2,0),(w,h,d),tint,'windows',26.0)
    for y in((.0,.62,1.0) if h>80 else (.0,1.0)): m.box((0,h*y+(1.6 if y==0 else 0),0),(w+2.4,3.2,d+2.4),DARK,bev=0)
    for s in(-1,1): m.box((s*(w/2+.1),h/2,d/2+.1),(2.2,h,2.2),mix(DIM,coat,.35),bev=0)
    top=Q.randrange(6)
    if top==0: block(m,(0,h+9,0),(w*.62,18,d*.62),tint,'windows',26.0); m.box((0,h+18.6,0),(w*.68,2,d*.68),BRASS,bev=0); m.cyl((0,h+19,0),(0,h+42,0),.8,IRON,r2=.2,n=6); m.ball((0,h+42,0),1.5,RED,8,6)
    elif top==1: scowl(m,T(0,h+w*.25,-d*.1),w*.085); bulb(m,(-w*.38,h+1.2,d*.3),2.2); bulb(m,(w*.38,h+1.2,d*.3),2.2)
    elif top==2: [(m.cyl((s*w*.24,h,0),(s*w*.24,h+22+6*s,0),w*.11,STEEL,n=12),m.cyl((s*w*.24,h+20+6*s,0),(s*w*.24,h+23+6*s,0),w*.14,BRASS,n=12),m.cyl((s*w*.24,h+23+6*s,0),(s*w*.24,h+23.4+6*s,0),w*.10,INK,n=12)) for s in(-1,1)]
    elif top==3: gear(m,(0,h+w*.20,0),w*.36,BRASS,12,3.5); m.box((0,h+2,0),(w*.5,4,8),DARK,bev=0)
    elif top==4: m.lathe([(w*.34,h),(w*.34,h+12),(w*.20,h+19),(0,h+22)],coat,14); m.cyl((0,h+21,0),(0,h+34,0),.6,BRASS,n=6)
    else: m.slab([(-w*.5,h),(w*.5,h),(w*.34,h+15),(-w*.34,h+15)],-d*.4,d*.4,mix(DARK,coat,.4)); bulb(m,(0,h+15,0),2.4)
    if near and h>58:                          # a tie down the front, as every one of them wears
        k=w*.10; plate(m,[(-k*.7,h-5),(k*.7,h-5),(k*.5,h-5-k*1.4),(-k*.5,h-5-k*1.4)],d/2+.2,d/2+1.3,coat); plate(m,[(-k*.5,h-5-k*1.4),(k*.5,h-5-k*1.4),(k,h*.45),(0,h*.45-k*1.3),(-k,h*.45)],d/2+.2,d/2+1.0,mul(coat,.86))
    P.put(key or 'sky_%02d'%(int(a%360)//20),m,T(x,0,z)@RY(inward(a)+flip)@S(big))
FALLS=(-139,-90,-41,4,176)
for near,r,step,h0,h1,w0,w1 in((1,1664,2.0,60,190,38,52),(0,1772,2.9,190,330,48,62),(0,1915,3.9,300,430,50,66),(0,2040,4.2,460,590,54,70)):
    big=1.28 if near else (1.75 if r<1800 else 2.5); a=99.5 if near else (99.0 if r<1800 else 92.0)
    while a<(440.5 if near else (441 if r<1800 else 449)):
        i=next((i for b,i,_ in DISTRICTS if abs((a-b+180)%360-180)<17),None); blocked=any(abs((a-f+180)%360-180)<(7.0 if r<1800 else 0) for f in FALLS)
        if not blocked: w=Q.uniform(w0,w1); office(r+Q.uniform(-2,4),a,w,Q.uniform(20,27),Q.uniform(h0,h1),i,near,big)
        a+=step*Q.uniform(.93,1.07)
for a in FALLS:                                         # molten metal out of the mouths of five great heads
    A=S(F)@T(*(pt(700,a)[0],0,pt(700,a)[1]))@RY(inward(a))@S(1.9); m=Mesh(); m.sheets((0,104,-6),(64,58,22),WHITE,'rust',9.0); glare(m,T(0,110,3),9.0); [gear(m,(s*40,100,0),15,BRASS,12,5) for s in(-1,1)]; m.box((0,80.6,8),(34,7,10),INK); m.box((0,75.5,10),(38,3.4,14),DARK)
    for s in(-1,1): m.sheets((s*25,38,-4),(9,76,16),WHITE,'bolt',4.5)
    m.lathe([(27,0),(27,6),(24,6.4),(23,2)],STEEL,24,sq=(1,.72)); P.put('falls',m,A@T(0,0,0)); k=Mesh()
    for b0,b1,z0,z1 in((78,70,14,18),(70,36,18,19),(36,2.6,19,19.5)):
        V=[A.p((-14,b1,z1)),A.p((14,b1,z1)),A.p((14,b0,z0)),A.p((-14,b0,z0))]; P.ck('molten_fall').poly(V,[WHITE]*4,'molten',flat=True,uv=[(0,-b1/34),(.8,-b1/34),(.8,-b0/34),(0,-b0/34)])
    V=[A.p((23*math.sin(2*PI*j/24),3.0,16.5*math.cos(2*PI*j/24))) for j in range(24)]; P.ck('molten_pool').poly(V,[WHITE]*24,'molten',flat=True,uv=[(v[0]/34,v[2]/34) for v in V])
# ---- the ground
LOTS=[(pt(LOT,a),JACKETS[i]) for a,i,_ in DISTRICTS]
def ground_tint(x,z):
    c=(196,204,220)
    for (lx,lz),k in LOTS: c=mix(c,mix(k,WHITE,.42),.62*(1-smooth(160,400,math.hypot(x-lx,z-lz))))
    return c
def ring_floor(key,R_,seg,mat,tint,y=0.0):
    for n in range(seg):
        for r0,r1 in zip(R_,R_[1:]):
            V=[(lambda o:(o[0],y,o[1]))(pt(r,(n+e)*360.0/seg)) for r,e in((r0,0),(r1,0),(r1,1),(r0,1))]; V=V[1:] if r0==0 else V; floor_('%s_%d'%(key,n*8//seg),V,[tint(v[0],v[2]) for v in V] if callable(tint) else tint,mat)
ring_floor('ground',[BANK+i*24.0 for i in range(48)]+[1790.0,1880.0,1990.0,2120.0,2260.0],264,'pave',ground_tint); ring_floor('plaza',[PLAZA*i/20.0 for i in range(21)],120,'pave',(226,230,240))
for r0,r1,c in((PLAZA-3,PLAZA,GOLD),(142*F,145*F,GOLD),(157*F,158.6*F,TAPE),(BANK,BANK+3,GOLD)): ring_floor('bands',[r0,r1],240,'plain',c,.07)
for n in range(192):                                    # the moat
    a,b=n*1.875,n*1.875+1.875; A,B=pt(1,a),pt(1,b); w=lambda q,r,y:(q[0]*r,y,q[1]*r); key='moat_%d'%(n//32); u=lambda r:[(a*r*.01745/8,0),(b*r*.01745/8,0),(b*r*.01745/8,3),(a*r*.01745/8,3)]
    face(key,[w(A,PLAZA,0),w(B,PLAZA,0),w(B,PLAZA,-44),w(A,PLAZA,-44)],(230,214,210),'rust',w(A,2000,0),[(round(a/1.875)*1.0,0),(round(a/1.875)+1.0,0),(round(a/1.875)+1.0,3),(round(a/1.875)*1.0,3)])
    face(key,[w(A,BANK,0),w(B,BANK,0),w(B,BANK,-44),w(A,BANK,-44)],(230,214,210),'rust',(0,0,0),[(round(a/1.875)*1.25,0),((round(a/1.875)+1)*1.25,0),((round(a/1.875)+1)*1.25,3),(round(a/1.875)*1.25,3)])
    V=[w(A,PLAZA,-30),w(A,BANK,-30),w(B,BANK,-30),w(B,PLAZA,-30)]; ok=turned(V,(0,1e6,0)); V=V if ok else V[::-1]; P.ck('molten_pool').poly(V,[WHITE]*4,'molten',flat=True,uv=[(v[0]/34,v[2]/34) for v in V])
# ---- the roads, and the bridges that carry them over the moat
ROADS=[(a,BANK-3,r1) for a,r1 in AVENUES]
def strip(key,a,r0,r1,u0,u1,y,c,mat,cell=24.0):
    n=max(1,int((r1-r0)/cell)); g=lambda r,u:(lambda o:(o[0],y,o[1]))(off(pt(r,a)+(pt(1,a),),u))
    for i in range(n): s,e=r0+(r1-r0)*i/n,r0+(r1-r0)*(i+1)/n; floor_(key,[g(s,u0),g(s,u1),g(e,u1),g(e,u0)],c,mat)
for U,V_ in((RA,RB),(MA,MB)):                           # the road round the moat, and the one through the middle of town
    for n in range(216):
        for r0,r1,c,y in((U,V_,ROAD,.05),(U-1,U+.2,GOLD,.09),(V_-.2,V_+1,GOLD,.09)): V=[(lambda o:(o[0],y,o[1]))(pt(r,(n+e)*360/216.0)) for r,e in((r0,0),(r1,0),(r1,1),(r0,1))]; floor_('ringroad_%d'%(n//27),V,c,'grey' if y<.06 else 'plain')
        h=(U+V_)/2
        if n%2: V=[(lambda o:(o[0],.1,o[1]))(pt(r,(n+e)*360/216.0)) for r,e in((h-.7,.1),(h+.7,.1),(h+.7,.9),(h-.7,.9))]; floor_('ringroad_%d'%(n//27),V,GOLD,'plain')
for a,r0,r1 in ROADS:
    key='road_%d'%(a%360); red=a==90; strip(key,a,r0,r1,-RW,RW,.11,ROAD,'grey'); [strip(key,a,r0,r1,s*RW-.7,s*RW+.7,.15,GOLD,'plain') for s in(-1,1)]
    if red: strip(key,a,r0,r1,-14,14,.15,hexc('5c1c22'),'plain'); strip(key,a,r0,r1,-13.2,13.2,.18,hexc('d63e36'),'plain'); [strip(key,a,r0,r1,s*11.6-.4,s*11.6+.4,.21,GOLD,'plain') for s in(-1,1)]
    else:
        n=int((r1-r0)/12); [strip(key,a,r0+(r1-r0)*(i+.2)/n,r0+(r1-r0)*(i+.75)/n,-.7,.7,.16,GOLD,'plain') for i in range(n)]
    strip(key,a,PLAZA-4,BANK+1,-RW,RW,.09,(214,220,234),'rust',8.0)
    if red: strip(key,a,FZ+46,BANK,-14,14,.13,hexc('5c1c22'),'plain',8); strip(key,a,FZ+46,BANK,-13.2,13.2,.16,hexc('d63e36'),'plain',8); [strip(key,a,FZ+46,BANK,s*11.6-.4,s*11.6+.4,.19,GOLD,'plain',8) for s in(-1,1)]
    A=T(*(pt(MID,a)[0],0,pt(MID,a)[1]))@RY(inward(a)); m=Mesh(); L=BANK-PLAZA+6         # its own axes: Z runs along the bridge
    m.sheets((0,-1.6,0),(RW*2+2,3.0,L),WHITE,'bolt',3.0)
    for z in(-36,0,36): m.sheets((0,-20,z),(32,36,6),WHITE,'rust',6.0); m.box((0,-4.2,z),(42,2.6,8),DARK); [scowl(m,T(s*16.2,-12.0,z)@RY(s*90),1.5) for s in(-1,1)]
    for s in(-1,1):
        for z in range(-50,51,10): m.cyl((s*RW,0,z),(s*RW,4.6,z),.5,DARK,n=8); m.ball((s*RW,5.0,z),.8,BRASS,9,6)
        m.cyl((s*RW,4.2,-59),(s*RW,4.2,59),.42,BRASS,n=7); m.cyl((s*RW,2.2,-59),(s*RW,2.2,59),.3,IRON,n=6)
        pass
        for z in(-62,62): m.sheets((s*(RW+1.2),5,z),(4.4,10,4.4),WHITE,'bolt',2.2); m.box((s*(RW+1.2),.9,z),(5.4,1.8,5.4),DARK,bev=0); m.box((s*(RW+1.2),10.6,z),(5.4,1.4,5.4),BRASS); bulb(m,(s*(RW+1.2),11.3,z),1.3); scowl(m,T(s*(RW+1.2),6.2,z)@RY(0 if z>0 else 180)@T(0,0,1.3),.62); p=A.p((s*(RW+1.2),0,z)); P.box(p[0],8,p[2],4.8,16,4.8,inward(a))
        p,q=A.p((s*(RW+.6),0,-60)),A.p((s*(RW+.6),0,60)); P.wall((p[0],p[2]),(q[0],q[2]),24)
    P.put('bridges_%d'%(a%360//120),m,A)
def gaps(r,a): return any(abs((a-b+180)%360-180)<math.degrees((RW+1.6)/r) for b,_,_ in ROADS)
for r in(PLAZA-1.6,BANK+1.6):                           # a rail on both sides of the moat
    N_=320
    for n in range(N_):
        a,b=n*360.0/N_,(n+1)*360.0/N_; 
        if gaps(r,a) or gaps(r,b) or gaps(r,(a+b)/2): continue
        A,B=pt(r,a),pt(r,b); m=Mesh(); m.cyl((A[0],0,A[1]),(A[0],4.4,A[1]),.42,DARK,n=7); m.ball((A[0],4.8,A[1]),.7,BRASS,8,5); [m.cyl((A[0],y,A[1]),(B[0],y,B[1]),k,c,n=6,cap=False) for y,k,c in((4.1,.36,BRASS),(2.2,.26,IRON))]; P.put('rail_%d_%d'%(r>PLAZA,n//40),m,X())
        if n%8==0: m=Mesh(); gear(m,(0,2.7,0),2.0,BRASS,10,.6); P.put('rail_%d_%d'%(r>PLAZA,n//40),m,T((A[0]+B[0])/2,0,(A[1]+B[1])/2)@RY(inward((a+b)/2)))
    step=1.25; a=0.0
    while a<360:
        if not(gaps(r,a+step*.2) and gaps(r,a+step*.8)): P.wall(pt(r,a),pt(r,a+step),24)
        a+=step
for n in range(120): P.wall(pt(EDGE,n*3),pt(EDGE,n*3+3),90) if not 84<=n*3<96 else None
for x,z,turn in LAMPS: lamppost(x,z,turn)
for s in(-1,1): q=pt(EDGE,90-s*6); P.wall(q,(s*100,q[1]),90); P.wall((s*100,q[1]-2),(s*100,GATE_Z),130)
for n in range(282):                                    # the long road round the outside, from one side of the stairs to the other
    a0=94.0+n*1.25; 
    if a0+1.25>446.1: break
    for r0,r1,c,y in((RC,RD,ROAD,.05),(RC-1,RC+.2,GOLD,.09),(RD-.2,RD+1,GOLD,.09)): V=[(lambda o:(o[0],y,o[1]))(pt(r,a0+e*1.25)) for r,e in((r0,0),(r1,0),(r1,1),(r0,1))]; floor_('outroad_%d'%(n//36),V,c,'grey' if y<.06 else 'plain')
    for e0,e1 in((.1,.35),(.6,.85)): V=[(lambda o:(o[0],.1,o[1]))(pt(r,a0+e*1.25)) for r,e in((RC+11.3,e0),(RC+12.7,e0),(RC+12.7,e1),(RC+11.3,e1))]; floor_('outroad_%d'%(n//36),V,GOLD,'plain')
# ---- what the Cogs put up in between: boards that tell everybody what to think, and trees that need no water
for a,rr,words in((121,1180,'YOUR BREAK\nIS OVER'),(132,1400,'PLEASE FROWN\nRESPONSIBLY'),(173,1130,'SMILING IS A\nBILLABLE OFFENSE'),(186,1430,'MEMOS DO NOT\nREAD THEMSELVES'),(217,1160,'SEEN A TOON?\nFILE A FORM'),(225,1420,'FUN IS NOT IN\nTHE BUDGET'),(262,1130,'THE CHAIRMAN\nIS WATCHING'),(279,1400,'NO RUNNING\nNO JUMPING\nNO JOY'),(312,1130,'LAUGHTER VOIDS\nYOUR WARRANTY'),(329,1430,'TIME IS MONEY\nHAND IT OVER'),(359,1160,'THERE IS NO I\nIN OVERTIME'),(9,1420,'TOONS ARE BAD\nFOR BUSINESS'),(46,1160,'WORK HARDER\nRUST LATER'),(50,1420,'HAVE A\nPRODUCTIVE DAY'),(76,1180,'YOU ARE\nALREADY LATE')):
    x,z=pt(rr,a); A=T(x,0,z)@RY(inward(a))@S(1.4); m=Mesh(); by_track(x,z,50) and print('a board by the track',a)
    for s in(-1,1):
        m.sheets((s*19,11,0),(4,22,4),WHITE,'rust',4.0); m.box((s*19,1.2,0),(6.4,2.4,6.4),DARK); m.cyl((s*19,1,-9),(s*19,20,-1),.7,IRON,n=7); p=A.p((s*19,0,0)); P.box(p[0],15,p[2],7,30,7,inward(a))
        m.tube([(s*15,38.2,0),(s*15,40.2,2.5),(s*15,39.6,6)],.3,DARK,7); m.cyl((s*15,39.8,5.4),(s*15,38.4,7.2),.5,BRASS,r2=1.5,n=12); m.ball((s*15,38.2,7.3),(1.0,.9,1.0),hexc('fff0b0'),9,6)
    m.box((0,29,0),(52,19,2.4),DARK); m.box((0,29,1.3),(49.4,16.4,.4),hexc('f2e6c8')); m.sheets((0,29,-1.35),(49.4,16.4,.5),WHITE,'rust',5.0); [m.box((u,29,-1.9),(1.6,16.4,.8),IRON) for u in(-16,0,16)]; glare(m,T(0,29,-2.2)@RY(180),1.5); m.box((0,38.2,0),(54,1.6,3.4),BRASS); m.box((0,19.8,0),(54,1.6,3.4),BRASS); m.box((-17.6,29,1.5),(12.2,14.6,.4),TAPE); glare(m,T(-17.6,28.4,1.5),1.55); glare(m,T(0,43,-.6),1.5)
    P.put('boards_'+cell(x,z),m,A); P.label(words,A.p((6.6,29,1.75)),inward(a),47,33.0,'red')
def gear_tree(x,z,turn,big): bit('Tree',x,z,turn,big); P.box(x,8,z,9*big,16,9*big,turn)
def tree_():
    m=Mesh(); G=hexc('4f9a78'); m.lathe([(4.2,0),(4.6,2.6),(5.0,2.6),(5.0,3.4),(4.0,3.4),(3.8,2.8),(0,2.8)],hexc('6a7486'),8); m.cyl((0,2.6,0),(0,20,0),.75,hexc('8a5a3a'),r2=.45,n=8)
    for y,rr,k in((8.2,5.6,0),(12.0,4.6,1),(15.4,3.5,0),(18.4,2.3,1)):
        with m.at(T(0,y,0)@RX(-90)@RZ(k*18)): leaf_gear(m,(0,0,0),rr,mix(G,WHITE,.10*k),1.3); leaf_gear(m,(0,0,1.2),rr*.55,mix(G,WHITE,.10*k+.18),.5)
    m.ball((0,20.8,0),(1.0,1.0,1.0),RED,9,6); return m
for i in range(87): a=97.5+i*4.0; x,z=pt(RC-9,a); TREES.append((x,z,inward(a),1.15))
for i in range(72):
    a=i*5.0
    if far_from(a,[b for b,_ in AVENUES],3.2): x,z=pt(RB+24,a); TREES.append((x,z,inward(a),.9))
for x,z,turn,big in TREES:
    if not by_track(x,z,16,46): gear_tree(x,z,turn,big)
# ---- the middle of town: rows of offices with their backs together, between the moat and the train
TOWN=0
for r_,lo,hi,flip in((690,46,92,0),(742,58,120,180),(852,40,84,0),(903,30,58,180)):
    a=0.0
    while a<359:
        w=Q.uniform(36,54); half=math.degrees((w/2+6)/r_); a+=half; x,z=pt(r_,a); i=next((i for b,i,_ in DISTRICTS if abs((a-b+180)%360-180)<22),None)
        if far_from(a,[b for b,_ in AVENUES],math.degrees((RW+14+w/2)/r_)) and not by_track(x,z,46,hi+44) and Q.random()<.9:
            d=Q.uniform(28,36); h=Q.uniform(lo,hi); office(r_,a,w,d,h,i,1,1.0,'town_'+cell(x,z),flip); P.box(x,h/2,z,w+2.4,h,d+2.4,inward(a)); TOWN+=1
        a+=half
print('offices in town',TOWN)
# ---- small parks out between the districts. There is nothing to do in them, which is the point.
def park(a,r_,i,name):
    ox,oz=pt(r_,a); A=T(ox,0,oz)@RY(inward(a)); m=Mesh(); coat=JACKETS[i]
    m.lathe([(40,0),(40,2.6),(37.6,3.4),(35.6,3.4),(35,1.2)],STEEL,40); m.ring((0,3.2,0),38.6,.8,BRASS,44,6); m.sheets((0,8,0),(20,16,20),WHITE,'rust',6.6); m.box((0,1.6,0),(25,3.2,25),DARK); m.box((0,16.8,0),(24,2.4,24),BRASS)
    m.slab([(-15,18),(15,18),(11,33),(-11,33)],-7,7,coat); plate(m,[(-4.6,33),(4.6,33),(1.2,18),(-1.2,18)],7.2,8.0,CREAM); plate(m,[(-1.5,32),(1.5,32),(2.6,21),(0,18.4),(-2.6,21)],8.0,8.9,TAPE); m.cyl((0,32,0),(0,36,0),5,STEEL,n=14); glare(m,T(0,44,-1),3.3)
    with m.at(RY(180)): glare(m,T(0,44,1),3.3)
    m.box((0,53.4,0),(30,1.8,22),N_HAT); m.box((0,58.5,0),(19,9,14),N_HAT); m.box((0,55.2,0),(19.6,2.0,14.6),TAPE)
    m.box((0,8.4,10.6),(17,9,.9),BRASS); m.box((0,8.4,11.1),(15.6,7.8,.4),INK); P.put('park_'+cell(ox,oz),m,A); P.label(name,A.p((0,8.4,11.6)),inward(a),15,14)
    V=[A.p((36*math.sin(2*PI*j/36),2.2,36*math.cos(2*PI*j/36))) for j in range(36)]; P.ck('oil_pool').poly(V,[WHITE]*36,'oil',flat=True,uv=[(v[0]/14,v[2]/14) for v in V])
    for t in(0,45): P.box(ox,14,oz,64,28,64,inward(a)+t)
    for k in range(12):
        q=A.p((74*math.sin(k*PI/6),0,74*math.cos(k*PI/6)))
        if k%3==0:                                          # a bench with a spike strip down the middle
            b=Mesh(); b.box((0,2.0,0),(12,.7,4.0),hexc('8a5a3a')); b.box((0,4.2,-1.9),(12,3.0,.6),hexc('8a5a3a')); [b.box((s*5,1.0,0),(1.0,2.0,3.6),DARK) for s in(-1,1)]; [b.lathe([(.34,2.3),(0,3.3)],STEEL,6) if 0 else b.cyl((u,2.3,0),(u,3.2,0),.3,BRASS,r2=.05,n=6) for u in(-4,-2,0,2,4)]
            P.put('park_'+cell(ox,oz),b,T(*q)@RY(inward(a)+k*30+180)); P.box(q[0],2,q[2],12,4,4,inward(a)+k*30)
        elif not by_track(q[0],q[2],14,46): gear_tree(q[0],q[2],inward(a)+k*30,1.3)
N_HAT=hexc('3e4766')
for a,r_,i,name in((126,1270,4,'EMPLOYEE OF\nTHE CENTURY'),(221,1290,1,'MOST\nIMPROVED\nSCOWL'),(270,1270,2,'NEVER\nTOOK A\nLUNCH'),(4,1290,3,'FIRST IN\nLAST OUT'),(46,1290,0,'SOLD HIS\nOWN DESK')): park(a,r_,i,name)
# ---- an arch over the way into each district
for a,i,name in DISTRICTS+[(HIDEOUT,None,'LOST & FOUND')]:
    c=JACKETS[i] if i is not None else hexc('7d8798'); o=pt(ARCH,a); A=T(o[0],0,o[1])@RY(inward(a))@S(1.8); m=Mesh()
    for s in(-1,1):
        m.sheets((s*20,12,0),(6.4,24,6.4),WHITE,'rust',6.4); m.box((s*20,1.4,0),(8.4,2.8,8.4),DARK); m.box((s*20,24.6,0),(8.2,2.2,8.2),DARK); m.box((s*20,26.4,0),(6.6,1.4,6.6),BRASS); beacon(m,(s*20,27.1,0),2.1); m.box((s*20,12.5,3.3),(3.6,15,.5),c); gear(m,(s*20,20.5,3.5),2.5,BRASS,10,.9); p=A.p((s*20,0,0)); P.box(p[0],22,p[2],13.4,44,13.4,inward(a))
    m.box((0,24.6,0),(33,8.0,3.6),c); m.box((0,24.6,2.0),(30.6,5.8,.5),INK); m.box((0,24.6,-2.0),(30.6,5.8,.5),INK); m.bolts([(u,y,1.9) for u in(-15.8,15.8) for y in(21.6,27.6)],.42,BRASS); glare(m,T(0,33.4,-.6),1.7); [gear(m,(s*10.4,29.6,-.6),3.4,BRASS,10,1.2) for s in(-1,1)]
    P.put('arches',m,A); P.label(name,A.p((0,24.6,2.5)),inward(a),53,8.3); P.label('CHAIRMAN PLAZA',A.p((0,24.6,-2.5)),inward(a)+180,53,8.3)
# ---- a crane stands over each district until it is built
def crane(c):
    m=Mesh(); H=96
    for sx in(-1,1):
        for sz in(-1,1): m.box((sx*3.4,H/2,sz*3.4),(1.1,H,1.1),GOLD,bev=0)
    for k in range(8):
        y=k*12.0
        for s in(-1,1): m.cyl((-3.4,y,s*3.4),(3.4,y+12,s*3.4),.32,GOLD,n=5,cap=False); m.cyl((s*3.4,y,3.4),(s*3.4,y+12,-3.4),.32,GOLD,n=5,cap=False); m.box((0,y+12,s*3.4),(6.8,.7,.7),GOLD,bev=0); m.box((s*3.4,y+12,0),(.7,.7,6.8),GOLD,bev=0)
    m.sheets((0,2,0),(14,4,14),WHITE,'rust',7.0); m.sheets((0,H+4,0),(9.4,8,9.4),WHITE,'bolt',4.0); glare(m,T(0,H+3.6,3.9),1.35)
    for s in(-1,1): m.box((s*2.0,H+9,26),(.9,.9,72),GOLD,bev=0)
    m.box((0,H+13.5,24),(.9,.9,66),GOLD,bev=0)
    for k in range(9):
        z=-8+k*8
        for s in(-1,1): m.cyl((s*2,H+9,z),(0,H+13.5,z+4),.3,GOLD,n=5,cap=False); m.cyl((0,H+13.5,z+4),(s*2,H+9,z+8),.3,GOLD,n=5,cap=False)
    m.sheets((0,H+7,-14),(7,9,8),WHITE,'iron4',7.0); m.cyl((0,H+9,48),(0,46,48),.22,INK,n=5,cap=False); m.sheets((0,40,48),(13,11,13),WHITE,'rust',6.5); m.box((0,40,48),(13.4,2.6,13.4),c); [m.cyl((sx*6,45.5,48+sz*6),(0,54,48),.16,INK,n=4,cap=False) for sx in(-1,1) for sz in(-1,1)]; bulb(m,(0,H+14,0),2.2); return m
for n,(a,i,_) in enumerate(DISTRICTS): x,z=pt(LOT+110,a+(6 if n%2 else -6)); P.put('crane_%d'%n,crane(JACKETS[i]),T(x,0,z)@RY(inward(a)+(28 if n%2 else -34))@S(3.0)); P.box(x,20,z,42,40,42,inward(a)+(28 if n%2 else -34))
# ---- the balcony, its stairs and its two escalators
def slab_up(key,x0,x1,z0,z1,y,c,mat,cell=9.0):
    nx,nz=max(1,int((x1-x0)/cell)),max(1,int((z1-z0)/cell))
    for i in range(nx):
        for j in range(nz): X_=[x0+(x1-x0)*v/nx for v in(i,i+1)]; Z=[z0+(z1-z0)*v/nz for v in(j,j+1)]; floor_(key,[(X_[0],y,Z[0]),(X_[1],y,Z[0]),(X_[1],y,Z[1]),(X_[0],y,Z[1])],c,mat)
BX,SX=52.0,28.0; slab_up('balcony',-BX,BX,DECK_Z,GATE_Z,HIGH,(226,230,240),'pave'); slab_up('balcony',-10.6,10.6,DECK_Z,GATE_Z,HIGH+.05,hexc('5c1c22'),'plain'); slab_up('balcony',-10,10,DECK_Z,GATE_Z,HIGH+.09,hexc('d63e36'),'plain'); [slab_up('balcony',s*8.6-.35,s*8.6+.35,DECK_Z,GATE_Z,HIGH+.13,GOLD,'plain') for s in(-1,1)]
m=Mesh()
for s in(-1,1):
    block(m,(s*(BX+SX)/2,HIGH/2-.6,DECK_Z+29),(BX-SX,HIGH-1.2,58),WHITE,'rust',8.0); m.box((s*(BX+SX)/2,HIGH-1.0,DECK_Z-.4),(BX-SX+2,2.2,3.0),BRASS); glare(m,T(s*(BX+SX)/2,HIGH*.52,DECK_Z-1.4)@RY(180),6.0);
    for z in(DECK_Z+2,DECK_Z+15,DECK_Z+28,DECK_Z+41): m.cyl((s*(BX-1.2),HIGH,z),(s*(BX-1.2),HIGH+5,z),.6,DARK,n=8); m.ball((s*(BX-1.2),HIGH+5.5,z),1.0,BRASS,10,6)
    for u in(30,37,44,51): m.cyl((s*u,HIGH,DECK_Z+1.2),(s*u,HIGH+5,DECK_Z+1.2),.6,DARK,n=8); m.ball((s*u,HIGH+5.5,DECK_Z+1.2),1.0,BRASS,10,6)
    for y,r,c in((HIGH+4.6,.5,BRASS),(HIGH+2.4,.36,IRON)): m.cyl((s*29,y,DECK_Z+1.2),(s*(BX-1.2),y,DECK_Z+1.2),r,c,n=7); m.cyl((s*(BX-1.2),y,DECK_Z+1.2),(s*(BX-1.2),y,GATE_Z),r,c,n=7)
    P.wall((s*29,DECK_Z+1),(s*BX,DECK_Z+1),70); P.wall((s*(BX-1),DECK_Z),(s*(BX-1),GATE_Z),70)
STEPS=92; rise,run_=HIGH/STEPS,(DECK_Z-FOOT_Z)/STEPS
for i in range(STEPS): y=HIGH-i*rise; z=DECK_Z-(i+.5)*run_; m.box((0,y-rise/2,z),(25,rise,run_+.02),hexc('9aa4b6'),bev=0); m.box((0,y+.03,z),(17,.08,run_),hexc('d63e36'),bev=0); m.box((0,y-.1,z-run_/2+.06),(25.1,.34,.3),GOLD,bev=0)
slope=math.hypot(HIGH,DECK_Z-FOOT_Z)
for s in(-1,1):
    for x,t in((13.6,1.6),(27.2,1.8)):         # the sides of the escalators, with a rail that goes round at the ends
        side=[(FOOT_Z-3,0),(FOOT_Z-3,4.2),(FOOT_Z+1,4.8),(DECK_Z+1,HIGH+4.8),(DECK_Z+5,HIGH+4.4),(DECK_Z+5,0)]
        with m.at(T(s*x,0,0)@RY(-90)): m.slab([(z,y) for z,y in side] ,-t/2,t/2,hexc('727c92'))
        m.tube([(s*x,1.2,FOOT_Z-3.4),(s*x,4.4,FOOT_Z-3.2),(s*x,5.1,FOOT_Z+1),(s*x,HIGH+5.1,DECK_Z+1),(s*x,HIGH+4.8,DECK_Z+5.4),(s*x,HIGH+1,DECK_Z+5.6)],.72,hexc('a8302a'),9); P.wall((s*x,FOOT_Z-3),(s*x,DECK_Z+5),70)
        for k in range(1,14): f=k/14.0; m.ball((s*(x+(t/2 if x>20 else 0)),f*HIGH+2.0,FOOT_Z+f*(DECK_Z-FOOT_Z)),1.0,GOLD,8,6)
    m.poly([(s*14.2,.1,FOOT_Z-2),(s*26.4,.1,FOOT_Z-2),(s*26.4,.1,FOOT_Z+3),(s*14.2,.1,FOOT_Z+3)][::1 if s<0 else -1],INK)
    P.plan.setdefault('ramp',[]).append([s*20.4,HIGH,DECK_Z,s*20.4,0.0,FOOT_Z,12.2,7.0]); P.plan.setdefault('escalator',[]).append([s*20.4,HIGH,DECK_Z+2,s*20.4,0.0,FOOT_Z-1,7.0])
P.plan['ramp'].append([0.0,HIGH,DECK_Z,0.0,0.0,FOOT_Z,27.0,0.0]); P.put('balcony',m,X()); P.box(0,HIGH-2,DECK_Z+44,BX*2,4,88); 
# the end wall, and the gate back to Red Tape Row
WALL=430.0
E_=T(0,HIGH,GATE_Z)@RY(180)
def panel(u0,u1,y0,y1):
    n,k=max(1,int((u1-u0)/22)),max(1,int((y1-y0)/22))
    for i in range(n):
        for j in range(k): q=[(i,j),(i+1,j),(i+1,j+1),(i,j+1)]; V=[(u0+(u1-u0)*a/n,y0+(y1-y0)*b/k,GATE_Z) for a,b in q]; face('endwall',V,(224,228,240),'drawers',(0,80,0),[(v[0]/20,-v[1]/20) for v in V])
for u0,u1,y0,y1 in((-290,-16.2,0,WALL),(16.2,290,0,WALL),(-16.2,16.2,HIGH+27,WALL)): panel(u0,u1,y0,y1)
for a,b,c,d in(((-16.2,0,0),(-16.2,0,-26),(-16.2,27,-26),(-16.2,27,0)),((16.2,0,-26),(16.2,0,0),(16.2,27,0),(16.2,27,-26)),((-16.2,27,0),(-16.2,27,-26),(16.2,27,-26),(16.2,27,0)),((-16.2,.03,-26),(-16.2,.03,0),(16.2,.03,0),(16.2,.03,-26)),((-16.2,0,-26),(16.2,0,-26),(16.2,27,-26),(-16.2,27,-26))): P.ck('endwall').poly([E_.p(v) for v in(a,b,c,d)],[(120,126,140) if v[2]==0 else (10,9,12) for v in(a,b,c,d)],'rust')
for s in(-1,1): P.wall((s*16.2,GATE_Z),(s*16.2,GATE_Z+26),90); P.wall((s*16.6,GATE_Z),(s*112,GATE_Z),150)
m=Mesh(); frame(m,24,20,IRON,0,3.2,4.0); m.box((0,26.4,0),(30,5.0,2.4),DARK); m.box((0,26.4,1.3),(29,4.0,.3),INK); [gear(m,(s*17,26.4,.4),3.4,BRASS,12,1.0) for s in(-1,1)]; glare(m,T(0,32.6,-.4),1.9); K=E_@T(0,0,.4)@S(1.35); P.put('balcony',m,K); P.label('RED TAPE ROW',K.p((0,26.4,1.5)),180,36,3.7); P.plan['gate']=[['city back',0,HIGH,GATE_Z-.4,180.0]]
m=Mesh()
for s in(-1,1):
    for x in(100,190,282): m.sheets((s*x,WALL/2,-3),(18,WALL,12),WHITE,'rust',12.0); m.box((s*x,WALL+3,-3),(24,8,18),BRASS); gear(m,RX(0).p((s*x,HIGH+190,-10)),15,BRASS,12,5)
    m.cyl((s*44,HIGH+28,-4),(s*44,HIGH+108,-4),3.4,STEEL,n=12)
    m.box((s*33,HIGH+20,-1),(18,30,1.6),JACKETS[0 if s<0 else 2]); m.slab([(s*24,HIGH+5),(s*33,HIGH-1),(s*42,HIGH+5)][::1 if s>0 else -1],-1.8,-.2,JACKETS[0 if s<0 else 2])
P.put('balcony',m,T(0,0,GATE_Z))
m=Mesh(); glare(m,X(),15.0); [gear(m,(s*92,0,-3),32,BRASS,14,9) for s in(-1,1)]; m.box((0,-62,2),(190,9,14),BRASS); P.put('balcony',m,T(0,HIGH+190,GATE_Z-6)@RY(180))
for s in(-1,1): m=Mesh(); gear(m,(0,0,0),6.4,BRASS,12,1.6); glare(m,T(0,0,1.0),1.3); P.put('balcony',m,T(s*33,HIGH+22,GATE_Z-2.2)@RY(180))
# ---- the fountain. The statue is late.
m=Mesh(); m.lathe([(19,0),(19,2.4),(17.6,3.2),(16.4,3.2),(16,1.2)],STEEL,32); m.ring((0,2.9,0),18.0,.7,BRASS,36,6); m.sheets((0,6,0),(11,12,11),WHITE,'rust',5.5); m.box((0,1.4,0),(14,2.8,14),DARK); m.box((0,12.6,0),(13.4,1.8,13.4),DARK); m.box((0,13.9,0),(11.6,1.0,11.6),BRASS)
for a in(0,90,180,270):
    if a: glare(m,RY(a)@T(0,7.2,4.6),1.1)
for s in(-1,1): m.ball((s*2.3,15.2,1.3),(1.5,1.1,2.6),hexc('7a4a34'),12,7); m.cyl((s*2.3,15.0,-.4),(s*2.3,17.2,-.4),1.25,hexc('7a4a34'),n=12); m.cyl((s*2.3,17.1,-.4),(s*2.3,17.3,-.4),1.0,INK,n=12)         # only the shoes have come
m.box((0,7.4,5.9),(10.2,7.4,.7),BRASS); m.box((0,7.4,6.2),(9.2,6.4,.4),INK); FX=T(0,0,FZ)@S(2.0); P.put('fountain',m,FX); P.label('STATUE OF\nTHE CHAIRMAN\nAWAITING\nAPPROVAL',(0,14.8,FZ+13),0,34.0,50.0)
V=[FX.p((17*math.sin(2*PI*j/32),2.0,17*math.cos(2*PI*j/32))) for j in range(32)]; P.ck('oil_pool').poly(V,[WHITE]*32,'oil',flat=True,uv=[(v[0]/14,v[2]/14) for v in V])
for a in(90,180,270):
    A=FX@RY(a); C=[(7.0+.0,5.9),(8.6,5.6),(10.2,4.4),(11.2,2.0)]
    for (z0,y0),(z1,y1) in zip(C,C[1:]): P.ck('oil_fall').poly([A.p((-1.7,y1,z1)),A.p((1.7,y1,z1)),A.p((1.7,y0,z0)),A.p((-1.7,y0,z0))],[WHITE]*4,'oil',flat=True,uv=[(0,-y1/9),(.3,-y1/9),(.3,-y0/9),(0,-y0/9)])
for t in(0,45): P.box(0,16,FZ,62,32,62,t)
# ---- Chairman Tower: a Cog in his best suit, three hundred feet high
m=Mesh(); N1=hexc('3e4766'); N2=hexc('525d82'); WIN=(224,228,246)
def tier(y0,y1,w,d,cell=13.0,mat='windows',tint=WIN): block(m,(0,(y0+y1)/2,0),(w,y1-y0,d),tint,mat,cell)
def ledge(y,w,d,h=3.0,c=BRASS): m.box((0,y,0),(w,h,d),c,bev=.5)
m.box((0,1.0,0),(98,2.0,82),DARK); m.box((0,2.9,0),(92,1.8,76),STEEL); tier(3.6,62,78,62,mat='rust',tint=(214,220,236)); ledge(63.4,84,68); ledge(66,80,64,2.4,DARK)
for sx in(-1,1):
    for sz in(-1,1): m.sheets((sx*40,36,sz*32),(12,72,12),WHITE,'bolt',6.0); m.box((sx*40,73.4,sz*32),(14.4,3.4,14.4),DARK); m.box((sx*40,76.2,sz*32),(11.6,2.4,11.6),BRASS); glare(m,T(sx*40,82,sz*32-1.5*sz)@RY(0 if sz>0 else 180),1.9); m.box((sx*40,4.2,sz*32),(15,5.0,15),DARK)
tier(66,168,62,50); ledge(117,64.6,52.6,2.6,DARK)
for s in(-1,1):                                         # his arms are two more towers of offices
    m.ball((s*39,161,0),(15,14,20),N2,20,12); [gear(m,(s*(38+e*7.6),170-abs(e)*3,15.0),3.6,BRASS,10,1.4) for e in(-1,0,1)]
    sh,el,wr=(s*42,156,0),(s*75,86,10),(s*64,20,48); m.cyl(sh,el,13.5,WIN,r2=12.5,n=18,mat='windows'); m.ball(el,(14,14,14),N2,16,10); m.cyl(el,wr,12.5,WIN,r2=11,n=18,mat='windows'); d=unit(sub(wr,el))
    for f,rr,c in((.30,13.4,GOLD),(.62,13.0,GOLD)): q=add(el,sc(sub(wr,el),f)); m.cyl(sub(q,sc(d,1.0)),add(q,sc(d,1.0)),rr,c,n=18)
    q=sub(wr,sc(d,8)); m.cyl(q,add(wr,sc(d,1)),13.4,CREAM,n=18); [m.ball((q[0]+s*13.2*math.cos(e),q[1]+4+e*5,q[2]+5),(1.6,1.6,1.6),GOLD,9,6) for e in(-.4,.4)]
    G=hexc('dfe5f0'); m.ball((s*62,11,57),(14.5,10.5,14),G,18,11)                       # a hand, palm down
    for e in range(4): x=s*62+(e-1.5)*7.2; z=72-abs(e-1.5)*2.4; m.cyl((x,8.6,61),(x,6.4,z+5),3.9,G,r2=3.5,n=12); m.ball((x,6.2,z+5),(3.6,3.6,4.0),G,12,8); m.ball((x,10.6,66),(3.3,2.0,3.3),mul(G,.9),10,6)
    m.cyl((s*50,8,54),(s*41,5,62),3.9,G,r2=3.4,n=12); m.ball((s*41,5,62),(3.7,3.6,3.7),G,12,8)
ledge(170,58,46,5.0,DARK)
# the front of the suit: a shirt, lapels, the longest tie in the world and three gold buttons
plate(m,[(-15,168),(15,168),(3.0,98),(-3.0,98)],25,26.2,CREAM)
for s in(-1,1):
    plate(m,[(s*12,169),(s*30,169),(s*28,146),(s*2.0,84),(s*1.0,92)],25.4,28.0,N2); plate(m,[(s*29,151),(s*31,142),(s*20,137),(s*22,145)],27.6,29.0,mix(N2,WHITE,.18)); plate(m,[(s*1.0,169),(s*15,173),(s*19,163),(s*6.6,155)],27.0,30.2,mix(CREAM,WHITE,.4))
plate(m,[(-5.6,166),(5.6,166),(3.8,154),(-3.8,154)],28,32,hexc('e8463c')); plate(m,[(-3.8,154),(3.8,154),(8.6,90),(0,78),(-8.6,90)],27.4,30.4,TAPE)
for k in range(4): y=146-k*15; w=4.4+k*1.15; plate(m,[(-w,y-1.5),(w,y+3.5),(w+.15,y),(-w-.15,y-5)],30.4,30.8,GOLD)
for y in(88,78): m.ball((0 if y<80 else 0,y-6,25.6),(2.2,2.2,1.2),GOLD,12,7) if y<80 else None
# the head
tier(172,234,52,42,mat='rust',tint=(206,214,234)); glare(m,T(0,199,18.4),7.4)
for s in(-1,1):
    with m.at(T(s*26.5,203,0)@RY(s*90)): gear(m,(0,0,0),15,BRASS,12,4.6); gear(m,(0,0,4),8.4,hexc('6a7486'),10,3)
    m.cyl((s*33,203,0),(s*36,203,0),3.0,RED,n=14)
with m.at(RY(180)): glare(m,T(0,199,18.4),7.0)
# the hat is his office: a lit window, and the back of a chair
ledge(236,68,58,4.4,N1); ledge(239.4,62,52,2.6,GOLD); tier(240,282,42,34,mat='windows'); ledge(247,45,37,4.0,TAPE); ledge(283.4,48,40,3.4,N1); ledge(286,42,34,2.4,GOLD)
m.box((0,265,17.2),(33,27,1.4),BRASS); m.box((0,265,17.7),(30,24,.9),hexc('ffdf8c'),bev=0); m.box((0,270.5,18.2),(30,.9,.5),N1,bev=0)
for x in(-5.2,5.2): m.box((x*2.05,265,18.2),(.9,24,.5),N1,bev=0)
plate(m,[(-5.6,255),(5.6,255),(6.6,270),(4.6,275),(-4.6,275),(-6.6,270)],18.3,19.4,hexc('2a1c22')); m.box((0,256,18.9),(15,2.2,1.4),hexc('2a1c22')); [m.ball((a,b,19.4),(.6,.6,.3),hexc('8a5a3a'),7,5) for a in(-3,0,3) for b in(261,266,271)]
for k,(w,h) in enumerate(((32,8),(23,8),(14,8))): block(m,(0,291+k*8,0),(w,h,w*.82),WIN,'windows',20.0); ledge(295+k*8,w+2,w*.82+2,1.4,GOLD)
with m.at(T(0,322,0)): gear(m,(0,0,-1.5),11,GOLD,12,3.6); glare(m,T(0,-.3,1.5),2.0); glare(m,RY(180)@T(0,-.3,1.5),2.0)
m.cyl((0,312,0),(0,314,0),4.4,DARK,n=12); m.cyl((0,332,0),(0,352,0),1.0,IRON,r2=.3,n=8); m.ball((0,353,0),2.4,RED,10,7); [beacon(m,(s*18,288,12),2.4) for s in(-1,1)]; [beacon(m,(s*29,241,23),2.6) for s in(-1,1)]
# the doors, which are shut until five cards have been found
m.sheets((0,21,32.4),(40,42,4),WHITE,'rust',7.0); m.box((0,15,34.6),(27,30,.6),INK,bev=0)
with m.at(T(0,2,35)): [m.merge(leaf_(24,26,s,N1)) for s in(-1,1)]
with m.at(T(0,2,35)): frame(m,24,26,BRASS,0,2.6,3.6)
m.box((0,36.4,35.2),(37,8.0,3.0),DARK); m.box((0,36.4,36.8),(35,6.0,.5),INK); [gear(m,(s*21.5,36.4,35.6),5.2,BRASS,12,1.8) for s in(-1,1)]
for n,c in enumerate(JACKETS):                          # a card reader for each department
    x=(-30,-23.4,23.4,30,0)[n]; 
    if n==4: continue
    m.sheets((x,8.6,34.6),(5.2,11,4.0),WHITE,'bolt',2.6); m.box((x,9.6,36.8),(4.2,7.6,.6),c); m.box((x,8.0,37.2),(3.0,.6,.4),INK,bev=0); m.ball((x,11.8,37.2),(.9,.9,.5),RED,10,6); m.box((x,14.6,34.6),(5.8,1.2,4.6),BRASS)
m.sheets((0,8.6,37.0),(5.2,11,2.6),WHITE,'bolt',2.6); m.box((0,9.6,38.5),(4.2,7.6,.6),JACKETS[4]); m.box((0,8.0,38.9),(3.0,.6,.4),INK,bev=0); m.ball((0,11.8,38.9),(.9,.9,.5),RED,10,6); m.box((0,14.6,37.0),(5.8,1.2,3.2),BRASS)
P.put('tower',m,T(TOWER[0],0,TOWER[1])@S(BIG)); P.label('CHAIRMAN TOWER',(0,36.4*BIG,TOWER[1]+37.3*BIG),0,33*BIG,5.0*BIG); P.box(0,60,TOWER[1],148*BK,120,124*BK); P.box(0,20,TOWER[1]+54*BK,66*BK,40,10*BK); [P.box(s*62*BIG,30,TOWER[1]+57*BIG,46*BK,60,52*BK) for s in(-1,1)]; [P.box(s*45*BIG,10,TOWER[1]+58*BIG,14*BK,20,20*BK) for s in(-1,1)]
# ---- the empty lot, for a building that is not ours to make. Its front looks at the plaza.
x,z=pt(LOT,PLOT); ang=inward(PLOT); A=T(x,0,z)@RY(ang); m=Mesh(); n=14
for i in range(n):
    for j in range(n): V=[A.p((-H_+2*H_*u/n,.16,-H_+2*H_*v/n)) for u,v in((i,j),(i+1,j),(i+1,j+1),(i,j+1))]; floor_('plot',V,(232,212,190),'mud')
for a,b,gap in(((-H_,H_),(-H_,-H_),0),((-H_,-H_),(H_,-H_),0),((H_,-H_),(H_,H_),0),((-H_,H_),(-24,H_),0),((24,H_),(H_,H_),0)):
    L=math.hypot(b[0]-a[0],b[1]-a[1]); k=int(L/8)
    with m.at(T(a[0],0,a[1])@RY(math.degrees(math.atan2(-(b[1]-a[1]),b[0]-a[0])))):
        for i in range(k+1): m.box((L*i/k,3.4,0),(1.0,6.8,1.0),DARK); m.ball((L*i/k,7.2,0),.8,RED if i%2 else GOLD,8,5)
        m.box((L/2,5.2,0),(L,1.8,.5),GOLD,bev=0); w=L/(k*3)
        for i in range(k*3): m.slab([(i*w,4.3),(i*w+w*.5,4.3),(i*w+w*.9,6.1),(i*w+w*.4,6.1)],-.32,.32,INK)
        m.box((L/2,2.4,0),(L,.7,.4),IRON,bev=0)
    p,q=A.p((a[0],0,a[1])),A.p((b[0],0,b[1])); P.wall((p[0],p[2]),(q[0],q[2]),24)
SG=T(0,0,H_)@S(1.7)
with m.at(SG): [(m.sheets((s*15,11,0),(4,22,4),WHITE,'rust',4.0),m.box((s*15,1.2,0),(5.6,2.4,5.6),DARK),beacon(m,(s*15,22,0),1.7)) for s in(-1,1)]; m.box((0,19,0),(27,7.4,2.0),DARK); m.box((0,19,1.1),(25,5.6,.4),INK); m.box((0,23.2,0),(28,1.0,2.6),GOLD)
for s in(-1,1): p=A.p((s*25.5,0,H_)); P.box(p[0],14,p[2],8,28,8,ang)
for x0,z0,w in((-56,-58,12),(52,-62,9),(-60,20,9)):
    for k in range(5): m.box((x0+.4*math.sin(k*2),.9+k*1.5,z0),(w*1.7,1.3,2.0),IRON); m.box((x0+.4*math.cos(k*2),.9+k*1.5,z0+2.6),(w*1.7,1.3,2.0),RUST)
    p=A.p((x0,0,z0+1.3)); P.box(p[0],4,p[2],w*1.7,8,5.4,ang)
P.put('plot',m,A); P.label('COMING SOON',(A@SG).p((0,19,1.5)),ang,40,7.5); P.plan['plot']=[round(v,2) for v in(x,0,z,ang,2*H_)]
for k,a in enumerate((-172,-128,-104,-76,-52,-8,16,40,132,160)):
    x,z=pt((742 if k%2 else 726)*F,a); R_=(84 if k%2 else 62)*F; y=(480 if k%2 else 515)*F; P.plan.setdefault('spin',[]).append([round(x,1),y,round(z,1),round(inward(a),1),R_,(7 if k%2 else -9.2)]); x,z=pt(716*F,a+8.8); P.plan['spin'].append([round(x,1),y+52*F,round(z,1),round(inward(a+8.6),1),R_*.62,(-11.3 if k%2 else 14.8)])
# ---- the Nine-to-Five: a track on legs all the way round, with a stop at every part of the city
def moved(m,x):
    o=Mesh()
    with o.at(x): o.merge(m)
    return o
PATH,WAY,LEAN=TRACK['path'],TRACK['way'],TRACK['bank']; NP=len(PATH)
def frame_(n):
    """out, up and along at a point of the track, leaned the way the train leans"""
    w=WAY[n%NP]; l=math.hypot(w[0],w[2]); o=(w[2]/l,0.0,-w[0]/l); u=cross(w,o); b=math.radians(LEAN[n%NP]); c,s=math.cos(b),math.sin(b)
    return tuple(o[i]*c+u[i]*s for i in range(3)),tuple(u[i]*c-o[i]*s for i in range(3)),w
def along(n,u,y): o,v,_=FR[n%NP]; p=PATH[n%NP]; return tuple(p[i]+o[i]*u+v[i]*y for i in range(3))
FR=[frame_(n) for n in range(NP)]; n=0
BARS=[(-4.7,4.7,-2.1,-.9,DARK,'plain')]+[(s*5.1-.5,s*5.1+.5,-3.5,.1,(226,230,240),'rust') for s in(-1,1)]+[(s*5.1-.75,s*5.1+.75,.1,.5,GOLD,'plain') for s in(-1,1)]+[(s*2.6-.28,s*2.6+.28,-.25,.28,STEEL,'plain') for s in(-1,1)]
while n<NP:                                             # beams and rails that bend along with the way
    k=2 if max(abs(WAY[(n+2)%NP][i]-WAY[n][i]) for i in range(3))<.05 else 1; e=min(n+k,NP); key='track_%d'%(n//64)
    for u0,u1,y0,y1,c,mat in BARS:
        for (a0,b0),(a1,b1) in(((u0,y1),(u1,y1)),((u1,y1),(u1,y0)),((u1,y0),(u0,y0)),((u0,y0),(u0,y1))):
            V=[along(n,a0,b0),along(n,a1,b1),along(e,a1,b1),along(e,a0,b0)]; mid=along(n,(u0+u1)/2+((a0+a1)/2-(u0+u1)/2)*40,(y0+y1)/2+((b0+b1)/2-(y0+y1)/2)*40); face(key,V,c,mat,mid,[(n*.9,0),(n*.9,1),(e*.9,1),(e*.9,0)])
    n=e
def stand(n): p=PATH[n%NP]; w=WAY[n%NP]; l=math.hypot(w[0],w[2]); return T(*p)@RY(yaw(w[0],w[2]))@RX(-math.degrees(math.asin(w[1])))@RZ(LEAN[n%NP])
for n in range(0,NP,2): m=Mesh(); m.box((0,-.55,0),(7.4,.6,1.4),hexc('5a4a46'),bev=0); P.put('track_%d'%(n//64),m,stand(n))
for n in range(0,NP,9):                                 # a row of lamps down both sides, as at a fair
    if not any(abs(n*TRACK['step']-q)<70 for q in TRACK['at']+[TRACK['total']]): m=Mesh(); [m.ball((s*5.1,1.3,0),(.75,.75,.75),hexc('fff0b0') if n%18 else hexc('ff6a4a'),8,5) for s in(-1,1)]; P.ck('track_%d'%(n//64)).merge(moved(m,stand(n)))
def legs(n):
    x,y,z=PATH[n]; w=WAY[n]; h=y-3.9; r_,a=math.hypot(x,z),math.degrees(math.atan2(z,x)); low=-30.0 if PLAZA<r_<BANK else 0.0
    if any(abs((a-b+180)%360-180)<math.degrees((RW+9)/r_) and r_<r1+30 for b,r1 in AVENUES) or any(u-7<r_<v+7 for u,v in((RA,RB),(MA,MB),(RC,RD),(PLAZA-8,PLAZA+8),(BANK-8,BANK+8))) or h<14 or (abs(a+90)<4.6 and r_>930): return
    for px,pz in SPOTS:
        if math.hypot(px-x,pz-z)<30: return
    SPOTS.append((x,z)); turn=yaw(w[0],w[2]); m=Mesh(); tall=h-low
    if tall<34:
        m.sheets((0,low+tall/2,0),(4.6,tall,4.6),WHITE,'rust',4.6); m.box((0,low+1.1,0),(7.4,2.2,7.4),DARK); m.box((0,h-.7,0),(11.4,1.6,6.0),DARK); leaf_gear(m,(0,h-7.4,2.3),2.6,BRASS,1.0); [scowl(m,RY(b)@T(0,low+6.6,2.3),.66) for b in(0,180)]; P.box(x,h/2,z,5.4,h,5.4,turn) if low==0 else None
    else:                                               # a tall one is a frame that stands with its feet apart
        foot=5+tall*.13; k=max(2,int(round(tall/26.0))); at=lambda s,f:(s*(foot+(4.6-foot)*f),low+tall*f,0)
        for s in(-1,1):
            m.cyl(at(s,0),at(s,1),1.25,STEEL,r2=1.0,n=8); m.box((s*foot,low+1.1,0),(7.4,2.2,7.4),DARK); m.ball((s*foot,low+2.6,0),1.9,BRASS,9,5); p=(T(x,0,z)@RY(turn)).p((s*foot,0,0)); P.box(p[0],12,p[2],6,24,6,turn) if low==0 else None
        for i in range(k): [m.cyl(at(s,i/k),at(-s,(i+1)/k),.55,IRON,n=6,cap=False) for s in(-1,1)]; m.box((0,low+tall*(i+1)/k-.4,0),(abs(at(1,(i+1)/k)[0])*2,1.1,1.1),BRASS,bev=0)
        m.box((0,h-.7,0),(11.4,1.6,6.0),DARK); leaf_gear(m,(0,low+tall*.5,0),3.4,BRASS,1.2); leaf_gear(m,(0,low+tall*.5,1.1),1.9,GOLD,.5)
    P.put('legs_'+cell(x,z),m,T(x,0,z)@RY(turn))
SPOTS=[]
for n in range(0,NP,1): legs(n) if n%13==0 or (n%13 in(3,6,9) and not any(math.hypot(px-PATH[n][0],pz-PATH[n][2])<62 for px,pz in SPOTS[-3:])) else None
R0,R1,SA,UP_=RT+6.0,RT+25.0,6.0*J*1.15,46.0                    # the near and far edge of a platform, how far round its stairs are and how long they run
for c,name in STOPS:
    key='stop_%d'%(c%360); N_=14; W3=lambda r,a,y:(lambda o:(o[0],y,o[1]))(pt(r,a)); HW=math.degrees(6.7/R1)
    for n in range(N_):
        a,b=c-FLAT+2*FLAT*n/N_,c-FLAT+2*FLAT*(n+1)/N_; mid=(a+b)/2; w=2*FLAT/N_*math.pi/180*(RT+15)
        for r0,r1,col,mat,y in((R0,R1,(226,230,240),'pave',0),(R0,R0+1.9,GOLD,'plain',.05),(R0+.6,R0+1.2,TAPE,'plain',.09)): floor_(key,[W3(r0,a,PLAT+y),W3(r1,a,PLAT+y),W3(r1,b,PLAT+y),W3(r0,b,PLAT+y)],col,mat)
        for r,to in((R0,(0,PLAT,0)),(R1,W3(3000,mid,PLAT))): face(key,[W3(r,a,PLAT-3),W3(r,b,PLAT-3),W3(r,b,PLAT),W3(r,a,PLAT)],(220,226,240),'rust',to,[(0,1),(1,1),(1,0),(0,0)]); face(key,[W3(r+(.1 if r>R0 else -.1),a,PLAT-.7),W3(r+(.1 if r>R0 else -.1),b,PLAT-.7),W3(r+(.1 if r>R0 else -.1),b,PLAT),W3(r+(.1 if r>R0 else -.1),a,PLAT)],GOLD,'plain',to)
        face(key,[W3(R0,a,PLAT-3),W3(R1,a,PLAT-3),W3(R1,b,PLAT-3),W3(R0,b,PLAT-3)],(120,126,142),'rust',(0,-9999,0),[(0,0),(3,0),(3,1),(0,1)])
        x,z=pt((R0+R1)/2,mid); P.box(x,PLAT-1.5,z,w+.6,3,R1-R0,inward(mid)); x,z=pt(R0-.5,mid); P.box(x,PLAT+8,z,w+.6,16,1.0,inward(mid))
    for e in(-1,1): x,z=pt((R0+R1)/2,c+e*FLAT); P.box(x,PLAT+5,z,1.2,10,R1-R0,inward(c+e*FLAT))
    for a0,a1 in((c-FLAT,c-SA-HW),(c-SA+HW,c+SA-HW),(c+SA+HW,c+FLAT)):      # the rail along the outside
        L=math.radians(a1-a0)*R1; k=max(1,int(round(L/7.0))); m=Mesh()
        for i in range(k+1): q=W3(R1-.8,a0+(a1-a0)*i/k,PLAT); m.cyl(q,add(q,(0,4.4,0)),.4,DARK,n=7); m.ball(add(q,(0,4.9,0)),.72,BRASS,8,5)
        for i in range(k):
            q,t=W3(R1-.8,a0+(a1-a0)*i/k,PLAT),W3(R1-.8,a0+(a1-a0)*(i+1)/k,PLAT); [m.cyl(add(q,(0,y,0)),add(t,(0,y,0)),rr,col,n=6,cap=False) for y,rr,col in((4.2,.34,BRASS),(2.2,.24,IRON))]; am=a0+(a1-a0)*(i+.5)/k; x,z=pt(R1-.8,am); P.box(x,PLAT+5,z,L/k+.5,10,1.2,inward(am))
        P.put(key,m,X())
    m=Mesh()
    for e in(-1,1): q,t=W3(R0+1,c+e*FLAT,PLAT),W3(R1-.8,c+e*FLAT,PLAT); [m.cyl(add(q,(0,y,0)),add(t,(0,y,0)),rr,col,n=6) for y,rr,col in((4.2,.34,BRASS),(2.2,.24,IRON))]; m.cyl(q,add(q,(0,4.4,0)),.4,DARK,n=7); m.ball(add(q,(0,4.9,0)),.72,BRASS,8,5)
    for a in(c-9.2*J,c-3.3*J,c+3.3*J,c+9.2*J):                  # what it stands on, and what holds up the roof
        q,t=W3(R1-4,a,0),W3(R1-4,a,PLAT-3); m.cyl(q,t,1.9,STEEL,n=12); m.cyl(q,add(q,(0,2,0)),2.9,DARK,n=12); m.cyl(add(t,(0,-1.6,0)),t,2.9,BRASS,n=12); P.box(q[0],PLAT/2-2,q[2],4,PLAT-4,4,inward(a)); q=W3(R1-2.4,a,PLAT); m.cyl(q,add(q,(0,14,0)),.7,DARK,n=9); m.cyl(q,add(q,(0,1.2,0)),1.2,BRASS,n=9); P.box(q[0],PLAT+5,q[2],1.6,10,1.6,inward(a))
    P.put(key,m,X()); RW_=8; ry=PLAT+14
    for n in range(RW_):                                # a roof that turns up at the front like the brim of a hat
        a,b=c-10*J+20.0*J*n/RW_,c-10*J+20.0*J*(n+1)/RW_; pr=[(R0-1.5,2.6),(R0+4,.9),(R1-7,1.5),(R1+1.5,-.6)]; coat=next((JACKETS[i] for d,i,_ in DISTRICTS if (d-c)%360==0),hexc('5b6685'))
        for (r0,y0),(r1,y1) in zip(pr,pr[1:]):
            V=[W3(r0,a,ry+y0),W3(r1,a,ry+y1),W3(r1,b,ry+y1),W3(r0,b,ry+y0)]; face(key,[add(v,(0,.7,0)) for v in V],mix(coat,DIM,.35) if n%2 else mix(coat,WHITE,.12),'plain',(V[0][0],9999,V[0][2])); face(key,V,(120,122,140),'plain',(V[0][0],-9999,V[0][2]))
        for r,y,to in((R0-1.5,2.6,(0,ry,0)),(R1+1.5,-.6,W3(3000,(a+b)/2,ry))): face(key,[W3(r,a,ry+y-.3),W3(r,b,ry+y-.3),W3(r,b,ry+y+1.1),W3(r,a,ry+y+1.1)],GOLD,'plain',to)
    for side,r in((0,R0-1.2),(180,R1+1.2)):             # its name, for those who ride and for those who walk
        A=T(*W3(r,c,ry+5.4))@RY(inward(c)+side); m=Mesh(); m.box((0,0,0),(40,6.2,1.4),DARK); m.box((0,0,.8),(38.4,4.8,.3),INK); [gear(m,(s*22,0,.1),3.9,BRASS,12,1.2) for s in(-1,1)]; glare(m,T(0,6.2,-.3),1.25); P.put(key,m,A); P.label(name,A.p((0,0,1.05)),inward(c)+side,36,3.9)
    A=T(*W3(R0+5.4,c,PLAT+10.3))@RY(inward(c)+180); m=Mesh(); m.box((0,0,0),(22,4.6,.9),DARK); m.box((0,0,.5),(20.8,3.6,.2),INK); m.box((0,0,-.5),(20.8,3.6,.2),INK); [m.cyl((s*9,2.2,0),(s*9,4.9,0),.25,IRON,n=6) for s in(-1,1)]; [bulb(m,(s*9.6,2.3,0),.8) for s in(-1,1)]; P.put(key,m,A); q=A.p((0,0,.72)); P.plan.setdefault('station',[]).append([c%360,name]+[round(v,2) for v in(q[0],q[1],q[2],inward(c)+180)])
    for e in(-1,1):                                     # one way goes up by itself, the other has to be walked
        aa=c+e*SA; top,foot=W3(R1,aa,PLAT),W3(R1+UP_,aa,0); A=T(top[0],0,top[2])@RY(inward(aa)+180); m=Mesh(); up=e<0
        for u in(-6.6,6.6):
            with m.at(T(u,0,0)@RY(-90)): m.slab([(-1,PLAT-3),(-1,PLAT+4.4),(1,PLAT+4.4),(UP_-1,4.4),(UP_+2,3.8),(UP_+2,0),(UP_-6,0)],-.6,.6,hexc('727c92'))
            m.tube([(u,PLAT+1,-1.2),(u,PLAT+4.9,-.6),(u,PLAT+4.9,1),(u,4.9,UP_-1),(u,4.2,UP_+2.2),(u,1,UP_+2.4)],.55,hexc('a8302a'),8); p,q=A.p((u,0,1.0)),A.p((u,0,UP_+1)); P.wall((p[0],p[2]),(q[0],q[2]),PLAT+10)
        if not up:
            for i in range(20): y=PLAT*(1-i/20.0); z=(i+.5)*UP_/20; m.box((0,y-.7,z),(12.2,1.4,UP_/20+.02),hexc('9aa4b6'),bev=0); m.box((0,y-.1,z+UP_/40-.06),(12.3,.34,.3),GOLD,bev=0)
        m.sheets((0,(PLAT-3)/2,.4),(12.4,PLAT-3,.9),WHITE,'rust',6.2); q=A.p((0,0,.4)); P.box(q[0],(PLAT-3)/2,q[2],12.4,PLAT-3,1,inward(aa)); scowl(m,T(0,11,-.1)@RY(180),1.25); P.put(key,m,A)
        k=-7.0 if up else 0.0; P.plan['ramp'].append([round(v,2) for v in top+foot]+[12.2,k])
        if up: d=A.p((0,0,-1.5)); f=A.p((0,0,UP_+.8)); P.plan['escalator'].append([round(v,2) for v in(d[0],PLAT,d[2],f[0],0,f[2])]+[k])
# at the top of the highest hill the track goes in at a mouth and out at the back of the head
hd=min(range(len(TRACK['path'])),key=lambda n:abs(math.atan2(TRACK['path'][n][2],TRACK['path'][n][0])+PI/2)); HS=1.7; HP=TRACK['path'][hd]; a=-90.0; A=T(*HP)@RY(yaw(TRACK['way'][hd][0],TRACK['way'][hd][2]))@S(HS); h=HP[1]/HS; m=Mesh()
for s in(-1,1): m.sheets((s*17,-h/2+9,0),(16,h+18,26),WHITE,'rust',8.0); m.box((s*17,-h+1.6,0),(19,3.2,29),DARK); m.sheets((s*26.5,22,0),(5,12,12),WHITE,'bolt',4.0); [gear(m,RY(0)@(0,0,0) if 0 else (s*25,38,z),7,BRASS,12,2.4) for z in(-2,)]
m.sheets((0,31,0),(50,26,26),WHITE,'rust',8.0); m.box((0,44.6,0),(54,3,30),DARK); m.box((0,49,0),(38,7,22),hexc('3e4766')); m.box((0,53,0),(40,1.6,24),GOLD)
for t in(0,180):
    with m.at(RY(t)):
        for s in(-1,1):
            m.ball((s*11,29,13),(8.4,6.2,1.6),INK,18,8); m.ball((s*11,28.8,14),(6.4,4.4,1.8),RED,18,8); m.ball((s*10,28.2,15.6),(2.2,1.9,.9),HOT,9,5)
            with m.at(T(s*11.6,35.4,14.6)@RZ(s*19)): m.box((0,0,0),(21,4.8,5),hexc('5c6577'))
        m.slab([(-2.4,19.5),(2.4,19.5),(0,26.5)],12.8,15.4,hexc('8893a5')); m.box((0,18.6,13.6),(20,2.6,2.6),hexc('5c6577')); [m.box((-7.2+i*2.88,15.4,13.4),(2.3,4.4,1.8),hexc('dfe4ec') if i%2 else hexc('c3cbd6')) for i in range(6)]
P.put('tunnel',m,A); [P.box(A.p((s*17,0,0))[0],20,A.p((s*17,0,0))[2],17*HS,60,27*HS,0.0) for s in(-1,1)] if 0 else [P.box(A.p((s*17,0,0))[0],20,A.p((s*17,0,0))[2],27*HS,60,17*HS,0.0) for s in(-1,1)]
P.plan['rail']=dict(wide=RT,stops=[[b%360,n,round(d,2)] for (b,n),d in zip(STOPS,TRACK['at'])],plat=PLAT,edge=R0,step=TRACK['step'],total=TRACK['total'],tick=TICK,legs=TRACK['legs'],path=[[round(v,2) for v in q]+[round(b,2)] for q,b in zip(TRACK['path'],TRACK['bank'])]); P.plan['floor']=3600
# ---- the train itself: an engine in a hat, and a car for each department
k=Place('x'); k.dark=.95; m=Mesh(); COAT=hexc('39425f')
def wheels(m,zs,r):
    for z in zs:
        for s in(-1,1):
            with m.at(T(s*3.0,r,z)@RY(s*90)): gear(m,(0,0,0),r*.97,BRASS,10,.7); m.cyl((0,0,-.3),(0,0,.1),r*.86,DARK,n=14)
m.box((0,3.0,0),(8.8,1.6,31),DARK); wheels(m,(-11,-4.6,1.8,8.2),2.3)
for s in(-1,1): m.cyl((s*4.3,2.3,-11),(s*4.3,2.3,8.2),.35,STEEL,n=7); m.box((s*4.5,4.1,0),(.5,.6,31.4),GOLD,bev=0)
with m.at(T(0,8.3,0)@RX(90)): m.lathe([(4.3,-5),(4.3,12.6),(3.9,13.4),(0,13.4)],COAT,24); [m.ring((0,y,0),4.35,.3,GOLD,26,6) for y in(-1.5,4.5,10.5)]
glare(m,T(0,8.2,12.6),1.5); plate(m,[(-1.0,4.7),(1.0,4.7),(1.8,1.4),(0,.1),(-1.8,1.4)],15.4,16.1,TAPE); plate(m,[(-1.5,5.5),(1.5,5.5),(.9,4.5),(-.9,4.5)],15.3,16.3,hexc('e8463c'))
for s in(-1,1): plate(m,[(s*.6,5.6),(s*4.2,5.4),(s*3.4,3.0)],14.9,15.6,CREAM); m.cyl((s*3.7,11.2,13.0),(s*3.7,11.2,14.6),1.0,BRASS,r2=1.25,n=12); m.ball((s*3.7,11.2,14.6),(1.05,1.05,.4),hexc('fff0b0'),12,6)
for s in(-1,1): m.slab([(s*.2,.7),(s*5.2,.7),(s*4.6,3.2),(s*.2,3.2)][::s],14.6,15.2,GOLD)
m.lathe([(1.5,12.0),(1.5,13.0),(2.9,13.0),(2.9,13.6),(1.9,13.7),(2.2,18.2),(1.7,18.2),(1.5,17.4),(0,17.4)],hexc('23283a'),18); m.ring((0,14.5,0),2.06,.34,TAPE,20,6)          # the chimney is a top hat
with m.at(T(0,0,7.4)): m.ball((0,12.9,0),(1.3,1.5,1.3),BRASS,12,8); m.ball((0,14.5,0),.5,RED,8,5)
CZ=-10.3
for s in(-1,1): m.sheets((s*4.6,6.3,CZ),(.8,5.0,10),WHITE,'bolt',2.5); m.box((s*4.6,9.1,CZ),(1.2,.6,10.4),GOLD,bev=0); [m.box((s*4.6,11.2,CZ+z),(.8,4.2,.9),COAT,bev=0) for z in(-4.6,0,4.6)]; m.box((s*4.6,13.4,CZ),(.9,.9,10),COAT,bev=0)
m.sheets((0,8.6,CZ+4.8),(9.0,9.6,.6),WHITE,'rust',4.5); m.sheets((0,6.3,CZ-4.8),(9.0,5,.6),WHITE,'bolt',2.5); m.slab([(-5.9,13.8),(5.9,13.8),(4.6,15.4),(-4.6,15.4)],CZ-6,CZ+6,TAPE); m.box((0,13.9,CZ),(12.2,.5,12.4),GOLD,bev=0); gear(m,(0,16.6,CZ+1),1.9,BRASS,10,.7); k.put('Engine',m,X())
SEATS=[(u,z) for z in(8.3,2.8,-2.7,-8.2) for u in(2.5,-2.5)]
for n,coat in enumerate(JACKETS):
    m=Mesh(); m.box((0,2.1,0),(10.0,1.0,27),DARK); wheels(m,(-8.4,8.4),1.7); m.box((0,2.63,0),(9.4,.1,26.4),hexc('8a5a3a'),bev=0); [m.box((0,1.9,s*14.6),(1.3,.8,3.2),IRON,bev=0) for s in(-1,1)]
    for s in(-1,1):
        for z0,z1 in(((-13.2,13.2),) if s<0 else ((-13.2,-5.6),(-.2,13.2)) if 0 else ((-13.2,-10.0),(-6.2,-4.4),(-.7,1.0),(4.7,6.5),(10.2,13.2))):
            m.box((s*4.9,4.3,(z0+z1)/2),(.5,3.4,z1-z0),coat); m.box((s*4.9,6.1,(z0+z1)/2),(.9,.45,z1-z0+.2),GOLD,bev=0)
        m.sheets((0,4.5,s*13.1),(9.8,3.8,.6),WHITE,'bolt',1.9); m.box((0,6.6,s*13.1),(10.4,.5,1.0),GOLD,bev=0); glare(m,T(0,4.6,s*13.1)@RY(0 if s>0 else 180),.52)
        for e in(-1,1): m.cyl((e*4.8,2.6,s*13.1),(e*4.8,9.2,s*13.1),.28,BRASS,n=8); m.ball((e*4.8,9.45,s*13.1),(.5,.5,.5),hexc('fff0b0'),10,7)
    with m.at(T(-5.2,4.3,0)@RY(-90)): gear(m,(0,0,0),1.5,BRASS,10,.5)
    for z in(8.3,2.8,-2.7,-8.2):
        for u in(-2.5,2.5): m.box((u,3.3,z),(3.6,1.3,2.5),mul(coat,.8)); m.box((u,4.1,z),(3.8,.5,2.8),mix(coat,WHITE,.35)); m.box((u,4.9,z-1.55),(3.8,1.7,.5),mix(coat,WHITE,.2)); m.box((u,5.85,z-1.55),(4.0,.3,.8),GOLD,bev=0)
    k.put('Car%d'%n,m,X())
write(OUT+'/cog_train.glb',[dict(name=q,mesh=k.chunks[q]) for q in sorted(k.chunks)],'=tex/'); P.plan['seat']=[[u,4.35,z+.1] for u,z in SEATS]
P.plan['drop']=[0,HIGH+.35,GATE_Z-22,0]; P.plan['moat']=[PLAZA,BANK]; P.plan['tower']=[TOWER[0],0,TOWER[1],BIG]; P.plan['beam']=[[round(pt(r*F,a)[0],1),y*F,round(pt(r*F,a)[1],1)] for r,a,y in((714,-150,292),(714,-72,292),(714,-30,292),(714,20,292),(714,140,292),(714,200,292))]+[[s*40*BIG,92*BIG,TOWER[1]+30*BIG] for s in(-1,1)]
# ---- the airship that goes round the tower all day and looks down at everybody
m=Mesh(); HULL=hexc('59647e'); pr=[(0,-34),(6,-32.5),(11,-27),(14,-18),(15,-6),(15,6),(14,18),(11,27),(6,32.5),(0,34)]
with m.at(RX(90)): m.lathe(pr,lambda i,j:HULL if (j//2)%2 else mix(HULL,WHITE,.16),24); [m.ring((0,y,0),rr,.6,GOLD,28,6) for y,rr in((-18,14.1),(0,15.3),(18,14.1))]
glare(m,T(0,0,26),4.0); m.sheets((0,-17.5,2),(8,5.5,22),WHITE,'bolt',2.8); [m.box((s*4.1,-17,-5+e*5),(.4,2.4,3.4),hexc('ffdf8c'),bev=0) for s in(-1,1) for e in range(4)]; m.ball((0,-21,9),(2.4,1.8,2.4),hexc('fff0b0'),12,7)
for a in(0,90,180,270):
    with m.at(RZ(a)): plate(m,[(8,0),(22,0),(22,1.4),(8,1.4)],-34,-21,TAPE)
for s in(-1,1): m.cyl((s*8,-14,-6),(s*19,-9,-6),.7,IRON,n=7); m.cyl((s*19,-9,-11),(s*19,-9,-2),2.6,DARK,n=14); gear(m,(s*19,-9,-1.6),4.2,BRASS,10,.9); m.box((s*15.2,1,-2),(.5,9,34),INK,bev=0)
k=Place('x'); k.dark=.96; k.put('Airship',m,X()); write(OUT+'/airship.glb',[dict(name='Airship',mesh=k.chunks['Airship'])],'=tex/')
# ---- one step of an escalator, which city_place.gd sends down over and over
k=Place('x'); k.dark=.94; m=Mesh(); m.box((0,-.8,0),(11.8,1.6,2.9),hexc('8a94a8'),bev=0); [m.box((-5+i*1.0,.04,0),(.42,.1,2.8),hexc('5b6478'),bev=0) for i in range(11)]; m.box((0,.06,-1.36),(11.8,.14,.3),GOLD,bev=0); k.put('Step',m,X()); write(OUT+'/escalator_step.glb',[dict(name='Step',mesh=k.chunks['Step'])],'=tex/')
k=Place('x'); k.dark=1.0; k.put('Tree',tree_(),X()); k.put('Lamp',lamp_(),X()); write(OUT+'/city_bits.glb',[dict(name=q,mesh=k.chunks[q]) for q in sorted(k.chunks)],'=tex/')
P.save()
for c,g in sorted(P.chunks.items(),key=lambda e:-sum(len(q[3]) for q in e[1].parts.values()))[:14]: print(c,sum(len(q[3]) for q in g.parts.values())//3,end='  ')
