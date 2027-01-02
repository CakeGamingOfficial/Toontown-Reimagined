"""What the districts of the Cog Nation city share: the place to build at, signs, shop fronts, boards and the way a district is lit and saved.
A district calls begin() and only then takes over what is in here, since the colors are its own. hard_sell.py is one, penny_place.py another.
A district's own axes: its middle is 0, +Z looks at Chairman Tower and a Toon comes in from there."""
import sys,os
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import city_base
from city_base import *
TEX['glass']={'blend':.30,'tile':8.0}
BLACK=hexc('2b2d3a'); LITE=hexc('fff0b0'); NIGHT=hexc('343a52'); RIM=hexc('d4dbe6'); WIN_=(232,214,222)
def begin(which,name,coat,deep,rose):
    """which of the DISTRICTS it is, or None for the Hideout, the name of its files and its three colors, from strong to dark to light"""
    global H,P,ANGLE,COAT,DEEP,ROSE,NAME
    NAME=name; ANGLE=HIDEOUT if which is None else DISTRICTS[which][0]; COAT,DEEP,ROSE=hexc(coat),hexc(deep),hexc(rose); H=City(name); H.dark=.47; H.lights=list(city_base.P.lights); lay_out(H); P=H; H.found=False
class Spot:
    """a place to build at: a mesh is put down here and words, walls and lights are given in its own measures"""
    def __init__(s,x,z,turn=0.0,big=1.0,y=0.0):
        ox,oz=pt(LOT,ANGLE); s.turn=inward(ANGLE)+turn; s.big=big; s.x=T(ox,0,oz)@RY(inward(ANGLE))@T(x,y,z)@RY(turn)@S(big)
    def put(s,m,key=None): p=s.x.p((0,0,0)); H.put(key or 'sell_'+cell(p[0]*3,p[2]*3),m,s.x)
    def words(s,text,at,w,h,ink='amber',turn=0.0): H.label(text,s.x.p(at),s.turn+turn,w*s.big,h*s.big,ink)
    def flash(s,texts,at,w,h,ink='amber',turn=0.0,beat=1.6): p=s.x.p(at); H.plan.setdefault('flash',[]).append([texts]+[round(v,2) for v in(p[0],p[1],p[2],s.turn+turn,w*s.big,h*s.big)]+[ink,beat])
    def solid(s,at,d,turn=0.0): p=s.x.p(at); H.box(p[0],p[1],p[2],d[0]*s.big,d[1]*s.big,d[2]*s.big,s.turn+turn)
    def light(s,at,c=WARM,k=.9,far=420.0): p=s.x.p(at); H.found or H.lights.append((p[0],p[1],p[2],c,k,far))
    def move(s,kind,part,at,turn=0.0,big=1.0,*more): p=s.x.p(at); H.plan.setdefault(kind,[]).append([part]+[round(v,3) for v in(p[0],p[1],p[2],s.turn+turn,s.big*big)]+list(more))
    def slope(s,top,foot,w): H.plan.setdefault('slope',[]).append([round(v,2) for v in s.x.p(top)+s.x.p(foot)]+[w*s.big])
    def bulbs(s,pts,r=.55,c=LITE):
        """lamps that take turns: the dim ones are always there, and the two bright sets are shown in turn"""
        for n,p in enumerate(pts):
            m=Mesh(); m.ball(p,(r*.9,)*3,hexc('8a5f3a'),6,4); H.ck('bulb_base').merge(at_(m,s.x)); m=Mesh(); m.ball(p,(r*1.25,)*3,c,6,4); H.ck('bulbs_a' if n%2 else 'bulbs_b').merge(at_(m,s.x))
def at_(m,x):
    o=Mesh()
    with o.at(x): o.merge(m)
    return o
def edge(w,h,x=0,y=0,z=0,gap=2.4):
    """points all the way round a board"""
    nx,ny=max(2,int(round(w/gap))),max(1,int(round(h/gap))); a,b=w/2,h/2
    return [(x-a+w*i/nx,y+b,z) for i in range(nx)]+[(x+a,y+b-h*i/ny,z) for i in range(ny)]+[(x+a-w*i/nx,y-b,z) for i in range(nx)]+[(x-a,y-b+h*i/ny,z) for i in range(ny)]
def horn(m,x,L,r,col=None,hand=True):
    """a loudspeaker that shouts along +Z"""
    col=col or ROSE
    with m.at(x@RX(90)):
        m.lathe([(0,-L*.10),(r*.30,-L*.10),(r*.34,-L*.02),(r*.27,L*.05),(r*.30,L*.34),(r*.46,L*.62),(r*.72,L*.84),(r,L)],col,20); m.lathe([(r*.95,L),(r*.66,L*.84),(r*.38,L*.60),(r*.16,L*.40),(0,L*.38)],DEEP,20)
        m.ring((0,L,0),r*.985,r*.065,GOLD,24,6); m.ring((0,L*.06,0),r*.30,r*.05,GOLD,16,5); m.ball((0,L*.46,0),(r*.17,L*.10,r*.17),GOLD,10,6)
    if hand:
        with m.at(x): m.tube([(0,-r*.25,L*.02),(0,-r*.85,L*.05),(0,-r*.95,L*.22),(0,-r*.32,L*.34)],r*.075,BLACK,7)
