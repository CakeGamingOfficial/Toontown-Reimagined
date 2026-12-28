"""Every gag, in the place and size its old model had, so it still sits right in a Toon's hands.
x is right, z is up and -y is the front, unless a gag lies along the hand."""
import random
from shape import *
W,CREAM,INK,RED,DRED,GOLD,STEEL,DARK=map(hexc,('ffffff','fff3d6','2a2430','e5262c','a5141f','f7bd2f','b9c4d6','3b4358'))
YEL,ORG,PINK,HOT,GRN,LEAF,BLUE,NAVY,PURP,WOOD,WOOD2,TAN,CRUST,CRUST2=map(hexc,('ffd42e','ff8a1f','ffa6cf','f0407f','43c435','2e8f3c','3a8ff0','27408f','7a35b0','b8692c','8f4c1e','e3bf86','e39a3f','c2722a'))
RAIN=[hexc(c) for c in('f0407f','ffd42e','3a8ff0','43c435','ffffff','ff8a1f')]
GAG={}; SPOT={}
def gag(*names):
    def wrap(f):
        for n in names: GAG[n]=f
        return f
    return wrap
def sprinkles(g,n,at,seed=1,r=.022,l=.07):
    """at(a,b) with a and b from 0 to 1 gives (point, outward)"""
    q=random.Random(seed)
    for i in range(n):
        p,o=at(q.random(),q.random()); u=unit(cross(o,(q.uniform(-1,1),q.uniform(-1,1),q.uniform(-1,1)))); g.cyl(add(p,sc(u,-l/2)),add(p,sc(u,l/2)),r,RAIN[i%6],n=6,bev=r*.7)
def bands(*rows):
    """colours up a lathe: (how many rings, colour)"""
    L=[c for n,c in rows for _ in range(n)]; return lambda i,j:L[min(i,len(L)-1)]
def cherry(g,p,r):
    with g.use(GLOSS): g.ball(p,r,RED,16,10); g.tube(curve([add(p,(0,0,r*.8)),add(p,(r*.2,0,r*1.7)),add(p,(r*.9,0,r*2.3))],4),r*.1,LEAF,6)
def swirl(g,c,r0,r1,z0,z1,turns,t0,t1,col,n=None):
    """piped cream winding up to a point"""
    k=n or int(turns*22); P=[(c[0]+(r0+(r1-r0)*i/k)*math.cos(2*math.pi*turns*i/k),c[1]+(r0+(r1-r0)*i/k)*math.sin(2*math.pi*turns*i/k),z0+(z1-z0)*i/k) for i in range(k+1)]
    g.tube(P,lambda t:(t0+(t1-t0)*t)*min(1,.35+t*14)*min(1,.12+(1-t)*9),col,12)
def dollop(g,p,r,col=W):
    with g.at(T(*p),ZU): g.lathe([(r*a,r*b) for a,b in((0,0),(.95,.02),(1.05,.22),(.86,.48),(.7,.62),(.62,.86),(.36,1.12),(.12,1.4),(0,1.5))],col,20,ribs=6,rib=.07)
