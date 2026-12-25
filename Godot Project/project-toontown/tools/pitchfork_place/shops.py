from props import *
def H(*a): return [hexc(x) for x in a]
def leaves(style,col,trim):
    out=[]
    for k in(1,-1):
        m=Mesh(); x0,x1=(0.015,1.465)
        def bx(xa,ya,xb,yb,z0,z1,c,mat='plain',vert=False): m.box((k*(xa+xb)/2,(ya+yb)/2,(z0+z1)/2),(xb-xa,yb-ya,z1-z0),c,mat,vert=vert)
        for i in range(4):
            a=x0+(x1-x0)*i/4; bx(a,0,a+(x1-x0)/4-.03,4.44,-.09,.05,mul(col,1.0 if i%2 else .93),'boards',True)
        bx(x0,0,x1,4.44,-.09,.02,mul(col,.6))
        if style!='round':
            for y in(.12,2.05,3.95): bx(x0,y,x1,y+.36,-.05,.1,trim)
            a,b=(x0+.1,.5),(x1-.1,2.03); dx,dy=b[0]-a[0],b[1]-a[1]; l=math.hypot(dx,dy); n=(-dy/l*.15,dx/l*.15); q=[(a[0]-n[0],a[1]-n[1]),(b[0]-n[0],b[1]-n[1]),(b[0]+n[0],b[1]+n[1]),(a[0]+n[0],a[1]+n[1])]
            m.slab([(k*p[0],p[1]) for p in q][::k],.05,.1,trim)
        else:
            for y in(.12,3.95): bx(x0,y,x1,y+.36,-.05,.1,trim)
        m.cyl((k*.74,3.1,.02),(k*.74,3.1,.12),.52,trim,n=14); m.cyl((k*.74,3.1,.1),(k*.74,3.1,.14),.38,hexc('ffe28a'),n=14)
        m.ball((k*1.3,1.75,.2),.12,GOLD,8,5); out.append(m)
    return out
def frame(m,x,col,step=hexc('9a948a'),head=True):
    """goes round the doorway: opening 3 wide, 4.5 tall, on the plane z=-.4"""
    m.poly([(x-1.5,0,-.35),(x+1.5,0,-.35),(x+1.5,4.55,-.35),(x-1.5,4.55,-.35)],hexc('2a211b'),flat=True)
    for k in(-1,1): m.box((x+k*1.76,2.3,-.18),(.5,4.6,.5),col); m.box((x+k*1.76,.22,-.12),(.66,.44,.66),mul(col,.9))
    m.box((x,4.78,-.16),(4.3,.46,.56),col)
    if head: m.box((x,5.08,-.12),(4.7,.2,.72),mul(col,.92))
    m.box((x,-.12,.2),(4.4,.36,1.2),step,'stones')
def window(m,x,y,col,w=1.7,h=1.9,box=True,z=-.4):
    m.box((x,y,z+.03),(w,h,.12),hexc('ffe9a0'),skip='Z')
    for a in(-1,1): m.box((x+a*w/2,y,z+.1),(.2,h+.2,.26),col); m.box((x,y+a*h/2,z+.1),(w+.2,.2,.26),col)
    m.box((x,y,z+.09),(.12,h,.12),col); m.box((x,y,z+.09),(w,.12,.12),col)
    if box:
        m.box((x,y-h/2-.35,z+.35),(w+.3,.45,.6),BROWN,'boards')
        for i in range(4): m.ball((x-w/2+.25+i*(w-.5)/3,y-h/2+.0,z+.4),.24,[PINK,GOLD,WHITE,RED][(i+int(x*3))%4],7,5)
def board(m,c,w,h,face=CREAM,rim=BROWN,tilt=0):
    """the blank sign; hands back the plan's sign row"""
    x,y,z=c
    m.box((x,y,z-.14),(w,h,.24),face,'boards')
    for a in(-1,1): m.box((x+a*w/2,y,z-.08),(.3,h+.3,.42),rim); m.box((x,y+a*h/2,z-.08),(w+.3,.3,.42),rim)
    for a in(-1,1):
        for b in(-1,1): m.ball((x+a*w/2,y+b*h/2,z+.14),.13,GOLD,6,4)
    return [x,y,round(z+.05,3),round(w*.88,3),round(h*.8,3),0,sum(face)<330]
def house(m,w,h,d,col,trim,mat='boards',base=hexc('9a948a'),z=-.4):
    m.box((0,h/2,z-d/2),(w,h,d),col,mat,vert=mat=='boards',skip='Y')
    m.box((0,.25,z-d/2),(w+.4,.9,d+.4),base,'stones',skip='Y')
    for a in(-1,1): m.box((a*w/2,h/2,z),(.5,h,.4),trim); m.box((a*w/2,h/2,z-d),(.5,h,.4),trim)
