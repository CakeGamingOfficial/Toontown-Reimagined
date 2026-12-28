"""What S'more Street and Pancake Pass are both laid out with. A street file gives this its road, where Toons can walk
and how high the ground is, and this makes the ground, fences, lamps, woods, plan and Cog paths. East is +x, north is -z.
Shops may face any way: yaw 0 looks along +z. Everything may stand at any height."""
import sys,os,json
from collections import deque
HERE=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,HERE)
from extra import *
from extra import DS
HERE=os.path.dirname(os.path.abspath(__file__))
HALF,LINE,WALL,BLK=11.0,21.0,22.4,64.0
plan=dict(place=[],solid=[],deck=[],round=[],outhouse=[],label=[],woods=dict(solid=[],post=[],wall=[],hull=[]),dock=[],gate=[])
wood=plan['woods']; chunks={}; DARKEN=[]; row=[]; ex=[]; WAYS=[]; NODES=[]; FENCE=[]; lamps=[]; benches=[]; bits=[]; trees=[]; KEEP=[]
R=random.Random(31); mesh=Mesh
def smooth(a,b,v): t=max(0,min(1,(v-a)/(b-a))); return t*t*(3-2*t)
def cached(f):
    memo={}
    def g(x,z):
        k=(round(x,3),round(z,3))
        if k not in memo: memo[k]=f(x,z)
        return memo[k]
    return g
class C: pass          # road, walk, H, shore, steps, tints: what the street file fills in
class Way:
    """a line down the middle of a road"""
    def __init__(s,P,closed=False): s.P=P+[P[0]] if closed else P; s.closed=closed; s.D=[0.0]; [s.D.append(s.D[-1]+math.hypot(b[0]-a[0],b[1]-a[1])) for a,b in zip(s.P,s.P[1:])]; s.L=s.D[-1]
    def at(s,q):
        q=q%s.L if s.closed else q; i=max(0,min(len(s.P)-2,next((k for k in range(len(s.D)-1) if s.D[k+1]>=q),len(s.P)-2))); a,b=s.P[i],s.P[i+1]; l=s.D[i+1]-s.D[i]; t=(q-s.D[i])/l; return (a[0]+(b[0]-a[0])*t,a[1]+(b[1]-a[1])*t),((b[0]-a[0])/l,(b[1]-a[1])/l)
