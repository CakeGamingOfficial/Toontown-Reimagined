import sys,os
sys.path.insert(0,'tools/acorn_streets'); from extra import *
textures(); OUT=sys.argv[1]
WOOD,DARKW,RUST,IRON,BLUE,ORANGE,TEAL,INK=map(hexc,('c98a4b','8a5a34','b5562f','59606b','3f86d8','f58a2e','35a79c','2b2430'))
PATCH=[hexc(c) for c in('e8503f','ffc933','4fa3e0','6fbf4f','f58a2e','a268c9')]
MAPS=[]
def crate(m,x,y,z,s=3,a=0,c=WOOD):
    with m.at(T(x,y,z)@RY(a)):
        m.box((0,s/2,0),(s*.94,s*.94,s*.94),c,'planks')
        for k in(-1,1):
            for j in(-1,1): m.box((k*s*.44,s/2,j*s*.44),(s*.14,s,s*.14),mul(c,.72)); m.box((0,s/2+k*s*.44,j*s*.46),(s,s*.14,s*.1),mul(c,.8)); m.box((j*s*.46,s/2+k*s*.44,0),(s*.1,s*.14,s),mul(c,.8))
def pie(m,x,y,z,s=1.0,col=CREAM):
    with m.at(T(x,y,z)@S(s)): m.lathe([(0,0),(.62,0),(.85,.34)],hexc('c9ced6'),14); m.lathe([(.85,.32),(.88,.42),(.74,.52)],TAN,14); m.lathe([(.76,.48),(.62,.78),(.3,.98),(0,1.02)],col,14,ribs=6,rib=.12); m.ball((0,1.1,0),.17,RED,8,5)
def lantern(m,x,y,z,s=1.0,cord=1.5):
    m.cyl((x,y+1.4*s,z),(x,y+1.4*s+cord,z),.06,INK,n=4)
    with m.at(T(x,y,z)@S(s)): m.lathe([(0,0),(.5,0),(.62,.2)],BRASS,10); m.lathe([(.5,.2),(.62,.6),(.5,1.05)],lambda i,j:hexc('ffe98f') if j%2 else hexc('ffd04a'),10); m.lathe([(.66,1.02),(.4,1.3),(0,1.45)],BRASS,10)
def emblem(m,c,R):
    """the Resistance's own sign: a cream pie on a gold star"""
    x,y,z=c
    m.cyl((x,y,z),(x,y,z+.25),R*1.12,WHITE,n=26); m.cyl((x,y,z+.2),(x,y,z+.35),R,BLUE,n=26); m.star((x,y),R*.92,z+.4,GOLD,th=.3)
    with m.at(T(x,y-R*.2,z+.75)@RX(18)@S(R*.42)): pie(m,0,0,0)
def flag(m,x,y0,z,h,col=BLUE,k=1):
    m.cyl((x,y0,z),(x,y0+h,z),.2,WOOD,n=7); m.ball((x,y0+h+.2,z),.42,GOLD,8,6); n=8; W,H=6,3.8
    for i in range(n):
        f=lambda t:(x+k*(.2+W*t),y0+h-.5-.5*t,z+.5*math.sin(t*6.3)); a,b=f(i/n),f((i+1)/n); q=[(a[0],a[1]-H,a[2]),(b[0],b[1]-H,b[2]),b,a]; q=q if k>0 else q[::-1]; c=mul(col,.92+.14*math.sin(i*1.6)); m.poly(q,c); m.poly(q[::-1],mul(c,.8))
    with m.at(T(x+k*3.2,y0+h-2.6,z+.42)): m.star((0,0),1.35,0,GOLD,th=.2)
def bunting(m,a,b,n=9,sag=1.3):
    P=[(a[0]+(b[0]-a[0])*i/n,a[1]+(b[1]-a[1])*i/n-sag*math.sin(math.pi*i/n),a[2]+(b[2]-a[2])*i/n) for i in range(n+1)]; m.tube(P,.07,CREAM,5)
    for i in range(n): p,q=P[i],P[i+1]; r=((p[0]+q[0])/2,(p[1]+q[1])/2-1.3,(p[2]+q[2])/2); m.poly([p,r,q],PATCH[i%6]); m.poly([q,r,p],mul(PATCH[i%6],.85))
