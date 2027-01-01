"""The Cog Strongholds of Cog Nation: the towers in the tunnel wall, and the rooms and the lift inside.
python strongholds.py "<assets/cog_nation>"     writes deep_lobby, deep_press, deep_forge, deep_store, deep_office and deep_lift; add names to make only those
Rooms: X across, Y up, -Z towards the lift that goes up. Nodes named Press*, Molten* and Tint* are worked by scenes/cog_nation/deep_floor.gd."""
import sys,os
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from steelwork import *
STEEL,PIPE,CREAM=hexc('8d98aa'),hexc('b0663a'),hexc('fbf3dc'); COATS=dict(s=hexc('a04450'),m=hexc('3f8a60'),l=hexc('4a70b4'),c=hexc('94683f'),p=hexc('d98240'))
def teeth(m,x0,x1,y,z,n,h,up=False,th=1.4):
    w=(x1-x0)/n
    for i in range(n): a=x0+i*w; plate(m,[(a+.08,y),(a+w-.08,y),(a+w/2,y+(h if up else -h))],z-th/2,z+th/2,hexc('e6eaf0'))
def tower(coat):
    """a building with the face of a Cog, whose mouth is the door. The foot of the doorway is the origin, and it stands back along -Z."""
    m=Mesh(); dk=mul(coat,.66); W=15.0
    m.sheets((0,3.0,-6.5),(W*2,6.0,13.0),WHITE,'rust',6.0); m.box((0,6.3,-6.3),(W*2+.8,.8,13.4),STEEL)
    m.box((0,24,-7.5),(W*2-4,35,11),coat)
    for s in(-1,1):                        # the piers at the corners
        m.sheets((s*(W-2.0),22,-4.6),(4.6,32,8.0),WHITE,'rust',5.0); m.brace(T(s*(W-2.0),7.0,-.55),3.9,9.5,WHITE,False); m.brace(T(s*(W-2.0),16.5,-.55),3.9,9.5,WHITE,False); m.brace(T(s*(W-2.0),26.0,-.55),3.9,9.5,WHITE,False)
        m.box((s*(W-2.0),38.6,-4.6),(6.0,1.6,9.4),DARK); beacon(m,(s*(W-2.0),39.4,-2.6),1.9)
        for k in range(3): plate(m,[(s*W,10+k*9),(s*W,14+k*9),(s*(W+3.0),12+k*9)],-5.5,-3.5,STEEL)
        m.sheets((s*8.5,7.4,.3),(4.4,14.8,2.6),WHITE,'bolt',3.7); m.box((s*8.5,1.0,.4),(5.4,2.0,3.8),DARK)
        joints(m,[(s*(W+1.4),0,-1.6),(s*(W+1.4),13,-1.6),(s*(W+1.4),15.5,-5.0)],1.1,PIPE if s>0 else STEEL)
        with m.at(T(s*11.0,0,-9)): m.cyl((0,40,0),(0,50,0),1.9,STEEL,n=12); m.cyl((0,49,0),(0,50.6,0),2.5,BRASS,n=12); m.cyl((0,50.5,0),(0,50.8,0),1.7,INK,n=12)
    for i in range(5):                     # a row of lit windows on the brow
        x=-8.0+i*4.0; y=34.8; m.box((x,y,-1.9),(2.6,2.5,.8),DARK); m.box((x,y,-1.5),(1.9,1.8,.3),hexc('ffd873') if i!=3 else hexc('5a5470'),bev=0); m.box((x,y-1.5,-1.3),(3.0,.5,1.0),STEEL)
    # the face
    for s in(-1,1):
        m.ball((s*6.0,26.6,-2.2),(4.9,3.9,1.6),INK,20,8); m.ball((s*6.0,26.4,-1.4),(3.9,3.0,1.7),RED,20,10); m.ball((s*5.3,26.0,.1),(1.35,1.2,.5),HOT,12,6);
        with m.at(T(s*6.6,30.6,-.6)@RZ(s*17)): m.box((0,0,0),(11.6,2.7,3.2),hexc('5c6577')); m.bolts([(e,0,1.65) for e in(-4.4,0,4.4)],.55,BRASS)
    plate(m,[(-2.0,19.9),(2.0,19.9),(.9,27.0),(-.9,27.0)],-2.2,.5,mul(coat,1.12))
    m.box((0,38.0,-3.0),(23,2.6,7.0),hexc('5c6577')); gear(m,(0,42.6,-4.4),5.2,BRASS,12,1.6)
    # the mouth
    m.sheets((0,15.6,.5),(21.6,2.6,3.4),WHITE,'bolt',2.6); teeth(m,-6.2,6.2,14.4,1.6,7,2.1); teeth(m,-9.6,-6.4,14.4,1.9,1,3.2); teeth(m,6.4,9.6,14.4,1.9,1,3.2)
    m.box((0,6.3,-1.2),(12.6,12.6,.4),INK,bev=0)
    for s in(-1,1):
        m.box((s*3.05,6.2,-.6),(5.9,12.4,.9),dk); m.brace(T(s*3.05,.2,-.12),5.5,6.0,WHITE,False); m.box((s*3.05,6.5,-.1),(5.9,.7,.5),BRASS); m.cyl((s*1.1,7.6,-.1),(s*1.1,9.6,-.1),.22,BRASS,n=8); m.box((s*3.3,9.4,-.1),(3.4,3.2,.2),hexc('ff9a3c'),bev=0); [m.box((s*3.3+e,9.4,.05),(.25,3.3,.2),DARK) for e in(-1.1,0,1.1)]
    stripes(m,-7.5,7.5,.9,4.2,.13,8)
    return m
