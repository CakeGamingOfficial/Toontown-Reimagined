"""The Hideout: the hall under the big case on the Cog Nation city's Lost and Found, where no Cog ever comes. python hideout_room.py
"<assets/cog_nation>"     writes hideout.glb and hideout.json. The way in is at +Z and a Toon walks in looking along -Z."""
import sys,os
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from lost_things import *
from city_base import DISTRICTS,AVENUES
W,ZB,ZF,HI=92.0,-100.0,92.0,58.0
GREEN,LEAF,CORK,PLUMW=hexc('3f7a4a'),hexc('6fae5c'),hexc('c9935a'),(214,186,214)
P=Place('hideout'); P.dark=.60; Q=random.Random(12)
def toon(text,at,turn,w,h,ink='cream'): P.plan.setdefault('toon',[]).append([text]+[round(v,2) for v in(at[0],at[1],at[2],turn,w,h)]+[ink])
class At:
    """a place in the hall with its own measures"""
    def __init__(s,x,z,turn=0.0): s.x=T(x,0,z)@RY(turn); s.turn=turn
    def put(s,m,key='hall'): P.put(key,m,s.x)
    def solid(s,at,d,turn=0.0): p=s.x.p(at); P.box(p[0],p[1],p[2],d[0],d[1],d[2],s.turn+turn)
    def words(s,text,at,w,h,ink='cream',turn=0.0): toon(text,s.x.p(at),s.turn+turn,w,h,ink)
def cardboard(m,w,h,y,z=0.0,tilt=0.0,col=CARD):
    """a sign that a Toon made out of a box"""
    with m.at(T(0,y,z)@RZ(tilt)): m.box((0,0,0),(w,h,.7),col,bev=.15); m.box((0,0,.4),(w-1,h-1,.1),mix(col,WHITE,.22),bev=0); [m.box((e*(w/2-.4),f*(h/2-.4),.5),(3.0,1.1,.12),hexc('e9e2c8'),bev=0) for e in(-1,1) for f in(-1,1)]
# ---- the light: every lamp has a lost umbrella for a shade
LAMPS=[(x,z) for z in(62,22,-18) for x in(-66,-22,22,66)]+[(-66,-60),(66,-60),(-28,-78),(28,-78)]
for x,z in LAMPS: P.lights.append((x,29,z,WARM,.52))
for x,z,k in((0,-36,.7),(0,80,.5),(-50,76,.5),(50,76,.5),(-58,-10,.5),(58,-10,.5)): P.lights.append((x,15,z,(1,.93,.80),k))
# ---- the shell
P.deck('floor',-W,W,ZB,ZF,0,(238,214,196),'planks'); P.deck('roof',-W,W,ZB,ZF,HI,(150,140,166),'rust',False)
def side(a,b):
    P.sheet('walls',a,b,0,11,(206,190,206),'works'); P.sheet('walls',a,b,11,HI,PLUMW,'drawers')
side((-W,ZB),(W,ZB)); side((W,ZB),(W,ZF)); side((-W,ZF),(-W,ZB))
D=T(0,0,ZF)@RY(180); GW,GH=33.2,27.0
P.holed('walls',D,W,HI,PLUMW,'drawers',(GW,GH)); P.passage('walls',D,GW,GH,26)
m=Mesh()
with m.at(S(1.35)): frame(m,24,20,IRON,0,3.2,4.0); [gear(m,(e*15.6,21.4,1.6),3.0,BRASS,10,1.0) for e in(-1,1)]
P.put('hall',m,D); P.plan['gate']=[['hideout out',0,0,ZF-.4,180.0]]
for e in(-1,1): P.wall((e*W,ZF),(e*W,ZB),60); P.wall((e*GW/2,ZF),(e*W,ZF),60); P.box(e*19.4,16,ZF-1.5,6,32,6)
P.wall((-W,ZB),(W,ZB),60)
m=Mesh()
for z in range(-88,92,24): m.box((0,HI-2.2,z),(2*W,4.4,3.6),IRON,bev=.3); m.box((0,HI-4.6,z),(2*W,.8,5.0),GOLD,bev=.1)
for x in(-46,0,46): m.box((x,HI-5.6,-4),(3.0,2.6,190),DARK,bev=.3)
for e in(-1,1):
    m.box((e*(W-.5),11.2,-4),(1.6,1.4,190),GOLD,bev=.2)
    for z in range(-88,92,24): m.sheets((e*(W-1.6),HI/2,z),(3.6,HI,5),WHITE,'bolt',5.0); m.box((e*(W-1.8),1.6,z),(5,3.2,7),DARK,bev=.2)