def table(m,x,y,z,w,d,h=2.6,a=0,cloth=None):
    with m.at(T(x,y,z)@RY(a)):
        m.box((0,h,0),(w,.35,d),cloth or WOOD,'planks' if not cloth else 'plain')
        for i in(-1,1):
            for j in(-1,1): m.box((i*(w/2-.4),h/2,j*(d/2-.4)),(.4,h,.4),DARKW)
def mapboard(m,x,y,z,w,h):
    m.box((x,y,z),(w+.8,h+.8,.4),DARKW,'planks'); m.box((x,y,z+.2),(w,h,.12),hexc('f7e6b5')); q=random.Random(sum(map(ord,sys.argv[2]))+7*len(MAPS)); MAPS.append(1); P=[(x+q.uniform(-.42,.42)*w,y+q.uniform(-.4,.4)*h,z+.32) for i in range(7)]
    m.tube(P,.07,RED,5); [m.ball(p,.24,PATCH[i%6],8,5) for i,p in enumerate(P)]; m.box((x-w*.3,y+h*.3,z+.3),(w*.22,h*.24,.06),SKY); m.box((x+w*.25,y-h*.25,z+.3),(w*.3,h*.3,.06),hexc('a9d98a'))
def radio(m,x,y,z,s=1):
    with m.at(T(x,y,z)@S(s)): soft(m,(0,1,0),(2.8,2,1.4),TEAL); m.cyl((-.6,1,.6),(-.6,1,.82),.58,CREAM,n=14); m.ring((-.6,1,.8),.6,.1,BRASS,14,5,'z'); [m.ball((.7,.6+.45*i,.75),.18,PATCH[i],8,5) for i in range(3)]; m.cyl((.9,2,0),(1.8,4,0),.06,STEEL,n=5); m.ball((1.8,4,0),.17,RED,8,5)
def bed(m,x,y,z,a=0):
    with m.at(T(x,y,z)@RY(a)): soft(m,(0,.5,0),(3,1,6.4),mul(CREAM,.95)); soft(m,(0,1.05,-2.3),(2.4,.7,1.4),WHITE); [m.box((-1+i,1.03,-.6+j*1.0),(.98,.16,.98),PATCH[(i*2+j)%6]) for i in range(3) for j in range(4)]
def save(n,m): print(n,write('%s/%s.glb'%(OUT,n),[dict(name=n,mesh=m)],'ROOM'))
def awning(m,x0,x1,y0,y1,z0,z1,c1,c2,n=10):
    w=(x1-x0)/n
    for i in range(n):
        c=c1 if i%2 else c2; a,b=x0+w*i,x0+w*(i+1); m.poly([(a,y1,z1),(b,y1,z1),(b,y0,z0),(a,y0,z0)],c); m.poly([(a,y0,z0),(b,y0,z0),(b,y1,z1),(a,y1,z1)],mul(c,.7))
        P=[(a+w*k/6,y1-(1.1*math.sin(math.pi*k/6)+.5),z1) for k in range(7)]; m.poly([(b,y1,z1),(a,y1,z1)]+P,c); m.poly(([(b,y1,z1),(a,y1,z1)]+P)[::-1],mul(c,.7))
# ---- the painter: small triangles, a wonky bend, soft shadows in the corners and warm light round the lanterns
LAMPS=[]
_lan=lantern
def lantern(m,x,y,z,s=1.0,cord=1.5):
    p=m.x.p((x,y+.6*s,z)); LAMPS.append((p,s)); _lan(m,x,y,z,s,cord)