# ------------------------------------------------------------------ Toon-Up
@gag('feather')
def _(N):
    g=N('feather'); n=32; Y,Y2,TIP=hexc('ffe14f'),hexc('ffc928'),hexc('fff6c0'); c=lambda t:(.235+.03*math.sin(t*5),.42+1.95*t,.19+.05*math.sin(t*3.1)); w=lambda t:.43*math.sin(math.pi*min(1,.08+t*.93))**.62*(1-.25*t)
    with g.use(MATTE):
        for sd in(1,-1):
            rows=[]
            for i in range(n+1):
                t=i/n; m=c(t); k=w(t)*(1-.10*(i%2))*(.93 if (i//2)%9==4 else 1); lean=.16*min(1,t*3)*(1-t)**.4; rows.append([(m[0]+.05*(q*q),m[1]+lean*q,m[2]+sd*k*q) for q in((0,.35,.7,1) if sd>0 else(1,.7,.35,0))])
            f=lambda i,j,sd=sd:mix(mix(Y2,Y,((j if sd>0 else 2-j)+.5)/2.2),TIP,max(0,(j if sd>0 else 2-j)-1)*.55) if (i//2)%3 else mix(Y2,Y,.35)
            g.skin(rows,f)
        for k in range(9):      # down at the quill
            a=k*.7; p=(.235,.36+.02*k,.17); g.tube(curve([p,add(p,(.05*math.cos(a),.05,.16*math.sin(a*2.3))),add(p,(.09*math.cos(a),.02+.03*(k%3),.27*math.sin(a*2.3)))],4),lambda t:.03*(1-t)+.004,TIP,5)
    g.tube([(.235,-.02,.13)]+[c(i/12) for i in range(13)],lambda t:.034*(1-t)+.007,hexc('fff9dc'),8)
def horn_axis(g,a,b): return g.at(aim(a,b))
@gag('megaphone')
def _(N):
    g=N('megaphone'); P1,P2=hexc('7b32b8'),hexc('5a1f94')
    with horn_axis(g,(.08,.44,.12),(-.86,-1.12,.165)):
        L=1.82; R=lambda t:.17+.63*t**1.25
        with g.use(GLOSS):
            g.lathe([(R(i/14),.16+(L-.16)*i/14) for i in range(15)],lambda i,j:YEL if i in(9,10) else P1,36)
            g.lathe([(R(i/14)-.03,.16+(L-.16)*i/14) for i in range(14,-1,-1)]+[(0,.2)],P2,36)
            g.ring((0,L,0),.79,.065,YEL,44,10); g.lathe([(.10,0),(.16,.0),(.2,.03),(.2,.1),(.17,.17)],BLUE,28); g.lathe([(.1,.12),(.1,0)],NAVY,28)
    with g.use(GLOSS): g.tube(curve([(.0,.3,.12),(.2,.36,.12),(.36,.32,.12),(.35,.1,.12),(.27,-.16,.12),(.14,-.3,.12),(-.12,-.3,.12)],5),.062,BLUE,10,flat=1)
@gag('lipstick')
def _(N):
    g=N('lipstick'); a,b=(.174,.107,1.135),(-.225,-.137,1.40); L=dist(a,b)
    with horn_axis(g,a,b):
        with g.use(METAL): g.lathe([(0,0),(.1,0),(.118,.018),(.118,.05),(.108,.055),(.108,.2),(.118,.205),(.118,.235),(.1,.24)],bands((3,GOLD),(2,CREAM),(4,GOLD)),28); g.lathe([(.1,.24),(.088,.245),(.088,.30),(.078,.30)],hexc('ffd968'),28)
        with g.use(GLOSS,warp=lambda p:(p[0],p[1]-max(0,p[1]-.36)*.0+(p[0]*.95 if p[1]>.37 else 0)*min(1,(p[1]-.37)/.05 if p[1]>.37 else 0)*.8,p[2])): g.lathe([(.078,.28),(.078,.38),(.077,.42),(.066,.452),(.045,.472),(.02,.482),(0,.484)],HOT if 0 else hexc('e8143c'),28)
@gag('cane')
def _(N):
    g=N('joint_scale_cane'); r=.0062
    P=[(0,-.0015,-.193+.0117*i) for i in range(21)]+[(-.0165+.0165*math.cos(math.pi*k/12),-.0015,.045+.0185*math.sin(math.pi*k/12)) for k in range(1,13)]+[(-.033,-.0015,.036)]
    with g.use(GLOSS):
        g.tube(P,r,lambda i,j:hexc('f2a81f') if i in(4,9,14) else YEL,14); g.ball((-.033,-.0015,.036),r*1.12,GOLD,14,8)
        g.cyl((0,-.0015,-.2),(0,-.0015,-.183),r*1.25,INK,n=14,bev=.0015); g.cyl((0,-.0015,.036),(0,-.0015,.044),r*1.35,RED,n=16,bev=.0015); g.cyl((0,-.0015,.028),(0,-.0015,.034),r*1.25,W,n=16,bev=.001)
@gag('hat')
def _(N):
    g=N('joint_scale_strawhat'); S1,S2=hexc('ffe39a'),hexc('f0c661'); st=lambda i,j:S1 if i%2 else S2
    with g.at(ZU),g.use(MATTE):
        g.lathe([(0,0)]+[(.012*i,0) for i in range(1,12)],S2,40); g.lathe([(.148,-.003),(.152,.001),(.148,.005)],S2,44); g.lathe([(.148-.0066*i,.005+.0012*(i%2)) for i in range(8)],st,44); g.lathe([(.1,0),(.148,-.003)],S2,44)
        g.lathe([(.099,.004),(.099,.012)]+[(.0985-.0004*i,.036+.004*i) for i in range(8)]+[(.09,.0705)]+[(.082-.0082*i,.0705+.001*(i%2)) for i in range(10)]+[(0,.0705)],st,44)
        with g.use(SATIN): g.lathe([(.0995,.007),(.1035,.0085),(.103,.033),(.0985,.0345)],RED,44); g.box((.103,.02,0),(.006,.03,.035),DRED,.002)
@gag('cubes')
def _(N):
    for n,c in(('joint_scale_blue_yellow',BLUE),('joint_scale_green_yellow',GRN),('joint_scale_orage_yellow',ORG)):
        g=N(n); o=(.003,.003,.003); h=.0245
        with g.at(T(*o)),g.use(GLOSS):
            g.box((0,0,0),(h*2,)*3,lambda k,c=c:YEL if k in'xXzZ'[:4] and k in 'xX' or k in 'zZ' and 0 else(c if k in'yY' else mix(c,W,.12)),.0065)
            for ax,sg in((0,1),(0,-1),(1,1),(1,-1),(2,1),(2,-1)):
                v=[0,0,0]; v[ax]=sg; p=sc(v,h+.0002); cc=c if ax==0 else(YEL if ax==1 else W)
                with g.at(aim(p,add(p,v))): S5=[((.0145 if k%2==0 else .0066)*math.sin(math.pi*k/5),(.0145 if k%2==0 else .0066)*math.cos(math.pi*k/5)) for k in range(10)]; [g.tri([(0,.0012,0),(S5[k][0],0,S5[k][1]),(S5[(k+1)%10][0],0,S5[(k+1)%10][1])],cc) for k in range(10)]
@gag('ladder')
def _(N):
    g=N('ladder_scale'); A,B=hexc('e8923a'),hexc('c66f22'); H=[(1.15,1.03),(1.12,2.03),(1.09,3.03),(1.06,4.03),(1.02,5.03),(.98,6.03),(.93,7.03),(.89,8.03),(.92,9.03),(.95,10.03),(.97,11.03),(.99,12.03),(.97,13.06),(.94,14.1),(.92,15.13),(.89,16.16),(.87,17.1),(.85,18.04),(.82,18.97)]
    side=[(1.18,.02)]+[(w+.03,z+.1) for w,z in H]+[(.80,19.97)]; sec=[(math.cos(a)*(.115 if 1 else 0),math.sin(a)*.19) for a in(.35,.9,1.571,2.24,2.79,3.49,4.04,4.71,5.38,5.93)]
    for s in(1,-1): g.tube([(s*x,0,z) for x,z in side],1.,lambda i,j:A if j in(3,4,8,9) else mix(A,B,.35),10,sec=[(b,a) for a,b in sec][::-1]); g.box((s*1.18,0,.12),(.34,.48,.26),DARK,.07); g.box((s*.8,0,19.95),(.3,.44,.14),RED,.05)
    for i,(w,z) in enumerate(H): g.cyl((-w-.1,0,z+.115),(w+.1,0,z+.115),.105,hexc('ffc46b') if i%2 else hexc('f6ae52'),n=12); [g.ball((s*(w+.16),0,z+.115),.06,GOLD,8,6) for s in(1,-1)]
    g.shadow((0,0,.03),2.4,.9)
@gag('lips')
def _(N):
    g=N('lips'); c=(.005,.06,3.02); up=[(-.25,0),(-.17,.055),(-.07,.105),(0,.075),(.07,.105),(.17,.055),(.25,0)]; lo=[(-.25,0),(-.16,-.075),(0,-.115),(.16,-.075),(.25,0)]
    with g.use(GLOSS):
        for q,r in((up,.046),(lo,.056)): g.tube([(c[0]+x,c[1],c[2]+z) for x,z in curve(q,8)],lambda t,r=r:.012+r*math.sin(math.pi*t)**.55,hexc('f0142f'),14,flat=.8)
    with g.use(MATTE): O=[(c[0]+x,c[1],c[2]+z) for x,z in curve(up,8)]; U=[(c[0]+x,c[1],c[2]+z) for x,z in curve(lo,12)]; [g.tri([(c[0],c[1],c[2]),q[k],q[k+1]],hexc('4a0612')) for q in(O,U) for k in range(48)]
# ------------------------------------------------------------------ Trap
@gag('rake','rake-react')
def _(N):
    g=N('joint_rake')
    with g.use(GLOSS):
        g.tube([(0,-.012-.003*math.sin(i),.05+.17*i) for i in range(11)],lambda t:.019+.008*t,lambda i,j:hexc('d98a3d') if i%3 else hexc('cc7a2f'),12); g.ball((0,-.012,1.752),.034,RED,12,8); g.cyl((0,-.013,1.62),(0,-.013,1.72),.031,RED,n=12,bev=.006)
    with g.use(METAL):
        g.cyl((0,-.012,-.005),(0,-.012,.14),.03,RED,r2=.024,n=12,bev=.006); g.tube([(-.24+.048*i,-.012-.02*(1-(i-5)**2/25),0) for i in range(11)],.017,STEEL,10)
        for i in range(11): x=-.235+.047*i; y=-.012-.02*(1-(i-5)**2/25); g.tube([(x,y,0),(x,y-.055,.004),(x,y-.092,-.002),(x,y-.118,-.02)],lambda t:.0095*(1-t*.6),mix(STEEL,W,.25),7)
@gag('marbles')
def _(N):
    C=[('3a6cf0','ffd42e'),('2fd0a0','ffffff'),('43d835','f6ff7a'),('9a35ff','40e0ff'),('ff4fa0','ffd0f0'),('ff5a26','ffe14f')]
    for i,(a,b) in enumerate(C):
        g=N('joint_marble0%d'%(i+1)); a,b=hexc(a),hexc(b); n,m=32,18
        with g.at(RX(35*i),RZ(50*i)),g.use(GLOSS):
            g.ball((0,0,0),.121,lambda r,j,a=a,b=b,i=i:mix(b,W,.25) if j%16<3 else(mix(b,a,.35) if j%16<5 else(mul(a,.8) if j%16 in(9,10) else a)),n,m,twist=.17)
@gag('quicksand')
def _(N):
    g=N('joint_quicksand'); q=random.Random(4); n=72; C1,C2,C3=hexc('e8b974'),hexc('d49b52'),hexc('b67c38'); ph=[q.uniform(0,6.28) for _ in range(4)]; e=lambda a:.86+.07*math.sin(3*a+ph[0])+.045*math.sin(5*a+ph[1])+.025*math.sin(9*a+ph[2]); P=[(1.02,-.0),(.97,.035),(.89,.05),(.8,.032),(.7,.02),(.62,.034),(.52,.018),(.43,.004),(.34,.018),(.25,-.0),(.15,.0),(.07,-.012),(0,-.02)]; K=[C1,C1,C1,C2,C3,C2,C2,C3,C2,C2,C3,C3]
    with g.use(SATIN): g.skin([[(e(2*math.pi*j/n+.9*i*.12)*r*math.cos(2*math.pi*j/n),e(2*math.pi*j/n+.9*i*.12)*r*math.sin(2*math.pi*j/n),z+.022) for j in range(n)] for i,(r,z) in enumerate(P)],lambda i,j:K[i],True)
    with g.use(GLOSS): [g.ball((x,y,.025),r,C1,14,8) for x,y,r in((.3,.2,.07),(-.25,.33,.05),(-.38,-.22,.075),(.12,-.42,.05),(.46,-.16,.035),(-.05,.08,.045))]
    [g.ball((e(a)*.95*math.cos(a),e(a)*.95*math.sin(a),.02),(.05,.04,.035),hexc('9c8f80'),8,5) for a in(.4,1.7,2.6,4.1,5.3)]
@gag('trapdoor')
def _(N):
    g=N('joint_trapdoor'); A,B=hexc('c9762f'),hexc('b5642a')
    for s in(1,-1): g.box((s*.93,0,.035),(.14,2.0,.07),WOOD2,.025); g.box((0,s*.93,.035),(1.74,.14,.07),WOOD2,.025)
    for i in range(6): y=-.722+.2888*i; g.box((0,y,.025),(1.72,.272,.055),A if i%2 else B,.018); [g.tube([(x0,y+d,.0535),(x0+.25,y+d+.012,.0535),(x0+l,y+d,.0535)],.0045,WOOD2,5) for x0,d,l in((-.7,.05,.6),(-.1,-.06,.7),(.2,.07,.45))]; [g.ball((s*.78,y+t,.052),(.022,.022,.014),DARK,8,5) for s in(1,-1) for t in(-.07,.07)]
    with g.use(METAL):
        for y in(-.5,.5): g.box((.62,y,.062),(.5,.13,.03),DARK,.012); g.cyl((.88,y-.12,.075),(.88,y+.12,.075),.05,STEEL,n=14,bev=.01); [g.ball((x,y,.078),.028,STEEL,10,6) for x in(.45,.6,.75)]
        g.box((-.56,0,.06),(.16,.3,.03),DARK,.012); g.ring((-.56,0,.09),.11,.022,GOLD,28,8)
@gag('tnt')
def _(N):
    g=N('tnt'); a,b=(.02,-.63,.46),(.02,.80,.335); L=dist(a,b); RR,EE=hexc('f0262e'),hexc('ffb08a')
    with horn_axis(g,a,b):
        for k in range(7):
            x,z=(0,0) if k==6 else(.232*math.cos(math.pi*k/3),.232*math.sin(math.pi*k/3))
            with g.use(SATIN): g.lathe([(0,0),(.085,0),(.113,.012),(.122,.04),(.122,L-.04),(.113,L-.012),(.085,L),(0,L)],lambda i,j:EE if i in(0,1,5,6) else(RR if i==3 else DRED),20) if 0 else [g.cyl((x,0,z),(x,L,z),.122,RR,n=20,bev=.03,capcol=EE),g.cyl((x,L-.004,z),(x,L+.02,z),.03,INK,n=8)]
        hexa=lambda r:[(r*math.cos(t),0,r*math.sin(t)) for t in[math.pi*2*i/36 for i in range(36)]]
        for y in(.27,L-.27): g.tube([(p[0]*(1-.055*(1+math.cos(6*(i/36*2*math.pi)+math.pi))/2),y,p[2]*(1-.055*(1+math.cos(6*(i/36*2*math.pi)+math.pi))/2)) for i,p in enumerate(hexa(.368))],1.,INK,8,closed=True,sec=[(.06,-.02),(.06,.02),(-.06,.02),(-.06,-.02)] if 0 else [(.022,-.07),(.022,.07),(-.022,.07),(-.022,-.07)])
    # the label lies on top
    u=unit(sub(b,a)); top=unit(cross((1,0,0),u)); m=add(sc(add(a,b),.5),sc(top,.372)); rows=[]
    if top[2]<0: top=sc(top,-1); m=add(sc(add(a,b),.5),sc(top,.372))
    P=[add(add(m,sc((1,0,0),sx*.21)),sc(u,sy*.29)) for sx,sy in((1,-1),(1,1),(-1,1),(-1,-1))]; g.pic(P,SPOT['tnt'])
    f=N('joint_fuse')
    with f.use(MATTE): f.tube(curve([(.0395,0,-.224),(.033,0,-.112),(-.002,0,-.008),(-.066,0,.068),(-.155,0,.119)],6),.011,lambda i,j:CREAM if (i+j)%4<2 else hexc('8c7a5c'),8)
    e=N('joint_fuse')
    with e.use(mat='glow'): e.ball((-.158,0,.122),.021,hexc('ffb52e'),10,6); [e.tri([(-.158+.012*math.cos(a+.6),0+.012*math.sin(a+.6)*0,.122+.012*math.sin(a+.6)),(-.158+.046*math.cos(a),0,.122+.046*math.sin(a)),(-.158+.012*math.cos(a-.6),0,.122+.012*math.sin(a-.6))],hexc('ffe95c')) for a in[math.pi*k/4 for k in range(8)]]
@gag('traintrack')
def _(N):
    g=N('tracksA'); q=random.Random(2)
    for i in range(21): x=-6.9+.69*i; g.box((x,.05,.09),(.34,3.3+.12*q.uniform(-1,1),.14),mix(WOOD,WOOD2,q.random()),.04); [g.cyl((x,y,.14),(x,y,.2),.07,DARK,n=8) for y in(-1.18,-.8,.9,1.28)]
    with g.use(METAL): [(g.box((0,y,.2),(14.3,.3,.05),DARK,.02),g.box((0,y,.29),(14.3,.09,.14),STEEL,.02),g.box((0,y,.38),(14.3,.2,.08),mix(STEEL,W,.3),.035)) for y in(-.99,1.09)]
    for i in range(70): x,y=q.uniform(-7,7),q.uniform(-1.8,1.9); g.ball((x,y,.05),(q.uniform(.07,.16),q.uniform(.07,.14),q.uniform(.05,.09)),mix(hexc('a79c90'),hexc('7d756e'),q.random()),7,5)
    for n,x,s in(('tunnel3',-7.13,1),('tunnel2',7.1,-1)):
        g=N(n); O=[(-2.35,.03)]+[(2.35*math.cos(math.pi-math.pi*k/20),3.55+2.35*math.sin(math.pi*k/20)) for k in range(21)]+[(2.35,.03)]
        with g.use(mat='glow'): [g.tri([(x-s*.02,0,1.8),(x-s*.02,p[0],p[1]),(x-s*.02,r[0],r[1])],(6,5,9)) for p,r in zip(O,O[1:]+O[:1])]
        for k in range(17):
            a,b=math.pi*(k+.04)/17,math.pi*(k+.96)/17; ring=lambda t,r:(x,r*math.cos(t),3.55+r*math.sin(t)); c=mix(hexc('b9a896'),hexc('93857a'),q.random()); key=k==8; m=(a+b)/2
            with g.at(T(*ring(m,2.72))),g.at(X(((1,0,0),(0,math.sin(m),math.cos(m)),(0,-math.cos(m),math.sin(m))))): g.box((s*(.06 if key else 0),0,.06 if key else 0),(.5 if key else .36,.52,.86 if key else .72),GOLD if key else c,.07)
        for y in(-2.72,2.72): [g.box((x,y,.45+.72*k),(.36,.72,.66),mix(hexc('b9a896'),hexc('93857a'),q.random()),.07) for k in range(5)]
@gag('train')
def _(N):
    BL,BL2,RD=hexc('3f62d8'),hexc('2b439c'),hexc('e2262b'); rod=lambda g,a,b,r,c,n=14:g.cyl(a,b,r,c,n=n,bev=min(.08,r*.3))
    g=N('train_engine')
    with g.use(GLOSS):
        g.cyl((0,3.2,4.75),(0,10.05,4.75),1.78,BL,n=40,bev=.25); [g.ring((0,y,4.75),1.79,.09,GOLD,44,8,up=(0,1,0)) for y in(3.95,6.0,8.4)]; g.cyl((0,2.98,4.75),(0,3.3,4.75),1.45,BL2,n=36,bev=.12); [g.ball((1.22*math.cos(a),2.98,4.75+1.22*math.sin(a)),.09,GOLD,8,6) for a in[math.pi*k/5 for k in range(10)]]
        g=N('train_smokestack')
        with g.at(T(0,6.42,0),ZU): g.lathe([(.95,6.1),(.8,6.45),(.62,6.7),(.62,8.7),(.7,8.95),(1.15,9.6),(1.17,9.95),(1.02,10.15),(.86,10.15),(.6,9.2)],bands((2,GOLD),(2,BL2),(1,GOLD),(1,BL2),(3,GOLD),(9,INK)),32)
        g=N('train_whistle_base')
        with g.at(T(0,8.05,0),ZU): g.lathe([(1.0,6.0),(.88,6.4),(.86,7.6),(.76,8.1),(.55,8.45),(.3,8.6),(0,8.65)],bands((1,GOLD),(1,BL),(1,GOLD),(9,BL)),32)
        g=N('train_whistle_top'); g.ball((0,8.2,8.75),(.3,.3,.35),GOLD,16,10)
        g=N('train_whistle'); g.cyl((0,8.55,9.1),(0,8.55,9.9),.17,GOLD,n=16,bev=.05); g.ball((0,8.55,10.05),.2,GOLD,14,8); g.cyl((0,8.3,8.7),(0,8.55,9.15),.07,GOLD,n=8)
    g=N('train_light1')
    with g.use(GLOSS): g.cyl((0,2.4,4.75),(0,3.1,4.75),.62,GOLD,n=28,bev=.1)
    with g.use(mat='glow'): g.ball((0,2.44,4.75),(.46,.16,.46),hexc('fff2a0'),20,8)
    g=N('train_kight2')
    with g.use(GLOSS): g.cyl((0,4.15,7.05),(0,5.0,7.05),.62,GOLD,r2=.5,n=28,bev=.1); g.box((0,4.6,6.45),(.7,.6,.4),BL2,.1)
    with g.use(mat='glow'): g.ball((0,4.18,7.05),(.46,.16,.46),hexc('fff2a0'),20,8)
    g=N('train_grill')
    with g.use(METAL):
        for i in range(-5,6):
            x=i*.42; g.tube([(x*.42,3.6,2.25),(x*.75,2.0,1.1),(x,.35+abs(x)*.62,.12)],.12,STEEL if i%2 else W,8)
        g.tube([(-2.2,1.75,.12),(0,.25,.12),(2.2,1.75,.12)],.17,RD,10); g.box((0,3.9,2.25),(3.6,.8,.36),RD,.12)
    g=N('train_engine_base'); g.box((0,6.8,2.75),(3.2,6.8,.7),BL2,.15)
    for n,s in(('train_tube1',1),('train_tube2',-1)):
        g=N(n)
        with g.use(GLOSS): rod(g,(s*1.75,5.75,1.75),(s*1.75,7.6,1.75),.62,RD,24); rod(g,(s*1.75,5.6,1.75),(s*1.75,5.85,1.75),.68,GOLD,24); rod(g,(s*1.75,7.5,1.75),(s*1.75,7.7,1.75),.68,GOLD,24); rod(g,(s*1.75,7.6,1.75),(s*1.75,9.3,1.4),.13,STEEL)
    for n,s in(('train_brace1',1),('train_brace2',-1)): g=N(n); g.tube([(s*1.2,3.3,3.2),(s*1.2,4.2,1.2),(s*1.2,5.0,.8)],.13,STEEL,8)
    g=N('train_car1')
    with g.use(GLOSS):
        g.box((0,12.5,5.9),(5.0,5.9,5.2),BL,.3); g.box((0,12.5,3.45),(5.3,6.1,.5),GOLD,.12)
        out=[(-3.1,0)]+[(-3.1+6.2*k/14,.35+1.25*math.sin(math.pi*k/14)) for k in range(15)]+[(3.1,0)]
        with g.at(T(0,15.9,8.35),ZU): g.slab(out[::-1],0,6.8,BL2,RD,.12)
    with g.use(GLOSS):
        for s in(1,-1): g.box((s*2.5,12.6,6.9),(.12,3.2,2.0),GOLD,.05); g.box((s*2.54,12.6,6.9),(.14,2.8,1.6),hexc('26304f'),.05); g.box((s*1.5,9.52,6.9),(1.3,.12,1.5),GOLD,.05); g.box((s*1.5,9.49,6.9),(1.0,.14,1.2),hexc('ffe9a0'),.05)
    g=N('train_car1_base'); g.box((0,12.7,2.75),(4.6,5.8,.9),INK,.12)
    g=N('train_car2')
    with g.use(GLOSS):
        g.box((0,22.3,5.3),(6.4,11.8,5.6),RD,.3); g.box((0,22.3,2.75),(6.6,12.0,.55),GOLD,.12); g.box((0,22.3,4.3),(6.55,11.9,.22),GOLD,.08); g.box((0,22.3,8.35),(6.9,12.1,.5),hexc('9a5320'),.2); g.box((0,22.3,9.1),(4.4,10.6,1.2),hexc('b0632a'),.3)
        for s in(1,-1): [(g.box((s*3.2,y,6.3),(.14,2.0,2.1),GOLD,.05),g.box((s*3.24,y,6.3),(.16,1.6,1.7),hexc('ffe9a0'),.05),g.box((s*3.28,y,6.3),(.14,.12,1.7),GOLD,.03)) for y in(18.3,20.95,23.6,26.25)]
    g=N('train_hook'); g.box((0,16.1,2.55),(1.1,1.8,.5),INK,.12)
    for n,s in(('train_wheel1',1),('train_wheel2',-1)):
        g=N(n); W_=[(5.1,1.0),(7.2,1.0),(11.0,1.25),(14.0,1.25),(18.3,1.1),(20.9,1.1),(24.1,1.1),(26.6,1.1)]
        for y,r in W_:
            with g.use(GLOSS):
                g.cyl((s*1.55,y,r),(s*1.95,y,r),r,RD if y<16 else INK,n=30,bev=.08,capcol=INK); g.ring((s*1.95,y,r),r*.92,.1,STEEL,30,8,up=(1,0,0)); [g.cyl((s*1.97,y-r*.85*math.cos(a),r-r*.85*math.sin(a)),(s*1.97,y+r*.85*math.cos(a),r+r*.85*math.sin(a)),.08,GOLD,n=6) for a in(0,1.05,2.09)]; g.ball((s*2.0,y,r),.22,GOLD,12,8)
        g.box((s*2.12,9.6,1.15),(.14,9.0,.28),STEEL,.05)
    for n,s in(('train_wheel_base1',1),('train_wheel_base2',-1)): g=N(n); g.box((s*1.2,16.0,1.2),(.5,22.4,.6),INK,.1)
# ------------------------------------------------------------------ Lure
@gag('fishing-pole')
def _(N):
    g=N('fishing-pole'); C=lambda y:(.2-.0605*(y-.75)*1.15,y,.165+.0588*(y-.75)); P=[C(.70+5.62*i/26) for i in range(27)]
    P=[]; K=[(.75,.22,.166),(1.85,.136,.231),(2.86,.057,.291),(3.88,-.02,.351),(4.83,-.094,.407),(5.71,-.161,.459),(6.33,-.209,.496)]
    for a,b in zip(K,K[1:]):
        for i in range(5): t=i/5; P.append((a[1]+(b[1]-a[1])*t,a[0]+(b[0]-a[0])*t,a[2]+(b[2]-a[2])*t))
    P.append((K[-1][1],K[-1][0],K[-1][2]))
    with g.use(GLOSS): g.tube(P,lambda t:.052*(1-t)+.018,lambda i,j:RED if i>=27 else(W if i in(24,25,26) else(GOLD if i%5==0 else hexc('2f6fe0'))),12)
    h=N('fishing_pole'); a,b=(.31,-.385,.10),(.219,.77,.167)
    with h.at(aim(a,b)): 
        h.lathe([(0,0),(.09,0),(.12,.03),(.125,.09),(.1,.14),(.1,.42),(.115,.5),(.115,.62),(.09,.68),(.09,1.0),(.075,1.12),(.06,1.16)],bands((3,INK),(1,GOLD),(1,hexc('c98a4b')),(1,hexc('b87a3c')),(1,hexc('c98a4b')),(1,GOLD),(1,hexc('c98a4b')),(9,GOLD)),20)
    for n,y,r in(('joint_pole2',-.43,.1),('joint_pole3',-.55,.09),('joint_pole4',.23,.08),('joint_pole6',.63,.07)):
        g=N(n)
        with g.use(METAL): g.ring((0,y,.02+r),r,.014,GOLD,22,7,up=(0,1,0))
    g=N('joint_thereel')
    with g.use(METAL):
        g.cyl((-.16,0,0),(.16,0,0),.17,CREAM,n=26,bev=.02); [g.cyl((x,0,0),(x+.055,0,0),.245,GOLD,n=30,bev=.02) for x in(-.2,.145)]; g.cyl((-.32,0,0),(-.2,0,0),.05,STEEL,n=12); g.tube([(-.32,0,0),(-.33,-.16,.13),(-.34,-.3,.26)],.03,STEEL,8); g.cyl((-.34,-.3,.26),(-.54,-.3,.26),.06,RED,n=14,bev=.025)
        g.cyl((0,-.02,-.16),(0,-.1,-.32),.04,STEEL,n=8)
@gag('1dollar','5dollar','10dollar')
def _(N,name='1dollar'):
    g=N('1dollar'); n=16; s=SPOT[name]
    with g.use(mat='picture'):
        x=lambda u,v:(-.29+.57*u,.97*v,.0)
        for i in range(n):
            for j in range(6):
                q=[(j/6,i/n),((j+1)/6,i/n),((j+1)/6,(i+1)/n),(j/6,(i+1)/n)]; g.quad([x(*k) for k in q],(255,255,255),[(s[0]+(s[2]-s[0])*(1-v),s[1]+(s[3]-s[1])*(1-u)) for u,v in q])
@gag('magnet')
def _(N):
    g=N('magnet'); c=.245; P=[(-.5,1.22-.98*i/7,c) for i in range(8)]+[(-.5*math.cos(math.pi*k/22),.24-.5*math.sin(math.pi*k/22),c) for k in range(1,22)]+[(.5,.24+.98*i/7,c) for i in range(8)]
    sq=[]; h,r=.24,.075
    for cx,cy,a0 in((h-r,h-r,0),(-h+r,h-r,90),(-h+r,-h+r,180),(h-r,-h+r,270)): sq+=[(cx+r*math.cos(math.radians(a0+22.5*k)),cy+r*math.sin(math.radians(a0+22.5*k))) for k in range(5)]
    n=len(P)
    with g.use(GLOSS): g.tube(P,1.,hexc('ee1f2d'),20,sec=sq)
    with g.use(METAL):
        for x in(-.5,.5): g.box((x,1.03,c),(.505,.42,.505),hexc('e9eef6'),.075); g.box((x,.80,c),(.52,.07,.52),hexc('9aa6ba'),.03)
    with g.use(mat='glow'):
        for z,s in((c+.246,1),(c-.246,-1)):
            for x in(-.5,.5): B=[(.05,.17),(-.05,.0),(.01,.0),(-.05,-.17),(.06,.04),(.0,.04)]; B=[(x+a,.42+b,z) for a,b in B]; [g.tri([B[a],B[b],B[d]],YEL) for a,b,d in((0,1,2),(0,2,5),(5,2,4),(2,3,4))]
@gag('hypno-goggles')
def _(N):
    for n in('left','right'):
        g=N(n); c=(.01,0,-.005); R=.235; arms=3; k=60; m=16
        with g.use(mat='glow'):
            f=lambda i,j:(c[0]+R*i/m*math.cos(2*math.pi*j/k+(i/m)**.75*5.0),c[1],c[2]+R*i/m*math.sin(2*math.pi*j/k+(i/m)**.75*5.0))
            for i in range(m):
                for j in range(k): g.quad([f(i,j),f(i,j+1),f(i+1,j+1),f(i+1,j)],hexc('e8143c') if j%(k//arms)<k//arms//2 else hexc('fff7d8'))
        with g.use(METAL): g.ring(c,R+.01,.03,GOLD,44,10,up=(0,1,0))
@gag('slideshow')
def _(N):
    g=N('pCylinder1')
    with g.use(GLOSS): g.cyl((-1.8,.0,2.32),(1.75,.0,2.32),.11,BLUE,n=20,bev=.03); [g.ball((x,0,2.32),.15,GOLD,14,8) for x in(-1.84,1.79)]
    g=N('pPlane1'); g.box((-.08,.03,3.68),(3.36,.03,2.68),hexc('f7f8fb'),.01); x0,x1,z0,z1=-1.72,1.56,2.4,4.97; g.pic([(x1,.052,z0),(x0,.052,z0),(x0,.052,z1),(x1,.052,z1)],SPOT['chart'])
    g=N('pCylinder2')
    with g.use(GLOSS): g.cyl((-1.86,.03,5.0),(1.68,.03,5.0),.1,BLUE,n=20,bev=.03); [g.ball((x,.03,5.0),.13,GOLD,14,8) for x in(-1.88,1.7)]
    g=N('pCylinder3')
    with g.use(GLOSS): g.cyl((-.07,-.09,.4),(-.07,-.09,5.15),.055,DARK,n=14,bev=.02); g.cyl((-.07,-.09,.45),(-.07,-.09,1.3),.085,STEEL,n=14,bev=.02); g.ball((-.07,-.09,5.2),.1,GOLD,12,8)
    for n,e in(('group1',(-.72,.55,.05)),('group2',(.66,.55,.05))): g=N(n); g.tube([(-.07,-.09,.66),e],.045,DARK,10); g.ball(e,.075,INK,10,6)
    g=N('pCylinder3'); g.tube([(-.07,-.09,.66),(-.07,-.72,.05)],.045,DARK,10); g.ball((-.07,-.72,.05),.075,INK,10,6)
    N('shadow').shadow((0,.15,.03),1.8,.8)
@gag('button')
def _(N):
    g=N('button'); O=(-.12,-.05,.364); x=unit((.594,-.022,.194)); y=unit((.02,.621,.02)); z=cross(x,y); M=X(tuple((x[i],y[i],z[i]) for i in range(3)),O)
    with g.at(M):
        with g.use(GLOSS):
            g.box((0,0,-.01),(.62,.62,.60),hexc('35a9e8'),.09); g.box((0,0,.27),(.655,.655,.1),hexc('ffcf2e'),.045); g.box((0,0,-.285),(.655,.655,.08),hexc('1f6fb8'),.035)
            with g.at(T(0,0,.32),ZU): g.lathe([(.235,-.02),(.235,.03),(.21,.05),(.19,.05)],hexc('8fa3bd'),32); g.lathe([(.19,.02),(.19,.13),(.17,.19),(.12,.235),(.06,.255),(0,.26)],hexc('f01d25'),32)
        for s in(1,-1): g.ball((0,s*.31,-.02),(.15,.02,.15),hexc('ffcf2e'),20,8)
# ------------------------------------------------------------------ Sound
def flare(g,y0,y1,r0,r1,R,outc,inc,n=48,pw=2.4,rim=None):
    """a horn along y from y0 to y1"""
    f=lambda t:r0+(R-r0)*t**pw; k=18; g.lathe([(f(i/k),y0+(y1-y0)*i/k) for i in range(k+1)],outc,n); g.lathe([(f(i/k)-R*.02,y0+(y1-y0)*i/k) for i in range(k,-1,-1)]+[(0,y0)],inc,n); g.ring((0,y1,0),R,R*.045,rim or outc,56,10)
@gag('bikehorn')
def _(N):
    g=N('squezze'); 
    with g.use(GLOSS): g.at(T(-.005,0,.035)); g.lathe([(0,0),(.35,.04),(.64,.2),(.84,.46),(.93,.8),(.9,1.15),(.74,1.48),(.5,1.72),(.4,1.84),(.4,1.95)],hexc('f0307c'),36); [g.ring((0,y,0),r,.035,hexc('d0145f'),40,8) for y,r in((.62,.895),(1.0,.925))]; g.__exit__()
    g=N('middle')
    with g.at(T(-.005,0,.03)),g.use(METAL): g.lathe([(.4,1.82),(.5,1.86),(.5,1.95),(.4,2.0),(.4,2.1),(.48,2.14),(.48,2.24),(.36,2.3)],STEEL,32)
    g=N('outside')
    with g.at(T(-.02,0,0)),g.use(METAL): flare(g,2.2,4.26,.3,1.3,1.34,hexc('ffd95a'),hexc('d99a26'),pw=2.0,rim=hexc('ffeaa0'))
@gag('whistle')
def _(N):
    A,B=hexc('a9b6f2'),hexc('8593dd'); g=N('round'); c=(-.27,7.4,-2.25)
    with g.use(METAL):
        with g.at(T(*c),RZ(-90)): g.lathe([(0,-2.42),(2.3,-2.42),(2.35,-2.3),(2.75,-2.3),(2.85,-2.45),(3.1,-2.4),(3.2,-2.25),(3.2,2.25),(3.1,2.4),(2.85,2.45),(2.75,2.3),(2.35,2.3),(2.3,2.42),(0,2.42)],lambda i,j:B if i in(2,3,9,10) else A,48)
        g=N('mouthpiece'); g.box((-.27,3.4,-.05),(4.7,7.2,1.95),A,.32); g.box((-.27,.35,-.05),(4.86,.8,2.1),B,.3)
    with g.use(MATTE): g.box((-.27,-.02,-.05),(3.5,.12,.95),INK,.05); g.box((-.27,2.75,.9),(3.3,1.15,.14),INK,.06); g.ball((-.27,2.75,.62),(.62,.5,.42),hexc('d79a55'),14,8)
    with g.use(GLOSS): [g.ball((-.27+s*2.46,7.4,-2.25),(.14,1.5,1.5),hexc('f0307c'),28,8) for s in(1,-1)]
    h=N('hole')
    with h.use(METAL): h.ring((-.27,11.0,-1.1),.62,.16,GOLD,28,10,up=(1,0,0))
@gag('bugle')
def _(N):
    g=N('outside'); B=hexc('ffc832'); P=curve([(-.05,.5,.02),(-.04,1.6,-.12),(-.02,3.0,-.31),(.06,4.3,-.44),(.16,4.95,-.75),(.2,5.1,-1.3),(.2,4.95,-2.05),(.2,4.3,-2.4),(.22,3.0,-2.45),(.26,1.75,-2.42),(.3,1.15,-2.05),(.34,1.0,-1.45),(.36,1.2,-.85),(.36,1.9,-.64),(.36,3.4,-.64),(.36,4.6,-.64)],6)
    with g.use(METAL):
        g.tube(P,.17,B,16)
        with g.at(T(.36,0,-.64)): flare(g,4.4,7.42,.17,0,1.76,B,hexc('d68f1c'),pw=3.0,rim=hexc('ffe48a'))
        [g.ring(P[k],.19,.045,hexc('fff0b0'),20,8,up=unit(sub(P[k+1],P[k]))) for k in(12,26,44,62,80)]
        g.tube([(.05,3.9,-.42),(.12,3.9,-1.5),(.21,3.9,-2.42)],.06,B,8); g.tube([(.34,2.2,-.66),(.27,2.2,-1.5),(.23,2.2,-2.42)],.06,B,8)
        with horn_axis(g,(-.05,-.04,.09),(-.05,.62,.0)): g.lathe([(.14,.05),(.24,0),(.3,.02),(.3,.1),(.2,.24),(.15,.4),(.19,.5),(.19,.62)],hexc('e8edf5'),24)
    with g.use(MATTE): g.tube(P[3:17],.225,lambda i,j:hexc('2f7d3a') if (i+j//2)%2 else hexc('25632e'),16)
@gag('aoogah')
def _(N):
    g=N('outside')
    with g.at(T(-.05,0,-.07)),g.use(METAL): flare(g,.85,4.42,.24,0,1.5,hexc('ffe9a6'),hexc('d8a441'),pw=3.2,rim=GOLD); g.ring((0,1.5,0),.27,.05,GOLD,24,8)
    g=N('square')
    with g.use(GLOSS): g.box((0,.62,-.02),(1.34,.54,1.24),hexc('ffd21f'),.13); g.box((0,.36,-.02),(1.0,.1,.92),hexc('f0407f'),.04); [g.ball((x*.52,.36,z*.47-.02),.07,STEEL,10,6) for x in(1,-1) for z in(1,-1)]
    g=N('handle')
    with g.use(METAL): g.cyl((.02,.34,-.02),(.02,-.12,-.02),.1,STEEL,n=16,bev=.02); g.tube(curve([(.02,-.1,-.02),(.02,-.13,.3),(.02,-.12,.7),(.02,-.12,1.02)],5),.075,STEEL,10)
    with g.use(GLOSS): g.cyl((.03,-.08,1.03),(.03,-.62,1.03),.22,hexc('f0407f'),r2=.25,n=20,bev=.1)
@gag('elephant')
def _(N):
    g=N('elephant'); A,B=hexc('a3add0'),hexc('8590bb'); P=curve([(0,.0,-.05),(0,.9,.1),(0,1.9,.75),(0,2.7,1.75),(0,3.25,2.85),(0,3.85,3.85),(0,4.7,4.55),(0,5.45,4.72),(0,5.8,4.7)],9); R=[1.62,1.5,1.27,1.05,.88,.78,.74,.86,.94]; n=len(P)
    def r(t): u=t*(len(R)-1); i=min(int(u),len(R)-2); f=u-i; f=f*f*(3-2*f); return (R[i]*(1-f)+R[i+1]*f)*(1+(.018*math.cos(2*math.pi*(t*(n-1))/6) if .06<t<.86 else 0))
    g.tube(P,r,blend(lambda i,j:mix(A,B,(.5-.5*math.cos(2*math.pi*i/6)) if 4<i<n-9 else 0)),32)
    with g.at(T(0,-.02,-.05)): g.lathe([(1.62,0),(1.45,-.06),(1.2,-.02),(.9,-.07),(.6,-.03),(.3,-.07),(0,-.04)][::-1],lambda i,j:B if i%2 else A,36)
    with g.use(SATIN):
        g.ball((0,5.80,4.7),(.78,.12,.78),hexc('ffb3c4'),26,8); [g.ball((s*.3,5.9,4.72),(.17,.08,.24),hexc('7c3350'),14,8) for s in(1,-1)]
@gag('fog_horn')
def _(N):
    g=N('outside')
    with g.at(T(.02,0,0)),g.use(GLOSS): flare(g,.5,4.86,.3,0,3.62,hexc('ff7a1e'),hexc('b3380e'),n=60,pw=1.45,rim=hexc('ffd42e')); [g.ring((0,y,0),r,.09,hexc('ffd42e'),48,8) for y,r in((1.6,1.0),(3.1,2.02))]
    g=N('base')
    with g.at(T(-.02,0,.02)),g.use(METAL): g.lathe([(0,0),(.2,0),(.36,.04),(.38,.14),(.32,.22),(.34,.42),(.42,.5),(.42,.6),(.3,.66)],STEEL,30)
@gag('singing')
def _(N):
    F,F2,M,E=hexc('d9a066'),hexc('f6dcae'),hexc('5b0f1e'),hexc('7a4a2a'); g=N('TheHeadLong')
    g.ball((0,.28,.42),(.6,.52,.6),F,32,20); g.ball((0,.4,.1),(.62,.44,.42),F,28,16)
    g=N('mouth')
    g.ball((0,.86,.02),(.5,.5,.27),F2,32,18); [g.ball((s*.27,.98,-.02),(.3,.33,.26),F2,24,14) for s in(1,-1)]; g.ball((0,.68,-.47),(.44,.5,.19),F2,28,14)
    with g.use(MATTE): g.ball((0,.80,-.23),(.40,.44,.27),M,28,14)
    with g.use(GLOSS): g.ball((0,.88,-.37),(.27,.33,.1),hexc('ff6f86'),20,10); g.box((0,1.12,-.13),(.3,.09,.12),W,.035)
    [g.ball((s*.52,.72,.0),(.14,.16,.13),hexc('ff9c94'),16,10) for s in(1,-1)]
    with g.use(MATTE): [g.ball((s*(.2+.09*k),1.255-.05*k,.0+.05*(k%2)),.017,E,7,5) for s in(1,-1) for k in range(3)]
    g=N('TheNoseSmall')
    with g.use(GLOSS): g.ball((0,1.27,.28),(.2,.15,.14),INK,24,14)
    g=N('TheEyes')
    for s in(1,-1):
        with g.use(GLOSS): g.ball((s*.2,.72,.5),(.17,.13,.2),hexc('6db8f7'),22,14)
        with g.use(MATTE): g.tube(curve([(s*.05,.83,.42),(s*.2,.865,.37),(s*.36,.80,.43)],5),.017,INK,7); [g.tube([(s*x,.85-.01*k,.38+.01*k),(s*(x+.02*(k-1)),.94,.32+.012*k)],.011,INK,5) for k,x in enumerate((.12,.2,.28))]; g.tube(curve([(s*.06,.79,.76),(s*.2,.8,.84),(s*.37,.7,.79)],5),.026,E,7)
    for n,s in(('TheEarLongR',1),('TheEarLongL',-1)):
        g=N(n); g.tube(curve([(s*.44,.2,.55),(s*.62,.2,.42),(s*.70,.18,.05),(s*.68,.16,-.4),(s*.62,.15,-.74)],6),lambda t:.07+.13*math.sin(math.pi*min(1,.12+t*.88))**.7,E,16,flat=.45) if 0 else g.ball((s*.62,.17,-.12),(.1,.24,.62),E,20,14)
    g=N('hat')
    with g.at(T(0,.3,.6),RX(8),ZU),g.use(METAL): g.lathe([(.66,-.02),(.66,.08),(.62,.1),(.6,.2),(.52,.38),(.36,.52),(.16,.6),(0,.62)],hexc('c9d3e6'),40); g.lathe([(.64,-.05),(.69,-.03),(.69,.09),(.63,.11)],GOLD,40); g.ball((0,.63,0),.085,GOLD,14,8)
    with g.use(METAL):
        for a in range(4):
            t=math.pi/2*a+math.pi/4; g.tube([(.63*math.cos(t)*k,.3+.63*math.sin(t)*k,.62+.6*math.sqrt(max(0,1-k*k))) for k in(1,.92,.8,.62,.4,.15)],.032,GOLD,8)
        [g.ball((.665*math.cos(t),.3+.665*math.sin(t),.63),.045,GOLD,8,6) for t in[math.pi*k/7 for k in range(14)]]
    for n,s in(('horn2',1),('horn1',-1)):
        g=N(n)
        with g.use(GLOSS): g.tube(curve([(s*.5,.3,.84),(s*.72,.3,.93),(s*.84,.3,1.15),(s*.78,.3,1.46)],7),lambda t:.15*(1-t)**.8+.008,lambda i,j:hexc('fff0cf') if i%7<5 else hexc('e6cf9c'),16); g.cyl((s*.46,.3,.80),(s*.58,.3,.875),.175,GOLD,n=20,bev=.03)
    for n,s in(('braid2',1),('braid1',-1)):
        g=N(n); P=curve([(s*.55,.5,.55),(s*.74,.52,.2),(s*.95,.52,-.08),(s*1.2,.52,-.3),(s*1.42,.52,-.4)],5)
        for i,p in enumerate(P[::2]): [g.ball(add(p,(0,.055*o,.03*o)),(.115,.1,.115),YEL if (i+o)%2 else hexc('f7b81f'),12,8) for o in(1,-1)]
        e=P[-1]; g.ring(e,.07,.04,HOT,16,8,up=(s,0,-.35)); g.tube([e,add(e,(s*.12,0,-.05)),add(e,(s*.27,0,-.16))],lambda t:.06+.09*math.sin(math.pi*t)*(1-t*.4),YEL,12)
# ------------------------------------------------------------------ Throw
@gag('tart')
def _(N):      # the Cupcake
    g=N('tart'); A,B=hexc('ff8fc4'),hexc('ffe3f1')
    with g.at(ZU): 
        with g.use(SATIN): g.lathe([(.0,.0),(.5,0),(.56,.03),(.74,.62),(.78,.66)],lambda i,j:hexc('3fb0f0') if (j//4)%2 else W,96,ribs=24,rib=.022)
        g.lathe([(.74,.62),(.84,.7),(.82,.84),(.6,.95),(0,.98)],hexc('d98c43'),36)
    with g.use(SATIN): swirl(g,(0,0),.55,.0,.92,1.62,3.15,.27,.1,A)
    cherry(g,(0,0,1.80),.17); sprinkles(g,46,lambda a,b:((lambda t,h:((.80-.62*h)*math.cos(t),(.80-.62*h)*math.sin(t),.98+.62*h))(6.283*a,b*.8),unit((math.cos(6.283*a),math.sin(6.283*a),.6))),3,.024,.09)
def pan(g):
    with g.at(ZU):
        with g.use(METAL): g.lathe([(0,0),(.58,0),(.63,.02),(.84,.36),(.95,.39),(.95,.42),(.84,.42)],hexc('aab3c4'),48)
        g.lathe([(.80,.36),(.92,.40),(.985,.47),(.97,.56),(.88,.61),(.78,.58),(.74,.5)],lambda i,j:CRUST if i in(1,2,3) else hexc('f3b45c'),120,ribs=20,rib=.03)
@gag('fruitpie')
def _(N):
    g=N('tart'); pan(g); q=random.Random(5); dome=lambda r:.50+.13*(1-(r/.82)**2)
    with g.use(GLOSS):
        with g.at(ZU): g.lathe([(.82-.082*i,dome(.82-.082*i)) for i in range(11)],hexc('6a1b8f'),36)
        for k in range(34): a=k*2.4; r=.76*math.sqrt((k+.5)/34); g.ball((r*math.cos(a),r*math.sin(a),dome(r)),.085,[hexc('8d2cc0'),hexc('5b1a94'),hexc('c02f7a')][k%3],10,7)
    for d in(0,1):
        for i,o in enumerate((-.56,-.28,0,.28,.56)):
            l=math.sqrt(.83**2-o*o); P=[]
            for k in range(17): u=-l+2*l*k/16; r=math.hypot(u,o); P.append(((u,o) if d==0 else(o,u))+(dome(min(r,.82))+.085+.03*math.cos(math.pi*(u/.28))*(1 if(i+d)%2 else -1),))
            g.tube(P,1.,hexc('f0ab50') if d else hexc('e79d42'),8,sec=[(.028,.0),(.018,.062),(0,.075),(-.018,.062),(-.028,0),(-.018,-.062),(0,-.075),(.018,-.062)])
@gag('creampie')
def _(N):
    g=N('tart'); pan(g)
    with g.at(ZU),g.use(MATTE): g.lathe([(.84,.5),(.78,.62),(.5,.7),(0,.72)],hexc('fff8e6'),40)
    with g.use(SATIN): [dollop(g,(.66*math.cos(a),.66*math.sin(a),.56),.17) for a in[2*math.pi*k/11 for k in range(11)]]; swirl(g,(0,0),.36,0,.76,1.12,2.0,.17,.07,W)
    cherry(g,(0,0,1.24),.13)
def slice_(N,name,fill,top):
    g=N(name); A=(.66,.30); R=1.16; a0,a1=184,224; W1=lambda r,a,z:(A[0]+r*math.cos(math.radians(a)),A[1]+r*math.sin(math.radians(a)),z); K=[a0+(a1-a0)*i/10 for i in range(11)]
    def wedge(r,z0,z1,c,ct=None):
        for p,q in zip(K,K[1:]): g.quad([W1(r,p,z0),W1(r,q,z0),W1(r,q,z1),W1(r,p,z1)],c); g.tri([W1(0,p,z1),W1(r,p,z1),W1(r,q,z1)],ct or c); g.tri([W1(0,p,z0),W1(r,q,z0),W1(r,p,z0)],c)
        g.quad([W1(0,a0,z0),W1(r,a0,z0),W1(r,a0,z1),W1(0,a0,z1)][::1],c); g.quad([W1(r,a1,z0),W1(0,a1,z0),W1(0,a1,z1),W1(r,a1,z1)],c)
    wedge(R*.985,0,.06,CRUST2,CRUST); 
    with g.use(GLOSS if top=='lattice' else SATIN): wedge(R*.93,.06,.3,fill)
    with g.use(SATIN): g.tube([W1(R*.965,a0-.5+(a1-a0+1)*i/40,.27+.012*math.cos(i*1.9)) for i in range(41)],lambda t:.115+.014*math.cos(t*40*1.9),lambda i,j:CRUST if i%2 else hexc('f3b45c'),14); [g.quad([W1(R*.93,p,.0),W1(R*.93,q,.0),W1(R*1.03,q,.24),W1(R*1.03,p,.24)],CRUST2) for p,q in zip(K,K[1:])]
    return g,W1,R,a0,a1
@gag('fruitpie-slice')
def _(N):
    g,P,R,a0,a1=slice_(N,'fruit-pie-slice',hexc('7a1fa0'),'lattice'); q=random.Random(3)
    with g.use(GLOSS): [g.ball(add(P(r,a,z),(0,0,0)),.05,[hexc('8d2cc0'),hexc('5b1a94'),hexc('c02f7a')][k%3],10,7) for k,(r,a,z) in enumerate([(.15+.095*k,a0+.4,.11+.12*(k%2)) for k in range(9)]+[(.15+.095*k,a1-.4,.12+.11*((k+1)%2)) for k in range(9)])]
    for k in range(5): r=.2+.2*k; g.tube([P(r,a0+(a1-a0)*i/8,.335) for i in range(9)],.05,hexc('f0ab50'),8,flat=.5)
    for a in(a0+3,(a0+a1)/2,a1-3): g.tube([P(.06+1.0*i/6,a,.365) for i in range(7)],.042,hexc('e79d42'),8,flat=.5)
@gag('creampie-slice')
def _(N):
    g,P,R,a0,a1=slice_(N,'cream-pie-slice',hexc('fff1c4'),'cream')
    with g.use(MATTE): [g.quad([P(R*.95,p,.3),P(R*.95,q,.3),P(0,q,.33),P(0,p,.33)],W) for p,q in zip(range(a0,a1,4),range(a0+4,a1+1,4))]
    with g.use(SATIN): [dollop(g,P(r,a,.3),s) for r,a,s in((.92,192,.13),(.92,204,.13),(.92,216,.13),(.62,197,.12),(.62,211,.12),(.33,204,.11))]
    cherry(g,add(P(.62,204,.3),(0,0,.16)),.075)
@gag('birthday-cake')
def _(N):
    g=N('birthday-cake'); R=.86; L=[(0,.0),(R,0),(R+.02,.03),(R+.02,.2),(R,.22),(R,.27),(R+.02,.29),(R+.02,.46),(R,.48),(R,.53),(R+.02,.55),(R+.02,.72),(R,.78)]
    with g.at(ZU): g.lathe(L,bands((3,hexc('ffe9a8')),(1,GRN),(1,hexc('5fd84a')),(1,GRN),(1,hexc('ffe9a8')),(1,GRN),(1,hexc('5fd84a')),(1,GRN),(9,hexc('ffe9a8'))),56)
    IC=hexc('6fb4ff')
    with g.at(ZU),g.use(GLOSS):
        n=96; drip=lambda j:.10+.075*math.cos(j*2*math.pi*11/n)+.05*math.cos(j*2*math.pi*5/n+1); edge=[(R+.03,.80-drip(j)) for j in range(n)]
        ring=lambda r,h:[(r*math.sin(2*math.pi*j/n),h,r*math.cos(2*math.pi*j/n)) for j in range(n)]
        g.skin([[(R*math.sin(2*math.pi*j/n),edge[j][1]-.005,R*math.cos(2*math.pi*j/n)) for j in range(n)],[((R+.045)*math.sin(2*math.pi*j/n),edge[j][1]+.03,(R+.045)*math.cos(2*math.pi*j/n)) for j in range(n)],ring(R+.045,.82),ring(R+.02,.88),ring(R-.05,.905),ring(0.001,.91)],IC,True)
    with g.use(SATIN): [dollop(g,(.76*math.cos(a),.76*math.sin(a),.89),.085,W if k%2 else PINK) for k,a in enumerate([2*math.pi*k/18 for k in range(18)])]; [dollop(g,(.90*math.cos(a),.90*math.sin(a),-.01),.075,W) for a in[2*math.pi*k/28 for k in range(28)]]
    sprinkles(g,30,lambda a,b:((.6*math.sqrt(b)*math.cos(6.283*a),.6*math.sqrt(b)*math.sin(6.283*a),.915),(0,0,1)),7,.018,.075)
    c=N('birthday_cake'); 
    for i,(x,y) in enumerate(((.36,.2),(.36,-.2),(.02,-.41),(-.35,-.2),(-.35,.19),(-.01,.4))):
        with c.at(T(x,y,.88),ZU),c.use(GLOSS): m=20; c.skin([[(.062*math.sin(2*math.pi*j/m+.5*k),1.12*k/14,.062*math.cos(2*math.pi*j/m+.5*k)) for j in range(m)] for k in range(15)],lambda a,b,i=i:W if b%10<5 else [HOT,BLUE,GRN,ORG,PURP,YEL][i],True); c.lathe([(.062,1.12),(.03,1.145),(0,1.145)],W,20); c.cyl((0,1.13,0),(0,1.2,0),.012,INK,n=6)
    for i in range(1,7):
        f=N('joint_scale_flame%d'%i)
        with f.at(ZU),f.use(mat='glow'): f.lathe([(0,0),(.05,.05),(.085,.14),(.08,.24),(.05,.36),(.02,.47),(0,.54)],lambda i,j:[hexc('ff8a1f'),hexc('ffa51f'),hexc('ffbf2a'),hexc('ffd43c'),hexc('ffe568'),hexc('fff3a0')][i],14)
@gag('wedding-cake')
def _(N):
    def tier(n,c,r,z0,z1,k):
        g=N(n)
        with g.at(T(c[0],c[1],0),ZU): g.lathe([(0,z0),(r,z0),(r+.012,z0+.02),(r+.012,z1-.05),(r-.03,z1-.008),(r-.06,z1),(0,z1)],hexc('fffaf4'),52)
        with g.use(GLOSS):
            q=r+.03; m=k*10; g.tube([(c[0]+q*math.cos(2*math.pi*i/m),c[1]+q*math.sin(2*math.pi*i/m),z1-.09-.10*abs(math.sin(math.pi*i/10))) for i in range(m)],.026,PINK,8,closed=True); [g.ball((c[0]+q*math.cos(2*math.pi*i/k),c[1]+q*math.sin(2*math.pi*i/k),z1-.08),.05,hexc('ff6fae'),12,8) for i in range(k)]
        [g.ball((c[0]+(r+.02)*math.cos(2*math.pi*i/(k*3)),c[1]+(r+.02)*math.sin(2*math.pi*i/(k*3)),z0+.035),.04,W,10,6) for i in range(k*3)]; [g.ball((c[0]+(r-.04)*math.cos(2*math.pi*i/(k*2)),c[1]+(r-.04)*math.sin(2*math.pi*i/(k*2)),z1),.036,hexc('ffd9ea'),10,6) for i in range(k*2)]
    c=(.07,-.035); tier('cake1',c,.76,0,.82,12); tier('cake2',c,.57,.60,1.23,10); tier('cake3',c,.43,1.12,1.65,8); tier('cake4',c,.29,1.56,2.02,6)
    g=N('cake_topper__billboard'); d=lambda x,s=1:T(x,0,0)     # the happy pair
    with g.at(T(-.17,0,.0)):       # the groom, a dog in a top hat
        with g.at(ZU): g.lathe([(.0,0),(.1,0),(.11,.04),(.12,.2),(.1,.33),(.06,.4)],INK,20)
        g.ball((0,-.075,.25),(.05,.045,.09),W,12,8); g.ball((0,-.12,.335),(.022,.02,.02),RED,8,6); g.ball((0,0,.5),(.115,.11,.11),hexc('c98a4b'),18,12); g.ball((0,-.11,.47),(.07,.06,.05),hexc('f6dcae'),14,8); g.ball((0,-.165,.49),(.028,.022,.022),INK,10,6); [g.ball((s*.045,-.09,.545),(.022,.02,.032),W,10,6) for s in(1,-1)]; [g.ball((s*.045,-.107,.543),(.01,.01,.016),INK,6,5) for s in(1,-1)]; [g.ball((s*.125,.01,.47),(.03,.05,.08),hexc('8c5727'),10,8) for s in(1,-1)]; [g.tube([(s*.1,0,.33),(s*.16,-.03,.24),(s*.12,-.08,.2)],.032,INK,8) for s in(1,-1)]
        with g.at(T(0,0,.59),ZU),g.use(GLOSS): g.lathe([(0,0),(.13,0),(.14,.012),(.085,.024),(.08,.16),(.09,.19),(0,.195)],bands((2,INK),(1,INK),(1,HOT),(9,INK)),22)
    with g.at(T(.17,0,.0)):        # the bride, a duck in a veil
        with g.at(ZU): g.lathe([(0,0),(.17,0),(.175,.03),(.12,.16),(.07,.28),(.08,.36),(.04,.41)],W,40,ribs=10,rib=.04)
        g.ball((0,0,.5),(.11,.105,.11),hexc('fff4e0'),18,12); g.ball((0,-.12,.475),(.075,.06,.028),ORG,14,8); [g.ball((s*.042,-.088,.545),(.02,.018,.03),INK,8,6) for s in(1,-1)]; [g.ball((s*.075,-.075,.5),(.025,.015,.02),PINK,8,6) for s in(1,-1)]; [g.tube([(s*.07,0,.33),(s*.11,-.05,.27),(s*.03,-.11,.26)],.028,W,8) for s in(1,-1)]; [g.ball((.035*math.cos(a),-.13,.28+.035*math.sin(a)),.026,[HOT,YEL,PINK][k%3],8,6) for k,a in enumerate((0,1.26,2.5,3.8,5.0))]
        with g.use(MATTE): g.ball((0,.05,.53),(.13,.09,.12),W,18,10); g.tube(curve([(0,.09,.56),(0,.15,.36),(0,.2,.08)],5),lambda t:.1+.06*t,W,14,flat=.35)
        [g.ball((.085*math.cos(a),-.02,.6+.03*math.sin(a)),.024,PINK if k%2 else YEL,8,6) for k,a in enumerate((.2,.9,1.57,2.25,2.95))]
@gag('splat')
def _(N):
    g=N('splat'); q=random.Random(11); n=180; sp=[(a+q.uniform(-.12,.12),q.uniform(.75,1.22),q.uniform(.055,.10)) for a in[2*math.pi*k/13 for k in range(13)]]
    def e(a):
        r=.52+.03*math.sin(3*a)
        for c,l,w in sp: d=(a-c+math.pi)%(2*math.pi)-math.pi; r=max(r,.52+(l-.52)*math.exp(-(d/w)**2*.7)) if abs(d)<w*4 else r
        return r
    E=[e(2*math.pi*j/n) for j in range(n)]; P=[(1,0),(.985,.04),(.93,.075),(.84,.09),(.66,.12),(.45,.17),(.2,.2),(0.001,.205)]
    with g.use(GLOSS):
        for s in(1,-1): g.skin([[(-(E[j]*t if t>.7 else .52*t/.7*.9+.0)*math.cos(2*math.pi*j/n)*s,-s*h,(E[j]*t if t>.7 else .52*t/.7*.9)*math.sin(2*math.pi*j/n)) for j in range(n)][::-1] for t,h in P],W,True)
        for c,l,w in sp: g.ball((-l*.985*math.cos(c),0,l*.985*math.sin(c)),(.075+.02*(l>1),.06,.075+.02*(l>1)),W,12,8)
        for k in range(7): a,r=q.uniform(0,6.28),q.uniform(1.0,1.22); z=q.uniform(.025,.06); g.ball((r*math.cos(a),0,r*math.sin(a)),z,W,10,6)
    h=N('joint_splat'); h.pic([(-1.2,-.02,-.75),(1.2,-.02,-.75),(1.2,-.02,.75),(-1.2,-.02,.75)],SPOT['splat'])
# ------------------------------------------------------------------ Squirt
@gag('squirting-flower')
def _(N):
    g=N('joint_attachSpray'); petal=lambda r,w,k:[(w*math.sin(math.pi*t)**.7*(1 if t<1 else 0),t) for t in[i/k for i in range(k+1)]]
    def leaf(a,l,w,y0,c1,c2,cup,r0=.07):
        with g.at(RY(math.degrees(a))):
            k=9; rows=[]
            for i in range(k+1):
                t=i/k; u=w*(math.sin(math.pi*(.1+.86*t))**.75)*(1-.0*t) if i<k else .012; z=r0+(l-r0)*t; d=y0+cup*t*t; rows.append([(-u,d+.018,z),(-u*.55,d-.002,z),(0,d+.012,z),(u*.55,d-.002,z),(u,d+.018,z)])
            g.skin(rows,blend(lambda i,j:mix(c2,c1,min(1,i/5)) if 0<j<4 else mix(c2,c1,.75+.25*min(1,i/5))))
    with g.use(SATIN):
        for k in range(6): leaf(math.pi*k/3+.26,.36,.06,.07,GRN,LEAF,.04)
        for k in range(8): leaf(math.pi*k/4,.415,.105,.045 if k%2 else .03,hexc('ffd62e'),hexc('ff9a1a'),.045)
    with g.use(GLOSS): g.ring((0,.012,0),.082,.036,hexc('f0232b'),30,12)
    with g.use(MATTE): g.ball((0,.03,0),(.065,.02,.065),hexc('3a0a12'),18,8)
@gag('glass')
def _(N):
    g=N('joint_scale_glass_all'); c=(.003,0,.0785)
    with g.at(T(*c)):
        with g.use(GLOSS,'glass'): g.lathe([(0,-.106),(.056,-.106),(.0615,-.1),(.0725,.1225)],(214,238,255),36,ribs=0); g.lathe([(.0685,.1225),(.057,-.088),(0,-.088)],(228,244,255),36)
        with g.use(GLOSS,'glass'): g.ring((0,.1225,0),.0705,.0033,(245,252,255),40,8); g.lathe([(.0632,-.05),(.0645,-.052),(.0650,-.035),(.0638,-.033)],(120,190,255),36)
    w=N('scale_joint_water')
    with w.use(GLOSS,'water'): w.lathe([(0,-.12),(.054,-.12),(.057,-.115),(.0605,-.004),(.057,0),(0,0)],(96,190,255),32)
    with w.use(GLOSS): w.box((.018,-.022,.012),(.03,.03,.03),hexc('dff4ff'),.006); w.at(T(-.02,-.02,-.014),RY(35),RX(20)); w.box((0,0,0),(.028,.028,.028),hexc('eefaff'),.006); w.__exit__()
@gag('water-gun')
def _(N):
    g=N('water_gun'); A,B,O=hexc('45d62f'),hexc('2aa31c'),hexc('ff8a1f'); Y=X(((0,0,1),(1,0,0),(0,1,0)))     # draws in (y,z)
    body=curve([(-.24,.42),(-.2,.36),(.3,.38),(.95,.42),(1.0,.5),(.98,.62),(.9,.68),(.35,.73),(-.1,.76),(-.24,.7)],4,True); grip=curve([(-.05,.42),(-.12,.1),(-.24,-.12),(-.2,-.19),(.17,-.19),(.2,-.1),(.22,.2),(.26,.42)],4,True)
    with g.use(GLOSS):
        with g.at(Y): g.slab(grip,-.105,.105,B,B,.05); g.slab(body,-.15,.15,A,A,.075); g.slab(curve([(-.1,.52),(.75,.52),(.8,.57),(.75,.62),(-.1,.64),(-.14,.58)],3,True),-.158,.158,YEL,YEL,.01); g.slab(curve([(.3,.38),(.38,.38),(.42,.2),(.38,.12),(.33,.14),(.35,.24)],3,True),-.035,.035,O,O,.015)
        g.tube(curve([(-.005,.22,.33),(-.005,.24,.08),(-.005,.42,.05),(-.005,.52,.18),(-.005,.52,.4)],5),.028,B,8)
        with horn_axis(g,(-.005,.95,.525),(-.005,1.19,.525)): g.lathe([(.1,0),(.1,.05),(.08,.08),(.085,.12),(.15,.23),(.16,.24),(.13,.24),(.05,.14),(0,.13)],bands((6,O),(9,INK)),28)
        g.cyl((-.005,.02,.74),(-.005,.02,.84),.075,O,n=20,bev=.02)
        [g.box((s*.106-.005,.02-.05*k*.5,-.1+.09*k),(.02,.22,.035),mix(B,INK,.25),.008) for s in(1,-1) for k in range(4)]
@gag('bottle')
def _(N):
    g=N('bottle'); a,b=(.93,-1.17,1.22),(-.02,.27,.17); L=dist(a,b); M=aim(a,b); GL=hexc('7db4ff')
    with g.at(M):
        with g.use(GLOSS): g.lathe([(0,.03),(.3,.0),(.37,.03),(.385,.09),(.385,1.18),(.36,1.32),(.28,1.46),(.18,1.55),(.16,1.6),(.16,L-.2)],GL,40); g.lathe([(.387,.11),(.394,.12),(.394,.2),(.387,.21)],hexc('d9ebff'),40); g.lathe([(.387,1.1),(.394,1.11),(.394,1.16),(.387,1.17)],hexc('d9ebff'),40)
        with g.use(METAL): g.lathe([(.16,L-.36),(.2,L-.35),(.2,L-.12),(.15,L-.06),(.1,L-.02),(0,L-.02)],hexc('dfe6f2'),28)
        with g.use(mat='picture'):
            x0,y0,x1,y1=SPOT['seltzer']; n=14; up=unit(tuple(sum(M.m[k][i]*v for k,v in enumerate((-.25,-.2,.95))) for i in range(3))); t0=math.atan2(up[0],up[2]); f=lambda i,y:(.391*math.sin(t0+(i/n-.5)*2.3),y,.391*math.cos(t0+(i/n-.5)*2.3))
            for i in range(n): g.quad([f(i,.36),f(i+1,.36),f(i+1,.98),f(i,.98)],W,[(x0+(x1-x0)*i/n,y1),(x0+(x1-x0)*(i+1)/n,y1),(x0+(x1-x0)*(i+1)/n,y0),(x0+(x1-x0)*i/n,y0)])
    u=unit(sub(b,a)); t=add(b,sc(u,-.05))
    with g.use(GLOSS): g.tube(curve([t,add(t,sc(u,.1)),(-.17,.36,.12),(-.2,.36,.0)],5),lambda q:.06-.02*q,hexc('1f4fd0'),12); up=(-.35,-.05,.93); g.tube([add(t,sc(up,.05)),add(add(t,sc(up,.16)),sc(u,-.05)),add(add(t,sc(up,.2)),sc(u,-.32))],[.05,.045,.035],hexc('1f4fd0'),10)
@gag('hydrant')
def _(N):
    g=N('hydrant'); c=(1.745,-3.265,0); R1,R2=hexc('ee232b'),hexc('b9141f')
    g.shadow((c[0],c[1],.02),1.2,1.2)
    with g.use(GLOSS):
        with g.at(T(*c),ZU):
            g.lathe([(0,0),(.54,0),(.56,.03),(.56,.1),(.52,.14),(.4,.16),(.37,.2)],R2,36); g.lathe([(.34,.14),(.34,1.45)],R1,72,ribs=12,rib=.035); g.lathe([(.36,1.4),(.46,1.42),(.48,1.47),(.48,1.55),(.45,1.6),(.44,1.68),(.36,1.86),(.22,1.98),(.13,2.0),(.13,2.08),(.1,2.12),(0,2.12)],lambda i,j:YEL if i<4 or i>7 else R1,36); [g.ball((.52*0+.46*math.cos(t),.075,.46*math.sin(t)),.045,STEEL,8,6) for t in[math.pi*k/4 for k in range(8)]]
        Q=lambda y0,y1,r,c_,**k:g.cyl((1.735,y0,.885),(1.735,y1,.885),r,c_,n=28,bev=.035,**k)
        Q(-4.0,-2.55,.2,R1); Q(-3.98,-3.78,.27,R2); Q(-4.08,-3.92,.22,YEL); Q(-2.74,-2.52,.27,R2); Q(-2.56,-2.3,.21,STEEL); g.cyl((1.735,-4.16,.885),(1.735,-4.04,.885),.08,YEL,n=5)
        g.cyl((1.745,-3.265,.885),(2.2,-3.265,.885),.24,R1,n=28,bev=.04); g.cyl((2.12,-3.265,.885),(2.26,-3.265,.885),.29,YEL,n=28,bev=.04); g.cyl((2.24,-3.265,.885),(2.33,-3.265,.885),.08,YEL,n=5)
@gag('firehose')
def _(N):
    g=N('firehose'); c=(1.732,.882); P=[(c[0],-2.46+7.5*i/42,c[1]) for i in range(43)]
    with g.use(SATIN): g.tube(P,lambda t:.14*(1.06 if int(t*42+.5)%3==0 else 1),lambda i,j:hexc('e8a24a') if i%3 else hexc('c97c28'),9)
    with g.at(T(c[0],0,c[1])),g.use(METAL): g.lathe([(.14,4.86),(.22,4.88),(.23,4.95),(.23,5.05),(.2,5.12),(.17,5.16),(.17,5.5),(.2,5.53),(.2,5.62),(.14,5.7),(.12,5.88),(.17,5.94),(.17,6.0),(.12,6.0),(.08,5.8)],bands((4,GOLD),(3,RED),(2,GOLD),(2,STEEL),(3,GOLD),(9,INK)),24)
@gag('stormcloud')
def _(N):
    g=N('stormcloud'); A,B=hexc('8ea2dc'),hexc('3c4a8a')
    for x,y,z,r in((-.24,-.02,.04,.2),(-.03,-.1,.1,.22),(.2,-.04,.02,.2),(.38,-.02,.03,.16),(.04,.1,.12,.22),(-.12,.12,.02,.19),(.24,.12,.06,.18),(-.05,0,.26,.19),(.13,-.04,.22,.16),(-.2,-.16,-.01,.15),(.1,-.2,-.02,.16),(.3,-.14,-.02,.13),(-.33,.06,.0,.12),(.44,.08,.01,.1)):
        with g.use(MATTE): g.ball((x,y,z),(r,r,r*.92),blend(lambda i,j,z=z,r=r:mix(B,A,max(0,min(1,(z-r*math.cos(math.pi*i/14)+.12)/.45)))),24,14)
    for n,B_ in(('joint_bolt1',[(.0,.2),(.42,.12),(.22,-.32),(.56,-.36),(.38,-.82),(.68,-.88),(.86,-1.66),(.42,-1.02),(.12,-.98),(.24,-.52),(-.12,-.5)]),('joint_bolt2',[(-.1,.18),(.19,.0),(-.22,-.48),(.0,-.62),(-.5,-1.1),(-.3,-1.24),(-1.35,-2.18),(-.78,-1.18),(-1.0,-1.08),(-.52,-.56),(-.72,-.44)])):
        b=N(n); area=sum(p[0]*q[1]-q[0]*p[1] for p,q in zip(B_,B_[1:]+B_[:1])); O=B_ if area>0 else B_[::-1]
        with b.at(T(0,.01,0),ZU),b.use(mat='glow'): b.slab(O,-.05,.05,hexc('ffe83a'),hexc('ff9d1a'),0)
@gag('geyser')
def _(N):
    g=N('hole'); q=random.Random(6); n=48; ph=[q.uniform(0,6.28) for _ in range(3)]; w=lambda a,i:1+.09*math.sin(4*a+ph[0]+i*.3)+.06*math.sin(7*a+ph[1])
    with g.use(MATTE): g.skin([[(r*w(2*math.pi*j/n,i)*math.cos(2*math.pi*j/n)-.1,r*w(2*math.pi*j/n,i)*math.sin(2*math.pi*j/n)-.07,z) for j in range(n)] for i,(r,z) in enumerate(((1.28,.02),(1.1,.16),(.98,.36),(.8,.55),(.68,.74),(.56,.79),(.46,.7),(.4,.45)))],lambda i,j:[hexc('8f5f30'),hexc('7c5028'),hexc('8f5f30'),hexc('a06c38'),hexc('b37b43'),hexc('7c5028'),hexc('4a2d14')][i],True)
    for k in range(9): a=k*.7+q.uniform(-.2,.2); g.ball((1.15*math.cos(a)-.1,1.15*math.sin(a)-.07,.1),(q.uniform(.12,.2),q.uniform(.12,.2),q.uniform(.09,.15)),mix(hexc('9b9088'),hexc('77706a'),q.random()),10,6)
    s=N('spout')
    with s.use(GLOSS,'water'):
        with s.at(ZU): s.lathe([(.44,.3),(.36,1.0),(.34,2.2),(.38,3.6),(.5,4.7),(.72,5.35),(.78,5.7),(.55,5.95),(0,6.05)],(120,212,255),28,ribs=7,rib=.09)
    for f in range(1,5):
        p=N('Splash_%d'%f); m=15
        with p.use(GLOSS,'water'):
            for k in range(m):
                a=2*math.pi*(k+f*.25)/m+q.uniform(-.06,.06); R=q.uniform(1.75,2.35); d=q.uniform(4.35,4.8); u=(math.cos(a),math.sin(a)); p.tube(curve([(u[0]*.25,u[1]*.25,5.75),(u[0]*R*.5,u[1]*R*.5,6.08),(u[0]*R*.85,u[1]*R*.85,5.6),(u[0]*R,u[1]*R,d)],5),lambda t:.17*math.sin(math.pi*(.18+.8*t))**.8+.01,(170,230,255),8)
        with p.use(GLOSS): [p.ball((R*math.cos(a),R*math.sin(a),z),(r,r,r*1.3),hexc('d9f4ff'),10,7) for a,R,z,r in[(q.uniform(0,6.28),q.uniform(1.6,2.5),q.uniform(3.9,6.0),q.uniform(.05,.11)) for _ in range(16)]]
    N('shadow').shadow((0,0,.03),2,2)
@gag('spray')
def _(N):
    g=N('spray')
    with g.use(GLOSS,'water'): g.lathe([(0,0),(.035,.0),(.05,.12),(.062,.4),(.075,.8),(.098,1.15),(.125,1.36),(.11,1.45),(.05,1.5),(0,1.5)],(130,215,255),20,ribs=5,rib=.10)
# ------------------------------------------------------------------ Drop
@gag('flowerpot')
def _(N):
    g=N('joint_scale_flowerpot'); A,B=hexc('dd6a3a'),hexc('b94c23')
    with g.at(T(.0,.08,0),ZU),g.use(SATIN): g.lathe([(0,.01),(.27,.01),(.29,.03),(.38,.66),(.46,.66),(.48,.69),(.48,.88),(.46,.92),(.4,.92),(.38,.80),(0,.80)],bands((3,A),(1,B),(4,A),(1,B),(9,hexc('5b3a22'))),40); g.lathe([(.327,.28),(.335,.29),(.352,.42),(.349,.43)],hexc('ffd98a'),40)
    s=N('joint_stem')
    with s.use(SATIN): s.tube(curve([(0,.08,.02),(.02,.07,.35),(-.03,.05,.7),(-.03,.03,1.05)],6),.042,LEAF,10); [s.ball((.2*math.cos(a),.08+.2*math.sin(a),.05),(.06,.06,.04),hexc('6e472b'),8,5) for a in(.4,1.9,3.1,4.6,5.6)]
    def lf(n,d):
        g=N(n); P=curve([(0,.02,0),sc(d,.45),d],5); up=(0,0,1); sd=unit(cross(d,up))
        with g.use(SATIN): k=len(P); g.skin([[add(p,add(sc(sd,w*.13*math.sin(math.pi*min(1,.06+.94*i/(k-1)))**.8),(0,0,.05*abs(w)+.05*math.sin(math.pi*i/(k-1))))) for w in(-1,-.5,0,.5,1)] for i,p in enumerate(P)],lambda i,j:GRN if j in(0,3) else mix(GRN,LEAF,.45))
    lf('joint_bottom_leaf',(-.58,.2,.28)); lf('joint_top_leaf',(.46,.36,.18))
    f=N('joint_flower')
    with f.use(SATIN):
        for k in range(8):
            with f.at(RY(45*k)): rows=[]; m=8; [rows.append([(-u,.03+.05*t,z),(-u*.5,-.0+.04*t,z),(0,.02+.04*t,z),(u*.5,-.0+.04*t,z),(u,.03+.05*t,z)]) for t,u,z in[(i/m,.145*math.sin(math.pi*(.1+.86*i/m))**.7 if i<m else .02,.08+.53*i/m) for i in range(m+1)]]; f.skin(rows,blend(lambda i,j:mix(hexc('ff9a1a'),hexc('ffd62e'),min(1,i/5)) if 0<j<4 else hexc('ffd62e')))
        f.ball((0,.02,0),(.15,.09,.15),hexc('c9641a'),22,12); [f.ball((.1*math.sqrt((k+.5)/14)*1.25*math.cos(k*2.4),-.055+.03*k/14,.1*1.25*math.sqrt((k+.5)/14)*math.sin(k*2.4)),.018,hexc('ffb84a'),6,5) for k in range(14)]
@gag('sandbag')
def _(N):
    g=N('joint_scale_sandbag'); A,B=hexc('e6bd78'),hexc('c99a52')
    with g.at(T(-.06,-.11,0)):
        with g.at(ZU),g.use(MATTE,warp=lambda p:(p[0]*(1+.05*math.sin(p[1]*4)),p[1],p[2]*(.92+.04*math.cos(p[1]*3)))):
            g.lathe([(0,.0),(.36,0),(.5,.05),(.6,.2),(.63,.42),(.6,.68),(.52,.95),(.42,1.2),(.31,1.42),(.2,1.6),(.145,1.72),(.14,1.8),(.2,1.92),(.3,2.08),(.36,2.24),(.34,2.27),(.2,2.05),(0,1.95)],lambda i,j:B if i>14 else A,48,ribs=9,rib=.03)
        with g.use(MATTE): [g.ring((0,0,z),.17,.045,hexc('8c5a2b'),26,8,up=(0,0,1)) for z in(1.7,1.79)]; g.tube(curve([(.14,-.12,1.74),(.3,-.22,1.6),(.33,-.26,1.36)],5),.036,hexc('8c5a2b'),7); g.tube(curve([(.12,-.14,1.74),(.16,-.3,1.62),(.12,-.36,1.42)],5),.036,hexc('8c5a2b'),7)
        for s in(1,-1):
            with g.at(T(0,-s*.575,.5),RZ(0 if s>0 else 180),RX(-7)):     # a sewn patch
                g.box((.05,0,0),(.42,.05,.4),hexc('6fa8d8'),.02); [g.box((.05+x,-.03*1,z),(.03,.03,.07),W,.008) for x,z in((-.19,.12),(-.19,0),(-.19,-.12),(.19,.12),(.19,0),(.19,-.12))]; [g.box((.05+x,-.03,z),(.07,.03,.03),W,.008) for x,z in((-.1,.18),(.02,.18),(.12,.18),(-.1,-.18),(.02,-.18),(.12,-.18))]
@gag('anvil')
def _(N):
    g=N('joint_scale_anvil'); A,B,C=hexc('5d6679'),hexc('454c5e'),hexc('99a5bb')
    with g.at(ZU),g.use(METAL):
        g.slab([(-.62,0),(.62,0),(.62,.24),(.5,.32),(.32,.38),(.27,.5),(.3,.62),(.48,.76),(.58,.86),(-.58,.86),(-.48,.76),(-.3,.62),(-.27,.5),(-.32,.38),(-.5,.32),(-.62,.24)],-.34,.34,A,B,.05)
        g.box((0,1.12,0),(1.18,.56,.68),lambda k:A,.05); g.box((0,1.395,0),(1.2,.06,.7),C,.028); g.box((-.42,1.43,.18),(.09,.012,.09),INK,.0)
    with g.use(METAL): 
        with g.at(T(.56,0,1.14),RZ(-90)): g.lathe([(.27,0),(.265,.08),(.22,.24),(.13,.42),(.05,.52),(0,.54)],C,28)
        g.tube([(-.55,0,1.24),(-.75,0,1.26),(-1.05,0,1.3)],1.,A,4,sec=[(.13,.3),(-.13,.3),(-.13,-.3),(.13,-.3)]) if 0 else None
        with g.at(ZU): g.slab([(-1.06,1.4),(-1.06,1.28),(-.58,.92),(-.55,.92),(-.55,1.4)],-.26,.26,C,A,.03)
    [g.ball((x,s*.345,.12),.045,C,10,6) for x in(-.48,.48) for s in(1,-1)]
@gag('weight')
def _(N):
    g=N('joint_scale_big_weight_drop'); A,B=hexc('2d3a4f'),hexc('5b6d8c'); b,t=(.30,.335),(.165,.185); h=.53
    def ring(k,z,r,n=5):
        x,y=[b[i]+(t[i]-b[i])*k for i in(0,1)]; out=[]
        for cx,cy,a0 in((x-r,y-r,0),(-x+r,y-r,90),(-x+r,-y+r,180),(x-r,-y+r,270)): out+=[(cx+r*math.cos(math.radians(a0+90*i/n)),cy+r*math.sin(math.radians(a0+90*i/n)),z) for i in range(n+1)]
        return out
    with g.use(METAL):
        rows=[[(0,0,.0)]*24,ring(.0,.0,.05) if 0 else [(p[0]*.95,p[1]*.95,0) for p in ring(0,0,.05)],ring(0,.02,.05),ring(.0,.085,.05),ring(.02,.1,.05),ring(.9,h-.05,.04),ring(1,h-.015,.04),[(p[0]*.92,p[1]*.92,h) for p in ring(1,h,.04)],[(0,0,h)]*24]
        g.skin(rows,lambda i,j:B if i in(1,2,3,6) else A,True)
        g.tube(curve([(-.1,0,h-.02),(-.115,0,h+.07),(-.08,0,h+.145),(0,0,h+.165),(.08,0,h+.145),(.115,0,h+.07),(.1,0,h-.02)],5),.03,B,14); [g.cyl((x,0,h-.005),(x,0,h+.025),.048,B,n=18,bev=.01) for x in(-.1,.1)]
    for s in(-1,1):
        P=[]
        for u,z in((-1,.13),(1,.13),(1,.42),(-1,.42)): k=z/h; y=b[1]+(t[1]-b[1])*(k*1.0) ; k2=max(0,(z-.1)/(h-.05-.1)*.88+.02); y=b[1]+(t[1]-b[1])*k2+.006; P.append((-s*u*.145,s*y,z))
        g.pic(P,SPOT['ton'])
@gag('safe')
def _(N):
    g=N('joint_scale_safe_drop'); A,B,C=hexc('7f86c9'),hexc('5e64a6'),hexc('b9bff0'); c=(-.015,-.005)
    with g.use(METAL):
        g.box((c[0],c[1],.435),(.74,.58,.79),A,.045); [g.box((c[0]+x*.33,c[1]+y*.25,.435),(.085,.085,.81),B,.03) for x in(1,-1) for y in(1,-1)]; [g.box((c[0]+x*.28,c[1]+y*.2,.02),(.12,.12,.05),INK,.015) for x in(1,-1) for y in(1,-1)]
        g.box((c[0],.29,.435),(.57,.045,.65),C,.02); g.box((c[0],.31,.435),(.50,.04,.58),A,.018)
        with g.at(T(-.02,.325,.53),RX(0)): g.lathe([(.115,0),(.12,.01),(.12,.028),(.1,.034),(.095,.034)],GOLD,36); g.lathe([(.095,.028),(.05,.03),(.045,.055),(0,.058)],bands((1,W),(9,INK)),36)
        [g.cyl(add((-.02,.355,.53),(.082*math.cos(t),0,.082*math.sin(t))),add((-.02,.36,.53),(.066*math.cos(t),0,.066*math.sin(t))),.0045,INK,n=5) for t in[math.pi*k/6 for k in range(12)]]
        g.cyl((-.02,.32,.27),(-.02,.385,.27),.03,STEEL,n=14,bev=.006); [g.cyl(add((-.02,.375,.27),(.0,0,0)),(-.02+.1*math.cos(t),.375,.27+.1*math.sin(t)),.013,STEEL,n=8) for t in(.52,2.62,4.71)]; [g.ball((-.02+.1*math.cos(t),.375,.27+.1*math.sin(t)),.021,RED,10,6) for t in(.52,2.62,4.71)]
        [g.cyl((-.30,.31,z-.06),(-.30,.31,z+.06),.024,GOLD,n=12,bev=.006) for z in(.2,.67)]; [g.ball((c[0]+x*.33,c[1]+y*.296,z),.018,C,8,5) for x in(1,-1) for y in(1,-1) for z in(.1,.77)]
@gag('piano')
def _(N):
    g=N('joint_scale_piano_drop'); A,B,C=hexc('9c3a22'),hexc('74230f'),hexc('b8492b'); up=RX(-90)
    out=[(-.66,-1.2)]+curve([(.82,-1.2),(.82,-.75),(.8,-.5),(.68,-.22),(.46,-.02),(.32,.2),(.12,.42),(-.16,.51),(-.42,.46),(-.6,.28),(-.66,.02)],5); lid=[(x*1.045+.0,y*1.03) for x,y in out]
    with g.use(GLOSS):
        with g.at(up): g.slab(out,-.05,.30,GOLD,A,.03,B); g.slab([(x*.94+.004,y*.94-.03) for x,y in out],.29,.308,hexc('e0a63a'),B,0)
        # strings
    with g.use(METAL):
        with g.at(up): [g.tube([(-.52+.1*k,-1.0,.315),(-.5+.092*k,[.3,.38,.4,.38,.3,.18,.02,-.12,-.22,-.36,-.5,-.6][k],.315)],.006,W,5) for k in range(12)]
    with g.use(GLOSS):
        with g.at(T(-.68,.31,0),RZ(27),T(.68,0,0)):
            with g.at(up): g.slab(lid,0,.045,C,B,.018)
        g.cyl((.62,.3,.25),(.36,.79,.25),.014,GOLD,n=8)
        g.box((.08,.05,1.36),(1.48,.16,.36),A,.03); [g.box((x,.17,1.36),(.09,.2,.36),A,.03) for x in(-.62,.78)]; g.box((.08,.23,1.19),(1.32,.26,.05),B,.015)
        g.box((.08,.43,1.12),(.6,.24,.03),C,.012); g.box((.08,.44,1.145),(.46,.2,.012),W,.0); [g.box((.08+x,.41+.03*k,1.153),(.17,.006,.004),INK,0) for x in(-.11,.11) for k in range(4)]
        for k in range(14): g.box((-.525+.0932*k,.148,1.365),(.087,.045,.30),hexc('fffdf5'),.012)
        for k in range(13):
            if k%7 not in(2,6): g.box((-.478+.0932*k,.18,1.31),(.052,.045,.19),INK,.012)
        for x,z in((-.52,1.05),(.66,1.05),(-.2,-.2)):
            with g.at(T(x,-.34,z)): g.lathe([(0,0),(.05,.0),(.06,.03),(.045,.05),(.055,.09),(.09,.2),(.1,.3)],bands((3,GOLD),(9,A)),18)
        [g.cyl((-.02+.1*k,-.24,1.0),(-.02+.1*k,-.24,1.14),.028,GOLD,n=10,bev=.01) for k in range(3)]; g.box((.08,-.14,1.0),(.34,.2,.05),B,.02)
@gag('ship')
def _(N):
    g=N('ship_base'); n=30; y0,y1=-11.88,9.9
    def wid(s,l):      # half as wide at this place from bow to stern, at this height
        b=min(1,(max(0,s)/.42))**.62; e=1 if s<.86 else math.sqrt(max(0,1-((s-.86)/.14)**2)); return 3.75*b*e*(.62+.38*l**.6)
    top=lambda s:5.9+3.4*max(0,1-s/.45)**2+.7*max(0,(s-.7)/.3)**2
    S=[(i/n)**1.25 for i in range(n+1)]; Z=[(0,-.1),(.08,.02),(.2,1.25),(.3,1.6),(.7,1),(.86,1),(.93,1),(1,1)]; L=[0,.06,.2,.24,.5,.8,.86,1.0]
    def row(l):
        P=[]
        for side in(1,-1):
            for s in(S if side>0 else S[-2:0:-1]): z=l*top(s); sh=.085*(1-l)*(1-s); P.append((side*wid(s,l) if l>.0 else side*wid(s,.02)*.5,y0+(y1-y0)*(s*(1-.085*(1-l))+.085*(1-l)),z))
        return P
    rows=[row(l) for l in L]
    with g.use(GLOSS):
        g.skin(rows,lambda i,j:[RED,RED,W,INK,INK,GOLD,INK][i],True); m=len(rows[-1]); Tp=rows[-1]; inn=[(p[0]*.93,p[1]*.985+.02,p[2]) for p in Tp]; dk=[(p[0],p[1],p[2]-.45) for p in inn]; g.skin([Tp,inn,dk],lambda i,j:GOLD if i==0 else W,True)
    with g.use(MATTE): h=len(S); [g.quad([dk[k],dk[k+1],dk[-(k+1)%m] if k+1<h else dk[k+1],dk[-k%m]],hexc('d9a566') if k%2 else hexc('c8935a')) for k in range(h-1)]
    with g.use(GLOSS):
        for s in(1,-1):
            for k in range(8): t=.24+.075*k; x=wid(t,.62); y=y0+(y1-y0)*(t*.968+.032); p=(s*x,y,.62*top(t)); g.ring(p,.34,.09,GOLD,20,8,up=(s,0,.12)); g.ball(p,(.1,.31,.31),hexc('9fe0ff'),16,8)
    g.shadow((0,0,.03),4.4,12.5)
    WN=hexc('27355c')
    g=N('ship_cabin')
    with g.use(GLOSS):
        g.box((0,.2,6.6),(4.9,13.6,2.7),W,.35); g.box((0,.2,8.05),(5.3,14.0,.22),hexc('f0c23a'),.1); g.box((0,.4,9.0),(3.9,11.6,1.9),W,.3); g.box((0,.4,10.0),(4.3,12.0,.2),hexc('f0c23a'),.09)
        for s in(1,-1): [g.box((s*2.44,-5.5+1.65*k,6.85),(.12,.85,.85),WN,.05) for k in range(8)]; [g.box((s*1.94,-4.3+1.7*k,9.05),(.12,.9,.8),WN,.05) for k in range(6)]; [(g.ball((s*2.75,-3.6+3.6*k,8.65),(.42,1.2,.4),hexc('ff8a1f'),16,10)) for k in range(3)]
    g=N('ship_cabin_top')
    with g.use(GLOSS): g.box((0,-4.6,10.75),(3.6,2.6,1.5),W,.25); g.box((0,-4.6,11.55),(4.1,3.0,.2),RED,.09); [g.box((x,-5.88,10.85),(.8,.12,.75),WN,.05) for x in(-1.05,0,1.05)]; [g.box((s*1.8,-4.6,10.85),(.12,1.5,.75),WN,.05) for s in(1,-1)]; g.cyl((0,-4.2,11.6),(0,-4.2,13.8),.08,GOLD,n=8); g.tri([(0,-4.2,13.7),(0,-2.9,13.3),(0,-4.2,12.9)],HOT)
    for n_,a,b in(('ship_smokestack1',(0,-1.5,9.6),(0,-.75,14.2)),('ship_smokestack2',(0,3.0,9.6),(0,3.7,13.4))):
        g=N(n_); l=dist(a,b)
        with g.at(aim(a,b)),g.use(GLOSS): g.lathe([(1.4,0),(1.3,.2),(1.25,l*.6),(1.31,l*.6),(1.31,l*.68),(1.25,l*.68),(1.24,l-.1),(1.34,l-.06),(1.34,l+.05),(1.1,l+.05),(1.0,l-.8),(0,l-.8)],bands((2,RED),(1,GOLD),(1,GOLD),(1,GOLD),(2,INK),(3,GOLD),(9,INK)),36)
    g=N('ship_out_rutter1')
    with g.use(GLOSS): g.box((0,9.0,1.6),(.26,1.5,3.6),DRED,.1); [g.ball((.62*math.cos(t),8.05,.9+.62*math.sin(t)),(.2+.42*abs(math.cos(t)),.07,.2+.42*abs(math.sin(t))),GOLD,14,8) for t in(0,1.571,3.142,4.712)]; g.ball((0,8.05,.9),.2,GOLD,12,8)