def board(m,w,h,y,z=0.0,col=None):
    """a sign with a frame that bulbs fit on"""
    m.box((0,y,z-.3),(w+4.4,h+4.4,2.2),col or DEEP); m.box((0,y,z+.7),(w+1.4,h+1.4,.7),GOLD); m.box((0,y,z+1.0),(w,h,.5),INK,bev=0)
def suitdoor(m,x,w,h,coat):
    with m.at(x): [m.merge(leaf_(w,h,s,coat)) for s in(-1,1)]; frame(m,w,h,IRON,0,1.1,1.8)
def necktie(m,x,h,col=TAPE,band=GOLD):
    """hangs down from the origin"""
    with m.at(x@S(h/20.0)):
        plate(m,[(-2.3,0),(2.3,0),(1.5,-3.2),(-1.5,-3.2)],0,1.9,mix(col,WHITE,.14)); plate(m,[(-1.5,-3.2),(1.5,-3.2),(3.6,-16.6),(0,-20),(-3.6,-16.6)],.1,1.4,col)
        for k in range(3): y=-6.4-k*3.6; w=1.75+k*.56; plate(m,[(-w,y-.7),(w,y+1.0),(w+.1,y-.3),(-w-.1,y-2.0)],1.35,1.6,band)
def price(m,x,s=1.0,col=GOLD):
    """a price tag on a string"""
    with m.at(x@S(s)): plate(m,[(-5,-3),(3,-3),(5.5,0),(3,3),(-5,3)],0,.5,col); plate(m,[(-4.3,-2.4),(2.8,-2.4),(4.7,0),(2.8,2.4),(-4.3,2.4)],.5,.6,CREAM); m.ring((3.4,0,.6),.6,.16,DARK,10,5,'z'); m.tube([(3.4,0,.3),(6.0,2.2,-.2),(6.6,5,-.5)],.12,INK,5)
def shop(s,name,line,coat,topper,goods,signs=None,tall=34,w=42,d=34):
    """a shop front at z 0, standing back along -Z"""
    m=Mesh(); k=mul(coat,.64); m.sheets((0,1.3,-d/2),(w,2.6,d+1.6),WHITE,'rust',5.2); m.box((0,tall/2+2,-d/2),(w-1.2,tall-3,d-1.2),coat,bev=.8); block(m,(0,tall/2+6,-d/2-.4),(w-.9,tall*.42,d-.6),WIN_,'windows',26.0)
    for e in(-1,1): m.sheets((e*(w/2-2.1),tall/2+1,-.6),(4.2,tall,4.2),WHITE,'bolt',4.2); m.box((e*(w/2-2.1),tall+1.4,-.6),(5.4,1.8,5.4),GOLD); m.box((e*(w/2-2.1),1.6,-.4),(5.2,3.2,5.2),DARK)
    m.box((0,tall+.6,-d/2),(w+.8,2.4,d+1.2),DARK); m.box((0,tall+2.0,-d/2),(w-1,1.0,d-1),GOLD)
    door=-10.0; suitdoor(m,T(door,2.6,-.2),10.5,13.4,NIGHT)                                                  # the door is on the left and the window on the right
    m.box((7.2,10.3,-.4),(20.6,13.6,1.4),GOLD); m.box((7.2,10.3,.1),(19.0,12.0,1.0),hexc('ffdf98'),bev=0); m.box((7.2,4.0,1.2),(21,1.6,3.6),k)
    with m.at(T(7.2,4.8,1.6)): goods(m)
    for i in range(10): x=-w/2+4.4+(w-8.8)*(i+.5)/10; c=CREAM if i%2 else ROSE; q=(w-8.8)/20; m.poly([(x-q,17.2,6.6),(x+q,17.2,6.6),(x+q,20.8,.4),(x-q,20.8,.4)],c); m.poly([(x-q,17.2,6.6),(x-q,20.8,.4),(x+q,20.8,.4),(x+q,17.2,6.6)],mul(c,.5)); m.slab([(x-q,17.25),(x-q,16.0),(x-q*.5,15.2),(x+q*.5,15.2),(x+q,16.0),(x+q,17.25)],6.3,6.6,c)
    m.box((0,20.9,.6),(w-8,.9,1.2),GOLD); board(m,w-10,6.0,26.2,.4); topper(m,tall+2.4); s.put(m)
    s.words(name,(0,26.2,1.85),w-13,4.3); s.bulbs(edge(w-8.2,7.8,0,26.2,1.5,2.5),.52)
    b=Mesh(); b.box((7.2,2.0,3.2),(19,2.4,.6),INK); s.put(b); s.words(line,(7.2,2.0,3.6),18,1.5,'cream'); s.solid((0,tall/2,-d/2+.4),(w,tall,d+2.4)); s.light((-2,13,11),WARM,1.0,300); s.light((8,30,16),(1,.8,.7),.55,500)
    if signs:                                                                                                # one more sign that sticks out over the street
        m=Mesh(); x=w/2-2.1; m.box((x,29,5.6),(1.0,1.2,9),IRON)
        with m.at(T(x,23.5,7.4)@RY(90)): m.box((0,0,0),(9,9.6,1.4),DEEP); [m.box((0,0,q*.8),(7.6,8.2,.3),INK,bev=0) for q in(-1,1)]
        s.put(m); [s.flash(signs,(x+q*1.0,23.5,7.4),7.0,7.4,'amber',q*90,1.1) for q in(-1,1)]
