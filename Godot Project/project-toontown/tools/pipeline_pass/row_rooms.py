"""The rooms of the Cog Strongholds in Red Tape Row: the same size and plan as Pipeline Pass's, done up as the Cogs' own offices.
python row_rooms.py "<assets/cog_nation>"     writes row_lobby, row_press, row_forge, row_store and row_office; add names to make only those
Nodes named Press*, Molten*, Roll*, Drawer*, Head* and Tint are worked by scenes/cog_nation/deep_floor.gd."""
import sys,os
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from strongholds import *
for k,t in(('drawers',10.0),('lino',20.0),('paper',26.0)): TEX[k]={'file':k+'.png','tile':t}
TAPE,TAPED,DESK=hexc('d8352f'),hexc('8f1f22'),hexc('7a4a34'); SHEET=[CREAM,hexc('f2e2b4'),hexc('ecd59e')]
class Office(Room):
    def __init__(s,*a,**k): Room.__init__(s,*a,**k); s.moving=[]
    def move(s,name,m,pos):
        """a part with its own middle, so that the game can turn or slide it"""
        o=Mesh(); o.merge(m)
        for g in o.parts.values(): g[1]=[s.lit(add(p,pos),c) for p,c in zip(g[0],g[1])]
        s.moving.append(dict(name=name,mesh=o,pos=pos))
    def save(s,out,name):
        put,s.holds=s.holds,[]; extra=s.moving; keep=s.parts; D=s.d
        kit=[dict(name=k,mesh=m) for k,m in keep.items()]+extra+[dict(name=k,pos=p) for k,p in put]; n=len(kit)
        kit+=[dict(name='elevator-in',matrix=[-1,0,0,0,0,-1,0,0,0,0,1,0,0,-D,0,1]),dict(name='elevator-out',matrix=[1,0,0,0,0,1,0,0,0,0,1,0,0,D,0,1]),dict(name='floor',matrix=[1,0,0,0,0,0,-1,0,0,1,0,0,0,0,0,1],kids=[n,n+1])]
        print(name,write('%s/%s.glb'%(out,name),kit,'=tex/'))
    def tape(s,a,b,w=.9,sag=2.5):
        m=Mesh(); n=16; P=[(a[0]+(b[0]-a[0])*i/n,a[1]+(b[1]-a[1])*i/n-sag*4*(i/n)*(1-i/n),a[2]+(b[2]-a[2])*i/n) for i in range(n+1)]
        for i in range(n):
            g=lambda k,e:(P[k][0],P[k][1]+e*w*math.cos(.5*math.sin(k*.6)),P[k][2]+e*w*math.sin(.5*math.sin(k*.6))); V=[g(i,-1),g(i+1,-1),g(i+1,1),g(i,1)]; m.poly(V,TAPE); m.poly(V[::-1],TAPED)
        s.put('Trim',m)
def pages(m,x,y,z,n,w=3.0,d=3.8): [m.box((x+.2*math.sin(i*1.9+x),y+.2+i*.42,z+.2*math.cos(i*1.3)),(w,.38,d),SHEET[i*7%3],bev=0) for i in range(n)]
def ropes(m,z0,z1,x):
    n=max(1,int(abs(z1-z0)/4)); Z=[z0+(z1-z0)*i/n for i in range(n+1)]
    for z in Z: m.cyl((x,0,z),(x,4.0,z),.24,BRASS,n=8); m.cyl((x,0,z),(x,.35,z),1.0,BRASS,n=12); m.ball((x,4.2,z),.42,BRASS,10,6)
    for a,b in zip(Z,Z[1:]):
        for e in range(4): u,v=e/4,(e+1)/4; y=lambda t:3.7-1.0*4*t*(1-t); V=[(x,y(u)-.5,a+(b-a)*u),(x,y(v)-.5,a+(b-a)*v),(x,y(v)+.1,a+(b-a)*v),(x,y(u)+.1,a+(b-a)*u)]; m.poly(V,TAPE); m.poly(V[::-1],TAPED)
def ends(r,z):
    m=Mesh(); stripes(m,-9,9,-z,-z+2.6,.06,10); stripes(m,-9,9,z-2.6,z,.06,10); m.poly([(-7,.05,z-3),(7,.05,z-3),(7,.05,-z+3),(-7,.05,-z+3)],hexc('d63e36'),flat=True)
    for e in(-6.2,6.2): m.poly([(e-.3,.07,z-3),(e+.3,.07,z-3),(e+.3,.07,-z+3),(e-.3,.07,-z+3)],BRASS,flat=True)
    r.put('Floor',m)
