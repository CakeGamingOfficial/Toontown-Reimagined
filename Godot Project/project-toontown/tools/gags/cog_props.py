"""What the Cogs attack with, each in the place and size its old model had, so it still sits right in a Cog's hand."""
from gags import *
PRINT={}
SLATE,STEEL2,BONE,MAROON,OLIVE=map(hexc,('56627e','dfe6f2','fff4dc','8e1430','6b7a3a'))
def fr(o,x,y):
    """a frame at o: x this way, y as near as it can be to that"""
    x=unit(x); y=unit(sub(y,sc(x,dot(x,y)))); z=cross(x,y); return X(tuple((x[i],y[i],z[i]) for i in range(3)),o)
def back(m):
    """undoes a joint's turn, for a part drawn where it is seen"""
    r=((m[0],m[1],m[2]),(m[4],m[5],m[6]),(m[8],m[9],m[10])); t=(m[12],m[13],m[14]); return X(r,tuple(-dot(r[i],t) for i in range(3)))
SIDEWAYS=X(((0,0,1),(1,0,0),(0,1,0)))     # an outline drawn as (y,z), pushed along x
FACING=X(((1,0,0),(0,0,-1),(0,1,0)))      # an outline drawn as (x,z), its front toward -y
def paper(g,BL,BR,TR,TL,spot,th,bow=0.,n=14,m=6,rim=BONE):
    """a sheet printed on both sides, a little curled"""
    N=unit(cross(sub(BR,BL),sub(TL,BL))); x0,y0,x1,y1=spot
    def p(u,v,o): a=add(sc(BL,(1-u)*(1-v)),sc(BR,u*(1-v))); b=add(sc(TL,(1-u)*v),sc(TR,u*v)); return add(add(a,b),sc(N,o+bow*(math.sin(math.pi*u)-.6+.35*math.sin(math.pi*2*u+3*v))))
    uv=lambda u,v:(x0+(x1-x0)*u,y1+(y0-y1)*v)
    with g.use(mat='print'):
        for i in range(n):
            for j in range(m):
                a,b,c,d=i/n,(i+1)/n,j/m,(j+1)/m; g.quad([p(a,c,th/2),p(b,c,th/2),p(b,d,th/2),p(a,d,th/2)],W,[uv(a,c),uv(b,c),uv(b,d),uv(a,d)])
                g.quad([p(b,c,-th/2),p(a,c,-th/2),p(a,d,-th/2),p(b,d,-th/2)],W,[uv(1-b,c),uv(1-a,c),uv(1-a,d),uv(1-b,d)])
    with g.use(MATTE):
        for i in range(n): a,b=i/n,(i+1)/n; g.quad([p(a,0,-th/2),p(b,0,-th/2),p(b,0,th/2),p(a,0,th/2)],rim); g.quad([p(b,1,-th/2),p(a,1,-th/2),p(a,1,th/2),p(b,1,th/2)],rim)
        for j in range(m): c,d=j/m,(j+1)/m; g.quad([p(0,d,-th/2),p(0,c,-th/2),p(0,c,th/2),p(0,d,th/2)],rim); g.quad([p(1,c,-th/2),p(1,d,-th/2),p(1,d,th/2),p(1,c,th/2)],rim)
def printed(g,P,spot):
    with g.use(mat='print'): x0,y0,x1,y1=spot; g.quad(P,W,[(x0,y1),(x1,y1),(x1,y0),(x0,y0)])
# ------------------------------------------------------------------ thrown at a Toon
@gag('baseball')
def _(N):
    g=N('baseball'); q=lambda t:(.75*math.cos(t)+.25*math.cos(3*t),.75*math.sin(t)-.25*math.sin(3*t),.866*math.sin(2*t))
    with g.at(T(-.004,0,.004),S(.06)):
        g.ball((0,0,0),1,hexc('fffaf0'),36,22); g.tube([sc(unit(q(2*math.pi*i/90)),1.0) for i in range(90)],.022,hexc('d8cdbb'),6,closed=True)
        for i in range(52):
            t=2*math.pi*i/52; p=unit(q(t)); d=unit(sub(q(t+.02),q(t-.02))); s=cross(p,d)
            for k in(1,-1): g.tube([sc(unit(add(p,add(sc(s,k*a),sc(d,-a*.55)))),1.012) for a in(.0,.07,.14)],.026,RED,5)
@gag('can')
def _(N):
    g=N('body'); C=(-.008,0,0); L=PRINT['tomato']
    with g.at(T(*C),ZU):
        with g.use(METAL): g.lathe([(.0475,.0),(.0495,.002),(.0495,.006),(.0465,.008),(.0465,.012)],STEEL2,40); g.lathe([(.0465,.085),(.0465,.089),(.0495,.091),(.0495,.096),(.047,.097),(.044,.097),(.044,.05)],STEEL2,40); g.lathe([(.046,.003),(0,.003)][::-1],STEEL,40)
        with g.use(GLOSS): g.lathe([(.0447,.071),(.03,.074),(0,.075)],hexc('e2301f'),36); [g.ball((.022*math.cos(a),.074,.022*math.sin(a)),(.013,.007,.013),hexc('ff4b32'),14,8) for a in(.3,2.2,4.4)]
        for k in range(2):
            for i in range(20):
                a,b=[math.pi*(k+j/20)+(-math.pi/2) for j in(i,i+1)]; f=lambda t,y,r=.0468:(r*math.sin(t),y,r*math.cos(t)); u=lambda j:L[0]+(L[2]-L[0])*j/20
                with g.use(mat='print'): g.quad([f(a,.0115),f(b,.0115),f(b,.0855),f(a,.0855)],W,[(u(i),L[3]),(u(i+1),L[3]),(u(i+1),L[1]),(u(i),L[1])])
    g=N('top_lid')
    with g.at(fr((.041,0,.097),(0,1,0),(-.07,0,.069))):      # bent back on its last bit of rim
        n=48; out=[((.046+(.0014 if i%2 else -.0012))*math.sin(2*math.pi*i/n),.048-(.046+(.0014 if i%2 else -.0012))*math.cos(2*math.pi*i/n)) for i in range(n)]
        with g.use(METAL): g.slab(out,-.0012,.0012,STEEL2,STEEL,.0004); [g.ring((0,.048,0),r,.0011,STEEL,36,6,up=(0,0,1)) for r in(.034,.022)]
@gag('cheese')
def _(N):
    g=N('cheese'); Y,Y2,H=map(hexc,('ffd23c','ffe27a','e2a01c')); P=[(-.75,0)]+[(-.75+1.42*math.cos(a),1.42*math.sin(a)) for a in [-.4545+.909*i/16 for i in range(17)]]; P=[(min(x,.55),z) for x,z in P]
    with g.at(FACING): g.slab(P,-.3,.3,Y,Y,.05)
    def hole(c,r,o):
        with g.at(aim(c,add(c,o))),g.use(SATIN): g.lathe([(r*1.1,-.004),(r*1.06,.012),(r*.94,.012),(r*.8,.004)],Y2,24); g.lathe([(r*.86,.007),(0,.007)],blend(lambda i,j:H if i else hexc('c9830f')),24)
    for s in(1,-1): [hole((x,s*-.3,z),r,(0,-s,0)) for x,z,r in((.1,.19,.13),(.15,-.23,.1),(-.25,-.0,.09),(.37,.0,.07),(-.02,-.06,.05),(.35,.36,.06))]
    A=(math.sin(.4545),0,math.cos(.4545)); B=(-A[0],0,A[2]); 
    for u,(q,w) in((sub((0,0,0),(A[0],0,-A[2])),(.0,1)),(sub((0,0,0),(A[0],0,A[2])),(0,-1))):
        for d,y,r in((.5,-.08,.1),(1.0,.1,.12),(.8,-.17,.06)): hole((-.75+d*math.cos(.4545),y,w*d*math.sin(.4545)),r,u)
@gag('pink-slip','bounced-check')
def _(N,name):
    g=N(name); x,y=(-.182,-.107) if name=='pink-slip' else (-.207,-.122); paper(g,(0,0,0),(x,0,0),(x,y,0),(0,y,0),PRINT['pink' if name=='pink-slip' else 'check'],.0016,.008,rim=PINK if name=='pink-slip' else hexc('b8e6c6'))
@gag('shredder-paper')
def _(N):
    g=N('shredder-paper'); A,B,C,D=(-.114,.126,.782),(.233,.303,-.204),(1.918,-.022,.33),(1.571,-.2,1.316); paper(g,C,D,A,B,PRINT['legal'],.012,.05,m=14,n=8)