def finish(m,warp=None,big=2.4,cell=.8,dark=.62,glow=1.0,reach=11.0):
    occ=set(); allv=[]
    for name,g in m.parts.items():
        P,C,U,I=g; T_=[tuple(I[k:k+3]) for k in range(0,len(I),3)]; out=[]
        P=list(P); C=list(C); U=list(U); mid={}
        def half(a,b):
            k=(a,b) if a<b else (b,a)
            if k not in mid: mid[k]=len(P); P.append(tuple((P[a][i]+P[b][i])/2 for i in range(3))); C.append(tuple((C[a][i]+C[b][i])/2 for i in range(3))); U.append(tuple((U[a][i]+U[b][i])/2 for i in range(2)))
            return mid[k]
        while T_:
            a,b,c=T_.pop(); e=[(sum((P[p][i]-P[q][i])**2 for i in range(3)),p,q,r) for p,q,r in((a,b,c),(b,c,a),(c,a,b))]; l,p,q,r=max(e)
            if l>big*big: h=half(p,q); T_+=[(p,h,r),(h,q,r)]
            else: out.append((a,b,c))
        if warp: P=[tuple(warp(*p)) for p in P]
        g[0],g[1],g[2]=P,C,U; g[3]=[i for t in out for i in t]
        for a,b,c in out:
            for u,v in((.33,.33),(.05,.05),(.9,.05),(.05,.9),(.5,.5),(.5,0),(0,.5)): occ.add(tuple(int(math.floor((P[a][i]*(1-u-v)+P[b][i]*u+P[c][i]*v)/cell)) for i in range(3)))
    D=[]; n=16
    for i in range(n): y=1-2*(i+.5)/n; r=math.sqrt(1-y*y); f=i*2.39996; D.append((r*math.cos(f),y,r*math.sin(f)))
    L=[(m_[0] if not warp else tuple(warp(*m_[0])),m_[1]) for m_ in LAMPS]; memo={}
    for name,g in m.parts.items():
        P,C,U,I=g; N=[[0,0,0] for _ in P]
        for k in range(0,len(I),3):
            a,b,c=I[k:k+3]; q=cross(sub(P[b],P[a]),sub(P[c],P[a]))
            for i in(a,b,c): N[i][0]+=q[0]; N[i][1]+=q[1]; N[i][2]+=q[2]
        for i in range(len(P)):
            p=P[i]; l=math.sqrt(dot(N[i],N[i])) or 1; v=(N[i][0]/l,N[i][1]/l,N[i][2]/l); key=(round(p[0],1),round(p[1],1),round(p[2],1),round(v[0],1),round(v[1],1),round(v[2],1))
            if key not in memo:
                hit=tot=0; o=(p[0]+v[0]*cell*1.25,p[1]+v[1]*cell*1.25,p[2]+v[2]*cell*1.25)
                for d in D:
                    w=dot(d,v)
                    if w<=.12: continue
                    tot+=w
                    for s,k in((.7,1),(1.7,.9),(3.1,.7),(5.2,.45),(8.2,.28)):
                        y=o[1]+d[1]*s
                        if y<-.2 or (int(math.floor((o[0]+d[0]*s)/cell)),int(math.floor(y/cell)),int(math.floor((o[2]+d[2]*s)/cell))) in occ: hit+=w*k; break
                a=1-dark*(hit/tot if tot else 0)**.85; g_=0
                for q,s in L:
                    e=sub(q,p); r=math.sqrt(dot(e,e)); 
                    if r<reach*s: g_=max(g_,(1-r/(reach*s))**1.5*max(.25,.55+.45*dot(e,v)/(r or 1)))
                memo[key]=(a,g_*glow)
            a,w=memo[key]; c=C[i]; cool=(a*.96+.02,a*.97+.02,a*.98+.05); C[i]=tuple(max(0,min(255,c[j]*(cool[j]+w*(.52,.36,.10)[j])+w*(26,15,0)[j])) for j in range(3))
SOLID=[]      # extra solid sheets, points anticlockwise from the side a toon touches. They are not drawn
def solids(m,warp=None):
    """what a toon can bump into: the big pieces only, so nobody trips on straw, flowers or string"""
    at={}; up=[]
    def top(i):
        while up[i]!=i: up[i]=up[up[i]]; i=up[i]
        return i
    F=[]; box={}
    for P,C,U,I in m.parts.values():
        ids=[]
        for p in P:
            k=(round(p[0],2),round(p[1],2),round(p[2],2))
            if k not in at: at[k]=len(up); up.append(at[k])
            ids.append(at[k])
        for k in range(0,len(I),3):
            a,b,c=I[k:k+3]; up[top(ids[a])]=top(ids[b]); up[top(ids[b])]=top(ids[c]); F.append((ids[a],P[a],P[b],P[c]))
    for i,*T3 in F:
        b=box.setdefault(top(i),[9e9]*3+[-9e9]*3)
        for p in T3:
            for j in range(3): b[j]=min(b[j],p[j]); b[j+3]=max(b[j+3],p[j])
    out=Mesh(); put=lambda T3:out.raw('plain',[tuple(warp(*p)) if warp else p for p in T3],[WHITE]*len(T3),[(0,0)]*len(T3))
    for i,*T3 in F:
        b=box[top(i)]; d=[b[j+3]-b[j] for j in range(3)]; s=sorted(d)
        if s[2]<1.3 or s[1]<.6 or (d[1]<.35 and max(d[0],d[2])<3.2): continue
        put(T3)
    for S in SOLID: put(S)
    SOLID.clear(); return out