def gable(m,w,d,y,rise,col,wall,trim,z=-.4,over=.7,mat='shingle'):
    a=w/2; z0=z-d-over; z1=z+over
    m.slab([(-a,y),(a,y),(0,y+rise)],z-d,z,wall,mat='boards',vert=True)
    l=math.hypot(a,rise); ex=over*a/l; ey=over*rise/l
    for k in(-1,1):
        q=[(k*(a+ex),y-ey,z1),(k*(a+ex),y-ey,z0),(0,y+rise,z0),(0,y+rise,z1)]; u=[add(p,(0,.35,0)) for p in q]
        m.poly(u[::k],col,mat); m.poly(q[::-k],mul(col,.6)); m.poly([q[0],u[0],u[3],q[3]][::-k],trim); m.poly([q[1],u[1],u[2],q[2]][::k],trim); m.poly([q[0],q[1],u[1],u[0]][::k],trim)
def flat(m,w,d,y,col,z=-.4): m.box((0,y,z-d/2),(w+1,.5,d+1),col); m.box((0,y+.35,z-d/2),(w+.5,.25,d+.5),mul(col,.85))
def porch(m,col,trim,roof,d=4.0,w=5.6,h=5.6):
    m.box((0,h/2,-.4-d/2),(w,h,d),col,'boards',vert=True,skip='YZ')
    for a in(-1,1): m.box((a*w/2,h/2,-.35),(.4,h,.4),trim)
    a=w/2+.6; y=h; r=2.0; z1=.5; z0=-.4-d
    m.slab([(-w/2,y),(w/2,y),(0,y+r*w/2/a)],-.5,-.4,col,mat='boards',vert=True)
    for k in(-1,1):
        q=[(k*a,y-.1,z1),(k*a,y-.1,z0),(0,y+r,z0),(0,y+r,z1)]; u=[add(p,(0,.35,0)) for p in q]
        m.poly(u[::k],roof,'shingle'); m.poly(q[::-k],mul(roof,.6)); m.poly([q[0],u[0],u[3],q[3]][::-k],trim); m.poly([q[0],q[1],u[1],u[0]][::k],trim)
# --- the shops: each hands back w, d, sign, door x, door style and colours
def pumpkin_shop(m,v):
    c,t,dr=[(ORANGE,CREAM,GREEN),(hexc('f1a52b'),WHITE,PURPLE),(hexc('e8e0c6'),hexc('d9772a'),hexc('b8452a'))][v]
    with m.at(T(0,-.5,-6.4)@S(1,1,.9)):
        m.lathe([(0,0),(3.6,.1),(5.6,1.6),(6.5,4.6),(6.0,7.6),(4.0,9.7),(1.6,10.1),(0,9.5)],c,30,ribs=12,rib=.12)
        m.tube([(0,9.4,0),(.2,11.2,0),(1.0,12.7,.2),(2.2,13.4,.5)],[1.15,.85,.75,.6],GREEN,9)
        m.tube([(.4,10,0),(-2.5,11.3,1),(-4.6,10.2,2.4),(-5.4,8.4,3.2),(-6.6,7.4,3.4)],.2,LEAF,6)
        leaf(m,T(-2.4,11.2,1)@RY(-60)@RX(-20),2.6); leaf(m,T(-4.7,10.1,2.4)@RY(200)@RX(-10),2.4); leaf(m,T(.6,10.4,.3)@RY(60)@RX(-15),2.8)
    glow=hexc('ffe066')
    for k in(-1,1):
        m.slab([(k*2.3-1.05,7.7),(k*2.3+1.05,7.7),(k*2.3-k*.3,9.6)],-3.2,-1.75,glow,hexc('8a3d0e'))
        m.slab([(k*4.4-.75,2.0),(k*4.4+.75,2.0),(k*4.4+.55,3.7),(k*4.4-.55,3.7)][::1],-2.0,-1.35,glow,hexc('8a3d0e'))
    porch(m,mul(c,.9) if v!=2 else c,t,GREEN if v!=1 else PURPLE); frame(m,0,t)
    s=board(m,(0,6.75,.62),6.4,1.7,CREAM,GREEN)
    pumpkin(m,(5.0,0,0),1.0,face=True); pumpkin(m,(-5.2,0,-.2),.8,hexc('f3a531'))
    return dict(w=13,d=11,sign=s,door=dr,trim=t)
