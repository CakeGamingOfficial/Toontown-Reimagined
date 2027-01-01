"""Lays out the first part of Cog Nation: the dug-out room under the cabin, the deep shaft, its car, and Pipeline Pass.
python build.py "<assets/cog_nation>"     Panda's Python will do. Run textures.py first.
Godot's axes: X across, Y up, -Z ahead. Every floor is flat at 0."""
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
# ================================ the dug-out room
D=Place('dig_room'); D.dark=.46; line=Line(0,52).go(84); AT=T(0,0,-32.0); H1=37.0
wide=lambda i:30.0-9*smooth(12,17,i)*0-10*(1-smooth(0,5,i))-6*smooth(11,16,i); high=lambda i:H1-15*(1-smooth(0,6,i))
for x,y,z in((-9,16,33),(11,20,8),(-10,20,-12)): lamp_(D,x,y,z,0,(1.0,.82,.58),1.05)
D.lights+= [(0,20,-20,(1.0,.72,.50),.8),(-14,23,-26,(1.0,.34,.26),.5),(14,23,-26,(1.0,.34,.26),.5)]
bore(D,line,wide,high,lambda i:0,lambda i,s:0,lambda i,s:-1); end=lambda i:(line.p[i][1])
D.holed('caps',AT,40,46,(226,204,186),'rock')
with_=T(0,0,52)@RY(180); D.holed('caps',with_,36,34,(226,204,186),'rock',(17.0,13.5))
for i in range(0,len(line.p)-1,2):
    j=min(i+2,len(line.p)-1)
    for s in(-1,1): D.wall(off(line.p[i],s*(wide(i)-3.0)),off(line.p[j],s*(wide(j)-3.0)))
for s in(-1,1): D.wall((s*8,-32),(s*40,-32)); D.wall((s*8.5,52),(s*40,52))
landing(D,AT); D.box(-DOOR_W/2-2.5,10,-31,5.6,20,7); D.box(DOOR_W/2+2.5,10,-31,5.6,20,7); D.box(15.6,3,-25.4,3,6,3,-22); D.label('GOING DOWN',(0,DOOR_H+5.0,-30.55),0,17.5,2.5)
DEEP=-430.0
def dirt(y):
    if y>-62: return 'rock',mix((240,216,190),(206,176,150),min(1,max(0,-y/62)))
    if y>-122: return 'rock',(198,170,160)
    if y>-180: return 'rock',(176,168,178)
    return ('rust',(236,236,240)) if y>-300 else ('iron4',(255,255,255))
keep,D.dark=D.dark,.80; f=shaft(D,AT,DEEP,48,48,dirt)
D.deck('shaft_end',-PIT_W,PIT_W,-32-PIT_D,-32,DEEP,(150,160,176),'steel'); D.deck('shaft_top',-PIT_W,PIT_W,-32-PIT_D,-32,48,(120,96,80),'rock',False)
wall_z=lambda v:-32-v; q=random.Random(5)
for i in range(13):                     # roots, and the things that got lost up there
    y=-6-i*4.4; s=q.choice((-1,1)); m=Mesh(); a=q.uniform(-16,16); m.tube([(a,y+5,0),(a+q.uniform(-2,2),y+1,1.5),(a+q.uniform(-4,4),y-3,2.4),(a+q.uniform(-5,5),y-8,1.0)],[.9,.7,.5,.15],ROOTS,7)
    D.put('roots',m,T(0,0,-32.0)@RY(180) if i%3 else T(s*PIT_W,0,wall_z(22))@RY(-90*s))
for i,(y,a) in enumerate(((-70,-12),(-84,11),(-97,-9),(-110,13))):
    m=Mesh()
    if i==0: m.cyl((0,0,0),(4.5,1.4,.6),.45,hexc('f3ead2'),n=8); [m.ball(p,.8,hexc('f3ead2'),8,5) for p in((-.2,.5,0),(-.2,-.5,0),(4.7,1.9,.6),(4.7,.9,.6))]
    elif i==1: gear(m,(0,0,0),3.0,RUST)
    elif i==2: m.lathe([(1.8,0),(2.6,.9),(2.7,1.0),(2.4,.9),(0,.3)],hexc('c9d2dc'),16)
    else: m.ball((0,0,0),(1.6,1.6,1.0),hexc('e2543f'),12,8); m.ball((0,0,.9),.5,hexc('fbf3e0'),8,5)
    D.put('lost',m,T(0,0,-32.0)@RY(180)@T(-a,y,.4))
