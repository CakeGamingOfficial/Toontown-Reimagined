"""One shop room for every shop on Pitchfork Place, and the shopkeepers.
A fifth argument is a folder with a hollow_rooms.py, for a street with its own goods."""
import sys,json,os
from props import *
from names import NAMES
import shops
for k,t in(('stripes',6.0),('tiles',5.0),('comb',5.0),('daisies',5.0),('pegboard',5.0),('bricks',6.0)): TEX[k]={'file':k+'.png','tile':t}
for k in('boards','burlap','corrugated','earth','gingham','hay','stones'): TEX[k]=dict(file=k+'.png',tile=TEX[k]['tile'])
OUT,SHOPS,TABLE,PLAN=sys.argv[1:5]; os.makedirs(OUT,exist_ok=True)
# kind: wall picture, wall colours, wainscot, trim, what is on the shelves
LOOK=dict(pumpkin=('boards',[(236,170,98),(214,180,226),(238,226,196)],GREEN,CREAM,'pumpkin'),apple=('stripes',[(250,214,206),(222,240,196),(252,236,190)],RED,CREAM,'apple'),melon=('gingham',[(244,150,156),(250,226,150)],hexc('2f7a3a'),CREAM,'melon'),
corn=('boards',[(248,222,140),(190,226,220),(236,214,160)],hexc('b5342b'),CREAM,'corn'),jam=('gingham',[(216,176,226),(246,176,170),(250,206,150)],hexc('8a4f2a'),CREAM,'jam'),honey=('comb',[(255,224,140),(200,224,246)],hexc('8a5a24'),GOLD,'hive'),
egg=('daisies',[(196,228,236),(246,210,206),(218,236,190)],hexc('5a87a6'),CREAM,'egg'),pie=('gingham',[(246,196,190),(190,212,240),(200,230,196)],hexc('a86b3a'),WHITE,'pie'),pig=('stripes',[(250,206,218),(240,214,190)],hexc('b8607a'),WHITE,'pig'),
tent=('stripes',[(250,160,150),(160,190,236),(206,176,232)],GOLD,WHITE,'tent'),cart=('burlap',[(236,216,176),(200,220,232),(240,200,176)],GREEN,CREAM,'cart'),fork=('boards',[(214,96,84),(140,168,200),(166,204,146)],hexc('6b4a2c'),CREAM,'barn'),cider=('boards',[(206,160,110),(196,140,116),(222,186,136)],hexc('6b4325'),GOLD,'apple'))
THEME=sys.argv[5] if len(sys.argv)>5 else None; STREET,FIRST,POOL=7300,7800,(7100,7200)
order=[(r['b'],r['m']) for r in json.load(open(PLAN))['place']]
def big(m,kind,v,q):
    """the thing you notice first"""
    if kind=='pumpkin': pumpkin(m,(0,0,0),2.6,[ORANGE,hexc('f1a52b'),hexc('e8e0c6')][v],True)
    elif kind=='apple': apple(m,(0,0,0),2.2,[RED,hexc('86bf3c'),GOLD][v],18); eyes(m,(0,2.5,2.0),.8,1.1); smile(m,(0,1.6,2.15),1.1)
    elif kind=='melon': melon(m,(0,0,0),2.3,18); eyes(m,(0,2.5,1.7),.8,1.1); smile(m,(0,1.6,1.95),1.1)
    elif kind=='corn': corn(m,T(0,0,0),7); eyes(m,(0,4.4,1.1),.7,.95); smile(m,(0,3.5,1.25),.9)
    elif kind=='jam': jar(m,(0,0,0),2.0,[PURPLE,RED,ORANGE][v],CREAM); eyes(m,(0,2.5,2.0),.8,1.1); smile(m,(0,1.6,2.05),1.1)
    elif kind=='honey':
        for y,r in((0,2.2),(1.1,2.5),(2.2,2.3),(3.3,1.8),(4.4,1.1)): m.lathe([(r*.9,y),(r,y+.55),(r*.9,y+1.1)],hexc('edbd4a') if int(y)%2 else hexc('dba638'),20)
        m.ball((0,5.4,0),(1.0,.5,1.0),hexc('dba638'),14,6); m.ball((0,1.2,2.3),(.6,.7,.25),DARK,12,7); bee(m,T(1.5,6.6,1.5)@RY(-30),.8); bee(m,T(-1.8,5.4,1.8)@RY(30),.6)
    elif kind=='egg': m.lathe([(1.9,0),(2.7,.6),(2.7,1.3),(2,1.5),(0,1.1)],HAYC,18,mat='hay'); [m.ball((x,1.9+.0*x,z),(.75,1.0,.75),c,12,8) for x,z,c in((-1,.4,hexc('f6e3c4')),(.9,.5,hexc('a9d3cf')),(0,-.9,WHITE),(0,1.4,hexc('c99a6b')))]
    elif kind=='pie':
        for i in range(3): 
            with m.at(T(0,i*1.75,0)@S(2.3-.45*i)): goods('pie',m,(0,0,0),1.0,i+v)
    elif kind=='pig':
        m.ball((0,2.2,0),(1.9,1.8,2.4),[PINK,hexc('e6b08c')][v],18,11); [m.cyl((a,0,b),(a,1.2,b),.45,[PINK,hexc('e6b08c')][v],n=9) for a in(-1,1) for b in(-1.2,1.2)]; m.cyl((0,2.4,2.0),(0,2.4,2.9),.7,mul(PINK,.85),n=12); eyes(m,(0,3.3,1.95),.6,1.5); [m.cyl((a*1.0,3.6,.8),(a*1.4,4.6,1.0),.55,mul(PINK,.92),r2=.05,n=7) for a in(-1,1)]; ribbon(m,(1.6,1.9,1.4),.7)
    elif kind=='tent':
        m.ring((0,2.6,0),2.5,.18,GOLD,22,6,'z'); [m.cyl((0,2.6,0),(2.5*math.sin(a*math.pi/4),2.6+2.5*math.cos(a*math.pi/4),0),.07,CREAM,n=4) for a in range(8)]; m.slab([(2.4*math.sin(-a*math.pi/12),2.6+2.4*math.cos(a*math.pi/12)) for a in range(24)],-.1,.05,[RED,BLUE,PURPLE][v]); [m.ball((2.0*math.sin(a*math.pi/6),2.6+2.0*math.cos(a*math.pi/6),.1),.26,[GOLD,CREAM][a%2],8,5) for a in range(12)]; m.star((0,2.6),1.1,.08,GOLD); [m.cyl((s*1.6,0,-.9),(s*.5,2.6,-.2),.16,WOOD,n=6) for s in(-1,1)]
    elif kind=='cart':
        with m.at(RY(-25)): m.slab([(-2.6,1.6),(-1.8,.8),(1.7,.8),(2.4,2.7),(-2.6,2.7)],-1.4,1.4,[RED,BLUE,GREEN][v]); m.cyl((2.6,.8,-.2),(2.6,.8,.2),.8,DARK,n=14); [m.cyl((-2,1.4,s*1.2),(-4.4,2.4,s*1.2),.12,WOOD,n=6) for s in(-1,1)]; [m.cyl((-1.6,0,s),(-1.6,1.2,s),.14,WOOD,n=5) for s in(-1,1)]; pumpkin(m,(-1.2,2.4,0),1.1,n=12); melon(m,(1.0,2.5,.2),1.0,12); carrot(m,T(.2,2.6,-.6)@RZ(20),3.4); apple(m,(0,2.5,.8),.7,n=10)
    elif kind=='fork': m.box((0,1.4,0),(4.0,2.8,2.8),HAYC,'hay'); [m.box((x,1.4,0),(.2,2.86,2.86),RED) for x in(-1.1,1.1)]; eyes(m,(0,1.9,1.5),.7,1.1); smile(m,(0,1.0,1.45),1.0); pitchfork(m,T(.6,2.2,-.3)@RZ(-10),7.5)
    elif kind=='cider':
        with m.at(T(0,2.3,-1.6)@RX(90)): m.lathe([(1.9,0),(2.25,1),(2.25,2.4),(1.9,3.4),(0,3.4)],lambda i,j:hexc('a0682f') if j%2 else hexc('8c5a28'),18); [m.lathe([(2.25,y-.15),(2.32,y),(2.25,y+.15)],hexc('5d6470'),18) for y in(1,2.4)]
        for s in(-1,1): m.box((s*1.3,.5,0),(.7,1.0,3.0),hexc('6b4325'))
        m.cyl((0,1.4,1.7),(0,1.4,2.5),.18,GOLD,n=8); m.box((0,1.8,2.3),(.8,.16,.16),RED); m.lathe([(0,0),(.4,0),(.45,1.0),(.4,1.0),(.36,.8),(0,.8)],hexc('dfe5ea'),10) if 0 else None
