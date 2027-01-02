"""Finds where the Cogs of the Cog Nation city walk and where they fight.
python city_walks.py "<assets/cog_nation>"     Panda's Python will do.
city_open.txt is the city from above, one letter for every 5 feet from -1600 to 1600: "#" is something solid. It was asked of the running game,
so ask again when something solid is put down or taken away. Every walk is a closed way through the spots named here, along the open ground."""
import sys,os,json,math,heapq
HERE=os.path.dirname(os.path.abspath(__file__)); OUT=sys.argv[1]
G=[list(r) for r in open(HERE+'/city_open.txt').read().split()]; N=len(G); C=5.0
def pt(r,a,u=0): a=math.radians(a); return (r*math.cos(a)-u*math.sin(a),r*math.sin(a)+u*math.cos(a))
def ij(p): return int(round((p[0]+1600)/C)),int(round((p[1]+1600)/C))
def xz(i,j): return i*C-1600,j*C-1600
def shut(x,z,r):
    for j in range(N):
        for i in range(N):
            a,b=xz(i,j)
            if (a-x)**2+(b-z)**2<=r*r: G[j][i]='#'
def shut_slope(s):                                     # the foot of a slope is too low to have been found
    (ax,_,az,bx,_,bz,w)=s; L=math.hypot(bx-ax,bz-az); dx,dz=(bx-ax)/L,(bz-az)/L
    for j in range(max(0,ij((ax,az-130))[1]),min(N,ij((ax,az+130))[1])):
        for i in range(max(0,ij((ax-130,az))[0]),min(N,ij((ax+130,az))[0])):
            x,z=xz(i,j); u=(x-ax)*dx+(z-az)*dz; v=-(x-ax)*dz+(z-az)*dx
            if -3<=u<=L+3 and abs(v)<=w/2+2: G[j][i]='#'
for n in('hard_sell','penny_place','objection','corner_office','beta_block'): [shut_slope(s) for s in json.load(open(OUT+'/%s.json'%n)).get('slope',[])]
# the things that move: the two pans, the tee and the carts, the boss's carpet, the claw, the button and the runaway car
for q in((557,-1145,22),(637,-1103,22),(1188,-437,66),(1300,-326,26),(1288,-365,20),(1106,706,24),(1083,758,26),(1221,583,9),(1051,668,24)): shut(*q)
far=[[0 if c=='#' else 1e9 for c in r] for r in G]      # how far it is to the nearest solid thing
for js,is_,S in((range(1,N),range(1,N-1),((-1,0,1),(0,-1,1),(-1,-1,1.414),(1,-1,1.414))),(range(N-2,-1,-1),range(N-2,0,-1),((1,0,1),(0,1,1),(-1,1,1.414),(1,1,1.414)))):
    for j in js:
        for i in is_: far[j][i]=min([far[j][i]]+[far[j+b][i+a]+w*C for a,b,w in S])
def clear(p): i,j=ij(p); return far[j][i] if 0<=i<N and 0<=j<N else 0
def leg(a,b,seen):
    s,g=ij(a),ij(b); best={s:0}; via={}; Q=[(0,s)]
    while Q:
        _,c=heapq.heappop(Q)
        if c==g: break
        for dx,dz in((1,0),(-1,0),(0,1),(0,-1),(1,1),(1,-1),(-1,1),(-1,-1)):
            n=(c[0]+dx,c[1]+dz); f=far[n[1]][n[0]] if 0<=n[0]<N and 0<=n[1]<N else 0
            if f<5: continue
            w=best[c]+math.hypot(dx,dz)*(1+max(0,14-f)*.16+(1.5 if n in seen else 0))
            if w<best.get(n,1e9): best[n]=w; via[n]=c; heapq.heappush(Q,(w+math.hypot(n[0]-g[0],n[1]-g[1]),n))
    if g not in via and g!=s: raise SystemExit('no way from %s to %s'%(a,b))
    L=[g]
    while L[-1]!=s: L.append(via[L[-1]])
    return L[::-1]
def roomy(p,r=9):
    """the nearest spot with room for a Cog, when something stands where the plan says"""
    if clear(p)>=r: return p
    return min(((p[0]+a*5,p[1]+b*5) for a in range(-12,13) for b in range(-12,13) if clear((p[0]+a*5,p[1]+b*5))>=r),key=lambda q:math.hypot(q[0]-p[0],q[1]-p[1]))