for i in range(11):
    y=-118-i*6.5; r=(1.5,.9,1.2)[i%3]; c=(IRON,RUST,BRASS)[i%3]; z=-33.6 if i%2 else -35.0; pipe(D,[(-21,y,z),(21,y+(3 if i%4==0 else 0),z)],r,c)
for s in(-1,1): pipe(D,[(s*17.6,-120,-35),(s*17.6,DEEP,-35)],1.5,IRON)
m=Mesh()
for i in range(24):
    y=-190-i*10
    if i%3==1: glare(m,T(0,y+2,-.6),1.3)
    for s in(-1,1): m.box((s*11,y,0),(6,1.3,.5),hexc('e9fff4')); m.box((s*11,y,-.1),(7,2.2,.5),DARK)
D.put('strips',m,T(0,0,-32.2)@RY(180)); D.dark=keep
for s,z in((-1,20),(1,14)): rocks(D,(0,z,(0,-1)),s*23,7,3.4,z)
for i,y in enumerate(range(-214,-420,-34)):        # the wheels that the whole place hangs from
    for s in(-1,1): D.plan.setdefault('spin',[]).append([s*13.4,y+s*6,-33.0,180.0,6.6,s*(30+i*9)])
for y in(-250,-318,-386): m=Mesh(); glare(m,X(),2.2); D.put('shaft_heads',m,T(-PIT_W+.5,y,-54)@RY(90)); m=Mesh(); glare(m,X(),2.2); D.put('shaft_heads',m,T(PIT_W-.5,y-17,-54)@RY(-90))
rails(D,line,16,80,-15)
def poster(P,x,z,turn,text,y=8.0):
    m=Mesh(); m.box((0,0,0),(8.4,10.4,.5),DARK); m.box((0,0,.3),(7.6,9.6,.1),hexc('d8c48c')); m.box((0,-3.1,.37),(7.6,3.4,.08),hexc('b5302a')); glare(m,T(0,1.6,-.9),1.0)
    A=T(x,y,z)@RY(turn); P.put('posters',m,A); P.label(text,A.p((0,-3.1,.5)),turn,7.0,2.6,'cream')
for name,u,z,turn in(('cart',-15,8,0),('crates',19,-8,-30),('worklamp',14,-22,-150),('pump',-17,-23,30),('rubble',19,30,0)): D.plan['prop'].append([name,u,0,z,turn])
poster(D,26.6,4,-90,'DIG FASTER\nOR BE RECALLED'); poster(D,-26.6,-3,90,'DIRT IS\nAN ASSET')
D.spin(line.at(28),-26.4,15,4.6); D.spin(line.at(24),26.4,16,4.0)
def crib(P,a,b,rows,r,key,seed=0):
    """logs laid on each other to hold the dirt back, as the cabin's walls are"""
    m=Mesh()
    for k in range(rows):
        e=.9+.5*((k+seed)%2); d=unit((b[0]-a[0],0,b[1]-a[1])); y=r+k*r*1.92; c=mul(LOG,1.0-.10*((k*7+seed)%3)/2); m.log((a[0]-d[0]*e,y,a[1]-d[2]*e),(b[0]+d[0]*e,y,b[1]+d[2]*e),r,c)
    P.put(key,m,X())
def logframe(P,q,w,h):
    """two thick posts and a beam, and the Cogs' steel bolted over them"""
    x,z,d=q; m=Mesh(); w-=3.4; u=h*.66
    for s in(-1,1):
        m.log((s*w,-.3,0),(s*w*.985,u+1.6,0),1.9,LOGD,LOGE,13); m.log((s*w*.98,u*.56,0),(s*w*.50,u+2.0,0),1.05,LOGD,LOGE,10)
        for y in(1.4,u*.56,u-1.2): m.cyl((s*w*.995,y-.75,0),(s*w*.995,y+.75,0),2.12,hexc('8490a2'),n=13,mat='metal'); m.bolts([(s*w*.995+e,y,2.0) for e in(-.8,.8)],.3,BRASS)
        m.box((s*w,.4,0),(5.4,.9,5.4),DARK); gear(m,(s*w*.98,u+1.6,1.7),2.2,BRASS,10,.8); gear(m,(s*w*.98,u+1.6,-2.4),2.2,BRASS,10,.8)
    m.log((-w*1.12,u+3.2,0),(w*1.12,u+3.2,0),1.9,mul(LOGD,1.08),LOGE,13)
    for e in(-.55,.55): m.cyl((e*w-1,u+3.2,0),(e*w+1,u+3.2,0),2.12,hexc('8490a2'),n=13)
    m.sheets((0,u+3.2,0),(8.2,5.4,4.4),WHITE,'bolt',2.7); [glare(m,T(0,u+3.3,0)@RY(a)@T(0,0,1.7),1.02) for a in(0,180)]
    P.put('logframe',m,T(x,0,z)@RY(yaw(*d)))
    for s in(-1,1): o=off(q,s*w); P.box(o[0],8,o[1],4.4,16,4.4,yaw(*d))
