import os,sys; exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'postkit.py')).read())
W=sys.argv[2].split(',')
if 'booth' in W:      # Lowden Clear, loud and clear: a round bandstand with horns all over it and a cream pie for a hat
    m=Mesh(); q=random.Random(1); R=7.2; PW=hexc('fff3d8'); RD=hexc('e2443f'); BL=hexc('3f86d8')
    m.lathe([(R+2.2,0),(R+2.3,.35),(R+2.0,.6),(R+1.1,.62),(R+1.15,1.0),(R+.9,1.2),(0,1.2)],lambda i,j:[RD,RD,mul(RD,1.1),BL,mul(BL,1.1),WOOD][i],40)
    for j in range(32):    # the round counter, striped, fat in the middle
        a0,a1=[math.radians(-128+256*(j+e)/32) for e in(0,1)]; c=RD if j%2 else PW
        pr=[(R-.3,1.2),(R+.35,1.6),(R+.5,2.1),(R+.1,2.7)]
        for (r0,y0),(r1,y1) in zip(pr,pr[1:]): m.poly([(r0*math.sin(a0),y0,r0*math.cos(a0)),(r0*math.sin(a1),y0,r0*math.cos(a1)),(r1*math.sin(a1),y1,r1*math.cos(a1)),(r1*math.sin(a0),y1,r1*math.cos(a0))],c)
        m.poly([((R-.6)*math.sin(a1),1.2,(R-.6)*math.cos(a1)),((R-.6)*math.sin(a0),1.2,(R-.6)*math.cos(a0)),((R-.6)*math.sin(a0),2.7,(R-.6)*math.cos(a0)),((R-.6)*math.sin(a1),2.7,(R-.6)*math.cos(a1))],WOOD,'planks')
    m.lathe([(R-1.3,2.7),(R+.9,2.7),(R+1.1,2.95),(R+.9,3.2),(R-1.3,3.2),(R-1.3,2.7)],WOOD,40,mat='planks',arc=(-128,128)); m.ring((0,2.95,0),R+1.0,.2,GOLD,44,6,'y',(-128,128)); m.ring((0,1.25,0),R+.5,.22,GOLD,44,6,'y',(-128,128))
    for a in(-128,-56,56,128,180):    # barley sugar posts
        t=math.radians(a); x,z=(R-.1)*math.sin(t),(R-.1)*math.cos(t); n=22
        with m.at(T(x,0,z)): m.lathe([(.5+.07*math.sin(i*1.1),1.2+10*i/30) for i in range(31)],lambda i,j:RD if (j+i)%12<6 else PW,12)
        m.ball((x,1.6,z),.62,GOLD,10,7); m.ball((x,11.0,z),.62,GOLD,10,7)
    n=16      # the tent roof: every panel sags, and it ends in scallops
    pr=[(0,17.2),(1.6,16.2),(3.6,14.4),(6.2,12.7),(9.1,11.7)]
    for j in range(n):
        c=BL if j%2 else PW; K=6
        def p(i,k,j=j): a=2*math.pi*(j+k/K)/n; r,y=pr[i]; d=math.sin(math.pi*k/K); return (r*(1-.03*d)*math.sin(a),y-(.55*d*(i/4)),r*(1-.03*d)*math.cos(a))
        for i in range(4):
            for k in range(K): Q=[p(i+1,k),p(i+1,k+1),p(i,k+1),p(i,k)]; Q=Q if i else Q[:3]; m.poly(Q,c,'canvas'); m.poly(Q[::-1],mul(c,.72),'canvas')
        for k in range(K): A,B=p(4,k),p(4,k+1); f=lambda k:1.1+.9*math.sin(math.pi*k/K); Q=[(A[0]*1.01,A[1]-f(k),A[2]*1.01),(B[0]*1.01,B[1]-f(k+1),B[2]*1.01),B,A]; m.poly(Q,c); m.poly(Q[::-1],mul(c,.7)); m.tube([Q[0],Q[1]],.09,GOLD,5)
        t=2*math.pi*j/n; tassel(m,9.2*math.sin(t),10.7,9.2*math.cos(t),RD)
    m.ring((0,11.75,0),9.1,.24,GOLD,48,6)
    # the pie on top, cream running down
    m.lathe([(0,16.4),(2.3,16.4),(3.0,17.7)],hexc('cfd5dc'),22,ribs=11,rib=.05); m.lathe([(3.0,17.6),(3.25,17.95),(2.8,18.3)],TAN,22,ribs=11,rib=.08); m.lathe([(2.9,18.1),(2.6,18.9),(1.9,19.5),(1.7,19.7),(1.1,20.4),(.5,20.9),(0,21.2)],CREAM,22,ribs=7,rib=.16); m.ball((0,21.6,0),.75,RED,12,8); m.tube([(0,22.2,0),(.2,22.8,0),(.7,23.1,0)],.09,hexc('5a9a40'),5)
    for i in range(7): a=.45+i*.9; m.ball((3.0*math.sin(a),17.7-.25*(i%3),3.0*math.cos(a)),(.4,.75,.4),CREAM,8,6)
    # horns: two giants on the roof edge, small ones in bunches
    for s in(-1,1):
        horn(m,T(s*6.9,12.9,2.6)@RY(s*44)@RX(-16),4.2); m.cyl((s*7.0,12.0,2.6),(s*7.1,12.9,3.0),.25,BRASS,n=7); horn(m,T(s*8.0,12.6,-3)@RY(s*78)@RX(-10),3.2)
    with m.at(T(0,14.0,7.4)@RX(-8)):     # the sign is a ribbon
        o=lambda x:.45*math.sin(x*.42); k=14; wd=12.6
        for i in range(k): x0,x1=-wd/2+wd*i/k,-wd/2+wd*(i+1)/k; Q=[(x0,-1.35+o(x0),.02*x0*x0*-1),(x1,-1.35+o(x1),-.02*x1*x1),(x1,1.35+o(x1),-.02*x1*x1),(x0,1.35+o(x0),-.02*x0*x0)]; m.poly(Q,RD); m.poly(Q[::-1],mul(RD,.7)); [m.tube([(x0,s*1.3+o(x0),-.02*x0*x0+.05),(x1,s*1.3+o(x1),-.02*x1*x1+.05)],.13,GOLD,5) for s in(-1,1)]
        for s in(-1,1): x=s*wd/2; z=-.02*x*x-.5; Q=[(x-s*1.2,-1.9,z),(x+s*2.6,-1.6,z-.5),(x+s*1.5,-.4,z-.4),(x+s*2.6,.9,z-.5),(x-s*1.2,.7,z)]; m.poly(Q if s>0 else Q[::-1],mul(RD,.78)); m.poly(Q[::-1] if s>0 else Q,mul(RD,.6))
    # inside: the wall of maps, and what is on the counter
    for a in range(-1,2):
        with m.at(RY(180+a*38)): m.box((0,6.6,R-.8),(4.7,6.8,.3),hexc('3c6fb5'),'planks',vert=True)
        with m.at(RY(180+a*38)@T(0,7.1,R-1.05)@RY(180)): mapboard(m,0,0,0,3.7,3.2)
    m.box((0,1.55,2.8),(5.4,.8,4.4),mul(WOOD,1.05),'planks'); m.box((0,1.99,2.8),(5,.1,4),RD)       # what he stands on
    def on(a,r=R-.1): t=math.radians(a); return T(r*math.sin(t),3.2,r*math.cos(t))@RY(a)
    with m.at(on(-34)@S(.95)): radio(m,0,0,0); horn(m,T(-.4,2.3,-.2)@RX(-25),1.6)
    with m.at(on(16)): m.lathe([(.7,0),(.6,.25),(.14,.35),(.12,2.0)],BRASS,12); m.ball((0,2.5,0),(.62,.72,.42),STEEL,12,8); [m.box((0,2.2+.2*i,.4),(.9,.07,.08),INK) for i in range(4)]; m.ring((0,2.5,0),.8,.1,BRASS,16,5,'z')   # microphone
    with m.at(on(42)): pie(m,0,0,0,.95); 
    with m.at(on(62)): pie(m,0,0,0,.8,ROSE)
    with m.at(on(-60)): [m.box((.05*i,.12+.2*i,0),(1.8-.1*i,.18,1.3),PATCH[i]) for i in range(5)]; m.ball((0,1.35,0),.32,GOLD,8,6); m.cyl((0,1.1,0),(0,1.2,0),.6,BRASS,n=12)
    with m.at(T(0,2.0,R+.6)@RX(-4)): emblem(m,(0,0,0),1.0)
    [lantern(m,s*3.4,8.3,3.2,.95,2.6) for s in(-1,1)]; bulbs(m,(-5.9,10.6,4.2),(5.9,10.6,4.2),11,.9,[hexc('ffe98f'),hexc('ff9b8f'),hexc('9fdcff')])
    crate(m,10.6,0,3.2,2.9,18); crate(m,10.3,2.9,3.0,2.0,-15); horn(m,T(10.2,5.6,2.6)@RY(20)@RX(-20),2.0); 
    save('booth',m)