def apple_shop(m,v):
    c,t,dr=[(RED,CREAM,GREEN),(hexc('86bf3c'),CREAM,RED),(GOLD,WHITE,hexc('b5382c'))][v]
    with m.at(T(0,-.4,-6.2)@S(6.0,6.3,5.6)): m.lathe([(0,.10),(.4,.02),(.75,.14),(.97,.52),(1.0,.92),(.88,1.32),(.6,1.58),(.28,1.56),(0,1.42)],lambda i,j:mix(c,hexc('ffd98a'),.12 if j%7==0 else 0),26)
    m.tube([(0,8.5,-6.2),(.3,11,-6.1),(1.1,12.6,-6)],[.6,.45,.5],BROWN,8); leaf(m,T(.5,11.2,-6)@RY(75)@RX(-18),4.2); m.ball((-2.2,8.2,-1.9),(1.0,1.5,.4),mix(c,WHITE,.6),10,6)
    # the worm that lives here
    for i,(x,y,z) in enumerate([(3.7,7.6,-3.2),(4.5,8.5,-2.4),(5.0,9.6,-2.0),(4.9,10.8,-1.8)]): m.ball((x,y,z),.95-.03*i,hexc('9bd14f') if i%2 else hexc('b7e06a'),12,8)
    eyes(m,(4.9,11.2,-1.0),.75,.95); smile(m,(4.9,10.4,-.95),.7,.8)
    with m.at(T(4.9,11.6,-1.9)@RZ(-10)): m.lathe([(1.1,0),(1.15,.12),(.6,.18),(.58,1.1),(0,1.15)],BLUE if v!=2 else PURPLE,12)
    porch(m,hexc('e2c48f'),t,GREEN if v!=1 else RED); frame(m,0,t); s=board(m,(0,6.75,.62),6.4,1.7,CREAM,mul(c,.8))
    crate(m,T(-4.9,0,.2),2,1.1,1.5); heap(m,(-4.9,.9,.2),1.3,.8,lambda p,i:goods('apple',m,p,.42,i),9)
    return dict(w=12.6,d=11,sign=s,door=dr,trim=t)
def melon_shop(m,v):
    red,dr=[(hexc('ef4d55'),hexc('2f7a3a')),(hexc('f7c33f'),hexc('b5382c'))][v]; R=7.4; n=24
    def arc(r,y0=0): return [(r*math.cos(math.pi*i/n),y0+r*math.sin(math.pi*i/n)) for i in range(n+1)]
    for r,z,col in((R,-.7,None),(R-.5,-.55,hexc('eef5c9')),(R-.95,-.45,red)):
        P=[(x,y,z) for x,y in arc(r)]; c0=col or hexc('2f7a3a')
        for i in range(n): m.poly([(0,0,z),P[i],P[i+1]],c0)
    A=[(x,y) for x,y in arc(R)]
    for i in range(n):
        a,b=A[i],A[i+1]; m.poly([(a[0],a[1],-.7),(a[0],a[1],-8.6),(b[0],b[1],-8.6),(b[0],b[1],-.7)],hexc('8cc85a') if i%3==1 else hexc('2f7a3a'),nrm=None)
    m.poly([(x,y,-8.6) for x,y in A][::-1],hexc('2f7a3a'))
    for x,y,a in((-5,1.0,20),(-5.3,3.0,-15),(5.1,1.2,-20),(5.4,3.1,10),(-1.9,6.0,10),(2.0,6.05,-10)):
        with m.at(T(x,y,-.42)@RZ(a)): m.ball((0,0,0),(.2,.36,.1),DARK,8,5)
    window(m,-3.3,2.6,WHITE); window(m,3.3,2.6,WHITE); frame(m,0,CREAM)
    # flag stand and a seed-spitting face
    s=board(m,(0,8.3,-.3),8.2,1.7,CREAM,GREEN); 
    for k in(-1,1): m.cyl((k*3,6.4,-.6),(k*3,8,-.6),.16,BROWN)
    melon(m,(0,9.1,-2),2.0,18); eyes(m,(0,11.1,-.35),.95,1.1); m.ring((0,9.95,-.2),.35,.14,DARK,10,5,'z'); m.tube([(1.6,11.9,-2),(2.4,13,-1.8),(1.9,13.8,-1.5)],.14,LEAF,5)
    return dict(w=14.4,d=8.6,sign=s,door=dr,trim=CREAM)
def corn_shop(m,v):
    wall,roof,dr=[(RED,GREEN,GREEN),(TEAL,RED,RED),(hexc('e7c66a'),hexc('8a4f2a'),BLUE)][v]; w,d,h=11,7.6,6.4
    house(m,w,h,d,wall,CREAM); gable(m,w,d,h,4.0,roof,wall,CREAM)
    for a in(-3.6,3.6): window(m,a,2.7,CREAM)
    frame(m,0,CREAM); s=board(m,(0,7.2,.05),7.2,1.75,CREAM,mul(roof,.8))
    corn(m,T(-.2,8.3,-4.4)@RZ(4),10.5); eyes(m,(-.35,14.2,-2.55),1.0,1.25); smile(m,(-.35,12.8,-2.45),1.3)
    R=random.Random(v)
    for i in range(9):
        x,y,z=-3.6+i*.9+R.uniform(-.3,.3),10+R.uniform(0,5)*abs(i-4)/4,-3+R.uniform(-1,1)
        for k in range(3): m.ball((x+R.uniform(-.35,.35),y+R.uniform(-.3,.3),z),.4,hexc('fff3cf') if k else hexc('ffdf7a'),7,5)
    return dict(w=12,d=8.4,sign=s,door=dr,trim=CREAM)
