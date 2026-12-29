"""Lays out Driftwood Drive: four islands, the wreck, the boardwalk, the drawbridge, Inky's Lagoon, the plan
driftwood_street.gd reads, and the shops and Cog path files.
python street.py "<assets/neighborhoods/donalds_dock>". East is +x, north is -z, one unit is a foot.
The road runs west from the Dock, down the west side over the water, and back east to Hickory Hollow."""
import sys,os,json
HERE=os.path.dirname(os.path.abspath(__file__))
for p in('acorn_playground','hickory_hollow'): sys.path.insert(0,os.path.join(HERE,'..',p))
sys.path.insert(0,HERE)
from woods import *
from drift_names import SHOPS
import drift_shops as shops
F=shops.F; starfish,shell,ship=shops.starfish,shops.shell,shops.ship; DRIFT,ROPE,BRASS,NAVY=shops.DRIFT,shops.ROPE,shops.BRASS,shops.NAVY
shops.textures(); MINE='../../donalds_dock/driftwood/tex/'; TEX['lawn']={'file':MINE+'lawn.png','tile':16.0}; TEX['sand']={'file':MINE+'sand.png','tile':22.0}
OUT=sys.argv[1]; R=random.Random(41); BLK=64.0; WATER=-1.7
A,C=-86.0,98.0; EA,EC=186.0,186.0; HALF,LINE,WALL=11.0,21.0,22.4; HQ=(-44.0,C-20); CART=(-15.5,C-18.4); INKY_AT=(3.0,12.0); SHIP=46.0; BR=(9.0,41.0)
ISLE=[(136.0,A-2,102.0,64.0,1),(-125.0,A-1,92.0,62.0,2),(-103.0,C+4,112.0,58.0,3),(138.0,C+2,99.0,58.0,4),(0.0,A,44.0,21.0,5)]
plan=dict(place=[],solid=[],deck=[],round=[],outhouse=[],label=[],woods=dict(solid=[],post=[],wall=[],hull=[]),dock=[],gate=[[EA,A,-1,0],[EC,C,-1,0]])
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
KEY=[(214,A),(EA,A),(164,A),(122,A-5),(78,A+1),(50,A),(18,A),(-18,A),(-50,A),(-80,A+3),(-123,A-4),(-160,A+2),(-184,A+26),(-192,A+58),(-186,-4),(-193,26),(-188,C-36),(-168,C-6),(-123,C+3),(-67,C-1),(-14,C+2),(9,C),(41,C),(80,C-2),(123,C+3),(158,C),(EC,C),(214,C)]
LN=[]
for i in range(len(KEY)-1):
    a,b,c,d=KEY[max(i-1,0)],KEY[i],KEY[i+1],KEY[min(i+2,len(KEY)-1)]; n=max(2,int(math.hypot(c[0]-b[0],c[1]-b[1])/4))
    for k in range(n):
        t=k/n; LN.append(tuple(.5*(2*b[j]+(c[j]-a[j])*t+(2*a[j]-5*b[j]+4*c[j]-d[j])*t*t+(3*b[j]-a[j]-3*c[j]+d[j])*t**3) for j in(0,1)))
LN.append(KEY[-1]); DIST=[0.0]
for a,b in zip(LN,LN[1:]): DIST.append(DIST[-1]+math.hypot(b[0]-a[0],b[1]-a[1]))
SA=min(range(len(LN)),key=lambda i:math.hypot(LN[i][0]-EA,LN[i][1]-A)); SC_=min(range(len(LN)),key=lambda i:math.hypot(LN[i][0]-EC,LN[i][1]-C)); OFF=DIST[SA]; TOTAL=DIST[SC_]-OFF
def along(s):
    """the point s feet from the first tunnel, and the way on"""
    s+=OFF; i=max(0,min(len(LN)-2,next((k for k in range(len(DIST)-1) if DIST[k+1]>=s),len(LN)-2))); a,b=LN[i],LN[i+1]; l=DIST[i+1]-DIST[i]; t=(s-DIST[i])/l; return (a[0]+(b[0]-a[0])*t,a[1]+(b[1]-a[1])*t),((b[0]-a[0])/l,(b[1]-a[1])/l)
