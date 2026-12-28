"""Models the pieces of the estate yard and works out where they stand on each of the six
estates. East is +x, north is -z. Nothing lands on a path, a tree, a garden plot, the water
or a slope. estate_yard.gd puts every piece down on the real ground."""
import json
from pieces import *
OUT=sys.argv[1]; G=json.load(open(os.path.join(HERE,'ground.json')))
HIGH=G['high']; TREE=G['tree']; TRI=[G['path'][i:i+3] for i in range(0,len(G['path']),3)]
BEDS=[(-37,57,60),(106,86,75),(-91,135,135),(52,15,0),(58,-96,150),(-30,-80,15)]   # garden_plots.gd _BEDS
BED=[(-7.8,3.5,2.2),(7.8,3.5,2.2),(-5.6,-3.5,5),(5.6,-3.5,5),(0,3.5,3.7),(0,8.8,1.8)]     # each bed, half as long, and the barrow
CANNON=[(-110,-66),(65.7,-71.1),(-53.8,-104.5),(39.6,1.5),(61.3,62.8),(-43.8,75.2)]
LOOP=[(-70,93),(-88,60),(-88,38),(-86,15),(-80,-20),(-68,-45),(-40,-63),(-20,-68),(12,-64),(30,-59),(52,-52),(82,-55),(95,-51),(105,-37),(105,-20),(98,5),(88,32),(72,53),(57,61),(35,65),(0,62),(-17,66),(-30,80),(-46,92)]
POND=(13,130); FISH=(30,126,18); DOCKS=[(49.1,124.8),(46.5,134.7),(41.3,144.6),(46.8,113.7)]
def H(x,z):
    a,b=(x+200)/4,(z+200)/4; i,j=int(a),int(b)
    if not(0<=i<100 and 0<=j<100): return -99
    u,v=a-i,b-j; return (HIGH[j][i]*(1-u)+HIGH[j][i+1]*u)*(1-v)+(HIGH[j+1][i]*(1-u)+HIGH[j+1][i+1]*u)*v
def slope(x,z,r=2.5): return max(abs(H(x+r,z)-H(x-r,z)),abs(H(x,z+r)-H(x,z-r)))/(2*r)
def seg(x,z,a,b):
    dx,dz=b[0]-a[0],b[1]-a[1]; t=max(0,min(1,((x-a[0])*dx+(z-a[1])*dz)/((dx*dx+dz*dz) or 1))); return math.hypot(x-a[0]-t*dx,z-a[1]-t*dz)
def inpath(x,z):
    best=99
    for a,b,c in TRI:
        if min(a[0],b[0],c[0])-9>x or max(a[0],b[0],c[0])+9<x or min(a[1],b[1],c[1])-9>z or max(a[1],b[1],c[1])+9<z: continue
        s=[(q[0]-p[0])*(z-p[1])-(q[1]-p[1])*(x-p[0]) for p,q in((a,b),(b,c),(c,a))]
        if all(v>=0 for v in s) or all(v<=0 for v in s): return 0
        best=min(best,seg(x,z,a,b),seg(x,z,b,c),seg(x,z,c,a))
    return best
BRIDGE=[(-1,-66,15),(-1,99,7),(-27,42,7),(-3,-110,9)]     # the stone bridge and the drains
EDGE=[tuple(p) for p in G['edge']]     # the big fence round the whole yard
def fenced(x,z):
    """how far inside the big fence"""
    c=False
    for a,b in zip(EDGE,EDGE[1:]+EDGE[:1]):
        if (a[1]>z)!=(b[1]>z) and x<(b[0]-a[0])*(z-a[1])/(b[1]-a[1])+a[0]: c=not c
    d=min(seg(x,z,a,b) for a,b in zip(EDGE,EDGE[1:]+EDGE[:1])); return d if c else -d
