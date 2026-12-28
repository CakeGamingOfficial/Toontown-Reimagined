"""Lays out Hickory Hollow: the ground, the Big Hollow, the Nutcracker, the cider mill pond, the woods,
the plan hickory_street.gd reads, and the shops and Cog path files.
python street.py "<assets/neighborhoods/acorn_playground>". East is +x, north is -z, one unit is a foot.
The road is three straights 104 apart joined by two half circles. The ground is cut the way the playground's is."""
import sys,os,json
HERE=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,os.path.join(HERE,'..','acorn_playground')); sys.path.insert(0,HERE)
from woods import *
from hollow_names import SHOPS
import hollow_shops as shops
OUT=sys.argv[1]; R=random.Random(31); BLK=64.0; WATER=-1.7
A,B,C=-104.0,0.0,104.0; E0,W0=150.0,-150.0; WX,EX,RAD=-100.0,100.0,52.0
HALF,LINE,WALL=11.0,21.0,22.4; NUTX=-20.0; PLAZA=25.0; POND=(-58.0,46.0,29.0,17.0); HQ=(0.0,-21.0); HOL=(151.2,34.0,70.0)
plan=dict(place=[],solid=[],deck=[],round=[],outhouse=[],label=[],woods=dict(solid=[],post=[],wall=[],hull=[]),dock=[],gate=[[E0,A,-1,0],[W0,C,1,0]])
wood=plan['woods']; chunks={}; DECO='deco'
def smooth(a,b,v): t=max(0,min(1,(v-a)/(b-a))); return t*t*(3-2*t)
memo={}
def cached(f):
    def g(x,z):
        k=(f.__name__,round(x,3),round(z,3))
        if k not in memo: memo[k]=f(x,z)
        return memo[k]
    return g
# --- the line down the middle -------------------------------------------------
SEG=[E0-WX,math.pi*RAD,EX-WX,math.pi*RAD,EX-W0]; TOTAL=sum(SEG)
def along(s):
    """the point s feet from the first tunnel, and the way on"""
    if s<SEG[0]: return (E0-s,A),(-1,0)
    s-=SEG[0]
    if s<SEG[1]: t=s/RAD; return (WX-RAD*math.sin(t),A+RAD-RAD*math.cos(t)),(-math.cos(t),math.sin(t))
    s-=SEG[1]
    if s<SEG[2]: return (WX+s,B),(1,0)
    s-=SEG[2]
    if s<SEG[3]: t=s/RAD; return (EX+RAD*math.sin(t),B+RAD-RAD*math.cos(t)),(math.cos(t),math.sin(t))
    s-=SEG[3]; return (EX-s,C),(-1,0)
@cached
def mid(x,z):
    """how far from the middle of the road"""
    d=min(math.hypot(x-max(WX,min(E0+14,x)),z-A),math.hypot(x-max(WX,min(EX,x)),z-B),math.hypot(x-max(W0-14,min(EX,x)),z-C))
    if x<WX: d=min(d,abs(math.hypot(x-WX,z-(A+RAD))-RAD))
    if x>EX: d=min(d,abs(math.hypot(x-EX,z-(B+RAD))-RAD))
    return d
def oval(x,z,g): return (math.hypot((x-POND[0])/(POND[2]+g),(z-POND[1])/(POND[3]+g))-1)*(POND[3]+g)
@cached
def road(x,z): return min(mid(x,z)-HALF,math.hypot(x-NUTX,z-C)-PLAZA,max(abs(x-POND[0])-5,abs(z-17)-9))
@cached
def walk(x,z):
    """below 0 where Toons can go"""
    d=min(mid(x,z)-WALL,math.hypot(x-NUTX,z-C)-PLAZA-2.2,oval(x,z,7.2),max(abs(x-POND[0])-26,abs(z-24)-8))
    if z<A+40: d=max(d,x-E0-1.5)
    if z>C-40 and x<WX: d=max(d,W0-1.5-x)
    return d
def shore(x,z):
    q=math.hypot((x-POND[0])/POND[2],(z-POND[1])/POND[3]); return (1-q)*(POND[2]*POND[3])/max(1e-6,math.hypot((x-POND[0])*POND[3]/POND[2],(z-POND[1])*POND[2]/POND[3]))*q if q>.3 else 14
def gate(x,z): return min(math.hypot(max(0,-((x-gx)*ox)*-1 if 0 else 0,(-(x-gx)*ox)-36,(x-gx)*ox),max(0,abs(z-gz)-24)) for gx,gz,ox,_ in plan['gate'])
def H(x,z):
    n=.5+.28*math.sin(x*.067+2.1)*math.cos(z*.06+.4)+.22*math.sin(x*.029-z*.046); w=walk(x,z); g=gate(x,z)
    edge=max(0,abs(x)-172,abs(z)-128); h=1.5*n*smooth(13,24,w)*smooth(2,14,g)+(4+9*n)*smooth(0,50,edge)*smooth(2,24,g)
    s=shore(x,z)
    if s>0: h=-4.6*smooth(0,8,s)
    return h
def ck(x,z,kind=None): return chunks.setdefault((kind or DECO,math.floor(x/BLK),math.floor(z/BLK)),Mesh())
DARKEN=[]
def put(x,z,yaw=0,y=None,k=1.0): return ck(x,z).at(T(x,H(x,z) if y is None else y,z)@RY(yaw)@S(k))
def post(x,z,r,h=8): wood['post'].append([round(x,2),round(H(x,z),2),round(z,2),r,h]); DARKEN.append((x,z,r+2.2))
def solid(x,z,w,d,h,yaw=0,y=0): wood['solid'].append([round(x,2),round(y+h/2,2),round(z,2),w,h,d,yaw]); DARKEN.append((x,z,max(w,d)*.6+2))
def turn(x,z,yaw,a,b): t=math.radians(yaw); return (x+math.cos(t)*a+math.sin(t)*b,z-math.sin(t)*a+math.cos(t)*b)
def label(x,y,z,yaw,t,w,h,c=(255,243,206)): plan['label'].append(dict(p=[round(x,2),round(y,2),round(z,2)],yaw=yaw,r=0,t=t,w=w,h=h,c=[round(v/255,3) for v in c]))
# --- shops -----------------------------------------------------------------------
info=json.load(open(os.path.join(HERE,'shops_info.json')))
SPOT=[(x,A,-1) for x in(122,70,18,-34,-86)]+[(x,A,1) for x in(122,70,18,-34,-80)]+[(x,B,-1) for x in(-88,-48,48,88)]+[(x,B,1) for x in(6,45,85)]+[(x,C,-1) for x in(85,45,-72,-112)]+[(x,C,1) for x in(85,45,-72)]
NAMED={k[0]:k for k in SHOPS}
row=[]
# the numbers go along the street, so neighbours have neighbouring numbers
for b,((x,c,s),k) in enumerate(zip(SPOT,SHOPS),1):
    f=info[k[0]]; z=c+s*LINE; yaw=0 if s<0 else 180; plan['place'].append(dict(b=b,d=f['d'],m=k[0],p=[x,0,z],s=1,sign=f['sign'],w=f['w'],yaw=yaw)); row.append((x,z,yaw,f['w'],k[3])); DARKEN.append((x,z-(5 if s<0 else -5),11))