BOARD=(0,18.9,2.4)                         # where its name goes
def nameboard():
    m=Mesh(); m.box((0,18.9,1.0),(21.0,3.9,1.8),hexc('6a7486')); m.box((0,18.9,1.95),(19.6,2.8,.3),INK,bev=0); m.bolts([(u,18.9,2.0) for u in(-10.1,10.1)],.3,BRASS); return m
# ================================ the rooms
class Room:
    def __init__(s,w,d,h,dark=.58): s.w,s.d,s.h,s.dark=w,d,h,dark; s.lights=[]; s.parts={}; s.holds=[]
    def lit(s,p,c):
        r=g=b=s.dark
        for x,y,z,l,k in s.lights:
            q=((p[0]-x)**2+(p[1]-y)**2+(p[2]-z)**2)/260.0
            if q<18: e=k/(1+q)-k/19; r+=e*l[0]; g+=e*l[1]; b+=e*l[2]
        return tuple(int(min(255,v*min(k,1.12))) for v,k in zip(c,(r,g,b)))
    def put(s,name,m,x=X(),glow=False):
        o=Mesh()
        with o.at(x): o.merge(m)
        if not glow:
            for g in o.parts.values(): g[1]=[s.lit(p,c) for p,c in zip(g[0],g[1])]
        s.parts.setdefault(name,Mesh()).merge(o)
    def sheet(s,name,A,B,C,col,mat,cell=5.0):
        """a flat piece from A along B and along C"""
        L=[math.sqrt(dot(v,v)) for v in(B,C)]; n,k=[max(1,int(round(v/cell))) for v in L]; t=TEX[mat]['tile']; r=[max(1,round(v/t))/v for v in L]; P=lambda i,j:add(A,add(sc(B,i/n),sc(C,j/k))); m=s.parts.setdefault(name,Mesh())
        for i in range(n):
            for j in range(k): q=[(i,j),(i+1,j),(i+1,j+1),(i,j+1)]; V=[P(*e) for e in q]; m.poly(V,[s.lit(v,col) for v in V],mat,flat=True,uv=[(e[0]/n*L[0]*r[0],-e[1]/k*L[1]*r[1]) for e in q])
    def shell(s,wall,floor,roof,hole=8.0,tall=11.0,front=True):
        w,d,h=s.w,s.d,s.h
        s.sheet('Floor',(-w,0,d),(2*w,0,0),(0,0,-2*d),(250,250,255),floor); s.sheet('Roof',(-w,h,-d),(2*w,0,0),(0,0,2*d),(170,170,180),roof)
        s.sheet('WallL',(-w,0,d),(0,0,-2*d),(0,h,0),(245,245,250),wall); s.sheet('WallR',(w,0,-d),(0,0,2*d),(0,h,0),(245,245,250),wall)
        for z,k in((-d,1),(d,-1)):
            for a,b,y0,y1 in((-w,-hole,0,h),(hole,w,0,h),(-hole,hole,tall,h)): s.sheet('WallF' if k>0 else 'WallB',(k*a if k>0 else -a,y0,z),(k*(b-a),0,0),(0,y1-y0,0),(245,245,250),wall)
        for z,k in((-d+.9,1),(d-.9,-1)):    # a heavy frame round each lift
            m=Mesh()
            for e in(-1,1): m.sheets((e*(hole+1.6),8.5,0),(3.4,17,2.6),WHITE,'rust',3.4); m.box((e*(hole+1.6),.9,.1),(4.4,1.8,3.6),DARK); m.brace(T(e*(hole+1.6),5,1.35),2.7,8.5,WHITE,False); beacon(m,(e*(hole+1.6),17,0),1.2)
            m.sheets((0,14.4,0),(2*hole+1,5.0,2.2),WHITE,'bolt',2.5); glare(m,T(0,14.4,.3),.98); s.put('Gates',m,T(0,0,z)@RY(0 if k>0 else 180))
    def lamp(s,x,y,z,c=(1.0,.82,.58),k=1.0): s.lights.append((x,y-3,z,c,k))
    def hang(s,x,y,z):
        m=Mesh(); m.cyl((0,1.6,0),(0,s.h-y,0),.14,INK,n=6,cap=False); m.lathe([(2.6,-.6),(2.3,.2),(.9,1.3),(.3,1.7)],STEEL,14); m.lathe([(2.55,-.6),(1.4,-.2),(0,-.15)][::-1],hexc('fff3c4'),14); m.ball((0,-.7,0),(.95,1.0,.95),GLOW,12,8); m.ring((0,-.6,0),2.6,.2,BRASS,16,5); s.put('Lamps',m,T(x,y,z),True)
    def ribs(s,zs):
        for z in zs:
            m=Mesh()
            for e in(-1,1): m.sheets((e*(s.w-1.1),s.h/2,0),(2.2,s.h,2.6),WHITE,'bolt',2.6); m.box((e*(s.w-1.3),.9,0),(3.4,1.8,3.8),DARK); plate(m,[(e*(s.w-2.2),s.h-7),(e*(s.w-2.2),s.h-1),(e*(s.w-8.5),s.h-1)],-.7,.7,STEEL); gear(m,(e*(s.w-2.6),s.h-6.6,.8),1.9,BRASS,10,.7)
            m.sheets((0,s.h-.9,0),(2*s.w,1.8,2.2),WHITE,'bolt',2.6); s.put('Ribs',m,T(0,0,z))
    def banner(s,x,y,z,turn,k=1.0):
        m=Mesh(); m.cyl((-4.6,7.2,0),(4.6,7.2,0),.35,BRASS,n=8); [m.ball((e,7.2,0),.7,BRASS,10,6) for e in(-4.6,4.6)]; A=T(x,y,z)@RY(turn)@S(k); s.put('Trim',m,A); m=Mesh(); plate(m,[(-3.9,7),(3.9,7),(3.9,-5.6),(0,-7.8),(-3.9,-5.6)],-.1,.1,(235,235,238)); s.put('Tint',m,A); m=Mesh(); glare(m,T(0,2.2,-.35),.92); gear(m,(0,-3.9,.12),1.5,BRASS,10,.4); s.put('Trim',m,A)
    def save(s,out,name):
        D=s.d; kit=[dict(name=k,mesh=m) for k,m in s.parts.items()]+[dict(name=k,pos=p) for k,p in s.holds]; n=len(kit)
        kit+= [dict(name='elevator-in',matrix=[-1,0,0,0,0,-1,0,0,0,0,1,0,0,-D,0,1]),dict(name='elevator-out',matrix=[1,0,0,0,0,1,0,0,0,0,1,0,0,D,0,1]),dict(name='floor',matrix=[1,0,0,0,0,0,-1,0,0,1,0,0,0,0,0,1],kids=[n,n+1])]
        print(name,write('%s/%s.glb'%(out,name),kit,'=tex/'))