class Yard:
    def __init__(s,i):
        s.i=i; s.rows=[]; s.taken=[]; h=G['house'][i]; s.at=(h['at'][0],h['at'][2]); s.f=(h['front'][0],h['front'][2-1]); s.yaw=math.degrees(math.atan2(*s.f)); s.rng=random.Random(i+7); s.dropped=[]
        s.arrive=s.spot(17,3); s.mail=s.spot(19,-4)
        t=math.radians(BEDS[i][2]); s.beds=[(BEDS[i][0]+math.cos(t)*a+math.sin(t)*b,BEDS[i][1]-math.sin(t)*a+math.cos(t)*b,math.cos(t),-math.sin(t),w) for a,b,w in BED]
    def spot(s,a,b): f=s.f; return (s.at[0]+f[0]*a+f[1]*b,s.at[1]+f[1]*a-f[0]*b)
    def bed(s,x,z): return min(seg(x,z,(bx-dx*w,bz-dz*w),(bx+dx*w,bz+dz*w))-1.8 for bx,bz,dx,dz,w in s.beds)
    def clear(s,x,z,r,home=False,steep=.2,path=True,low=-.3):
        """how far a piece of this radius is from the nearest thing it must miss; below 0 is no good"""
        if H(x,z)<low or slope(x,z,max(r*.8,1.5))>steep or fenced(x,z)<r+2 or any(math.hypot(x-a,z-b)<q+r for a,b,q in BRIDGE): return -1
        d=[math.hypot(x-a,z-b)-r-4.2 for a,b in G['plots'][s.i]]+[math.hypot(x-a,z-b)-r-1.8 for a,b in TREE]+[math.hypot(x-a,z-b)-r-3.4 for a,b in CANNON]+[math.hypot(x-a,z-b)-r-6 for a,b in DOCKS]
        d+=[s.bed(x,z)-r-1.7]+[math.hypot(x-a,z-b)-r-q-.7 for a,b,q in s.taken]+[math.hypot(x-s.arrive[0],z-s.arrive[1])-r-2.6,math.hypot(x-s.mail[0],z-s.mail[1])-r-2.4]
        if path: d.append(inpath(x,z)-r-.8)
        if not home:
            d.append(math.hypot(x-s.at[0],z-s.at[1])-r-14); u,v=s.spot(8,0),s.spot(27,0); d.append(seg(x,z,u,v)-r-4)
        return min(d)
    def add(s,name,x,z,yaw=0,k=1.0,r=None):
        s.rows.append([name,round(x,2),round(z,2),round(yaw%360,1),round(k,2)])
        if r: s.taken.append((x,z,r))
    def seek(s,name,x,z,yaw,r,k=1.0,far=9,keep=True,**o):
        """the closest free place to the one wanted"""
        for d in [q*.75 for q in range(int(far/.75)+1)]:
            for t in range(max(1,int(d*3))):
                a=6.283*t/max(1,int(d*3)); u,v=x+d*math.sin(a),z+d*math.cos(a)
                if s.clear(u,v,r,**o)>=0: s.add(name,u,v,yaw,k,r); return (u,v)
        s.dropped.append(name)