DARKEN.append((HQ[0],HQ[1]-8,14))
SHED=[(96,A,-1),(-60,A,-1),(-8,A,1),(-68,B,-1),(68,B,-1),(26,B,1),(65,C,-1),(65,C,1),(-98,C,1)]
def lane(s,side):
    p,d=along(s); o=6.0; q=abs(p[0]-NUTX) if s>TOTAL-SEG[4] else 99
    if q<17: o=max(o,math.sqrt(17.5**2-q*q))
    return (round(p[0]-d[1]*o*side,3),round(p[1]+d[0]*o*side,3))
ex=[]
for x,c,s in SHED:
    z=c+s*(LINE-5.4); yaw=0 if s<0 else 180; plan['outhouse'].append(dict(p=[x,0,z],yaw=yaw)); ex.append(dict(exit=[x,0,c+s*6.0],pos=[x,.1,z+s*1.9])); DARKEN.append((x,z+s*3,6))
# the lane goes up one side and back down the other
S0,S1=16.0,TOTAL-16.0; pts=[]
def sat(x,c): return (E0-x) if c==A else (SEG[0]+SEG[1]+x-WX if c==B else SEG[0]+SEG[1]+SEG[2]+SEG[3]+EX-x)
def sideof(c,s): return (-1 if s>0 else 1) if c!=B else (1 if s>0 else -1)
for side in(1,-1):
    marks=sorted({round(S0+(S1-S0)*i/66,2) for i in range(67)}); must=sorted(sat(x,c) for x,c,s in SHED if sideof(c,s)==side)
    marks=sorted([m for m in marks if all(abs(m-q)>5 for q in must)]+must); L=[lane(m,side) for m in marks]; pts+=L if side>0 else L[::-1]
pts=[[p[0],0,p[1]] for p in pts]
for e in ex: assert min(math.hypot(p[0]-e['exit'][0],p[2]-e['exit'][2]) for p in pts)<.1,('no lane by the hut',e)
cells=[]; s=34.0
while s<TOTAL-24:
    p,_=along(s)
    if math.hypot(p[0]-NUTX,p[1]-C)>27 and not(p[0]>130 and HOL[1]-14<p[1]<HOL[2]+14) and all(math.hypot(p[0]-q['pos'][0],p[1]-q['pos'][2])>20 for q in cells): cells.append(dict(height=20,width=20,pos=[round(p[0],2),0,round(p[1],2)],zone=str(19101+len(cells)))); s+=24
    else: s+=2
MIX=[40,20,20,20]
suits=dict(zone=19100,count=12,tracks=MIX,levels=[3,4,5,6],max_type=6,points=pts,edges=[[i,(i+1)%len(pts)] for i in range(len(pts))],cells=cells)
blocks=[]
for b,(x,z,yaw,w,t) in enumerate(row,1):
    d=sorted(range(len(SHED)),key=lambda i:math.hypot(SHED[i][0]-x,(SHED[i][1]+SHED[i][2]*LINE-z)*1.6))[:2]; blocks.append(dict(block=b,title=t,pos=[x,0,z],doors=[ex[i] for i in d],narrow=True))
# --- the wall nobody sees, and the branch fence in front of the woods ---------------
def contour(f,box,step):
    x0,x1,z0,z1=box; S_=[]; nx,nz=int((x1-x0)/step),int((z1-z0)/step)
    for i in range(nx):
        for j in range(nz):
            q=[(x0+i*step,z0+j*step),(x0+i*step+step,z0+j*step),(x0+i*step+step,z0+j*step+step),(x0+i*step,z0+j*step+step)]
            for t in((q[0],q[1],q[2]),(q[0],q[2],q[3])):
                v=[f(*p) for p in t]; c=[]
                for k in range(3):
                    a,b,u,w=t[k],t[(k+1)%3],v[k],v[(k+1)%3]
                    if (u<0)!=(w<0): r=u/(u-w); c.append((round(a[0]+(b[0]-a[0])*r,4),round(a[1]+(b[1]-a[1])*r,4)))
                if len(c)==2 and c[0]!=c[1]: S_.append(tuple(c))
    J={}
    for a,b in S_: J.setdefault(a,[]).append(b); J.setdefault(b,[]).append(a)
    out=[]; seen=set()
    for p in J:
        if p in seen: continue
        line=[p]; seen.add(p)
        while True:
            n=[q for q in J[line[-1]] if q not in seen]
            if not n: break
            line.append(n[0]); seen.add(n[0])
        out.append(line+[line[0]])
    return out
def thin(P,e):
    if len(P)<3: return P
    a,b=P[0],P[-1]; dx,dz=b[0]-a[0],b[1]-a[1]; l=math.hypot(dx,dz)
    d=[(abs((p[0]-a[0])*dz-(p[1]-a[1])*dx)/l if l>1e-6 else math.hypot(p[0]-a[0],p[1]-a[1]),i) for i,p in enumerate(P)]; m,i=max(d)
    return [a,b] if m<e else thin(P[:i+1],e)[:-1]+thin(P[i:],e)
edge=contour(walk,(-200.3,200.3,-150.3,150.3),2.9); print('walls',[len(l) for l in edge])
SHOPAT=[(x,z,w/2+.4) for x,z,_,w,_ in row]+[(HQ[0],HQ[1],8.6)]
FENCE=[]
for l in edge:
    k=len(l)//2; Q=thin(l[:k+1],.35)[:-1]+thin(l[k:],.35)
    for a,b in zip(Q,Q[1:]):
        L=math.hypot(b[0]-a[0],b[1]-a[1]); n=max(1,math.ceil(L/9)); way=None
        for i in range(n):
            p,q=[(a[0]+(b[0]-a[0])*(i+u)/n,a[1]+(b[1]-a[1])*(i+u)/n) for u in(0,1)]; m=((p[0]+q[0])/2,(p[1]+q[1])/2)
            if any(abs(m[0]-gx)<4 and abs(m[1]-gz)<12.5 for gx,gz,_,_ in plan['gate']): continue
            wood['wall'].append([round(v,2) for v in(p[0],p[1],q[0],q[1],-1,25)]); FENCE.append((p,q))
