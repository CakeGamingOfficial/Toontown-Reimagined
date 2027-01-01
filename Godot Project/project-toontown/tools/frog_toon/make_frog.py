"""Makes the frog Toon's heads from Meshy's four shapes and the original bear's eyes.

    blender -b -P make_frog.py -- <folder with ls.glb ss.glb sl.glb ll.glb> <original heads folder> <folder to write to> [ls ss ...]

Meshy's head is halved and mirrored, set to size, pressed flat behind the original eye cards, and
split at the mouth: the skin is a gray picture that takes the Toon's color, the chin keeps its own.
The eyes, pupils and eyelashes stay the original's, so blinking, looking around and moods keep working.
"""
import bpy,bmesh,json,math,struct,sys,zlib
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree
SRC,HEADS,OUT=sys.argv[sys.argv.index('--')+1:][:3]; KINDS=sys.argv[sys.argv.index('--')+4:] or ['ls','ss','sl','ll']
# The size of each head in the original heads' own measurements: back, front, bottom, top.
BOX={'ls':(-.538,.818,-.43,.835),'ss':(-.528,.739,-.41,.618),'sl':(-.528,1.013,-.408,.618),'ll':(-.538,1.093,-.428,.835)}
DETAIL={'':900,'_500':460,'_250':230}
BACK=-.10
mouth=lambda x:-.20+.44*abs(x)**1.9
def smooth(t): t=max(0,min(1,t)); return t*t*(3-2*t)
class Glb:
    def __init__(s,path):
        b=open(path,'rb').read(); n=struct.unpack('<I',b[12:16])[0]; s.j=json.loads(b[20:20+n]); s.B=b[28+n:]
    def view(s,i): v=s.j['bufferViews'][i]; o=v.get('byteOffset',0); return s.B[o:o+v['byteLength']]
    def read(s,i):
        a=s.j['accessors'][i]; v=s.j['bufferViews'][a['bufferView']]; c={'VEC2':2,'VEC3':3}[a['type']]; o=v.get('byteOffset',0)+a.get('byteOffset',0)
        return [struct.unpack_from('<%df'%c,s.B,o+k*(v.get('byteStride') or 4*c)) for k in range(a['count'])]
def eye(q):
    """One eye in each bump: a little wider apart and a little bigger than the bear's."""
    s=1 if q[0]>0 else -1; return (q[0]*1.12+s*.045,q[1]+.012,(q[2]-.05)*1.06+.07)
def meshy(kind):
    bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=SRC+'/'+kind+'.glb'); o=next(o for o in bpy.data.objects if o.type=='MESH'); me=o.data; me.transform(o.matrix_world)
    P=np.array([v.co[:] for v in me.vertices]); P[:,0]*=-1; P[:,1]*=-1; lo=P.min(0); hi=P.max(0); b=BOX[kind]; k=(b[1]-b[0])/(hi[1]-lo[1])
    print('FIT',kind,'height',round((hi[2]-lo[2])*k,3),'wanted',round(b[3]-b[2],3))
    P=(P-[(lo[0]+hi[0])/2,lo[1],lo[2]])*[k,k,(b[3]-b[2])/(hi[2]-lo[2])]+[0,b[0],b[2]]
    F=np.array([p.vertices[:] for p in me.polygons]); uv=np.array([l.uv[:] for l in me.uv_layers[0].data]).reshape(-1,3,2)
    im=bpy.data.images[0]; W,H=im.size; px=np.array(im.pixels[:],np.float32).reshape(H,W,4)[:,:,:3]
    return P,F,uv,px
