"""What the Cogs have done to the cabin in Chip 'n Dale's Park. python cabin.py "<assets/cog_nation>"
It stands on assets/tunnels/landmark_cabin.glb: the front looks along +Z, the doorway is 13 wide and 10.6 high with its logs at z 4.5 to 8,
the board over it is at y 16 to 23 and z 3.8, and the tunnel behind is 18 wide and 11.6 high."""
import sys,os
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from steelwork import *
OUT=sys.argv[1]; STEEL=hexc('8d98aa'); PIPE=hexc('b0663a')
def ribs(m):
    """steel hoops, lamps and pipes inside the tunnel"""
    for z in(1.4,-4.0,-9.4):
        for s in(-1,1): m.sheets((s*8.8,5.7,z),(1.1,11.4,1.3),WHITE,'bolt',2.3); m.slab([(s*8.5,7.6),(s*8.5,11.4),(s*4.6,11.4)][::s],z-.5,z+.5,STEEL)
        m.sheets((0,11.1,z),(17.0,1.0,1.3),WHITE,'bolt',2.3)
        with m.at(T(0,10.6,z)): m.cyl((0,0,0),(0,-.5,0),.9,BRASS,n=12); m.ball((0,-.7,0),(.65,.55,.65),RED,10,6)
    joints(m,[(-7.5,9.9,2.0),(-7.5,9.9,-10.5)],.55,PIPE); joints(m,[(-7.9,8.5,2.0),(-7.9,8.5,-10.5)],.4,BRASS); joints(m,[(7.6,9.8,2.0),(7.6,9.8,-10.5)],.65,STEEL)
def taken():
    m=Mesh()
    for s in(-1,1):                        # steel bolted over the door's logs
        m.sheets((s*7.2,5.4,6.9),(1.5,10.8,3.4),WHITE,'bolt',2.5)
        for y in(1.2,10.0): m.sheets((s*9.2,y,7.4),(5.4,2.0,2.8),WHITE,'rust',3.2); m.bolts([(s*9.2+e,y,8.9) for e in(-2.1,0,2.1)],.33,BRASS)
        m.brace(T(s*9.3,2.3,8.72),3.6,6.6,WHITE,False); beacon(m,(s*9.3,13.6,7.0),1.35)
    m.sheets((0,12.0,7.2),(22.5,2.5,3.2),WHITE,'rust',3.2); stripes(m,-6.4,6.4,6.2,9.4,.16,8); m.sheets((0,.02,3.0),(13,.24,6.2),WHITE,'iron4',6.0)
    with m.at(T(0,12.0,8.8)): glare(m,X(),.62)
    # a new board over the old one
    m.box((0,19.5,4.6),(25.4,8.0,1.6),hexc('6a7486')); m.box((0,19.5,5.5),(23.2,6.0,.35),INK,bev=.1); m.bolts([(u,y,5.5) for u in(-12.1,-6,0,6,12.1) for y in(16.0,23.0)],.3,BRASS)
    # the biggest gear that would fit, right where the window was, and what drives it
    gear(m,(0,30.3,3.4),6.4,STEEL,12,1.9); gear(m,(0,30.3,5.0),4.5,BRASS,14,.7); glare(m,T(0,29.8,5.3),1.25)
    gear(m,(-9.4,26.4,3.6),3.0,BRASS,10,1.1); gear(m,(9.4,26.4,3.6),3.0,PIPE,10,1.1)
    # pipes up the front, into the wall and out of the roof
    joints(m,[(15.6,0,6.6),(15.6,13.5,6.6),(15.6,15.6,2.2)],1.15,PIPE); joints(m,[(18.3,0,6.0),(18.3,8.0,6.0),(18.3,9.8,1.5)],.8,STEEL); joints(m,[(-15.8,0,6.4),(-15.8,11.0,6.4),(-15.8,13.0,2.2)],1.0,STEEL)
    dial(m,T(15.6,7.5,7.7),1.3,75); m.ring((-15.8,6.0,7.9),1.5,.22,hexc('d2483a'),18,6,'z'); [m.cyl((-15.8+1.5*math.cos(a),6+1.5*math.sin(a),7.9),(-15.8-1.5*math.cos(a),6-1.5*math.sin(a),7.9),.13,hexc('d2483a'),n=5) for a in(.4,1.97)]
    for x,z,h in((12.5,-9.0,45.0),(-13.0,-15.0,41.0)):
        m.sheets((x,29.0,z),(5.2,9.0,5.2),WHITE,'rust',4.5); m.cyl((x,33,z),(x,h,z),1.9,STEEL,n=14); [m.cyl((x,y,z),(x,y+.8,z),2.2,BRASS,n=14) for y in(34.5,(h+34)/2,h-1.0)]; m.cyl((x,h-.3,z),(x,h+.2,z),1.5,INK,n=14)
    ribs(m); return m
def hint():
    """before anybody knows: a few things that do not belong on a cabin"""
    m=Mesh()
    for y,a in((8.7,7),(4.2,-9)):
        with m.at(T(0,y,7.0)@RZ(a)): m.box((0,0,0),(15.0,1.5,.5),mul(LOG,1.05),'board'); m.bolts([(k*6.7,e,.25) for k in(-1,1) for e in(-.35,.35)],.2,IRON)
    gear(m,(12.4,20.4,2.8),2.6,BRASS,10,.9); joints(m,[(15.6,0,6.4),(15.6,6.5,6.4),(15.6,8.3,2.4)],1.0,PIPE); dial(m,T(15.6,4.0,7.4),1.1,20)
    for s in(-1,1): m.ball((s*1.5,6.2,-9.0),(.85,.55,.3),RED,12,6); m.ball((s*1.4,6.15,-8.7),(.28,.24,.15),HOT,8,4)
    return m
for n,f in(('cabin_taken',taken),('cabin_hint',hint)): print(n,write('%s/%s.glb'%(OUT,n),[dict(name='Dress',mesh=f())],'=tex/'))