def lobby(out):
    r=Room(20,16,20); [r.lamp(x,15,z) for x in(-9,9) for z in(-6,7)]; r.lamp(0,12,-13,(1,.4,.3),.5); r.shell('rust','iron4','iron4'); r.ribs((0,))
    [r.hang(x,14.5,z) for x in(-9,9) for z in(-6,7)]
    m=Mesh()                                # the way back out
    for e in(-1,1): m.box((e*4.1,6.2,0),(8.0,12.4,.9),(120,126,140)); m.brace(T(e*4.1,.2,.5),7.2,6.4,WHITE,False); m.box((e*4.1,6.9,.5),(8.0,.8,.5),BRASS); m.cyl((e*1.4,7.8,.6),(e*1.4,10,.6),.25,BRASS,n=8)
    r.put('Exit',m,T(0,0,16.2)@RY(180)); m=Mesh(); stripes(m,-8,8,12.0,14.6,.06,9); stripes(m,-8,8,-14.6,-12.0,.06,9); r.put('Floor',m)
    for s in(-1,1):
        m=Mesh()                            # benches nobody would want to wait on, and a clock that only goes to work
        m.sheets((0,1.5,0),(9,.7,2.6),WHITE,'bolt',2.6); m.box((0,3.9,-1.1),(9,3.0,.5),hexc('5c6577')); [m.box((e,.7,0),(.8,1.4,2.2),DARK) for e in(-3.6,3.6)]; m.bolts([(e,1.95,.0) for e in(-3,-1,1,3)],.25,BRASS); r.put('Trim',m,T(s*17.6,0,7)@RY(-90*s))
        r.banner(s*19.2,11,7.6,-90*s,.85); j=Mesh(); joints(j,[(s*18.6,0,-5),(s*18.6,12,-5),(s*18.6,12,-15)],.9,PIPE); dial(j,T(s*17.5,6,-5)@RY(-90*s),1.5,70*s); r.put('Trim',j)
    r.save(out,'deep_lobby')
