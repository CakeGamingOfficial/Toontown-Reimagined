"""Makes every gag model, and the props the Cogs attack with.

    python tools/gags/build.py [names]

Writes assets/battle/gags: a .glb for each gag, a .dat for the parts that bend, pictures.png and cog_pictures.png.
The old models in assets/battle/props give the joints, so the old motion still drives the new gags.
Open the Godot editor afterwards so it imports the models again."""
import zlib
import old,pictures,gags,cog_pictures,cog_props
from shape import *
OUT=os.path.join(old.PROPS,'..','gags')
BEND={'feather':['feather'],'1dollar':['1dollar'],'5dollar':['1dollar'],'10dollar':['1dollar'],'fishing-pole':['fishing-pole'],'firehose':['firehose']}
def tree(name):
    """the old model's nodes: name, matrix, kids"""
    path=os.path.join(old.PROPS,name+'.glb')
    if not os.path.exists(path): return [[name,None,[]]]     # new, with no old model to match
    b=open(path,'rb').read(); n,=struct.unpack_from('<I',b,12); j=json.loads(b[20:20+n]); N=j['nodes']; rows=[]
    def walk(i):
        x=N[i]; k=len(rows); rows.append(None); kids=[walk(c) for c in x.get('children',[]) if N[c].get('name')!='node' or 'mesh' not in N[c]]; m=x.get('matrix')
        if m is None and any(q in x for q in('translation','rotation','scale')):
            t=x.get('translation',(0,0,0)); s=x.get('scale',(1,1,1)); a,b_,c,d=x.get('rotation',(0,0,0,1)); r=[1-2*(b_*b_+c*c),2*(a*b_+c*d),2*(a*c-b_*d),2*(a*b_-c*d),1-2*(a*a+c*c),2*(b_*c+a*d),2*(a*c+b_*d),2*(b_*c-a*d),1-2*(a*a+b_*b_)]
            m=[r[q]*s[0] for q in(0,1,2)]+[0]+[r[q]*s[1] for q in(3,4,5)]+[0]+[r[q]*s[2] for q in(6,7,8)]+[0]+list(t)+[1]
        rows[k]=[x.get('name','n%d'%i),m,kids]; return k
    r=j['scenes'][0]['nodes']
    if len(r)>1: rows.append([name,None,[]]); rows[0][2]=[walk(i) for i in r]
    else: walk(r[0])
    return rows
def bend(name,g,walk):
    """ties the new corners to the old bending skin and writes down every frame of it"""
    rest=[t for s in old.points(name if walk!='1dollar' else '1dollar')[BEND[name][0]] for t in s]; F=old.frames(walk)[BEND[name][0]]; nf=len(F[0]); FR=[[p for s in F for p in s[f]] for f in range(nf)]
    tris=[(m,t) for m in g.parts for t in g.parts[m]]; V,I=weld([t for _,t in tris],smooth([t for _,t in tris])); pic='picture' in g.parts; K=[]
    def frame(P,i):
        a,b,c=P[i],P[i+1],P[i+2]; e,f=sub(b,a),sub(c,a); n=cross(e,f); l=math.sqrt(math.sqrt(dot(n,n))) or 1e-6; return a,e,f,sc(n,1/l)
    base=[]
    for i in range(0,len(rest),3):
        a,e,f,n=frame(rest,i)
        if dot(n,n)<1e-10: base.append(None); continue
        d=dot(e,cross(f,n)); base.append((a,e,f,n,sc(cross(f,n),1/d),sc(cross(n,e),1/d),sc(cross(e,f),1/d),sc(add(add(rest[i],rest[i+1]),rest[i+2]),1/3)))
    def near(p,i):
        a,e,f=base[i][:3]; best=9e9
        for u in(0,.25,.5,.75,1):
            for v in(0,.25,.5,.75,1):
                if u+v<=1.001: q=add(a,add(sc(e,u),sc(f,v))); best=min(best,sum((x-y)**2 for x,y in zip(p,q)))
        return best
    for v in V:
        D=sorted((near(v[0],i),i) for i in range(len(base)) if base[i])[:4]; w=[1/(d+1e-5) for d,_ in D]; w=[x-w[-1]*.98 for x in w]; s=sum(w); row=[]
        for x,(d,i) in zip(w,D):
            a,_,_,_,A,B,C,_=base[i]; q=sub(v[0],a); m=v[1]; row.append((x/s,i*3,dot(q,A),dot(q,B),dot(q,C),dot(m,A),dot(m,B),dot(m,C)))
        K.append([r for r in row if r[0]>.01])
    pos=bytearray(); nrm=bytearray(); lo,hi=[9e9]*3,[-9e9]*3
    for P in FR:
        fr={}
        for row in K:
            p=[0,0,0]; m=[0,0,0]
            for w,i,a,b,c,d,e_,f_ in row:
                q=fr.get(i) or fr.setdefault(i,frame(P,i)); o,e,f,n=q
                for k in(0,1,2): p[k]+=w*(o[k]+a*e[k]+b*f[k]+c*n[k]); m[k]+=w*(d*e[k]+e_*f[k]+f_*n[k])
            m=unit(m); pos+=struct.pack('<3f',*p); nrm+=bytes(int(round(x*127))+128 for x in m)
            for k in(0,1,2): lo[k]=min(lo[k],p[k]); hi[k]=max(hi[k],p[k])
    return save(name,nf,V,I,pic,lo,hi,pos,nrm)
