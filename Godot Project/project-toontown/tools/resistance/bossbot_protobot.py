import os,sys; exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'postkit.py')).read())
W=sys.argv[2].split(',')
if 'bossbot' in W:       # an undercover caddy's den: a round burrow in a sand trap, a golf ball for a lookout, a putter for a periscope
    m=Mesh(); q=random.Random(6); SAND=hexc('f4d083'); GR=hexc('7fc653'); CN=hexc('e9d3a4')
    ed=lambda a:1+.08*math.sin(3*a+.9)+.05*math.sin(5*a+2)
    n=72; pr=[(27.5,-.1),(27.2,.9),(26,1.3),(25.2,.9),(23.5,.8),(20.5,1.5),(18,3.2),(16,5.8),(14,8.6),(11.4,11.2),(8,13.0),(4,13.9),(0,14.2)]
    def P(i,j):
        a=2*math.pi*j/n-math.pi; r,h=pr[i]; f=max(0,1-abs(a)/.95); k=ed(a); r_=r*k
        if 5<=i<=9: h*=1+.10*math.sin(4*a+1); h+=.13*math.sin(r*2.6+3*a)
        return (r_*math.sin(a),h,r_*math.cos(a)*.86-6.5)
    for i in range(len(pr)-1):
        for j in range(n):
            a=abs(2*math.pi*(j+.5)/n-math.pi)
            if a<.40 and i<9 : continue
            Q=[P(i,j),P(i,j+1),P(i+1,j+1),P(i+1,j)]; c=mul(GR,[.8,1.0,1.06][i]) if i<3 else mul(SAND,.9+.02*i+.045*(i%2)); m.poly(Q if i<len(pr)-2 else Q[:3],c)
    # the round front: a ring of fat blocks round a barrel of boards
    YC,RI=5.0,6.0
    for s in(-1,1):
        J=(n//2)+s*5; R_=[P(i,J if s<0 else J) for i in range(10)]
        for u,v in zip(R_,R_[1:]):
            if abs(v[0])<RI+.4: continue
            Q=[(u[0],-.1,u[2]),(v[0],-.1,v[2]),v,u]; m.poly(Q,mul(SAND,.78)); m.poly(Q[::-1],mul(SAND,.78))
        for i in range(8):        # a palisade of golf tees holds the sand back
            t=i/7; p=[R_[0][k]+(R_[8][k]-R_[0][k])*t for k in range(3)]; h=[r for r in R_ if r[2]<=p[2]+1.6]; h=(h[0][1] if h else 9)+1.0; c=[RED,WHITE,PATCH[1],PATCH[2]][i%4]; x=p[0]-s*.2
            if abs(x)<RI+1.5: continue
            m.lathe and m.cyl((x,-.2,p[2]),(x,h,p[2]),.42,c,r2=.5,n=9); m.cyl((x,h,p[2]),(x,h+.7,p[2]),.5,c,r2=.95,n=12); m.ball((x,h+.95,p[2]),(.78,.5,.78),mul(c,.86),10,5)
    for i in range(15):
        a=math.radians(-28+236*(i+.5)/15); 
        with m.at(T((RI+1.2)*math.cos(a),YC+(RI+1.2)*math.sin(a),7.2)@RZ(math.degrees(a)-90)@RZ(q.uniform(-2,2))): soft(m,(0,0,0),(2.7,2.5,3.2),mul(CN,q.uniform(.84,1.08)),e=.4,n=14,k=8)
    for i in range(24):       # the outside of the barrel, so no gap shows where the sand stops
        u,v=[((RI+.6)*math.cos(math.radians(-60+300*(i+e)/24)),max(.05,YC+(RI+.6)*math.sin(math.radians(-60+300*(i+e)/24)))) for e in(0,1)]
        m.poly([(u[0],u[1],8),(u[0],u[1],-12.4),(v[0],v[1],-12.4),(v[0],v[1],8)],mul(SAND,.88))
    N2=20
    for i in range(N2):
        a,b=[math.radians(-60+300*(i+e)/N2) for e in(0,1)]; p=lambda a:(RI*math.cos(a),max(.05,YC+RI*math.sin(a))); u,v=p(a),p(b)
        for k in range(5): z0,z1=7.6-4*k,7.6-4*(k+1); m.poly([(u[0],u[1],z0),(u[0],u[1],z1),(v[0],v[1],z1),(v[0],v[1],z0)][::-1],mul(WOOD,.86+.2*((i+k)%2)*.6),'planks')
    m.poly([(p_[0],p_[1],-12.3) for p_ in [(RI*math.cos(math.radians(-60+300*i/N2)),max(.05,YC+RI*math.sin(math.radians(-60+300*i/N2)))) for i in range(N2+1)]],hexc('b98455'),'planks'); m.box((0,.1,-1.4),(9,.2,22),WOOD,'planks')
    [m.ring((0,YC,z),RI-.05,.32,BARK,26,6,'z',(-145,145)) for z in(3,-4)]
    for i in range(7): rbox(m,(q.uniform(-.3,.3),.12,10+i*1.7),(8.6-.5*i+q.uniform(-.5,.5),.4,1.45),mul(TAN,q.uniform(.85,1.08)),e=.25,n=12)
    # round door, rolled to one side
    with m.at(T(-11.2,5.6,10.8)@RY(20)@RZ(18)): m.cyl((0,0,-.4),(0,0,.2),5.2,mul(hexc('3f8f4f'),1),n=30); [rbox(m,(-4+1.6*i,0,.3),(1.56,2*math.sqrt(26-(-4+1.6*i)**2)-.6,.4),mul(hexc('4fa85c'),q.uniform(.88,1.1)),e=.2,n=10,k=5) for i in range(6)]; m.ring((0,0,.25),5.1,.42,BRASS,30,7,'z'); rbox(m,(0,2.2,.6),(8.6,.8,.3),BRASS,'plain',.3); rbox(m,(0,-2.2,.6),(8.6,.8,.3),BRASS,'plain',.3); emblem(m,(0,0,.65),1.7)
    # the lookout: a giant golf ball sunk in the top, with a window in it
    c0=(0,16.2,-6.5); m.ball(c0,5.6,hexc('fbfbf4'),30,20)
    for i in range(9):
        b=-.1+i*.19; k=max(1,int(26*math.cos(b)))
        for j in range(k): a=2*math.pi*(j+.5*(i%2))/k; d=(math.cos(b)*math.sin(a),math.sin(b),math.cos(b)*math.cos(a)); 
        for j in range(k):
            a=2*math.pi*(j+.5*(i%2))/k; d=(math.cos(b)*math.sin(a),math.sin(b),math.cos(b)*math.cos(a))
            if d[2]>.82 and abs(d[1]-.33)<.42: continue
            m.cyl(add(c0,sc(d,5.5)),add(c0,sc(d,5.63)),.46,hexc('dcdfe0'),n=9)
    with m.at(T(0,18.0,-6.5)@RX(-19)@T(0,0,5.35)): m.ball((0,0,0),(2.0,1.6,.35),hexc('ffe793'),18,7); m.ring((0,0,.18),1.0,.001,INK,3,3) if False else None; [m.tube([(2.0*math.sin(6.283*i/20)*1.05,1.6*math.cos(6.283*i/20)*1.05,.2) for i in range(21)],.28,BRASS,6)]; m.box((0,0,.42),(.22,3.1,.16),BRASS); LAMPS.append(((0,18.6,1.4),.5)); [m.ball((s*.72,-.2,.4),(.42,.62,.14),INK,9,6) for s in(-1,1)]; [m.ball((s*.72+.12,.05,.55),(.14,.2,.08),WHITE,6,4) for s in(-1,1)]      # somebody looks out
    m.tube([(3.4,20,-7),(3.6,25.4,-7),(3.6,26.6,-6.4)],.42,STEEL,9); soft(m,(3.6,27.0,-5.2),(1.7,1.7,3.6),hexc('5b6472'),e=.4); m.ball((3.6,27.0,-3.4),(.62,.62,.2),hexc('9fdcf0'),10,5); m.ring((3.6,23,-7),.46,.14,RED,10,5)
    # the flag, the bag, crossed clubs over the way in
    m.tube([(-6.4,12,-9),(-6.6,27.5,-9)],.24,WHITE,7); [m.poly([(-6.6,27.2,-9),(-6.6,22.6,-9),(-13.4,25.6,-8.6)][::d],mul(RED,1 if d<0 else .8)) for d in(1,-1)]; m.star((-8.6,25.0),1.1,-8.5,GOLD); m.ball((-6.6,27.8,-9),.45,GOLD,8,6)
    for s in(-1,1):
        with m.at(T(0,13.4,8.5)@RZ(s*52)): m.cyl((0,-6.6,0),(0,4.6,0),.24,STEEL,n=7); m.cyl((0,3,0),(0,6.4,0),.36,INK,n=8); [m.ring((0,3.3+.5*i,0),.37,.07,GOLD,8,4) for i in range(6)]; soft(m,(s*1.0,-6.6,.1),(2.8,1.3,1.1),[RED,BLUE][s>0],e=.6)
    emblem(m,(0,13.4,8.9),1.95)
    with m.at(T(10.8,0,11.4)@RZ(-9)@S(1.15)): m.lathe([(1.5,0),(1.75,.4),(1.6,2.6),(1.75,5.0),(1.9,5.4)],hexc('c0392b'),16); m.cyl((0,5.0,0),(0,5.3,0),1.6,INK,n=16); [m.ring((0,y,0),r,.2,CREAM,18,6) for y,r in((.6,1.75),(5.3,1.85),(3.0,1.65))]; soft(m,(0,1.9,1.6),(2.2,2.0,.8),mul(hexc('c0392b'),1.15),e=.45); m.star((0,1.9),.7,2.0,GOLD); m.tube([(1.7,4.6,0),(2.8,3.4,0),(1.7,1.2,0)],.2,CREAM,6); [(m.cyl((-.9+.45*i,5,-.4+.5*(i%2)),(-1.3+.7*i,8.4+.8*(i%3),-.3),.13,STEEL,n=6),soft(m,(-1.3+.7*i+.4,8.7+.8*(i%3),-.3),(1.7,1.1,.9),PATCH[i],e=.7,n=12,k=7),m.ball((-1.3+.7*i+.3,9.3+.8*(i%3),-.3),.3,CREAM,7,5)) for i in range(5)]
    for i in range(20): a=q.choice([-1,1])*q.uniform(.55,1.7); r=q.uniform(18.5,24); h=1.0+max(0,(20.5-r))*.9; m.ball((r*ed(a)*math.sin(a),h+.3,r*ed(a)*math.cos(a)*.86-6.5),.5,WHITE,9,6)      # she never hits the green
    with m.at(T(18.4,.8,7.4)@RZ(5)): m.tube([(0,0,0),(-.1,2,0),(.1,5.4,0)],.3,BARK,7); woods.board(m,(0,5.4,.3),8.4,2.8,hexc('4f8f3f'))
    with m.at(T(-17.5,1.2,3.6)@RY(30)@RZ(-14)): m.cyl((0,0,0),(0,5.2,0),.2,BARK,n=6); rbox(m,(0,5.4,0),(4.6,.7,.7),BARK,e=.3,n=10); [m.cyl((-2+.5*i,5.1,0),(-2+.5*i,4.0,0),.12,BARK,n=5) for i in range(9)]      # rake
    mapboard(m,-1.4,6.0,-11.8,5.4,3.8); rbox(m,(2.4,2.9,-8.4),(4.6,.6,3),WOOD); [m.cyl((2.4+s*1.6,.1,-8.4),(2.4+s*1.6,2.7,-8.4),.5,BARK,n=9) for s in(-1,1)]; pie(m,1.4,3.2,-8.4,.9); [m.ball((3.0+.65*i,3.55,-8.2+.4*(i%2)),.34,WHITE,8,6) for i in range(3)]; case(m,-3.2,.2,-8.8,hexc('4f7fc4'),3,2,1.6,20)
    [lantern(m,x,7.0,z,1.0,1.8) for x,z in((-2.6,3),(2.6,-2.6))]; [lantern(m,s*8.9,8.6,9.4,1.05,.8) for s in(-1,1)]
    [grasses(m,27*ed(a)*math.sin(a),27*ed(a)*math.cos(a)*.86-6.5,q,7,1.5) for a in(-2.6,-2,-1.4,-.8,-.55,.6,.9,1.5,2.1,2.8)]; [flower(m,27.4*ed(a)*math.sin(a),27.4*ed(a)*math.cos(a)*.86-6.5,1.9,c) for a,c in((-.7,PATCH[1]),(-.76,ROSE),(.72,PATCH[5]),(1.2,PATCH[1]))]
    save('bossbot',m)
if 'protobot' in W:       # the crate that everything sent back ends up in: it bulges, it leaks and something has sprung out of the top
    m=Mesh(); q=random.Random(7); CW=hexc('e0ab66'); FR=hexc('a8703a'); X,H,Z=12.0,17.0,10.0
    plankw=lambda a,b,y0,y1,k:[None]
    def rows(a,b,y0,y1,k):
        L=math.hypot(b[0]-a[0],b[1]-a[1]); t=math.degrees(math.atan2(-(b[1]-a[1]),b[0]-a[0]))
        for i in range(k):
            h=(y1-y0)/k
            with m.at(T((a[0]+b[0])/2,y0+h*(i+.5),(a[1]+b[1])/2)@RY(t)@RZ(q.uniform(-.7,.7))): rbox(m,(0,0,q.uniform(-.08,.08)),(L*q.uniform(1,1.02),h*1.0,.7),mul(CW,q.uniform(.84,1.08)),e=.18,n=14,k=6)
    rows((-X,-Z),(X,-Z),.3,H,7); rows((-X,Z),(-X,-Z),.3,H,7); rows((X,-Z),(X,Z),.3,H,7); rows((-X,Z),(-6.2,Z),.3,H,7); rows((6.2,Z),(X,Z),.3,H,7); rows((-6.4,Z),(6.4,Z),12.2,H,2)
    for s in(-1,1):
        for z in(-1,1): rbox(m,(s*X,H/2+.2,z*(Z+.1)),(2.4,H+1.4,2.0),FR,e=.25,n=14); [m.ball((s*X,y,z*(Z+1.15)),.34,STEEL,8,5) for y in(1.4,H-.8)]
        [rbox(m,(s*(X+.45),y,0),(1.1,1.9,2*Z),FR,e=.25,n=12) for y in(1.0,H-.5)]; rbox(m,(s*6.3,6.4,Z+.35),(1.4,12.8,1.2),FR,e=.25,n=12)
        with m.at(T(s*(X+.5),H/2,0)@RX(s*40)): rbox(m,(0,0,0),(.8,21,1.7),FR,e=.25,n=12)
    [rbox(m,(0,y,-Z-.4),(2*X,1.9,1.0),FR,e=.25,n=12) for y in(1.0,H-.5)]; rbox(m,(0,H-.4,Z+.45),(2*X,1.9,1.1),FR,e=.25,n=16); rbox(m,(0,12.3,Z+.4),(13.4,1.2,1.0),FR,e=.25,n=14); m.box((0,.3,0),(23,.4,19),hexc('c4935c'),'planks')
    # the lid has been blown up at one corner
    with m.at(T(-X,H+.6,0)@RZ(13)@T(X,0,0)): [rbox(m,(0,.2,-Z+1.4+2.45*i),(26+q.uniform(-.8,1.2),.8,2.4),mul(CW,q.uniform(.86,1.1)),e=.2,n=14) for i in range(8)]; [rbox(m,(x,.85,0),(2,.7,21.6),FR,e=.25,n=12) for x in(-8.5,8.5)]
    # out of the gap: a boxing glove on a spring, a dish made from an umbrella
    with m.at(T(10.4,H+.5,5.0)@RZ(-30)@RX(16)): n=60; m.tube([(1.0*math.cos(i*.75),i*.115,1.0*math.sin(i*.75)) for i in range(n)],.2,STEEL,6); m.cyl((0,6.7,0),(0,7.5,0),1.25,CREAM,n=14); m.ball((0,9.2,0),(2.0,2.2,1.9),RED,16,11); m.ball((-1.7,8.8,.8),(.85,1.25,.9),mul(RED,.92),12,8); m.tube([(-.4,10.6,1.3),(.4,10.9,1.2),(1.1,10.5,1.1)],.09,mul(RED,.6),5)
    with m.at(T(-7.6,H+2.2,-3)): m.tube([(0,-.5,0),(-.4,3,0),(0,6,0)],.4,IRON,8); m.ring((0,1.6,0),.6,.2,RUST,10,5)
    with m.at(T(-7.6,H+8.6,-3)@RY(-24)@RX(58)):
        k=10; f=lambda i,r:(r*math.sin(6.283*i/k),.13*r*r*1.0,r*math.cos(6.283*i/k)); 
        for i in range(k):
            for r0,r1 in((0,1.6),(1.6,3.1),(3.1,4.4)):
                Q=[f(i,r0),f(i,r1),f(i+1,r1),f(i+1,r0)]; Q=Q if r0 else Q[:3]; c=[TEAL,CREAM][i%2]; m.poly(Q,c); m.poly(Q[::-1],mul(c,.72))
            m.tube([f(i,0),f(i,2.2),f(i,4.5)],.09,STEEL,5)
        m.cyl((0,0,0),(0,4.4,0),.14,STEEL,n=6); m.ball((0,4.7,0),.55,RED,10,7)
    with m.at(T(1.0,H+4.0,-5)): m.lathe([(1.7,-1.6),(1.7,.6),(.8,1.6),(.75,3.6),(1.3,4.3)],BRASS,16); [m.ring((0,y,0),1.75,.16,mul(BRASS,.7),16,5) for y in(-.6,.4)]; [m.ball((.7*math.sin(i*2.1)+.3*i,5.2+1.25*i,.6*math.cos(i*2.1)),.65+.17*(i%3),[hexc('b6f0c0'),hexc('d9c0ff'),hexc('bfe9ff')][i%3],12,8) for i in range(6)]
    # round window with a porthole ring, patches and pipes on the front
    with m.at(T(9.2,7.6,Z+1.0)): emblem(m,(0,0,0),2.2)
    with m.at(T(-9.2,9.4,Z+.45)): m.ball((0,0,0),(1.7,1.7,.4),hexc('bff5c8'),16,7); m.ring((0,0,.25),1.75,.36,BRASS,20,7,'z'); [m.ball((2.1*math.sin(a)*.86,2.1*math.cos(a)*.86,.55),.2,mul(BRASS,.75),6,4) for a in(.4,1.45,2.5,3.54,4.6,5.6)]
    with m.at(T(-9.2,4.2,Z+.5)@RZ(8)): soft(m,(0,0,0),(3.4,2.6,.4),hexc('8fa3b5'),e=.3,n=12,k=6); [m.ball((s*1.35,t*.95,.24),.2,STEEL,6,4) for s in(-1,1) for t in(-1,1)]
    m.tube([(X+.8,3,4),(X+3.2,3,4),(X+3.6,3.6,4),(X+3.6,10,4),(X+3.0,10.8,4),(X+.6,10.8,4)],.62,hexc('8fa3b5'),10); [m.ring((X+3.6,y,4),.66,.18,RUST,12,5) for y in(4.6,9)]; m.ball((X+3.7,.5,4.4),(1.3,.4,1.1),hexc('86ea7c'),12,5); [m.ball((X+3.4,2.2-.7*i,4.3),(.28,.42,.28),hexc('86ea7c'),7,5) for i in range(2)]
    with m.at(T(2.0,15.0,Z+1.15)@RZ(-5)): rbox(m,(0,0,0),(17.6,4.2,.5),hexc('fbf0dc'),'plain',.15); [rbox(m,(0,s*1.85,.28),(17,.34,.2),RED,'plain',.2,10) for s in(-1,1)]; [rbox(m,(s*8.4,0,.28),(.34,3.9,.2),RED,'plain',.2,10) for s in(-1,1)]; [m.ball((s*8.2,t*1.6,.4),.26,STEEL,6,4) for s in(-1,1) for t in(-1,1)]
    # the piece cut out for a door leans on the crate
    with m.at(T(-15.4,.1,Z+3.0)@RY(30)@RX(-12)@RZ(3)): [rbox(m,(-4.2+2.1*i,5.9+q.uniform(-.2,.2),0),(2.1,11.6,.7),mul(CW,q.uniform(.86,1.08)),e=.2,n=12) for i in range(5)]; [rbox(m,(0,y,.55),(10.8,1.4,.5),FR,e=.3,n=12) for y in(2.2,9.6)]; m.tube([(-3.4,4.6,.5),(-3.4,7.4,.5)],.22,FR,6)
    # inside: a bench of things that never work the way she meant
    rbox(m,(1.6,3.8,-6.4),(17,.7,4.2),WOOD); [rbox(m,(1.6+s*7.4,2,-6.4),(1,3.6,3.4),FR,e=.3,n=10) for s in(-1,1)]; mapboard(m,-5.6,9.4,-9.2,6.4,4.6)
    def flask(x,z,c,s,y=4.15,b=True):
        with m.at(T(x,y,z)@S(s)): m.lathe([(0,0),(.95,.06),(1.05,.35),(.95,.75),(.36,1.6)],c,14); m.lathe([(.36,1.6),(.32,2.3),(.48,2.42)],hexc('e6f6f8'),14); [m.ball((.2*math.sin(i*2),2.6+.5*i,.2*math.cos(i*2)),.2+.05*i,c,8,5) for i in range(3 if b else 0)]
    flask(-3.4,-6.2,hexc('ff6fae'),1); flask(-1.4,-5.6,hexc('6fd86f'),.8); flask(.6,-6.6,hexc('ffc933'),1.15,b=False); m.tube([(.6,6.8,-6.6),(1.0,8.2,-6.6),(2.4,8.6,-6.6),(3.4,7.8,-6.6),(3.3,6.2,-6.6)],.2,hexc('bfe9ff'),7); flask(3.3,-6.6,VIOLET,.85,b=False)
    with m.at(T(7.0,4.15,-6.2)@RY(-14)): soft(m,(0,1.3,0),(3.8,2.6,2.6),TEAL,e=.42); [m.cyl((s*.7,1.5,1.2),(s*.7,1.5,1.42),.42,CREAM,n=12) for s in(-1,1)]; [m.ball((s*.7,1.5,1.5),.18,INK,7,5) for s in(-1,1)]; m.tube([(-.7,.7,1.35),(0,.5,1.42),(.7,.8,1.35)],.1,INK,5); n=30; m.tube([(.5*math.cos(i*.8),2.6+i*.09,.5*math.sin(i*.8)) for i in range(n)],.11,STEEL,5); soft(m,(0,6.2,0),(2.4,2.2,.7),hexc('e9b363'),e=.45); soft(m,(0,6.2,.06),(1.9,1.7,.7),hexc('fbe3ac'),e=.45); m.tube([(1.8,1.6,0),(2.8,1.8,0),(3.0,3,0)],.18,STEEL,6); horn(m,T(3.0,3.2,-.4)@RX(-20),1.7)     # a toaster with a face
    for x,y,r,c,s in((3.6,12.6,1.9,PATCH[4],9),(6.9,11.2,1.4,BRASS,8),(.9,11.6,1.1,TEAL,7)): m.ring((x,y,-Z+.9),r*.72,r*.26,c,20,7,'z'); [m.box((x+r*1.05*math.sin(6.283*i/s),y+r*1.05*math.cos(6.283*i/s),-Z+.9),(.5,.5,.45),mul(c,.9)) for i in range(s)]; m.ball((x,y,-Z+1.1),r*.24,STEEL,8,5)
    for i in range(110):      # packing straw spills out of the door
        x,z=q.choice([(q.gauss(0,5),q.uniform(Z,Z+5.5)),(q.choice([-1,1])*q.uniform(7.4,11),q.uniform(-4,9)),(q.gauss(0,3),q.uniform(Z,Z+3))]); y=.55 if abs(z)<Z else .12
        with m.at(T(x,y+.3*q.random(),z)@RY(q.uniform(0,180))@RZ(q.uniform(-16,16))): m.box((0,0,0),(q.uniform(1.4,2.6),.13,.18),mul(hexc('f8d766'),q.uniform(.84,1.08)))
    [m.ball((s*q.uniform(8.6,10.6),.5,q.uniform(-3,8)),(1.6,.6,1.4),hexc('f3cf62'),9,6) for s in(-1,1,-1,1)]
    [lantern(m,s*3.6,9.6,2.4,1.2,4.4) for s in(-1,1)]; bulbs(m,(-6.2,12.0,Z+1.1),(6.2,12.0,Z+1.1),9,1.0,[hexc('b6f09a'),hexc('ffe98f'),hexc('d9b0ff')],1.1); crate(m,16.6,0,10.4,4.2,16,CW)
    with m.at(T(16.4,4.2,10.2)@RY(-12)): soft(m,(0,1.3,0),(3,2.6,2.6),hexc('b58ae0'),e=.35); m.ball((0,2.9,0),(1.0,.8,1.0),STEEL,12,7); [m.cyl((s*.5,3.4,0),(s*.9,4.8,0),.09,STEEL,n=5) for s in(-1,1)]; [m.ball((s*.9,4.9,0),.22,RED,7,5) for s in(-1,1)]; m.ball((-.6,1.6,1.3),(.42,.5,.16),WHITE,9,6); m.ball((.6,1.5,1.3),(.55,.62,.16),WHITE,9,6); [m.ball((x,1.5,1.45),.17,INK,6,4) for x in(-.55,.55)]
    save('protobot',m,lambda x,y,z:(x*(1+.085*math.sin(max(0,min(1,y/17))*math.pi))+.22*math.sin(y*.17),y,z*(1+.07*math.sin(max(0,min(1,y/17))*math.pi))))