def cut(bm,f):
    """New edges where f is zero, so the two sides meet exactly."""
    val={v:f(v.co) for v in bm.verts}
    for v in val:
        if abs(val[v])<1e-4: val[v]=0
    new=[]
    for e in list(bm.edges):
        a,b=e.verts
        if val[a]*val[b]>=0: continue
        pa,pb=a.co.copy(),b.co.copy(); lo,hi=0.0,1.0; sa=val[a]
        for _ in range(24):
            m=(lo+hi)/2
            if f(pa.lerp(pb,m))*sa>0: lo=m
            else: hi=m
        _,v=bmesh.utils.edge_split(e,a,lo); val[v]=0; new.append(v)
    zero=[v for v in val if val[v]==0]; bmesh.ops.connect_verts(bm,verts=zero); bmesh.ops.triangulate(bm,faces=[q for q in bm.faces if len(q.verts)>3]); return val
def low(P,F,cards,count):
    me=bpy.data.meshes.new('low'); me.from_pydata(P.tolist(),[],F.tolist()); bm=bmesh.new(); bm.from_mesh(me); bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=1e-4); bmesh.ops.recalc_face_normals(bm,faces=bm.faces); bm.normal_update()
    # Flat behind the eyes, like the front of every original head.
    flat=BVHTree.FromPolygons([(q[0],0,q[2]) for q in cards],[(i,i+1,i+2) for i in range(0,len(cards),3)])
    def card(x,z):
        q,_,i,d=flat.find_nearest((x,0,z)); a,b,c=[Vector(cards[i*3+k]) for k in range(3)]; den=(b.z-c.z)*(a.x-c.x)+(c.x-b.x)*(a.z-c.z)
        if abs(den)<1e-9: return a.y,d
        s=((b.z-c.z)*(q.x-c.x)+(c.x-b.x)*(q.z-c.z))/den; t=((c.z-a.z)*(q.x-c.x)+(a.x-c.x)*(q.z-c.z))/den; return s*a.y+t*b.y+(1-s-t)*c.y,d
    for v in bm.verts:
        if v.co.y<-.05 or v.normal.y<.05: continue
        y,d=card(v.co.x,v.co.z); w=smooth(1-d/.13)*smooth((v.co.z-.07)/.07)*smooth(v.normal.y/.3); v.co.y+=max(-.3,min(.3,y-.016-v.co.y))*w
    # One half, mirrored, so both sides match.
    bmesh.ops.bisect_plane(bm,geom=bm.verts[:]+bm.edges[:]+bm.faces[:],plane_co=(0,0,0),plane_no=(1,0,0),clear_inner=True)
    for v in bm.verts:
        if v.co.x<1e-4: v.co.x=0
    bm.to_mesh(me); bm.free(); o=bpy.data.objects.new('low',me); bpy.context.scene.collection.objects.link(o); bpy.context.view_layer.objects.active=o; o.select_set(True)
    m=o.modifiers.new('m','MIRROR'); m.merge_threshold=.0005; m=o.modifiers.new('d','DECIMATE'); m.ratio=count/(2*len(me.polygons)); m.use_symmetry=True; m.symmetry_axis='X'; m.use_collapse_triangulate=True
    bpy.ops.object.convert(target='MESH'); me=o.data; bm=bmesh.new(); bm.from_mesh(me); bmesh.ops.triangulate(bm,faces=bm.faces)
    # Nothing may stand in front of an eye, apart from the snout.
    for _ in range(20):
        t=BVHTree.FromBMesh(bm); bm.faces.ensure_lookup_table(); worst=0; push={}
        for i in range(0,len(cards),3):
            a,b,c=[Vector(q) for q in cards[i:i+3]]
            for u in range(15):
                for w in range(15-u):
                    q=a*(u/14)+b*(w/14)+c*((14-u-w)/14)
                    if q.z<.15: continue
                    h=t.ray_cast(Vector((q.x,3,q.z)),Vector((0,-1,0)))
                    if h[0] and h[0].y>q.y-.008:
                        over=h[0].y-q.y+.011; worst=max(worst,over)
                        for v in bm.faces[h[2]].verts: push[v]=max(push.get(v,0),over)
        if not push: break
        for v,d in push.items(): v.co.y-=d
    bm.normal_update(); return bm,worst