for n,(i,j) in enumerate(((0,4),(4,9),(9,13),(13,16))):
    for s in(-1,1): crib(D,off(line.p[i],s*(wide(i)-1.5)),off(line.p[j],s*(wide(j)-1.5)),5 if n<2 else 4,1.3,'crib_%d'%n,n+(s>0))
for i in(4,9,13): logframe(D,line.p[i],wide(i),high(i))
for s in(-1,1): crib(D,(s*9.4,51.0),(s*19,51.0),6,1.3,'crib_9',s>0)
# round the lift the dirt is already behind steel
m=Mesh()
for s in(-1,1):
    for n,(u,y,w,h,z) in enumerate(((16,4,9,8,.5),(16.5,12,8,8,.35),(25,4.5,9,9,.4),(25,13.5,9,9,.55),(15.5,20.5,9,9,.3),(24,22.5,9,9,.45),(8.5,31,9,9,.3),(18,30.5,10,10,.5))): m.sheets((s*u,y,z+.3),(w,h,.7),(250,250,252) if n%3 else (232,236,246),('rust','iron4','rust','grey')[(n+(s>0))%4],max(w,h)); 
    m.brace(T(s*20.4,0,1.3),4.6,17,WHITE,False); m.brace(T(s*20.4,17,1.3),4.6,17,WHITE,False)
D.put('plates',m,AT)
m=Mesh()                                  # a boardwalk leads to it, and ends at a steel floor
for i in range(23):
    z=50.0-i*2.7; w=6.3+.5*((i*5)%3); m.box((.3*((i*7)%3-1),.10,z),(w*2,.34,2.45),mul((214,150,92),1-.09*((i*3)%4)),'board')