gx=E0
for gx,gz,ox,_ in plan['gate']:
    for k in(-1,1): wood['wall'].append([gx-ox*1.5,gz+k*8.4,gx-ox*1.5,gz+k*24,-1,25])
def rail(a,b):
    m=ck(*a); ha,hb=H(*a),H(*b); c=((a[0]+b[0])/2,(a[1]+b[1])/2)
    for q,w in((1.2,.28),(2.5,.24)): e=R.uniform(-.2,.2); m.cyl((a[0],ha+q+e,a[1]),(b[0],hb+q-e,b[1]),w,BARK,n=6,cap=False)
    with m.at(T(a[0],ha-.3,a[1])@RZ(R.uniform(-3,3))): m.cyl((0,0,0),(0,3.6,0),.5,BARK,r2=.42,n=8,mat='bark'); m.lathe([(.42,3.5),(.78,3.55),(.78,3.8),(.5,4.25),(0,4.5)],CAPC,9)
def clear(p,g=0): return all(abs(p[0]-x)>w+g or abs(p[1]-z)>8 for x,z,w in SHOPAT) and gate(*p)>1.5+g and not(HOL[1]-1<p[1]<HOL[2]+1 and p[0]>120)
for a,b in FENCE:
    if clear(a) and clear(b) and clear(((a[0]+b[0])/2,(a[1]+b[1])/2)): rail(a,b)
# --- the Big Hollow: the road goes through a fallen log -------------------------------
hx,z0,z1=HOL; hm=Mesh(); N=26
def ring_(r,y,z,j,w=0): t=math.radians(-100+200*j/N); k=1+w*(math.sin(j*2.3+z*.13)+.6*math.sin(j*4.1-z*.07)); return (hx+r*k*math.sin(t),max(-1,y*k*math.cos(t)),z)
ZS_=[z0+(z1-z0)*i/6 for i in range(7)]
for i in range(6):
    for j in range(N):
        flare=lambda z:1+.07*(abs(z-(z0+z1)/2)/18)**4
        q=[ring_(19.5*flare(ZS_[i]),23*flare(ZS_[i]),ZS_[i],j,.018),ring_(19.5*flare(ZS_[i+1]),23*flare(ZS_[i+1]),ZS_[i+1],j,.018),ring_(19.5*flare(ZS_[i+1]),23*flare(ZS_[i+1]),ZS_[i+1],j+1,.018),ring_(19.5*flare(ZS_[i]),23*flare(ZS_[i]),ZS_[i],j+1,.018)]
        hm.poly(q,BARK,'bark',uv=[(j/N*7,ZS_[i]/9),(j/N*7,ZS_[i+1]/9),((j+1)/N*7,ZS_[i+1]/9),((j+1)/N*7,ZS_[i]/9)])
        p=[ring_(15,18.5,z,u) for z,u in((ZS_[i],j),(ZS_[i],j+1),(ZS_[i+1],j+1),(ZS_[i+1],j))]; k=.62-.16*math.sin(math.pi*(i+.5)/6); hm.poly(p,mul((205,140,92),k),'bark',flat=True,uv=[(j/N*6,ZS_[i]/9),((j+1)/N*6,ZS_[i]/9),((j+1)/N*6,ZS_[i+1]/9),(j/N*6,ZS_[i+1]/9)])
for z,s in((z0,-1),(z1,1)):
    f=1.07
    for j in range(N):
        for (r0,y0),(r1,y1),c in(((15,18.5),(16.6,20.2),TAN),((16.6,20.2),(17.8,21.6),mul(TAN,.84)),((17.8,21.6),(19.5*f,23*f),mul(BARK,1.1))):
            q=[ring_(r0,y0,z,j),ring_(r1,y1,z,j),ring_(r1,y1,z,j+1),ring_(r0,y0,z,j+1)]; hm.poly(q if s<0 else q[::-1],c,flat=True)
    with hm.at(T(hx,25.6,z+s*1.1)@RY(0 if s>0 else 180)): board(hm,(0,0,0),22,4.2); [hm.cyl((k*8,-4,-.6),(k*8,0,-.6),.5,BARK,n=7) for k in(-1,1)]; [acorn(hm,T(k*12.4,-2.0,0),4.4,k<0) for k in(-1,1)]
    label(hx,25.6,z+s*1.62,0 if s>0 else 180,'THE BIG HOLLOW',19,3.0)
q=random.Random(4)
for i in range(15):
    t=math.radians(q.uniform(-62,62)); z=q.uniform(z0+3,z1-3); r=q.uniform(2.6,4.4); blob(hm,(hx+20*math.sin(t),23.4*math.cos(t)-.6,z),(r,r*.5,r),mix(MOSS,GOLD,q.uniform(0,.35)),9,6)
for t,z,s,c in((-70,40,4,RED),(-58,46,2.8,FALL[1]),(66,60,4,SK if 0 else hexc('4f9fd8')),(55,54,2.6,RED),(-72,64,3.2,hexc('9a62c0')),(70,42,3,FALL[0])): a=math.radians(t); mushroom(hm,T(hx+19.6*math.sin(a),23*math.cos(a)-.8,z)@RZ(-t*.55),s,c,5)
for i,z in enumerate((40,48,56,64)):        # lanterns, glowing mushrooms and somebody in the walls
    hm.cyl((hx,18.3,z),(hx,15.6,z),.06,INKY,n=4); acorn(hm,T(hx,13.3,z),2.4); hm.ball((hx,14.0,z),(.98,.72,.98),hexc('ffe48a'),12,7)
    for k in(-1,1): m_=hexc(('7fe0c8','ffd45e','ff9ecb','9ad0ff')[(i+(k>0))%4]); mushroom(hm,T(hx+k*13.7,0,z+k*2),1.6+.5*(i%2),m_,0)
for x,y,z,yaw in((-14.0,7,44,90),(14.0,8.5,52,-90),(-12.7,10.5,60,90)):
    with hm.at(T(hx+x,y,z)@RY(yaw)): hm.ball((0,0,0),(1.7,1.25,.3),INKY,14,5); eyes(hm,(0,0,.2),1.05,1.05)
