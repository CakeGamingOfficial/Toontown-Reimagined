"""Reads the 17 original streets into original_streets.json, for original_streets.py to draw.

    ppython read_original_streets.py <where to write the json>

Needs Panda3D and the original game's files. Places are in the original's own X and Y.
"""
import re,json,math,os,sys
from panda3d.core import *
G=r"G:\Toontown-Reimagined\Original Toontown Assets\Game Assets"
L=Loader.getGlobalPtr()
getModelPath().prependDirectory(Filename.fromOsSpecific(G))
H={"TT":("phase_4","phase_5","toontown_central",2000),"DD":("phase_6","phase_6","donalds_dock",1000),"MM":("phase_6","phase_6","minnies_melody_land",4000),"DG":("phase_8","phase_8","daisys_garden",5000),"BR":("phase_8","phase_8","the_burrrgh",3000),"DL":("phase_8","phase_8","donalds_dreamland",9000)}
Z={"TT":(2100,2200,2300),"DD":(1100,1200,1300),"MM":(4100,4200,4300),"DG":(5100,5200,5300),"BR":(3100,3200,3300),"DL":(9100,9200)}
tok=re.compile(r'"[^"]*"|\[|\]|,|[^\s\[\],"]+')
def parse(path):
    src=re.sub(r'//.*','',open(path,encoding='latin-1').read()); t=tok.findall(src); i=[0]
    def block():
        out=[]
        while i[0]<len(t):
            w=t[i[0]]; i[0]+=1
            if w==']': return out
            if w=='[': out.append(block())
            elif w!=',': out.append(w)
        return out
    return block()
store={}
def storage(path):
    if not os.path.exists(path): print('no',path); return
    b=parse(path); j=0
    while j<len(b):
        w=b[j]
        if w in('model','hood_model','place_model') and isinstance(b[j+2],list):
            m=b[j+1].strip('"'); c=b[j+2]
            for k in range(len(c)-1):
                if c[k]=='store_node': n=[x.strip('"') for x in c[k+1]]; store[n[1]]=(m,n[2] if len(n)>2 else '')
            j+=3
        else: j+=1
cache={}
def model(m):
    if m not in cache:
        p=None
        for e in('.bam','.egg',''):
            if os.path.exists(G+'/'+m+e): p=m+e; break
        cache[m]=NodePath(L.loadSync(Filename.fromOsSpecific(G+'/'+p))) if p else None
    return cache[m]
shape={}
def tris(code):
    """Every triangle of a piece: its part name and texture, and its points."""
    if code in shape: return shape[code]
    out=[]; s=store.get(code)
    if s and model(s[0]) is not None:
        root=model(s[0]).find('**/'+(s[1] or code)); root=model(s[0]) if root.isEmpty() else root
        if not root.isEmpty():
            for g in root.findAllMatches('**/+GeomNode'):
                mat=g.getMat(root)
                for q in range(g.node().getNumGeoms()):
                    st=g.node().getGeomState(q); tx=st.getAttrib(TextureAttrib); tn=tx.getOnTexture(tx.getOnStage(0)).getName() if tx and tx.getNumOnStages() else ''
                    ge=g.node().getGeom(q).decompose(); r=GeomVertexReader(ge.getVertexData(),'vertex'); P=[]
                    for a in range(ge.getNumPrimitives()):
                        pr=ge.getPrimitive(a)
                        for f in range(pr.getNumPrimitives()):
                            s0=pr.getPrimitiveStart(f); v=[]
                            for k in range(3): r.setRow(pr.getVertex(s0+k)); v.append(mat.xformPoint(LPoint3(r.getData3())))
                            P.append(v)
                    out.append((g.getName(),tn,P))
    if not out: print('nothing for',code,s)
    shape[code]=out; return out
def walk(b,mat,R):
    j=0
    while j<len(b):
        w=b[j]
        if isinstance(w,str) and w in('street','flat_building','landmark_building','anim_building','prop','anim_prop','interactive_prop','node','visgroup','group','sign') and j+2<=len(b)-1:
            name=b[j+1].strip('"') if isinstance(b[j+1],str) else ''; c=b[j+2] if isinstance(b[j+2],list) else b[j+1]
            d={}
            for k in range(len(c)-1):
                if isinstance(c[k],str) and isinstance(c[k+1],list) and c[k] not in d: d[c[k]]=c[k+1]
            f=lambda key,df:[float(x) for x in d[key]] if key in d else df
            h=f('nhpr',f('hpr',[0,0,0])); s=f('scale',[1,1,1]); p=f('pos',[0,0,0]); M=Mat4(); composeMatrix(M,LVecBase3(*s),LVecBase3(0,0,0),LVecBase3(*h),LVecBase3(*p)); M=M*mat
            code=d['code'][0].strip('"') if 'code' in d else ''
            R(w,name,code,M,c,d)
            if w!='sign': walk(c,M,R)
            j+=3; continue
        if isinstance(w,list): pass
        j+=1
