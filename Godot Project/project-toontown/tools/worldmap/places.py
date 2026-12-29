"""The little toy places on the Shticker Book's map. Each is a function that builds a model
about two units across, standing on z 0, its front toward -y.
    python tools/worldmap/places.py OUT [names]
bake.gd takes their pictures. To add an area, write a function here, take its picture,
then add a row to scenes/shticker/map_places.gd."""
import math,os,random,sys
sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','gags'))
from shape import *
FACING=X(((1,0,0),(0,0,-1),(0,1,0)))
W,CREAM,INK,RED,DRED,GOLD,STEEL,DARK=map(hexc,('ffffff','fff1cf','2a2430','e8323a','b01d2c','f9c22e','b9c4d6','3b4358'))
YEL,ORG,PINK,HOT,GRN,LEAF,DLEAF,BLUE,SKY,NAVY,PURP,WOOD,WOOD2,TAN=map(hexc,('ffd93b','ff8f2a','ffa8d2','f0488c','5fcb45','3fa845','2b8040','3a8ff0','8fd8ff','27408f','8a4fd0','b8743c','8a4f26','e8c890'))
GRASS,GRASS2,WATER,SNOW,ICE,STONE,STONE2=map(hexc,('86d94e','5aa83a','4fc4f7','f7fbff','b5e6ff','c9c3d6','8f89a3'))
PLACES={}
def place(f): PLACES[f.__name__]=f; return f
# ------------------------------------------------------------------ parts
def blob(r,seed,n=44,wob=.05,sq=1.):
    q=random.Random(seed); a=[(q.uniform(-1,1),q.uniform(0,6.28)) for _ in range(4)]
    return [(r*math.cos(t)*(1+wob*sum(u*math.sin((k+2)*t+v) for k,(u,v) in enumerate(a))),sq*r*math.sin(t)*(1+wob*sum(u*math.sin((k+2)*t+v) for k,(u,v) in enumerate(a)))) for t in [2*math.pi*i/n for i in range(n)]]
def base(g,top,side,seed=1,r=1.,rim=None):
    """the painted ground a place stands on, flat, with a soft worn edge inside it"""
    with g.use(MATTE,'flat'): g.slab(blob(r,seed,60,.07),-.02,0,top,side); g.slab(blob(r*.9,seed+20,60,.07),0,.004,mix(top,rim or W,.22),top)
def patch(g,c,r,col,seed=3,sq=.7,z=.012,wob=.06,fin=MATTE):
    with g.at(T(c[0],c[1],0)),g.use(fin): g.slab(blob(r,seed,32,wob,sq),0,z,col,mix(col,INK,.12),.006)
def pond(g,c,r,seed=3,sq=.65,rim=STONE):
    patch(g,c,r*1.14,rim,seed,sq,.03); patch(g,c,r,WATER,seed,sq,.04,fin=GLOSS)
    with g.use(MATTE): [g.tube(curve([(c[0]+a-.07,c[1]+b,.046),(c[0]+a,c[1]+b+.015,.046),(c[0]+a+.07,c[1]+b,.046)],4),.007,W,5) for a,b in((-r*.3,r*.15),(r*.25,-r*.15))]
TREES=1.
def tree(g,p,s=1.,col=LEAF,trunk=WOOD2):
    x,y=p; s*=TREES; g.cyl((x,y,0),(x,y,.2*s),.035*s,trunk,.026*s,10)
    with g.use(MATTE):
        for a,b,c,r in((0,0,.32,.15),(-.09,-.02,.25,.105),(.1,.0,.26,.11),(.01,-.07,.24,.1)): g.ball((x+a*s,y+b*s,c*s),r*s,mix(col,W,.12) if c>.3 else col,16,10)
def pine(g,p,s=1.,col=DLEAF,snow=False):
    x,y=p; g.cyl((x,y,0),(x,y,.12*s),.03*s,WOOD2,n=8)
    with g.at(T(x,y,0),ZU),g.use(MATTE):
        for k,(r,z,h) in enumerate(((.16,.08,.2),(.128,.2,.18),(.09,.31,.17))):
            g.lathe([(0,z*s),(r*s,z*s),(r*.9*s,(z+.02)*s),(.012*s,(z+h)*s),(0,(z+h)*s)],col,14)
            if snow: g.lathe([(r*.62*s,(z+h*.42)*s),(r*.6*s,(z+h*.47)*s),(.014*s,(z+h+.012)*s),(0,(z+h+.016)*s)],SNOW,14)
def palm(g,p,s=1.):
    x,y=p; P=curve([(x,y,0),(x+.03*s,y,.2*s),(x+.09*s,y,.42*s)],5); g.tube(P,lambda t:.032*s*(1-.35*t),hexc('c08a4a'),10); t=P[-1]
    with g.use(MATTE):
        for k in range(8): a=2*math.pi*k/8+.2; g.tube(curve([t,add(t,(.12*s*math.cos(a),.12*s*math.sin(a),.05*s)),add(t,(.23*s*math.cos(a),.23*s*math.sin(a),-.05*s))],4),lambda u:.034*s*math.sin(math.pi*(.12+.85*u)),LEAF if k%2 else GRN,8,flat=.35)
def gable(g,w,d,h,rh,col,o=.03,th=None):
    with g.at(FACING): g.slab([(-w/2-o,h),(w/2+o,h),(0,h+rh)],-d/2-o,d/2+o,col,mix(col,INK,.08),.012)
def window(g,x,y,z,w,h,col=SKY,frame=W):
    g.box((x,y,z),(w*1.35,.016,h*1.25),frame,.004)
    with g.use(GLOSS): g.box((x,y-.006,z),(w,.018,h),col,.003)
def house(g,p,w,d,h,wall,roof,turn=0,rh=None,door=WOOD2,win=2,chim=False):
    with g.at(T(p[0],p[1],0),RZ(turn)):
        with g.use(SATIN):
            g.box((0,0,h/2),(w,d,h),wall,.015); rh=rh or w*.42
            with g.at(FACING): g.slab([(-w/2,h-.01),(w/2,h-.01),(0,h+rh*.94)],-d/2+.004,d/2-.004,wall)
            gable(g,w,d,h,rh,roof)
            if chim: g.box((w*.25,d*.1,h+rh*.7),(w*.14,w*.14,rh*.8),hexc('c65a44'),.008)
            g.box((0,-d/2-.004,h*.27),(w*.24,.02,h*.54),door,.006); g.ball((w*.07,-d/2-.018,h*.27),w*.022,GOLD,8,6)
            if win: [window(g,s*w*.3,-d/2-.004,h*.58,w*.15,h*.24) for s in(1,-1)]
def cone(g,p,r,h,col,n=20,z=0):
    with g.at(T(p[0],p[1],z),ZU): g.lathe([(0,0),(r,0),(r*.96,.012),(.004,h),(0,h)],col,n)
def puff(g,p,s,col=W,flat=.62):
    with g.use(MATTE):
        for a,b,c,r in((0,0,.03,.15),(-.15,.01,0,.105),(.15,0,0,.115),(-.05,-.05,.0,.1),(.08,-.05,0,.1),(-.24,0,-.02,.065),(.25,0,-.02,.07)): g.ball((p[0]+a*s,p[1]+b*s,p[2]+c*s),(r*s,r*s*.8,r*s*flat*1.3),col,16,10)
def fence(g,P,col=W,h=.09):
    for a,b in zip(P,P[1:]):
        n=max(1,int(dist(a,b)/.1))
        for i in range(n+1): x,y=[a[q]+(b[q]-a[q])*i/n for q in(0,1)]; g.box((x,y,h/2),(.022,.022,h),col,.005)
        for z in(.4,.78): g.cyl((a[0],a[1],h*z),(b[0],b[1],h*z),.009,col,n=6)
def flag(g,p,h,col,s=1.):
    x,y,z=p; g.cyl((x,y,z),(x,y,z+h),.011*s,W,n=8); g.ball((x,y,z+h),.02*s,GOLD,10,8)
    with g.at(FACING): g.slab([(x,z+h-.17*s),(x+.12*s,z+h-.12*s),(x+.23*s,z+h-.13*s),(x+.23*s,z+h-.015),(x+.12*s,z+h-.005),(x,z+h-.02)],-y-.006,-y+.006,col)
def star(g,p,r,col=YEL,mat='glow'):
    with g.at(T(*p),FACING),g.use(GLOSS,mat): g.slab([((r if k%2==0 else r*.46)*math.sin(-math.pi*k/5),(r if k%2==0 else r*.46)*math.cos(math.pi*k/5)) for k in range(10)],-.012,.012,col)
def gear(g,c,r,col,teeth=10,d=.05,hole=.42):
    with g.at(T(*c),FACING),g.use(METAL):
        out=[]
        for k in range(teeth):
            for f,q in((-.30,.82),(-.2,1),(.2,1),(.3,.82)): a=2*math.pi*(k+f)/teeth; out.append((r*q*math.cos(a),r*q*math.sin(a)))
        g.slab(out,-d/2,d/2,col,mix(col,INK,.25),.012); g.slab([(r*hole*math.cos(2*math.pi*k/24),r*hole*math.sin(2*math.pi*k/24)) for k in range(24)],d/2-.001,d/2+.012,mix(col,INK,.55))
def tower(g,p,w,d,h,col,rows,cols,lit=hexc('ffe27a'),cap=None,seed=1,turn=0):
    q=random.Random(seed)
    with g.at(T(p[0],p[1],0),RZ(turn)):
        with g.use(SATIN): g.box((0,0,h/2),(w,d,h),col,.018); g.box((0,0,h+.012),(w*1.08,d*1.08,.04),cap or mix(col,W,.25),.01)
        for r in range(rows):
            for c in range(cols):
                on=q.random()<.62; z=h*(.14+.78*r/max(1,rows-.3)); x=-w*.38+w*.76*c/max(1,cols-1) if cols>1 else 0
                with g.use(GLOSS,'glow' if on else 'paint'): g.box((x,-d/2-.002,z),(w*.62/cols,.014,h*.5/rows),lit if on else mix(col,INK,.5)); g.box((w/2+.002,-d*.38+d*.76*c/max(1,cols-1) if cols>1 else 0,z),(.014,d*.62/cols,h*.5/rows),mix(lit,col,.3) if on else mix(col,INK,.5))
def stack(g,p,r,h,col,band=RED,smoke=True):
    x,y=p; g.cyl((x,y,0),(x,y,h),r,col,r*.78,18,.012); g.cyl((x,y,h*.82),(x,y,h*.93),r*.88,band,r*.85,18)
    if smoke: puff(g,(x+.05,y,h+.10),.42,hexc('9a94aa')); puff(g,(x+.15,y,h+.22),.3,hexc('b6b0c4'))
def cogbase(g,col,seed):
    base(g,col,mix(col,INK,.45),seed); q=random.Random(seed)
    with g.use(MATTE): [g.box((x*.36,y*.36,.004),(.33,.33,.012),mix(col,W if (x+y)%2 else INK,.10),.004) for x in(-1,0,1) for y in(-2,-1,0,1)]
# ------------------------------------------------------------------ what every playground has
def lot(g,O,top,side,inner=None,z=0.,k=.93):
    """ground cut to the playground's own shape"""
    with g.use(MATTE,'flat'):
        g.slab(O,-.02,z,top,side)
        if inner: g.slab([(x*k,y*k) for x,y in O],z,z+.005,inner,top)