def press(out):
    r=Room(28,40,28); [r.lamp(x,19,z) for x in(-11,11) for z in(-28,-8,12,31)]; [r.lights.append((s*23,7,z,(1,.5,.2),.7)) for s in(-1,1) for z in(-24,-8,8,24)]
    r.shell('rust','iron4','iron4'); r.ribs((-32,-16,0,16,32)); [r.hang(x,18.5,z) for x in(-11,11) for z in(-28,-8,12,31)]
    for s in(-1,1):
        m=Mesh(); m.sheets((s*22.5,1.7,0),(6.2,3.4,66),WHITE,'rust',3.4); m.box((s*22.5,3.55,0),(6.8,.5,66.6),DARK); m.box((s*19.3,3.9,0),(.5,1.0,66),BRASS); r.put('Line',m)
        for i,z in enumerate((-24,-8,8,24)):
            m=Mesh()
            for e in(-1,1): m.cyl((e*3.9,3.4,0),(e*3.9,19,0),.75,BRASS,n=12); m.sheets((e*3.9,4.3,0),(2.2,1.9,2.6),WHITE,'bolt',2.0)
            m.sheets((0,20.2,0),(11,4.2,6.4),WHITE,'rust',4.2); glare(m,T(0,20.2,2.2),.95); m.cyl((0,22,0),(0,28,0),1.6,STEEL,n=14); m.box((0,4.1,0),(6,.7,5.4),DARK)
            r.put('Frames',m,T(s*22.5,0,z)@RY(-90*s)); m=Mesh(); m.cyl((0,5,0),(0,16,0),1.15,STEEL,n=14); m.sheets((0,3.6,0),(6.2,3.2,5.0),WHITE,'bolt',2.6); m.box((0,1.9,0),(6.6,.6,5.4),BRASS); teeth(m,-2.8,2.8,2.0,2.4,5,.9,th=.6); r.put('Press%d%s'%(i,'L' if s<0 else 'R'),m,T(s*22.5,4.6,z)@RY(-90*s))
            m=Mesh(); gear(m,(0,0,0),1.7,STEEL if i%2 else BRASS,10,.6); r.put('Frames',m,T(s*22.5,4.0,z+8)@RX(-90)) if abs(z+8)<33 else None
        m=Mesh(); joints(m,[(s*26.6,24,38),(s*26.6,24,-38)],1.3,PIPE if s>0 else STEEL); joints(m,[(s*25.6,20.5,38),(s*25.6,20.5,-38)],.7,BRASS); r.put('Line',m)
    m=Mesh()
    for s in(-1,1): m.box((s*17.6,.05,0),(1.0,.1,66),hexc('f2bd3c'),bev=0)
    stripes(m,-9,9,-38.0,-35.4,.06,10); stripes(m,-9,9,35.4,38.0,.06,10); r.put('Floor',m); [r.banner(s*18.0,17,-39.0,0,1.0) for s in(-1,1)]; [r.banner(s*18.0,17,39.0,180,1.0) for s in(-1,1)]
    r.save(out,'deep_press')