m.box((0,11.2,ZB+.5),(2*W,1.4,1.6),GOLD,bev=.2)
for x in range(-80,90,32): m.sheets((x,HI/2,ZB+1.6),(5,HI,3.6),WHITE,'bolt',5.0); m.box((x,1.6,ZB+1.8),(7,3.2,5),DARK,bev=.2)
P.put('beams',m,X())
# ---- the shelves: everything that the Cogs have lost since they moved in
for e in(-1,1):
    for z in range(-76,92,24):
        if z>84: continue
        for y in(15,27.5,40):
            m=Mesh(); A=T(e*(W-5.4),0,z)@RY(-e*90); m.box((0,y-.6,0),(19,1.2,9.6),TIMB if 0 else hexc('8a5f3e'),bev=.15); m.box((0,y-.6,4.9),(19,1.5,.5),GOLD,bev=.1); [m.cyl((k*8,y-5,-4),(k*8,y-1,3.6),.45,IRON,n=6) for k in(-1,1)]
            if e>0 and y==40 and z==-76: P.put('shelves',m,A); continue
            u=-7.6
            while u<7.2:
                k=Q.choice((0,1,2,3,4,5,6,7,8,9,10,11,12,13,15,3,0,1)); s=Q.uniform(.78,.98)
                if k in(0,5): u+=1.6
                thing(m,T(u+1.0,y,Q.uniform(-.6,1.4))@RY(Q.uniform(-24,24))@S(s),k,Q); u+=(6.6 if k in(0,5,3) else 5.0)*s+.3
            P.put('shelves',m,A)