def jam_shop(m,v):
    c,cl,dr,fr=[(hexc('8c3a8c'),PURPLE,GREEN,0),(hexc('d0342f'),RED,BLUE,1),(hexc('f08a24'),hexc('e0702a'),hexc('7a4a26'),2)][v]
    with m.at(T(0,0,-6.5)):
        m.lathe([(5.0,-.3),(5.4,.5),(5.4,9.0),(4.6,10.2),(4.6,10.8)],lambda i,j:mix(c,WHITE,.35) if j in(3,4) else c,26)
        m.lathe([(5.9,10.0),(5.2,10.9),(5.0,11.6),(4.3,12.1),(0,12.3)],mix(cl,WHITE,.15),26,mat='gingham'); m.ring((0,10.9,0),4.95,.22,GOLD,26,6)
        m.lathe([(6.6,9.2),(5.9,10.0)],lambda i,j:WHITE if j%2 else cl,26)
    for k in(-1,1): m.ball((k*4.0,3.0,-2.65),(.95,1.15,.3),hexc('ffe9a0'),14,8); m.ring((k*4.0,3.0,-2.5),1.0,.16,WHITE,16,6,'z')
    m.lathe_=None
    def fruit(x,y,z,s):
        if fr==0:
            for a,b in((0,0),(.7,.15),(-.7,.15),(.35,.75),(-.35,.75),(0,1.4)): m.ball((x+a*s,y+(1.4-b)*s,z),.48*s,hexc('5b3a9a'),10,6)
        elif fr==1:
            with m.at(T(x,y,z)@S(s)): m.lathe([(0,0),(.6,.55),(1.05,1.3),(.8,1.85),(0,1.9)],hexc('e8463c'),12)
            for a in range(5): leaf(m,T(x,y+1.85*s,z)@RY(72*a)@RX(12),.8*s)
        else: pumpkin(m,(x,y,z),1.05*s)
    fruit(-2.4,12.2,-5,1.6); fruit(.6,12.2,-4,1.9); fruit(2.7,12.2,-6,1.4)
    m.cyl((3.4,11.5,-7),(5.0,16.5,-7.4),.22,hexc('b9c0c8'),n=8); m.ball((5.25,17.2,-7.5),(.9,1.35,.3),hexc('cdd3da'),12,7)
    porch(m,CREAM,WHITE,cl,d=3); frame(m,0,WHITE); s=board(m,(0,6.75,.62),6.6,1.7,CREAM,mul(c,.75))
    return dict(w=12,d=10.8,sign=s,door=dr,trim=WHITE)
def honey_shop(m,v):
    c,dr=[(hexc('f0a02a'),hexc('7a4a26')),(hexc('4f8fc4'),hexc('b5782a'))][v]; hon=hexc('ffb81f')
    with m.at(T(0,0,-6.9)):
        m.lathe([(4.2,-.3),(5.4,1.4),(5.9,4),(5.5,6.8),(4.4,8.4),(4.3,9.0),(5.0,9.3),(5.0,9.9),(4.2,10.0)],lambda i,j:c if i!=2 else mix(c,WHITE,.18),26); m.lathe([(4.3,9.7),(3,10.3),(0,10.6)],hon,22)
        for a,l in((-60,3.6),(-28,2.2),(35,3.0),(62,1.9),(85,4),(-95,2.6)):
            t=math.radians(a); p=[(5.1*math.sin(t),9.8,5.1*math.cos(t)),(5.35*math.sin(t),9.2,5.35*math.cos(t)),((5.0 if l<2.5 else 5.65)*math.sin(t),9.4-l,(5.0 if l<2.5 else 5.65)*math.cos(t))]; m.tube(p,[.55,.6,.5],hon,8); m.ball(p[2],.68,hon,9,6)
    with m.at(T(1.6,9.8,-7)@RZ(-22)):
        m.cyl((0,0,0),(0,6.4,0),.28,hexc('c98d4b'),n=9)
        m.lathe([(0,3.2),(1.0,3.5)]+[p for i in range(4) for p in((1.35,3.8+i*.6),(.95,4.1+i*.6))]+[(0,6.5)],hexc('c98d4b'),12)
    for k in(-1,1): m.ball((k*4.2,3.3,-2.75),(.9,.9,.3),hexc('ffe9a0'),6,8); m.ring((k*4.2,3.3,-2.6),.98,.17,BROWN,6,6,'z')
    bee(m,T(-3.6,12.3,-3)@RY(25),1.25); bee(m,T(4.6,13.4,-3.6)@RY(-35)@RX(10),1.0); bee(m,T(-5.4,9.0,-1)@RY(60),.7)
    porch(m,hexc('f3d9a0'),BROWN,hexc('d9892b')); frame(m,0,BROWN); s=board(m,(0,6.75,.62),6.4,1.7,CREAM,BROWN)
    return dict(w=12.4,d=11,sign=s,door=dr,trim=GOLD)
