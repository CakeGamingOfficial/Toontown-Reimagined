"""Lays out Red Tape Row, the Cogs' own finished street: a canyon of filing cabinets with a bottomless in-tray in the middle of it.
python tape_row.py "<assets/cog_nation>"     Panda's Python will do. Run office_textures.py first.
Godot's axes: X across, Y up, -Z ahead. Every floor is flat at 0."""
import sys,os
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from place import *
import towers
for k,t in(('drawers',10.0),('lino',20.0),('paper',26.0)): TEX[k]={'file':k+'.png','tile':t}
TAPE,TAPED,CREAM=hexc('d8352f'),hexc('8f1f22'),hexc('fbf3dc'); STEEL=hexc('8d98aa'); GREEN=hexc('2f6b58'); DESK=hexc('7a4a34'); PIT=-46.0
P=Place('red_tape_row'); P.dark=.44; line=Line(0,40).go(130).turn(60,False).go(260).turn(60).go(160); N=len(line.p); LONG=(N-1)*5.0
def s_at(x,z): return min(range(N),key=lambda i:math.hypot(line.p[i][0]-x,line.p[i][1]-z))*5.0
S_HALL=s_at(-195,-150); S_HIDE=s_at(-85,-150); S_LAST=s_at(-380,-210)
W,BRIDGE,WIDE=34.0,31.0,96.0
hall=lambda i:1-smooth(44,56,abs(i*5-S_HALL)); wide=lambda i:W+(WIDE-W)*hall(i); high=lambda i:58.0+72*hall(i)
DOORS=[(round(s/5)*5.0,k,t) for s,k,t in((50,-1,'HOLD PLEASE'),(98,1,'LOST & NEVER FOUND'),(S_HIDE,-1,'DEPT. OF DEPTS.'),(S_LAST+28,1,'FINE PRINTING'),(LONG-98,-1,'COPIES OF COPIES'),(LONG-46,1,'OVERTIME OFFICE'))]; HIDE=(S_HIDE,1,'SUPPLY CLOSET')
DEEP_=[(round(s/5)*5.0,k,b,d,t) for s,k,b,d,t in((56,1,17,'s','COLD CALLERS'),(108,-1,20,'m','HIDDEN FEES'),(S_LAST+34,-1,23,'l','LOOPHOLES'),(LONG-98,1,26,'p','TRIAL & TERROR'),(LONG-46,-1,29,'c','MICROMANAGEMENT'))]
DEEP_U=19.5
# ---- light
for n,s in enumerate(range(30,int(LONG)-22,32)):
    q=line.at(s); w=hall(int(s/5)); o=off(q,(8 if n%2 else -8)*(1+w)); lamp_(P,o[0],27+13*w,o[1],0,(.86,1.0,.90),.98+.3*w,True)
q=line.at(S_HALL)
for a in(-44,-15,15,44):
    for s in(-1,1):
        o=off(line.at(S_HALL+a),s*68); P.lights+= [(o[0],PIT+16,o[1],(1.0,.90,.66),1.5),(o[0],28,o[1],(.80,.94,.90),1.15),(o[0],84,o[1],(.66,.76,.84),1.2)]
P.lights.append((q[0],104,q[1],(.80,.86,.94),1.3))
# ---- the canyon: drawers all the way up, a checkered floor and a steel roof
def quad_s(key,a,b,ua,ub,y0,y1,col,mat,flip,t=None,s0=0,s1=5,y2=None):
    """a strip of wall between two places on the line"""
    t=t or TEX[mat]['tile']; A,B=off(a,ua),off(b,ub); y2=y1 if y2 is None else y2; k=max(1,int(round((y1-y0)/10.0)))
    for j in range(k):
        h0,h1,g0,g1=[y0+(e-y0)*q/k for e in(y1,y2) for q in(j,j+1)]; V=[(A[0],h0,A[1]),(B[0],g0,B[1]),(B[0],g1,B[1]),(A[0],h1,A[1])]; U=[(s0/t,-h0/t),(s1/t,-g0/t),(s1/t,-g1/t),(s0/t,-h1/t)]
        P.quad(key,V[::-1] if flip else V,col,mat,U[::-1] if flip else U)