for s in(-1,1): m.log((s*5.4,.02,51),(s*5.4,.02,-11.5),.35,LOGD,n=6)
D.put('walk',m,X()); D.deck('apron',-20,20,-30.8,-12.5,.10,(240,240,246),'iron4',cell=4.0); m=Mesh(); stripes(m,-20,20,-13.6,-12.2,.14,18); D.put('apron',m,X())
# pipes and a fat cable come down the walls to feed it
pipe(D,[(-22.5,26,48),(-25.5,26,20),(-25,26,-10),(-17,27,-29.5),(-17,40,-30.5)],1.5,hexc('b0663a'),'pipes',9); pipe(D,[(22,23,48),(25,23,20),(24.5,23,-10),(20.5,24,-29)],1.1,hexc('93a0b2'),'pipes',9); pipe(D,[(22,26,48),(25,26,20),(24.5,26,-10),(20.5,31,-29)],.7,BRASS,'pipes',9)
hang_lamps(D); D.save()
# ================================ the lift and its bars
c=Place('shaft_car'); c.dark=1.0; c.put('Car',car(),X()); c.save()
g=write(OUT+'/shaft_gate.glb',bars(),'=tex/')
w_=Mesh(); gear(w_,(0,0,0),1.0/1.05,BRASS,12,.22); write(OUT+'/wheel.glb',[dict(name='Wheel',mesh=w_)],'=tex/')
write(OUT+'/hide_door.glb',[dict(name=n,mesh=leaf_(12,12.6,s)) for s,n in((-1,'LeafL'),(1,'LeafR'))],'=tex/')
# ================================ Pipeline Pass
P=Place('pipeline_pass'); line=Line(0,40).go(140).turn(60).go(260).turn(60,False).go(140); N=len(line.p); LONG=(N-1)*5.0
S_CAVE=140+math.pi*30+150; near=lambda i:abs(i*5-S_CAVE)
S_CAVE=min(range(N),key=lambda i:math.hypot(line.p[i][0]-210,line.p[i][1]+160))*5.0; S_STEEL=min(range(N),key=lambda i:math.hypot(line.p[i][0]-320,line.p[i][1]+160))*5.0; S_HIDE=min(range(N),key=lambda i:math.hypot(line.p[i][0]-105,line.p[i][1]+160))*5.0
cave=lambda i:1-smooth(42,60,near(i)); wide=lambda i:34.0+66*cave(i); steel=lambda i:1.0 if i*5>=S_STEEL+5 else 0.0
high=lambda i:56.0+84*cave(i)
DOORS=[(28,-1,'SHOVEL READY LOANS'),(92,-1,'PIPE DREAMS DEPT.'),(S_HIDE,1,'UNDERGROUND ASSETS'),(S_STEEL+22,-1,'SLUSH FUND'),(LONG-112,1,'DRAIN & GAIN'),(LONG-62,-1,'TUNNEL VISION')]
DOORS=[(round(s/5)*5.0,k,t) for s,k,t in DOORS]; HIDE=(S_HIDE,-1,'BROOM CLOSET')
# the Cog Strongholds: where, which side, the block in deep_offices.gd, the department and the name
DEEP_=[(50,1,2,'c','BORING MEETINGS'),(110,1,5,'m','DEEP POCKETS'),(S_STEEL+25,1,8,'p','TEST TUBES'),(LONG-110,-1,11,'l','THE HOLE TRUTH'),(LONG-60,1,14,'s','PRESSURE SALES')]; DEEP_=[(round(s/5)*5.0,k,b,d,t) for s,k,b,d,t in DEEP_]; DEEP_U=21.0
calm=lambda i,s:max([1-smooth(9,18,abs(i*5-a)) for a,k,_ in DOORS+[HIDE] if k==s]+[1-smooth(22,32,abs(i*5-a)) for a,k,*_ in DEEP_ if k==s]+[0])
for n,s in enumerate(range(18,int(LONG),36)):
    x,z,d=line.at(s); i=s/5.0; k=s>S_STEEL; w=cave(i); o=off((x,z,d),(7 if n%2 else -7)*(1+w*2)); lamp_(P,o[0],26+14*w,o[1],0,(.72,.95,.90) if k else (1.0,.80,.50),.92+.35*w,k)
for u,v in((-40,-30),(40,-28),(-38,32),(40,34)): lamp_(P,210+u,42,-160+v,0,(1.0,.80,.50),1.1)
for u in(-46,-16,16,46):
    for v in(-74,74): P.lights+= [(210+u,-38,-160+v,(1.0,.46,.16),1.5),(210+u,26,-160+v*1.16,(1.0,.62,.34),1.0),(210+u,76,-160+v*.9,(.92,.58,.52),1.0)]
P.lights.append((210,98,-160,(.86,.60,.60),1.2))
bore(P,line,wide,high,steel,calm,lambda i,s:14.0 if s==-1 and abs((i+.5)*5-S_HIDE)<7.6 else -1)
START=T(0,0,40)@RY(180); P.holed('caps',START,50,66,(226,204,186),'rock'); fin=line.p[-1]; P.sheet('caps',(fin[0]-46,fin[1]),(fin[0]+46,fin[1]),0,66,(206,214,228),'steel')
for s in(20,75,135,160,195,235,S_CAVE+78): i=int(round(s/5)); timber(P,line.p[i],wide(i),high(i))
for s in range(int(S_STEEL+45),int(LONG)-5,35): i=int(round(s/5)); all(abs(i*5-a)>11 for a,_,_ in DOORS) and all(abs(i*5-a)>20 for a,*_ in DEEP_) and steelrib(P,line.p[i],wide(i),high(i))
for i in range(0,N-1,2):
    j=min(i+2,N-1)
    for s in(-1,1):
        a,b=off(line.p[i],s*min(wide(i)-1.4,48.6)),off(line.p[j],s*min(wide(j)-1.4,48.6))
        if s==-1 and abs((i+1)*5-S_HIDE)<9: continue
        P.wall(a,b)