def save(n,m,warp=None,**k):
    s=solids(m,warp); finish(m,warp,**k); LAMPS.clear(); print(n,write('%s/%s.glb'%(OUT,n),[dict(name=n,mesh=m),dict(name=n+'_solid-colonly',mesh=s)],'ROOM'),flush=True)
def rbox(m,c,d,col,mat='planks',e=.18,n=16,k=6): soft(m,c,d,col,mat,e,n,k)
def plankwall(m,a,b,y0,y1,col,q,w=1.7,th=.5,lean=.05):
    """fat boards from a to b (x,z), none of them quite the same"""
    L=math.hypot(b[0]-a[0],b[1]-a[1]); k=max(1,int(round(L/w))); t=math.degrees(math.atan2(-(b[1]-a[1]),b[0]-a[0]))
    for i in range(k):
        f=(i+.5)/k; h=y1-y0+q.uniform(-.35,.35); 
        with m.at(T(a[0]+(b[0]-a[0])*f,y0+h/2,a[1]+(b[1]-a[1])*f)@RY(t)@RZ(q.uniform(-1,1)*40*lean)): rbox(m,(0,0,q.uniform(-.06,.06)),(L/k*1.04,h,th),mul(col,q.uniform(.84,1.08)),e=.2,n=12,k=6)
def horn(m,x,s=1.0,c=BRASS,inn=hexc('ffd98a')):
    """a brass horn looking along +z, s long"""
    with m.at(x@RX(90)@S(s)): m.lathe([(.08,0),(.11,.35),(.18,.62),(.34,.86),(.62,1.0),(.66,1.02)],c,18,ribs=9,rib=.08); m.lathe([(.66,1.02),(.6,.985),(.32,.84),(.15,.6),(0,.5)],inn,18); m.ring((0,1.01,0),.65,.045,mul(c,1.12),20,6)
def tassel(m,x,y,z,c): m.ball((x,y,z),.18,GOLD,7,5); m.cyl((x,y-.1,z),(x,y-.9,z),.1,c,r2=.24,n=7)
def grasses(m,x,z,q,k=6,s=1.0,c=hexc('6fb84a')):
    for i in range(k): a=q.uniform(0,6.3); r=q.uniform(0,.5)*s; h=q.uniform(.7,1.6)*s; b=(x+r*math.sin(a),0,z+r*math.cos(a)); m.cyl(b,(b[0]+.4*s*math.sin(a),h,b[2]+.4*s*math.cos(a)),.13*s,mul(c,q.uniform(.8,1.15)),r2=.01,n=4,cap=False)
def flower(m,x,z,h,c): m.cyl((x,0,z),(x+.1,h,z),.07,hexc('5a9a40'),n=5); [m.ball((x+.1+.28*math.sin(a),h+.28*math.cos(a),z+.05),.2,c,7,5) for a in(0,1.26,2.51,3.77,5.03)]; m.ball((x+.1,h,z+.16),.17,GOLD,7,5)
def smoke(m,x,y,z,q,k=5,s=1.0,c=hexc('f3efe6')): [blobp(m,(x+.55*i*s+q.uniform(-.2,.2),y+1.25*i*s,z+q.uniform(-.3,.3)),(.55+.3*i)*s,c) for i in range(k)]
def blobp(m,c,r,col): m.ball(c,(r,r*.86,r),col,12,8)
def bulb(m,x,y,z,c,s=1.0): m.cyl((x,y,z),(x,y+.25*s,z),.12*s,INK,n=6); m.ball((x,y-.18*s,z),(.24*s,.3*s,.24*s),c,8,6)
def bulbs(m,a,b,n,sag,cs,s=1.0):
    P=[(a[0]+(b[0]-a[0])*i/n,a[1]+(b[1]-a[1])*i/n-sag*math.sin(math.pi*i/n),a[2]+(b[2]-a[2])*i/n) for i in range(n+1)]; m.tube(P,.06,INK,4); [bulb(m,p[0],p[1]-.25,p[2],cs[i%len(cs)],s) for i,p in enumerate(P) if 0<i<n]
