"""Puts our reels, sign and bulbs on the slot machine that Meshy made, and makes the golden one.
   blender -b -P tools/casino/cabinet.py          (from the project folder, after tools/build_slot_machine.py)
Writes slot_machine.glb and slot_machine_gold.glb in assets/estate/furniture. The feet are at zero. The bulbs are in two
halves so scenes/slots/slot_lights.gd can make them chase."""
import bpy,bmesh,math,os,shutil,tempfile
import numpy as np
from mathutils import Vector
OUT='assets/estate/furniture/'; TALL=6.2; MID=-.0225
def coat(name,color,image=None,rough=.55,glow=None):
    m=bpy.data.materials.new(name); m.use_nodes=True; b=m.node_tree.nodes['Principled BSDF']; b.inputs['Base Color'].default_value=(*color,1); b.inputs['Roughness'].default_value=rough; b.inputs['Metallic'].default_value=0
    if image: t=m.node_tree.nodes.new('ShaderNodeTexImage'); t.image=image; m.node_tree.links.new(t.outputs[0],b.inputs['Base Color'])
    if glow: m.node_tree.links.new(t.outputs[0],b.inputs['Emission Color']) if image else None; b.inputs['Emission Strength'].default_value=glow
    return m
def smooth(a,lo,hi): t=np.clip((a-lo)/(hi-lo),0,1); return t*t*(3-2*t)
def golden(px):
    """Red turns to deep shiny gold, and the gold trim turns to pale gold."""
    r,g,b=px[...,0],px[...,1],px[...,2]; hi=px[...,:3].max(-1); lo=px[...,:3].min(-1); sat=(hi-lo)/np.maximum(hi,1e-4)
    red=smooth(r-np.maximum(g,b),.28,.5)*(g<.42*r)*(np.abs(g-b)<.22)*(sat>.5); trim=smooth(sat,.35,.6)*(r>=g)*(g>.5*r)*(b<.62*g); out=px[...,:3].copy(); v=(hi/np.maximum(np.percentile(hi[red>.5],90),.01))[...,None]
    out=out*(1-red[...,None])+np.clip(np.array([.96,.56,.05])*v,0,1)*red[...,None]; w=(trim*(1-red))[...,None]; return np.clip(out*(1-w)+np.clip(np.array([.98,.77,.24])*hi[...,None],0,1)*w,0,1)
def build(name,gold):
    bpy.ops.wm.read_factory_settings(use_empty=True); tmp=os.path.join(tempfile.mkdtemp(),'in.glb'); shutil.copy('tools/casino/slot_cabinet.meshy',tmp); bpy.ops.import_scene.gltf(filepath=tmp)
    o=[o for o in bpy.data.objects if o.type=='MESH'][0]; me=o.data; me.transform(o.matrix_world); o.parent=None; o.matrix_world.identity()
    im=[i for i in bpy.data.images if i.size[0]>0][0]; im.scale(1024,1024)
    if gold: px=np.array(im.pixels[:]).reshape(1024,1024,-1); px[...,:3]=golden(px); im.pixels[:]=px.ravel()
    im.name=name+'_cabinet'; im.filepath_raw=os.path.join(os.path.dirname(tmp),im.name+'.png'); im.file_format='PNG'; im.save(); skin=bpy.data.images.load(im.filepath_raw); skin.name=name+'_cabinet'
    art=bpy.data.images.load(os.path.abspath(OUT+'slot_machine_art.png')); art.name='slot_machine_art'
    me.materials.clear()
    for m in(coat(name+'_cabinet',(1,1,1),skin,.3 if gold else .5),coat('slot_bulb_0',(1,.93,.6)),coat('slot_bulb_1',(1,.93,.6)),coat('slot_knob',(.75,.02,.05),None,.2),coat('slot_art',(1,1,1),art,.9)): me.materials.append(m)
    # The round bulbs on the sign, from left to right, and the knob of the lever.
    b=bmesh.new(); b.from_mesh(me); twin={}
    for v in b.verts: twin.setdefault(tuple(round(c,5) for c in v.co),[]).append(v)
    seen=set(); parts=[]
    for v in b.verts:
        if v in seen: continue
        st=[v]; seen.add(v); g=[]
        while st:
            x=st.pop(); g.append(x)
            for w in [e.other_vert(x) for e in x.link_edges]+twin[tuple(round(c,5) for c in x.co)]:
                if w not in seen: seen.add(w); st.append(w)
        lo=Vector([min(w.co[i] for w in g) for i in range(3)]); hi=Vector([max(w.co[i] for w in g) for i in range(3)]); parts.append(((lo+hi)/2,hi-lo,g))
    bulbs=sorted([p for p in parts if max(p[1])<.04 and p[0].z>.14],key=lambda p:-math.atan2(p[0].z-.15,p[0].x-MID)); print(name,'bulbs',len(bulbs))
    for i,p in enumerate(bulbs):
        for v in p[2]:
            for f in v.link_faces: f.material_index=1+i%2
    for p in parts:
        if p[0].x>.2 and abs(p[0].z-.126)<.02 and .08<p[1].x<.1 and len(p[2])>250:
            for v in p[2]:
                for f in v.link_faces: f.material_index=3
    uv=b.loops.layers.uv.active
    def face(pts,uvs):
        f=b.faces.new([b.verts.new(p) for p in pts]); f.material_index=4
        for l,q in zip(f.loops,uvs): l[uv].uv=q
    for reel,(x0,x1) in enumerate(((-.160,-.0745),(-.0585,.0215),(.0365,.123))):
        u0,u1=(3+reel*171)/1024,(168+reel*171)/1024; face([(x0,-.1205,-.099),(x1,-.1205,-.099),(x1,-.1205,.0605),(x0,-.1205,.0605)],[(u0,.16),(u1,.16),(u1,.84),(u0,.84)])
    rx,rz,n=.198,.142,28; spot=lambda t:(MID-.0015+rx*math.cos(t),-.0845,.150+rz*math.sin(t)); q=lambda t:(.503+.494*(math.cos(t)+1)/2,.004+.99*math.sin(t))
    for i in range(n): s,t=math.pi*i/n,math.pi*(i+1)/n; face([(MID-.0015,-.0845,.150),spot(s),spot(t)],[(.75,.004),q(s),q(t)])
    b.normal_update(); b.to_mesh(me); b.free()
    for v in me.vertices: v.co=Vector(((v.co.x-MID)*TALL,v.co.y*TALL,(v.co.z+.5)*TALL))
    o.name=me.name=name; me.update(); bpy.ops.object.select_all(action='DESELECT'); o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=os.path.abspath(OUT+name+'.glb'),export_format='GLB',use_selection=True,export_yup=True,export_animations=False,export_normals=True); print('MADE',name,os.path.getsize(OUT+name+'.glb')//1024,'KB')
build('slot_machine',False); build('slot_machine_gold',True)