hi=int(S_HIDE/5)
for a,b in((hi-3,hi-1.6),(hi+1.6,hi+3)): P.wall(off(line.at(a*5),-32.6),off(line.at(b*5),-32.6))
for s in(-1,1): P.wall((s*8,40),(s*44,40))
P.wall((fin[0]-40,fin[1]+1),(fin[0]+40,fin[1]+1))
for s,k,t in DOORS: cogdoor(P,line.at(s),k,wide(s/5),t)
for s,k,b,dept,t in DEEP_:                # the tower, its name, what stops a Toon, and the red light it throws on the road
    q=line.at(s); x,z=off(q,k*DEEP_U); ang=yaw(q[2][1]*k,-q[2][0]*k); A=T(x,0,z)@RY(ang)
    for u,y,v in((0,9,9),(0,27,8)): p=A.p((u,y,v)); P.lights.append((p[0],p[1],p[2],(1.0,.62,.46),.75))
    m=strongholds.tower(strongholds.COATS[dept]); m.merge(strongholds.nameboard()); P.put('deep_%d'%b,m,A); p=A.p((0,0,-6.4)); P.box(p[0],12,p[2],33.5,24,13.2,ang); p=A.p((0,18.9,2.2)); P.label(t,p,ang,18.6,2.3)
    P.plan.setdefault('deep',[]).append([b]+[round(v,2) for v in(x,0,z,ang)])
A=cogdoor(P,line.at(HIDE[0]),-1,wide(HIDE[0]/5),HIDE[2],leaves=False); P.plan['hide']=[round(v,2) for v in A.p((0,0,0))]
HX,HZ=A.p((0,0,0))[0],A.p((0,0,0))[2]
# the room behind the broom closet
P.lights+= [(HX-9,13,HZ-14,(1,.86,.62),1.0),(HX+9,13,HZ-14,(1,.86,.62),1.0)]; rw,rd,rh=20.0,30.0,17.0
B=T(HX,0,HZ-2.0)
P.deck('hide',HX-rw,HX+rw,HZ-2-rd,HZ-1.0,.04,(246,226,196),'planks'); P.deck('hide',HX-rw,HX+rw,HZ-2-rd,HZ-2,rh,(190,150,120),'rock',False)
for a,b in(((HX-rw,HZ-2),(HX-rw,HZ-2-rd)),((HX-rw,HZ-2-rd),(HX+rw,HZ-2-rd)),((HX+rw,HZ-2-rd),(HX+rw,HZ-2))): P.sheet('hide',b if 0 else a,a if 0 else b,0,rh,(246,222,190),'planks'); P.wall(a,b,20)
P.holed('hide',B@RY(180),rw,rh,(246,222,190),'planks',(12.0,12.6))
for s in(-1,1): P.wall((HX+s*7.4,HZ-2.4),(HX+s*rw,HZ-2.4),20); P.box(HX+s*7.0,8,HZ-1.6,2,16,3.4); P.plan['lamp'].append([round(HX+s*9,1),13.2,round(HZ-14,1),0])
landing(P,START); P.box(-DOOR_W/2-2.5,10,39,5.6,20,7); P.box(DOOR_W/2+2.5,10,39,5.6,20,7); P.box(-15.6,3,33.4,3,6,3,22); P.label('GOING UP',(0,DOOR_H+5.0,38.55),180,17.5,2.5)
f=None; P.dark,keep=.80,P.dark
shaft(P,START,0,126,66,lambda y:('rust',(240,240,246)) if y<78 else ('rock',(176,168,178)))
P.deck('shaft_end',-PIT_W,PIT_W,40,40+PIT_D,-.06,(170,180,196),'steel'); P.deck('shaft_top',-PIT_W,PIT_W,40,40+PIT_D,126,(70,64,70),'rock',False)
for i in range(7): pipe(P,[(-21,50+i*9,41.6),(21,50+i*9,41.6)],(1.4,.9)[i%2],(IRON,RUST,BRASS)[i%3])
P.dark=keep
# pipes run the whole way along both walls, high up
for side,y,r,c,a,b in((1,20.5,1.5,IRON,6,S_CAVE-74),(1,24.0,.9,BRASS,6,S_CAVE-74),(-1,22,1.2,RUST,6,S_CAVE-74),(1,22,1.7,IRON,S_STEEL+8,LONG-3),(1,26,1.0,RUST,S_STEEL+8,LONG-3),(-1,22,1.3,BRASS,S_STEEL+8,LONG-3),(-1,26,1.7,IRON,S_STEEL+8,LONG-3)):
    n=max(2,int((b-a)/12)); pts=[]
    for i in range(n+1): s=a+(b-a)*i/n; o=off(line.at(s),side*(wide(s/5)*(.93 if y<23 else .85)-r)); pts.append((o[0],y,o[1]))
    pipe(P,pts,r,c,'pipes',99)