def quilt(m,P,nu,nv,seed=8,cols=None,two=True):
    """cloth sewn from patches, with a stitched seam between them. P(u,v) gives a point"""
    q=random.Random(seed); cs=cols or PATCH+[CREAM,TEAL]; F=lambda i,j:P(i/nu,j/nv)
    for i in range(nu):
        for j in range(nv):
            c=mul(cs[(i*3+j*5+q.randrange(3))%len(cs)],q.uniform(.92,1.06)); a=[F(i,j),F(i+1,j),F(i+1,j+1),F(i,j+1)]; m.poly(a[::-1],c,'canvas'); 
            if two: m.poly(a,mul(c,.7),'canvas')
            d=q.randrange(5); mid=tuple(sum(p[k] for p in a)/4 for k in range(3))
            if d==0: 
                for k in range(5): u,v=(i+.2+.6*q.random())/nu,(j+.2+.6*q.random())/nv; p=P(u,v); m.ball((p[0],p[1]+.06,p[2]),(.26,.1,.26),CREAM,7,4)
    for i in range(1,nu): m.tube([tuple(add(F(i,j),(0,.05,0))) for j in range(nv+1)],.055,CREAM,4)
    for j in range(1,nv): m.tube([tuple(add(F(i,j),(0,.05,0))) for i in range(nu+1)],.055,CREAM,4)
def case(m,x,y,z,c,w=3.4,h=2.4,d=1.4,a=0,t=0,stick=None):
    with m.at(T(x,y,z)@RY(a)@RZ(t)):
        soft(m,(0,h/2,0),(w,h,d),c,e=.3,n=20,k=8); [m.ring((0,h/2,s*d*.24),1,.001,c) for s in()]
        for s in(-1,1): soft(m,(s*w*.29,h/2,0),(.42,h*1.05,d*1.06),mul(c,.62),e=.25,n=12,k=6); m.box((s*w*.29,h*.68,d*.55),(.5,.42,.12),BRASS)
        for sx in(-1,1):
            for sy in(0,1): soft(m,(sx*w*.45,h*(.1+.8*sy),0),(w*.16,h*.24,d*1.05),mul(c,.72),e=.5,n=10,k=6)
        m.ring((0,h,0),.55,.15,mul(c,.55),14,6,'z',(-90,90)); m.box((0,h*.7,d*.54),(.6,.5,.14),BRASS)
        if stick: m.cyl((w*.06,h*.34,d*.5),(w*.06,h*.34,d*.56),h*.2,stick,n=14); m.star((w*.06,h*.34),h*.16,d*.56,CREAM,th=.05)
def coinpile(m,x,y,z,r,h,q):
    m.lathe([(r,0),(r*.8,h*.35),(r*.42,h*.8),(0,h)],mul(GOLD,.86),14) if y==0 else None
    for i in range(int(18*r)): 
        a=q.uniform(0,6.3); f=q.random()**.6; p=(x+r*f*math.sin(a),y+h*(1-f)*.95+.12,z+r*f*math.cos(a)); t=(q.uniform(-.5,.5),1,q.uniform(-.5,.5)); m.cyl(p,add(p,sc(unit(t),.16)),.5,mul(GOLD,q.uniform(.86,1.12)),n=10)
def stack(m,x,y,z,n,q,s=1): [m.cyl((x+q.uniform(-.12,.12),y+i*.26*s,z+q.uniform(-.12,.12)),(x,y+(i+1)*.26*s-.03,z),.6*s,mul(GOLD,1.05-.14*(i%2)),n=12) for i in range(n)]
