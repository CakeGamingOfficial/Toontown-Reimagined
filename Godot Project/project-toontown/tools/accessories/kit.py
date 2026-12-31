# Parts for our own hats, glasses and backpacks: simple shapes with painted patterns, then one soft-shaded picture baked for the lot.
# In an accessory's own space the Toon faces -Y, up is +Z, and +Y is away from the back.
import bpy,math,random
import numpy as np
from mathutils import Vector,Matrix,Euler
PARTS=[]; MATS={}
def lin(c): return tuple((x/12.92 if x<=.04045 else ((x+.055)/1.055)**2.4) for x in c)
def hexc(h): h=h.lstrip('#'); return tuple(int(h[i:i+2],16)/255 for i in (0,2,4))
def start():
    bpy.ops.wm.read_factory_settings(use_empty=True); PARTS.clear(); MATS.clear(); random.seed(4)
def mat(paint):
    """paint is a '#rrggbb' or a function(u,v)->rgb arrays, painted once to a picture."""
    if paint in MATS: return MATS[paint]
    m=bpy.data.materials.new('m%d'%len(MATS)); m.use_nodes=True; n=m.node_tree.nodes; n.clear(); L=m.node_tree.links
    out=n.new('ShaderNodeOutputMaterial'); d=n.new('ShaderNodeBsdfDiffuse'); L.new(d.outputs[0],out.inputs[0])
    if callable(paint):
        S=1024; v,u=np.mgrid[0:S,0:S]; u=(u+.5)/S; v=(v+.5)/S; rgb=paint(u,v); px=np.ones((S,S,4),np.float32)
        for i in range(3): px[...,i]=rgb[i]
        im=bpy.data.images.new('p%d'%len(MATS),S,S); im.pixels.foreach_set(px.ravel()); im.update(); im.pack()
        t=n.new('ShaderNodeTexImage'); t.image=im; q=n.new('ShaderNodeUVMap'); q.uv_map='pat'; L.new(q.outputs[0],t.inputs[0]); L.new(t.outputs[0],d.inputs[0])
    else: d.inputs[0].default_value=(*lin(hexc(paint)),1)
    MATS[paint]=m; return m
def mix(base,*layers):
    """Pattern colors: a base color then (mask,color) laid over it."""
    r=[np.array(c) for c in hexc(base)]
    for mask,c in layers:
        c=hexc(c); r=[np.where(mask,c[i],r[i]) for i in range(3)]
    return r
def add(verts,faces,paint,uvs=None,at=(0,0,0),rot=(0,0,0),scale=(1,1,1),smooth=True):
    me=bpy.data.meshes.new('part'); me.from_pydata([tuple(v) for v in verts],[],faces); lay=me.uv_layers.new(name='pat')
    if uvs:
        for p,f in enumerate(faces):
            for k,li in enumerate(me.polygons[p].loop_indices): lay.data[li].uv=uvs[p][k]
    me.materials.append(mat(paint)); o=bpy.data.objects.new('part',me); bpy.context.scene.collection.objects.link(o)
    if isinstance(scale,(int,float)): scale=(scale,)*3
    me.transform(Matrix.LocRotScale(Vector(at),Euler([math.radians(a) for a in rot]),Vector(scale)))
    for p in me.polygons: p.use_smooth=smooth
    PARTS.append(o); return o
def lathe(prof,paint,seg=24,wob=None,**k):
    """prof: [(radius,z)] bottom to top. The pattern's u goes round, v goes along."""
    V=[];F=[];U=[];n=len(prof); L=[0]
    for a,b in zip(prof,prof[1:]): L.append(L[-1]+math.dist(a,b))
    for i,(r,z) in enumerate(prof):
        for s in range(seg):
            a=2*math.pi*s/seg; q=wob(a,i/(n-1)) if wob else (1,0); V.append((r*q[0]*math.cos(a),r*q[0]*math.sin(a),z+q[1]))
    for i in range(n-1):
        for s in range(seg):
            t=(s+1)%seg; q=[i*seg+s,i*seg+t,(i+1)*seg+t,(i+1)*seg+s]; u0,u1=s/seg,(s+1)/seg; v0,v1=L[i]/L[-1],L[i+1]/L[-1]; uv=[(u0,v0),(u1,v0),(u1,v1),(u0,v1)]
            if prof[i][0]<1e-6: q=[q[0],q[2],q[3]]; uv=[uv[0],uv[2],uv[3]]
            elif prof[i+1][0]<1e-6: q=q[:3]; uv=uv[:3]
            F.append(q); U.append(uv)
    return add(V,F,paint,U,**k)