BK={}
for i,(a,b) in enumerate(zip(LN,LN[1:])):
    for u in range(int(min(a[0],b[0])//30)-2,int(max(a[0],b[0])//30)+3):
        for v in range(int(min(a[1],b[1])//30)-2,int(max(a[1],b[1])//30)+3): BK.setdefault((u,v),[]).append((a,b))
@cached
def mid(x,z):
    """how far from the middle of the road"""
    d=60.0
    for a,b in BK.get((int(x//30),int(z//30)),()):
        dx,dz=b[0]-a[0],b[1]-a[1]; t=max(0,min(1,((x-a[0])*dx+(z-a[1])*dz)/(dx*dx+dz*dz))); d=min(d,math.hypot(x-a[0]-dx*t,z-a[1]-dz*t))
    return d
@cached
def sea(x,z):
    """below 0 on land, and how far it is to the water"""
    d=1e9
    for cx,cz,rx,rz,k in ISLE:
        dx,dz=x-cx,z-cz; a=math.atan2(dz/rz,dx/rx); w=1+(.035*math.sin(3*a+k*1.7)+.025*math.sin(5*a+k*2.3) if k<5 else 0); q=(abs(dx/rx/w)**2.7+abs(dz/rz/w)**2.7)**(1/2.7); r=math.hypot(dx,dz)
        d=min(d,r*(1-1/q) if q>1e-6 and r>1e-6 else -min(rx,rz))
    return d
LANES=[(-131.0,C),(-80.0,C),(97.0,C),(142.0,C)]
def coast(x,z0):       # where the water starts, going north from here
    z=z0
    while sea(x,z)<0: z-=.5
    return z
DOCKX=[(x,round(coast(x,C-20),1)) for x,_ in LANES]; print('docks',DOCKX)
SPANS=[(-50.0,50.0,A-24,A+24,9.8),(-216.0,-166.0,-38.0,58.0,8.7),(BR[0]-5,BR[1]+5,C-24,C+24,8.7)]
def inspan(x,z,g=0): return any(a-g<=x<=b+g and c-g<=z<=d+g for a,b,c,d,_ in SPANS)
@cached
def road(x,z):
    d=mid(x,z)-HALF
    for (lx,dz) in DOCKX: d=min(d,max(abs(x-lx)-4.0,z-(C-4),(dz+3)-z))
    return max(d,sea(x,z)+5) if not inspan(x,z) else d
SPOT=[(161,A,-1),(163,A,1),(112,A,-1),(114,A,1),(66,A,-1),(68,A,1),(-69,A,-1),(-68,A,1),(-116,A,-1),(-110,A,1),(-162,A,-1),(-153,A,1),(-153,C,-1),(-159,C,1),(-107,C,-1),(-114,C,1),(-69,C,1),(-25,C,1),(75,C,-1),(74,C,1),(119,C,-1),(120,C,1),(164,C,-1),(166,C,1)]
@cached
def walk(x,z):
    """below 0 where Toons can go"""
    d=mid(x,z)-WALL
    for lx,dz in DOCKX: d=min(d,max(abs(x-lx)-6.6,z-(C-12),(dz-6)-z))
    d=max(d,sea(x,z)-1.9,x-EA-1.5)
    for a,b,c,e,h in SPANS:
        inside=max(a-x,x-b,c-z,z-e)
        if (a,c)!=(SPANS[1][0],SPANS[1][2]): d=max(d,-inside)          # nobody wades beside the wreck or under the bridge
        d=min(d,max(mid(x,z)-h,inside-1.5))
    for lx,dz in DOCKX: d=min(d,max(abs(x-lx)-3.3,z-(dz+9),(dz-9)-z))
    for sx,c,k in SPOT:       # room to step right up to every shop door
        if abs(x-sx)<9: d=min(d,max(abs(x-sx)-5.0,k*(z-c)-24.6,12-k*(z-c)))
    return d
def gate(x,z): return min(math.hypot(max(0,(-(x-gx)*ox)-36,(x-gx)*ox),max(0,abs(z-gz)-24)) for gx,gz,ox,_ in plan['gate'])
def H(x,z):
    s=sea(x,z); n=.5+.28*math.sin(x*.067+2.1)*math.cos(z*.06+.4)+.22*math.sin(x*.029-z*.046)
    if s<-7: return 2.6*n*smooth(9,22,walk(x,z))*smooth(7,18,-s)*smooth(2,14,gate(x,z))
    return WATER*smooth(-7,0,s) if s<0 else WATER-7.8*smooth(0,11,s)
def ck(x,z,kind=None): return chunks.setdefault((kind or DECO,math.floor(x/BLK),math.floor(z/BLK)),Mesh())
DARKEN=[]
def put(x,z,yaw=0,y=None,k=1.0): return ck(x,z).at(T(x,H(x,z) if y is None else y,z)@RY(yaw)@S(k))
def post(x,z,r,h=8): wood['post'].append([round(x,2),round(H(x,z),2),round(z,2),r,h]); DARKEN.append((x,z,r+2.2))
def solid(x,z,w,d,h,yaw=0,y=0): wood['solid'].append([round(x,2),round(y+h/2,2),round(z,2),w,h,d,yaw]); DARKEN.append((x,z,max(w,d)*.6+2))
def label(x,y,z,yaw,t,w,h,c=(255,243,206)): plan['label'].append(dict(p=[round(x,2),round(y,2),round(z,2)],yaw=yaw,r=0,t=t,w=w,h=h,c=[round(v/255,3) for v in c]))
TOP=.16
def deckbox(a,b,w):
    """a flat floor from a to b with a gentle lip at each end"""
    dx,dz=b[0]-a[0],b[1]-a[1]; l=math.hypot(dx,dz); u=(dx/l,dz/l); v=(-u[1],u[0]); P=[]
    for s in(-1,1):
        for q,y in((0,TOP),(-2.2,-.35),(0,-3)): P.append([round(a[0]+u[0]*q+v[0]*w*s,2),y,round(a[1]+u[1]*q+v[1]*w*s,2)]); P.append([round(b[0]-u[0]*q+v[0]*w*s,2),y,round(b[1]-u[1]*q+v[1]*w*s,2)])
    wood['hull'].append(P)
# --- shops -----------------------------------------------------------------------
info=json.load(open(os.path.join(HERE,'shops_info.json')))
row=[]
for b,((x,c,s),k) in enumerate(zip(SPOT,SHOPS),1):
    f=info[k[0]]; z=c+s*LINE; yaw=0 if s<0 else 180; plan['place'].append(dict(b=b,d=f['d'],m=k[0],p=[x,0,z],s=1,sign=f['sign'],w=f['w'],yaw=yaw)); row.append((x,z,yaw,f['w'],k[3])); DARKEN.append((x,z-(5 if s<0 else -5),11))
    for u in(-1,1): q=sea(x+u*f['w']/2,z+s*f['d']); q>-3 and print('near the water',k[0],round(q,1))
DARKEN.append((HQ[0],HQ[1]-7,17))
SHED=[(136,A,-1),(91,A,1),(-92,A,-1),(-131,A,1),(-136,C,1),(-91,C,1),(-47,C,1),(97,C,1),(143,C,1)]
def lane(s,side): p,d=along(s); return (round(p[0]-d[1]*6*side,3),round(p[1]+d[0]*6*side,3))
def nearest(x,c): return min((abs(along(i*.5)[0][0]-x)+(0 if abs(along(i*.5)[0][1]-c)<30 else 999),i*.5) for i in range(int(TOTAL*2)))[1]
S0,S1=16.0,TOTAL-16.0; pts=[]; ex=[]; at=[]
for x,c,s in SHED:
    q=nearest(x,c); side=(1 if s<0 else -1) if c==A else (1 if s>0 else -1); p=lane(q,side); z=c+s*(LINE-5.4); yaw=0 if s<0 else 180; at.append((q,side)); plan['outhouse'].append(dict(p=[x,0,z],yaw=yaw)); ex.append(dict(exit=[p[0],0,p[1]],pos=[x,.1,z+s*1.9])); DARKEN.append((x,z+s*3,6)); road(x,z)<.2 and print('hut on the road',x,z,road(x,z))
for side in(1,-1):
    must=sorted(q for q,k in at if k==side); marks=[round(S0+(S1-S0)*i/72,2) for i in range(73)]; marks=sorted([m for m in marks if all(abs(m-q)>5 for q in must)]+must); L=[lane(m,side) for m in marks]; pts+=L if side>0 else L[::-1]
pts=[[p[0],0,p[1]] for p in pts]
for e in ex: assert min(math.hypot(p[0]-e['exit'][0],p[2]-e['exit'][2]) for p in pts)<.1,('no lane by the hut',e)
cells=[]; s=34.0
while s<TOTAL-24:
    p,_=along(s)
    if not inspan(p[0],p[1],12) and all(math.hypot(p[0]-q['pos'][0],p[1]-q['pos'][2])>20 for q in cells): cells.append(dict(height=20,width=20,pos=[round(p[0],2),0,round(p[1],2)],zone=str(1401+len(cells)))); s+=24
    else: s+=2
MIX=[25,25,25,25]
suits=dict(zone=1400,count=12,tracks=MIX,levels=[2,3,4,5],max_type=5,points=pts,edges=[[i,(i+1)%len(pts)] for i in range(len(pts))],cells=cells)
if os.path.exists(OUT+'/streets/lighthouse_lane_suits.json'):
    o=json.load(open(OUT+'/streets/lighthouse_lane_suits.json')); print('lighthouse',{k:o[k] for k in o if k not in('points','edges','cells')})
blocks=[]
for b,(x,z,yaw,w,t) in enumerate(row,1):
    d=sorted(range(len(SHED)),key=lambda i:math.hypot(SHED[i][0]-x,(SHED[i][1]+SHED[i][2]*LINE-z)*1.6))[:2]; blocks.append(dict(block=b,title=t,pos=[x,0,z],doors=[ex[i] for i in d],narrow=True))
# --- the wall nobody sees, and what shows where it is --------------------------------
exec(open(os.path.join(HERE,'..','hickory_hollow','street.py')).read().split("# --- the wall nobody sees")[1].split('\n',1)[1].split('edge=contour(')[0])
edge=[l for l in contour(walk,(-240.3,240.3,-170.3,180.3),2.4) if len(l)>14]; print('walls',[len(l) for l in edge])
SHOPAT=[(x,z,w/2+.4) for x,z,_,w,_ in row]+[(HQ[0],HQ[1],18)]
FENCE=[]
for l in edge:
    k=len(l)//2; Q=thin(l[:k+1],.3)[:-1]+thin(l[k:],.3)
    for a,b in zip(Q,Q[1:]):
        L=math.hypot(b[0]-a[0],b[1]-a[1]); n=max(1,math.ceil(L/9))
        for i in range(n):
            p,q=[(a[0]+(b[0]-a[0])*(i+u)/n,a[1]+(b[1]-a[1])*(i+u)/n) for u in(0,1)]; m=((p[0]+q[0])/2,(p[1]+q[1])/2)
            if any(abs(m[0]-gx)<4 and abs(m[1]-gz)<12.5 for gx,gz,_,_ in plan['gate']): continue
            wood['wall'].append([round(v,2) for v in(p[0],p[1],q[0],q[1],-6,30)]); FENCE.append((p,q))
for gx,gz,ox,_ in plan['gate']:
    for k in(-1,1): wood['wall'].append([gx-ox*1.5,gz+k*8.4,gx-ox*1.5,gz+k*24,-1,25])
def clear(p,g=0): return all(abs(p[0]-x)>w+g or abs(p[1]-z)>8 for x,z,w in SHOPAT) and gate(*p)>1.5+g and not inspan(p[0],p[1],.5) and all(abs(p[0]-x)>4.4 or p[1]>dz+9.5 for x,dz in DOCKX)
def rail(a,b):
    """driftwood posts and rope on land, a swimming rope with floats on the water"""
    wa,wb=sea(*a)>-3.2,sea(*b)>-3.2; m=ck(*a); ha,hb=[WATER+.15 if w else H(*p)+1.9 for w,p in((wa,a),(wb,b))]
    if wa and wb:
        for i in range(3): t=(i+.5)/3; x,z=a[0]+(b[0]-a[0])*t,a[1]+(b[1]-a[1])*t; m.ball((x,WATER+.12,z),(.62,.5,.62),[RED,WHITE][(i+int(a[0]))%2],9,6)
        m.cyl((a[0],WATER+.1,a[1]),(b[0],WATER+.1,b[1]),.12,ROPE,n=5,cap=False); return
    c=((a[0]+b[0])/2,min(ha,hb)-.1 if wa!=wb else (ha+hb)/2-.55,(a[1]+b[1])/2); m.tube([(a[0],ha,a[1]),c,(b[0],hb,b[1])],.15,ROPE,6)
    if not wa: capped(m,a[0],a[1],H(*a)-.4,3.0,.46)
def capped(m,x,z,y,h,r=.5,c=None):
    """a leaning post with a red cap"""
    with m.at(T(x,y,z)@RZ(R.uniform(-3,3))@RX(R.uniform(-3,3))): m.cyl((0,0,0),(0,h,0),r*1.1,DRIFT[int(abs(x*3+z))%4],r2=r,n=8,mat='bark'); m.lathe([(r*1.25,h-.1),(r*1.3,h+.25),(r*.8,h+.6),(0,h+.7)],c or RED,9); m.ring((0,h*.72,0),r*1.08,.12,ROPE,9,5)
for a,b in FENCE:
    if clear(a) and clear(b) and clear(((a[0]+b[0])/2,(a[1]+b[1])/2)): rail(a,b)
# --- a floor of planks laid across the way --------------------------------------------
wob=[]
def planks(s0,s1,w,crooked,node=False):
    s=s0; i=0
    while s<s1:
        d=R.uniform(1.25,1.7); p,u=along(s+d/2); j=R.uniform(-1,1)*crooked; yaw=math.degrees(math.atan2(-u[1],u[0]))+R.uniform(-4,4)*crooked; m=ck(*p)
        if node:
            if i%5==0: wob.append((Mesh(),(p[0],0,p[1])))
            m,o=wob[-1]; q=(p[0]-o[0],p[1]-o[2])
        else: q=p
        with m.at(T(q[0]-u[1]*j,TOP-.19+R.uniform(-.05,.03)*crooked,q[1]+u[0]*j)@RY(yaw)@RX(R.uniform(-.8,.8)*crooked)):
            c=mul(DRIFT[(i*3)%4],R.uniform(1.0,1.18)); m.box((0,0,0),(d-.12,.34,2*w+R.uniform(-.3,1.0)),c,'planks',vert=True); [m.ball((0,.18,k*(w-.9)),.1,INKY,4,3) for k in(-1,1)]
        s+=d; i+=1
def srange(ok): q=[i*.5 for i in range(int(TOTAL*2)) if ok(*along(i*.5)[0])]; return q[0],q[-1]
# the wobbly boardwalk
B0,B1=srange(lambda x,z:x<-160 and -62<z<78 and H(x,z)<.1); B0-=2; B1+=2; print('boardwalk',B0,B1,along(B0)[0],along(B1)[0]); planks(B0,B1,9.0,1.0,True); s=B0
while s<B1:
    e=min(s+8,B1); deckbox(along(s)[0],along(e)[0],10.5); s=e
last={}
for i in range(int((B1-B0)/7.6)+1):
    s=B0+i*(B1-B0)/int((B1-B0)/7.6); p,u=along(s)
    for k in(-1,1):
        x,z=p[0]-u[1]*k*9.5,p[1]+u[0]*k*9.5; y=min(H(x,z),-1.2)-1.2; h=4.6-y+R.uniform(-.3,.5); m=ck(x,z); capped(m,x,z,y-.6,h,.62)
        if k in last: a=last[k]; m.tube([a,((a[0]+x)/2,2.7,(a[2]+z)/2),(x,3.7,z)],.17,ROPE,6)
        last[k]=(x,3.7,z)
        if i%3==1: hang=(x,3.9,z); m.cyl((x,4.6,z),(x+u[1]*k*1.0,4.9,z-u[0]*k*1.0),.1,INKY,n=4); m.lathe_=0; m.ball((x+u[1]*k*1.0,4.2,z-u[0]*k*1.0),(.42,.55,.42),hexc('ffe48a'),9,6)
# --- the Walk-Through Wreck ---------------------------------------------------------------
hm=Mesh(); HULLC=[mul(hexc(c),1.0) for c in('a4683c','955b34','b17544','8a5230')]; DIM=hexc('7c4b2c')
def wide(x): return 15.6-2.6*smooth(-14,-SHIP,x)-1.2*smooth(24,SHIP,x)
def sheer(x): return 22.5+6.5*max(0,(-x-8)/54)**2+4.5*max(0,(x-6)/42)**1.6
PROF=[(.95,-2.6),(1.0,1.4),(1.045,5.2),(1.06,9.0),(1.04,12.8),(1.0,16.6)]
XS_=[-SHIP+92*i/18 for i in range(19)]
def pt(x,k,s,inn=0): f,y=PROF[k]; return (x,y,A+s*(wide(x)*f-inn))
HOLES={(1,4,3),(1,5,3),(1,12,3),(1,13,3),(1,13,2),(-1,8,3),(-1,14,3),(1,8,3),(1,9,3)}
for s in(-1,1):
    for i in range(18):
        a,b=XS_[i],XS_[i+1]
        for k in range(5):
            if (s,i,k) in HOLES:
                q=[pt(a,k,s),pt(b,k,s),pt(b,k+1,s),pt(a,k+1,s)]; r=[pt(a,k,s,.9),pt(b,k,s,.9),pt(b,k+1,s,.9),pt(a,k+1,s,.9)]
                for e in range(4): e2=(e+1)%4; f_=[q[e],q[e2],r[e2],r[e]]; hm.poly(f_ if s<0 else f_[::-1],mul(DIM,1.2)); hm.poly(f_[::-1] if s<0 else f_,mul(DIM,1.1))
                continue
            c=mul(HULLC[(i*2+k*3)%4],R.uniform(.94,1.08)); q=[pt(a,k,s),pt(b,k,s),pt(b,k+1,s),pt(a,k+1,s)]; hm.poly(q if s>0 else q[::-1],c,'planks')
            q=[pt(a,k,s,.9),pt(b,k,s,.9),pt(b,k+1,s,.9),pt(a,k+1,s,.9)]; hm.poly(q[::-1] if s>0 else q,mul(DIM,.86+.1*(k%2)),'planks',flat=True)
        q=[(a,16.6,A+s*wide(a)),(b,16.6,A+s*wide(b)),(b,sheer(b),A+s*wide(b)*.98),(a,sheer(a),A+s*wide(a)*.98)]; hm.poly(q if s>0 else q[::-1],HULLC[(i+1)%4],'planks'); q=[(x,y,z-s*.7) for x,y,z in q]; hm.poly(q[::-1] if s>0 else q,mul(HULLC[0],.8),'planks')
        g=lambda x,o,y:(x,sheer(x)+y,A+s*(wide(x)*.98+o)); q=[g(a,.5,.35),g(b,.5,.35),g(b,-1.2,.35),g(a,-1.2,.35)]; hm.poly(q if s>0 else q[::-1],GOLD); q=[g(a,.5,-.6),g(b,.5,-.6),g(b,.5,.35),g(a,.5,.35)]; hm.poly(q if s>0 else q[::-1],mul(GOLD,.92))
        q=[(x,16.9+y,A+s*(wide(x)*1.0+.35)) for x,y in((a,-.5),(b,-.5),(b,.3),(a,.3))]; hm.poly(q if s>0 else q[::-1],GOLD)
    for i in range(0,19,3): 
        for k in range(5): hm.cyl(pt(XS_[i],k,s,1.0),pt(XS_[i],k+1,s,1.0),.5,mul(BARK,.75),n=6,cap=False)
for i in range(18):       # the deck overhead, seen from both sides
    a,b=XS_[i],XS_[i+1]; q=[(a,18.4,A+wide(a)*.98),(b,18.4,A+wide(b)*.98),(b,18.4,A-wide(b)*.98),(a,18.4,A-wide(a)*.98)]; hm.poly(q,TAN,'planks'); hm.poly([(x,16.6,z) for x,y,z in q[::-1]],mul(DIM,.8),'planks',flat=True)
    if i%3==0: hm.box((a,16.2,A),(.9,.9,2*wide(a)),mul(BARK,.75))
def arch(x,face,w,top):
    """an end wall with a round-topped way through it"""
    W_=wide(x); n=14; I=[(w*math.cos(math.pi*i/n),6.5+(top-6.5)*math.sin(math.pi*i/n)) for i in range(n+1)]; O=[]
    for (u,v) in I:
        k=max(abs(u)/W_,1e-6); O.append((u*W_*1.04/max(abs(u),1e-6),v) if abs(u)>w*.75 else (u*W_/w,16.6))
    P=[(w,-2.6)]+I+[(-w,-2.6)]; Q=[(W_*.95,-2.6)]+O+[(-W_*.95,-2.6)]
    for i in range(len(P)-1):
        q=[(x,Q[i][1],A-face*Q[i][0]),(x,Q[i+1][1],A-face*Q[i+1][0]),(x,P[i+1][1],A-face*P[i+1][0]),(x,P[i][1],A-face*P[i][0])]; hm.poly(q if 1 else q[::-1],HULLC[i%4],'planks'); hm.poly([(x-face*.9,y,z) for x_,y,z in q[::-1]],mul(DIM,.95),'planks')
        q=[(x+face*.25,P[i][1],A-face*P[i][0]),(x+face*.25,P[i+1][1],A-face*P[i+1][0]),(x-face*1.0,P[i+1][1],A-face*P[i+1][0]),(x-face*1.0,P[i][1],A-face*P[i][0])]; hm.poly(q,mul(GOLD,.95)); hm.poly(q[::-1],mul(GOLD,.7))
    hm.tube([(x+face*.2,b,A-face*a) for a,b in P],.62,GOLD,7)
arch(SHIP,1,11.4,14.6); arch(-SHIP,-1,11.4,14.6)
# the stern, which is what you see first
with hm.at(T(SHIP,0,A)@RY(90)):
    Ws=wide(SHIP); m=hm; Y0,Y1=16.6,sheer(SHIP)
    m.slab([(-Ws,Y0),(Ws,Y0),(Ws*1.04,Y1),(-Ws*1.04,Y1)],-.8,.1,HULLC[0],mat='planks'); m.slab([(-Ws*1.1,Y1),(Ws*1.1,Y1),(Ws*.95,Y1+2.6),(Ws*.5,Y1+4.6),(0,Y1+5.4),(-Ws*.5,Y1+4.6),(-Ws*.95,Y1+2.6)],-1.0,.5,RED,mul(RED,.8)); m.tube([(a*Ws,Y1+b,.5) for a,b in((-1.1,0),(-.95,2.6),(-.5,4.6),(0,5.4),(.5,4.6),(.95,2.6),(1.1,0))],.42,GOLD,7); m.star((0,Y1+2.4),1.9,.5,GOLD,th=.5)
    for y in(Y0+.3,Y1): m.box((0,y,.3),(2.2*Ws,.7,1.1),GOLD)
    for x in(-9.6,-4.8,4.8,9.6): m.box((x,Y0+4.4,.2),(3.6,3.6,.3),hexc('ffe493')); [m.box((x+a,Y0+4.4,.4),(.22,3.8,.2),GOLD) for a in(-1.8,0,1.8)]; [m.box((x,Y0+4.4+a,.4),(3.8,.22,.2),GOLD) for a in(-1.8,0,1.8)]
    m.ball((0,Y0+4.4,.2),(2.0,2.2,.3),hexc('ffe493'),16,5); m.ring((0,Y0+4.4,.35),2.1,.32,GOLD,20,6,'z')
    for s in(-1,1):
        m.tube([(s*Ws*1.02,Y1+1,0),(s*(Ws*1.02+1.8),Y1+3.4,1.0)],.3,INKY,6)
        with m.at(T(s*(Ws*1.02+1.9),Y1+3.4,1.1)@S(1.7)): m.lathe([(.45,0),(.75,.3),(.85,1.7),(.5,2.1),(0,2.6)],lambda i,j:hexc('ffe48a') if i==1 and j%2 else BRASS,10)
    board(m,(0,15.2,1.5),21,3.0); [m.cyl((k*8,15.2,1.0),(k*8,18,.3),.24,ROPE,n=5) for k in(-1,1)]
label(SHIP+2.05,15.2,A,90,'THE WALK-THROUGH WRECK',18.6,2.1)
# the bow sticks out over the way in, with a fish for a figurehead
TIP=(-SHIP-21.0,30.0,A)
for s in(-1,1):
    W_=wide(-SHIP); n=5; low=lambda t:(-SHIP-15.0*t,16.6+7.5*t**1.6,A+s*W_*(1-t**1.7)); hi=lambda t:(-SHIP-21.0*t,sheer(-SHIP)+(30-sheer(-SHIP))*t,A+s*W_*.98*(1-t**2.1))
    for i in range(n):
        a,b=i/n,(i+1)/n; q=[low(a),low(b),hi(b),hi(a)]; hm.poly(q[::-1] if s>0 else q,HULLC[(i*3+1)%4],'planks'); q=[(x,y,z) for x,y,z in(low(a),low(b),(low(b)[0],low(b)[1],A),(low(a)[0],low(a)[1],A))]; hm.poly(q if s>0 else q[::-1],mul(DIM,.95),'planks')
        q=[hi(a),hi(b),(hi(b)[0],hi(b)[1]-1.6,A),(hi(a)[0],hi(a)[1]-1.6,A)]; hm.poly(q[::-1] if s>0 else q,TAN,'planks')
    hm.tube([hi(i/8) for i in range(9)],.5,GOLD,7)
hm.cyl((-SHIP-14,28.5,A),(-SHIP-44,39,A),.95,BARK,r2=.4,n=9); hm.tube([(-SHIP-42,38.3,A),(-14,52,A)],.12,ROPE,4)
with hm.at(T(-SHIP-18.5,23.5,A)@RY(-90)@RX(-22)):
    c=hexc('f08a3c'); hm.ball((0,0,2.2),(2.4,2.6,4.0),lambda i,j:c if (i+j)%2 else mix(c,WHITE,.18),16,10); eyes(hm,(0,1.2,5.2),1.7,1.3); hm.ring((0,-.8,5.9),.8,.3,shops.ROSE,14,6,'z'); [hm.slab([(k*2.0,-1.2),(k*5.0,-2.6),(k*5.2,1.4),(k*2.2,1.0)][::k],1.6,2.1,hexc('d9582c')) for k in(-1,1)]; hm.slab([(-.3,2.2),(.3,2.2),(1.6,4.6),(-1.6,4.6)],.4,1.6,hexc('d9582c'))
with hm.at(T(-SHIP-.9,0,A)@RY(-90)): board(hm,(0,15.0,.9),20,2.8)
label(-SHIP-2.36,15.0,A,-90,'THE WALK-THROUGH WRECK',17.6,1.9)
# masts, torn sails and a flag
def sail(x,y0,y1,w,turn,patch):
    n,k=6,5
    def f(i,j): u,v=-1+2*i/n,j/k; return (x+3.2*math.sin(math.pi*v)*(1-u*u*.6),y0+(y1-y0)*v+.9*(1-v)*math.cos(3*u*math.pi/1.0)*.8,A+u*w*(.82+.18*v))
    for i in range(n):
        for j in range(k):
            if (i,j) in turn: continue
            c=mix(CREAM,(226,214,190),.5*((i+j)%2)); q=[f(i,j),f(i+1,j),f(i+1,j+1),f(i,j+1)]; c=patch if (i,j)==(4,3) else c; hm.poly(q,c); hm.poly(q[::-1],mul(c,.9))
    hm.cyl((x,y1+.2,A-w*1.08),(x,y1+.2,A+w*1.08),.5,BARK,n=8); hm.cyl((x,y0,A-w*.95),(x,y0,A+w*.95),.36,BARK,n=8)
for x,h in((-14,58),(20,68)): hm.cyl((x,17,A),(x,h,A),1.25,BARK,r2=.6,n=10,mat='bark'); hm.lathe_=0
sail(-14,28,46,14,{(0,0),(1,0),(5,1)},RED); sail(20,28,45,15.5,{(5,0),(3,2)},shops.SKY); sail(20,47,59,10,{(0,0)},GOLD)
with hm.at(T(20,49,A)): hm.lathe([(1.0,0),(2.4,.3),(2.6,2.6),(2.3,2.6),(2.2,.6),(0,.6)],BARK,12)
for s in(1,-1): hm.poly([(20.6,67.4,A+.03*s),(20.6,62.0,A+.03*s),(30.5,64.6,A+.03*s)][::-s],RED); hm.ball((24.0,64.8,A+.1*s),(1.2,1.2,.1),WHITE,10,4)
for s in(-1,1):
    for x,y in((-14,44),(20,60)): hm.tube([(x,y,A),(x-7,sheer(x),A+s*wide(x))],.13,ROPE,4); hm.tube([(x,y,A),(x+7,sheer(x),A+s*wide(x))],.13,ROPE,4)
# inside: lanterns, hammocks, barrels, a chest, fish looking in
for i,x in enumerate((-34,-16,2,20,37)):
    hm.cyl((x,16.4,A),(x,13.6,A),.06,INKY,n=4)
    with hm.at(T(x,11.2,A)@S(1.1)): hm.lathe([(.45,0),(.75,.3),(.85,1.7),(.5,2.1),(0,2.6)],lambda i,j:hexc('ffe48a') if i==1 else BRASS,10)
for x,s,c in((-22,-1,RED),(28,1,shops.SKY),(8,-1,GREEN)):
    P_=[(x-6+12*i/8,9.6-3.0*math.sin(math.pi*i/8),A+s*11.7) for i in range(9)]; hm.tube(P_,[.12,.3,1.1,1.5,1.6,1.5,1.1,.3,.12],c,8)
    hm.ball((x+2.6,8.4,A+s*11.5),(1.0,1.0,1.0),[hexc('ffd23f'),hexc('b48ae0'),hexc('f08a3c')][abs(x)%3],10,7); eyes(hm,(x+2.6,8.7,A+s*(11.5-.85)),.5,1.0) if s<0 else None
for x,s in((-38,1),(-35.4,1),(-37,-1),(14,-1),(16.5,-1),(39,-1),(-4,1)): barrel(hm,(x,TOP-.1,A+s*12.2),1.3,3.0,DRIFT[int(x)%4])
with hm.at(T(12,TOP,A+11.9)@RY(180)@S(1.2)): hm.box((0,1,0),(3.2,2,1.8),hexc('a8683a'),'planks'); hm.box((0,1.0,.95),(.6,.8,.1),GOLD); [hm.box((k*1.3,1.0,0),(.4,2.1,1.95),GOLD) for k in(-1,1)]; shops.coins(hm,(0,2.0,0),1.2,10,random.Random(2),.5); hm.slab([(-1.6,2.0),(1.6,2.0),(1.6,3.8),(-1.6,3.8)],-1.2,-.9,hexc('a8683a'))
for x,s in((32,-1),(-28,1)):
    with hm.at(T(x,TOP,A+s*12.6)@RY(180 if s>0 else 0)@S(1.15)): hm.lathe([(1.5,0),(1.5,.5),(.3,.6)],INKY,12) if 0 else hm.box((0,.5,0),(2.0,1.0,2.6),BARK); hm.cyl((0,1.4,-1.4),(0,1.8,1.7),.75,hexc('4a4f5c'),r2=.6,n=12,capcol=INKY); [hm.ball((k*1.0,.35,.8*q),(.25,.4,.4),INKY,7,5) for k in(-1,1) for q in(-1,1)]
for i in range(13):       # weed and shells stuck to the outside
    x=R.uniform(-42,40); s=R.choice((-1,1)); f=wide(x)*1.03
    if i%2: starfish(hm,T(x,R.uniform(2,8),A+s*(f+.1))@RY(0 if s>0 else 180)@RZ(R.uniform(0,70)),1.2,[ORANGE,shops.ROSE,GOLD][i%3])
    else: [hm.ball((x+k*.9,R.uniform(.5,1.6),A+s*(f+.1)),(.5,2.0,.22),mul(hexc('3f9f6a'),1+.12*k),7,5) for k in(-1,0,1)]
planks(srange(lambda x,z:abs(x)<=SHIP+3 and z<0)[0],srange(lambda x,z:abs(x)<=SHIP+3 and z<0)[1],10.4,.45); deckbox((SHIP+3,A),(-SHIP-3,A),14)
for s in(-1,1): solid(0,A+s*13.4,2*SHIP+1,5.6,24); 
for x in(-SHIP,SHIP): [solid(x,A+s*14.6,3,6.2,17) for s in(-1,1)]
wood['hull'].append([[x,y,A+z] for x in(-SHIP-1,SHIP+1) for y in(16.7,19) for z in(-16,16)]); DARKEN.append((0,A,30))
# --- the Ups-and-Downs --------------------------------------------------------------------
BX=(BR[0]+BR[1])/2; STONE=hexc('c3b9ab'); lf=[Mesh(),Mesh()]; deckbox((BR[0]-3,C),(BR[1]+3,C),10.5); TW,TH=12.6,19.0
for x in(BR[0]-1,BR[1]+1):
    for s in(-1,1):
        z=C+s*TW; m=ck(x,z); y=-6
        with m.at(T(x,0,z)): 
            m.lathe([(3.4,y),(3.1,-1),(2.8,1.2),(2.55,2.0),(2.45,TH-2),(3.1,TH-1),(3.1,TH+.6)],lambda i,j:mul(STONE,1.05 if (i+j)%2 else .95),16,mat='plain'); m.lathe([(3.1,TH+.6),(0,TH+.6)],STONE,16)
            for i in range(26): q=random.Random(i+int(x)); a=q.uniform(0,6.28); m.ball((2.55*math.sin(a),q.uniform(2.5,TH-3),2.55*math.cos(a)),(.6,.34,.6),mul(STONE,q.choice((.86,1.1))),6,4)
            m.lathe([(3.9,TH+.5),(3.3,TH+1.4),(0,TH+8.5)],lambda i,j:mul(RED,1.0 if j%2 else .92),14,mat='shingle'); m.ball((0,TH+8.6,0),.45,GOLD,8,5)
            with m.at(RY(90 if x>BX else -90)): window(m,T(0,12,2.5),1.15,GOLD)
            for i in range(4): a=i*1.6+x; puff(m,(3.2*math.sin(a),TH+.9,3.2*math.cos(a)),1.0,FALL[i],8,5) if x>BX else shell(m,T(3.0*math.sin(a),TH+.4,3.0*math.cos(a)),1.1,hexc('f7b7a6'))
        post(x,z,3.0,24)
    m=ck(x,C); m.box((x,TH-3.4,C),(1.8,1.8,2*TW-4),BARK,'planks'); m.box((x,TH-5.2,C),(1.0,.6,2*TW-5),mul(BARK,.85))
    e=-1 if x<BX else 1
    with m.at(T(x+e*1.0,TH-3.4,C)@RY(90*e)): board(m,(0,0,.5),17,2.9); [acorn(m,T(k*9.6,-1.6,.6),3.0,k<0) if e>0 else shell(m,T(k*9.6,-1.2,.7),2.4,hexc('f7b7a6')) for k in(-1,1)]
    label(x+e*2.05,TH-3.4,C,90*e,'THE UPS-AND-DOWNS',14.6,2.0)
LEN=(BR[1]-BR[0])/2
for k,m in enumerate(lf):          # each half is hinged at its own bank and reaches out along x
    e=1 if k==0 else -1; n=10
    for i in range(n):
        x=e*(i+.5)*LEN/n; m.box((x,-.19,0),(LEN/n-.1,.36,18.6+.5*(i%2)),mul(DRIFT[(i*3+k)%4],1.08),'planks',vert=True)
    for s in(-1,1):
        m.box((e*LEN/2,-.65,s*7),(LEN,.7,.9),mul(BARK,.9)); [m.cyl((e*x,0,s*9.0),(e*x,3.0,s*9.0),.3,DRIFT[1],n=7) for x in(1.0,LEN/2,LEN-.7)]; m.cyl((e*.6,3.0,s*9.0),(e*(LEN-.3),3.0,s*9.0),.3,DRIFT[2],n=7); m.cyl((e*.6,1.6,s*9.0),(e*(LEN-.3),1.6,s*9.0),.2,DRIFT[0],n=6); m.ball((e*(LEN-.7),3.3,s*9.0),.5,RED,8,5)
chain=Mesh()
for i in range(9): chain.ring((0,(i+.5)/9,0),.30,.09,hexc('6c7480'),8,4,'z' if i%2 else 'x') if 0 else chain.box((0,(i+.5)/9,0),(.42 if i%2 else .16,.10,.16 if i%2 else .42),hexc('6c7480') if i%2 else hexc('8d96a2'))
plan['bridge']=dict(x=[BR[0],BR[1]],z=C,y=TOP,half=LEN,tower=[TW,TH-2.0],tip=[LEN-2.0,9.0])
# --- Toon HQ, the gag cart and the fishing docks ------------------------------------------------
solid(HQ[0]+.5,HQ[1]-8.6,34,13.0,16); solid(HQ[0]-4.0,HQ[1]-1.9,1.6,3.0,12); solid(HQ[0]+4.0,HQ[1]-1.9,1.6,3.0,12); solid(CART[0],CART[1],6.0,3.0,4)
# Hickory Hollow's cart, with a fish on top
src=open(os.path.join(HERE,'..','hickory_hollow','street.py')).read().split("with put(CART[0],CART[1],0,0):")[1].split("label(CART[0]")[0]; exec("with put(CART[0],CART[1],0,0):"+src)
with put(CART[0],CART[1],90,7.3): m=ck(*CART); c=hexc('f5c33a'); m.ball((0,1.0,0),(.8,.95,1.5),c,12,7); [m.slab([(-.1,.3),(.1,.3),(.1,1.8),(-.1,1.8)],-2.6,-1.4,hexc('e08a2a'))]; eyes(m,(0,1.3,1.1),.6,1.3)
label(CART[0],4.85,CART[1]+1.95,0,'GAGS',2.9,.75)
SHORES=[]
for x,dz in DOCKX: plan['dock'].append([x,.35,round(dz-3.2,1),0]); SHORES.append([x,.35,round(dz-3.2,1),0.0])
FX,FZ=DOCKX[0][0]+4.6,DOCKX[0][1]+15; plan['fisher']=[FX,round(H(FX,FZ),2),FZ,-60]; DARKEN.append((FX,FZ,3))
for x,dz in DOCKX:
    z=C-17.5
    if x in(DOCKX[1][0],DOCKX[2][0],DOCKX[0][0],DOCKX[3][0]):
        with put(x,z,0,0):
            m=ck(x,z); [capped(m,k*6.2,0,-.4,10.6,.62) for k in(-1,1)]; board(m,(0,9.6,.2),12.6,2.5); m.ring((-6.2,4.2,.75),1.0,.32,lambda a,b:RED if a%5<2 else WHITE,18,6,'z')
        label(x,9.6,z+.72,0,'FISHING',9,1.7); [post(x+k*6.2,z,.7,11) for k in(-1,1)]
        with put(x,z,180,0): board(ck(x,z),(0,9.6,.2),12.6,2.5)
        label(x,9.6,z-.72,180,"INKY'S LAGOON",10.4,1.7)
# --- Inky ----------------------------------------------------------------------------------------
PK=hexc('ff8fb4'); PL=hexc('ffd0d8'); body=Mesh(); lids=Mesh(); 
def skin(i,j): return PK
body.lathe([(17.5,-6),(18.6,-1),(18.2,5),(18.8,13),(19.0,21),(17.6,28.5),(13.6,34.5),(7.5,38.0),(0,39.2)],skin,34); body.lathe([(20.4,-1.75),(18.0,-1.4)],WHITE,34,smooth=False)
for a,y,r in((-50,29,2.6),(42,31,2.2),(70,22,1.9),(-78,24,2.3),(150,27,2.8),(200,20,2.4),(118,14,2.0),(-120,12,1.8),(172,33,1.8)):
    with body.at(RY(a)@T(0,y,18.3-max(0,y-26)*.62)): body.ball((0,0,0),(r,r*.85,.6),mix(PK,WHITE,.34),10,5)
for k in(-1,1):
    with body.at(RY(k*24)@T(0,19.5,17.6)): body.ball((0,0,0),(5.6,6.8,2.6),WHITE,22,11); body.ball((-k*.9,-.8,2.0),(2.5,3.7,1.0),INKY,16,8); body.ball((-k*.9+.8,.9,2.8),(.95,1.2,.4),WHITE,9,5); body.ball((-k*.9-.8,-2.2,2.75),(.45,.5,.3),WHITE,7,4)
    with body.at(RY(k*47)@T(0,10.6,18.2)): body.ball((0,0,0),(2.8,1.7,.7),mix(PK,RED,.32),12,5)
    with lids.at(RY(k*24)@T(0,19.5,17.7)): lids.ball((0,0,0),(5.9,7.1,3.0),mix(PK,WHITE,.06),20,10); lids.tube([(-4.4,-1.8,2.1),(-2.2,-3.4,2.75),(0,-3.9,2.95),(2.2,-3.4,2.75),(4.4,-1.8,2.1)],.34,INKY,6)
P_=[(18.75*math.sin(math.radians(a)),9.2-3.4*math.cos(math.radians(a)*3.4),18.75*math.cos(math.radians(a))) for a in range(-20,21,4)]; body.tube(P_,[.35]+[.62]*(len(P_)-2)+[.35],hexc('8f2f4a'),7)
with body.at(T(-1.0,37.6,0)@RZ(5)): body.lathe([(11.6,-2.6),(12.2,-1.6),(12.0,1.4),(11.2,1.8)],NAVY,28); body.lathe([(11.0,1.6),(10.4,3.0),(13.4,7.6),(12.8,9.0),(6,10.0),(0,10.2)],WHITE,28); body.lathe([(12.15,-.7),(12.25,-.1),(12.1,.5)],GOLD,28); body.star((0,3.6),2.5,11.9,GOLD,th=.8); body.ball((0,10.4,0),1.0,NAVY,9,6)
nodes=[]
def segment(L,r0,r1,tip,suck):
    m=Mesh(); n=4; P=[(0,L*i/n,0) for i in range(n+1)]; rs=[r0+(r1-r0)*i/n for i in range(n+1)]
    m.lathe([(rs[i],P[i][1]) for i in range(n+1)]+([(r1*.8,L+r1*.6),(0,L+r1*.95)] if tip else []),PK,13); m.ball((0,0,0),(r0*1.02,r0*.9,r0*1.02),PK,13,7)
    if suck:
        for i in range(max(2,int(L/2.7))): y=L*(i+.6)/max(2,int(L/2.7)); r=r0+(r1-r0)*y/L; m.ball((0,y,r*.93),(r*.42,r*.42,r*.2),PL,10,5)
    return m
ARMS=[(-46,-10,.95,60),(-34,14,.8,75),(-26,-19,1.0,20),(30,-20,1.0,-15),(40,13,.85,-70),(53,-8,1.05,-60)]; plan['arms']=[]; arms=[]
for i,(x,z,k,yaw) in enumerate(ARMS):
    x+=INKY_AT[0]; z+=INKY_AT[1]; arms.append([dict(name='arm_%d_low'%i,pos=(x,WATER-1.5,z),mesh=segment(12*k,3.5*k,2.7*k,False,True)),dict(name='arm_%d_mid'%i,pos=(0,12*k,0),mesh=segment(10*k,2.7*k,1.9*k,False,True)),dict(name='arm_%d_top'%i,pos=(0,10*k,0),mesh=segment(8*k,1.9*k,.8*k,True,True))]); plan['arms'].append(yaw)
    m=ck(x,z); m.lathe_=0
    with m.at(T(x,WATER+.07,z)): m.lathe([(4.9*k,0),(3.6*k,.02)],WHITE,22,smooth=False)
# --- things that stand about ------------------------------------------------------------------
def frond(m,L,wide,drop,col,lift,n):
    p=lambda t,k:(k*wide*math.sin(math.pi*min(1,t*.97+.05)**.75)*(1 if t<1 else 0),-drop*t**1.7+lift*math.sin(math.pi*t)-abs(k)*wide*.22,L*t)
    for i in range(n):
        for k in(-1,1):
            q=[p(i/n,0),p((i+1)/n,0),p((i+1)/n,k),p(i/n,k)]; q=q if k<0 else q[::-1]; q=q[::-1]; m.poly(q,mul(col,1.05 if k<0 else .9)); m.poly(q[::-1],mul(col,.68))
def palm(m,h,lean,seed,near=True):
    q=random.Random(seed); n=7; f=lambda t:(lean*h*t*t,h*t-.6,0)
    if not near: n=3
    for i in range(n): m.cyl(f(i/n),f((i+1)/n),h*(.052-.02*i/n),mul(hexc('b88452'),1.06 if i%2 else .9),r2=h*(.060-.02*i/n),n=8 if near else 5,cap=False)
    top=f(1.0)
    with m.at(T(*top)):
        N_=8 if near else 6
        for i in range(N_):
            with m.at(RY(i*360/N_+q.uniform(-9,9))@RX(q.uniform(-24,-8))): frond(m,h*q.uniform(.46,.56),h*.085,h*.34,mul(hexc('5fb04a'),q.uniform(.9,1.12)),h*.05,5 if near else 3)
        for i in range(3 if near else 0): m.ball((h*.045*math.sin(i*2.1),-h*.03,h*.045*math.cos(i*2.1)),h*.034,hexc('8a5530'),8,6)
def shiplamp(m):
    m.lathe([(.9,0),(.5,.6),(.34,1.4),(.3,10.2)],DRIFT[1],8,mat='bark'); m.ring((0,3.0,0),.42,.16,ROPE,9,5); m.ring((0,3.35,0),.42,.16,ROPE,9,5); m.tube([(0,9.8,0),(0,10.9,.6),(0,10.9,2.2)],[.26,.22,.18],DRIFT[1],7); m.cyl((0,10.9,2.2),(0,9.9,2.2),.05,INKY,n=4); m.lathe_=0
    with m.at(T(0,7.4,2.2)): m.lathe([(.5,0),(.8,.3),(.92,1.7),(.6,2.1)],lambda i,j:hexc('ffe48a') if i==1 else BRASS,10); m.lathe([(1.05,1.95),(.5,2.4),(0,2.7)],shops.SKY,10)
def boatbench(m):
    """half a rowing boat to sit in"""
    c=[RED,shops.SKY,GOLD,GREEN][int(abs(m.x.t[0]))%4]; [m.box((k*2.6,.55,0),(.6,1.1,1.8),DRIFT[1]) for k in(-1,1)]; m.box((0,1.5,.1),(6.6,.4,1.9),TAN,'planks'); m.slab([(-3.6,1.2),(3.6,1.2),(4.3,4.2),(-4.3,4.2)],-1.2,-.8,c,mul(c,.8)); m.box((0,4.3,-1.0),(9.0,.4,.7),CREAM); [m.star((k*1.9,2.8),.6,-.8,CREAM,th=.12) for k in(-1,1)]
FULL=[(x,z,w/2+1) for x,z,_,w,_ in row]+[(x,c+s*LINE,5.5) for x,c,s in SHED]+[(HQ[0],HQ[1],19),(CART[0],CART[1],4)]
def free(x,z,r):
    return road(x,z)>r+.6 and sea(x,z)<-7-r and all(abs(x-a)>w+r or abs(z-b)>10 for a,b,w in FULL) and gate(x,z)>r and not inspan(x,z,r+2) and all(math.hypot(x-e['exit'][0],z-e['exit'][2])>9 for e in ex) and math.hypot(x-HQ[0]-6.5,z-HQ[1]-1.5)>5+r and math.hypot(x-FX,z-FZ)>3+r and all(abs(x-a)>7+r or z>C-10 for a,_ in DOCKX)
lamps=[]; s=20.0
while s<TOTAL-14:
    for k in(-1,1):
        q_,d=along(s+(11 if k>0 else 0)); x,z=q_[0]-d[1]*k*13.0,q_[1]+d[0]*k*13.0
        if free(x,z,.6) and all(math.hypot(x-a,z-b)>24 for a,b in lamps):
            lamps.append((x,z)); post(x,z,1.0,14)
            with put(x,z,math.degrees(math.atan2(d[1]*k,-d[0]*k))): shiplamp(ck(x,z))
    s+=5.5
benches=[]; s=30.0
while s<TOTAL-30:
    for k in(-1,1):
        q_,d=along(s); x,z=q_[0]-d[1]*k*16,q_[1]+d[0]*k*16
        if walk(x,z)<-3 and free(x,z,2.2) and all(math.hypot(x-a,z-b)>50 for a,b in benches) and all(math.hypot(x-a,z-b)>7.5 for a,b in lamps):
            benches.append((x,z)); yaw=math.degrees(math.atan2(d[1]*k,-d[0]*k)); solid(x,z,8.6,2.4,3.4,yaw)
            with put(x,z,yaw): boatbench(ck(x,z))
    s+=7
bits=[]
def bit(x,z,r):
    if not free(x,z,r) or any(math.hypot(x-a,z-b)<r+q_+.8 for a,b,q_ in bits+[(a,b,4.6) for a,b in benches]+[(a,b,1) for a,b in lamps]): return False
    bits.append((x,z,r)); return True
def autumn(x,z): return smooth(-20,60,x) if z>20 else 0
q=random.Random(19); n=0
for _ in range(6000):
    if n>=52: break
    s=q.uniform(8,TOTAL-8); k=q.choice((-1,1)); o=q.uniform(15.5,20.5); q_,d=along(s); x,z=q_[0]-d[1]*k*o,q_[1]+d[0]*k*o; sz=q.uniform(1.6,3.0)
    if walk(x,z)>-1.2 or not bit(x,z,sz*.8): continue
    n+=1; f=n%6; fall=autumn(x,z)>.5
    with put(x,z,q.uniform(0,360)):
        m=ck(x,z)
        if f==0: [barrel(m,(a,0,b),sz*.42,sz*1.0,DRIFT[(n+i)%4]) for i,(a,b) in enumerate(((0,0),(sz*.95,.3),(.4,sz*.95)))]
        elif f==1 and not fall:      # a sandcastle
            c=hexc('f3d592'); m.box((0,sz*.3,0),(sz*1.3,sz*.6,sz*1.3),c); [(m.cyl((a*sz*.65,0,b*sz*.65),(a*sz*.65,sz*1.0,b*sz*.65),sz*.3,c,r2=sz*.26,n=9),m.cyl((a*sz*.65,sz*1.0,b*sz*.65),(a*sz*.65,sz*1.4,b*sz*.65),sz*.34,mul(c,.9),r2=.01,n=9)) for a in(-1,1) for b in(-1,1)]; m.cyl((0,sz*.6,0),(0,sz*1.5,0),sz*.34,c,r2=sz*.28,n=10); m.cyl((0,sz*1.5,0),(0,sz*2.1,0),.05,WOOD,n=4); m.slab([(0,sz*1.8),(sz*.5,sz*1.95),(0,sz*2.1)],-.02,.02,RED)
        elif f==1: pumpkin(m,(0,0,0),sz*.75,ORANGE,True,14)
        elif f==2:                    # an anchor stuck in the ground
            g=hexc('5a6573')
            with m.at(RZ(16)@S(sz*.62)): m.cyl((0,-.4,0),(0,4.6,0),.28,g,n=8); m.ring((0,5.1,0),.55,.18,g,12,6,'z'); m.cyl((-1.3,3.9,0),(1.3,3.9,0),.2,g,n=7); m.tube([(-2.0,1.5,0),(-1.6,.5,0),(0,-.1,0),(1.6,.5,0),(2.0,1.5,0)],[.18,.3,.34,.3,.18],g,8); m.tube([(0,4.8,.2),(.9,3.6,.4),(-.6,2.4,.4),(.8,1.0,.5)],.15,ROPE,6)
        elif f==3: [shell(m,T(a*sz,0,b*sz)@RY(i*80),sz*(.9-.22*i),[hexc('f7b7a6'),hexc('fff0d8'),hexc('cdb9ea')][(n+i)%3]) for i,(a,b) in enumerate(((0,0),(.9,.3),(.2,.95)))]; starfish(m,T(-sz*.8,.25,sz*.5)@RX(-80),sz*.5,ORANGE)
        elif f==4 and not fall:      # a beach umbrella over a ball
            c=[RED,shops.SKY,GOLD][n%3]; m.cyl((0,-.3,0),(0,sz*2.7,0),.12,CREAM,n=6); m.lathe([(sz*1.35,sz*2.0),(sz*.9,sz*2.5),(0,sz*2.8)],lambda i,j:c if j%2 else WHITE,12); m.lathe([(0,sz*2.7),(sz*1.35,sz*1.98)][::1],mul(c,.7),12); m.ball((sz*.6,sz*.3,.3),sz*.3,lambda i,j:[RED,WHITE,shops.SKY,GOLD][j//2%4],8,6)
        elif f==4:
            for r_,y,c in((1.3,0,4),(1.0,.35,1),(.65,.7,0)): blob(m,(0,y*sz*.8,0),(r_*sz*.75,.42*sz,r_*sz*.75),FALL[c],10,5)
        else: crate(m,X(),sz*.95,sz*.8,sz*.95,DRIFT[n%4]); [apple(m,(a*.4,sz*.5,b*.3),.4,hexc('f08a3c') if (a+b)%2 else RED,8) for a in(-1,1) for b in(-1,1)] if fall else [m.ball((a*.5,sz*.8,b*.4),(.75,.3,.4),[hexc('8fb3c4'),hexc('f08a3c')][(a+b)//2%2],8,5) for a in(-1,1) for b in(-1,1)]
    post(x,z,sz*.6,sz*1.5)
trees=[]
def grow(x,z,h,near):
    r=h*.3; 
    if walk(x,z)<1.8 or gate(x,z)<5 or sea(x,z)>-6 or any(abs(x-a)<w+r*.55 and abs(z-b)<17 and (z-b)*(1 if z-b>0 else -1)<15 for a,b,w in FULL if not(abs(z-b)>13.5)): return
    if inspan(x,z,3) or any(math.hypot(x-a,z-b)<(r+c)*.72 for a,b,c in trees) or any(abs(x-a)<8+r*.3 and z<C-10 for a,_ in DOCKX): return
    trees.append((x,z,r)); DARKEN.append((x,z,r)); m=ck(x,z); k=len(trees)
    with m.at(T(x,H(x,z)-.2,z)@RY(q.uniform(0,360))):
        if q.random()<autumn(x,z): tree(m,h*1.05,FALL[k*2%5],k,cheap=not near)
        else: palm(m,h*1.05,q.uniform(.12,.3),k,near)
q=random.Random(29)
for a,b in FENCE:
    m=((a[0]+b[0])/2,(a[1]+b[1])/2)
    if sea(*m)<-7:
        e=.3; g=(walk(m[0]+e,m[1])-walk(m[0]-e,m[1]),walk(m[0],m[1]+e)-walk(m[0],m[1]-e)); l=math.hypot(*g) or 1; o=q.uniform(3,6); grow(m[0]+g[0]/l*o,m[1]+g[1]/l*o,q.uniform(16,22),True)
for _ in range(6000):
    x,z=q.uniform(-236,240),q.uniform(-156,162)
    if 2<walk(x,z)<60 and sea(x,z)<-6: grow(x,z,q.uniform(17,25),walk(x,z)<24)
print('trees',len(trees),'lamps',len(lamps),'benches',len(benches),'bits',n)
for i in range(460):       # leaves in autumn, flowers and tufts on the green islands, shells on the sand
    s=R.uniform(4,TOTAL-4); k=R.choice((-1,1)); o=R.uniform(3,21); q_,d=along(s); x,z=q_[0]-d[1]*k*o,q_[1]+d[0]*k*o; y=H(x,z)+.05; m=ck(x,z)
    if inspan(x,z,1) or sea(x,z)>-3: continue
    if R.random()<autumn(x,z): t=R.uniform(0,6.28); w=R.uniform(.35,.62); m.poly([(x+w*u*math.cos(t)-w*v*math.sin(t),y+.03,z+w*u*math.sin(t)+w*v*math.cos(t)) for u,v in((0,-1),(-.5,-.1),(0,1),(.5,-.1))],FALL[i%5],flat=True)
    elif road(x,z)<1.4: continue
    elif x>0 or sea(x,z)>-12: (starfish(m,T(x,y+.05,z)@RX(-88)@RZ(i*31),R.uniform(.5,.8),[ORANGE,shops.ROSE,GOLD][i%3]) if i%3==0 else shell(m,T(x,y-.1,z)@RY(i*47),R.uniform(.5,.8),[hexc('f7b7a6'),hexc('fff6e0'),hexc('cdb9ea')][i%3]))
    else:
        for u in range(3): a,b=x+R.uniform(-.8,.8),z+R.uniform(-.8,.8); h=R.uniform(.7,1.2); c=[WHITE,GOLD,PINK,hexc('8fd0f4')][i//5%4]; m.cyl((a,y-.1,b),(a,y+h,b),.06,GREEN,n=3,cap=False); m.ball((a,y+h,b),(.32,.2,.32),c,6,4)
# --- things that bob ------------------------------------------------------------------------------
bob=[]
def buoy(): m=Mesh(); m.lathe([(0,-1.6),(2.4,-1.0),(3.0,.4),(2.2,1.6),(0,1.9)],lambda i,j:RED if i!=1 else WHITE,16); m.cyl((0,1.6,0),(0,6.6,0),1.3,WHITE,r2=.45,n=10); m.ring((0,4.2,0),.95,.22,RED,12,5); m.ball((0,7.3,0),.95,hexc('ffe28a'),10,7); return m
def sailboat(c,s2):
    m=Mesh()
    with m.at(S(3.4)): ship(m,s2,c)
    return m
for x,z in((-108,14),(150,8),(-60,152),(70,-162),(-120,-164),(196,14)): bob.append((x,z,buoy()))
for x,z,c,w,yaw in((68,8,RED,WHITE,20),(-52,-14,shops.SKY,GOLD,-30),(25,140,GREEN,WHITE,60),(-250,-20,RED,shops.SKY,80),(210,-190,hexc('8a5530'),WHITE,10),(-30,-170,NAVY,RED,0)):
    m=Mesh(); m.x=RY(yaw); m.merge(sailboat(c,w)); bob.append((x,z,m))
# --- ground ------------------------------------------------------------------------------------
GRID={}
for a,b,r in DARKEN:
    for i in range(int((a-r)//20),int((a+r)//20)+1):
        for j in range(int((b-r)//20),int((b+r)//20)+1): GRID.setdefault((i,j),[]).append((a,b,r))
def lawn(x,z):
    """below 0 where grass grows"""
    if x>0 and z<20 or abs(x)<40 and z<20: return 5
    return sea(x,z)+12.5+1.4*math.sin(x*.21)+1.2*math.sin(z*.17+x*.05)
def shade(x,z,t):
    k=1+.05*math.sin(x*.05+z*.023)+.04*math.sin(z*.083-x*.041)
    for a,b,r in GRID.get((int(x//20),int(z//20)),()):
        d=math.hypot(x-a,z-b)
        if d<r: k*=1-.22*(1-d/r)
    k=max(k,.62); s=sea(x,z)
    if t=='sand': return mul(mix((255,250,238),(150,170,160),smooth(1,8,s)),k*(1-.13*smooth(-2.6,-.6,s)))
    if t=='path': return mul((255,240,214),k)
    f=autumn(x,z); w=.5+.5*math.sin(x*.027+2)*math.cos(z*.034); return mul(mix(mix((230,246,222),(214,250,196),w),mix((255,238,176),(255,206,130),w),f),k*(1-.12*(1-smooth(0,3,road(x,z)))))
STEP=3.25; NX,NZ=76,56; XS=[STEP*i for i in range(-NX,NX+1)]; ZS=[STEP*i for i in range(-NZ,NZ+1)]
exec("def cut(P,f,s):"+open(os.path.join(HERE,'..','hickory_hollow','street.py')).read().split("def cut(P,f,s):")[1].split("curbs=[]")[0])
curbs=[]
for i in range(len(XS)-1):
    for j in range(len(ZS)-1):
        a,b,c,d=(XS[i],ZS[j]),(XS[i+1],ZS[j]),(XS[i+1],ZS[j+1]),(XS[i],ZS[j+1])
        if min(sea(*p) for p in(a,b,c,d))>13: continue
        for tri in(((a,d,c),(a,c,b)) if (i+j)%2 else ((a,d,b),(b,d,c))):
            for paved in(True,False):
                Q,nw=cut(tri,road,-1 if paved else 1)
                if len(Q)<3: continue
                if paved and len(nw)==2: curbs.append(nw)
                for g in((None,) if paved else (1,-1)):
                    q2=Q if g is None else cut(Q,lawn,g)[0]
                    if len(q2)<3: continue
                    t='path' if paved else 'sand' if g>0 else ('grass' if sum(autumn(*p) for p in q2)/len(q2)>.5 else 'lawn'); cx,cz=sum(p[0] for p in q2)/len(q2),sum(p[1] for p in q2)/len(q2)
                    ck(cx,cz,'ground').poly([(p[0],H(*p),p[1]) for p in q2],[shade(p[0],p[1],t) for p in q2],t,flat=True,uv=[(p[0]/TEX[t]['tile'],p[1]/TEX[t]['tile']) for p in q2])
def slope(f,x,z):
    e=.3; g=(f(x+e,z)-f(x-e,z),f(x,z+e)-f(x,z-e)); l=math.hypot(*g) or 1; return (g[0]/l,g[1]/l)
CURB=hexc('c79a66')
src=open(os.path.join(HERE,'..','hickory_hollow','street.py')).read().split("CURB=hexc('b98450')\n")[1].split("water=Mesh()")[0].replace("if gate(*p_)<.6 or gate(*q_)<.6: continue","if gate(*p_)<.6 or gate(*q_)<.6 or inspan(p_[0],p_[1]): continue"); exec(src)
water=Mesh(); N=28; W_=488
for i in range(N): water.poly([(0,WATER,0)]+[(W_*math.sin(2*math.pi*u/N),WATER,W_*math.cos(2*math.pi*u/N)) for u in(i,i+1)],hexc('3a94d2'),flat=True)
# --- far off ---------------------------------------------------------------------------------------
land=Mesh(); q=random.Random(9); N=48; SEA0,SEA1=hexc('3f8fe0'),hexc('8cc6f2')
for r0,r1,c0,c1 in((470,900,SEA0,mix(SEA0,SEA1,.45)),(900,2600,mix(SEA0,SEA1,.45),SEA1)):
    for i in range(N): f=lambda r,u:(r*math.sin(2*math.pi*u/N),WATER-.12,r*math.cos(2*math.pi*u/N)); land.poly([f(r0,i),f(r1,i),f(r1,i+1),f(r0,i+1)],[c0,c1,c1,c0],flat=True)
for i in range(16):
    t=2*math.pi*(i+q.uniform(-.25,.25))/16; d=q.uniform(560,820); x,z=d*math.sin(t),d*math.cos(t); r=q.uniform(40,95); h=q.uniform(26,64); east=x>150 and z>0
    c=[hexc('6fb85a'),hexc('86c062'),hexc('5fa86a')][i%3] if not east else FALL[i%5]
    with land.at(T(x,WATER-1,z)):
        land.lathe([(r*1.25,0),(r*1.1,2.4),(r*.98,3.6)],hexc('f6deA4'),20); land.lathe([(r*.98,3.4),(r*.8,h*.5),(r*.45,h*.88),(0,h)],lambda a,b:mix(c,(255,250,220),.10 if (b//2)%2 else .02),20)
        if i%5==0:       # a lighthouse on some of them
            with land.at(T(r*.2,h*.86,r*.2)): land.lathe([(7,0),(5.4,34),(5.2,36)],lambda a,b:WHITE,14); [land.lathe([(6.9-.05*y*.95,y),(6.8-.05*(y+7)*.95,y+7)],RED,14) for y in(5,20)]; land.lathe([(7,35),(7,37),(4,37),(4,43),(6,43),(0,49)],lambda a,b:[CREAM,CREAM,hexc('ffe48a'),RED,RED][min(a,4)],14)
nodes=[dict(name='%s_%d_%d'%(k,a+9,b+9),mesh=m) for (k,a,b),m in sorted(chunks.items()) if m.parts]+[dict(name='deco_wreck',mesh=hm),dict(name='inky',mesh=body,pos=(INKY_AT[0],0,INKY_AT[1])),dict(name='bridge_0',mesh=lf[0],pos=(BR[0],TOP,C)),dict(name='bridge_1',mesh=lf[1],pos=(BR[1],TOP,C)),dict(name='land',mesh=land),dict(name='drift_sz_water',mesh=water)]
nodes+=[dict(name='chain_%d'%i,mesh=chain,pos=(BX,TH,C)) for i in range(4)]+[dict(name='wob_%d'%i,mesh=m,pos=p) for i,(m,p) in enumerate(wob)]+[dict(name='bob_%d'%i,mesh=m,pos=(x,WATER,z)) for i,(x,z,m) in enumerate(bob)]
i=next(i for i,n_ in enumerate(nodes) if n_['name']=='inky'); nodes[i]['kids']=[len(nodes)]; nodes.append(dict(name='inky_lids',mesh=lids))
for a in arms: k=len(nodes); a[0]['kids']=[k+1]; a[1]['kids']=[k+2]; nodes+=a
os.makedirs(OUT+'/streets',exist_ok=True); tri=write(OUT+'/driftwood/driftwood_street.glb',nodes,'=../../acorn_playground/tex/')
json.dump(plan,open(OUT+'/driftwood/driftwood_street.json','w'),separators=(',',':')); json.dump(suits,open(OUT+'/streets/driftwood_drive_suits.json','w'),separators=(',',':')); json.dump(dict(zone=1400,bmin=0,bmax=99,tracks=MIX,levels=[2,3,4,5],blocks=blocks),open(OUT+'/streets/driftwood_drive_buildings.json','w'),indent=1)
# --- can anybody get out? -----------------------------------------------------------------------------
src=open(os.path.join(HERE,'..','hickory_hollow','street.py')).read().split("# --- can anybody get out?")[1].split('\n',1)[1].replace('seen={(0,0)}','seen={(160,int(A))}'); exec(src)
print('shores',SHORES,'reaches Hickory',(170,int(C)) in seen,'parts',len(nodes))

print('kinds',{k:sum(len(g[3])//3 for (a,_,_),m in chunks.items() if a==k for g in m.parts.values()) for k in('deco','ground')},'wreck',sum(len(g[3])//3 for g in hm.parts.values()),'inky',sum(len(g[3])//3 for g in body.parts.values()))
print('west',min(seen),'at A',min(x for x,z in seen if z==int(A)),'south',max(z for x,z in seen))
if len(sys.argv)>2:
    from PIL import Image,ImageDraw
    im=Image.new('RGB',(960,700),(60,140,210)); d=ImageDraw.Draw(im); f=lambda x,z:((x+240)*2,(z+175)*2)
    for i in range(-240,240,2):
        for j in range(-175,175,2):
            if sea(i,j)<0: d.rectangle(f(i,j)+f(i+2,j+2),fill=(200,170,120) if road(i,j)<0 else (244,224,170) if lawn(i,j)>0 else (150,200,110))
    for x,z in seen: d.point(f(x,z),fill=(255,0,255))
    for w in ALL: d.line(f(w[0],w[1])+f(w[2],w[3]),fill=(200,0,0),width=2)
    for w in wood['solid']: d.rectangle(f(w[0]-w[3]/2,w[2]-w[5]/2)+f(w[0]+w[3]/2,w[2]+w[5]/2),outline=(0,0,0))
    for x,z,y,w,t in row: d.rectangle(f(x-w/2,z-12 if y==0 else z)+f(x+w/2,z if y==0 else z+12),fill=(120,70,40))
    for x,z,r_ in trees: d.ellipse(f(x-2,z-2)+f(x+2,z+2),fill=(20,110,40))
    for w in wood['post']: d.ellipse(f(w[0]-w[3],w[2]-w[3])+f(w[0]+w[3],w[2]+w[3]),outline=(0,0,120))
    for a,b in zip(pts,pts[1:]): d.line(f(a[0],a[2])+f(b[0],b[2]),fill=(90,90,90))
    for e in ex: d.line(f(e['pos'][0],e['pos'][2])+f(e['exit'][0],e['exit'][2]),fill=(0,0,0),width=2)
    im.save(sys.argv[2])
