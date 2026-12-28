import os,sys; exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'postkit.py')).read())
W=sys.argv[2].split(','); q=random.Random(9)
def tyre(m,x,y,z,r,s=1): m.ring((x,y,z),r*.7,r*.34,hexc('3a3d47'),20,8,'z'); m.ball((x,y,z+.1*s),(r*.52,r*.52,.3),hexc('d8dde2'),12,7); m.ball((x,y,z+.36*s),r*.18,RED,8,5)
def signboard(m,y,z,w,col,t=0):
    with m.at(T(0,y,z)@RZ(t)): woods.board(m,(0,0,0),w,2.5,col)
def spokes(m,x,y,z,r,c):
    m.ring((x,y,z),r,.24,c,24,6,'z'); [m.tube([(x,y,z),(x+r*math.sin(6.283*i/8),y+r*math.cos(6.283*i/8),z)],.13,mul(c,.85),5) for i in range(8)]; m.ball((x,y,z+.1),.4,GOLD,9,6)
if 'gs_sell' in W:       # the front end of an old jalopy, its bonnet for a counter, under a patchwork parasol
    m=Mesh(); V=hexc('d8553f'); soft(m,(0,2.1,-.2),(8.6,2.6,4.6),V,e=.4,n=26,k=10); rbox(m,(0,3.55,-.2),(9.4,.5,4.8),WOOD); m.lathe and soft(m,(0,1.9,2.2),(3.4,2.2,.7),mul(V,.7),e=.5); [m.tube([(k*.42,1.0,2.55),(k*.42,2.8,2.5)],.13,STEEL,5) for k in range(-3,4)]
    for s in(-1,1): m.ball((s*3.0,2.3,2.0),(1.05,1.05,.9),STEEL,14,9); m.ball((s*3.0,2.3,2.6),(.84,.84,.5),hexc('fff0a8'),14,8); m.ball((s*2.8,2.2,3.05),(.3,.36,.12),INK,8,5); tyre(m,s*3.6,1.15,-2.4 if False else 1.0,1.2) if False else tyre(m,s*4.4,1.2,.6,1.25)
    m.tube([(-4.4,.8,2.4),(-2,.55,3.0),(2,.6,3.0),(4.4,.9,2.4)],.34,STEEL,8); LAMPS.append(((-3,2.3,4.4),.35)); LAMPS.append(((3,2.3,4.4),.35))
    m.tube([(-2.8,3.6,-1.8),(-2.7,7,-1.7),(-2.8,11.6,-1.6)],.24,BARK,7)
    n=12
    for i in range(n):
        for (r0,y0),(r1,y1) in(((0,12.2),(2.6,11.7)),((2.6,11.7),(5.6,10.1))):
            f=lambda i,r,y:(-1.0*0-.4+r*math.sin(6.283*i/n),y,-.8+r*math.cos(6.283*i/n)*.86); Q=[f(i,r1,y1),f(i+1,r1,y1),f(i+1,r0,y0),f(i,r0,y0)]; Q=Q if r0 else Q[:3]; c=PATCH[(i*5+int(r1))%6]; m.poly(Q,c,'canvas'); m.poly(Q[::-1],mul(c,.7),'canvas')
        m.tube([f(i,2.6,11.72),f(i,5.6,10.12)],.07,CREAM,4); a=f(i+.5,5.5,9.9); m.poly([f(i,5.6,10.1),(a[0],8.9,a[2]),f(i+1,5.6,10.1)],PATCH[(i*5+3)%6]); m.poly([f(i+1,5.6,10.1),(a[0],8.9,a[2]),f(i,5.6,10.1)],PATCH[(i*5+3)%6])
    m.ball((-.4,12.5,-.8),.5,GOLD,9,6); lantern(m,2.6,8.0,.8,.8,1.2); signboard(m,7.7,3.9,7,hexc('b5562f'),-4); [m.tube([(s*2.8,8.6,3.9),(s*2.9,10.4,3.0)],.08,ROPE,4) for s in(-1,1)]
    save('gs_sell',m)