def oval(cx,cy,rx,ry,n=40,wob=0,a0=0,a1=360): return [(cx+rx*math.cos(t)*(1+wob*math.sin(5*t)),cy+ry*math.sin(t)*(1+wob*math.sin(4*t+1))) for t in [math.radians(a0+(a1-a0)*k/n) for k in range(n if a1-a0>=360 else n+1)]]
def flat(g,O,col,z=.012,z0=.0):
    with g.use(MATTE,'flat'): g.slab(O,z0,z,col,mix(col,INK,.3))
def path(g,P,w,col,z=.01):
    with g.use(MATTE,'flat'): g.tube([(x,y,z) for x,y in curve(P,6)],w,col,8,flat=.06)
def arch(w,h,r=None,n=12): r=r or w; return [(-w,0),(w,0)]+[(w*math.cos(t),h+r*math.sin(t)) for t in [math.pi*k/n for k in range(n+1)]]
def gate(g,p,turn,wall,trim,roof,s=1.,wave=False,sign=None):
    """the tunnel to a street, in the playground's own style. The near ones show their backs, so they are low."""
    s*=.6 if abs(turn)==180 else 1.
    with g.at(T(p[0],p[1],0),RZ(turn),S(s)):
        with g.at(FACING):
            g.slab([(-.24,0),(.24,0),(.24,.27),(-.24,.27)],-.09,.1,wall,None,.01); g.slab(arch(.115,.1),.1,.115,INK); [g.slab([(x-.035,0),(x+.035,0),(x+.035,.3),(x-.035,.3)],.1,.14,trim,None,.01) for x in(-.2,.2)]
            g.slab([(-.15,.225),(.15,.225),(.13,.29),(-.13,.29)],.1,.135,sign or CREAM,None,.008)
            top=[(-.28+.56*i/12,.29+(.045*math.sin(i*math.pi/2) if wave else .1*math.sin(math.pi*i/12))) for i in range(13)]
            g.slab([(-.28,.25),(.28,.25)]+top[::-1],-.11,.13,roof,None,.01)
def bowl(g,p,s=1.,col=hexc('f3f3c8'),lid=hexc('7fd6e8'),hat=PURP):
    """the pet shop is a big fishbowl"""
    with g.at(T(p[0],p[1],0),S(s)):
        with g.at(ZU): g.lathe([(0,0),(.13,0),(.2,.07),(.22,.15),(.19,.22)],col,22); g.lathe([(.19,.22),(.15,.28),(.08,.315),(0,.32)],lid,22); g.lathe([(.2,.21),(.205,.235),(.18,.24)],W,22)
        [g.ball((x*.23,0,.14),(.07,.03,.06),col,12,8) for x in(1,-1)]; g.box((0,-.2,.07),(.1,.06,.13),hat,.01); g.ball((.05,-.12,.25),(.05,.03,.03),ORG,10,8); g.ball((0,0,.34),.035,hat,10,8)
def tent(g,p,a,b,roof,s=1.):
    """the round shop with striped sides that lean out"""
    with g.at(T(p[0],p[1],0),S(s),ZU):
        g.lathe([(0,0),(.12,0),(.15,.06),(.23,.26)],lambda i,j:a if j%4<2 else b,24); g.lathe([(.23,.26),(.265,.26),(.17,.31),(.1,.33),(.085,.4),(.05,.42),(0,.42)],lambda i,j:roof if i!=1 else mix(roof,W,.15),20)
        g.box((0,.05,.15),(.1,.1,.03),WOOD2,.01)
def party(g,p,a,s=1.):
    """the striped cone and balloons at the party gate"""
    with g.at(T(p[0],p[1],0),S(s)):
        with g.at(ZU): g.lathe([(0,0),(.14,0),(.112,.08),(.084,.16),(.056,.24),(.028,.32),(0,.38)],lambda i,j:a if i%2 else W,18)
        for x,z,c in((.17,.3,RED),(.24,.24,YEL),(.13,.4,BLUE)): g.cyl((.12,0,.02),(x,0,z),.006,W,n=5); g.ball((x,0,z+.04),(.05,.045,.06),c,12,10)
def trolley(g,p,turn=0,s=1.,shed=hexc('4a3a46'),aw=(RED,W)):
    with g.at(T(p[0],p[1],0),RZ(turn),S(s)):
        g.box((0,.06,.12),(.46,.16,.24),shed,.01); g.box((0,-.1,.02),(.5,.18,.03),WOOD,.005); [g.box((-.2+.067*k,-.03,.25),(.066,.14,.025),aw[k%2],.004) for k in range(7)]
        g.box((0,-.08,.1),(.26,.1,.09),RED,.02); g.box((0,-.08,.17),(.2,.09,.05),YEL,.01); g.box((0,-.08,.205),(.24,.11,.02),RED,.008)
def hq(g,p,wall,roof,s=1.):
    """Toon Headquarters, with its telescope and gadgets on top"""
    with g.at(T(p[0],p[1],0),S(s)):
        with g.at(ZU): g.lathe([(0,0),(.17,0),(.2,.13),(.2,.17)],wall,8); g.lathe([(.25,.16),(.25,.19),(.1,.27),(0,.27)],roof,8)
        g.box((0,-.17,.08),(.1,.04,.15),INK,.01); g.box((0,-.19,.2),(.19,.03,.07),YEL,.01); g.cyl((-.04,0,.26),(-.04,0,.36),.02,DARK,n=8); g.cyl((-.12,0,.32),(.1,-.02,.45),.035,STEEL,.05,12); g.ball((.08,.05,.31),.04,GOLD,10,8)
def row(g,x0,x1,y,cols,h=.2,d=.12,q=None):
    q=q or random.Random(5); n=len(cols); w=(x1-x0)/n
    for k,c in enumerate(cols): hh=h*q.uniform(.85,1.25); g.box((x0+w*(k+.5),y,hh/2),(w*.98,d,hh),c,.01); [g.box((x0+w*(k+.5)+dx*w,y-d/2,hh*.62),(w*.2,.015,hh*.28),mix(c,W,.7),.004) for dx in(-.24,.24)]
# ------------------------------------------------------------------ playgrounds, laid out like the real ones
@place
def toontown_central(g):
    P=[(-.98,.08),(-.93,-.28),(-.62,-.5),(-.22,-.5),(.0,-.68),(.5,-.78),(.9,-.62),(.96,-.34),(.8,-.2),(.8,.2),(.98,.36),(.92,.62),(.5,.76),(.08,.72),(-.12,.5),(-.55,.52),(-.86,.38)]
    C=[p[:2] for p in curve(P,4,True)]; lot(g,C,hexc('f0d6a0'),hexc('d8693a'),hexc('92cf55'))
    for i in range(0,len(C),2): x,y=C[i]; g.box((x,y,.03),(.05,.05,.06),hexc('e0733c'),.008)
    flat(g,oval(.34,.0,.46,.4,8),hexc('f4dfae')); flat(g,oval(.34,.0,.4,.34,8),hexc('e8cc92'),.016)
    # the crescent pond, its bridge and the red gazebo
    flat(g,oval(-.52,.02,.25,.26),WATER,.014); flat(g,oval(-.43,.0,.15,.15),hexc('92cf55'),.02); g.box((-.74,.02,.05),(.16,.08,.03),WOOD,.01)
    with g.at(T(-.42,.0,.02)): g.cyl((0,0,0),(0,0,.04),.12,W,n=8); g.cyl((0,0,.04),(0,0,.12),.075,CREAM,n=8); cone(g,(0,0),.14,.1,RED,8,.12)
    # Toon Hall in front, the green Gag Shop behind it, red Toon HQ beside them
    with g.at(T(-.02,.2,0),RZ(8)): hq(g,(0,0),RED,RED,1.05)
    with g.at(T(.56,.34,0),S(1.1)): g.box((0,0,.13),(.42,.18,.26),hexc('8fd23c'),.015); [g.cyl((x,-.1,0),(x,-.1,.24),.022,hexc('c9ee6a'),n=10) for x in(-.18,.18)]; g.box((0,-.02,.28),(.48,.26,.05),hexc('5fae2c'),.012); g.box((0,-.11,.35),(.3,.03,.1),YEL,.01); g.box((0,-.095,.1),(.13,.02,.18),INK)
    with g.at(T(.34,-.18,0),S(1.3)):
        g.box((0,0,.15),(.42,.24,.3),hexc('f7d68c'),.015); g.box((0,-.03,.02),(.52,.34,.04),hexc('fff0c4'),.01); [g.cyl((x,-.16,.04),(x,-.16,.27),.024,W,n=10) for x in(-.18,-.08,.08,.18)]
        gable(g,.46,.34,.28,.17,hexc('e8b65c'),.03); g.box((0,-.122,.12),(.09,.02,.2),WOOD2,.005); g.box((0,.02,.46),(.13,.13,.14),hexc('f7d68c'),.01); cone(g,(0,.02),.12,.14,hexc('d8693a'),12,.53); g.cyl((0,-.05,.47),(0,-.06,.47),.042,W,n=16); flag(g,(0,.02,.65),.16,BLUE,.7)
    g.box((.86,.05,.1),(.13,.24,.2),hexc('a8452c'),.01); g.box((.86,.05,.22),(.17,.28,.05),hexc('7a2f22'),.01)
    # the black tunnel to the Speedway
    with g.at(T(.1,.68,0),RZ(-14),FACING): g.slab(arch(.23,.03,.2),-.18,.12,hexc('4a4a58'),None,.02); g.slab(arch(.15,.02,.13),.12,.13,INK); g.slab([(-.2,.2),(.2,.2),(.2,.3),(-.2,.3)],.1,.13,YEL,None,.01)
    gate(g,(-.42,.5),4,hexc('f4d79a'),RED,hexc('d8b070')); gate(g,(-.9,.1),66,hexc('f4d79a'),RED,hexc('d8b070'),.85); gate(g,(.04,-.62),180,hexc('f4d79a'),RED,hexc('d8b070'),.95)
    tent(g,(.72,.6),PINK,W,hexc('b87f62'),.95); bowl(g,(-.76,.38),.8); party(g,(.6,-.62),RED,.95); trolley(g,(-.68,-.4),-16,.85)
    with g.at(T(.76,-.44,0)): g.cyl((0,0,0),(0,0,.05),.1,INK,n=8); g.cyl((0,0,.05),(0,0,.06),.075,WATER,n=8)
    [tree(g,p,s) for p,s in(((.36,.62),.8),((.93,.42),.8),((-.28,-.36),.85),((-.2,.36),.75),((.9,-.24),.75))]
