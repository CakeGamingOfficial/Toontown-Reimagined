"""The models of The Pressure Point, the mini-boss behind the DRAIN & GAIN door of Pipeline Pass.
python build.py "<assets/cog_nation>"     Panda's Python will do. Run paint.py first. Add names to make only those.
Writes steam_*.glb there and his head in assets/cogs/heads. Everything stands on its origin and looks along +Z, and the rooms
are made the way strongholds.py makes its own: -Z is towards the lift. scenes/battle/steam_show.gd works the named parts."""
import sys,os,random
H_=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,os.path.join(H_,'..','pipeline_pass'))
from lost_things import *
import lost_things
from strongholds import *
import strongholds
OUT_=sys.argv[1]
for k,f,t in(('siron','steam_iron.png',6.0),('sbrick','steam_brick.png',8.0),('sface','steam_face.png',1.0),('sdial','steam_dial.png',1.0),('ssign','steam_signs.png',1.0)): TEX[k]={'file':f,'tile':t}
COPPER,COPD,SOOT,BONE,VALVE=hexc('cf7a42'),hexc('8d4b2a'),hexc('34313a'),hexc('f1ead2'),hexc('d23a2e'); EMBER=hexc('ffb45a'); WOOD1=hexc('b07a44')
def save(name,nodes,out=None,tex='=tex/'): print(name,write('%s/%s.glb'%(out or OUT_,name),nodes,tex))
def one(name,m): save(name,[dict(name='M',mesh=m)])
def disc(m,x,r,mat,n=28,col=WHITE):
    """a round picture that looks along +Z"""
    with m.at(x): m.poly([(r*math.sin(-2*PI*i/n),r*math.cos(-2*PI*i/n),0) for i in range(n)],col,mat,flat=True,uv=[(.5+.5*math.sin(-2*PI*i/n),.5-.5*math.cos(-2*PI*i/n)) for i in range(n)])
def wheel(m,x,r,c=VALVE,t=.16):
    """a hand wheel, flat on to +Z"""
    with m.at(x): 
        m.ring((0,0,0),r,r*t,c,16,6,'z'); m.ball((0,0,0),(r*.24,r*.24,r*.2),BRASS,10,6)
        for k in range(4):
            with m.at(RZ(45+k*90)): m.box((0,r*.5,0),(r*.17,r,r*.13),mul(c,.82),bev=0)
def needle():
    m=Mesh(); m.slab([(-.07,-.2),(.07,-.2),(.02,.74),(-.02,.74)],.05,.1,hexc('b3241c')); m.ball((0,0,.06),(.14,.14,.09),INK,10,6); return m
def gauge(m,x,r,back=.35):
    with m.at(x@S(r)): m.cyl((0,0,-back),(0,0,0),1.14,BRASS,n=26); m.ring((0,0,.02),1.07,.12,COPPER,26,7,'z'); disc(m,T(0,0,.02),1.0,'sdial')