for k in(-1,1): solid(hx+k*20.2,(z0+z1)/2,11,z1-z0,22)
wood['hull'].append([[hx-26,18.6,z0],[hx+26,18.6,z0],[hx-26,18.6,z1],[hx+26,18.6,z1],[hx-26,21,z0],[hx+26,21,z0],[hx-26,21,z1],[hx+26,21,z1]]); DARKEN.append((hx,(z0+z1)/2,24))
# --- the Nutcracker -----------------------------------------------------------------------
nut=Mesh(); jaw=Mesh(); RD,NV,SKIN=hexc('d23c34'),hexc('3558a8'),hexc('fbd3a4')
stone=ck(NUTX,C)
with stone.at(T(NUTX,0,C)):
    stone.lathe([(9.4,-.2),(9.4,1.2),(8.8,1.5),(0,1.5)],lambda i,j:[TAN,mul(TAN,.86)][j%2] if i==0 else hexc('c9955a'),28,mat='plain'); stone.lathe([(9.8,1.0),(9.9,1.3),(9.2,1.7),(8.6,1.5)],BARK,28)
    for i in range(10): a=math.radians(i*36+18); mushroom(stone,T(11.4*math.sin(a),0,11.4*math.cos(a)),1.0+.35*(i%3),[RED,FALL[1],hexc('9a62c0')][i%3],4)
with nut.at(RY(90)):
    for k in(-1,1):
        nut.ball((k*2.4,.75,.9),(1.7,.95,2.6),INKY,12,6); nut.cyl((k*2.3,.6,0),(k*2.3,4.2,0),1.5,INKY,n=14); nut.cyl((k*2.3,4.2,0),(k*2.2,8.4,0),1.55,NV,r2=1.8,n=14); nut.lathe_=0; nut.ring((k*2.3,4.2,0),1.55,.2,GOLD,16,5); nut.box((k*3.95,6.3,0),(.12,4.0,.6),GOLD)
    nut.lathe([(3.9,8.2),(4.5,8.8),(4.2,11),(4.7,14.6),(4.1,16.0),(1.8,16.6)],RD,24,sq=(1,.78)); nut.lathe([(4.55,9.6),(4.6,10.7)],INKY,24,sq=(1,.79)); nut.box((0,10.15,3.55),(1.7,1.5,.3),GOLD); nut.box((0,10.15,3.68),(1.0,.8,.2),INKY)
    for y in(12.0,13.4,14.8): [nut.ball((k*1.15,y,3.45+.12*(y>13)),.34,GOLD,8,5) for k in(-1,1)]; nut.box((0,y,3.42+.1*(y>13)),(2.0,.16,.14),GOLD)
    for k in(-1,1):
        nut.ball((k*4.9,15.0,0),(1.7,1.0,1.6),GOLD,12,6); [nut.cyl((k*4.9+1.4*math.sin(a*.7),14.6,1.4*math.cos(a*.7)),(k*4.9+1.6*math.sin(a*.7),13.4,1.6*math.cos(a*.7)),.14,GOLD,n=4) for a in range(9)]
    nut.tube([(-5.1,14.6,0),(-5.7,11.6,.4),(-5.4,9.2,1.2)],[1.15,1.05,.9],RD,11); nut.ball((-5.4,8.4,1.5),1.0,WHITE,11,7); nut.ring((-5.42,9.3,1.2),.95,.18,GOLD,12,5)
    nut.tube([(5.1,14.6,0),(6.6,12.4,1.4),(6.2,14.9,3.2)],[1.15,1.05,.9],RD,11); nut.ball((6.1,15.7,3.6),1.0,WHITE,11,7); acorn(nut,T(6.1,16.2,3.7),3.4)
    nut.lathe([(2.6,16.2),(3.75,17.4),(3.85,22.6),(3.5,23.4)],SKIN,24,sq=(1,.95)); eyes(nut,(0,21.6,3.35),1.6,1.05); [nut.box((k*1.0,22.95,3.6),(1.5,.35,.4),WHITE) for k in(-1,1)]; nut.ball((0,20.4,3.95),(.62,.7,.62),hexc('f2a27c'),11,7); [nut.ball((k*2.3,20.0,3.0),(.8,.7,.3),hexc('f29a8a'),10,5) for k in(-1,1)]
    [nut.tube([(0,19.75,4.0),(k*1.2,19.55,3.95),(k*2.3,19.85,3.4),(k*2.9,20.6,2.9)],[.42,.4,.32,.1],WHITE,8) for k in(-1,1)]; nut.box((0,18.5,3.55),(2.5,1.9,.35),INKY); acorn(nut,T(0,17.75,3.6),1.0); nut.box((0,19.2,3.75),(2.3,.5,.22),WHITE)
    for a in range(9): t=math.radians(75+a*26.5); nut.ball((3.75*math.sin(t),20.6-.6*(a%2),3.5*math.cos(t)),(1.05,2.3,1.05),WHITE,9,6)
    nut.lathe([(3.95,23.0),(3.7,28.6),(4.1,29.4),(0,29.7)],NV,24); nut.lathe([(3.98,23.0),(4.05,24.2),(3.9,24.4)],GOLD,24); nut.lathe([(3.85,28.2),(4.2,29.4),(3.7,29.75)],GOLD,24); nut.slab([(4.2*math.cos(math.radians(a)),0) if 0 else (3.9*math.cos(math.radians(a)),1.5*math.sin(math.radians(a))) for a in range(180,361,20)],0,.2,INKY) if 0 else nut.box((0,23.15,4.1),(5.4,.3,1.6),INKY)
    with nut.at(T(0,26.4,3.75)@S(1.0)): nut.star((0,0),1.5,.1,GOLD); 
    nut.tube([(0,29.4,2.8),(0,31.2,2.9),(0,33.0,2.4)],[.35,.85,.3],RD,9)
with jaw.at(RY(90)): jaw.box((0,-.35,0),(2.7,1.5,.7),SKIN); jaw.box((0,.35,.28),(2.3,.45,.26),WHITE); jaw.tube([(-1.2,-.9,.2),(-.6,-2.3,.45),(0,-3.0,.5),(.6,-2.3,.45),(1.2,-.9,.2)],[.35,.75,.8,.75,.35],WHITE,8)
wood['post'].append([NUTX,0,C,9.6,32]); DARKEN.append((NUTX,C,15))
for k in(-1,1):
    with stone.at(T(NUTX,0,C+k*9.3)@RY(0 if k>0 else 180)): board(stone,(0,2.6,.5),12.5,2.5); [stone.cyl((s*4.4,0,.1),(s*4.4,2,.1),.4,BARK,n=7) for s in(-1,1)]
    label(NUTX,2.6,C+k*10.32,0 if k>0 else 180,'THE NUTCRACKER',11,1.7)
