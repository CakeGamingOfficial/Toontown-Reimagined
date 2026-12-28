"""What S'more Street and Pancake Pass share: three more painted textures, soft boxes, pines and the shop writer.
python extra.py "<assets/neighborhoods/acorn_playground/tex>" paints the textures."""
import sys,os,json
HERE=os.path.dirname(os.path.abspath(__file__))
for p in('acorn_playground','hickory_hollow','driftwood_drive'): sys.path.insert(0,os.path.join(HERE,'..',p))
from woods import *
import woods
import drift_shops as DS
HS,F=DS.HS,DS.F; PALE=DS.PALE; SKY,VIOLET,ROSE,PLUM=DS.SKY,DS.VIOLET,DS.ROSE,DS.PLUM; bowtie=DS.bowtie
COPPER,BRASS,NAVY,ROPE,STEEL=DS.COPPER,DS.BRASS,DS.NAVY,DS.ROPE,hexc('c3ccd3')
def textures():
    DS.textures(); TEX['canvas']={'file':'canvas.png','tile':7.0}; TEX['waffle']={'file':'waffle.png','tile':6.0}; TEX['cake']={'file':'cake.png','tile':14.0}
def soft(m,c,d,col,mat='plain',e=.35,n=20,k=10):
    """a box with round corners, or a pillow: e 0 is a box and 1 is a ball"""
    f=lambda v,p:math.copysign(abs(v)**p,v)
    def p(i,j,q,s): b=-math.pi/2+math.pi*i/k; a=2*math.pi*(j%n)/n+math.pi/n; r=f(max(0,math.cos(b)),q); return (s[0]*r*f(math.sin(a),q),s[1]*f(math.sin(b),q),s[2]*r*f(math.cos(a),q))
    h=(d[0]/2,d[1]/2,d[2]/2); g=(1/h[0],1/h[1],1/h[2])
    with m.at(T(*c)):
        for i in range(k):
            for j in range(n):
                q=[(i,j),(i,j+1),(i+1,j+1),(i+1,j)]
                if i==0: q=[(0,0),(1,j+1),(1,j)]
                elif i==k-1: q=[(i,j),(i,j+1),(k,0)]
                m.poly([p(a,b,e,h) for a,b in q],col(i,j) if callable(col) else col,mat,nrm=[p(a,b,2-e,g) if 0<a<k else (0,-1 if a==0 else 1,0) for a,b in q])
PINE=[hexc(c) for c in('4f9a52','3f8a57','68a84a','3a7d4f')]
def pine(m,h,col,seed=0,cheap=False):
    """a fat storybook pine, h tall"""
    q=random.Random(seed); n=9 if cheap else 14; r=h*.05
    m.lathe([(r*1.7,-.6),(r*1.1,h*.05),(r*.9,h*.26)],BARK,7,mat='bark')
    T_=[(.14,.29,.40),(.34,.235,.36),(.54,.175,.31),(.72,.11,.29)] if not cheap else [(.14,.29,.48),(.42,.21,.40),(.68,.12,.33)]
    for i,(y,w,t) in enumerate(T_):
        c=mul(col,.9+.07*i); a=q.uniform(0,40)
        with m.at(T(0,h*y,0)@RY(a)): m.lathe([(0,h*.03),(w*h*.98,0),(w*h,h*.02),(w*h*.55,h*t*.45),(w*h*.2,h*t*.82),(0,h*t)],lambda u,v:mul(c,.62) if u==0 else c,n,mat='leaves',ribs=0 if cheap else 7,rib=.16)
def fin(m,shape,r,key,k):
    return dict(r)
def build(out,sub,SHOPS,MAKE,ROUND,hq,hut,info):
    """writes every shop, the HQ and the Cogs' hut to out/sub"""
    textures(); D=os.path.join(out,sub); os.makedirs(D+'/shops',exist_ok=True); I={}; tot=0
    for key,shape,v,title,who,sex,k in SHOPS:
        m=Mesh(); r=MAKE[shape](m,v,k); L=F.leaves('round' if shape in ROUND else 'barn',r['door'],r['trim'])
        N=[dict(name='ShopShell',mesh=m),dict(name='door_origin',pos=(0,0,-.22),kids=[2,3]),dict(name='def_left_door',pos=(-1.5,.03,0),mesh=L[0]),dict(name='def_right_door',pos=(1.5,.03,0),mesh=L[1]),dict(name='VisualDoorRecess')]
        t=write('%s/shops/%s.glb'%(D,key),N,'=../../tex/'); tot+=t; print(key,t,end='; '); I[key]={a:r[a] for a in('w','d','sign')}
    a,b=hut(); print('\nhq',write('%s/%s_hq.glb'%(D,sub),hq(),'=../tex/'),'all shops',tot); write(D+'/hut.glb',[dict(name='Hut',mesh=a)],'=../tex/'); write(D+'/hut_door.glb',[dict(name='HutDoor',mesh=b)],'=../tex/'); json.dump(I,open(info,'w'))
def moondoor(c,band,knob=BRASS,mat='plain'):
    """the door of a hut: 4.6 by 9, with a moon cut in it"""
    d=Mesh(); w,h=4.6,9.0
    for i in range(5): d.box((w*(i+.5)/5,h/2,.05),(w/5-.03,h,.24),mul(c,1 if i%2 else .92),mat,vert=True)
    [d.box((w/2,y,.2),(w-.3,.5,.12),band) for y in(1.3,7.4)]; x=(w/2,5.6)
    d.cyl((x[0],x[1],.17),(x[0],x[1],.19),.8,hexc('2c201d'),n=16); d.cyl((x[0]+.34,x[1]+.12,.19),(x[0]+.34,x[1]+.12,.22),.66,c,n=16); d.ball((w-.5,3.0,.32),.22,knob,8,5); return d
