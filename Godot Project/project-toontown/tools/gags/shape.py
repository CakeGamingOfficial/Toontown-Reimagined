"""Shapes for the gag models. Everything is painted by corner, so an edge between two colours
stays sharp however close the camera is. The light is added in the game by gag_paint.gdshader."""
import json,math,os,struct,sys
sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','pitchfork_place'))
from kit import X,T,RX,RY,RZ,S,hexc,mul,mix,sub,add,sc,dot,cross,unit
MATTE,SATIN,GLOSS,METAL=0,90,170,255
ZU=RX(90)     # stands a shape made upright on y up on z, its front toward -y
def dist(a,b): return math.sqrt(sum((x-y)**2 for x,y in zip(a,b)))
def curve(P,k=6,closed=False):
    """a smooth line through these points"""
    out=[]; n=len(P)
    for i in range(n if closed else n-1):
        g=(lambda j:P[j%n]) if closed else (lambda j:P[max(0,min(n-1,j))]); a,b,c,d=g(i-1),g(i),g(i+1),g(i+2)
        for s in range(k):
            t=s/k; out.append(tuple(.5*(2*b[q]+(c[q]-a[q])*t+(2*a[q]-5*b[q]+4*c[q]-d[q])*t*t+(3*b[q]-a[q]-3*c[q]+d[q])*t**3) for q in range(len(b))))
    if not closed: out.append(tuple(P[-1]))
    return out
def ears(P):
    """cuts a flat outline, anticlockwise, into triangles"""
    I=list(range(len(P))); out=[]
    cr=lambda a,b,c:(b[0]-a[0])*(c[1]-a[1])-(b[1]-a[1])*(c[0]-a[0]); guard=0
    while len(I)>3 and guard<9999:
        guard+=1; best=None
        for k in range(len(I)):
            a,b,c=I[k-1],I[k],I[(k+1)%len(I)]; A,B,C=P[a],P[b],P[c]
            if cr(A,B,C)<=1e-12: continue
            if any(j not in(a,b,c) and cr(A,B,P[j])>=-1e-12 and cr(B,C,P[j])>=-1e-12 and cr(C,A,P[j])>=-1e-12 for j in I): continue
            q=min(dist(A,B),dist(B,C))/max(dist(A,C),1e-9)
            if best is None or q>best[0]: best=(q,k,(a,b,c))
        if best is None: best=(0,1,(I[0],I[1],I[2]))
        out.append(best[2]); I.pop(best[1])
    out.append(tuple(I)); return out