def lobby(out):
    r=Office(20,16,20); [r.lamp(x,15,z,(.95,.98,.85)) for x in(-9,9) for z in(-6,7)]; r.lamp(0,12,-13,(1,.4,.3),.5); r.shell('drawers','lino','iron4'); r.ribs((0,)); [r.hang(x,14.5,z) for x in(-9,9) for z in(-6,7)]
    m=Mesh()
    for e in(-1,1): m.box((e*4.1,6.2,0),(8.0,12.4,.9),(120,126,140)); m.brace(T(e*4.1,.2,.5),7.2,6.4,WHITE,False); m.box((e*4.1,6.9,.5),(8.0,.8,.5),BRASS); m.cyl((e*1.4,7.8,.6),(e*1.4,10,.6),.25,BRASS,n=8)
    r.put('Exit',m,T(0,0,16.2)@RY(180)); ends(r,14.6)
    for s in(-1,1):
        m=Mesh(); m.sheets((0,1.5,0),(9,.7,2.6),WHITE,'bolt',2.6); m.box((0,3.9,-1.1),(9,3.0,.5),hexc('5c6577')); [m.box((e,.7,0),(.8,1.4,2.2),DARK) for e in(-3.6,3.6)]; pages(m,2.8,1.8,0,7,2.2,2.0); r.put('Trim',m,T(s*17.6,0,7)@RY(-90*s)); r.banner(s*19.2,11,7.6,-90*s,.85)
        m=Mesh(); m.sheets((0,3.4,0),(6.4,6.8,2.4),WHITE,'rust',3.4); m.box((0,4.9,1.2),(4.6,2.4,.3),INK); m.box((0,3.0,1.6),(5.0,.5,1.4),BRASS); glare(m,T(0,8.6,-.6),.9); m.box((0,2.9,2.3),(1.2,1.4,.08),CREAM); r.put('Trim',m,T(s*18.6,0,-5)@RY(-90*s))      # the window that has just closed
    r.tape((-19,18,-8),(19,15,-3)); r.tape((19,18,3),(-19,15.5,9)); r.save(out,'row_lobby')
def press(out):
    """the stamping room: everything that goes by is turned down"""
    r=Office(28,40,28); [r.lamp(x,19,z,(.95,.98,.85)) for x in(-11,11) for z in(-28,-8,12,31)]; [r.lights.append((s*23,7,z,(1,.5,.4),.55)) for s in(-1,1) for z in(-24,-8,8,24)]
    r.shell('drawers','lino','iron4'); r.ribs((-32,-16,0,16,32)); [r.hang(x,18.5,z) for x in(-11,11) for z in(-28,-8,12,31)]
    for s in(-1,1):
        m=Mesh(); m.sheets((s*22.5,1.7,0),(6.2,3.4,66),WHITE,'rust',3.4); m.box((s*19.2,3.9,0),(.5,1.2,66),BRASS); m.box((s*25.8,3.9,0),(.5,1.2,66),BRASS)
        for z in range(-32,33,4): m.cyl((s*19.3,2.4,z),(s*18.9,2.4,z),.9,STEEL,n=12)
        for e in(-1,1): m.sheets((s*22.5,5.2,e*34.6),(8,10.4,3.4),WHITE,'bolt',2.6); glare(m,T(s*22.5,11.6,e*34.6)@RY(-90*s),.9)
        r.put('Line',m); a,b=sorted((s*19.4,s*25.6)); m=Mesh(); m.poly([(a,3.6,33),(b,3.6,33),(b,3.6,-33),(a,3.6,-33)],WHITE,'paper',flat=True,uv=[(a/14,33/14),(b/14,33/14),(b/14,-33/14),(a/14,-33/14)]); r.put('MoltenBelt',m)
        for i,z in enumerate((-24,-8,8,24)):
            m=Mesh()
            for e in(-1,1): m.cyl((e*4.6,3.4,0),(e*4.6,19,0),.75,BRASS,n=12); m.sheets((e*4.6,4.3,0),(2.0,1.9,2.6),WHITE,'bolt',2.0)
            m.sheets((0,20.2,0),(12,4.2,6.4),WHITE,'rust',4.2); glare(m,T(0,20.2,2.2),.95); r.put('Frames',m,T(s*22.5,0,z)@RY(-90*s))
            m=Mesh(); m.box((0,3.7,0),(6.6,2.8,4.8),hexc('a8372f')); m.box((0,5.4,0),(7.2,.8,5.4),BRASS); m.box((0,2.15,0),(6.2,.5,4.4),TAPE,bev=0); m.lathe([(2.6,5.8),(1.9,6.8),(1.1,8),(1.0,10.6),(1.9,12.2),(2.2,13.6),(1.7,15),(0,15.5)],DESK,16); glare(m,T(0,3.9,1.6),.46); r.put('Press%d%s'%(i,'L' if s<0 else 'R'),m,T(s*22.5,4.0,z)@RY(-90*s))
    ends(r,38); [r.banner(s*18.0,17,z,0 if z<0 else 180) for s in(-1,1) for z in(-39.0,39.0)]; r.tape((-26,23,-20),(26,20,-12)); r.tape((26,23,6),(-26,20,14)); r.save(out,'row_press')