BK={}
def way(P,closed=False):
    w=Way(P,closed); WAYS.append(w)
    for a,b in zip(w.P,w.P[1:]):
        for u in range(int(min(a[0],b[0])//30)-3,int(max(a[0],b[0])//30)+4):
            for v in range(int(min(a[1],b[1])//30)-3,int(max(a[1],b[1])//30)+4): BK.setdefault((u,v),[]).append((a,b))
    return w
@cached
def mid(x,z):
    d=90.0
    for a,b in BK.get((int(x//30),int(z//30)),()):
        dx,dz=b[0]-a[0],b[1]-a[1]; t=max(0,min(1,((x-a[0])*dx+(z-a[1])*dz)/(dx*dx+dz*dz))); d=min(d,math.hypot(x-a[0]-dx*t,z-a[1]-dz*t))
    return d
def gate(x,z):
    d=1e9
    for gx,gz,ox,oz in plan['gate']: u=(x-gx)*ox+(z-gz)*oz; v=(x-gx)*oz-(z-gz)*ox; d=min(d,math.hypot(max(0,-u-36,u),max(0,abs(v)-24)))
    return d
def local(q,x,z): t=math.radians(q[2]); dx,dz=x-q[0],z-q[1]; return dx*math.cos(t)-dz*math.sin(t),dx*math.sin(t)+dz*math.cos(t)
def alcove(d,x,z):
    """room to step right up to every shop door"""
    for q in row:
        if abs(x-q[0])<11 and abs(z-q[1])<11: a,b=local(q,x,z); d=min(d,max(abs(a)-5.0,-b-3.6,b-9))
    return d
def ck(x,z,kind=None): return chunks.setdefault((kind or 'deco',math.floor(x/BLK),math.floor(z/BLK)),Mesh())
def put(x,z,yaw=0,y=None,k=1.0): return ck(x,z).at(T(x,C.H(x,z) if y is None else y,z)@RY(yaw)@S(k))
def post(x,z,r,h=8): wood['post'].append([round(x,2),round(C.H(x,z),2),round(z,2),r,h]); DARKEN.append((x,z,r+2.2))
def solid(x,z,w,d,h,yaw=0,y=None): y=C.H(x,z) if y is None else y; wood['solid'].append([round(x,2),round(y+h/2,2),round(z,2),w,h,d,round(yaw,2)]); DARKEN.append((x,z,max(w,d)*.6+2))
def label(x,y,z,yaw,t,w,h,c=(255,243,206)): plan['label'].append(dict(p=[round(x,2),round(y,2),round(z,2)],yaw=round(yaw,2),r=0,t=t,w=w,h=h,c=[round(v/255,3) for v in c]))
def slope(f,x,z): e=.3; g=(f(x+e,z)-f(x-e,z),f(x,z+e)-f(x,z-e)); l=math.hypot(*g) or 1; return (g[0]/l,g[1]/l)
def turned(x,z,yaw,a,b): t=math.radians(yaw); return (x+math.cos(t)*a+math.sin(t)*b,z-math.sin(t)*a+math.cos(t)*b)
def face(dx,dz): return math.degrees(math.atan2(dx,dz))
def spots(SHOPS,AT,info,ys):
    """AT: key -> (x,z,yaw), the doorstep and the way the shop looks"""
    assert set(AT)=={k[0] for k in SHOPS}
    for b,k in enumerate(SHOPS,1):
        f=info[k[0]]; x,z,yaw=AT[k[0]]; y=ys(k[0]); plan['place'].append(dict(b=b,d=f['d'],m=k[0],p=[round(x,3),y,round(z,3)],s=1,sign=f['sign'],w=f['w'],yaw=round(yaw,3))); row.append((x,z,yaw,f['w'],k[3],f['d'],y)); p=turned(x,z,yaw,0,-6); DARKEN.append((p[0],p[1],12))
    for i,a in enumerate(row):          # nobody's shop may stand in another's
        for c in row[i+1:]:
            if abs(a[6]-c[6])>5: continue
            for u in(-1,0,1):
                for v in(0,.5,1): q=local(c,*turned(a[0],a[1],a[2],u*a[3]/2,-v*a[5])); (abs(q[0])<c[3]/2+1 and -c[5]-1<q[1]<1) and print('shops too close:',a[4],c[4])
def hut(x,z,yaw,exit,y=0): plan['outhouse'].append(dict(p=[round(x,3),y,round(z,3)],yaw=round(yaw,3))); p=turned(x,z,yaw,0,-1.9); ex.append(dict(exit=[exit[0],y,exit[1]],pos=[round(p[0],2),y+.1,round(p[1],2)])); p=turned(x,z,yaw,0,-3); DARKEN.append((p[0],p[1],6)); KEEP.append((x,z,7))
def cogs(zone,slug,out,pts,cells,mix_,levels,count=12):
    for e in ex: assert min(math.hypot(p[0]-e['exit'][0],p[2]-e['exit'][2]) for p in pts)<.1,('no lane by the hut',e)
    for a,b in zip(pts,pts[1:]+pts[:1]): d=math.hypot(a[0]-b[0],a[2]-b[2]); (d>30 or d<.4) and print('odd step in the lane',a,b)
    suits=dict(zone=zone,count=count,tracks=mix_,levels=levels,max_type=6,points=pts,edges=[[i,(i+1)%len(pts)] for i in range(len(pts))],cells=[dict(height=20,width=20,pos=[round(v,2) for v in c],zone=str(zone+1+i)) for i,c in enumerate(cells)])
    blocks=[]
    for b,(x,z,yaw,w,t,d_,y) in enumerate(row,1):
        d=sorted(range(len(ex)),key=lambda i:math.hypot(ex[i]['pos'][0]-x,ex[i]['pos'][2]-z)+8*abs(ex[i]['pos'][1]-.1-y)+(12 if (ex[i]['pos'][0]-x)*math.sin(math.radians(yaw))+(ex[i]['pos'][2]-z)*math.cos(math.radians(yaw))>14 else 0))[:2]; blocks.append(dict(block=b,title=t,pos=[round(x,3),y,round(z,3)],doors=[ex[i] for i in d],narrow=True))
    os.makedirs(out+'/streets',exist_ok=True); json.dump(suits,open(out+'/streets/%s_suits.json'%slug,'w'),separators=(',',':')); json.dump(dict(zone=zone,bmin=0,bmax=99,tracks=mix_,levels=levels,blocks=blocks),open(out+'/streets/%s_buildings.json'%slug,'w'),indent=1)
# --- walls nobody sees -----------------------------------------------------------------
exec(open(os.path.join(HERE,'..','hickory_hollow','street.py')).read().split("# --- the wall nobody sees")[1].split('\n',1)[1].split('edge=contour(')[0])
def shopnear(p,g=0): return any(abs(a)<q[3]/2+.4+g and -9<b<8 for q in row+C.extra for a,b in(local(q,*p),))
def fence(box,step,mouth,tall,rail):
    """walls all round where Toons can go. mouth(p) leaves a hole, tall(p) is the height, and rail(a,b) draws it"""
    edge=[l for l in contour(C.walk,box,step) if len(l)>8]; print('walls',[len(l) for l in edge])
    for l in edge:
        k=len(l)//2; Q=thin(l[:k+1],.3)[:-1]+thin(l[k:],.3)
        for a,b in zip(Q,Q[1:]):
            L=math.hypot(b[0]-a[0],b[1]-a[1]); n=max(1,math.ceil(L/9))
            for i in range(n):
                p,q=[(a[0]+(b[0]-a[0])*(i+u)/n,a[1]+(b[1]-a[1])*(i+u)/n) for u in(0,1)]; m=((p[0]+q[0])/2,(p[1]+q[1])/2)
                if any(abs((m[0]-gx)*ox+(m[1]-gz)*oz)<4 and abs((m[0]-gx)*oz-(m[1]-gz)*ox)<12.5 for gx,gz,ox,oz in plan['gate']) or mouth(m): continue
                g=slope(C.walk,*m); y=min(C.H(m[0]-g[0]*1.6,m[1]-g[1]*1.6),C.H(p[0]-g[0]*1.6,p[1]-g[1]*1.6),C.H(q[0]-g[0]*1.6,q[1]-g[1]*1.6)); wood['wall'].append([round(v,2) for v in(p[0],p[1],q[0],q[1],y-1.5,tall(m))]); FENCE.append((p,q))
    for gx,gz,ox,oz in plan['gate']:
        y=C.H(gx,gz)
        for k in(-1,1): wood['wall'].append([round(v,2) for v in(gx-ox*1.5+oz*k*8.4,gz-oz*1.5-ox*k*8.4,gx-ox*1.5+oz*k*24,gz-oz*1.5-ox*k*24,y-1,25)])
    for a,b in FENCE:
        m=((a[0]+b[0])/2,(a[1]+b[1])/2)
        if not any(shopnear(p) or gate(*p)<1.5 for p in(a,b,m)): rail(a,b)
def branches(a,b):
    m=ck(*a); ha,hb=C.H(*a),C.H(*b)
    for q,w in((1.2,.28),(2.5,.24)): e=R.uniform(-.2,.2); m.cyl((a[0],ha+q+e,a[1]),(b[0],hb+q-e,b[1]),w,BARK,n=6,cap=False)
    with m.at(T(a[0],ha-.3,a[1])@RZ(R.uniform(-3,3))): m.cyl((0,0,0),(0,3.6,0),.5,BARK,r2=.42,n=8,mat='bark'); m.lathe([(.42,3.5),(.78,3.55),(.78,3.8),(.5,4.25),(0,4.5)],CAPC,9)
# --- things that stand about --------------------------------------------------------------
def free(x,z,r):
    """on the grass, clear of every door, hut and path"""
    return C.road(x,z)>r+.6 and gate(x,z)>r and C.shore(x,z)<-r and not any(abs(a)<q[3]/2+1+r and -q[5]-r<b<10 for q in row+C.extra for a,b in(local(q,x,z),)) and all(math.hypot(x-a,z-b)>w+r for a,b,w in KEEP) and all(math.hypot(x-e['exit'][0],z-e['exit'][2])>9 for e in ex)
def sides(w,s,o):
    for k in(-1,1): p,d=w.at(s); yield (p[0]-d[1]*k*o,p[1]+d[0]*k*o),face(d[1]*k,-d[0]*k)
def light(made=lamp,gap=24):
    for w in WAYS:
        s=12.0
        while s<w.L-8:
            for i,((x,z),yaw) in enumerate(sides(w,s,13.0)):
                if C.walk(x,z)<-1.2 and free(x,z,.6) and all(math.hypot(x-a,z-b)>gap for a,b in lamps):
                    lamps.append((x,z)); post(x,z,1.0,14)
                    with put(x,z,yaw): made(ck(x,z))
            s+=5.5
def sit(made=bench,gap=52):
    for w in WAYS:
        s=18.0
        while s<w.L-16:
            for (x,z),yaw in sides(w,s,15.5):
                if C.walk(x,z)<-3 and free(x,z,2.2) and all(math.hypot(x-a,z-b)>gap for a,b in benches) and all(math.hypot(x-a,z-b)>7 for a,b in lamps):
                    benches.append((x,z)); solid(x,z,6.4,2.2,2.4,yaw)
                    with put(x,z,yaw): made(ck(x,z))
            s+=7
def bit(x,z,r):
    if not free(x,z,r) or any(math.hypot(x-a,z-b)<r+q+.8 for a,b,q in bits+[(a,b,3.6) for a,b in benches]+[(a,b,1) for a,b in lamps]): return False
    bits.append((x,z,r)); return True
def scatter(made,count,seed=17):
    """made(m,i,size) draws one and gives back how wide its solid is, or 0"""
    q=random.Random(seed); n=0; tot=sum(w.L for w in WAYS)
    for _ in range(6000):
        if n>=count: break
        s=q.uniform(0,tot)
        for w in WAYS:
            if s<w.L: break
            s-=w.L
        k=q.choice((0,1)); (x,z),_y=list(sides(w,s,q.uniform(15,21)))[k]; sz=q.uniform(1.6,3.2)
        if C.walk(x,z)>-1.2 or not bit(x,z,sz*.8): continue
        with put(x,z,q.uniform(0,360)): r=made(ck(x,z),n,sz)
        n+=1; r and post(x,z,r,sz*1.5)
def grow(made,x,z,h,cheap,wide=.36):
    r=h*wide
    if C.walk(x,z)<3.2 or gate(x,z)<9 or C.shore(x,z)>-3 or any(abs(a)<q[3]/2+1+r*.72 and -q[5]-1-r*.6<b<4 for q in row+C.extra for a,b in(local(q,x,z),)) or any(math.hypot(x-a,z-b)<(r+c)*.72 for a,b,c in trees) or any(math.hypot(x-a,z-b)<w+r*.7 for a,b,w in KEEP) or C.notree(x,z,r): return
    trees.append((x,z,r)); DARKEN.append((x,z,r*1.1)); m=ck(x,z,'far' if cheap else None)
    with m.at(T(x,C.H(x,z),z)@RY(R.uniform(0,360))): made(m,h,len(trees),cheap)
def woods_(made,box,near,wide=.36,tries=6000,deep=86,lo=(16,23)):
    q=random.Random(23)
    for a,b in FENCE: m=((a[0]+b[0])/2,(a[1]+b[1])/2); g=slope(C.walk,*m); o=q.uniform(4.5,7); grow(made,m[0]+g[0]*o,m[1]+g[1]*o,q.uniform(*lo),False,wide)
    for _ in range(tries):
        x,z=q.uniform(box[0],box[1]),q.uniform(box[2],box[3]); w=C.walk(x,z)
        if 3<w<deep: grow(made,x,z,q.uniform(lo[0]+2,lo[1]+4) if w<34 else q.uniform(24,34),w>24 or near(x,z),wide)
def litter(count,flower=(WHITE,GOLD,PINK,PURPLE),leaf=FALL):
    tot=sum(w.L for w in WAYS)
    for i in range(count):
        s=R.uniform(0,tot)
        for w in WAYS:
            if s<w.L: break
            s-=w.L
        (x,z),_=list(sides(w,s,R.uniform(3,21)))[R.choice((0,1))]
        if C.walk(x,z)>-1 or any(math.hypot(x-a,z-b)<r for a,b,r in KEEP): continue
        y=C.H(x,z)+.05; m=ck(x,z)
        if i%5 or C.road(x,z)<1.4: t=R.uniform(0,6.28); w=R.uniform(.35,.6); m.poly([(x+w*u*math.cos(t)-w*v*math.sin(t),y+.05,z+w*u*math.sin(t)+w*v*math.cos(t)) for u,v in((0,-1),(-.5,-.1),(0,1),(.5,-.1))],leaf[i%5],flat=True)
        else:
            for u in range(3): a,b=x+R.uniform(-.8,.8),z+R.uniform(-.8,.8); h=R.uniform(.7,1.2); m.cyl((a,y-.1,b),(a,y+h,b),.06,GREEN,n=3,cap=False); m.ball((a,y+h,b),(.32,.2,.32),flower[i//5%4],6,4)
def cart(x,z,yaw):
    """the gag seller's cart: its picture comes from Hickory Hollow, so the two look alike"""
    y=C.H(x,z); solid(x,z,6.0,3.0,4,yaw); KEEP.append((x,z,4.5)); s=open(os.path.join(HERE,'..','hickory_hollow','street.py')).read().split("with put(CART[0],CART[1],0,0):")[1].split("label(CART[0]")[0].replace('m=ck(*CART); ','').split('\n')[1:]; m=ck(x,z)
    with m.at(T(x,y,z)@RY(yaw)): exec('\n'.join(l[4:] for l in s),dict(globals(),m=m))
    p=turned(x,z,yaw,0,1.95); label(p[0],y+4.85,p[1],yaw,'GAGS',2.9,.75)
def docks(P):
    """P: a point on the bank and a spot to look from it. Each dock stands 7.6 out over the water"""
    for (x,z),(u,v) in P:
        l=math.hypot(u-x,v-z); d=((u-x)/l,(v-z)/l); t=next((i*.1 for i in range(400) if C.shore(x+d[0]*i*.1,z+d[1]*i*.1)>7.6),None); assert t is not None,('no water',x,z); a,b=x+d[0]*t,z+d[1]*t; g=slope(C.shore,a,b); plan['dock'].append([round(a,1),round(C.level+.35,2),round(b,1),round(face(-g[0],-g[1]),1)])
def pool(c,r,y,cols,n=44):
    w=Mesh(); f=lambda q,i:(c[0]+r[0]*q*math.sin(2*math.pi*i/n),y,c[1]+r[1]*q*math.cos(2*math.pi*i/n))
    for q0,q1,c0,c1 in((0,.55,cols[0],cols[1]),(.55,.8,cols[1],cols[2]),(.8,.96,cols[2],cols[3])):
        for i in range(n): w.poly([f(q0,i),f(q1,i),f(q1,i+1),f(q0,i+1)] if q0 else [f(0,0),f(q1,i),f(q1,i+1)],[c0,c1,c1,c0] if q0 else [c0,c1,c1],flat=True)
    return w
def oval(c,r): return lambda x,z,g:(math.hypot((x-c[0])/(r[0]+g),(z-c[1])/(r[1]+g))-1)*(min(r)+g)
def bank(c,r):
    def f(x,z): q=math.hypot((x-c[0])/r[0],(z-c[1])/r[1]); return (1-q)*(r[0]*r[1])/max(1e-6,math.hypot((x-c[0])*r[1]/r[0],(z-c[1])*r[0]/r[1]))*q if q>.3 else min(r)*.8
    return f
# --- ground ---------------------------------------------------------------------------------
def ground(box,step=3.25):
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
        if not grass: return mul(C.dirt,k)
        s=C.shore(x,z)
        if s>0: return mul(mix((240,246,226),C.bed,smooth(.5,5,s)),k*(1-.35*smooth(3,9,s)))
        w=.5+.5*math.sin(x*.027+2)*math.cos(z*.034); return mul(mix(mix(C.lawn[0],C.lawn[1],w),C.lawn[2],.8*smooth(4,60,C.walk(x,z))),k*(1-.12*(1-smooth(0,3,C.road(x,z)))))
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
    def side(p,c):          # at the lip of a cliff, the height on this piece's own side of it
        want=[f(*c)>0 for f in C.steps]
        for k in(0,.03,.1,.3,.6,1):
            q=(p[0]+(c[0]-p[0])*k,p[1]+(c[1]-p[1])*k)
            if all((f(*q)>0)==w for f,w in zip(C.steps,want)) and (k or all(abs(f(*q))>.02 for f in C.steps)): return q
        return c
    nx,nz=int((box[1]-box[0])/step),int((box[3]-box[2])/step); XS=[box[0]+step*i for i in range(nx+1)]; ZS=[box[2]+step*i for i in range(nz+1)]; curbs=[]
    for i in range(nx):
        for j in range(nz):
            a,b,c,d=(XS[i],ZS[j]),(XS[i+1],ZS[j]),(XS[i+1],ZS[j+1]),(XS[i],ZS[j+1])
            for tri in(((a,d,c),(a,c,b)) if (i+j)%2 else ((a,d,b),(b,d,c))):
                L=[list(tri)]
                for f in C.steps: L=[q for P in L for q in(cut(P,f,1)[0],cut(P,f,-1)[0]) if len(q)>2] if len({f(*p)>0 for p in tri})>1 else L
                for P in L:
                    for paved in(True,False):
                        Q,nw=cut(P,C.road,-1 if paved else 1)
                        if len(Q)<3: continue
                        if paved and len(nw)==2: curbs.append(nw)
                        t='path' if paved else 'grass'; cx,cz=sum(p[0] for p in Q)/len(Q),sum(p[1] for p in Q)/len(Q); near=lambda p:side(p,(cx,cz))
                        ck(cx,cz,'ground').poly([(p[0],C.H(*near(p)),p[1]) for p in Q],[shade(p[0],p[1],not paved) for p in Q],t,flat=True,uv=[(p[0]/TEX[t]['tile'],p[1]/TEX[t]['tile']) for p in Q])
    for p_,q_ in curbs:
        if gate(*p_)<.6 or gate(*q_)<.6 or C.nocurb(*p_): continue
        n0,n1=slope(C.road,*p_),slope(C.road,*q_); m=ck(*p_); prof=[(-.5,.02),(-.36,.24),(.36,.24),(.56,-.08)]
        for k in range(3):
            (o0,y0),(o1,y1)=prof[k],prof[k+1]; V=[(p_[0]+n0[0]*o0,C.H(*p_)+y0,p_[1]+n0[1]*o0),(q_[0]+n1[0]*o0,C.H(*q_)+y0,q_[1]+n1[1]*o0),(q_[0]+n1[0]*o1,C.H(*q_)+y1,q_[1]+n1[1]*o1),(p_[0]+n0[0]*o1,C.H(*p_)+y1,p_[1]+n0[1]*o1)]
            w=cross(sub(V[1],V[0]),sub(V[2],V[1])); want=(n0[0]*(y0-y1),abs(o1-o0),n0[1]*(y0-y1)); m.poly(V if dot(w,want)>0 else V[::-1],mul(C.curb,(.86,1,.8)[k]),flat=True)
def far(land,box,tint):
    X0,X1,Z0,Z1=box
    for i in range(-13,13):
        for j in range(-13,13):
            a,c=i*40,j*40
            if X0<=a and a+40<=X1 and Z0<=c and c+40<=Z1: continue
            land.poly([(a,-.6,c+40),(a+40,-.6,c+40),(a+40,-.6,c),(a,-.6,c)],tint,'grass',flat=True)
def save(out,sub,start,ok=lambda x,z:False):
    nodes=[dict(name='%s_%d_%d'%(k,a+9,b+9),mesh=m) for (k,a,b),m in sorted(chunks.items())]+NODES; tri=write('%s/%s/%s_street.glb'%(out,sub,sub),nodes,'=../tex/'); json.dump(plan,open('%s/%s/%s_street.json'%(out,sub,sub),'w'),separators=(',',':'))
    # can anybody get out?
    WB={}; ALL=wood['wall']
    for w in ALL:
        for i in range(int((min(w[0],w[2])-3)//10),int((max(w[0],w[2])+3)//10)+1):
            for j in range(int((min(w[1],w[3])-3)//10),int((max(w[1],w[3])+3)//10)+1): WB.setdefault((i,j),[]).append(w)
    def hits(x,z):
        for w in WB.get((int(x//10),int(z//10)),()):
            dx,dz=w[2]-w[0],w[3]-w[1]; t=max(0,min(1,((x-w[0])*dx+(z-w[1])*dz)/(dx*dx+dz*dz+1e-9)))
            if math.hypot(x-w[0]-dx*t,z-w[1]-dz*t)<1.2: return True
        return False
    seen=set(start); Q=deque(seen); bad=[]
    while Q:
        a=Q.popleft()
        for d in((1,0),(-1,0),(0,1),(0,-1)):
            b=(a[0]+d[0],a[1]+d[1])
            if b in seen: continue
            seen.add(b)
            if hits(*b): continue
            if C.walk(*b)>2: (gate(*b)>0 and not ok(*b)) and bad.append(b); continue
            Q.append(b)
    lost=[q[4] for q in row if not any((round(q[0]+a),round(q[1]+b)) in seen for a in(-2,0,2) for b in(-2,0,2))]
    print('triangles',tri,'nodes',len(nodes),'walls',len(ALL),'solids',len(wood['solid']),'posts',len(wood['post']),'trees',len(trees),'lamps',len(lamps),'benches',len(benches),'bits',len(bits),'reached',len(seen),'ways out',bad[:10],'shops nobody can reach',lost,'docks',plan['dock'])