@place
def donalds_dock(g):
    lot(g,oval(0,0,.98,.78,40,.025),hexc('5cc44a'),hexc('d8693a')); 
    with g.use(MATTE): [g.box((.95*math.cos(a),.75*math.sin(a),.05),(.04,.04,.1),hexc('e07a48'),.006) for a in [math.radians(20+140*k/16) for k in range(17)]]
    P=[p[:2] for p in curve([(-.72,.02),(-.6,-.42),(.0,-.5),(.62,-.38),(.74,.02),(.56,.26),(.2,.3),(.14,.62),(-.12,.62),(-.14,.32),(-.5,.34)],5,True)]
    flat(g,[(x*1.07,y*1.07) for x,y in P],hexc('ffdf94'),.012); flat(g,P,hexc('2f8fe8'),.02)
    # the boardwalk round the front
    for k in range(27):
        a=math.radians(172+196*k/26); x,y=.83*math.cos(a),.62*math.sin(a)-.0; g.at(T(x,y,.06),RZ(math.degrees(math.atan2(.62*math.cos(a),-.83*math.sin(a))))).__enter__(); g.box((0,0,0),(.125,.2,.035),hexc('e8925a') if k%2 else hexc('d67a44'),.006); g.box((0,.09,-.04),(.03,.03,.1),WOOD2); g.__exit__()
    with g.use(MATTE): [g.tube(curve([(x-.05,y,.024),(x,y+.012,.024),(x+.05,y,.024)],3),.007,W,5) for x,y in((-.4,-.2),(.1,-.3),(-.2,.14),(.35,.12),(-.45,.08))]
    flat(g,oval(-.12,-.06,.17,.11),hexc('ffdf94'),.035); flat(g,oval(-.12,-.06,.12,.075),hexc('5cc44a'),.045); palm(g,(-.13,-.05),1.15)
    # the pier and the boat with the blue cabin
    for k in range(4): g.box((.72-.08*k,-.06,.06),(.075,.13,.03),hexc('e8925a') if k%2 else hexc('d67a44'),.005)
    with g.at(T(.3,-.12,.0),RZ(-10),S(1.45)):
        Q=[(-.22,0),(-.17,-.085),(.14,-.085),(.3,.0),(.14,.085),(-.17,.085)]; g.slab(Q,.02,.13,W,W,.02); g.slab([(x*1.03,y*1.06) for x,y in Q],.125,.15,hexc('ffe08a'),hexc('ffe08a')); g.box((-.05,0,.2),(.2,.13,.12),hexc('2f5fe0'),.02); g.box((-.05,0,.27),(.25,.17,.03),NAVY,.01); g.cyl((-.05,0,.28),(-.05,0,.39),.035,YEL,n=12); g.cyl((-.05,0,.36),(-.05,0,.4),.042,RED,n=12); [g.cyl((-.11+.06*k,-.068,.2),(-.11+.06*k,-.074,.2),.02,W,n=10) for k in range(3)]
    # white tunnels with red tile roofs
    for p,t in(((-.86,.02),68),((.88,.04),-68),((-.36,-.7),180)):
        with g.at(T(p[0],p[1],0),RZ(t),S(.6 if t==180 else .9)): g.box((0,.03,.16),(.42,.2,.32),W,.01); gable(g,.44,.26,.3,.14,hexc('d85238'),.03); g.at(FACING).__enter__(); g.slab(arch(.1,.1),.07,.085,INK); [g.slab([(x-.03,0),(x+.03,0),(x+.03,.3),(x-.03,.3)],.07,.1,SKY) for x in(-.17,.17)]; g.__exit__()
    # the log tunnel to Acorn Acres, in the trees
    house(g,(-.3,.7),.34,.2,.17,hexc('b8743c'),hexc('8a4f26'),4,win=0,door=INK); pine(g,(-.54,.68),1.2); pine(g,(-.08,.76),1.05)
    tent(g,(-.6,.5),PINK,CREAM,hexc('2fb08a'),1.); party(g,(.5,.52),GRN,1.05); hq(g,(.02,.64),hexc('8fb8d8'),hexc('5a86b8'),.8); bowl(g,(.52,-.62),.95,PINK,hexc('8fe0ea'),hexc('2fb08a')); trolley(g,(.08,-.72),0,.9,hexc('4a3a46'),(hexc('2fb08a'),W))
    row(g,-.9,-.62,-.36,(hexc('d86a4a'),hexc('6fb8c8')),.2); [palm(g,p,s) for p,s in(((.76,.36),1.1),((.24,.56),.95),((-.84,.36),1.))]
@place
def the_brrrgh(g):
    lot(g,oval(0,-.02,.98,.76,40,.03),SNOW,hexc('8fb8e0'))
    with g.use(MATTE):     # the snowy hills behind
        for x,y,r,h in((.28,.7,.32,.4),(.66,.56,.34,.5),(.0,.74,.24,.26)): g.ball((x,y,-.06),(r,r*.6,h),SNOW,20,12)
    # the slate street along the left, lined with ice block buildings
    flat(g,[(-.95,.1),(-.95,-.2),(-.66,-.56),(-.2,-.72),(-.05,-.56),(-.42,-.34),(-.62,-.05),(-.42,.3),(-.02,.44),(-.1,.62),(-.55,.56)],hexc('8aa8c8'),.012)
    I=(hexc('6fc0ea'),hexc('9ad8f5'),hexc('58a8dc'),hexc('b5e6ff')); row(g,-.62,-.36,.58,I[:2],.26); row(g,.06,.28,.6,I[2:],.22)
    with g.at(T(-.82,.36,0),RZ(40)): row(g,-.2,.2,0,(I[2],hexc('2fb0a4'),I[1]),.28)
    for p,t,s in(((-.16,.6),0,1.15),((-.9,-.02),68,.95),((-.34,-.64),180,1.)): gate(g,p,t,hexc('9ad8f5'),hexc('5a9ed8'),hexc('c8ecff'),s); [g.at(T(p[0],p[1],.33*s)).__enter__(),g.ball((0,.0,0),(.2*s,.12*s,.045*s),SNOW,14,8),g.__exit__()]
    trolley(g,(-.78,-.38),-24,.85,hexc('2f6a78'),(hexc('2fb0a4'),W))
    # the skating pond: a ring of ice with a snowy middle and open water
    flat(g,oval(.32,-.06,.44,.27,16),hexc('9ce0ee'),.014); flat(g,oval(.46,-.02,.2,.12,14),SNOW,.022); flat(g,oval(.1,-.1,.14,.09,14),hexc('2f8fd0'),.02); flag(g,(.46,-.02,.02),.16,BLUE,.7)
    [g.box((.1+x,-.1+y,.03),(.05,.03,.02),WOOD) for x,y in((-.13,0),(.13,0),(0,.085),(0,-.085))]
    tent(g,(.62,.34),PURP,W,hexc('2fa090'),1.15); hq(g,(.42,-.52),hexc('5ac4d8'),hexc('a8e8f4'),1.1); party(g,(.8,-.3),hexc('4a9ae0'),.95); bowl(g,(.86,.04),.75,hexc('c8f0f8'),hexc('7fd6e8'),BLUE)
    for z,r in((.07,.075),(.175,.055),(.26,.04)): g.ball((-.24,.06,z),r,W,16,10)
    g.cyl((-.24,.02,.26),(-.24,-.05,.255),.012,ORG,.002,8); g.cyl((-.24,.06,.29),(-.24,.06,.36),.034,INK,n=14); g.cyl((-.24,.06,.288),(-.24,.06,.3),.055,INK,n=14)
    [pine(g,p,s,hexc('2f8f7a'),True) for p,s in(((.9,.36),1.1),((.36,.52),1.),((-.62,.2),.8),((.78,-.58),.8),((.06,-.66),.7),((-.5,-.28),.7))]
@place
def minnies_melodyland(g):
    lot(g,[(-.97,-.5),(-.6,-.74),(.62,-.74),(.98,-.6),(.98,.62),(.6,.74),(-.6,.72),(-.97,.45)],hexc('f0a27a'),hexc('b8604a'),hexc('f7b48c'))
    # the round piano, with the fishing pond in its middle
    flat(g,oval(-.18,-.14,.56,.44,48),W,.016)
    for k in range(24):
        if k%6 in(0,1,3,4): a=2*math.pi*(k+.5)/24; b=math.pi*.027; flat(g,[(-.18+r*math.cos(a+s*b),-.14+r*.785*math.sin(a+s*b)) for r,s in((.24,-1),(.47,-1),(.47,1),(.24,1))],INK,.024)
    flat(g,oval(-.18,-.14,.21,.165,24),hexc('3fb4ee'),.03)
    # the wall of sheet music
    M=[(-.84,-.02),(-.7,.24),(-.42,.36),(.26,.36)]
    for (a,b),(c,d) in zip(M,M[1:]):
        L=math.hypot(c-a,d-b); g.at(T((a+c)/2,(b+d)/2,0),RZ(math.degrees(math.atan2(d-b,c-a)))).__enter__(); g.box((0,0,.09),(L,.05,.18),hexc('fff3b8'),.006); [g.box((0,-.027,.05+.035*k),(L,.006,.01),HOT) for k in range(3)]; n=max(1,int(L/.17))
        for k in range(n): x=-L/2+L*(k+.5)/n; g.ball((x,-.035,.07),(.024,.012,.018),PURP,10,8); g.cyl((x+.02,-.035,.07),(x+.02,-.035,.15),.006,PURP,n=6)
        g.__exit__()
    # back street, horns, keyboard and drums
    row(g,-.66,-.36,.58,(PINK,hexc('9ab8f0')),.24); row(g,.12,.46,.58,(hexc('f6d878'),PINK),.22)
    for p,t in(((-.12,.6),0),((-.92,.12),68),((.18,-.68),180)): gate(g,p,t,hexc('e8a0e0'),YEL,PURP,1.05,True,PINK)
    for k in range(10): g.box((.68,-.42+.08*k,.03),(.3,.076,.03),W,.004)
    [g.box((.74,-.38+.08*k,.052),(.17,.034,.03),INK,.004) for k in range(9) if k%7 not in(2,6)]
    for x,y,r in((.72,.3,.13),(.68,-.44,.13),(.8,.02,.095),(.62,-.13,.08)): g.cyl((x,y,.05),(x,y,.17),r,HOT,n=22); g.cyl((x,y,.165),(x,y,.185),r*1.07,CREAM,n=22,bev=.008)
    for y,s in((.5,-1),(-.62,1)):
        with g.use(METAL),g.at(aim((.92,y*.9,.1),(.3,y+.02*s,.32))): g.lathe([(.0,0),(.03,0),(.035,.2),(.055,.38),(.1,.5),(.19,.58),(.2,.585),(.17,.56),(.08,.48),(0,.44)],lambda i,j:GOLD if i<6 else hexc('a8650e'),24)
    with g.at(T(.4,.08,0)): g.box((0,0,.14),(.3,.17,.24),hexc('f2d84a'),.05); g.box((0,-.09,.1),(.2,.02,.09),PURP,.01); g.box((0,-.09,.19),(.22,.02,.04),W,.006); g.cyl((-.05,0,.26),(-.05,0,.34),.018,DARK,n=8); g.cyl((-.13,0,.31),(.08,0,.42),.03,STEEL,.045,12)
    tent(g,(-.76,-.48),hexc('c65ad0'),W,hexc('9a5a9e'),1.); party(g,(-.84,-.14),PURP,.75); bowl(g,(-.36,-.66),.75,hexc('e4f0b0')); trolley(g,(-.78,.48),20,.8);