if 'sellbot' in W:     # No sale! A fat old camper van that ran into the pit, its side folded up into a patchwork porch
    m=Mesh(); q=random.Random(2); V=hexc('f2a03a'); V2=hexc('fff0cf'); 
    with m.at(T(0,1.2,-5)@RZ(-3.5)):
        def ring_(x,s,y0=0): return [(x,1.0+s*(5.6+6.0*math.sin(a)*(1 if math.sin(a)>0 else .8)),s*4.9*math.copysign(abs(math.cos(a))**.55,math.cos(a))) for a in [2*math.pi*k/24 for k in range(24)]]
        X=[(-15.2,.35),(-14.9,.72),(-13.6,.93),(-11,1.0),(-7,1.03),(0,1.05),(7,1.03),(9.5,.98),(11.6,.86),(13.6,.66),(15.4,.6),(16.2,.42)]
        for (x0,s0),(x1,s1) in zip(X,X[1:]):
            A,B=ring_(x0,s0),ring_(x1,s1)
            for k in range(24):
                a=2*math.pi*(k+.5)/24; c=V if math.sin(a)<.12 else V2; 
                if -11<=x0 and x1<=7 and k in(23,0,1,2,3): continue          # the side is open here
                Q=[A[k],A[(k+1)%24],B[(k+1)%24],B[k]]; m.poly(Q[::-1],mul(c,.95+.05*(k%2))); m.poly(Q,mul(hexc('d99a55'),.9),'planks')
        for x,s in((X[0],1),(X[-1],-1)): P=ring_(*x); m.poly(P if s>0 else P[::-1],V)
        m.box((0,2.0,0),(26,.5,8.6),WOOD,'planks'); m.tube([(-14.8,6.4,3.6),(-11,7,5.1),(-11,6.6,5.1)],.22,STEEL,6)
        # the face: headlamps, a bent bumper and a grinning grille
        for s in(-1,1): m.ball((15.6,5.2,s*2.5),(.9,1.25,1.25),STEEL,14,9); m.ball((16.2,5.2,s*2.5),(.55,.98,.98),hexc('fff0a8'),14,8); m.ball((16.66,5.0,s*2.3),(.16,.42,.42),INK,10,6); m.tube([(15.2,6.9,s*1.2),(15.8,7.1,s*2.6),(15.2,6.6,s*3.8)],.28,mul(V,.7),6)
        m.tube([(15.0,2.2,-4.6),(16.9,1.8,-2.6),(17.2,2.4,0),(16.9,1.6,2.6),(15.0,2.4,4.8)],.5,STEEL,8); [m.tube([(16.3,3.9-.12*abs(k),k*.5),(16.5,3.0,k*.5)],.13,STEEL,5) for k in range(-3,4)]
        for z in(-1,1): m.ball((12.7,8.2,z*2.2),(.9,1.7,1.7),hexc('9fdcf0'),12,8)
        for x in(-12.7,9.9):     # round windows with curtains
            m.ball((x,7.4,4.35),(1.5,1.5,.5),hexc('ffe9a0'),14,7); m.ring((x,7.4,4.75),1.5,.26,STEEL,18,6,'z'); [soft(m,(x+s*.8,7.5,4.85),(.8,2.4,.25),PATCH[0],e=.6,n=10,k=6) for s in(-1,1)]
        for x,w in((-9.6,2.5),(11.2,2.5)): m.ring((x,1.0,4.3),1.75,.95,hexc('3a3d47'),20,8,'z'); m.ball((x,1.0,4.6),(1.2,1.2,.55),hexc('d8dde2'),12,7); m.ball((x,1.0,5.2),.4,RED,8,5); m.ring((x,1.2,4.6),2.9,.35,mul(V,.72),18,6,'z',(-90,90))
        # roof: a rack of junk, and a stovepipe
        m.box((-2,12.7,0),(15,.3,5.4),IRON); [m.cyl((x,12.0,z),(x,13.7,z),.14,STEEL,n=5) for x in(-9,-4,1,5.2) for z in(-2.6,2.6)]; [m.tube([(-9.2,13.7,z),(5.4,13.7,z)],.14,STEEL,5) for z in(-2.6,2.6)]
        case(m,-6.6,12.8,0,TEAL,4.4,2.6,3,8); case(m,-6.2,15.4,.2,RUST,3.2,2.0,2.4,-14); [m.ring((-1.9,13.5+1.2*i,0),1.5,.68,hexc('3a3d47'),18,8) for i in range(2)]; 
        with m.at(T(2.6,14.4,0)@RZ(14)): soft(m,(0,0,0),(3.8,2.2,2.6),hexc('8fd0c0'),e=.4); m.ring((-.8,0,1.3),.7,.14,STEEL,12,5,'z'); m.ring((.8,0,1.3),.7,.14,STEEL,12,5,'z')
        m.tube([(8.6,11.6,-1),(8.6,15.4,-1),(9.3,16.2,-1),(9.3,17.6,-1)],.5,IRON,9); m.lathe and m.cyl((9.3,17.8,-1),(9.3,18.4,-1),1.1,IRON,r2=.2,n=12); [m.ring((8.6,y,-1),.52,.12,RUST,10,5) for y in(12.6,14.6)]
        [m.ball((x,y,z),(r,r*.8,.16),RUST,9,5) for x,y,z,r in((-14,4.2,3.6,.8),(8.6,4.0,5.0,.7),(12.4,3.6,4.25,.6))]; 
        with m.at(T(12.9,5.7,3.95)@RY(16)): soft(m,(0,0,0),(2.6,2.2,.3),PATCH[2],e=.3,n=12,k=6); [m.cyl((s*1.1,t*.9,.15),(s*1.1,t*.9,.28),.16,STEEL,n=6) for s in(-1,1) for t in(-1,1)]
    f=lambda u,v:((u-.5)*18.4-3.0,11.5-2.6*v**1.3-1.1*math.sin(math.pi*u)*v-.3*math.sin(u*9+v*5),-1.0+9.6*v)
    quilt(m,f,8,4); E=[f(i/18,1) for i in range(19)]
    for i in range(9): a,b=E[2*i],E[2*i+2]; c=PATCH[i%6]; n=5; [m.poly([(a[0]+(b[0]-a[0])*k/n,a[1]+(b[1]-a[1])*k/n-1.5*math.sin(math.pi*k/n),a[2]),(a[0]+(b[0]-a[0])*(k+1)/n,a[1]+(b[1]-a[1])*(k+1)/n-1.5*math.sin(math.pi*(k+1)/n),a[2]),(a[0]+(b[0]-a[0])*(k+1)/n,a[1]+(b[1]-a[1])*(k+1)/n,a[2]),(a[0]+(b[0]-a[0])*k/n,a[1]+(b[1]-a[1])*k/n,a[2])][::1 if s else -1],c if s else mul(c,.7)) for k in range(n) for s in(0,1)]
    m.tube(E,.16,CREAM,6)
    for x,yy in((-12.1,8.6),(6.1,8.6)): m.tube([(x-.5,0,8.9),(x+.25,yy*.5,8.8),(x,yy+.5,8.6)],[.42,.36,.3],BARK,8,) ; m.ball((x,yy+.8,8.6),.5,GOLD,9,6); m.ring((x+.2,3.2,8.85),.42,.14,RED,10,5)
    m.lathe([(8.6,0),(8.4,.16),(0,.2)],lambda i,j:[PATCH[0],PATCH[1] if False else hexc('c8584a')][i],28) if False else None
    for r,c in((7.6,hexc('c8504a')),(6.1,hexc('f0c060')),(4.6,hexc('4f9fc0')),(3.0,CREAM)): m.lathe([(r,.04+.03*(8-r)),(0,.05+.03*(8-r))],c,26,sq=(1.25,.62)) if False else [None]
    with m.at(T(-1.6,0,5.4)@S(1.3,1,.62)): [m.cyl((0,.02+.05*i,0),(0,.07+.05*i,0),r,c,n=30) for i,(r,c) in enumerate(((7.2,hexc('c8504a')),(5.9,hexc('f0c060')),(4.5,hexc('4f9fc0')),(3.0,CREAM)))]   # rag rug
    for x,z,n,c in((-10.6,5.2,2,PATCH[2]),(7.6,5.4,2,PATCH[0])): [m.ring((x,.7+i*1.3,z),1.35,.7,hexc('3a3d47'),18,8) for i in range(n)]; soft(m,(x,2.75,z),(3,.8,3),c,e=.7)
    # the pot belly stove, and the counter in the van
    with m.at(T(11.8,0,4.4)): [m.cyl((1.0*math.sin(a),0,1.0*math.cos(a)),(.7*math.sin(a),1.2,.7*math.cos(a)),.2,INK,n=6) for a in(.8,2.3,3.9,5.4)]; m.lathe([(.7,1.0),(1.5,1.6),(1.75,2.7),(1.35,3.9),(.95,4.2),(1.5,4.4),(1.5,4.7),(0,4.75)],hexc('565b68'),16); m.ball((-.2,2.7,1.55),(.75,.75,.3),hexc('ffb03a'),12,6); m.ring((-.2,2.7,1.72),.78,.16,INK,14,5,'z'); m.lathe([(1.0,4.8),(1.15,5.2),(1.1,6.2),(1.2,6.3)],PATCH[0],14); m.ball((0,6.35,0),(1.1,.35,1.1),hexc('f4d58a'),12,5); LAMPS.append(((11.6,2.7,6.6),.7)); smoke(m,.2,7.4,0,q,3,.55)
    m.box((-1.6,4.5,-2.2),(13,.5,2.6),WOOD,'planks'); m.box((-1.6,3.5,-1.4),(12.6,1.8,.4),mul(V,.9),'planks',vert=True)
    with m.at(T(-5.4,4.75,-2)): radio(m,0,0,0,.95)
    pie(m,-2.4,4.75,-2,.95); pie(m,-.6,4.75,-1.8,.8,ROSE); mapboard(m,-.6,8.0,-6.4,6,3.6); [m.lathe([(0,0)],WHITE,3) for _ in()]; case(m,2.6,4.75,-2.2,hexc('8a5fb0'),2.6,1.7,1.4,10)
    [lantern(m,x,6.6,4.6,1.05,2.2) for x in(-7.2,4.4)]; bulbs(m,(-12.0,8.9,8.8),(6.1,8.9,8.8),11,1.7,[hexc('ffe98f'),hexc('ff9b8f'),hexc('9fdcff'),hexc('b6f09a')],1.1)
    # the giant price tag, struck out
    with m.at(T(-17.0,0,7.6)@RY(14)@RZ(5)@S(.86)):
        m.cyl((0,0,-.5),(0,10,-.5),.38,BARK,n=8); 
        with m.at(T(0,8.0,0)@RZ(-12)): o=[(-5.4,0),(-3.6,-2.5),(5,-2.5),(5.3,-2.1),(5.3,2.1),(5,2.5),(-3.6,2.5)]; m.slab([(x*1.05,y*1.1) for x,y in o],-.3,0,mul(RED,.8),mul(RED,.6)); m.slab(o,-.1,.22,CREAM,TAN); m.ring((-3.9,0,.3),.55,.17,BRASS,14,6,'z'); m.tube([(-3.9,0,.3),(-5.2,1.6,.5),(-4.6,3.6,.2),(-1,3.3,-.6),(0,2.2,-.7)],.12,BR if False else hexc('b98a57'),5)
    for i in range(14): x=q.choice([q.uniform(-19,-14),q.uniform(15,20)]); z=q.uniform(-8,8); r=q.uniform(.5,1.3); m.ball((x,r*.4,z),(r,r*.7,r*.9),hexc('6f6a72'),7,5)
    [flower(m,x,z,1.5,c) for x,z,c in((-14.0,9.6,PATCH[1]),(-20.6,8.4,ROSE),(16.6,4.6,PATCH[5]))]; [grasses(m,x,z,q) for x,z in((-15,8.8),(16.2,5.4),(-13.6,-1))]
    with m.at(T(-12.6,0,-10.4)): flag(m,0,0,0,21,BLUE,-1)
    save('sellbot',m)
