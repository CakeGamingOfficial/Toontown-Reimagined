"""Small modelling kit: painted, unlit models written straight to GLB."""
import math, json, struct, random
SUN=(0.42,0.80,0.43)
TEX={}   # material -> dict(file=..., mask=bool, two=bool, tile=units per repeat)
def hexc(s): s=s.lstrip('#'); return tuple(int(s[i:i+2],16) for i in (0,2,4))
def mul(c,k): return tuple(max(0,min(255,v*k)) for v in c)
def mix(a,b,t): return tuple(a[i]+(b[i]-a[i])*t for i in range(3))
def sub(a,b): return (a[0]-b[0],a[1]-b[1],a[2]-b[2])
def add(a,b): return (a[0]+b[0],a[1]+b[1],a[2]+b[2])
def sc(a,k): return (a[0]*k,a[1]*k,a[2]*k)
def dot(a,b): return a[0]*b[0]+a[1]*b[1]+a[2]*b[2]
def cross(a,b): return (a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0])
def unit(a):
    l=math.sqrt(dot(a,a)); return (a[0]/l,a[1]/l,a[2]/l) if l>1e-9 else (0,1,0)
class X:
    """3x3 + offset"""
    def __init__(s,m=((1,0,0),(0,1,0),(0,0,1)),t=(0,0,0)): s.m=m; s.t=t
    def p(s,v): return tuple(dot(s.m[i],v)+s.t[i] for i in range(3))
    def __matmul__(a,b):
        cols=list(zip(*b.m)); return X(tuple(tuple(dot(a.m[i],cols[j]) for j in range(3)) for i in range(3)),a.p(b.t))
def T(x=0,y=0,z=0): return X(t=(x,y,z))
def RY(d): c,s=math.cos(math.radians(d)),math.sin(math.radians(d)); return X(((c,0,s),(0,1,0),(-s,0,c)))
def RX(d): c,s=math.cos(math.radians(d)),math.sin(math.radians(d)); return X(((1,0,0),(0,c,-s),(0,s,c)))
def RZ(d): c,s=math.cos(math.radians(d)),math.sin(math.radians(d)); return X(((c,-s,0),(s,c,0),(0,0,1)))
def S(x,y=None,z=None):
    y=x if y is None else y; z=x if z is None else z; return X(((x,0,0),(0,y,0),(0,0,z)))