def parts(bm):
    nor=bm.verts.layers.float_vector.new('n')
    def f(c):
        # The corner of the mouth is round, so no spike is left where the lip meets the jaw.
        a=mouth(c.x)-c.z; b=(c.y-BACK)*.6; k=22.0; m=min(a,b); return m-math.log(math.exp(-(a-m)*k)+math.exp(-(b-m)*k))/k+.012
    cut(bm,f); bmesh.ops.dissolve_degenerate(bm,edges=bm.edges,dist=.004); bmesh.ops.triangulate(bm,faces=[q for q in bm.faces if len(q.verts)>3]); bm.normal_update(); bm.verts.ensure_lookup_table()
    N={v:v.normal.copy() for v in bm.verts}; out={'skin':[], 'chin':[]}
    for q in bm.faces: out['chin' if f(q.calc_center_median())>0 else 'skin'].append([(v.co.copy(),N[v]) for v in q.verts])
    return out
def unwrap(tris):
    me=bpy.data.meshes.new('u'); P=[]; at={}; F=[]
    for t in tris:
        F.append([at.setdefault(tuple(round(c,5) for c in p),len(at)) for p,_ in t])
    P=[k for k in at]; me.from_pydata(P,[],F); o=bpy.data.objects.new('u',me); bpy.context.scene.collection.objects.link(o); bpy.ops.object.select_all(action='DESELECT'); bpy.context.view_layer.objects.active=o; o.select_set(True)
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=math.radians(70),island_margin=.02); bpy.ops.object.mode_set(mode='OBJECT')
    assert len(me.polygons)==len(tris); return np.array([l.uv[:] for l in me.uv_layers[0].data]).reshape(-1,3,2)
def paint(tris,uv,which,src,nose,SIZE):
    tree,F3,uv3,px,green,cream,gtree,ctree,FN=src; H,W=px.shape[:2]; pos=np.full((SIZE,SIZE,3),np.nan)
    for t,u in zip(tris,uv):
        a,b,c=u*SIZE; A,B,C=[np.array(q[0]) for q in t]; den=(b[1]-c[1])*(a[0]-c[0])+(c[0]-b[0])*(a[1]-c[1])
        if abs(den)<1e-9: continue
        x0,x1=int(max(0,min(a[0],b[0],c[0])-1)),int(min(SIZE,max(a[0],b[0],c[0])+2)); y0,y1=int(max(0,min(a[1],b[1],c[1])-1)),int(min(SIZE,max(a[1],b[1],c[1])+2))
        X,Y=np.meshgrid(np.arange(x0,x1)+.5,np.arange(y0,y1)+.5); s=((b[1]-c[1])*(X-c[0])+(c[0]-b[0])*(Y-c[1]))/den; r=((c[1]-a[1])*(X-c[0])+(a[0]-c[0])*(Y-c[1]))/den; k=1-s-r; ok=(s>-.02)&(r>-.02)&(k>-.02)
        q=s[...,None]*A+r[...,None]*B+k[...,None]*C; pos[y0:y1,x0:x1][ok]=q[ok]
    ys,xs=np.where(~np.isnan(pos[...,0])); pic=np.zeros((SIZE,SIZE,3)); Q=pos[ys,xs]; col=np.zeros((len(Q),3)); nor=np.zeros((len(Q),3))
    for i,p in enumerate(Q):
        loc,_,fi,_=tree.find_nearest(p); col[i]=sample(loc,fi,F3,uv3,px); nor[i]=around(loc,fi,F3,FN)
    # Meshy's own mouth line and the edges around it go. The line is drawn again below, where the two parts meet.
    flat=np.median(green if which=='skin' else cream,0); lip=np.abs(Q[:,2]-(-.20+.44*np.abs(Q[:,0])**1.9))<.05; rear=Q[:,1]<BACK+.14
    good=(col[:,1]>col[:,0]*1.25)&(col[:,1]>flat[1]*.86) if which=='skin' else (col[:,0]>flat[0]*.9)&(col[:,2]>flat[2]*.85)
    col[~good|lip|(rear&(Q[:,2]<.06))]=flat
    if which=='skin': g=col[:,1]/np.percentile(green[:,1],90); col=np.repeat(np.clip(g,0,1)[:,None],3,1)
    # The streets light everything evenly, so the soft shading is in the picture, as on the original heads.
    lit=nor@np.array([0,.42,.91]); k=np.clip((lit+.75)/1.35,0,1); k=k*k*(3-2*k); low_=.60 if which=='skin' else .74; col=col*(low_+(1-low_)*k)[:,None]
    dark=np.array([.10,.10,.09])
    def ink(k): 
        nonlocal col; k=np.clip(k,0,1)[:,None]; col=col*(1-k)+dark*k
    l=-.20+.44*np.abs(Q[:,0])**1.9; wide=.0155*np.clip((Q[:,1]-BACK-.03)/.16,0,1)**.5; ink(((wide-np.abs(Q[:,2]-l))/.005+.5)*(Q[:,1]>BACK+.01))
    if which=='skin':
        for s in(-1,1): ink((1-np.hypot((Q[:,0]-s*nose[0])/nose[2],(Q[:,1]-nose[1])/nose[3]))*5*(Q[:,2]>l+.03)*(Q[:,1]>.3))
    pic[ys,xs]=col; have=np.zeros((SIZE,SIZE),bool); have[ys,xs]=True
    for _ in range(8):
        for d,ax in((1,0),(-1,0),(1,1),(-1,1)):
            m=np.roll(have,d,ax)&~have; pic[m]=np.roll(pic,d,ax)[m]; have|=m
    pic[~have]=.9; return png(np.clip(pic[::-1]*255+.5,0,255).astype(np.uint8))