class G:
    def __init__(s): s.parts={}; s.x=X(); s.stack=[]; s.mat='paint'; s.warp=None; s.fin=SATIN
    def at(s,*xs):
        s.stack.append((s.x,s.fin,s.mat,s.warp))
        for x in xs: s.x=s.x@x
        return s
    def use(s,fin=None,mat=None,warp=None):
        s.stack.append((s.x,s.fin,s.mat,s.warp)); s.fin=s.fin if fin is None else fin; s.mat=mat or s.mat; s.warp=warp or s.warp; return s
    def __enter__(s): return s
    def __exit__(s,*a): s.x,s.fin,s.mat,s.warp=s.stack.pop()
    def tri(s,P,C,U=((0,0),)*3,A=None):
        if s.warp: P=[s.warp(p) for p in P]
        P=[s.x.p(p) for p in P]; n=cross(sub(P[1],P[0]),sub(P[2],P[0]))
        if dot(n,n)<1e-22: return
        C=C if isinstance(C,list) else [C]*3; s.parts.setdefault(s.mat,[]).append((P,C,list(U),A or [s.fin]*3))
    def quad(s,P,C,U=((0,0),(1,0),(1,1),(0,1)),A=None):
        C=C if isinstance(C,list) else [C]*4; A=A or [s.fin]*4
        for k in((0,1,2),(0,2,3)): s.tri([P[i] for i in k],[C[i] for i in k],[U[i] for i in k],[A[i] for i in k])
    def skin(s,rows,col,closed=False,uv=False):
        """rows of points, seen from the side where rows go up and points go right. col: colour or f(row,cell)"""
        n=len(rows[0]); w=n if closed else n-1
        for i in range(len(rows)-1):
            for j in range(w):
                k=(j+1)%n; c=col(i,j) if callable(col) else col
                s.quad([rows[i][j],rows[i][k],rows[i+1][k],rows[i+1][j]],c,[(j/w,1-i/(len(rows)-1)),((j+1)/w,1-i/(len(rows)-1)),((j+1)/w,1-(i+1)/(len(rows)-1)),(j/w,1-(i+1)/(len(rows)-1))] if uv else ((0,0),)*4)
    def lathe(s,prof,col,n=28,arc=(0,360),ribs=0,rib=0.,twist=0.):
        """(radius,height) from bottom to top round the y line. ribs: flutes this many times, this deep."""
        a0,a1=map(math.radians,arc); full=abs(arc[1]-arc[0])>=360
        def pt(r,h,j,i):
            t=a0+(a1-a0)*j/n+twist*i; r*=1+rib*math.cos(ribs*t) if ribs else 1; return (r*math.sin(t),h,r*math.cos(t))
        s.skin([[pt(r,h,j,i) for j in range(n if full else n+1)] for i,(r,h) in enumerate(prof)],col,full)
    def ball(s,c,r,col,n=20,m=12,twist=0.):
        r=r if isinstance(r,(tuple,list)) else (r,r,r)
        with s.at(T(*c),S(*r)): s.lathe([(math.sin(math.pi*i/m) if 0<i<m else 0,-math.cos(math.pi*i/m)) for i in range(m+1)],col,n,twist=twist)
    def disc(s,c,r,col,n=28,up=(0,1,0)):
        with s.at(aim(c,add(c,up))): s.lathe([(r,0),(0,0)],col,n)
    def cyl(s,a,b,r,col,r2=None,n=20,bev=0.,capcol=None):
        """a solid rod from a to b with softened ends"""
        r2=r if r2 is None else r2; L=dist(a,b); e=min(bev,L*.45); q=lambda i,j:col(i,j) if callable(col) else col; P=[(0,0),(r-e,0)]
        if e: P+=[(r-e+e*math.sin(t),e-e*math.cos(t)) for t in(.52,1.05,1.57)]+[(r2-e+e*math.cos(t),L-e+e*math.sin(t)) for t in(0,.52,1.05)]
        else: P+=[(r2,L)]
        P+=[(r2-e,L),(0,L)]
        P=[p for i,p in enumerate(P) if i==0 or dist(p,P[i-1])>1e-9]
        with s.at(aim(a,b)): s.lathe(P,(lambda i,j:(capcol or q(i,j)) if i in(0,len(P)-2) else q(i,j)),n)
    def tube(s,path,r,col,n=12,closed=False,flat=1.,cap=True,sec=None):
        """r: number, list or f(0..1). flat squashes it. sec: an outline (across,up) in place of a circle."""
        m=len(path); R=[r(i/(m-1)) if callable(r) else(r[i] if isinstance(r,(list,tuple)) else r) for i in range(m)]
        tan=[unit(sub(path[(i+1)%m if closed else min(i+1,m-1)],path[(i-1)%m if closed else max(i-1,0)])) for i in range(m)]
        u=(0,0,1) if abs(tan[0][2])<.8 else (1,0,0); rows=[]; F=[]
        for i in range(m):
            u=unit(sub(u,sc(tan[i],dot(u,tan[i])))); F.append((u,cross(tan[i],u)))
        turn=0
        if closed:
            e=unit(sub(F[-1][0],sc(tan[0],dot(F[-1][0],tan[0])))); turn=math.atan2(dot(e,F[0][1]),dot(e,F[0][0]))
        sec=sec or [(math.cos(2*math.pi*j/n),math.sin(2*math.pi*j/n)*flat) for j in range(n)]
        for i in range(m):
            a=-turn*i/max(1,m-1); U,V=F[i]; c,d=math.cos(a),math.sin(a); u2=add(sc(U,c),sc(V,d)); v2=add(sc(U,-d),sc(V,c))
            rows.append([add(path[i],add(sc(u2,p*R[i]),sc(v2,q*R[i]))) for p,q in sec])
        if closed: rows.append(rows[0])
        s.skin(rows,col,True)
        if cap and not closed:
            for i,o in((0,1),(m-1,0)):
                q=rows[i][::-1] if o else rows[i]; c=col(min(i,m-2),0) if callable(col) else col
                for k in range(len(q)): s.tri([path[i],q[k],q[(k+1)%len(q)]],c)
    def ring(s,c,R,r,col,n=36,m=10,up=(0,1,0),arc=None):
        """a hoop lying round 'up'"""
        with s.at(aim(c,add(c,up))):
            if arc: s.tube([(R*math.sin(math.radians(arc[0]+(arc[1]-arc[0])*i/n)),0,R*math.cos(math.radians(arc[0]+(arc[1]-arc[0])*i/n))) for i in range(n+1)],r,col,m)
            else: s.tube([(R*math.sin(2*math.pi*i/n),0,R*math.cos(2*math.pi*i/n)) for i in range(n)],r,col,m,closed=True)
    def box(s,c,d,col,r=0.):
        """rounded box. col: colour or f(face) with face one of x X y Y z Z (small letter is the + side)"""
        h=[v/2 for v in d]; r=min([r]+[v*.98 for v in h]); q=[math.tan(a)*r for a in(0,.3927,.7854)]
        line=lambda e:sorted({round(v,9) for v in [-(e-r)-k for k in q]+[(e-r)+k for k in q]}) if r else [-e,e]
        for ax in range(3):
            u,v=(ax+1)%3,(ax+2)%3; LU,LV=line(h[u]),line(h[v])
            for sg in(1,-1):
                k='xyz'[ax] if sg>0 else 'XYZ'[ax]; cc=col(k) if callable(col) else col
                def pt(a,b):
                    p=[0,0,0]; p[ax]=sg*h[ax]; p[u]=a; p[v]=b
                    if r:
                        i=[max(-(h[t]-r),min(h[t]-r,p[t])) for t in range(3)]; o=sub(p,i); l=math.sqrt(dot(o,o)) or 1; p=add(i,sc(o,r/l))
                    return add(c,p)
                for i in range(len(LU)-1):
                    for j in range(len(LV)-1):
                        P=[pt(LU[i],LV[j]),pt(LU[i+1],LV[j]),pt(LU[i+1],LV[j+1]),pt(LU[i],LV[j+1])]; s.quad(P if sg>0 else P[::-1],cc)
    def slab(s,out,z0,z1,col,side=None,bev=0.,back=None):
        """a flat outline (x,y), anticlockwise from the front (+z), with softened edges"""
        side=side or col; n=len(out); e=min(bev,(z1-z0)*.45)
        def inset(k):
            Q=[]
            for i in range(n):
                a,b,c=out[i-1],out[i],out[(i+1)%n]; u=unit((b[0]-a[0],b[1]-a[1],0)); v=unit((c[0]-b[0],c[1]-b[1],0)); m=unit((-u[1]-v[1],u[0]+v[0],0)); d=max(.35,-m[0]*u[1]+m[1]*u[0]); Q.append((b[0]+m[0]*k/d,b[1]+m[1]*k/d))
            return Q
        L=[(e,z0)]+([(e*(1-math.sin(t)),z0+e*(1-math.cos(t))) for t in(.785,1.571)]+[(e*(1-math.cos(t)),z1-e*(1-math.sin(t))) for t in(0,.785)] if e else [])+[(e,z1)]
        rows=[[(x,y,z) for x,y in inset(k)] for k,z in L]; s.skin(rows,(lambda i,j:side) if not callable(side) else side,True)
        T_=ears([p[:2] for p in rows[-1]])
        for a,b,c in T_: s.tri([rows[-1][a],rows[-1][b],rows[-1][c]],col); s.tri([rows[0][c],rows[0][b],rows[0][a]],back or col)
    def pic(s,P,spot,flip=False):
        """a printed picture on four corners: bottom left, bottom right, top right, top left"""
        x0,y0,x1,y1=spot; U=[(x0,y1),(x1,y1),(x1,y0),(x0,y0)]; U=[U[1],U[0],U[3],U[2]] if flip else U
        with s.use(mat='picture'): s.quad(P,(255,255,255),U)
    def shadow(s,c,rx,ry,dark=120,n=28,up='z'):
        with s.use(mat='soft'):
            for j in range(n):
                f=lambda k,q:(c[0]+rx*q*math.cos(2*math.pi*k/n),c[1]+ry*q*math.sin(2*math.pi*k/n),c[2])
                s.tri([c,f(j,.55),f(j+1,.55)],(0,0,0),A=[dark]*3); s.quad([f(j,.55),f(j,1),f(j+1,1),f(j+1,.55)],(0,0,0),A=[dark,0,0,dark])