@place
def daisy_gardens(g):
    lot(g,oval(0,.0,.98,.78,40,.03),hexc('4fae3c'),hexc('b87c42'),hexc('62c44a'))
    H,H2=hexc('2f8f35'),hexc('3fa845')
    def hedge(P,w=.045,h=.1,c=H):
        P=curve(P,5); g.use(MATTE).__enter__(); g.tube([(x,y,h*.45) for x,y in P],w,c,8,sec=[(-1,-1),(1,-1),(1,.9),(.7,1.25),(-.7,1.25),(-1,.9)]); g.__exit__()
    # tall hedge walls at the back, dirt street in front
    with g.use(MATTE): [g.ball((.93*math.cos(a),.72*math.sin(a),.06),(.13,.1,.16+.05*(k%2)),H if k%2 else H2,12,8) for k,a in enumerate([math.radians(-12+204*k/22) for k in range(23)])]
    flat(g,[(-.86,-.36),(-.5,-.44),(.0,-.5),(.5,-.44),(.86,-.36),(.72,-.62),(.3,-.8),(-.3,-.8),(-.72,-.62)],hexc('d09a58'),.014)
    # the maze, with the daisy in the middle
    for r,a,b in((.2,30,150),(.2,210,330),(.36,-60,70),(.36,110,240),(.53,15,75),(.53,105,165),(.53,195,255),(.53,285,345),(.7,150,215),(.7,-35,30)): hedge([(r*1.18*math.cos(math.radians(a+(b-a)*k/7)),.0+r*.68*math.sin(math.radians(a+(b-a)*k/7))) for k in range(8)])
    with g.at(T(0,0,.06)):
        g.cyl((0,0,-.05),(0,0,.0),.05,LEAF,n=10)
        for k in range(12): a=2*math.pi*k/12; g.ball((.16*math.cos(a),.13*math.sin(a),.05),(.075,.05,.03),W if k%2 else CREAM,10,8)
        g.ball((0,0,.08),(.085,.075,.05),YEL,16,10)
    pond(g,(-.4,.42),.17,8); tent(g,(-.7,.4),hexc('c65ad0'),W,hexc('9a5aa8'),1.05); bowl(g,(-.36,.62),.9,hexc('e4f0b0')); hq(g,(.48,.42),hexc('d03ac0'),hexc('e85ad8'),1.15)
    with g.at(T(.06,.64,0)):
        g.at(FACING).__enter__(); g.slab([(-.22,0),(.22,0),(.22,.32),(0,.4),(-.22,.32)],-.06,.08,H2,None,.02); g.slab(arch(.11,.12),.08,.095,INK); g.slab([(-.14,.25),(.14,.25),(.12,.32),(-.12,.32)],.08,.12,PINK,None,.01); g.__exit__(); [g.ball((x,-.1,z),.028,c,8,6) for x,z,c in((-.17,.06,W),(-.16,.15,HOT),(-.17,.24,W),(.17,.06,HOT),(.16,.15,W),(.17,.24,HOT))]
    for x,t in((-.68,205),(.72,155)): gate(g,(x,-.52),t,H2,WOOD,H,1.,True)
    trolley(g,(-.14,-.66),0,1.05,hexc('5a3a2a')); party(g,(.36,-.62),hexc('c65ad0'),1.1)
    [ (g.cyl((x,y,0),(x,y,.09),.01,LEAF,n=6),g.ball((x,y,.1),(.045,.04,.02),ORG,10,8),g.ball((x,y,.115),.018,YEL,8,6)) for x,y in((-.62,.12),(.72,.18),(.3,-.38),(-.32,-.38),(.26,.44))]
    [tree(g,p,s,hexc('8fd04a')) for p,s in(((.74,-.12),1.),((-.74,-.16),.95),((.2,.36),.7))]
@place
def acorn_acres(g):
    lot(g,oval(0,0,.98,.76,40,.02),hexc('3f9a3c'),hexc('8f5c30'),hexc('74c850'))
    with g.use(MATTE): [g.ball((.95*math.cos(a),.73*math.sin(a),.03),(.09,.07,.09+.03*(k%3)),(DLEAF,LEAF,hexc('55a83a'))[k%3],10,8) for k,a in enumerate([2*math.pi*k/34 for k in range(34)]) if math.sin(a)>-.35 or k%2]
    # the winding river, its bridges and the sandy paths
    path(g,[(.9,.36),(.55,.32),(.0,.4),(-.36,.3),(-.62,.02),(-.3,-.24),(.3,-.36),(.62,-.2),(.7,.06),(.9,.2)],.085,WATER,.008); path(g,[(-.92,-.02),(-.62,.2),(-.2,.16),(.16,.02),(.44,.2),(.78,.42)],.045,hexc('f0e09a'),.02); path(g,[(-.92,-.02),(-.5,-.3),(-.1,-.1),(.16,.02),(.2,-.26),(-.02,-.6)],.045,hexc('f0e09a'),.02)
    for x,y,t in((-.5,.18,30),(-.42,-.2,-35),(.56,.31,20),(.14,-.33,80)): g.at(T(x,y,.05),RZ(t)).__enter__(); g.box((0,0,0),(.2,.1,.03),WOOD,.01); [g.box((0,s*.05,.03),(.2,.014,.04),WOOD2) for s in(1,-1)]; g.__exit__()
    # the dark gazebo in the middle
    with g.at(T(.16,.04,0)): g.cyl((0,0,0),(0,0,.05),.2,WOOD2,n=8); [g.cyl((.15*math.cos(a),.15*math.sin(a),.05),(.15*math.cos(a),.15*math.sin(a),.18),.016,WOOD,n=6) for a in [math.pi*k/3 for k in range(6)]]; cone(g,(0,0),.24,.16,hexc('6e4226'),8,.18); g.ball((0,0,.35),.03,GOLD,10,8)
    # log lodges with pines, and the way to MiniGolf
    for p,t,s in(((.72,.52),-18,1.15),((-.0,-.64),180,.95)): house(g,p,.36*s,.24*s,.17*s,hexc('d08a48'),hexc('a8542c'),t,.14*s,INK,0); pine(g,(p[0]-.27*s,p[1]+.03),1.2*s); pine(g,(p[0]+.27*s,p[1]+.05),1.1*s)
    gate(g,(-.88,.06),64,hexc('d08a48'),W,RED,.95); pond(g,(.58,-.5),.14,5)
    for x,y in((-.22,-.02),(.42,-.12),(-.12,.28)): g.box((x,y,.07),(.13,.07,.02),ORG,.005); g.box((x,y,.035),(.04,.05,.07),WOOD2); [g.box((x,y+d,.04),(.13,.025,.015),ORG) for d in(-.065,.065)]
    with g.at(T(-.3,.62,0)): [g.ball((x,.0,z),r,c,12,8) for x,z,r,c in((-.14,.05,.13,STONE2),(.13,.05,.14,STONE2),(0,.16,.15,STONE))]; g.use(GLOSS,'glow').__enter__(); g.box((0,-.12,.1),(.12,.05,.24),ICE,.02); g.__exit__(); puff(g,(0,-.16,.02),.45)
    with g.at(T(.36,.2,0),S(.62)):     # an acorn, for the name
        with g.at(ZU): g.lathe([(0,.0),(.03,.015),(.1,.07),(.145,.16),(.15,.24),(.14,.27)],hexc('d8923c'),20); g.lathe([(.14,.25),(.178,.26),(.18,.3),(.15,.37),(.08,.42),(0,.435)],hexc('8a5428'),20)
        g.tube([(0,0,.42),(.02,0,.5)],.02,hexc('6e4220'),8)
AUTUMN=[hexc(c) for c in('f27f24','fbae35','e4522d','fcd24a','d9702a')]
@place
def acorn_oaks(g):
    """Acorn Acres, the autumn oak wood off Donald's Dock"""
    lot(g,oval(0,0,.98,.78,40,.02),hexc('6fb23c'),hexc('8f5c30'),hexc('8fd04e')); q=random.Random(9)
    for k in range(34):
        a=2*math.pi*k/34; r=q.uniform(.1,.14); front=math.sin(a)<-.35
        if min(abs((math.degrees(a)-t+180)%360-180) for t in(-2,182,270))<9 or(front and k%2): continue
        with g.use(MATTE): z=.06 if front else .15; g.ball((.92*math.cos(a),.72*math.sin(a),z),(r,r*.85,r*(.8 if front else 1.1)),AUTUMN[k%5],12,8)
    cob=hexc('f2d79a')
    for P in([(0,-.76),(0,0)],[(-.9,-.04),(0,-.06),(.9,-.04)],[(-.46,.44),(0,0),(.46,.44)],[(0,0),(0,.56)],[(-.62,-.38),(0,0),(.55,-.4)]): path(g,P,.055,cob,.014)
    flat(g,oval(0,0,.3,.24,24),cob,.018)
    # the Great Oak, its treehouse and the slide
    with g.at(T(0,.02,0),S(1.12)):
        with g.at(ZU),g.use(MATTE): g.lathe([(0,0),(.2,0),(.13,.07),(.1,.2),(.12,.36),(0,.4)],WOOD2,14)
        g.box((0,-.125,.09),(.1,.05,.14),INK,.03); [g.ball((x,-.155,.12),.018,W,8,6) for x in(-.022,.022)]
        g.cyl((0,0,.34),(0,0,.37),.27,WOOD,n=16); [g.cyl((.25*math.cos(a),.25*math.sin(a),.37),(.25*math.cos(a),.25*math.sin(a),.44),.012,WOOD2,n=6) for a in [2*math.pi*k/12 for k in range(12)]]
        g.cyl((0,0,.37),(0,0,.54),.16,CREAM,n=16); g.box((0,-.16,.44),(.08,.03,.13),GRN,.01); cone(g,(0,0),.23,.15,RED,18,.53)
        with g.use(MATTE):
            for k,(x,y,z,r) in enumerate(((-.27,.02,.76,.19),(.28,.04,.76,.19),(0,.12,.8,.24),(-.13,-.1,.83,.18),(.14,-.1,.84,.18),(0,.02,.97,.2))): g.ball((x,y,z),(r,r,r*.86),AUTUMN[(2,3,0,1,0,2)[k]],16,10)
        for x,y in((-.3,-.12),(.3,-.1),(.02,-.24)): g.ball((x,y,.62),.032,hexc('d8923c'),8,6); g.ball((x,y,.645),(.036,.036,.022),WOOD2,8,6)
        g.tube(curve([(.24,-.06,.38),(.34,-.1,.34),(.42,-.14,.14),(.54,-.18,.05)],6),.045,YEL,8,flat=.4)
    puff(g,(.68,-.2,.02),.4,AUTUMN[0])
    # the giant acorn, the mushroom, the leaf-roofed stump and the birdhouse
    with g.at(T(0,.6,0),S(1.05)):
        with g.at(ZU): g.lathe([(0,0),(.12,0),(.19,.1),(.19,.2)],hexc('e0a050'),18); g.lathe([(.18,.18),(.23,.2),(.22,.27),(.15,.35),(0,.4)],hexc('8a5428'),18)
        g.box((0,-.17,.09),(.09,.06,.16),BLUE,.02); star(g,(0,-.21,.29),.07)
    with g.at(T(-.5,.42,0),S(1.15)):
        with g.at(ZU): g.lathe([(0,0),(.12,0),(.1,.1),(.12,.2)],CREAM,16); g.lathe([(.1,.17),(.24,.18),(.23,.25),(.14,.34),(0,.37)],RED,20)
        g.box((0,-.11,.08),(.08,.04,.14),PURP,.02); [g.ball((x,y,z),(.035,.035,.022),W,8,6) for x,y,z in((0,-.19,.27),(-.14,-.1,.28),(.14,-.1,.28),(.03,-.07,.35))]
    with g.at(T(.5,.42,0),S(1.1)):
        g.cyl((0,0,0),(0,0,.22),.15,WOOD2,.12,14); g.box((0,-.13,.08),(.09,.05,.15),HOT,.02); [g.ball((.13*math.cos(a),.13*math.sin(a),.24),(.1,.1,.03),AUTUMN[k%5],8,6) for k,a in enumerate([math.pi*k/4 for k in range(8)])]; g.cyl((0,0,.24),(0,0,.34),.05,HOT,n=12)
    house(g,(-.64,-.3),.26,.2,.2,hexc('58a8dc'),RED,30,.17,GRN,0)
    trolley(g,(-.42,-.56),-20,.7,hexc('8a5428'),(AUTUMN[0],AUTUMN[3])); pond(g,(.62,-.42),.17,5); party(g,(.3,-.58),RED,.75)
    gate(g,(-.86,.06),70,WOOD,TAN,AUTUMN[0],.85); gate(g,(.86,.06),-70,WOOD,TAN,AUTUMN[1],.85)
    for k,(x,y) in enumerate(((-.36,.16),(.36,.2),(-.3,-.24),(.24,-.3),(-.22,.62),(.24,.6))): tree(g,(x,y),.9,AUTUMN[k%5])