# --- the pond and the cider mill ------------------------------------------------------------
MX,MZ=-46.0,68.4; WHEEL=(-55.6,3.4,60.6)
with put(MX,MZ,180,0):
    m=ck(MX,MZ); F=shops.F; m.box((0,5,0),(15,10.4,11),hexc('c9473a'),'planks',vert=True,skip='Y'); m.box((0,.3,0),(15.8,1.6,11.8),hexc('a59a8c')); F.gable(m,15,11,10.2,5.6,hexc('8a5530'),hexc('c9473a'),CREAM,z=5.5,over=1.3)
    for k in(-1,1): m.box((k*7.5,5,5.5),(.6,10.4,.6),CREAM); m.box((k*7.5,5,-5.5),(.6,10.4,.6),CREAM)
    for x,y in((-3.6,6.4),(3.6,6.4),(0,12.4)):
        with m.at(T(x,y,5.6)): window(m,X(),1.25,CREAM)
    m.box((0,1.6,5.5),(4.4,3.0,.2),INKY); board(m,(0,9.2,5.9),11,2.1)
    for i,x in enumerate((-5.6,-3.2,4.6,6.8)): barrel(m,(x,1.1,6.0-.5*(i%2)),1.05,2.3); i%2 and [apple(m,(x+a*.4,3.2,5.7),.42,RED,8) for a in(-1,0,1)]
    apple(m,(0,15.4,3.6),1.7,RED,16); eyes(m,(0,17.2,5.1),.7,1.0); smile(m,(0,16.4,5.25),.8)
label(MX,9.2,MZ-6.42,180,'CIDER MILL',9.6,1.6); solid(MX,MZ,16,12,14)
wheel=Mesh()
for k in(-1.3,1.3): wheel.ring((k,0,0),6.0,.32,BARK,26,6,'x'); wheel.ring((k,0,0),3.0,.22,TAN,18,5,'x')
for i in range(12):
    t=2*math.pi*i/12; c_,s_=math.cos(t),math.sin(t)
    if i%2==0: [wheel.cyl((k,0,0),(k,6*c_,6*s_),.24,TAN,n=6,cap=False) for k in(-1.3,1.3)]
    with wheel.at(RX(360*i/12)): wheel.box((0,5.7,0),(2.7,1.7,.24),[TAN,mul(TAN,.85)][i%2],'planks')
wheel.cyl((-2,0,0),(4.0,0,0),.55,mul(BARK,.8),n=10)
DOCKS=(1.75,2.62,3.67,4.55)
def slope(f,x,z):
    e=.3; g=(f(x+e,z)-f(x-e,z),f(x,z+e)-f(x,z-e)); l=math.hypot(*g) or 1; return (g[0]/l,g[1]/l)
for a in DOCKS:
    best=min((abs(shore(POND[0]+POND[2]*q_*math.sin(a),POND[1]+POND[3]*q_*math.cos(a))-7.6),q_) for q_ in [i/200 for i in range(70,200)])[1]; x,z=POND[0]+POND[2]*best*math.sin(a),POND[1]+POND[3]*best*math.cos(a); g=slope(shore,x,z); plan['dock'].append([round(x,1),.35,round(z,1),round(math.degrees(math.atan2(-g[0],-g[1])),1)])
plan['fisher']=[POND[0]-8.5,round(H(POND[0]-8.5,25.5),2),25.5,180]; DARKEN.append((POND[0]-8.5,25.5,3))
for i in range(50):
    a=i*2*math.pi/50+R.uniform(-.05,.05)
    if any(abs((a-b+math.pi)%(2*math.pi)-math.pi)<.24 for b in DOCKS): continue
    q_=1-2.4/20; x,z=POND[0]+POND[2]*q_*math.sin(a),POND[1]+POND[3]*q_*math.cos(a); m=ck(x,z); y=H(x,z)
    if abs(x-WHEEL[0])<4 and z>52 or abs(x-MX)<8 and z>58: continue
    for k in range(3): xx,zz=x+R.uniform(-.8,.8),z+R.uniform(-.6,.6); h=R.uniform(3.2,4.8); m.cyl((xx,y,zz),(xx+R.uniform(-.2,.2),y+h,zz),.08,GREEN,n=4,cap=False); k and m.cyl((xx,y+h-1.2,zz),(xx,y+h-.1,zz),.22,BROWN,n=6)
for dx,dz,r in((-17,7,1.5),(-14.5,9,1.1),(16,3,1.4),(13.5,5.5,1.0),(-3,-11.5,1.2),(2,9.6,1.3),(-20,-3,1.2)):
    x,z=POND[0]+dx,POND[1]+dz; m=ck(x,z); m.poly([(x,WATER+.06,z)]+[(x+r*math.sin(t),WATER+.06,z+r*math.cos(t)) for t in [.3+i*(2*math.pi-.6)/12 for i in range(13)]],hexc('63b04a'),flat=True); r>1.25 and m.ball((x+.3,WATER+.3,z),(.5,.35,.5),PINK,8,5)
p=(POND[0],22.6)
with put(p[0],p[1],180,0):       # an arch at the way in
    m=ck(*p)
    for k in(-1,1): m.lathe([(1.0,-.3),(.7,1),(.55,12)],BARK,9,mat='bark') if 0 else m.cyl((k*7.4,-.3,0),(k*7.0,12,0),.8,BARK,r2=.6,n=9,mat='bark'); puff(m,(k*9.3,12.0,-.2),1.7,FALL[1 if k>0 else 0],10,6)
    board(m,(0,11.2,.4),14.5,2.7); 