def blend(f):
    """paints from corner to corner instead of cell by cell"""
    return lambda i,j:[f(i,j),f(i,j+1),f(i+1,j+1),f(i+1,j)]
def aim(a,b):
    """puts the y line along a to b"""
    y=unit(sub(b,a)); h=(1,0,0) if abs(y[0])<.9 else (0,0,1); z=unit(cross(h,y)); x=cross(y,z); return X(tuple((x[i],y[i],z[i]) for i in range(3)),a)
def smooth(tris,crease=44):
    """a normal per corner, shared round soft edges and split at hard ones"""
    if not tris: return []
    big=max(abs(v) for t in tris for p in t[0] for v in p) or 1; q=lambda p:tuple(int(round(v/big*60000)) for v in p); near={}; F=[]
    for t in tris:
        a,b,c=t[0]; n=cross(sub(b,a),sub(c,a)); l=math.sqrt(dot(n,n)); F.append((unit(sc(n,1/l)),l))
    for i,t in enumerate(tris):
        for p in t[0]: near.setdefault(q(p),[]).append(i)
    lim=math.cos(math.radians(crease)); out=[]
    for i,t in enumerate(tris):
        f=F[i][0]; N=[]
        for p in t[0]:
            n=(0,0,0)
            for k in near[q(p)]:
                if dot(F[k][0],f)>lim: n=add(n,sc(F[k][0],F[k][1]))
            N.append(unit(n) if dot(n,n)>1e-20 else f)
        out.append(N)
    return out