def around(loc,fi,F3,FN):
    a,b,c=F3[fi]; p=np.array(loc); w=np.array([1/(np.linalg.norm(p-q)+1e-4) for q in(a,b,c)]); n=(FN[fi]*w[:,None]).sum(0); return n/(np.linalg.norm(n) or 1)
def sample(loc,fi,F3,uv3,px):
    a,b,c=F3[fi]; v0=b-a; v1=c-a; v2=np.array(loc)-a; d00=v0@v0; d01=v0@v1; d11=v1@v1; d20=v2@v0; d21=v2@v1; den=d00*d11-d01*d01 or 1e-12; s=(d11*d20-d01*d21)/den; t=(d00*d21-d01*d20)/den
    u=uv3[fi][0]*(1-s-t)+uv3[fi][1]*s+uv3[fi][2]*t; H,W=px.shape[:2]; return px[min(H-1,max(0,int(u[1]*H))),min(W-1,max(0,int(u[0]*W)))]
def png(a):
    h,w=a.shape[:2]; raw=b''.join(b'\0'+a[y].tobytes() for y in range(h)); c=lambda t,d:struct.pack('>I',len(d))+t+d+struct.pack('>I',zlib.crc32(t+d))
    return b'\x89PNG\r\n\x1a\n'+c(b'IHDR',struct.pack('>IIBBBBB',w,h,8,2,0,0,0))+c(b'IDAT',zlib.compress(raw,9))+c(b'IEND',b'')