label(p[0],11.2,p[1]-.92,180,'FISHING POND',12.5,1.9); label(p[0],11.2,p[1]+.92,0,'FISHING POND',12.5,1.9)
with put(p[0],p[1],0,0): board(ck(*p),(0,11.2,.4),14.5,2.7)
for k in(-1,1): post(p[0]+k*7.4,p[1],.9,12)
# --- the gag seller's cart, beside Toon HQ
CART=(-13.4,-19.8); solid(CART[0],CART[1],6.0,3.0,4,0)
with put(CART[0],CART[1],0,0):
    m=ck(*CART); m.box((0,2.0,0),(5.4,1.5,2.6),RED,'planks'); m.box((0,2.85,0),(5.9,.25,3.1),CREAM); m.box((0,1.2,0),(5.0,.25,2.2),BARK)
    for k in(-1,1):
        m.ring((k*1.7,1.05,1.5),.95,.16,BARK,18,6,'z'); [m.cyl((k*1.7,1.05,1.5),(k*1.7+.9*math.cos(a*math.pi/3),1.05+.9*math.sin(a*math.pi/3),1.5),.07,TAN,n=5) for a in range(6)]; m.ball((k*1.7,1.05,1.55),(.25,.25,.2),GOLD,8,5)
        for z in(-1.3,1.3): m.cyl((k*2.65,2.9,z),(k*2.65,6.4,z),.13,CREAM,n=7)
    for i in range(6):          # a striped awning with a wavy edge
        x0,x1=-3.3+i*1.1,-2.2+i*1.1; c=[RED,CREAM][i%2]
        for z,s in((2.1,1),(-2.1,-1)):
            q=[(x0,6.1,z),(x1,6.1,z),(x1,7.6,0),(x0,7.6,0)]; m.poly(q if s>0 else q[::-1],c,flat=True); m.poly([(x,y-.02,w) for x,y,w in(q[::-1] if s>0 else q)],mul(c,.75),flat=True); m.cyl(((x0+x1)/2,6.05,z-.06),((x0+x1)/2,6.05,z+.06),.55,c,n=12)
    for i,x in enumerate((-2.0,-.7,.6)):      # cream pies, a flower and a banana to show what is for sale
        m.lathe([(.35,2.98),(.55,3.25),(.6,3.3)],TAN,12) if 0 else m.cyl((x,2.98,.5),(x,3.3,.5),.4,hexc('d9923f'),r2=.55,n=12); m.ball((x,3.35,.5),(.5,.35,.5),[WHITE,PINK,WHITE][i],10,6); m.ball((x,3.72,.5),.13,RED,6,4)
    m.cyl((1.9,2.98,.4),(1.9,3.9,.4),.07,GREEN,n=5); [m.ball((1.9+.3*math.sin(a*1.257),4.1+.3*math.cos(a*1.257),.42),(.22,.22,.1),GOLD,7,4) for a in range(5)]; m.ball((1.9,4.1,.5),.18,ORANGE,7,5)
    board(m,(0,4.85,1.35),4.4,.95)
label(CART[0],4.85,CART[1]+1.95,0,'GAGS',2.9,.75)
# --- things that stand about ------------------------------------------------------------------
FULL=[(x,z,w/2+1) for x,z,_,w,_ in row]+[(x,c+s*LINE,5.5) for x,c,s in SHED]+[(HQ[0],HQ[1],13),(CART[0],CART[1],4)]
def free(x,z,r):
    """on the grass, clear of every door, hut and path"""
    return road(x,z)>r+.6 and all(abs(x-a)>w+r or abs(z-b)>10 for a,b,w in FULL) and gate(x,z)>r and shore(x,z)<-r and not(abs(x-hx)<30 and z0-4<z<z1+4) and math.hypot(x-MX,z-MZ)>11+r and all(math.hypot(x-e['exit'][0],z-e['exit'][2])>9 for e in ex) and math.hypot(x-HQ[0]-6.5,z-HQ[1]-1.5)>5+r and math.hypot(x-plan['fisher'][0],z-plan['fisher'][2])>3+r and math.hypot(x-POND[0],z-p[1])>8+r
lamps=[]; s=20.0
while s<TOTAL-14:
    for k in(-1,1):
        q_,d=along(s+(11 if k>0 else 0)); x,z=q_[0]-d[1]*k*13.0,q_[1]+d[0]*k*13.0
        if math.hypot(q_[0]-NUTX,q_[1]-C)<30: continue
        if free(x,z,.6) and all(math.hypot(x-a,z-b)>24 for a,b in lamps):
            lamps.append((x,z)); post(x,z,1.0,14)
            with put(x,z,math.degrees(math.atan2(d[1]*k,-d[0]*k))): lamp(ck(x,z))
    s+=5.5
benches=[]; s=30.0
while s<TOTAL-30:
    for k in(-1,1):
        q_,d=along(s); x,z=q_[0]-d[1]*k*15.5,q_[1]+d[0]*k*15.5
        if walk(x,z)<-3 and free(x,z,2.2) and all(math.hypot(x-a,z-b)>52 for a,b in benches) and all(math.hypot(x-a,z-b)>7 for a,b in lamps):
            benches.append((x,z)); yaw=math.degrees(math.atan2(d[1]*k,-d[0]*k)); solid(x,z,6.4,2.2,2.4,yaw)
            with put(x,z,yaw): bench(ck(x,z))
    s+=7
bits=[]
def bit(x,z,r):
    if not free(x,z,r) or any(math.hypot(x-a,z-b)<r+q_+.8 for a,b,q_ in bits+[(a,b,3.6) for a,b in benches]+[(a,b,1) for a,b in lamps]): return False
    bits.append((x,z,r)); return True