def egg_shop(m,v):
    wall,hen,dr=[(hexc('6fb7c9'),WHITE,RED),(hexc('e9a7a0'),hexc('b9632f'),BLUE),(hexc('9cc36b'),hexc('4a4550'),hexc('d9772a'))][v]; w,d,h=11.6,8,6.2
    house(m,w,h,d,wall,CREAM); flat(m,w,d,h+.2,CREAM); frame(m,0,CREAM)
    for a in(-3.7,3.7): window(m,a,2.7,CREAM)
    s=board(m,(0,6.9,.35),7.4,1.75,CREAM,mul(dr,.9))
    with m.at(T(0,6.8,-4.6)):
        m.lathe([(3.6,0),(5.0,.8),(5.3,1.8),(4.6,2.4),(3.6,2.0)],HAYC,18,mat='hay',smooth=False)
        R=random.Random(4+v)
        for i in range(26):
            a=R.uniform(0,6.28); m.cyl((4.6*math.sin(a),R.uniform(.6,2),4.6*math.cos(a)),(6.0*math.sin(a+.4),R.uniform(.2,2.6),6.0*math.cos(a+.4)),.09,hexc('e8bf55'),n=4)
        m.ball((0,4.2,-.4),(3.6,3.1,3.9),hen,18,10); m.tube([(0,4.8,2),(0,7.4,2.3),(0,8.4,2.4)],[1.9,1.35,1.25],hen,12); m.ball((0,8.7,2.5),1.45,hen,14,9)
        for i in range(3): m.ball((0,10.1+.25*(i==1),3.1-i*.75),(.3,.62,.5),RED,8,6)
        with m.at(T(0,8.55,3.75)@RX(90)): m.lathe([(.5,0),(.0,1.0)],GOLD,8)
        m.ball((0,7.75,3.7),(.3,.55,.25),RED,8,6); eyes(m,(0,9.1,3.55),.7,1.25)
        for k in(-1,1):
            m.ball((k*3.3,4.4,-.4),(.9,1.9,2.6),mul(hen,.88) if v!=2 else mix(hen,WHITE,.15),12,8)
        for a in(-25,0,25):
            with m.at(T(0,5.6,-3.4)@RZ(a)@RX(-30)): m.ball((0,1.6,0),(.6,2.1,.5),mul(hen,.85),9,7)
        for k in(-1,1): m.ball((k*3.3,2.7,2.9),(.85,1.1,.85),hexc('f6e3c4') if k>0 else hexc('a9d3cf'),12,8)
    return dict(w=12.6,d=9,sign=s,door=dr,trim=CREAM)
def pie_shop(m,v):
    cl,fill,dr=[(RED,hexc('9c2f45'),RED),(BLUE,hexc('5b3f8d'),BLUE),(GREEN,hexc('df8a2b'),GREEN)][v]; w,d,h=11.6,8.4,6.2
    house(m,w,h,d,mix(cl,WHITE,.25),WHITE,'gingham'); m.box((0,h+.2,-4.6),(w+1.6,.6,d+1.4),WHITE)
    for i in range(9): x=-w/2-.4+i*(w+.8)/8; m.poly([(x-.75,h+.1,.35),(x,h-1.0,.4),(x+.75,h+.1,.35)],WHITE if i%2 else cl)
    for a in(-3.8,3.8): window(m,a,2.6,WHITE)
    frame(m,0,WHITE); s=board(m,(0,6.6,.6),7.2,1.7,CREAM,mul(cl,.85))
    with m.at(T(0,6.8,-4.8)):
        m.lathe([(4.0,0),(5.4,2.6),(5.9,2.8)],hexc('bfc6ce'),28,ribs=14,rib=.05)
        m.lathe([(5.9,2.8),(6.1,3.2),(5.5,3.7),(5.0,3.5)],lambda i,j:hexc('e9b060') if j%2 else hexc('d99a48'),28); m.lathe([(5.1,3.45),(3.0,4.3),(0,4.6)],fill,24)
        for i in range(-2,3):
            for ax in(0,1):
                p=[]
                for q in range(-3,4):
                    t=q/3*math.sqrt(26-(i*1.7)**2); r=math.hypot(t,i*1.7); y=4.75-1.15*(r/5.1)**2+.06*ax; p.append((t,y,i*1.7) if ax else (i*1.7,y,t))
                for a,b in zip(p,p[1:]): 
                    o=(0,0,.38) if ax else (.38,0,0); Q=[sub(a,o),sub(b,o),add(b,o),add(a,o)]; m.poly(Q if not ax else Q[::-1],hexc('eebc70')) if ((Q[1][0]-Q[0][0])*(Q[2][2]-Q[1][2])-(Q[1][2]-Q[0][2])*(Q[2][0]-Q[1][0])<0)==(not ax) else m.poly(Q[::-1] if not ax else Q,hexc('eebc70'))
        eyes(m,(0,2.2,5.45),1.0,2.0); smile(m,(0,1.25,5.2),1.6)
        for k in(-1.6,0,1.6): m.tube([(k,4.6,0),(k+.5,5.8,0),(k-.4,7.2,0),(k+.4,8.6,0),(k,9.8,0)],[.3,.34,.3,.22,.1],WHITE,7)
    return dict(w=12.8,d=9,sign=s,door=dr,trim=WHITE)
