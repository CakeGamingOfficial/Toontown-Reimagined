# The casino hats, glasses and backpacks that the slot machine gives. They use the kit of our other accessories.
#   blender -b -P tools/casino/pieces.py -- FOLDER [name ...]        (run from the project folder)
import sys,os; HERE=os.path.dirname(os.path.abspath(__file__)); KIT=os.path.join(HERE,'..','accessories'); sys.path.insert(0,KIT)
exec(open(os.path.join(KIT,'pieces.py'),encoding='utf8').read().split('\nALL=[')[0])
GOLD,RED,DARK='#f8c43c','#dc2a3c','#26232f'
def suit_at(u,v,kind,r=.3):
    """Where a card suit is, on a pattern with its middle at .5,.5."""
    x=(u-.5)/r; y=(v-.5)/r
    if kind=='diamond': return np.abs(x)/.72+np.abs(y)<1
    if kind=='heart': return (np.hypot(np.abs(x)-.42,y-.28)<.46)|((np.abs(x)*1.12-(y+.92)*.9<0)&(y<.25)&(y>-.95))
    if kind=='spade': return (np.hypot(np.abs(x)-.42,y+.22)<.44)|((np.abs(x)*1.12-(.95-y)*.85<0)&(y>-.2)&(y<.95))|((np.abs(x)<.1+.28*np.clip(-y-.45,0,1))&(y<-.2)&(y>-.95))
    return (np.hypot(x,y-.45)<.4)|(np.hypot(np.abs(x)-.44,y+.12)<.4)|(np.hypot(x,y)<.25)|((np.abs(x)<.1+.28*np.clip(-y-.45,0,1))&(y<-.1)&(y>-.95))
def seven(u,v,r=.34):
    x=(u-.5)/r; y=(v-.5)/r; return ((y>.55)&(y<.98)&(np.abs(x)<.72))|((y<=.56)&(y>-1)&(np.abs(x-(.08+.52*(y+.1)*.9))<.24))
def card_face(kind):
    c=RED if kind in('heart','diamond') else DARK; return lambda u,v:mix('#fffdf6',(suit_at(u,v,kind,.24),c),(suit_at(u+.24,v-.33,kind,.075),c),(suit_at(u-.24,v+.33,kind,.075),c))
def card(w,h,kind,**k):
    P=[]; r=.12*w
    for x,y,a in((w/2-r,h/2-r,0),(-w/2+r,h/2-r,90),(-w/2+r,-h/2+r,180),(w/2-r,-h/2+r,270)): P+=[(x+r*C(math.radians(a+t)),y+r*S(math.radians(a+t))) for t in(0,30,60,90)]
    return slab(P,.07,card_face(kind),edge='#e6dcc8',**k)
def small(make,by):
    a=len(PARTS); make(); turn(PARTS[a:],Matrix.Scale(by,4))
def high_roller():
    lathe([(0,.02),(2.6,.0),(2.82,.16),(2.9,.34),(2.76,.36),(2.55,.24),(1.9,.26),(1.78,.6),(1.74,1.6),(1.84,2.9),(2.02,3.3),(1.94,3.42),(0,3.46)],lambda u,v:mix(DARK,(np.abs((u*1.0)%1-.62)<.035,'#4c475e')),40)
    lathe([(1.86,.28),(1.9,.34),(1.84,1.02),(1.79,1.06)],lambda u,v:mix(RED,((v<.16)|(v>.86),GOLD)),40)
    card(1.15,1.6,'heart',at=(1.15,-1.72,1.35),rot=(90,-16,30)); a=len(PARTS)
    chip_at(.62,RED); turn(PARTS[a:],Matrix.Translation((-.35,-1.88,.72))@Matrix.Rotation(pi/2,4,'X')@Matrix.Rotation(0,4,'Z'))