rails(P,line,10,S_CAVE-20,-17); 
for s,u,r in((64,6,5),(150,-5,6),(205,7,5),(S_CAVE-50,-9,7),(S_CAVE+10,12,8),(S_CAVE+60,4,5)): puddle(P,line.at(s),u,r,int(s))
for s,u,k in((12,20,2.6),(76,25,2.6),(178,-20,2.8),(S_CAVE+24,38,3.6),(S_CAVE+34,-38,3.8)): rocks(P,line.at(s),u,7,k,int(s))
# the way on is shut
m=Mesh(); frame(m,24,20,IRON,0,3.2,4.0); [m.merge(leaf_(24,20,s,hexc('3a4050'))) for s in(-1,1)]; m.box((0,26.4,0),(30,5.0,2.4),DARK); m.box((0,26.4,1.3),(29,4.0,.3),INK)
for s in(-1,1): gear(m,(s*17,26.4,.4),3.4,BRASS,12,1.0)
for a in(24,-24):
    with m.at(T(0,9,1.9)@RZ(a)): m.box((0,0,0),(27,2.4,.5),hexc('d2483a')); [m.box((x,0,.28),(1.8,2.4,.1),hexc('fbf3e0')) for x in range(-12,13,4)]
m.box((0,9,2.6),(13,5.0,.5),hexc('fbf3e0')); glare(m,T(0,32.6,-.4),1.9); P.put('fin',m,T(fin[0],0,fin[1]+.4)@S(1.35)); P.box(fin[0],14,fin[1]+1,44,28,6)
P.label('RED TAPE ROW',(fin[0],26.4*1.35,fin[1]+.55+1.45*1.35),0,36,3.7); P.label('CLOSED UNTIL\nFORM 27-B IS FILED',(fin[0],9*1.35,fin[1]+.55+2.85*1.35),0,15.6,5.2,'red')
for s_,k,t in((84,1,'NO SMILING\nPAST THIS POINT'),(112,-1,'TOONS ARE\nA LIABILITY'),(S_HIDE+18,1,'WORK IS\nITS OWN WORK'),(LONG-136,1,'THE CHAIRMAN\nIS WATCHING'),(LONG-86,-1,'LUNCH IS\nTHEFT')):
    i=int(round(s_/5)); q=line.p[i]; o=off(q,k*(wide(i)-1.5)); poster(P,o[0],o[1],yaw(q[2][1]*k,-q[2][0]*k),t,9.0)
def pp(name,s,u,turn=0.0): q=line.at(s); o=off(q,u); P.plan['prop'].append([name,round(o[0],2),0,round(o[1],2),round(yaw(*q[2])+turn,1)])
P.plan['prop'].append(['borer',188.0,16,-252.0,14.0,1.9]); m=Mesh()                       # it has just come through the wall
for x in(-20,20):
    for z in(6,30): m.cyl((x,-PITCH,z),(x,17,z),1.3,IRON,n=8); gear(m,(x,10,z+1.2),3.0,BRASS,10,1.0)
