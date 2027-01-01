"""The pieces every part of Cog Nation is laid out with: a place and its light, walls, tunnels, doors, pipes and rails. build.py and tape_row.py use it."""
import sys,os
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from steelwork import *
from machines import SIZE
import strongholds
OUT=sys.argv[1]; R=random.Random(11)
PIT_W,PIT_D=20.0,44.0
def smooth(a,b,x): t=max(0,min(1,(x-a)/(b-a))); return t*t*(3-2*t)
def yaw(dx,dz): return math.degrees(math.atan2(dx,dz))          # turns +Z to look this way
class Place:
    def __init__(s,name): s.name=name; s.lights=[]; s.chunks={}; s.plan=dict(wall=[],box=[],label=[],prop=[],lamp=[]); s.dark=.40
    def glow(s,p):
        r=g=b=s.dark
        for (x,y,z,c,k) in s.lights:
            d=((p[0]-x)**2+(p[1]-y)**2+(p[2]-z)**2)/330.0
            if d<16: w=k/(1+d)-k/17; r+=w*c[0]; g+=w*c[1]; b+=w*c[2]
        return min(r,1.12),min(g,1.10),min(b,1.06)
    def lit(s,p,col): g=s.glow(p); return tuple(min(255,col[i]*g[i]) for i in range(3))
    def ck(s,key): return s.chunks.setdefault(key,Mesh())
    def put(s,key,m,x):
        """adds a made thing where it stands, with the light that falls there"""
        o=Mesh()
        with o.at(x): o.merge(m)
        for g in o.parts.values(): g[1]=[tuple(int(v) for v in s.lit(p,c)) for p,c in zip(g[0],g[1])]
        s.ck(key).merge(o)
    def quad(s,key,P,col,mat,uv=None): s.ck(key).poly(P,[s.lit(p,col) for p in P],mat,uv=uv,flat=True)
    def sheet(s,key,a,b,y0,y1,col,mat,cell=6.0):
        """an upright wall from a to b (x,z), seen from its left when walking a to b turned round: front faces right of a->b"""
        L=math.hypot(b[0]-a[0],b[1]-a[1]); n=max(1,int(round(L/cell))); k=max(1,int(round((y1-y0)/cell))); t=TEX[mat]['tile']
        for i in range(n):
            for j in range(k):
                q=[(i,j),(i+1,j),(i+1,j+1),(i,j+1)]; P=[(a[0]+(b[0]-a[0])*u/n,y0+(y1-y0)*v/k,a[1]+(b[1]-a[1])*u/n) for u,v in q]
                s.quad(key,P,col,mat,[(L*u/n/t,-(y0+(y1-y0)*v/k)/t) for u,v in q])
    def deck(s,key,x0,x1,z0,z1,y,col,mat,up=True,cell=6.0):
        nx,nz=max(1,int((x1-x0)/cell)),max(1,int((z1-z0)/cell)); t=TEX[mat]['tile']
        for i in range(nx):
            for j in range(nz):
                X=[x0+(x1-x0)*v/nx for v in(i,i+1)]; Z=[z0+(z1-z0)*v/nz for v in(j,j+1)]; P=[(X[0],y,Z[1]),(X[1],y,Z[1]),(X[1],y,Z[0]),(X[0],y,Z[0])]; P=P if up else P[::-1]
                s.quad(key,P,col,mat,[(p[0]/t,p[2]/t) for p in P])
    def holed(s,key,x,w,h,col,mat,hole=(DOOR_W,DOOR_H),low=0.0):
        """a wall facing +Z of x with a doorway in the middle"""
        f=lambda u,y:x.p((u,y,0)); a,b=hole[0]/2,hole[1]
        for u0,u1,y0,y1 in((-w,-a,low,h),(a,w,low,h),(-a,a,b,h)):
            p,q=f(u0,0),f(u1,0); s.sheet(key,(p[0],p[2]),(q[0],q[2]),y0,y1,col,mat)
    def passage(s,key,x,w,h,deep=26.0):
        """the dark way on behind a pair of gates: walls, a roof and nothing at the end. x looks back at the street."""
        for a,b,c,d in(((-w/2,0,0),(-w/2,0,-deep),(-w/2,h,-deep),(-w/2,h,0)),((w/2,0,-deep),(w/2,0,0),(w/2,h,0),(w/2,h,-deep)),((-w/2,h,0),(-w/2,h,-deep),(w/2,h,-deep),(w/2,h,0)),((-w/2,.03,-deep),(-w/2,.03,0),(w/2,.03,0),(w/2,.03,-deep))): s.ck(key).poly([x.p(v) for v in(a,b,c,d)],[s.lit(x.p(a),(120,126,140)) if v[2]==0 else (10,9,12) for v in(a,b,c,d)],'rust'); 
        s.ck(key).poly([x.p(v) for v in((-w/2,0,-deep),(w/2,0,-deep),(w/2,h,-deep),(-w/2,h,-deep))],(8,7,10),'rust')
        for e in(-1,1): p,q=x.p((e*w/2,0,0)),x.p((e*w/2,0,-deep)); s.wall((p[0],p[2]),(q[0],q[2]))
    def wall(s,a,b,h=40.0): s.plan['wall'].append([round(v,2) for v in(a[0],a[1],b[0],b[1],h)])
    def box(s,x,y,z,w,h,d,turn=0.0): s.plan['box'].append([round(v,2) for v in(x,y,z,w,h,d,turn)])
    def label(s,text,at,turn,w,h,ink='amber'): s.plan['label'].append([text]+[round(v,2) for v in(at[0],at[1],at[2],turn,w,h)]+[ink])
    def spin(s,q,u,y,r,turn=1):
        """two wheels that turn against each other on the wall"""
        d=q[2]; k=-1 if u>0 else 1; a=yaw(-d[1]*k,d[0]*k); gap=r*1.62
        for along,up,rr,v in((0,y,r,turn),(gap,y+r*.35,r*.66,-turn/.66)): o=off(q,u); s.plan.setdefault('spin',[]).append([round(v_,2) for v_ in(o[0]+d[0]*along,up,o[1]+d[1]*along,a,rr,v*22)])
    def save(s,extra=()):
        for name,x,y,z,turn,*big in s.plan['prop']:
            if name=='cart':
                for k in(-1,1): m=Mesh(); glare(m,X(),.52); s.put('scowls',m,T(x,0,z)@RY(turn)@T(k*2.1,5.0,0)@RY(90*k))
        for name,x,y,z,turn,*big in s.plan['prop']:
            if name=='crates':                                  # every crate of theirs scowls at you
                for a,cx,cz in((-30,-5.35,1.15),(60,-1.8,.1)):
                    for h in(1.75,5.0,8.2): m=Mesh(); glare(m,X(),.5); s.put('scowls',m,T(x,0,z)@RY(turn)@T(cx,h,cz)@RY(a)@T(0,0,-.2))
        for name,x,y,z,turn,*big in s.plan['prop']: tall,_,_,w,d=SIZE[name]; k=.82; big or s.box(x,tall/2,z,w*k,tall,d*k,turn)
        nodes=[dict(name=k,mesh=m) for k,m in sorted(s.chunks.items())]+list(extra); n=write('%s/%s.glb'%(OUT,s.name),nodes,'=tex/')
        json.dump(s.plan,open('%s/%s.json'%(OUT,s.name),'w'),separators=(',',':')); print(s.name,'triangles',n,'pieces',len(nodes),'walls',len(s.plan['wall']),'boxes',len(s.plan['box']))