def forge(out):
    r=Room(28,40,28,.50); [r.lamp(x,19,z) for x in(-9,9) for z in(-29,0,29)]; [r.lights.append((s*22,3,z,(1,.46,.14),1.25)) for s in(-1,1) for z in(-28,-10,10,28)]
    r.shell('grey','iron4','iron4'); r.ribs((-33,-20,-7,7,20,33)); [r.hang(x,18.5,z) for x in(-9,9) for z in(-29,0,29)]
    for s in(-1,1):                         # a river of it down each side
        m=Mesh(); a,b=sorted((s*18.6,s*26.4)); m.poly([(a,.9,36),(b,.9,36),(b,.9,-36),(a,.9,-36)],WHITE,'molten',flat=True,uv=[(a/20,36/20),(b/20,36/20),(b/20,-36/20),(a/20,-36/20)]); r.put('MoltenPool',m,X(),True)
        m=Mesh(); m.sheets((s*18.0,.8,0),(1.6,1.6,73),WHITE,'bolt',1.6)
        for z in range(-36,37,6): m.cyl((s*18,1.6,z),(s*18,5.0,z),.28,STEEL,n=7); m.ball((s*18,5.1,z),.45,BRASS,8,5)
        for y in(3.2,4.7): m.cyl((s*18,y,-36),(s*18,y,36),.19,BRASS,n=7)
        for z in(-26.5,-.0,26.5):           # where it comes out of the wall
            m.cyl((s*29,17,z),(s*24.6,17,z),3.3,STEEL,n=16); m.cyl((s*25.4,17,z),(s*24.2,17,z),3.9,BRASS,n=16); m.cyl((s*24.3,17,z),(s*24.1,17,z),2.9,hexc('ffb037'),n=16)
            f=Mesh(); k=s; V=[(s*23.9,1,z+k*2.5),(s*23.9,1,z-k*2.5),(s*24.2,17,z-k*2.5),(s*24.2,17,z+k*2.5)]; f.poly(V,WHITE,'molten',flat=True,uv=[(0,-1/30),(.25,-1/30),(.25,-17/30),(0,-17/30)]); r.put('MoltenFall',f,X(),True)
        for z in(-13.3,13.3): 
            with m.at(T(s*26.6,13,z)@RY(-90*s)@S(2.1)): glare(m,X(),1)
        r.put('River',m)
    m=Mesh(); stripes(m,-9,9,-38.0,-35.4,.06,10); stripes(m,-9,9,35.4,38.0,.06,10); r.put('Floor',m); [r.banner(s*18.0,17,-39.0,0,1.0) for s in(-1,1)]
    r.save(out,'deep_forge')