@place
def goofy_speedway(g):
    lot(g,oval(0,0,.98,.78,40,.03),hexc('4fae3c'),hexc('6d6a80'),hexc('6cc84a'))
    # the far oval, ringed in blue and white, with Goofy's big kart rocket in it
    for k in range(36): flat(g,[(r*math.cos(t),.32+r*.62*math.sin(t)) for r,t in((.42,2*math.pi*k/36),(.52,2*math.pi*k/36),(.52,2*math.pi*(k+1)/36),(.42,2*math.pi*(k+1)/36))],hexc('2f5fd0') if k%2 else W,.02)
    flat(g,oval(0,.32,.17,.11,20),TAN,.014); g.cyl((0,.32,0),(0,.32,.09),.15,W,n=20,bev=.02); g.box((0,.32,.12),(.13,.26,.08),BLUE,.03); [g.cyl((s*.07,.32+y,.1),(s*.12,.32+y,.1),.055,INK,n=14) for s in(1,-1) for y in(-.09,.09)]
    with g.at(T(0,.32,.14),ZU): g.lathe([(0,0),(.05,0),(.065,.1),(.055,.24),(.03,.33),(0,.38)],lambda i,j:YEL if i<4 else RED,16)
    # the gate back to Toontown Central and its painted street
    row(g,-.6,-.24,.68,(YEL,CREAM,ORG),.2,.08); row(g,.24,.6,.68,(ORG,YEL,CREAM),.2,.08); gate(g,(0,.7),0,W,RED,W,1.1,False,YEL); [g.box((-.22+.055*k,.6,.33),(.054,.02,.05),INK if k%2 else RED) for k in range(9)]
    # the near oval, its trophy, and the tunnels to the tracks
    flat(g,oval(0,-.3,.44,.24,28),hexc('b8b4c4'),.012); flat(g,oval(0,-.3,.38,.2,28),hexc('6cc84a'),.018); flat(g,oval(0,-.3,.12,.07,16),TAN,.024); g.cyl((0,-.3,.02),(0,-.3,.07),.05,WOOD2,n=12)
    with g.use(METAL),g.at(T(0,-.3,.07),ZU): g.lathe([(0,0),(.025,0),(.02,.05),(.06,.1),(.075,.2),(.06,.19),(0,.1)],GOLD,16)
    for a,c in((172,DRED),(196,WOOD2),(220,DRED),(248,STEEL),(270,STONE2),(292,STEEL),(320,CREAM),(344,TAN),(8,CREAM)):
        t=math.radians(a); g.at(T(.68*math.cos(t),-.3+.42*math.sin(t),0),RZ(a+90)).__enter__(); g.at(FACING).__enter__(); g.slab(arch(.075,.03,.07),-.17,.12,c,None,.01); g.slab(arch(.05,.02,.05),-.18,-.17,INK); g.__exit__(); g.__exit__()
    g.box((0,.02,.04),(.2,.12,.05),STONE2,.01); [g.box((-.09+.045*k,-.02,.2),(.044,.02,.05),INK if k%2 else W) for k in range(5)]; [g.cyl((x,-.02,0),(x,-.02,.23),.012,W,n=6) for x in(-.11,.11)]
    with g.at(T(.32,.1,0),RZ(20),S(.8)): g.box((0,0,.08),(.26,.12,.06),RED,.025); g.box((.03,0,.12),(.09,.08,.05),INK,.01); [g.cyl((x,s*.06,.05),(x,s*.1,.05),.05,INK,n=14) for x in(-.09,.09) for s in(1,-1)]
    # the blimp
    g.ball((-.62,.24,.62),(.2,.1,.1),YEL,18,12); g.ball((-.62,.2,.62),(.1,.075,.06),RED,14,10); g.box((-.62,.24,.5),(.1,.05,.04),BLUE,.01); g.box((-.82,.24,.63),(.08,.02,.14),BLUE,.01)
    [tree(g,p,.7) for p in((-.9,.1),(.9,.2),(.76,.46))]
@place
def donalds_dreamland(g):
    lot(g,[(-.94,-.62),(.62,-.62),(.62,-.3),(.8,-.34),(.97,-.1),(.95,.16),(.8,.3),(.62,.24),(.62,.6),(-.94,.6)],hexc('4a3f9a'),hexc('2b2060'),hexc('5a4cb4'),k=.96)
    # the bed the whole playground sits on
    g.box((-.16,-.02,.06),(1.42,.66,.1),W,.02); Q=(PINK,YEL,hexc('8ab4ff'),hexc('8fe0a0'),PURP,ORG,hexc('6fd0e0'),HOT)
    for i in range(9):
        for j in range(5): g.box((-.36+.118*i,-.27+.125*j,.118),(.114,.121,.03),Q[(i*3+j*5)%8],.012)
    g.box((-.68,-.02,.15),(.34,.6,.13),hexc('fffbe0'),.055)
    for x in(-.94,.62):
        for y in(-.42,.4): g.cyl((x,y,0),(x,y,.36),.055,hexc('a8963a'),.04,12); g.ball((x,y,.4),.07,GOLD,14,10); g.ball((x,y,.16),.075,hexc('c8b44a'),12,8)
        g.box((x,-.01,.13),(.06,.8,.24),hexc('8a7a30'),.02)
    gate(g,(-.72,-.02),64,hexc('9a86f0'),YEL,PURP,.9); 
    # shops along the headboard side and the footlights side
    row(g,-.86,-.68,.52,(hexc('6a8a9a'),),.22); tent(g,(-.5,.5),HOT,W,hexc('c0503a'),.95); gate(g,(-.12,.54),0,hexc('b8a4f4'),YEL,PURP,1.05); bowl(g,(.24,.5),.85,hexc('d8ecf0')); row(g,.42,.58,.52,(hexc('4a9a6a'),),.28)
    gate(g,(-.04,-.56),180,hexc('b8a4f4'),YEL,PURP,1.); trolley(g,(.36,-.54),0,.9,hexc('2a2050'),(PURP,W)); row(g,-.86,-.36,-.54,(PINK,hexc('7a9ae8'),hexc('5ab0a8')),.17)
    # the jack-in-the-box, clock HQ and party gate on the quilt
    with g.at(T(.24,-.08,.13)): g.box((0,0,.08),(.2,.18,.16),PURP,.015); g.box((0,-.092,.08),(.12,.01,.1),YEL); g.tube([(.05*math.sin(k),.05*math.cos(k),.16+.012*k) for k in range(12)],.012,STEEL,6); g.ball((0,0,.35),.07,W,14,10); g.cyl((0,0,.4),(0,0,.45),.065,BLUE,n=14); g.cyl((0,-.06,.335),(0,-.13,.33),.03,ORG,.035,10)
    g.at(T(0,0,.12)).__enter__(); hq(g,(-.26,.12),PURP,hexc('6a5ad0'),.85); party(g,(.48,.14),hexc('6a5ad0'),.8); g.__exit__()
    # the pond off the foot of the bed
    flat(g,oval(.8,-.02,.13,.1),hexc('4fc4c0'),.02); [tree(g,p,.62,hexc('2f8a80')) for p in((.68,.18),(.92,.12),(.9,-.18),(.72,-.24))]
    with g.at(T(.7,.5,.78),FACING),g.use(GLOSS,'glow'):
        O=[(.2*math.cos(t),.2*math.sin(t)) for t in [math.radians(60+240*k/18) for k in range(19)]]; I=[(.096+.159*math.cos(t),.159*math.sin(t)) for t in [math.radians(285-210*k/16) for k in range(17)]]; g.slab(O+I[1:-1],-.03,.03,hexc('fff0a0'),hexc('ffd75a'),.004)
    [star(g,p,r) for p,r in(((-.5,.5,.82),.065),((.3,.5,.92),.055))]; [puff(g,p,s,c) for p,s,c in(((-.88,.66,.1),.9,hexc('b8a4f4')),((.4,.72,.12),.95,hexc('a48cf0')),((-.86,-.68,.02),.8,hexc('b8a4f4')),((.68,-.52,.02),.8,hexc('c8b8ff')))]
@place
def funny_farm(g):
    lot(g,oval(0,0,.98,.78,44,.02),hexc('6cb83c'),hexc('a86c34'),hexc('9cd850')); B,B2=hexc('d8845a'),CREAM
    # brick paths: a cross and a loop, with the fountain where they meet
    L=[(.62*math.cos(t),-.02+.42*math.sin(t)) for t in [2*math.pi*k/40 for k in range(41)]]
    with g.use(MATTE,'flat'):
        for w,c,z in((.075,B2,.006),(.055,B,.012)): g.tube([(x,y,z) for x,y in L],w,c,8,flat=.08); g.tube([(0,-.7,z),(0,.62,z)],w,c,8,flat=.08); g.tube([(-.9,-.02,z),(.9,-.02,z)],w,c,8,flat=.08)
    g.cyl((0,-.02,0),(0,-.02,.06),.14,STONE,n=20,bev=.01); g.cyl((0,-.02,.05),(0,-.02,.065),.11,WATER,n=20); g.cyl((0,-.02,.05),(0,-.02,.16),.025,STONE,n=10); g.ball((0,-.02,.19),(.05,.05,.03),ICE,10,8)
    # red barn tunnels on three sides
    for p,t,s in(((-.86,.0),64,1.),((.88,.0),-64,1.),((0,-.66),180,1.15)): gate(g,p,t,RED,W,hexc('b08a62'),s)
    with g.at(T(-.38,.5,0),RZ(12),S(1.1)):     # the big barn
        w,d=.36,.28; g.at(FACING).__enter__(); g.slab([(-w/2,0),(w/2,0),(w/2,.2),(w*.33,.33),(0,.41),(-w*.33,.33),(-w/2,.2)],-d/2,d/2,RED,DRED,.006); g.__exit__(); R=[(w/2+.03,.18),(w*.35,.345),(0,.435),(-w*.35,.345),(-w/2-.03,.18)]
        for a,b in zip(R,R[1:]): L2=math.hypot(b[0]-a[0],b[1]-a[1]); g.at(T((a[0]+b[0])/2,0,(a[1]+b[1])/2+.008),RY(-math.degrees(math.atan2(b[1]-a[1],b[0]-a[0])))).__enter__(); g.box((0,0,0),(L2+.015,d+.06,.026),hexc('6b7386'),.006); g.__exit__()
        g.box((0,-d/2-.005,.1),(.18,.015,.2),W,.004); g.box((0,-d/2-.012,.095),(.15,.015,.17),DRED); [g.cyl((-.07*s,-d/2-.02,.02),(.07*s,-d/2-.02,.17),.007,W,n=6) for s in(1,-1)]
    house(g,(.0,.62),.26,.18,.2,hexc('c98a52'),hexc('8a5530'),0,win=2)
    for x,y,c in((-.68,.42,RED),(.72,.36,BLUE),(-.58,.54,BLUE)):
        with g.at(T(x,y,0),ZU): g.lathe([(0,0),(.075,0),(.075,.16),(.075,.32)],lambda i,j:W if i%2 else hexc('e8dcc4'),16); g.lathe([(.082,.32),(.07,.37),(.03,.41),(0,.42)],c,16)
    tent(g,(.38,.48),RED,W,hexc('7a3a2a'),1.05); hq(g,(-.3,-.12),W,RED,.8); bowl(g,(.4,-.44),.95,W,hexc('7fd6e8'),RED); flat(g,oval(-.36,-.32,.2,.1,24),STONE,.02); flat(g,oval(-.36,-.32,.17,.08,24),WATER,.028)
    with g.at(T(.62,.62,0)):     # windmill
        [g.cyl((sx*.08,sy*.08,0),(sx*.025,sy*.025,.5),.012,WOOD,n=6) for sx in(1,-1) for sy in(1,-1)]
        for k in range(8): g.at(T(0,-.06,.52),RY(45*k+11)).__enter__(); g.box((0,0,.1),(.055,.012,.14),W if k%2 else YEL,.004); g.__exit__()
        g.ball((0,-.07,.52),.025,RED,10,8)
    with g.use(MATTE):
        for x0 in(-.34,.14):
            for j in range(3): [g.ball((x0+.045*i,.12+.06*j,.03),.024,(YEL,GRN,ORG)[j],8,6) for i in range(6)]
    for x,y,c in((.26,-.24,W),(.4,-.28,PINK),(-.5,.16,W)): g.ball((x,y,.075),(.075,.045,.05),c,14,10); g.ball((x-.075,y-.01,.1),.035,c,10,8); [g.cyl((x+a,y+b,0),(x+a,y+b,.05),.011,INK if c==W else HOT,n=6) for a in(-.04,.04) for b in(-.025,.025)]; [g.ball((x+a,y-.035,.09),.018,INK,8,6) for a in((-.01,.04) if c==W else ())]
    [tree(g,(.9*math.cos(a),.68*math.sin(a)),.75+.2*(k%3),(LEAF,hexc('8fc43a'),GRN)[k%3]) for k,a in enumerate([math.radians(d) for d in(24,40,140,156,204,226,248,292,314,336)])]
