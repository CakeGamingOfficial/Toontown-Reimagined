"""The Acorn Acres buildings, the hollow log tunnel and the trolley. Fronts face +z, one unit is a foot.
python places.py "<project>/assets/neighborhoods/acorn_playground" """
import sys,os,json
HERE=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,HERE)
from woods import *
OUT=sys.argv[1]; info={}; R=random.Random(5)
def save(name,m,scale,door=0,labels=()):
    s=Mesh()
    with s.at(S(1/scale)): s.merge(m)
    nodes=[dict(name=name,mesh=s)]
    for title,at,leaf in LEAVES:
        d=Mesh()
        with d.at(S(1/scale)): d.merge(leaf)
        nodes.append(dict(name=title,mesh=d,pos=[v/scale for v in at]))
    LEAVES[:]=[]
    print(name,write(os.path.join(OUT,name+'.glb'),nodes,'ROOM')); info[name]=dict(door=door,label=[dict(p=p,t=t,w=w,h=h,c=list(c)) for p,t,w,h,c in labels])
CREAM=(1,.95,.8)
def doorstep(m,z,w):
    m.box((0,-.2,z+.6),(w,.7,2.6),hexc('c9a06a'),'planks')
def steps_flowers(m,z,x):
    for k in(-1,1):
        with m.at(T(k*x,0,z)):
            m.lathe([(1.0,0),(1.35,1.5),(1.5,1.6),(1.1,1.7),(0,1.7)],hexc('c8643a'),10)
            for i in range(6): a=i*1.05; m.ball((.75*math.sin(a),2.2+.35*(i%2),.75*math.cos(a)),(.55,.45,.55),[GOLD,PINK,WHITE][i%3],7,5)
            m.ball((0,2.2,0),(1.1,.8,1.1),GREEN,8,5)