# ---- umbrellas
for n,(x,z) in enumerate(LAMPS):
    c=GAY[(n*3+n//4)%8]; y=35.0+(n%3)*1.6; m=Mesh(); m.cyl((0,15,0),(0,HI-y,0),.22,INK,n=5,cap=False)
    with m.at(RZ((n*37%11-5)*1.2)@RY(n*23)): umbrella(m,S(1.55),c,CREAM if n%3 else mix(c,WHITE,.5),False)
    P.put('umbrellas',m,T(x,y,z)); m=Mesh(); m.cyl((0,4.6,0),(0,6.4,0),1.0,BRASS,n=10); m.ball((0,3.2,0),(1.9,2.1,1.9),hexc('fff2c0'),14,8); o=Mesh()
    with o.at(T(x,y,z)): o.merge(m)
    P.ck('lamps').merge(o)
# ---- rugs
def disc(m,x,z,r,c,y): m.cyl((x,0,z),(x,y,z),r,mul(c,.7),n=44,capcol=c)
m=Mesh()
for z in range(28,90,6): m.box((0,.06,z+3),(20,.12,6),hexc('6b4f9a'),bev=0); [m.box((e*9,.1,z+3),(1.0,.16,6),GOLD,bev=0) for e in(-1,1)]
disc(m,0,-2,31,GOLD,.14); disc(m,0,-2,29.6,GREEN,.2); disc(m,0,-2,24.4,GOLD,.25); disc(m,0,-2,23.4,hexc('4f9159'),.3)
with m.at(T(0,.3,-2)@RX(-90)): m.star((0,0),20,0,GOLD,5,.16); m.cyl((0,-.6,.0),(0,-.6,.22),9.4,hexc('d99a4e'),n=30); m.cyl((0,-.4,0),(0,-.4,.32),7.8,CREAM,n=26); m.cyl((0,-.4,0),(0,-.4,.40),2.2,RED,n=16)
P.put('rugs',m,X())
# ---- the heap in the middle of the back, and the bear that nobody will own up to
B=At(0,-66); m=Mesh(); m.lathe([(33,0),(29,3.4),(21,7.6),(10,10),(0,10.4)],hexc('8d7a92'),26); trunk(m,T(0,0,8)@RY(3),LEATHER,36,15,26,5); trunk(m,T(-1,15,6)@RY(-6),PLUM,27,9,20,8); teddy(m,T(0,23.2,4)@RY(4)@S(2.5))
with m.at(T(14.5,20,4)@RZ(-16)@RY(20)): umbrella(m,S(1.9),TAPE,CREAM,False)
for k in range(64):
    a=Q.uniform(-1.9,1.9); r=Q.uniform(19,31)
    if abs(math.sin(a)*r)<19.5 and math.cos(a)*r>-4: continue
    thing(m,T(math.sin(a)*r,max(0,(33-r)*.62),math.cos(a)*r)@RY(math.degrees(a)+Q.uniform(-40,40))@RZ(Q.uniform(-10,10))@S(Q.uniform(.9,1.3)),Q.choice((0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16)),Q)
for a,s,c in((-62,2.2,TEAL),(58,1.9,hexc('3f78c8')),(-96,1.7,DUCK)):
    with m.at(T(24*math.sin(math.radians(a)),5,24*math.cos(math.radians(a)))@RZ(-a*.2)): umbrella(m,S(s*.8),c,CREAM,False)
B.put(m,'heap'); m=Mesh(); cardboard(m,24,6.4,8,21.9,-2); B.put(m); B.words('TOONS ONLY',(0,8,22.5),21,4.2,'green')
B.solid((0,12,8),(37,24,27)); B.solid((0,5,-6),(60,10,34)); B.solid((-22,5,8),(14,10,24)); B.solid((22,5,8),(14,10,24)); B.solid((0,40,4),(20,34,16))
for e in(-1,1):
    with_=Mesh(); banner(with_,25,36); P.put('flags',with_,T(e*46,53,ZB+4.4)); b=Mesh(); banner(b,13,20,GREEN if e<0 else hexc('3f78c8')); P.put('flags',b,T(e*29,51,ZF-3)@RY(180))
P.spin(((W-3,0)[0]*0-76,ZB+3.6,(0,1)),0,44,5.0) if 0 else None
# ---- the belt that it all comes in on
m=Mesh(); y=41.0
m.box((56,y-1.2,-68),(74,1.6,13),INK,bev=0); [m.box((56,y-.4,-68+e*6.8),(75,3.4,1.2),PLUM,bev=.2) for e in(-1,1)]; [m.cyl((x,y-.9,-74),(x,y-.9,-62),.8,STEEL,n=7) for x in range(22,92,5)]; [m.cyl((x,y,-68+e*6.6),(x,HI-2,-68+e*6.6),.7,IRON,n=7) for x in(24,56,86) for e in(-1,1)]
m.box((W-1.6,y+5,-68),(3.6,17,20),GOLD,bev=.4); m.box((W-3.0,y+5,-68),(2.0,13,16),INK,bev=0); [m.box((W-3.4,y+5.5,-74.6+k*2.6),(.5,11,2.2),mul(PLUM,.8 if k%2 else 1.0),bev=0) for k in range(6)]
P.put('belt',m,X()); P.plan['ride']=[[90,y+.1,-68],[21,y+.1,-68],[18,y-4,-67.4],[16,13,-66]]
# ---- the Toon HQ desk
B=At(-64,-10,90); m=Mesh(); [trunk(m,T(x,0,-1),c,10.8,2.4,6.4,n) for n,(x,c) in enumerate(((-11,TEAL),(0,LEATHER),(11,TAPE)))]; m.box((0,2.75,-1),(36,.7,8),hexc('a87446'),bev=.2)
D0=T(0,-2.1,0); m.push(D0); m.cyl((-12,5.2,-1),(-12,6.2,-1),1.5,GOLD,n=14); m.ball((-12,9.0,-1),(2.9,2.9,2.9),hexc('3f8de0'),20,12); [m.ball((-12+a,9+b,-1+c),(1.3,1.0,1.0),LEAF,8,6) for a,b,c in((-1.2,.9,1.7),(1.3,-.5,1.7),(.2,2.1,.9),(2.0,1.1,.4),(-2.1,-.8,.6))]; m.ring((-12,9,-1),3.3,.22,GOLD,22,5,'z')
phone(m,T(12,5.2,-.4)@RY(-14)@S(.8)); mug(m,T(6.5,5.2,.4)@S(.6),TAPE); books(m,T(-5.6,5.2,-1)@S(.7),4,2)
for k in range(5): 
    with m.at(T(.5+k*.3,5.3+k*.12,-.4)@RY(k*13-20)): m.box((0,0,0),(3.4,.1,4.4),CREAM if k%2 else hexc('f2e2b4'),bev=0)
m.x=m.stack.pop()
for e in(-1,1): m.cyl((e*15,0,-7),(e*15,23,-7),.8,hexc('7a5236'),n=8); m.ball((e*15,23.6,-7),(1.3,1.3,1.3),GOLD,9,6)
cardboard(m,29,7.4,18.4,-6.4,1.5,hexc('3f78c8')); [plate(m,[(x-1.3,14.4),(x+1.3,14.4),(x,11.8)],-6.5,-6.2,GAY[k%8]) for k,x in enumerate(range(-13,14,3))]; m.cyl((-15,14.5,-6.4),(15,14.5,-6.4),.15,CREAM,n=4)
B.put(m); B.words('TOON HQ',(0,18.4,-5.9),25,5.2,'yellow'); B.solid((0,3,-1),(36,6,8)); B.solid((0,10,-7),(32,20,2)); P.plan['desk']=[[round(v,2) for v in B.x.p((x,0,6.4))]+[90.0] for x in(-8.5,8.5)]
m=Mesh(); disc(m,-52,-10,15,hexc('3f78c8'),.1); disc(m,-52,-10,13.6,hexc('7fb0e8'),.16); P.put('rugs',m,X())
# ---- the gag shop, out of somebody's wardrobe trunk
B=At(66,-10,-90); m=Mesh(); m.box((0,12,-6),(34,24,7),LEATHER,bev=.8); m.box((0,12.4,-2.6),(30,20.6,.6),hexc('7a3f6a'),bev=0)
for e in(-1,1):
    with m.at(T(e*17,12,-2.6)@RY(-e*58)@T(e*6.5,0,0)): m.box((0,0,-1.6),(13,24,3.2),LEATHER,bev=.6); m.box((0,0,.2),(11,21,.4),hexc('7a3f6a'),bev=0); [m.box((0,k*6.4-6,.9),(10.4,.7,1.6),GOLD,bev=.1) for k in range(3)]; [thing(m,T(e*j*2.6,k*6.4-5.6,1.4)@S(.5),Q.choice((8,9,11,12,13,15)),Q) for k in range(3) for j in(-1,1)]
    for f in(0,24): m.ball((e*16.6,f,-6),(1.8,1.8,4.2),GOLD,9,6)
for k in(10.6,16.6): m.box((0,k,-1.2),(28,.8,3.4),GOLD,bev=.1)
trunk(m,T(-7,0,4)@S(.72),PLUM,18,3.4,7,3); trunk(m,T(7,0,4)@S(.72),TEAL,18,3.4,7,4); m.box((0,2.75,4),(29,.7,6.4),hexc('a87446'),bev=.2)
for i in range(12): u=-16.5+33*(i+.5)/12; c=TAPE if i%2 else CREAM; m.poly([(u-1.38,22.4,6.6),(u+1.38,22.4,6.6),(u+1.38,26.4,-3),(u-1.38,26.4,-3)],c); m.poly([(u-1.38,22.4,6.6),(u-1.38,26.4,-3),(u+1.38,26.4,-3),(u+1.38,22.4,6.6)],mul(c,.6)); m.slab([(u-1.38,22.5),(u-1.38,21.0),(u-.7,20.2),(u+.7,20.2),(u+1.38,21.0),(u+1.38,22.5)],6.3,6.6,c)
[m.cyl((e*15.6,0,6.2),(e*15.6,22.4,6.2),.5,GOLD,n=8) for e in(-1,1)]; cardboard(m,24,6.6,29.4,.6,-2)
m.ball((15,30,0),(3.4,1.5,3.4),hexc('d99a4e'),14,7); m.ball((15,31.4,0),(3.0,1.6,3.0),CREAM,14,7); m.ball((15,33,0),(.8,.8,.8),RED,8,5)
B.put(m); B.words('GAG SHOP',(0,29.4,1.1),21,4.6,'red'); B.solid((0,12,-6),(50,24,9)); B.solid((0,3,4),(29,6,6.4)); [B.solid((e*15.6,8,6.2),(1.6,16,1.6)) for e in(-1,1)]
m=Mesh(); disc(m,52,-10,15,TAPE,.1); disc(m,52,-10,13.6,hexc('f0a08c'),.16); P.put('rugs',m,X())
# ---- who is going, and who wants to come along
B=At(-52,86,180); m=Mesh(); [m.cyl((e*15,0,0),(e*15,24,0),.9,hexc('7a5236'),n=8) for e in(-1,1)]; m.box((0,12.4,0),(33,17,1.4),hexc('7a5236'),bev=.3); m.box((0,12.4,.7),(30.6,14.6,.4),CORK,bev=0)
q=random.Random(5)
for k in range(18):
    u,v=-12.6+(k%6)*5.0+q.uniform(-.7,.7),7.6+(k//6)*4.7+q.uniform(-.5,.5)
    with m.at(T(u,v,1.0)@RZ(q.uniform(-12,12))): c=q.choice((CREAM,hexc('f2e2b4'),hexc('ffe27a'),hexc('bfe4f2'),hexc('f6c0cc'))); m.box((0,0,0),(3.9,3.5,.12),c,bev=0); [m.box((-.2,.7-j*.8,.1),(q.uniform(1.8,3.0),.26,.06),INK,bev=0) for j in range(3)]; m.ball((0,1.5,.2),(.34,.34,.3),RED if k%3 else TEAL,6,4)
for a,b in(((-12.6,8.4),(-2.6,13)),((-2.6,13),(7.4,17.4)),((7.4,17.4),(12.4,8.4))): m.cyl((a[0],a[1],1.35),(b[0],b[1],1.35),.1,RED,n=4)
cardboard(m,29,5.6,24.6,.8,1.5,hexc('ffd76a')); B.put(m); B.words('FIND A GROUP',(0,24.6,1.35),26,3.9,'purple'); B.solid((0,10,0),(34,20,3)); P.plan['board']=[round(v,2) for v in B.x.p((0,0,0))]+[180.0]
# ---- the city, as far as anybody has walked it
B=At(52,87.6,180); m=Mesh(); m.cyl((0,18,-.6),(0,18,.6),15.4,GOLD,n=40,capcol=GOLD); m.cyl((0,18,.5),(0,18,.9),14.2,hexc('efe0bc'),n=40)
COATS=('8e3b46','3f7a58','44659c','8a5f3c','3fa7a3')
def on(a,r): a=math.radians(a); return(r*math.cos(a),18-r*math.sin(a))
for n in sorted(DISTRICTS if isinstance(DISTRICTS,dict) else range(len(DISTRICTS))):
    a=DISTRICTS[n][0]; p=[on(a+d,11.6) for d in(-15,-7,0,7,15)]+[on(a+d,6.4) for d in(15,0,-15)]; m.slab(p if (p[0][0]-18)*0==0 else p,.8,1.15,hexc(COATS[n%5]),back=False); m.slab(p[::-1],.8,1.15,hexc(COATS[n%5]),back=False); c=on(a,9); gear(m,(c[0],c[1],1.3),1.3,BRASS,8,.3)
m.cyl((0,18,.9),(0,18,1.3),3.4,INK,n=20); m.cyl((0,18,1.3),(0,18,1.6),1.5,RED,n=14); c=on(152,10.4); badge(m,T(c[0],c[1],1.2),.42); m.ring((c[0],c[1],1.5),3.2,.3,RED,20,5,'z')
cardboard(m,26,5.0,36,.6,-1.5); cardboard(m,21,3.6,5.0,1.4,2); B.put(m); B.words('YOU ARE HERE',(0,36,1.1),22,3.4,'green'); B.words("(DON'T TELL THE COGS)",(0,5,1.95),19,2.0,'purple'); B.solid((0,10,0),(28,20,3))
# ---- somewhere to sit
B=At(58,44,-90); m=Mesh(); m.box((0,1.8,-2),(26,3.6,11),TAPE,bev=.7); m.box((0,6.2,-7),(26,9,3.4),TAPE,bev=.9); [m.box((e*13.4,3.4,-2),(3.2,6.8,12),mul(TAPE,.86),bev=.8) for e in(-1,1)]; [m.box((e*6,4.2,-1.4),(11.4,1.8,9),hexc('e8705c'),bev=.6) for e in(-1,1)]; [m.ball((a*(13.4),b,-2+c*5.6),(1.1,1.1,1.1),GOLD,8,5) for a in(-1,1) for b in(.8,6.4) for c in(-1,1)]; teddy(m,T(8.4,5,-3)@RY(-14)@S(.55),hexc('a8b6d8'),DUCK)
trunk(m,T(0,0,11)@RY(5),LEATHER,13,3.6,7,9); mug(m,T(-3,3.6,11)@S(.5),TEAL); mug(m,T(2.4,3.6,12)@S(.5),DUCK); m.cyl((0,3.6,10.4),(0,3.9,10.4),1.5,CREAM,n=16); m.ball((0,4.3,10.4),(1.2,.7,1.2),hexc('d99a4e'),12,6); m.ball((0,4.9,10.4),(1.0,.5,1.0),CREAM,10,5)
B.put(m); B.solid((0,4,-3),(30,8,13)); B.solid((0,1.8,11),(13,3.6,7)); m=Mesh(); disc(m,50,44,17,PLUM,.1); disc(m,50,44,15.4,hexc('b79ad8'),.16); P.put('rugs',m,X())
B=At(-56,42,90); m=Mesh(); m.cyl((0,0,0),(0,4.4,0),5.4,hexc('3a3f52'),n=26); m.ring((0,1.4,0),5.45,.55,TAPE,26,6); m.cyl((0,4.4,0),(0,5.0,0),7.4,hexc('4a5068'),n=28)
for i in range(6):
    for j in range(6): m.box((-3.75+i*1.5,5.06,-3.75+j*1.5),(1.5,.12,1.5),CREAM if (i+j)%2 else TAPE,bev=0)
for i,j,c in((0,1,INK),(1,2,INK),(3,1,GOLD),(4,4,GOLD),(2,5,INK),(5,0,GOLD)): m.cyl((-3.75+i*1.5,5.1,-3.75+j*1.5),(-3.75+i*1.5,5.5,-3.75+j*1.5),.52,c,n=10)
for a in(30,150,270): x,z=11*math.sin(math.radians(a)),11*math.cos(math.radians(a)); bowler(m,T(x,0,z)@S(.82),(hexc('6b4a3a'),hexc('3f7a58'),PLUM)[a//120]); B.solid((x,1.6,z),(5,3.2,5))
B.put(m); B.solid((0,2.6,0),(13,5.2,13)); m=Mesh(); disc(m,-56,42,18,hexc('c9763a'),.1); disc(m,-56,42,16.4,hexc('f0c07a'),.16); P.put('rugs',m,X())
# ---- beds, for Toons who came in with no Laff left
B=At(-62,-66,90)
for n,x in enumerate((-15,0,15)):
    c=(TEAL,PLUM,hexc('3f78c8'))[n]; m=Mesh(); m.box((x,1.2,0),(11.4,2.4,19),c,bev=.4); [m.box((x+e*5.4,2.6,0),(.9,1.4,19),mul(c,.8),bev=.1) for e in(-1,1)]; m.box((x,2.9,1.4),(10,1.6,15.4),(CREAM,hexc('ffe9a8'),hexc('f6c0cc'))[n],bev=.5); m.ball((x,4.0,-6.4),(4.0,1.3,2.3),WHITE,14,7); m.box((x,3.9,3.4),(10.3,.5,11),mix(c,WHITE,.25),bev=.15)
    with m.at(T(x,2,-9.6)@RX(-12)): m.box((0,6,-.8),(11.4,12,1.8),c,bev=.4); m.box((0,6,.2),(9.4,10,.3),hexc('7a3f6a'),bev=0); badge(m,T(0,6.4,.4),.55)
    [m.ball((x+e*5.5,.9,f*9.3),(1.0,1.0,1.0),GOLD,7,5) for e in(-1,1) for f in(-1,1)]; B.put(m,'beds'); B.solid((x,2.2,-1),(11.6,4.4,20))
m=Mesh(); cardboard(m,24,5,20,-15.6,-1.5); m.cyl((-9,0,-16),(-9,20,-16),.5,hexc('7a5236'),n=6); m.cyl((9,0,-16),(9,20,-16),.5,hexc('7a5236'),n=6); B.put(m); B.words('NAPS ARE FREE',(0,20,-15.1),21,3.3,'purple')
# ---- the sorting table under the belt
B=At(66,-64,-90); m=Mesh(); m.box((0,4.4,-2),(27,1.0,9),hexc('a87446'),bev=.2); [m.cyl((a*12,0,-2+b*3.4),(a*12,4,-2+b*3.4),.7,IRON,n=7) for a in(-1,1) for b in(-1,1)]
for n,(u,k) in enumerate(((-10,12),(-5,11),(0,7),(5.4,4),(10,14))): thing(m,T(u,4.9,-2)@RY(n*17-30)@S(.72),k,Q)
for n,(u,t,c) in enumerate(((-11,'HATS',TEAL),(0,'SHOES',TAPE),(11,'NO IDEA',PLUM))):
    with m.at(T(u,0,7)): m.box((0,2.5,0),(9,5,7),CARD,bev=.1); m.box((0,5.0,0),(8,.3,6),INK,bev=0); m.box((0,2.6,3.55),(7.4,2.4,.15),c,bev=0); [(bowler,shoe,lambda m,x:thing(m,x,Q.choice((9,15,11,16)),Q))[n](m,T(-1.8+j*1.9,4.2+j%2*.8,-.6+j%2)@RY(j*50)@RZ(j*14-20)@S(.66)) for j in range(3)]
    B.words(t,(u,2.6,10.7),6.6,1.7,'cream')
B.put(m); B.solid((0,2.6,-2),(27,5.2,9)); B.solid((0,2.6,7),(32,5.2,7))
# ---- what stands about
for x,z,k,t in((-30,84,13,150),(33,82,5,200),(-84,16,16,90),(84,20,5,-90),(-84,64,7,120),(84,70,3,-120),(-32,-84,5,20),(33,-86,0,-10)):
    m=Mesh(); thing(m,RY(t)@S(1.3),k,Q); P.put('hall',m,T(x,0,z)); P.box(x,4,z,7,8,7)
for x,z in((-24,86),(25,86)): m=Mesh(); m.lathe([(3.4,0),(3.0,6),(3.6,8.4),(3.2,8.6)],BRASS,16); m.cyl((0,8,0),(0,8.2,0),3.1,INK,n=16); [m.merge(at_((lambda o:(brolly(o,S(.95),GAY[k+1]),o)[1])(Mesh()),T(1.4*math.sin(k*2.1),3.0,1.4*math.cos(k*2.1))@RY(k*120)@RX(9))) for k in range(3)]; P.put('hall',m,T(x,0,z)); P.box(x,5,z,6,10,6)
P.plan['floor']=260; P.save()
print({k:len(v) for k,v in P.plan.items() if hasattr(v,'__len__')}); [print(c,sum(len(q[3]) for q in g.parts.values())//3,end='  ') for c,g in P.chunks.items()]