def banana():
    """the peel keeps its own skin, cut finer and rounded off, in every frame"""
    F=old.frames('banana')['banana-peel'][0]; R=[p for s in old.points('banana')['banana-peel'] for p in s]; key={}; at=[]; I=[]
    for k,p in enumerate(R):
        q=tuple(round(v,3) for v in p)
        if q not in key: key[q]=len(at); at.append(k)
        I.append(key[q])
    T=[t for t in zip(I[::3],I[1::3],I[2::3]) if len(set(t))==3]; P=[[f[k] for k in at] for f in [R]+F]
    for _ in range(2):      # Loop's rule
        E={}; near=[set() for _ in P[0]]; new=[]
        for t in T:
            for a,b,c in((t[0],t[1],t[2]),(t[1],t[2],t[0]),(t[2],t[0],t[1])): E.setdefault((min(a,b),max(a,b)),[]).append(c); near[a].add(b); near[b].add(a)
        edge={e:len(P[0])+i for i,e in enumerate(E)}; W=[]; rim=[[] for _ in P[0]]
        for (a,b),c in E.items():
            if len(c)!=2: rim[a].append(b); rim[b].append(a)
        for v in range(len(P[0])):
            if len(rim[v])==2: W.append([(v,.75)]+[(u,.125) for u in rim[v]])
            elif rim[v] or not near[v]: W.append([(v,1)])
            else: n=len(near[v]); b=3/16 if n==3 else 3/(8*n); W.append([(v,1-n*b)]+[(u,b) for u in near[v]])
        for (a,b),c in E.items(): W.append([(a,.375),(b,.375),(c[0],.125),(c[1],.125)] if len(c)==2 else [(a,.5),(b,.5)])
        P=[[tuple(sum(f[u][k]*w for u,w in row) for k in(0,1,2)) for row in W] for f in P]; e=lambda a,b:edge[(min(a,b),max(a,b))]; T=[q for a,b,c in T for q in((a,e(a,b),e(a,c)),(b,e(b,c),e(a,b)),(c,e(a,c),e(b,c)),(e(a,b),e(b,c),e(a,c)))]
    # paint: brown tips, a deeper yellow by the stem
    Y,Y2,BR=map(hexc,('ffe135','ffc81e','7a4b1e')); C=[]
    for x,y,z in P[0]: r=math.hypot(x,y); far=dist((x,y,z),(0,0,.1)); C.append(mix(mix(Y2,Y,min(1,r/.5)),BR,max(0,min(1,(far-1.02)/.14)))+(120,))
    I=[v for t in T for v in t]; pos=bytearray(); nrm=bytearray(); lo,hi=[9e9]*3,[-9e9]*3
    for f in P[1:]:
        N=[[0,0,0] for _ in f]
        for a,b,c in T:
            n=cross(sub(f[b],f[a]),sub(f[c],f[a]))
            for v in(a,b,c):
                for k in(0,1,2): N[v][k]+=n[k]
        for p,n in zip(f,N):
            pos+=struct.pack('<3f',*p); nrm+=bytes(int(round(x*127))+128 for x in unit(n))
            for k in(0,1,2): lo[k]=min(lo[k],p[k]); hi[k]=max(hi[k],p[k])
    return save('banana',len(F),[(None,None,c,(0,0)) for c in C],I,False,lo,hi,pos,nrm)
def save(name,nf,V,I,pic,lo,hi,pos,nrm):
    raw=struct.pack('<%dI'%len(I),*I)+b''.join(struct.pack('<4B',*map(int,v[2])) for v in V)+b''.join(struct.pack('<2f',*v[3]) for v in V)+struct.pack('<6f',*(lo+hi))+bytes(pos)+bytes(nrm); z=zlib.compress(raw,9)
    open(os.path.join(OUT,name+'.dat'),'wb').write(b'GBND'+struct.pack('<5I',nf,len(V),len(I),1 if pic else 0,len(raw))+z); return len(V),len(z)
def build(name):
    walk={'5dollar':'1dollar','10dollar':'1dollar'}.get(name,name); rows=tree(name); parts={}
    def N(n):
        if n not in [r[0] for r in rows]: raise KeyError((name,n,[r[0] for r in rows]))
        return parts.setdefault(n,G())
    if name=='banana': write(os.path.join(OUT,name+'.glb'),[(n,None,m,k) for n,m,k in rows]); print('banana bends %d corners, %d bytes'%banana()); return
    f=gags.GAG[name]
    cog_props.TREE.clear(); cog_props.TREE.update({n:m for n,m,_ in rows if m})
    if f.__code__.co_argcount>1: f(N,name)
    else: f(N)
    msg=''
    for n in BEND.get(name,[]): msg=' bends %d corners, %d bytes'%bend(name,parts.pop(n),walk)
    done=set(); out=[]
    for n,m,k in rows: g=parts.get(n) if n not in done else None; done.add(n); out.append((n,g,m,k))
    print('%-16s %6d triangles%s'%(name,write(os.path.join(OUT,name+'.glb'),out),msg)); sys.stdout.flush()
if __name__=='__main__':
    os.makedirs(OUT,exist_ok=True); gags.SPOT.update(pictures.make(os.path.join(OUT,'pictures.png'))); cog_props.PRINT.update(cog_pictures.make(os.path.join(OUT,'cog_pictures.png')))
    for n in sys.argv[1:] or sorted(gags.GAG)+['banana']: build(n)