def store(out):
    r=Room(28,40,28); [r.lamp(x,19,z) for x in(-10,10) for z in(-29,0,29)]; [r.lights.append((s*21,9,z,(.45,1.0,.85),.75)) for s in(-1,1) for z in(-24,-8,8,24)]
    r.shell('rust','iron4','iron4'); r.ribs((-32,-16,0,16,32)); [r.hang(x,18.5,z) for x in(-10,10) for z in(-29,0,29)]
    for s in(-1,1):                         # a case for each of them, lit from inside; the heads are put in by deep_floor.gd
        for i,z in enumerate((-24,-8,8,24)):
            m=Mesh(); m.sheets((0,1.6,0),(12,3.2,8),WHITE,'bolt',3.2); m.sheets((0,17.4,0),(12,3.6,8),WHITE,'rust',3.6); glare(m,T(0,17.4,2.6)@S(.8),1)
            for e in(-1,1): m.sheets((e*5.4,9.4,0),(1.3,12.6,7.4),WHITE,'bolt',2.1); m.cyl((e*4.4,3.2,3.4),(e*4.4,15.6,3.4),.3,BRASS,n=8)
            m.box((0,9.4,-3.4),(9.6,12.6,.5),hexc('2f5c5a'),bev=0); m.box((0,3.5,0),(7.4,.7,5.4),DARK); m.box((0,15.4,0),(7.4,.5,1.2),hexc('d8fff0'),bev=0); [m.box((0,y,-3.0),(8.8,.3,.3),hexc('d8fff0'),bev=0) for y in(5.5,13.6)]
            r.put('Cases',m,T(s*23.4,0,z)@RY(-90*s)); o=s*23.4; r.holds.append(('Head%d%s'%(i,'L' if s<0 else 'R'),(o,4.0,z)))
        m=Mesh(); joints(m,[(s*26.4,24.6,38),(s*26.4,24.6,-38)],1.2,PIPE if s<0 else STEEL); r.put('Trim',m)
        m=Mesh(); m.box((s*17.6,.05,0),(1.0,.1,70),hexc('f2bd3c'),bev=0); r.put('Floor',m)
    m=Mesh(); stripes(m,-9,9,-38.0,-35.4,.06,10); stripes(m,-9,9,35.4,38.0,.06,10); r.put('Floor',m); [r.banner(s*18.0,17,z,0 if z<0 else 180,1.0) for s in(-1,1) for z in(-39.0,39.0)]
    r.save(out,'deep_store')