def forge(out):
    """the shredders: paper pours out of the wall and into the teeth"""
    r=Office(28,40,28,.54); [r.lamp(x,19,z,(.95,.98,.85)) for x in(-9,9) for z in(-29,0,29)]; [r.lights.append((s*22,6,z,(1,.9,.66),.8)) for s in(-1,1) for z in(-28,-10,10,28)]
    r.shell('drawers','lino','iron4'); r.ribs((-33,-20,-7,7,20,33)); [r.hang(x,18.5,z) for x in(-9,9) for z in(-29,0,29)]
    for s in(-1,1):
        a,b=sorted((s*18.6,s*26.4)); m=Mesh(); m.poly([(a,.9,36),(b,.9,36),(b,.9,-36),(a,.9,-36)],WHITE,'paper',flat=True,uv=[(a/18,36/18),(b/18,36/18),(b/18,-36/18),(a/18,-36/18)]); r.put('MoltenPool',m)
        m=Mesh(); m.sheets((s*18.0,.8,0),(1.6,1.6,73),WHITE,'bolt',1.6)
        for z in range(-36,37,6): m.cyl((s*18,1.6,z),(s*18,5.0,z),.28,STEEL,n=7); m.ball((s*18,5.1,z),.45,BRASS,8,5)
        for y in(3.2,4.7): m.cyl((s*18,y,-36),(s*18,y,36),.19,BRASS,n=7)
        for i,z in enumerate((-26.5,0,26.5)):
            m.sheets((s*26.6,18.6,z),(5.4,5.2,11),WHITE,'rust',5.0); m.box((s*23.8,17.0,z),(.5,1.5,8.6),INK); glare(m,T(s*24.0,20.0,z)@RY(-90*s),.85)
            for e in(-1,1): m.sheets((s*23.6,5.6,z+e*6.2),(7.2,9.4,1.6),WHITE,'bolt',2.4)
            m.box((s*20.3,9.9,z),(.8,1.6,13),hexc('5c6577')); m.box((s*20.0,8.0,z),(.4,2.0,10.6),hexc('f2bd3c'))
            [m.box((s*19.75,8.0,z-4.6+e*2.3),(.1,2.0,1.0),INK,bev=0) for e in range(5)]
            f=Mesh(); V=[(s*23.7,7,z+s*4.2),(s*23.7,7,z-s*4.2),(s*23.8,17,z-s*4.2),(s*23.8,17,z+s*4.2)]; f.poly(V,WHITE,'paper',flat=True,uv=[(0,-7/20),(.42,-7/20),(.42,-17/20),(0,-17/20)]); r.put('MoltenFall',f)
            for j,x in enumerate((21.9,25.3)):
                g=Mesh(); g.cyl((0,0,-5.2),(0,0,5.2),1.15,STEEL,n=12)
                for q in range(7):
                    with g.at(RZ(q*25)): gear(g,(0,0,-4.9+q*1.5),1.75,STEEL if q%2 else hexc('c9d2e0'),8,.7)
                r.move('Roll%d%d%s'%(i,j,'L' if s<0 else 'R'),g,(s*x,6.2,z))
        for z in(-13.3,13.3):
            with m.at(T(s*26.6,13,z)@RY(-90*s)@S(2.1)): glare(m,X(),1)
            pages(m,s*21.0,.9,z-2,16); pages(m,s*23.6,.9,z+2,26)
        r.put('River',m)
    ends(r,38); [r.banner(s*18.0,17,-39.0,0) for s in(-1,1)]; r.tape((26,24,-16),(-26,20,-10)); r.save(out,'row_forge')