for z in(6,30): m.box((0,15.2,z),(50,2.2,3.4),IRON)
for x in(-20,20): m.box((x,16.2,18),(3.4,1.6,34),DARK)
P.put('scaffold',m,T(188,0,-252)@RY(14))
for i in range(12): a=random.Random(i); b=Mesh(); b.ball((0,0,0),(7+a.random()*6,6+a.random()*5,7),mix(hexc('b9906a'),hexc('8f7a6c'),a.random()),9,6); P.put('burst',b,T(188+(34+a.random()*8)*math.cos(i*.5236),46+(36+a.random()*6)*math.sin(i*.5236),-252-4))
for a in(('cart',44,-17),('cart',132,-17,180),('cart',S_CAVE-34,-17),('worklamp',25,20,-120),('pump',138,19,-90),('pipes',S_HIDE-38,20,-90),('worklamp',S_CAVE-36,34,-130),('crates',S_CAVE+44,-28,90),('crates',S_CAVE+4,40,-90),('crates',LONG-88,18,-90),('pump',S_CAVE-14,40,-90),('worklamp',S_CAVE+22,26,-160),('rubble',S_CAVE-20,-38,0),('rubble',168,20,0),('pipes',LONG-36,19,-90),('pump',LONG-140,-19,90)): pp(*a)
for s,k,y,r in((58,-1,10,5.0),(S_CAVE-76,-1,13,6.5),(S_STEEL-22,1,13,6.0),(LONG-164,1,9,4.8),(LONG-34,-1,9,4.6)): P.spin(line.at(s),k*(wide(s/5)-1.3),y,r)
def banner(P,s,u,coat,text,y=17,k_=1.0):
    """what the Cogs hang up where other people would hang a picture"""
    q=line.at(s); o=off(q,u); k=1 if u<0 else -1; a=yaw(-q[2][1]*k,q[2][0]*k); m=Mesh(); m.cyl((-7,11,0),(7,11,0),.45,BRASS,n=8); [m.ball((e,11,0),.9,BRASS,10,6) for e in(-7,7)]; plate(m,[(-5.8,10.8),(5.8,10.8),(5.8,-9),(0,-12),(-5.8,-9)],-.15,.15,coat); plate(m,[(-4.9,10.2),(4.9,10.2),(4.9,-8.4),(0,-10.9),(-4.9,-8.4)],.15,.24,mul(coat,.78)); glare(m,T(0,4.6,-.5),1.25); gear(m,(0,-7.2,.2),1.9,BRASS)
    A=T(o[0],y,o[1])@RY(a)@S(k_); P.put('banners',m,A); P.label(text,A.p((0,-2.3,.45)),a,9.2*k_,3.6*k_,'cream')
for s,u,c,text in((S_CAVE-37,84,0,'NO FUN\nALLOWED'),(S_CAVE+37,84,2,'OBEY THE\nORG CHART'),(S_CAVE+36,-84,1,'TIME IS\nOUR MONEY')): banner(P,s,u,JACKETS[c],text,52,2.5)
banner(P,32,-31,JACKETS[3],'SMILING\nIS STEALING',33,1.0) if 0 else None
# the wheels that turn the cavern, half sunk in the pits
for s,u,y,r,v in((S_CAVE-2,92,26,27,-9),(S_CAVE-32,88,-6,17,14),(S_CAVE+31,88,-4,18,13),(S_CAVE+33,-90,-2,20,12),(S_CAVE+7,-93,34,15,-16)):
    q=line.at(s); o=off(q,u); k=-1 if u>0 else 1; P.plan['spin'].append([round(o[0],2),y,round(o[1],2),round(yaw(-q[2][1]*k,q[2][0]*k),1),r,v])
# molten metal pours out of pipes as wide as a house
for s,u in((S_CAVE-20,90),(S_CAVE+19,91),(S_CAVE+20,-92)):
    q=line.at(s); o=off(q,u); k=-1 if u>0 else 1; A=T(o[0],0,o[1])@RY(yaw(-q[2][1]*k,q[2][0]*k)); m=Mesh(); m.cyl((0,66,-12),(0,66,7),8.0,IRON,n=18); m.cyl((0,66,5),(0,66,8),9.2,BRASS,n=18); m.cyl((0,66,7.9),(0,66,8.2),6.8,hexc('ffb037'),n=18); P.put('spouts',m,A)
    for a,b,z0,z1 in((66,60,8.3,11),(60,40,11,12.5),(40,-PITCH+2,12.5,13)):
        V=[A.p((-5.6,b,z1)),A.p((5.6,b,z1)),A.p((5.6,a,z0)),A.p((-5.6,a,z0))]; P.ck('molten_fall').poly(V,[WHITE]*4,'molten',flat=True,uv=[(0,-b/34),(.5,-b/34),(.5,-a/34),(0,-a/34)])
# a rail along the edge
m=Mesh()
for i in range(N-1):
    for s in(-1,1):
        if min(wide(i),wide(i+1))>50: a,b=off(line.p[i],s*49.4),off(line.p[i+1],s*49.4); m.cyl((a[0],0,a[1]),(a[0],4.4,a[1]),.35,IRON,n=6); m.ball((a[0],4.6,a[1]),.55,BRASS,8,5); [m.cyl((a[0],y,a[1]),(b[0],y,b[1]),.2,BRASS,n=6,cap=False) for y in(2.2,4.1)]