if 'ramp' in W:
    m=Mesh(); q=random.Random(5); L=28.0; D=19.9; n=26; ang=math.degrees(math.atan2(D,L))
    for i in range(n):
        f=(i+.5)/n
        with m.at(T(q.uniform(-.2,.2),-D*f,L*f)@RX(ang)@RY(q.uniform(-2,2))): rbox(m,(0,-.05,0),(7.4+q.uniform(-.7,.7),.5,1.36),mul([WOOD,WOOD,TAN,hexc('b5764a')][q.randrange(4)],q.uniform(.86,1.1)),e=.2,n=12,k=6)
    for k in(-1,1):
        m.tube([(k*2.6,-.5,0),(k*2.6,-D-.3,L)],.35,BARK,7); P=[]
        for i in range(8): f=i/7; y=-D*f; z=L*f; h=3.4+q.uniform(-.3,.5); x=k*3.7; m.tube([(x+k*.2,max(y-8,-D-.4),z),(x,y,z),(x+k*q.uniform(-.2,.5),y+h,z)],[.42,.36,.28],BARK if i%2 else hexc('a9794c'),8); m.ball((x+k*.2,y+h+.2,z),.42,PATCH[i%6],9,6); P.append((x+k*.2,y+h-.6,z))
        for a,b in zip(P,P[1:]): m.tube([tuple(a[j]+(b[j]-a[j])*t-(1.0*math.sin(math.pi*t) if j==1 else 0) for j in range(3)) for t in(0,.2,.4,.6,.8,1)],.16,ROPE,6)
        lantern(m,k*4.6,2.0,.4,.9,.8); m.tube([(k*3.9,3.6,0),(k*4.6,3.9,.4)],.14,BARK,5)
    f=lambda x,z,h=0:(x,-D*z/L+.32+h,z)
    SOLID.append([f(-3.8,L),f(3.8,L),f(3.8,0),f(-3.8,0)]); SOLID.append([(-3.8,.32,0),(3.8,.32,0),(3.8,.2,-1.5),(-3.8,.2,-1.5)])      # one smooth slope under all the planks, and a rail each side
    for k in(-1,1): R_=[f(k*3.7,0,-1),f(k*3.7,L,-1),f(k*3.7,L,4),f(k*3.7,0,4)]; SOLID.extend([R_,R_[::-1]])
    save('ramp',m)