def office(out):
    r=Room(36,37.5,36,.50); [r.lamp(x,24,z,k=1.15) for x in(-14,14) for z in(-22,0,24)]; r.lights+= [(s*27,4,z,(1,.44,.14),1.2) for s in(-1,1) for z in(-26,-6,14,30)]+[(0,26,-30,(1,.32,.24),1.0)]
    r.shell('rust','iron4','iron4'); r.ribs((-25,-8,9,26)); [r.hang(x,23,z) for x in(-14,14) for z in(-22,0,24)]
    m=Mesh(); HEAD=hexc('7c8698')           # the head of the whole building, over the lift
    m.sheets((0,24,-34.6),(46,20,5),WHITE,'rust',5.0); m.box((0,34.6,-33.6),(50,2.8,7.5),hexc('5c6577'))
    for s in(-1,1):
        m.ball((s*10.5,27,-32.1),(7.4,5.0,1.5),INK,20,8); e=Mesh(); e.ball((s*10.5,26.8,-31.5),(6.0,3.9,1.7),RED,20,10); e.ball((s*9.5,26.2,-30.1),(2.0,1.6,.6),HOT,12,6); r.put('Eyes',e,X(),True)
        with m.at(T(s*11,31.4,-30.8)@RZ(s*17)): m.box((0,0,0),(18,3.2,3.4),hexc('5c6577')); m.bolts([(e,0,1.8) for e in(-7,0,7)],.7,BRASS)
        gear(m,(s*25,26,-34.4),7.2,BRASS,12,2.4)
    m.box((0,19.3,-31.9),(36,1.4,1.6),DARK); teeth(m,-16.8,16.8,18.8,-31.8,12,2.6)
    r.put('Head',m)
    for s in(-1,1):
        f=Mesh(); a,b=sorted((s*25.5,s*34)); f.poly([(a,.9,34),(b,.9,34),(b,.9,-31),(a,.9,-31)],WHITE,'molten',flat=True,uv=[(a/20,34/20),(b/20,34/20),(b/20,-31/20),(a/20,-31/20)]); r.put('MoltenPool',f,X(),True)
        m=Mesh(); m.sheets((s*24.9,.9,1.5),(1.8,1.8,66),WHITE,'bolt',1.8)
        for z in range(-30,35,7): m.cyl((s*24.9,1.8,z),(s*24.9,5.2,z),.3,STEEL,n=7); m.ball((s*24.9,5.3,z),.5,BRASS,8,5)
        for y in(3.4,4.9): m.cyl((s*24.9,y,-31),(s*24.9,y,34),.2,BRASS,n=7)
        for z in(-16,18):                   # the board of directors
            with m.at(T(s*33.6,0,z)@RY(-90*s)): m.sheets((0,7,0),(7,14,4),WHITE,'bolt',3.5); glare(m,T(0,17.5,-.6)@S(1.5),1); m.sheets((0,13.9,.1),(9,1.3,5),WHITE,'rust',4.0)
        r.put('River',m); [r.banner(s*33.4,20,z,-90*s,1.3) for z in(1,33)]
    m=Mesh(); R_=14.5; n=36                 # the Cogs' mark, laid in the floor where the fight is
    for i in range(n):
        a,b=2*math.pi*i/n,2*math.pi*(i+1)/n
        for q0,q1,c in((R_,R_-1.2,BRASS),(R_-1.2,R_-2.4,hexc('33353f'))): m.poly([(q1*math.sin(a),.05,q1*math.cos(a)),(q0*math.sin(a),.05,q0*math.cos(a)),(q0*math.sin(b),.05,q0*math.cos(b)),(q1*math.sin(b),.05,q1*math.cos(b))],c,flat=True)
    for i in range(12):
        with m.at(RY(i*30)): m.poly([(-1.8,.05,-R_),(-1.2,.05,-R_-2),(1.2,.05,-R_-2),(1.8,.05,-R_)][::-1],BRASS,flat=True)
    stripes(m,-9,9,-35.0,-32.4,.06,10); stripes(m,-9,9,32.4,35.0,.06,10); r.put('Floor',m)
    r.save(out,'deep_office')
def banner(out):
    """comes down over the big head when its Stronghold is beaten"""
    m=Mesh(); m.cyl((-13,7.6,0),(13,7.6,0),.45,BRASS,n=10); [m.ball((x,7.6,0),.9,BRASS,12,8) for x in(-13,13)]; [m.cyl((x,7.6,0),(x,40,0),.14,INK,n=6,cap=False) for x in(-10,10)]
    plate(m,[(-12,7.4),(12,7.4),(12,-6.6),(6,-8.4),(0,-6.6),(-6,-8.4),(-12,-6.6)],-.2,.2,hexc('d8453a')); plate(m,[(-10.8,6.3),(10.8,6.3),(10.8,-5.6),(-10.8,-5.6)],.2,.34,hexc('fbf3dc')); m.bolts([(x,y,.36) for x in(-10,10) for y in(5.5,-4.8)],.4,BRASS)
    write(out+'/deep_banner.glb',[dict(name='Banner',mesh=m)],'=tex/')