P.put('edge',m,X())
# the way on goes in at the mouth of the biggest Cog there is
q=line.at(S_CAVE+50); A=T(q[0],0,q[1])@RY(yaw(-q[2][0],-q[2][1])); m=Mesh(); HEAD=hexc('6d7789'); eye=hexc('ff4a32')
m.box((0,84,-3),(104,50,10),HEAD); m.box((0,110,-2),(90,5,12),IRON)
for s in(-1,1):
    m.box((s*44,28,-3),(20,64,10),HEAD); m.box((s*36.5,28,1.5),(4,58,6),IRON); gear(m,(s*50,62,2),13,BRASS,14,3.5); m.cyl((s*50,62,5),(s*50,62,9),4,DARK,n=14)
    m.ball((s*22,82,3.2),(13,9,4),eye,20,10); m.ball((s*20,81,6.4),(5,4.4,1.6),hexc('ffe2a0'),14,8)
    with m.at(T(s*23,94,5)@RZ(s*19)): m.box((0,0,0),(36,8,8),IRON); [m.ball((x,0,4),1.2,BRASS,8,5) for x in(-14,0,14)]
    [m.ball((s*48,y,2.4),1.7,BRASS,10,6) for y in(8,22,36,50)]; m.cyl((s*32,109,-2),(s*32,126,-2),4,DARK,n=12); m.cyl((s*32,126,-2),(s*32,129,-2),5.4,BRASS,n=12)
plate(m,[(-7,74),(7,74),(0,88)],2,6,IRON)
m.box((0,64,2),(70,5,8),IRON)
for i in range(8):
    x=-29.4+i*8.4; h=9 if i%2 else 12; m.box((x,62-h/2,3.5),(7.4,h,5),hexc('dfe4ec')); m.box((x,62-h,3.5),(7.4,1.0,5.4),DARK)
m.box((0,101.5,3.4),(46,9,1),INK); P.put('head',m,A); P.label('COG NATION',A.p((0,101.5,4.1)),yaw(-q[2][0],-q[2][1]),42,7.4)
for s in(-1,1): o=A.p((s*22,80,16)); P.lights.append((o[0],o[1],o[2],(1.0,.40,.30),.8))
# a steel road down the middle, with a striped edge
for i in range(int(S_STEEL/5)):
    a,b=line.p[i],line.p[i+1]; E=lambda q,u:(lambda o:(o[0],.07,o[1]))(off(q,u))
    for u0,u1,c in((-10,0,(206,212,226)),(0,10,(206,212,226)),(-11,-10,(250,196,70) if i%2 else (52,54,66)),(10,11,(250,196,70) if i%2 else (52,54,66))):
        V=[E(a,u0),E(a,u1),E(b,u1),E(b,u0)]; P.quad('road_%d'%(i//20),V,c,'steel' if abs(u0+u1)<12 else 'plain',[(u0/16,i*5/16),(u1/16,i*5/16),(u1/16,(i+1)*5/16),(u0/16,(i+1)*5/16)])
hang_lamps(P)
# --- where the Cogs walk: down the right, across, and back up the left
def lane(a,b,u): n=int(abs(b-a)/12); return [off(line.at(a+(b-a)*i/n),u) for i in range(n+1)]
L=lane(44,LONG-24,8)+[off(line.at(LONG-20),0)]+lane(LONG-24,44,-8)+[off(line.at(40),0)]; pts=[[round(p[0],2),0,round(p[1],2)] for p in L]
cells=[dict(zone='20%d'%(101+i),pos=[round(v,2) for v in(line.at(s)[0],0,line.at(s)[1])],width=52.0,height=52.0) for i,s in enumerate(range(50,int(LONG)-20,45))]
E_=[[i,(i+1)%len(pts)] for i in range(len(pts))]
json.dump(dict(zone=20100,count=14,tracks=[20,20,20,20,20],levels=[9,10,11,12],max_type=8,points=pts,edges=E_,cells=cells),open(OUT+'/pipeline_pass_suits.json','w'),separators=(',',':'))
P.plan['far']=[round(fin[0],1),round(fin[1],1)]; P.save(); print('long',LONG,'steel',S_STEEL,'cave',S_CAVE,'hide',HX,HZ,'lane',len(pts),max(math.hypot(pts[a][0]-pts[b][0],pts[a][2]-pts[b][2]) for a,b in E_))
