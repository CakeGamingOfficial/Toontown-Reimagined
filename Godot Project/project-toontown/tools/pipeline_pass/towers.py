"""The Cog Strongholds of Red Tape Row: a filing cabinet as tall as a building, with a Cog's face in its drawers and a door in its mouth."""
from steelwork import *
from strongholds import COATS,STEEL,PIPE,CREAM,teeth
TEX.setdefault('drawers',{'file':'drawers.png','tile':10.0})
TAPE,TAPED=hexc('d8352f'),hexc('8f1f22')
def ribbon(m,pts,w):
    """tape laid on a face, a little proud of it"""
    for a,b in zip(pts,pts[1:]): d=unit(sub(b,a)); n=(-d[1]*w,d[0]*w,0); V=[sub(a,n),sub(b,n),add(b,n),add(a,n)]; c=cross(sub(V[1],V[0]),sub(V[2],V[0])); V=V if c[2]>0 else V[::-1]; m.poly(V,TAPE); m.poly(V[::-1],TAPED)
def cabinet(coat):
    """The foot of the doorway is the origin, and it stands back along -Z."""
    m=Mesh(); dk=mul(coat,.62); lt=mix(coat,WHITE,.16); W=15.0
    m.sheets((0,1.6,-7),(W*2+2.4,3.2,15.4),WHITE,'rust',5.0)
    m.box((0,27.5,-7.6),(W*2-1.2,49,12.4),coat)                                     # the cabinet
    for s in(-1,1): m.sheets((s*(W-.6),26,-6.8),(3.0,47,14.2),WHITE,'bolt',3.0); m.box((s*(W-.6),50.0,-6.8),(4.2,1.8,15.4),DARK); beacon(m,(s*(W-.6),50.8,-2.0),2.0)
    for s in(-1,1):                        # two plain drawers on each side of the door, hanging open by a hand
        for y,o in((6.0,1.4),(12.4,.4)):
            x=s*10.3; m.box((x,y,-1.6+o/2),(6.2,5.6,2.6+o),lt); z=-.25+o; m.box((x,y+1.2,z),(3.6,1.6,.3),BRASS); m.box((x,y+1.2,z+.15),(2.9,1.05,.2),CREAM,bev=0); m.tube([(x-1.5,y-1.5,z),(x-.9,y-.8,z+.7),(x+.9,y-.8,z+.7),(x+1.5,y-1.5,z)],.24,BRASS,7)
            for e in range(4): m.box((x+.2*math.sin(e*2.1),y+3.0+.3*math.sin(e*1.7),z-.8-e*.5),(5.0,1.1,.1),CREAM if e%2 else hexc('ecd59e'),bev=0) if o>1 else None
    # the face, in the biggest drawer
    m.box((0,31.5,-1.0),(27.0,19.5,3.0),lt); m.box((0,31.5,.4),(25.4,18.0,.5),coat)
    for s in(-1,1):
        m.ball((s*6.1,32.6,.6),(5.1,4.0,1.3),INK,20,8); m.ball((s*6.1,32.4,1.2),(4.1,3.1,1.5),RED,20,10); m.ball((s*5.4,31.9,2.5),(1.45,1.3,.5),HOT,12,6); m.ring((s*6.1,32.5,1.7),5.5,.5,BRASS,24,6,'z')   # it wears glasses
        with m.at(T(s*6.7,37.8,1.9)@RZ(s*17)): m.box((0,0,0),(12.2,2.8,3.0),hexc('5c6577')); m.bolts([(e,0,1.6) for e in(-4.6,0,4.6)],.55,BRASS)
        m.cyl((s*11.6,32.9,1.7),(s*13.8,34.0,-.4),.4,BRASS,n=7)
    m.cyl((-1.1,33.4,1.9),(1.1,33.4,1.9),.45,BRASS,n=8); plate(m,[(-1.9,25.0),(1.9,25.0),(.8,31.4),(-.8,31.4)],.5,2.4,lt)
    m.box((0,46.0,-1.2),(26.6,6.8,2.6),lt); [m.box((x,46.4,.3),(3.0,2.8,.4),DARK) for x in(-9,-4.5,0,4.5,9)]; [m.box((x,46.4,.5),(2.2,2.0,.3),hexc('ffd873') if i!=1 else hexc('5a5470'),bev=0) for i,x in enumerate((-9,-4.5,0,4.5,9))]
    for s in(-1,1): m.cyl((s*9,51.5,-9),(s*9,60,-9),1.9,STEEL,n=12); m.cyl((s*9,59,-9),(s*9,60.6,-9),2.5,BRASS,n=12); m.cyl((s*9,60.5,-9),(s*9,60.8,-9),1.7,INK,n=12)
    gear(m,(0,54.6,-6),5.4,BRASS,12,1.6); glare(m,T(0,54.2,-5.2),1.0)
    # the name, the teeth and the door
    m.box((0,18.6,1.0),(21.4,4.2,3.4),hexc('6a7486')); m.box((0,18.6,2.8),(19.8,2.9,.3),INK,bev=0); m.bolts([(u,18.6,2.8) for u in(-10.3,10.3)],.3,BRASS); m.sheets((0,15.4,.9),(21.6,2.4,4.2),WHITE,'bolt',2.4)
    teeth(m,-6.2,6.2,14.3,2.2,7,2.1); teeth(m,-9.6,-6.4,14.3,2.5,1,3.2); teeth(m,6.4,9.6,14.3,2.5,1,3.2); m.box((0,6.3,-1.0),(12.8,12.6,.4),INK,bev=0)
    for s in(-1,1):
        m.sheets((s*6.9,7.2,.3),(1.6,14.4,2.8),WHITE,'bolt',2.4); m.box((s*3.05,6.2,-.5),(5.9,12.4,.9),dk); m.brace(T(s*3.05,.2,-.02),5.5,6.0,WHITE,False); m.box((s*3.05,6.5,0),(5.9,.7,.5),BRASS); m.cyl((s*1.1,7.6,.1),(s*1.1,9.6,.1),.22,BRASS,n=8); m.box((s*3.3,9.4,0),(3.4,3.2,.2),hexc('ff9a3c'),bev=0); [m.box((s*3.3+e,9.4,.15),(.25,3.3,.2),DARK) for e in(-1.1,0,1.1)]
    stripes(m,-7.5,7.5,.9,4.2,.17,8)
    ribbon(m,[(-13.4,24.5,2.15),(-2,21.9,2.15),(13.4,24.2,2.15)],.85); ribbon(m,[(-13.4,42.9,2.15),(3,40.6,2.15),(13.4,42.4,2.15)],.8)     # tied shut
    with m.at(T(9.6,42.1,2.6)@RZ(-18)):
        for s in(-1,1): m.ball((s*1.5,.5,0),(1.5,.95,.5),TAPE,10,6); m.slab([(0,0),(s*1.9,-3.4),(s*.7,-3.1)] if s<0 else [(0,0),(s*.7,-3.1),(s*1.9,-3.4)],-.1,.1,TAPE)
        m.ball((0,.3,.3),(.7,.7,.5),TAPED,8,5)
    return m