def shelf(m,g,seed,w=5.2,h=5.0,d=1.5,col=WOOD):
    m.box((0,h/2,-d/2+.06),(w,h,.12),mul(col,.72),'boards')
    for s in(-1,1): m.box((s*w/2,h/2,0),(.22,h,d),mul(col,.9),'boards')
    for i in range(4):
        y=.2+i*(h-.4)/3; m.box((0,y,0),(w,.16,d),col,'boards')
        if i<3:
            n=5
            for k in range(n): goods(g,m,(-w/2+.62+k*(w-1.24)/(n-1),y+.08,.08),.42,seed+k+i*2)
def table(m,g,seed,cloth):
    m.box((0,1.75,0),(4.4,.22,2.4),WOOD,'boards'); [m.box((a*1.95,.85,b*.95),(.26,1.7,.26),mul(WOOD,.8)) for a in(-1,1) for b in(-1,1)]
    m.box((0,1.9,0),(4.5,.08,1.5),cloth,'gingham'); [m.box((a*2.28,1.45,0),(.08,.9,1.5),cloth,'gingham') for a in(-1,1)]
    R=random.Random(seed)
    for i in range(12): goods(g,m,(-1.7+(i%6)*.68+R.uniform(-.06,.06),1.94,-.45+.8*(i//6)),.42,i+seed)
def lamp(m,x,y,z,top,col):
    m.cyl((x,y,z),(x,top,z),.05,DARK,n=4,cap=False); m.lathe_=0
    with m.at(T(x,y-1.1,z)): m.lathe([(1.0,0),(.35,.8),(.12,1.1),(0,1.1)],col,14); m.lathe([(.25,.8),(1.0,.0)],mul(col,.7),14); m.ball((0,.12,0),.36,hexc('fff0a8'),9,6)
split=lambda key:(key[:-2],int(key[-1]))
if THEME:   # another street's goods, colours and shopkeepers
    KEEP=dict(TEX); sys.path.insert(0,THEME); from hollow_rooms import *; TEX.clear(); TEX.update(KEEP); TEX.update({k:TEX[v] for k,v in SWAP.items()})
rowsj={}; tris=[]
for b,key in order:
    kind,v=split(key); q=random.Random(b*13); pic,cols,wain,trim,g=LOOK[kind]; wall=cols[v]; high=round(q.uniform(12.2,14.6),2)
    j=lambda a:q.uniform(0,a); L1,R1=-11-j(2.4),11+j(2.4); back=-27.2-j(1.2); m=Mesh(); solids=[]
    if b%3==0: W=[(-11,4),(L1,back+3.0),(-8.6-j(.8),back),(8.6+j(.8),back),(R1,back+3.0),(11,4)]
    elif b%3==1: W=[(-11,4),(L1,-12),(-11-j(.6),back),(11+j(.6),back),(R1,-12),(11,4)]
    else: W=[(-11,4),(L1,back),(R1,back),(11,4)]
    # floor and ceiling
    fl=[('boards',(214,170,120)),('tiles',(250,244,232)),('stones',(236,222,200)),('bricks',(240,220,200))][(b+v)%4]
    # a row edge at every bend in the walls, so the floor meets them
    zs=sorted({round(4+(back-4)*r/8,4) for r in range(9)}|{round(w[1],4) for w in W},reverse=True); zs[-1]=back
    for z0,z1 in zip(zs,zs[1:]):
        def ex(z,s):
            xs=[]
            for a,c in zip(W,W[1:]):
                if min(a[1],c[1])-1e-6<=z<=max(a[1],c[1])+1e-6 and a[1]!=c[1]: xs.append(a[0]+(c[0]-a[0])*(z-a[1])/(c[1]-a[1]))
            return max(xs) if s>0 else min(xs)
        a0,a1,b0,b1=ex(z0,-1),ex(z0,1),ex(z1,-1),ex(z1,1)
        for c in range(6):
            t0,t1=c/6,(c+1)/6; P=[(a0+(a1-a0)*t0,0,z0),(a0+(a1-a0)*t1,0,z0),(b0+(b1-b0)*t1,0,z1),(b0+(b1-b0)*t0,0,z1)]
            sh=[mul(fl[1],1.0-.16*(abs(p[0])/12)**3-.06*((p[2]<back+4))) for p in P]; m.poly(P,sh,fl[0],flat=True); m.poly([(p[0],high,p[2]) for p in P][::-1],mul(mix(wall,CREAM,.5),.86),'boards',flat=True)
    # W runs from the left of the door round the back to the right of it, seen from inside
    ring=W+[W[0]]
    for a,c in zip(ring,ring[1:]):
        L=math.hypot(c[0]-a[0],c[1]-a[1]); n=max(1,round(L/4)); front=a[1]==4 and c[1]==4; k0=1.0 if abs(c[0]-a[0])>abs(c[1]-a[1]) else .92
        d=((c[0]-a[0])/L,(c[1]-a[1])/L); inn=(-d[1],d[0]); 
        if inn[0]*(0-(a[0]+c[0])/2)+inn[1]*(-12-(a[1]+c[1])/2)<0: inn=(-inn[0],-inn[1])
        yaw=math.degrees(math.atan2(inn[0],inn[1]))
        for i in range(n):
            p,r=(a[0]+(c[0]-a[0])*i/n,a[1]+(c[1]-a[1])*i/n),(a[0]+(c[0]-a[0])*(i+1)/n,a[1]+(c[1]-a[1])*(i+1)/n)
            for y0,y1,mt,cl in((0,3.3,'boards',mix(wain,(255,255,255),.25)),(3.3,high,pic,wall)):
                P=[(p[0],y0,p[1]),(r[0],y0,r[1]),(r[0],y1,r[1]),(p[0],y1,p[1])]; u0,u1=(L*i/n),(L*(i+1)/n); t=TEX[mt]['tile']; U=[(u0/t,-y0/t),(u1/t,-y0/t),(u1/t,-y1/t),(u0/t,-y1/t)]
                if mt=='boards': U=[(w[1],w[0]) for w in U]
                C=[mul(cl,k0*(.9 if h==0 else 1.0-.10*(h==high))) for h in(y0,y0,y1,y1)]
                nx=(r[1]-p[1])*1.0; side=((p[1]-r[1])*inn[0]+(r[0]-p[0])*inn[1])
                # anticlockwise from inside
                nrm=((-(r[1]-p[1])),(r[0]-p[0])); fw=nrm[0]*inn[0]+nrm[1]*inn[1]>0
                m.poly(P if fw else P[::-1],C if fw else C[::-1],mt,uv=U if fw else U[::-1],flat=True)
        mid=((a[0]+c[0])/2,(a[1]+c[1])/2)
        with m.at(T(mid[0],0,mid[1])@RY(yaw)):
            if not front:
                m.box((0,.3,.08),(L,.6,.18),trim); m.box((0,3.35,.1),(L,.3,.24),trim)
            else:
                for s in(-1,1): m.box((s*(L/4+1.7),.3,.08),(L/2-3.4,.6,.18),trim); m.box((s*(L/4+1.7),3.35,.1),(L/2-3.4,.3,.24),trim)
            m.box((0,high-.3,.12),(L,.6,.3),trim)
        m.box((a[0]*.995,high/2,a[1]*.995+(-.1 if a[1]==4 else 0)),(.5,high,.5),mul(trim,.95))
    for z in(-4,-12,-20): m.box((0,high-.75,z),(max(abs(L1),abs(R1))*2,.7,.7),mix(wain,CREAM,.2),'boards')
    # counter
    m.box((0,1.0,-18),(11.2,2.0,2.0),mix(wain,CREAM,.25),'boards',vert=True); m.box((0,2.1,-18),(11.8,.24,2.6),trim,'boards'); m.box((0,.2,-18),(11.4,.4,2.2),mul(wain,.7)); solids.append([0,1.05,-18,11.6,2.1,2.4,0])
    for i in range(5): 
        with m.at(T(-4.4+i*2.2,1.1,-16.95)): m.box((0,0,0),(1.7,1.2,.08),mix(wall,WHITE,.4)); m.star((0,0),.45,.06,GOLD) if (b+i)%2 else m.ball((0,0,.02),(.38,.38,.12),RED,10,5)
    for x,r in((-4.6,.5),(-3.7,.42),(4.7,.5)): goods(g,m,(x,2.22,-17.9),r,int(x*3)+b)
    with m.at(T(3.1,2.22,-18)): m.box((0,.4,0),(1.5,.8,1.1),hexc('b5382c')); m.box((0,1.05,-.2),(1.3,.6,.5),GOLD); [m.ball((-.45+i*.3,.75,.5),.09,CREAM,6,4) for i in range(4)]; m.cyl((.85,.5,0),(1.1,.9,0),.06,DARK,n=5)
    # the name goes on this board
    sw=11.8; sy=high*.66; bz=back+.35; dark=False
    m.box((0,sy,bz),(sw,2.9,.3),CREAM,'boards'); [m.box((0,sy+s*1.5,bz+.05),(sw+.6,.4,.5),wain) for s in(-1,1)]; [m.box((s*sw/2,sy,bz+.05),(.4,3.2,.5),wain) for s in(-1,1)]; [m.ball((-sw/2+sw*i/8,sy+s*1.95,bz+.2),.17,hexc('fff0a8'),6,4) for i in range(9) for s in(-1,1)]
    ink=[round(c/255,4) for c in mul(wain,.55 if sum(wain)>260 else .9)]
    # shelves on the back wall and down the sides
    for s in(-1,1):
        with m.at(T(s*(5.9),0,back+1.0)): shelf(m,g,b+s,4.6,4.6)
        solids.append([s*5.9,2.4,round(back+1.0,3),5.0,4.8,1.6,0])
    m.lathe_=0
    def wallx(z,s): 
        for a,c in zip(W,W[1:]):
            if (a[0]>0)==(s>0) and (c[0]>0)==(s>0) and a[1]!=c[1] and min(a[1],c[1])<=z<=max(a[1],c[1]): return a[0]+(c[0]-a[0])*(z-a[1])/(c[1]-a[1]),math.degrees(math.atan2(c[0]-a[0],c[1]-a[1]))
        return s*11,0
    sides=['shelf','big','table']; q.shuffle(sides)
    for s in(-1,1):
        use=sides if s<0 else [sides[1],'shelf' if sides[2]!='shelf' else 'table',sides[0]]
        for i,z in enumerate((-2.2,-8.4,-14.0)):
            what=use[i]; wx,ang=wallx(z,s)
            if what=='big' and s>0: what='crates'
            yaw=-s*90
            if what=='shelf':
                x=wx-s*1.15
                with m.at(T(x,0,z)@RY(yaw)): shelf(m,g,b+i*3+(s>0),5.0,5.0)
                solids.append([round(x,3),2.5,z,5.4,5.0,1.7,90])
            elif what=='table':
                x=wx-s*2.4
                with m.at(T(x,0,z)@RY(yaw)): table(m,g,b+i,mix(wain,WHITE,.4))
                solids.append([round(x,3),1.2,z,4.6,2.4,2.6,90])
            elif what=='big':
                x=wx-s*3.0
                with m.at(T(x,0,z)@RY(-s*55)): m.cyl((0,-.3,0),(0,.12,0),3.0,mix(wain,CREAM,.4),n=20); 
                with m.at(T(x,.12,z)@RY(-s*55)): big(m,kind,v,q)
                solids.append([round(x,3),2.5,z,4.6,5.0,4.6,0])
            else:
                x=wx-s*1.9
                with m.at(T(x,0,z)): crate(m,T(0,0,-1.3)@RY(6),2.4,1.6,2.0); heap(m,(0,1.3,-1.3),1.5,1.1,lambda p,k:goods(g,m,p,.5,k),9,b); barrel(m,(0,0,1.3),1.1,2.7); heap(m,(0,2.5,1.3),1.0,1.0,lambda p,k:goods(g,m,p,.45,k),6,b+1)
                solids.append([round(x,3),1.6,z,2.6,3.2,5.0,0])
            # something on the wall above it
            y=7.2
            with m.at(T(wx-s*.12,y,z)@RY(yaw)):
                p=(b+i+(s>0))%4
                if p==0: ribbon(m,(0,.3,.05),1.0,[BLUE,RED,GREEN][(b+i)%3])
                elif p==1:
                    m.box((0,0,.03),(2.8,2.8,.1),hexc('bfe3f5')); [m.box((k*1.45,0,.1),(.25,3.1,.3),trim) or m.box((0,k*1.45,.1),(3.1,.25,.3),trim) for k in(-1,1)]; m.box((0,0,.08),(.14,2.8,.14),trim); m.box((0,0,.08),(2.8,.14,.14),trim); m.box((0,-.95,.05),(2.8,.9,.1),hexc('9ccb62'))
                elif p==2: pitchfork(m,T(-.4,-2.0,.15)@RZ(-18),4.4); m.cyl((1.0,-1.6,.12),(-.2,1.6,.12),.09,WOOD,n=6)
                else: m.box((0,0,.03),(2.6,2.0,.14),mix(wain,CREAM,.3)); m.box((0,0,.08),(2.2,1.6,.14),CREAM); goods(g,m,(0,-.5,.25),.55,b+i)
    rug=mix(wain,WHITE,.35)
    with m.at(T(0,.03,-8.5)): 
        for r,c in((4.4,wain),(3.9,CREAM),(3.1,rug),(1.6,GOLD)): m.poly([(r*1.15*math.sin(2*math.pi*i/28),.0+.012*(4.4-r),r*math.cos(2*math.pi*i/28)) for i in range(28)],c,flat=True)
    for x,z in((-5,-8),(5,-8),(0,-14.5)): lamp(m,x,high-2.6,z,high-.8,[RED,GREEN,BLUE,hexc('d98a2b')][(b+(x>0))%4])
    for z in(-1,-16): bunting(m,(-10.6,high-1.2,z),(10.6,high-1.2,z),1.5,18)
    zone=FIRST+b; t=write('%s/farm_shop_%d.glb'%(OUT,zone),[dict(name='FarmRoom',mesh=m)],'ROOM'); tris.append(t)
    rowsj[str(zone)]=dict(high=high,sign=dict(dark=True,h=2.2,w=11.0,y=round(sy,3),z=round(bz+.2,3),ink=ink),solids=[[round(c,3) for c in s] for s in solids],walls=[[round(c,3) for c in w] for w in W])
D=json.load(open(TABLE)); D.update(rowsj); json.dump(D,open(TABLE,'w'),separators=(',',':'))
S=json.load(open(SHOPS,encoding='utf8')); pool={'m':[],'f':[]}
for k,v in S.items():
    if v['street'] in POOL:
        for n in v['npcs']: pool[n['gender']].append(n['dna'])
for k in[k for k in S if S[k]['street']==STREET]: del S[k]
for b,key in order:
    q=random.Random(b*7+1); t,name,sex=NAMES[key]; body,cloth=q.sample(pool[sex],2); assert len(body)==14
    S[str(FIRST+b)]=dict(street=STREET,block=b,title=t,room=5601,npcs=[dict(id=STREET+b,name=name,gender=sex,dna=body[:1]+cloth[1:4]+body[4:8]+cloth[8:])])
json.dump(S,open(SHOPS,'w',newline='\n'),indent=1); print('rooms',len(rowsj),'triangles',min(tris),max(tris))