# --- Toon HQ: an acorn -----------------------------------------------------
m=Mesh()
m.lathe([(9.6,-.5),(11.4,2.5),(12.7,6.5),(13.1,10.5),(12.6,15)],lambda i,j:mix(NUT,(255,220,150),.10 if (j//2)%2 else 0),32)
m.lathe([(12.2,13.6),(15.2,14.2),(15.6,15.6),(14.6,18.6),(12.0,22.0),(8.0,24.8),(3.6,26.3),(0,26.6)],CAPC,32,mat='cap')
m.tube([(0,26,0),(.4,28.6,0),(1.6,30.8,0),(2.9,31.8,0)],[1.5,1.2,1.0,1.1],mul(CAPC,.82),10)
m.slab([(5.4*math.cos(math.pi*k/12),5.6+5.4*math.sin(math.pi*k/12)) for k in range(13)]+[(-5.4,0),(5.4,0)],9,13.6,hexc('d8873a'),hexc('c07430'))
swingdoor(m,6.4,8.6,13.75,hexc('3f86c8'),frame=hexc('ffd24a')); doorstep(m,13.9,9)
for a in(-52,52,128,180,-128):
    with m.at(RY(a)@T(0,7.4,12.75)): window(m,X(),2.1)
board(m,(0,13.6,14.6),13,3.4)
with m.at(T(0,20.0,14.4)@RX(-42)): m.star((0,0),2.6,.3,GOLD); m.star((0,0),3.3,.1,RED)
for k in(-1,1): m.cyl((k*5.6,11.9,13.4),(k*5.6,15.4,14.4),.35,BARK,n=6)
steps_flowers(m,14.6,6.9)
save('acorn_hq',m,16,13.9,[((0,13.6,15.05),'TOON HQ',10.5,2.5,CREAM)])
# --- Gag Shop: a mushroom --------------------------------------------------
m=Mesh()
m.lathe([(11.2,-.5),(10.2,2),(9.4,6),(9.6,11),(11,14)],lambda i,j:mix(STEM,(232,206,160),.5 if j%4==0 else 0),28)
m.lathe([(11,13.6),(19.4,12.6)],mul(STEM,.82),32); m.lathe([(18,12.7),(19.6,12.7),(20.2,14.2),(18.6,18),(14.6,21.8),(8.6,24.6),(3,25.6),(0,25.7)],RED,32)
for i,(a,y,r,s) in enumerate(((14,17.0,18.6,2.4),(-34,18.6,17.3,2.9),(58,18.2,17.6,2.7),(100,16.6,18.9,2.1),(146,18.8,17.0,3.0),(200,17.4,18.3,2.4),(248,18.4,17.4,2.8),(292,16.8,18.7,2.2),(30,22.4,12.6,2.3),(-70,22.8,11.8,2.5),(170,22.6,12.2,2.3),(-12,24.2,8.4,1.6))):
    r=20.2*math.sqrt(1-((y-13.2)/12.5)**2)
    with m.at(RY(a)@T(0,y,r-.12)@RX(-math.degrees(math.atan2((y-13.2)/156,r/408)))): m.ball((0,0,0),(s,s,.55),WHITE,14,6)
m.slab([(5*math.cos(math.pi*k/12),5.4+5*math.sin(math.pi*k/12)) for k in range(13)]+[(-5,0),(5,0)],7,11.6,hexc('f0c65e'),hexc('d8a63e'))
swingdoor(m,6.2,8.4,11.75,hexc('8a55b8'),frame=hexc('ffb03a')); doorstep(m,11.9,8.6)
for a in(-56,56,140,-140):
    with m.at(RY(a)@T(0,6.8,9.6)): window(m,X(),2.0,hexc('e07a30'))
with m.at(T(0,14.2,20.4)): board(m,(0,0,0),12.6,3.2)
# a cream pie on top
with m.at(T(0,25.2,0)@RZ(7)):
    m.lathe([(2.8,0),(4.4,1.8),(4.7,1.9),(4.6,2.3),(4.0,2.4)],hexc('c9d3dc'),20); m.lathe([(4.3,2.0),(4.5,2.7),(3.9,3.1)],hexc('e8a850'),20)
    for i in range(9): a=i*.698; m.ball((2.9*math.sin(a),3.3,2.9*math.cos(a)),(1.2,.95,1.2),WHITE,9,6)
    m.ball((0,3.9,0),(2.4,1.5,2.4),WHITE,12,7); m.ball((0,5.6,0),(.95,.95,.95),RED,10,7); m.tube([(0,6.3,0),(.2,7.2,0),(.8,7.9,0)],.1,GREEN,5)
steps_flowers(m,12.6,6.6)
save('acorn_gag_shop',m,16,11.9,[((0,14.2,20.85),'GAG SHOP',10.4,2.3,CREAM)])
# --- Clothing Shop: a stump under a leaf roof ------------------------------
m=Mesh()
m.lathe([(13.6,-.5),(11.8,1.6),(10.8,5),(10.6,14.5)],BARK,24,mat='bark')
for k in range(5):
    a=math.radians(72*k+36); m.tube([(9.5*math.sin(a),2.4,9.5*math.cos(a)),(13.4*math.sin(a),.9,13.4*math.cos(a)),(16.4*math.sin(a),-.5,16.4*math.cos(a))],[2.2,1.5,.7],BARK,8)
m.slab([(4.9*math.cos(math.pi*k/12),5.4+4.9*math.sin(math.pi*k/12)) for k in range(13)]+[(-4.9,0),(4.9,0)],8,12.6,TAN,mul(TAN,.8))
swingdoor(m,6.0,8.4,12.75,hexc('e0608a'),frame=hexc('fff0cf')); doorstep(m,12.9,8.4)
for a in(-54,54,145,-145):
    with m.at(RY(a)@T(0,7,10.7)): window(m,X(),2.0,hexc('fff0cf'))
for lay,(n,L,w,y,d,c0) in enumerate(((12,18.5,5.6,16.6,3.9,0),(9,13.2,4.8,18.8,2.6,2),(7,8.4,3.6,20.6,1.4,3))):
    for i in range(n):
        if lay==0 and i==0: continue      # the sign goes here
        with m.at(RY((i+.5*lay)*360/n)@T(0,y,0)): leafblade(m,L,w,d,FALL[(i*2+c0)%5] if i%4 else MOSS,1.4)
m.lathe([(10.7,13.5),(13,14.2),(9,17.4),(0,19.6)],mul(BARK,.75),20)
# a spool of thread, and the needle
with m.at(T(0,20.4,0)@RZ(-8)):
    m.lathe([(0,0),(3.2,0),(3.2,.8),(2.3,1.0)],TAN,18); m.lathe([(2.4,.9),(2.65,1.3),(2.4,1.7),(2.65,2.1),(2.4,2.5),(2.65,2.9),(2.4,3.3),(2.65,3.7),(2.4,4.1),(2.65,4.5),(2.4,4.9)],lambda i,j:hexc('f0609a') if i%2 else hexc('d84784'),18); m.lathe([(2.3,4.9),(3.2,5.1),(3.2,5.9),(1,5.95),(0,5.9)],TAN,18)
    m.cyl((-4.4,-.6,3.0),(4.2,8.2,2.9),.24,hexc('dfe6ee'),r2=.16,n=7); m.tube([(2.4,3.2,1.5),(4.2,4.4,2.6),(5.2,6.6,3.0),(4.2,8.1,2.9)],.15,hexc('f0609a'),5)
with m.at(T(0,13.7,15.4)): board(m,(0,0,0),12.6,3.2)
for k in(-1,1): m.cyl((k*5.4,13.9,15.2),(k*5.2,12.0,10.5),.3,BARK,n=6)
steps_flowers(m,13.6,6.5)
save('acorn_clothing_shop',m,16,12.9,[((0,13.7,15.85),'CLOTHING',10.4,2.3,CREAM)])
# --- Pet Shop: a birdhouse -------------------------------------------------
m=Mesh(); BLUE_=hexc('69b7d8'); W,D,H_,G=10.0,8.6,14.0,24.5
prof=[(-W,-.5),(W,-.5),(W,H_),(0,G),(-W,H_)]
m.slab(prof,-D,D,BLUE_,mul(BLUE_,.9),mat='planks')
for s in(-1,1):
    a=(s*(W+3.6),H_-3.8); b=(0,G+.9); n=(s*.72,.69); th=1.1
    q=[a,b,(b[0],b[1]+th*1.5),(a[0]+n[0]*th,a[1]+n[1]*th)]; q=q if s>0 else q[::-1]
    m.slab(q,-D-3.2,D+3.2,hexc('e8643a'),hexc('d8552f'),mat='planks')
m.cyl((0,G+1.9,-D-3.6),(0,G+1.9,D+3.6),.75,BARK,n=9)
for x in(-W,W): m.box((x,6.6,D),(1.5,14.2,1.5),hexc('fff0cf')); m.box((x,6.6,-D),(1.5,14.2,1.5),hexc('fff0cf'))
swingdoor(m,6.4,8.4,D+.95,hexc('5aa64f'),frame=hexc('fff0cf')); doorstep(m,D+1.1,8.8)
with m.at(T(0,18.2,D+.05)):
    m.ball((0,0,.05),(2.9,2.9,.15),INKY,20,4); m.ring((0,0,.2),3.0,.55,hexc('fff0cf'),20,7,'z'); eyes(m,(0,.3,.4),1.15,1.0); m.lathe([(0,0)],WHITE,3) if False else None
    m.cyl((0,-3.9,-.2),(0,-3.9,3.4),.38,BARK,n=8)
    with m.at(T(0,-1.0,.35)@RX(90)): m.cyl((0,0,0),(0,1.5,0),.7,GOLD,r2=.05,n=8)
for k in(-1,1):
    with m.at(T(k*6.9,7.2,D+.1)): window(m,X(),1.7,hexc('fff0cf'))
    with m.at(RY(k*90)@T(0,7.2,W+.1)): window(m,X(),2.2,hexc('fff0cf'))
# a bird on the ridge
with m.at(T(0,G+2.5,D-1)@RY(24)):
    m.ball((0,2.0,0),(1.7,1.8,2.2),RED,12,8); m.ball((0,4.2,.9),(1.35,1.3,1.35),RED,12,8); m.ball((0,1.6,1.0),(1.25,1.3,1.4),hexc('ffe0a8'),10,7); eyes(m,(0,4.5,2.0),.75,.75)
    with m.at(T(0,3.9,2.0)@RX(90)): m.cyl((0,0,0),(0,1.0,0),.42,GOLD,r2=.04,n=7)
    m.slab([(-.9,-.2),(.9,-.2),(1.3,3),(0,3.4),(-1.3,3)],-.2,.1,mul(RED,.85)) if False else m.ball((0,2.4,-2.8),(1.0,.35,1.8),mul(RED,.86),8,5)
    m.star((0,5.9),.01,.9,RED); m.ball((0,5.6,.6),(.3,.8,.5),RED,7,5)
board(m,(0,11.9,D+2.2),12.4,3.0)
for k in(-1,1): m.box((k*5,11.9,D+1),(.6,1.2,2.4),BARK)
steps_flowers(m,D+1.8,7.9)
save('acorn_pet_shop',m,16,D+1.1,[((0,11.9,D+2.65),'PET SHOP',10.2,2.1,CREAM)])
# --- the hollow log --------------------------------------------------------
def tunnel(closed):
    m=Mesh(); cy=5.6; Ro,Ri=13.4,10.2; N=40
    def ring(r,z,k): a=2*math.pi*k/N; w=1+.025*math.sin(5*a+1)+.02*math.sin(9*a); return (r*w*math.sin(a),max(-.6,cy+r*w*math.cos(a)),z)
    for k in range(N):
        for a,b in((0,-5),(-5,-10),(-10,-16)): m.poly([ring(Ro,b,k),ring(Ro,a,k),ring(Ro,a,k+1),ring(Ro,b,k+1)],BARK,'bark',uv=[(b/9,k/N*6),(a/9,k/N*6),(a/9,(k+1)/N*6),(b/9,(k+1)/N*6)])
        for r0,r1,c in((Ri,10.9,mul(TAN,.8)),(10.9,11.6,TAN),(11.6,12.2,mul(TAN,.84)),(12.2,12.9,TAN),(12.9,Ro,BARK)): m.poly([ring(r0,0,k),ring(r1,0,k),ring(r1,0,k+1),ring(r0,0,k+1)][::-1],c)
        for a,b,c,d in((0,-5,hexc('b98050'),hexc('8a5a36')),(-5,-12,hexc('8a5a36'),hexc('5a3a26'))): m.poly([ring(Ri,a,k),ring(Ri,b,k),ring(Ri,b,k+1),ring(Ri,a,k+1)],[c,d,d,c])
    # the room behind it, where the way turns left
    A,B,C=hexc('5a3a26'),hexc('432b1d'),hexc('140c08'); w=10.2; top_=16.2; FX,FY=33,11; z0,z1=-12,-28
    def quad(p,cs):
        for q,c in((p,cs),(p[::-1],cs[::-1])): m.poly(q,c)
    quad([(-w,0,z0),(-w,0,z1),(-w,top_,z1),(-w,top_,z0)],[A,B,B,A]); quad([(-w,0,z1),(FX,0,z1),(FX,FY,z1),(-w,top_,z1)],[B,C,C,B]); quad([(w,0,z0),(FX,0,z0-1),(FX,FY,z0-1),(w,top_,z0)],[A,C,C,A]); quad([(FX,0,z0),(FX,0,z1),(FX,FY,z1),(FX,FY,z0)],[C]*4)
    quad([(-w,top_,z0),(w,top_,z0),(FX,FY,z0),(FX,FY,z1),(-w,top_,z1)],[A,A,C,C,B])
    f=lambda x:mix(hexc('8f6238'),C,min(1,max(0,(x-w)/22)))
    quad([(-w,.02,z1),(-w,.02,z0),(w,.02,z0),(w,.02,z1)],[B,hexc('8f6238'),hexc('8f6238'),B]); quad([(w,.02,z1),(w,.02,z0),(FX,.02,z0),(FX,.02,z1)],[B,B,C,C])
    m.poly([(-w+.6,.03,z0),(-w+.6,.03,1.5),(w-.6,.03,1.5),(w-.6,.03,z0)][::1],[hexc('8f6238'),hexc('e2b87a'),hexc('e2b87a'),hexc('8f6238')],'path',flat=True)
    # a hill of leaves over the lot
    q=random.Random(4); cx,cz,rx,ry,rz=12,-22,36,26,16.5
    U,V=84,26; e=lambda a,b:(cx+rx*math.cos(b)*math.sin(a),-1+ry*math.sin(b),cz+rz*math.cos(b)*math.cos(a))
    for i in range(U):
        for j in range(V):
            a0,a1,b0,b1=i*2*math.pi/U,(i+1)*2*math.pi/U,j*math.pi/2/V,(j+1)*math.pi/2/V; c=e((a0+a1)/2,(b0+b1)/2)
            if c[2]>cz and math.hypot(c[0],c[1]-cy)<11.9: continue      # the log goes in here
            m.poly([e(a0,b0),e(a1,b0),e(a1,b1),e(a0,b1)],mix(hexc('8fae46'),hexc('b98a3a'),.5+.5*math.sin(j*.7+i*.31)))
    for i in range(46):
        a=q.uniform(0,6.28); e=q.uniform(.05,1.35); p=(cx+rx*math.cos(e)*math.sin(a),-1+ry*math.sin(e),cz+rz*math.cos(e)*math.cos(a)); r=q.uniform(3.4,5.6)
        if p[2]+r>-3.5 and abs(p[0])<19 and p[1]<21 or p[2]>cz and math.hypot(p[0],p[1]-cy)<11+r: continue
        if math.sqrt(max(0,-w-p[0],p[0]-FX)**2+max(0,p[1]-(top_ if p[0]<w+4 else FY+3))**2+max(0,z1-p[2],p[2]-z0)**2)<r*.92: continue
        puff(m,p,r,FALL[i%5])
    for x,z,s,c in((-15.6,-1.5,3.4,RED),(16.2,-1.2,2.8,FALL[1])): mushroom(m,T(x,0,z),s,c)
    acorn(m,T(15.6,-.4,1.8)@RZ(24),3.2,True)
    # a branch stub, and the sign on its two ropes
    m.tube([(9.6,14.6,-6),(13.4,18.6,-6.6),(14.2,21.4,-6)],[1.9,1.4,1.1],BARK,8); puff(m,(14.6,23,-6),3.6,FALL[1])
    for a in(-.9,-.62,.7,1.0): p=(Ro*math.sin(a),cy+Ro*math.cos(a),-1.6); puff(m,p,2.1,FALL[int(a*10)%5])
    for k in(-1,1): m.cyl((k*6.6,17.0,-1.0),(k*6.6,21.6,.4),.5,BARK,n=7)
    board(m,(0,20.4,1.0),18.5,4.0)
    if closed:
        for y,t in((3.0,7),(7.4,-6),(11.4,5)):
            with m.at(T(0,y,.5)@RZ(t)): m.box((0,0,0),(22.4 if y<9 else 18.5,1.9,.6),TAN,'planks'); [m.ball((k*(9.4 if y<9 else 7.8),0,.35),.28,INKY,6,4) for k in(-1,1)]
    save('acorn_tunnel_closed' if closed else 'acorn_tunnel',m,1,0,[((0,20.4,1.5),'',16,2.7,CREAM)])
tunnel(False); tunnel(True)
# --- the trolley: an acorn cap on wheels -----------------------------------
m=Mesh(); CAR,TRIM=hexc('d8492f'),hexc('ffc933')
m.box((0,1.05,0),(12.4,.7,5.8),BARK); m.box((0,1.45,0),(12.0,.12,5.6),TAN,'planks')
for x in(-3.9,3.9):
    for z in(-2.3,2.3):
        with m.at(T(x,.72,z)@RX(90)): m.cyl((0,-.22,0),(0,.22,0),.86,INKY,n=16); m.cyl((0,-.3,0),(0,.3,0),.42,TRIM,n=10)
m.box((0,2.9,-2.7),(12,2.9,.3),CAR); m.box((0,4.4,-2.7),(12.2,.3,.45),TRIM)
for x in(-5.9,5.9): m.box((x,2.9,0),(.3,2.9,5.6),CAR); m.box((x,4.4,0),(.45,.3,5.8),TRIM)
m.box((0,2.2,.9),(11,.5,2.0),TAN,'planks'); m.box((0,3.5,-.1),(11,2.0,.3),TAN,'planks'); m.box((0,1.6,.2),(10.6,1.0,1.0),BARK)
for x in(-5.8,5.8):
    for z in(-2.6,2.6): m.cyl((x,1.4,z),(x,8.0,z),.2,TRIM,n=8)
    with m.at(T(x*1.04,3.0,0)@RY(90 if x>0 else -90)): m.star((0,0),1.1,.05,GOLD)
for i,(k,y) in enumerate(((1.0,7.7),(1.03,8.2),(.94,9.1),(.72,10.0),(.38,10.6))): 
    if i: 
        a,b=prev; n=28; e=lambda r,h,j:(6.9*r*math.sin(2*math.pi*j/n),h,3.7*r*math.cos(2*math.pi*j/n))
        for j in range(n): m.poly([e(a,b,j),e(a,b,j+1),e(k,y,j+1),e(k,y,j)],CAPC,'cap',uv=[(j/2,b/3),((j+1)/2,b/3),((j+1)/2,y/3),(j/2,y/3)])
    prev=(k,y)
m.ball((0,10.4,0),(2.7,.5,1.5),CAPC,12,5); m.tube([(0,10.7,0),(.2,11.4,0),(.9,11.9,0)],.32,mul(CAPC,.8),7)
m.box((0,7.6,0),(13.0,.3,6.6),mul(NUT,.95))
for i in range(7): m.ball((-5.4+1.8*i,7.4,3.35),.26,[hexc('ffe070'),hexc('a8e07a')][i%2],7,5)
save('acorn_trolley',m,4)
json.dump(info,open(os.path.join(OUT,'acorn_places.json'),'w'),separators=(',',':'))