stats={}
def street(hood,z):
    global store,shape
    p4,p5,slug,_=H[hood]; D={"road":[],"walk":[],"curb":[],"grass":[],"water":[],"keys":[],"other":[],"pond":[],"flat":[],"shop":[],"prop":[],"tunnel":[]}
    def R(kind,name,code,M,c,d):
        if kind=='street':
            for part,tex,P in tris(code):
                n=part.lower(); t=tex.lower()
                if n=="textures" or "fence" in n or "background" in n or "shadow" in n: continue
                if "pond" in code.lower():
                    n="water" if "water" in n else "grass" if "grass" in t or "hedge" in t or "snow" in t else "pond"
                k='other'
                tail=n.rsplit("_",1)[-1] if not n.rsplit("_",1)[-1].isdigit() else n
                if tail in("street","sidewalk","curb","grass") and "keyboard" not in t: n=tail
                for key,to in(('water','water'),("keyboard","keys" if "keyboard" in t else "road"),('grass','grass'),('sidewalk','walk'),('sidewk','walk'),('curb','curb'),('street','road'),('sand','grass'),("pier","other"),("pond","pond"),("o1291","grass")):
                    if key in n: k=to; break
                stats.setdefault((hood,k,part,tex),set()).add(code)
                for v in P:
                    q=[M.xformPoint(a) for a in v]; ar=(q[1][0]-q[0][0])*(q[2][1]-q[0][1])-(q[2][0]-q[0][0])*(q[1][1]-q[0][1])
                    if abs(ar)>.02: D[k].append([round(x,1) for a in q for x in(a[0],a[1])])
        elif kind=='flat_building':
            w=float(d['width'][0]); a=M.xformPoint(LPoint3(0,0,0)); b=M.xformPoint(LPoint3(w,0,0)); hh=0; col=None; wc=''
            for k in range(len(c)-1):
                if c[k]=='wall':
                    e=c[k+1]; 
                    for m in range(len(e)-1):
                        if e[m]=='height': hh+=float(e[m+1][0])
                        if e[m]=='color' and col is None: col=[float(x) for x in e[m+1][:3]]
                        if e[m]=='code' and not wc: wc=e[m+1][0].strip('"')
            D["flat"].append([round(x,2) for x in(a[0],a[1],b[0],b[1],hh)]+[col,wc])
        elif 'tunnel' in name.lower() and 'sign' not in code.lower() and kind in('landmark_building','anim_building','prop','street'): D["tunnel"].append([name,code]+[round(M.getRow3(3)[k],1) for k in range(3)])
        if kind in('landmark_building','anim_building'):
            lo=[1e9]*3; hi=[-1e9]*3
            for part,tex,P in tris(code):
                if 'shadow' in part.lower(): continue
                for v in P:
                    for a in v:
                        for k in range(3): lo[k]=min(lo[k],a[k]); hi[k]=max(hi[k],a[k])
            pts=[M.xformPoint(LPoint3(x,y,0)) for x,y in((lo[0],lo[1]),(hi[0],lo[1]),(hi[0],hi[1]),(lo[0],hi[1]))] if hi[0]>lo[0] else []
            D["shop"].append([name,code,d.get('title',['""'])[0].strip('"') if d.get('title') else '',[[round(a[0],1),round(a[1],1)] for a in pts],round(hi[2],1) if pts else 0,round(M.getRow3(3)[0],1),round(M.getRow3(3)[1],1)])
        elif kind in('prop','anim_prop','interactive_prop'): D["prop"].append([code]+[round(M.getRow3(3)[k],1) for k in range(2)])
    walk(parse(G+'/%s/dna/%s_%d.dna'%(p5,slug,z)),Mat4.identMat(),R); return D
out={}
for hood in H:
    store={}; shape={}; p4,p5,slug,_=H[hood]
    for f in('phase_4/dna/storage.dna',p4+'/dna/storage_%s.dna'%hood,'phase_5/dna/storage_town.dna',p5+'/dna/storage_%s_town.dna'%hood): storage(G+'/'+f)
    for z in Z[hood]:
        d=out[z]=street(hood,z); print(z,{k:len(v) for k,v in d.items()}); print('  ',d['tunnel'])
json.dump(out,open(sys.argv[1],'w'),separators=(',',':'))