def chip_at(r,col,deep=.22,kind='spade'):
    lathe([(0,0),(r,0),(r*1.02,deep*.2),(r*1.02,deep*.8),(r,deep)],lambda u,v:mix(col,((u*8%1)<.3,'#ffffff')),32)
    slab(circ(r,32),.01,lambda u,v:mix(col,(((np.arctan2(v-.5,u-.5)/(2*pi)*8)%1<.3),'#ffffff'),(np.hypot(u-.5,v-.5)<.37,'#%02x%02x%02x'%tuple(int(q*178) for q in hexc(col))),(np.hypot(u-.5,v-.5)<.33,'#fff6e0'),(suit_at(u,v,kind,.2),DARK if kind in('spade','club') else RED)),at=(0,0,deep))
def dealer_visor():
    ring(1.3,.13,DARK,36,8,at=(0,0,.5),scale=(1,1,2.1)); ring(1.33,.1,GOLD,36,6,at=(0,0,.26),scale=(1,1,.6))
    n=22; out=[]; 
    for i in range(n+1): t=pi+pi*i/n; out.append((1.62*C(t),.1+2.45*S(t)*(1 if abs(S(t))>.0 else 1)))
    inn=[(1.3*C(2*pi-pi*i/n),.12+1.3*S(2*pi-pi*i/n)) for i in range(n+1)]; V=[];F=[];U=[]
    for lift in(0,.09):
        for a,b in zip(out,inn[::-1]): V+= [(a[0],a[1],lift+.3-.16*(-a[1])*.55),(b[0],b[1],lift+.36)]
    m=2*(n+1)
    for i in range(n): a=2*i; F+=[[m+a,m+a+2,m+a+3,m+a+1],[a,a+1,a+3,a+2],[a,a+2,m+a+2,m+a]]; U+=[[(0,0),(0,0),(1,1),(1,1)]]*2+[[(0,0)]*4]
    add(V,F,lambda u,v:mix('#2fae62',(v>.9,'#1d8748'),(v<.07,'#1d8748'),((v>.3)&(v<.42),'#6fdc94')),U)
    a=len(PARTS); chip_at(.36,RED,.14,'diamond'); turn(PARTS[a:],Matrix.Translation((0,-1.38,.66))@Matrix.Rotation(pi/2,4,'X'))
def slot_hat():
    box(3.3,2.5,.5,GOLD,.1,at=(0,0,.25)); box(3.0,2.2,2.5,RED,.14,at=(0,0,1.7))
    a=len(PARTS); slab([(1.5*C(t),1.15*S(t)) for t in [pi*i/16 for i in range(17)]],2.2,GOLD,edge=GOLD); slab([(1.22*C(t),.08+.9*S(t)) for t in [pi*i/16 for i in range(17)]],.05,'#4b1a63',at=(0,0,2.2)); turn(PARTS[a:],Matrix.Translation((0,1.1,2.94))@Matrix.Rotation(pi/2,4,'X'))
    box(2.5,.14,1.25,GOLD,.05,at=(0,-1.12,1.85)); 
    for i in(-1,0,1): box(.7,.06,1.0,lambda u,v:mix('#fffdf2',(seven(u,v,.36),RED),(np.abs(v-.5)>.46,'#c9b8cf')),0,at=(i*.76,-1.2,1.85))
    for i in(-1,0,1): ball(.14,('#3f9bf0','#3fbf5a','#ff9a1f')[i+1],10,6,at=(i*.62,-1.16,.86))
    ball((.5,.2,.16),'#fff3b0',12,6,at=(0,-1.22,.3))
    st=[((.62 if i%2==0 else .3)*C(pi*i/5+pi/2),(.62 if i%2==0 else .3)*S(pi*i/5+pi/2)) for i in range(10)]; a=len(PARTS); slab(st,.3,'#ffe14a',bevel=.1); turn(PARTS[a:],Matrix.Translation((0,.15,4.5))@Matrix.Rotation(pi/2,4,'X'))
    for i in range(9): t=pi*(i+.5)/9; ball(.11,'#fff6c8' if i%2 else '#ff8f2a',8,5,at=(1.36*C(t),-1.14,2.96+1.03*S(t)))
    lathe([(0,0),(.3,0),(.3,.2),(0,.22)],GOLD,14,at=(1.5,0,1.3),rot=(0,90,0)); tube([(1.72,0,1.3),(1.86,-.05,2.2),(1.96,-.1,3.0)],.1,'#d8dde8',8); ball(.33,RED,14,8,at=(1.98,-.1,3.2)); ball(.09,'#ffffff',8,5,at=(1.88,-.36,3.34))