@gag('newspaper')
def _(N):
    g=N('g1'); S_=PRINT['news']; Q=hexc('d9d4c4')
    for s,z in((1,0),(-1,-.1)):
        f=lambda y:-.05+s*(.006+.044*(y/.5)**.55)
        for i in range(12):
            a,b=.5*i/12,.5*(i+1)/12; v=lambda y:S_[1]+(S_[3]-S_[1])*y/.5; P=[(0,b,f(b)),(-.5,b,f(b)),(-.5,a,f(a)),(0,a,f(a))]
            if s<0: P=[P[1],P[0],P[3],P[2]]
            with g.use(mat='print'): g.quad(P,W,[(S_[0],v(b)),(S_[2],v(b)),(S_[2],v(a)),(S_[0],v(a))])
        with g.use(MATTE):
            for k in range(1,4): h=lambda y,k=k:-.05+s*(.006+.044*(y/.5)**.55)*(1-k*.24); g.skin([[(-.5+.004*k,.5*i/8,h(.5*i/8)) for i in range(9)],[(-.004*k,.5*i/8,h(.5*i/8)) for i in range(9)]],Q if k%2 else BONE); g.tube([(-.5,.497-.004*k,h(.5)),(0,.497-.004*k,h(.5))],.0028,Q,4)
    g.tube([(-.5,.004,-.05),(0,.004,-.05)],.008,BONE,8); g.tube([(-.25-.03,.0,-.05)]*1+[(-.22,.0,-.05)],.002,Q,4)