def sign(m,x,k,w):
    """one of the four signs on the sheet"""
    h=w/2; u,v=(k%2)*.5,(k//2)*.5
    with m.at(x): m.box((0,0,-.12),(w+.3,h+.3,.24),SOOT,bev=0); m.poly([(-w/2,-h/2,.03),(w/2,-h/2,.03),(w/2,h/2,.03),(-w/2,h/2,.03)],WHITE,'ssign',flat=True,uv=[(u,v+.5),(u+.5,v+.5),(u+.5,v),(u,v)])
# ================================ him
def hat():
    """a chimney, and he has never taken it off. The foot of the brim is the origin."""
    m=Mesh(); m.lathe([(.80,0),(1.10,.03),(1.10,.12),(.66,.15)],SOOT,16); m.lathe([(.60,.12),(.55,.95)],hexc('8f97a8'),14); m.lathe([(.605,.16),(.595,.42)],COPPER,14); m.lathe([(.55,.92),(.74,1.0),(.74,1.16),(.60,1.18),(.50,1.16),(.44,.7),(0,.7)],SOOT,16); [m.ball((.6*math.sin(a),.29,.6*math.cos(a)),(.05,.05,.05),BRASS,6,4) for a in(2*PI*k/10 for k in range(10))]; return m
def skin(m):
    """a Cog's paint doesn't repeat its picture, so everything has to fit inside it once"""
    for k,g in m.parts.items():
        g[2]=[((math.atan2(-p[0],-p[2])/(2*PI)+.5)*1.0,1-max(0,min(1,(p[1]+.05)/2.1))) for p in g[0]] if k=='siron' else [(.5+u*.3,.5+v*.3) for u,v in g[2]]
    return m
def head():
    f=Mesh(); iron=Mesh(); trim=Mesh(); n=8; A0=68.0; prof=[(.70,0),(.83,.30),(.88,.80),(.85,1.25),(.76,1.62)]
    for i in range(len(prof)-1):
        for j in range(n):
            a,b=[math.radians(-A0+2*A0*(j+e)/n) for e in(0,1)]; (r0,y0),(r1,y1)=prof[i],prof[i+1]; V=[(r0*math.sin(a),y0,r0*math.cos(a)),(r0*math.sin(b),y0,r0*math.cos(b)),(r1*math.sin(b),y1,r1*math.cos(b)),(r1*math.sin(a),y1,r1*math.cos(a))]
            f.poly(V,WHITE,'sface',flat=True,uv=[((j+e)/n,1-y/1.62) for e,y in((0,y0),(1,y0),(1,y1),(0,y1))])
    TEX['siron']['tile']=1.5; iron.lathe(prof,WHITE,14,'siron',arc=(A0,360-A0)); iron.lathe([(.76,1.62),(.62,1.84),(0,1.98)],hexc('a3abba'),14); TEX['siron']['tile']=6.0
    trim.ring((0,.02,0),.73,.075,COPPER,20,6); trim.ring((0,1.62,0),.79,.07,COPPER,20,6)
    for s in(-1,1): trim.cyl((s*.8,1.0,-.05),(s*1.06,1.0,-.05),.15,COPPER,n=10); wheel(trim,T(s*1.1,1.0,-.05)@RY(90*s),.36); trim.tube([(s*.5,1.7,-.45),(s*.72,1.95,-.6),(s*.72,2.3,-.62)],.09,COPPER,8); trim.cyl((s*.72,2.28,-.62),(s*.72,2.42,-.62),.14,BRASS,n=10)
    # the door of the furnace is his mouth
    with trim.at(T(0,.36,.80)):
        trim.box((0,0,.0),(1.10,.58,.16),SOOT,bev=0); trim.poly([(-.50,-.24,.085),(.50,-.24,.085),(.50,.24,.085),(-.50,.24,.085)],[hexc('ff8a2e'),hexc('ff8a2e'),hexc('ffd76a'),hexc('ffd76a')],flat=True)
        for a,b,w,h in((0,.29,1.24,.11),(0,-.29,1.24,.11),(-.57,0,.11,.66),(.57,0,.11,.66)): trim.box((a,b,.10),(w,h,.16),hexc('5b6070'),bev=.02)
        for k in range(6): x=-.42+k*.168; plate(trim,[(x-.07,.25),(x+.07,.25),(x+.045,.03),(x-.045,.03)],.09,.17,BONE)
        for k in range(5): x=-.336+k*.168; plate(trim,[(x-.07,-.25),(x+.07,-.25),(x+.045,-.06),(x-.045,-.06)],.09,.17,BONE)
        for v in(.16,-.16): trim.box((-.65,v,.12),(.14,.12,.14),BRASS,bev=.02)
        trim.box((.66,0,.15),(.10,.26,.10),BRASS,bev=.02); [trim.ball((a*.57,b*.29,.19),(.045,.045,.03),BRASS,6,4) for a in(-1,1) for b in(-1,1)]
    # a tap for a nose, and it drips
    trim.cyl((0,.86,.84),(0,.86,1.12),.085,BRASS,n=10); trim.ball((0,.86,1.13),(.12,.12,.12),BRASS,10,6); trim.cyl((0,.86,1.15),(0,.72,1.17),.075,BRASS,n=10); trim.cyl((0,.94,1.13),(0,1.04,1.13),.04,BRASS,n=6); trim.box((0,1.06,1.13),(.30,.06,.09),VALVE,bev=0)
    save('pressure_point',[dict(name='Face',mesh=f),dict(name='Iron',mesh=skin(iron)),dict(name='Trim',mesh=skin(trim)),dict(name='Hat',mesh=skin(hat()),matrix=[math.cos(.11),math.sin(.11),0,0,-math.sin(.11),math.cos(.11),0,0,0,0,1,0,0,1.76,0,1])],OUT_+'/../cogs/heads','=../../cog_nation/tex/')
def parts_gauge(): m=Mesh(); gauge(m,X(),1.0); save('steam_gauge',[dict(name='Dial',mesh=m),dict(name='Needle',mesh=needle(),pos=(0,0,.03))])
# ================================ the rooms
def brickroom(w,d,h,dark): r=Room(w,d,h,dark); return r
def pipes(r,pts,rad,c=COPPER): m=Mesh(); joints(m,pts,rad,c); r.put('Pipes',m)
def crate_mop(m,x,c):
    """a mop, head up, drying"""
    with m.at(x):
        m.cyl((0,-4.2,0),(0,1.0,0),.13,WOOD1,n=7); m.box((0,1.05,0),(1.5,.35,.5),hexc('7c8698'),bev=.05)
        for k in range(7): a=-.66+k*.22; m.cyl((a,1.1,.1),(a*1.25,-.9-.25*(k%3),.42),.13,c,r2=.17,n=6)
def lobby():
    r=brickroom(20,16,20,.60); [r.lamp(x,15,z) for x in(-9,9) for z in(-6,7)]; r.lights+=[(0,8,-13,(1,.55,.25),.9),(-17,5,-4,(1,.5,.2),.8),(17,5,-4,(1,.5,.2),.8)]; r.shell('sbrick','iron4','siron'); [r.hang(x,14.5,z) for x in(-9,9) for z in(-6,7)]
    m=Mesh()
    for e in(-1,1): m.box((e*4.1,6.2,0),(8.0,12.4,.9),(120,126,140)); m.brace(T(e*4.1,.2,.5),7.2,6.4,WHITE,False); m.box((e*4.1,6.9,.5),(8.0,.8,.5),BRASS); m.cyl((e*1.4,7.8,.6),(e*1.4,10,.6),.25,BRASS,n=8)
    r.put('Exit',m,T(0,0,16.2)@RY(180)); m=Mesh(); stripes(m,-8,8,12.0,14.6,.06,9); stripes(m,-8,8,-14.6,-12.0,.06,9); r.put('Floor',m)
    for s in(-1,1):
        for y,c,q in((17.6,COPPER,.8),(15.4,hexc('5f9088'),.55)): pipes(r,[(s*19,y,15.2),(s*19,y,-15.0)],q,c)
        pipes(r,[(s*18.6,0,-14.0),(s*18.6,17.6,-14.0)],.9); pipes(r,[(s*12.6,19,-14.4),(s*12.6,16.6,-14.4),(s*18.6,16.6,-14.4)],.6)
        m=Mesh()                            # the pumps, which are bigger than anybody needs
        m.sheets((0,1.0,0),(8.4,2.0,6.0),WHITE,'siron',3.0); m.lathe([(2.7,2.0),(3.0,3.0),(3.0,7.0),(2.5,8.4),(1.0,9.2),(0,9.3)],COPPER,18); [m.ring((0,y,0),3.03,.16,BRASS,20,6) for y in(3.1,5.0,7.0)]; m.cyl((0,9.2,0),(0,12.4,0),.55,BRASS,n=10); m.cyl((0,12.2,0),(0,12.6,0),.9,COPPER,n=12)
        plate(m,[(-1.0,2.3),(1.0,2.3),(1.0,4.3),(-1.0,4.3)],2.9,3.15,SOOT); [m.box((e,3.3,3.2),(.16,1.9,.12),EMBER if k%2 else hexc('ff7a2c'),bev=0) for k,e in enumerate((-.66,-.33,0,.33,.66))]
        gauge(m,T(0,6.1,3.15),.95); m.merge_needle=None
        with m.at(T(0,6.1,3.18)@RZ(-80*s)@S(.95)): m.merge(needle())
        r.put('Pumps',m,T(s*15.6,0,-7.0)@RY(-90*s)); w=Mesh(); gear(w,(0,0,0),2.6,BRASS,12,.7); wheel(w,T(0,0,.9),1.3); r.parts['Spin%s'%('L' if s<0 else 'R')]=w
    # mops on the hot pipe, where somebody hung them up with care
    m=Mesh(); m.cyl((-7.5,0,0),(7.5,0,0),.5,COPPER,n=12); [m.cyl((e,0,0),(e,0,-1.4),.3,BRASS,n=8) for e in(-7,0,7)]
    for k,c in enumerate((hexc('e6e0cf'),hexc('f0b04a'),hexc('7fb4c8'),hexc('e6e0cf'))): crate_mop(m,T(-5.4+k*3.6,.4,.5)@RZ((-4,5,-2,7)[k]),c)
    r.put('Mops',m,T(-17.6,9.6,6.4)@RY(90)); m=Mesh(); sign(m,X(),0,9.0); r.put('Signs',m,T(19.75,10.6,6.2)@RY(-90),True); m=Mesh(); sign(m,X(),2,7.4); r.put('Signs',m,T(-19.75,14.6-.4,6.4)@RY(90),True) if 0 else None
    m=Mesh(); sign(m,X(),3,8.4); r.put('Signs',m,T(-13.9,8.4,-15.7)@S(.95),True); m=Mesh(); sign(m,X(),1,8.4); r.put('Signs',m,T(13.9,8.4,-15.7)@S(.95),True)
    for s in(1,):
        m=Mesh(); m.sheets((0,1.5,0),(9,.7,2.6),WHITE,'siron',2.6); m.box((0,3.9,-1.1),(9,3.0,.5),COPD); [m.box((e,.7,0),(.8,1.4,2.2),SOOT) for e in(-3.6,3.6)]; r.put('Trim',m,T(s*17.8,0,6.2)@RY(-90*s))
    b=Mesh(); b.lathe([(.9,0),(1.2,1.7),(1.1,1.7),(.85,.5),(0,.5)],hexc('9fb4bf'),14); r.put('Trim',b,T(-11.5,0,11.8)); b=Mesh(); b.lathe([(.9,0),(1.2,1.7),(1.1,1.7),(.85,.5),(0,.5)],VALVE,14); r.put('Trim',b,T(-8.6,0,12.6))
    wh=[(k,r.parts.pop(k)) for k in('SpinL','SpinR')]; keep=r.save
    # the wheels turn, so each one hangs on a place of its own
    for k,m in wh: r.parts[k]=m
    spots={'SpinL':(-15.6,8.0,-1.4),'SpinR':(15.6,8.0,-1.4)}; save_room(r,'steam_lobby',spots,90)
def save_room(r,name,spots={},turn=0):
    D=r.d; kit=[]
    for k,m in r.parts.items():
        n=dict(name=k,mesh=m)
        if k in spots:
            x,y,z=spots[k][:3]; t=math.radians(spots[k][3] if len(spots[k])>3 else (turn if x<0 else -turn)); c,s=math.cos(t),math.sin(t); n['matrix']=[c,0,-s,0,0,1,0,0,s,0,c,0,x,y,z,1]
        kit.append(n)
    kit+=[dict(name=k,pos=p) for k,p in r.holds]; n=len(kit)
    kit+=[dict(name='elevator-in',matrix=[-1,0,0,0,0,-1,0,0,0,0,1,0,0,-D,0,1]),dict(name='elevator-out',matrix=[1,0,0,0,0,1,0,0,0,0,1,0,0,D,0,1]),dict(name='floor',matrix=[1,0,0,0,0,0,-1,0,0,1,0,0,0,0,0,1],kids=[n,n+1])]
    save(name,kit)
FURN=(-25.0,0.0,-20.0,52.0)                 # where his furnace is and how it turns, the same as in steam_show.gd
def furnace(m):
    """as big as a garage, with a hole for its two doors: 8 wide and 9.6 high"""
    for s in(-1,1): m.sheets((s*6.3,5.6,0),(4.6,11.2,8.0),WHITE,'siron',5.6); m.box((s*6.3,.6,.2),(5.4,1.2,8.8),SOOT); m.cyl((s*7.4,11,-1),(s*7.4,17,-1),1.1,COPPER,n=14); m.cyl((s*7.4,16.8,-1),(s*7.4,17.6,-1),1.6,BRASS,n=14)
    m.sheets((0,12.2,0),(17.2,3.0,8.6),WHITE,'siron',4.0); m.box((0,14.0,0),(18.2,.8,9.4),COPPER); m.box((0,5.6,-3.6),(9,11.2,.6),hexc('7a2c16'),bev=0)
    m.poly([(-4,0.05,4),(4,.05,4),(4,.05,-3.3),(-4,.05,-3.3)],hexc('ff8a34'),flat=True); m.poly([(-4,0,-3.2),(4,0,-3.2),(4,10.6,-3.2),(-4,10.6,-3.2)],[hexc('ffd76a'),hexc('ffd76a'),hexc('ff6a26'),hexc('ff6a26')],flat=True)
    for s in(-1,1): m.poly([(s*3.98,0,4 if s<0 else -3.2),(s*3.98,0,-3.2 if s<0 else 4),(s*3.98,10.6,-3.2 if s<0 else 4),(s*3.98,10.6,4 if s<0 else -3.2)],[hexc('ffb350'),hexc('ffb350'),hexc('d2521e'),hexc('d2521e')],flat=True)
    for k in range(7): x=-3.3+k*1.1; h=1.6+(k*37%5)*.34; m.slab([(x-.6,0),(x+.6,0),(x+.15,h)],-2.9+k%2*.5,-2.8+k%2*.5,(hexc('ffe07a'),hexc('ffb43c'))[k%2])
    gauge(m,T(0,12.2,4.35),1.25)
    m.cyl((0,14,-1.5),(0,35.5,-1.5),2.3,WHITE,n=16,mat='siron'); [m.cyl((0,y,-1.5),(0,y+.7,-1.5),2.8,BRASS,n=16) for y in(14.2,21,28)]
def fleaf(s):
    """half of a furnace door. Its hinge is the origin and it goes in towards the other one"""
    m=Mesh(); m.sheets((-s*2.0,4.9,0),(3.94,9.7,.8),WHITE,'siron',4.85); m.box((-s*2.0,9.3,.5),(3.9,.5,.3),COPPER); m.box((-s*2.0,.5,.5),(3.9,.5,.3),COPPER)
    for k in range(3): m.box((-s*(1.1+k*.9),6.6,.42),(.42,2.5,.1),hexc('ffb347'),bev=0)
    m.box((-s*3.5,4.2,.7),(.4,1.9,.5),BRASS); [m.cyl((0,y,.2),(0,y+1.2,.2),.35,BRASS,n=8) for y in(1.5,7.0)]; return m
BIG=(0.0,24.0,-35.6)
def office():
    r=Room(36,37.5,36,.52); [r.lamp(x,24,z,k=1.15) for x in(-14,14) for z in(-22,0,24)]; r.lights+=[(s*30,5,z,(1,.5,.18),1.1) for s in(-1,1) for z in(-8,14,30)]+[(-20,7,-15,(1,.5,.16),1.6),(0,14,-30,(1,.55,.25),1.1)]
    r.shell('sbrick','iron4','siron'); [r.hang(x,23,z) for x in(-14,14) for z in(-22,0,24)]
    # the boiler of the whole Pass: its front is a face as wide as a house, and the lift is under its chin
    m=Mesh(); bx,by,bz=BIG; R_=12.0
    with m.at(T(bx,by,bz-1.5)@RX(90)): m.lathe([(R_,0),(R_,4.0),(R_*.96,5.0)],WHITE,28,'siron')
    F=Mesh(); z=bz+3.55; n=28; F.poly([(bx+R_*.96*math.sin(-2*PI*i/n),by+R_*.96*math.cos(-2*PI*i/n),z) for i in range(n)],hexc('8b93a4')); r.put('BigFace',F)
    m.ring((bx,by,z),R_*.97,.75,COPPER,36,7,'z'); [m.ball((bx+R_*.97*math.sin(2*PI*k/18),by+R_*.97*math.cos(2*PI*k/18),z+.75),(.42,.42,.3),BRASS,8,5) for k in range(18)]
    for s in(-1,1):
        m.ball((s*5.9,24.4,z+.1),(4.1,2.9,.7),INK,20,8); e=Mesh(); e.ball((s*5.9,24.2,z+.5),(3.3,2.2,.8),hexc('ffcf52'),20,10); e.ball((s*5.2,23.9,z+1.2),(1.1,1.1,.4),INK,12,6); e.ball((s*5.5,24.4,z+1.6),(.34,.34,.14),WHITE,8,4); r.put('Eyes',e,X(),True)
        with m.at(T(s*6.2,27.6,z+1.1)@RZ(s*19)): m.box((0,0,0),(9.8,1.9,2.0),SOOT,bev=.3); m.bolts([(k,0,1.1) for k in(-3.8,0,3.8)],.4,BRASS)
        joints(m,[(s*11.6,24,-34.5),(s*19,24,-34.5),(s*19,35,-34.5)],1.9,COPPER); joints(m,[(s*9.5,16.5,-34.5),(s*24,16.5,-34.5),(s*24,0,-34.5)],1.4,hexc('5f9088')); wheel(m,T(s*17.0,9.2,-33.4),2.5); m.cyl((s*17.0,9.2,-37),(s*17.0,9.2,-33.4),.5,BRASS,n=10)
        joints(m,[(s*29.5,0,-34.4),(s*29.5,36,-34.4)],2.2,COPPER)
    gauge(m,T(0,30.8,z+.5),3.7); g=Mesh(); g.merge(needle()); r.parts['BigNeedle']=g
    m.box((0,16.6,z-.2),(15.4,4.2,1.2),SOOT,bev=.2); gl=Mesh(); gl.poly([(-7.2,14.9,z+.45),(7.2,14.9,z+.45),(7.2,18.3,z+.45),(-7.2,18.3,z+.45)],[hexc('ff8a2e'),hexc('ff8a2e'),hexc('ffdc78'),hexc('ffdc78')],flat=True); r.put('Glow',gl,X(),True)
    for k in range(8): x=-6.3+k*1.8; m.slab([(x-.72,18.5),(x-.5,15.9 if k%2 else 15.2),(x+.5,15.9 if k%2 else 15.2),(x+.72,18.5)],z+.5,z+1.1,BONE)
    for y in(18.6,14.7): m.box((0,y,z+.9),(16.4,.7,1.0),hexc('5b6070'),bev=.1)
    r.put('Boiler',m)
    m=Mesh(); furnace(m); r.put('Furnace',m,T(*FURN[:3])@RY(FURN[3]))
    fx=T(*FURN[:3])@RY(FURN[3]); spots={'BigNeedle':(0,30.8,z+.65,0)}
    for s,k in((-1,'FireL'),(1,'FireR')): r.parts[k]=fleaf(s); p=fx.p((s*4.0,.1,4.2)); spots[k]=(p[0],p[1],p[2],FURN[3])
    for s in(-1,1):                         # pumps and pipes down both sides
        for z_ in((4,22) if s<0 else (-20,-2,16)):
            m=Mesh(); m.sheets((0,1.0,0),(9,2.0,7.0),WHITE,'siron',3.5); m.lathe([(3.0,2.0),(3.4,3.0),(3.4,8.6),(2.7,10.2),(1.0,11),(0,11.1)],COPPER if (z_//2)%2 else hexc('5f9088'),18); [m.ring((0,y,0),3.44,.18,BRASS,22,6) for y in(3.2,6.0,8.6)]; m.cyl((0,11,0),(0,19,0),.7,BRASS,n=10); gauge(m,T(0,7.3,3.6),1.05)
            with m.at(T(0,7.3,3.64)@RZ(50-z_*4)@S(1.05)): m.merge(needle())
            r.put('Pumps',m,T(s*30.6,0,z_)@RY(-90*s))
        joints(m,[(0,0,0),(0,.1,0)],.1,COPPER) if 0 else None
        pipes(r,[(s*34.6,22,36),(s*34.6,22,-34)],1.5); pipes(r,[(s*34.8,26,36),(s*34.8,26,-34)],.9,hexc('5f9088')); pipes(r,[(s*30.6,19,30),(s*30.6,19,-10 if s<0 else -28)],1.0)
    for z_ in(-14,10,30): pipes(r,[(-36,33,z_),(36,33,z_)],1.5 if z_ else 1,COPPER if z_!=10 else hexc('5f9088'))
    for k,(x,y,z_,t) in enumerate(((-35.7,12.5,13,90),(35.7,12.5,7,-90),(35.7,12.5,-11,-90))): m=Mesh(); sign(m,X(),(2,0,1)[k],9.6); r.put('Signs',m,T(x,y,z_)@RY(t),True)
    m=Mesh(); n=36; RR=14.5
    for i in range(n):
        a,b=2*PI*i/n,2*PI*(i+1)/n
        for q0,q1,c in((RR,RR-1.2,COPPER),(RR-1.2,RR-2.4,hexc('33353f'))): m.poly([(q1*math.sin(a),.05,q1*math.cos(a)),(q0*math.sin(a),.05,q0*math.cos(a)),(q0*math.sin(b),.05,q0*math.cos(b)),(q1*math.sin(b),.05,q1*math.cos(b))],c,flat=True)
    for g in range(9):                      # a grate in the middle, warm from underneath
        x=-8+g*2; L=math.sqrt(max(0,11.2**2-x*x)); m.poly([(x-.62,.05,L),(x+.62,.05,L),(x+.62,.05,-L),(x-.62,.05,-L)],hexc('c8552a'),flat=True)
    stripes(m,-9,9,-35.0,-32.4,.06,10); stripes(m,-9,9,32.4,35.0,.06,10); r.put('Floor',m); save_room(r,'steam_office',spots)
def lift():
    """an iron tank. On the lift's own axes, the size of the usual one, as in strongholds.py"""
    Z=X(((1,0,0),(0,0,-1),(0,1,0)),(0,0,0)); nodes=[]
    def node(name,f):
        o=Mesh(); m=Mesh(); f(m)
        with o.at(Z): o.merge(m)
        nodes.append(dict(name=name,mesh=o)); return len(nodes)-1
    def back(m):
        m.sheets((0,4.6,-6.9),(8.4,9.2,.3),WHITE,'siron',4.2); m.ring((0,5.4,-6.66),2.25,.34,COPPER,26,7,'z'); [m.ball((2.25*math.sin(a),5.4+2.25*math.cos(a),-6.36),(.17,.17,.12),BRASS,7,4) for a in(2*PI*k/12 for k in range(12))]
        n=24; m.poly([(2.1*math.sin(-2*PI*i/n),5.4+2.1*math.cos(-2*PI*i/n),-6.7) for i in range(n)],[mix(hexc('2b4a5c'),hexc('ffb057'),.5-.5*math.cos(2*PI*i/n)) for i in range(n)],flat=True)
    def fog(m): n=24; m.poly([(2.05*math.sin(-2*PI*i/n),5.4+2.05*math.cos(-2*PI*i/n),-6.6) for i in range(n)],WHITE,'fog',flat=True,uv=[(0,0)]*n)
    def body(m):
        m.sheets((0,-.02,-3.7),(8.4,.24,6.4),WHITE,'iron4',4.2); m.sheets((0,9.5,-3.7),(8.6,.7,6.4),WHITE,'siron',4.2); [m.cyl((x,9.15,-3.8),(x,9.05,-3.8),.9,GLOW,n=14) for x in(-2,2)]
        for s in(-1,1): m.sheets((s*4.3,4.6,-3.7),(.4,9.2,6.4),WHITE,'siron',3.2); m.cyl((s*3.9,3.6,-.8),(s*3.9,3.6,-6.6),.2,COPPER,n=9); m.cyl((s*3.75,.2,-6.3),(s*3.75,9.1,-6.3),.32,COPPER,n=10); m.box((s*4.05,8.2,-3.7),(.2,.3,6.0),BRASS)
    def frame_(m):
        for s in(-1,1): m.cyl((s*6.1,0,.6),(s*6.1,10.6,.6),1.75,WHITE,n=14,mat='siron'); m.cyl((s*6.1,0,.6),(s*6.1,1.3,.6),2.1,SOOT,n=14); m.cyl((s*6.1,10.2,.6),(s*6.1,10.9,.6),2.05,COPPER,n=14); m.cyl((s*6.1,4.8,.6),(s*6.1,5.3,.6),1.9,COPPER,n=14)
        m.sheets((0,11.3,.6),(12.6,2.4,2.2),WHITE,'siron',2.4); m.box((0,11.3,1.75),(9.0,1.5,.35),INK,bev=0); [wheel(m,T(s*6.1,7.6,2.5),1.0) for s in(-1,1)]
    def leaf(s):
        def f(m):
            m.sheets((s*5.5,4.5,-1.1),(4.0,9.0,.6),WHITE,'siron',4.5); m.box((s*5.5,2.6,-.75),(4.0,.4,.3),COPPER); m.box((s*5.5,.35,-.75),(4.0,.5,.3),COPPER); m.box((s*3.62,4.5,-.8),(.22,9,.5),COPPER)
            for z,q in((-.76,1),(-1.44,-1)):
                m.ring((s*5.5,6.0,z),1.25,.2,BRASS,20,6,'z'); n=18; V=[(s*5.5+1.15*math.sin(-2*PI*i/n),6.0+1.15*math.cos(-2*PI*i/n),z+.02*q) for i in range(n)]; m.poly(V if q>0 else V[::-1],[mix(hexc('ff9a3c'),hexc('ffe6a4'),.5+.5*math.cos(2*PI*i/n)) for i in range(n)],flat=True)
        return f
    TEX['fog']={'blend':.55,'tile':8.0}
    node('Back',back); node('Car',body); node('Frame',frame_); a=node('left-door-panel',leaf(-1)); b=node('right-door-panel',leaf(1)); nodes+=[dict(name='left-door',kids=[a]),dict(name='right-door',kids=[b])]
    k=node('Fog',fog); nodes[0]['kids']=[k]
    for i in range(7): node('floor_light_%d'%(i+1),lambda m,i=i:m.ball((-3.6+i*1.2,11.3,2.0),(.42,.42,.2),WHITE,12,6))
    nodes.append(dict(name='lift',matrix=[1,0,0,0,0,0,-1,0,0,1,0,0,0,0,0,1],kids=[i for i,n in enumerate(nodes) if not n['name'].endswith('-panel') and n['name']!='Fog'])); save('steam_lift',nodes)
def front():
    """hung around the old door in the tunnel: pipes on both sides and a stove over the name"""
    m=Mesh(); R=random.Random(3)
    for s in(-1,1):
        joints(m,[(s*10.6,0,1.4),(s*10.6,21.5,1.4),(s*5.2,25.4,1.0)],1.35,COPPER); joints(m,[(s*13.8,0,1.2),(s*13.8,30,1.2)],.95,hexc('5f9088')); joints(m,[(s*13.8,8,1.2),(s*10.6,8,1.4)],.5,BRASS); wheel(m,T(s*12.2,8,2.4),1.3); gauge(m,T(s*10.6,13.2,2.9),1.3)
        with m.at(T(s*10.6,13.2,2.94)@RZ(-70*s-10)@S(1.3)): m.merge(needle())
        m.cyl((s*10.6,0,1.4),(s*10.6,1.4,1.4),2.0,SOOT,n=14)
    with m.at(T(0,26.2,.2)): 
        m.cyl((0,0,-1.5),(0,0,1.2),5.6,WHITE,n=24,mat='siron'); m.ring((0,0,1.2),5.3,.5,COPPER,28,7,'z'); m.cyl((0,0,1.1),(0,0,1.3),4.6,SOOT,n=22)
        for s in(-1,1):
            m.ball((s*2.0,.9,1.4),(1.5,1.05,.3),INK,14,6); m.ball((s*2.0,.85,1.55),(1.15,.75,.3),hexc('ffcf52'),14,6); m.ball((s*1.7,.75,1.8),(.4,.42,.16),INK,8,5)
            with m.at(T(s*2.1,2.2,1.7)@RZ(s*20)): m.box((0,0,0),(3.5,.75,.8),hexc('5b6070'),bev=.1)
        m.box((0,-1.9,1.35),(6.0,2.0,.3),hexc('ff9a3a'),bev=0); [m.box((-2.5+k*1.0,-1.9,1.6),(.42,2.1,.3),BONE,bev=0) for k in range(6)]; [m.box((0,y,1.6),(6.6,.4,.5),hexc('5b6070'),bev=.05) for y in(-.8,-3.0)]
    m.lathe([(2.2,31),(1.9,38),(2.9,39),(2.9,41),(2.0,41.2),(1.6,40),(0,40)],SOOT,16)
    G=Mesh()                                # the warm light it lays on the road
    for k,(a,c) in enumerate(((9.5,hexc('7c4a34')),(6.5,hexc('a25a34')))): G.poly([(-a,.09+k*.03,1.8),(a,.09+k*.03,1.8),(a*.62,.09+k*.03,9.0-k*2.4),(-a*.62,.09+k*.03,9.0-k*2.4)][::-1][::-1],c,flat=True)
    save('steam_front',[dict(name='Front',mesh=m),dict(name='Light',mesh=G)])
# ================================ the small things
def key(): 
    """the first key of the Broom Closet, with a dustpan at the end that you hold"""
    m=Mesh(); G=hexc('ffc94a'); m.cyl((0,-1.0,0),(0,-4.6,0),.24,G,n=10); m.box((.55,-4.2,0),(.95,.42,.34),G,bev=.05); m.box((.45,-3.4,0),(.75,.38,.34),G,bev=.05); m.ring((0,-1.05,0),.34,.13,mul(G,.8),12,5); m.slab([(-1.35,1.5),(-1.0,-.7),(1.0,-.7),(1.35,1.5)],-.12,.12,hexc('e0483a')); m.box((0,1.5,.3),(2.8,.28,.55),hexc('b8342a'),bev=.05); [m.box((s*1.18,.5,.25),(.2,2.2,.45),hexc('b8342a'),bev=0) for s in(-1,1)]; m.ring((0,-.55,0),.45,.12,G,12,5,'z'); one('steam_key',m)
def bits():
    m=Mesh(); umbrella(m,X(),hexc('f2b53a')); one('steam_umbrella',m); m=Mesh(); umbrella(m,X(),hexc('3fa7a3')); one('steam_umbrella_b',m)
    m=Mesh(); duck(m,X()); one('steam_duck',m); one('steam_hat',hat())
    m=Mesh(); m.cyl((0,14,0),(0,3.2,0),.8,BRASS,n=12); m.lathe([(0,0),(5.4,0),(5.6,.5),(4.6,1.6),(1.4,3.4),(0,3.6)],COPPER,24); m.lathe([(5.2,-.06),(0,-.06)][::-1],hexc('5f9088'),24) ; [m.ball((q*math.sin(a),-.1,q*math.cos(a)),(.22,.12,.22),INK,6,4) for q,n in((1.5,6),(3.0,11),(4.5,16)) for a in(2*PI*k/n for k in range(n))]; one('steam_rose',m)
    m=Mesh(); m.cyl((-13,8.2,0),(13,8.2,0),.45,BRASS,n=10); [m.ball((x,8.2,0),.9,BRASS,12,8) for x in(-13,13)]; [m.cyl((x,8.2,0),(x,40,0),.14,INK,n=6,cap=False) for x in(-10,10)]; n=24     # a shower curtain
    for i in range(n):
        x0,x1=-12+i,-11+i; z=lambda x:.45*math.sin(x*PI/2); c=hexc('7fd0e0') if i%4<2 else hexc('f4fbff')
        for V in([(x0,-7,z(x0)),(x1,-7,z(x1)),(x1,7.4,z(x1)),(x0,7.4,z(x0))],): m.poly(V,c,flat=True); m.poly(V[::-1],mul(c,.8),flat=True)
        if i%3==0: m.ring((x0+.5,8.0,0),.5,.1,BRASS,10,5,'z')
    plate(m,[(-10.4,5.6),(10.4,5.6),(10.4,-5.0),(-10.4,-5.0)],.5,.7,hexc('d8453a')); plate(m,[(-9.8,5.0),(9.8,5.0),(9.8,-4.4),(-9.8,-4.4)],.7,.85,CREAM); one('steam_banner',m)
if __name__=='__main__': [f() for f in(head,parts_gauge,lobby,office,lift,front,key,bits) if len(sys.argv)<3 or f.__name__ in sys.argv[2:]]