@place
def minigolf(g):
    lot(g,oval(0,0,.98,.78,44,.02),hexc('3f9a3c'),hexc('8f6a38'),hexc('74cc4c')); D=hexc('d88a48')
    for P in([(0,.42),(-.3,.3),(-.52,.0),(-.8,-.04)],[(0,.42),(.34,.26),(.56,.02),(.8,.06)],[(0,.42),(.02,.1),(-.1,-.2),(-.08,-.6)]): path(g,P,.07,D,.012)
    flat(g,oval(0,.4,.3,.15),D,.016)
    # the clubhouse with the giant golf ball on its red roof
    with g.at(T(0,.6,0)):
        g.box((0,0,.13),(.6,.24,.26),CREAM,.015); [g.cyl((x,-.15,0),(x,-.15,.22),.022,BLUE,n=10) for x in(-.26,-.15,.15,.26)]; g.box((0,-.13,.1),(.16,.02,.2),INK,.01); gable(g,.62,.32,.24,.13,RED,.03); g.box((0,-.17,.29),(.34,.03,.1),YEL,.012)
        c=(0,.02,.5); r=.17; g.ball(c,r,W,24,16)
        for i in range(46): z=1-2*(i+.5)/46; a=math.pi*(1+5**.5)*i; q=math.sqrt(1-z*z); o=(q*math.cos(a),q*math.sin(a),z); g.at(aim(add(c,sc(o,r*.985)),add(c,sc(o,2*r)))).__enter__(); g.lathe([(r*.14,.0045),(0,.0045)],hexc('b8c4dc'),8); g.__exit__()
    # huts over the three courses
    for x,y,t in((-.78,-.02,64),(.8,.08,-64),(-.08,-.62,180)):
        for k in(-1,0,1): a=math.radians(t); house(g,(x+k*.17*math.cos(a),y+k*.17*math.sin(a)),.15,.15,.13,hexc('d8a060'),hexc('8a4f26'),t if t!=180 else 0,win=0,door=INK)
        if abs(x)>.5: flag(g,(x*.76,y+.16,0),.2,RED,.8)
    # the grey gate to Bossbot HQ
    with g.at(T(.58,-.5,0),RZ(-150)): g.box((0,0,.12),(.42,.14,.24),hexc('5a5866'),.01); [ (g.box((x,0,.17),(.12,.17,.34),hexc('4a4856'),.01),cone(g,(x,0),.11,.18,INK,4,.34)) for x in(-.18,.18)]; g.at(FACING).__enter__(); g.slab(arch(.075,.08),.07,.09,INK); g.slab([(-.08,.2),(.08,.2),(.08,.3),(-.08,.3)],.07,.1,hexc('8a8898')); g.__exit__()
    with g.at(T(.0,.33,0)): g.cyl((0,0,0),(0,0,.05),.045,STONE,n=12); g.ball((0,0,.09),(.03,.03,.05),GOLD,10,8)
    flat(g,oval(.3,-.14,.17,.1),hexc('b4f07a'),.02); flag(g,(.34,-.12,.02),.3,RED,.95); flat(g,oval(-.4,-.3,.13,.08),hexc('ffe6a6'),.02); g.ball((.22,-.2,.05),.03,W,10,8)
    q=random.Random(4); [pine(g,p,q.uniform(.6,.9)) for p in((-.4,.3),(.44,.36),(-.5,-.42),(.2,-.5),(.62,.32),(-.6,.3),(.12,.12),(-.28,.02))]; [tree(g,(.92*math.cos(a),.7*math.sin(a)),.75,LEAF if k%2 else GRN) for k,a in enumerate([math.radians(d) for d in(24,40,140,158,212,230,246,285,300,340)])]
# ------------------------------------------------------------------ Cog headquarters
def drums(g,L,col=hexc('9a94a8')): [ (g.cyl((x,y,0),(x,y,.13),.055,col,n=14,bev=.008),g.cyl((x,y,.055),(x,y,.075),.059,mix(col,INK,.4),n=14)) for x,y in L]
@place
def sellbot_hq(g):
    lot(g,oval(0,0,.98,.78,40,.04),hexc('4c4858'),hexc('2c2838'),hexc('5c5768'))
    # the crater in the junk yard
    with g.at(T(0,-.24,0)): g.use(MATTE).__enter__(); g.at(S(1,.62,1)).__enter__(); g.at(ZU).lathe([(.46,0),(.38,.05),(.3,.045),(.18,.012),(0,.01)],lambda i,j:hexc('6a6478') if i==0 else hexc('3c3848')); g.__exit__(); g.__exit__(); g.__exit__()
    # the skyscraper, lit from below
    for x,w,h,c in((0,.5,1.15,hexc('6e6880')),(-.32,.22,.72,hexc('5e586e')),(.32,.22,.72,hexc('5e586e'))): g.cyl((x,.46,0),(x,.46,h),w*.6,c,w*.42,4*4)
    for x in(-.2,-.07,.07,.2):
        g.use(GLOSS,'glow').__enter__(); g.at(FACING).__enter__(); g.slab([(x-.02,.22),(x+.02,.22),(x*1.1+.05,.78+.1*(abs(x)<.1)),(x*1.1-.05,.78+.1*(abs(x)<.1))],-.12,-.115,hexc('e8f07a')); g.__exit__(); g.__exit__()
    cone(g,(0,.46),.22,.2,hexc('4a4458'),16,1.15); g.cyl((0,.46,1.33),(0,.46,1.46),.012,STEEL,n=6); gear(g,(0,.16,.62),.16,RED,10)
    [g.box((0,.2-.05*k,.13-.035*k),(.8-.0*k,.12,.05),mix(hexc('b4aec0'),INK,.06*k),.006) for k in range(4)]; g.box((0,.22,.2),(.36,.1,.1),INK,.01); [g.box((s*.42,.16,.16),(.14,.2,.32),hexc('8a8498'),.012) for s in(1,-1)]
    drums(g,((-.62,-.1),(-.72,-.02),(-.58,.02),(.6,-.3),(.7,-.36),(.72,-.24),(.3,-.6),(-.34,-.58))); q=random.Random(7)
    for x,y in((-.66,-.28),(-.56,-.4),(.72,-.08),(.56,-.46),(.8,.06)): a=q.uniform(0,3); g.cyl((x-.16*math.cos(a),y-.1*math.sin(a),.03),(x+.16*math.cos(a),y+.1*math.sin(a),.12),.02,hexc('b8b2c4'),n=6)
    for x,y in((-.82,.34),(.84,.38)): [g.cyl((x+a,y+b,0),(x+a*.6,y+b*.6,.34),.01,STEEL,n=5) for a in(-.06,.06) for b in(-.05,.05)]; g.cyl((x,y,.33),(x,y,.47),.085,hexc('8a7484'),n=14); cone(g,(x,y),.1,.08,DRED,14,.47)
    gate(g,(0,-.68),180,hexc('9a94a8'),STEEL,hexc('7a7488'),.95); gate(g,(.86,.12),-64,hexc('9a94a8'),STEEL,hexc('7a7488'),.8)