def tie(g,L,th,a,b,w,slant=.8,dots=None):
    """a flat tie blade: rows of (height, left, right). Its mesh runs along the stripes, so their edges are clean."""
    lo,hi=L[0][0],L[-1][0]
    def at(y):
        for (y0,l0,r0),(y1,l1,r1) in zip(L,L[1:]):
            if y0<=y<=y1: t=(y-y0)/(y1-y0) if y1>y0 else 0; return l0+(l1-l0)*t,r0+(r1-r0)*t
        return L[-1][1:] if y>hi else L[0][1:]
    puff=lambda x,y:(lambda l,r:th*(1-abs(2*(x-l)/max(r-l,1e-6)-1)**3)*(.55+.45*min(1,(y-lo)/(hi-lo)*8)))(*at(y))
    big=max(abs(v) for q in L for v in q[1:])*abs(slant); m=14; k0,k1=math.floor((lo-big)/w*4),math.ceil((hi+big)/w*4); R=[]
    for i in range(k0,k1+1):
        row=[]
        for j in range(m+1):
            y=min(hi,max(lo,i*w/4))
            for _ in range(12): l,r=at(y); x=l+(r-l)*j/m; y=.5*y+.5*min(hi,max(lo,i*w/4-x*slant))
            l,r=at(y); x=l+(r-l)*j/m; row.append((x,y,puff(x,y)))
        R.append(row)
    col=(lambda i:a) if dots else (lambda i:b if ((i+k0)//4)%2 else a)
    g.skin(R,lambda i,j:col(i)); g.skin([[(x,y,-z*.5) for x,y,z in r][::-1] for r in R],lambda i,j:mix(col(i),INK,.3))
    for u,v,q in dots or []:      # a dot follows the blade and stops at its edge
        def p(r,t): y=min(hi,max(lo,v+r*math.sin(t))); l,e=at(y); x=min(e,max(l,u+r*math.cos(t))); return (x,y,puff(x,y)+th*.05)
        rows=[[p(q*r,2*math.pi*k/28) for k in range(28)] for r in(1,.7,.35,.0)]; g.skin(rows,b,True)
        g.skin([[(x,y,-z*.5-th*.05) for x,y,z in r][::-1] for r in rows],mix(b,INK,.15),True)
@gag('clip-on-tie')
def _(N,name):
    g=N('clip-on-tie'); P,Y=hexc('6a2a9c'),hexc('ffd53a')
    with g.at(back(TREE['clip-on-tie']),fr((.13,.45,.33),(1,.06,.03),(-.02,1,.075))):
        s=lambda y:y-.45
        with g.use(SATIN): tie(g,[(-2.62,-.01,.01),(-2.27,-.31,.31),(-1.4,-.27,.27),(-.6,-.21,.21),(.05,-.15,.15)],.05,P,Y,.34)
        with g.at(T(0,.17,.03)): tie(g,[(-.2,-.13,.13),(-.05,-.2,.2),(.22,-.26,.26),(.29,-.2,.2)],.13,Y,P,.16,-.8)
        with g.use(MATTE):
            for k in(1,-1): out=[(.05,.38),(.27,.12),(.62,.40),(.32,.72)]; out=[(k*x,y) for x,y in out]; g.slab(out if k>0 else out[::-1],-.1,-.04,W,hexc('dfe6f4'),.02)
        with g.use(METAL): g.box((0,.36,-.16),(.34,.1,.05),STEEL2,.02); g.box((0,.2,-.19),(.12,.34,.03),STEEL,.012)
@gag('half-windsor')
def _(N):
    g=N('half-windsor'); O,G_=hexc('ff8a24'),hexc('2fae52')
    with g.at(T(-.127,.005,0),FACING):
        D=[(-.045,.10,.026),(.035,.075,.022),(.045,.145,.026),(-.04,.175,.024),(.012,.225,.022),(0,.035,.016),(-.075,.125,.013),(.07,.1,.013),(-.035,.255,.016)]
        with g.use(SATIN): tie(g,[(.014,-.003,.003),(.115,-.101,.101),(.18,-.085,.085),(.26,-.052,.052),(.325,-.024,.024)],.013,O,G_,.03,0,D); g.at(T(0,0,.008)).__enter__(); tie(g,[(.312,-.026,.026),(.328,-.044,.044),(.352,-.055,.055),(.363,-.046,.046)],.02,O,G_,.02,0,[(-.02,.338,.012),(.026,.348,.011)]); g.__exit__()
@gag('power-tie')
def _(N):
    g=N('power-tie'); R,P=hexc('ea2436'),hexc('5b2aa8'); c=(-.19,0,.168)
    with g.at(T(*c),FACING),g.use(SATIN):
        for k in(1,-1):
            def p(t,j):
                a=2*math.pi*j/24; x=k*(.03+.152*t); h=.042+.142*math.sin(min(1,t*1.12)*math.pi*.5)**1.3*(1-.10*max(0,t-.85)/.15); d=.012+.032*math.sin(math.pi*min(1,t*.95+.05)); return (x+k*.012*math.cos(a)*t,h*math.sin(a),d*math.cos(a)*(1+.22*math.cos(3*a)*(1-t)))
            # each row leans, so the stripes cross the bow at a slant
            rows=[[p(min(1,max(0,-.4+1.8*i/30+.38*math.sin(2*math.pi*j/24))),j) for j in range(24)] for i in range(31)]; rows=rows if k<0 else [r[::-1] for r in rows]; g.skin(rows,lambda i,j:P if (i//4)%2 else R,True); e=rows[-1]; m=sc((sum(q[0] for q in e),0,0),1/24)
            for j in range(24): g.tri([m,e[j],e[(j+1)%24]],mix(R,INK,.25))
        g.box((0,0,0),(.075,.105,.07),lambda f:R,.026); [g.box((x,0,.0335),(.01,.075,.006),P,.0028) for x in(-.014,.014)]
@gag('teeth')
def _(N):
    GM,GM2=hexc('ff6f93'),hexc('e8446f'); U=[(-.106,-.125),(-.106,-.05),(-.106,.0),(-.085,.062),(-.038,.098),(.038,.098),(.085,.062),(.106,.0),(.106,-.05),(.106,-.125)]; P=curve(U,6)
    def jaw(g,z0,z1,edge,seed):
        with g.use(GLOSS):
            out=[(x*1.0,y) for x,y in P][::-1]; g.slab(out,z0,z1,GM,GM2,.006)
            g.tube([(x*1.04,y*1.04 if y>0 else y,(z0+z1)/2+(z1-z0)*.12*edge*-1) for x,y in P],.019,GM,10)
            L=[0]
            for a,b in zip(P,P[1:]): L.append(L[-1]+dist(a,b))
            for k in range(11):
                s=L[-1]*(k+.5)/11; i=max(q for q in range(len(L)-1) if L[q]<=s); t=(s-L[i])/(L[i+1]-L[i]); x,y=[P[i][q]+(P[i+1][q]-P[i][q])*t for q in(0,1)]; d=unit((P[i+1][0]-P[i][0],P[i+1][1]-P[i][1],0)); o=(-d[1],d[0],0); big=1.12 if 3<k<7 else 1
                with g.at(fr(add((x,y,edge_z[edge]),sc(o,.012)),d,(0,0,1))): g.box((0,0,0),(.0335*big,.043,.022),W,.0095)
    edge_z={1:.0445,-1:.0845-.0637}
    jaw(N('teeth'),.0,.03,1,1); g=N('joint_upper_con')
    with g.at(back(TREE['joint_upper_con'])):
        edge_z[-1]=.0855; jaw(g,.098,.128,-1,2)
        with g.use(METAL):
            K_=hexc('35b6c9'); g.cyl((0,0,.125),(0,0,.135),.034,GOLD,n=24,bev=.004); g.cyl((0,0,.132),(0,0,.2),.012,K_,n=14)
            for k in(1,-1): g.ring((k*.043,0,.232),.030,.0125,K_,26,10,up=(0,1,0))
            g.box((0,0,.212),(.05,.024,.04),K_,.011)
@gag('lawbook')
def _(N):
    g=N('lawbook'); C,C2=hexc('8c1c3a'),hexc('6a1029')
    with g.use(SATIN):
        g.box((-.365,-.5,.0125),(.77,1.0,.025),C,.01); g.box((-.365,-.5,.2205),(.77,1.0,.025),C,.01)
        with g.at(T(0,-.5,.1165)): g.lathe([(.1165,-.5),(.1165,.5)],C2,16,(0,180)); g.lathe([(.095,-.5),(.1165,-.5)],C2,16,(0,180)); g.lathe([(.1165,.5),(.095,.5)],C2,16,(0,180))
    if True:
        for i in range(13): g.box((-.352,-.5,.0325+.0137*i+.0068),(.70-.004*(i%2),.94-.006*(i%2),.0137),BONE if i%2 else hexc('e6d6b2'))
    with g.use(METAL):
        for y in(-.08,-.16,-.84,-.92):
            with g.at(T(0,y,.1165)): g.lathe([(.117,-.012),(.1215,-.008),(.1215,.008),(.117,.012)],GOLD,16,(0,180))
        for s,z in((1,.2335),(-1,-.0005)):
            for a,b in(((-.70,-.05),(-.05,-.05)),((-.70,-.95),(-.05,-.95)),((-.70,-.05),(-.70,-.95)),((-.05,-.05),(-.05,-.95))): g.box(((a[0]+b[0])/2,(a[1]+b[1])/2,z),(abs(a[0]-b[0])+.014,abs(a[1]-b[1])+.014,.006),GOLD)
            # the scales of justice, top toward the hand's far side
            with g.at(T(-.375,-.5,z),RZ(180)):
                g.box((0,.02,0),(.022,.46,.012),GOLD,.004); g.box((0,-.21,0),(.2,.035,.012),GOLD,.004); g.box((0,.2,0),(.42,.022,.012),GOLD,.004); g.ball((0,.265,0),(.03,.03,.012),GOLD,14,8)
                for x in(-.2,.2): g.tube([(x-.075,.03,0),(x,.2,0),(x+.075,.03,0)],.005,GOLD,5); g.slab([(x+.095*math.cos(t),.03+.07*math.sin(t)) for t in [math.pi+math.pi*k/10 for k in range(11)]],-.006,.006,GOLD)
@gag('redtape')
def _(N):
    g=N('redtape'); R,R2=hexc('ee1f2f'),hexc('b30f1f'); r0,r1=.24,.47
    with g.at(T(0,0,0),ZU),g.use(GLOSS): 
        g.lathe([(r1,.0),(r1,.269)],R,48)
    for z,s in((.262,1),(.007,-1)):
        with g.use(SATIN):
            k=9
            for i in range(k):
                a,b=[r0+(r1-r0)*(i+q)/k for q in(0,1)]; n=48
                for j in range(n):
                    c=lambda r,q:(r*math.cos(2*math.pi*q/n),r*math.sin(2*math.pi*q/n),z+(.007*s if r in(a,) else 0)); P=[c(a,j),c(b,j),c(b,j+1),c(a,j+1)]; g.quad(P if s>0 else P[::-1],R if i%2 else R2)
    with g.at(ZU),g.use(MATTE): g.lathe([(.2,.0),(.245,.0),(.245,.269),(.2,.269),(.2,.0)][::1],hexc('d9b27c'),40)
    P=curve([(-.33,.335,0),(-.48,.41,0),(-.72,.5,0),(-.95,.66,0),(-1.257,.76,0)],6); 
    with g.use(GLOSS):
        for a,b in zip(P,P[1:]):
            n=sc(unit(cross(sub(b,a),(0,0,1))),.01); q=lambda p,z,s:add((p[0],p[1],z),sc(n,s)); g.quad([q(a,0,1),q(a,.269,1),q(b,.269,1),q(b,0,1)],R); g.quad([q(b,0,-1),q(b,.269,-1),q(a,.269,-1),q(a,0,-1)],R2)
@gag('tape-band')
def _(N):
    """one loose loop round a Toon, with a loose end. y is up."""
    g=N('tape-band'); R,R2=hexc('ee1f2f'),hexc('b30f1f'); n=48
    with g.use(GLOSS):
        f=lambda j,y,r:((r+.05*j/n)*math.sin(2*math.pi*j/n),y+.10*j/n+.03*math.sin(4*math.pi*j/n),(r+.05*j/n)*math.cos(2*math.pi*j/n))
        for r,c in((1.0,R),(.985,R2)):
            rows=[[f(j,y,r) for j in range(n+6)] for y in(-.21,.21)]; g.skin(rows if c==R else [q[::-1] for q in rows],c)
# ------------------------------------------------------------------ held in the hand
@gag('phone')
def _(N):
    g=N('phone'); R=hexc('e01c36'); D=hexc('9c0f24')
    with g.at(SIDEWAYS),g.use(GLOSS): g.slab([(-.748,.05),(.516,.05),(.516,.321),(.03,.335),(.0,.55),(-.06,.548),(-.748,.235)],-.03,.872,R,R,.035)
    with g.use(MATTE): g.box((.421,-.116,.03),(.86,1.2,.05),INK,.02)
    with g.use(GLOSS): [g.box((x,.2,.35),(.2,.34,.12),D,.04) for x in(-.0+.09,.75)]
    K_=PRINT['keys']
    with g.at(fr((.421,-.392,.402),(1,0,0),(0,.755,.334))):
        with g.use(SATIN): g.box((0,0,.004),(.72,.68,.02),D,.01)
        for i in range(12):
            c,r=i%3,i//3; x,y=-.22+.22*c,.24-.16*r
            with g.use(GLOSS): g.box((x,y,.035),(.17,.125,.05),BONE,.018)
            u=lambda a:K_[0]+(K_[2]-K_[0])*a/3; v=lambda b:K_[1]+(K_[3]-K_[1])*b/4; h,k=.062,.047; printed(g,[(x-h,y-k,.0615),(x+h,y-k,.0615),(x+h,y+k,.0615),(x-h,y+k,.0615)],(u(c+.12),v(r+.08),u(c+.88),v(r+.92)))
@gag('receiver')
def _(N):
    g=N('receiver'); R=hexc('e01c36'); P=[(-.13,.193,.50),(-.13,.193,.60),(-.06,.193,.69),(.1,.193,.725),(.415,.193,.735),(.73,.193,.725),(.89,.193,.69),(.96,.193,.60),(.96,.193,.50)]
    with g.use(GLOSS): 
        g.tube(curve(P,5),lambda t:.105+.03*abs(2*t-1)**3,R,16,flat=1.)
        for x in(-.1,.93): g.cyl((x,.193,.345),(x,.193,.52),.155,R,.135,26,.03); 
    with g.use(MATTE):
        for x in(-.1,.93): g.disc((x,.193,.343),.125,INK,24,(0,0,-1)); [g.disc((x+.07*math.cos(a),.193+.07*math.sin(a),.341),.014,STEEL,8,(0,0,-1)) for a in [math.pi*k/3 for k in range(6)]]+[g.disc((x,.193,.341),.014,STEEL,8,(0,0,-1))]
@gag('shredder')
def _(N):
    g=N('shredder'); A,B=hexc('8f9bb5'),hexc('5b6884')
    with g.at(SIDEWAYS),g.use(SATIN): g.slab([(-.078,-.032),(.072,-.032),(.061,.08),(-.067,.08)],-.182,.118,A,A,.012)
    with g.use(GLOSS): g.box((-.032,-.003,.0845),(.296,.124,.02),INK,.008); g.box((-.032,-.003,.0935),(.276,.034,.006),hexc('0c0c14'),.002)
    with g.use(METAL):
        for i in range(17):
            for s in(1,-1): x=-.158+.0157*i; g.tri([(x,-.003+s*.016,.0975),(x+.0157,-.003+s*.016,.0975),(x+.0078,-.003+s*.002,.0975)][::s],STEEL2)
        g.box((-.032,-.0735,.03),(.14,.006,.036),STEEL2,.002)
    with g.use(GLOSS): g.ball((.095,-.045,.094),(.009,.009,.005),hexc('4dff6a'),12,8); g.ball((.072,-.045,.094),(.009,.009,.005),RED,12,8)
@gag('pen')
def _(N):
    g=N('pen'); a,b=(-.018,-.126,-.111),(-.173,1.166,-.0895); L=dist(a,b); B=hexc('23306e')
    with g.at(aim(a,b)):
        with g.use(GLOSS): g.lathe([(0,0),(.03,.004),(.045,.03),(.052,.12),(.057,.4),(.057,.66),(.05,.76),(.046,.92)],bands((2,GOLD),(3,B),(1,B),(1,INK),(1,INK)),24)
        with g.use(METAL):
            g.lathe([(.058,.64),(.062,.648),(.062,.688),(.058,.696)],GOLD,24); g.lathe([(.044,.9),(.05,.91),(.05,.935),(.034,.95)],GOLD,24); g.tube(curve([(0,.62,.06),(0,.5,.075),(0,.2,.07),(0,.14,.06)],4),.011,GOLD,8); g.ball((0,.14,.064),.016,GOLD,10,8)
            g.tube([(0,.94,0),(0,1.02,.004),(0,1.12,.004),(0,1.22,.002),(0,L,0)],[.034,.044,.034,.014,.002],GOLD,16,flat=.45)
        g.box((0,1.12,.02),(.004,.2,.004),INK); g.ball((0,1.03,.022),(.008,.008,.004),INK,8,6)
@gag('pencil')
def _(N):
    g=N('pencil'); a,b=(-.218,-1.358,.088),(.172,.07,-.055); L=dist(a,b); Y,Y2=hexc('ffce26'),hexc('f0a512')
    with g.at(aim(a,b)):
        q=lambda r,y,d=0:[(r*math.sin(math.pi*(k//2)/3+(.12 if k%2 else -.12)),y+(d if k%2==0 else d),r*math.cos(math.pi*(k//2)/3+(.12 if k%2 else -.12))) for k in range(12)]
        with g.use(GLOSS): g.lathe([(0,0),(.012,.006),(.028,.09)],INK,14)
        with g.use(MATTE): g.lathe([(.028,.09),(.077,.285)],hexc('f0c890'),24)
        with g.use(GLOSS): g.skin([q(.086,.27),q(.086,L-.34)],lambda i,j:Y if j%2==0 or (j//2)%2 else Y2,True)
        with g.use(METAL): g.lathe([(.084,L-.35),(.092,L-.345)]+[(.088+(.006 if k%2 else 0),L-.33+.025*k) for k in range(7)]+[(.092,L-.15),(.084,L-.145)],GRN,24)
        with g.use(SATIN): g.lathe([(.084,L-.16),(.086,L-.05),(.075,L-.012),(.05,L),(0,L+.004)],hexc('ff8fa8'),24)
@gag('sharpener')
def _(N):
    g=N('sharpener')
    with g.at(fr((-.019,.162,-.3025),(.556,-.025,-.05),(.053,1.114,.043))):
        with g.use(SATIN): g.box((0,.05,0),(.56,1.01,.56),hexc('c4622d'),.07); [g.box((0,y,0),(.574,.05,.574),hexc('8f3f1a'),.02) for y in(.45,.1)]
        with g.use(GLOSS): g.box((0,-.48,0),(.58,.16,.58),hexc('3c5a86'),.05)
        with g.use(METAL): g.ring((0,-.56,0),.13,.03,STEEL2,32,10)
        g.disc((0,-.562,0),.12,hexc('0d0d16'),28,(0,-1,0))
        with g.use(METAL): [g.tri([(.12*math.sin(a),-.564,.12*math.cos(a)),(.12*math.sin(a+.3),-.564,.12*math.cos(a+.3)),(.05*math.sin(a+.4),-.564,.05*math.cos(a+.4))],STEEL) for a in [math.pi*k/4 for k in range(8)]]
        with g.use(METAL): g.cyl((.28,.2,0),(.36,.2,0),.05,STEEL2,n=16,bev=.01); g.tube([(.34,.2,0),(.36,.38,0)],.022,STEEL2,8)
        with g.use(GLOSS): g.ball((.36,.4,0),.05,RED,14,10)
@gag('pad')
def _(N):
    g=N('pad'); c=(.0085,-.578,.053)
    with g.use(MATTE):
        g.box((c[0],c[1],.012),(.759,.984,.024),hexc('9a6a3c'),.008)
        for i in range(6): g.box((c[0],c[1],.03+.0126*i),(.745-.006*(i%2),.97-.006*(i%2),.0126),hexc('ffe978') if i%2 else hexc('f0cf4a'))
        g.box((c[0],c[1],.1015),(.745,.97,.008),hexc('fff08c'),.002)
        for i in range(10): g.box((c[0]+.03,-.27-.083*i,.1062),(.64,.007,.001),hexc('7fb4e8'))
        for x in(-.255,-.24): g.box((x,-.63,.1064),(.006,.85,.001),hexc('f07088'))
        for i,w in enumerate((.42,.5,.3)): g.tube([(-.19+w*k/22,-.245-.083*i-.0+.016*math.sin(k*1.9+i),.108) for k in range(23)],.005,NAVY,4)
    with g.use(SATIN): g.box((c[0],-.125,.058),(.768,.085,.108),RED,.012)
@gag('rubber-stamp')
def _(N):
    g=N('rubber-stamp'); WD,WD2=hexc('c97b3a'),hexc('9c5526')
    with g.at(T(.4055,0,-.2)):
        with g.use(GLOSS): g.box((0,-.74,-.02),(.98,.42,.49),WD,.05); g.box((0,-.56,-.02),(1.0,.08,.51),WD2,.03)
        with g.use(MATTE): g.box((0,-.985,-.02),(.96,.09,.47),RED,.015)
        printed(g,[(-.44,-1.031,-.215),(.44,-1.031,-.215),(.44,-1.031,.175),(-.44,-1.031,.175)],PRINT['stamp'])
        with g.at(T(0,-.55,-.06),S(1,1,1)),g.use(GLOSS): g.lathe([(.24,.0),(.2,.07),(.1,.17),(.085,.28),(.12,.36),(.2,.44),(.235,.53),(.215,.62),(.13,.68),(0,.695)],WD2,28)
        with g.use(METAL): g.ring((0,-.42,-.06),.115,.02,GOLD,28,8)
@gag('smile')
def _(N,name):
    g=N('scale_joint_sign')
    with g.at(back(TREE['scale_joint_sign'])):
        with g.use(SATIN): g.cyl((.21,.02,-.406),(.215,.03,1.56),.055,hexc('d99b5a'),n=16,bev=.03)
        for s in(-1,1):     # the same grin on both sides
            with g.at(T(.222,0,1.96),FACING) if s<0 else g.at(T(.222,0,1.96),RZ(180),FACING):
                R,D=hexc('f0264e'),hexc('a60d30'); top=lambda t:.43-.13*(1-(2*t-1)**2)-.10*math.exp(-((2*t-1)/.16)**2)+.05*math.exp(-((abs(2*t-1)-.3)/.2)**2); bot=lambda t:.43-.96*(1-(2*t-1)**2)**.62; xs=lambda t:-.97+1.94*t; n=36
                it=lambda t:.36-.18*(1-(2*t-1)**2); ib=lambda t:.36-.72*(1-(2*t-1)**2)**.62
                with g.use(MATTE): out=[(xs(i/n)*.9,ib(i/n)) for i in range(n+1)]+[(xs(i/n)*.9,it(i/n)) for i in range(n-1,0,-1)]; g.slab(out,-.0,.03,D)
                with g.use(GLOSS):
                    for a,b,r in((top,it,.10),(ib,bot,.12)): g.tube([(xs(i/n)*(.95),(a(i/n)+b(i/n))/2,.045) for i in range(n+1)],lambda t,a=a,b=b:max(.035,abs(a(t)-b(t))*.56),R,14,flat=.7)
                    for k in range(8):
                        x0,x1=[(-.80+1.6*q/8) for q in(k,k+1)]; t=((x0+x1)/2/.9+.97)/1.94; h0,h1=it(t)-.02,max(ib(t)+.03,it(t)-.42); g.box(((x0+x1)/2,(h0+h1)/2,.055),((x1-x0)*.96,max(.05,h0-h1),.08),W,.03)
    g=N('scale_sparkle')
    with g.at(back(TREE['scale_sparkle']),T(.615,-.12,2.04),FACING),g.use(mat='glow'):
        g.slab([(r*math.sin(math.pi*k/8),r*math.cos(math.pi*k/8)) for k,r in reversed(list(enumerate([.5,.07,.2,.07]*4)))],-.008,.008,hexc('fff7c2')); g.ball((0,0,0),(.1,.1,.04),W,14,8)
TREE={}
@gag('golf-club')
def _(N):
    g=N('golf-club'); a,b=(-.708,-.045,.0),(2.2,.85,-2.36)
    with g.at(aim(a,b)):
        L=dist(a,b)
        with g.use(METAL): g.lathe([(.05,.6),(.042,L)],STEEL2,18)
        with g.use(MATTE): g.lathe([(0,-.02),(.062,-.01),(.075,.03),(.06,.1)]+[(.062+(.006 if k%2 else 0),.12+.035*k) for k in range(18)]+[(.055,.77),(.045,.78)],hexc('d42a3a'),18)
        with g.use(GLOSS): g.lathe([(.05,L-.22),(.07,L-.2),(.075,L-.02),(.06,L)],INK,18)
    x=unit((.78,-.28,.03)); 
    with g.at(fr((2.52,.72,-2.36),x,(0,0,1))):
        with g.use(GLOSS): g.ball((.05,0,0),(.48,.17,.24),hexc('b5521f'),30,18); g.ball((.02,.03,-.02),(.4,.152,.2),hexc('d8722f'),26,14)
        with g.use(METAL): g.box((.06,-.03,.2),(.62,.2,.05),GOLD,.02); [g.box((.06,-.09+.04*k,.227),(.5,.008,.006),DARK) for k in range(4)]
@gag('golf-ball')
def _(N):
    g=N('golf-ball'); c=(0,.138,.125); r=.126; g.fin=GLOSS; g.ball(c,r,hexc('fbfcff'),36,22); n=92
    for i in range(n):
        z=1-2*(i+.5)/n; a=math.pi*(1+5**.5)*i; q=math.sqrt(1-z*z); o=(q*math.cos(a),q*math.sin(a),z)
        with g.at(aim(add(c,sc(o,r*.985)),add(c,sc(o,2*r)))),g.use(SATIN): g.lathe([(r*.125,.0021),(r*.07,.0024),(0,.0024)],blend(lambda i,j:hexc('b9c4dc') if i==0 else hexc('dbe2f0')),12)
@gag('rollodex')
def _(N):
    g=N('roll-o-dex'); A,B=hexc('6f7f9c'),hexc('46536d')
    with g.at(SIDEWAYS),g.use(GLOSS): g.slab([(-.40,.0),(.397,.0),(.445,.2),(.44,.23),(-.445,.23),(-.45,.2)],-.375,.375,A,A,.03)
    with g.use(GLOSS):
        for s in(1,-1): g.box((s*.352,0,.27),(.035,.2,.42),B,.015); g.cyl((s*.33,0,.42),(s*.42,0,.42),.09,RED,n=24,bev=.02); g.cyl((s*.41,0,.42),(s*.43,0,.42),.045,GOLD,n=18,bev=.008)
    with g.use(MATTE):
        n=30
        for k in range(n):
            t=2*math.pi*k/n+.05; o=(0,math.cos(t),math.sin(t)); 
            if o[2]*.36+.41<.03: continue
            with g.at(fr((0,.085*o[1],.41+.085*o[2]),(1,0,0),o)): g.box((0,.14,0),(.58,.27,.007),W if k%2 else BONE,.0); g.box((-.2+.1*(k%5),.29,0),(.11,.035,.009),RAIN[k%4],.0); g.box((0,.2,.0045),(.44,.012,.001),hexc('8fa6cc')); g.box((-.05,.16,.0045),(.34,.012,.001),hexc('b9c6de'))
        with g.at(fr((0,-.13,.43),(1,0,0),(0,-.45,.6))): g.box((0,.21,-.0),(.62,.40,.01),W,.004); g.box((0,.33,.007),(.5,.05,.002),RED); [g.box((0,.25-.055*k,.007),(.48,.013,.002),hexc('8fa6cc')) for k in range(4)]
@gag('calculator')
def _(N):
    g=N('calculator'); A=hexc('f2e2b4'); 
    with g.at(SIDEWAYS),g.use(SATIN): g.slab([(-.55,-.186),(.45,-.46),(.45,-.1),(-.55,-.08)],-.773,-.049,A,A,.035)
    with g.at(fr((-.411,-.05,-.323),(-1,0,0),(0,1,-.274))):
        with g.use(MATTE): g.box((0,-.13,.0),(.62,.66,.02),hexc('5a4a63'),.008)
        with g.use(GLOSS):
            for r in range(5):
                for c in range(5): g.box((-.24+.12*c,.13-.13*r,.03),(.095,.1,.05),(RED if r==4 and c==4 else ORG if c==4 else hexc('4f8df0') if r==0 else W),.016)
            g.box((0,.31,.03),(.6,.16,.06),INK,.02)
        with g.use(mat='glow'): 
            for k in range(6): g.box((-.2+.08*k,.31,.064),(.045,.012,.003),hexc('7dffa0')); [g.box((-.2+.08*k+q*.022,.31+w*.026,.064),(.01,.04,.003),hexc('7dffa0')) for q in(1,-1) for w in(1,-1) if (k+q+w)%4]
        with g.use(GLOSS): g.cyl((-.34,.43,.06),(.34,.43,.06),.1,DARK,n=22,bev=.02)
    with g.use(MATTE): g.cyl((-.68,.24,-.44),(-.158,.24,-.44),.115,W,n=24,bev=.01)
    P=curve([(.33,-.50),(.42,-.72),(.63,-.92),(.9,-1.13),(1.08,-1.32),(1.18,-1.41)],5); 
    with g.use(MATTE):
        for i,((y0,z0),(y1,z1)) in enumerate(zip(P,P[1:])):
            for s in(1,-1): q=[(-.42-s*.25,y0,z0+s*.003),(-.42+s*.25,y0,z0+s*.003),(-.42+s*.25,y1,z1+s*.003),(-.42-s*.25,y1,z1+s*.003)]; g.quad(q[::-1],W)
            if i%2:
                m=(-.42,(y0+y1)/2,(z0+z1)/2); d=unit((0,y1-y0,z1-z0))
                with g.at(fr(m,(1,0,0),d)): g.box((.03,0,0),(.26+.06*(i%3),.018,.014),RED if i%8==7 else hexc('5a6a90'))
@gag('cigar')
def _(N):
    g=N('cigar'); B,B2=hexc('8a5228'),hexc('7d4822')
    with g.at(T(.0125,-.15,.0125)):
        L=[(0,0),(.004,.0003),(.0062,.004),(.0085,.012),(.0112,.05),(.0132,.1),(.0135,.128)]
        with g.use(MATTE): g.lathe(L,lambda i,j:B if (i+j//3)%2 else B2,24,twist=.35); g.lathe([(.0132,.134),(.0128,.144),(.009,.1485),(0,.1495)],lambda i,j:hexc('d8d8de') if (i+j)%2 else hexc('aeb0bc'),20)
        with g.use(mat='glow'): g.lathe([(.0134,.127),(.0138,.1305),(.0134,.1345)],hexc('ff6a1f'),24)
        with g.use(METAL): g.lathe([(.0123,.062),(.0136,.0625),(.0142,.084),(.0129,.0845)],bands((1,GOLD),(1,RED),(1,GOLD)),24); g.ball((0,.0735,.0136),(.0055,.0075,.0022),GOLD,14,8)
@gag('watercooler')
def _(N):
    g=N('watercooler'); D=(.175,.338,-.966); U=(1.595,-1.076,-.086); x=cross(U,D)
    with g.at(fr((-.783,.387,.009),x,U)):
        with g.use(GLOSS): g.box((0,.2,0),(1.0,.42,1.0),hexc('f3f6fc'),.09)
        with g.use(SATIN): g.box((0,.03,0),(1.04,.09,1.04),hexc('8fa3c4'),.03); g.box((0,.22,.5),(.62,.24,.05),hexc('56688c'),.02)
        for s,c in((-1,hexc('2f8df2')),(1,RED)):
            with g.use(METAL): g.cyl((s*.0+.02+s*.15,.25,.5),(s*.15+.02,.25,.64),.045,STEEL2,n=14,bev=.01); g.cyl((s*.15+.02,.26,.66),(s*.15+.02,.12,.66),.034,STEEL2,.028,14,.008)
            with g.use(GLOSS): g.box((s*.15+.02,.31,.66),(.1,.05,.13),c,.02)
        with g.use(GLOSS): g.lathe([(.5,.4),(.42,.47),(.24,.52)],hexc('dfe7f5'),32); g.lathe([(.17,.44),(.2,.5),(.26,.6),(.44,.72),(.45,.76),(.445,1.25),(0,1.27)],bands((4,hexc('46b4ff')),(1,hexc('6cc8ff')),(1,hexc('b4e6ff'))),36); [g.ball(p,r,hexc('d4f3ff'),12,8) for p,r in(((.2,.9,.38),.05),((-.14,1.05,.42),.04),((.05,.82,.44),.03),((-.3,.88,-.3),.05))]
        with g.use(mat='glass'): g.lathe([(.2,.46),(.3,.6),(.48,.72),(.49,.9),(.465,.93),(.49,.96),(.49,1.2),(.465,1.23),(.49,1.26),(.49,1.62),(.46,1.80),(.38,1.90),(.2,1.92),(0,1.9)],hexc('bfe6ff'),36)
# ------------------------------------------------------------------ out of the eyes
@gag('dagger')
def _(N):
    g=N('joint_dagger'); A,B,C=map(hexc,('f2f7ff','b9c8e4','93a5c8')); O=[(0,2.4),(-.27,1.12),(-.17,.05),(.17,.05),(.27,1.12)]
    with g.use(METAL):
        for s in(1,-1):
            q=lambda z,y,t=0:(s*t,y,z)
            for k in(1,-1):
                for P in((q(0,2.4),q(k*.255,1.12),q(0,1.12,.085)),(q(k*.255,1.12),q(k*.165,.03),q(0,.03,.075)),(q(k*.255,1.12),q(0,.03,.075),q(0,1.12,.085))): g.tri(list(P) if s*k>0 else [P[0],P[2],P[1]],A if k*s>0 else B)
        g.box((0,0,0),(.2,.13,.95),GOLD,.05); [g.ball((0,0,s*.48),(.11,.1,.1),GOLD,16,10) for s in(1,-1)]
        g.ball((0,-1.24,0),(.17,.15,.17),GOLD,20,12)
    with g.use(SATIN): g.lathe([(.15,-1.16)]+[(.15-.05*k/14+(.018 if k%2 else 0),-1.12+1.04*k/14) for k in range(15)]+[(.1,-.05)],lambda i,j:hexc('3247b8') if i%2 else hexc('232f86'),20)
    with g.use(GLOSS): [g.ball((s*.1,0,0),(.03,.045,.045),RED,14,8) for s in(1,-1)]; [g.ball((s*.0,-1.24,s*.15),(.05,.05,.04),RED,12,8) for s in(1,-1)]
@gag('evil-eye')
def _(N):
    g=N('evil-eye'); r=.0625
    with g.at(aim((-.003,0,.0035),add((-.003,0,.0035),(-.2,-1,.06))),S(r)):
        q=lambda a,b:(math.sin(a)*math.sin(b),math.cos(a),math.sin(a)*math.cos(b)); n=48; E,V,RD=hexc('f3d3ee'),hexc('d59ad6'),hexc('e3172b')
        def rows(A,f=1.): return [[tuple(v*f for v in q(a(j) if callable(a) else a,2*math.pi*j/n)) for j in range(n)] for a in A]
        with g.use(GLOSS):
            jag=lambda j:.86+(.2 if j%4==0 else .06 if j%2 else -.02)+.05*math.sin(j*1.7)
            g.skin(rows([math.pi,2.7,2.3,1.9,1.5,1.2]),blend(lambda i,j:mix(V,E,i/5)),True); g.skin(rows([1.2,jag]),E,True); g.skin(rows([jag,.62,.5]),blend(lambda i,j:[hexc('b80f22'),RD,hexc('ff5a2a')][i]),True)
            for k in range(11): b=2*math.pi*k/11+.2; g.tube([tuple(1.004*v for v in q(.95+.13*i,b+.1*math.sin(i*1.9+k))) for i in range(6)],lambda t:.022*(1-t)+.003,RD,6)
        with g.use(mat='glow'): g.skin(rows([.5,.36,.22],1.03),blend(lambda i,j:[hexc('0f7a1c'),hexc('3fe04a'),hexc('d6ff5a')][i]),True)
        with g.use(GLOSS): g.skin(rows([.23,.1,.0001],1.045),INK,True)
        with g.use(mat='glow'): g.ball(tuple(1.03*v for v in q(.27,-.8)),(.085,.03,.085),W,14,8)
# ------------------------------------------------------------------ the Protobots' own
@gag('bird')
def _(N):
    g=N('bird'); B,B2,Y=hexc('2fa8f0'),hexc('1878c8'),hexc('ffd83a'); c=.058
    with g.use(SATIN):
        g.ball((.01,0,c),(.068,.036,.034),B,24,14); g.ball((-.052,0,c+.017),(.032,.031,.030),B,22,14); g.ball((-.002,0,c-.012),(.052,.029,.026),Y,20,12)
        for s in(1,-1):
            for k,(l,a,w) in enumerate(((.155,.0,.02),(.142,.028,.019),(.12,.05,.018),(.092,.066,.017))): g.tube([(-.012+.006*k,s*.022,c+.012),(-.006+a*.5+.004*k,s*(.02+l*.5),c+.034),(.004+a,s*l,c+.02)],[.011,w*.9,.004],B if k%2==0 else B2,10,flat=.28)
        [g.tube([(.066,0,c+.004),(.092,s*.012,c+.012),(.12,s*.03,c+.016)],[.012,.013,.005],B2 if s else B,8,flat=.35) for s in(-1,0,1)]
    with g.use(GLOSS):
        g.tube([(-.076,0,c+.012),(-.09,0,c+.011),(-.108,0,c+.005)],[.014,.010,.001],ORG,12); [g.ball((-.069,s*.0195,c+.027),(.009,.008,.0105),W,14,10) for s in(1,-1)]; [g.ball((-.0755,s*.0215,c+.027),(.0045,.0045,.006),INK,10,8) for s in(1,-1)]
    with g.use(MATTE): [g.tube([(-.08,s*.012,c+.036),(-.066,s*.027,c+.042)],.0024,INK,5) for s in(1,-1)]
@gag('air-bag')
def _(N):
    g=N('air-bag'); A,B=hexc('ffffff'),hexc('d3def2')
    with g.at(ZU),g.use(SATIN):
        g.lathe([(.0,-.6),(.3,-.585),(.7,-.47),(.95,-.24),(1.03,0),(.95,.24),(.72,.46),(.42,.55),(.26,.57),(.2,.55),(0,.55)],lambda i,j:A if (j//4)%2 else mix(A,B,.6),48,ribs=12,rib=.018); g.ring((0,0,0),1.03,.03,B,48,8)
        for k in range(12): t=2*math.pi*k/12; g.tube([(r*math.sin(t),y,r*math.cos(t)) for r,y in((.3,.572),(.55,.525),(.76,.45))],.012,hexc('9fb2d6'),6)
    with g.use(METAL): g.cyl((0,0,.54),(0,0,.6),.2,GOLD,n=32,bev=.02)
    with g.use(GLOSS): g.box((0,0,.605),(.2,.05,.02),RED,.008); g.box((0,0,.605),(.05,.2,.02),RED,.008)
@gag('bent-bumper')
def _(N):
    g=N('bent-bumper'); P=[(-1+2*i/28,0,.0-.55*abs(-1+2*i/28)**2.1) for i in range(29)]
    with g.use(METAL): g.skin([[(p[0]+.0,y,p[2]+z) for y,z in [(.158*math.copysign(abs(math.cos(a))**.7,math.cos(a)),-.05+.068*math.copysign(abs(math.sin(a))**.7,math.sin(a))) for a in [2*math.pi*k/28 for k in range(28)]]] for p in P],hexc('a9b6cc'),True)
    for i in(0,28): x,_y,z=P[i]; [g.tri(t if i else t[::-1],STEEL) for t in [[(x,0,z-.05)]+[(x,.158*math.copysign(abs(math.cos(a))**.7,math.cos(a)),z-.05+.068*math.copysign(abs(math.sin(a))**.7,math.sin(a))) for a in(2*math.pi*k/28,2*math.pi*(k+1)/28)] for k in range(28)]]
    with g.use(MATTE): g.tube([(p[0],0,p[2]+.018) for p in P[1:-1]],.022,INK,8)
    with g.use(GLOSS):
        for x in(-.78,.78): z=-.55*abs(x)**2.1; g.box((x,0,z+.02),(.2,.19,.07),RED if x<0 else ORG,.03)
        g.box((0,0,.04),(.5,.25,.035),YEL,.015); [g.box((-.13+.087*k,-.01,.0605),(.05,.12,.006),NAVY,.002) for k in range(4)]; g.box((0,.09,.0605),(.32,.02,.005),RED,.001)
    with g.use(METAL): [g.ball((x,0,-.55*abs(x)**2.1+.02),.03,STEEL2,12,8) for x in(-.45,.45)]
@gag('black-bar')
def _(N):
    g=N('black-bar'); g.fin=GLOSS; g.box((0,0,0),(2.6,.62,.16),hexc('14121c'),.05)
    with g.use(MATTE): [g.box((0,s*.255,.079),(2.42,.018,.006),hexc('4d4864')) for s in(1,-1)]
@gag('drawing-board')
def _(N):
    g=N('drawing-board'); B,L=hexc('2467c9'),hexc('d8ecff'); c=.147
    with g.use(MATTE): g.box((0,c,-.01),(1.72,1.08,.06),B,.01); [g.box((-.7+.2*k,c,.0225),(.008,1.04,.006),hexc('5b95e4')) for k in range(8)]; [g.box((0,-.33+.19*k,.0225),(1.66,.008,.006),hexc('5b95e4')) for k in range(6)]
    with g.use(MATTE):     # the plan: a gear, a house for it and a cross
        P=[(-.36+(.2 if (k//2)%2 else .15)*math.cos(math.pi*k/12),.2+(.2 if (k//2)%2 else .15)*math.sin(math.pi*k/12),.03) for k in range(24)]; g.tube(P,.013,L,6,closed=True); g.ring((-.36,.2,.03),.06,.012,L,20,6,up=(0,0,1))
        g.tube([(-.68,-.18,.03),(-.04,-.18,.03)],.012,L,6); [g.tube([(x,-.13,.03),(x,-.23,.03)],.012,L,6) for x in(-.68,-.04)]; [g.tube([(.42-s*.2,.0,.03),(.42+s*.2,.4,.03)],.02,hexc('ff5a5a'),8) for s in(1,-1)]; [g.box((.42,-.16-.08*k,.03),(.5-.14*k,.02,.008),L) for k in range(3)]
    with g.use(SATIN):
        for y,h in((c+.565,.09),(c-.565,.09)): g.box((0,y,-.01),(1.85,h,.13),WOOD,.03)
        for s in(1,-1): g.box((s*.88,c,-.01),(.09,1.2,.13),WOOD,.03); g.tube([(s*.52,-.42,-.08),(s*.76,-1.43,-.08)],.055,WOOD2,12); g.ball((s*.76,-1.43,-.08),.065,INK,12,8)
        g.box((0,-.5,.06),(1.2,.04,.12),WOOD2,.015)
    with g.use(GLOSS): g.cyl((-.3,-.46,.07),(-.02,-.46,.07),.025,W,n=10,bev=.008); g.cyl((.1,-.46,.07),(.34,-.46,.07),.025,YEL,n=10,bev=.008)
def glassware(g,out,liq,lc,top):
    with g.use(GLOSS): g.lathe(liq,lambda i,j:lc if i<len(liq)-2 else top,30)
    with g.use(mat='glass'): g.lathe(out,hexc('cdeaff'),32)
@gag('flask')
def _(N):
    g=N('flask'); P,P2=hexc('8a3fe0'),hexc('c08aff')
    glassware(g,[(0,-.52),(.4,-.515),(.47,-.47),(.48,-.4),(.18,.2),(.165,.26),(.165,.47),(.2,.5),(.2,.53),(.17,.54)],[(0,-.49),(.4,-.485),(.44,-.44),(.45,-.4),(.27,-.03),(0,-.02)],P,P2)
    with g.use(GLOSS): [g.ball(p,r,P2,14,10) for p,r in(((.1,-.02,.05),.07),((-.12,-.015,.03),.055),((-.02,-.0,-.13),.05),((.03,.16,.02),.05),((-.04,.33,0),.04),((.05,.62,0),.08),((-.09,.76,.02),.065),((.0,.82,0),.035))]
    with g.use(MATTE): [g.box((-.02+.0,-.38+.11*k,.45-.205*(.11*k)*2.2),(.12 if k%2 else .2,.014,.012),W) for k in range(4)]
@gag('test-tube')
def _(N):
    g=N('test-tube'); G_,G2=hexc('35c83c'),hexc('9cf56a')
    glassware(g,[(0,-.5),(.08,-.485),(.14,-.44),(.165,-.36),(.165,.45),(.19,.47),(.19,.5),(.165,.51)],[(0,-.48),(.07,-.465),(.12,-.425),(.143,-.35),(.143,.1),(0,.11)],G_,G2)
    with g.use(GLOSS): [g.ball(p,r,G2,12,8) for p,r in(((.05,.115,.03),.04),((-.05,.115,-.02),.035),((.0,.23,.0),.03),((.05,.34,0),.022),((-.07,.12,.06),.022))]
    with g.use(MATTE): g.lathe([(.168,-.13),(.168,.03)],W,20,(-50,50)); g.lathe([(.1705,-.085),(.1705,-.055)],RED,20,(-34,34))
@gag('notebook-page')
def _(N):
    g=N('notebook-page')
    with g.use(MATTE):
        n=10; f=lambda x:.03*math.sin(math.pi*(x+.46)/.92*1.0)-.012; X_=[-.46+.92*i/n for i in range(n+1)]
        for s in(1,-1):
            q=lambda x,y,o=0:(x,y,f(x)+s*(.008+o)); w=lambda P:P if s>0 else P[::-1]
            for a,b in zip(X_,X_[1:]):
                g.quad(w([q(a,-.6),q(b,-.6),q(b,.6),q(a,.6)]),W)
                for k in range(9): y=.42-.115*k; g.quad(w([q(a,y,.002),q(b,y,.002),q(b,y+.012,.002),q(a,y+.012,.002)]),hexc('5aa2f0'))
            g.quad(w([q(-.31,-.6,.003),q(-.296,-.6,.003),q(-.296,.6,.003),q(-.31,.6,.003)]),RED)
            for y in(.42,0,-.42): g.disc(q(-.39,y,.004),.032,hexc('7d8bb0'),16,(0,0,s))
            if 1:      # a doodle of an unkind Cog
                e=.012; g.tube([q(.1+.2*math.cos(t),.05+.22*math.sin(t),e) for t in [2*math.pi*k/20 for k in range(20)]],.011,NAVY,5,closed=True); [g.tube([q(.1+u*.13,.17,e),q(.1+u*.04,.12,e)],.012,NAVY,5) for u in(1,-1)]; [g.disc(q(.1+u*.075,.075,.008),.024,NAVY,10,(0,0,s)) for u in(1,-1)]; g.tube([q(.02,-.07,e),q(.1,-.03,e),q(.18,-.07,e)],.011,NAVY,5); [g.tube([q(-.2+.024*k,-.4+.02*math.sin(k*2.1),e) for k in range(22)],.009,NAVY,4)]
@gag('secret-folder')
def _(N):
    g=N('secret-folder'); F,F2=hexc('f3ce78'),hexc('d9a94a')
    with g.use(MATTE):
        g.box((.0,0,-.035),(1.1,1.36,.02),F2,.008); g.slab([(-.52,.66),(-.1,.66),(-.14,.79),(-.48,.79)],-.045,-.025,F2,None,.005)
        [g.box((.0+.012*(k%2),.012*k,-.018+.014*k),(1.03,1.3,.012),W if k%2 else BONE,.0) for k in range(4)]
        g.box((0,-.01,.045),(1.1,1.34,.02),F,.008); [g.box((x,y,.0565),(w,.085,.005),INK) for x,y,w in((0,.24,.8),(-.1,.1,.6))]
        [g.box((x,-.34,.0565),(.44,.028,.005),hexc('b98a34')) for x in(-.27,)]
    S_=PRINT['secret']; x0,y0,x1,y1=S_
    with g.use(mat='print'):
        for s,z in((1,.0585),(-1,-.0465)): h=.46; P=[(-s*h,.42,z),(s*h,.42,z),(s*h,.565,z),(-s*h,.565,z)]; g.quad(P,W,[(x1,y1),(x1,y0),(x0,y0),(x0,y1)])
    with g.use(GLOSS): g.box((0,-.33,.062),(1.11,.06,.012),RED,.004); g.slab([((.2+.018*(k%2))*math.cos(2*math.pi*k/24)+.21,(.2+.018*(k%2))*math.sin(2*math.pi*k/24)-.33) for k in range(24)],.055,.082,RED,None,.008); g.ring((.21,-.33,.082),.13,.012,hexc('ff6a5e'),28,8,up=(0,0,1)); [g.tube([(.21-.05*s,-.38,.086),(.21+.05*s,-.28,.086)],.014,hexc('ff6a5e'),6) for s in(1,-1)]
@gag('robot-bug')
def _(N):
    g=N('robot-bug'); G_,D=hexc('2fc25a'),hexc('17763a')
    with g.use(GLOSS): g.ball((0,.12,-.12),(.37,.33,.41),G_,30,18); g.ball((0,.06,-.12),(.38,.2,.42),D,28,14); g.ball((0,.1,.36),(.24,.22,.2),D,24,16)
    with g.use(MATTE): g.tube([(0,.12+.336*math.sin(t),-.12+.414*math.cos(t)) for t in [.15+2.6*k/16 for k in range(17)]],.014,INK,6)
    with g.use(METAL):
        for z in(-.3,-.12,.06): [g.ball((s*.2,.12+.33*math.sqrt(max(0,1-(.2/.37)**2-((z+.12)/.41)**2)),z),.028,GOLD,10,8) for s in(1,-1)]
        for z in(.12,-.1,-.32):
            for s in(1,-1): g.tube([(s*.3,.08,z),(s*.52,.14,z+.02)],.026,DARK,8); g.ball((s*.53,.14,z+.02),.042,STEEL2,12,8); g.tube([(s*.53,.14,z+.02),(s*.7,-.25,z+.04)],[.028,.014],DARK,8)
        g.cyl((0,.43,-.12),(0,.49,-.12),.03,GOLD,n=12,bev=.005); [g.ring((s*.05,.515,-.12),.042,.016,GOLD,18,8,up=(0,0,1)) for s in(1,-1)]
        for s in(1,-1): g.tube(curve([(s*.08,.28,.42),(s*.13,.42,.47),(s*.21,.5,.5)],4),.014,DARK,8)
    with g.use(GLOSS): 
        for s in(1,-1): g.ball((s*.21,.51,.5),.045,YEL,14,10); g.ball((s*.11,.17,.5),(.085,.09,.07),RED,18,12)
    with g.use(mat='glow'): [g.ball((s*.13,.2,.555),(.022,.024,.014),W,10,8) for s in(1,-1)]
@gag('seashell')
def _(N):
    g=N('seashell'); A,B,C=hexc('ff9db4'),hexc('fff0dc'),hexc('ffd9e2')
    for s in(1,-1):
        n,m=66,14; rows=[]
        for i in range(m+1):
            r=i/m; row=[]
            for j in range(n+1):
                a=math.radians(-74+148*j/n); rib=math.cos(2*math.pi*j/6); L=1.1*r*(1+.035*rib*r)*(1-.10*(abs(a)/1.29)**2); h=(.10+.27*math.sin(math.pi*min(1,r*.86+.06))**.8+.022*rib*r)*(1-.45*(abs(a)/1.29)**3); row.append((L*math.sin(a),-.54+L*math.cos(a),s*h))
            rows.append(row)
        col=blend(lambda i,j:mix(mix(A,B,.5+.5*math.cos(2*math.pi*j/6)),A,.35 if i%4==3 else 0))
        with g.use(GLOSS): g.skin(rows if s<0 else [q[::-1] for q in rows],col)
        with g.use(SATIN): R=[[(x,y,z-s*.03) for x,y,z in q] for q in rows]; g.skin(R if s>0 else [q[::-1] for q in R],C)
    with g.use(GLOSS): g.ball((0,-.55,0),(.25,.11,.15),hexc('f27f9c'),22,14); g.ball((0,.05,0),.15,hexc('fffdf6'),24,16)
@gag('static-hair')
def _(N):
    g=N('static-hair')
    for a,l in((-64,.62),(-34,.8),(-11,.9),(12,.86),(35,.78),(63,.6)):
        with g.at(RZ(-a),T(0,.04,0)):
            p=[(-.10,.0),(.10,.0),(.055,.30),(.13,.28),(.0,.90),(.02,.46),(-.075,.50)]; p=[(x,y*l/.9) for x,y in p]
            with g.use(GLOSS): g.slab(p,-.05,.05,hexc('ffc21a'),hexc('e58a0c'),.02)
            with g.use(mat='glow'): q=[(x*.5+.006,y*.86+.03) for x,y in p]; g.slab(q,.03,.056,hexc('fff6a8'))
@gag('zap')
def _(N):
    g=N('zap'); P=[(0,0),(-.03,.12),(.11,.17),(-.13,.33),(.13,.40),(-.14,.58),(.12,.65),(-.10,.82),(.05,.87),(.0,1.0)]
    w=lambda i:.05*(1-abs(i/9*2-1)**3*.6); L=[(x-w(i),z-.012) for i,(x,z) in enumerate(P)]; R=[(x+w(i),z+.012) for i,(x,z) in enumerate(P)]
    for k,c,y in((1.,hexc('ffc61a'),.022),(.45,hexc('fffbd0'),.034)):
        with g.use(mat='glow'):
            for i in range(9):
                a,b,d,e=[(P[q][0]+(v[0]-P[q][0])*k,P[q][1]+(v[1]-P[q][1])*k) for q,v in((i,L[i]),(i,R[i]),(i+1,R[i+1]),(i+1,L[i+1]))]; f=lambda p,s:(p[0],s*y,p[1])
                g.quad([f(a,-1),f(b,-1),f(d,-1),f(e,-1)],c); g.quad([f(b,1),f(a,1),f(e,1),f(d,1)],c); g.quad([f(b,-1),f(b,1),f(d,1),f(d,-1)],mix(c,ORG,.4)); g.quad([f(a,1),f(a,-1),f(e,-1),f(e,1)],mix(c,ORG,.4))
@gag('tank-wave')
def _(N):
    """a wave rolling toward +z, y up, its lip curling over"""
    g=N('tank-wave'); D,M_,L=hexc('1277b8'),hexc('27a9e6'),hexc('8fe0ff')
    bk=[(-.9,0),(-.66,.2),(-.42,.52),(-.2,.88),(.02,1.18),(.24,1.38),(.46,1.46),(.62,1.4),(.72,1.26)]; fr_=[(.62,0),(.42,.12),(.26,.34),(.18,.6),(.18,.84),(.26,1.04),(.4,1.16),(.54,1.2),(.64,1.16)]
    bk,fr_=[curve(p,3) for p in(bk,fr_)]; k=len(bk); n=36
    def q(P,i,j): x=-1+2*j/n; z,y=P[i]; t=i/(k-1); return (x,y*(1+.05*math.sin(x*7+.6)*t),z+.06*math.sin(x*5+1)*t)
    col=lambda i,j:mix(D,M_,min(1,i/k*1.4)) if i<k*.7 else mix(M_,L,(i/k-.7)/.3)
    with g.use(GLOSS):
        g.skin([[q(bk,i,j) for j in range(n+1)][::-1] for i in range(k)],col); g.skin([[q(fr_,i,j) for j in range(n+1)] for i in range(k)],lambda i,j:mix(col(i,j),L,.35 if (j//2+i//5)%4==0 else .08))
        for j,s in((0,-1),(n,1)):
            for i in range(k-1): P=[q(bk,i,j),q(fr_,i,j),q(fr_,i+1,j),q(bk,i+1,j)]; g.quad(P if s<0 else P[::-1],col(i,j))
    r=random.Random(5)
    with g.use(SATIN):
        for j in range(27): x=-1+2*j/26; w=r.uniform(.07,.12); g.ball((x,1.21*(1+.05*math.sin(x*7+.6))+r.uniform(-.03,.05),.68+.06*math.sin(x*5+1)),(w,w*.9,w),W,12,8)
        for j in range(22): x=-1+2*j/21; w=r.uniform(.05,.1); g.ball((x,.03,.62+r.uniform(-.05,.1)),(w*1.3,w*.7,w),W,10,7)
@gag('glare-beam')
def _(N):
    g=N('glare-beam'); c=hexc('808080')
    with g.at(ZU): g.lathe([(.02,.0),(.1,.004),(.15,.02),(.16,.06),(.16,.94),(.15,.98),(.1,.996),(0,1)],c,28)