def steps(m,s,w,z,n=3,h=3.4,d=3.0):
    for k in range(n): q=h/n*(k+1); m.box((0,q/2,z+(n-1-k)*d),(w,q,8.0),RIM,bev=.2)
def ledge(m,w,d,h=6.0,z=0):
    m.sheets((0,h/2,z),(w,h,d),WHITE,'rust',6.4); m.box((0,h+.6,z),(w-2,1.6,d-2),GOLD)
def awning(m,z,w=24,y=27.4): m.slab([(-w/2,y+.2),(w/2,y+.2),(w*.4,y+4.2),(-w*.4,y+4.2)],z-10,z,ROSE); m.box((0,y,z-.4),(w+.6,1.2,1.2),GOLD)
def door_(m,z,coat=NIGHT,w=16,h=20):
    suitdoor(m,T(0,7.4,z),w,h,coat); awning(m,z+10)
    for k in range(4): m.box((0,1.0+k*1.9,z+11.9-k*1.9),(24-k,2.0,7.6),RIM,bev=.3)
def easel(s,text):
    m=Mesh()
    for e in(1,-1):
        with m.at(T(0,0,e*1.5)@RX(-e*13)): m.box((0,4.4,0),(7.6,8.8,.6),hexc('8a5a3a')); m.box((0,4.6,e*.35),(6.6,7.4,.2),INK,bev=0)
    m.box((0,8.7,0),(8,.7,1.4),GOLD); s.put(m); s.solid((0,4,0),(7.6,8,4)); A=Spot.__new__(Spot); A.big=s.big; A.turn=s.turn; A.x=s.x@T(0,0,1.5)@RX(-13); p=A.x.p((0,4.6,.62)); H.plan.setdefault('lean',[]).append([text]+[round(v,2) for v in(p[0],p[1],p[2],s.turn,6.0*s.big,6.6*s.big)]+['cream',-13])
def billboard(s,signs,w,h,y,ink='amber'):
    m=Mesh(); [(m.cyl((e*w*.34,0,-2),(e*w*.34,y+h*.4,-2),1.1,IRON,n=8),m.cyl((e*w*.34,0,-9),(e*w*.34,y+h*.2,-2),.7,IRON,n=6)) for e in(-1,0,1)]; board(m,w,h,y,0); m.sheets((0,y,-1.9),(w+2,h+2,.8),WHITE,'rust',6.0); scowl(m,T(0,y+h/2+4.6,0),1.3); [horn(m,T(e*(w/2-1),y+h/2+5,-1)@RY(e*20),8,3.8) for e in(-1,1)]; s.put(m); s.flash(signs,(0,y,1.7),w-2,h-1.4,ink); s.bulbs(edge(w+2.6,h+2.6,0,y,1.4,3.0),.72); s.light((0,y,20),WARM,.6,900)
def street(x0,x1,z0,z1,c,mat,y,key='street'):
    """a flat piece of floor"""
    A=Spot(0,0); nx,nz=max(1,int(round((x1-x0)/11))),max(1,int(round((z1-z0)/11)))
    for i in range(nx):
        for j in range(nz): city_base.floor_(key,[A.x.p((x0+(x1-x0)*u/nx,y,z0+(z1-z0)*v/nz)) for u,v in((i,j),(i+1,j),(i+1,j+1),(i,j+1))],c,mat)
def finish(lay):
    """the lights hang on the things themselves, so everything is laid out twice: once to find them and once to be lit by them"""
    H.near={}; lay(); H.ready(); H.chunks.clear(); H.plan=dict(wall=[],box=[],label=[],prop=[],lamp=[]); H.found=True; lay()
K=Place('x'); K.dark=.96
def bit_(name,m): K.put(name,m,X())
def save():
    write(OUT+'/%s_bits.glb'%NAME,[dict(name=q,mesh=K.chunks[q]) for q in sorted(K.chunks)],'=tex/')
    H.plan['home']=[round(v,2) for v in(pt(LOT,ANGLE)[0],0,pt(LOT,ANGLE)[1],inward(ANGLE))]; H.plan['floor']=2; H.save()
    for c,g in sorted(H.chunks.items(),key=lambda e:-sum(len(q[3]) for q in e[1].parts.values()))[:10]: print(c,sum(len(q[3]) for q in g.parts.values())//3,end='  ')
    print(); print({k:len(v) for k,v in H.plan.items() if hasattr(v,'__len__')})