if 'gs_cash' in W:       # a cash register as tall as a Toon, its drawer pulled out and full of pies
    m=Mesh(); K=hexc('c8383f'); G_=hexc('f0bb45'); rbox(m,(0,.35,0),(9.6,.7,6),BARK); soft(m,(0,2.1,-.3),(8.8,3.2,4.8),K,e=.3,n=26,k=9)
    soft(m,(0,2.0,2.9),(8.0,1.7,3.4),mul(K,.8),e=.2,n=18); m.box((0,2.75,3.0),(7.2,.2,2.8),hexc('5a2d25')); rbox(m,(0,2.0,4.6),(8.5,2.0,.5),K,'plain'); m.ball((0,2.0,5.0),(.55,.4,.35),GOLD,10,6); [m.box((x,2.95,3.0),(.16,.5,2.8),WOOD) for x in(-2,0,2)]
    soft(m,(0,5.4,-1.4),(8.0,4.4,3.0),K,e=.34,n=26,k=9); 
    for r in range(3):
        for c in range(6): x=-2.6+1.04*c; y=4.0+.7*r; z=1.5-.5*r; m.cyl((x,y-.5,z),(x,y,z+.1),.12,STEEL,n=5); m.cyl((x,y,z+.1),(x,y+.16,z+.16),.4,[CREAM,PATCH[(r+c)%6]][c%2],n=12)
    m.tube([(-3.8,7.6,.0),(-3.8,8.0,.2),(3.8,8.0,.2),(3.8,7.6,0)],.24,G_,7); [m.tube([(s*4.05,3.6,1.6),(s*4.05,5.6,.5),(s*4.0,7.4,-.1)],.26,G_,7) for s in(-1,1)]; soft(m,(0,8.6,-1.4),(7.4,2.2,2.2),G_,e=.35,n=20); soft(m,(0,8.6,-.36),(6.4,1.5,.3),CREAM,e=.3)
    m.tube([(4.4,4.6,-.6),(5.6,4.8,-.4),(5.9,7.2,.2)],.26,STEEL,7); m.ball((5.95,7.6,.3),.62,BLUE,11,7)
    for i in range(-2,3): m.lathe and m.ball((i*1.5,9.9-.1*i*i,-1.4),.42,GOLD,8,6)
    [stack(m,-6.0+i*1.3,0,3.2-.8*i,3+2*i,q,1.1) for i in range(2)]; lantern(m,-5.4,6.6,.6,.85,.5); m.tube([(-4.0,7.6,-.6),(-5.4,8.3,.6)],.12,IRON,5); coinpile(m,6.4,0,2.8,1.7,1.5,q)
    save('gs_cash',m)