# --- a tunnel swept along a line --------------------------------------------------------------
class Line:
    """straights and quarter turns, as points with the way ahead"""
    def __init__(s,x,z,step=5.0): s.p=[]; s.x,s.z,s.d,s.step=x,z,(0.0,-1.0),step; s.add()
    def add(s): s.p.append((s.x,s.z,s.d))
    def go(s,L):
        n=int(round(L/s.step)); x,z=s.x,s.z
        for i in range(1,n+1): s.x,s.z=x+s.d[0]*L*i/n,z+s.d[1]*L*i/n; s.add()
        return s
    def turn(s,r,right=True):
        k=1 if right else -1; d=s.d; side=(-d[1]*k,d[0]*k); cx,cz=s.x+side[0]*r,s.z+side[1]*r; n=int(round(r*math.pi/2/s.step))
        for i in range(1,n+1): a=math.pi/2*i/n; s.x,s.z=cx-side[0]*r*math.cos(a)+d[0]*r*math.sin(a),cz-side[1]*r*math.cos(a)+d[1]*r*math.sin(a); s.d=(d[0]*math.cos(a)+side[0]*math.sin(a),d[1]*math.cos(a)+side[1]*math.sin(a)); s.add()
        return s
    def at(s,t):
        t=max(0,min(len(s.p)-1.001,t/s.step)); i=int(t); f=t-i; a,b=s.p[i],s.p[i+1]; d=unit((mix(a[2]+(0,),b[2]+(0,),f)[0],0,mix(a[2]+(0,),b[2]+(0,),f)[1])); return a[0]+(b[0]-a[0])*f,a[1]+(b[1]-a[1])*f,(d[0],d[2])
