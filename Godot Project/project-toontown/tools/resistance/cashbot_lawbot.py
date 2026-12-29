import os,sys; exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'postkit.py')).read())
W=sys.argv[2].split(',')
if 'cashbot' in W:      # a swaybacked old boxcar with a piggy bank riding on the roof
    m=Mesh(); q=random.Random(3); G1=hexc('5fae62'); G2=hexc('3b7a50'); RF=hexc('b5503a')
    for z in(-3.2,3.2): m.tube([(-31,.75,z),(-10,.7,z),(12,.8,z),(25,.75,z),(29,1.4,z+.5),(31,2.6,z+1)],.3,STEEL,6)
    for i in range(16):
        with m.at(T(-28+i*3.8,.25,q.uniform(-.3,.3))@RY(q.uniform(-7,7))): rbox(m,(0,0,0),(1.7,.6,11+q.uniform(-1,1)),mul(BARK,q.uniform(.75,1)),e=.2,n=10,k=5)
    for x in(-14.2,-9.4,9.4,14.2):
        for z in(-1,1): m.cyl((x,2.5,z*3.0),(x,2.5,z*3.7),1.95,IRON,n=22); m.ring((x,2.5,z*3.7),1.75,.24,hexc('8b93a0'),20,6,'z'); m.ball((x,2.5,z*3.8),(.62,.62,.4),RUST,10,6); [m.tube([(x,2.5,z*3.85),(x+1.6*math.sin(a),2.5+1.6*math.cos(a),z*3.75)],.14,hexc('8b93a0'),5) for a in(.4,1.65,2.9,4.17,5.4)]
    rbox(m,(0,4.0,0),(40,1.3,12),mul(BARK,.9)); m.box((0,4.72,0),(38.6,.3,11.2),WOOD,'planks')
    plankwall(m,(-19.4,-5.6),(19.4,-5.6),4.6,15.2,G1,q,2.0); plankwall(m,(-19.4,5.6),(-7.6,5.6),4.6,15.0,G1,q,2.0); plankwall(m,(7.6,5.6),(19.4,5.6),4.6,15.0,G1,q,2.0); [plankwall(m,(s*19.5,-5.4),(s*19.5,5.4),4.6,15.2,G2,q,2.0) for s in(-1,1)]
    for s in(-1,1): [rbox(m,(s*19.3,9.9,z),(1.3,11.6,1.3),G2,e=.25,n=12) for z in(-5.6,5.7)]; rbox(m,(s*7.8,9.9,6.0),(1.4,11.6,1.0),RF,e=.25,n=12); [rbox(m,(s*13.5,y,6.05),(11.6,1.0,.7),G2,e=.3,n=12) for y in(5.2,14.6)]
    rbox(m,(0,14.9,6.1),(17.4,1.5,1.1),RF,e=.3,n=16)
    n=14; o=lambda t:(8.0*math.cos(t),15.0+3.8*math.sin(t)**.8+(.9*abs(math.cos(t))**5))       # a roof whose edges curl up
    for i in range(n):
        a,b=o(max(1e-6,math.pi*i/n)),o(min(math.pi-1e-6,math.pi*(i+1)/n)); 
        for k in range(12): x0,x1=-22+44*k/12,-22+44*(k+1)/12; Q=[(x0,a[1],a[0]),(x1,a[1],a[0]),(x1,b[1],b[0]),(x0,b[1],b[0])]; c=mul(RF,.9+.13*((i+k)%2)); m.poly(Q,c,'cap'); m.poly([(p[0],p[1]-.3,p[2]) for p in Q[::-1]],mul(WOOD,.8),'planks')
    for s in(-1,1): P=[(s*20,o(max(1e-6,min(math.pi-1e-6,math.pi*i/n)))[1]-.2,7.0/8*8.0*math.cos(math.pi*i/n)*.8) for i in range(n+1)]; m.poly(P if s<0 else P[::-1],G2,'planks'); m.tube([(s*22,o(max(1e-6,min(math.pi-1e-6,math.pi*i/n)))[1],8.0*math.cos(math.pi*i/n)) for i in range(n+1)],.4,GOLD,6)
    [m.tube([(-22,o(1e-6)[1],z*8),(22,o(1e-6)[1],z*8)],.36,GOLD,6) for z in(-1,1)]
    with m.at(T(13.6,9.9,6.9)@RZ(2)): [rbox(m,(-4.6+1.86*i,0,0),(1.9,9.4,.6),mul(RF,q.uniform(.86,1.08)),e=.2,n=10,k=5) for i in range(6)]; [rbox(m,(0,y,.45),(11.6,1.1,.4),GOLD,mat='plain',e=.3,n=12) for y in(-3.4,3.4)]; 
    with m.at(T(13.6,9.9,7.5)@RZ(34)): rbox(m,(0,0,0),(.9,9.2,.35),mul(GOLD,.92),mat='plain',e=.3,n=10); 
    m.tube([(7,15.0,6.9),(20.6,15.0,6.9)],.24,STEEL,6)
    with m.at(T(-13.6,10,6.3)@RZ(-5)): soft(m,(0,0,0),(7.6,6.6,.3),hexc('fbeec8'),e=.25,n=16); emblem(m,(0,.1,.15),2.4); [m.ball((s*3.3,t*2.8,.2),.26,STEEL,7,5) for s in(-1,1) for t in(-1,1)]
    # the piggy bank
    PK=hexc('ff9fb4')
    with m.at(T(-8.2,18.6,0)@RY(24)@RZ(4)@S(1.12)):
        [m.cyl((x,-.3,z),(x,1.8,z),.95,mul(PK,.92),n=12) for x in(-2.4,2.4) for z in(-1.7,1.7)]; m.ball((0,4.0,0),(4.6,3.6,3.5),PK,22,14); m.ball((3.9,4.6,0),(2.4,2.3,2.4),mul(PK,1.02),18,11); m.cyl((5.6,4.4,0),(6.9,4.3,0),1.15,mul(PK,.92),r2=1.25,n=16); [m.ball((6.95,4.4,z),(.14,.42,.26),hexc('b8485f'),8,5) for z in(-.45,.45)]
        for z in(-1,1): m.ball((5.6,5.6,z*1.15),(.42,.72,.5),WHITE,10,7); m.ball((5.95,5.55,z*1.12),(.2,.42,.28),INK,8,6); m.lathe and m.cyl((3.8,6.2,z*1.3),(4.4,8.0,z*2.1),.95,mul(PK,.94),r2=.1,n=9); m.ball((5.1,3.7,z*1.75),(.4,.45,.5),hexc('ff7d98'),8,5)
        m.tube([(-4.4,4.4,0),(-5.3,5.0,.4),(-5.0,5.7,0),(-5.6,6.2,-.3)],.22,PK,6); m.box((-.4,7.55,0),(2.6,.2,.6),INK); m.cyl((-.4,8.4,-.16),(-.4,8.4,.16),1.6,GOLD,n=22); m.star((-.4,8.5),1.0,.2,mul(GOLD,1.15),th=.1); [m.ball((-1.4+1.5*i,3.0+1.4*(i%2),3.25),(.75,.75,.3),WHITE,10,5) for i in range(3)]
    m.tube([(8,17.5,-2),(8,21.4,-2),(8.9,22.4,-2),(8.9,24,-2)],.65,IRON,10); m.cyl((8.9,24.1,-2),(8.9,24.9,-2),1.4,IRON,r2=.2,n=12); smoke(m,9.2,26,-2,q,4,.8)
    with m.at(T(1.6,20.0,6.6)@RZ(-2)): [m.cyl((s*4.6,-3,-.6),(s*4.8,1,-.5),.3,BARK,n=7) for s in(-1,1)]; woods.board(m,(0,0,0),14.4,3.2,hexc('3b7a50')); [stack(m,s*6.4,1.4,0,3,q,.9) for s in(-1,1)]
    # inside
    mapboard(m,-3.4,10.2,-5.1,6,4.4); rbox(m,(4.8,7.6,-3.2),(6.4,.6,3.2),WOOD); [m.cyl((4.8+s*2.4,4.8,-3.2),(4.8+s*2.4,7.4,-3.2),.55,BARK,n=9) for s in(-1,1)]; [stack(m,2.6+i*1.45,7.9,-3.2,3+3*i,q) for i in range(4)]
    coinpile(m,-9.8,4.8,.6,3.0,2.6,q); coinpile(m,10,4.8,1.6,2.6,2.0,q); case(m,-9.8,4.9,-3.6,hexc('8a5fb0'),4,2.8,1.8,10)
    for s in(-1,1):         # red curtains tied back
        for i in range(5): x=s*(7.0-.62*i); m.tube([(x,14.6,5.4),(x+s*.1,11,5.5),(s*(6.9-.12*i),8.6,5.6),(s*(6.9-.3*i),5.0,5.5)],[.5,.48,.26,.46],mul(RED,.86+.08*(i%2)),7)
        m.ring((s*6.7,8.7,5.6),.62,.2,GOLD,12,6)
    for i in range(6): rbox(m,(q.uniform(-.2,.2),4.1-.72*i,7.0+1.15*i),(8.6+q.uniform(-.5,.5),.55,1.4),mul(WOOD,q.uniform(.88,1.1)),e=.22,n=12)
    [m.tube([(s*3.7,3.6,6.6),(s*3.7,-.1,12.8)],.45,BARK,7) for s in(-1,1)]; [lantern(m,s*4.0,10.6,3.2,1.15,3.2) for s in(-1,1)]; bulbs(m,(-8,15.0,7.2),(8,15.0,7.2),11,1.4,[hexc('ffe98f'),hexc('ffb0a0'),hexc('b6f09a')],1.1)
    barrel=lambda x,z,c,h=3.6:(m.lathe([(1.35,0),(1.7,h*.3),(1.75,h*.55),(1.4,h)],c,16,mat='planks'),m.cyl((x*0,h-.1,0),(0,h,0),1.35,mul(c,.7),n=16),[m.ring((0,h*f,0),r,.13,STEEL,16,5) for f,r in((.18,1.6),(.8,1.6))])
    with m.at(T(-9.4,0,11)): barrel(0,0,hexc('c07a44'))
    coinpile(m,-9.4,3.5,11,1.3,1.1,q); crate(m,-13.2,0,10.6,3.6,14); [stack(m,-13.4+i*1.3,3.6,10.6,2+2*i,q) for i in range(2)]
    with m.at(T(12.6,0,11.2)): soft(m,(0,1.6,0),(4,3.4,3.4),hexc('cdb487'),e=.75); m.lathe([(.5,3.1),(1.0,3.9)],hexc('cdb487'),10); m.ring((0,3.2,0),.6,.16,RED,10,5); m.star((0,1.7),.9,1.7,mul(GOLD,.9),th=.15)
    for i in range(9): x,z=q.choice([(q.uniform(-20,20),q.uniform(7.4,8.6)),(q.uniform(-26,-21),q.uniform(-5,6)),(q.uniform(21,27),q.uniform(-5,6))]); grasses(m,x,z,q,6,1.3); 
    [flower(m,x,z,1.8,c) for x,z,c in((-17.6,8.6,PATCH[1]),(-18.8,8.0,ROSE),(17.6,8.4,PATCH[2]),(19.2,8.2,PATCH[1]),(6.6,9.6,ROSE))]
    # the old buffer at the end of the line
    with m.at(T(27.5,0,0)): [m.tube([(-1.6,0,z),(.8,4.6,z)],.5,BARK,8) for z in(-3.4,3.4)]; rbox(m,(.6,4.2,0),(1.1,2.4,10.6),RED,e=.3); [m.cyl((0,4.2,z),(-1.6,4.2,z),.9,STEEL,r2=1.2,n=14) for z in(-3.4,3.4)]
    save('cashbot',m,lambda x,y,z:(x*(1+.012*(y-9)/6),y-(1.5-.0042*x*x)*min(1,max(0,(y-4)/8)),z*(1+.10*math.sin(max(0,min(1,(y-4)/12))*math.pi))))