class Mesh:
    def __init__(s): s.parts={}; s.x=X(); s.stack=[]; s.dim=1.0
    def push(s,x): s.stack.append(s.x); s.x=s.x@x; return s
    def __enter__(s): return s
    def __exit__(s,*a): s.x=s.stack.pop()
    def at(s,x): return s.push(x)
    def raw(s,mat,P,C,U):
        g=s.parts.setdefault(mat,[[],[],[],[]]); b=len(g[0]); g[0]+=P; g[1]+=C; g[2]+=U
        for i in range(1,len(P)-1): g[3]+=[b,b+i,b+i+1]
    def poly(s,pts,col,mat='plain',nrm=None,uv=None,flat=False,vert=False):
        """pts anticlockwise seen from outside. nrm: a local normal per point for round things."""
        P=[s.x.p(p) for p in pts]
        n=[0,0,0]
        for i in range(len(P)):
            a,b=P[i],P[(i+1)%len(P)]
            n[0]+=(a[1]-b[1])*(a[2]+b[2]); n[1]+=(a[2]-b[2])*(a[0]+b[0]); n[2]+=(a[0]-b[0])*(a[1]+b[1])
        n=unit(n); cols=col if isinstance(col,list) else [col]*len(P)
        C=[]
        for i in range(len(P)):
            nn=n
            if nrm:
                o=s.x.p((0,0,0)); nn=unit(sub(s.x.p(nrm[i]),o))
            k=1.0 if flat else 0.70+0.30*max(0,dot(nn,SUN))+0.05*nn[1]
            C.append(tuple(int(v) for v in mul(cols[i],k*s.dim)))
        if uv is None:
            t=TEX.get(mat,{}).get('tile',4.0); ax=max(range(3),key=lambda i:abs(n[i])); uv=[]
            for p in P:
                q=(p[2],-p[1]) if ax==0 else ((p[0],p[2]) if ax==1 else (p[0],-p[1]))
                if vert!=(mat=='boards'): q=(q[1],q[0])
                uv.append((q[0]/t,q[1]/t))
        s.raw(mat,P,C,list(uv))
    def box(s,c,d,col,mat='plain',top=None,vert=False,skip='',bev=0.0):
        x,y,z=c; a,b,e=d[0]/2,d[1]/2,d[2]/2
        F={'x':[(a,-b,e),(a,-b,-e),(a,b,-e),(a,b,e)],'X':[(-a,-b,-e),(-a,-b,e),(-a,b,e),(-a,b,-e)],
           'y':[(-a,b,e),(a,b,e),(a,b,-e),(-a,b,-e)],'Y':[(-a,-b,-e),(a,-b,-e),(a,-b,e),(-a,-b,e)],
           'z':[(-a,-b,e),(a,-b,e),(a,b,e),(-a,b,e)],'Z':[(a,-b,-e),(-a,-b,-e),(-a,b,-e),(a,b,-e)]}
        for k,f in F.items():
            if k in skip: continue
            s.poly([(x+p[0],y+p[1],z+p[2]) for p in f],(top or col) if k=='y' else col,mat,vert=vert)
    def lathe(s,prof,col,n=16,mat='plain',ribs=0,rib=0.0,smooth=True,arc=(0,360),pick=None,sq=(1,1)):
        """prof: (radius,height) from bottom to top. col: colour or f(ring,seg)."""
        a0,a1=map(math.radians,arc); full=abs(a1-a0-2*math.pi)<1e-6
        def pt(i,j):
            t=a0+(a1-a0)*j/n; r,h=prof[i]
            if ribs: r*=1-rib+rib*abs(math.sin(ribs*t/2))**0.6
            return (r*math.sin(t)*sq[0],h,r*math.cos(t)*sq[1])
        def nm(i,j):
            t=a0+(a1-a0)*j/n; a=prof[max(i-1,0)]; b=prof[min(i+1,len(prof)-1)]
            dr,dh=b[0]-a[0],b[1]-a[1]; l=math.hypot(dr,dh) or 1
            return (math.sin(t)*dh/l,-dr/l,math.cos(t)*dh/l)
        for i in range(len(prof)-1):
            for j in range(n):
                c=col(i,j) if callable(col) else col
                q=[(i,j),(i,j+1),(i+1,j+1),(i+1,j)]
                if prof[i][0]<1e-6: q=[(i,j),(i+1,j+1),(i+1,j)]
                elif prof[i+1][0]<1e-6: q=[(i,j),(i,j+1),(i+1,j)]
                w=[pt(*k) for k in q]
                u=None
                if mat!='plain':
                    t=TEX[mat].get('tile',4.0); R=max(p[0] for p in prof); L=2*math.pi*R/t; u=[(k[1]/n*max(1,round(L)),-prof[k[0]][1]/t) for k in q]
                s.poly(w,c,mat,nrm=[nm(*k) for k in q] if smooth else None,uv=u)
    def ball(s,c,r,col,n=14,m=9,mat='plain',ribs=0,rib=0.0):
        r=r if isinstance(r,tuple) else (r,r,r)
        with s.at(T(*c)@S(*r)):
            s.lathe([(math.sin(math.pi*i/m),-math.cos(math.pi*i/m)) for i in range(m+1)] and [(0,-1)]+[(math.sin(math.pi*i/m),-math.cos(math.pi*i/m)) for i in range(1,m)]+[(0,1)],col,n,mat,ribs,rib)
    def cyl(s,a,b,r,col,r2=None,n=10,mat='plain',cap=True,capcol=None):
        r2=r if r2 is None else r2; d=sub(b,a); l=math.sqrt(dot(d,d))
        if l<1e-6: return
        y=unit(d); h=(1,0,0) if abs(y[0])<0.9 else (0,0,1); z=unit(cross(h,y)); xx=cross(y,z)
        with s.at(X(tuple((xx[i],y[i],z[i]) for i in range(3)),a)):
            s.lathe([(r,0),(r2,l)],col,n,mat)
            if cap:
                cc=capcol or col
                P=[(r2*math.sin(2*math.pi*j/n),l,r2*math.cos(2*math.pi*j/n)) for j in range(n)]
                if r2>1e-6: s.poly(P,cc)
                if r>1e-6: s.poly([(r*math.sin(2*math.pi*j/n),0,r*math.cos(2*math.pi*j/n)) for j in range(n)][::-1],cc)
    def tube(s,pts,r,col,n=7):
        for i in range(len(pts)-1): s.cyl(pts[i],pts[i+1],r if not isinstance(r,list) else r[i],col,r2=None if not isinstance(r,list) else r[i+1],n=n,cap=i in(0,len(pts)-2))
        for p in pts[1:-1]: s.ball(p,(r if not isinstance(r,list) else r[pts.index(p)])*1.0,col,n,4)
    def ring(s,c,R,r,col,n=20,m=7,axis='y',arc=(0,360)):
        ax={'y':X(),'z':RX(90),'x':RZ(90)}[axis]
        with s.at(T(*c)@ax):
            def f(i,j):
                t=math.radians(arc[0]+(arc[1]-arc[0])*i/n); u=2*math.pi*j/m; q=R+r*math.cos(u); return (q*math.sin(t),r*math.sin(u),q*math.cos(t))
            def g(i,j):
                t=math.radians(arc[0]+(arc[1]-arc[0])*i/n); u=2*math.pi*j/m; return (math.cos(u)*math.sin(t),math.sin(u),math.cos(u)*math.cos(t))
            for i in range(n):
                for j in range(m):
                    k=[(i,j),(i+1,j),(i+1,j+1),(i,j+1)]; s.poly([f(*q) for q in k],col(i,j) if callable(col) else col,nrm=[g(*q) for q in k])
    def slab(s,shape,z0,z1,col,side=None,mat='plain',vert=False,back=True):
        """a flat outline (x,y), anticlockwise from the front, pushed from z0 to z1. Convex or fan-safe."""
        s.poly([(x,y,z1) for x,y in shape],col,mat,vert=vert)
        if back: s.poly([(x,y,z0) for x,y in shape][::-1],side or col,mat,vert=vert)
        for i in range(len(shape)):
            a,b=shape[i],shape[(i+1)%len(shape)]; s.poly([(a[0],a[1],z0),(b[0],b[1],z0),(b[0],b[1],z1),(a[0],a[1],z1)],side or col,mat,vert=vert)
    def star(s,c,R,z,col,n=5,th=.2):
        pts=[(c[0]+(R if k%2==0 else R*.45)*math.sin(math.pi*k/n),c[1]+(R if k%2==0 else R*.45)*math.cos(math.pi*k/n)) for k in range(2*n)][::-1]
        for i in range(2*n):
            a,b=pts[i],pts[(i+1)%(2*n)]; s.poly([(c[0],c[1],z+th),(a[0],a[1],z),(b[0],b[1],z)],col)
    def merge(s,o):
        for k,g in o.parts.items():
            d=s.parts.setdefault(k,[[],[],[],[]]); b=len(d[0]); d[0]+=[s.x.p(p) for p in g[0]]; d[1]+=g[1]; d[2]+=g[2]; d[3]+=[i+b for i in g[3]]