run={-1:0.0,1:0.0}
for i in range(N-1):
    a,b=line.p[i],line.p[i+1]; w0,w1,h0,h1=wide(i),wide(i+1),high(i),high(i+1); k=i//10; big=max(w0,w1)>W+2
    for s in(-1,1):
        L=math.hypot(*[off(b,s*w1)[e]-off(a,s*w0)[e] for e in(0,1)]); r0=run[s]; r1=run[s]=r0+L; gap=s==HIDE[1] and abs((i+.5)*5-S_HIDE)<7.6; top,top1=h0-12,h1-12
        quad_s('wall_%02d'%k,a,b,s*w0,s*w1,(PIT if big else (14 if gap else 0)),top,(238,242,250),'drawers',s>0,None,r0,r1,top1)
        # the corner of the roof, with a steel edge where it meets the wall
        R=lambda q,u,y:(lambda o:(o[0],y,o[1]))(off(q,u)); V=[R(a,s*w0,top),R(b,s*w1,top1),R(b,s*w1*.80,h1),R(a,s*w0*.80,h0)]; V=V[::-1] if s>0 else V; P.quad('roof_%02d'%k,V,(176,186,202),'grey')
        V=[R(a,s*w0*.80,h0),R(b,s*w1*.80,h1),R(b,0,h1),R(a,0,h0)]; V=V[::-1] if s>0 else V; P.quad('roof_%02d'%k,V,(150,160,178),'grey')
        fw0,fw1=(min(w0,BRIDGE),min(w1,BRIDGE)) if big else (w0,w1)
        for u0,u1,c,m in((0,.33,(244,236,220),'lino'),(.33,.66,(244,236,220),'lino'),(.66,1,(232,226,214),'lino')):
            V=[R(a,s*fw0*u0,0),R(a,s*fw0*u1,0),R(b,s*fw1*u1,0),R(b,s*fw1*u0,0)]; V=V if s>0 else V[::-1]; t=20.0
            P.ck('floor_%02d'%k).poly(V,[P.lit(v,c) for v in V],m,flat=True,uv=[(v[0]/t,v[2]/t) for v in V])
        if big:                             # the sides of the bridge, and what lies at the bottom
            quad_s('pit_%02d'%k,a,b,s*fw0,s*fw1,PIT,0,(206,214,228),'drawers',s<0,None,i*5,i*5+5)
            V=[R(a,s*fw0,PIT+3),R(a,s*w0,PIT+3),R(b,s*w1,PIT+3),R(b,s*fw1,PIT+3)]; V=V if s>0 else V[::-1]; P.ck('molten_pool').poly(V,[P.lit(v,(255,250,236)) for v in V],'paper',flat=True,uv=[(v[0]/40,v[2]/40) for v in V])
    V=lambda u0,u1,y:[R(a,u0,y),R(a,u1,y),R(b,u1,y),R(b,u0,y)]                # a runner of red carpet down the middle, which is tape
    P.quad('runner_%d'%(i//20),V(-10.6,10.6,.06),(92,28,34),'plain'); P.quad('runner_%d'%(i//20),V(-10,10,.09),(214,62,54),'plain')
    for u in(-8.6,8.6): P.quad('runner_%d'%(i//20),V(u-.35,u+.35,.12),(240,186,84),'plain')
START=T(0,0,40)@RY(180); fin=line.p[-1]
P.sheet('caps',(fin[0]-40,fin[1]),(fin[0]+40,fin[1]),0,60,(232,236,246),'drawers'); P.holed('caps',START,40,60,(232,236,246),'drawers',(32.4,27.0)); P.passage('caps',START,32.4,27.0)
# ---- pillars, with the lamps and the tubes between them
def pillar(q,w,h):
    m=Mesh(); H=h*.90
    for s in(-1,1):
        m.sheets((s*(w-1.3),H/2,0),(3.2,H,4.2),WHITE,'rust',4.2); m.box((s*(w-1.5),1.2,0),(4.6,2.4,5.6),DARK); m.box((s*(w-1.5),H*.58,0),(4.4,1.6,5.4),DARK); m.cyl((s*(w-1.6),H-2,0),(s*w*.66,h-1.4,0),1.0,IRON,n=8); gear(m,(s*(w-2.6),H*.58,2.8),2.4,BRASS,10,.9); gear(m,(s*(w-2.6),H*.58,-3.6),2.4,BRASS,10,.9); m.bolts([(s*(w-3.0),y,z) for y in(5,10,15) for z in(-1.5,1.5)],.3,BRASS)
    m.box((0,h-1.3,0),(w*1.55,2.2,3.0),IRON)
    for a in(0,180): glare(m,T(0,h-4.4,0)@RY(a)@T(0,0,1.0),1.25)
    P.put('pillars',m,T(q[0],0,q[1])@RY(yaw(*q[2])))
    for s in(-1,1): o=off(q,s*(w-1.4)); P.box(o[0],8,o[1],4.4,16,5.4,yaw(*q[2]))
busy=[(s,10) for s,_,_ in DOORS]+[(HIDE[0],10)]+[(s,21) for s,*_ in DEEP_]
for s in range(20,int(LONG)-8,5):
    if all(abs(s-a)>r for a,r in busy) and hall(int(s/5))<.01: pillar(line.p[int(s/5)],W,58.0); busy.append((s,24))
for i in range(0,N-1,2):
    j=min(i+2,N-1)
    for s in(-1,1):
        if s==HIDE[1] and abs((i+1)*5-S_HIDE)<9: continue
        P.wall(off(line.p[i],s*(min(wide(i),BRIDGE+.6)-1.4)),off(line.p[j],s*(min(wide(j),BRIDGE+.6)-1.4)))
hi=int(S_HIDE/5)
for a,b in((hi-3,hi-1.6),(hi+1.6,hi+3)): P.wall(off(line.at(a*5),32.6),off(line.at(b*5),32.6))
[P.wall((e*17,40),(e*44,40)) for e in(-1,1)]; P.wall((fin[0]-40,fin[1]+1),(fin[0]+40,fin[1]+1))
for side,y,r,c in((1,31,1.3,BRASS),(1,35,1.9,STEEL),(-1,33,1.9,hexc('5f9a86')),(-1,37,1.1,BRASS)):
    for a,b in((4,S_HALL-50),(S_HALL+50,LONG-3)):
        n=max(2,int((b-a)/12)); pipe(P,[(lambda o:(o[0],y,o[1]))(off(line.at(a+(b-a)*i/n),side*(W-4.2-r))) for i in range(n+1)],r,c,'pipes',99)
# ---- red tape
def tape(pts,w=1.5,key='tape',sag=0.0,tilt=0.0):
    """a ribbon through the air, seen from both sides"""
    n=14; L=[]
    for a,b in zip(pts,pts[1:]):
        for i in range(n+(b is pts[-1])): t=i/float(n); c=mix(a,b,t); L.append((c[0],c[1]-sag*4*t*(1-t),c[2]))
    for i,(a,b) in enumerate(zip(L,L[1:])):
        tw=lambda k:tilt+.5*math.sin(k*.55); ua,ub=[(w*math.sin(tw(k)),w*math.cos(tw(k))) for k in(i,i+1)]; d=unit((b[0]-a[0],0,b[2]-a[2])); g=lambda p,u,e:(p[0]-d[2]*u[0]*e,p[1]+u[1]*e,p[2]+d[0]*u[0]*e); V=[g(a,ua,-1),g(b,ub,-1),g(b,ub,1),g(a,ua,1)]; c=TAPE if i%2 else mul(TAPE,.90); P.quad(key,V,c,'plain'); P.quad(key,V[::-1],mul(c,.80),'plain')
def at(s,u,y): o=off(line.at(s),u); return(o[0],y,o[1])
for s,a,b,y0,y1 in((28,-33,33,40,26),(84,33,-33,44,28),(122,-33,33,30,45),(168,33,-33,46,30),(S_LAST+8,-33,33,42,29),(S_LAST+62,33,-33,30,46),(LONG-72,-33,33,45,31),(LONG-24,33,-33,44,33)): tape([at(s-9,a,y0),at(s+9,b,y1)],1.3,'tape',5)
for s0,a,y0,s1,b,y1,w in((-34,-94,124,10,94,116,2.6),(-8,94,122,-44,-94,112,2.6),(-30,94,86,-52,60,108,2.2),(-22,-94,88,-50,-62,110,2.2)): tape([at(S_HALL+s0,a,y0),at(S_HALL+s1,b,y1)],w,'tape',12)
# ---- doors, towers and signs
for s,k,t in DOORS: P.doors=getattr(P,'doors',0)+1; cogdoor(P,line.at(s),k,W,t)
for s,k,b,dept,t in DEEP_:
    q=line.at(s); x,z=off(q,k*DEEP_U); ang=yaw(q[2][1]*k,-q[2][0]*k); A=T(x,0,z)@RY(ang)
    for u,y,v in((0,9,9),(0,30,9)): p=A.p((u,y,v)); P.lights.append((p[0],p[1],p[2],(1.0,.66,.50),.72))
    P.put('deep_%d'%b,towers.cabinet(towers.COATS[dept]),A); p=A.p((0,0,-7.0)); P.box(p[0],12,p[2],32.5,24,14.4,ang); p=A.p((0,18.6,3.0)); P.label(t,p,ang,18.8,2.3); P.plan.setdefault('deep',[]).append([b]+[round(v,2) for v in(x,0,z,ang)])
A=cogdoor(P,line.at(HIDE[0]),HIDE[1],W,HIDE[2],leaves=False); HX,_,HZ=A.p((0,0,0)); P.plan['hide']=[round(HX,2),0,round(HZ,2)]
P.lights+= [(HX-9,13,HZ-14,(1,.86,.62),1.0),(HX+9,13,HZ-14,(1,.86,.62),1.0)]; rw,rd,rh=20.0,30.0,17.0; B=T(HX,0,HZ-2.0)
P.deck('hide',HX-rw,HX+rw,HZ-2-rd,HZ-1.0,.04,(246,226,196),'planks'); P.deck('hide',HX-rw,HX+rw,HZ-2-rd,HZ-2,rh,(200,170,140),'planks',False)
for a,b in(((HX-rw,HZ-2),(HX-rw,HZ-2-rd)),((HX-rw,HZ-2-rd),(HX+rw,HZ-2-rd)),((HX+rw,HZ-2-rd),(HX+rw,HZ-2))): P.sheet('hide',a,b,0,rh,(246,222,190),'planks'); P.wall(a,b,20)
P.holed('hide',B@RY(180),rw,rh,(246,222,190),'planks',(12.0,12.6))
for s in(-1,1): P.wall((HX+s*7.4,HZ-2.4),(HX+s*rw,HZ-2.4),20); P.box(HX+s*7.0,8,HZ-1.6,2,16,3.4); P.plan['lamp'].append([round(HX+s*9,1),13.2,round(HZ-14,1),0])
# ---- the two ends
def gateway(x,title,sub_,leaves,big):
    m=Mesh(); frame(m,24,20,IRON,0,3.2,4.0); m.box((0,26.4,0),(30,5.0,2.4),DARK); m.box((0,26.4,1.3),(29,4.0,.3),INK); [gear(m,(s*17,26.4,.4),3.4,BRASS,12,1.0) for s in(-1,1)]; glare(m,T(0,32.6,-.4),1.9)
    if leaves: [m.merge(leaf_(24,20,s,hexc('3a4050'))) for s in(-1,1)]
    k=x@S(big); P.put('fin',m,k); return k
P.plan['gate']=[]
K=gateway(T(0,0,39.6)@RY(180),'PIPELINE PASS','',False,1.35); p=K.p((0,26.4,1.5)); P.label('PIPELINE PASS',p,180,36,3.7); P.plan['gate'].append(['row back',0,0,39.6,180.0]); P.box(-20,14,39,8,28,6); P.box(20,14,39,8,28,6)
K=gateway(T(fin[0],0,fin[1]+.4),'','',True,1.35); p=K.p((0,26.4,1.5)); P.label('COG NATION',p,0,36,3.9); P.box(fin[0],14,fin[1]+1,44,28,6)
m=Mesh()
for a in(24,-24):
    with m.at(T(0,9,1.9)@RZ(a)): m.box((0,0,0),(27,2.2,.5),TAPE); m.box((0,0,.3),(27,.5,.1),TAPED,bev=0)
m.box((0,9,2.6),(14,5.4,.5),CREAM); P.put('fin',m,K); P.label('THE CITY IS\nIN A MEETING',K.p((0,9,2.95)),0,16.4,11,'red')
def poster(s,k,text,y=9.0):
    q=line.at(s); x,z=off(q,k*(W-.9)); turn=yaw(q[2][1]*k,-q[2][0]*k); m=Mesh(); m.box((0,0,0),(8.4,10.4,.5),DARK); m.box((0,0,.3),(7.6,9.6,.1),hexc('e6dcb8')); m.box((0,-3.1,.37),(7.6,3.4,.08),hexc('b5302a')); glare(m,T(0,1.6,-.9),1.0); A=T(x,y,z)@RY(turn); P.put('posters',m,A); P.label(text,A.p((0,-3.1,.5)),turn,7.0,2.6,'cream')
for s,k,t in((26,-1,'PLEASE WAIT\nFOREVER'),(78,-1,'YOUR CALL IS\nNOT IMPORTANT'),(S_HIDE-20,-1,'THINK INSIDE\nTHE BOX'),(S_LAST+6,1,'FILL IN FORM\nFOR FORMS'),(LONG-70,1,'BREAKS ARE\nBROKEN'),(LONG-20,-1,'NO EXIT\nINTERVIEWS')): poster(s,k,t)
# ---- things to walk round: queues, desks, stacks and time clocks
def stand(name,s,u,turn,f,w,h,d):
    q=line.at(s); x,z=off(q,u); a=yaw(*q[2])+turn; m=Mesh(); f(m); P.put(name,m,T(x,0,z)@RY(a)); P.box(x,h/2,z,w,h,d,a)
def queue(m):
    """a place to wait, for anyone with a few years to spare"""
    for i in range(4):
        for j in range(3): x,z=-7.5+i*5,-5+j*5; m.lathe([(1.1,0),(1.0,.3),(.25,.5),(0,.5)],BRASS,12); m.cyl((x,0,z),(x,4.2,z),.24,BRASS,n=8); m.lathe([(0,0)],BRASS) if 0 else None; m.cyl((x,0,z),(x,.35,z),1.05,BRASS,n=12); m.ball((x,4.4,z),.42,BRASS,10,6)
    for j in range(3):
        for i in range(3):
            if (i+j)%4==3: continue
            for e in range(4): a,b=e/4.0,(e+1)/4.0; y=lambda t:3.9-1.1*4*t*(1-t); x0,x1=-7.5+i*5+a*5,-7.5+i*5+b*5; V=[(x0,y(a)-.5,-5+j*5),(x1,y(b)-.5,-5+j*5),(x1,y(b)+.1,-5+j*5),(x0,y(a)+.1,-5+j*5)]; m.poly(V,TAPE); m.poly(V[::-1],TAPED)
    m.sheets((0,2.6,7.6),(3.0,5.2,2.6),WHITE,'bolt',2.6); glare(m,T(0,6.6,7.0),.62); m.box((0,3.4,9.0),(1.8,.8,.3),INK); m.box((0,2.9,9.2),(1.1,1.6,.08),CREAM)      # take a number
def desk(m):
    m.box((0,4.1,0),(11,.7,5.4),DESK); [m.sheets((s*3.9,1.9,0),(3.0,3.8,4.8),WHITE,'drawers',2.0) for s in(-1,1)]; m.box((-.4,5.2,.2),(3.6,1.5,2.6),hexc('46506a')); m.cyl((-2.6,6.2,-.8),(1.8,6.2,-.8),.45,INK,n=10); m.box((-.4,7.2,-.9),(2.6,2.2,.1),CREAM)
    for i in range(4): [m.cyl((-1.8+e*.7,5.4-.16*i,1.4+.3*i),(-1.8+e*.7,5.65-.16*i,1.4+.3*i),.22,CREAM,n=7) for e in range(5)]
    for x,n in((3.4,13),(-4.2,7)): [m.box((x+.16*math.sin(i*2.1),4.6+i*.36,.3*math.cos(i*1.7)),(2.4,.34,3.0),mix(CREAM,hexc('e8cf96'),(i%3)*.35),bev=0) for i in range(n)]
    m.cyl((4.9,4.4,-1.9),(4.9,7.6,-1.9),.18,BRASS,n=7); m.ball((4.3,7.8,-1.6),(1.3,.7,1.0),GREEN,12,6)
def stack(m):
    for x,z,n in((-2.6,0,26),(1.6,-1.2,38),(2.4,2.4,15),(-1.8,3.2,9)):
        for i in range(n): m.box((x+.3*math.sin(i*1.9+x),.2+i*.42,z+.3*math.cos(i*1.3)),(3.3,.38,4.2),mix(CREAM,hexc('e6c98c'),(i*7%5)*.22),bev=0)
        y=.2+n*.42; [m.box((x,y*.5,z),(3.9,y,.6),TAPE,bev=0),m.box((x,y*.5,z),(.6,y,4.8),TAPE,bev=0)]; m.ball((x,y+.3,z),(.9,.5,.9),TAPE,8,5)
def clock(m):
    m.sheets((0,5.5,0),(5.4,11,3.6),WHITE,'rust',3.6); dial(m,T(0,8.2,1.8),2.1,70); m.box((0,4.4,1.9),(3.6,1.2,.5),INK); m.box((0,3.4,2.4),(2.4,2.6,.08),CREAM); glare(m,T(0,12.4,-.6),.95); [m.box((s*4.2,4.5,-.6),(2.2,7.0,1.6),hexc('5b6478')) for s in(-1,1)]; [m.box((s*4.2,2.0+e*1.3,.3),(1.6,.9,.2),CREAM,bev=0) for s in(-1,1) for e in range(5)]
def tray(m):
    for i in range(3): m.box((0,1.0+i*3.0,0),(8.4,.5,6.4),STEEL); [m.box((s*4.1,2.3+i*3.0,0),(.5,2.4,6.4),STEEL) for s in(-1,1)]; [m.box((.3*math.sin(e*2+i),1.4+i*3.0+e*.3,.3*math.cos(e+i)),(6.4,.28,5.4),mix(CREAM,hexc('e8cf96'),(e%3)*.35),bev=0) for e in range(5+i)]
    m.box((0,10.4,2.0),(7,1.8,.5),DARK)
for f,s,u,turn,w,h,d,n in((queue,34,23,0,18,5,15,'queue_a'),(desk,70,-25,90,11,9,6,'desks'),(stack,18,-26,0,8,14,8,'stacks'),(clock,84,29.5,-90,10,12,4,'clocks'),(tray,122,24,-60,9,10,7,'trays'),(stack,136,-26,20,8,14,8,'stacks'),(queue,172,-22,0,18,5,15,'queue_b'),(desk,S_HIDE-24,26,-90,11,9,6,'desks'),(tray,S_HIDE+22,-26,90,9,10,7,'trays'),(clock,S_HIDE+26,29.5,-90,10,12,4,'clocks'),
    (stack,S_HALL+62,25,0,8,14,8,'stacks'),(desk,S_HALL+66,-25,90,11,9,6,'desks'),(clock,S_LAST-30,-29.5,90,10,12,4,'clocks'),(queue,S_LAST-4,-22,0,18,5,15,'queue_c'),(tray,LONG-126,-26,90,9,10,7,'trays'),(stack,LONG-72,26,0,8,14,8,'stacks'),(desk,LONG-74,-26,90,11,9,6,'desks'),(stack,LONG-16,26,30,8,14,8,'stacks'),(stack,LONG-14,-26,0,8,14,8,'stacks')): stand(n,s,u,turn,f,w,h,d)
# drawers left open high up, with the paper spilling out
R_=random.Random(3)
for i in range(4,N-4):
    for s in(-1,1):
        if hall(i)>.0 or R_.random()>.62 or any(abs(i*5-a)<r+1 for a,r in busy[:13]): continue
        q=line.p[i]; x,z=off(q,s*W); y=R_.choice((22.5,27.5,37.5,42.5,47.5)); L=R_.uniform(2.6,5.4); m=Mesh(); m.sheets((0,0,L/2),(4.5,4.3,L),WHITE,'grey',4.3); m.cell([(-2.3,-2.2,L+.03),(2.3,-2.2,L+.03),(2.3,2.2,L+.03),(-2.3,2.2,L+.03)],(0,0,2,2),WHITE,'drawers'); [m.box((e*.32,2.5+.35*math.sin(e*2.3),L*.5),(.24,1.5,L*.7) if 0 else (3.6,1.6+.5*math.sin(e*3.1),.12),CREAM if e%2 else hexc('ecd59e'),bev=0) for e in(0,)]
        for e in range(5): m.box((.25*math.sin(e*2.3),2.4+.3*math.sin(e*1.7),.5+e*(L-1.0)/4),(3.7,1.7,.12),CREAM if e%2 else hexc('ecd59e'),bev=0)
        P.put('open',m,T(x,y,z)@RY(yaw(q[2][1]*s,-q[2][0]*s)))
# ---- the filing floor: towers of drawers out of the pit, paper pouring from the walls, a stamp the size of a house and someone to say no
def pile(s,u,w,top,lean,turn,face=True):
    q=line.at(S_HALL+s); x,z=off(q,u); m=Mesh(); h=top-PIT; m.sheets((0,h/2,0),(w,h,w),WHITE,'drawers',10.0); m.box((0,h+.8,0),(w+2,2.0,w+2),DARK); m.box((0,h*.62,0),(w+.7,1.4,w+.7),DARK)
    for y0 in(.28,.48,.76):                   # tied up with tape, more than once
        e=w/2+.25; y=h*y0; r=[(-e,y,e),(e,y+5,e),(e,y+8,-e),(-e,y+3,-e)]
        for a,b in zip(r,r[1:]+r[:1]): V=[a,b,(b[0],b[1]+2.2,b[2]),(a[0],a[1]+2.2,a[2])]; m.poly(V,TAPE)
    if face: glare(m,T(0,h+w*.44,-1.2),w*.155); beacon(m,(-w*.42,h+1.6,w*.3),2.0); beacon(m,(w*.42,h+1.6,w*.3),2.0)
    P.put('piles',m,T(x,PIT,z)@RY(yaw(*q[2])-turn)@RZ(lean))
for a in((-34,52,17,26,-2,-100),(-6,74,19,58,1.5,-90),(26,54,16,18,2,-80),(-36,-58,16,40,2,100),(-22,-82,18,76,-1.5,96),(-30,86,15,84,1,-96)): pile(*a)
for s,u in((-20,1),(14,1),(36,-1),(-40,-1)):
    q=line.at(S_HALL+s); o=off(q,u*(WIDE-1.0)); A=T(o[0],0,o[1])@RY(yaw(q[2][1]*u,-q[2][0]*u)); m=Mesh(); m.sheets((0,72,2),(20,13,7),WHITE,'rust',6.5); m.box((0,68.6,5.7),(15,3.0,.6),INK); glare(m,T(0,76.5,1.5),2.0); m.box((0,66,3),(21,1.6,8.5),BRASS); P.put('slots',m,A)
    for a,b,z0,z1 in((68,62,6.2,8.5),(62,36,8.5,9.6),(36,PIT+2,9.6,10.2)): V=[A.p((-6.6,b,z1)),A.p((6.6,b,z1)),A.p((6.6,a,z0)),A.p((-6.6,a,z0))]; P.ck('molten_fall').poly(V,[P.lit(v,(255,250,236)) for v in V],'paper',flat=True,uv=[(0,-b/30),(.44,-b/30),(.44,-a/30),(0,-a/30)])
q=line.at(S_HALL+2); o=off(q,-56); ang=yaw(-q[2][1],q[2][0]); A=T(o[0],0,o[1])@RY(ang); m=Mesh(); m.sheets((0,(PIT-2)/2,0),(34,-PIT-2,30),WHITE,'drawers',10.0); m.box((0,-1.6,0),(40,2.2,36),DESK); m.box((0,-.35,2),(27,.25,27),CREAM,bev=0); [m.box((-2,-.16,-7+e*2.1),(18-(e*5)%7,.1,.7),hexc('a7a29a'),bev=0) for e in range(5)]; P.put('stampdesk',m,A); P.plan['stamp']=[round(o[0],2),-.1,round(o[1],2),round(ang,1)]; P.plan['denied']=True
p=A.p((0,-.12,8)); P.plan['ink']=[round(p[0],2),round(p[1],2),round(p[2],2),round(ang,1)]
m=Mesh()                                   # a rail along the edge, made of posts and more tape
for i in range(N-1):
    for s in(-1,1):
        if min(wide(i),wide(i+1))>W+1:
            a,b=off(line.p[i],s*30.6),off(line.p[i+1],s*30.6); m.cyl((a[0],0,a[1]),(a[0],4.6,a[1]),.36,BRASS,n=7); m.ball((a[0],4.9,a[1]),.6,BRASS,8,5); m.cyl((a[0],0,a[1]),(a[0],.5,a[1]),1.1,BRASS,n=10)
            for y0 in(1.5,3.3): V=[(a[0],y0,a[1]),(b[0],y0,b[1]),(b[0],y0+.9,b[1]),(a[0],y0+.9,a[1])]; m.poly(V,TAPE); m.poly(V[::-1],TAPED)
P.put('edge',m,X())
# the one behind the desk. The road goes under it.
q=line.at(S_HALL+38); A=T(q[0],-12,q[1])@RY(yaw(-q[2][0],-q[2][1])); m=Mesh(); HEAD=hexc('6d7789'); SUIT=hexc('3e4a66')
for s in(-1,1): m.sheets((s*57,5,-4),(76,62,16),WHITE,'drawers',10.0); m.box((s*20,24,5),(4,24,3),BRASS); m.box((s*57,36.6,5.2),(77,1.8,2.2),BRASS)
m.box((0,40.5,0),(196,6.0,30),DESK); m.box((0,43.9,0),(198,1.4,32),hexc('9a6244'))
m.slab([(-46,44),(46,44),(34,66),(-34,66)],-12,-4,SUIT); plate(m,[(-12,44),(12,44),(7,66),(-7,66)],-4,-3,CREAM); plate(m,[(-3.4,63),(3.4,63),(4.6,47),(0,42),(-4.6,47)],-3,-1.6,TAPE)
m.box((0,86,-8),(62,44,18),HEAD); m.box((0,109,-8),(66,4,20),IRON); m.box((0,64.5,-8),(50,4,16),IRON)
for s in(-1,1):
    m.ball((s*15,90,1.4),(11,9,3.4),CREAM,20,10); m.ball((s*14,87.5,4.4),(5.2,5.2,2),RED,16,8); m.ball((s*13,87,6.0),(2.1,2.1,.9),HOT,10,6); m.ring((s*15,90,3.6),12.0,1.1,BRASS,26,7,'z')
    with m.at(T(s*16,101.5,3)@RZ(s*15)): m.box((0,0,0),(28,5.4,6),IRON)
    gear(m,(s*33,84,-8),9,BRASS,12,3); m.ball((s*41,46.6,11),(9,3.6,6),hexc('c9d2e0'),14,8); [m.ball((s*41+e*4.2,45.8,16.4),(1.9,1.9,3.6),hexc('c9d2e0'),10,6) for e in(-1.5,-.5,.5,1.5)]; m.cyl((s*46,50,6),(s*39,60,-8),5.4,SUIT,n=14)
m.cyl((-5,91,4),(5,91,4),1.0,BRASS,n=8); m.box((0,72,1.4),(34,7,1.2),INK); [m.box((-14.5+e*4.15,72+(.6 if e%2 else 0),2.2),(3.4,5.4,1.4),hexc('e6eaf0')) for e in range(8)]; m.cyl((-20,111,-8),(-20,121,-8),5,DARK,n=14); m.cyl((20,111,-8),(20,121,-8),5,DARK,n=14)
m.box((0,40.6,15.6),(42,5.4,1.6),INK); m.box((0,40.6,15.0),(45,7.2,1.4),BRASS)
for x,n in((70,40),(-72,54),(84,22)): [m.box((x+.5*math.sin(i*1.9),45+i*.9,4+.5*math.cos(i*1.3)),(12,.8,15),mix(CREAM,hexc('e6c98c'),(i*7%5)*.22),bev=0) for i in range(n)]
P.put('clerk',m,A); P.label('NEXT!',A.p((0,40.6,16.6)),yaw(-q[2][0],-q[2][1]),30,4.9)
for s in(-1,1): o=A.p((s*16,84,22)); P.lights.append((o[0],o[1],o[2],(1.0,.86,.66),.9)); o=A.p((s*25,20,-4)); P.box(o[0],8,o[2],8,16,18,yaw(-q[2][0],-q[2][1]))
q=line.at(S_HALL-44); A=T(q[0],46,q[1])@RY(yaw(-q[2][0],-q[2][1])); m=Mesh(); m.sheets((0,0,0),(46,15,4),WHITE,'rust',5.0); m.box((0,0,2.2),(42,11.6,.6),INK); [m.cyl((s*18,7,0),(s*18,86,0),.5,INK,n=6,cap=False) for s in(-1,1)]; [gear(m,(s*25,0,.4),5,BRASS,12,1.4) for s in(-1,1)]; P.put('board',m,A); P.label('NOW SERVING',A.p((0,2.6,2.8)),yaw(-q[2][0],-q[2][1]),36,4.4,'cream'); p=A.p((0,-2.9,2.8)); P.plan['serving']=[round(v,2) for v in p]+[round(yaw(-q[2][0],-q[2][1]),1)]
hang_lamps(P)
# ---- the stamp, which nation_place.gd works
m=Mesh(); m.box((0,3.0,0),(21,5.0,17),hexc('a8372f')); m.box((0,6.0,0),(23,1.8,19),BRASS); m.lathe([(8,6.8),(6,9),(3.4,12),(3.0,20),(5.4,25),(6.6,30),(5.6,35),(0,37)],DESK,20); m.ring((0,12,0),3.9,.9,BRASS,18,6); glare(m,T(0,13.4,2.6),1.6); m.box((0,.4,0),(20,.5,16),hexc('d8453a'),bev=0)
k=Place('x'); k.dark=.98; k.put('Stamp',m,X()); write(OUT+'/stamp.glb',[dict(name='Stamp',mesh=k.chunks['Stamp'])],'=tex/')
write(OUT+'/gate_door.glb',[dict(name=n,mesh=leaf_(24,20,s,hexc('3a4050'))) for s,n in((-1,'LeafL'),(1,'LeafR'))],'=tex/')
# ---- where the Cogs walk
def lane(a,b,u): n=int(abs(b-a)/12); return [off(line.at(a+(b-a)*i/n),u) for i in range(n+1)]
L=lane(44,LONG-24,8)+[off(line.at(LONG-20),0)]+lane(LONG-24,44,-8)+[off(line.at(40),0)]; pts=[[round(p[0],2),0,round(p[1],2)] for p in L]
cells=[dict(zone='20%d'%(201+i),pos=[round(v,2) for v in(line.at(s)[0],0,line.at(s)[1])],width=52.0,height=52.0) for i,s in enumerate(range(50,int(LONG)-20,45))]; E_=[[i,(i+1)%len(pts)] for i in range(len(pts))]
json.dump(dict(zone=20200,count=16,tracks=[20,20,20,20,20],levels=[11,12,13,14],max_type=8,points=pts,edges=E_,cells=cells),open(OUT+'/red_tape_row_suits.json','w'),separators=(',',':'))
P.plan['far']=[round(fin[0],1),round(fin[1],1)]; P.save(); print('long',LONG,'hall',S_HALL,line.at(S_HALL)[:2],'hide',HX,HZ,'last',S_LAST,'end',fin)