def home(y):
    f,yaw=y.f,y.yaw; q=y.rng
    # stepping stones from the mat, under the arch and out to the trail
    end=y.spot(25,0); T=min(((math.hypot(end[0]-(a[0]+b[0]+c[0])/3,end[1]-(a[1]+b[1]+c[1])/3),(a[0]+b[0]+c[0])/3,(a[1]+b[1]+c[1])/3) for a,b,c in TRI)); near=inpath(*y.spot(17,0))
    P=[y.spot(10,0),y.spot(17,0),y.spot(24,0)]
    if T[0]<45: P.append((T[1],T[2]))
    run=0; k=0
    for a,b in zip(P,P[1:]):
        L=math.hypot(b[0]-a[0],b[1]-a[1]); d=0
        while d<L:
            t=d/L; s_=(-1)**k*.55; x,z=a[0]+(b[0]-a[0])*t+(b[1]-a[1])/L*s_,a[1]+(b[1]-a[1])*t-(b[0]-a[0])/L*s_
            if inpath(x,z)>.6 and all(math.hypot(x-u,z-v)>2.2 for u,v in G['plots'][y.i]) and y.bed(x,z)>1.2: y.add('step%d'%(k%3),x,z,q.uniform(0,360),1.05,1.0)
            d+=2.15; k+=1
    # the arch goes as far out as the trail allows
    a_=next((a for a in(25,24,23,22.5) if min(inpath(*y.spot(a,b)) for b in(-5,0,5))>1.2 and max(slope(*y.spot(a,b),2) for b in(-4,4))<.3),13.5)
    y.arch=a_
    y.taken=[t for t in y.taken]
    if a_: y.add('arch',*y.spot(a_,0),yaw,1,None); [y.taken.append((*y.spot(a_,b),1.0)) for b in(-4.6,4.6)]
    fr=a_ if a_>20 else 22
    for s in(-1,1):
        ok=a_>20; L=len(y.rows)
        for n in range(2):                                    # along the front, away from the arch
            c=y.spot(fr,s*(7.9+n*5)); 
            if not ok or min(inpath(*y.spot(fr,s*(7.9+n*5+e)))for e in(-2.5,0,2.5))<1 or min(y.bed(*y.spot(fr,s*(7.9+n*5+e))) for e in(-2.5,0,2.5))<2.4 or any(math.hypot(c[0]-u,c[1]-v)<6.4 for u,v in G['plots'][y.i]) or any(math.hypot(c[0]-u,c[1]-v)<4.4 for u,v in TREE) or slope(*c)>.32: ok=False; continue
            y.add('fence',*c,yaw); [y.taken.append((*y.spot(fr,s*(7.9+n*5+e)),.8)) for e in(-1.8,0,1.8)]
        for n in range(4):                                    # and back beside the house
            if not ok: break
            c=y.spot(fr-2.5-n*5,s*15.4)
            if min(y.bed(*y.spot(fr-2.5-n*5+e,s*15.4)) for e in(-2.5,0,2.5))<2.4 or min(inpath(*y.spot(fr-2.5-n*5+e,s*15.4))for e in(-2.5,0,2.5))<1 or any(math.hypot(c[0]-u,c[1]-v)<6.4 for u,v in G['plots'][y.i]) or any(math.hypot(c[0]-u,c[1]-v)<4.4 for u,v in TREE) or slope(*c)>.32: ok=False; break
            y.add('fence',*c,yaw+90); [y.taken.append((*y.spot(fr-2.5-n*5+e,s*15.4),.8)) for e in(-1.8,0,1.8)]
        if len(y.rows)-L<2: del y.rows[L:]
    for s in(-1,1): p=y.spot(11.5,s*5.6); y.seek('lamp',*p,yaw,.6,far=4,home=True,steep=.5)
    for s in(-1,1): p=y.spot(10.6,s*8.6); y.seek('topiary',*p,yaw,1.2,far=4,home=True,steep=.5)
    for s,n in((-1,'bushrose'),(1,'bushrose')): p=y.spot(16.5,s*13); y.seek(n,*p,0,1.6,far=4,home=True,steep=.5)
    y.seek('bench',*y.spot(10.5,12.4),yaw,2.7,far=3,home=True,steep=.3); y.seek('pinwheelpost',*y.spot(20.5,-10),yaw,.6,far=4,home=True,steep=.5)
    for a in(12.2,14.4,16.6,18.8,21):
        for s in(-1,1): p=y.spot(a,s*2.9); y.clear(*p,.3,home=True,steep=.6,path=False)>-1.2 and math.hypot(p[0]-y.mail[0],p[1]-y.mail[1])>2.2 and y.add('flower%d'%q.choice((0,1,2,3)),*p,q.uniform(0,360),.8)
def garden(y):
    x,z,t=BEDS[y.i]; c,s=math.cos(math.radians(t)),math.sin(math.radians(t)); at=lambda a,b:(x+c*a+s*b,z-s*a+c*b)
    out=(x-y.at[0],z-y.at[1]); l=math.hypot(*out)
    # the shed stands past the beds, facing them
    best=[]
    for k in range(48):
        for d in(14,16,18,20,22,25,28):
            u,v=x+d*math.sin(k*math.pi/24),z+d*math.cos(k*math.pi/24); m=y.clear(u,v,4.7,steep=.32)
            if m>=0: best.append((d-.4*math.hypot(u-y.at[0],v-y.at[1])*.1-min(m,2),u,v))
    if best: _,u,v=min(best); y.add('shed',u,v,math.degrees(math.atan2(x-u,z-v)),1,5.2)
    else: y.dropped.append('shed')
    look=lambda p:math.degrees(math.atan2(x-p[0],z-p[1]))
    for n,a,b,r in(('gardensign',4.8,10.5,2.3),('scarecrow',-13,-3,1.1),('trellis',0,-9.3,2.8),('pots',12.6,-4,1.7),('can',6.5,8,1.0),('hive',-13,5,1.6),('sunflowers',12.5,2,1.6),('sunflowers',-12.6,1,1.6)):
        p=at(a,b); y.seek(n,*p,look(p),r,far=16,steep=.36)
    for k in range(26): a=y.rng.uniform(0,6.28); d=y.rng.uniform(11,16); p=(x+d*math.sin(a),z+d*math.cos(a)); y.clear(*p,.4,steep=.35)>=0 and y.add('flower%d'%y.rng.randrange(6),*p,y.rng.uniform(0,360),y.rng.uniform(.8,1.1),.7)