def dice_glasses():
    arms(DARK)
    def pips(n):
        at={3:((.25,.25),(.5,.5),(.75,.75)),5:((.25,.25),(.5,.5),(.75,.75),(.25,.75),(.75,.25)),1:((.5,.5),),6:((.27,.25),(.27,.5),(.27,.75),(.73,.25),(.73,.5),(.73,.75))}[n]
        def f(u,v):
            m=np.zeros(u.shape,bool)
            for x,y in at: m|=np.hypot(u-x,v-y)<(.11 if n>1 else .17)
            return m
        return f
    for s,n in((-1,5),(1,3)):
        c='#ffffff' if s<0 else RED; p=DARK if s<0 else '#ffffff'; eye(lambda:box(1.3,1.3,.62,lambda u,v:mix(c,(pips(n)(u,v),p)),.13,at=(0,0,.28)),s*X,r=s*7)
def lucky_shades():
    arms(GOLD); sq=[(.8*(abs(C(t))**.5)*(1 if C(t)>=0 else -1),.64*(abs(S(t))**.5)*(1 if S(t)>=0 else -1)) for t in [2*pi*(i+.5)/32 for i in range(32)]]
    for s in(-1,1):
        def e():
            slab(sq,.08,lambda u,v:mix('#3a1658',(np.abs(u-v*.6-.3)<.05,'#6b3a92'))); tube([(x,y,.06) for x,y in sq+sq[:1]],.12,GOLD,7,caps=False)
            slab([(-.4,.44),(.4,.44),(.4,.24),(.06,-.46),(-.2,-.46),(.12,.2),(-.4,.2)],.12,RED,edge='#8e1626',at=(0,0,.09))
            for i in range(10): t=2*pi*i/10+.3; ball(.07,'#fff6c8',6,4,at=(.84*C(t)*(1.02),.68*S(t),.17))
        eye(e,s*X)
def poker_chip():
    back(lambda:(chip_at(1.95,RED,.55,'spade'),[ball(.1,GOLD,7,5,at=(1.25*C(i*pi/4),1.25*S(i*pi/4),.58)) for i in range(8)]),(0,-.5,.15))
def card_fan():
    def g():
        K=('club','diamond','spade','heart','club','diamond','spade')
        for i in range(7):
            t=math.radians((3-i)*21); a=len(PARTS); card(1.45,2.15,K[i],at=(0,2.15,0)); turn(PARTS[a:],Matrix.Translation((0,-.9,.05+.085*i))@Matrix.Rotation(t,4,'Z'))
        lathe([(0,0),(.62,0),(.68,.3),(.5,.85),(0,.9)],GOLD,20,at=(0,-.9,0)); ball((.3,.3,.14),RED,12,6,at=(0,-.9,.92))
    back(g,(0,-.75,.2))
def high_roller_hat(): small(high_roller,.84)
def slot_machine_hat(): small(slot_hat,.84)
ALL=[high_roller_hat,dealer_visor,slot_machine_hat,dice_glasses,lucky_shades,poker_chip,card_fan]
A=sys.argv[sys.argv.index('--')+1:]; OUT=A[0]; os.makedirs(OUT,exist_ok=True)
for f in ALL:
    if len(A)>1 and f.__name__ not in A[1:]: continue
    start(); f(); finish(f.__name__,OUT,1024 if f.__name__ in('slot_machine_hat','card_fan') else 512,sun=(-.35,.6,.75) if f.__name__ in('poker_chip','card_fan') else (-.35,-.55,.8))