if 'lawbot' in W:      # a cellar mouth of fat old stones under a landslide of luggage: something for every emergency
    m=Mesh(); q=random.Random(4); ST=hexc('d2c3a8'); CC=[RUST,TEAL,hexc('8a5fb0'),hexc('d2a03f'),hexc('4f7fc4'),hexc('c24a45'),hexc('6fa04f'),hexc('e58fa6')]
    def stone(x,y,z,w,h,d,a=0,t=0,c=None):
        with m.at(T(x,y,z)@RY(a)@RZ(t+q.uniform(-3,3))): soft(m,(0,0,0),(w*q.uniform(.98,1.08),h*1.05,d),mul(c or ST,q.uniform(.80,1.06)),'path' if False else 'plain',e=.42,n=14,k=8)
    DR=10.6             # a round stone hump, open at the front
    for r in range(7):
        b=math.radians(4+r*12.6); n=max(5,int(22*math.cos(b))); 
        for i in range(n):
            a=2*math.pi*(i+.5*(r%2))/n; a=(a+math.pi)%(2*math.pi)-math.pi
            if abs(a)*math.cos(b)<.62 and r<5: continue
            with m.at(T(DR*1.22*math.cos(b)*math.sin(a),12.4*math.sin(b)+.6,DR*math.cos(b)*math.cos(a)-3)@RY(math.degrees(a))@RX(-math.degrees(b))): soft(m,(0,0,0),(2*math.pi*DR*1.14*math.cos(b)/n*1.05,2.75,2.4),mul(ST,q.uniform(.78,1.0)),e=.42,n=12,k=7)
    m.ball((0,11.6,-3),(5,1.9,4.4),mul(ST,.9),14,7)
    n=9
    for i in range(n): a=math.pi*(i+.5)/n; stone(6.9*math.cos(a),5.0+6.5*math.sin(a),6.6,3.0,2.7,3.6,0,math.degrees(a)-90,mul(ST,1.12 if i%2 else 1.0))
    for s in(-1,1): [stone(s*7.1,1.0+2.1*y,6.6,2.8,2.2,3.7) for y in range(2)]; [stone(s*(10.2+2.6*i),.9,6.9+.5*i,2.8,2.2-.4*i,2.6) for i in range(3)]; [stone(s*(10.0+2.4*i),2.8,6.6,2.6,1.9,2.3) for i in range(2-0)]
    with m.at(T(0,12.3,8.7)@RX(-6)): emblem(m,(0,0,0),1.95)
    # moss and ivy down the stones
    for i in range(16): a=q.uniform(-2.9,2.9); b=q.uniform(.5,1.35); a=a if abs(a)>1.0 or b>1.15 else a+math.copysign(1.0,a); m.ball((DR*1.25*math.cos(b)*math.sin(a),12.7*math.sin(b)+.8,DR*1.04*math.cos(b)*math.cos(a)-3),(q.uniform(.9,1.9),.6,q.uniform(.9,1.6)),mul(MOSS,q.uniform(.8,1.12)),9,6)
    for x0,k in((-8.6,8),(-9.8,6),(8.9,9),(4.8,3)): 
        y=8.6 if abs(x0)>6 else 11.6
        for i in range(k): x=x0+.5*math.sin(i*1.3); m.ball((x,y-i*.85,8.4 if abs(x0)>6 else 8.7),(.52,.46,.2),mul(hexc('5f9c43'),q.uniform(.8,1.2)),7,5)
    # the hatch doors, thrown wide
    for s in(-1,1):
        with m.at(T(s*6.6,0,8.6)@RY(-s*24 if s<0 else 24)@RZ(s*-3)):
            for i in range(3): h=8.2-1.0*i; rbox(m,(s*(1.0+1.75*i),h/2+.2,0),(1.8,h,.65),mul(hexc('b5503a'),q.uniform(.86,1.08)),e=.2,n=12)
            [rbox(m,(s*2.8,y,.42),(5.2,.8,.3),BRASS,mat='plain',e=.35,n=12) for y in(1.7,5.4)]; m.ring((s*4.6,3.7,.75),.68,.17,BRASS,16,6,'z'); [m.ball((s*(.8+2*i),y,.62),.2,mul(BRASS,.8),7,5) for i in range(3) for y in(1.7,5.4)]
    m.lathe([(9.6,.0),(9.5,.22),(0,.24)],WOOD,30,mat='planks',sq=(1.1,1.0)) if False else m.box((0,.12,-2.4),(21,.24,17),WOOD,'planks')
    # luggage, up the hump and over the top
    for x,y,z,w,h,d,a,t,c,s in((-4.0,12.8,-3.4,6.4,3.8,3.2,14,-7,1,RED),(3.2,12.7,-3.0,5.6,3.6,3.0,-12,6,0,None),(-1.2,16.2,-3.2,6.6,3.4,2.9,-6,3,3,TEAL),(.6,19.4,-3.0,4.8,2.8,2.5,12,-5,2,GOLD),(-.4,22.1,-3.0,3.4,2.1,2.0,-16,7,5,None),(8.6,8.6,-1.2,4.4,2.9,2.4,-34,-26,6,None),(-9.2,8.0,-.6,4.0,2.7,2.3,38,25,4,GOLD)): case(m,x,y,z,CC[c],w,h,d,a,t,s)
    m.lathe([(0,24.2),(1.5,24.2),(1.55,24.45),(.9,24.5),(.85,25.7),(0,25.75)],hexc('a9793f'),14); m.ring((0,24.7,0),.92,.13,RED,14,5) if False else None
    m.tube([(1.6,20,-1.6),(3.2,17,-1.2),(3.0,14.5,-1.0),(4.6,12.6,-1.0)],.16,ROPE,5)      # an umbrella, a butterfly net, a plunger, a paddle
    with m.at(T(4.6,16.0,-3.4)@RZ(-22)): m.cyl((0,-2,0),(0,5.6,0),.16,BARK,n=6); n=8; [m.poly([(0,6,0),(2.9*math.sin(6.283*(i+1)/n),4.4,2.9*math.cos(6.283*(i+1)/n)),(2.9*math.sin(6.283*i/n),4.4,2.9*math.cos(6.283*i/n))][::d],mul(PATCH[i%2*2],1 if d<0 else .7)) for i in range(n) for d in(1,-1)]; m.ball((0,6.1,0),.25,GOLD,7,5)
    with m.at(T(-5.4,16.2,-3.4)@RZ(24)): m.cyl((0,-2,0),(0,4.6,0),.18,BARK,n=6); m.ring((0,5.9,0),1.3,.15,STEEL,16,5,'z'); m.ball((0,5.8,-.5),(1.2,1.2,1.0),hexc('e8f4f6'),12,7)
    case(m,-13.4,0,8.6,CC[7],4.6,3.2,2.2,22,0,GOLD); case(m,-13.2,3.2,8.4,CC[4],3.4,2.2,1.8,6,-3); case(m,13.8,0,9.4,CC[3],4.8,3.4,2.4,-18,0,RED); case(m,13.6,3.4,9.2,CC[0],3.6,2.4,1.9,-30,4)
    with m.at(T(10.6,0,11.6)@RY(-20)): soft(m,(0,.7,0),(4,1.4,2.6),CC[1],e=.3); soft(m,(0,2.4,-1.5),(4,2.8,.8),CC[1],e=.3) ; soft(m,(0,1.3,0),(3.5,.5,2.2),hexc('f3c7cf'),e=.4); [m.ball((-1.2+.8*i,1.9,.1),(.42,.5,.42),PATCH[i],9,6) for i in range(4)]      # one of them open
    # inside: shelves of law books, a desk, a map
    for j in range(3):
        rbox(m,(-7.8,1.5+j*2.7,-6.6),(2.8,.4,7.4),BARK,e=.3,n=12)
        for i in range(9): h=q.uniform(1.5,2.1); m.box((-7.6,1.7+j*2.7+h/2,-9.6+i*.74),(2.0,h,.62),q.choice(CC)); m.box((-6.58,1.7+j*2.7+h*.7,-9.6+i*.74),(.06,.22,.64),GOLD)
    [case(m,7.6+.2*(i%2),.3+i*2.35,-6.2,CC[(i*3+1)%8],4-.25*i,2.35,1.9,[8,-7,5,-10][i],0,GOLD if i%2 else None) for i in range(4)]
    mapboard(m,-.4,6.6,-10.2,6.6,4.2); rbox(m,(-.6,3.0,-6.4),(7,.6,3.4),WOOD); [m.lathe and m.cyl((-.6+s*2.6,.2,-6.4),(-.6+s*2.6,2.8,-6.4),.6,BARK,n=10) for s in(-1,1)]; [m.box((-3,3.45+.34*i,-6.4),(2-.1*i,.32,1.5),CC[i]) for i in range(5)]; case(m,1.4,3.3,-6.4,CC[5],3.0,1.7,1.4,-12)
    with m.at(T(0,.1,11)@S(1.2,1,.6)): [m.cyl((0,.02+.05*i,0),(0,.07+.05*i,0),r,c,n=26) for i,(r,c) in enumerate(((4.4,hexc('c8504a')),(3.5,hexc('f0c060')),(2.5,hexc('4f9fc0'))))]
    [lantern(m,s*3.6,7.8,1.2,1.15,2.4) for s in(-1,1)]; [(lantern(m,s*9.4,5.6,9.2,1.0,.8),m.tube([(s*8.8,8.4,7.6),(s*9.0,8.6,9.0),(s*9.4,7.9,9.2)],.16,IRON,6)) for s in(-1,1)]
    [grasses(m,s*q.uniform(11,17),q.uniform(5,7.6),q,7,1.2) for s in(-1,1,-1,1)]; [flower(m,x,7.4,1.7,c) for x,c in((-16.6,PATCH[1]),(-17.6,ROSE),(17.2,PATCH[2]))]
    save('lawbot',m)
