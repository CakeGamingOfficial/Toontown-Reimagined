# Paints our own shoes. Each dot of the picture is colored by where it lands on the shoe, so patterns run across the seams.
#   blender -b -P tools/accessories/shoes.py -- FOLDER [name ...]        (run from the project folder)
import bpy,sys,os
import numpy as np
A=sys.argv[sys.argv.index('--')+1:]; OUT=A[0]; S=1024
hexc=lambda h:np.array([int(h[i:i+2],16)/255 for i in (1,3,5)])
def layout(legs,mesh):
    """Where every dot of the picture sits on the right shoe: across, height, heel-to-toe, and which way it faces."""
    bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath='assets/toons/parts/legs_%s.glb'%legs)
    o=[o for o in bpy.data.objects if o.type=='MESH' and mesh in (o.name.split('.')[0],o.parent.name.split('.')[0] if o.parent else '')][0]
    me=o.data; me.calc_loop_triangles(); co=np.array([v.co for v in me.vertices]); nr=np.array([v.normal for v in me.vertices]); uv=np.array([l.uv for l in me.uv_layers[0].data])
    P=np.zeros((S,S,3)); N=np.zeros((S,S,3)); have=np.zeros((S,S),bool)
    for t in me.loop_triangles:
        v=co[list(t.vertices)]
        if v[:,0].mean()<0: continue
        q=uv[list(t.loops)]*S-.5; lo=np.maximum(np.floor(q.min(0)).astype(int)-1,0); hi=np.minimum(np.ceil(q.max(0)).astype(int)+2,S); X,Y=np.meshgrid(np.arange(lo[0],hi[0]),np.arange(lo[1],hi[1]))
        d=(q[1,1]-q[2,1])*(q[0,0]-q[2,0])+(q[2,0]-q[1,0])*(q[0,1]-q[2,1])
        if abs(d)<1e-6: continue
        a=((q[1,1]-q[2,1])*(X-q[2,0])+(q[2,0]-q[1,0])*(Y-q[2,1]))/d; b=((q[2,1]-q[0,1])*(X-q[2,0])+(q[0,0]-q[2,0])*(Y-q[2,1]))/d; c=1-a-b; m=(a>-.01)&(b>-.01)&(c>-.01)
        W=np.stack([a,b,c],-1)[m]; P[Y[m],X[m]]=W@v; N[Y[m],X[m]]=W@nr[list(t.vertices)]; have[Y[m],X[m]]=True
    return P,N,have