def pig_shop(m,v):
    c,dr,rib=[(hexc('f4a3b6'),BLUE,BLUE),(hexc('e6b08c'),GREEN,RED)][v]; dk=mul(c,.82)
    m.ball((0,5.2,-6.6),(6.4,5.6,5.6),c,26,14)
    for k in(-1,1):
        m.cyl((k*3.8,-.2,-3.4),(k*3.8,2.6,-3.6),1.4,c,n=12); m.cyl((k*3.8,-.2,-3.4),(k*3.8,.6,-3.4),1.5,dk,n=12)
        with m.at(T(k*2.9,13.2,-3.8)@RZ(k*-28)): m.slab([(-1.1,0),(1.1,0),(.3,2.7),(-.4,2.3)],-.3,.3,c,dk)
    m.ball((0,11.0,-4.6),(4.1,3.4,3.4),c,20,12); m.cyl((0,10.4,-1.7),(0,10.3,-.4),1.6,dk,n=16,capcol=mul(c,.92))
    for k in(-1,1): m.ball((k*.55,10.35,-.38),(.28,.45,.12),mul(c,.45),8,5)
    eyes(m,(0,12.5,-1.75),1.0,2.0); smile(m,(0,8.6,-1.35),1.5)
    with m.at(T(0,14.1,-4.6)@RZ(7)): m.lathe([(3.0,0),(3.1,.2),(1.7,.35),(1.6,2.0),(0,2.3)],hexc('e8c878'),16); m.lathe([(1.74,.4),(1.7,.95)],RED,16)
    m.tube([(5.6,7,-9),(7,7.6,-9.3),(7,8.8,-9),(6,8.6,-8.8),(6.4,7.8,-8.6),(7.4,9.0,-8.6)],.3,c,7)
    ribbon(m,(4.7,6.9,-1.6),1.35,rib)
    porch(m,CREAM,WHITE,rib,d=3.4,h=5.3); frame(m,0,WHITE); s=board(m,(0,6.5,.62),6.6,1.6,CREAM,mul(rib,.85))
    return dict(w=12.6,d=11.6,sign=s,door=dr,trim=WHITE)
def tent_shop(m,v):
    a,b,dr=[(RED,WHITE,BLUE),(BLUE,GOLD,RED),(PURPLE,hexc('ffd98a'),TEAL)][v]; n=20
    with m.at(T(0,0,-6.9)):
        m.lathe([(5.9,-.2),(5.7,5.6)],lambda i,j:a if j%2 else b,n,smooth=False)
        m.lathe([(6.7,5.4),(3.7,8.2),(1.5,10.6),(.35,13.2)],lambda i,j:b if j%2 else a,n)
        for j in range(n):
            t0,t1=math.radians(360*j/n),math.radians(360*(j+1)/n); q=[(6.7*math.sin(t0),5.45,6.7*math.cos(t0)),((6.75)*math.sin((t0+t1)/2),4.4,6.75*math.cos((t0+t1)/2)),(6.7*math.sin(t1),5.45,6.7*math.cos(t1))]; m.poly(q,GOLD if j%2 else a,flat=True); m.poly(q[::-1],GOLD if j%2 else a)
        flag(m,(0,13,0),3.4,GOLD if v!=1 else RED)
        for k in range(6):
            t=math.radians(60*k+30); flag(m,(5.4*math.sin(t),6.2,5.4*math.cos(t)),2.6,[RED,BLUE,GREEN][k%3])
            m.cyl((6.6*math.sin(t),5.4,6.6*math.cos(t)),(8*math.sin(t),0,7.4*math.cos(t)),.07,CREAM,n=4)
    for k in(-1,1):
        m.ball((k*3.9,6.2,-1.0),.01,CREAM,4,3)
        m.ring((k*3.8,3.2,-2.35),.95,.18,GOLD,16,6,'z'); m.cyl((k*3.8,3.2,-2.75),(k*3.8,3.2,-2.32),.92,hexc('ffe9a0'),n=16)
    porch(m,b,a,a,d=2.6); frame(m,0,GOLD); s=board(m,(0,6.95,.62),7.0,1.8,CREAM,mul(a,.8))
    for i in range(8): m.ball((-3.2+i*.914,8.05,.68),.17,hexc('fff2b0'),6,4); m.ball((-3.2+i*.914,5.85,.68),.17,hexc('fff2b0'),6,4)
    return dict(w=13,d=11.6,sign=s,door=dr,trim=GOLD)