def pond(y):
    face=lambda x,z:math.degrees(math.atan2(POND[0]-x,POND[1]-z))
    for n,x,z,r in(('pondsign',60,121,3.1),('rack',57.5,131,3.2),('bench',58,139,2.9),('bench',-39,117,2.9),('bench',-38,140,2.9),('lamp',62,112,.6),('lamp',-40,128,.6),('basket',14,89,3)): y.seek(n,x,z,face(x,z),r,far=12,steep=.22)
    b=next((r for r in y.rows[::-1] if r[0]=='basket'),None)
    if b: y.add('umbrella',b[1]+2.6,b[2]-1.6)
    for k in range(44):
        a=2*math.pi*k/44+y.rng.uniform(-.05,.05)
        for R in range(20,62):
            x,z=POND[0]+R*math.sin(a),POND[1]+R*.72*math.cos(a)
            if H(x,z)>-.55: break
        if min(math.hypot(x-u,z-v) for u,v in DOCKS)<11 or math.hypot(x+1,z-99)<7: continue
        y.add('reeds',x,z,y.rng.uniform(0,360),y.rng.uniform(.75,1.15)) if k%2 else y.add('flower%d'%y.rng.randrange(6),x*1.0+(x-POND[0])*.05,z+(z-POND[1])*.05,0,1)
    for x,z,a in((-20,133,0),(-9,146,80),(-13,117,200),(6,150,120),(-24,124,40)): y.add('lily',x,z,a,1.15)
    y.add('boat',-9,131,205); y.add('duck',6,110.5,150)
def beach(y):
    for n,x,z,a,r in(('beachumbrella',-126,12,0,1.6),('towels',-123,18,20,3),('castle',-131,-4,40,3.4),('ball',-119,-8,0,1.2),('palm',-141,18,200,1.2),('palm',-130,-27,80,1.2),('surfboard',-138,6,60,1),('beachumbrella',-117,31,0,1.6),('beachsign',-104,-6,90,3.1),('palm',-112,42,150,1.2)): y.seek(n,x,z,a,r,far=10,steep=.25)
THEMES={
 0:[('picnicsign',14,-7,0,3.1),('table',2,3,20,4.4),('table',-3,-8,-15,4.4),('umbrella',3,-3.2,0,.6),('grill',-8,6,40,1.6),('basket',9,7,200,3),('bunting',-9,-1,0,1.0),('lamp',10,-12,0,.6),('bench',-1,14,-90,2.9)],
 1:[('doodlesign',14,-7,0,3.1),('doghouse',-7,0,10,4),('hoop',4,-6,90,2.3),('tunnel',4,8,70,4.2),('seesaw',-2,-13,80,4),('bowls',0,1,0,1.7),('ball',9,1,0,1.2),('bench',-6,13,-60,2.9),('lamp',11,10,0,.6),('hoop',-9,-9,120,2.3)],
 2:[('campsign',14,-7,0,3.1),('ring',2,0,0,2.4),('log',2,6.3,180,2.7),('log',2,-6.3,0,2.7),('log',-4.3,0,90,2.7),('tent',-11,8,-40,5),('tent',-11,-8,220,5),('lamp',10,10,0,.6),('mushrooms',-14,0,0,1)],
 3:[('gazebo',0,0,0,8),('telescope',10,5,0,1.4),('topiary',10,-8,0,1.3),('topiary',10,8,0,1.3),('lamp',12,-3,0,.6),('bench',-9,8,-120,2.9),('looksign',14,-9,0,3.1)],
 4:[('playsign',14,-7,0,3.1),('swing',-6,6,0,5.6),('slide',-2,-9,-30,4.6),('trampoline',6,3,0,4),('sandbox',5,-7,0,4.6),('seesaw',-10,-4,40,4),('bench',11,10,200,2.9),('lamp',12,-12,0,.6),('ball',0,0,0,1.2)],
 5:[('wishsign',14,-7,0,3.1),('fountain',0,0,0,5),('well',-9,9,30,3.3),('bench',1,9,180,2.9),('bench',1,-9,0,2.9),('topiary',8,6,0,1.3),('topiary',8,-6,0,1.3),('trellis',-9,-7,30,3.2),('lamp',-9,0,0,.6),('pinwheelpost',10,0,0,.6)]}