@place
def cashbot_hq(g):
    lot(g,[(-.96,-.7),(.96,-.7),(.96,.66),(-.96,.66)],hexc('5c6460'),hexc('2f3a36'),hexc('767c74'),k=.95)
    # the great window wall with its gold dollar seals
    g.box((0,.56,.36),(1.7,.12,.72),hexc('6a5f62'),.01)
    for k in range(5):
        x=-.64+.32*k; g.box((x,.494,.45),(.22,.02,.46),hexc('2c3a4e'),.004)
        for i in range(3):
            for j in range(5): g.use(GLOSS,'glow').__enter__(); g.box((x-.07+.07*i,.482,.27+.09*j),(.05,.012,.065),hexc('ffe27a') if (i*3+j*5+k)%4==0 else hexc('6a9ab8')); g.__exit__()
    [g.cyl((-.8+.32*k,.48,0),(-.8+.32*k,.48,.74),.045,hexc('8a8084'),n=12) for k in range(6)]; g.box((0,.52,.75),(1.78,.2,.07),hexc('4e5a54'),.01)
    def seal(p,r):
        with g.use(METAL): g.cyl(p,(p[0],p[1]-.03,p[2]),r,GOLD,n=26); g.cyl((p[0],p[1]-.03,p[2]),(p[0],p[1]-.034,p[2]),r*.76,hexc('dca020'),n=26); y=p[1]-.045; g.tube(curve([(p[0]+r*.32,y,p[2]+r*.3),(p[0],y,p[2]+r*.45),(p[0]-r*.32,y,p[2]+r*.22),(p[0],y,p[2]),(p[0]+r*.32,y,p[2]-r*.22),(p[0],y,p[2]-r*.45),(p[0]-r*.32,y,p[2]-r*.3)],4),r*.09,hexc('7a4a0a'),6); g.cyl((p[0],y,p[2]-r*.62),(p[0],y,p[2]+r*.62),r*.06,hexc('7a4a0a'),n=6)
    g.box((0,.42,.13),(1.5,.1,.26),hexc('8a7f80'),.01); [seal((x,.36,.17),.09) for x in(-.56,.56)]; g.box((0,.36,.15),(.24,.1,.3),hexc('a09494'),.012); g.box((0,.305,.1),(.12,.02,.2),INK)
    seal((0,.46,.92),.2)
    [g.box((0,.24-.04*k,.07-.02*k),(.7,.045,.05),mix(hexc('b0a4a4'),INK,.12*(k%2)),.004) for k in range(4)]
    # tracks with hazard edges, and the money train
    for y in(-.1,-.38,-.62):
        for k in range(16): g.box((-.86+.115*k,y+.1,.012),(.056,.03,.02),YEL if k%2 else INK); g.box((-.86+.115*k,y,.01),(.035,.13,.014),WOOD2)
        [g.cyl((-.93,y+s*.04,.03),(.93,y+s*.04,.03),.01,STEEL,n=6) for s in(1,-1)]
    with g.at(T(-.5,-.38,.03),S(1.15)): g.box((0,0,.06),(.34,.13,.04),INK,.008); g.cyl((-.16,0,.13),(.07,0,.13),.068,hexc('3f9a66'),n=16,bev=.012); g.box((.1,0,.15),(.11,.13,.17),hexc('3f9a66'),.01); g.box((.1,0,.245),(.15,.16,.02),INK,.005); g.cyl((-.1,0,.19),(-.1,0,.29),.024,INK,.036,10); [g.cyl((x,-.06,.04),(x,-.08,.04),.04,GOLD,n=12) for x in(-.1,0,.1)]; puff(g,(-.04,0,.36),.42,hexc('d8dce6'))
    for k in range(3):
        with g.at(T(-.1+.32*k,-.38,.03)): g.box((0,0,.09),(.27,.14,.11),hexc('8a9aa0'),.01); [g.cyl((x,-.06,.035),(x,-.078,.035),.035,DARK,n=10) for x in(-.08,.08)]; [g.box((-.075+.075*i,0,.165),(.065,.1,.05),GOLD,.008) for i in range(3)]
    for x in(-.8,.8):
        [g.cyl((x+a,-.0+b,0),(x+a*.8,b*.8,.52),.014,hexc('3a4a44'),n=6) for a in(-.05,.05) for b in(-.05,.05)]; [g.cyl((x-.045,-.05,.08+.12*k),(x+.045,-.05,.18+.12*k),.008,hexc('3a4a44'),n=5) for k in range(3)]
    g.cyl((.42,-.2,0),(.42,-.2,.3),.012,INK,n=6); g.box((.42,-.2,.34),(.07,.05,.17),INK,.012); g.use(GLOSS,'glow').__enter__(); [g.ball((.42,-.228,.39-.05*k),.02,c,8,6) for k,c in enumerate((RED,YEL,GRN))]; g.__exit__()
    [g.box((x,y,.05),(.12,.08,.09),GOLD,.012) for x,y in((-.3,.06),(-.42,.02),(.3,.04))]
@place
def lawbot_hq(g):
    lot(g,[(-.96,-.7),(.96,-.7),(.96,.7),(-.96,.7)],hexc('a08c84'),hexc('5a4a4a'))
    [flat(g,[(-.92+.31*i,-.66+.27*j),(-.63+.31*i,-.66+.27*j),(-.63+.31*i,-.41+.27*j),(-.92+.31*i,-.41+.27*j)],(hexc('b8a298'),hexc('9a867e'))[(i+j)%2],.008) for i in range(6) for j in range(5)]
    M,M2,M3=hexc('f0dfc4'),hexc('d8c4a8'),hexc('8a7a86')
    # dark skyscrapers behind the marble courthouse
    tower(g,(-.7,.6),.28,.22,.95,hexc('6a5f74'),7,3,seed=3); tower(g,(.7,.6),.28,.22,1.05,hexc('6a5f74'),8,3,seed=6)
    [g.box((0,.44-.0,.03+.05*k),(1.06-.07*k,.56-.07*k,.055),M2 if k%2 else M,.006) for k in range(3)]
    g.box((0,.44,.38),(.82,.34,.46),M2,.01); [g.cyl((x,.2,.17),(x,.2,.6),.042,M,.036,14,.006) for x in(-.36,-.22,-.08,.08,.22,.36)]; g.box((0,.36,.64),(.94,.46,.09),M,.01); g.box((0,.36,.7),(1.0,.5,.04),M2,.008); g.at(T(0,.36,0)).__enter__(); gable(g,.92,.44,.72,.18,M,.03); g.__exit__(); g.box((0,.262,.32),(.13,.02,.3),INK,.008); [g.box((x,.262,.36),(.07,.02,.24),hexc('5a4a5e')) for x in(-.29,-.15,.15,.29)]
    with g.use(METAL): g.cyl((0,.3,.9),(0,.3,1.2),.018,GOLD,n=8); g.ball((0,.3,1.22),.035,GOLD,10,8); g.cyl((-.22,.3,1.14),(.22,.3,1.14),.014,GOLD,n=6); [ (g.cyl((s*.22,.3,1.14),(s*.22-.07,.3,1.0),.006,GOLD,n=5),g.cyl((s*.22,.3,1.14),(s*.22+.07,.3,1.0),.006,GOLD,n=5),g.ball((s*.22,.3,.985),(.1,.08,.03),GOLD,14,8)) for s in(1,-1)]
    # pale walls round the yard, the way in, and the office doors
    [g.box((s*.93,.0,.1),(.08,1.3,.2),M,.01) for s in(1,-1)]; [g.box((s*.56,-.66,.09),(.74,.08,.18),M,.01) for s in(1,-1)]; g.box((0,-.66,.16),(.38,.14,.32),M3,.012); g.box((0,-.74,.1),(.18,.03,.2),INK,.006); g.box((0,-.66,.34),(.46,.2,.06),hexc('6a5f74'),.01)
    for s in(1,-1): g.box((s*.74,-.05,.15),(.3,.34,.3),M2,.01); g.box((s*.74,-.05,.32),(.36,.4,.05),M,.01); [g.cyl((s*.74+x,-.25,0),(s*.74+x,-.25,.29),.028,M,n=10) for x in(-.11,0,.11)]
    with g.at(T(.36,-.4,0),RZ(20),S(1.1)): g.cyl((0,0,0),(0,0,.05),.12,WOOD2,n=20); g.cyl((-.09,0,.13),(.09,0,.13),.065,WOOD,n=16,bev=.01); [g.cyl((x,0,.13),(x+.022,0,.13),.071,GOLD,n=16) for x in(-.075,.05)]; g.cyl((0,.03,.14),(0,.3,.22),.018,WOOD,.024,8)
    for k,(x,c) in enumerate(((-.4,DRED),(-.38,LEAF),(-.41,NAVY))): g.box((x,-.38,.035+.065*k),(.27-.03*k,.19,.06),c,.01); g.box((x+.01,-.39,.035+.065*k),(.26-.03*k,.18,.04),CREAM)
@place
def bossbot_hq(g):
    lot(g,oval(0,0,.98,.78,40,.02),hexc('4a4a3c'),hexc('2f2a30'),hexc('6e7a4a')); flat(g,oval(0,-.18,.66,.38),hexc('86904f'),.014); flat(g,oval(.1,-.22,.3,.17),hexc('9ab05a'),.02)
    S1,S2,R=hexc('8d8798'),hexc('726c80'),hexc('3a3448')
    # the walled forecourt and the gothic clubhouse
    [g.box((s*.5,.3,.05),(.6,.04,.1),hexc('d8d2dc'),.006) for s in(1,-1)]; [g.box((s*.8,.48,.05),(.04,.4,.1),hexc('d8d2dc'),.006) for s in(1,-1)]
    g.box((0,.5,.3),(.56,.3,.6),S1,.01); g.at(T(0,.5,0)).__enter__(); gable(g,.56,.3,.58,.3,R,.03); g.__exit__()
    for x,y,h,w in((-.33,.42,.72,.15),(.33,.42,.72,.15),(-.15,.32,.5,.11),(.15,.32,.5,.11)):
        g.box((x,y,h/2),(w,w,h),S2,.008); cone(g,(x,y),w*.82,.3,R,4,h); [g.box((x+dx*w,y-w/2+.01,h+.02),(w*.24,.03,.05),S1) for dx in(-.36,0,.36)]; g.use(GLOSS,'glow').__enter__(); g.box((x,y-w/2,h*.72),(w*.36,.012,.1),hexc('ffe27a')); g.__exit__()
    cone(g,(0,.5),.1,.34,R,4,.84); flag(g,(0,.5,1.14),.18,DRED,.8); g.at(T(0,.35,0),FACING).__enter__(); g.slab([(-.07,0),(.07,0),(.07,.16),(0,.25),(-.07,.16)],0,.03,INK); g.slab([(-.05,.34),(.05,.34),(.05,.46),(0,.53),(-.05,.46)],0,.02,hexc('ffe27a')); g.__exit__(); path(g,[(0,.3),(0,.0),(.04,-.2),(0,-.6)],.05,hexc('b0a48a'),.02)
    # little stone huts where the golf carts wait
    for x,y,t in((-.74,.02,60),(-.62,-.44,130),(.76,.04,-60),(.66,-.44,-130)):
        with g.at(T(x,y,0),RZ(t)): g.box((0,0,.09),(.26,.13,.18),S2,.008); [ (g.box((k,0,.11),(.07,.15,.22),S1,.006),cone(g,(k,0),.065,.13,R,4,.22)) for k in(-.12,.12)]; g.box((0,-.07,.07),(.1,.015,.14),INK)
    with g.at(T(-.32,-.32,0),RZ(-16),S(1.15)): g.box((0,0,.09),(.25,.14,.08),hexc('3a3444'),.02); g.box((.02,0,.15),(.08,.12,.05),hexc('c0884a'),.01); [g.cyl((x,s*.055,.12),(x,s*.055,.27),.008,STEEL,n=5) for x in(-.08,.1) for s in(1,-1)]; g.box((.01,0,.28),(.24,.16,.022),CREAM,.008); [g.cyl((x,s*.065,.04),(x,s*.088,.04),.04,INK,n=12) for x in(-.08,.08) for s in(1,-1)]
    g.cyl((.2,-.22,.02),(.2,-.22,.026),.035,INK,n=12); flag(g,(.2,-.22,.02),.32,DRED,.9); g.ball((.34,-.3,.05),.028,W,10,8)
    for x,y,s in((-.9,.3,1.),(.9,.34,1.1),(-.38,-.62,.9),(.36,-.66,1.),(-.62,.62,1.)):
        g.tube([(x,y,0),(x+.01,y,.16*s),(x-.01,y,.3*s)],.016,WOOD2,6); [g.tube([(x,y,z*s),(x+a*s,y,(z+.13)*s),(x+a*1.3*s,y,(z+.2)*s)],.008,WOOD2,5) for a,z in((-.08,.14),(.09,.18),(-.05,.24),(.06,.26))]
    gate(g,(-.14,-.7),180,S2,S1,R,.8)