def lift(out):
    """on the lift's own axes: X across, Y in, Z up. It has to be the size of the usual one."""
    Z=X(((1,0,0),(0,0,-1),(0,1,0)),(0,0,0)); nodes=[]      # build Y up with +Z out of the lift, and turn it
    def node(name,f,pos=None,kids=None):
        o=Mesh(); m=Mesh(); f(m)
        with o.at(Z): o.merge(m)
        nodes.append(dict(name=name,mesh=o,pos=pos)); return len(nodes)-1
    def back(m):
        m.sheets((0,4.6,-6.9),(8.4,9.2,.3),WHITE,'rust',4.2); m.brace(T(0,.1,-6.7),8.0,4.4,WHITE,False); glare(m,T(0,6.6,-7.1),.9)
    def body(m):
        m.sheets((0,-.02,-3.7),(8.4,.24,6.4),WHITE,'iron4',4.2); m.sheets((0,9.5,-3.7),(8.6,.7,6.4),WHITE,'iron4',4.2); [m.cyl((x,9.15,-3.8),(x,9.05,-3.8),.9,GLOW,n=14) for x in(-2,2)]
        for s in(-1,1): m.sheets((s*4.3,4.6,-3.7),(.4,9.2,6.4),WHITE,'rust',4.2); m.brace(T(s*4.05,.1,-3.7)@RY(-90*s),5.8,3.6,WHITE,False); m.box((s*4.0,3.9,-3.7),(.35,.45,6.0),BRASS)
    def frame_(m):
        for s in(-1,1): m.sheets((s*6.1,5.2,1.0),(4.0,10.4,1.7),WHITE,'bolt',2.0) ; m.box((s*6.1,.7,1.2),(4.5,1.4,2.3),DARK); m.brace(T(s*6.1,1.6,1.9),3.0,7.6,WHITE,False)
        m.sheets((0,11.3,1.0),(16.6,2.6,1.9),WHITE,'rust',3.0); m.box((0,11.3,1.9),(9.0,1.5,.35),INK,bev=0); [gear(m,(s*6.3,11.3,1.8),1.3,BRASS,10,.5) for s in(-1,1)]
    def leaf(s):
        def f(m):
            m.sheets((s*5.5,4.5,-1.1),(4.0,9.0,.6),WHITE,'rust',4.5); m.brace(T(s*5.5,.1,-.78),3.8,4.2,WHITE,False); m.box((s*5.5,4.5,-.75),(4.0,.5,.3),BRASS); m.box((s*(3.62),4.5,-.8),(.22,9,.5),hexc('f2bd3c')); m.brace(T(s*5.5,.1,-1.42)@RY(180),3.8,4.2,WHITE,False); m.brace(T(s*5.5,4.6,-1.42)@RY(180),3.8,4.2,WHITE,False); m.box((s*5.5,4.5,-1.45),(4.0,.5,.3),BRASS)
            m.ball((s*5.3,6.8,-.75),(1.15,.85,.2),INK,12,6); m.ball((s*5.3,6.75,-.65),(.85,.6,.25),RED,12,6)
            with m.at(T(s*5.5,7.75,-.6)@RZ(s*17)): m.box((0,0,0),(3.2,.6,.5),hexc('5c6577'))
        return f
    node('Back',back); node('Car',body); node('Frame',frame_); a=node('left-door-panel',leaf(-1)); b=node('right-door-panel',leaf(1))
    nodes+= [dict(name='left-door',kids=[a]),dict(name='right-door',kids=[b])]
    for i in range(7): node('floor_light_%d'%(i+1),lambda m,i=i:m.ball((-3.6+i*1.2,11.3,2.05),(.42,.42,.2),WHITE,12,6))
    nodes.append(dict(name='lift',matrix=[1,0,0,0,0,0,-1,0,0,1,0,0,0,0,0,1],kids=[i for i,n in enumerate(nodes) if not n['name'].endswith('-panel')])); print('deep_lift',write(out+'/deep_lift.glb',nodes,'=tex/'))
if __name__=='__main__': [f(sys.argv[1]) for f in(lobby,press,forge,store,office,lift,banner) if len(sys.argv)<3 or f.__name__ in sys.argv[2:]]