def read(path):
    """An existing model of ours as one Mesh."""
    b=open(path,'rb').read(); n=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+n]); B=b[28+n:]; m=Mesh()
    def acc(i):
        a=j['accessors'][i]; v=j['bufferViews'][a['bufferView']]; o=v.get('byteOffset',0)+a.get('byteOffset',0)
        w={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']]; f={5121:'B',5123:'H',5125:'I',5126:'f'}[a['componentType']]; z=struct.calcsize(f)*w; st=v.get('byteStride',z)
        return [struct.unpack_from('<'+f*w,B,o+k*st) for k in range(a['count'])]
    for nd in j['nodes']:
        if 'mesh' not in nd: continue
        for p in j['meshes'][nd['mesh']]['primitives']:
            P=acc(p['attributes']['POSITION']); C=[c[:3] for c in acc(p['attributes']['COLOR_0'])]; I=[i[0] for i in acc(p['indices'])]
            U=acc(p['attributes']['TEXCOORD_0']) if 'TEXCOORD_0' in p['attributes'] else [(0,0)]*len(P)
            g=m.parts.setdefault(j['materials'][p['material']]['name'],[[],[],[],[]]); k=len(g[0]); g[0]+=P; g[1]+=C; g[2]+=U; g[3]+=[i+k for i in I]
    return m
def write(path,nodes,texdir):
    """nodes: list of dict(name, mesh=Mesh|None, pos, kids=[index])."""
    mats=[]; imgs=[]; buf=bytearray(); views=[]; accs=[]; meshes=[]; out=[]
    def mat(name):
        if name not in [m['name'] for m in mats]:
            m={'name':name,'pbrMetallicRoughness':{'metallicFactor':0,'roughnessFactor':1},'extensions':{'KHR_materials_unlit':{}}}
            t=TEX.get(name)
            if t and t.get('blend'): m['alphaMode']='BLEND'; m['pbrMetallicRoughness']['baseColorFactor']=[1,1,1,t['blend']]; m['doubleSided']=True; t=None   # glass: no picture
            if t:
                imgs.append({'uri':'tex/'+t['file']} if texdir=='ROOM' else {'uri':texdir[1:]+t['file']} if texdir[0]=='=' else {'uri':(texdir if t['file'] in ('bricks.png','grass.png','corn.png') else texdir[:-4]+'../haywire/tex/')+t['file']}); m['pbrMetallicRoughness']['baseColorTexture']={'index':len(imgs)-1}
                if t.get('mask'): m['alphaMode']='MASK'; m['alphaCutoff']=0.5
                if t.get('two'): m['doubleSided']=True
            mats.append(m)
        return [m['name'] for m in mats].index(name)
    def put(data,target):
        while len(buf)%4: buf.append(0)
        views.append({'buffer':0,'byteOffset':len(buf),'byteLength':len(data),'target':target}); buf.extend(data); return len(views)-1
    for nd in nodes:
        o={'name':nd['name']}
        if nd.get('pos'): o['translation']=list(nd['pos'])
        if nd.get('matrix'): o['matrix']=nd['matrix']
        if nd.get('kids'): o['children']=nd['kids']
        if nd.get('mesh') and nd['mesh'].parts:
            pr=[]
            for name,(P,C,U,I) in nd['mesh'].parts.items():
                if not I: continue
                key={}; V=[]; J=[]
                for i in I:
                    k=(tuple(round(v,4) for v in P[i]),tuple(int(v) for v in C[i]),tuple(round(v,5) for v in U[i]) if name in TEX else 0)
                    if k not in key: key[k]=len(V); V.append(k)
                    J.append(key[k])
                at={}
                views_=put(b''.join(struct.pack('<3f',*v[0]) for v in V),34962)
                accs.append({'bufferView':views_,'componentType':5126,'count':len(V),'type':'VEC3','min':[min(v[0][a] for v in V) for a in range(3)],'max':[max(v[0][a] for v in V) for a in range(3)]}); at['POSITION']=len(accs)-1
                accs.append({'bufferView':put(b''.join(bytes(v[1])+b'\xff' for v in V),34962),'componentType':5121,'normalized':True,'count':len(V),'type':'VEC4'}); at['COLOR_0']=len(accs)-1
                if name in TEX: accs.append({'bufferView':put(b''.join(struct.pack('<2f',*v[2]) for v in V),34962),'componentType':5126,'count':len(V),'type':'VEC2'}); at['TEXCOORD_0']=len(accs)-1
                accs.append({'bufferView':put(struct.pack('<%dI'%len(J),*J),34963),'componentType':5125,'count':len(J),'type':'SCALAR'})
                pr.append({'attributes':at,'indices':len(accs)-1,'material':mat(name)})
            meshes.append({'name':nd['name'],'primitives':pr}); o['mesh']=len(meshes)-1
        out.append(o)
    kids={k for o in out for k in o.get('children',[])}
    j={'asset':{'version':'2.0','generator':'pitchfork place'},'extensionsUsed':['KHR_materials_unlit'],'scene':0,'scenes':[{'nodes':[i for i in range(len(out)) if i not in kids]}],'nodes':out,'meshes':meshes,'materials':mats,'accessors':accs,'bufferViews':views,'buffers':[{'byteLength':len(buf)}]}
    if imgs: j['images']=imgs; j['samplers']=[{}]; j['textures']=[{'source':i,'sampler':0} for i in range(len(imgs))]
    t=json.dumps(j,separators=(',',':')).encode(); t+=b' '*(-len(t)%4); buf.extend(b'\0'*(-len(buf)%4))
    open(path,'wb').write(struct.pack('<4sII',b'glTF',2,28+len(t)+len(buf))+struct.pack('<I4s',len(t),b'JSON')+t+struct.pack('<I4s',len(buf),b'BIN\0')+bytes(buf))
    return sum(len(g[3])//3 for n in nodes if n.get('mesh') for g in n['mesh'].parts.values())