def save(path,g,tall,far,skin,chin):
    j=g.j; buf=bytearray(); views=[]; accs=[]; meshes=[]; mats=[]; images=[]; texs=[]; nodes=[]
    def data(d,t=None):
        while len(buf)%4: buf.append(0)
        views.append(dict({'buffer':0,'byteOffset':len(buf),'byteLength':len(d)},**({'target':t} if t else {}))); buf.extend(d); return len(views)-1
    def acc(rows):
        n=len(rows[0]); accs.append({'bufferView':data(b''.join(struct.pack('<%df'%n,*r) for r in rows),34962),'componentType':5126,'count':len(rows),'type':'VEC%d'%n,'min':[float(min(r[k] for r in rows)) for k in range(n)],'max':[float(max(r[k] for r in rows)) for k in range(n)]}); return len(accs)-1
    def picture(d,sampler=None):
        # A name is a shared picture that is already in the game. New ones are written beside the head.
        images.append({'uri':d}); texs.append(dict({'source':len(images)-1},**({'sampler':sampler} if sampler is not None else {}))); return len(texs)-1
    def add(name,P,N,U,mat): meshes.append({'name':name,'primitives':[{'attributes':{'POSITION':acc(P),'NORMAL':acc(N),'TEXCOORD_0':acc(U)},'material':mat}]}); nodes.append({'name':name,'mesh':len(meshes)-1}); return len(nodes)-1
    root,body=0,1; nodes+=[{'name':'frog-heads.egg'},{'name':'frog-heads'}]; kids=[]
    size='long' if tall else 'short'
    for name,(tris,uv,pic) in(('muzzle-%s-neutral'%('long' if far else 'short'),chin),('head-'+size,skin)):
        file=path[:-4]+('_skin.png' if name.startswith('head') else '_chin.png'); open(file,'wb').write(pic); pic=file.replace('\\','/').split('/')[-1]
        mats.append({'name':name,'doubleSided':False,'pbrMetallicRoughness':{'baseColorTexture':{'index':picture(pic)},'metallicFactor':0.0,'roughnessFactor':1.0}})
        kids.append(add(name,[tuple(p) for t in tris for p,_ in t],[tuple(n) for t in tris for _,n in t],[(u[0],1-u[1]) for t in uv for u in t],len(mats)-1))
    lash=None; seen={}
    for n in j['nodes']:
        name=n.get('name','')
        if 'mesh' not in n or not name.startswith(('eyes','joint_pupil','eyelash')): continue
        p=j['meshes'][n['mesh']]['primitives'][0]; a=p['attributes']; m=p['material']
        if m not in seen:
            q=json.loads(json.dumps(j['materials'][m])); t=q['pbrMetallicRoughness'].get('baseColorTexture')
            if t: old=j['textures'][t['index']]; t['index']=picture(j['images'][old['source']]['uri'],old.get('sampler'))
            mats.append(q); seen[m]=len(mats)-1
        i=add(name,[eye(q) for q in g.read(a['POSITION'])],g.read(a['NORMAL']),g.read(a['TEXCOORD_0']),seen[m])
        if name.startswith('eyelash'): lash=i
        else: kids.append(i)
    nodes[1]['children']=kids; nodes[0]['children']=[1]+([lash] if lash else [])
    buf.extend(b'\0'*(-len(buf)%4)); new={'asset':j['asset'],'scene':0,'scenes':[{'nodes':[0]}],'nodes':nodes,'meshes':meshes,'materials':mats,'textures':texs,'images':images,'accessors':accs,'bufferViews':views,'buffers':[{'byteLength':len(buf)}]}
    if 'samplers' in j: new['samplers']=j['samplers']
    for k in('extensionsUsed','extensionsRequired'):
        if k in j: new[k]=j[k]
    t=json.dumps(new,separators=(',',':')).encode(); t+=b' '*(-len(t)%4)
    open(path,'wb').write(struct.pack('<4sII',b'glTF',2,28+len(t)+len(buf))+struct.pack('<I4s',len(t),b'JSON')+t+struct.pack('<I4s',len(buf),b'BIN\0')+bytes(buf))