@place
def protobot_hq(g):
    lot(g,[(-.96,-.7),(.96,-.7),(.96,.7),(-.96,.7)],hexc('8a93a8'),hexc('3b4358'),hexc('a4acbe'),k=.96); B=hexc('2f62c8')
    path(g,[(0,-.68),(0,.0),(0,.3)],.075,DARK,.012); g.box((0,.0,.012),(1.8,.1,.014),DARK)
    # blueprint lots waiting to be built on
    for x,y,w,h in((-.52,-.36,.5,.36),(.5,-.38,.46,.32),(-.42,.26,.34,.2),(.52,.26,.38,.2)):
        flat(g,[(x-w/2,y-h/2),(x+w/2,y-h/2),(x+w/2,y+h/2),(x-w/2,y+h/2)],B,.016); n=7
        for k in range(n):
            for s in(1,-1): g.box((x-w*.4+w*.8*k/(n-1),y+s*h*.4,.02),(w*.07,.012,.006),W); g.box((x+s*w*.43,y-h*.32+h*.64*k/(n-1),.02),(.012,h*.06,.006),W)
        [g.cyl((x-w*.36,y-s*h*.32,.02),(x+w*.36,y+s*h*.32,.02),.005,SKY,n=4) for s in(1,-1)]
    # the unfinished headquarters, its orange roof and scaffolding
    g.box((.0,.55,.17),(1.0,.24,.34),hexc('4a5a86'),.012); g.box((0,.55,.36),(1.06,.3,.05),ORG,.01); [g.box((-.4+.16*k,.425,.2),(.11,.015,.13),hexc('7ad0f0'),.005) for k in range(6) if k not in(2,3)]; g.box((0,.42,.13),(.18,.03,.26),INK,.01); g.box((0,.4,.31),(.4,.03,.09),NAVY,.01)
    g.box((-.18,.55,.52),(.4,.22,.3),B,.01); [g.box((-.3+.12*k,.435,.52),(.08,.015,.2),hexc('7ad0f0'),.004) for k in range(3)]; g.box((-.18,.55,.69),(.44,.26,.04),ORG,.008)
    for x in(.12,.28,.44): [g.cyl((x,y,.38),(x,y,.74),.012,ORG,n=6) for y in(.45,.65)]
    for z in(.5,.62,.74): g.cyl((.12,.45,z),(.44,.45,z),.01,ORG,n=6); g.cyl((.12,.65,z),(.44,.65,z),.01,ORG,n=6)
    # the hazard-yellow Showroom with its gold bulb
    g.box((-.72,.5,.15),(.34,.24,.3),hexc('e8c02e'),.012); g.box((-.72,.5,.32),(.38,.28,.05),ORG,.01); g.box((-.72,.37,.1),(.12,.02,.2),INK,.006); g.use(GLOSS,'glow').__enter__(); g.ball((-.72,.5,.45),(.12,.12,.11),hexc('ffe25a'),16,10); g.__exit__()
    # the statue on its turntable
    g.cyl((0,-.02,0),(0,-.02,.05),.22,DARK,n=28,bev=.01); g.ring((0,-.02,.052),.17,.01,ORG,28,6); g.box((0,-.02,.14),(.13,.1,.16),STEEL,.02); g.box((0,-.02,.29),(.12,.1,.12),B,.03); g.box((-.11,-.02,.16),(.06,.07,.13),B,.015); g.box((.13,-.03,.2),(.1,.06,.06),STEEL,.015); [g.ball((x,-.075,.3),.02,YEL,8,6) for x in(-.028,.028)]; [g.box((x,-.02,.05),(.045,.07,.08),DARK,.01) for x in(-.035,.035)]
    # vats of green goo
    for y in(.12,-.2): g.cyl((.82,y,0),(.82,y,.3),.12,hexc('7a86a0'),n=18,bev=.012); g.cyl((.82,y,.24),(.82,y,.27),.126,ORG,n=18); g.use(GLOSS,'glow').__enter__(); g.cyl((.82,y,.3),(.82,y,.31),.1,hexc('6ff08a'),n=18); g.cyl((.66,y-.06,0),(.66,y-.06,.12),.04,hexc('6ff08a'),n=12); g.__exit__(); cone(g,(.66,y-.06),.045,.03,STEEL,12,.12)
    # the crane
    with g.at(T(.42,-.36,0)): [g.cyl((a,b,0),(a,b,.6),.011,ORG,n=5) for a in(-.035,.035) for b in(-.035,.035)]; [g.cyl((-.035,-.035,.06+.12*k),(.035,-.035,.16+.12*k),.007,ORG,n=5) for k in range(5)]; g.cyl((.16,.0,.58),(-.46,.0,.72),.018,ORG,n=8); g.box((.14,0,.56),(.1,.09,.1),YEL,.012); g.cyl((-.4,0,.7),(-.4,0,.42),.006,INK,n=5); g.box((-.4,0,.36),(.12,.1,.11),hexc('d8a060'),.008)
    [g.box((x,y,.06),(.11,.1,.11),hexc('d8a060'),.008) for x,y in((.62,-.42),(.7,-.36))]
    [ (g.cyl((-.9+.2*k,-.68,0),(-.9+.2*k,-.68,.14),.012,ORG,n=5),g.box((-.8+.2*k,-.68,.1),(.2,.014,.03),ORG if k%2 else W)) for k in range(4)]; [ (g.cyl((.2+.2*k,-.68,0),(.2+.2*k,-.68,.14),.012,ORG,n=5),g.box((.3+.2*k,-.68,.1),(.2,.014,.03),ORG if k%2 else W)) for k in range(4) if k<3]
# ------------------------------------------------------------------ along the roads
def bands(*rows):
    L=[c for n,c in rows for _ in range(n)]; return lambda i,j:L[min(i,len(L)-1)]
@place
def tunnel(g):
    n=16; arc=lambda r,h:[(r*math.cos(math.pi*k/n),h+r*math.sin(math.pi*k/n)) for k in range(n+1)]
    with g.at(FACING):
        g.slab([(-.62,0),(.62,0)]+arc(.62,.42)[0:],-.34,.3,STONE,STONE2,.04) 
        with g.use(MATTE): g.slab([(-.36,.0),(.36,.0)]+arc(.36,.42),.295,.306,hexc('231d38'))
        for k in range(13): a=math.pi*(k+.5)/13; g.at(T(.49*math.cos(a),.42+.49*math.sin(a),.31),RZ(math.degrees(a))).__enter__(); g.box((0,0,0),(.2,.105,.05),W if k%2 else hexc('ded8ea'),.016); g.__exit__()
        [g.box((s*.49,.1+.18*k,.31),(.2,.165,.05),W if k%2 else hexc('ded8ea'),.016) for s in(1,-1) for k in(0,1)]
    g.ball((0,-.36,1.02),(.13,.06,.13),GOLD,18,12)
@place
def roadworks(g):
    for s in(1,-1): g.cyl((s*.5,0,0),(s*.5,0,.72),.045,W,n=12); g.box((s*.5,0,.03),(.12,.42,.06),DARK,.015); g.use(GLOSS,'glow').__enter__(); g.ball((s*.5,0,.78),.075,hexc('ffb52e'),16,10); g.__exit__()
    for z in(.32,.56):
        g.box((0,-.05,z),(1.24,.05,.17),W,.012)
        with g.at(FACING): [g.slab([(x-.05,z-.08),(x+.05,z-.08),(x+.13,z+.08),(x+.03,z+.08)],.076,.084,ORG) for x in [-.52+.2*k for k in range(6)]]
    cone(g,(-.85,-.2),.13,.36,ORG,18); g.cyl((-.85,-.2,.14),(-.85,-.2,.2),.09,W,.07,18); g.box((-.85,-.2,.012),(.3,.3,.03),ORG,.01)
@place
def sailboat(g):
    O=[(-.42,.06),(-.3,-.12),(.3,-.12),(.5,.06),(.3,.16),(-.3,.16)]; g.slab(O,0,.16,RED,W,.03); g.cyl((0,0,.14),(0,0,1.1),.022,WOOD2,n=8)
    with g.at(FACING): g.slab([(.04,.26),(.5,.3),(.05,1.04)],-.01,.01,W); g.slab([(-.04,.26),(-.04,.9),(-.36,.3)],-.01,.01,YEL)
@place
def grove(g):
    [tree(g,p,s,c) for p,s,c in(((-.3,.1),1.5,LEAF),((.28,.14),1.7,GRN),((0,-.18),1.3,mix(LEAF,GRN,.5)))]
@place
def autumn(g):
    for k,(x,y,s) in enumerate(((-.3,.1,1.25),(.05,.18,1.5),(.34,.02,1.2),(-.08,-.2,1.1))): tree(g,(x,y),s,AUTUMN[k])
@place
def pines(g):
    [pine(g,p,s,hexc('2f8f7a'),True) for p,s in(((-.3,.1),1.9),((.28,.12),2.3),((.02,-.18),1.7))]
@place
def palms(g):
    patch(g,(0,0),.55,hexc('ffe29a'),3,.6); palm(g,(-.22,.05),1.8); palm(g,(.1,-.1),1.45)
@place
def dream(g):
    puff(g,(0,0,.12),2.2,hexc('b8a4f4')); star(g,(.1,-.2,.75),.2)
@place
def firs(g):
    [pine(g,p,s,c) for p,s,c in(((-.3,.1),2.,DLEAF),((.28,.12),2.4,hexc('3a9a4c')),((.02,-.18),1.8,DLEAF))]
@place
def candy(g):
    [tree(g,p,s,c) for p,s,c in(((-.28,.1),1.7,hexc('e264b8')),((.25,.0),1.5,hexc('a66be0')))]
@place
def hay(g):
    for x,y,s in((-.28,.05,1),(.3,-.1,.85)):
        with g.at(T(x,y,0),ZU),g.use(MATTE): g.lathe([(0,0),(.24*s,0),(.26*s,.14*s),(.2*s,.32*s),(.08*s,.46*s),(0,.48*s)],lambda i,j:hexc('f2cc4e') if j%2 else hexc('e2b43a'),18)
@place
def rubble(g):
    q=random.Random(3); [g.box((q.uniform(-.35,.35),q.uniform(-.2,.2),.07),(.2,.16,.14),mix(STONE2,INK,q.uniform(.1,.4)),.03) for _ in range(5)]; gear(g,(.05,-.05,.3),.22,hexc('8d93a8'),9,.07)
@place
def fog(g):
    q=random.Random(6)
    for k in range(9): a=2*math.pi*k/9; puff(g,(.62*math.cos(a),.5*math.sin(a),.12+.1*(math.sin(a)>0)),1.55+.3*q.random(),W if k%2 else hexc('eaf4ff'))
    puff(g,(0,-.05,.3),2.3,W); puff(g,(-.3,.2,.42),1.7,hexc('f3f9ff')); puff(g,(.32,.22,.4),1.7,W)
@place
def pin(g):
    with g.at(ZU),g.use(GLOSS): g.lathe([(0,0),(.02,.01),(.3,.72),(.36,.92),(.34,1.08),(.24,1.22),(.1,1.29),(0,1.3)],RED,36)
    star(g,(0,-.36,.92),.2,YEL)
def wonky(p):
    x,y,z=p; h=max(z,0); k=1+.2*h; return (x*k+.05*math.sin(3.1*h+x*2.5),y+.02*math.sin(4*x),z*1.12)
if __name__=='__main__':
    out=sys.argv[1]
    for n in sys.argv[2:] or PLACES:
        TREES=1. if n in('grove','candy') else .7; g=G(); PLACES[n](g); g.parts={m:[([wonky(q) for q in t[0]],)+tuple(t[1:]) for t in L] for m,L in g.parts.items()}; print('%-20s %6d triangles'%(n,write(os.path.join(out,n+'.glb'),[(n,g,None,[])]))); sys.stdout.flush()