if 'gs_law' in W:       # a steamer trunk on its end, opened like a cupboard, a gag on every shelf
    m=Mesh(); A,B_=hexc('4f7fc4'),hexc('f3c7cf'); 
    for s in(-1,1):
        with m.at(T(s*2.3,0,-1.4)@RY(-s*24)@T(s*2.35,0,0)):
            soft(m,(0,5.1,-1.1),(4.9,10.2,1.0),A,e=.16,n=18); [soft(m,(k*2.35,5.1,.1),(.6,10.2,3.0),mul(A,.94),e=.2,n=14) for k in(-1,1)]; [soft(m,(0,y,.1),(5,.6,3.0),mul(A,.94),e=.2,n=14) for y in(.35,9.9)]; m.box((0,5.1,-.5),(4.3,9.2,.12),B_); [m.ball((-1.6+.8*(i%5),1.4+.9*(i//2),-.42),(.16,.16,.05),ROSE,6,4) for i in range(18)]
            [rbox(m,(0,y,.1),(4.4,.35,2.6),WOOD,n=12) for y in(3.5,6.6)]; [soft(m,(kx*2.4,ky,1.3),(.95,.95,.8),BRASS,e=.5,n=10,k=6) for kx in(-1,1) for ky in(.5,9.8)]; m.ring((s*2.75,5.4,.1),.7,.17,mul(A,.6),14,6,'x')
    soft(m,(0,1.7,1.9),(8.2,3.2,2.6),hexc('c24a45'),e=.26,n=22,k=8); rbox(m,(0,3.45,1.9),(8.8,.45,3.1),WOOD); [soft(m,(s*2.5,1.7,1.95),(.6,3.3,2.75),mul(RED,.5),e=.25,n=12) for s in(-1,1)]; [m.box((s*2.5,2.6,3.36),(.7,.55,.12),BRASS) for s in(-1,1)]; emblem(m,(0,1.7,3.2),1.05)
    signboard(m,11.6,-.6,8.2,hexc('2f6fc0'),3); case(m,-1.4,12.6 if False else 12.8,-1.0,TEAL,2.6,1.7,1.4,10,3); m.cyl and lantern(m,5.6,4.9,2.6,.8,1.2); m.tube([(5.2,0,2.4),(5.2,7,2.4),(5.6,7.3,2.6)],.18,IRON,6)
    save('gs_law',m)
if 'gs_boss' in W:       # a golf buggy with its clubs thrown out and a striped roof put on
    m=Mesh(); GR=hexc('4fa85c'); soft(m,(-.4,2.3,0),(10.4,2.4,4.6),GR,e=.38,n=26,k=9); soft(m,(4.2,3.0,0),(2.8,3.0,4.4),mul(GR,1.08),e=.5,n=20); rbox(m,(-1.4,3.7,.1),(7.6,.45,4.9),WOOD); soft(m,(-.8,1.3,0),(8.8,.8,4.9),CREAM,e=.4)
    for x in(-3.8,3.6): tyre(m,x,1.25,2.2,1.4); m.ring((x,1.35,1.9),1.75,.24,mul(GR,.7),16,6,'z',(-90,90)); m.ring((x,1.25,-2),1.0,.45,hexc('3a3d47'),16,7,'z')
    for z in(-1,1): m.ball((5.5,3.2,z*1.3),(.5,.66,.66),hexc('fff0a8'),12,7); m.ring((5.55,3.2,z*1.3),.68,.13,STEEL,14,5,'x')
    LAMPS.append(((6.6,3.2,0),.4)); m.tube([(3.4,4.2,.2),(2.7,5.4,.2)],.16,IRON,6); 
    with m.at(T(2.6,5.5,.2)@RZ(35)): m.ring((0,0,0),.95,.14,INK,18,6,'y')
    for x in(-4.8,3.6):
        for z in(-2,2): m.tube([(x,3.4,z),(x+.15,6.6,z*1.04),(x,9.6,z)],.2,WHITE,7)
    n=10
    for i in range(n):
        x0,x1=-6.2+11.2*i/n,-6.2+11.2*(i+1)/n; c=RED if i%2 else CREAM; f=lambda x,k:(x,10.4-.10*(k**2)*.32-.012*(x+.6)**2+.0,k); Z=[-3.2,-1.6,0,1.6,3.2]
        for a,b in zip(Z,Z[1:]): Q=[f(x0,b),f(x1,b),f(x1,a),f(x0,a)]; m.poly(Q,c,'canvas'); m.poly(Q[::-1],mul(c,.7),'canvas')
        for z in(-3.2,3.2): u,v=f(x0,z),f(x1,z); P_=[(u[0]+(v[0]-u[0])*k/4,u[1]-.4-.8*math.sin(math.pi*k/4),z) for k in range(5)]; Q=P_+[v,u]; m.poly(Q if z>0 else Q[::-1],c); m.poly(Q[::-1] if z>0 else Q,mul(c,.75))
    signboard(m,12.0,2.2,7.4,hexc('4f8f3f'),-3); [m.cyl((s*2.6-.0,10,2.0),(s*2.6,11.6,2.2),.16,BARK,n=6) for s in(-1,1)]; lantern(m,-.6,7.4,1.4,.85,1.6); m.tube([(-5.4,3.6,-1.6),(-6.6,5,-1.6),(-6.6,13.5,-1.6)],.14,WHITE,6); [m.poly([(-6.6,13.4,-1.6),(-6.6,11.2,-1.6),(-9.4,12.5,-1.4)][::d],mul(RED,1 if d<0 else .8)) for d in(1,-1)]
    for i in range(6): m.ball((-6.6+q.uniform(-1,1.2),.4,2.5+q.uniform(-1,1)),.42,WHITE,9,6)
    save('gs_boss',m)
if 'gs_proto' in W:       # Tess built a gag machine. It hands you a pie, usually
    m=Mesh(); M_=TEAL; rbox(m,(0,.4,-.3),(9.4,.8,5.4),hexc('a8703a')); soft(m,(0,5.4,-1.2),(7.4,9.4,4.0),M_,e=.34,n=28,k=12); soft(m,(0,8.0,.55),(5.8,3.4,.9),hexc('17383d'),e=.35,n=20)
    for s in(-1,1): m.ball((s*1.35,8.3,1.0),(.95,1.15,.3),WHITE,14,8); m.ball((s*1.1,8.1,1.28),(.42,.56,.14),INK,10,6); m.ball((s*1.1+.14,8.35,1.4),(.14,.2,.06),WHITE,6,4)
    m.tube([(-1.1,6.95,1.1),(-.5,6.7,1.15),(.5,6.72,1.15),(1.2,7.1,1.1)],.14,hexc('b6f0c0'),6)
    rbox(m,(0,3.6,1.9),(8.8,.5,3.2),hexc('c98a4b')); soft(m,(0,1.9,1.4),(6.6,2.9,2.2),mul(M_,.85),e=.3,n=20); m.box((0,1.9,2.52),(3.4,1.5,.12),INK); [m.ball((-2.4,1.3+.7*i,2.5),.26,PATCH[i],8,6) for i in range(3)]; m.cyl((2.5,2.3,2.4),(2.5,2.3,2.62),.7,CREAM,n=16); m.tube([(2.5,2.3,2.7),(2.9,2.7,2.7)],.07,RED,4)
    for s,P_ in((-1,[(-3.5,6.4,-.6),(-5.2,6.0,.2),(-5.4,4.4,1.8),(-4.6,4.6,3.0)]),(1,[(3.5,6.4,-.6),(5.4,7.4,0),(5.8,9.4,.8),(5.0,10.4,1.4)])):
        for a,b in zip(P_,P_[1:]):
            for k in range(6): u=tuple(a[i]+(b[i]-a[i])*k/6 for i in range(3)); v=tuple(a[i]+(b[i]-a[i])*(k+1)/6 for i in range(3)); m.cyl(u,v,.42,STEEL if k%2 else mul(STEEL,.72),r2=.34,n=9)
        e=P_[-1]; soft(m,e,(1.3,.5,1.3),WHITE,e=.7,n=12); [m.ball((e[0]+x,e[1]+.35,e[2]+z),(.26,.5,.26),WHITE,8,6) for x,z in((-.5,-.3),(.5,-.3),(0,.55))]
    pie(m,5.0,10.9,1.4,.95); m.cyl((-1.6,10,-1.2),(-1.6,12.0,-1.2),.55,BRASS,r2=.8,n=12); [m.ball((-1.6+.3*math.sin(i*2),12.9+1.1*i,-1.2+.3*math.cos(i*2)),.5+.14*i,[hexc('b6f0c0'),hexc('d9c0ff'),hexc('bfe9ff')][i%3],11,7) for i in range(4)]; n=26; m.tube([(1.6+.45*math.cos(i*.8),10+i*.09,-1.2+.45*math.sin(i*.8)) for i in range(n)],.11,STEEL,5); m.ball((1.6,12.9,-1.2),.7,RED,11,7); LAMPS.append(((0,8,3.0),.45))
    for x,y,r,c in((-3.0,10.2,1.1,PATCH[4]),): m.ring((x,y,-.9),r*.72,r*.26,c,18,6,'z'); [m.box((x+r*1.05*math.sin(.785*i),y+r*1.05*math.cos(.785*i),-.9),(.36,.36,.34),c) for i in range(8)]
    signboard(m,1.9,2.75,4.5,hexc('6d4a9e'),-2); lantern(m,4.4,5.2,2.6,.7,.1) if False else None
    save('gs_proto',m)