def cart_shop(m,v):
    c,dr,aw=[(hexc('b77a3c'),GREEN,GREEN),(hexc('6d9fc4'),RED,RED),(hexc('c2553c'),hexc('d99a2b'),GOLD)][v]; w,d,h=11.4,7.6,6.0
    house(m,w,h,d,c,mul(c,.7)); frame(m,0,CREAM)
    for k in(-1,1):
        window(m,k*3.7,2.6,CREAM,1.5,1.7)
        with m.at(T(k*(w/2+.35),2.7,-4.4)@RZ(90)):
            m.ring((0,0,0),2.7,.28,hexc('5c3a20'),22,6); m.cyl((0,-.4,0),(0,.4,0),.6,GOLD,n=10)
            for q in range(5): t=math.pi*q/5; m.cyl((2.6*math.sin(t),0,2.6*math.cos(t)),(-2.6*math.sin(t),0,-2.6*math.cos(t)),.16,CREAM,n=5)
    for i in range(12):
        x=-w/2-.5+(i+.5)*(w+1)/12; hw=(w+1)/24; col=aw if i%2 else WHITE
        m.poly([(x-hw,6.9,-.4),(x-hw,5.6,1.5),(x+hw,5.6,1.5),(x+hw,6.9,-.4)],col); m.poly([(x-hw,5.6,1.5),(x-hw,5.15,1.5),(x+hw,5.15,1.5),(x+hw,5.6,1.5)],col); m.poly([(x-hw,6.9,-.4),(x-hw,5.6,1.5),(x+hw,5.6,1.5),(x+hw,6.9,-.4)][::-1],mul(col,.7))
    for k in(-1,1): m.box((0,7.0,-4.2+k*3.7),(w+.4,1.5,.3),mul(c,.9),'boards'); m.box((k*(w/2),7.0,-4.2),(.3,1.5,7.6),mul(c,.9),'boards')
    m.box((0,6.5,-4.2),(w,.2,7.4),hexc('6b4a2c'))
    pumpkin(m,(-3.4,6.9,-3.6),2.3); melon(m,(3.4,7,-4),2.0,14); apple(m,(.3,7,-5.6),2.0); carrot(m,T(.4,7.4,-2.7)@RZ(28)@RX(-10),6.5); corn(m,T(4.4,8,-5.8)@RZ(-24),6.5); carrot(m,T(-1.4,9.2,-4.6)@RZ(-160),5); m.ball((-1.2,8.0,-2),1.2,hexc('d0342f'),12,8); m.ball((1.8,8.2,-1.8),(1.1,1,1.1),PURPLE,12,8)
    eyes(m,(-3.4,9.0,-1.35),.8,1.2); smile(m,(-3.4,8.05,-1.3),1.2)
    s=board(m,(0,7.75,.35),7.2,1.6,CREAM,mul(c,.7))
    return dict(w=12.6,d=8.6,sign=s,door=dr,trim=CREAM)
def fork_shop(m,v):
    wall,roof,dr=[(hexc('b5342b'),hexc('56606e'),WHITE),(hexc('55769c'),hexc('8a4f2a'),GOLD),(hexc('5d8f4c'),RED,CREAM)][v]; w,d,h=11.6,8,6.8; tr=CREAM
    house(m,w,h,d,wall,tr); a=w/2
    G=[(-a-.4,h),(-a+1.4,h+3.2),(0,h+5),(a-1.4,h+3.2),(a+.4,h)]
    m.slab([(-a,h),(a,h),(a-1.6,h+3),(0,h+4.7),(-a+1.6,h+3)],-.4-d,-.4,wall,mat='boards',vert=True)
    for p,q in zip(G,G[1:]):
        p,q=q,p
        u=[(p[0],p[1],.4),(p[0],p[1],-d-1),(q[0],q[1],-d-1),(q[0],q[1],.4)]; m.poly(u,roof,'shingle'); m.poly([add(k,(0,-.35,0)) for k in u][::-1],mul(roof,.6)); m.poly([add(u[0],(0,-.45,0)),u[0],u[3],add(u[3],(0,-.45,0))][::1],tr); m.poly([add(u[0],(0,-.45,0)),u[0],u[3],add(u[3],(0,-.45,0))][::-1],tr)
    for k in(-3.7,3.7): window(m,k,2.7,tr)
    frame(m,0,tr); s=board(m,(0,7.7,.05),7.4,1.85,CREAM,mul(wall,.7))
    pitchfork(m,T(0,8.2,-4.2)@RZ([-14,12,-10][v]),12.5)
    with m.at(T(0,11.6,-4.2)@RZ([-14,12,-10][v])@T(0,2.0,0)):
        m.box((0,0,0),(4.4,2.7,3.0),HAYC,'hay')
        for x in(-1.2,1.2): m.box((x,0,0),(.25,2.8,3.1),RED)
        eyes(m,(0,.45,1.6),.85,1.3,look=(.08,.15)); smile(m,(0,-.55,1.55),1.2) if v!=1 else m.ring((0,-.6,1.55),.3,.13,DARK,10,5,'z')
    for i,x in enumerate((-5.2,5.2)):
        with m.at(T(x,0,.1)@RX(-9)): pitchfork(m,T(0,0,0),5.6) if i==0 else (m.cyl((0,1.6,0),(0,5.6,0),.12,WOOD),m.slab([(-.55,.1),(.55,.1),(.6,1.4),(.2,1.7),(-.2,1.7),(-.6,1.4)],-.05,.08,hexc('9aa3ad')))
    return dict(w=12.6,d=9,sign=s,door=dr,trim=mul(wall,.8) if sum(dr)>600 else CREAM)
