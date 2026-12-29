"""Makes the sheep Toon's heads from the original bear heads.

    python make_sheep.py            (run it from the project folder; needs Pillow)

The skull, eyes, pupils and eyelashes stay as the original made them, so blinking,
looking around and moods all keep working. The snout gets slimmer with a small pink
nose, the ears droop out to the sides, and the wool is new. Head codes start with w.
"""
import io,json,math,struct,sys
from PIL import Image
HEADS='assets/toons/heads/'
def unit(v):
    l=math.sqrt(sum(q*q for q in v)) or 1; return tuple(q/l for q in v)
class Glb:
    def __init__(s,path):
        b=open(path,'rb').read(); n=struct.unpack('<I',b[12:16])[0]; s.j=json.loads(b[20:20+n]); s.B=b[28+n:]
    def view(s,i): v=s.j['bufferViews'][i]; o=v.get('byteOffset',0); return s.B[o:o+v['byteLength']]
    def read(s,i):
        a=s.j['accessors'][i]; v=s.j['bufferViews'][a['bufferView']]; c={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']]; w=4*c; o=v.get('byteOffset',0)+a.get('byteOffset',0)
        return [struct.unpack_from('<%df'%c,s.B,o+k*(v.get('byteStride') or w)) for k in range(a['count'])]
    def node(s,start): return next(n for n in s.j['nodes'] if n.get('name','').startswith(start) and 'mesh' in n)
    def corners(s,n):
        p=s.j['meshes'][n['mesh']]['primitives'][0]; a=p['attributes']; return p,s.read(a['POSITION']),s.read(a['NORMAL']),s.read(a['TEXCOORD_0']) if 'TEXCOORD_0' in a else None
def save(path,g,put,pics,extra):
    """put: node name -> new corners. pics: picture number -> new bytes. extra: new meshes beside the snout."""
    j=g.j; buf=bytearray(); views=[]; accs=[]; meshes=[]
    def data(d,t=None):
        while len(buf)%4: buf.append(0)
        views.append(dict({'buffer':0,'byteOffset':len(buf),'byteLength':len(d)},**({'target':t} if t else {}))); buf.extend(d); return len(views)-1
    def acc(rows):
        n=len(rows[0]); accs.append({'bufferView':data(b''.join(struct.pack('<%df'%n,*r) for r in rows),34962),'componentType':5126,'count':len(rows),'type':'VEC%d'%n,'min':[min(r[k] for r in rows) for k in range(n)],'max':[max(r[k] for r in rows) for k in range(n)]}); return len(accs)-1
    def mesh(P,N,U,mat,name):
        at={'POSITION':acc(P),'NORMAL':acc(N)}
        if U: at['TEXCOORD_0']=acc(U)
        meshes.append({'name':name,'primitives':[{'attributes':at,'material':mat}]}); return len(meshes)-1
    for n in j['nodes']:
        if 'mesh' not in n: continue
        p,P,N,U=g.corners(n)
        if n['name'] in put: P,N,U=put[n['name']]
        n['mesh']=mesh(P,N,U,p['material'],n['name'])
    home=next(n for n in j['nodes'] if any(j['nodes'][k].get('name','').startswith('muzzle') for k in n.get('children',[])))
    for name,P,N,color in extra:
        j['materials'].append({'name':name,'doubleSided':True,'pbrMetallicRoughness':{'baseColorFactor':list(color)+[1.0],'metallicFactor':0.0,'roughnessFactor':1.0}})
        j['nodes'].append({'name':name,'mesh':mesh(P,N,None,len(j['materials'])-1,name)}); home['children'].append(len(j['nodes'])-1)
    for i,im in enumerate(j['images']): d=pics.get(i,g.view(im['bufferView'])); j['images'][i]={'mimeType':'image/png','bufferView':data(d)}
    j['meshes']=meshes; j['accessors']=accs; j['bufferViews']=views; buf.extend(b'\0'*(-len(buf)%4)); j['buffers']=[{'byteLength':len(buf)}]
    t=json.dumps(j,separators=(',',':')).encode(); t+=b' '*(-len(t)%4)
    open(path,'wb').write(struct.pack('<4sII',b'glTF',2,28+len(t)+len(buf))+struct.pack('<I4s',len(t),b'JSON')+t+struct.pack('<I4s',len(buf),b'BIN\0')+bytes(buf))
# -- the snout -------------------------------------------------------------------------
PINK=(255,176,206)
def snout(g):
    n=g.node('muzzle'); p,P,N,U=g.corners(n); far=max(q[1] for q in P)
    nose=[k for k in range(0,len(P),3) if all(U[k+i][0]>.86 and U[k+i][1]<.25 for i in range(3))]; own={k+i for k in nose for i in range(3)}
    def slim(q):
        t=max(0,min(1,(q[1]-.12)/(far-.12))); t=t*t*(3-2*t); k=1-.36*t; return (q[0]*k,q[1]-.10*t,(q[2]+.06)*(1-.10*t)-.06)
    Q=[slim(q) for q in P]
    c=[sum(Q[i][a] for i in own)/len(own) for a in range(3)]; hw=max(abs(Q[i][0]-c[0]) for i in own); lo=min(Q[i][2] for i in own); hi=max(Q[i][2] for i in own)
    K=lambda q:tuple(round(v,3) for v in q); edge={}
    for i in range(len(P)):
        if i not in own: edge.setdefault(K(P[i]),U[i])
    joined=[i for i in own if K(P[i]) in edge]; rim=max(Q[i][1] for i in joined) if joined else c[1]
    for i in own:
        if K(P[i]) not in edge: x,y,z=Q[i]; Q[i]=(x*.92,rim+(y-rim)*.8,z)
    im=g.j['images'][g.j['textures'][g.j['materials'][p['material']]['pbrMetallicRoughness']['baseColorTexture']['index']]['source']]; I=Image.open(io.BytesIO(g.view(im['bufferView']))).convert('RGBA'); I=I.resize((I.width*4,I.height*4),Image.LANCZOS); px=I.load(); W,H=I.size
    near=[px[min(W-1,int(edge[K(P[i])][0]*W)),min(H-1,int(edge[K(P[i])][1]*H))] for i in joined] or [(228,228,228,255)]; near=sorted(near,key=sum); base=near[len(near)//2][:3]+(255,)
    mix=lambda a,b,k:tuple(int(p+(q-p)*max(0,min(1,k))) for p,q in zip(a[:3],b[:3]))+(255,)
    def paint(x,z):
        # A rounded triangle, wide at the top, with two nostrils and a line down to the mouth.
        u=(x-c[0])/hw; v=(z-lo)/(hi-lo); t=(v-.24)/.58
        w=.74*math.sin(math.pi*max(0,min(1,t*.62+.06)))**.8*(1 if t<.8 else math.sqrt(max(0,1-((t-.8)/.2)**2))) if 0<t<1 else 0
        out=mix(base,(96,72,78),(.05-abs(u))/.03+.5) if v<=.3 else base
        skin=mix((206,120,150),PINK,(w-.09-abs(u))/.05+.5)
        skin=mix(skin,(255,232,240),1.6-1.6*math.hypot((u+.18)/.19,(v-.70)/.06)); skin=mix(skin,(118,66,90),(1-math.hypot((abs(u)-.30)/.13,(v-.50)/.08))*3+.5)
        return mix(out,skin,min((w-abs(u))/.05+.5,(t+.02)/.03 if w else 0))
    for k in nose:
        a,b,d=[(U[k+i][0]*W,U[k+i][1]*H) for i in range(3)]; A,B,D=[Q[k+i] for i in range(3)]; den=(b[1]-d[1])*(a[0]-d[0])+(d[0]-b[0])*(a[1]-d[1])
        if abs(den)<1e-9: continue
        for y in range(max(0,int(min(a[1],b[1],d[1]))-2),min(H,int(max(a[1],b[1],d[1]))+3)):
            for x in range(max(0,int(min(a[0],b[0],d[0]))-2),min(W,int(max(a[0],b[0],d[0]))+3)):
                s=((b[1]-d[1])*(x+.5-d[0])+(d[0]-b[0])*(y+.5-d[1]))/den; t=((d[1]-a[1])*(x+.5-d[0])+(a[0]-d[0])*(y+.5-d[1]))/den; r=1-s-t
                if min(s,t,r)>-.12: px[x,y]=paint(s*A[0]+t*B[0]+r*D[0],s*A[2]+t*B[2]+r*D[2])
    o=io.BytesIO(); I.save(o,'PNG'); g.j['materials'][p['material']]['pbrMetallicRoughness']['baseColorFactor']=[1.0,.88,.76,1.0]
    return n['name'],(Q,N,U),im,o.getvalue()
# -- new shapes ------------------------------------------------------------------------
def ball(sub):
    t=(1+5**.5)/2; V=[unit(v) for v in((-1,t,0),(1,t,0),(-1,-t,0),(1,-t,0),(0,-1,t),(0,1,t),(0,-1,-t),(0,1,-t),(t,0,-1),(t,0,1),(-t,0,-1),(-t,0,1))]
    F=[tuple(V[i] for i in f) for f in((0,11,5),(0,5,1),(0,1,7),(0,7,10),(0,10,11),(1,5,9),(5,11,4),(11,10,2),(10,7,6),(7,1,8),(3,9,4),(3,4,2),(3,2,6),(3,6,8),(3,8,9),(4,9,5),(2,4,11),(6,2,10),(8,6,7),(9,8,1))]
    for _ in range(sub): F=[f for a,b,c in F for ab,bc,ca in[(unit([(a[k]+b[k])/2 for k in range(3)]),unit([(b[k]+c[k])/2 for k in range(3)]),unit([(c[k]+a[k])/2 for k in range(3)]))] for f in((a,ab,ca),(b,bc,ab),(c,ca,bc),(ab,bc,ca))]
    return F
def wool(g,near):
    """Puffs all over the skull, except for the face and under the chin."""
    P=g.corners(g.node('head-s' if any(n.get('name')=='head-short' for n in g.j['nodes']) else 'head-l'))[1]; F=g.corners(g.node('head-front'))[1]
    top=max(q[2] for q in P); low=min(q[2] for q in P); back=min(q[1] for q in P); brow=max(q[2] for q in F); wide=max(abs(q[0]) for q in P); front=max(q[1] for q in F)
    c=(0,(back+front)/2-.12,(top+low)/2+.02); r=(wide*.99,(front-back)/2-.04,(top-low)/2-.02); puffs=[]; num=62 if near else 40; size=.165 if near else .2
    for k in range(num):
        z=1-2*(k+.5)/num; a=k*2.399963; q=(math.sqrt(1-z*z)*math.cos(a),math.sqrt(1-z*z)*math.sin(a),z); p=[c[i]+q[i]*r[i] for i in range(3)]
        if p[2]<low+.2 or (p[1]>.02 and p[2]<brow-.02) or (p[1]>-.12 and p[2]<low+.45): continue
        puffs.append((p,size*(1+.16*math.sin(k*2.7))))
    # The curl over the forehead, and a tuft at each cheek.
    # The front of the wool is a piece of its own, so a hat can tuck it away.
    fringe=[q for q in puffs if q[0][1]>front-.42 and q[0][2]>brow-.08]; puffs=[q for q in puffs if q not in fringe]; curl=len(puffs)
    puffs+=fringe+[((0,front-.07,brow+.03),.135),((-.11,front-.10,brow+.045),.12),((.11,front-.10,brow+.045),.12),((0,front-.20,top+.03),.21),((-.17,front-.20,top-.03),.165),((.17,front-.20,top-.03),.165)]
    return knit(puffs[:curl],puffs[:curl],c,r)+knit(puffs[curl:],puffs,c,r)
def knit(own,puffs,c,r):
    out=[]; nor=[]
    for p,s in own:
        m=puffs.index((p,s))
        for f in ball(1):
            T=[tuple(p[i]+v[i]*s for i in range(3)) for v in f]
            if any(all(sum((t[i]-q[i])**2 for i in range(3))<(z*.97)**2 for t in T) for w,(q,z) in enumerate(puffs) if w!=m): continue
            if all(sum(((t[i]-c[i])/(r[i]*.94))**2 for i in range(3))<1 for t in T): continue
            for v,t in zip(f,T): e=unit([(t[i]-c[i])/r[i] for i in range(3)]); out.append(t); nor.append(unit([v[i]*.7+e[i]*.45 for i in range(3)]))
    return out,nor
def ears(g):
    """Two soft leaves that stick out sideways and droop at the tips."""
    P=g.corners(g.node('ears'))[1]; z0=min(q[2] for q in P)+.16; outer=[]; inner=[]; L=11; R=10
    for s in(-1,1):
        def at(t,a,fat=1.0):
            x=.34+.56*t; z=z0+.06*math.sin(t*2.2)-.24*t*t; y=-.10-.05*t; w=.135*math.sin(math.pi*min(1,t*.86+.12))**.75; h=.045*(1-.5*t)
            u=math.cos(a); v=math.sin(a); cup=.05*u*u
            return (s*(x+.30*t*w*u*fat),y+h*v*fat+cup*(1 if v>0 else .8),z+w*u*fat)
        def band(into,f,a0,a1,t0,t1,n,m):
            for i in range(n):
                for k in range(m):
                    q=[f(t0+(t1-t0)*(i+e)/n,a0+(a1-a0)*(k+d)/m) for e,d in((0,0),(1,0),(1,1),(0,1))]; into.extend((q[0],q[1],q[2],q[0],q[2],q[3]) if s>0 else (q[0],q[2],q[1],q[0],q[3],q[2]))
        band(outer,at,0,math.tau,0,1,L,R*2); band(inner,lambda t,a:(lambda q:(q[0],q[1]+.009,q[2]))(at(t,math.acos(.68*math.cos(a)))),.0,math.pi,.10,.90,L,R)
    return outer,inner
def flat(P,up=None):
    """One soft normal for each spot."""
    S={}; K=lambda p:tuple(round(v,4) for v in p)
    for i in range(0,len(P),3):
        a,b,c=P[i:i+3]; u=[b[k]-a[k] for k in range(3)]; v=[c[k]-a[k] for k in range(3)]; n=(u[1]*v[2]-u[2]*v[1],u[2]*v[0]-u[0]*v[2],u[0]*v[1]-u[1]*v[0])
        for p in(a,b,c): q=S.setdefault(K(p),[0,0,0]); q[0]+=n[0]; q[1]+=n[1]; q[2]+=n[2]
    return [unit(S[K(p)]) for p in P]
for kind in('ls','ss','sl','ll'):
    for lod,src in(('',''),('_500','_500'),('_250','_500')):
        g=Glb(HEADS+'b'+kind+src+'.glb'); name,new,im,pic=snout(g); size=g.node('head-front')['name'].split('-')[-1]; E,In=ears(g); W,WN,C,CN=wool(g,not lod); old=g.node('ears'); u=(.5,.5)
        put={name:new,old['name']:(E,flat(E),[u]*len(E))}
        save(HEADS+'w'+kind+lod+'.glb',g,put,{g.j['images'].index(im):pic},[('wool-'+size,W,WN,(1,1,1)),('curl-'+size,C,CN,(1,1,1)),('inner-'+size,In,flat(In),(1.0,.66,.68))]); print('w'+kind+lod,len(W)//3,'wool triangles')