def store(out):
    """the archive, where Cogs who are away are filed by name"""
    r=Office(28,40,28); [r.lamp(x,19,z,(.95,.98,.85)) for x in(-10,10) for z in(-29,0,29)]; [r.lights.append((s*16,9,z,(1,.86,.6),.55)) for s in(-1,1) for z in(-24,-8,8,24)]
    r.shell('drawers','lino','iron4'); r.ribs((-32,-16,0,16,32)); [r.hang(x,18.5,z) for x in(-10,10) for z in(-29,0,29)]
    for s in(-1,1):
        for i,z in enumerate((-24,-8,8,24)):
            m=Mesh()                        # an empty case for the drawer to slide out of
            for e in(-1,1): m.sheets((e*5.6,10.0,0),(1.2,20,10),WHITE,'rust',5.0)
            for y,h in((1.7,3.4),(13.2,1.0),(20.4,1.6)): m.sheets((0,y,0),(12.4,h,10),WHITE,'bolt',2.4)
            m.box((0,8,-4.6),(10,11,.4),INK,bev=0); m.box((0,16.7,4.3),(10,5.9,1.2),hexc('8f9cb2')); m.box((0,18.0,5.1),(4.6,1.9,.3),BRASS); m.box((0,18.0,5.3),(3.8,1.3,.1),CREAM,bev=0); m.tube([(-2,14.9,5.0),(-1.2,15.8,5.9),(1.2,15.8,5.9),(2,14.9,5.0)],.3,BRASS,8); glare(m,T(0,22.6,1.6),.95)
            r.put('Cases',m,T(s*23.2,0,z)@RY(-90*s)); m=Mesh(); f=hexc('a3b0c6')
            m.box((0,0,4.5),(9.6,8.4,1.0),f); m.box((0,-3.9,0),(9.0,.5,8.6),STEEL); [m.box((e*4.5,-1.6,0),(.4,4.8,8.6),STEEL) for e in(-1,1)]; m.box((0,-1.6,-4.2),(9.0,4.8,.4),STEEL); m.box((0,1.9,5.1),(4.8,2.0,.3),BRASS); m.box((0,1.9,5.3),(4.0,1.4,.1),CREAM,bev=0); m.tube([(-2.2,-1.9,5.0),(-1.3,-.8,6.0),(1.3,-.8,6.0),(2.2,-1.9,5.0)],.34,BRASS,8)
            o=Mesh()
            with o.at(RY(-90*s)): o.merge(m)
            r.move('Drawer%d%s'%(i,'L' if s<0 else 'R'),o,(s*23.0,8.1,z)); r.holds.append(('Head%d%s'%(i,'L' if s<0 else 'R'),(s*23.0,3.0,z)))
    ends(r,38); [r.banner(s*18.0,17,z,0 if z<0 else 180) for s in(-1,1) for z in(-39.0,39.0)]; r.tape((-26,24,-3),(26,21,3)); r.save(out,'row_store')