def ball(r,paint,seg=16,rings=8,**k):
    if isinstance(r,(int,float)): r=(r,r,r)
    s=k.pop('scale',1); k['scale']=tuple(x*s for x in r)
    return lathe([(math.sin(math.pi*i/rings) if 0<i<rings else 0,-math.cos(math.pi*i/rings)) for i in range(rings+1)],paint,seg,**k)
def dome(r,h,paint,seg=24,rings=7,z=0,**k):
    return lathe([(r*math.cos(math.pi/2*i/rings) if i<rings else 0,z+h*math.sin(math.pi/2*i/rings)) for i in range(rings+1)],paint,seg,**k)
def ring(R,r,paint,seg=24,side=8,**k):
    V=[];F=[];U=[]
    for i in range(seg):
        for j in range(side):
            a=2*math.pi*i/seg;b=2*math.pi*j/side; V.append(((R+r*math.cos(b))*math.cos(a),(R+r*math.cos(b))*math.sin(a),r*math.sin(b)))
            i2=(i+1)%seg;j2=(j+1)%side; F.append([i*side+j,i2*side+j,i2*side+j2,i*side+j2]); U.append([(i/seg,j/side),((i+1)/seg,j/side),((i+1)/seg,(j+1)/side),(i/seg,(j+1)/side)])
    return add(V,F,paint,U,**k)
def tube(pts,r,paint,side=8,caps=True,**k):
    """A pipe through the points; r may be a list."""
    P=[Vector(p) for p in pts]; n=len(P); R=r if isinstance(r,(list,tuple)) else [r]*n; V=[];F=[];U=[]; up=None
    for i,p in enumerate(P):
        d=(P[min(i+1,n-1)]-P[max(i-1,0)]).normalized()
        if up is None: up=d.orthogonal().normalized()
        up=(up-d*up.dot(d)).normalized(); s=d.cross(up)
        for j in range(side):
            a=2*math.pi*j/side; V.append(p+(up*math.cos(a)+s*math.sin(a))*R[i])
    for i in range(n-1):
        for j in range(side):
            t=(j+1)%side; F.append([i*side+j,i*side+t,(i+1)*side+t,(i+1)*side+j]); U.append([(j/side,i/(n-1)),((j+1)/side,i/(n-1)),((j+1)/side,(i+1)/(n-1)),(j/side,(i+1)/(n-1))])
    if caps:
        F+= [list(range(side))[::-1],list(range((n-1)*side,n*side))]; U+=[[(.5,0)]*side,[(.5,1)]*side]
    return add(V,F,paint,U,**k)
def slab(outline,h,paint,bevel=0,edge=None,**k):
    """A flat shape (x,y points, counter-clockwise) standing h thick up +Z. The pattern lies across the top. edge paints the sides."""
    n=len(outline); xs=[p[0] for p in outline]; ys=[p[1] for p in outline]; cx=(min(xs)+max(xs))/2; cy=(min(ys)+max(ys))/2; w=max(max(xs)-min(xs),max(ys)-min(ys))
    uv=lambda x,y:((x-cx)/w+.5,(y-cy)/w+.5); inn=[(cx+(x-cx)*(1-bevel),cy+(y-cy)*(1-bevel)) for x,y in outline]; b=bevel*w*.5
    V=[(x,y,0) for x,y in outline]+[(x,y,h-b) for x,y in outline]
    F=[[i,(i+1)%n,n+(i+1)%n,n+i] for i in range(n)]; U=[[uv(*outline[i]),uv(*outline[(i+1)%n]),uv(*outline[(i+1)%n]),uv(*outline[i])] for i in range(n)]
    add(V,F,edge or paint,U,smooth=n>8,**k)
    top=[(x,y,h-b) for x,y in outline]+[(x,y,h) for x,y in inn]+[(cx,cy,h)]+[(x,y,0) for x,y in outline]+[(cx,cy,0)]
    F=[[i,(i+1)%n,n+(i+1)%n,n+i] for i in range(n)]+[[n+i,n+(i+1)%n,2*n] for i in range(n)]+[[2*n+1+(i+1)%n,2*n+1+i,3*n+1] for i in range(n)]; full=outline+inn+[(cx,cy)]+outline+[(cx,cy)]
    return add(top,F,paint,[[uv(*full[i]) for i in f] for f in F],smooth=False,**k)