def lots(y):
    for i in range(6):
        if i==y.i: continue
        o=G['house'][i]; f=o['front']; c=(o['at'][0],o['at'][2]); yaw=math.degrees(math.atan2(*f)); L=len(y.rows)
        # a lot whose middle is taken slides over, all of it together
        big=max(THEMES[i],key=lambda t:t[4]); sh=min(((dx*dx+dz*dz)**.5+2.5*sum(y.clear(c[0]+dx+f[0]*a+f[1]*b,c[1]+dz+f[1]*a-f[0]*b,r,steep=.24)<0 for _,a,b,_y,r in THEMES[i]),dx,dz) for dx in range(-12,13,3) for dz in range(-12,13,3))
        for n,a,b,t,r in sorted(THEMES[i],key=lambda t:-t[4]):
            x,z=c[0]+sh[1]+f[0]*a+f[1]*b,c[1]+sh[2]+f[1]*a-f[0]*b; y.seek(n,x,z,yaw+t,r,far=10,steep=.24)
        for k in range(26): a=y.rng.uniform(0,6.28); d=y.rng.uniform(5,19); x,z=c[0]+sh[1]+d*math.sin(a),c[1]+sh[2]+d*math.cos(a); n=y.rng.choice(('flower0','flower1','flower2','flower3','flower4','flower5')); y.clear(x,z,.5,steep=.35)>=0 and y.add(n,x,z,y.rng.uniform(0,360),y.rng.uniform(.8,1.2))
def wild(y):
    for k,(a,b) in enumerate(zip(LOOP,LOOP[1:]+LOOP[:1])):
        if k%4==1: m=((a[0]+b[0])/2,(a[1]+b[1])/2); o=(m[0]-8,m[1]); l=math.hypot(*o) or 1; y.seek('lamp',m[0]+o[0]/l*5.5,m[1]+o[1]/l*5.5,0,.6,far=6,steep=.35)
    n=0
    while n<30:
        x,z=y.rng.uniform(-135,135),y.rng.uniform(-105,165); n+=1
        if -150<x<-90 and -45<z<58: continue
        if y.clear(x,z,2.0,steep=.35)>=0 and math.hypot(x-8,z)<150: y.add(y.rng.choice(('bush','bush','bushrose','mushrooms')),x,z,y.rng.uniform(0,360),y.rng.uniform(.8,1.3),2)
    for k in range(1500):
        x,z=y.rng.uniform(-150,150),y.rng.uniform(-110,170)
        if -152<x<-88 and -45<z<60 or math.hypot(x-8,z-10)>152: continue
        if y.clear(x,z,.3,steep=.5)>=0: y.add('tuft%d'%(k%3) if k%9 else 'flower%d'%y.rng.randrange(6),x,z,y.rng.uniform(0,360),y.rng.uniform(.8,1.35))
SIGNS={'gardensign':'GARDEN','pondsign':'FISHING HOLE','beachsign':'SANDY BEACH','picnicsign':'PICNIC SPOT','doodlesign':'DOODLE PARK','campsign':'CAMPFIRE','looksign':'LOOKOUT','playsign':'PLAYGROUND','wishsign':'WISHING GARDEN'}
plan=[]
for i in range(6):
    y=Yard(i); home(y); garden(y); lots(y); pond(y); beach(y); wild(y)
    plan.append([[ 'sign' if r[0] in SIGNS else r[0]]+r[1:]+[round(H(r[1],r[2]),1)]+([SIGNS[r[0]]] if r[0] in SIGNS else []) for r in y.rows]); print(i,'arch',y.arch,'rows',len(y.rows),'fences',sum(r[0]=='fence' for r in y.rows),'lamps',sum(r[0]=='lamp' for r in y.rows),'no room:',y.dropped)
nodes=[dict(name=n,mesh=model(n)) for n in PIECE if n!='gazebofloor']; SOLID['gazebo']+=SOLID['gazebofloor']
print('triangles',write(os.path.join(OUT,'estate_yard.glb'),nodes,'../../neighborhoods/funny_farm/pitchfork/tex/'))
json.dump({'solid':{k:[[('post','box').index(s[0])]+[round(v,2) for v in s[1:]] for s in v] for k,v in SOLID.items() if v},'flags':{k:v for k,v in FLAGS.items() if v},'yards':plan},open(os.path.join(OUT,'estate_yard.json'),'w'),separators=(',',':'))