def hqfront(m,wall,roof,post,w=8.6,z=-1.95,mat='planks'):
    """the way into a Toon HQ: a little hall with two doors that swing"""
    m.box((0,4.9,z),(w,9.8,2.7),wall,mat,vert=True); [m.cyl((k*w/2,0,-.6),(k*w/2,9.9,-.6),.45,post,n=8) for k in(-1,1)]
    F.gable(m,w,2.7,9.8,2.8,roof,wall,CREAM,z=-.6,over=.8); swingdoor(m,5.6,7.4,-.55,hexc('3f86c8'),frame=hexc('ffd24a')); woods.board(m,(0,11.3,.55),11.2,2.6); m.box((0,-.2,.5),(8,.5,2.0),hexc('c9a06a'),'planks')
    with m.at(T(0,14.4,-.2)): m.star((0,0),1.7,.3,GOLD); m.star((0,0),2.2,.1,RED)
def paint(out):
    from PIL import Image,ImageDraw,ImageFilter,ImageChops
    N=512; R=random.Random(5)
    def wrap(im,f):     # draws a thing at every edge it hangs over
        for dx in(-N,0,N):
            for dy in(-N,0,N): f(dx,dy)
    def noise(im,n,lo,hi,a,seed):
        q=random.Random(seed); d=ImageDraw.Draw(im,'RGBA')
        for _ in range(n):
            x,y,r=q.random()*N,q.random()*N,q.uniform(lo,hi); v=q.choice((0,255)); wrap(im,lambda dx,dy:d.ellipse((x+dx-r,y+dy-r*.7,x+dx+r,y+dy+r*.7),fill=(v,v,int(v*.8),a)))
        return im
    def blur(im,r): b=Image.new('RGB',(N*3,N*3)); [b.paste(im,(i*N,j*N)) for i in range(3) for j in range(3)]; return b.filter(ImageFilter.GaussianBlur(r)).crop((N,N,2*N,2*N))
    # canvas: a soft weave with a seam and stitches
    c=Image.new('RGB',(N,N),(240,238,232)); noise(c,260,14,60,9,1); c=blur(c,10); d=ImageDraw.Draw(c,'RGBA')
    for i in range(0,N,8):
        for j in range(0,N,8):
            v=R.randint(8,24); d.rectangle((i,j,i+(6 if (i+j)//8%2 else 3),j+(3 if (i+j)//8%2 else 6)),fill=(70,50,40,v))
    d.rectangle((0,N-26,N,N-20),fill=(90,64,50,60)); d.rectangle((0,N-20,N,N-14),fill=(255,255,255,70))
    for i in range(6,N,32): d.rectangle((i,N-40,i+17,N-36),fill=(90,64,50,120))
    c.save(out+'/canvas.png')
    # waffle: four deep pockets each way, browned on the ridges
    w=Image.new('RGB',(N,N),(250,214,150)); noise(w,300,10,42,14,2); w=blur(w,6); d=ImageDraw.Draw(w,'RGBA'); g=N//4
    for i in range(4):
        for j in range(4):
            x,y=i*g,j*g; o=17; q=(x+o,y+o,x+g-o,y+g-o); d.rounded_rectangle((q[0]-5,q[1]-5,q[2]+5,q[3]+5),14,fill=(196,126,58,150)); d.rounded_rectangle(q,12,fill=(214,146,74,255)); d.polygon([(q[0],q[1]+8),(q[0]+8,q[1]),(q[2]-4,q[1]),(q[2]-22,q[1]+24),(q[0]+24,q[1]+24),(q[0]+24,q[3]-22),(q[0],q[3]-4)],fill=(168,102,44,170)); d.polygon([(q[2],q[3]-8),(q[2]-8,q[3]),(q[0]+6,q[3]),(q[0]+24,q[3]-18),(q[2]-18,q[3]-18),(q[2]-18,q[1]+24),(q[2],q[1]+6)],fill=(246,196,120,170))
    for i in range(4): [d.line(((0,i*g+3),(N,i*g+3)),fill=(255,240,196,150),width=5),d.line(((i*g+3,0),(i*g+3,N)),fill=(255,240,196,150),width=5)]
    noise(w,420,1.5,5,26,3); w=blur(w,1.1); w.save(out+'/waffle.png')
    # cake: the browned face of a pancake
    k=Image.new('RGB',(N,N),(246,214,164)); noise(k,240,26,90,12,4); k=blur(k,14); d=ImageDraw.Draw(k,'RGBA'); q=random.Random(8)
    for _ in range(150): x,y,r=q.random()*N,q.random()*N,q.uniform(5,30); wrap(k,lambda dx,dy:d.ellipse((x+dx-r,y+dy-r*.85,x+dx+r,y+dy+r*.85),fill=(206,140,74,42)))
    k=blur(k,5); d=ImageDraw.Draw(k,'RGBA')
    for _ in range(420): x,y,r=q.random()*N,q.random()*N,q.uniform(1.5,5); wrap(k,lambda dx,dy:(d.ellipse((x+dx-r,y+dy-r,x+dx+r,y+dy+r),fill=(168,102,50,70)),d.arc((x+dx-r,y+dy-r,x+dx+r,y+dy+r),20,160,fill=(255,238,200,120),width=1)))
    blur(k,.8).save(out+'/cake.png')
if __name__=='__main__': paint(sys.argv[1])