def office(out):
    """the boardroom, with the one who has to sign everything over the lift"""
    r=Office(36,37.5,36,.52); [r.lamp(x,24,z,(.98,.96,.84),1.15) for x in(-14,14) for z in(-22,0,24)]; r.lights+=[(s*27,8,z,(1,.84,.6),.8) for s in(-1,1) for z in(-26,-6,14,30)]+[(0,26,-28,(1,.5,.4),.9)]
    r.shell('drawers','lino','iron4'); r.ribs((-25,-8,9,26)); [r.hang(x,23,z) for x in(-14,14) for z in(-22,0,24)]
    m=Mesh(); F=hexc('8a94a8'); m.box((0,25,-34.4),(40,21,5),F); m.box((0,36.0,-33.4),(44,2.6,7.5),IRON)
    for s in(-1,1):
        m.ball((s*9.5,27,-32.0),(7.6,5.6,1.5),CREAM,20,8); e=Mesh(); e.ball((s*9.0,26.0,-31.0),(3.9,3.7,1.5),RED,18,9); e.ball((s*8.4,25.6,-29.8),(1.6,1.5,.6),HOT,12,6); r.put('Eyes',e,X(),True); m.ring((s*9.5,27,-30.9),8.3,.9,BRASS,26,7,'z')
        with m.at(T(s*10,33.4,-30.6)@RZ(s*15)): m.box((0,0,0),(17,3.0,3.4),IRON); m.bolts([(e,0,1.8) for e in(-6.4,0,6.4)],.7,BRASS)
        gear(m,(s*25,27,-34.4),7.2,BRASS,12,2.4); m.sheets((s*23,15.4,-33.6),(7,3.0,6),WHITE,'bolt',3.0)
    m.cyl((-1.5,28,-30.6),(1.5,28,-30.6),.8,BRASS,n=8); plate(m,[(-2.4,20.6),(2.4,20.6),(1.0,26),(-1.0,26)],-32,-30,mul(F,1.12)); m.box((0,18.4,-31.9),(28,1.3,1.6),IRON); teeth(m,-13,13,17.9,-31.8,10,2.3); r.put('Head',m)
    for s in(-1,1):
        m=Mesh(); m.box((s*27.6,5.6,1.5),(6.2,.9,66),DESK); m.sheets((s*27.8,2.6,1.5),(4.8,5.2,65),WHITE,'drawers',5.0); m.box((s*24.6,5.6,1.5),(.5,1.2,66.4),BRASS)
        for i,z in enumerate(range(-27,34,10)):          # the board of directors, each behind its own work
            with m.at(T(s*33.2,0,z)@RY(-90*s)): m.sheets((0,5.5,0),(5.6,11,3),WHITE,'rust',3.7); m.slab([(-3.4,8.4),(3.4,8.4),(2.3,12.2),(-2.3,12.2)],-1.4,1.7,(hexc('3e4a66'),hexc('5a3a46'),hexc('3c5a4c'))[i%3]); plate(m,[(-.5,11.9),(.5,11.9),(.7,9.0),(0,8.4),(-.7,9.0)],1.7,1.95,TAPE); glare(m,T(0,14.6,-.4),1.02)
            pages(m,s*27.2,6.0,z-2.4,5+(i*5)%9); pages(m,s*28.6,6.0,z+2.2,3+(i*3)%7); m.cyl((s*26.0,6.0,z+3.6),(s*26.0,8.6,z+3.6),.16,BRASS,n=7); m.ball((s*26.0,8.8,z+3.6),(.9,.5,1.2),hexc('2f6b58'),12,6)
        r.put('River',m); f=Mesh()
        for z in(-22,-2,18):
            k=s; V=[(s*35.3,0,z+k*3),(s*35.3,0,z-k*3),(s*35.3,30,z-k*3),(s*35.3,30,z+k*3)]; f.poly(V,WHITE,'paper',flat=True,uv=[(0,0),(.3,0),(.3,-30/20),(0,-30/20)])
        r.put('MoltenFall',f); [r.banner(s*33.4,21,z,-90*s,1.25) for z in(1,33)]
    m=Mesh(); R_=14.5; n=36
    for i in range(n):
        a,b=2*math.pi*i/n,2*math.pi*(i+1)/n
        for q0,q1,c in((R_,R_-1.2,BRASS),(R_-1.2,0,hexc('c63a33'))): m.poly([(q1*math.sin(a),.06,q1*math.cos(a)),(q0*math.sin(a),.06,q0*math.cos(a)),(q0*math.sin(b),.06,q0*math.cos(b)),(q1*math.sin(b),.06,q1*math.cos(b))],c,flat=True)
    for i in range(12):
        with m.at(RY(i*30)): m.poly([(-1.8,.06,-R_),(-1.2,.06,-R_-2),(1.2,.06,-R_-2),(1.8,.06,-R_)][::-1],BRASS,flat=True)
    stripes(m,-9,9,-35.0,-32.4,.06,10); stripes(m,-9,9,32.4,35.0,.06,10); r.put('Floor',m); r.tape((-34,33,-16),(34,29,-8),1.2,4); r.tape((34,33,8),(-34,29,18),1.2,4); r.save(out,'row_office')
if __name__=='__main__': [f(sys.argv[1]) for f in(lobby,press,forge,store,office) if len(sys.argv)<3 or f.__name__ in sys.argv[2:]]