def walk(spots):
    """a closed way through the spots, smoothed, with a point every 12 feet"""
    way=[]; seen=set(); spots=[roomy(p) for p in spots]
    for a,b in zip(spots,spots[1:]+spots[:1]):
        L=leg(a,b,seen); way+=L[:-1]
        for i,j in L[:-4]: seen.update((i+u,j+v) for u in(-1,0,1) for v in(-1,0,1))
    W=[xz(*c) for c in way]
    for _ in range(14):
        V=[]
        for k,p in enumerate(W): a,b=W[k-1],W[(k+1)%len(W)]; q=((a[0]+b[0]+2*p[0])/4,(a[1]+b[1]+2*p[1])/4); V.append(q if clear(q)>=min(9,clear(p)) else p)
        W=V
    L=[0]; 
    for a,b in zip(W,W[1:]+W[:1]): L.append(L[-1]+math.hypot(b[0]-a[0],b[1]-a[1]))
    n=max(8,int(L[-1]/12)); out=[]; k=0
    for m in range(n):
        d=L[-1]*m/n
        while L[k+1]<d: k+=1
        t=(d-L[k])/max(1e-6,L[k+1]-L[k]); a,b=W[k],W[(k+1)%len(W)]; out.append((a[0]+(b[0]-a[0])*t,a[1]+(b[1]-a[1])*t))
    return [p if clear(p)>=7 else roomy(p,7) for p in out]
ring=lambda c,r,a0,a1,n:[(c[0]+r*math.cos(math.radians(a0+(a1-a0)*i/n)),c[1]+r*math.sin(math.radians(a0+(a1-a0)*i/n))) for i in range(n+1)]
OUTER=830.0
def road(a,far_): return [pt(OUTER,a,-12),pt(far_,a,-12)],[pt(far_,a,12),pt(OUTER,a,12)]
def district(a,far_,spots): i,o=road(a,far_); return i+spots+o
# The order is the order of the shares in StreetSuits.LOOPS. The first one has to be long, so that there is always room on it.
WALKS=[('ring',[pt(436,a) for a in range(0,360,12)]),
 ('front',[(165*math.cos(math.radians(a)),308+82*math.sin(math.radians(a))) for a in range(0,360,20)]),
 ('carpet',[pt(660,90,-17),pt(1000,90,-17),pt(1350,90,-17),pt(1350,90,17),pt(1000,90,17),pt(660,90,17)]),
 ('sellbot',district(-160,1150,ring((-1224,-448),50,50,-250,6))),
 ('cashbot',district(-118,1100,[(-500,-1080),(-440,-1150),(-470,-1228),(-545,-1252),(-500,-1238),(-448,-1190),(-436,-1140)])),
 ('lawbot',district(-62,1150,[(530,-1085),(510,-1150),(560,-1200),(625,-1185),(680,-1130),(665,-1070),(610,-1060)])),
 ('bossbot',district(-20,1140,[(1115,-480),(1140,-540),(1200,-535),(1262,-500),(1272,-420),(1240,-345),(1160,-330)])),
 ('protobot',district(28,1090,[(1090,535),(1150,535),(1180,500),(1225,420),(1240,430),(1195,520),(1195,600),(1170,670),(1100,665),(1055,610)]))]
pts=[]; edges=[]; loops=[]; cells=[]
def fits(p,r=15.0): return clear(p)>=r
for name,spots in WALKS:
    w=walk(spots); base=len(pts); pts+=[[round(x,1),0,round(z,1)] for x,z in w]; edges+=[[base+i,base+(i+1)%len(w)] for i in range(len(w))]
    loops.append(dict(name=name,way=[(round(x,1),round(z,1)) for x,z in w])); print(name,len(w)*12,'feet, tightest',round(min(map(clear,w)),1))
    for x,z in w[::2]:                                  # a battle every 60 feet or so, where there is the most room near the walk
        best=max(((x+a*5,z+b*5) for a in range(-4,5) for b in range(-4,5)),key=lambda p:min(clear(p),26)-.25*math.hypot(p[0]-x,p[1]-z))
        if fits(best) and all(math.hypot(best[0]-c[0],best[1]-c[1])>=56 for c in cells): cells.append(best)
for z in range(215,430,42):                             # the front of the plaza, where the spotlight is
    for x in range(-330,331,60):
        if math.hypot(x,z)<440 and fits((x,z),18) and all(math.hypot(x-c[0],z-c[1])>=40 for c in cells): cells.append((x,z))
json.dump(dict(zone=20400,count=44,tracks=[20]*5,levels=[12,13,14],max_type=8,points=pts,edges=edges,cells=[dict(zone='20%d'%(4001+i),pos=[round(c[0],1),0,round(c[1],1)],width=40.0,height=40.0) for i,c in enumerate(cells)]),open(OUT+'/cog_city_suits.json','w'),separators=(',',':'))
print(len(pts),'points',len(cells),'battle spots')
if len(sys.argv)>2: json.dump(dict(loops=loops,cells=cells),open(sys.argv[2],'w'))