def shoe(name,mesh,legs,paint):
    if len(A)>1 and name not in A[1:]: return
    P,N,have=layout(legs,mesh); p=P[have]; lo,hi=p.min(0),p.max(0); print(name,legs,lo.round(2),hi.round(2))
    across=(P[...,0]-(lo[0]+hi[0])/2); high=(hi[1]-P[...,1]) if UP<0 else P[...,1]-lo[1]; along=(P[...,2]-lo[2])/(hi[2]-lo[2]); along=along if TOE>0 else 1-along
    # The foot points a little outward, so turn it straight before painting.
    flat=np.stack([P[...,0],P[...,2]],-1); low=have&(high<.12*(hi[1]-lo[1])+.02); q=flat[low]; mid=(q.min(0)+q.max(0))/2; q=q-q.mean(0); axis=np.linalg.eigh(q.T@q)[1][:,-1]; axis*=np.sign(axis[1])
    long_=flat@axis; wide=flat@np.array([axis[1],-axis[0]]); a,b=long_[low].min(),long_[low].max(); c,d=wide[low].min(),wide[low].max(); along=(long_-a)/(b-a); across=wide-(c+d)/2; box=np.array([d-c,hi[1]-lo[1],b-a])
    N/=np.maximum(np.linalg.norm(N,axis=-1,keepdims=True),1e-6)
    rgb=paint(across,high,along,P,box); rgb[have&(N[...,1]*UP>.85)&(high>.8*box[1])]=hexc('#3b3340'); light=.80+.2*np.clip(N[...,1]*UP,-1,1)+.06*np.clip(high/(hi[1]-lo[1]),0,1); rgb=np.clip(rgb*light[...,None],0,1)
    # Spread the edges outward so no seam shows from far off.
    done=have.copy()
    for k in range(60):
        for ax,s in ((0,1),(0,-1),(1,1),(1,-1)):
            r=np.roll(rgb,s,ax); d=np.roll(done,s,ax); f=d&~done; rgb[f]=r[f]; done|=f
    rgb[~done]=rgb[have].mean(0); small=rgb.reshape(S//2,2,S//2,2,3).mean((1,3)); px=np.ones((S//2,S//2,4),np.float32); px[...,:3]=small
    im=bpy.data.images.new(name,S//2,S//2); im.pixels.foreach_set(px.ravel()); im.filepath_raw=OUT+'/'+name+'.png'; im.file_format='PNG'; im.save()
def lay(base,*L):
    r=np.broadcast_to(hexc(base),(S,S,3)).copy()
    for m,c in L: r[m]=hexc(c)
    return r
UP=-1; TOE=1      # settled by looking at the numbers printed
def bowling(x,h,t,P,z):
    side=np.abs(x)/(z[0]/2); lace=(t>.42)&(t<.70)&(np.abs(x)<.16)
    return lay('#fff1d2',(t>.70,'#e0262f'),(t<.34,'#2456c8'),(np.abs(t-.70)<.012,'#ffffff'),(np.abs(t-.34)<.012,'#ffffff'),
        ((t>.40)&(t<.72)&(np.abs(x)<.2),'#e9d3a4'),(lace&((t*26)%1<.5),'#ffffff'),(lace&((t*26)%1<.1),'#9c8a66'),((np.abs(np.abs(x)-.19)<.016)&(t>.4)&(t<.72),'#e0262f'),(h<.13,'#ffffff'),(h<.10,'#b9763a'),(h<.02,'#8a5426'))
def ladybug(x,h,t,P,z):
    r=lay('#e8232c'); top=z[1]
    # Dots: spread evenly over the leather, wherever it bends.
    Q=np.stack([x,h,t*z[2]],-1); ok=(t<.74)&(h>.13)&(h<top-.14)&(np.abs(P).sum(-1)>0)
    dots=np.zeros(x.shape,bool); pts=Q[ok][::97]; far=np.full(len(pts),9.); pick=pts[np.argmin(np.abs(pts-np.array([.17,.3,.55*z[2]])).sum(1))]
    for i in range(40):
        dots|=ok&(np.linalg.norm(Q-pick,axis=-1)<.082); far=np.minimum(far,np.linalg.norm(pts-pick,axis=1)); n=far.argmax()
        if far[n]<.215: break
        pick=pts[n]
    shin=h>.34
    r[dots]=hexc('#1b181d'); r[(~shin)&(np.abs(x)<.018)&(t>.5)&(t<.80)]=hexc('#1b181d'); head=t>.80; r[head]=hexc('#1b181d')
    for s in (-1,1):
        d=np.hypot((t-.885)*z[2],(x-s*.13)); r[head&(d<.085)&(h>.12)]=hexc('#ffffff'); d=np.hypot((t-.90)*z[2],(x-s*.12)); r[head&(d<.042)&(h>.12)]=hexc('#1b181d')
    r[h<.07]=hexc('#3a343c'); r[h>top-.09]=hexc('#1b181d'); return r
def rainbow(x,h,t,P,z):
    C=['#e8313a','#ff8a1f','#ffd824','#3fbf4a','#2f8fee','#8a45d8']; b=np.floor(((1-t)*z[2]*.75+h*.9)/.145).astype(int)%6; r=np.stack([hexc(c) for c in C])[b]
    lace=(t>.42)&(t<.72)&(np.abs(x)<.17); r[(t>.40)&(t<.73)&(np.abs(x)<.21)]=hexc('#ffffff'); r[lace&((t*24)%1<.45)]=hexc('#4a4f66')
    r[t>.80]=hexc('#ffffff'); r[np.abs(t-.80)<.012]=hexc('#c9cede'); r[h<.13]=hexc('#ffffff'); r[(h<.10)&(h>.07)]=hexc('#e8313a'); r[h<.015]=hexc('#c9cede'); r[h>z[1]-.05]=hexc('#ffffff'); return r
def checkers(x,h,t,P,z):
    q=.135; k=(np.floor(x/q+50.5)+np.floor(t*z[2]/q)+np.floor(h/q+.4))%2; r=lay('#ffffff',(k<.5,'#23202a'))
    r[(t<.62)&(t>.36)&(np.abs(x)>.17)&(h>z[1]*.55)]=hexc('#e8303a'); r[h<.15]=hexc('#ffffff'); r[(h<.115)&(h>.085)]=hexc('#e8303a'); r[h<.02]=hexc('#b9763a'); return r
def bumblebee(x,h,t,P,z):
    top=z[1]; r=lay('#ffcb1f'); shin=h>.36; r[shin&(((h-.36)/.15)%2<1)]=hexc('#231f26'); r[(~shin)&((((1-t)*z[2])/.13)%2>1)]=hexc('#231f26'); head=t>.78; r[head]=hexc('#ffcb1f')
    for s in (-1,1):
        d=np.hypot((t-.885)*z[2],(x-s*.13)); r[head&(d<.088)&(h>.12)]=hexc('#ffffff'); d=np.hypot((t-.90)*z[2],(x-s*.12)); r[head&(d<.045)&(h>.12)]=hexc('#1b181d')
    r[h<.07]=hexc('#3a343c'); r[h>top-.1]=hexc('#ffffff'); return r
def galaxy(x,h,t,P,z):
    y=t*z[2]; n=np.sin(x*9+3*np.sin(y*5+h*4))+np.sin(y*8+2.5*np.sin(h*7-x*6)); k=np.clip(n/4+.5,0,1)[...,None]; r=hexc('#2a1a6e')*(1-k)+hexc('#8b3fd6')*k; g=np.clip((n-1.05)/.9,0,1)[...,None]; r=r*(1-g)+hexc('#ff6fc8')*g
    Q=np.stack([x,h,y],-1); ok=(t<.8)&(h>.15)&(np.abs(P).sum(-1)>0); pts=Q[ok][::97]; far=np.full(len(pts),9.); pick=pts[0]
    for i in range(90):
        d=np.linalg.norm(Q-pick,axis=-1); r[ok&(d<(.034 if i%4==0 else .016))]=hexc('#fff3a0' if i%4==0 else '#ffffff'); far=np.minimum(far,np.linalg.norm(pts-pick,axis=1)); j=far.argmax()
        if far[j]<.1: break
        pick=pts[j]
    lace=(t>.42)&(t<.72)&(np.abs(x)<.17); r[(t>.40)&(t<.73)&(np.abs(x)<.21)]=hexc('#1d1450'); r[lace&((t*24)%1<.45)]=hexc('#7fe9ff'); r[t>.80]=hexc('#ffffff'); r[np.abs(t-.80)<.012]=hexc('#7fe9ff'); r[h<.13]=hexc('#ffffff'); r[(h<.10)&(h>.07)]=hexc('#8b3fd6'); r[h<.015]=hexc('#c9cede'); r[h>z[1]-.05]=hexc('#7fe9ff'); return r
if __name__=='__main__':
    os.makedirs(OUT,exist_ok=True); shoe('bowling_shoes','shoes','m',bowling); shoe('ladybug_boots','boots_long','m',ladybug); shoe('ladybug_boots_long','boots_long','l',ladybug); shoe('rainbow_high_tops','boots_short','m',rainbow)
    shoe('checkered_slip_ons','shoes','m',checkers); shoe('bumblebee_boots','boots_long','m',bumblebee); shoe('bumblebee_boots_long','boots_long','l',bumblebee); shoe('galaxy_high_tops','boots_short','m',galaxy)