def cider_shop(m,v):
    c,dr,hoop=[(hexc('a0682f'),RED,hexc('5d6470')),(hexc('8b4a35'),GREEN,GOLD),(hexc('c08a45'),BLUE,hexc('7b4b2c'))][v]; R=6.0
    with m.at(T(0,5.3,-.5)@RX(-90)):
        m.lathe([(R*.93,0),(R*1.02,2.6),(R*1.05,4.8),(R*1.02,7),(R*.93,9.4)],lambda i,j:c if j%2 else mul(c,.88),28,mat='boards'); 
        for y,r in((.5,.97),(2.6,1.03),(7,1.03),(9,.97)): m.lathe([(R*r,y-.3),(R*r+.12,y),(R*r,y+.3)],hoop,28)
        m.lathe([(R*.93,9.4),(0,9.4)],mul(c,.8),28)
    P=[(R*.93*math.cos(2*math.pi*i/28),5.3+R*.93*math.sin(2*math.pi*i/28),-.5) for i in range(28)]
    m.poly(P,mix(c,WHITE,.25),'boards',vert=True); m.ring((0,5.3,-.45),R*.9,.3,mul(c,.7),28,6,'z')
    for k in(-1,1): m.box((k*4.3,.9,-5),(1.6,1.9,8),mul(c,.6)); window(m,k*3.4,3.6,CREAM,1.4,1.6)
    frame(m,0,CREAM); s=board(m,(0,7.2,.0),7.4,1.75,CREAM,mul(c,.6))
    m.cyl((0,9.3,-.5),(0,9.3,1.0),.42,hexc('d9b040'),n=10); m.cyl((0,9.3,.7),(0,8.75,.75),.3,hexc('d9b040'),n=8); m.cyl((0,9.4,.4),(0,10.4,.4),.16,hexc('d9b040'),n=8); m.box((0,10.5,.4),(1.5,.35,.35),RED)
    for x,z,r,q in((-2.4,-3,1.3,RED),(.1,-4.6,1.7,hexc('86bf3c')),(2.5,-3.2,1.35,RED)): apple(m,(x,10.6+(0 if x else .7)-(.35 if x else 0),z),r,q,14)
    eyes(m,(.1,13.1,-3.0),.8,1.0); smile(m,(.1,12.15,-2.95),1.0)
    return dict(w=13,d=10,sign=s,door=dr,trim=CREAM)
KINDS=dict(pumpkin=(pumpkin_shop,3),apple=(apple_shop,3),melon=(melon_shop,2),corn=(corn_shop,3),jam=(jam_shop,3),honey=(honey_shop,2),egg=(egg_shop,3),pie=(pie_shop,3),pig=(pig_shop,2),tent=(tent_shop,3),cart=(cart_shop,3),fork=(fork_shop,3),cider=(cider_shop,3))
def build(kind,v):
    m=Mesh(); r=KINDS[kind][0](m,v); L=leaves('barn',r['door'],r['trim']); return m,L,r
def nodes(kind,v):
    m,L,r=build(kind,v)
    return [dict(name='ShopShell',mesh=m),dict(name='door_origin',pos=(0,0,-.22),kids=[2,3]),dict(name='def_left_door',pos=(-1.5,.03,0),mesh=L[0]),dict(name='def_right_door',pos=(1.5,.03,0),mesh=L[1]),dict(name='VisualDoorRecess')],r
if __name__=='__main__':
    import sys,os
    out=sys.argv[1]; os.makedirs(out,exist_ok=True); info={}
    for k,(f,n) in KINDS.items():
        for v in range(n):
            N,r=nodes(k,v); t=write('%s/%s_%d.glb'%(out,k,v),N,'../tex/'); info['%s_%d'%(k,v)]={a:r[a] for a in('w','d','sign')}; print(k,v,t,end='; ')
    json.dump(info,open('shops_info.json','w'))