q=random.Random(17); n=0
for _ in range(5000):
    if n>=46: break
    s=q.uniform(8,TOTAL-8); k=q.choice((-1,1)); o=q.uniform(15.5,20.5); q_,d=along(s); x,z=q_[0]-d[1]*k*o,q_[1]+d[0]*k*o; sz=q.uniform(1.6,3.2)
    if walk(x,z)>-1.2 or not bit(x,z,sz*.8): continue
    n+=1; f=n%4
    with put(x,z,q.uniform(0,360)):
        m=ck(x,z)
        if f==0: c=[RED,FALL[1],hexc('9a62c0'),hexc('4f9fd8')][n//4%4]; mushroom(m,X(),sz*1.5,c); mushroom(m,T(sz,0,sz*.4),sz*.8,c,4)
        elif f==1: acorn(m,T(0,-.3,0)@RZ(q.uniform(-20,20)),sz*1.4,n%8==1)
        elif f==2: stump(m,sz*.6,sz*.6); mushroom(m,T(sz*.7,0,sz*.5),sz*.5,RED,3)
        else:
            for r_,y,c in((1.3,0,4),(1.0,.35,1),(.65,.7,0)): blob(m,(0,y*sz*.8,0),(r_*sz*.75,.42*sz,r_*sz*.75),FALL[c],10,5)
    f==3 or post(x,z,sz*(.5 if f else .6),sz*1.5)
# trees right behind the fence, then deeper woods
q=random.Random(23); trees=[]
def grow(x,z,h,cheap):
    r=h*.36
    if walk(x,z)<3.2 or gate(x,z)<9 or shore(x,z)>-3 or any(abs(x-a)<w+r*.72 and (-15-r*.6<(z-b)*(1 if (b<A or -30<b<B or 60<b<C) else -1)<4) for a,b,w in FULL): return
    if any(math.hypot(x-a,z-b)<(r+c)*.72 for a,b,c in trees) or (abs(x-hx)<24+r*.5 and z0-3<z<z1+3) or math.hypot(x-MX,z-MZ)<11+r*.7: return
    trees.append((x,z,r)); DARKEN.append((x,z,r*1.1)); c=FALL[len(trees)*2%5 if len(trees)%6 else 3] if len(trees)%7 else hexc('9dae42')
    m=ck(x,z,'far' if cheap else None)
    with m.at(T(x,H(x,z),z)@RY(q.uniform(0,360))): tree(m,h,c,len(trees),cheap=cheap)
for a,b in FENCE:
    m=((a[0]+b[0])/2,(a[1]+b[1])/2); g=slope(walk,*m); grow(m[0]+g[0]*q.uniform(4.5,7),m[1]+g[1]*q.uniform(4.5,7),q.uniform(16,23),False)
for _ in range(5200):
    x,z=q.uniform(-236,236),q.uniform(-196,196); w=walk(x,z)
    if 3<w<86: grow(x,z,q.uniform(18,27) if w<34 else q.uniform(24,34),w>24 or abs(z)>140 or abs(x)>186)
print('trees',len(trees),'lamps',len(lamps),'benches',len(benches),'bits',n)
# rope bridges between the treetops behind the first shops
for (xa,xb) in((96,44),(-8,-60)):
    z,y=A-41,19.0; m=ck((xa+xb)/2,z)
    for x in(xa,xb):
        with m.at(T(x,H(x,z),z)): m.lathe([(2.4,-.6),(1.5,2),(1.2,y),(1.0,y+7)],BARK,10,mat='bark'); m.lathe([(4.2,y-.5),(4.2,y),(0,y)],TAN,14,mat='planks'); [puff(m,(a,y+9+b,c),5.2,FALL[d]) for a,b,c,d in((0,2.5,-1,0),(-4,0,-2,1),(4,.4,-2,3))]; acorn(m,T(2.4,y,2.6),1.6)
    n=20; P_=[(xa+(xb-xa)*i/n,y+H(xa,z)-5.0*math.sin(math.pi*i/n),z) for i in range(n+1)]
    for a in P_[2:-1]: m.box((a[0],a[1],a[2]),(1.7,.25,3.0),TAN,'planks')
    for k in(-1.5,1.5): m.tube([(a[0],a[1]+2.6,a[2]+k) for a in P_[1::2]],.12,hexc('e9cf98'),5); [m.cyl((a[0],a[1],a[2]+k),(a[0],a[1]+2.6,a[2]+k),.07,hexc('e9cf98'),n=4,cap=False) for a in P_[2:-1:3]]
# leaves and flowers in the grass
for i in range(520):
    s=R.uniform(4,TOTAL-4); k=R.choice((-1,1)); o=R.uniform(3,21); q_,d=along(s); x,z=q_[0]-d[1]*k*o,q_[1]+d[0]*k*o; y=H(x,z)+.05; m=ck(x,z)
    if abs(x-hx)<20 and z0-2<z<z1+2: continue
    if i%5 or road(x,z)<1.4:
        t=R.uniform(0,6.28); w=R.uniform(.35,.6); m.poly([(x+w*u*math.cos(t)-w*v*math.sin(t),y+.03,z+w*u*math.sin(t)+w*v*math.cos(t)) for u,v in((0,-1),(-.5,-.1),(0,1),(.5,-.1))],FALL[i%5],flat=True)
    else:
        for u in range(3): a,b=x+R.uniform(-.8,.8),z+R.uniform(-.8,.8); h=R.uniform(.7,1.2); c=[WHITE,GOLD,PINK,PURPLE][i//5%4]; m.cyl((a,y-.1,b),(a,y+h,b),.06,GREEN,n=3,cap=False); m.ball((a,y+h,b),(.32,.2,.32),c,6,4)
# --- ground ------------------------------------------------------------------------------------
GRID={}
for a,b,r in DARKEN:
    for i in range(int((a-r)//20),int((a+r)//20)+1):
        for j in range(int((b-r)//20),int((b+r)//20)+1): GRID.setdefault((i,j),[]).append((a,b,r))
def shade(x,z,grass):
    k=1+.05*math.sin(x*.05+z*.023)+.04*math.sin(z*.083-x*.041)
    for a,b,r in GRID.get((int(x//20),int(z//20)),()):
        d=math.hypot(x-a,z-b)
        if d<r: k*=1-.22*(1-d/r)
    k=max(k,.62)
    if grass:
        s=shore(x,z)
        if s>0: return mul(mix((240,246,226),(150,120,84),smooth(.5,5,s)),k*(1-.35*smooth(3,9,s)))
        w=.5+.5*math.sin(x*.027+2)*math.cos(z*.034); return mul(mix(mix((236,246,222),(255,240,176),w),(255,214,140),.8*smooth(4,60,walk(x,z))),k*(1-.12*(1-smooth(0,3,road(x,z)))))
    return mul((250,242,230),k)
STEP=3.25; NX,NZ=70,58; XS=[STEP*i for i in range(-NX,NX+1)]; ZS=[STEP*i for i in range(-NZ,NZ+1)]
def cut(P,f,s):
    out=[]; new=[]; n=len(P); V=[f(*p)*s for p in P]
    for i in range(n):
        a,b,u,v=P[i],P[(i+1)%n],V[i],V[(i+1)%n]
        if u>=0: out.append(a)
        if (u>0 and v<0) or (u<0 and v>0):
            lo,hi=(a,b) if u>0 else (b,a)
            for _ in range(9):
                w=((lo[0]+hi[0])/2,(lo[1]+hi[1])/2)
                if f(*w)*s>=0: lo=w
                else: hi=w
            out.append(w); new.append(w)
    return out,new
curbs=[]
for i in range(len(XS)-1):
    for j in range(len(ZS)-1):
        a,b,c,d=(XS[i],ZS[j]),(XS[i+1],ZS[j]),(XS[i+1],ZS[j+1]),(XS[i],ZS[j+1])
        for tri in(((a,d,c),(a,c,b)) if (i+j)%2 else ((a,d,b),(b,d,c))):
            for paved in(True,False):
                Q,nw=cut(tri,road,-1 if paved else 1)
                if len(Q)<3: continue
                if paved and len(nw)==2: curbs.append(nw)
                t='path' if paved else 'grass'; cx,cz=sum(p[0] for p in Q)/len(Q),sum(p[1] for p in Q)/len(Q)
                ck(cx,cz,'ground').poly([(p[0],H(*p),p[1]) for p in Q],[shade(p[0],p[1],not paved) for p in Q],t,flat=True,uv=[(p[0]/TEX[t]['tile'],p[1]/TEX[t]['tile']) for p in Q])
CURB=hexc('b98450')
for p_,q_ in curbs:
    if gate(*p_)<.6 or gate(*q_)<.6: continue
    n0,n1=slope(road,*p_),slope(road,*q_); m=ck(*p_)
    prof=[(-.5,.02),(-.36,.24),(.36,.24),(.56,-.08)]
    for k in range(3):
        (o0,y0),(o1,y1)=prof[k],prof[k+1]; V=[(p_[0]+n0[0]*o0,H(*p_)+y0,p_[1]+n0[1]*o0),(q_[0]+n1[0]*o0,H(*q_)+y0,q_[1]+n1[1]*o0),(q_[0]+n1[0]*o1,H(*q_)+y1,q_[1]+n1[1]*o1),(p_[0]+n0[0]*o1,H(*p_)+y1,p_[1]+n0[1]*o1)]
        w=cross(sub(V[1],V[0]),sub(V[2],V[1])); want=(n0[0]*(y0-y1),abs(o1-o0),n0[1]*(y0-y1)); m.poly(V if dot(w,want)>0 else V[::-1],mul(CURB,(.86,1,.8)[k]),flat=True)
water=Mesh(); N=40; f=lambda q_,i:(POND[0]+POND[2]*q_*math.sin(2*math.pi*i/N),WATER,POND[1]+POND[3]*q_*math.cos(2*math.pi*i/N))
for q0,q1,c0,c1 in((0,.55,hexc('2f86c6'),hexc('3a94d2')),(.55,.8,hexc('3a94d2'),hexc('56b0e2')),(.8,.94,hexc('56b0e2'),hexc('a4dcf2'))):
    for i in range(N): water.poly([f(q0,i),f(q1,i),f(q1,i+1),f(q0,i+1)] if q0 else [f(0,0),f(q1,i),f(q1,i+1)],[c0,c1,c1,c0] if q0 else [c0,c1,c1],flat=True)
# --- far off ---------------------------------------------------------------------------------------
land=Mesh(); col=[hexc('f0a040'),hexc('c9bb48'),hexc('e27a38'),hexc('f6c455'),hexc('a9bb50')]; q=random.Random(9)
for ring_no,(rad,cnt,rr,hh) in enumerate(((300,22,(50,68),(38,58)),(385,20,(74,104),(66,98)))):
    for i in range(cnt):
        t=2*math.pi*(i+q.uniform(-.2,.2)+ring_no*.5)/cnt; r=q.uniform(*rr); h=q.uniform(*hh); c=col[(i*2+ring_no)%5]
        with land.at(T(rad*math.sin(t),-4,rad*math.cos(t)*.92)): land.lathe([(r,0),(r*.93,h*.2),(r*.75,h*.55),(r*.45,h*.86),(r*.18,h*.98),(0,h)],lambda a,b:mix(c,(255,240,200),.10 if (b//2)%2 else 0),20)
X1,Z1=XS[-1],ZS[-1]
for i in range(-12,12):
    for j in range(-12,12):
        a,c=i*40,j*40
        if -X1<=a and a+40<=X1 and -Z1<=c and c+40<=Z1: continue
        land.poly([(a,-.6,c+40),(a+40,-.6,c+40),(a+40,-.6,c),(a,-.6,c)],(236,214,160),'grass',flat=True)
nodes=[dict(name='%s_%d_%d'%(k,a+9,b+9),mesh=m) for (k,a,b),m in sorted(chunks.items())]+[dict(name='deco_hollow',mesh=hm),dict(name='nutcracker',mesh=nut,pos=(NUTX,1.5,C)),dict(name='nut_jaw',mesh=jaw,pos=(NUTX+3.55,1.5+18.4,C)),dict(name='spin_wheel',mesh=wheel,pos=WHEEL),dict(name='land',mesh=land),dict(name='acorn_sz_water',mesh=water)]
os.makedirs(OUT+'/streets',exist_ok=True); tri=write(OUT+'/hickory/hickory_street.glb',nodes,'=../tex/')
json.dump(plan,open(OUT+'/hickory/hickory_street.json','w'),separators=(',',':')); json.dump(suits,open(OUT+'/streets/hickory_hollow_suits.json','w'),separators=(',',':')); json.dump(dict(zone=19100,bmin=0,bmax=99,tracks=MIX,levels=[3,4,5,6],blocks=blocks),open(OUT+'/streets/hickory_hollow_buildings.json','w'),indent=1)
# --- can anybody get out? -----------------------------------------------------------------------------
from collections import deque
def hits(x,z):
    for w in wood['wall']:
        dx,dz=w[2]-w[0],w[3]-w[1]; t=max(0,min(1,((x-w[0])*dx+(z-w[1])*dz)/(dx*dx+dz*dz+1e-9)))
        if math.hypot(x-w[0]-dx*t,z-w[1]-dz*t)<1.2: return True
    return any(abs(x-u[0])<u[3]/2+.6 and abs(z-u[2])<u[5]/2+.6 for u in wood['solid'] if not u[6])
WB={}
for w in wood['wall']:
    for i in range(int((min(w[0],w[2])-3)//10),int((max(w[0],w[2])+3)//10)+1):
        for j in range(int((min(w[1],w[3])-3)//10),int((max(w[1],w[3])+3)//10)+1): WB.setdefault((i,j),[]).append(w)
ALL=wood['wall']; seen={(0,0)}; Q=deque(seen); bad=[]
while Q:
    a=Q.popleft()
    for d in((1,0),(-1,0),(0,1),(0,-1)):
        b=(a[0]+d[0],a[1]+d[1])
        if b in seen: continue
        seen.add(b); wood['wall']=WB.get((b[0]//10,b[1]//10),[])
        if hits(*b): continue
        if walk(*b)>2 and gate(*b)>0: bad.append(b); continue
        if gate(*b)<=0 and walk(*b)>2: continue
        Q.append(b)
wood['wall']=ALL
print('triangles',tri,'nodes',len(nodes),'walls',len(ALL),'solids',len(wood['solid']),'posts',len(wood['post']),'cells',len(cells),'lane',len(pts),'length',round(TOTAL),'reached',len(seen),'ways out',bad[:12],'docks',plan['dock'])