def box(sx,sy,sz,paint,bevel=.08,**k):
    o=add([(x*sx/2,y*sy/2,z*sz/2) for x in (-1,1) for y in (-1,1) for z in (-1,1)],[[0,1,3,2],[4,6,7,5],[0,4,5,1],[2,3,7,6],[0,2,6,4],[1,5,7,3]],paint,[[(0,0),(0,1),(1,1),(1,0)],[(0,0),(1,0),(1,1),(0,1)],[(0,0),(1,0),(1,1),(0,1)],[(0,0),(0,1),(1,1),(1,0)],[(0,0),(0,1),(1,1),(1,0)],[(0,0),(1,0),(1,1),(0,1)]],smooth=False,**k)
    if bevel:
        bpy.context.view_layer.objects.active=o; b=o.modifiers.new('b','BEVEL'); b.width=bevel; b.segments=1; bpy.ops.object.modifier_apply({'object':o} if 0 else 'EXEC_DEFAULT',modifier='b')
    return o
def blob(n,f): return [(f(2*math.pi*i/n)*math.cos(2*math.pi*i/n),f(2*math.pi*i/n)*math.sin(2*math.pi*i/n)) for i in range(n)]
def turn(parts,m):
    for o in parts: o.data.transform(m)
def spread(im):
    # The dots along each piece's edge come out half black. Drop them and grow the good color outward, so no seam shows.
    n=im.size[0]; px=np.empty(n*n*4,np.float32); im.pixels.foreach_get(px); px=px.reshape(n,n,4); full=px[...,3]>.99; done=full.copy()
    for ax in (0,1):
        for s in (1,-1): done&=np.roll(full,s,ax)
    print('EDGE dots',int(((px[...,3]>0)&~full).sum()),'of',int(full.sum()))
    for k in range(60):
        near=done.copy()
        for ax in (0,1):
            for s in (1,-1):
                f=np.roll(near,s,ax)&~done; px[f]=np.roll(px,s,ax)[f]; done|=f
    px[...,3]=1; im.pixels.foreach_set(px.ravel()); im.update()
def finish(name,folder,size=512,sun=(-.35,-.55,.8)):
    for o in bpy.context.scene.objects: o.select_set(o in PARTS)
    bpy.context.view_layer.objects.active=PARTS[0]; bpy.ops.object.join(); o=bpy.context.object; o.name=o.data.name=name
    bake=o.data.uv_layers.new(name='bake'); o.data.uv_layers.active=bake
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=math.radians(66),island_margin=.006,area_weight=.3); bpy.ops.uv.select_all(action='SELECT')
    bpy.ops.uv.average_islands_scale(); bpy.ops.uv.pack_islands(margin=.006); bpy.ops.object.mode_set(mode='OBJECT')
    sc=bpy.context.scene; sc.render.engine='CYCLES'; sc.cycles.device='CPU'; sc.cycles.samples=48; sc.cycles.max_bounces=2; sc.view_settings.view_transform='Standard'
    w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(.93,.95,1,1); w.node_tree.nodes['Background'].inputs[1].default_value=.72
    l=bpy.data.lights.new('s','SUN'); l.energy=1.35; l.angle=1.0; lo=bpy.data.objects.new('s',l); sc.collection.objects.link(lo); lo.rotation_euler=Vector(sun).to_track_quat('Z','Y').to_euler()
    im=bpy.data.images.new(name,size*2,size*2,alpha=True); im.generated_color=(0,0,0,0)
    for s in o.material_slots:
        n=s.material.node_tree.nodes; t=n.new('ShaderNodeTexImage'); t.image=im; n.active=t
    bpy.ops.object.bake(type='COMBINED',margin=0,use_clear=True); spread(im); im.scale(size,size); im.filepath_raw='%s/%s.jpg'%(folder,name); im.file_format='JPEG'; sc.render.image_settings.quality=93; im.save(quality=93)
    m=bpy.data.materials.new(name); m.use_nodes=True; b=m.node_tree.nodes['Principled BSDF']; t=m.node_tree.nodes.new('ShaderNodeTexImage'); t.image=bpy.data.images.load(im.filepath_raw); m.node_tree.links.new(t.outputs[0],b.inputs['Base Color']); b.inputs['Roughness'].default_value=1
    for p in o.data.polygons: p.material_index=0
    o.data.materials.clear(); o.data.materials.append(m); o.data.uv_layers.remove(o.data.uv_layers['pat'])
    bpy.ops.object.select_all(action='DESELECT'); o.select_set(True)
    # Written without turning it: accessories are kept Z-up, as the originals are.
    bpy.ops.export_scene.gltf(filepath='%s/%s.glb'%(folder,name),export_format='GLB',use_selection=True,export_yup=False,export_animations=False,export_image_format='AUTO',export_jpeg_quality=93)
    import os; os.remove(im.filepath_raw); o.data.calc_loop_triangles(); print('MADE',name,len(o.data.loop_triangles),'triangles',[round(x,2) for x in o.dimensions],flush=True)