def weld(tris,N):
    key={}; V=[]; I=[]
    for t,n in zip(tris,N):
        for k in range(3):
            v=(tuple(round(q,6) for q in t[0][k]),tuple(round(q,3) for q in n[k]),tuple(max(0,min(255,int(q))) for q in t[1][k])+(int(t[3][k]),),tuple(round(q,5) for q in t[2][k]))
            if v not in key: key[v]=len(V); V.append(v)
            I.append(key[v])
    return V,I
def write(path,nodes):
    """nodes: rows of (name, G or None, matrix or None, kids). The first is the root."""
    mats=[]; buf=bytearray(); views=[]; accs=[]; meshes=[]; out=[]; total=0
    def put(d,t):
        while len(buf)%4: buf.append(0)
        views.append({'buffer':0,'byteOffset':len(buf),'byteLength':len(d),'target':t}); buf.extend(d); return len(views)-1
    def acc(d,t,ct,n,ty,**k): accs.append(dict({'bufferView':put(d,t),'componentType':ct,'count':n,'type':ty},**k)); return len(accs)-1
    for name,g,mat,kids in nodes:
        o={'name':name}
        if mat: o['matrix']=list(mat)
        if kids: o['children']=kids
        if g is not None and g.parts:
            pr=[]
            for m,tris in g.parts.items():
                if m not in mats: mats.append(m)
                V,I=weld(tris,smooth(tris)); total+=len(tris)
                at={'POSITION':acc(b''.join(struct.pack('<3f',*v[0]) for v in V),34962,5126,len(V),'VEC3',min=[min(v[0][a] for v in V) for a in range(3)],max=[max(v[0][a] for v in V) for a in range(3)]),'NORMAL':acc(b''.join(struct.pack('<3f',*unit(v[1])) for v in V),34962,5126,len(V),'VEC3'),'COLOR_0':acc(b''.join(bytes(v[2]) for v in V),34962,5121,len(V),'VEC4',normalized=True)}
                if m in('picture','print'): at['TEXCOORD_0']=acc(b''.join(struct.pack('<2f',*v[3]) for v in V),34962,5126,len(V),'VEC2')
                pr.append({'attributes':at,'indices':acc(struct.pack('<%dI'%len(I),*I),34963,5125,len(I),'SCALAR'),'material':mats.index(m)})
            meshes.append({'name':name,'primitives':pr}); o['mesh']=len(meshes)-1
        out.append(o)
    j={'asset':{'version':'2.0','generator':'gags'},'scene':0,'scenes':[{'nodes':[0]}],'nodes':out,'meshes':meshes,'materials':[{'name':m,'doubleSided':True,'pbrMetallicRoughness':{'metallicFactor':0,'roughnessFactor':1}} for m in mats],'accessors':accs,'bufferViews':views,'buffers':[{'byteLength':0}]}
    if not meshes:
        for k in('meshes','materials','accessors','bufferViews','buffers'): j.pop(k)
    else:
        buf.extend(b'\0'*(-len(buf)%4)); j['buffers'][0]['byteLength']=len(buf)
    t=json.dumps(j,separators=(',',':')).encode(); t+=b' '*(-len(t)%4)
    open(path,'wb').write(struct.pack('<4sII',b'glTF',2,20+len(t)+((8+len(buf)) if meshes else 0))+struct.pack('<I4s',len(t),b'JSON')+t+((struct.pack('<I4s',len(buf),b'BIN\0')+bytes(buf)) if meshes else b''))
    return total