def off(q,u): x,z,d=q; return x-d[1]*u,z+d[0]*u                 # u to the right
def bump(a,b,c): return .5*math.sin(a*.21+c)+.3*math.sin(a*.47+b*.9)+.3*math.cos(b*1.7+a*.13)
def bore(P,line,wide,high,kind,calm,hole,seg=36):
    """kind(i): how much of the ring is steel, 0 to 1. calm(i,side): 1 where the wall must lie flat. hole(i,side): nothing below this height."""
    rings=[]
    def prof(i):
        w,h=wide(i),high(i); k=kind(i); up=min(15.0,h*.5); pts=[]
        for side in(-1,1):
            col=[]
            for j in range(4): y=up*j/3; col.append((side*(w+(0 if k>.5 else .8*math.sin(j))),y,side))
            for j in range(1,7):
                a=math.pi/2*j/6; e=.55 if k>.5 else 1.0
                col.append((side*w*max(0,math.cos(a))**e,up+(h-up)*math.sin(a)**e,side))
            pts.append(col)
        row=pts[0]+pts[1][::-1][1:]          # from the floor on the left, over the top, to the floor on the right
        o=[]
        for n,(u,y,side) in enumerate(row):
            amp=(1-k)*(1-calm(i,side) if y<20 else 1)*2.4*(0 if n in(0,len(row)-1) else 1); g=bump(i*5.0,n*.8,n); l=math.hypot(u,y-up) or 1
            if y>1: u+=u/l*g*amp*.6; y+=max(0,(y-up))/l*g*amp
            o.append((u,y,side))
        return o
    for i in range(len(line.p)): rings.append(prof(i))
    for i in range(len(line.p)-1):
        key='bore_%02d'%(i//10); a,b=rings[i],rings[i+1]; s0,s1=i*line.step,(i+1)*line.step; st=(kind(i)+kind(i+1))/2>.5; mat='steel' if st else 'rock'; t=TEX[mat]['tile']; run=[0.0]
        for n in range(1,len(a)): run.append(run[-1]+math.hypot(a[n][0]-a[n-1][0],a[n][1]-a[n-1][1]))
        W=lambda q,v:(lambda o:(o[0],v[1],o[1]))(off(q,v[0]))
        for n in range(len(a)-1):
            if (a[n][1]+a[n+1][1])/2<hole(i,a[n][2]): continue
            V=[W(line.p[i],a[n]),W(line.p[i+1],b[n]),W(line.p[i+1],b[n+1]),W(line.p[i],a[n+1])]; U=[(s0/t,-run[n]/t),(s1/t,-run[n]/t),(s1/t,-run[n+1]/t),(s0/t,-run[n+1]/t)]
            k=.96+.10*bump(s0,n,2); col=(214*k,222*k,234*k) if st else (236*k,214*k,196*k)
            P.quad(key,V,col,mat,U)
        fl='steel' if st else 'mud'; t=TEX[fl]['tile']; c=8
        for n in range(c):
            V=[]
            for q,u in((i,n),(i,n+1),(i+1,n+1),(i+1,n)): w=rings[q][-1][0]+1.2; o=off(line.p[q],-min(w,50.0)+2*min(w,50.0)*u/c); V.append((o[0],0,o[1]))
            g=[]
            for v in V:
                u=abs(n+.5-c/2)/(c/2); rut=1-.16*(1-min(1,abs(u*rings[i][-1][0]-7.5)/3)) if not st else 1; g.append(mul((240,222,202) if not st else (196,204,216),rut))
            P.ck('floor_%02d'%(i//10)).poly(V,[P.lit(v,k) for v,k in zip(V,g)],fl,flat=True,uv=[(v[0]/t,v[2]/t) for v in V])
        for s in(-1,1):                     # past the edge of the floor it is a long way down
            A,B=[max(abs(rings[q][-1][0])-1.0,0) for q in(i,i+1)]
            if max(A,B)<50.5: continue
            at=lambda q,u,y:(lambda o:(o[0],y,o[1]))(off(line.p[q],s*u)); A,B=max(A,50.0),max(B,50.0); face=lambda V:V if s>0 else V[::-1]; U=[(s0/18,0),(s1/18,0),(s1/18,1.6),(s0/18,1.6)]
            for y0,y1 in((0,-PITCH),):
                for u0,u1,f in((50.0,50.0,1),(A+1.6,B+1.6,-1)): V=[at(i,u0,y0),at(i+1,u1,y0),at(i+1,u1,y1),at(i,u0,y1)]; V,uv=(V,U) if f*s<0 else (V[::-1],U[::-1]); P.quad('pit_%02d'%(i//10),V,(236,206,190),'rock',uv)
            V=[at(i,50.0,-PITCH+3),at(i,A+2,-PITCH+3),at(i+1,B+2,-PITCH+3),at(i+1,50.0,-PITCH+3)]; V=face(V); P.ck('molten_pool').poly(V,[WHITE]*4,'molten',flat=True,uv=[(v[0]/34,v[2]/34) for v in V])
    return rings
PITCH=13.0
def lamp_(P,x,y,z,top,col,k,cool=False):
    P.lights.append((x,y,z,col,k)); P.plan['lamp'].append([round(v,1) for v in(x,y,z)]+[int(cool)])
def hang_lamps(P):
    for x,y,z,cool in P.plan['lamp']:
        m=Mesh(); m.cyl((0,.9,0),(0,96 if y>38 else 30,0),.10,INK,n=5,cap=False); m.lathe([(2.1,-.5),(1.9,.1),(.7,.9),(0,1.1)],DARK,14); m.lathe([(2.1,-.5),(1.2,-.25),(0,-.2)][::-1],hexc('fff3c4'),14); [m.box((2.2*math.cos(a),-.35,2.2*math.sin(a)),(.55,.5,.55),BRASS) for a in(math.pi*j/5 for j in range(10))]; m.ball((0,-.8,0),(.8,1.0,.8),hexc('d8fff0') if cool else hexc('fff0b0'),12,8)
        o=Mesh()
        with o.at(T(x,y,z)): o.merge(m)
        P.ck('lamps').merge(o)
# --- pieces -----------------------------------------------------------------------------------
def beam(m,a,b,r,col=WOOD,mat='planks'): m.cyl(a,b,r,col,n=6,mat=mat)
def timber(P,q,w,h):
    """a frame that holds the roof up"""
    x,z,d=q; m=Mesh(); w-=1.6; u=h*.60
    for s in(-1,1):
        for k in(-.9,.9): m.box((s*w,u/2,k),(2.0,u,.45),IRON)
        m.box((s*w,u/2,0),(.6,u,1.5),DARK); m.box((s*w,.6,0),(3.4,1.2,3.4),DARK); m.cyl((s*w,u-.6,0),(s*w*.52,h-3.0,0),.95,IRON,n=8); gear(m,(s*w,u-.4,.7),1.9,BRASS); gear(m,(s*w,u-.4,-1.5),1.9,BRASS)
        [m.ball((s*w,y,k),.26,BRASS,7,4) for y in(3,7,11) for k in(-1.15,1.15)]
    m.box((0,h-2.9,0),(w*1.12,2.0,2.0),IRON); m.box((0,h-2.9,0),(w*1.12,1.0,2.3),DARK)
    for k in(1,-1): glare(m,T(0,h-3.4,0)@RY(0 if k>0 else 180),1.0)
    P.put('timber',m,T(x,0,z)@RY(yaw(*d)))
    for s in(-1,1): o=off(q,s*w); P.box(o[0],6,o[1],2.4,12,2.4,yaw(*d))
def steelrib(P,q,w,h):
    x,z,d=q; m=Mesh(); w-=.8
    for s in(-1,1): m.box((s*w,h*.35,0),(1.4,h*.70,2.4),IRON); m.cyl((s*w,h*.70,0),(s*w*.72,h*.93,0),.9,IRON,n=8); [m.ball((s*(w-.7),y,k),.28,BRASS,8,5) for y in(3,9,15) for k in(-.7,.7)]
    m.box((0,h*.955,0),(w*1.5,1.3,2.4),IRON); P.put('timber',m,T(x,0,z)@RY(yaw(*d)))
def pipe(P,pts,r,col,key='pipes',flange=14.0):
    m=Mesh(); m.tube(pts,r,col,10)
    for a,b in zip(pts,pts[1:]):
        L=math.sqrt(sum((b[i]-a[i])**2 for i in range(3))); n=int(L//flange)
        for i in range(n+1):
            t=(i+.5)/(n+1); c=mix(a,b,t); d=unit(sub(b,a)); m.cyl(sub(c,sc(d,.35)),add(c,sc(d,.35)),r*1.32,mul(col,.82),n=10)
    P.put(key,m,X())
def frame(m,w,h,col,z=0.0,t=2.4,deep=3.0):
    for s in(-1,1): m.box((s*(w+t)/2,(h+t)/2,z),(t,h+t,deep),col)
    m.box((0,h+t/2,z),(w,t,deep),col)
    for s in(-1,1):
        for k in range(5): m.ball((s*(w+t)/2,1.4+k*(h-.6)/4,z+deep/2),.34,BRASS,8,5)
JACKETS=[hexc(c) for c in('8e3b46','3f7a58','44659c','8a5f3c','c9763a')]        # Sellbot, Cashbot, Lawbot, Bossbot, Protobot
def leaf_(w,h,side,coat=hexc('5b6478')):
    """half of a Cog door, which is a Cog's suit: lapels, a shirt and half a red tie. Its origin is the middle of the foot of the doorway."""
    m=Mesh(); k=w/12.0; q=lambda *p:[(side*a*k,h*b) for a,b in p]; m.box((side*w/4,h/2,0),(w/2,h,.9),coat)
    plate(m,q((0,.33),(2.6,.78),(0,.78)),.45,.60,hexc('f4ecd8')); plate(m,q((2.2,.80),(4.5,.80),(4.1,.60),(.05,.30)),.45,.85,mul(coat,.72))
    plate(m,q((0,.78),(.8,.78),(.5,.70),(0,.70)),.6,.92,hexc('e04434')); plate(m,q((0,.70),(.42,.70),(.95,.47),(0,.40)),.6,.86,hexc('c8362c'))
    for y in(.24,.14): m.ball((side*.9*k,h*y,.5),(.34*k,.34*k,.3),BRASS,10,6)
    m.box((side*3.9*k,h*.46,.5),(1.7*k,h*.035,.3),mul(coat,.6)); m.box((side*w*.25,h*.02,.5),(w/2-.3,h*.04,.3),DARK)
    return m
def cogdoor(P,q,side,w,title,wide=12.0,tall=12.6,leaves=True):
    """a shut door in the wall, with its name over it. Returns where its foot is and the way it looks."""
    u=side*(w-.6); x,z=off(q,u); d=q[2]; out=(d[1]*side,-d[0]*side); ang=yaw(*out); A=T(x,0,z)@RY(ang); m=Mesh(); frame(m,wide,tall,IRON)
    m.box((0,tall+4.6,-.2),(wide+4,4.0,2.0),DARK); m.box((0,tall+4.6,.85),(wide+3,3.1,.3),INK); gear(m,(-(wide/2+3.0),tall+4.6,.2),2.0,BRASS); gear(m,(wide/2+3.0,tall+4.6,.2),2.0,BRASS)
    if leaves:
        P.doors=getattr(P,'doors',0)+1; [m.merge(leaf_(wide,tall,s,JACKETS[P.doors%5])) for s in(-1,1)]; glare(m,T(0,tall*.855,.35),.74)     # a Cog in a suit, as a door
        P.box(x,8,z,wide+5,16,3.0,ang)
    else:
        for s in(-1,1): p=A.p((s*(wide/2+1.2),0,0)); P.box(p[0],8,p[2],2.8,16,3.4,ang); m.box((s*(wide/2+3.9),7.6,0),(4.4,15.2,2.3),DARK)
    P.put('doors',m,A); p=A.p((0,tall+4.6,1.12)); P.label(title,p,ang,wide+1.6,2.0); return A
def rocks(P,q,u,n,size,seed):
    k=random.Random(seed); m=Mesh(); x,z=off(q,u)
    for i in range(n):
        a=k.uniform(0,6.28); r=k.uniform(0,size*1.1); s=size*k.uniform(.35,.8); m.ball((r*math.cos(a),s*.35,r*math.sin(a)),(s,s*.72,s*k.uniform(.7,1)),mix(hexc('b9906a'),hexc('a79a90'),k.random()),8,5)
    P.put('rocks',m,T(x,0,z)); P.box(x,2,z,size*2.2,4,size*2.2)
def puddle(P,q,u,r,seed):
    k=random.Random(seed); x,z=off(q,u); n=18; e=[r*k.uniform(.75,1.1) for _ in range(n)]
    for rr,y,c in((1.0,.13,(58,54,74)),(.86,.16,(88,84,122))): P.quad('puddles',[(x+e[i]*rr*math.sin(2*math.pi*i/n),y,z+e[i]*rr*.7*math.cos(2*math.pi*i/n)) for i in range(n)],c,'plain')
def rails(P,line,a,b,u):
    m=Mesh(); n=int((b-a)/3.0)
    for i in range(n+1):
        q=line.at(a+(b-a)*i/n); o=off(q,u)
        with m.at(T(o[0],0,o[1])@RY(yaw(*q[2]))): m.box((0,.16,0),(6.2,.32,1.0),DARK)
    for s in(-2,2):
        for i in range(n):
            p,r=off(line.at(a+(b-a)*i/n),u+s),off(line.at(a+(b-a)*(i+1)/n),u+s); m.cyl((p[0],.48,p[1]),(r[0],.48,r[1]),.17,IRON,n=5,cap=False)
    P.put('rails',m,X())
# --- the shaft ----------------------------------------------------------------------------------
ROOTS=hexc('8a5d3a')
def shaft(P,x,y0,y1,room_h,layer):
    """four walls round the pit behind a doorway. x: the foot of the doorway, whose front looks into the room along +Z. layer(y): (picture, tint)."""
    W,D=PIT_W,PIT_D; f=lambda u,v:(lambda p:(p[0],p[2]))(x.p((u,0,-v))); Y=[y0+(y1-y0)*i/int(round((y1-y0)/6.0)) for i in range(int(round((y1-y0)/6.0))+1)]
    for a,b in zip(Y,Y[1:]):
        mat,c=layer((a+b)/2); key='shaft_%02d'%int((a+400)//40)
        for p,q in((f(-W,D),f(W,D))[::1],(f(W,D),f(W,0)),(f(-W,0),f(-W,D))): P.sheet(key,p,q,a,b,c,mat)
        if b<=.01 or a>=room_h-.01: P.sheet(key,f(W,0),f(-W,0),a,b,c,mat)
        else:
            for u0,u1 in((W,DOOR_W/2),(-DOOR_W/2,-W)): P.sheet(key,f(u0,0),f(u1,0),a,b,c,mat)
            if a>=DOOR_H-.01: P.sheet(key,f(DOOR_W/2,0),f(-DOOR_W/2,0),a,b,c,mat)
    return f