from mathutils.kdtree import KDTree
for kind in KINDS:
    P,F,uv3,px=meshy(kind); F3=P[F]; tree=BVHTree.FromPolygons(P.tolist(),F.tolist())
    fn=np.cross(F3[:,1]-F3[:,0],F3[:,2]-F3[:,0]); at={}; ids=np.array([at.setdefault(tuple(np.round(q,4)),len(at)) for q in P]); acc=np.zeros((len(at),3)); [np.add.at(acc,ids[F[:,i]],fn) for i in range(3)]
    for _ in range(14):
        # A few rounds of softening, so the shading has no facets in it.
        nxt=acc.copy(); [np.add.at(nxt,ids[F[:,i]],acc[ids[F[:,j]]]/np.linalg.norm(acc[ids[F[:,j]]],axis=1,keepdims=True)*np.linalg.norm(acc,axis=1).mean()) for i in range(3) for j in range(3) if i!=j]; acc=nxt
    acc/=np.linalg.norm(acc,axis=1,keepdims=True); VN=acc[ids[F]]; mid=F3.mean(1); print('OUT',kind,round(float((fn*(mid-P.mean(0))).sum(1).mean()),6))
    mid=F3.mean(1); cols=np.array([px[min(px.shape[0]-1,max(0,int(u[1]*px.shape[0]))),min(px.shape[1]-1,max(0,int(u[0]*px.shape[1])))] for u in uv3.mean(1)])
    def near(ok):
        k=KDTree(int(ok.sum())); [k.insert(q,i) for i,q in enumerate(mid[ok])]; k.balance(); return cols[ok],k
    lum=cols[:,1]; green,gt=near((cols[:,1]>cols[:,0]*1.3)&(lum>.55)); cream,ct=near((cols[:,0]>.8)&(cols[:,2]>.6)); src=(tree,F3,uv3,px,green,cream,gt,ct,VN)
    dk=mid[(cols.max(1)<.35)&(mid[:,1]>.3)&(np.abs(mid[:,0])<.25)]; dk=dk[dk[:,2]>mouth(0)+.12]; print('NOSE',kind,len(dk),np.abs(dk).mean(0).round(3) if len(dk) else None)
    nose=(float(np.abs(dk[:,0]).mean()) if len(dk) else .1,float(dk[:,1].mean()) if len(dk) else .7,.036,.046)
    # Meshy cut real dents for the nostrils. They are filled in, because the picture shows them better.
    for sx in(-1,1):
        d=np.hypot(P[:,0]-sx*nose[0],P[:,1]-nose[1]); up=np.abs(P[:,2]-float(np.median(dk[:,2])))<.09; ring=up&(d>.062)&(d<.12); A=lambda q:np.stack([np.ones(len(q)),q[:,0]-sx*nose[0],q[:,1]-nose[1],(q[:,0]-sx*nose[0])**2,(q[:,1]-nose[1])**2],1)
        fit=np.linalg.lstsq(A(P[ring]),P[ring][:,2],rcond=None)[0]; inn=up&(d<.085); w=np.clip((.085-d[inn])/.02,0,1); P[inn,2]+=(A(P[inn])@fit-P[inn,2])*w
    F3=P[F]; tree=BVHTree.FromPolygons(P.tolist(),F.tolist()); src=(tree,F3)+src[2:]
    for lod,count in DETAIL.items():
        g=Glb(HEADS+'/b'+kind+('_500' if lod else '')+'.glb'); en=next(n for n in g.j['nodes'] if n.get('name','').startswith('eyes')); cards=[eye(q) for q in g.read(g.j['meshes'][en['mesh']]['primitives'][0]['attributes']['POSITION'])]
        bm,worst=low(P,F,cards,count); part=parts(bm); res={}
        for w in('skin','chin'): uv=unwrap(part[w]); res[w]=(part[w],uv,paint(part[w],uv,w,src,nose,256 if lod else 512))
        save(OUT+'/g'+kind+lod+'.glb',g,kind[0]=='l',kind[1]=='l',res['skin'],res['chin']); print('MADE g'+kind+lod,'skin',len(part['skin']),'chin',len(part['chin']),'left over',round(worst,4))
